(* Completeness deepening round 13: plan-only residual /
   network-proxy MITM request forwarding (2026-12-24).

   Census at b5e5c190 vs upstream 52baeae: remaining plan-only 0
   (round 4), exact-name network-proxy census 845/845 (round 6),
   proxy.rs deepened round 12, but mitm.rs (936 lines; 929
   non-test) was only reached through the 587-line
   codex_mitm_forwarding_engine summary shared with certs.rs
   (step lists and decision fragments, no executable request
   pipeline).  This module transcribes its bodies semantic 1:1
   under the upstream names: MitmState::new / Debug /
   tls_acceptor_data_for_host / inspect_enabled / max_body_bytes,
   MitmUpstreamConfig, MitmPolicyContext::deny_hook /
   placeholders_match / credential_destination, RequestReview
   Debug, MitmDialPolicy, MitmRequestContext, PendingJwt::install,
   MitmPolicyDecision, mitm_stream (extension extraction order,
   upstream selection, review-handshake semaphore + deadline,
   TLS acceptor, serve error contexts), handle_mitm_request
   (per-request review before any stripping, signing/substitution
   header preservation, Connection-nominated host/authorization
   marking, hop-by-hop removal layer, ResolvedTargetsDenied vs
   502 error arms), forward_request (credential destination
   before evaluation, JWT grant resolve + guest snapshot,
   SigV4 plan, URI authority rebuild, credential application,
   HOST insertion, inspect wrap, body substitution, signing,
   tunnel DialPolicy extension, HTTP brokered forward vs HTTPS
   serve_with_jwt, respond_with_inspection),
   mitm_blocking_response, evaluate_mitm_policy (HTTP tunnel
   destination validation, CONNECT refusal, host mismatch,
   authorization recheck, hook placeholder gate, limited-mode
   method clamp + opaque upgrade), apply_request_credentials,
   respond_with_inspection, inspect_body, InspectStream
   poll_next, Request/ResponseLogContext log lines,
   extract_request_host, authority_header_value, path_and_query,
   path_for_log.

   Host effects enter as injected inputs at the upstream call
   boundary through [mitm_ops]: CA load / root store / TLS
   acceptor + handshake, HTTP serve, state record_blocked /
   host_blocked_with_local_binding / evaluate_mitm_hook_request /
   inject_mitm_request_credentials, transaction evaluate +
   enforce_https_decision, header preservation, JWT grant
   resolve / header currency, SigV4 plan/sign, body substitution
   apply, upstream serve / brokered HTTP forward, tracing sink.
   Live TLS/listener/stream execution remains unverified on this
   Linux host (platform_verified = false), not claimed executed.
   Approximations registered: rama HeaderValue::to_str validity
   is visible-ASCII-or-tab; rama Authority parsing is
   userinfo/host/port splitting (no percent/IDNA validation);
   Remove{Request,Response}HeaderLayer::hop_by_hop reuses the
   round-7 Connection-token + fixed-set removal; Arc::ptr_eq on
   the JWT binding is OCaml physical equality of the binding
   record.  ococ overlap registered only: no ococ network proxy
   or MITM; normalize_host, response/blocked shapes, hook
   actions/evaluation and mode allows_method are reused
   copy-style from existing occx modules, no ococ linking. *)

let platform_verified = false

module A = Codex_network_policy_audit_transaction_semantics
module Cfg = Codex_proxy_config_dial_policy
module Dm = Codex_domain_matcher
module H = Codex_http_proxy_accept_semantics
module Hook = Codex_mitm_hook_evaluation_semantics
module R = Codex_network_proxy_runtime_semantics

let normalize_host = Dm.normalize_host

(* ---- constants (mitm.rs / reasons.rs, verbatim) ---- *)

let mitm_inspect_bodies = false
let mitm_max_body_bytes = 4096
let review_handshake_timeout_secs = 10
let review_handshake_slots = 32
let reason_mitm_hook_denied = H.reason_mitm_hook_denied
let reason_method_not_allowed = H.reason_method_not_allowed
let reason_policy_denied = H.reason_policy_denied

type scheme = Http | Https

let scheme_to_string = function Http -> "http" | Https -> "https"
let scheme_default_port = function Http -> 80 | Https -> 443

type network_mode = Cfg.network_mode

let network_mode_debug = H.network_mode_debug
let allows_method = Cfg.allows_method

type headers = H.headers
type response = H.response

let text_response = H.text_response
let blocked_text_response = H.blocked_text_response
let headers_get_all = H.headers_get_all
let headers_get = H.headers_get
let headers_remove = H.headers_remove
let headers_insert = H.headers_insert

let eq_ignore_ascii_case a b =
  String.lowercase_ascii a = String.lowercase_ascii b

let contains_char s c =
  let rec go i = i < String.length s && (s.[i] = c || go (i + 1)) in
  go 0

(* HeaderValue::to_str: Ok only for visible ASCII / tab / space. *)
let header_value_to_str value =
  let ok =
    String.for_all
      (fun c -> c = '\t' || (c >= ' ' && c <= '~'))
      value
  in
  if ok then Some value else None

(* HeaderValue::from_str validity for the HOST insertion. *)
let header_value_from_str value =
  match header_value_to_str value with
  | Some _ -> Ok value
  | None -> Error "failed to parse header value"

(* ---- request projection (rama Request) ---- *)

type request = {
  req_method : string;
  req_uri_scheme : scheme option;
  req_uri_authority : string option;
  req_uri_port : int option;
  req_path_and_query : string option;
  req_path : string;
  req_headers : headers;
  req_body : string;
  req_hop_by_hop_authority : bool;
  req_stripped_authorization : bool;
  req_dial_policy_authorization : R.host_authorization option;
    (* Some auth iff a DialPolicy extension is present, carrying
       DialPolicy::authorization(extensions, target). *)
  req_tunnel_dial_policy : bool;
    (* forward_request inserts the tunnel DialPolicy extension. *)
  req_peer_addr : string option; (* SocketInfo extension *)
}

let make_request ?(uri_scheme = None) ?(uri_authority = None)
    ?(uri_port = None) ?(path_and_query = None) ?(path = "/")
    ?(headers = []) ?(body = "") ?(hop_by_hop_authority = false)
    ?(stripped_authorization = false) ?(dial_policy_authorization = None)
    ?(tunnel_dial_policy = false) ?(peer_addr = None) ~method_ () =
  { req_method = method_; req_uri_scheme = uri_scheme;
    req_uri_authority = uri_authority; req_uri_port = uri_port;
    req_path_and_query = path_and_query; req_path = path;
    req_headers = headers; req_body = body;
    req_hop_by_hop_authority = hop_by_hop_authority;
    req_stripped_authorization = stripped_authorization;
    req_dial_policy_authorization = dial_policy_authorization;
    req_tunnel_dial_policy = tunnel_dial_policy;
    req_peer_addr = peer_addr }

(* ---- blocked record (state::BlockedRequestArgs projection) ---- *)

type blocked_request_args = {
  blocked_host : string;
  blocked_reason : string;
  blocked_client : string option;
  blocked_method : string option;
  blocked_mode : network_mode option;
  blocked_protocol : string;
  blocked_decision : string option;
  blocked_source : string option;
  blocked_port : int option;
}

(* ---- host-effect operations (upstream call boundary) ---- *)

type hook_evaluation = Hook.hook_evaluation

type mitm_ops = {
  op_record_blocked : blocked_request_args -> unit;
  op_log_warn : string -> unit;
  op_log_info : string -> unit;
  op_host_blocked :
    string -> int -> R.host_authorization ->
    (R.host_block_decision, string) result;
    (* host_blocked_with_local_binding(host, port, None, auth) *)
  op_evaluate_hook :
    string -> request -> scheme -> int -> string list ->
    (hook_evaluation, string) result;
    (* evaluate_mitm_hook_request(host, req, origin, [dest]) *)
  op_inject_credentials : string -> headers -> headers;
    (* inject_mitm_request_credentials(destination, headers) *)
  op_grant_resolve :
    Hook.jwt_hook_binding -> (string * bool) option;
    (* grant.upgrade + resolve; Some (header, still_current)
       models ResolvedJwt::into_header_if_current.  None when
       the Weak grant is dead or resolve returns None. *)
  op_signer_plan : request -> (string option, string) result;
    (* actions.aws_sigv4 plan: Ok (Some guest) / Ok None / Err *)
  op_signer_sign : request -> string -> (request, string) result;
  op_substitution_apply : request -> (request, string) result;
  op_serve_with_jwt :
    request -> pending_jwt option -> (response, string) result;
  op_forward_http : request -> (response, string) result;
    (* brokered_tunnel::forward_http_request *)
  op_preserve_signing_headers : request -> request;
  op_preserve_substitution_headers : request -> request;
  op_transaction_evaluate : request -> string;
    (* transaction::evaluate under disconnect tracking; the
       string is the decision projection enforce consumes. *)
  op_enforce_https_decision : string -> (unit, response) result;
  op_resolved_targets_denied_caused : string -> bool;
}

and pending_jwt = {
  pending_policy : mitm_policy_context;
  pending_guest : request;
  pending_binding : Hook.jwt_hook_binding;
  pending_resolved_header : string;
  pending_resolved_current : bool;
  pending_client : string option;
}

and mitm_policy_context = {
  policy_target_host : string;
  policy_target_port : int;
  policy_tunnel_authorization : R.host_authorization;
  policy_scheme : scheme;
  policy_mode : network_mode;
  policy_ops : mitm_ops;
}

let default_mitm_ops =
  { op_record_blocked = (fun _ -> ());
    op_log_warn = (fun _ -> ());
    op_log_info = (fun _ -> ());
    op_host_blocked = (fun _ _ _ -> Ok R.Allowed);
    op_evaluate_hook = (fun _ _ _ _ _ -> Ok Hook.No_hooks_for_host);
    op_inject_credentials = (fun _ headers -> headers);
    op_grant_resolve = (fun _ -> None);
    op_signer_plan = (fun _ -> Ok None);
    op_signer_sign = (fun req _ -> Ok req);
    op_substitution_apply = (fun req -> Ok req);
    op_serve_with_jwt =
      (fun _ _ -> Ok (text_response 200 ""));
    op_forward_http = (fun _ -> Ok (text_response 200 ""));
    op_preserve_signing_headers = (fun req -> req);
    op_preserve_substitution_headers = (fun req -> req);
    op_transaction_evaluate = (fun _ -> "allow");
    op_enforce_https_decision = (fun _ -> Ok ());
    op_resolved_targets_denied_caused = (fun _ -> false) }

(* ---- authority / path helpers (mitm.rs tail) ---- *)

let authority_header_value host port scheme =
  let default_port = scheme_default_port scheme in
  if contains_char host ':' then
    if port = default_port then Printf.sprintf "[%s]" host
    else Printf.sprintf "[%s]:%d" host port
  else if port = default_port then host
  else Printf.sprintf "%s:%d" host port

let path_and_query req =
  match req.req_path_and_query with Some pq -> pq | None -> "/"

let path_for_log req = req.req_path

let extract_request_host req =
  match headers_get req.req_headers "host" with
  | Some value -> (
      match header_value_to_str value with
      | Some host -> Some host
      | None -> req.req_uri_authority)
  | None -> req.req_uri_authority

(* rama Authority parse projection: [userinfo@]host[:port],
   bracketed IPv6 host.  None on empty host / bad port. *)
type authority = {
  authority_raw : string;
  authority_host : string;
  authority_port : int option;
}

let parse_authority raw =
  if raw = "" then None
  else
    let host_port =
      match String.rindex_opt raw '@' with
      | Some at -> String.sub raw (at + 1) (String.length raw - at - 1)
      | None -> raw
    in
    if host_port = "" then None
    else if host_port.[0] = '[' then
      match String.index_opt host_port ']' with
      | None -> None
      | Some close ->
          let host = String.sub host_port 1 (close - 1) in
          let rest =
            String.sub host_port (close + 1)
              (String.length host_port - close - 1)
          in
          if host = "" then None
          else if rest = "" then
            Some { authority_raw = raw; authority_host = host;
                   authority_port = None }
          else if rest.[0] = ':' then
            let port_s = String.sub rest 1 (String.length rest - 1) in
            match int_of_string_opt port_s with
            | Some port when port >= 0 && port <= 65535 ->
                Some { authority_raw = raw; authority_host = host;
                       authority_port = Some port }
            | _ -> None
          else None
    else
      match String.rindex_opt host_port ':' with
      | None ->
          Some { authority_raw = raw; authority_host = host_port;
                 authority_port = None }
      | Some colon ->
          let host = String.sub host_port 0 colon in
          let port_s =
            String.sub host_port (colon + 1)
              (String.length host_port - colon - 1)
          in
          if host = "" || contains_char host ':' then None
          else
            match int_of_string_opt port_s with
            | Some port when port >= 0 && port <= 65535 ->
                Some { authority_raw = raw; authority_host = host;
                       authority_port = Some port }
            | _ -> None

(* ---- MitmPolicyContext ---- *)

let credential_destination policy req =
  let authority =
    authority_header_value policy.policy_target_host
      policy.policy_target_port policy.policy_scheme
  in
  let path = path_and_query req in
  let credential_path = if path = "*" then "/" else path in
  Printf.sprintf "%s://%s%s"
    (scheme_to_string policy.policy_scheme)
    authority credential_path

let deny_hook policy method_ client =
  policy.policy_ops.op_record_blocked
    { blocked_host = policy.policy_target_host;
      blocked_reason = reason_mitm_hook_denied;
      blocked_client = client;
      blocked_method = Some method_;
      blocked_mode = Some policy.policy_mode;
      blocked_protocol = scheme_to_string policy.policy_scheme;
      blocked_decision = None;
      blocked_source = None;
      blocked_port = Some policy.policy_target_port };
  policy.policy_ops.op_log_warn
    (Printf.sprintf
       "MITM blocked by hook policy (host=%s, method=%s, mode=%s)"
       policy.policy_target_host method_
       (network_mode_debug policy.policy_mode));
  blocked_text_response reason_mitm_hook_denied

(* JwtHookBinding::matches_guest over this request projection:
   exactly one Authorization header, Bearer <alias>, grant live. *)
let binding_matches_guest binding req =
  match headers_get_all req.req_headers "authorization" with
  | [ value ] ->
      let prefix = "Bearer " in
      String.length value > String.length prefix
      && String.sub value 0 (String.length prefix) = prefix
      && !(binding.Hook.binding_grant.Hook.grant_alive)
      && String.sub value (String.length prefix)
           (String.length value - String.length prefix)
         = binding.Hook.binding_grant.Hook.grant_alias
  | _ -> false

let placeholders_match policy req actions =
  match actions.Hook.actions_jwt with
  | Some binding ->
      let authority =
        authority_header_value policy.policy_target_host
          policy.policy_target_port policy.policy_scheme
      in
      let explicit = authority ^ ":443" in
      let matches_origin value =
        eq_ignore_ascii_case value authority
        || (policy.policy_target_port = 443
            && eq_ignore_ascii_case value explicit)
      in
      let hosts = headers_get_all req.req_headers "host" in
      policy.policy_scheme = Https
      && not req.req_hop_by_hop_authority
      && (match req.req_uri_scheme with
          | None -> true
          | Some s -> s = policy.policy_scheme)
      && (match req.req_uri_authority with
          | None -> true
          | Some value -> matches_origin value)
      && (match hosts with
          | [] -> true
          | first :: _ -> (
              match header_value_to_str first with
              | Some value -> matches_origin value
              | None -> false))
      && (match hosts with _ :: _ :: _ -> false | _ -> true)
      && binding_matches_guest binding req
  | None ->
      List.for_all
        (fun header ->
          match header.Hook.resolved_placeholder with
          | None -> true
          | Some placeholder ->
              policy.policy_scheme = Https
              && policy.policy_target_port = 443
              && headers_get_all req.req_headers
                   header.Hook.resolved_name
                 = [ placeholder ])
        actions.Hook.actions_inject_request_headers

(* ---- RequestReview / MitmDialPolicy / MitmRequestContext ---- *)

type request_review = {
  review_request_method : string option;
  review_authority_host : string;
  review_authority_port : int;
}

let request_review_debug _review = "RequestReview { .. }"

type mitm_dial_policy =
  | Dial_tunnel of R.host_authorization
  | Dial_per_request of request_review

(* ---- MitmState ---- *)

type mitm_upstream_config = {
  upstream_allow_upstream_proxy : bool;
  upstream_external_ca : string option;
    (* NetworkMitmCaConfig projection: certificate file path. *)
}

type mitm_state = {
  state_ca_certificate_path : string;
  state_review_handshakes_in_use : int ref;
  state_allow_upstream_proxy : bool;
  state_upstream_tls_root_store : string;
  state_inspect : bool;
  state_max_body_bytes : int;
}

let mitm_state_debug state =
  Printf.sprintf "MitmState { inspect: %b, max_body_bytes: %d, .. }"
    state.state_inspect state.state_max_body_bytes

type mitm_state_ops = {
  op_ensure_rustls_crypto_provider : unit -> unit;
  op_ca_load_from_files : string -> (string, string) result;
  op_ca_load_or_create : unit -> (string, string) result;
  op_upstream_tls_root_store : string -> (string, string) result;
    (* upstream_tls_root_store_for_cert_path(ca path,
       ca_env_from_process(), platform_roots) *)
  op_tls_acceptor_data_for_host : string -> (string, string) result;
}

let default_mitm_state_ops =
  { op_ensure_rustls_crypto_provider = (fun () -> ());
    op_ca_load_from_files = (fun path -> Ok path);
    op_ca_load_or_create = (fun () -> Ok "ca.pem");
    op_upstream_tls_root_store = (fun path -> Ok ("roots:" ^ path));
    op_tls_acceptor_data_for_host = (fun host -> Ok ("acceptor:" ^ host)) }

let mitm_state_new ops config =
  ops.op_ensure_rustls_crypto_provider ();
  let ca =
    match config.upstream_external_ca with
    | Some ca -> ops.op_ca_load_from_files ca
    | None -> ops.op_ca_load_or_create ()
  in
  match ca with
  | Error _ as e -> e
  | Ok certificate_path -> (
      match ops.op_upstream_tls_root_store certificate_path with
      | Error _ as e -> e
      | Ok root_store ->
          Ok
            { state_ca_certificate_path = certificate_path;
              state_review_handshakes_in_use = ref 0;
              state_allow_upstream_proxy =
                config.upstream_allow_upstream_proxy;
              state_upstream_tls_root_store = root_store;
              state_inspect = mitm_inspect_bodies;
              state_max_body_bytes = mitm_max_body_bytes })

let tls_acceptor_data_for_host ops _state host =
  ops.op_tls_acceptor_data_for_host host

let inspect_enabled state = state.state_inspect
let max_body_bytes state = state.state_max_body_bytes

(* Semaphore::try_acquire over the 32 review slots. *)
let try_acquire_review_handshake state =
  if !(state.state_review_handshakes_in_use) >= review_handshake_slots
  then None
  else begin
    incr state.state_review_handshakes_in_use;
    Some ()
  end

let release_review_handshake state =
  if !(state.state_review_handshakes_in_use) > 0 then
    decr state.state_review_handshakes_in_use

type mitm_request_context = {
  ctx_dial_policy : mitm_dial_policy option;
  ctx_policy : mitm_policy_context;
  ctx_mitm : mitm_state;
  ctx_upstream_from_env_proxy : bool;
}

(* ---- evaluate_mitm_policy ---- *)

type mitm_policy_decision =
  | Allow of Hook.mitm_hook_actions option
  | Block of response

let evaluate_mitm_policy policy req =
  let ops = policy.policy_ops in
  let http_destination_block =
    if policy.policy_scheme <> Http then None
    else
      let matches_target authority =
        not (contains_char authority.authority_raw '@')
        && normalize_host authority.authority_host
           = policy.policy_target_host
        && Option.value authority.authority_port ~default:80
           = policy.policy_target_port
      in
      let invalid_destination =
        (match req.req_uri_scheme with
         | Some scheme -> scheme <> Http
         | None -> false)
        || (match req.req_uri_authority with
            | Some raw -> (
                match parse_authority raw with
                | Some authority -> not (matches_target authority)
                | None -> true)
            | None -> false)
        || List.exists
             (fun value ->
               match header_value_to_str value with
               | None -> true
               | Some value -> (
                   match parse_authority value with
                   | Some authority -> not (matches_target authority)
                   | None -> true))
             (headers_get_all req.req_headers "host")
      in
      if invalid_destination then
        Some (Block (text_response 400 "tunnel destination mismatch"))
      else None
  in
  match http_destination_block with
  | Some block -> Ok block
  | None ->
      if req.req_method = "CONNECT" then
        Ok
          (Block
             (text_response 405 "CONNECT not supported inside MITM"))
      else
        let method_ = req.req_method in
        let log_path = path_for_log req in
        let client = req.req_peer_addr in
        let host_mismatch =
          match extract_request_host req with
          | None -> None
          | Some request_host ->
              let normalized = normalize_host request_host in
              if normalized <> "" && normalized <> policy.policy_target_host
              then begin
                ops.op_log_warn
                  (Printf.sprintf
                     "MITM host mismatch (target=%s, request_host=%s)"
                     policy.policy_target_host normalized);
                Some (Block (text_response 400 "host mismatch"))
              end
              else None
        in
        match host_mismatch with
        | Some block -> Ok block
        | None -> (
            let authorization =
              match req.req_dial_policy_authorization with
              | Some authorization -> authorization
              | None -> policy.policy_tunnel_authorization
            in
            match
              ops.op_host_blocked policy.policy_target_host
                policy.policy_target_port authorization
            with
            | Error _ as e -> e
            | Ok (R.Blocked reason) ->
                let reason = R.host_block_reason_as_str reason in
                ops.op_record_blocked
                  { blocked_host = policy.policy_target_host;
                    blocked_reason = reason;
                    blocked_client = client;
                    blocked_method = Some method_;
                    blocked_mode = Some policy.policy_mode;
                    blocked_protocol =
                      scheme_to_string policy.policy_scheme;
                    blocked_decision = None;
                    blocked_source = None;
                    blocked_port = Some policy.policy_target_port };
                ops.op_log_warn
                  (Printf.sprintf
                     "MITM blocked target after CONNECT (host=%s, \
                      port=%d, method=%s, reason=%s, path=%s)"
                     policy.policy_target_host
                     policy.policy_target_port method_ reason log_path);
                Ok (Block (blocked_text_response reason))
            | Ok R.Allowed -> (
                match
                  ops.op_evaluate_hook policy.policy_target_host req
                    policy.policy_scheme policy.policy_target_port
                    [ credential_destination policy req ]
                with
                | Error _ as e -> e
                | Ok evaluation -> (
                    let hook_actions =
                      match evaluation with
                      | Hook.Matched actions
                        when placeholders_match policy req actions ->
                          `Actions (Some actions)
                      | Hook.Matched _ | Hook.Hooked_host_no_match ->
                          `Block (deny_hook policy method_ client)
                      | Hook.No_hooks_for_host -> `Actions None
                    in
                    match hook_actions with
                    | `Block response -> Ok (Block response)
                    | `Actions hook_actions ->
                        let opaque_http_upgrade =
                          policy.policy_scheme = Http
                          && policy.policy_mode = Cfg.Limited
                          && headers_get req.req_headers "upgrade"
                             <> None
                        in
                        if
                          (not (allows_method policy.policy_mode method_))
                          || opaque_http_upgrade
                        then begin
                          ops.op_record_blocked
                            { blocked_host = policy.policy_target_host;
                              blocked_reason = reason_method_not_allowed;
                              blocked_client = client;
                              blocked_method = Some method_;
                              blocked_mode = Some policy.policy_mode;
                              blocked_protocol =
                                scheme_to_string policy.policy_scheme;
                              blocked_decision = None;
                              blocked_source = None;
                              blocked_port =
                                Some policy.policy_target_port };
                          ops.op_log_warn
                            (Printf.sprintf
                               "MITM blocked by method policy \
                                (host=%s, method=%s, path=%s, \
                                mode=%s, allowed_methods=GET, HEAD, \
                                OPTIONS)"
                               policy.policy_target_host method_
                               log_path
                               (network_mode_debug policy.policy_mode));
                          Ok
                            (Block
                               (blocked_text_response
                                  reason_method_not_allowed))
                        end
                        else Ok (Allow hook_actions))))

(* mitm_blocking_response (test-only upstream, allow(dead_code)). *)
let mitm_blocking_response policy req =
  match evaluate_mitm_policy policy req with
  | Error _ as e -> e
  | Ok (Allow _) -> Ok None
  | Ok (Block response) -> Ok (Some response)

(* ---- apply_request_credentials ---- *)

let apply_request_credentials ops headers actions destination =
  let headers = ops.op_inject_credentials destination headers in
  match actions with
  | None -> headers
  | Some actions ->
      let headers =
        List.fold_left headers_remove headers
          actions.Hook.actions_strip_request_headers
      in
      List.fold_left
        (fun headers header ->
          headers_insert headers header.Hook.resolved_name
            header.Hook.resolved_value)
        headers actions.Hook.actions_inject_request_headers

(* ---- body inspection (inspect_body / InspectStream) ---- *)

type request_log_context = {
  log_req_host : string;
  log_req_method : string;
  log_req_path : string;
}

type response_log_context = {
  log_resp_host : string;
  log_resp_method : string;
  log_resp_path : string;
  log_resp_status : int;
}

type body_log_context =
  | Request_log of request_log_context
  | Response_log of response_log_context

let body_log_line ctx len truncated =
  match ctx with
  | Request_log ctx ->
      Printf.sprintf
        "MITM inspected request body (host=%s, method=%s, path=%s, \
         body_len=%d, truncated=%b)"
        ctx.log_req_host ctx.log_req_method ctx.log_req_path len
        truncated
  | Response_log ctx ->
      Printf.sprintf
        "MITM inspected response body (host=%s, method=%s, path=%s, \
         status=%d, body_len=%d, truncated=%b)"
        ctx.log_resp_host ctx.log_resp_method ctx.log_resp_path
        ctx.log_resp_status len truncated

type inspect_stream = {
  mutable inspect_ctx : body_log_context option;
  mutable inspect_len : int;
  inspect_max_body_bytes : int;
}

let inspect_body max_body_bytes ctx =
  { inspect_ctx = Some ctx; inspect_len = 0;
    inspect_max_body_bytes = max_body_bytes }

type poll_result =
  | Poll_ready_chunk of (string, string) result option
  | Poll_pending

(* FuturesStream::poll_next: chunk adds saturating length, error
   passes through, end logs exactly once (ctx.take), pending
   passes through. *)
let inspect_poll_next ops stream inner =
  match inner with
  | Poll_pending -> Poll_pending
  | Poll_ready_chunk (Some (Ok bytes)) ->
      stream.inspect_len <-
        (let sum = stream.inspect_len + String.length bytes in
         if sum < stream.inspect_len then max_int else sum);
      Poll_ready_chunk (Some (Ok bytes))
  | Poll_ready_chunk (Some (Error _)) as ready -> ready
  | Poll_ready_chunk None ->
      (match stream.inspect_ctx with
       | Some ctx ->
           stream.inspect_ctx <- None;
           ops.op_log_info
             (body_log_line ctx stream.inspect_len
                (stream.inspect_len > stream.inspect_max_body_bytes))
       | None -> ());
      Poll_ready_chunk None

(* Drive a collected body through the inspect stream: one chunk
   then end, returning the log line emitted (if any). *)
let run_inspect ops max_body_bytes ctx body =
  let stream = inspect_body max_body_bytes ctx in
  let _ = inspect_poll_next ops stream (Poll_ready_chunk (Some (Ok body))) in
  let _ = inspect_poll_next ops stream (Poll_ready_chunk None) in
  stream.inspect_len

let respond_with_inspection ops resp inspect max_body_bytes method_
    log_path authority =
  if not inspect then Ok resp
  else begin
    let _ =
      run_inspect ops max_body_bytes
        (Response_log
           { log_resp_host = authority; log_resp_method = method_;
             log_resp_path = log_path; log_resp_status = resp.H.status })
        resp.H.body
    in
    Ok resp
  end

(* ---- PendingJwt::install ---- *)

let pending_jwt_install pending upstream =
  let policy = pending.pending_policy in
  let ops = policy.policy_ops in
  match
    ops.op_evaluate_hook policy.policy_target_host pending.pending_guest
      policy.policy_scheme policy.policy_target_port
      [ credential_destination policy pending.pending_guest ]
  with
  | Ok (Hook.Matched actions)
    when (match actions.Hook.actions_jwt with
          | Some active -> active == pending.pending_binding
          | None -> false)
         && !(pending.pending_binding.Hook.binding_grant.Hook.grant_alive)
         && pending.pending_resolved_current ->
      Ok
        { upstream with
          req_headers =
            headers_insert upstream.req_headers "authorization"
              pending.pending_resolved_header }
  | _ ->
      Error
        (deny_hook policy pending.pending_guest.req_method
           pending.pending_client)

(* ---- forward_request ---- *)

let forward_request ctx req =
  let policy = ctx.ctx_policy in
  let ops = policy.policy_ops in
  let destination = credential_destination policy req in
  match evaluate_mitm_policy policy req with
  | Error _ as e -> e
  | Ok (Block response) -> Ok response
  | Ok (Allow hook_actions) -> (
      let client = req.req_peer_addr in
      let jwt_result =
        match
          Option.bind hook_actions (fun actions ->
              actions.Hook.actions_jwt)
        with
        | None -> Ok None
        | Some binding -> (
            match ops.op_grant_resolve binding with
            | None ->
                Error (deny_hook policy req.req_method client)
            | Some (header, current) ->
                (* Guest snapshot: method/uri/headers only, empty
                   body, no extensions. *)
                let guest =
                  { req with req_body = "";
                    req_hop_by_hop_authority = false;
                    req_stripped_authorization = false;
                    req_dial_policy_authorization = None;
                    req_tunnel_dial_policy = false;
                    req_peer_addr = None }
                in
                Ok
                  (Some
                     { pending_policy = policy; pending_guest = guest;
                       pending_binding = binding;
                       pending_resolved_header = header;
                       pending_resolved_current = current;
                       pending_client = client }))
      in
      match jwt_result with
      | Error response -> Ok response
      | Ok jwt -> (
          let signing_result =
            match
              Option.bind hook_actions (fun actions ->
                  actions.Hook.actions_aws_sigv4)
            with
            | None -> Ok None
            | Some _signer -> (
                match ops.op_signer_plan req with
                | Ok (Some guest) -> Ok (Some guest)
                | Ok None -> Ok None
                | Error _ ->
                    Error (deny_hook policy req.req_method client))
          in
          match signing_result with
          | Error response -> Ok response
          | Ok signing ->
              let method_ = req.req_method in
              let path = path_and_query req in
              let log_path = path_for_log req in
              let authority =
                authority_header_value policy.policy_target_host
                  policy.policy_target_port policy.policy_scheme
              in
              (* Uri::builder scheme/authority/path_and_query. *)
              let uri_ok =
                match parse_authority authority with
                | Some _ -> path <> "" && path.[0] = '/' || path = "*"
                | None -> false
              in
              if not uri_ok then
                Error
                  (Printf.sprintf "invalid URI authority/path: %s%s"
                     authority path)
              else
                let headers =
                  apply_request_credentials ops req.req_headers
                    hook_actions destination
                in
                match header_value_from_str authority with
                | Error _ as e -> e
                | Ok host_value ->
                    let headers =
                      headers_insert headers "host" host_value
                    in
                    let inspect = inspect_enabled ctx.ctx_mitm in
                    let max_body = max_body_bytes ctx.ctx_mitm in
                    if inspect then
                      ignore
                        (run_inspect ops max_body
                           (Request_log
                              { log_req_host = authority;
                                log_req_method = method_;
                                log_req_path = log_path })
                           req.req_body);
                    let upstream_req =
                      { req with
                        req_uri_scheme = Some policy.policy_scheme;
                        req_uri_authority = Some authority;
                        req_uri_port = Some policy.policy_target_port;
                        req_path_and_query = Some path;
                        req_headers = headers }
                    in
                    let substituted =
                      match
                        Option.bind hook_actions (fun actions ->
                            actions.Hook.actions_body_secret_substitution)
                      with
                      | None -> Ok upstream_req
                      | Some _ -> (
                          match ops.op_substitution_apply upstream_req with
                          | Ok req -> Ok req
                          | Error _ ->
                              Error
                                (`Deny
                                   (deny_hook policy method_ client)))
                    in
                    match substituted with
                    | Error (`Deny response) -> Ok response
                    | Ok upstream_req -> (
                        let signed =
                          match signing with
                          | None -> Ok upstream_req
                          | Some guest -> (
                              match ops.op_signer_sign upstream_req guest with
                              | Ok req -> Ok req
                              | Error _ ->
                                  Error
                                    (`Deny
                                       (deny_hook policy method_ client)))
                        in
                        match signed with
                        | Error (`Deny response) -> Ok response
                        | Ok upstream_req ->
                            let upstream_req =
                              match ctx.ctx_dial_policy with
                              | Some (Dial_tunnel _) ->
                                  { upstream_req with
                                    req_tunnel_dial_policy = true }
                              | _ -> upstream_req
                            in
                            let upstream_resp =
                              if policy.policy_scheme = Http then
                                ops.op_forward_http upstream_req
                              else ops.op_serve_with_jwt upstream_req jwt
                            in
                            match upstream_resp with
                            | Error _ as e -> e
                            | Ok resp ->
                                respond_with_inspection ops resp inspect
                                  max_body method_ log_path authority)))

(* ---- handle_mitm_request ---- *)

let connection_tokens headers =
  List.concat_map
    (fun value ->
      List.filter_map
        (fun token ->
          let token = H.trim_ascii token in
          if token = "" then None
          else Some (String.lowercase_ascii token))
        (String.split_on_char ',' value))
    (headers_get_all headers "connection")

let handle_mitm_request ctx req =
  let policy = ctx.ctx_policy in
  let ops = policy.policy_ops in
  let review_block =
    match ctx.ctx_dial_policy with
    | Some (Dial_per_request _review) -> (
        let reviewed = { req with req_method = req.req_method } in
        let decision = ops.op_transaction_evaluate reviewed in
        match ops.op_enforce_https_decision decision with
        | Ok () -> None
        | Error response -> Some response)
    | _ -> None
  in
  match review_block with
  | Some response -> Ok response
  | None ->
      let req = ops.op_preserve_signing_headers req in
      let req = ops.op_preserve_substitution_headers req in
      let tokens = connection_tokens req.req_headers in
      let req =
        if List.mem "host" tokens then
          { req with req_hop_by_hop_authority = true }
        else req
      in
      let req =
        if
          List.mem "authorization" tokens
          && headers_get req.req_headers "authorization" <> None
        then { req with req_stripped_authorization = true }
        else req
      in
      let req =
        if policy.policy_scheme = Https then
          { req with
            req_headers =
              A.remove_hop_by_hop_request_headers req.req_headers }
        else req
      in
      match forward_request ctx req with
      | Ok resp -> Ok resp
      | Error err ->
          if ops.op_resolved_targets_denied_caused err then
            Ok (blocked_text_response reason_policy_denied)
          else begin
            ops.op_log_warn
              (Printf.sprintf "MITM request handling failed: %s" err);
            Ok (text_response 502 "mitm upstream error")
          end

(* ---- mitm_stream ---- *)

type stream_extensions = {
  ext_mitm_state : mitm_state option;
  ext_has_app_state : bool;
  ext_proxy_target : (string * int) option; (* host, port *)
  ext_mode : network_mode option;
  ext_review : request_review option;
  ext_dial_policy_authorization : R.host_authorization option;
  ext_tunnel_authorization : R.host_authorization;
  ext_has_executor : bool;
}

type mitm_stream_ops = {
  stream_state_ops : mitm_state_ops;
  stream_mitm_ops : mitm_ops;
  op_tls_handshake :
    string -> bool -> (string, string) result;
    (* acceptor.serve(stream); bool = review slot held, so the
       10s deadline applies.  Error strings: "timeout" models
       the elapsed deadline, others are handshake errors. *)
  op_http_serve :
    mitm_request_context -> bool -> (unit, string) result;
    (* http_service.serve; bool = RemoveResponseHeaderLayer
       hop_by_hop present (HTTPS only). *)
}

let mitm_stream ops extensions scheme =
  match extensions.ext_mitm_state with
  | None -> Error "missing MITM state"
  | Some mitm ->
      if not extensions.ext_has_app_state then
        Error "missing app state"
      else
        match extensions.ext_proxy_target with
        | None -> Error "missing proxy target"
        | Some (target_host_raw, target_port) ->
            let target_host = normalize_host target_host_raw in
            let mode =
              Option.value extensions.ext_mode ~default:Cfg.Full
            in
            let review = extensions.ext_review in
            let upstream_from_env_proxy =
              mitm.state_allow_upstream_proxy && review = None
            in
            let ctx =
              { ctx_dial_policy =
                  (match review with
                   | Some review -> Some (Dial_per_request review)
                   | None ->
                       Option.map
                         (fun auth -> Dial_tunnel auth)
                         extensions.ext_dial_policy_authorization);
                ctx_policy =
                  { policy_target_host = target_host;
                    policy_target_port = target_port;
                    policy_tunnel_authorization =
                      extensions.ext_tunnel_authorization;
                    policy_scheme = scheme;
                    policy_mode = mode;
                    policy_ops = ops.stream_mitm_ops };
                ctx_mitm = mitm;
                ctx_upstream_from_env_proxy = upstream_from_env_proxy }
            in
            let remove_response_hop_by_hop = scheme = Https in
            let serve_result =
              if scheme = Https then
                let slot =
                  match review with
                  | None -> Ok None
                  | Some _ -> (
                      match try_acquire_review_handshake mitm with
                      | Some () -> Ok (Some ())
                      | None ->
                          Error "too many pending review handshakes")
                in
                match slot with
                | Error err -> Error (`Raw err)
                | Ok slot -> (
                    match
                      tls_acceptor_data_for_host ops.stream_state_ops
                        mitm target_host
                    with
                    | Error err ->
                        if slot <> None then
                          release_review_handshake mitm;
                        Error (`Raw err)
                    | Ok acceptor -> (
                        let handshake =
                          ops.op_tls_handshake acceptor (slot <> None)
                        in
                        if slot <> None then
                          release_review_handshake mitm;
                        match handshake with
                        | Error "timeout" when slot <> None ->
                            Error (`Raw "review TLS handshake timed out")
                        | Error err ->
                            Error
                              (`Raw
                                 (Printf.sprintf
                                    "MITM handshake error: %s" err))
                        | Ok _tls -> (
                            match
                              ops.op_http_serve ctx
                                remove_response_hop_by_hop
                            with
                            | Ok () -> Ok ()
                            | Error err -> Error (`Serve err))))
              else
                match ops.op_http_serve ctx remove_response_hop_by_hop with
                | Ok () -> Ok ()
                | Error err -> Error (`Serve err)
            in
            (match serve_result with
             | Ok () -> Ok ctx
             | Error (`Raw err) -> Error err
             | Error (`Serve err) ->
                 Error (Printf.sprintf "MITM serve error: %s" err))

(* ---- registry ---- *)

let deepened_bodies =
  [ "MitmState::new"; "MitmState::Debug";
    "MitmState::tls_acceptor_data_for_host";
    "MitmState::inspect_enabled"; "MitmState::max_body_bytes";
    "MitmUpstreamConfig"; "MitmPolicyContext::deny_hook";
    "MitmPolicyContext::placeholders_match";
    "MitmPolicyContext::credential_destination";
    "RequestReview::Debug"; "MitmDialPolicy"; "MitmRequestContext";
    "PendingJwt::install"; "MitmPolicyDecision"; "mitm_stream";
    "handle_mitm_request"; "forward_request";
    "mitm_blocking_response"; "evaluate_mitm_policy";
    "apply_request_credentials"; "respond_with_inspection";
    "inspect_body"; "InspectStream::poll_next";
    "RequestLogContext::log"; "ResponseLogContext::log";
    "extract_request_host"; "authority_header_value";
    "path_and_query"; "path_for_log" ]

let deepened_count = List.length deepened_bodies
