(* Thread-scoped config sources (OCCX-023).

   Upstream correspondence (baseline 52baeae):
   - ThreadConfigContext / SessionThreadConfig / UserThreadConfig /
     ThreadConfigSource / ThreadConfigLoadError(+Code) /
     ThreadConfigLoader trait shape / StaticThreadConfigLoader /
     NoopThreadConfigLoader / thread_config_source_to_layer:
     config/src/thread_config.rs
   - RemoteThreadConfigLoader: config/src/thread_config/remote.rs
     (5s grpc-timeout, status-code mapping, proto->domain conversion
     with parse-error wording) and the protobuf wire codec for
     thread_config/proto/codex.thread_config.v1.proto (all messages,
     tags 1-24 ModelProvider); the HTTP/2 socket is injected as a
     unary-call callback for the exec-server/provider tracks.
   - generate-proto example: config/examples/generate-proto.rs

   Reuse note: no ococ equivalent. *)

module T = Codex_toml

type thread_config_context = {
  thread_id : string option;
  cwd : string option;
}

type session_thread_config = {
  model_provider : string option;
  model_providers : (string * Codex_config_model_provider.model_provider_info) list;
  features : (string * bool) list;
}

let empty_session_thread_config =
  { model_provider = None; model_providers = []; features = [] }

type user_thread_config = unit

type thread_config_source =
  | Session of session_thread_config
  | User of user_thread_config

type thread_config_load_error_code =
  | Auth
  | Timeout
  | Parse
  | Request_failed
  | Internal

type thread_config_load_error = {
  code : thread_config_load_error_code;
  message : string;
  status_code : int option;
}

let load_error code status_code message = { code; message; status_code }

(* session source -> config layer table (model_provider, providers,
   feature pins); empty session config produces no layer upstream *)
let thread_config_source_to_layer = function
  | User () -> None
  | Session session ->
      let entries =
        (match session.model_provider with
        | Some provider -> [ ("model_provider", T.String provider) ]
        | None -> [])
        @ (if session.features = [] then []
           else
             [
               ( "features",
                 T.Table
                   (List.map
                      (fun (k, v) -> (k, T.Boolean v))
                      session.features) );
             ])
        @
        if session.model_providers = [] then []
        else
          [
            ( "model_providers",
              T.Table
                (List.map
                   (fun (id, provider) ->
                     ( id,
                       provider.Codex_config_model_provider.raw ))
                   session.model_providers) );
          ]
      in
      if entries = [] then None else Some (T.Table entries)

type thread_config_loader = {
  load :
    thread_config_context ->
    (thread_config_source list, thread_config_load_error) result;
}

let noop_thread_config_loader = { load = (fun _ -> Ok []) }

let static_thread_config_loader sources = { load = (fun _ -> Ok sources) }

let load_config_layers loader context =
  match loader.load context with
  | Error e -> Error e
  | Ok sources ->
      Ok (List.filter_map thread_config_source_to_layer sources)

(* ---------- remote thread config (thread_config/remote.rs +
   proto/codex.thread_config.v1.proto) ---------- *)

let remote_thread_config_load_timeout_secs = 5
let remote_thread_config_grpc_timeout = "5000000u"
let thread_config_loader_service_name =
  "codex.thread_config.v1.ThreadConfigLoader"

let thread_config_loader_load_path =
  "/codex.thread_config.v1.ThreadConfigLoader/Load"

type remote_thread_config_loader = { endpoint : string }

let remote_thread_config_loader_new endpoint = { endpoint }

(* tonic::Code -> ThreadConfigLoadErrorCode (remote_status_to_error);
   message format "remote thread config request failed: {status}"
   where status Display is "code: '...', message: \"...\"" shaped by
   the caller-supplied status text. *)
type grpc_status_code =
  | Grpc_ok
  | Grpc_cancelled
  | Grpc_unknown
  | Grpc_invalid_argument
  | Grpc_deadline_exceeded
  | Grpc_not_found
  | Grpc_already_exists
  | Grpc_permission_denied
  | Grpc_resource_exhausted
  | Grpc_failed_precondition
  | Grpc_aborted
  | Grpc_out_of_range
  | Grpc_unimplemented
  | Grpc_internal
  | Grpc_unavailable
  | Grpc_data_loss
  | Grpc_unauthenticated

let grpc_status_code_to_string = function
  | Grpc_ok -> "Ok"
  | Grpc_cancelled -> "Cancelled"
  | Grpc_unknown -> "Unknown"
  | Grpc_invalid_argument -> "InvalidArgument"
  | Grpc_deadline_exceeded -> "DeadlineExceeded"
  | Grpc_not_found -> "NotFound"
  | Grpc_already_exists -> "AlreadyExists"
  | Grpc_permission_denied -> "PermissionDenied"
  | Grpc_resource_exhausted -> "ResourceExhausted"
  | Grpc_failed_precondition -> "FailedPrecondition"
  | Grpc_aborted -> "Aborted"
  | Grpc_out_of_range -> "OutOfRange"
  | Grpc_unimplemented -> "Unimplemented"
  | Grpc_internal -> "Internal"
  | Grpc_unavailable -> "Unavailable"
  | Grpc_data_loss -> "DataLoss"
  | Grpc_unauthenticated -> "Unauthenticated"

let remote_status_to_error code status_text =
  let error_code =
    match code with
    | Grpc_unauthenticated | Grpc_permission_denied -> Auth
    | Grpc_deadline_exceeded -> Timeout
    | Grpc_ok | Grpc_cancelled | Grpc_unknown | Grpc_invalid_argument
    | Grpc_not_found | Grpc_already_exists | Grpc_resource_exhausted
    | Grpc_failed_precondition | Grpc_aborted | Grpc_out_of_range
    | Grpc_unimplemented | Grpc_internal | Grpc_unavailable
    | Grpc_data_loss ->
        Request_failed
  in
  load_error error_code None
    (Printf.sprintf "remote thread config request failed: %s" status_text)

let remote_connect_error message =
  load_error Request_failed None
    (Printf.sprintf
       "failed to connect to remote thread config loader: %s" message)

let thread_config_parse_error message = load_error Parse None message

(* ---- protobuf wire codec (proto3, prost shapes) ----
   New code: ococ has no protobuf engine; field numbers/types are
   transcribed from codex.thread_config.v1.proto. *)

let proto_encode_varint value =
  let buf = Buffer.create 10 in
  let rec go v =
    if Int64.compare v 0L < 0 || Int64.compare v 128L >= 0 then begin
      Buffer.add_char buf
        (Char.chr (Int64.to_int (Int64.logand v 0x7fL) lor 0x80));
      go (Int64.shift_right_logical v 7)
    end
    else Buffer.add_char buf (Char.chr (Int64.to_int v))
  in
  go value;
  Buffer.contents buf

let proto_tag field wire_type =
  proto_encode_varint (Int64.of_int ((field lsl 3) lor wire_type))

let proto_length_delimited field payload =
  proto_tag field 2
  ^ proto_encode_varint (Int64.of_int (String.length payload))
  ^ payload

let proto_string_field field value = proto_length_delimited field value

let proto_opt_string_field field = function
  | None -> ""
  | Some value -> proto_string_field field value

let proto_uint64_field field value =
  proto_tag field 0 ^ proto_encode_varint value

let proto_opt_uint64_field field = function
  | None -> ""
  | Some value -> proto_uint64_field field value

let proto_bool_field field value =
  if value then proto_tag field 0 ^ "\x01" else ""

let proto_opt_bool_field field = function
  | None -> ""
  | Some value -> proto_tag field 0 ^ if value then "\x01" else "\x00"

type proto_field = {
  number : int;
  wire_type : int;
  varint : int64 option;
  bytes : string option;
}

let proto_decode_fields payload =
  let n = String.length payload in
  let read_varint pos =
    let rec go pos shift acc =
      if pos >= n then Error "unexpected end of protobuf message"
      else
        let byte = Char.code payload.[pos] in
        let acc =
          Int64.logor acc
            (Int64.shift_left (Int64.of_int (byte land 0x7f)) shift)
        in
        if byte land 0x80 = 0 then Ok (acc, pos + 1)
        else if shift >= 63 then Error "protobuf varint overflow"
        else go (pos + 1) (shift + 7) acc
    in
    go pos 0 0L
  in
  let rec go pos acc =
    if pos >= n then Ok (List.rev acc)
    else
      match read_varint pos with
      | Error e -> Error e
      | Ok (tag, pos) ->
          let number = Int64.to_int (Int64.shift_right_logical tag 3) in
          let wire_type = Int64.to_int (Int64.logand tag 7L) in
          if number = 0 then Error "invalid protobuf field number 0"
          else
            (match wire_type with
            | 0 -> (
                match read_varint pos with
                | Error e -> Error e
                | Ok (value, pos) ->
                    go pos
                      ({
                         number;
                         wire_type;
                         varint = Some value;
                         bytes = None;
                       }
                      :: acc))
            | 2 -> (
                match read_varint pos with
                | Error e -> Error e
                | Ok (length, pos) ->
                    let length = Int64.to_int length in
                    if length < 0 || pos + length > n then
                      Error "protobuf length-delimited field overruns message"
                    else
                      go (pos + length)
                        ({
                           number;
                           wire_type;
                           varint = None;
                           bytes = Some (String.sub payload pos length);
                         }
                        :: acc))
            | 1 ->
                if pos + 8 > n then Error "truncated 64-bit field"
                else
                  go (pos + 8)
                    ({
                       number;
                       wire_type;
                       varint = None;
                       bytes = Some (String.sub payload pos 8);
                     }
                    :: acc)
            | 5 ->
                if pos + 4 > n then Error "truncated 32-bit field"
                else
                  go (pos + 4)
                    ({
                       number;
                       wire_type;
                       varint = None;
                       bytes = Some (String.sub payload pos 4);
                     }
                    :: acc)
            | _ ->
                Error
                  (Printf.sprintf "unsupported protobuf wire type %d"
                     wire_type))
  in
  go 0 []

let proto_fields_numbered fields number =
  List.filter (fun f -> f.number = number) fields

let proto_last_string fields number =
  match List.rev (proto_fields_numbered fields number) with
  | { bytes = Some value; _ } :: _ -> Some value
  | _ -> None

let proto_last_varint fields number =
  match List.rev (proto_fields_numbered fields number) with
  | { varint = Some value; _ } :: _ -> Some value
  | _ -> None

let proto_all_bytes fields number =
  List.filter_map
    (fun f -> if f.number = number then f.bytes else None)
    fields

(* LoadThreadConfigRequest { optional thread_id = 1; optional cwd = 2 } *)
let encode_load_thread_config_request context =
  proto_opt_string_field 1 context.thread_id
  ^ proto_opt_string_field 2 context.cwd

let decode_load_thread_config_request payload =
  match proto_decode_fields payload with
  | Error e -> Error (thread_config_parse_error e)
  | Ok fields ->
      Ok
        {
          thread_id = proto_last_string fields 1;
          cwd = proto_last_string fields 2;
        }

(* StringMap { map<string,string> values = 1 } *)
let encode_string_map entries =
  String.concat ""
    (List.map
       (fun (key, value) ->
         proto_length_delimited 1
           (proto_string_field 1 key ^ proto_string_field 2 value))
       entries)

let decode_string_map payload =
  match proto_decode_fields payload with
  | Error e -> Error e
  | Ok fields ->
      let rec go acc = function
        | [] -> Ok (List.rev acc)
        | entry :: rest -> (
            match proto_decode_fields entry with
            | Error e -> Error e
            | Ok entry_fields ->
                let key =
                  Option.value (proto_last_string entry_fields 1)
                    ~default:""
                in
                let value =
                  Option.value (proto_last_string entry_fields 2)
                    ~default:""
                in
                go ((key, value) :: acc) rest)
      in
      go [] (proto_all_bytes fields 1)

let encode_opt_string_map field = function
  | None -> ""
  | Some entries -> proto_length_delimited field (encode_string_map entries)

(* ModelProviderAuthInfo { command=1; args=2; timeout_ms=3;
   refresh_interval_ms=4; cwd=5 } *)
let encode_model_provider_auth (auth : Codex_config_model_provider.model_provider_auth_info) =
  proto_string_field 1 auth.command
  ^ String.concat "" (List.map (proto_string_field 2) auth.args)
  ^ proto_uint64_field 3 auth.timeout_ms
  ^ proto_uint64_field 4 auth.refresh_interval_ms
  ^ proto_string_field 5 (Option.value auth.cwd ~default:"")

let decode_model_provider_auth payload =
  match proto_decode_fields payload with
  | Error e -> Error (thread_config_parse_error e)
  | Ok fields ->
      let timeout_ms =
        Option.value (proto_last_varint fields 3) ~default:0L
      in
      if timeout_ms = 0L then
        Error
          (thread_config_parse_error
             "remote thread config returned zero auth timeout_ms")
      else
        let cwd = Option.value (proto_last_string fields 5) ~default:"" in
        if cwd = "" || cwd.[0] <> '/' then
          Error
            (thread_config_parse_error
               (Printf.sprintf
                  "remote thread config returned invalid auth cwd %S: \
                   path is not absolute"
                  cwd))
        else
          Ok
            {
              Codex_config_model_provider.command =
                Option.value (proto_last_string fields 1) ~default:"";
              args = proto_all_bytes fields 2;
              timeout_ms;
              refresh_interval_ms =
                Option.value (proto_last_varint fields 4) ~default:0L;
              cwd = Some cwd;
            }

(* ModelProvider (tags 1-24 per .proto) *)
let encode_model_provider id
    (provider : Codex_config_model_provider.model_provider_info) =
  let module P = Codex_config_model_provider in
  proto_string_field 1 id
  ^ proto_string_field 2 provider.P.name
  ^ proto_opt_string_field 3 provider.P.base_url
  ^ proto_opt_string_field 4 provider.P.env_key
  ^ proto_opt_string_field 5 provider.P.env_key_instructions
  ^ proto_opt_string_field 6 provider.P.experimental_bearer_token
  ^ (match provider.P.auth with
    | None -> ""
    | Some auth -> proto_length_delimited 7 (encode_model_provider_auth auth))
  ^ proto_uint64_field 8 1L (* WIRE_API_RESPONSES *)
  ^ encode_opt_string_map 9 provider.P.query_params
  ^ encode_opt_string_map 10 provider.P.http_headers
  ^ encode_opt_string_map 11 provider.P.env_http_headers
  ^ proto_opt_uint64_field 12 provider.P.request_max_retries
  ^ proto_opt_uint64_field 13 provider.P.stream_max_retries
  ^ proto_opt_uint64_field 14 provider.P.stream_idle_timeout_ms
  ^ proto_opt_uint64_field 15 provider.P.websocket_connect_timeout_ms
  ^ proto_bool_field 16 provider.P.requires_openai_auth
  ^ proto_bool_field 17 provider.P.supports_websockets
  ^ proto_bool_field 18 provider.P.supports_standalone_web_search
  ^ proto_opt_string_field 19 provider.P.model_catalog_url
  ^ proto_opt_string_field 20 provider.P.project_id
  ^ proto_opt_string_field 21 provider.P.location
  ^ proto_opt_string_field 22 provider.P.credential_file
  ^ (match provider.P.capabilities with
    | None -> ""
    | Some capabilities ->
        proto_length_delimited 23
          (proto_opt_bool_field 1 capabilities.P.cyber_access_programs))
  ^ proto_opt_string_field 24 provider.P.usage_url

let decode_model_provider payload =
  let module P = Codex_config_model_provider in
  match proto_decode_fields payload with
  | Error e -> Error (thread_config_parse_error e)
  | Ok fields -> (
      let id = Option.value (proto_last_string fields 1) ~default:"" in
      if id = "" then
        Error
          (thread_config_parse_error
             "remote thread config returned model provider without an id")
      else
        let wire_api =
          Option.value (proto_last_varint fields 8) ~default:0L
        in
        if wire_api = 0L then
          Error
            (thread_config_parse_error
               "remote thread config omitted wire_api")
        else if wire_api <> 1L then
          Error
            (thread_config_parse_error
               (Printf.sprintf
                  "remote thread config returned unknown wire_api: %Ld"
                  wire_api))
        else
          let auth_result =
            match proto_last_string fields 7 with
            | None -> Ok None
            | Some auth_payload -> (
                match decode_model_provider_auth auth_payload with
                | Ok auth -> Ok (Some auth)
                | Error e -> Error e)
          in
          let map_field number =
            match proto_last_string fields number with
            | None -> Ok None
            | Some map_payload -> (
                match decode_string_map map_payload with
                | Ok entries -> Ok (Some entries)
                | Error e -> Error (thread_config_parse_error e))
          in
          match (auth_result, map_field 9, map_field 10, map_field 11) with
          | Ok auth, Ok query_params, Ok http_headers, Ok env_http_headers ->
              let capabilities =
                match proto_last_string fields 23 with
                | None -> None
                | Some caps_payload -> (
                    match proto_decode_fields caps_payload with
                    | Ok caps_fields ->
                        Some
                          {
                            P.default_capabilities with
                            P.cyber_access_programs =
                              Option.map
                                (fun v -> v <> 0L)
                                (proto_last_varint caps_fields 1);
                          }
                    | Error _ -> Some P.default_capabilities)
              in
              Ok
                ( id,
                  {
                    P.default_provider with
                    P.name =
                      Option.value (proto_last_string fields 2)
                        ~default:"";
                    base_url = proto_last_string fields 3;
                    env_key = proto_last_string fields 4;
                    env_key_instructions = proto_last_string fields 5;
                    experimental_bearer_token =
                      proto_last_string fields 6;
                    auth;
                    query_params;
                    http_headers;
                    env_http_headers;
                    request_max_retries = proto_last_varint fields 12;
                    stream_max_retries = proto_last_varint fields 13;
                    stream_idle_timeout_ms = proto_last_varint fields 14;
                    websocket_connect_timeout_ms =
                      proto_last_varint fields 15;
                    requires_openai_auth =
                      Option.value (proto_last_varint fields 16)
                        ~default:0L
                      <> 0L;
                    supports_websockets =
                      Option.value (proto_last_varint fields 17)
                        ~default:0L
                      <> 0L;
                    supports_standalone_web_search =
                      Option.value (proto_last_varint fields 18)
                        ~default:0L
                      <> 0L;
                    model_catalog_url = proto_last_string fields 19;
                    project_id = proto_last_string fields 20;
                    location = proto_last_string fields 21;
                    credential_file = proto_last_string fields 22;
                    capabilities;
                    usage_url = proto_last_string fields 24;
                  } )
          | Error e, _, _, _ -> Error e
          | _, Error e, _, _ -> Error e
          | _, _, Error e, _ -> Error e
          | _, _, _, Error e -> Error e)

(* SessionThreadConfig { model_provider=1; model_providers=2;
   features map<string,bool>=3 } *)
let encode_session_thread_config session =
  proto_opt_string_field 1 session.model_provider
  ^ String.concat ""
      (List.map
         (fun (id, provider) ->
           proto_length_delimited 2 (encode_model_provider id provider))
         session.model_providers)
  ^ String.concat ""
      (List.map
         (fun (key, value) ->
           proto_length_delimited 3
             (proto_string_field 1 key
             ^ proto_tag 2 0
             ^ if value then "\x01" else "\x00"))
         session.features)

let decode_session_thread_config payload =
  match proto_decode_fields payload with
  | Error e -> Error (thread_config_parse_error e)
  | Ok fields -> (
      let rec providers acc = function
        | [] -> Ok (List.rev acc)
        | payload :: rest -> (
            match decode_model_provider payload with
            | Ok provider -> providers (provider :: acc) rest
            | Error e -> Error e)
      in
      match providers [] (proto_all_bytes fields 2) with
      | Error e -> Error e
      | Ok model_providers ->
          let features =
            List.filter_map
              (fun entry ->
                match proto_decode_fields entry with
                | Ok entry_fields ->
                    Some
                      ( Option.value
                          (proto_last_string entry_fields 1)
                          ~default:"",
                        Option.value
                          (proto_last_varint entry_fields 2)
                          ~default:0L
                        <> 0L )
                | Error _ -> None)
              (proto_all_bytes fields 3)
          in
          (* BTreeMap upstream: sorted, last wins *)
          let features =
            List.sort (fun (a, _) (b, _) -> String.compare a b) features
          in
          Ok
            {
              model_provider = proto_last_string fields 1;
              model_providers;
              features;
            })

(* ThreadConfigSource oneof { session=1; user=2 } *)
let encode_thread_config_source = function
  | Session session ->
      proto_length_delimited 1 (encode_session_thread_config session)
  | User () -> proto_length_delimited 2 ""

let decode_thread_config_source payload =
  match proto_decode_fields payload with
  | Error e -> Error (thread_config_parse_error e)
  | Ok fields -> (
      match
        (proto_last_string fields 1, proto_last_string fields 2)
      with
      | Some session, _ -> (
          match decode_session_thread_config session with
          | Ok session -> Ok (Session session)
          | Error e -> Error e)
      | None, Some _ -> Ok (User ())
      | None, None ->
          Error
            (thread_config_parse_error
               "remote thread config omitted source payload"))

(* LoadThreadConfigResponse { repeated sources = 1 } *)
let encode_load_thread_config_response sources =
  String.concat ""
    (List.map
       (fun source ->
         proto_length_delimited 1 (encode_thread_config_source source))
       sources)

let decode_load_thread_config_response payload =
  match proto_decode_fields payload with
  | Error e -> Error (thread_config_parse_error e)
  | Ok fields ->
      let rec go acc = function
        | [] -> Ok (List.rev acc)
        | payload :: rest -> (
            match decode_thread_config_source payload with
            | Ok source -> go (source :: acc) rest
            | Error e -> Error e)
      in
      go [] (proto_all_bytes fields 1)

(* gRPC framing: 1 compression-flag byte + 4-byte big-endian length.
   The HTTP/2 transport itself is injected ([call] performs the unary
   RPC to thread_config_loader_load_path with the grpc-timeout
   header); exec-server/provider tracks own the socket. *)
let grpc_frame payload =
  let length = String.length payload in
  let header = Bytes.create 5 in
  Bytes.set header 0 '\x00';
  Bytes.set header 1 (Char.chr ((length lsr 24) land 0xff));
  Bytes.set header 2 (Char.chr ((length lsr 16) land 0xff));
  Bytes.set header 3 (Char.chr ((length lsr 8) land 0xff));
  Bytes.set header 4 (Char.chr (length land 0xff));
  Bytes.to_string header ^ payload

let grpc_unframe framed =
  if String.length framed < 5 then
    Error (thread_config_parse_error "truncated gRPC frame")
  else if framed.[0] <> '\x00' then
    Error (thread_config_parse_error "compressed gRPC frame not supported")
  else
    let length =
      (Char.code framed.[1] lsl 24)
      lor (Char.code framed.[2] lsl 16)
      lor (Char.code framed.[3] lsl 8)
      lor Char.code framed.[4]
    in
    if String.length framed < 5 + length then
      Error (thread_config_parse_error "truncated gRPC frame")
    else Ok (String.sub framed 5 length)

type grpc_unary_call =
  endpoint:string ->
  path:string ->
  timeout:string ->
  framed_request:string ->
  (string, grpc_status_code * string) result

let remote_thread_config_load ~call loader context =
  let request = encode_load_thread_config_request context in
  match
    call ~endpoint:loader.endpoint ~path:thread_config_loader_load_path
      ~timeout:remote_thread_config_grpc_timeout
      ~framed_request:(grpc_frame request)
  with
  | Error (code, status_text) -> Error (remote_status_to_error code status_text)
  | Ok framed -> (
      match grpc_unframe framed with
      | Error e -> Error e
      | Ok payload -> decode_load_thread_config_response payload)

let remote_thread_config_loader_with_call ~call loader =
  { load = (fun context -> remote_thread_config_load ~call loader context) }
