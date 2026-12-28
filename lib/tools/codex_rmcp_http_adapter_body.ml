(* RMCP streamable-HTTP adapter + same-origin redirect +
   WWW-Authenticate bodies (tools side).  Transcription
   only: no HTTP request is made and no credential value
   is represented, only presence (hard rule to
   2026-12-24 07:36 CST).

   Upstream, by section:
   1. rmcp-client/src/http_client_adapter.rs -- adapter
      error shapes, handshake state, post_message_inner
      header/body preparation order, status classification
      (session expiry, auth required, insufficient scope,
      accepted, reply acknowledgement, transient/task-poll
      and discovery rejection handling), legacy discovery
      fallback translation, get_stream/delete_session,
      body preview, rejection classification, redirect
      policy, collect_body cap, SSE event size limit.
   2. rmcp-client/src/http_client_redirect.rs --
      SameOriginRedirectHttpClient hop validation, method/
      body rewrite, header retention, referer rebuild,
      shared deadline, redirect limit.
   3. rmcp-client/src/www_authenticate.rs -- discovery
      challenge origin pinning and Bearer insufficient-
      scope parsing (RFC 9110/6750 parameter rules).

   ococ reuse (copy-style, unchanged): Codex_json for
   rejection-body inspection; Codex_mcp_rmcp /
   Codex_http_client_tls_body decision shapes are
   mirrored, not linked.  ococ ai_http_runtime /
   http_engine / websocket carry opencode semantics and
   are not reused; no ocaml_opencode_lib link. *)

module Json = Codex_json

let starts_with prefix s =
  let lp = String.length prefix in
  String.length s >= lp && String.sub s 0 lp = prefix

let contains_substring needle s =
  let ln = String.length needle and ls = String.length s in
  let rec go i =
    i + ln <= ls && (String.sub s i ln = needle || go (i + 1))
  in
  ln = 0 || go 0

let trim s =
  let n = String.length s in
  let is_ws c = c = ' ' || c = '\t' || c = '\n' || c = '\r' in
  let rec lo i = if i < n && is_ws s.[i] then lo (i + 1) else i in
  let rec hi i = if i > 0 && is_ws s.[i - 1] then hi (i - 1) else i in
  let a = lo 0 and b = hi n in
  if b <= a then "" else String.sub s a (b - a)

let eq_ignore_case a b =
  String.lowercase_ascii a = String.lowercase_ascii b

(* ============================================================ *)
(* 1. http_client_adapter.rs                                    *)
(* ============================================================ *)

let event_stream_mime_type = "text/event-stream"
let json_mime_type = "application/json"
let header_session_id = "Mcp-Session-Id"
let non_json_response_body_preview_bytes = 8192
let legacy_http_prevalidation_error_code = -32000
let event_stream_response_timeout_secs = 30
let recovery_cleanup_auth_timeout_secs = 120
let recovery_handshake_cleanup_timeout_secs = 5
let max_mcp_stdio_line_bytes = 8 * 1024 * 1024
let max_event_notification_bytes = 1024 * 1024
let modern_protocol_version = "2026-07-28"
let header_mcp_protocol_version = "mcp-protocol-version"
let buffered_request_id = "buffered-request"

type redirect_mode = Redirect_legacy | Redirect_agent_plugin_v1
  | Redirect_disabled

(* Shared across one handshake including retries. *)
type http_handshake = {
  mutable deadline_ms : int option;
  mutable final_attempt : bool;
  mutable last_error_status : int option;
  mutable modern_version_offered : bool;
}

let http_handshake_create () =
  { deadline_ms = None; final_attempt = false;
    last_error_status = None; modern_version_offered = false }

type adapter_error =
  | Adapter_auth_error of string
  | Adapter_session_expired_404
  | Adapter_http_request of string
  | Adapter_handshake_http_request of string
  | Adapter_request_hook of string
  | Adapter_http_status of {
      status : int; body : string; retryable : bool;
      retry_after_present : bool;
    }
  | Adapter_header of string
  | Adapter_response_too_large of int

let adapter_error_wording = function
  | Adapter_auth_error message -> message
  | Adapter_session_expired_404 ->
      "streamable HTTP session expired with 404 Not Found"
  | Adapter_http_request message -> message
  | Adapter_handshake_http_request message -> message
  | Adapter_request_hook message ->
      "MCP request hook rejected the message: " ^ message
  | Adapter_http_status { status; body; _ } ->
      Printf.sprintf "unexpected server response: HTTP %d: %s" status body
  | Adapter_header message -> "invalid HTTP header: " ^ message
  | Adapter_response_too_large maximum ->
      Printf.sprintf "MCP response body exceeds %d bytes" maximum

(* Header list with insert-replaces semantics (HeaderMap). *)
type header = { header_name : string; header_value : string }

let headers_insert headers name value =
  let kept =
    List.filter (fun h -> not (eq_ignore_case h.header_name name)) headers
  in
  kept @ [ { header_name = name; header_value = value } ]

let headers_get headers name =
  match
    List.find_opt (fun h -> eq_ignore_case h.header_name name) headers
  with
  | Some h -> Some h.header_value
  | None -> None

let headers_contains headers name = headers_get headers name <> None

(* protocol_headers drops values that are not valid UTF-8;
   here values are strings, validity is host-checked and
   recorded per header. *)
let protocol_headers headers =
  List.filter_map
    (fun (h, utf8_valid) ->
      if utf8_valid then Some h else None)
    headers

let response_header headers name = headers_get headers name

let status_is_success status = status >= 200 && status <= 299

let is_streamable_http_content_type content_type =
  starts_with event_stream_mime_type content_type
  || starts_with json_mime_type content_type

(* HeaderName::from_bytes: a non-empty RFC 7230 token.
   build_default_headers skips (continue) any static or
   env header whose name fails this, before the value
   is even looked at. *)
let header_name_valid name =
  name <> ""
  && String.for_all
       (fun c ->
         (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z')
         || (c >= '0' && c <= '9')
         || String.contains "!#$%&'*+-.^_`|~" c)
       name

(* insert_header validates the value as a HeaderValue;
   invalid bytes surface as the mapped client error. *)
let header_value_valid value =
  let rec go i =
    i >= String.length value
    || (let c = value.[i] in
        ((c >= ' ' && c <= '~') || c = '\t') && go (i + 1))
  in
  go 0

let insert_header_checked headers name value =
  if header_value_valid value then Ok (headers_insert headers name value)
  else Error (Adapter_header "failed to parse header value")

(* body_preview: truncate at 8192 bytes on a char
   boundary, then append the truncated byte count. *)
let is_char_boundary s i =
  i <= 0 || i >= String.length s
  || (let c = Char.code s.[i] in c land 0xC0 <> 0x80)

let body_preview body =
  let len = String.length body in
  if len <= non_json_response_body_preview_bytes then body
  else
    let boundary = ref non_json_response_body_preview_bytes in
    while not (is_char_boundary body !boundary) do
      boundary := max 0 (!boundary - 1)
    done;
    String.sub body 0 !boundary
    ^ Printf.sprintf "... (truncated %d bytes)" (len - !boundary)

(* client_jsonrpc_message_fields: requests carry method +
   id, responses id only, the five named notification
   kinds method only (unknown notifications yield neither),
   errors their optional id. *)
type client_message_kind =
  | Message_request of { method_ : string; id : string }
  | Message_response of { id : string }
  | Message_notification of { method_ : string option }
  | Message_error of { id : string option }

let known_notification_methods =
  [ "notifications/cancelled"; "notifications/progress";
    "notifications/initialized"; "notifications/roots/list_changed" ]

let client_jsonrpc_message_fields = function
  | Message_request { method_; id } -> (Some method_, Some id)
  | Message_response { id } -> (None, Some id)
  | Message_notification { method_ } -> (
      match method_ with
      | Some m
        when List.mem m known_notification_methods
             || not (starts_with "notifications/" m) ->
          (Some m, None)
      | _ -> (None, None))
  | Message_error { id } -> (None, id)

(* log_post_message_http_error records only scheme/host/
   path/query-presence plus method/id/session/auth
   presence; the query itself is never logged. *)
type post_error_log = {
  endpoint_scheme : string;
  endpoint_host : string;
  endpoint_path : string;
  endpoint_has_query : bool;
  log_method : string;
  log_request_id : string;
  log_has_session_id : bool;
  log_has_authorization : bool;
}

let post_error_log ~scheme ~host ~path ~has_query ~method_ ~request_id
    ~has_session_id ~has_authorization =
  { endpoint_scheme = (match scheme with Some s -> s | None -> "<invalid>");
    endpoint_host = (match host with Some s -> s | None -> "<invalid>");
    endpoint_path = (match path with Some s -> s | None -> "<invalid>");
    endpoint_has_query = has_query;
    log_method = (match method_ with Some s -> s | None -> "<none>");
    log_request_id =
      (match request_id with Some s -> s | None -> "<none>");
    log_has_session_id = has_session_id;
    log_has_authorization = has_authorization }

let post_error_log_message = "streamable HTTP post_message failed"

(* ---- redirect policy ---- *)

type redirect_policy = Policy_follow | Policy_stop

(* Stop when: mode disabled; agent-assertion header
   present; Authorization uses the AgentAssertion scheme
   (value presence/shape only); modern protocol version
   header; or agent-plugin mode with configured headers
   or any Authorization header. *)
let mcp_redirect_policy mode headers ~has_configured_headers
    ~authorization_is_agent_assertion =
  if
    mode = Redirect_disabled
    || headers_contains headers "x-openai-agent-assertion"
    || authorization_is_agent_assertion
    || headers_get headers header_mcp_protocol_version
       = Some modern_protocol_version
    || (mode = Redirect_agent_plugin_v1
        && (has_configured_headers
            || headers_contains headers "authorization"))
  then Policy_stop
  else Policy_follow

(* ---- post_message preparation ---- *)

let discover_method = "server/discover"

let is_handshake_method method_ =
  match method_ with
  | Some ("initialize" | "notifications/initialized") -> true
  | Some m -> m = discover_method
  | None -> false

(* A cancelled notification naming a registered event
   stream is consumed locally and answered Accepted
   without any HTTP request. *)
type post_preparation =
  | Post_consumed_event_cancellation
  | Post_send of {
      is_discovery : bool;
      is_handshake : bool;
      is_event_stream : bool;
      maximum_response_bytes : int option;
      redirect_policy : redirect_policy;
      use_handshake_trace : bool;
    }

let post_prepare ~method_ ~cancelled_event_stream_registered
    ~uses_modern_protocol ~mode ~headers ~has_configured_headers
    ~authorization_is_agent_assertion =
  if cancelled_event_stream_registered then
    Post_consumed_event_cancellation
  else
    let is_discovery = method_ = Some discover_method in
    let is_event_stream = method_ = Some "events/stream" in
    Post_send
      { is_discovery;
        is_handshake = is_handshake_method method_;
        is_event_stream;
        maximum_response_bytes =
          (if is_event_stream then Some max_event_notification_bytes
           else if is_discovery || uses_modern_protocol then
             Some max_mcp_stdio_line_bytes
           else None);
        redirect_policy =
          (if is_discovery then Policy_stop
           else
             mcp_redirect_policy mode headers ~has_configured_headers
               ~authorization_is_agent_assertion);
        use_handshake_trace =
          is_discovery || method_ = Some "initialize" }

(* Header assembly order: defaults, custom headers extend,
   auth-provider headers, Accept, Content-Type,
   Authorization bearer (presence only), session id, then
   prepared hook header edits last.  Accept joins the two
   mime types with ", ". *)
let post_accept_header_value =
  event_stream_mime_type ^ ", " ^ json_mime_type

type post_header_step =
  | Step_default_headers
  | Step_custom_headers
  | Step_auth_provider_headers
  | Step_accept
  | Step_content_type
  | Step_authorization_bearer
  | Step_session_id
  | Step_prepared_hook_headers

let post_header_steps ~has_auth_token ~has_session_id ~has_prepared =
  [ Step_default_headers; Step_custom_headers;
    Step_auth_provider_headers; Step_accept; Step_content_type ]
  @ (if has_auth_token then [ Step_authorization_bearer ] else [])
  @ (if has_session_id then [ Step_session_id ] else [])
  @ (if has_prepared then [ Step_prepared_hook_headers ] else [])

(* Hook preparation: prepared tool edits attached to the
   request win over the request hook; the hook runs only
   when no prepared edits exist.  A hook failure on
   notifications/initialized also records the rejection
   for the handshake, since rmcp may surface it as a
   retryable channel close. *)
type hook_preparation =
  | Hook_use_prepared_edits
  | Hook_run_request_hook
  | Hook_none

let hook_preparation ~has_prepared_edits ~has_request_hook =
  if has_prepared_edits then Hook_use_prepared_edits
  else if has_request_hook then Hook_run_request_hook
  else Hook_none

let hook_error_records_rejection method_ =
  method_ = Some "notifications/initialized"

(* Handshake last_error_status is cleared before auth and
   I/O for handshake requests only; non-handshake posts
   observe a default handshake snapshot. *)
let handshake_snapshot_for_post handshake ~is_handshake =
  if is_handshake then (
    handshake.last_error_status <- None;
    { handshake with deadline_ms = handshake.deadline_ms })
  else http_handshake_create ()

(* Deadline timeout: with initialize cancellation an
   expired deadline fails as transport-closed and the
   remainder rounds up to whole milliseconds; without
   it the remainder floors at 1ms.  No deadline, no
   timeout. *)
type post_timeout = Timeout_none | Timeout_ms of int
  | Timeout_transport_closed

let post_timeout ~deadline_remaining_ms ~has_initialize_cancellation =
  match deadline_remaining_ms with
  | None -> Timeout_none
  | Some remaining ->
      if has_initialize_cancellation then
        if remaining <= 0 then Timeout_transport_closed
        else Timeout_ms remaining
      else Timeout_ms (max 1 remaining)

let event_stream_headers_timeout_wording =
  "timed out waiting for MCP event stream response headers"

(* ---- post response classification ---- *)

type post_outcome =
  | Outcome_accepted
  | Outcome_json of { session_id : string option }
  | Outcome_sse of { session_id : string option }
  | Outcome_session_expired
  | Outcome_auth_required of string
  | Outcome_insufficient_scope of {
      challenge : string; required_scope : string option;
    }
  | Outcome_reply_acknowledgement_error of int
  | Outcome_http_status_error of adapter_error
  | Outcome_unexpected_content_type of string option
  | Outcome_empty_sse_stream
  | Outcome_unexpected of string

(* Early status gates, in upstream order: record
   handshake error status; register recovery session on
   success; 404 with a session is expiry; 401 with any
   WWW-Authenticate challenge joins all challenges with
   ", " (401 without challenges falls through); 403 with
   an insufficient-scope challenge; 202/204 Accepted;
   a body answering our own reply is an error. *)
let post_early_outcome ~status ~is_handshake ~has_session_id
    ~www_authenticate_challenges ~insufficient_scope ~message_is_reply =
  if status = 404 && has_session_id then Some Outcome_session_expired
  else if status = 401 && www_authenticate_challenges <> [] then
    Some (Outcome_auth_required (String.concat ", " www_authenticate_challenges))
  else if status = 403 then
    match insufficient_scope with
    | Some (challenge, required_scope) ->
        Some (Outcome_insufficient_scope { challenge; required_scope })
    | None -> None
  else if status = 202 || status = 204 then Some Outcome_accepted
  else if message_is_reply then
    Some (Outcome_reply_acknowledgement_error status)
  else (
    ignore is_handshake;
    None)

let reply_acknowledgement_wording status =
  Printf.sprintf "expected acknowledgement for MCP reply, got HTTP %d"
    status

let handshake_records_error_status ~is_handshake ~status =
  is_handshake && not (status_is_success status)

let recovery_registers_session ~status ~has_recovery_allocation
    ~response_session_id =
  status_is_success status && has_recovery_allocation
  && response_session_id <> None

(* Transient statuses and who may retry them. *)
let status_is_transient status =
  List.mem status [ 408; 429; 500; 502; 503; 504 ]

let post_can_retry ~is_handshake ~is_task_poll ~method_ =
  is_handshake || is_task_poll || method_ = Some "tools/list"

let is_task_poll method_ = method_ = Some "tasks/get"

let is_task_request method_ =
  is_task_poll method_ || method_ = Some "tasks/update"

(* Task request failures hide the body behind a fixed
   preview; other failures preview the lossy body. *)
let failure_preview ~task_request body =
  if task_request then "MCP task request failed" else body_preview body

(* Discovery rejection decision for a non-success status
   that was not retried: 5xx only on the final attempt of
   an initial sessionless discovery with a transient
   status; 3xx/401/403/407 during discovery are plain
   HTTP errors; other 4xx reject only sessionless
   discovery. *)
type discovery_rejection =
  | Rejection_plain_http_error
  | Rejection_discovery of bool (* is a discovery rejection *)
  | Rejection_not_discovery

let discovery_rejection ~status ~is_discovery ~sessionless_discovery
    ~initial_discovery ~final_attempt =
  let final_server_error =
    initial_discovery && final_attempt && status >= 500
  in
  if status >= 500 && status <= 599 then
    Rejection_discovery (final_server_error && status_is_transient status)
  else if
    ((status >= 300 && status <= 399)
     || List.mem status [ 401; 403; 407 ])
    && is_discovery
  then Rejection_plain_http_error
  else if status >= 400 && status <= 499 then
    Rejection_discovery sessionless_discovery
  else Rejection_not_discovery

let final_server_error_blocks_retry ~initial_discovery ~final_attempt
    ~status =
  initial_discovery && final_attempt && status >= 500

(* Success content-type dispatch: event-stream, JSON, or
   unexpected; task requests report no content type at
   all, others report "<type>; body: <preview>" with a
   missing type named explicitly. *)
type success_dispatch =
  | Dispatch_sse
  | Dispatch_json
  | Dispatch_unexpected of string option

let success_dispatch ~content_type ~task_request ~body_preview_text =
  match content_type with
  | Some ct when starts_with event_stream_mime_type ct -> Dispatch_sse
  | Some ct when starts_with json_mime_type ct -> Dispatch_json
  | _ when task_request -> Dispatch_unexpected None
  | _ ->
      let ct =
        match content_type with
        | Some ct -> ct
        | None -> "missing-content-type"
      in
      Dispatch_unexpected
        (Some (ct ^ "; body: " ^ body_preview body_preview_text))

(* Discovery over SSE: only unnamed/empty/"message"
   events with non-blank data are considered; the first
   response or error wins; exhaustion is "empty sse
   stream".  Other SSE posts stream through, with event-
   stream requests registering a cancellation slot. *)
let sse_discovery_event_considered ~event_name ~data =
  (match event_name with None | Some "" | Some "message" -> true
   | Some _ -> false)
  && (match data with Some d -> trim d <> "" | None -> false)

let empty_sse_stream_wording = "empty sse stream"

(* ---- rejection classification ---- *)

type http_rejection =
  | Rejection_rpc_error of { code : int; id_present : bool }
  | Rejection_unexpected_rpc
  | Rejection_http

let json_member_present name value = Json.member name value <> None

let looks_like_rpc status value =
  json_member_present "jsonrpc" value
  || json_member_present "result" value
  || json_member_present "method" value
  || (match Json.member "error" value with
      | Some error -> (
          match Json.member "code" error with
          | Some code when Json.is_number code ->
              (* code.as_u64() != Some(status): only a plain
                 integer literal equal to the status is a
                 gateway echo; 404.0 / 1e3 are not as_u64 *)
              json_member_present "id" value
              || not
                   (match code with
                    | Json.Int n -> n = status
                    | Json.Raw_number text ->
                        text = string_of_int status
                    | Json.Float f ->
                        Float.is_integer f && int_of_float f = status
                    | _ -> false)
          | _ -> false)
      | None -> false)

(* A parsed RPC error is a rejection answer; any other
   parsed RPC shape, RPC-looking JSON (including inside a
   batch), or a truncated object/batch body is
   UnexpectedRpc; ordinary gateway JSON and plain text
   stay HTTP rejections. *)
let classify_http_rejection ~status body =
  match Json.of_string body with
  | Ok value -> (
      match (Json.member "error" value, Json.member "jsonrpc" value) with
      | Some error, Some _
        when json_member_present "id" value
             && (match Json.member "message" error with
                 | Some (Json.String _) -> true
                 | _ -> false) -> (
          match Json.member "code" error with
          | Some (Json.Int code) ->
              Rejection_rpc_error
                { code; id_present = json_member_present "id" value }
          | _ -> Rejection_unexpected_rpc)
      | _ ->
          if looks_like_rpc status value then Rejection_unexpected_rpc
          else
            (match value with
             | Json.Array batch
               when List.exists (looks_like_rpc status) batch ->
                 Rejection_unexpected_rpc
             | _ -> Rejection_http))
  | Error _ ->
      let trimmed = trim body in
      if starts_with "{" trimmed then Rejection_unexpected_rpc
      else if
        starts_with "[" trimmed
        && (contains_substring "{" trimmed
           || not (contains_substring "]" trimmed))
      then
        (* truncated batch (EOF) or batch containing RPC
           objects; bracketed plain text stays HTTP *)
        Rejection_unexpected_rpc
      else Rejection_http

(* ---- legacy discovery fallback ---- *)

let known_legacy_protocol_versions =
  [ "2024-11-05"; "2025-03-26"; "2025-06-18"; "2025-11-25" ]

let is_known_legacy_protocol_version version =
  List.mem version known_legacy_protocol_versions
  && version < modern_protocol_version

let only_known_legacy_protocol_versions versions =
  versions <> []
  && List.for_all is_known_legacy_protocol_version versions

let explicitly_rejects_modern_protocol_version message =
  eq_ignore_case (trim message)
    ("unsupported protocol version: " ^ modern_protocol_version)

let is_date_version version =
  String.length version = 10
  && version.[4] = '-' && version.[7] = '-'
  && (let rec go i =
        i >= 10
        || ((i = 4 || i = 7
             || (version.[i] >= '0' && version.[i] <= '9'))
            && go (i + 1))
      in
      go 0)

(* Legacy fallback evidence in a null-id -32000 message:
   the exact missing-session wording, or a supported-
   versions list that is exclusively pre-modern dates
   and includes a version rmcp knows. *)
let has_legacy_fallback_evidence message =
  if message = "Bad Request: No valid session ID provided" then true
  else
    let prefixes =
      [ "Bad Request: Unsupported protocol version: "
        ^ modern_protocol_version ^ " (supported versions: ";
        "Bad Request: Unsupported protocol version (supported versions: " ]
    in
    let stripped =
      List.fold_left
        (fun acc prefix ->
          match acc with
          | Some _ -> acc
          | None ->
              if starts_with prefix message then
                Some
                  (String.sub message (String.length prefix)
                     (String.length message - String.length prefix))
              else None)
        None prefixes
    in
    match stripped with
    | None -> false
    | Some rest ->
        if not (String.length rest > 0
                && rest.[String.length rest - 1] = ')')
        then false
        else
          let inner = String.sub rest 0 (String.length rest - 1) in
          let versions =
            List.map trim (String.split_on_char ',' inner)
          in
          versions <> []
          && List.exists
               (fun known -> List.mem known versions)
               known_legacy_protocol_versions
          && List.for_all
               (fun v -> is_date_version v && v < modern_protocol_version)
               versions

(* Error codes that prove a modern discovery peer. *)
type discovery_error_kind =
  | Error_header_mismatch
  | Error_missing_required_client_capability
  | Error_unsupported_protocol_version
  | Error_method_not_found
  | Error_invalid_request
  | Error_invalid_params
  | Error_other of int

let is_modern_discovery_error = function
  | Error_header_mismatch
  | Error_missing_required_client_capability
  | Error_unsupported_protocol_version -> true
  | _ -> false

(* legacy_discovery_fallback_response decision: only
   server/discover requests are translated.  A correlated
   discover result offering only legacy versions, a
   correlated unsupported-version error whose structured
   supported list is only legacy, a correlated
   unsupported/invalid error explicitly rejecting the
   modern version, or an allowed uncorrelated -32000
   with legacy evidence all become METHOD_NOT_FOUND
   "MCP discovery requires legacy initialization" under
   the request id.  Any other error whose id does not
   match the request is an unexpected response. *)
type discovery_reply =
  | Reply_discover_result of {
      id_matches : bool; supported_versions : string list;
    }
  | Reply_error of {
      id_matches : bool; id_present : bool;
      kind : discovery_error_kind; code : int; message : string;
      supported_versions : string list option;
    }
  | Reply_other

type discovery_fallback =
  | Fallback_legacy_initialization
  | Fallback_unchanged
  | Fallback_id_mismatch_error

let legacy_discovery_fallback ~is_discover_request
    ~allow_uncorrelated_http_rejection reply =
  if not is_discover_request then Fallback_unchanged
  else
    let requires_legacy =
      match reply with
      | Reply_discover_result { id_matches = true; supported_versions } ->
          only_known_legacy_protocol_versions supported_versions
      | Reply_error
          { id_matches = true;
            kind = Error_unsupported_protocol_version;
            supported_versions = Some versions; _ } ->
          only_known_legacy_protocol_versions versions
      | Reply_error { id_matches = true; kind; message; _ } ->
          (match kind with
           | Error_unsupported_protocol_version | Error_invalid_request
           | Error_invalid_params ->
               explicitly_rejects_modern_protocol_version message
           | _ -> false)
      | Reply_error { id_present = false; code; message; _ }
        when allow_uncorrelated_http_rejection
             && code = legacy_http_prevalidation_error_code ->
          has_legacy_fallback_evidence message
      | _ -> false
    in
    if requires_legacy then Fallback_legacy_initialization
    else
      match reply with
      | Reply_error { id_matches = false; _ } ->
          Fallback_id_mismatch_error
      | _ -> Fallback_unchanged

let legacy_initialization_wording =
  "MCP discovery requires legacy initialization"

let discovery_id_mismatch_wording =
  "server/discover error response did not match its request ID"

(* A version offer (unsupported-version error on
   discovery) is remembered; a reoffer that then fails
   with a non-modern error is unexpected. *)
let remember_version_offer handshake ~is_discovery ~kind =
  if is_discovery && kind = Error_unsupported_protocol_version then
    handshake.modern_version_offered <- true

let reoffer_rejection_wording error_render =
  "server rejected discovery after offering a modern protocol: "
  ^ error_render

(* ---- collect_body / SSE size limit ---- *)

(* collect_body fails as soon as a chunk would exceed
   the cap; the error names the cap, not the total. *)
let collect_body_chunks ~maximum_bytes chunks =
  let rec go total acc = function
    | [] -> Ok (String.concat "" (List.rev acc))
    | chunk :: rest -> (
        match maximum_bytes with
        | Some maximum when String.length chunk > maximum - total ->
            Error (Adapter_response_too_large maximum)
        | _ -> go (total + String.length chunk) (chunk :: acc) rest)
  in
  go 0 [] chunks

(* SseEventSizeLimit: retained bytes count non-comment
   lines plus one joining newline each; a blank line
   resets the event; CR, LF and CRLF all terminate lines
   (the LF of CRLF is swallowed); exceeding the cap
   latches failure with distinct first/repeat wordings. *)
type sse_size_limit = {
  sse_maximum : int option;
  mutable sse_retained : int;
  mutable sse_line_bytes : int;
  mutable sse_line_is_comment : bool;
  mutable sse_previous_cr : bool;
  mutable sse_failed : bool;
}

let sse_size_limit_create maximum =
  { sse_maximum = maximum; sse_retained = 0; sse_line_bytes = 0;
    sse_line_is_comment = false; sse_previous_cr = false;
    sse_failed = false }

let sse_check_limit limit maximum =
  if limit.sse_retained + limit.sse_line_bytes > maximum then (
    limit.sse_failed <- true;
    Error
      (Printf.sprintf "MCP response body exceeds %d bytes" maximum))
  else Ok ()

let sse_finish_line limit maximum =
  if limit.sse_line_bytes = 0 then limit.sse_retained <- 0
  else if not limit.sse_line_is_comment then
    limit.sse_retained <- limit.sse_retained + limit.sse_line_bytes + 1;
  limit.sse_line_bytes <- 0;
  limit.sse_line_is_comment <- false;
  sse_check_limit limit maximum

let sse_observe limit bytes =
  if limit.sse_failed then
    Error "oversized MCP SSE event was already rejected"
  else
    match limit.sse_maximum with
    | None -> Ok ()
    | Some maximum ->
        let result = ref (Ok ()) in
        let i = ref 0 in
        while !result = Ok () && !i < String.length bytes do
          let byte = bytes.[!i] in
          incr i;
          if limit.sse_previous_cr then (
            limit.sse_previous_cr <- false;
            if byte <> '\n' then
              (* fall through to normal handling below *)
              (match byte with
               | '\r' ->
                   result := sse_finish_line limit maximum;
                   limit.sse_previous_cr <- true
               | '\n' -> result := sse_finish_line limit maximum
               | _ ->
                   if limit.sse_line_bytes = 0 then
                     limit.sse_line_is_comment <- byte = ':';
                   limit.sse_line_bytes <- limit.sse_line_bytes + 1;
                   result := sse_check_limit limit maximum))
          else
            match byte with
            | '\r' ->
                result := sse_finish_line limit maximum;
                limit.sse_previous_cr <- true
            | '\n' -> result := sse_finish_line limit maximum
            | _ ->
                if limit.sse_line_bytes = 0 then
                  limit.sse_line_is_comment <- byte = ':';
                limit.sse_line_bytes <- limit.sse_line_bytes + 1;
                result := sse_check_limit limit maximum
        done;
        !result

(* ---- get_stream / delete_session ---- *)

(* get_stream header order: defaults, custom, auth
   provider, Accept, session, last-event-id, bearer.
   405 means SSE unsupported, 404 session expiry, other
   non-success a plain GET wording, then content type
   must be streamable (missing reported as None). *)
type get_stream_outcome =
  | Get_stream_sse of { maximum_bytes : int option }
  | Get_stream_unsupported
  | Get_stream_session_expired
  | Get_stream_http_error of int
  | Get_stream_unexpected_content_type of string option

let get_stream_outcome ~status ~content_type ~uses_modern_protocol =
  if status = 405 then Get_stream_unsupported
  else if status = 404 then Get_stream_session_expired
  else if not (status_is_success status) then Get_stream_http_error status
  else
    match content_type with
    | Some ct when is_streamable_http_content_type ct ->
        Get_stream_sse
          { maximum_bytes =
              (if uses_modern_protocol then
                 Some max_mcp_stdio_line_bytes
               else None) }
    | Some ct -> Get_stream_unexpected_content_type (Some ct)
    | None -> Get_stream_unexpected_content_type None

let get_stream_http_wording status =
  Printf.sprintf "GET returned HTTP %d" status

(* delete_session_inner: defaults + custom + auth provider
   + bearer + session header; 405 is success, other
   non-success is "DELETE returned HTTP <status>". *)
type delete_outcome = Delete_ok | Delete_http_error of int

let delete_outcome status =
  if status = 405 || status_is_success status then Delete_ok
  else Delete_http_error status

let delete_http_wording status =
  Printf.sprintf "DELETE returned HTTP %d" status

(* Recovery cleanup bounds and wordings. *)
let cleanup_credentials_timeout_wording =
  "timed out waiting for MCP cleanup credentials"

let cleanup_delete_timeout_wording =
  "timed out deleting cancelled MCP initialization session"

let cleanup_failed_log = "failed to clean up cancelled MCP initialization session"

let sdk_delete_failure_wording error =
  "MCP initialization cleanup task failed: " ^ error

(* post_message wrapper: without initialize cancellation
   it is a direct pass-through; with it, handshake posts
   race cancellation (biased) and a handshake SSE stream
   is cut at cancellation; cleanup auth/headers update
   before either path when a session is present. *)
type post_wrapper_plan = {
  wrapper_update_cleanup : bool;
  wrapper_race_cancellation : bool;
  wrapper_cut_sse_at_cancellation : bool;
}

let post_wrapper_plan ~has_initialize_cancellation ~method_
    ~has_cleanup ~has_session_id =
  let handshake = is_handshake_method method_ in
  { wrapper_update_cleanup = has_cleanup && has_session_id;
    wrapper_race_cancellation =
      has_initialize_cancellation && handshake;
    wrapper_cut_sse_at_cancellation =
      has_initialize_cancellation && handshake }

(* ============================================================ *)
(* 2. http_client_redirect.rs                                   *)
(* ============================================================ *)

let max_redirects = 10

let redirect_status status =
  List.mem status [ 301; 302; 303; 307; 308 ]

(* execute() forces the inner policy to Stop and validates
   each hop itself: Location must resolve, stay on the
   original origin, and plain-http hops may only target
   localhost or IP literals (domain hosts need HTTPS).
   The redirect limit is checked after origin/scheme
   validation, before following. *)
type redirect_hop_decision =
  | Hop_return_response
  | Hop_follow
  | Hop_cross_origin_error
  | Hop_http_domain_error
  | Hop_limit_error
  | Hop_location_parse_error of string

let redirect_hop_decision ~status ~has_location ~same_origin
    ~next_scheme ~next_host_is_domain ~next_host_is_localhost
    ~redirects_so_far =
  if not (redirect_status status) || not has_location then
    Hop_return_response
  else if not same_origin then Hop_cross_origin_error
  else if
    next_scheme = "http" && next_host_is_domain
    && not next_host_is_localhost
  then Hop_http_domain_error
  else if redirects_so_far >= max_redirects then Hop_limit_error
  else Hop_follow

let redirect_cross_origin_wording =
  "MCP HTTP redirect to a different origin is not allowed"

let redirect_http_domain_wording =
  "MCP HTTP redirects for non-loopback hostnames require HTTPS"

let redirect_limit_wording = "MCP HTTP request exceeded the redirect limit"
let redirect_timeout_wording = "MCP HTTP request timed out"

(* Method/body rewrite: 303 always drops the body; 301/
   302 drop it only for POST; 307/308 retain both.  A
   dropped body turns the method into GET except HEAD,
   which stays HEAD, and strips the four content
   headers. *)
let redirect_drops_body ~status ~method_ =
  (List.mem status [ 301; 302 ] && eq_ignore_case method_ "POST")
  || status = 303

let redirect_next_method ~status ~method_ =
  if redirect_drops_body ~status ~method_ then
    if eq_ignore_case method_ "HEAD" then method_ else "GET"
  else method_

let redirect_stripped_content_headers =
  [ "content-type"; "content-length"; "content-encoding";
    "transfer-encoding" ]

(* Header retention per hop: referer is always rebuilt;
   proxy-authorization survives only from an https hop.
   The new referer is the current URL with username,
   password and fragment cleared, added only when it is
   a valid header value. *)
let redirect_header_retained ~current_scheme name =
  (current_scheme = "https"
   || not (eq_ignore_case name "proxy-authorization"))
  && not (eq_ignore_case name "referer")

(* Shared deadline: each hop's timeout is the remaining
   budget floored at 1ms; an exhausted budget fails
   before the hop is sent. *)
let redirect_hop_timeout_ms ~remaining_ms =
  match remaining_ms with
  | None -> Ok None
  | Some remaining when remaining <= 0 -> Error redirect_timeout_wording
  | Some remaining -> Ok (Some (max 1 remaining))

(* Buffered/streamed entry points pin stream_response and
   pass Stop-policy requests straight through; a shape
   mismatch from execute is a protocol error. *)
let buffered_shape_error_wording =
  "MCP buffered HTTP request returned a streamed response"

let streamed_shape_error_wording =
  "MCP streamed HTTP request returned a buffered response"

(* ============================================================ *)
(* 3. www_authenticate.rs                                       *)
(* ============================================================ *)

let is_http_token value =
  value <> ""
  && (let rec go i =
        i >= String.length value
        || (let c = value.[i] in
            ((c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z')
             || (c >= '0' && c <= '9')
             || String.contains "!#$%&'*+-.^_`|~" c)
            && go (i + 1))
      in
      go 0)

let valid_scope_token token =
  token <> ""
  && (let rec go i =
        i >= String.length token
        || (let code = Char.code token.[i] in
            (code = 0x21 || (code >= 0x23 && code <= 0x5B)
             || (code >= 0x5D && code <= 0x7E))
            && go (i + 1))
      in
      go 0)

let valid_scope scope =
  List.for_all valid_scope_token (String.split_on_char ' ' scope)

(* split_unquoted_segments: commas and semicolons split
   outside quotes; backslash escapes only inside quotes;
   an unterminated quote drops the trailing segment and
   reports incomplete. *)
let split_unquoted_segments header =
  let segments = ref [] in
  let start = ref 0 in
  let in_quotes = ref false in
  let escaped = ref false in
  for i = 0 to String.length header - 1 do
    let c = header.[i] in
    if !escaped then escaped := false
    else if c = '\\' && !in_quotes then escaped := true
    else if c = '"' then in_quotes := not !in_quotes
    else if (c = ',' || c = ';') && not !in_quotes then (
      segments := String.sub header !start (i - !start) :: !segments;
      start := i + 1)
  done;
  if not !in_quotes then
    segments :=
      String.sub header !start (String.length header - !start)
      :: !segments;
  (List.rev !segments, not !in_quotes)

(* parse_auth_param_value: quoted-string with quoted-pair
   unescaping (a trailing backslash or missing closing
   quote fails), otherwise a bare http token. *)
let parse_auth_param_value value =
  let n = String.length value in
  if n >= 1 && value.[0] = '"' then
    if n < 2 || value.[n - 1] <> '"' then None
    else
      let inner = String.sub value 1 (n - 2) in
      let buf = Buffer.create (String.length inner) in
      let rec go i =
        if i >= String.length inner then Some (Buffer.contents buf)
        else if inner.[i] = '\\' then
          if i + 1 >= String.length inner then None
          else (
            Buffer.add_char buf inner.[i + 1];
            go (i + 2))
        else (
          Buffer.add_char buf inner.[i];
          go (i + 1))
      in
      go 0
  else if is_http_token value then Some value
  else None

let parse_auth_param segment =
  let segment = trim segment in
  match String.index_opt segment '=' with
  | None -> None
  | Some eq ->
      let name = trim (String.sub segment 0 eq) in
      let value =
        trim
          (String.sub segment (eq + 1)
             (String.length segment - eq - 1))
      in
      if is_http_token name then
        Some (name, parse_auth_param_value value)
      else None

(* Bearer challenge parameter state: error/scope each
   Missing, Value or Invalid; a second occurrence or a
   valueless first occurrence makes it Invalid. *)
type challenge_parameter =
  | Parameter_missing
  | Parameter_value of string
  | Parameter_invalid

let challenge_add_parameter current value =
  match (current, value) with
  | Parameter_missing, Some v -> Parameter_value v
  | Parameter_missing, None -> Parameter_invalid
  | Parameter_value _, _ -> Parameter_invalid
  | Parameter_invalid, _ -> Parameter_invalid

type bearer_challenge = {
  mutable challenge_error : challenge_parameter;
  mutable challenge_scope : challenge_parameter;
}

let bearer_challenge_create () =
  { challenge_error = Parameter_missing;
    challenge_scope = Parameter_missing }

let bearer_challenge_add challenge name value =
  if eq_ignore_case name "error" then
    challenge.challenge_error <-
      challenge_add_parameter challenge.challenge_error value
  else if eq_ignore_case name "scope" then
    challenge.challenge_scope <-
      challenge_add_parameter challenge.challenge_scope value

(* Insufficient scope only when error is exactly
   "insufficient_scope"; the required scope survives only
   as a single valid value. *)
let bearer_insufficient_scope challenge =
  match challenge.challenge_error with
  | Parameter_value "insufficient_scope" ->
      Some
        (match challenge.challenge_scope with
         | Parameter_value scope when valid_scope scope -> Some scope
         | _ -> None)
  | _ -> None

let parse_challenge_start segment =
  let segment = trim segment in
  let rec find_ws i =
    if i >= String.length segment then None
    else if segment.[i] = ' ' || segment.[i] = '\t' then Some i
    else find_ws (i + 1)
  in
  match find_ws 0 with
  | Some at ->
      let scheme = String.sub segment 0 at in
      if is_http_token scheme then
        Some
          ( scheme,
            parse_auth_param
              (String.sub segment at (String.length segment - at)) )
      else None
  | None ->
      if is_http_token segment then Some (segment, None) else None

(* parse_bearer_insufficient_scope: incomplete headers
   (unterminated quote) never match; parameters attach to
   the current Bearer challenge; a new challenge start
   first flushes the previous Bearer challenge. *)
let parse_bearer_insufficient_scope header =
  let segments, complete = split_unquoted_segments header in
  if not complete then None
  else
    let current = ref None in
    let found = ref None in
    let flush () =
      match !current with
      | Some challenge ->
          current := None;
          (match bearer_insufficient_scope challenge with
           | Some scope -> found := Some scope
           | None -> ())
      | None -> ()
    in
    List.iter
      (fun segment ->
        if !found = None then
          match parse_auth_param segment with
          | Some (name, value) -> (
              match !current with
              | Some challenge -> bearer_challenge_add challenge name value
              | None -> ())
          | None -> (
              flush ();
              if !found = None then
                match parse_challenge_start segment with
                | Some (scheme, parameter)
                  when eq_ignore_case scheme "Bearer" ->
                    let challenge = bearer_challenge_create () in
                    (match parameter with
                     | Some (name, value) ->
                         bearer_challenge_add challenge name value
                     | None -> ());
                    current := Some challenge
                | _ -> ()))
      segments;
    if !found = None then flush ();
    !found

(* insufficient_scope_challenge scans every
   WWW-Authenticate field value in order and returns the
   first matching header verbatim with its scope. *)
let insufficient_scope_challenge headers =
  let rec go = function
    | [] -> None
    | h :: rest ->
        if eq_ignore_case h.header_name "www-authenticate" then
          match parse_bearer_insufficient_scope h.header_value with
          | Some required_scope ->
              Some (h.header_value, required_scope)
          | None -> go rest
        else go rest
  in
  go headers

(* discovery_challenges: Bearer challenges are kept
   separate; only resource_metadata (same-origin http(s)
   URL, relative values joined to the resource) and
   scope parameters survive, re-rendered quoted with
   backslash, quote and '=' escaped so rmcp cannot split
   a value into another parameter.  A challenge with no
   surviving fields is dropped; malformed trailing
   parameters do not hide earlier complete pointers. *)
let escape_discovery_value value =
  let buf = Buffer.create (String.length value) in
  String.iter
    (fun c ->
      if c = '\\' then Buffer.add_string buf "\\\\"
      else if c = '"' then Buffer.add_string buf "\\\""
      else if c = '=' then Buffer.add_string buf "\\="
      else Buffer.add_char buf c)
    value;
  Buffer.contents buf

let discovery_field_render name value =
  Printf.sprintf "%s=\"%s\"" name (escape_discovery_value value)

(* Origin identity is scheme + host + port as parsed by
   the host URL parser; here it is an opaque pair the
   caller supplies for resource and candidate. *)
let discovery_metadata_accepted ~value_empty ~scheme ~same_origin =
  (not value_empty)
  && (scheme = "http" || scheme = "https")
  && same_origin

let discovery_challenge_render ~is_bearer fields =
  if (not is_bearer) || fields = [] then None
  else
    Some
      ("Bearer "
      ^ String.concat ", "
          (List.map
             (fun (name, value) -> discovery_field_render name value)
             fields))

(* discovery_challenges (www_authenticate.rs): keep each
   Bearer challenge separate; only resource_metadata
   (same-origin http(s), relative joined to the resource)
   and scope fields survive, re-rendered quoted with
   backslash/quote/'=' escaped.  A malformed trailing
   parameter does not hide an earlier complete pointer:
   split_unquoted_segments drops only the unterminated
   trailing segment here (completeness is not required). *)
type url_parts = {
  url_scheme : string;
  url_host : string;
  url_port : int option;
  url_path_query : string;
}

let url_default_port = function "http" -> Some 80 | "https" -> Some 443 | _ -> None

let parse_url_parts value =
  match String.index_opt value ':' with
  | None -> None
  | Some colon ->
      let scheme =
        String.lowercase_ascii (String.sub value 0 colon)
      in
      let rest =
        String.sub value (colon + 1) (String.length value - colon - 1)
      in
      if not (starts_with "//" rest) then None
      else
        let rest = String.sub rest 2 (String.length rest - 2) in
        let authority_end =
          let rec go i =
            if i >= String.length rest then i
            else if rest.[i] = '/' || rest.[i] = '?' || rest.[i] = '#'
            then i
            else go (i + 1)
          in
          go 0
        in
        let authority = String.sub rest 0 authority_end in
        let path_query =
          String.sub rest authority_end (String.length rest - authority_end)
        in
        let host, port =
          match String.rindex_opt authority ':' with
          | Some at -> (
              match
                int_of_string_opt
                  (String.sub authority (at + 1)
                     (String.length authority - at - 1))
              with
              | Some port ->
                  (String.sub authority 0 at, Some port)
              | None -> (authority, None))
          | None -> (authority, None)
        in
        if host = "" then None
        else
          Some
            {
              url_scheme = scheme;
              url_host = String.lowercase_ascii host;
              url_port = port;
              url_path_query =
                (if path_query = "" then "/" else path_query);
            }

let url_origin parts =
  ( parts.url_scheme,
    parts.url_host,
    match parts.url_port with
    | Some _ as port -> port
    | None -> url_default_port parts.url_scheme )

let url_render parts =
  let port =
    match parts.url_port with
    | Some port when Some port <> url_default_port parts.url_scheme ->
        ":" ^ string_of_int port
    | _ -> ""
  in
  parts.url_scheme ^ "://" ^ parts.url_host ^ port ^ parts.url_path_query

let url_join resource value =
  match parse_url_parts value with
  | Some _ as parsed -> parsed
  | None ->
      if starts_with "//" value then
        parse_url_parts (resource.url_scheme ^ ":" ^ value)
      else if starts_with "/" value then
        Some { resource with url_path_query = value }
      else if value = "" then Some resource
      else
        let base_path =
          match String.index_opt resource.url_path_query '?' with
          | Some at -> String.sub resource.url_path_query 0 at
          | None -> resource.url_path_query
        in
        let directory =
          match String.rindex_opt base_path '/' with
          | Some at -> String.sub base_path 0 (at + 1)
          | None -> "/"
        in
        Some
          {
            resource with
            url_path_query =
              (if starts_with "?" value then base_path ^ value
               else directory ^ value);
          }

let discovery_challenge segments resource =
  match segments with
  | [] -> None
  | first :: _ -> (
      let scheme =
        match
          List.filter (fun part -> part <> "")
            (String.split_on_char ' ' (trim first))
        with
        | scheme :: _ -> scheme
        | [] -> ""
      in
      if not (eq_ignore_case scheme "Bearer") then None
      else
        let fields =
          List.filter_map
            (fun segment ->
              match String.index_opt segment '=' with
              | None -> None
              | Some eq -> (
                  let key = String.sub segment 0 eq in
                  let name =
                    match
                      List.filter (fun part -> part <> "")
                        (String.split_on_char ' ' (trim key))
                    with
                    | [] -> None
                    | parts -> Some (List.nth parts (List.length parts - 1))
                  in
                  let raw =
                    trim
                      (String.sub segment (eq + 1)
                         (String.length segment - eq - 1))
                  in
                  let value =
                    if starts_with "\"" raw then
                      parse_auth_param_value raw
                    else
                      match
                        List.filter (fun part -> part <> "")
                          (String.split_on_char ' ' raw)
                      with
                      | token :: _ -> Some token
                      | [] -> None
                  in
                  match (name, value) with
                  | Some name, Some value
                    when eq_ignore_case name "resource_metadata" -> (
                      let value = trim value in
                      match url_join resource value with
                      | Some url
                        when value <> ""
                             && (url.url_scheme = "http"
                                || url.url_scheme = "https")
                             && url_origin url = url_origin resource ->
                          Some
                            (discovery_field_render name (url_render url))
                      | _ -> None)
                  | Some name, Some value
                    when eq_ignore_case name "scope" ->
                      Some (discovery_field_render name value)
                  | _ -> None))
            segments
        in
        if fields = [] then None
        else Some ("Bearer " ^ String.concat ", " fields))

let discovery_challenges header ~resource =
  match parse_url_parts resource with
  | None -> []
  | Some resource ->
      let segments, _complete = split_unquoted_segments header in
      (* chunk_by: a new challenge starts at a segment that
         is neither blank nor an auth-param *)
      let groups =
        List.fold_left
          (fun groups segment ->
            if trim segment = "" || parse_auth_param segment <> None
            then
              match groups with
              | [] -> [ [ segment ] ]
              | group :: rest -> (group @ [ segment ]) :: rest
            else [ segment ] :: groups)
          [] segments
        |> List.rev
      in
      List.filter_map
        (fun group -> discovery_challenge group resource)
        groups
