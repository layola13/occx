(* Completeness deepening round 9: plan-only / network-proxy /
   launch-adjacent accept surface (2026-12-24).

   Census at 7e215033 vs upstream 52baeae: remaining plan-only 0
   (round 4) and exact-name network-proxy census 845/845
   (round 6), but network-proxy/src/http_proxy.rs (2,318 lines;
   1,365 non-test) was only reached through the round-4 stream
   plans for its listener/tunnel bodies and one-line residual
   projections in Codex_proxy_windows_residual
   (http_connect_accept = enforce_https_decision ~allowed,
   validate_absolute_form_host_header as a normalize_host
   equality, json_blocked / blocked_text_with_details /
   proxy_disabled_response as fixed strings, emit_http_* as
   host-only strings).  The two largest bodies in the file --
   http_connect_accept and http_plain_proxy, which own the
   launch-time accept decision for every proxied request --
   had no executable semantic body at all.

   This module transcribes the whole non-test http_proxy.rs
   surface semantic 1:1 under upstream names: ConnectMitmMode,
   run_http_proxy{,_with_std_listener,_with_listener},
   http_proxy_service (HTTP/1-only layer stack + CONNECT
   upgrade dispatch), http_connect_accept (duplicate-Host
   cardinality, missing state/authority/host, disabled,
   request-review vs evaluate-for-dial + enforce, mode/MITM
   state/requirement reads, brokered-HTTP limited-mode
   exception, MITM-required block with audit + record +
   warn, extension insertion order, 200 empty body),
   enforce_https_decision, http_connect_proxy (missing
   interception policy, DetectProtocol peek dispatch incl.
   opaque-in-limited refusal), mitm_connect_tunnel,
   forward_connect_tunnel (upstream-proxy selection, route
   log, TLS-tunnel connector layering, dial/forward elapsed
   logs and error contexts), http_plain_proxy (duplicate
   Host, missing state, method policy read, the x-unix-socket
   escape hatch in upstream order, absolute-form Host
   validation, disabled, review-transaction vs dial
   evaluation, deny / MITM-Always / method / hooked-host
   blocks, credential destinations before hook evaluation,
   injection, reviewed-request direct-client rule, hop-by-hop
   strip after metadata extraction, ResolvedTargetsDenied
   policy_denied mapping, upstream-failure 502),
   forward_request_credential_destinations (OPTIONS "*"
   root-scope, plaintext opt-in bare-host destination),
   proxy_via_unix_socket (macOS arm transform, non-macOS
   refusal), client_addr, validate_absolute_form_host_header
   (scheme gate, typed-Host parse, host/port/default-port
   arms), remove_hop_by_hop_request_headers (Connection
   token loop superseding the round-7 simplified projection
   for this file), json_blocked + BlockedResponse serde
   field order / skip-if-none, blocked_text_with_details,
   proxy_disabled_response (audit endpoint override),
   internal_error, text_response, emit_http_{block,allow}_
   decision_audit_event; plus the responses.rs helpers they
   render through (blocked_header_value, blocked_message,
   blocked_message_with_policy, blocked_text_response{,_with_
   policy}, json_response) and the socks5.rs tail that shares
   them (SocksMitmMode, Socks5TcpConnection poll/local/peer/
   extensions arms, emit_socks_block_decision_audit_event,
   policy_denied_error).

   Host effects enter as injected inputs at the upstream call
   boundary through [proxy_state_ops] / explicit callbacks:
   listener bind/convert/serve, state reads (enabled, method,
   mode, MITM state/requirement, unix-socket allowlist),
   policy decider review/evaluation, audit/record sinks,
   tracing sink ([log]), clock elapsed values, credential
   injection, upstream/unix serve, tunnel peek/forward/MITM
   stream execution.  Live listener/TLS/stream execution and
   the macOS unix-socket arm remain unverified on this Linux
   host (platform_verified = false), not claimed executed.
   ococ overlap registered only: no ococ network proxy;
   normalize_host and the audit as_str tables are reused
   copy-style from existing occx modules, no ococ library
   linking. *)

let platform_verified = false

module A = Codex_network_policy_audit_transaction_semantics
module Cfg = Codex_proxy_config_dial_policy
module Dm = Codex_domain_matcher

(* ---- reasons.rs constants (verbatim, via round 7) ---- *)

let reason_denied = A.reason_denied
let reason_method_not_allowed = A.reason_method_not_allowed
let reason_mitm_hook_denied = A.reason_mitm_hook_denied
let reason_mitm_required = A.reason_mitm_required
let reason_not_allowed = A.reason_not_allowed
let reason_not_allowed_local = A.reason_not_allowed_local
let reason_policy_denied = A.reason_policy_denied
let reason_proxy_disabled = A.reason_proxy_disabled
let reason_unix_socket_unsupported = A.reason_unix_socket_unsupported

type network_mode = Cfg.network_mode

(* Debug rendering of NetworkMode in warn lines. *)
let network_mode_debug = function
  | Cfg.Limited -> "Limited"
  | Cfg.Full -> "Full"

(* brokered_tunnel::BrokeredProtocols { tls, http }. *)
type brokered_protocols = { proto_tls : bool; proto_http : bool }

let brokered_protocols_debug p =
  Printf.sprintf "BrokeredProtocols { tls: %b, http: %b }" p.proto_tls
    p.proto_http

(* http_proxy.rs ConnectMitmMode / socks5.rs SocksMitmMode: the
   same three-arm shape, kept as distinct types as upstream. *)
type connect_mitm_mode =
  | Connect_disabled
  | Connect_enabled
  | Connect_detect_protocol of brokered_protocols

type socks_mitm_mode =
  | Socks_disabled
  | Socks_enabled
  | Socks_detect_protocol of brokered_protocols

(* runtime::HostMitmRequirement. *)
type host_mitm_requirement =
  | Mitm_none
  | Mitm_credential of brokered_protocols
  | Mitm_always

let host_mitm_requirement_debug = function
  | Mitm_none -> "None"
  | Mitm_credential protocols ->
      Printf.sprintf "Credential(%s)" (brokered_protocols_debug protocols)
  | Mitm_always -> "Always"

(* ---- header map projection (rama HeaderMap semantics) ---- *)

type headers = (string * string) list

let header_name_eq a b =
  String.lowercase_ascii a = String.lowercase_ascii b

let headers_get_all headers name =
  List.filter_map
    (fun (n, v) -> if header_name_eq n name then Some v else None)
    headers

let headers_get headers name =
  match headers_get_all headers name with
  | value :: _ -> Some value
  | [] -> None

(* HeaderMap::remove removes every value for the name. *)
let headers_remove headers name =
  List.filter (fun (n, _) -> not (header_name_eq n name)) headers

(* HeaderMap::insert replaces every existing value. *)
let headers_insert headers name value =
  headers_remove headers name @ [ (name, value) ]

let trim_ascii s =
  let n = String.length s in
  let start = ref 0 in
  while
    !start < n
    && (s.[!start] = ' ' || s.[!start] = '\t' || s.[!start] = '\r'
       || s.[!start] = '\n')
  do
    incr start
  done;
  let stop = ref (n - 1) in
  while
    !stop >= !start
    && (s.[!stop] = ' ' || s.[!stop] = '\t' || s.[!stop] = '\r'
       || s.[!stop] = '\n')
  do
    decr stop
  done;
  if !stop < !start then "" else String.sub s !start (!stop - !start + 1)

(* HeaderName::from_bytes validity: RFC token characters. *)
let is_valid_header_name name =
  let token_char c =
    (c >= 'a' && c <= 'z')
    || (c >= 'A' && c <= 'Z')
    || (c >= '0' && c <= '9')
    || String.contains "!#$%&'*+-.^_`|~" c
  in
  String.length name > 0 && String.for_all token_char name

(* ---- response projection ---- *)

type response = {
  status : int;
  resp_headers : headers;
  body : string;
}

let status_bad_request = 400
let status_forbidden = 403
let status_not_implemented = 501
let status_bad_gateway = 502
let status_service_unavailable = 503
let status_internal_server_error = 500
let status_ok = 200

(* http_proxy.rs text_response; responses.rs has the identical
   body.  The builder-failure fallback (Response::new with the
   same body, default 200, no content-type) is unreachable for
   the statuses used here and is modelled by [builder_ok]. *)
let text_response ?(builder_ok = true) status body =
  if builder_ok then
    { status; resp_headers = [ ("content-type", "text/plain") ]; body }
  else { status = status_ok; resp_headers = []; body }

let json_escape s =
  let buf = Buffer.create (String.length s + 2) in
  String.iter
    (fun c ->
      match c with
      | '"' -> Buffer.add_string buf "\\\""
      | '\\' -> Buffer.add_string buf "\\\\"
      | '\n' -> Buffer.add_string buf "\\n"
      | '\r' -> Buffer.add_string buf "\\r"
      | '\t' -> Buffer.add_string buf "\\t"
      | c when Char.code c < 0x20 ->
          Buffer.add_string buf (Printf.sprintf "\\u%04x" (Char.code c))
      | c -> Buffer.add_char buf c)
    s;
  Buffer.contents buf

let json_string s = "\"" ^ json_escape s ^ "\""

(* responses.rs json_response: serialize failure logs and falls
   back to "{}"; builder failure logs and falls back to a bare
   "{}" response.  Status is 200 until the caller overwrites. *)
let json_response ?(builder_ok = true) ~log ~serialize value =
  let body =
    match serialize value with
    | Ok body -> body
    | Error err ->
        log "error" (Printf.sprintf "failed to serialize JSON response: %s" err);
        "{}"
  in
  if builder_ok then
    { status = status_ok;
      resp_headers = [ ("content-type", "application/json") ];
      body }
  else begin
    log "error" "failed to build JSON response: builder error";
    { status = status_ok; resp_headers = []; body = "{}" }
  end

(* ---- responses.rs policy details + blocked rendering ---- *)

type policy_decision_details = {
  details_decision : A.network_policy_decision;
  details_reason : string;
  details_source : A.network_decision_source;
  details_protocol : A.network_protocol;
  details_host : string;
  details_port : int;
}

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
  else if reason = reason_mitm_required then "MITM required for limited HTTPS."
  else if reason = reason_proxy_disabled then "network proxy is disabled"
  else "Request blocked by network policy."

(* blocked_message_with_policy ignores details.reason/host. *)
let blocked_message_with_policy reason _details = blocked_message reason

let blocked_text_response ?(builder_ok = true) reason =
  if builder_ok then
    { status = status_forbidden;
      resp_headers =
        [ ("content-type", "text/plain");
          ("x-proxy-error", blocked_header_value reason) ];
      body = blocked_message reason }
  else { status = status_ok; resp_headers = []; body = "blocked" }

let blocked_text_response_with_policy ?(builder_ok = true) reason details =
  if builder_ok then
    { status = status_forbidden;
      resp_headers =
        [ ("content-type", "text/plain");
          ("x-proxy-error", blocked_header_value reason) ];
      body = blocked_message_with_policy reason details }
  else { status = status_ok; resp_headers = []; body = "blocked" }

(* http_proxy.rs BlockedResponse serde shape: field order
   status/host/reason/decision/source/protocol/port/message,
   the last five skipped when None. *)
type blocked_response = {
  blocked_status : string;
  blocked_host : string;
  blocked_reason : string;
  blocked_decision : string option;
  blocked_source : string option;
  blocked_protocol : string option;
  blocked_port : int option;
  blocked_message : string option;
}

let blocked_response_to_json r =
  let fields =
    [ Printf.sprintf "\"status\":%s" (json_string r.blocked_status);
      Printf.sprintf "\"host\":%s" (json_string r.blocked_host);
      Printf.sprintf "\"reason\":%s" (json_string r.blocked_reason) ]
  in
  let opt_string name = function
    | None -> []
    | Some value -> [ Printf.sprintf "\"%s\":%s" name (json_string value) ]
  in
  let fields =
    fields
    @ opt_string "decision" r.blocked_decision
    @ opt_string "source" r.blocked_source
    @ opt_string "protocol" r.blocked_protocol
    @ (match r.blocked_port with
       | None -> []
       | Some port -> [ Printf.sprintf "\"port\":%d" port ])
    @ opt_string "message" r.blocked_message
  in
  "{" ^ String.concat "," fields ^ "}"

(* http_proxy.rs json_blocked: details expand to message /
   decision / source / protocol / port; status overwritten to
   403 and x-proxy-error inserted after json_response. *)
let json_blocked ~log host reason details =
  let message, decision, source, protocol, port =
    match details with
    | Some d ->
        ( Some (blocked_message_with_policy reason d),
          Some (A.network_policy_decision_as_str d.details_decision),
          Some (A.network_decision_source_as_str d.details_source),
          Some (A.as_policy_protocol d.details_protocol),
          Some d.details_port )
    | None -> (None, None, None, None, None)
  in
  let payload =
    { blocked_status = "blocked";
      blocked_host = host;
      blocked_reason = reason;
      blocked_decision = decision;
      blocked_source = source;
      blocked_protocol = protocol;
      blocked_port = port;
      blocked_message = message }
  in
  let resp =
    json_response ~log
      ~serialize:(fun r -> Ok (blocked_response_to_json r))
      payload
  in
  { resp with
    status = status_forbidden;
    resp_headers =
      headers_insert resp.resp_headers "x-proxy-error"
        (blocked_header_value reason) }

let blocked_text_with_details reason details =
  blocked_text_response_with_policy reason details

(* ---- audit / blocked-record argument shapes ---- *)

type block_decision_audit_event_args = {
  audit_source : A.network_decision_source;
  audit_reason : string;
  audit_protocol : A.network_protocol;
  audit_server_address : string;
  audit_server_port : int;
  audit_method : string option;
  audit_client_addr : string option;
}

(* state::BlockedRequestArgs as constructed at the http_proxy
   call sites (execution_id attribution is stamped by state). *)
type blocked_request_args = {
  record_host : string;
  record_reason : string;
  record_client : string option;
  record_method : string option;
  record_mode : network_mode option;
  record_protocol : string;
  record_decision : string option;
  record_source : string option;
  record_port : int option;
}

type network_decision =
  | Decision_allow
  | Decision_deny of {
      deny_reason : string;
      deny_source : A.network_decision_source;
      deny_decision : A.network_policy_decision;
    }

(* rama HostWithPort as RequestContext exposes it: host, the
   resolved port, the explicitly written port (authority.port
   in validate_absolute_form_host_header) and whether the
   authority carries the scheme default port. *)
type authority = {
  authority_host : string;
  authority_port : int;
  authority_explicit_port : int option;
  authority_has_default_port : bool;
}

let authority_display authority =
  let host = authority.authority_host in
  let host =
    if String.contains host ':' && not (String.starts_with ~prefix:"[" host)
    then "[" ^ host ^ "]"
    else host
  in
  Printf.sprintf "%s:%d" host authority.authority_port

(* network_policy::NetworkPolicyRequest as built by the accept
   paths (command / exec_policy_hint always None here). *)
type policy_request = {
  policy_protocol : A.network_protocol;
  policy_host : string;
  policy_port : int;
  policy_environment_id : string option;
  policy_client_addr : string option;
  policy_method : string option;
  policy_command : string option;
  policy_exec_policy_hint : string option;
  mutable policy_disconnect_attached : bool;
}

let policy_request_new ~protocol ~host ~port ~environment_id ~client_addr
    ~method_ =
  { policy_protocol = protocol;
    policy_host = host;
    policy_port = port;
    policy_environment_id = environment_id;
    policy_client_addr = client_addr;
    policy_method = method_;
    policy_command = None;
    policy_exec_policy_hint = None;
    policy_disconnect_attached = false }

(* ---- request / extension projection ---- *)

(* The rama Request fields + typed extensions the accept paths
   read or insert, in insertion order upstream: ProxyTarget,
   ConnectMitmMode, NetworkMode, Arc<MitmState>, plus the
   RequestReview marker and the attribution state presence. *)
type http_request = {
  mutable request_method : string;
  mutable request_uri_scheme : string option;
  mutable request_path_and_query : string option;
  mutable request_headers : headers;
  (* RequestContext::try_from outcome. *)
  request_authority : (authority, string) result;
  (* SocketInfo peer_addr, when present. *)
  request_client_addr : string option;
  (* Arc<NetworkProxyState> extension presence. *)
  request_has_state : bool;
  mutable ext_proxy_target : authority option;
  mutable ext_connect_mitm_mode : connect_mitm_mode option;
  mutable ext_network_mode : network_mode option;
  mutable ext_mitm_state_present : bool;
  mutable ext_request_review : bool;
  mutable ext_upstream_proxy : string option;
}

let make_http_request ?(method_ = "GET") ?uri_scheme ?path_and_query
    ?(headers = []) ?(client_addr = None) ?(has_state = true) authority =
  { request_method = method_;
    request_uri_scheme = uri_scheme;
    request_path_and_query = path_and_query;
    request_headers = headers;
    request_authority = authority;
    request_client_addr = client_addr;
    request_has_state = has_state;
    ext_proxy_target = None;
    ext_connect_mitm_mode = None;
    ext_network_mode = None;
    ext_mitm_state_present = false;
    ext_request_review = false;
    ext_upstream_proxy = None }

(* mitm_hook::MitmHookOrigin. *)
type mitm_hook_origin = { origin_scheme : string; origin_port : int }

type hook_evaluation =
  | Hook_matched
  | Hook_hooked_host_no_match
  | Hook_no_hooks_for_host

type upstream_client_kind =
  | Upstream_from_env_proxy
  | Upstream_direct
  | Upstream_unix_socket of string

(* Upstream serve failure: ResolvedTargetsDenied::caused is
   distinguished exactly as http_plain_proxy matches it. *)
type upstream_serve_error =
  | Serve_error of string
  | Serve_resolved_targets_denied of string

type tunnel_protocol = Tunnel_tls | Tunnel_http | Tunnel_opaque

(* Host effects at the upstream call boundary.  Every field is
   one upstream call: state reads, decider hooks, audit/record
   sinks, tracing, credential injection, serve. *)
type proxy_state_ops = {
  log : string -> string -> unit;
  audit_block : block_decision_audit_event_args -> unit;
  audit_allow : block_decision_audit_event_args -> unit;
  record_blocked : blocked_request_args -> unit;
  enabled : unit -> (bool, string) result;
  method_allowed : string -> (bool, string) result;
  network_mode : unit -> (network_mode, string) result;
  (* Ok present / Err wording; the MitmState itself is opaque. *)
  mitm_state : unit -> (bool, string) result;
  host_mitm_requirement :
    string -> int -> (host_mitm_requirement, string) result;
  allow_upstream_proxy : unit -> (bool, string) result;
  is_unix_socket_allowed : string -> (bool, string) result;
  unix_socket_permissions_supported : bool;
  on_macos : bool;
  plaintext_credential_injection_enabled : unit -> (bool, string) result;
  evaluate_mitm_hook_request :
    string ->
    http_request ->
    mitm_hook_origin ->
    string list ->
    (hook_evaluation, string) result;
  inject_request_credentials : string -> headers ref -> unit;
  serve_upstream :
    upstream_client_kind ->
    http_request ->
    (response, upstream_serve_error) result;
  serve_unix_socket : string -> http_request -> (response, string) result;
}

let default_proxy_state_ops =
  { log = (fun _ _ -> ());
    audit_block = (fun _ -> ());
    audit_allow = (fun _ -> ());
    record_blocked = (fun _ -> ());
    enabled = (fun () -> Ok true);
    method_allowed = (fun _ -> Ok true);
    network_mode = (fun () -> Ok Cfg.Full);
    mitm_state = (fun () -> Ok true);
    host_mitm_requirement = (fun _ _ -> Ok Mitm_none);
    allow_upstream_proxy = (fun () -> Ok false);
    is_unix_socket_allowed = (fun _ -> Ok false);
    unix_socket_permissions_supported = false;
    on_macos = false;
    plaintext_credential_injection_enabled = (fun () -> Ok false);
    evaluate_mitm_hook_request =
      (fun _ _ _ _ -> Ok Hook_no_hooks_for_host);
    inject_request_credentials = (fun _ _ -> ());
    serve_upstream =
      (fun _ _ -> Ok { status = status_ok; resp_headers = []; body = "" });
    serve_unix_socket =
      (fun _ _ -> Ok { status = status_ok; resp_headers = []; body = "" }) }

(* emit_http_{block,allow}_decision_audit_event delegate to
   network_policy::emit_{block,allow}_decision_audit_event
   (round 7) with the args unchanged. *)
let emit_http_block_decision_audit_event ops args = ops.audit_block args
let emit_http_allow_decision_audit_event ops args = ops.audit_allow args

(* socks5.rs emit_socks_block_decision_audit_event: method is
   always None on the SOCKS audit shape. *)
let emit_socks_block_decision_audit_event ops ~source ~reason ~protocol
    ~host ~port ~client_addr =
  ops.audit_block
    { audit_source = source;
      audit_reason = reason;
      audit_protocol = protocol;
      audit_server_address = host;
      audit_server_port = port;
      audit_method = None;
      audit_client_addr = client_addr }

(* socks5.rs policy_denied_error: PermissionDenied carrying
   the blocked message. *)
let policy_denied_error reason details =
  ("PermissionDenied", blocked_message_with_policy reason details)

(* http_proxy.rs internal_error: error log, then the fixed
   500 "error" text body. *)
let internal_error ops context err =
  ops.log "error" (Printf.sprintf "%s: %s" context err);
  text_response status_internal_server_error "error"

(* http_proxy.rs proxy_disabled_response: audit (with the
   optional endpoint override, used by the unix-socket arm as
   ("unix-socket", 0)), record with decision "deny" / source
   "proxy_state" literals and the protocol's policy name,
   then 503 with the blocked message. *)
let proxy_disabled_response ops ~host ~port ~client ~method_ ~protocol
    ~audit_endpoint_override =
  let audit_server_address, audit_server_port =
    match audit_endpoint_override with
    | Some (address, override_port) -> (address, override_port)
    | None -> (host, port)
  in
  emit_http_block_decision_audit_event ops
    { audit_source = A.Proxy_state;
      audit_reason = reason_proxy_disabled;
      audit_protocol = protocol;
      audit_server_address;
      audit_server_port;
      audit_method = method_;
      audit_client_addr = client };
  ops.record_blocked
    { record_host = host;
      record_reason = reason_proxy_disabled;
      record_client = client;
      record_method = method_;
      record_mode = None;
      record_protocol = A.as_policy_protocol protocol;
      record_decision = Some "deny";
      record_source = Some "proxy_state";
      record_port = Some port };
  let details =
    { details_decision = A.Decision_deny;
      details_reason = reason_proxy_disabled;
      details_source = A.Proxy_state;
      details_protocol = protocol;
      details_host = host;
      details_port = port }
  in
  text_response status_service_unavailable
    (blocked_message_with_policy reason_proxy_disabled details)

(* http_proxy.rs client_addr: SocketInfo peer_addr rendering. *)
let client_addr request = request.request_client_addr

let client_or_default = function Some client -> client | None -> ""

(* Typed Host header parse (rama headers::Host): host plus the
   explicitly written port.  Bracketed IPv6 keeps its brackets
   in the host spelling, as the authority host does. *)
let parse_typed_host value =
  let value = trim_ascii value in
  let parse_port text =
    if text = "" then None
    else if String.for_all (fun c -> c >= '0' && c <= '9') text then
      match int_of_string_opt text with
      | Some port when port <= 65535 -> Some port
      | _ -> None
    else None
  in
  let valid_host host =
    host <> ""
    && String.for_all
         (fun c ->
           Char.code c > 0x20 && Char.code c <> 0x7f && c <> '/' && c <> '@'
           && c <> '?' && c <> '#')
         host
  in
  if String.starts_with ~prefix:"[" value then
    match String.index_opt value ']' with
    | None -> None
    | Some close ->
        let host = String.sub value 0 (close + 1) in
        let rest =
          String.sub value (close + 1) (String.length value - close - 1)
        in
        if rest = "" then Some (host, None)
        else if String.starts_with ~prefix:":" rest then
          match parse_port (String.sub rest 1 (String.length rest - 1)) with
          | Some port -> Some (host, Some port)
          | None -> None
        else None
  else
    match String.rindex_opt value ':' with
    | None -> if valid_host value then Some (value, None) else None
    | Some colon ->
        let host = String.sub value 0 colon in
        let port_text =
          String.sub value (colon + 1) (String.length value - colon - 1)
        in
        if String.contains host ':' then None
        else if not (valid_host host) then None
        else
          (match parse_port port_text with
           | Some port -> Some (host, Some port)
           | None -> None)

(* http_proxy.rs validate_absolute_form_host_header.  Only
   absolute-form requests (URI scheme present) are checked; a
   missing Host header is allowed (the authority came from
   the target); an unparseable one is "invalid Host header";
   host must equal the authority host exactly, an explicit
   Host port must equal the authority's explicit port, and a
   portless Host requires a default-port authority. *)
let validate_absolute_form_host_header request authority =
  match request.request_uri_scheme with
  | None -> Ok ()
  | Some _ -> (
      match headers_get request.request_headers "host" with
      | None -> Ok ()
      | Some raw -> (
          match parse_typed_host raw with
          | None -> Error "invalid Host header"
          | Some (host, host_port) ->
              if host <> authority.authority_host then
                Error "Host header does not match request target"
              else
                (match host_port with
                 | Some port ->
                     if Some port <> authority.authority_explicit_port then
                       Error "Host header does not match request target"
                     else Ok ()
                 | None ->
                     if not authority.authority_has_default_port then
                       Error "Host header does not match request target"
                     else Ok ())))

(* http_proxy.rs remove_hop_by_hop_request_headers: while a
   Connection header remains, remove it and every header it
   names (comma tokens, trimmed, empties dropped, invalid
   names skipped; a non-UTF8 value removes only Connection --
   modelled by [connection_value_utf8]); then the fixed list
   keep-alive / proxy-connection / proxy-authorization /
   trailer / transfer-encoding / upgrade, then "te". *)
let remove_hop_by_hop_request_headers ?(connection_value_utf8 = true)
    headers =
  let rec drain_connection headers =
    match headers_get headers "connection" with
    | None -> headers
    | Some raw ->
        let headers = headers_remove headers "connection" in
        let headers =
          if not connection_value_utf8 then headers
          else
            let tokens =
              String.split_on_char ',' raw
              |> List.map trim_ascii
              |> List.filter (fun token -> token <> "")
            in
            List.fold_left
              (fun headers token ->
                if is_valid_header_name token then
                  headers_remove headers token
                else headers)
              headers tokens
        in
        drain_connection headers
  in
  let headers = drain_connection headers in
  let headers =
    List.fold_left headers_remove headers
      [ "keep-alive"; "proxy-connection"; "proxy-authorization"; "trailer";
        "transfer-encoding"; "upgrade" ]
  in
  headers_remove headers "te"

(* Duplicate Host cardinality, checked before any policy or
   upstream selection in both accept paths: a second Host
   field line, identical or not, is a 400. *)
let has_multiple_host_headers request =
  match headers_get_all request.request_headers "host" with
  | _ :: _ :: _ -> true
  | _ -> false

(* ---- listener entry points + service layer stack ---- *)

(* run_http_proxy: bind, wrapping the rama BoxError through
   OpaqueError into anyhow with the "bind HTTP proxy: {addr}"
   context, then run with the bound listener. *)
let run_http_proxy ~bind ~run_with_listener addr =
  match bind addr with
  | Error err -> Error (Printf.sprintf "bind HTTP proxy: %s: %s" addr err)
  | Ok listener -> run_with_listener listener

(* run_http_proxy_with_std_listener: conversion failure is
   the "convert std listener to HTTP proxy listener" context. *)
let run_http_proxy_with_std_listener ~convert ~run_with_listener listener =
  match convert listener with
  | Error err ->
      Error
        (Printf.sprintf "convert std listener to HTTP proxy listener: %s" err)
  | Ok listener -> run_with_listener listener

(* run_http_proxy_with_listener: log the bound address when
   readable, serve graceful under CancelOnShutdown, always
   Ok once serving ends. *)
let run_http_proxy_with_listener ops ~local_addr ~serve_graceful =
  (match local_addr with
   | Ok addr -> ops.log "info" (Printf.sprintf "HTTP proxy listening on %s" addr)
   | Error _ -> ());
  serve_graceful ();
  Ok ()

(* http_proxy_service layer stack, as a descriptor: rustls
   provider ensured first; HTTP/1 only (auto version sniffing
   can stall local clients on macOS before CONNECT /
   absolute-form handling); UpgradeLayer on CONNECT with
   http_connect_accept as the accept service and
   CancelOnShutdown(http_connect_proxy) as the upgrade
   service; RemoveResponseHeaderLayer::hop_by_hop; the plain
   service is http_plain_proxy; the whole stack is wrapped in
   BindConnectionAttribution and boxed. *)
type http_proxy_service_descriptor = {
  service_http1_only : bool;
  service_connect_matcher : string;
  service_accept : string;
  service_upgrade : string;
  service_upgrade_cancel_on_shutdown : bool;
  service_remove_response_hop_by_hop : bool;
  service_plain : string;
  service_attribution_wrap : bool;
  service_environment_id : string option;
}

let http_proxy_service ~ensure_rustls_crypto_provider ~environment_id =
  ensure_rustls_crypto_provider ();
  { service_http1_only = true;
    service_connect_matcher = "CONNECT";
    service_accept = "http_connect_accept";
    service_upgrade = "http_connect_proxy";
    service_upgrade_cancel_on_shutdown = true;
    service_remove_response_hop_by_hop = true;
    service_plain = "http_plain_proxy";
    service_attribution_wrap = true;
    service_environment_id = environment_id }

(* Which arm of the stack a request enters: CONNECT goes to
   the upgrade accept path, everything else to plain. *)
let http_proxy_service_dispatch descriptor request =
  if request.request_method = descriptor.service_connect_matcher then
    `Connect_accept
  else `Plain

(* ---- enforce_https_decision ---- *)

(* Deny records the blocked request (mode None, protocol
   "http-connect"), warns, and returns the blocked text;
   Allow passes; an evaluation error is the internal_error
   "failed to evaluate HTTPS policy". *)
let enforce_https_decision ops request result =
  match result with
  | Error err -> Error (internal_error ops "failed to evaluate HTTPS policy" err)
  | Ok Decision_allow -> Ok ()
  | Ok (Decision_deny { deny_reason; deny_source; deny_decision }) ->
      let details =
        { details_decision = deny_decision;
          details_reason = deny_reason;
          details_source = deny_source;
          details_protocol = request.policy_protocol;
          details_host = request.policy_host;
          details_port = request.policy_port }
      in
      ops.record_blocked
        { record_host = request.policy_host;
          record_reason = deny_reason;
          record_client = request.policy_client_addr;
          record_method = request.policy_method;
          record_mode = None;
          record_protocol = "http-connect";
          record_decision =
            Some (A.network_policy_decision_as_str deny_decision);
          record_source = Some (A.network_decision_source_as_str deny_source);
          record_port = Some request.policy_port };
      ops.log "warn"
        (Printf.sprintf "HTTPS blocked (client=%s, host=%s, reason=%s)"
           (client_or_default request.policy_client_addr)
           request.policy_host deny_reason);
      Error (blocked_text_with_details deny_reason details)

(* ---- http_connect_accept ---- *)

(* Decider inputs at the upstream boundary: [has_decider]
   mirrors policy_decider.is_some(); requires_review and
   evaluate_host_policy_for_dial are the transaction /
   network_policy calls (round 7) with the request and, for
   dial evaluation, the authority + extensions. *)
type connect_accept_ops = {
  state_ops : proxy_state_ops;
  has_decider : bool;
  environment_id : string option;
  requires_review : policy_request -> (bool, string) result;
  evaluate_host_policy_for_dial :
    policy_request -> authority -> (network_decision, string) result;
}

let http_connect_accept accept_ops request =
  let ops = accept_ops.state_ops in
  if has_multiple_host_headers request then
    Error (text_response status_bad_request "multiple Host headers")
  else if not request.request_has_state then
    Error (text_response status_internal_server_error "missing state")
  else
    match request.request_authority with
    | Error err ->
        ops.log "warn" (Printf.sprintf "CONNECT missing authority: %s" err);
        Error (text_response status_bad_request "missing authority")
    | Ok authority ->
        let host = Dm.normalize_host authority.authority_host in
        if host = "" then
          Error (text_response status_bad_request "invalid host")
        else
          let client = client_addr request in
          (match ops.enabled () with
           | Error err ->
               Error (internal_error ops "failed to read enabled state" err)
           | Ok false ->
               ops.log "warn"
                 (Printf.sprintf
                    "CONNECT blocked; proxy disabled (client=%s, host=%s)"
                    (client_or_default client) host);
               Error
                 (proxy_disabled_response ops ~host
                    ~port:authority.authority_port ~client
                    ~method_:(Some "CONNECT") ~protocol:A.Https_connect
                    ~audit_endpoint_override:None)
           | Ok true ->
               let policy_request =
                 policy_request_new ~protocol:A.Https_connect ~host
                   ~port:authority.authority_port
                   ~environment_id:accept_ops.environment_id
                   ~client_addr:client ~method_:(Some "CONNECT")
               in
               let reviewed =
                 if accept_ops.has_decider then
                   match accept_ops.requires_review policy_request with
                   | Error err ->
                       Error
                         (internal_error ops
                            "failed to evaluate CONNECT policy" err)
                   | Ok true ->
                       (* Only accept the local TLS handshake; each
                          inner request needs separate approval. *)
                       request.ext_request_review <- true;
                       Ok true
                   | Ok false -> Ok false
                 else Ok false
               in
               (match reviewed with
                | Error response -> Error response
                | Ok true -> Ok ()
                | Ok false ->
                    policy_request.policy_disconnect_attached <- true;
                    let decision =
                      accept_ops.evaluate_host_policy_for_dial policy_request
                        authority
                    in
                    (match enforce_https_decision ops policy_request decision with
                     | Error response -> Error response
                     | Ok () ->
                         ops.log "info"
                           (Printf.sprintf "CONNECT allowed (client=%s, host=%s)"
                              (client_or_default client) host);
                         Ok ()))
               |> (function
                    | Error response -> Error response
                    | Ok () -> (
                        match ops.network_mode () with
                        | Error err ->
                            Error
                              (internal_error ops "failed to read network mode"
                                 err)
                        | Ok mode -> (
                            match ops.mitm_state () with
                            | Error err ->
                                ops.log "error"
                                  (Printf.sprintf
                                     "failed to load MITM state: %s" err);
                                Error
                                  (text_response status_internal_server_error
                                     "error")
                            | Ok mitm_state_present -> (
                                match
                                  ops.host_mitm_requirement host
                                    authority.authority_port
                                with
                                | Error err ->
                                    ops.log "error"
                                      (Printf.sprintf
                                         "failed to inspect MITM requirements \
                                          for %s: %s"
                                         host err);
                                    Error
                                      (text_response
                                         status_internal_server_error "error")
                                | Ok requirement ->
                                    let brokered_http =
                                      match requirement with
                                      | Mitm_credential protocols ->
                                          protocols.proto_http
                                      | Mitm_none | Mitm_always -> false
                                    in
                                    let requires_review =
                                      request.ext_request_review
                                    in
                                    let connect_mitm_mode =
                                      if
                                        requires_review
                                        || (mode = Cfg.Limited
                                           && not brokered_http)
                                      then Connect_enabled
                                      else
                                        match requirement with
                                        | Mitm_none -> Connect_disabled
                                        | Mitm_credential protocols ->
                                            Connect_detect_protocol protocols
                                        | Mitm_always -> Connect_enabled
                                    in
                                    if
                                      connect_mitm_mode = Connect_enabled
                                      && not mitm_state_present
                                    then begin
                                      emit_http_block_decision_audit_event ops
                                        { audit_source = A.Mode_guard;
                                          audit_reason = reason_mitm_required;
                                          audit_protocol = A.Https_connect;
                                          audit_server_address = host;
                                          audit_server_port =
                                            authority.authority_port;
                                          audit_method = Some "CONNECT";
                                          audit_client_addr = client };
                                      let details =
                                        { details_decision = A.Decision_deny;
                                          details_reason = reason_mitm_required;
                                          details_source = A.Mode_guard;
                                          details_protocol = A.Https_connect;
                                          details_host = host;
                                          details_port = authority.authority_port }
                                      in
                                      ops.record_blocked
                                        { record_host = host;
                                          record_reason = reason_mitm_required;
                                          record_client = client;
                                          record_method = Some "CONNECT";
                                          record_mode = Some mode;
                                          record_protocol = "http-connect";
                                          record_decision =
                                            Some
                                              (A.network_policy_decision_as_str
                                                 details.details_decision);
                                          record_source =
                                            Some
                                              (A.network_decision_source_as_str
                                                 details.details_source);
                                          record_port =
                                            Some authority.authority_port };
                                      ops.log "warn"
                                        (Printf.sprintf
                                           "CONNECT blocked; MITM required to \
                                            enforce HTTPS policy (client=%s, \
                                            host=%s, mode=%s, \
                                            host_mitm_requirement=%s)"
                                           (client_or_default client) host
                                           (network_mode_debug mode)
                                           (host_mitm_requirement_debug
                                              requirement));
                                      Error
                                        (blocked_text_with_details
                                           reason_mitm_required details)
                                    end
                                    else begin
                                      request.ext_proxy_target <-
                                        Some authority;
                                      request.ext_connect_mitm_mode <-
                                        Some connect_mitm_mode;
                                      request.ext_network_mode <- Some mode;
                                      if
                                        connect_mitm_mode <> Connect_disabled
                                        && mitm_state_present
                                      then
                                        request.ext_mitm_state_present <- true;
                                      Ok
                                        ( { status = status_ok;
                                            resp_headers = [];
                                            body = "" },
                                          request )
                                    end)))))

(* ---- CONNECT tunnel dispatch ---- *)

(* Tunnel effects at the upstream boundary. *)
type tunnel_ops = {
  tunnel_log : string -> string -> unit;
  forward_connect_tunnel : http_request -> (unit, string) result;
  mitm_connect_tunnel : http_request -> (unit, string) result;
  peek_protocol :
    http_request -> brokered_protocols -> (tunnel_protocol, string) result;
  mitm_stream_http : http_request -> (unit, string) result;
}

(* http_connect_proxy: mode defaults to Full, a missing
   ConnectMitmMode extension warns and returns Ok; the
   DetectProtocol arm peeks and routes TLS to the MITM
   tunnel, HTTP to mitm_stream over the HTTP scheme, opaque
   to forwarding (refused in limited mode); every tunnel
   error is only warned -- the result is always Ok. *)
let http_connect_proxy tunnel_ops request =
  let mode =
    match request.ext_network_mode with Some mode -> mode | None -> Cfg.Full
  in
  match request.ext_connect_mitm_mode with
  | None ->
      tunnel_ops.tunnel_log "warn" "CONNECT missing interception policy";
      Ok ()
  | Some connect_mitm_mode ->
      let result =
        match connect_mitm_mode with
        | Connect_disabled -> tunnel_ops.forward_connect_tunnel request
        | Connect_enabled -> tunnel_ops.mitm_connect_tunnel request
        | Connect_detect_protocol protocols -> (
            match tunnel_ops.peek_protocol request protocols with
            | Ok Tunnel_tls -> tunnel_ops.mitm_connect_tunnel request
            | Ok Tunnel_http -> (
                match tunnel_ops.mitm_stream_http request with
                | Ok () -> Ok ()
                | Error err -> Error (Printf.sprintf "HTTP tunnel error: %s" err))
            | Ok Tunnel_opaque ->
                if mode = Cfg.Limited then
                  Error "opaque tunnels are not allowed in limited mode"
                else tunnel_ops.forward_connect_tunnel request
            | Error err ->
                Error (Printf.sprintf "detect tunnel protocol: %s" err))
      in
      (match result with
       | Ok () -> ()
       | Error err ->
           tunnel_ops.tunnel_log "warn"
             (Printf.sprintf "CONNECT tunnel error: %s" err));
      Ok ()

(* mitm_connect_tunnel: ProxyTarget and MitmState extensions
   are required; mode defaults to Full; the MITM stream runs
   over the HTTPS scheme with the "MITM tunnel error" wrap. *)
let mitm_connect_tunnel ops ~mitm_stream_https request =
  match request.ext_proxy_target with
  | None -> Error "missing MITM authority"
  | Some target ->
      let host = Dm.normalize_host target.authority_host in
      let port = target.authority_port in
      let mode =
        match request.ext_network_mode with
        | Some mode -> mode
        | None -> Cfg.Full
      in
      if not request.ext_mitm_state_present then
        Error
          (Printf.sprintf "cannot enable MITM without state (host=%s, port=%d)"
             host port)
      else begin
        ops.log "info"
          (Printf.sprintf "CONNECT MITM enabled (host=%s, port=%d, mode=%s)"
             host port (network_mode_debug mode));
        match mitm_stream_https request with
        | Ok () -> Ok ()
        | Error err -> Error (Printf.sprintf "MITM tunnel error: %s" err)
      end

(* forward_connect_tunnel.  [proxy_for_connect] returns the
   upstream proxy address + connect call id when the
   allow-upstream-proxy setting (read failure: error log,
   treated as false) permits it; the connector stack is
   TlsConnectorLayer::tunnel over the upstream-proxy
   connector over TargetCheckedTcpConnector, ALPN http-auto,
   TcpRequest protocol HTTPS; dial and forwarding log their
   elapsed milliseconds (injected clock) and wrap failures
   with the establish/forward contexts. *)
type forward_tunnel_ops = {
  forward_log : string -> string -> unit;
  allow_upstream_proxy : unit -> (bool, string) result;
  proxy_for_connect : authority -> string option * string option;
  (* dial receives the selected upstream proxy and the
     connect call id for upstream attribution; dropping the
     call id would lose the attribution header upstream. *)
  dial : authority -> string option -> string option -> (unit, string) result;
  forward_stream : authority -> (unit, string) result;
  elapsed_ms : unit -> int;
}

let forward_connect_tunnel forward_ops request =
  match request.ext_proxy_target with
  | None -> Error "missing forward authority"
  | Some authority ->
      if not request.request_has_state then Error "missing app state"
      else
        let allow_upstream_proxy =
          match forward_ops.allow_upstream_proxy () with
          | Ok allowed -> allowed
          | Error err ->
              forward_ops.forward_log "error"
                (Printf.sprintf "failed to read upstream proxy setting: %s" err);
              false
        in
        let proxy, connect_call_id =
          if allow_upstream_proxy then forward_ops.proxy_for_connect authority
          else (None, None)
        in
        (match proxy with
         | Some proxy_address ->
             forward_ops.forward_log "info"
               (Printf.sprintf
                  "CONNECT route selected (host=%s, port=%d, \
                   route=upstream_proxy, proxy=%s)"
                  authority.authority_host authority.authority_port
                  proxy_address)
         | None ->
             forward_ops.forward_log "info"
               (Printf.sprintf
                  "CONNECT route selected (host=%s, port=%d, route=direct)"
                  authority.authority_host authority.authority_port));
        (match proxy with
         | Some proxy_address -> request.ext_upstream_proxy <- Some proxy_address
         | None -> ());
        let authority_text = authority_display authority in
        forward_ops.forward_log "info"
          (Printf.sprintf "CONNECT upstream dial started (target=%s)"
             authority_text);
        (match forward_ops.dial authority proxy connect_call_id with
         | Error err ->
             forward_ops.forward_log "warn"
               (Printf.sprintf
                  "CONNECT upstream dial failed (target=%s, elapsed_ms=%d)"
                  authority_text (forward_ops.elapsed_ms ()));
             Error
               (Printf.sprintf "establish CONNECT tunnel to %s: %s"
                  authority_text err)
         | Ok () ->
             forward_ops.forward_log "info"
               (Printf.sprintf
                  "CONNECT upstream dial established (target=%s, elapsed_ms=%d)"
                  authority_text (forward_ops.elapsed_ms ()));
             forward_ops.forward_log "info"
               (Printf.sprintf "CONNECT tunnel forwarding started (target=%s)"
                  authority_text);
             (match forward_ops.forward_stream authority with
              | Ok () ->
                  forward_ops.forward_log "info"
                    (Printf.sprintf
                       "CONNECT tunnel forwarding completed (target=%s, \
                        elapsed_ms=%d)"
                       authority_text (forward_ops.elapsed_ms ()));
                  Ok ()
              | Error err ->
                  forward_ops.forward_log "warn"
                    (Printf.sprintf
                       "CONNECT tunnel forwarding failed (target=%s, \
                        elapsed_ms=%d)"
                       authority_text (forward_ops.elapsed_ms ()));
                  Error
                    (Printf.sprintf "forward CONNECT tunnel to %s: %s"
                       authority_text err)))

(* The connector layering forward_connect_tunnel builds, as
   data for the integrator's dial. *)
let forward_connect_connector_layers =
  [ "TlsConnectorLayer::tunnel(alpn=http-auto)";
    "upstream_proxy_connector(connect_call_id)";
    "TargetCheckedTcpConnector(state)" ]

let forward_connect_tcp_protocol = "HTTPS"

(* ---- credential destinations + unix-socket proxy ---- *)

(* forward_request_credential_destinations: the wire
   destination is scheme://authority + path-and-query, with
   server-wide OPTIONS "*" root-scoped to "/" and a missing
   path-and-query also "/"; scheme defaults to "http".  Only
   with plaintext credential injection opted in is the bare
   normalized host appended as a second destination. *)
let forward_request_credential_destinations ops authority request =
  let scheme =
    match request.request_uri_scheme with Some scheme -> scheme | None -> "http"
  in
  let request_path =
    match request.request_path_and_query with
    | Some path when path <> "*" -> path
    | _ -> "/"
  in
  let destinations =
    [ Printf.sprintf "%s://%s%s" scheme (authority_display authority)
        request_path ]
  in
  match ops.plaintext_credential_injection_enabled () with
  | Error err -> Error err
  | Ok false -> Ok destinations
  | Ok true ->
      Ok (destinations @ [ Dm.normalize_host authority.authority_host ])

(* proxy_via_unix_socket: macOS arm rewrites the URI to its
   path-and-query (default "/"), removes x-unix-socket and
   hop-by-hop headers, and serves through the unix-socket
   upstream client; every other platform refuses with
   "unix sockets not supported".  The macOS arm is
   unverified on this Linux host. *)
let proxy_via_unix_socket ops socket_path request =
  if not ops.on_macos then Error "unix sockets not supported"
  else
    let path =
      match request.request_path_and_query with
      | Some path -> path
      | None -> "/"
    in
    if
      path = ""
      || String.exists (fun c -> Char.code c <= 0x20 || Char.code c = 0x7f) path
    then Error (Printf.sprintf "invalid unix socket request path: %s" path)
    else begin
      request.request_uri_scheme <- None;
      request.request_path_and_query <- Some path;
      request.request_headers <-
        remove_hop_by_hop_request_headers
          (headers_remove request.request_headers "x-unix-socket");
      ops.serve_unix_socket socket_path request
    end

(* ---- http_plain_proxy ---- *)

type plain_proxy_ops = {
  plain_state_ops : proxy_state_ops;
  plain_has_decider : bool;
  plain_environment_id : string option;
  plain_requires_review : policy_request -> (bool, string) result;
  evaluate_transaction :
    policy_request -> authority -> http_request -> (network_decision, string) result;
  plain_evaluate_host_policy_for_dial :
    policy_request -> authority -> (network_decision, string) result;
}

(* The repeated deny-block shape of http_plain_proxy: audit
   (ModeGuard arms only -- the host-policy deny arm audits
   inside evaluation, round 7), record, warn, json_blocked. *)
let plain_block ops ~audit ~host ~port ~client ~method_ ~reason ~source
    ~record_mode ~warn_message =
  if audit then
    emit_http_block_decision_audit_event ops
      { audit_source = source;
        audit_reason = reason;
        audit_protocol = A.Http;
        audit_server_address = host;
        audit_server_port = port;
        audit_method = Some method_;
        audit_client_addr = client };
  let details =
    { details_decision = A.Decision_deny;
      details_reason = reason;
      details_source = source;
      details_protocol = A.Http;
      details_host = host;
      details_port = port }
  in
  ops.record_blocked
    { record_host = host;
      record_reason = reason;
      record_client = client;
      record_method = Some method_;
      record_mode;
      record_protocol = "http";
      record_decision = Some (A.network_policy_decision_as_str A.Decision_deny);
      record_source = Some (A.network_decision_source_as_str source);
      record_port = Some port };
  ops.log "warn" warn_message;
  json_blocked ~log:ops.log host reason (Some details)

let http_plain_proxy ?(unix_socket_header_utf8 = true) plain_ops request =
  let ops = plain_ops.plain_state_ops in
  (* Policy and upstream parsers must not select different
     Host field lines. *)
  if has_multiple_host_headers request then
    text_response status_bad_request "multiple Host headers"
  else if not request.request_has_state then begin
    ops.log "error" "missing app state";
    text_response status_internal_server_error "error"
  end
  else
    let client = client_addr request in
    let method_ = request.request_method in
    match ops.method_allowed method_ with
    | Error err -> internal_error ops "failed to evaluate method policy" err
    | Ok method_allowed -> (
        match headers_get request.request_headers "x-unix-socket" with
        | Some socket_path ->
            (* x-unix-socket escape hatch: macOS-only + explicit
               allowlist by default.  Order: header UTF-8,
               enabled, method, platform support, allowlist. *)
            if not unix_socket_header_utf8 then begin
              ops.log "warn" "invalid x-unix-socket header value (non-UTF8)";
              text_response status_bad_request "invalid x-unix-socket header"
            end
            else
              (match ops.enabled () with
               | Error err ->
                   internal_error ops "failed to read enabled state" err
               | Ok false ->
                   ops.log "warn"
                     (Printf.sprintf
                        "unix socket blocked; proxy disabled (client=%s, \
                         path=%s)"
                        (client_or_default client) socket_path);
                   proxy_disabled_response ops ~host:socket_path ~port:0
                     ~client ~method_:(Some method_) ~protocol:A.Http
                     ~audit_endpoint_override:(Some ("unix-socket", 0))
               | Ok true ->
                   if not method_allowed then begin
                     emit_http_block_decision_audit_event ops
                       { audit_source = A.Mode_guard;
                         audit_reason = reason_method_not_allowed;
                         audit_protocol = A.Http;
                         audit_server_address = "unix-socket";
                         audit_server_port = 0;
                         audit_method = Some method_;
                         audit_client_addr = client };
                     ops.log "warn"
                       (Printf.sprintf
                          "unix socket blocked by method policy (client=%s, \
                           method=%s, mode=limited, allowed_methods=GET, \
                           HEAD, OPTIONS)"
                          (client_or_default client) method_);
                     json_blocked ~log:ops.log "unix-socket"
                       reason_method_not_allowed None
                   end
                   else if not ops.unix_socket_permissions_supported then begin
                     emit_http_block_decision_audit_event ops
                       { audit_source = A.Proxy_state;
                         audit_reason = reason_unix_socket_unsupported;
                         audit_protocol = A.Http;
                         audit_server_address = "unix-socket";
                         audit_server_port = 0;
                         audit_method = Some method_;
                         audit_client_addr = client };
                     ops.log "warn"
                       (Printf.sprintf
                          "unix socket proxy unsupported on this platform \
                           (path=%s)"
                          socket_path);
                     text_response status_not_implemented
                       "unix sockets unsupported"
                   end
                   else
                     (match ops.is_unix_socket_allowed socket_path with
                      | Ok true ->
                          emit_http_allow_decision_audit_event ops
                            { audit_source = A.Proxy_state;
                              audit_reason = "allow";
                              audit_protocol = A.Http;
                              audit_server_address = "unix-socket";
                              audit_server_port = 0;
                              audit_method = Some method_;
                              audit_client_addr = client };
                          ops.log "info"
                            (Printf.sprintf
                               "unix socket allowed (client=%s, path=%s)"
                               (client_or_default client) socket_path);
                          (match
                             proxy_via_unix_socket ops socket_path request
                           with
                           | Ok response -> response
                           | Error err ->
                               ops.log "warn"
                                 (Printf.sprintf "unix socket proxy failed: %s"
                                    err);
                               text_response status_bad_gateway
                                 "unix socket proxy failed")
                      | Ok false ->
                          emit_http_block_decision_audit_event ops
                            { audit_source = A.Proxy_state;
                              audit_reason = reason_not_allowed;
                              audit_protocol = A.Http;
                              audit_server_address = "unix-socket";
                              audit_server_port = 0;
                              audit_method = Some method_;
                              audit_client_addr = client };
                          ops.log "warn"
                            (Printf.sprintf
                               "unix socket blocked (client=%s, path=%s)"
                               (client_or_default client) socket_path);
                          json_blocked ~log:ops.log "unix-socket"
                            reason_not_allowed None
                      | Error err ->
                          ops.log "warn"
                            (Printf.sprintf "unix socket check failed: %s" err);
                          text_response status_internal_server_error "error"))
        | None -> (
            match request.request_authority with
            | Error err ->
                ops.log "warn" (Printf.sprintf "missing host: %s" err);
                text_response status_bad_request "missing host"
            | Ok authority ->
                let host = Dm.normalize_host authority.authority_host in
                let port = authority.authority_port in
                (match validate_absolute_form_host_header request authority with
                 | Error reason ->
                     let host_header =
                       match headers_get request.request_headers "host" with
                       | Some value -> value
                       | None -> "<missing>"
                     in
                     ops.log "warn"
                       (Printf.sprintf
                          "request rejected due to mismatched Host header \
                           (client=%s, target=%s:%d, host_header=%s, \
                           reason=%s)"
                          (client_or_default client) host port host_header
                          reason);
                     text_response status_bad_request reason
                 | Ok () -> (
                     match ops.enabled () with
                     | Error err ->
                         internal_error ops "failed to read enabled state" err
                     | Ok false ->
                         ops.log "warn"
                           (Printf.sprintf
                              "request blocked; proxy disabled (client=%s, \
                               host=%s, method=%s)"
                              (client_or_default client) host method_);
                         proxy_disabled_response ops ~host ~port ~client
                           ~method_:(Some method_) ~protocol:A.Http
                           ~audit_endpoint_override:None
                     | Ok true ->
                         let policy_request =
                           policy_request_new ~protocol:A.Http ~host ~port
                             ~environment_id:plain_ops.plain_environment_id
                             ~client_addr:client ~method_:(Some method_)
                         in
                         policy_request.policy_disconnect_attached <- true;
                         let reviewed = ref false in
                         let decision =
                           if plain_ops.plain_has_decider then
                             match
                               plain_ops.plain_requires_review policy_request
                             with
                             | Error err -> Error err
                             | Ok true ->
                                 reviewed := true;
                                 plain_ops.evaluate_transaction policy_request
                                   authority request
                             | Ok false ->
                                 plain_ops.plain_evaluate_host_policy_for_dial
                                   policy_request authority
                           else
                             plain_ops.plain_evaluate_host_policy_for_dial
                               policy_request authority
                         in
                         (match decision with
                          | Error err ->
                              ops.log "error"
                                (Printf.sprintf
                                   "failed to evaluate host for %s: %s" host
                                   err);
                              text_response status_internal_server_error "error"
                          | Ok
                              (Decision_deny
                                 { deny_reason; deny_source; deny_decision }) ->
                              let details =
                                { details_decision = deny_decision;
                                  details_reason = deny_reason;
                                  details_source = deny_source;
                                  details_protocol = A.Http;
                                  details_host = host;
                                  details_port = port }
                              in
                              ops.record_blocked
                                { record_host = host;
                                  record_reason = deny_reason;
                                  record_client = client;
                                  record_method = Some method_;
                                  record_mode = None;
                                  record_protocol = "http";
                                  record_decision =
                                    Some
                                      (A.network_policy_decision_as_str
                                         details.details_decision);
                                  record_source =
                                    Some
                                      (A.network_decision_source_as_str
                                         details.details_source);
                                  record_port = Some port };
                              ops.log "warn"
                                (Printf.sprintf
                                   "request blocked (client=%s, host=%s, \
                                    reason=%s)"
                                   (client_or_default client) host deny_reason);
                              json_blocked ~log:ops.log host deny_reason
                                (Some details)
                          | Ok Decision_allow -> (
                              match ops.host_mitm_requirement host port with
                              | Error err ->
                                  internal_error ops
                                    "failed to inspect MITM requirements" err
                              | Ok Mitm_always ->
                                  plain_block ops ~audit:true ~host ~port
                                    ~client ~method_
                                    ~reason:reason_mitm_required
                                    ~source:A.Mode_guard ~record_mode:None
                                    ~warn_message:
                                      (Printf.sprintf
                                         "request blocked; MITM required to \
                                          enforce host policy (client=%s, \
                                          host=%s, method=%s)"
                                         (client_or_default client) host
                                         method_)
                              | Ok (Mitm_none | Mitm_credential _) ->
                                  if not method_allowed then
                                    plain_block ops ~audit:true ~host ~port
                                      ~client ~method_
                                      ~reason:reason_method_not_allowed
                                      ~source:A.Mode_guard
                                      ~record_mode:(Some Cfg.Limited)
                                      ~warn_message:
                                        (Printf.sprintf
                                           "request blocked by method policy \
                                            (client=%s, host=%s, method=%s, \
                                            mode=limited, \
                                            allowed_methods=GET, HEAD, \
                                            OPTIONS)"
                                           (client_or_default client) host
                                           method_)
                                  else
                                    (match
                                       forward_request_credential_destinations
                                         ops authority request
                                     with
                                     | Error err ->
                                         internal_error ops
                                           "failed to read credential \
                                            injection config"
                                           err
                                     | Ok credential_destinations ->
                                         (* Evaluate the original
                                            Authorization header before
                                            replacing brokered dummy
                                            credentials. *)
                                         let origin =
                                           { origin_scheme =
                                               (match
                                                  request.request_uri_scheme
                                                with
                                                | Some scheme -> scheme
                                                | None -> "http");
                                             origin_port = port }
                                         in
                                         (match
                                            ops.evaluate_mitm_hook_request
                                              host request origin
                                              credential_destinations
                                          with
                                          | Ok Hook_hooked_host_no_match ->
                                              plain_block ops ~audit:true
                                                ~host ~port ~client ~method_
                                                ~reason:reason_mitm_hook_denied
                                                ~source:A.Mode_guard
                                                ~record_mode:None
                                                ~warn_message:
                                                  (Printf.sprintf
                                                     "request blocked by MITM \
                                                      hook policy (client=%s, \
                                                      host=%s, method=%s)"
                                                     (client_or_default client)
                                                     host method_)
                                          | Ok
                                              (Hook_matched
                                              | Hook_no_hooks_for_host) ->
                                              let headers =
                                                ref request.request_headers
                                              in
                                              List.iter
                                                (fun destination ->
                                                  ops
                                                    .inject_request_credentials
                                                    destination headers)
                                                credential_destinations;
                                              request.request_headers <-
                                                !headers;
                                              ops.log "info"
                                                (Printf.sprintf
                                                   "request allowed \
                                                    (client=%s, host=%s, \
                                                    method=%s)"
                                                   (client_or_default client)
                                                   host method_);
                                              (match
                                                 ops.allow_upstream_proxy ()
                                               with
                                               | Error err ->
                                                   internal_error ops
                                                     "failed to read upstream \
                                                      proxy config"
                                                     err
                                               | Ok allow_upstream_proxy ->
                                                   let client_kind =
                                                     if
                                                       allow_upstream_proxy
                                                       && not !reviewed
                                                     then Upstream_from_env_proxy
                                                     else Upstream_direct
                                                   in
                                                   (* Strip hop-by-hop only
                                                      after extracting
                                                      metadata used for
                                                      policy correlation. *)
                                                   request.request_headers <-
                                                     remove_hop_by_hop_request_headers
                                                       request.request_headers;
                                                   (match
                                                      ops.serve_upstream
                                                        client_kind request
                                                    with
                                                    | Ok response -> response
                                                    | Error
                                                        (Serve_resolved_targets_denied
                                                           _) ->
                                                        let details =
                                                          { details_decision =
                                                              A.Decision_deny;
                                                            details_reason =
                                                              reason_policy_denied;
                                                            details_source =
                                                              A.Baseline_policy;
                                                            details_protocol =
                                                              A.Http;
                                                            details_host = host;
                                                            details_port = port }
                                                        in
                                                        json_blocked
                                                          ~log:ops.log host
                                                          reason_policy_denied
                                                          (Some details)
                                                    | Error (Serve_error err) ->
                                                        ops.log "warn"
                                                          (Printf.sprintf
                                                             "upstream request \
                                                              failed: %s"
                                                             err);
                                                        text_response
                                                          status_bad_gateway
                                                          "upstream failure"))
                                          | Error err ->
                                              internal_error ops
                                                "failed to evaluate MITM hook \
                                                 policy"
                                                err))))))))

(* ---- socks5.rs Socks5TcpConnection arms ---- *)

(* Direct carries a live stream (local/peer addresses and
   extensions injected); Tunnel a rewound stream; Mitm and
   DetectProtocol carry target metadata instead of a socket
   because MITM requests do not dial upstream before the
   inner HTTPS request is inspected. *)
type socks5_tcp_connection =
  | Socks_direct of {
      direct_local_addr : (string, string) result;
      direct_peer_addr : (string, string) result;
      direct_extensions : string list ref;
    }
  | Socks_tunnel of { tunnel_extensions : string list ref }
  | Socks_mitm of {
      mitm_target : authority;
      mitm_mode : network_mode;
      mitm_extensions : string list ref;
    }
  | Socks_detect_protocol of {
      detect_protocols : brokered_protocols;
      detect_target : authority;
      detect_mode : network_mode;
      detect_extensions : string list ref;
    }

type poll_result = Poll_ready of (int, string) result | Poll_pending

(* AsyncRead::poll_read: Direct/Tunnel delegate to the stream
   (injected outcome); Mitm/DetectProtocol are immediately
   Ready(Ok(())) -- zero bytes read. *)
let socks5_poll_read ~stream_poll connection =
  match connection with
  | Socks_direct _ | Socks_tunnel _ -> stream_poll ()
  | Socks_mitm _ | Socks_detect_protocol _ -> Poll_ready (Ok 0)

(* AsyncWrite::poll_write: Mitm/DetectProtocol swallow the
   whole buffer, Ready(Ok(buf.len())). *)
let socks5_poll_write ~stream_poll ~buf_len connection =
  match connection with
  | Socks_direct _ | Socks_tunnel _ -> stream_poll ()
  | Socks_mitm _ | Socks_detect_protocol _ -> Poll_ready (Ok buf_len)

let socks5_poll_flush ~stream_poll connection =
  match connection with
  | Socks_direct _ | Socks_tunnel _ -> stream_poll ()
  | Socks_mitm _ | Socks_detect_protocol _ -> Poll_ready (Ok 0)

let socks5_poll_shutdown ~stream_poll connection =
  match connection with
  | Socks_direct _ | Socks_tunnel _ -> stream_poll ()
  | Socks_mitm _ | Socks_detect_protocol _ -> Poll_ready (Ok 0)

(* Socket::local_addr / peer_addr: only Direct has a real
   address; the other arms report 0.0.0.0:0. *)
let socks5_local_addr = function
  | Socks_direct { direct_local_addr; _ } -> direct_local_addr
  | Socks_tunnel _ | Socks_mitm _ | Socks_detect_protocol _ -> Ok "0.0.0.0:0"

let socks5_peer_addr = function
  | Socks_direct { direct_peer_addr; _ } -> direct_peer_addr
  | Socks_tunnel _ | Socks_mitm _ | Socks_detect_protocol _ -> Ok "0.0.0.0:0"

(* ExtensionsRef / ExtensionsMut: Direct/Tunnel delegate to
   the stream's extensions; Mitm/DetectProtocol expose the
   carried map.  Both return the same cell here. *)
let socks5_extensions = function
  | Socks_direct { direct_extensions; _ } -> direct_extensions
  | Socks_tunnel { tunnel_extensions } -> tunnel_extensions
  | Socks_mitm { mitm_extensions; _ } -> mitm_extensions
  | Socks_detect_protocol { detect_extensions; _ } -> detect_extensions

let socks5_extensions_mut = socks5_extensions

(* ---- deepened registry ---- *)

let deepened =
  List.map
    (fun fn -> ("network-proxy/src/http_proxy.rs", fn))
    [ "ConnectMitmMode"; "run_http_proxy";
      "run_http_proxy_with_std_listener"; "run_http_proxy_with_listener";
      "http_proxy_service"; "http_connect_accept"; "enforce_https_decision";
      "http_connect_proxy"; "mitm_connect_tunnel"; "forward_connect_tunnel";
      "http_plain_proxy"; "forward_request_credential_destinations";
      "proxy_via_unix_socket"; "client_addr";
      "validate_absolute_form_host_header";
      "remove_hop_by_hop_request_headers"; "json_blocked";
      "blocked_text_with_details"; "proxy_disabled_response";
      "internal_error"; "text_response";
      "emit_http_block_decision_audit_event";
      "emit_http_allow_decision_audit_event"; "BlockedResponse" ]
  @ List.map
      (fun fn -> ("network-proxy/src/responses.rs", fn))
      [ "PolicyDecisionDetails"; "text_response"; "json_response";
        "blocked_header_value"; "blocked_message"; "blocked_text_response";
        "blocked_message_with_policy"; "blocked_text_response_with_policy" ]
  @ List.map
      (fun fn -> ("network-proxy/src/socks5.rs", fn))
      [ "SocksMitmMode"; "Socks5TcpConnection"; "poll_read"; "poll_write";
        "poll_flush"; "poll_shutdown"; "local_addr"; "peer_addr";
        "extensions"; "extensions_mut";
        "emit_socks_block_decision_audit_event"; "policy_denied_error" ]

let deepened_count = List.length deepened
