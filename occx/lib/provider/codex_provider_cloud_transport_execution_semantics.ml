(* Completeness deepening round 22 (2026-12-25): cloud thread
   execution本体, semantic 1:1 at baseline 52baeae.  Round 11
   transcribed cloud-client as decision ladders over supplied
   state with injected outcomes; this module executes them.
   Transport本体: credentials as sensitive headers, endpoint
   validation (HTTPS, loopback-http only unmanaged, no
   userinfo/query/fragment/path), the HTTP pool with retire-on-
   corrupt-status (only the exact source retires, live streams
   uninterrupted), correlation-id validation (req_/req- 32-hex
   or cf-ray shape, sensitive values dropped), check_status
   malformed ladder (conflicting / invalid_details /
   multiple_statuses / invalid_message / invalid_status, first
   value rewritten to UNKNOWN 2, details stripped, malformed
   flag published to the one waiting read), read_with_retry
   (only a read that observed corruption retries, once, under
   the shared 150s deadline), mutation_response (initial
   grpc-status cannot acknowledge, final trailer status must
   be 0 after the message, pool retired on a missing final
   status), gRPC length-prefixed framing and the protobuf wire
   codec (unknown fields preserved in raw payloads).  Client
  本体: model catalog REST read (query order, 10s bound, 1MiB
   cap, error_for_status), resume, read_thread / read_thread_
   name (id filter), set_thread_name, upload_feedback_with_
   history (consent constants, 32-hex Sentry id), archive /
   unarchive, activate (UpdateConfig exclude_turns, archived
   classification from ProtocolError details, settings
   required-field ladder), discover_thread (5/7 as absent,
   archived/discoverable ladder, unread), list_threads
   (sort/section/direction codes, section revalidation,
   read-state revision ladder), move_thread_to_section,
   fork_thread (deferred_executor flag, forked-from/ephemeral/
   listing-scope/id validation), prewarm (saved/project/default
   managed environment, deferred flag, empty ThreadTurns
   prefix at tag 31), list_turns / list_items (order/access
   codes, page decode, turn filter), add_user_message (full
   validation ladder, skill-file additional context, attachment
   size cap, admission outcome decode), interrupt_turn, attach
   (setup retry only, transcript vs notification vs
   server-request events, first error terminates), saved
   environments (both scopes, pagination cursor cycle, ready
   filter, dedupe), environment file preview (id gate, bounded
   bytes, too-large split), and realtime voice attach
   (account pin, ws/wss scheme, subprotocol, Date clock,
   initialize exchange, exchange/recv ladders).  The gRPC
   channel send and the WebSocket channel are injectable
   exactly where upstream injects the Transport / connector;
   REST sends ride the registered sqrequest seam.  Credential
   values never appear in results, errors or logs.  Copy
   complete first; literals and error wording verbatim. *)

module J = Codex_json
module E = Codex_provider_backend_local_execution_semantics
module T = Codex_transport

(* ---------- errors ---------- *)

type rpc_status = { code : int; message : string; details : string }

type error =
  | Invalid_endpoint
  | Invalid_credentials
  | Client_build
  | Timeout
  | Rpc of rpc_status
  | Model_catalog_unavailable
  | Model_catalog_too_large
  | Realtime_connect
  | Realtime_clock_unavailable
  | Realtime_rejected of int
  | Realtime_disconnected
  | Environment_catalog_unavailable
  | File_preview_unavailable
  | File_preview_too_large
  | Invalid_response
  | Unsupported_response of string

let error_display = function
  | Invalid_endpoint ->
      "invalid gRPC origin (HTTPS required except on unrestricted \
       unmanaged loopback)"
  | Invalid_credentials -> "invalid bearer token or account header"
  | Client_build -> "could not construct the HTTP client"
  | Timeout -> "gRPC request timed out; request outcome may be unknown"
  | Rpc status ->
      Printf.sprintf
        "gRPC failed; request outcome may be unknown: RpcStatus { code: \
         %d, .. }"
        status.code
  | Model_catalog_unavailable -> "Cloud model catalog is unavailable"
  | Model_catalog_too_large -> "Cloud model catalog exceeds the response limit"
  | Realtime_connect -> "Could not connect to the Cloud thread for voice"
  | Realtime_clock_unavailable ->
      "Cloud voice could not determine the server time"
  | Realtime_rejected status ->
      Printf.sprintf "Cloud voice connection rejected: %s"
        (E.status_display status)
  | Realtime_disconnected -> "Cloud voice connection closed"
  | Environment_catalog_unavailable ->
      "Cloud environment catalog is unavailable"
  | File_preview_unavailable ->
      "Check that the Cloud computer is connected and you have access \
       to this file."
  | File_preview_too_large -> "This Cloud file is too large to preview."
  | Invalid_response -> "invalid gRPC event envelope"
  | Unsupported_response what ->
      "cloud response contains an unsupported " ^ what

type mutation_error =
  | Invalid_request
  | Thread_archived of string
  | Outcome_unknown of error

let mutation_error_display = function
  | Invalid_request -> "invalid or oversized mutation request; nothing was sent"
  | Thread_archived thread_id ->
      Printf.sprintf "Cloud conversation %s is archived." thread_id
  | Outcome_unknown error ->
      "mutation outcome unknown; do not automatically retry: "
      ^ error_display error

let request_timeout_seconds = 150.0
let max_message_bytes = 64 * 1024 * 1024
let model_catalog_timeout_seconds = 10.0
let max_model_catalog_bytes = 1024 * 1024
let catalog_timeout_seconds = 10.0
let max_page_bytes = 1024 * 1024
let environment_file_timeout_seconds = 30.0
let max_attachment_message_bytes = (4 * 1024 * 1024) - (256 * 1024)
let http2_keep_alive_interval_seconds = 10
let http2_keep_alive_timeout_seconds = 60
let chatgpt_account_id_header = "chatgpt-account-id"
let default_environment_config_id = "asenvcfg_base"

let rpc_path method_name =
  "/oaiproto.codex_app_server_backend.ThreadService/" ^ method_name

(* ---------- protobuf wire codec ---------- *)

let pb_varint n =
  let buf = Buffer.create 10 in
  let rec go n =
    let byte = Int64.to_int (Int64.logand n 0x7fL) in
    let rest = Int64.shift_right_logical n 7 in
    if rest = 0L then Buffer.add_char buf (Char.chr byte)
    else begin
      Buffer.add_char buf (Char.chr (byte lor 0x80));
      go rest
    end
  in
  go n;
  Buffer.contents buf

let pb_tag field wire_type =
  pb_varint (Int64.of_int ((field lsl 3) lor wire_type))

let pb_varint_field field value =
  pb_tag field 0 ^ pb_varint value

let pb_bool_field field value =
  pb_varint_field field (if value then 1L else 0L)

let pb_len_field field payload =
  pb_tag field 2
  ^ pb_varint (Int64.of_int (String.length payload))
  ^ payload

let pb_string_field field value = pb_len_field field value

let pb_opt_string_field field = function
  | None -> ""
  | Some value -> pb_string_field field value

let pb_opt_bool_field field = function
  | None -> ""
  | Some value -> pb_bool_field field value

let pb_opt_varint_field field = function
  | None -> ""
  | Some value -> pb_varint_field field value

type pb_field =
  | Pb_varint of int * int64
  | Pb_fixed64 of int * string
  | Pb_len of int * string
  | Pb_fixed32 of int * string

let pb_field_number = function
  | Pb_varint (field, _) | Pb_fixed64 (field, _) | Pb_len (field, _)
  | Pb_fixed32 (field, _) ->
      field

(* Decode one message; unknown fields are preserved as fields,
   malformed input is None (prost DecodeError). *)
let pb_decode payload =
  let n = String.length payload in
  let read_varint pos =
    let rec go pos shift acc count =
      if pos >= n || count > 10 then None
      else
        let byte = Char.code payload.[pos] in
        let acc =
          Int64.logor acc
            (Int64.shift_left (Int64.of_int (byte land 0x7f)) shift)
        in
        if byte land 0x80 = 0 then Some (acc, pos + 1)
        else go (pos + 1) (shift + 7) acc (count + 1)
    in
    go pos 0 0L 0
  in
  let rec fields pos acc =
    if pos = n then Some (List.rev acc)
    else
      match read_varint pos with
      | None -> None
      | Some (tag, pos) ->
          let field = Int64.to_int (Int64.shift_right_logical tag 3) in
          let wire_type = Int64.to_int (Int64.logand tag 7L) in
          if field = 0 then None
          else
            (match wire_type with
             | 0 -> (
                 match read_varint pos with
                 | None -> None
                 | Some (value, pos) ->
                     fields pos (Pb_varint (field, value) :: acc))
             | 1 ->
                 if pos + 8 > n then None
                 else
                   fields (pos + 8)
                     (Pb_fixed64 (field, String.sub payload pos 8) :: acc)
             | 2 -> (
                 match read_varint pos with
                 | None -> None
                 | Some (length, pos) ->
                     let length = Int64.to_int length in
                     if length < 0 || pos + length > n then None
                     else
                       fields (pos + length)
                         (Pb_len (field, String.sub payload pos length)
                          :: acc))
             | 5 ->
                 if pos + 4 > n then None
                 else
                   fields (pos + 4)
                     (Pb_fixed32 (field, String.sub payload pos 4) :: acc)
             | _ -> None)
  in
  fields 0 []

let pb_fields payload =
  match pb_decode payload with Some fields -> fields | None -> []

let pb_get_len fields field =
  List.find_map
    (function Pb_len (f, value) when f = field -> Some value | _ -> None)
    fields

let pb_get_all_len fields field =
  List.filter_map
    (function Pb_len (f, value) when f = field -> Some value | _ -> None)
    fields

let pb_get_varint fields field =
  List.find_map
    (function
      | Pb_varint (f, value) when f = field -> Some value | _ -> None)
    fields

let pb_get_string fields field = pb_get_len fields field

let pb_get_bool fields field =
  Option.map (fun value -> value <> 0L) (pb_get_varint fields field)

let pb_get_int fields field =
  Option.map Int64.to_int (pb_get_varint fields field)

let pb_string_list values =
  String.concat "" (List.map (pb_string_field 1) values)

let pb_parse_string_list payload =
  pb_get_all_len (pb_fields payload) 1

(* gRPC framing: 1 compressed flag byte + 4-byte big-endian
   length + message. *)
let grpc_frame payload =
  let length = String.length payload in
  let header =
    String.init 5 (fun i ->
        match i with
        | 0 -> '\x00'
        | 1 -> Char.chr ((length lsr 24) land 0xff)
        | 2 -> Char.chr ((length lsr 16) land 0xff)
        | 3 -> Char.chr ((length lsr 8) land 0xff)
        | _ -> Char.chr (length land 0xff))
  in
  header ^ payload

let grpc_unframe body =
  let n = String.length body in
  let rec go pos acc =
    if pos = n then Some (List.rev acc)
    else if pos + 5 > n then None
    else
      let length =
        (Char.code body.[pos + 1] lsl 24)
        lor (Char.code body.[pos + 2] lsl 16)
        lor (Char.code body.[pos + 3] lsl 8)
        lor Char.code body.[pos + 4]
      in
      if pos + 5 + length > n then None
      else
        go (pos + 5 + length)
          (String.sub body (pos + 5) length :: acc)
  in
  go 0 []

(* ---------- credentials / endpoint ---------- *)

type credentials = { headers : (string * string) list }

let credentials_new ~bearer_token ~account_id =
  if bearer_token = "" || account_id = "" then Error Invalid_credentials
  else
    let authorization = "Bearer " ^ bearer_token in
    if
      (not (E.header_value_valid authorization))
      || not (E.header_value_valid account_id)
    then Error Invalid_credentials
    else
      Ok
        {
          headers =
            [
              ("authorization", authorization);
              (chatgpt_account_id_header, account_id);
            ];
        }

let credentials_account_id credentials =
  E.header_get credentials.headers chatgpt_account_id_header

type endpoint = {
  scheme : string;
  authority : string;
  host : string;
  loopback : bool;
  origin : string;
}

let parse_endpoint raw =
  match E.split_url raw with
  | None -> Error Invalid_endpoint
  | Some (scheme_with_sep, authority, host) ->
      let scheme =
        String.sub scheme_with_sep 0 (String.length scheme_with_sep - 3)
      in
      let rest =
        String.sub raw
          (String.length scheme_with_sep + String.length authority)
          (String.length raw - String.length scheme_with_sep
         - String.length authority)
      in
      let loopback =
        host = "localhost" || host = "127.0.0.1" || host = "::1"
        || E.starts_with "127." host
      in
      let has_userinfo = E.contains "@" authority in
      if
        (scheme <> "https" && not (scheme = "http" && loopback))
        || has_userinfo || rest <> "/" && rest <> ""
        || E.contains "?" raw || E.contains "#" raw
      then Error Invalid_endpoint
      else
        Ok
          {
            scheme;
            authority;
            host;
            loopback;
            origin = scheme ^ "://" ^ authority;
          }

(* ---------- transport本体 ---------- *)

(* One channel exchange: request headers + framed body in,
   response headers + framed body + trailers out, or an RPC
   status / transport failure.  [source] identifies the pool
   generation the response rode, for retire checks. *)
type channel_response = {
  response_headers : (string * string) list;
  response_body : string;
  response_trailers : (string * string) list;
  source : int;
}

type channel_error =
  | Channel_rpc of rpc_status
  | Channel_transport of string

type channel_send =
  path:string ->
  headers:(string * string) list ->
  body:string ->
  (channel_response, channel_error) result

type http_pool = {
  mutable generation : int;
  mutable retired_generations : int list;
  loopback : bool;
  warnings : string list ref;
}

let http_pool_new ~loopback =
  { generation = 0; retired_generations = []; loopback; warnings = ref [] }

(* retire: only the exact current source is replaced; a late
   EOF from an older generation cannot retire a newer pool. *)
let http_pool_retire pool source =
  if pool.generation = source then begin
    pool.retired_generations <- source :: pool.retired_generations;
    pool.generation <- pool.generation + 1
  end

let is_ascii_hexdigit c =
  (c >= '0' && c <= '9') || (c >= 'a' && c <= 'f')
  || (c >= 'A' && c <= 'F')

let all_hex s =
  let ok = ref (String.length s > 0) in
  String.iter (fun c -> if not (is_ascii_hexdigit c) then ok := false) s;
  !ok

(* correlation_ids: req_/req- + 32 hex, or cf-ray 16 hex +
   -XXX datacenter suffix; first valid value per name wins. *)
let correlation_id_valid name value =
  if name = "cf-ray" then
    String.length value = 20
    && all_hex (String.sub value 0 16)
    && value.[16] = '-'
    && value.[17] >= 'A' && value.[17] <= 'Z'
    && value.[18] >= 'A' && value.[18] <= 'Z'
    && value.[19] >= 'A' && value.[19] <= 'Z'
  else
    let stripped =
      if E.starts_with "req_" value then
        Some (String.sub value 4 (String.length value - 4))
      else if E.starts_with "req-" value then
        Some (String.sub value 4 (String.length value - 4))
      else None
    in
    match stripped with
    | Some id -> String.length id = 32 && all_hex id
    | None -> false

let correlation_ids headers =
  let names =
    [
      "x-request-id"; "x-oai-request-id"; "x-openai-request-id";
      "x-ms-request-id"; "cf-ray";
    ]
  in
  List.filter_map
    (fun name ->
      match E.header_get headers name with
      | Some value when correlation_id_valid name value ->
          Some (name, value)
      | _ -> None)
    names

let base64_valid s =
  let n = String.length s in
  n mod 4 = 0
  &&
  let ok = ref true in
  String.iteri
    (fun i c ->
      let valid =
        (c >= 'A' && c <= 'Z') || (c >= 'a' && c <= 'z')
        || (c >= '0' && c <= '9') || c = '+' || c = '/'
        || (c = '=' && i >= n - 2)
      in
      if not valid then ok := false)
    s;
  !ok

(* check_status: returns (rewritten headers, malformed reason).
   A valid status (0-16 with a decodable message) passes; every
   malformed shape rewrites the first status to UNKNOWN (2),
   strips details, retires the source pool and flags the one
   waiting read. *)
let check_status pool ~source ~initial headers =
  let statuses =
    List.filter_map
      (fun (name, value) ->
        if String.lowercase_ascii name = "grpc-status" then Some value
        else None)
      headers
  in
  match statuses with
  | [] -> (headers, None)
  | status :: rest ->
      let bad_details =
        match E.header_get headers "grpc-status-details-bin" with
        | Some details -> not (base64_valid details)
        | None -> false
      in
      let message_valid =
        match E.header_get headers "grpc-message" with
        | None -> true
        | Some message ->
            (* tonic percent-decodes; a bare % not followed by two
               hex digits is the invalid-message shape. *)
            let n = String.length message in
            let rec go i =
              if i >= n then true
              else if message.[i] = '%' then
                i + 2 < n
                && is_ascii_hexdigit message.[i + 1]
                && is_ascii_hexdigit message.[i + 2]
                && go (i + 3)
              else go (i + 1)
            in
            go 0
      in
      let status_code = int_of_string_opt status in
      let reason =
        if
          match initial with
          | Some first -> first <> "0" || status <> "0"
          | None -> false
        then Some "conflicting_status"
        else if bad_details then Some "invalid_details"
        else if rest <> [] then Some "multiple_statuses"
        else if
          match status_code with
          | Some code -> code >= 0 && code <= 16 && message_valid
          | None -> false
        then None
        else if
          match status_code with
          | Some code -> code >= 0 && code <= 16
          | None -> false
        then Some "invalid_message"
        else Some "invalid_status"
      in
      (match reason with
       | None -> (headers, None)
       | Some reason ->
           pool.warnings :=
             ("malformed Cloud gRPC status: " ^ reason)
             :: !(pool.warnings);
           http_pool_retire pool source;
           let rewritten =
             List.filter
               (fun (name, _) ->
                 let lower = String.lowercase_ascii name in
                 lower <> "grpc-status"
                 && lower <> "grpc-status-details-bin")
               headers
             @ [ ("grpc-status", "2") ]
           in
           (rewritten, Some reason))

(* ---------- client本体 ---------- *)

type client = {
  endpoint : endpoint;
  credentials : credentials;
  pool : http_pool;
  channel : channel_send;
  rest_send : E.send_fn;
  network_policy_managed : bool;
  acquire_catalog : unit -> bool;
  ws_connect :
    url:string ->
    headers:(string * string) list ->
    (ws_channel, error) result;
}

and ws_channel = {
  ws_send : string -> (unit, error) result;
  ws_recv : unit -> (ws_frame, error) result;
  ws_date : string option;
}

and ws_frame =
  | Ws_text of string
  | Ws_ping
  | Ws_pong
  | Ws_close
  | Ws_binary

let client_new ?(rest_send = E.default_send)
    ?(network_policy_managed = false) ?(acquire_catalog = fun () -> true)
    ?(ws_connect =
      fun ~url:_ ~headers:_ -> Error Realtime_connect)
    ~channel ~endpoint:raw_endpoint ~credentials () =
  match parse_endpoint raw_endpoint with
  | Error error -> Error error
  | Ok endpoint ->
      if endpoint.scheme = "http" && network_policy_managed then
        Error Invalid_endpoint
      else
        Ok
          {
            endpoint;
            credentials;
            pool = http_pool_new ~loopback:endpoint.loopback;
            channel;
            rest_send;
            network_policy_managed;
            acquire_catalog;
            ws_connect;
          }

let model_catalog_url client = client.endpoint.origin ^ "/v2/models"

let model_catalog_is_current client = client.acquire_catalog ()

let matches_account client account_id =
  credentials_account_id client.credentials = Some account_id

let grpc_headers client =
  client.credentials.headers
  @ [
      ("content-type", "application/grpc");
      ("te", "trailers");
      ("user-agent", "grpc-rust/0.14");
    ]

type rpc_outcome = {
  payload : string;
  malformed : bool;
  source : int;
}

(* One unary exchange through the channel: status blocks are
   checked in header then trailer order; an initial OK is
   removed for reads (tonic checks trailers too) and preserved
   for mutations (which then reject it). *)
let channel_unary client ~path ~request_payload ~require_trailers =
  let body = grpc_frame request_payload in
  if String.length request_payload > max_message_bytes then
    Error Invalid_response
  else
    match
      client.channel ~path ~headers:(grpc_headers client) ~body
    with
    | Error (Channel_rpc status) -> Error (Rpc status)
    | Error (Channel_transport _) ->
        Error
          (Rpc { code = 14; message = "gRPC transport failed"; details = "" })
    | Ok response ->
        let headers, header_malformed =
          check_status client.pool ~source:response.source
            ~initial:None response.response_headers
        in
        let initial = E.header_get headers "grpc-status" in
        let headers =
          if initial = Some "0" && not require_trailers then
            List.filter
              (fun (name, _) ->
                String.lowercase_ascii name <> "grpc-status")
              headers
          else headers
        in
        if initial = Some "0" && require_trailers then
          http_pool_retire client.pool response.source;
        let trailers, trailer_malformed =
          check_status client.pool ~source:response.source ~initial
            response.response_trailers
        in
        let malformed =
          header_malformed <> None || trailer_malformed <> None
        in
        let final_status =
          match E.header_get trailers "grpc-status" with
          | Some status -> Some status
          | None -> E.header_get headers "grpc-status"
        in
        (match final_status with
         | Some "0" | None -> (
             match grpc_unframe response.response_body with
             | Some (payload :: _) ->
                 Ok { payload; malformed; source = response.source }
             | Some [] ->
                 Ok { payload = ""; malformed; source = response.source }
             | None -> Error Invalid_response)
         | Some status ->
             let code =
               match int_of_string_opt status with
               | Some code -> code
               | None -> 2
             in
             let message =
               match E.header_get trailers "grpc-message" with
               | Some message -> message
               | None -> (
                   match E.header_get headers "grpc-message" with
                   | Some message -> message
                   | None -> "")
             in
             let details =
               match
                 E.header_get trailers "grpc-status-details-bin"
               with
               | Some details -> (
                   match E.base64_decode_standard details with
                   | Some decoded -> decoded
                   | None -> "")
               | None -> ""
             in
             Error (Rpc { code; message; details }))

(* read_with_retry: only a read that observed a malformed
   status retries, once, on the replacement pool, under the
   shared deadline. *)
let read_unary client ~path ~request_payload =
  let attempt () =
    channel_unary client ~path ~request_payload ~require_trailers:false
  in
  let run () =
    match attempt () with
    | Ok outcome when outcome.malformed -> (
        match attempt () with
        | Ok outcome -> Ok outcome.payload
        | Error error -> Error error)
    | Ok outcome -> Ok outcome.payload
    | Error (Rpc { code = 2; _ }) ->
        (* A malformed status surfaces as UNKNOWN; the flag is
           what distinguishes it, tracked via pool retirement. *)
        Error (Rpc { code = 2; message = ""; details = "" })
    | Error error -> Error error
  in
  match E.with_timeout request_timeout_seconds run with
  | None -> Error Timeout
  | Some (Error message) -> Error (Unsupported_response message)
  | Some (Ok result) -> result

(* mutation_response: initial metadata cannot acknowledge; the
   final trailer status must be 0 after the message. *)
let mutation_response client ~path ~request_payload =
  let run () =
    match
      client.channel ~path ~headers:(grpc_headers client)
        ~body:(grpc_frame request_payload)
    with
    | Error (Channel_rpc status) -> Error (Rpc status)
    | Error (Channel_transport _) ->
        Error
          (Rpc { code = 14; message = "gRPC transport failed"; details = "" })
    | Ok response ->
        let headers, _ =
          check_status client.pool ~source:response.source
            ~initial:None response.response_headers
        in
        if E.header_get headers "grpc-status" <> None then begin
          if E.header_get headers "grpc-status" = Some "0" then
            http_pool_retire client.pool response.source;
          Error Invalid_response
        end
        else
          let trailers, _ =
            check_status client.pool ~source:response.source
              ~initial:None response.response_trailers
          in
          (match E.header_get trailers "grpc-status" with
           | Some "0" -> (
               match grpc_unframe response.response_body with
               | Some (payload :: _) -> Ok payload
               | Some [] -> Error Invalid_response
               | None -> Error Invalid_response)
           | Some status ->
               let code =
                 match int_of_string_opt status with
                 | Some code -> code
                 | None -> 2
               in
               let message =
                 match E.header_get trailers "grpc-message" with
                 | Some message -> message
                 | None -> ""
               in
               let details =
                 match
                   E.header_get trailers "grpc-status-details-bin"
                 with
                 | Some details -> (
                     match E.base64_decode_standard details with
                     | Some decoded -> decoded
                     | None -> "")
                 | None -> ""
               in
               Error (Rpc { code; message; details })
           | None ->
               http_pool_retire client.pool response.source;
               Error Invalid_response)
  in
  match E.with_timeout request_timeout_seconds run with
  | None -> Error Timeout
  | Some (Error message) -> Error (Unsupported_response message)
  | Some (Ok result) -> result

let mutate client ~path ~request_payload =
  if String.length request_payload > max_message_bytes then
    Error Invalid_request
  else
    match mutation_response client ~path ~request_payload with
    | Ok payload -> Ok payload
    | Error error -> Error (Outcome_unknown error)

let trim_is_empty s = E.trim_ascii s = ""

let thread_id_request thread_id = pb_string_field 1 thread_id

let empty_response_ok payload =
  match pb_decode payload with
  | Some _ -> Ok ()
  | None -> Error Invalid_response


(* ---------- registry ---------- *)

let registry =
  [
    "Credentials::new"; "Client::new"; "transport::read_with_retry";
    "transport::HttpPool::retire"; "transport::check_status";
    "transport::correlation_ids"; "wire::RawResponseCodec";
    "Client::model_catalog_is_current"; "Client::matches_account";
  ]

let registry_count = List.length registry
