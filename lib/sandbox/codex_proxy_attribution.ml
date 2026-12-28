(* Network-proxy connection attribution + blocked-response wording.

   Upstream (openai/codex 52baeae):
   - codex-rs/network-proxy/src/attribution.rs (frame codec +
     BindConnectionAttribution service semantics)
   - codex-rs/network-proxy/src/proxy/execution_scope.rs
     (ExecutionScope registration/lifetime, for_execution)
   - codex-rs/network-proxy/src/runtime.rs (register/unregister
     execution, for_execution_token / for_environment_id)
   - codex-rs/network-proxy/src/reasons.rs, responses.rs
     (blocked header/message wording)
   - codex-rs/network-proxy/src/process_log_metadata.rs

   The proxy listeners/TLS/MITM executor stays network-proxy track
   (OCCX-054/067); this module is the attribution boundary the
   linux-sandbox bridge and the shared ingress share. The token
   itself is a credential: it is only ever compared/registered
   here, never logged. No ococ code exists for this surface
   (ococ has no network proxy); env-key extraction on the sandbox
   side is Codex_linux_managed_proxy_routing. *)

(* Internal handoff from the trusted Linux proxy bridge. *)
let proxy_attribution_token_env_key = "CODEX_NETWORK_PROXY_ATTRIBUTION"

let attribution_frame_magic = "\000CDXPXY1"
let max_attribution_token_len = 128
let attribution_frame_timeout_secs = 3.0

(* ---- frame codec (write_attribution_frame / read side) ---- *)

type attribution_error =
  | Attribution_empty_connection
  | Attribution_invalid_frame
  | Attribution_invalid_token_length
  | Attribution_token_not_utf8
  | Attribution_frame_timed_out
  | Attribution_unknown_token
  | Attribution_environment_mismatch
  | Attribution_truncated_frame

let attribution_error_message = function
  | Attribution_empty_connection -> "empty proxy connection"
  | Attribution_invalid_frame -> "invalid network proxy attribution frame"
  | Attribution_invalid_token_length ->
      "invalid network proxy attribution token length"
  | Attribution_token_not_utf8 ->
      "network proxy attribution token is not UTF-8"
  | Attribution_frame_timed_out ->
      "network proxy attribution frame timed out"
  | Attribution_unknown_token -> "unknown network proxy attribution token"
  | Attribution_environment_mismatch ->
      "network proxy attribution environment mismatch"
  (* read_exact EOF inside the frame: io UnexpectedEof with the
     std "failed to fill whole buffer" wording (round 80: a
     truncated frame read as InvalidData here). *)
  | Attribution_truncated_frame -> "failed to fill whole buffer"

(* io::ErrorKind projection of each failure. *)
let attribution_error_kind = function
  | Attribution_empty_connection | Attribution_truncated_frame ->
      "unexpected_eof"
  | Attribution_invalid_frame | Attribution_invalid_token_length
  | Attribution_token_not_utf8 ->
      "invalid_data"
  | Attribution_frame_timed_out -> "timed_out"
  | Attribution_unknown_token | Attribution_environment_mismatch ->
      "permission_denied"

let attribution_token_length_valid len =
  len > 0 && len <= max_attribution_token_len

(* write_attribution_frame: magic, u16 BE length, token bytes.
   Length validation wording differs write-side for the u16
   conversion arm (unreachable after the 128 cap, kept verbatim). *)
let write_attribution_frame token =
  let len = String.length token in
  if not (attribution_token_length_valid len) then
    Error "invalid network proxy attribution token length"
  else if len > 0xffff then
    Error "network proxy attribution token is too long"
  else
    Ok
      (attribution_frame_magic
      ^ String.make 1 (Char.chr ((len lsr 8) land 0xff))
      ^ String.make 1 (Char.chr (len land 0xff))
      ^ token)

let is_valid_utf8 s =
  let n = String.length s in
  let rec go i =
    if i >= n then true
    else
      let c = Char.code s.[i] in
      if c < 0x80 then go (i + 1)
      else if c >= 0xc2 && c <= 0xdf then cont i 1 0x80
      else if c >= 0xe0 && c <= 0xef then cont i 2 0x800
      else if c >= 0xf0 && c <= 0xf4 then cont i 3 0x10000
      else false
  and cont i extra min_value =
    if i + extra >= n then false
    else
      let rec read k acc =
        if k > extra then Some acc
        else
          let c = Char.code s.[i + k] in
          if c land 0xc0 <> 0x80 then None
          else read (k + 1) ((acc lsl 6) lor (c land 0x3f))
      in
      let lead_mask = match extra with 1 -> 0x1f | 2 -> 0x0f | _ -> 0x07 in
      match read 1 (Char.code s.[i] land lead_mask) with
      | Some value ->
          value >= min_value && value <= 0x10ffff
          && not (value >= 0xd800 && value <= 0xdfff)
          && go (i + extra + 1)
      | None -> false
  in
  go 0

(* read_attribution_token over an already-peeked stream prefix:
   - empty connection is UnexpectedEof, never "no attribution";
   - a first byte other than the magic NUL means no frame (the
     bytes belong to the proxy protocol, peek does not consume);
   - a NUL first byte commits to the frame: exact magic, u16 BE
     length in 1..=128, UTF-8 token, all inside the 3s timeout
     (host enforces the timeout; [timed_out] reports it).
   Returns the token and bytes consumed. *)
let read_attribution_token ~peeked ~timed_out =
  if String.length peeked = 0 then Error Attribution_empty_connection
  else if peeked.[0] <> attribution_frame_magic.[0] then Ok (None, 0)
  else if timed_out then Error Attribution_frame_timed_out
  else if String.length peeked < 8 then
    (* A short prefix that still matches the magic so far is a
       truncated frame (read_exact EOF); a diverging byte is
       the invalid-frame arm. *)
    if String.sub attribution_frame_magic 0 (String.length peeked)
       = peeked
    then Error Attribution_truncated_frame
    else Error Attribution_invalid_frame
  else if String.sub peeked 0 8 <> attribution_frame_magic then
    Error Attribution_invalid_frame
  else if String.length peeked < 10 then
    Error Attribution_truncated_frame
  else
    let token_len =
      (Char.code peeked.[8] lsl 8) lor Char.code peeked.[9]
    in
    if not (attribution_token_length_valid token_len) then
      Error Attribution_invalid_token_length
    else if String.length peeked < 10 + token_len then
      Error Attribution_truncated_frame
    else
      let token = String.sub peeked 10 token_len in
      if not (is_valid_utf8 token) then Error Attribution_token_not_utf8
      else Ok (Some token, 10 + token_len)

(* ---- execution attribution registry (runtime.rs) ---- *)

type execution_attribution = {
  environment_id : string;
  execution_id : string;
  mutable file_credentials_revoked : bool;
}

type attribution_registry = {
  by_token : (string, execution_attribution) Hashtbl.t;
  base_environment_id : string option;
  base_execution_id : string option;
}

let attribution_registry_create ?base_environment_id ?base_execution_id
    () =
  { by_token = Hashtbl.create 8; base_environment_id; base_execution_id }

(* register_execution: a token may be registered once. *)
let register_execution registry ~token ~environment_id ~execution_id =
  if Hashtbl.mem registry.by_token token then
    Error "network proxy attribution token is already in use"
  else (
    Hashtbl.replace registry.by_token token
      { environment_id; execution_id; file_credentials_revoked = false };
    Ok ())

(* unregister_execution (ExecutionScope drop): removes the token and
   revokes its file credentials; existing TLS connections retain
   the credential table itself. *)
let unregister_execution registry ~token =
  match Hashtbl.find_opt registry.by_token token with
  | None -> ()
  | Some attribution ->
      Hashtbl.remove registry.by_token token;
      attribution.file_credentials_revoked <- true

let revoke_execution_file_credentials registry ~token =
  match Hashtbl.find_opt registry.by_token token with
  | None -> ()
  | Some attribution -> attribution.file_credentials_revoked <- true

(* install_config revokes every execution's file credentials. *)
let revoke_all_file_credentials registry =
  Hashtbl.iter
    (fun _ attribution -> attribution.file_credentials_revoked <- true)
    registry.by_token

(* Bound state view: what for_execution_token / for_environment_id
   stamp onto the cloned proxy state. *)
type bound_state = {
  bound_environment_id : string option;
  bound_execution_id : string option;
  bound_file_credentials : execution_attribution option;
}

let for_execution_token registry ~token =
  match Hashtbl.find_opt registry.by_token token with
  | None -> None
  | Some attribution ->
      Some
        {
          bound_environment_id = Some attribution.environment_id;
          bound_execution_id = Some attribution.execution_id;
          bound_file_credentials = Some attribution;
        }

(* for_environment_id: no file credentials, environment falls back
   to the base state's; the base execution id is retained
   (..self.clone() upstream, round 80: this copy dropped it). *)
let for_environment_id registry ~environment_id =
  {
    bound_environment_id =
      (match environment_id with
       | Some _ as e -> e
       | None -> registry.base_environment_id);
    bound_execution_id = registry.base_execution_id;
    bound_file_credentials = None;
  }

(* BindConnectionAttribution::serve decision: token present ->
   bound state or PermissionDenied; absent -> environment state.
   An expected environment that disagrees with the bound state is
   PermissionDenied. *)
let bind_connection_attribution registry ~token ~expected_environment_id =
  let bound =
    match token with
    | Some token -> (
        match for_execution_token registry ~token with
        | Some bound -> Ok bound
        | None -> Error Attribution_unknown_token)
    | None ->
        Ok (for_environment_id registry ~environment_id:expected_environment_id)
  in
  match bound with
  | Error _ as e -> e
  | Ok bound -> (
      match (expected_environment_id, bound.bound_environment_id) with
      | Some expected, Some actual when actual <> expected ->
          Error Attribution_environment_mismatch
      | _ -> Ok bound)

(* ---- execution_scope.rs for_execution decisions ---- *)

type execution_scope = {
  scope_environment_id : string;
  scope_execution_id : string;
  scope_managed_allowed_domains_only : bool;
  mutable scope_policy_decider_present : bool;
}

(* for_execution: scoping an already-scoped proxy is refused;
   registration failure propagates; a fallback decider fills only
   an absent one; strict attachment allowlists
   (managed_allowed_domains_only) drop the decider entirely so
   approval callbacks cannot expand them. *)
let for_execution_decision ~already_scoped ~has_policy_decider
    ~has_fallback_decider ~managed_allowed_domains_only =
  if already_scoped then
    Error "cannot scope an execution-scoped network proxy"
  else
    let decider = has_policy_decider || has_fallback_decider in
    Ok (decider && not managed_allowed_domains_only)

let credential_files_require_scope_error =
  "credential files require an execution-scoped proxy"

let credential_file_execution_ended_error =
  "credential file execution has ended"

(* wait_for_remote_policy_deciders: an unscoped proxy cannot
   establish the boundary, so its wait remains pending. *)
type decider_wait = Wait_for_scope_close | Wait_pending_forever

let decider_wait_of_scope = function
  | Some _ -> Wait_for_scope_close
  | None -> Wait_pending_forever

(* ---- process_log_metadata.rs ---- *)

(* Registry-issued identity of the executor that launched a process;
   comes from the executor, never the controller. Correlation
   metadata only; these values do not authorize network requests. *)
type executor_log_identity = {
  log_environment_id : string;
  log_registration_id : string;
}

type network_proxy_process_log_metadata = {
  log_thread_id : string option;
  log_tool_call_id : string option;
  log_executor_identity : executor_log_identity option;
}

let empty_process_log_metadata =
  {
    log_thread_id = None;
    log_tool_call_id = None;
    log_executor_identity = None;
  }

(* ---- reasons.rs ---- *)

let reason_denied = "denied"
let reason_method_not_allowed = "method_not_allowed"
let reason_mitm_hook_denied = "mitm_hook_denied"
let reason_mitm_required = "mitm_required"
let reason_not_allowed = "not_allowed"
let reason_not_allowed_local = "not_allowed_local"
let reason_policy_denied = "policy_denied"
let reason_proxy_disabled = "proxy_disabled"
let reason_unix_socket_unsupported = "unix_socket_unsupported"

(* ---- responses.rs blocked wording ---- *)

let blocked_header_value reason =
  if reason = reason_not_allowed || reason = reason_not_allowed_local then
    "blocked-by-allowlist"
  else if reason = reason_denied then "blocked-by-denylist"
  else if reason = reason_method_not_allowed then "blocked-by-method-policy"
  else if reason = reason_mitm_hook_denied then "blocked-by-mitm-hook"
  else if reason = reason_mitm_required then "blocked-by-mitm-required"
  else "blocked-by-policy"

let blocked_message reason =
  if reason = reason_not_allowed then "Domain not in allowlist."
  else if reason = reason_not_allowed_local then
    "Sandbox policy blocks local/private network addresses."
  else if reason = reason_denied then "Domain denied by the sandbox policy."
  else if reason = reason_method_not_allowed then
    "Method not allowed in limited mode."
  else if reason = reason_mitm_hook_denied then
    "HTTPS request denied by MITM hook policy."
  else if reason = reason_mitm_required then
    "MITM required for limited HTTPS."
  else if reason = reason_proxy_disabled then "network proxy is disabled"
  else "Request blocked by network policy."

(* blocked_text_response shape: 403, text/plain, x-proxy-error.
   blocked_message_with_policy currently ignores the policy details
   upstream (reason/host unused) and returns the same message. *)
type blocked_response = {
  status : int;
  content_type : string;
  x_proxy_error : string;
  body : string;
}

let blocked_text_response reason =
  {
    status = 403;
    content_type = "text/plain";
    x_proxy_error = blocked_header_value reason;
    body = blocked_message reason;
  }

let blocked_fallback_body = "blocked"

(* text_response / json_response header shapes; JSON serialization
   failure logs and falls back to "{}". *)
let text_response_content_type = "text/plain"
let json_response_content_type = "application/json"
let json_response_fallback_body = "{}"
let json_serialize_failure_log_prefix = "failed to serialize JSON response: "
let json_build_failure_log_prefix = "failed to build JSON response: "
