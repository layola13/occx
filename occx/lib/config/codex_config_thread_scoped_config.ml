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
                       Codex_config_model_provider.provider_to_toml_value
                         provider ))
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
  (* exact wire bytes of this field, tag included: unknown-field
     preservation re-emits these verbatim, so non-canonical
     varints and field order survive a round trip byte for byte
     (prost itself drops unknown fields; this is the occx
     forward-compatibility surface) *)
  raw : string;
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
      let field_start = pos in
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
                         raw =
                           String.sub payload field_start
                             (pos - field_start);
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
                           raw =
                             String.sub payload field_start
                               (pos + length - field_start);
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
                       raw =
                         String.sub payload field_start
                           (pos + 8 - field_start);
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
                       raw =
                         String.sub payload field_start
                           (pos + 4 - field_start);
                     }
                    :: acc)
            | 3 ->
                (* start-group: unknown groups are skipped whole
                   by prost; capture the raw span (nested groups
                   of any field number) for preservation *)
                let rec scan pos depth =
                  if pos >= n then
                    Error "unterminated protobuf group"
                  else
                    match read_varint pos with
                    | Error e -> Error e
                    | Ok (tag, pos) -> (
                        let num =
                          Int64.to_int
                            (Int64.shift_right_logical tag 3)
                        in
                        let wt =
                          Int64.to_int (Int64.logand tag 7L)
                        in
                        match wt with
                        | 3 -> scan pos (depth + 1)
                        | 4 ->
                            if depth = 1 && num = number then
                              Ok pos
                            else if depth > 1 then
                              scan pos (depth - 1)
                            else
                              Error
                                "mismatched protobuf end-group tag"
                        | 0 -> (
                            match read_varint pos with
                            | Error e -> Error e
                            | Ok (_, pos) -> scan pos depth)
                        | 2 -> (
                            match read_varint pos with
                            | Error e -> Error e
                            | Ok (length, pos) ->
                                let length = Int64.to_int length in
                                if length < 0 || pos + length > n
                                then
                                  Error
                                    "protobuf length-delimited field overruns message"
                                else scan (pos + length) depth)
                        | 1 ->
                            if pos + 8 > n then
                              Error "truncated 64-bit field"
                            else scan (pos + 8) depth
                        | 5 ->
                            if pos + 4 > n then
                              Error "truncated 32-bit field"
                            else scan (pos + 4) depth
                        | _ ->
                            Error
                              (Printf.sprintf
                                 "unsupported protobuf wire type %d"
                                 wt))
                in
                (match scan pos 1 with
                | Error e -> Error e
                | Ok end_pos ->
                    go end_pos
                      ({
                         number;
                         wire_type;
                         varint = None;
                         bytes =
                           Some
                             (String.sub payload pos
                                (end_pos - pos));
                         raw =
                           String.sub payload field_start
                             (end_pos - field_start);
                       }
                      :: acc))
            | 4 -> Error "unexpected protobuf end-group tag"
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
                  "remote thread config returned invalid auth cwd %s: \
                   path is not absolute"
                  (T.rust_debug_string cwd)))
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

(* ---- unknown-field preservation ----
   prost drops unknown fields on decode; for round-trip fidelity
   (forward-compatible peers) these variants retain the raw
   unknown fields per message and re-emit them after the known
   fields on encode.  A field is known only as a (number,
   wire_type) pair: a known number arriving with the wrong wire
   type is skipped by prost's match and is therefore unknown
   here too.  Unknown fields keep their exact wire bytes
   ([proto_field.raw]: non-canonical varints, group spans and
   relative order all survive).  Nested messages carry their
   own unknown sets, extracted recursively below; the
   *_preserved variants additionally return the full ordered
   field list, whose re-encode is byte-identical to the input. *)
let proto_field_is_known known_specs field =
  List.mem (field.number, field.wire_type) known_specs

let proto_unknown_fields_of known_specs fields =
  List.filter
    (fun f -> not (proto_field_is_known known_specs f))
    fields

let proto_unknown_fields known_specs payload =
  match proto_decode_fields payload with
  | Error e -> Error (thread_config_parse_error e)
  | Ok fields -> Ok (proto_unknown_fields_of known_specs fields)

let proto_encode_field field =
  if field.raw <> "" then field.raw
  else
    match (field.wire_type, field.varint, field.bytes) with
    | 0, Some value, _ ->
        proto_tag field.number 0 ^ proto_encode_varint value
    | (1 | 2 | 5), _, Some bytes ->
        if field.wire_type = 2 then
          proto_length_delimited field.number bytes
        else proto_tag field.number field.wire_type ^ bytes
    | _ -> ""

let proto_encode_unknown_fields fields =
  String.concat "" (List.map proto_encode_field fields)

(* ordered preservation: every field, known and unknown, in
   wire order; encode is the identity on well-formed input *)
let proto_encode_preserved fields =
  String.concat "" (List.map proto_encode_field fields)

let proto_decode_preserved payload =
  match proto_decode_fields payload with
  | Error e -> Error (thread_config_parse_error e)
  | Ok fields -> Ok fields

(* known (number, wire_type) specs per
   codex.thread_config.v1.proto message *)
let load_thread_config_request_known = [ (1, 2); (2, 2) ]
let load_thread_config_response_known = [ (1, 2) ]
let thread_config_source_known = [ (1, 2); (2, 2) ]
let user_thread_config_known = []
let session_thread_config_known = [ (1, 2); (2, 2); (3, 2) ]

let model_provider_known =
  [
    (1, 2); (2, 2); (3, 2); (4, 2); (5, 2); (6, 2); (7, 2);
    (8, 0); (9, 2); (10, 2); (11, 2); (12, 0); (13, 0);
    (14, 0); (15, 0); (16, 0); (17, 0); (18, 0); (19, 2);
    (20, 2); (21, 2); (22, 2); (23, 2); (24, 2);
  ]

let model_provider_auth_known =
  [ (1, 2); (2, 2); (3, 0); (4, 0); (5, 2) ]

let model_provider_capabilities_known = [ (1, 0) ]
let string_map_known = [ (1, 2) ]
let map_entry_known = [ (1, 2); (2, 2) ]
let features_entry_known = [ (1, 2); (2, 0) ]

(* nested unknown extraction: (path, unknown fields) for every
   nested message instance, path naming the field chain with
   occurrence indices, e.g. "sources[0].session.model_providers[1].auth" *)
type proto_nested_unknown = {
  path : string;
  unknown : proto_field list;
}

let proto_nested_unknowns payload =
  let acc = ref [] in
  let record path known_specs payload =
    match proto_decode_fields payload with
    | Error _ -> []
    | Ok fields ->
        let unknown = proto_unknown_fields_of known_specs fields in
        if unknown <> [] then
          acc := { path; unknown } :: !acc;
        fields
  in
  let rec string_map path payload =
    let fields = record path string_map_known payload in
    List.iteri
      (fun i entry ->
        ignore
          (record
             (Printf.sprintf "%s.values[%d]" path i)
             map_entry_known entry))
      (proto_all_bytes fields 1)
  and provider path payload =
    let fields = record path model_provider_known payload in
    List.iter
      (fun auth ->
        ignore
          (record (path ^ ".auth") model_provider_auth_known auth))
      (proto_all_bytes fields 7);
    List.iter
      (fun caps ->
        ignore
          (record (path ^ ".capabilities")
             model_provider_capabilities_known caps))
      (proto_all_bytes fields 23);
    List.iter
      (fun (number, name) ->
        List.iter
          (fun map -> string_map (path ^ "." ^ name) map)
          (proto_all_bytes fields number))
      [
        (9, "query_params");
        (10, "http_headers");
        (11, "env_http_headers");
      ]
  and session path payload =
    let fields = record path session_thread_config_known payload in
    List.iteri
      (fun i entry ->
        provider
          (Printf.sprintf "%s.model_providers[%d]" path i)
          entry)
      (proto_all_bytes fields 2);
    List.iteri
      (fun i entry ->
        ignore
          (record
             (Printf.sprintf "%s.features[%d]" path i)
             features_entry_known entry))
      (proto_all_bytes fields 3)
  and source path payload =
    let fields = record path thread_config_source_known payload in
    List.iter
      (fun payload -> session (path ^ ".session") payload)
      (proto_all_bytes fields 1);
    List.iter
      (fun payload ->
        ignore
          (record (path ^ ".user") user_thread_config_known payload))
      (proto_all_bytes fields 2)
  in
  let fields =
    record "" load_thread_config_response_known payload
  in
  List.iteri
    (fun i entry ->
      source (Printf.sprintf "sources[%d]" i) entry)
    (proto_all_bytes fields 1);
  List.rev !acc

let decode_load_thread_config_request_with_unknown payload =
  match decode_load_thread_config_request payload with
  | Error e -> Error e
  | Ok context -> (
      match
        proto_unknown_fields load_thread_config_request_known payload
      with
      | Error e -> Error e
      | Ok unknown -> Ok (context, unknown))

let encode_load_thread_config_request_with_unknown context unknown =
  encode_load_thread_config_request context
  ^ proto_encode_unknown_fields unknown

let decode_session_thread_config_with_unknown payload =
  match decode_session_thread_config payload with
  | Error e -> Error e
  | Ok session -> (
      match
        proto_unknown_fields session_thread_config_known payload
      with
      | Error e -> Error e
      | Ok unknown -> Ok (session, unknown))

let encode_session_thread_config_with_unknown session unknown =
  encode_session_thread_config session
  ^ proto_encode_unknown_fields unknown

let decode_model_provider_with_unknown payload =
  match decode_model_provider payload with
  | Error e -> Error e
  | Ok provider -> (
      match proto_unknown_fields model_provider_known payload with
      | Error e -> Error e
      | Ok unknown -> Ok (provider, unknown))

let encode_model_provider_with_unknown (id, provider) unknown =
  encode_model_provider id provider
  ^ proto_encode_unknown_fields unknown

let decode_load_thread_config_response_with_unknown payload =
  match decode_load_thread_config_response payload with
  | Error e -> Error e
  | Ok sources -> (
      match
        proto_unknown_fields load_thread_config_response_known
          payload
      with
      | Error e -> Error e
      | Ok unknown -> Ok (sources, unknown))

let encode_load_thread_config_response_with_unknown sources unknown =
  encode_load_thread_config_response sources
  ^ proto_encode_unknown_fields unknown

(* full-fidelity variants: decoded value plus the ordered field
   list; proto_encode_preserved of the fields is the input *)
let decode_load_thread_config_response_preserved payload =
  match decode_load_thread_config_response payload with
  | Error e -> Error e
  | Ok sources -> (
      match proto_decode_preserved payload with
      | Error e -> Error e
      | Ok fields -> Ok (sources, fields))

let decode_session_thread_config_preserved payload =
  match decode_session_thread_config payload with
  | Error e -> Error e
  | Ok session -> (
      match proto_decode_preserved payload with
      | Error e -> Error e
      | Ok fields -> Ok (session, fields))


(* ---- gzip decompression for compressed gRPC frames ----
   Engine tables (Huffman construction, length/distance bases)
   carried from sqrequest's pure-OCaml streaming inflate
   (sqrequest/sqrequest.ml, no opencode semantics); adapted here
   to a whole-buffer decoder with gzip header/trailer parsing,
   CRC32 and ISIZE verification, and multi-member support. *)
let gzip_crc_table =
  Array.init 256 (fun i ->
      let c = ref i in
      for _ = 1 to 8 do
        c :=
          if !c land 1 <> 0 then 0xEDB88320 lxor (!c lsr 1)
          else !c lsr 1
      done;
      !c)

let gzip_crc32 text =
  let crc = ref 0xFFFFFFFF in
  String.iter
    (fun ch ->
      crc :=
        gzip_crc_table.((!crc lxor Char.code ch) land 0xff)
        lxor (!crc lsr 8))
    text;
  !crc lxor 0xFFFFFFFF

type gzip_huff = { gz_counts : int array; gz_symbols : int array }

let gzip_build_huff lengths =
  let counts = Array.make 16 0 in
  Array.iter (fun l -> counts.(l) <- counts.(l) + 1) lengths;
  counts.(0) <- 0;
  let offsets = Array.make 16 0 in
  for len = 1 to 14 do
    offsets.(len + 1) <- offsets.(len) + counts.(len)
  done;
  let total = Array.fold_left ( + ) 0 counts in
  let symbols = Array.make total 0 in
  Array.iteri
    (fun sym l ->
      if l <> 0 then begin
        symbols.(offsets.(l)) <- sym;
        offsets.(l) <- offsets.(l) + 1
      end)
    lengths;
  { gz_counts = counts; gz_symbols = symbols }

let gzip_fixed_lit =
  gzip_build_huff
    (Array.init 288 (fun i ->
         if i < 144 then 8
         else if i < 256 then 9
         else if i < 280 then 7
         else 8))

let gzip_fixed_dist = gzip_build_huff (Array.make 30 5)

let gzip_length_bases =
  [|
    3; 4; 5; 6; 7; 8; 9; 10; 11; 13; 15; 17; 19; 23; 27; 31; 35;
    43; 51; 59; 67; 83; 99; 115; 131; 163; 195; 227; 258;
  |]

let gzip_length_extra =
  [|
    0; 0; 0; 0; 0; 0; 0; 0; 1; 1; 1; 1; 2; 2; 2; 2; 3; 3; 3; 3;
    4; 4; 4; 4; 5; 5; 5; 5; 0;
  |]

let gzip_dist_bases =
  [|
    1; 2; 3; 4; 5; 7; 9; 13; 17; 25; 33; 49; 65; 97; 129; 193;
    257; 385; 513; 769; 1025; 1537; 2049; 3073; 4097; 6145; 8193;
    12289; 16385; 24577;
  |]

let gzip_dist_extra =
  [|
    0; 0; 0; 0; 1; 1; 2; 2; 3; 3; 4; 4; 5; 5; 6; 6; 7; 7; 8; 8;
    9; 9; 10; 10; 11; 11; 12; 12; 13; 13;
  |]

exception Gzip_error of string

(* Inflate one raw DEFLATE stream starting at byte [start];
   returns (output, first byte after the stream, byte-aligned). *)
let gzip_inflate_raw data start =
  let n = String.length data in
  let byte_pos = ref start in
  let bit_buf = ref 0 in
  let bit_cnt = ref 0 in
  let out = Buffer.create 4096 in
  let fail message = raise (Gzip_error message) in
  let bits count =
    while !bit_cnt < count do
      if !byte_pos >= n then fail "truncated compressed stream";
      bit_buf :=
        !bit_buf lor (Char.code data.[!byte_pos] lsl !bit_cnt);
      incr byte_pos;
      bit_cnt := !bit_cnt + 8
    done;
    let value = !bit_buf land ((1 lsl count) - 1) in
    bit_buf := !bit_buf lsr count;
    bit_cnt := !bit_cnt - count;
    value
  in
  let decode huff =
    let code = ref 0 in
    let first = ref 0 in
    let index = ref 0 in
    let rec go len =
      if len > 15 then fail "invalid huffman code";
      code := (!code lsl 1) lor bits 1;
      let count = huff.gz_counts.(len) in
      if !code - !first < count then
        huff.gz_symbols.(!index + (!code - !first))
      else begin
        index := !index + count;
        first := (!first + count) lsl 1;
        go (len + 1)
      end
    in
    go 1
  in
  let rec blocks () =
    let final = bits 1 = 1 in
    let block_type = bits 2 in
    (match block_type with
    | 0 ->
        (* stored: align to byte boundary *)
        bit_buf := 0;
        bit_cnt := 0;
        if !byte_pos + 4 > n then fail "truncated stored block";
        let length =
          Char.code data.[!byte_pos]
          lor (Char.code data.[!byte_pos + 1] lsl 8)
        in
        let complement =
          Char.code data.[!byte_pos + 2]
          lor (Char.code data.[!byte_pos + 3] lsl 8)
        in
        if length lxor 0xffff <> complement then
          fail "invalid stored block length";
        byte_pos := !byte_pos + 4;
        if !byte_pos + length > n then fail "truncated stored block";
        Buffer.add_substring out data !byte_pos length;
        byte_pos := !byte_pos + length
    | 1 -> compressed gzip_fixed_lit gzip_fixed_dist
    | 2 ->
        let hlit = bits 5 + 257 in
        let hdist = bits 5 + 1 in
        let hclen = bits 4 + 4 in
        let order =
          [| 16; 17; 18; 0; 8; 7; 9; 6; 10; 5; 11; 4; 12; 3; 13; 2; 14; 1; 15 |]
        in
        let code_lengths = Array.make 19 0 in
        for i = 0 to hclen - 1 do
          code_lengths.(order.(i)) <- bits 3
        done;
        let code_huff = gzip_build_huff code_lengths in
        let lengths = Array.make (hlit + hdist) 0 in
        let i = ref 0 in
        while !i < hlit + hdist do
          let symbol = decode code_huff in
          if symbol < 16 then begin
            lengths.(!i) <- symbol;
            incr i
          end
          else if symbol = 16 then begin
            if !i = 0 then fail "repeat with no previous length";
            let previous = lengths.(!i - 1) in
            let repeat = 3 + bits 2 in
            for _ = 1 to repeat do
              if !i >= hlit + hdist then fail "code lengths overrun";
              lengths.(!i) <- previous;
              incr i
            done
          end
          else if symbol = 17 then begin
            let repeat = 3 + bits 3 in
            i := !i + repeat;
            if !i > hlit + hdist then fail "code lengths overrun"
          end
          else begin
            let repeat = 11 + bits 7 in
            i := !i + repeat;
            if !i > hlit + hdist then fail "code lengths overrun"
          end
        done;
        let lit =
          gzip_build_huff (Array.sub lengths 0 hlit)
        in
        let dist =
          gzip_build_huff (Array.sub lengths hlit hdist)
        in
        compressed lit dist
    | _ -> fail "invalid deflate block type");
    if not final then blocks ()
  and compressed lit dist =
    let rec go () =
      let symbol = decode lit in
      if symbol < 256 then begin
        Buffer.add_char out (Char.chr symbol);
        go ()
      end
      else if symbol = 256 then ()
      else if symbol <= 285 then begin
        let index = symbol - 257 in
        let length =
          gzip_length_bases.(index)
          + bits gzip_length_extra.(index)
        in
        let dist_symbol = decode dist in
        if dist_symbol > 29 then fail "invalid distance code";
        let distance =
          gzip_dist_bases.(dist_symbol)
          + bits gzip_dist_extra.(dist_symbol)
        in
        let produced = Buffer.length out in
        if distance > produced then fail "distance too far back";
        for j = 0 to length - 1 do
          Buffer.add_char out
            (Buffer.nth out (produced - distance + j))
        done;
        go ()
      end
      else fail "invalid literal/length code"
    in
    go ()
  in
  blocks ();
  (* stream ends mid-byte: next member/trailer is byte-aligned *)
  let consumed = !byte_pos - (!bit_cnt / 8) in
  (Buffer.contents out, consumed)

let gzip_decompress data =
  let n = String.length data in
  let out = Buffer.create 4096 in
  let pos = ref 0 in
  try
    while !pos < n do
      if
        !pos + 18 > n
        || Char.code data.[!pos] <> 0x1f
        || Char.code data.[!pos + 1] <> 0x8b
      then raise (Gzip_error "invalid gzip header");
      if Char.code data.[!pos + 2] <> 8 then
        raise (Gzip_error "unsupported gzip compression method");
      let flags = Char.code data.[!pos + 3] in
      if flags land 0xe0 <> 0 then
        raise (Gzip_error "invalid gzip flags");
      let p = ref (!pos + 10) in
      if flags land 0x04 <> 0 then begin
        if !p + 2 > n then raise (Gzip_error "truncated gzip header");
        let extra =
          Char.code data.[!p] lor (Char.code data.[!p + 1] lsl 8)
        in
        p := !p + 2 + extra
      end;
      let skip_zero_terminated () =
        while !p < n && data.[!p] <> '\x00' do
          incr p
        done;
        incr p
      in
      if flags land 0x08 <> 0 then skip_zero_terminated ();
      if flags land 0x10 <> 0 then skip_zero_terminated ();
      if flags land 0x02 <> 0 then p := !p + 2;
      if !p > n then raise (Gzip_error "truncated gzip header");
      let member, consumed = gzip_inflate_raw data !p in
      if consumed + 8 > n then
        raise (Gzip_error "truncated gzip trailer");
      let read_u32 offset =
        Char.code data.[offset]
        lor (Char.code data.[offset + 1] lsl 8)
        lor (Char.code data.[offset + 2] lsl 16)
        lor (Char.code data.[offset + 3] lsl 24)
      in
      if read_u32 consumed <> gzip_crc32 member then
        raise (Gzip_error "gzip CRC32 mismatch");
      if read_u32 (consumed + 4) <> String.length member land 0xffffffff
      then raise (Gzip_error "gzip size mismatch");
      Buffer.add_string out member;
      pos := consumed + 8
    done;
    Ok (Buffer.contents out)
  with Gzip_error message -> Error message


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
  else
    let length =
      (Char.code framed.[1] lsl 24)
      lor (Char.code framed.[2] lsl 16)
      lor (Char.code framed.[3] lsl 8)
      lor Char.code framed.[4]
    in
    if String.length framed < 5 + length then
      Error (thread_config_parse_error "truncated gRPC frame")
    else
      let payload = String.sub framed 5 length in
      match framed.[0] with
      | '\x00' -> Ok payload
      | '\x01' -> (
          (* compressed-flag: gzip is the encoding tonic negotiates
             when compression is enabled *)
          match gzip_decompress payload with
          | Ok decompressed -> Ok decompressed
          | Error message ->
              Error
                (thread_config_parse_error
                   ("failed to decompress gRPC frame: " ^ message)))
      | _ ->
          Error
            (thread_config_parse_error
               "invalid gRPC compression flag")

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
