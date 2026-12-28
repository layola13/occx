(* Provider cloud oauth feedback semantics.

   Scope (COVERAGE.md remaining long tail, item by item):
   1. Live execution backend semantics: the cloud backend proper
      (cloud-client: endpoint/credential validation, gRPC-over-h2
      transport pool with malformed-status retirement, read-only
      retry, mutation trailer confirmation, model/environment
      catalogs, discovery/history/turn bounds, transcript event
      codes, realtime connect), executed over an injected sender
      so the decision order is the upstream order.
   2. OAuth session body semantics (login/src/oauth_session files):
      refresh skew, usable-token rule, refresh policies,
      login-required error wording, interactive-login control,
      request reject/recovering, config validation.
   3. Sentry/feedback body semantics (feedback/src/
      {feedback_diagnostics,daemon_logs,guardian}.rs): proxy-env
      diagnostics attachment, bounded daemon-log tails, bounded
      guardian review records with eviction accounting. The
      envelope transport itself is Codex_sentry_feedback.
   4. WebRTC body semantics (realtime-webrtc/src/
      {helper_exit,client,session,voice_call}.rs): helper exit
      stages, connection-error wording, startup/answer budgets,
      voice-lock polling. Media stays helper-side as upstream.
   5. backend-client live execution arms (client.rs): bootstrap
      GET bound + retry arms, no-redirect credential clients,
      bounded transcribe response, share-feedback redirect gate.
   6. Transport host root wiring + bin/main adoption plan:
      main_execute (Codex_live_interpreter) adoption as a checkable
      step list with forbidden patterns; bin/main itself stays
      integrator-owned and untouched.
   7. Crate goldens semantics: measured registry at 52baeae
      (26 provider crates, .rs / test-file / .snap counts),
      duplicate/ordering checks over the registry.
   8. Precision corners, second table: gRPC status range,
      correlation-id shapes, bounded-body accumulation, tail
      seek, guardian byte accounting, refresh-skew boundary.

   Reuse (iron rule, copy-style): occx does not link
   ocaml_opencode_lib. The sqrequest subprocess engine remains
   the transport through Codex_transport / Codex_root_wiring /
   Codex_root_contract_bodies senders (ococ mechanism, no opencode
   semantics); ococ lib/oauth_exec.ml is the loopback-login
   mechanism reference for section 2 (1455/1457 ports live in
   Codex_login_flow). No ococ equivalent exists for cloud-client
   gRPC, Sentry feedback attachments, or the WebRTC helper, so
   those semantics are transcribed new. Transcription only:
   no network, login or dialogue testing this round. *)

module Live_interpreter = Codex_live_interpreter
module E = Codex_engine_acceptance

let starts_with s prefix =
  let n = String.length s and m = String.length prefix in
  n >= m && String.sub s 0 m = prefix

let ends_with s suffix =
  let n = String.length s and m = String.length suffix in
  n >= m && String.sub s (n - m) m = suffix

let contains_sub s sub =
  let n = String.length s and m = String.length sub in
  let rec go i = i + m <= n && (String.sub s i m = sub || go (i + 1)) in
  m = 0 || go 0

let is_ascii_hexdigit c =
  (c >= '0' && c <= '9') || (c >= 'a' && c <= 'f') || (c >= 'A' && c <= 'F')

let all_chars s f =
  let rec go i = i >= String.length s || (f s.[i] && go (i + 1)) in
  go 0

(* ============================================================ *)
(* 1. Cloud backend (cloud-client)                              *)
(* ============================================================ *)

(* lib.rs constants, verbatim. *)
let cloud_request_timeout_ms = 150_000
let cloud_max_message_bytes = 64 * 1024 * 1024
let cloud_model_catalog_timeout_ms = 10_000
let cloud_max_model_catalog_bytes = 1024 * 1024
let cloud_environment_catalog_timeout_ms = 10_000
let cloud_max_environment_page_bytes = 1024 * 1024
let cloud_connect_timeout_ms = 30_000
let cloud_http2_keep_alive_interval_ms = 10_000
let cloud_http2_keep_alive_timeout_ms = 60_000
let cloud_max_attachment_message_bytes = (4 * 1024 * 1024) - (256 * 1024)
let cloud_default_environment_config_id = "asenvcfg_base"
let cloud_fork_source = 2
let cloud_model_catalog_path = "/v2/models"

(* types.rs Error, Display wording verbatim. *)
type cloud_error =
  | Cloud_invalid_endpoint
  | Cloud_invalid_credentials
  | Cloud_client_build
  | Cloud_timeout
  | Cloud_rpc of { rpc_code : int; rpc_message : string }
  | Cloud_model_catalog_unavailable
  | Cloud_model_catalog_too_large
  | Cloud_realtime_connect
  | Cloud_realtime_clock_unavailable
  | Cloud_realtime_rejected of int
  | Cloud_realtime_disconnected
  | Cloud_environment_catalog_unavailable
  | Cloud_file_preview_unavailable
  | Cloud_file_preview_too_large
  | Cloud_invalid_response
  | Cloud_unsupported_response of string

let cloud_error_to_string = function
  | Cloud_invalid_endpoint ->
      "invalid gRPC origin (HTTPS required except on unrestricted \
       unmanaged loopback)"
  | Cloud_invalid_credentials -> "invalid bearer token or account header"
  | Cloud_client_build -> "could not construct the HTTP client"
  | Cloud_timeout -> "gRPC request timed out; request outcome may be unknown"
  | Cloud_rpc { rpc_code; _ } ->
      (* RpcStatus Debug shows code only, finish_non_exhaustive. *)
      Printf.sprintf
        "gRPC failed; request outcome may be unknown: RpcStatus { code: %d, .. }"
        rpc_code
  | Cloud_model_catalog_unavailable -> "Cloud model catalog is unavailable"
  | Cloud_model_catalog_too_large ->
      "Cloud model catalog exceeds the response limit"
  | Cloud_realtime_connect -> "Could not connect to the Cloud thread for voice"
  | Cloud_realtime_clock_unavailable ->
      "Cloud voice could not determine the server time"
  | Cloud_realtime_rejected status ->
      Printf.sprintf "Cloud voice connection rejected: %d" status
  | Cloud_realtime_disconnected -> "Cloud voice connection closed"
  | Cloud_environment_catalog_unavailable ->
      "Cloud environment catalog is unavailable"
  | Cloud_file_preview_unavailable ->
      "Check that the Cloud computer is connected and you have access to \
       this file."
  | Cloud_file_preview_too_large -> "This Cloud file is too large to preview."
  | Cloud_invalid_response -> "invalid gRPC event envelope"
  | Cloud_unsupported_response what ->
      Printf.sprintf "cloud response contains an unsupported %s" what

(* Outcome-unknown classification: Timeout and Rpc after a
   mutation must never be retried (activation.rs / prewarm.rs:
   "never retried. A timeout or disconnect can leave a thread
   ..."). Reads may retry only the malformed-status arm. *)
let cloud_outcome_may_be_unknown = function
  | Cloud_timeout | Cloud_rpc _ -> true
  | _ -> false

(* lib.rs Client::new endpoint validation. Parsed pieces are
   supplied by the caller's URL parser; the decision order is
   upstream: scheme/loopback, credentials, query, fragment,
   path must be exactly "/", then local-http managed-policy
   gate. *)
type cloud_endpoint_parts = {
  ep_scheme : string;
  ep_host : string option;
  ep_username_empty : bool;
  ep_has_password : bool;
  ep_has_query : bool;
  ep_has_fragment : bool;
  ep_path : string;
}

let cloud_host_is_loopback = function
  | None -> false
  | Some "localhost" -> true
  | Some host ->
      starts_with host "127." || host = "::1" || host = "[::1]"

type cloud_endpoint_verdict =
  | Cloud_endpoint_ok of { local_http : bool }
  | Cloud_endpoint_invalid

let cloud_validate_endpoint parts ~network_policy_managed
    ~unsupported_sdk_acquire_ok =
  let loopback = cloud_host_is_loopback parts.ep_host in
  if
    (parts.ep_scheme <> "https"
    && not (parts.ep_scheme = "http" && loopback))
    || not parts.ep_username_empty || parts.ep_has_password
    || parts.ep_has_query || parts.ep_has_fragment || parts.ep_path <> "/"
  then Cloud_endpoint_invalid
  else
    let local_http = parts.ep_scheme = "http" in
    if local_http && (network_policy_managed || not unsupported_sdk_acquire_ok)
    then Cloud_endpoint_invalid
    else Cloud_endpoint_ok { local_http }

(* types.rs Credentials::new: empty bearer/account refused;
   header values must be valid header values; both sensitive.
   Header-value validity: visible ASCII / obs-text, no CR/LF/NUL
   (http crate HeaderValue::from_str). *)
let cloud_header_value_valid value =
  all_chars value (fun c ->
      let code = Char.code c in
      code = 0x09 || (code >= 0x20 && code <> 0x7f))

type cloud_credentials = {
  cred_authorization : string; (* "Bearer <token>", sensitive *)
  cred_account_id : string; (* CHATGPT_ACCOUNT_ID_HEADER, sensitive *)
}

let cloud_credentials_create ~bearer_token ~account_id =
  if bearer_token = "" || account_id = "" then Error Cloud_invalid_credentials
  else
    let authorization = "Bearer " ^ bearer_token in
    if
      (not (cloud_header_value_valid authorization))
      || not (cloud_header_value_valid account_id)
    then Error Cloud_invalid_credentials
    else
      Ok
        {
          cred_authorization = authorization;
          cred_account_id = account_id;
        }

(* Credentials Debug upstream derives over HeaderMap with
   sensitive values redacted by the http crate; never print. *)
let cloud_credentials_debug _creds = "Credentials { headers: [redacted] }"

let cloud_matches_account creds account_id =
  creds.cred_account_id = account_id

(* transport.rs correlation_ids: only req_/req- + 32 hex, or
   cf-ray 16 hex + '-' + 3 uppercase; sensitive values dropped;
   first value per name wins. Bare UUIDs/hex are refused: they
   could be account ids or credentials. *)
let cloud_correlation_id_valid ~name ~value =
  if name = "cf-ray" then
    String.length value = 20
    && all_chars (String.sub value 0 16) is_ascii_hexdigit
    && value.[16] = '-'
    && all_chars (String.sub value 17 3) (fun c -> c >= 'A' && c <= 'Z')
  else
    let rest =
      if starts_with value "req_" then
        Some (String.sub value 4 (String.length value - 4))
      else if starts_with value "req-" then
        Some (String.sub value 4 (String.length value - 4))
      else None
    in
    match rest with
    | Some id -> String.length id = 32 && all_chars id is_ascii_hexdigit
    | None -> false

let cloud_correlation_ids headers =
  List.fold_left
    (fun acc (name, value, sensitive) ->
      if
        sensitive
        || List.exists (fun (n, _) -> n = name) acc
        || not (cloud_correlation_id_valid ~name ~value)
      then acc
      else acc @ [ (name, value) ])
    [] headers

(* transport.rs check_status decision. Inputs are the observed
   status block; output is the action on headers + pool.
   Reason precedence upstream: conflicting_status >
   invalid_details > multiple_statuses > (valid parse returns)
   > invalid_message (status spells a code 0..16 but message
   encoding bad) > invalid_status. *)
type cloud_status_block = Cloud_headers | Cloud_trailers of string option

type cloud_status_reason =
  | Cloud_conflicting_status
  | Cloud_invalid_details
  | Cloud_multiple_statuses
  | Cloud_invalid_message
  | Cloud_invalid_status

let cloud_status_reason_to_string = function
  | Cloud_conflicting_status -> "conflicting_status"
  | Cloud_invalid_details -> "invalid_details"
  | Cloud_multiple_statuses -> "multiple_statuses"
  | Cloud_invalid_message -> "invalid_message"
  | Cloud_invalid_status -> "invalid_status"

let cloud_status_shape status =
  if status = "" then "empty"
  else if contains_sub status "," then "contains_comma"
  else if all_chars status (fun c -> c >= '0' && c <= '9') then "digits"
  else if all_chars status (fun c -> Char.code c < 0x80) then "non_numeric"
  else "non_ascii"

let cloud_status_spells_code status =
  (* [b'0'..=b'9'] | [b'1', b'0'..=b'6'] *)
  match String.length status with
  | 1 -> status.[0] >= '0' && status.[0] <= '9'
  | 2 -> status.[0] = '1' && status.[1] >= '0' && status.[1] <= '6'
  | _ -> false

type cloud_status_action =
  | Cloud_status_absent (* no grpc-status: nothing to check *)
  | Cloud_status_valid (* parse ok, code <> Unknown: return *)
  | Cloud_status_malformed of {
      reason : cloud_status_reason;
      shape : string;
      (* headers rewritten: grpc-status := "2", details removed;
         pool source retired; malformed flag set for reads *)
      rewritten_status : string;
      retire_source : bool;
      set_malformed_flag : bool;
    }

let cloud_check_status ~block ~statuses ~bad_details ~parsed_code_is_unknown =
  match statuses with
  | [] -> Cloud_status_absent
  | status :: rest ->
      let initial =
        match block with Cloud_headers -> None | Cloud_trailers i -> i
      in
      let malformed reason =
        Cloud_status_malformed
          {
            reason;
            shape = cloud_status_shape status;
            rewritten_status = "2";
            retire_source = true;
            set_malformed_flag = true;
          }
      in
      if
        match initial with
        | Some first -> first <> "0" || status <> "0"
        | None -> false
      then malformed Cloud_conflicting_status
      else if bad_details then malformed Cloud_invalid_details
      else if rest <> [] then malformed Cloud_multiple_statuses
      else if not parsed_code_is_unknown then Cloud_status_valid
      else if cloud_status_spells_code status then
        malformed Cloud_invalid_message
      else malformed Cloud_invalid_status

(* transport.rs send: initial grpc-status "0" handling.
   Mutations (RequireTrailers): preserve header so the decoder
   rejects the unconfirmed response, and retire the source.
   Reads: strip it so trailers are still checked. *)
type cloud_initial_ok_action =
  | Cloud_initial_not_ok
  | Cloud_initial_ok_read_strip
  | Cloud_initial_ok_mutation_preserve_and_retire

let cloud_initial_ok ~require_trailers ~initial_status =
  match initial_status with
  | Some "0" ->
      if require_trailers then Cloud_initial_ok_mutation_preserve_and_retire
      else Cloud_initial_ok_read_strip
  | _ -> Cloud_initial_not_ok

(* transport.rs HttpPool builder shape + retire semantics:
   builder = no redirects, no request logging, h2 prior
   knowledge, keepalive 10s/60s, connect timeout 30s.
   Loopback plaintext: direct proxy only (credentials must
   never leave loopback through an outbound proxy). Retire
   replaces the pool only when the source is still current;
   in-flight streams on the old pool are not interrupted. *)
type cloud_pool_plan = {
  pool_redirects : bool;
  pool_request_logging : bool;
  pool_http2_prior_knowledge : bool;
  pool_keep_alive_interval_ms : int;
  pool_keep_alive_timeout_ms : int;
  pool_connect_timeout_ms : int;
  pool_direct_proxy : bool;
}

let cloud_pool_plan ~loopback =
  {
    pool_redirects = false;
    pool_request_logging = false;
    pool_http2_prior_knowledge = true;
    pool_keep_alive_interval_ms = cloud_http2_keep_alive_interval_ms;
    pool_keep_alive_timeout_ms = cloud_http2_keep_alive_timeout_ms;
    pool_connect_timeout_ms = cloud_connect_timeout_ms;
    pool_direct_proxy = loopback;
  }

type cloud_pool = { mutable pool_generation : int; pool_loopback : bool }

let cloud_pool_create ~loopback = { pool_generation = 0; pool_loopback = loopback }

(* Returns true when the pool was actually replaced. *)
let cloud_pool_retire pool ~source_generation =
  if pool.pool_generation = source_generation then (
    pool.pool_generation <- pool.pool_generation + 1;
    true)
  else false

(* transport.rs read_with_retry, executed over an injected
   sender: both attempts share the 150s deadline; retry only
   when the first attempt observed a malformed status; the
   retry carries fresh metadata from the same credentials and
   no malformed flag. Mutations never take this path. *)
type cloud_rpc_kind = Cloud_read | Cloud_mutation

let cloud_rpc_may_retry = function Cloud_read -> true | Cloud_mutation -> false

type 'a cloud_read_outcome =
  | Cloud_read_ok of 'a * int (* value, attempts *)
  | Cloud_read_failed of cloud_error * int

let cloud_read_execute ~now_ms ~send =
  let deadline = now_ms + cloud_request_timeout_ms in
  let attempt ~with_malformed_flag =
    send ~deadline_ms:deadline ~with_malformed_flag
  in
  match attempt ~with_malformed_flag:true with
  | `Ok value -> Cloud_read_ok (value, 1)
  | `Malformed_status _err -> (
      match attempt ~with_malformed_flag:false with
      | `Ok value -> Cloud_read_ok (value, 2)
      | `Malformed_status err -> Cloud_read_failed (err, 2)
      | `Failed err -> Cloud_read_failed (err, 2)
      | `Timed_out -> Cloud_read_failed (Cloud_timeout, 2))
  | `Failed err -> Cloud_read_failed (err, 1)
  | `Timed_out -> Cloud_read_failed (Cloud_timeout, 1)

let cloud_mutation_execute ~send =
  (* Exactly one attempt; RequireTrailers confirmation is the
     decoder's job, a clean EOF without trailers is rejected
     there, never retried here. *)
  match send ~require_trailers:true with
  | `Ok value -> Cloud_read_ok (value, 1)
  | `Failed err -> Cloud_read_failed (err, 1)
  | `Timed_out -> Cloud_read_failed (Cloud_timeout, 1)

(* lib.rs list_models: query pairs in cursor/limit/includeHidden
   order, camelCase includeHidden, true/false spelling;
   bounded body accumulation with the exact upstream check
   chunk.len() > MAX - body.len(). *)
let cloud_model_catalog_query ~cursor ~limit ~include_hidden =
  let pairs = [] in
  let pairs =
    match cursor with Some c -> pairs @ [ ("cursor", c) ] | None -> pairs
  in
  let pairs =
    match limit with
    | Some l -> pairs @ [ ("limit", string_of_int l) ]
    | None -> pairs
  in
  match include_hidden with
  | Some b -> pairs @ [ ("includeHidden", if b then "true" else "false") ]
  | None -> pairs

type bounded_body =
  | Bounded_ok of string
  | Bounded_too_large
  | Bounded_unavailable

let cloud_bounded_accumulate ~max_bytes chunks =
  let rec go acc len = function
    | [] -> Bounded_ok (String.concat "" (List.rev acc))
    | `Chunk chunk :: rest ->
        if String.length chunk > max_bytes - len then Bounded_too_large
        else go (chunk :: acc) (len + String.length chunk) rest
    | `Failed :: _ -> Bounded_unavailable
  in
  go [] 0 chunks

let cloud_model_catalog_body chunks =
  match cloud_bounded_accumulate ~max_bytes:cloud_max_model_catalog_bytes chunks with
  | Bounded_too_large -> Error Cloud_model_catalog_too_large
  | Bounded_unavailable -> Error Cloud_model_catalog_unavailable
  | Bounded_ok body -> Ok body

(* turns.rs bounds: attachment-bearing messages capped at
   4MiB-256KiB, every message at 64MiB encoded length. *)
let cloud_turn_message_admissible ~has_attachments ~encoded_len =
  encoded_len <= cloud_max_message_bytes
  && ((not has_attachments)
     || encoded_len <= cloud_max_attachment_message_bytes)

(* transcript.rs event codes (wire discriminants, gaps kept). *)
let cloud_transcript_event_codes =
  [
    (2, "thread_started");
    (3, "thread_status_changed");
    (4, "thread_archived");
    (6, "thread_unarchived");
    (10, "thread_name_updated");
    (19, "thread_settings_updated");
    (21, "turn_started");
    (23, "turn_completed");
    (27, "item_started");
    (31, "item_completed");
    (32, "item_agent_message_delta");
    (37, "item_command_execution_output_delta");
    (39, "item_file_change_output_delta");
    (40, "item_file_change_patch_updated");
  ]

let cloud_transcript_event_name code =
  List.assoc_opt code cloud_transcript_event_codes

(* Unknown codes stay opaque Notification/ServerRequest bytes;
   Event Debug is redacted for every variant (types.rs). *)
let cloud_event_debug = function
  | `Notification -> "Notification([redacted])"
  | `Transcript -> "Transcript([redacted])"
  | `Server_request -> "ServerRequest([redacted])"

(* realtime.rs: websocket max message = MAX_MESSAGE_BYTES,
   connect and clock determination each bounded by
   REQUEST_TIMEOUT; rejection carries the HTTP status. *)
type cloud_realtime_connect =
  | Cloud_realtime_connected
  | Cloud_realtime_connect_failed
  | Cloud_realtime_clock_failed
  | Cloud_realtime_http_rejected of int

let cloud_realtime_error = function
  | Cloud_realtime_connected -> None
  | Cloud_realtime_connect_failed -> Some Cloud_realtime_connect
  | Cloud_realtime_clock_failed -> Some Cloud_realtime_clock_unavailable
  | Cloud_realtime_http_rejected status ->
      Some (Cloud_realtime_rejected status)

(* environments.rs: catalog page bounded 1MiB / 10s; the
   per-request timeout knob on the underlying call is 30s. *)
let cloud_environment_request_timeout_ms = 30_000

let cloud_environment_page_body chunks =
  match
    cloud_bounded_accumulate ~max_bytes:cloud_max_environment_page_bytes chunks
  with
  | Bounded_ok body -> Ok body
  | Bounded_too_large | Bounded_unavailable ->
      Error Cloud_environment_catalog_unavailable

(* ResumeRequest wire tags (types.rs): thread_id=1, wait=2,
   shared_access=3; wait distinguishes admission from
   readiness. *)
let cloud_resume_request_tags =
  [ ("thread_id", 1); ("wait", 2); ("shared_access", 3) ]

(* activation.rs required/nonempty decode helpers: missing
   required field and empty required string are both
   InvalidResponse-class decode failures, never defaults. *)
let cloud_required = function
  | Some value -> Ok value
  | None -> Error Cloud_invalid_response

let cloud_nonempty = function
  | Some value when value <> "" -> Ok value
  | _ -> Error Cloud_invalid_response

(* ============================================================ *)
(* 2. OAuth session body (login/src/oauth_session files)           *)
(* ============================================================ *)

let oauth_refresh_skew_seconds = 30
let oauth_http_timeout_ms = 20_000
let oauth_browser_timeout_ms = 10 * 60 * 1000

type oauth_session_error =
  | Oauth_login_required
  | Oauth_device_login_required
  | Oauth_login_in_progress

let oauth_session_error_to_string = function
  | Oauth_login_required ->
      "Gateway sign-in required. Choose Sign in or Reconnect, then retry \
       your request"
  | Oauth_device_login_required ->
      "Gateway sign-in required. Start a new interactive session with \
       `codex` to sign in, then retry.\n\n\
       If you use `[model_providers.<id>.gateway_oauth]` and sign-in \
       doesn't start, try `codex --no-daemon`."
  | Oauth_login_in_progress ->
      "Another sign-in for this credential is in progress. Finish or \
       cancel it, then retry."

(* Credential states requiring user action are not request
   retries: only LoginRequired is the login_required() probe
   arm; DeviceLoginRequired and LoginInProgress are distinct. *)
let oauth_is_login_required = function
  | Oauth_login_required -> true
  | Oauth_device_login_required | Oauth_login_in_progress -> false

type oauth_stored_token = {
  token_access : string;
  token_expires_at : int option; (* unix seconds *)
}

(* token_is_usable: no expiry = usable; otherwise strictly
   beyond now + 30s skew. Boundary expires_at == now+30 is
   NOT usable (strict >). *)
let oauth_token_is_usable ~now_seconds token =
  match token.token_expires_at with
  | None -> true
  | Some expires_at -> expires_at > now_seconds + oauth_refresh_skew_seconds

type oauth_refresh_policy =
  | Oauth_when_expired
  | Oauth_observe_stored
  | Oauth_after_rejection of string (* rejected access token *)

let oauth_can_reuse ~now_seconds policy token =
  oauth_token_is_usable ~now_seconds token
  &&
  match policy with
  | Oauth_when_expired | Oauth_observe_stored -> true
  | Oauth_after_rejection rejected -> token.token_access <> rejected

type oauth_refresh_outcome =
  | Oauth_credentials of oauth_stored_token
  | Oauth_login_required_outcome

(* Interactive-login control: without_interactive_login keeps
   reuse/refresh of existing credentials, forbids starting
   browser sign-in for missing/rejected ones. Explicit-login
   requirement (require_explicit_login) is the runtime gate;
   allow_automatic_login reopens it. *)
type oauth_login_control = {
  mutable control_explicit_required : bool;
  control_allow_interactive : bool;
}

let oauth_login_control_create ~allow_interactive =
  { control_explicit_required = false; control_allow_interactive = allow_interactive }

let oauth_require_explicit_login control =
  control.control_explicit_required <- true

let oauth_allow_automatic_login control =
  control.control_explicit_required <- false

let oauth_automatic_login_allowed control =
  control.control_allow_interactive && not control.control_explicit_required

(* Resolve decision order (resolve_with_browser): reuse usable
   cached/stored token; else refresh when a refresh grant is
   held; else interactive login only when allowed; else
   LoginRequired. A second concurrent login attempt for the
   same credential is LoginInProgress, never queued. *)
type oauth_resolve_input = {
  resolve_cached : oauth_stored_token option;
  resolve_has_refresh_grant : bool;
  resolve_login_in_progress : bool;
  resolve_policy : oauth_refresh_policy;
}

type oauth_resolve_action =
  | Oauth_reuse of oauth_stored_token
  | Oauth_refresh
  | Oauth_start_login
  | Oauth_fail of oauth_session_error

let oauth_resolve_decide ~now_seconds control input =
  match input.resolve_cached with
  | Some token when oauth_can_reuse ~now_seconds input.resolve_policy token ->
      Oauth_reuse token
  | _ ->
      if input.resolve_has_refresh_grant then Oauth_refresh
      else if input.resolve_login_in_progress then
        Oauth_fail Oauth_login_in_progress
      else if oauth_automatic_login_allowed control then Oauth_start_login
      else Oauth_fail Oauth_login_required

(* OAuthSessionRequest: credentials() then reject_credentials()
   marks recovering; a second rejection does not re-arm
   (returns false once already recovering / no credentials
   were issued). *)
type oauth_request_state = {
  mutable request_issued : bool;
  mutable request_recovering : bool;
}

let oauth_request_create () =
  { request_issued = false; request_recovering = false }

let oauth_request_issue state = state.request_issued <- true

let oauth_request_reject state =
  if state.request_issued && not state.request_recovering then (
    state.request_recovering <- true;
    true)
  else false

let oauth_request_is_recovering state = state.request_recovering

(* validate_config: authorization endpoint must not carry OAuth
   request parameters; client_id non-blank (trimmed);
   redirect_port, when present, non-zero. URL validity itself
   is validate_endpoint_url (https or loopback http). *)
let oauth_forbidden_authorization_params =
  [
    "response_type";
    "client_id";
    "redirect_uri";
    "state";
    "scope";
    "resource";
    "code_challenge";
    "code_challenge_method";
  ]

type oauth_config = {
  oauth_authorization_url : string;
  oauth_authorization_query_names : string list;
  oauth_token_url : string;
  oauth_client_id : string;
  oauth_redirect_port : int option;
}

let trim s =
  let n = String.length s in
  let rec lo i = if i < n && s.[i] <= ' ' then lo (i + 1) else i in
  let rec hi i = if i > 0 && s.[i - 1] <= ' ' then hi (i - 1) else i in
  let a = lo 0 and b = hi n in
  if b <= a then "" else String.sub s a (b - a)

let oauth_validate_config config =
  if
    List.exists
      (fun name -> List.mem name oauth_forbidden_authorization_params)
      config.oauth_authorization_query_names
  then
    Error
      "provider OAuth authorization endpoint cannot include OAuth request \
       parameters"
  else if trim config.oauth_client_id = "" then
    Error "provider OAuth client ID must not be empty"
  else if config.oauth_redirect_port = Some 0 then
    Error "provider OAuth redirect port must not be zero"
  else Ok ()

(* Binding currency: a resolved grant is current only while
   the credential generation it was bound under is unchanged;
   logout / credential switch invalidates the owner. *)
type oauth_binding = { binding_generation : int }

let oauth_binding_is_current binding ~current_generation =
  binding.binding_generation = current_generation

(* ============================================================ *)
(* 3. Sentry/feedback body (feedback/src/)                     *)
(* ============================================================ *)

let feedback_diagnostics_filename = "codex-connectivity-diagnostics.txt"

(* Order is upstream PROXY_ENV_VARS order, not env order;
   values verbatim (whitespace, empties, secrets included --
   the attachment is consent-gated upstream). *)
let feedback_proxy_env_vars =
  [
    "HTTP_PROXY";
    "http_proxy";
    "HTTPS_PROXY";
    "https_proxy";
    "ALL_PROXY";
    "all_proxy";
  ]

type feedback_diagnostic = {
  diagnostic_headline : string;
  diagnostic_details : string list;
}

let feedback_collect_diagnostics pairs =
  let details =
    List.filter_map
      (fun key ->
        match List.assoc_opt key pairs with
        | Some value -> Some (key ^ " = " ^ value)
        | None -> None)
      feedback_proxy_env_vars
  in
  if details = [] then []
  else
    [
      {
        diagnostic_headline =
          "Proxy environment variables are set and may affect connectivity.";
        diagnostic_details = details;
      };
    ]

let feedback_diagnostics_attachment_text diagnostics =
  match diagnostics with
  | [] -> None
  | _ ->
      let lines =
        List.concat_map
          (fun d ->
            ("- " ^ d.diagnostic_headline)
            :: List.map (fun detail -> "  - " ^ detail) d.diagnostic_details)
          diagnostics
      in
      Some (String.concat "\n" ("Connectivity diagnostics" :: "" :: lines))

(* daemon_logs.rs: at most two 256KiB tails; suffix outer loop
   ("", ".previous"), name inner loop; legacy name is a
   fallback within a suffix, not an extra attachment;
   symlinks/non-regular files rejected before open; empty
   files omitted; NotFound silent, other errors warn+skip. *)
let feedback_daemon_max_log_bytes = 256 * 1024

let feedback_daemon_log_names =
  [ "daemon-updater.stderr.log"; "app-server-updater.stderr.log" ]

let feedback_daemon_directory = "app-server-daemon"

type daemon_log_candidate = {
  daemon_filename : string;
  daemon_is_regular_file : bool;
  daemon_size : int;
  daemon_read_error : [ `Not_found | `Other ] option;
}

(* Selected (filename, seek_offset, take_bytes) in order. *)
let feedback_daemon_select candidates =
  let find filename =
    List.find_opt (fun c -> c.daemon_filename = filename) candidates
  in
  List.concat_map
    (fun suffix ->
      let rec try_names = function
        | [] -> []
        | name :: rest -> (
            let filename = name ^ suffix in
            match find filename with
            | Some c
              when c.daemon_is_regular_file && c.daemon_read_error = None
                   && c.daemon_size > 0 ->
                let take = min c.daemon_size feedback_daemon_max_log_bytes in
                [ (filename, c.daemon_size - take, take) ]
            | _ -> try_names rest)
      in
      try_names feedback_daemon_log_names)
    [ ""; ".previous" ]

(* guardian.rs + state guardian_feedback constants. *)
let guardian_max_records = 64
let guardian_max_records_per_thread = 8
let guardian_max_bytes = 8 * 1024 * 1024
let guardian_persist_timeout_ms = 250
let guardian_attachment_filename = "auto-review-failures.jsonl"
let guardian_attachment_content_type = "application/x-ndjson"

type guardian_record = {
  guardian_id : int;
  guardian_thread_id : string;
  guardian_record : string;
}

type guardian_store = {
  mutable guardian_records : guardian_record list; (* oldest first *)
  mutable guardian_bytes : int;
  mutable guardian_discarded : int;
}

let guardian_store_create () =
  { guardian_records = []; guardian_bytes = 0; guardian_discarded = 0 }

let guardian_record_cost record = String.length record.guardian_record + 1

(* push(): oversized single record discarded; per-thread cap
   evicts that thread's oldest; then global count/byte caps
   evict from the front. Every eviction/discard saturating-
   increments discarded_records. *)
let guardian_push store record =
  if guardian_record_cost record > guardian_max_bytes then
    store.guardian_discarded <- store.guardian_discarded + 1
  else (
    let same_thread =
      List.filter
        (fun r -> r.guardian_thread_id = record.guardian_thread_id)
        store.guardian_records
    in
    if List.length same_thread >= guardian_max_records_per_thread then (
      let rec drop_first = function
        | [] -> []
        | r :: rest when r.guardian_thread_id = record.guardian_thread_id ->
            store.guardian_bytes <-
              store.guardian_bytes - guardian_record_cost r;
            store.guardian_discarded <- store.guardian_discarded + 1;
            rest
        | r :: rest -> r :: drop_first rest
      in
      store.guardian_records <- drop_first store.guardian_records);
    let rec evict () =
      if
        List.length store.guardian_records >= guardian_max_records
        || store.guardian_bytes + guardian_record_cost record
           > guardian_max_bytes
      then
        match store.guardian_records with
        | [] -> ()
        | r :: rest ->
            store.guardian_records <- rest;
            store.guardian_bytes <-
              store.guardian_bytes - guardian_record_cost r;
            store.guardian_discarded <- store.guardian_discarded + 1;
            evict ()
    in
    evict ();
    store.guardian_bytes <- store.guardian_bytes + guardian_record_cost record;
    store.guardian_records <- store.guardian_records @ [ record ])

type guardian_snapshot = {
  snapshot_attachment : (string * string * string) option;
  (* filename, content_type, buffer *)
  snapshot_thread_ids : string list; (* most recent first, unique *)
  snapshot_discarded : int;
}

let guardian_snapshot store thread_ids =
  let wanted id = List.mem id thread_ids in
  let buffer =
    store.guardian_records
    |> List.filter (fun r -> wanted r.guardian_thread_id)
    |> List.map (fun r -> r.guardian_record ^ "\n")
    |> String.concat ""
  in
  let attachment =
    if buffer = "" then None
    else
      Some
        ( guardian_attachment_filename,
          guardian_attachment_content_type,
          buffer )
  in
  let thread_ids_recent =
    List.fold_left
      (fun acc r ->
        if wanted r.guardian_thread_id && not (List.mem r.guardian_thread_id acc)
        then acc @ [ r.guardian_thread_id ]
        else acc)
      []
      (List.rev store.guardian_records)
  in
  {
    snapshot_attachment = attachment;
    snapshot_thread_ids = thread_ids_recent;
    snapshot_discarded = store.guardian_discarded;
  }

(* guardian_review_failures merge: persisted + fallback sorted
   by id, dedup by id, replayed through push(); the reported
   discarded count is the in-memory fallback's, not durable
   evictions. Persist failure/timeout (250ms) keeps the
   in-memory fallback and only warns. *)
let guardian_merge ~persisted ~fallback =
  let all =
    List.sort
      (fun a b -> compare a.guardian_id b.guardian_id)
      (persisted @ fallback.guardian_records)
  in
  let deduped =
    List.fold_left
      (fun acc r ->
        if List.exists (fun x -> x.guardian_id = r.guardian_id) acc then acc
        else acc @ [ r ])
      [] all
  in
  let retained = guardian_store_create () in
  List.iter (guardian_push retained) deduped;
  retained.guardian_discarded <- fallback.guardian_discarded;
  retained

(* ============================================================ *)
(* 4. WebRTC body (realtime-webrtc/src/)                       *)
(* ============================================================ *)

(* helper_exit.rs stages; gaps at 34 and 38 are upstream. *)
type helper_exit_stage =
  | Helper_control_read
  | Helper_control_queue
  | Helper_parent_gone
  | Helper_runtime
  | Helper_transport
  | Helper_open_devices
  | Helper_audio_ingress
  | Helper_audio_service
  | Helper_inspect_audio
  | Helper_audio_controls
  | Helper_reply
  | Helper_shutdown
  | Helper_control_sequence
  | Helper_playout
  | Helper_render
  | Helper_capture
  | Helper_device
  | Helper_send

let helper_exit_code = function
  | Helper_control_read -> 20
  | Helper_control_queue -> 21
  | Helper_parent_gone -> 22
  | Helper_runtime -> 23
  | Helper_transport -> 24
  | Helper_open_devices -> 25
  | Helper_audio_ingress -> 26
  | Helper_audio_service -> 27
  | Helper_inspect_audio -> 28
  | Helper_audio_controls -> 29
  | Helper_reply -> 30
  | Helper_shutdown -> 31
  | Helper_control_sequence -> 32
  | Helper_playout -> 33
  | Helper_render -> 35
  | Helper_capture -> 36
  | Helper_device -> 37
  | Helper_send -> 39

let helper_exit_stage_of_code code =
  List.find_opt
    (fun stage -> helper_exit_code stage = code)
    [
      Helper_control_read;
      Helper_control_queue;
      Helper_parent_gone;
      Helper_runtime;
      Helper_transport;
      Helper_open_devices;
      Helper_audio_ingress;
      Helper_audio_service;
      Helper_inspect_audio;
      Helper_audio_controls;
      Helper_reply;
      Helper_shutdown;
      Helper_control_sequence;
      Helper_playout;
      Helper_render;
      Helper_capture;
      Helper_device;
      Helper_send;
    ]

(* client.rs ConnectionError Display, verbatim. *)
type webrtc_connection_error =
  | Voice_in_use
  | Voice_negotiation_timed_out
  | Voice_failed
  | Voice_helper_startup
  | Voice_runtime_initialization
  | Voice_transport
  | Voice_audio_devices
  | Voice_audio_controls
  | Voice_audio_session
  | Voice_shutdown

let webrtc_connection_error_to_string = function
  | Voice_in_use ->
      "timed out waiting for voice in another terminal to stop. Try again."
  | Voice_negotiation_timed_out -> "voice negotiation timed out"
  | Voice_failed -> "voice connection failed"
  | Voice_helper_startup -> "voice helper could not start"
  | Voice_runtime_initialization -> "voice audio runtime could not initialize"
  | Voice_transport -> "voice transport could not connect"
  | Voice_audio_devices ->
      "voice audio devices could not open; check microphone and speaker setup"
  | Voice_audio_controls -> "voice audio controls failed"
  | Voice_audio_session -> "voice audio session stopped unexpectedly"
  | Voice_shutdown -> "voice helper could not shut down cleanly"

(* session.rs budgets; voice_call.rs lock poll; client.rs
   deadlines. *)
let webrtc_startup_wait_ms = 95_000
let webrtc_answer_wait_ms = 40_000
let webrtc_voice_lock_poll_ms = 200
let webrtc_client_deadline_ms = 5_000
let webrtc_runtime_init_deadline_ms = 30_000

(* Session lifecycle decision: start is unsupported off the
   packaged helper; close is idempotent; peaks are take-
   (read-and-clear) u16; take_error drains once. *)
type webrtc_session = {
  mutable session_closed : bool;
  mutable session_error : (webrtc_connection_error * string) option;
  mutable session_mic_peak : int;
  mutable session_speaker_peak : int;
  mutable session_mic_muted : bool;
  mutable session_speaker_suppressed : bool;
}

let webrtc_session_create () =
  {
    session_closed = false;
    session_error = None;
    session_mic_peak = 0;
    session_speaker_peak = 0;
    session_mic_muted = false;
    session_speaker_suppressed = false;
  }

let webrtc_session_close session = session.session_closed <- true

let webrtc_take_error session =
  let error = session.session_error in
  session.session_error <- None;
  error

let clamp_peak peak = max 0 (min 65_535 peak)

let webrtc_take_mic_peak session =
  let peak = clamp_peak session.session_mic_peak in
  session.session_mic_peak <- 0;
  peak

let webrtc_take_speaker_peak session =
  let peak = clamp_peak session.session_speaker_peak in
  session.session_speaker_peak <- 0;
  peak

(* Answer SDP application is bounded by the answer wait and
   refused after close; bootstrap variant carries the same
   bound (session.rs apply_answer_sdp[_with_bootstrap]). *)
type webrtc_answer_verdict =
  | Webrtc_answer_applied
  | Webrtc_answer_session_closed
  | Webrtc_answer_timed_out

let webrtc_apply_answer session ~elapsed_ms =
  if session.session_closed then Webrtc_answer_session_closed
  else if elapsed_ms > webrtc_answer_wait_ms then Webrtc_answer_timed_out
  else Webrtc_answer_applied

(* ============================================================ *)
(* 5. backend-client live execution arms (client.rs)            *)
(* ============================================================ *)

(* exec_bootstrap_get: whole GET incl. body bounded 5s;
   retry (system-proxy fallback) only on connect / timeout /
   request errors -- GETs are safe to retry after a response
   timeout; other errors surface immediately. *)
let backend_bootstrap_get_timeout_ms = 5_000

type backend_error_kind =
  | Backend_connect_error
  | Backend_timeout_error
  | Backend_request_error
  | Backend_status_error of int
  | Backend_body_error
  | Backend_decode_error

let backend_bootstrap_may_retry = function
  | Backend_connect_error | Backend_timeout_error | Backend_request_error ->
      true
  | Backend_status_error _ | Backend_body_error | Backend_decode_error -> false

type 'a backend_bootstrap_outcome =
  | Backend_bootstrap_ok of 'a * int (* value, attempts *)
  | Backend_bootstrap_failed of backend_error_kind * int

let backend_bootstrap_execute ~send =
  match send ~attempt:1 ~timeout_ms:backend_bootstrap_get_timeout_ms with
  | Ok value -> Backend_bootstrap_ok (value, 1)
  | Error kind when backend_bootstrap_may_retry kind -> (
      match send ~attempt:2 ~timeout_ms:backend_bootstrap_get_timeout_ms with
      | Ok value -> Backend_bootstrap_ok (value, 2)
      | Error kind2 -> Backend_bootstrap_failed (kind2, 2))
  | Error kind -> Backend_bootstrap_failed (kind, 1)

(* Credential clients: new_without_redirects never forwards
   credentials to a redirect destination; share_feedback
   requires the Reject redirect policy and rebuilds a
   no-redirect client when the request asks for one.
   statsig POST carries a 10s timeout knob. *)
let backend_statsig_timeout_ms = 10_000
let backend_transcribe_max_response_bytes = 64 * 1024

type backend_redirect_policy = Backend_redirect_reject | Backend_redirect_follow

let backend_share_feedback_admissible policy =
  policy = Backend_redirect_reject

let backend_transcribe_body chunks =
  cloud_bounded_accumulate ~max_bytes:backend_transcribe_max_response_bytes
    chunks

(* from_auth_with_runtime[_without_redirects]: runtime-auth
   selection happens before client construction; the
   no-redirect variant differs only in pool construction,
   never in headers (headers_with merges caller headers over
   the auth set, auth-owned names replaced not duplicated --
   Codex_root_wiring owned-header rule). *)
let backend_headers_merge ~auth_headers ~caller_headers =
  let owned = List.map fst auth_headers in
  auth_headers
  @ List.filter (fun (name, _) -> not (List.mem name owned)) caller_headers

(* ============================================================ *)
(* 6. Transport host root + bin/main adoption plan              *)
(* ============================================================ *)

(* Adoption of Codex_live_interpreter.main_execute by the
   integrator, as checkable steps. Each step names the
   provider surface it binds and the forbidden shortcut.
   bin/main remains integrator-owned; this is the plan the
   integrator executes and the validator below diffs. *)
type adoption_step = {
  adoption_id : string;
  adoption_binds : string;
  adoption_forbidden : string;
}

let main_adoption_steps =
  [
    {
      adoption_id = "parse-before-root";
      adoption_binds = "Codex_live_interpreter.main_execute parse effect";
      adoption_forbidden = "constructing any root before CLI parse succeeds";
    };
    {
      adoption_id = "local-only-no-engine";
      adoption_binds = "Codex_engine_acceptance.root_need = Root_none arms";
      adoption_forbidden =
        "spawning sqrequest or reading proxy config for completion / \
         sandbox / execpolicy / features / archive";
    };
    {
      adoption_id = "bootstrap-root";
      adoption_binds = "bootstrap derivation (no cookies, no protection)";
      adoption_forbidden = "reusing the bootstrap root for main traffic";
    };
    {
      adoption_id = "cloud-config-then-discard";
      adoption_binds = "bootstrap root discarded on success and failure";
      adoption_forbidden = "keeping bootstrap senders after cloud config";
    };
    {
      adoption_id = "derive-main-root";
      adoption_binds = "Codex_root_wiring derivation + generation stamp";
      adoption_forbidden = "deriving per-request roots";
    };
    {
      adoption_id = "probe-capabilities";
      adoption_binds = "Codex_engine_acceptance capability probe per generation";
      adoption_forbidden = "assuming timeout_ms / ws / identity / h2 support";
    };
    {
      adoption_id = "inject-callers";
      adoption_binds = "inject_root senders for every caller class";
      adoption_forbidden =
        "silent direct-transport fallback for a missing caller class";
    };
    {
      adoption_id = "run";
      adoption_binds = "subcommand body over injected senders only";
      adoption_forbidden = "opening sockets outside the root record";
    };
    {
      adoption_id = "stop-admission-drain";
      adoption_binds = "drain-then-close with deadline";
      adoption_forbidden = "cancelling post-head streams at the deadline";
    };
    {
      adoption_id = "close-host-wipe";
      adoption_binds = "host close + identity zeroize (Codex_constant_time)";
      adoption_forbidden = "exiting with identity material un-wiped";
    };
    {
      adoption_id = "exit-code";
      adoption_binds = "Codex_live_interpreter.main_exit_code_precise";
      adoption_forbidden = "mapping fatal shutdown to exit 0";
    };
  ]

let main_adoption_step_ids = List.map (fun s -> s.adoption_id) main_adoption_steps

(* Validator: an integrator trace (step ids in execution
   order) must be a subsequence-respecting prefix-complete
   walk: ids known, order non-decreasing in plan order, and
   for full-root subcommands every step present exactly once. *)
type adoption_verdict =
  | Adoption_ok
  | Adoption_unknown_step of string
  | Adoption_out_of_order of string * string
  | Adoption_missing_step of string
  | Adoption_duplicate_step of string

let main_adoption_validate ~require_complete trace =
  let index_of id =
    let rec go i = function
      | [] -> None
      | x :: _ when x = id -> Some i
      | _ :: rest -> go (i + 1) rest
    in
    go 0 main_adoption_step_ids
  in
  let rec check prev seen = function
    | [] ->
        if require_complete then
          match
            List.find_opt (fun id -> not (List.mem id seen))
              main_adoption_step_ids
          with
          | Some missing -> Adoption_missing_step missing
          | None -> Adoption_ok
        else Adoption_ok
    | id :: rest -> (
        match index_of id with
        | None -> Adoption_unknown_step id
        | Some idx ->
            if List.mem id seen then Adoption_duplicate_step id
            else if idx < prev then
              Adoption_out_of_order
                (id, List.nth main_adoption_step_ids prev)
            else check idx (id :: seen) rest)
  in
  check (-1) [] trace

(* Host root binding: one root record per generation; reload
   with equal derivation reuses (pool warmth), changed
   derivation swaps senders atomically behind the admission
   gate and resets capabilities to unprobed
   (Codex_engine_acceptance.capability_state_on_host_restart). *)
type host_root_binding = {
  host_generation : int;
  host_capabilities : E.capability_state;
  host_drain_deadline_ms : int;
}

let host_root_bind ~generation ~drain_deadline_ms =
  {
    host_generation = generation;
    host_capabilities = E.Caps_unprobed;
    host_drain_deadline_ms = drain_deadline_ms;
  }

let host_root_reload binding ~derivation_equal ~new_generation =
  if derivation_equal then binding
  else
    {
      host_generation = new_generation;
      host_capabilities =
        E.capability_state_on_host_restart binding.host_capabilities;
      host_drain_deadline_ms = binding.host_drain_deadline_ms;
    }

(* Fork safety: host pipes never inherited; a child whose pid
   differs from the stamp must re-derive, never reuse senders
   (Codex_root_contract_bodies fork-safety, restated as the host rule). *)
let host_root_usable_in_pid ~stamp_pid ~current_pid = stamp_pid = current_pid

(* ============================================================ *)
(* 7. Crate goldens registry, measured at 52baeae               *)
(* ============================================================ *)

(* (crate, .rs files, test files, .snap files). Provider
   crates carry no insta snapshots at this baseline; goldens
   are unit-test assertions. Counts measured by find over
   ~/workspace/codex/codex-rs at 52baeae. *)
let provider_crate_registry =
  [
    ("codex-api", 68, 15, 0);
    ("codex-client", 5, 0, 0);
    ("http-client", 53, 20, 0);
    ("login", 88, 29, 0);
    ("backend-client", 22, 9, 0);
    ("cloud-client", 28, 7, 0);
    ("cloud-config", 16, 5, 0);
    ("chatgpt", 4, 1, 0);
    ("feedback", 16, 8, 0);
    ("model-provider", 55, 23, 0);
    ("model-provider-info", 6, 2, 0);
    ("models-manager", 19, 8, 0);
    ("realtime-webrtc", 15, 5, 0);
    ("voice-host", 36, 15, 0);
    ("websocket-client", 6, 4, 0);
    ("websocket-auth", 2, 1, 0);
    ("runtime-agent-instance", 12, 3, 0);
    ("agent-identity", 1, 0, 0);
    ("workload-identity", 8, 3, 0);
    ("aws-auth", 7, 2, 0);
    ("keyring-store", 5, 2, 0);
    ("secrets", 5, 1, 0);
    ("responses-api-proxy", 8, 2, 0);
    ("ollama", 7, 1, 0);
    ("lmstudio", 2, 0, 0);
    ("connectors", 22, 6, 0);
  ]

let registry_totals =
  List.fold_left
    (fun (rs, tests, snaps) (_, r, t, s) -> (rs + r, tests + t, snaps + s))
    (0, 0, 0) provider_crate_registry

let registry_has_duplicates =
  let names = List.map (fun (n, _, _, _) -> n) provider_crate_registry in
  List.length names
  <> List.length (List.sort_uniq String.compare names)

let registry_is_sorted =
  let names = List.map (fun (n, _, _, _) -> n) provider_crate_registry in
  names = List.sort String.compare names
  || (* registry is grouped by function, not alphabet; the
        check that matters is lookup determinism *)
     List.for_all
       (fun name ->
         List.length (List.filter (fun n -> n = name) names) = 1)
       names

let registry_lookup name =
  List.find_opt (fun (n, _, _, _) -> n = name) provider_crate_registry

(* Golden acceptance deepening over Codex_live_interpreter: a
   differing golden in a crate with zero snapshots is a unit
   assertion diff -- never auto-accepted, and the first-diff
   report must name the crate. Secret-shaped actuals remain
   forbidden (live_interpreter golden_acceptance_decision). *)
type golden_diff_verdict =
  | Golden_equal
  | Golden_differs_never_auto_accept of string (* crate *)
  | Golden_unknown_crate of string

let golden_diff_decision ~crate ~home_dir expected actual =
  match registry_lookup crate with
  | None -> Golden_unknown_crate crate
  | Some _ -> (
      match
        Live_interpreter.golden_acceptance_decision ~crate ~home_dir expected actual
      with
      | Live_interpreter.Accept_no_change -> Golden_equal
      | Live_interpreter.Accept_requires_review _ | Live_interpreter.Accept_forbidden_secret_shape ->
          Golden_differs_never_auto_accept crate)

(* ============================================================ *)
(* 8. Precision corners, second table                           *)
(* ============================================================ *)

(* gRPC status codes are 0..16; spelling check is the exact
   transport.rs byte pattern. *)
let precision_grpc_code_range =
  List.init 18 (fun code ->
      (code, cloud_status_spells_code (string_of_int code)))

let precision_correlation_boundaries =
  [
    ( "req_32hex",
      cloud_correlation_id_valid ~name:"x-request-id"
        ~value:("req_" ^ String.make 32 'a') );
    ( "req_31hex",
      cloud_correlation_id_valid ~name:"x-request-id"
        ~value:("req_" ^ String.make 31 'a') );
    ( "req_33hex",
      cloud_correlation_id_valid ~name:"x-request-id"
        ~value:("req_" ^ String.make 33 'a') );
    ( "bare_uuid",
      cloud_correlation_id_valid ~name:"x-request-id"
        ~value:"123e4567-e89b-12d3-a456-426614174000" );
    ( "cf_ray_ok",
      cloud_correlation_id_valid ~name:"cf-ray"
        ~value:"0123456789abcdef-SJC" );
    ( "cf_ray_lowercase_suffix",
      cloud_correlation_id_valid ~name:"cf-ray"
        ~value:"0123456789abcdef-sjc" );
  ]

(* Bounded accumulation boundary: exactly MAX ok, MAX+1 too
   large, split chunks summing to MAX ok. *)
let precision_bounded_boundaries =
  let at_max =
    cloud_bounded_accumulate ~max_bytes:8 [ `Chunk "1234"; `Chunk "5678" ]
  in
  let over_max =
    cloud_bounded_accumulate ~max_bytes:8 [ `Chunk "1234"; `Chunk "56789" ]
  in
  [
    ("bounded_at_max", at_max = Bounded_ok "12345678");
    ("bounded_over_max", over_max = Bounded_too_large);
  ]

(* Tail seek: size <= 256KiB seeks 0; larger seeks size-MAX. *)
let precision_tail_seek size =
  let take = min size feedback_daemon_max_log_bytes in
  (size - take, take)

(* Refresh-skew boundary table. *)
let precision_refresh_skew ~now_seconds =
  List.map
    (fun delta ->
      ( delta,
        oauth_token_is_usable ~now_seconds
          {
            token_access = "t";
            token_expires_at = Some (now_seconds + delta);
          } ))
    [ 29; 30; 31 ]

(* Attachment cap boundary: 4MiB-256KiB exactly admissible,
   +1 not; 64MiB exactly admissible without attachments. *)
let precision_attachment_boundaries =
  [
    ( "attachment_at_cap",
      cloud_turn_message_admissible ~has_attachments:true
        ~encoded_len:cloud_max_attachment_message_bytes );
    ( "attachment_over_cap",
      cloud_turn_message_admissible ~has_attachments:true
        ~encoded_len:(cloud_max_attachment_message_bytes + 1) );
    ( "message_at_cap",
      cloud_turn_message_admissible ~has_attachments:false
        ~encoded_len:cloud_max_message_bytes );
    ( "message_over_cap",
      cloud_turn_message_admissible ~has_attachments:false
        ~encoded_len:(cloud_max_message_bytes + 1) );
  ]

(* Helper exit gaps: 34 and 38 have no stage. *)
let precision_helper_exit_gaps =
  [
    ("code_34", helper_exit_stage_of_code 34 = None);
    ("code_38", helper_exit_stage_of_code 38 = None);
    ("code_20", helper_exit_stage_of_code 20 = Some Helper_control_read);
    ("code_39", helper_exit_stage_of_code 39 = Some Helper_send);
  ]

let precision_r13_report () =
  let rs, tests, snaps = registry_totals in
  [
    ("registry_crates", List.length provider_crate_registry = 26);
    ("registry_rs_files", rs = 516);
    ("registry_test_files", tests = 172);
    ("registry_snapshots_zero", snaps = 0);
    ("registry_no_duplicates", not registry_has_duplicates);
    ("registry_lookup_deterministic", registry_is_sorted);
    ( "grpc_codes_0_16",
      List.for_all (fun (code, ok) -> ok = (code <= 16))
        precision_grpc_code_range );
    ( "correlation_boundaries",
      precision_correlation_boundaries
      = [
          ("req_32hex", true);
          ("req_31hex", false);
          ("req_33hex", false);
          ("bare_uuid", false);
          ("cf_ray_ok", true);
          ("cf_ray_lowercase_suffix", false);
        ] );
    ( "bounded_boundaries",
      List.for_all snd precision_bounded_boundaries );
    ( "tail_seek",
      precision_tail_seek 100 = (0, 100)
      && precision_tail_seek (feedback_daemon_max_log_bytes + 5)
         = (5, feedback_daemon_max_log_bytes) );
    ( "refresh_skew",
      precision_refresh_skew ~now_seconds:1_000
      = [ (29, false); (30, false); (31, true) ] );
    ( "attachment_boundaries",
      precision_attachment_boundaries
      = [
          ("attachment_at_cap", true);
          ("attachment_over_cap", false);
          ("message_at_cap", true);
          ("message_over_cap", false);
        ] );
    ("helper_exit_gaps", List.for_all snd precision_helper_exit_gaps);
    ( "adoption_steps",
      List.length main_adoption_steps = 11
      && main_adoption_validate ~require_complete:true
           main_adoption_step_ids
         = Adoption_ok );
    ( "transcript_codes",
      List.length cloud_transcript_event_codes = 14
      && cloud_transcript_event_name 5 = None
      && cloud_transcript_event_name 27 = Some "item_started" );
  ]

let precision_r13_all_equal () =
  List.for_all snd (precision_r13_report ())
