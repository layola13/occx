(* MITM forwarding engine + managed-CA artifact semantics
   (sandbox side). Transcription only: no TLS handshake runs, no
   certificate is issued, no socket is opened; the engine below
   is the executable decision/state machine upstream's async
   executor drives. 12h hard rule.
   Upstream (codex 52baeae) bodies no earlier sandbox module
   transcribed: network-proxy/src/mitm.rs (936: MitmState::new,
   mitm_stream extension extraction + upstream selection +
   review-handshake semaphore/deadline, handle_mitm_request
   per-request review + hop-by-hop authority/stripped-auth
   marking, evaluate_mitm_policy order, forward_request order,
   PendingJwt::install re-evaluation, placeholders_match,
   credential_destination, apply_request_credentials,
   InspectStream poll/log semantics, extract_request_host,
   authority_header_value, path_and_query/path_for_log) and
   network-proxy/src/certs.rs (1357: ManagedMitmCa load/create/
   external-file validation wordings, artifact naming/locking/
   pruning, trust-bundle path recognition, DER item length,
   external CA size bound). Hook evaluation, credential
   injection, JWT grant resolution, SigV4 signing and body
   secret substitution enter as injected decisions (their own
   surfaces are in Codex_proxy_upstream_policy,
   Codex_credential_broker_live_table, Codex_aws_sigv4_signing,
   Codex_network_proxy_request_policy).
   Reuse (iron rule, copy-style): normalize_host from
   Codex_domain_matcher, sha256_hex from
   Codex_linux_helper_mounts for artifact content-hash names.
   ococ checked: no MITM/CA equivalent. Verbatim copy: bounds,
   reasons, log lines and error wordings 1:1; no key material. *)
module Dm = Codex_domain_matcher
module Hm = Codex_linux_helper_mounts
(* ---- constants (mitm.rs / certs.rs) ---- *)
let mitm_inspect_bodies = false
let mitm_max_body_bytes = 4096
let review_handshake_timeout_secs = 10
let review_handshake_slots = 32
let max_external_ca_file_bytes = 1024 * 1024
let managed_mitm_ca_dir = "proxy"
let managed_mitm_ca_artifact_lock = ".artifacts.lock"
let managed_mitm_ca_cert_prefix = "ca"
let managed_mitm_ca_trust_bundle_prefix = "ca-bundle"
let managed_mitm_external_ca_dir = "external"
let ssl_cert_dir_env_key = "SSL_CERT_DIR"
let reason_mitm_hook_denied = "mitm_hook_denied"
let reason_method_not_allowed = "method_not_allowed"
let reason_policy_denied = "policy_denied"
let missing_mitm_state_error = "missing MITM state"
let missing_app_state_error = "missing app state"
let missing_proxy_target_error = "missing proxy target"
let too_many_review_handshakes_error = "too many pending review handshakes"
let review_handshake_timed_out_error = "review TLS handshake timed out"
let mitm_handshake_error err = "MITM handshake error: " ^ err
let mitm_serve_error err = "MITM serve error: " ^ err
let mitm_upstream_error_body = "mitm upstream error"
let tunnel_destination_mismatch_body = "tunnel destination mismatch"
let connect_inside_mitm_body = "CONNECT not supported inside MITM"
let host_mismatch_body = "host mismatch"
type scheme = Http | Https
let scheme_to_string = function Http -> "http" | Https -> "https"
let scheme_default_port = function Http -> 80 | Https -> 443
type network_mode = Full | Limited
(* Limited allows only GET/HEAD/OPTIONS (allows_method). *)
let mode_allows_method mode method_ = match mode with
  | Full -> true
  | Limited -> List.mem method_ [ "GET"; "HEAD"; "OPTIONS" ]
let starts_with ~prefix s = String.length s >= String.length prefix
  && String.sub s 0 (String.length prefix) = prefix
let ends_with ~suffix s = String.length s >= String.length suffix
  && String.sub s (String.length s - String.length suffix)
       (String.length suffix)
     = suffix
let eq_ignore_case a b = String.lowercase_ascii a = String.lowercase_ascii b
(* ---- request projection (rama_http Request surface read) ---- *)
type mitm_request = {
  req_method : string;
  req_scheme : scheme option;
  req_authority : string option;
  req_path_and_query : string option;
  req_path : string;
  req_headers : (string * string) list;
  req_hop_by_hop_authority : bool;
  req_stripped_authorization : bool;
  req_client : string option;
}
let header_values req name = List.filter_map
    (fun (n, v) -> if eq_ignore_case n name then Some v else None)
    req.req_headers
let has_header req name = header_values req name <> []
(* authority_header_value: IPv6 bracketed, default port elided. *)
let authority_header_value host port scheme = let default_port = scheme_default_port scheme in
  if String.contains host ':' then
    if port = default_port then "[" ^ host ^ "]"
    else Printf.sprintf "[%s]:%d" host port
  else if port = default_port then host
  else Printf.sprintf "%s:%d" host port
let path_and_query req = Option.value req.req_path_and_query ~default:"/"
let path_for_log req = req.req_path
(* extract_request_host: Host header first, URI authority second. *)
let extract_request_host req = match header_values req "host" with
  | first :: _ -> Some first
  | [] -> req.req_authority
type policy_context = {
  ctx_target_host : string;
  ctx_target_port : int;
  ctx_scheme : scheme;
  ctx_mode : network_mode;
}
(* credential_destination: OPTIONS * must not borrow authority
   from a narrower credential URL prefix, so * becomes /. *)
let credential_destination ctx req = let authority =
    authority_header_value ctx.ctx_target_host ctx.ctx_target_port
      ctx.ctx_scheme
  in
  let path = path_and_query req in
  let credential_path = if path = "*" then "/" else path in
  Printf.sprintf "%s://%s%s" (scheme_to_string ctx.ctx_scheme) authority
    credential_path
(* ---- hook actions + placeholders_match ---- *)
type injected_header = {
  injected_name : string;
  injected_value : string;
  injected_placeholder : string option;
}
type hook_actions = {
  actions_strip_headers : string list;
  actions_inject_headers : injected_header list;
  actions_has_jwt : bool;
  actions_jwt_matches_guest : bool;
  actions_has_aws_sigv4 : bool;
  actions_has_body_substitution : bool;
}
let no_hook_actions = { actions_strip_headers = [];
    actions_inject_headers = [];
    actions_has_jwt = false;
    actions_jwt_matches_guest = false;
    actions_has_aws_sigv4 = false;
    actions_has_body_substitution = false }
(* JWT arm: https, no hop-by-hop authority, URI scheme/authority
   and at most one Host header all naming the tunnel origin
   (explicit :443 accepted at port 443), guest binding matches.
   Placeholder arm: https:443 and the header carries exactly the
   one placeholder value. *)
let placeholders_match ctx req actions = if actions.actions_has_jwt then
    let authority = authority_header_value ctx.ctx_target_host ctx.ctx_target_port
        ctx.ctx_scheme
    in
    let explicit = authority ^ ":443" in
    let matches_origin value = eq_ignore_case value authority
      || (ctx.ctx_target_port = 443 && eq_ignore_case value explicit)
    in
    ctx.ctx_scheme = Https
    && not req.req_hop_by_hop_authority
    && (match req.req_scheme with
        | None -> true
        | Some scheme -> scheme = ctx.ctx_scheme)
    && (match req.req_authority with
        | None -> true
        | Some authority -> matches_origin authority)
    && (match header_values req "host" with
        | [] -> true
        | [ only ] -> matches_origin only
        | _ -> false)
    && actions.actions_jwt_matches_guest
  else
    List.for_all
      (fun header ->
        match header.injected_placeholder with
        | None -> true
        | Some placeholder ->
            ctx.ctx_scheme = Https
            && ctx.ctx_target_port = 443
            && header_values req header.injected_name = [ placeholder ])
      actions.actions_inject_headers
(* ---- blocked-request record + deny_hook ---- *)
type blocked_record = {
  blocked_host : string;
  blocked_reason : string;
  blocked_client : string option;
  blocked_method : string option;
  blocked_mode : network_mode option;
  blocked_protocol : string;
  blocked_port : int option;
}
type mitm_response = {
  resp_status : int;
  resp_body : string;
  resp_blocked : blocked_record option;
  resp_log : string option;
}
let text_response status body = { resp_status = status; resp_body = body; resp_blocked = None;
    resp_log = None }
(* responses.rs blocked_message table (reasons.rs constants). *)
let blocked_message reason =
  if reason = "not_allowed" then "Domain not in allowlist."
  else if reason = "not_allowed_local" then
    "Sandbox policy blocks local/private network addresses."
  else if reason = "denied" then "Domain denied by the sandbox policy."
  else if reason = reason_method_not_allowed then
    "Method not allowed in limited mode."
  else if reason = reason_mitm_hook_denied then
    "HTTPS request denied by MITM hook policy."
  else if reason = "mitm_required" then "MITM required for limited HTTPS."
  else if reason = "proxy_disabled" then "network proxy is disabled"
  else "Request blocked by network policy."
let blocked_text_response reason =
  (* responses.rs blocked shape: 403 + blocked_message body,
     never the raw reason spelling. *)
  text_response 403 (blocked_message reason)
let deny_hook ctx method_ client = let record =
    { blocked_host = ctx.ctx_target_host;
      blocked_reason = reason_mitm_hook_denied;
      blocked_client = client;
      blocked_method = Some method_;
      blocked_mode = Some ctx.ctx_mode;
      blocked_protocol = scheme_to_string ctx.ctx_scheme;
      blocked_port = Some ctx.ctx_target_port }
  in
  { (blocked_text_response reason_mitm_hook_denied) with
    resp_blocked = Some record;
    resp_log = Some
        (Printf.sprintf
           "MITM blocked by hook policy (host=%s, method=%s, mode=%s)"
           ctx.ctx_target_host method_
           (match ctx.ctx_mode with Full -> "Full" | Limited -> "Limited"))
  }
(* ---- evaluate_mitm_policy order ---- *)
type hook_evaluation =
  | Hook_matched of hook_actions
  | Hooked_host_no_match
  | No_hooks_for_host
type policy_decision =
  | Allow of hook_actions option
  | Block of mitm_response
let authority_matches_target ctx authority =
  (* One canonical rama Authority parser (round 77): a junk
     port no longer reads as the default 80, spaces are not
     trimmed into a match, bracket junk rejects; an empty
     port still defaults to 80 exactly as mitm.rs
     port_u16().unwrap_or(80). *)
  Codex_proxy_authority_parse_semantics.mitm_http_authority_matches
    ~target_host:ctx.ctx_target_host
    ~target_port:ctx.ctx_target_port authority
(* Order: http tunnel-destination shape, CONNECT refusal, host
   mismatch, host-blocked recheck (allowlist at CONNECT is not
   an approval), hook evaluation + placeholder gate, method
   clamp incl. opaque http upgrade in Limited mode. *)
let evaluate_mitm_policy ~host_blocked_reason ~hook_evaluation ctx req = let invalid_destination =
    ctx.ctx_scheme = Http
    && ((match req.req_scheme with
         | Some scheme -> scheme <> Http
         | None -> false)
        || (match req.req_authority with
            | Some authority -> not (authority_matches_target ctx authority)
            | None -> false)
        || List.exists
             (fun value -> not (authority_matches_target ctx value))
             (header_values req "host"))
  in
  if invalid_destination then
    Block (text_response 400 tunnel_destination_mismatch_body)
  else if req.req_method = "CONNECT" then
    Block (text_response 405 connect_inside_mitm_body)
  else
    let host_mismatch = match extract_request_host req with
      | None -> false
      | Some request_host ->
          let normalized = Dm.normalize_host request_host in
          normalized <> "" && normalized <> ctx.ctx_target_host
    in
    if host_mismatch then Block (text_response 400 host_mismatch_body)
    else
      match host_blocked_reason with
      | Some reason ->
          let record = { blocked_host = ctx.ctx_target_host;
              blocked_reason = reason;
              blocked_client = req.req_client;
              blocked_method = Some req.req_method;
              blocked_mode = Some ctx.ctx_mode;
              blocked_protocol = scheme_to_string ctx.ctx_scheme;
              blocked_port = Some ctx.ctx_target_port }
          in
          Block
            { (blocked_text_response reason) with
              resp_blocked = Some record;
              resp_log = Some
                  (Printf.sprintf
                     "MITM blocked target after CONNECT (host=%s, \
                      port=%d, method=%s, reason=%s, path=%s)"
                     ctx.ctx_target_host ctx.ctx_target_port
                     req.req_method reason (path_for_log req)) }
      | None -> (
          match hook_evaluation with
          | Hook_matched actions
            when not (placeholders_match ctx req actions) ->
              Block (deny_hook ctx req.req_method req.req_client)
          | Hooked_host_no_match ->
              Block (deny_hook ctx req.req_method req.req_client)
          | (Hook_matched _ | No_hooks_for_host) as evaluation ->
              let opaque_http_upgrade = ctx.ctx_scheme = Http && ctx.ctx_mode = Limited
                && has_header req "upgrade"
              in
              if
                (not (mode_allows_method ctx.ctx_mode req.req_method))
                || opaque_http_upgrade
              then
                let record = { blocked_host = ctx.ctx_target_host;
                    blocked_reason = reason_method_not_allowed;
                    blocked_client = req.req_client;
                    blocked_method = Some req.req_method;
                    blocked_mode = Some ctx.ctx_mode;
                    blocked_protocol = scheme_to_string ctx.ctx_scheme;
                    blocked_port = Some ctx.ctx_target_port }
                in
                Block
                  { (blocked_text_response reason_method_not_allowed) with
                    resp_blocked = Some record;
                    resp_log = Some
                        (Printf.sprintf
                           "MITM blocked by method policy (host=%s, \
                            method=%s, path=%s, mode=%s, \
                            allowed_methods=GET, HEAD, OPTIONS)"
                           ctx.ctx_target_host req.req_method
                           (path_for_log req)
                           (match ctx.ctx_mode with
                            | Full -> "Full"
                            | Limited -> "Limited")) }
              else
                Allow
                  (match evaluation with
                   | Hook_matched actions -> Some actions
                   | _ -> None))
(* ---- handle_mitm_request / forward_request order ---- *)
(* Connection-nominated host/authorization marking happens before
   hop-by-hop stripping so neither can be hidden by it. *)
let mark_hop_by_hop req connection_headers = { req with
    req_hop_by_hop_authority = req.req_hop_by_hop_authority
      || List.exists (eq_ignore_case "host") connection_headers;
    req_stripped_authorization = req.req_stripped_authorization
      || (List.exists (eq_ignore_case "authorization") connection_headers
          && has_header req "authorization") }
type forward_step =
  | Step_evaluate_policy
  | Step_resolve_jwt_grant
  | Step_plan_aws_sigv4
  | Step_rewrite_uri_authority
  | Step_apply_credentials
  | Step_insert_host_header
  | Step_inspect_request_body
  | Step_body_secret_substitution
  | Step_sign_aws_sigv4
  | Step_insert_dial_policy
  | Step_forward_upstream
  | Step_respond_with_inspection
(* forward_request step order; JWT/SigV4/substitution failures
   each deny via deny_hook, never fall through unsigned. *)
let forward_steps ~inspect actions = [ Step_evaluate_policy ]
  @ (match actions with
     | Some a when a.actions_has_jwt -> [ Step_resolve_jwt_grant ]
     | _ -> [])
  @ (match actions with
     | Some a when a.actions_has_aws_sigv4 -> [ Step_plan_aws_sigv4 ]
     | _ -> [])
  @ [ Step_rewrite_uri_authority; Step_apply_credentials;
      Step_insert_host_header ]
  @ (if inspect then [ Step_inspect_request_body ] else [])
  @ (match actions with
     | Some a when a.actions_has_body_substitution ->
         [ Step_body_secret_substitution ]
     | _ -> [])
  @ (match actions with
     | Some a when a.actions_has_aws_sigv4 -> [ Step_sign_aws_sigv4 ]
     | _ -> [])
  @ [ Step_insert_dial_policy; Step_forward_upstream;
      Step_respond_with_inspection ]
(* apply_request_credentials: broker injection first, then hook
   strips, then hook injects (insert replaces). *)
let apply_request_credentials ~inject_brokered headers actions = let headers = inject_brokered headers in
  match actions with
  | None -> headers
  | Some actions ->
      let headers = List.filter
          (fun (name, _) ->
            not
              (List.exists (eq_ignore_case name)
                 actions.actions_strip_headers))
          headers
      in
      List.fold_left
        (fun acc header ->
          List.filter
            (fun (name, _) -> not (eq_ignore_case name header.injected_name))
            acc
          @ [ (header.injected_name, header.injected_value) ])
        headers actions.actions_inject_headers
(* PendingJwt::install: re-evaluate the guest after awaits; the
   same binding must still match, grant alive, header current --
   otherwise deny_hook. Authorization inserted only on success. *)
let pending_jwt_install ~still_matched_same_binding ~grant_alive
    ~header_current ctx method_ client =
  if still_matched_same_binding && grant_alive && header_current then
    Ok "authorization"
  else Error (deny_hook ctx method_ client)
(* handle_mitm_request error mapping: resolved-targets denial is
   a policy block, anything else is 502 mitm upstream error. *)
let handle_error_response ~resolved_targets_denied err = if resolved_targets_denied then
    blocked_text_response reason_policy_denied
  else
    { (text_response 502 mitm_upstream_error_body) with
      resp_log = Some ("MITM request handling failed: " ^ err) }
(* ---- mitm_stream state / handshake semaphore ---- *)
type mitm_state = {
  state_allow_upstream_proxy : bool;
  state_inspect : bool;
  state_max_body_bytes : int;
  mutable state_review_handshakes_in_use : int;
}
let new_mitm_state ~allow_upstream_proxy = { state_allow_upstream_proxy = allow_upstream_proxy;
    state_inspect = mitm_inspect_bodies;
    state_max_body_bytes = mitm_max_body_bytes;
    state_review_handshakes_in_use = 0 }
let mitm_state_debug state = Printf.sprintf "MitmState { inspect: %b, max_body_bytes: %d, .. }"
    state.state_inspect state.state_max_body_bytes
(* Upstream selection: env proxy only when allowed and this is
   not a reviewed request (reload must not reroute review). *)
type upstream_kind = Upstream_env_proxy | Upstream_direct
let upstream_kind state ~has_review = if state.state_allow_upstream_proxy && not has_review then
    Upstream_env_proxy
  else Upstream_direct
(* Review handshake slot: try_acquire before issuing a cert;
   only the handshake consumes slot + 10s deadline. *)
let try_acquire_review_handshake state =
  if state.state_review_handshakes_in_use >= review_handshake_slots then
    Error too_many_review_handshakes_error
  else begin
    state.state_review_handshakes_in_use <-
      state.state_review_handshakes_in_use + 1;
    Ok ()
  end
let release_review_handshake state = state.state_review_handshakes_in_use <-
    max 0 (state.state_review_handshakes_in_use - 1)
type stream_extensions = {
  ext_has_mitm_state : bool;
  ext_has_app_state : bool;
  ext_target : (string * int) option;
  ext_mode : network_mode option;
  ext_has_review : bool;
  ext_has_dial_policy : bool;
}
(* mitm_stream extension extraction order + mode default Full;
   dial policy is PerRequest review over Tunnel dial policy. *)
let mitm_stream_plan ext = if not ext.ext_has_mitm_state then Error missing_mitm_state_error
  else if not ext.ext_has_app_state then Error missing_app_state_error
  else
    match ext.ext_target with
    | None -> Error missing_proxy_target_error
    | Some (host, port) ->
        Ok
          ( Dm.normalize_host host,
            port,
            Option.value ext.ext_mode ~default:Full,
            if ext.ext_has_review then `Per_request
            else if ext.ext_has_dial_policy then `Tunnel
            else `None )
(* ---- InspectStream poll semantics ---- *)
type inspect_stream = {
  mutable inspect_len : int;
  inspect_max : int;
  mutable inspect_logged : bool;
}
type poll_result =
  | Poll_bytes of string
  | Poll_error of string
  | Poll_end of (int * bool) option (* (len, truncated) log once *)
  | Poll_pending
let inspect_poll stream = function
  | `Bytes bytes ->
      stream.inspect_len <- stream.inspect_len + String.length bytes;
      Poll_bytes bytes
  | `Error err -> Poll_error err
  | `Pending -> Poll_pending
  | `End ->
      if stream.inspect_logged then Poll_end None
      else begin
        stream.inspect_logged <- true;
        Poll_end
          (Some (stream.inspect_len, stream.inspect_len > stream.inspect_max))
      end
let request_body_log ~host ~method_ ~path ~len ~truncated = Printf.sprintf
    "MITM inspected request body (host=%s, method=%s, path=%s, \
     body_len=%d, truncated=%b)"
    host method_ path len truncated
let response_body_log ~host ~method_ ~path ~status ~len ~truncated = Printf.sprintf
    "MITM inspected response body (host=%s, method=%s, path=%s, \
     status=%d, body_len=%d, truncated=%b)"
    host method_ path status len truncated
(* ---- certs.rs managed CA artifacts ---- *)
let external_ca_errors = [ "failed to parse network.mitm_ca.certificate_file";
    "failed to parse network.mitm_ca.private_key_file";
    "rustls crypto provider is not installed";
    "network.mitm_ca certificate and private key do not match";
    "failed to parse network.mitm_ca certificate and private key";
    "failed to parse managed MITM CA certificate";
    "failed to parse host cert PEM";
    "failed to parse host key PEM";
    "failed to build rustls server config" ]
let read_external_ca_file_decision ?(private_ = false) ?(is_unix = true)
    ?(is_symlink = false) ?mode ~field ~size_bytes ~is_file () =
  if private_ && not is_unix then
    Error
      (field
       ^ " is not supported on this platform because private-file \
          permissions cannot be verified")
  else if is_symlink then Error ("failed to open " ^ field)
  else if not is_file then Error (field ^ " must be a regular file")
  else if size_bytes > max_external_ca_file_bytes then
    Error
      (Printf.sprintf "%s exceeds %d bytes" field
         max_external_ca_file_bytes)
  else if
    private_
    && (match mode with Some mode -> mode land 0o077 <> 0 | None -> true)
  then
    Error (field ^ " must not be accessible by group or other users")
  else Ok ()
(* Artifact names carry a content hash so stale bundles are
   recognizable: ca-<hash>.pem / ca-bundle-<hash>.pem shape. *)
let managed_ca_artifact_name prefix contents =
  Printf.sprintf "%s-%s.pem" prefix (Hm.sha256_hex contents)
let is_generated_artifact_name ~prefix name =
  (* certs.rs: <prefix>-<64 hex>.pem exactly; a user file like
     ca-user.pem is never a generated artifact (pruning must
     not remove it).  Content-hash equality is checked by the
     path-level copy in Codex_proxy_launch_decision_semantics. *)
  starts_with ~prefix:(prefix ^ "-") name
  && ends_with ~suffix:".pem" name
  &&
  let hash =
    String.sub name (String.length prefix + 1)
      (String.length name - String.length prefix - 1 - 4)
  in
  String.length hash = 64
  && String.for_all
       (fun c ->
         (c >= '0' && c <= '9') || (c >= 'a' && c <= 'f')
         || (c >= 'A' && c <= 'F'))
       hash
let is_generated_trust_bundle_name name =
  is_generated_artifact_name ~prefix:managed_mitm_ca_trust_bundle_prefix
    name
(* Pruning preserves only active certificates (and their locks);
   inactive generated artifacts are removed. *)
let prune_decision ~active_names name = if List.mem name active_names then `Keep
  else if
    is_generated_artifact_name ~prefix:managed_mitm_ca_cert_prefix name
    || is_generated_trust_bundle_name name
  then `Remove
  else `Keep
(* DER first item length (certs.rs der_item_length): short and
   long form, indefinite length rejected. *)
let der_item_length der = let n = String.length der in
  if n < 2 then None
  else
    let length_byte = Char.code der.[1] in
    if length_byte < 128 then
      let total = 2 + length_byte in
      if total <= n then Some total else None
    else
      let count = length_byte land 127 in
      if count = 0 || 2 + count > n then None
      else
        (* checked usize arithmetic upstream: overflow is None,
           never a wrapped small length. *)
        let rec go i acc =
          if i = count then Some acc
          else if acc > (max_int - 255) / 256 then None
          else go (i + 1) ((acc * 256) + Char.code der.[2 + i])
        in
        (match go 0 0 with
         | None -> None
         | Some content ->
             if content > max_int - 2 - count then None
             else
               let total = 2 + count + content in
               if total <= n then Some total else None)
let first_der_item der = match der_item_length der with
  | Some total -> Some (String.sub der 0 total)
  | None -> None
(* PEM push: 64-column base64 lines between BEGIN/END markers. *)
let certificate_pem der_base64 = let rec chunks acc i =
    if i >= String.length der_base64 then List.rev acc
    else
      let take = min 64 (String.length der_base64 - i) in
      chunks (String.sub der_base64 i take :: acc) (i + take)
  in
  "-----BEGIN CERTIFICATE-----\n"
  ^ String.concat "\n" (chunks [] 0)
  ^ (if der_base64 = "" then "" else "\n")
  ^ "-----END CERTIFICATE-----\n"
(* ---- differential scan registry extension 375-389 ---- *)
type differential_surface = {
  surface_id : int;
  surface_name : string;
  surface_upstream : string;
  surface_module : string;
  surface_verdict : string;
}
let differential_surfaces_mitm_forwarding = let entry surface_id surface_name surface_upstream =
    { surface_id; surface_name; surface_upstream;
      surface_module = "codex_mitm_forwarding_engine";
      surface_verdict = "not-run" }
  in
  [ entry 375 "mitm stream extension extraction upstream selection" "network-proxy/src/mitm.rs";
    entry 376 "review handshake semaphore slot deadline cert order" "network-proxy/src/mitm.rs";
    entry 377 "evaluate policy http destination connect host mismatch" "network-proxy/src/mitm.rs";
    entry 378 "evaluate policy host blocked recheck hook placeholder gate" "network-proxy/src/mitm.rs";
    entry 379 "method clamp limited opaque upgrade blocked record" "network-proxy/src/mitm.rs";
    entry 380 "placeholders match jwt origin host single header" "network-proxy/src/mitm.rs";
    entry 381 "credential destination options star authority rewrite" "network-proxy/src/mitm.rs";
    entry 382 "forward request step order jwt sigv4 substitution deny" "network-proxy/src/mitm.rs";
    entry 383 "apply credentials broker strip inject order" "network-proxy/src/mitm.rs";
    entry 384 "pending jwt install reevaluation grant header current" "network-proxy/src/mitm.rs";
    entry 385 "hop by hop connection host authorization marking" "network-proxy/src/mitm.rs";
    entry 386 "inspect stream poll len truncated log once" "network-proxy/src/mitm.rs";
    entry 387 "authority header ipv6 default port path log shapes" "network-proxy/src/mitm.rs";
    entry 388 "managed ca artifact naming prune der length external bound" "network-proxy/src/certs.rs";
    { surface_id = 389;
      surface_name = "filename naming scan resident semantic names";
      surface_upstream = "occx/lib/sandbox/COVERAGE.md";
      surface_module = "codex_mitm_forwarding_engine";
      surface_verdict = "not-run" } ]
let differential_mitm_forwarding_count = List.length differential_surfaces_mitm_forwarding
let mitm_forwarding_engine_hold = differential_mitm_forwarding_count = 15
  && authority_header_value "::1" 443 Https = "[::1]"
  && authority_header_value "example.com" 8443 Https
     = "example.com:8443"
  && mode_allows_method Limited "GET"
  && not (mode_allows_method Limited "POST")
