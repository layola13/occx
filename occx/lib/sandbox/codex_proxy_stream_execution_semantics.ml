(* Completeness deepening round 4a: network-proxy live
   stream execution (2026-12-24).

   Rounds 1-3 deepened 150 of the 245 registered
   live/platform plan bodies, leaving 95 plan-only: the 23
   network-proxy live listener/TLS/stream bodies deepened
   here plus 72 windows-sandbox-rs bodies in
   codex_windows_live_execution_semantics.  This module
   transcribes the 23 against upstream openai/codex
   52baeae: http_proxy run/service/connect/mitm/forward/
   plain/unix, socks5 run/service/handle/connect/poll/
   proxy/udp-inspect, mitm tls-acceptor delegation and
   inspect-stream poll_next.

   Live effects (listener bind/accept, TLS, dial, stream
   forwarding, policy state reads, audit/record sinks)
   enter as injected inputs exactly at the upstream call
   boundary, so guard order, branch selection, status
   codes, reason strings, log wording and error contexts
   are the upstream ones; the effect itself is NOT claimed
   executed or verified on this host (platform_verified =
   false).  [deepened] lists every body deepened here by
   (upstream, fn); the selftest checks uniqueness, subset
   of the 245 plans, and disjointness from rounds 1-3. *)

let platform_verified = false

type 'a outcome = ('a, string) result

let ( let* ) = Result.bind

(* reasons.rs constants, verbatim. *)
let reason_method_not_allowed = "method_not_allowed"
let reason_mitm_hook_denied = "mitm_hook_denied"
let reason_mitm_required = "mitm_required"
let reason_not_allowed = "not_allowed"
let reason_proxy_disabled = "proxy_disabled"
let reason_unix_socket_unsupported = "unix_socket_unsupported"
let reason_policy_denied = "policy_denied"

type network_mode = Full | Limited

let network_mode_debug = function Full -> "Full" | Limited -> "Limited"

type protocol = Http | Socks5_tcp | Socks5_udp

let protocol_str = function
  | Http -> "http"
  | Socks5_tcp -> "socks5"
  | Socks5_udp -> "socks5-udp"

type decision_source =
  | Mode_guard
  | Proxy_state
  | Baseline_policy
  | Other_source of string

let decision_source_str = function
  | Mode_guard -> "mode_guard"
  | Proxy_state -> "proxy_state"
  | Baseline_policy -> "baseline_policy"
  | Other_source s -> s

(* BlockedRequest / audit-event payloads, field order as
   upstream constructs them. *)
type blocked_request = {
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

type audit_event = {
  audit_source : decision_source;
  audit_reason : string;
  audit_protocol : protocol;
  audit_host : string;
  audit_port : int;
  audit_method : string option;
  audit_client : string option;
}

type policy_decision =
  | Allow
  | Deny of { reason : string; source : decision_source; decision : string }

(* HTTP response as the proxy bodies construct/return it:
   text/json-blocked carry status + body, upstream and
   disabled responses pass through opaque. *)
type response =
  | Text_response of int * string
  | Json_blocked of string * string (* host, reason *)
  | Opaque_response of string

let text_response status body = Text_response (status, body)

let opt_or_empty = function Some s -> s | None -> ""

(* ---------- http_proxy.rs: run / service ---------- *)

(* run_http_proxy: bind, wrap error (OpaqueError then
   anyhow) with "bind HTTP proxy: {addr}" context, then
   run_http_proxy_with_listener. *)
let run_http_proxy ~bind ~with_listener addr =
  match bind addr with
  | Error err -> Error (Printf.sprintf "bind HTTP proxy: %s: %s" addr err)
  | Ok listener -> with_listener listener

let run_http_proxy_with_std_listener ~try_from ~with_listener listener =
  match try_from listener with
  | Error err ->
      Error ("convert std listener to HTTP proxy listener: " ^ err)
  | Ok listener -> with_listener listener

(* run_http_proxy_with_listener: log local addr only when
   readable, serve_graceful under CancelOnShutdown, always
   Ok after serve returns. *)
let run_http_proxy_with_listener ~local_addr ~log ~serve_graceful listener =
  (match local_addr listener with
   | Ok addr -> log (Printf.sprintf "HTTP proxy listening on %s" addr)
   | Error _ -> ());
  serve_graceful listener;
  Ok ()

(* http_proxy_service composition: rustls provider first,
   HTTP/1-only server (no version sniffing), CONNECT
   upgrade layer over the plain service, hop-by-hop
   response headers removed, connection attribution
   outermost. *)
type http_service_shape = {
  http1_only : bool;
  connect_upgrade : bool;
  remove_hop_by_hop_response : bool;
  cancel_on_shutdown_connect : bool;
  attribution_state : string;
  attribution_environment : string option;
}

let http_proxy_service ~ensure_rustls_crypto_provider ~state ~environment_id =
  ensure_rustls_crypto_provider ();
  { http1_only = true; connect_upgrade = true;
    remove_hop_by_hop_response = true;
    cancel_on_shutdown_connect = true; attribution_state = state;
    attribution_environment = environment_id }

(* ---------- http_proxy.rs: CONNECT ---------- *)

type tunnel_protocol = Tls | Http_tunnel | Opaque_tunnel

type connect_mitm_mode =
  | Connect_disabled
  | Connect_enabled
  | Connect_detect of string (* brokered protocols token *)

(* http_connect_proxy: mode defaults Full; missing
   interception policy warns and returns Ok; dispatch by
   mode; DetectProtocol peeks, TLS->MITM, HTTP->mitm_stream
   HTTP scheme, Opaque->forward unless Limited; any error
   only warns, result always Ok (Infallible). *)
let http_connect_proxy ~mode ~connect_mitm_mode ~warn ~forward ~mitm
    ~peek_protocol ~mitm_http =
  let mode = match mode with Some m -> m | None -> Full in
  match connect_mitm_mode with
  | None ->
      warn "CONNECT missing interception policy";
      Ok ()
  | Some mode' ->
      let result =
        match mode' with
        | Connect_disabled -> forward ()
        | Connect_enabled -> mitm ()
        | Connect_detect protocols -> (
            match peek_protocol protocols with
            | Ok Tls -> mitm ()
            | Ok Http_tunnel -> (
                match mitm_http () with
                | Ok () -> Ok ()
                | Error err -> Error ("HTTP tunnel error: " ^ err))
            | Ok Opaque_tunnel ->
                if mode = Limited then
                  Error "opaque tunnels are not allowed in limited mode"
                else forward ()
            | Error err -> Error ("detect tunnel protocol: " ^ err))
      in
      (match result with
       | Error err -> warn ("CONNECT tunnel error: " ^ err)
       | Ok () -> ());
      Ok ()

(* mitm_connect_tunnel: authority required, host
   normalized, mode defaults Full, MITM state required,
   then mitm_stream HTTPS with "MITM tunnel error" wrap. *)
let mitm_connect_tunnel ~target ~normalize_host ~mode ~has_mitm_state ~log
    ~mitm_stream =
  match target with
  | None -> Error "missing MITM authority"
  | Some (raw_host, port) ->
      let host = normalize_host raw_host in
      let mode = match mode with Some m -> m | None -> Full in
      if not has_mitm_state then
        Error
          (Printf.sprintf "cannot enable MITM without state (host=%s, port=%d)"
             host port)
      else begin
        log
          (Printf.sprintf "CONNECT MITM enabled (host=%s, port=%d, mode=%s)"
             host port (network_mode_debug mode));
        match mitm_stream () with
        | Ok () -> Ok ()
        | Error err -> Error ("MITM tunnel error: " ^ err)
      end

(* forward_connect_tunnel: authority + app state required;
   upstream-proxy setting read failure logs error and
   falls back to direct; route logged; proxy extension
   inserted when selected; dial (HTTPS protocol, ALPN
   auto) then stream-forward, each with context wording. *)
let forward_connect_tunnel ~authority ~has_app_state ~allow_upstream_proxy
    ~proxy_for_connect ~log ~error_log ~warn ~connect ~forward =
  match authority with
  | None -> Error "missing forward authority"
  | Some (host, port) ->
      if not has_app_state then Error "missing app state"
      else
        let allow =
          match allow_upstream_proxy () with
          | Ok allowed -> allowed
          | Error err ->
              error_log ("failed to read upstream proxy setting: " ^ err);
              false
        in
        let proxy, _connect_call_id =
          if allow then proxy_for_connect () else (None, None)
        in
        (match proxy with
         | Some address ->
             log
               (Printf.sprintf
                  "CONNECT route selected (host=%s, port=%d, \
                   route=upstream_proxy, proxy=%s)"
                  host port address)
         | None ->
             log
               (Printf.sprintf
                  "CONNECT route selected (host=%s, port=%d, route=direct)"
                  host port));
        let authority_str = Printf.sprintf "%s:%d" host port in
        log
          (Printf.sprintf "CONNECT upstream dial started (target=%s)"
             authority_str);
        match connect proxy with
        | Error err ->
            warn
              (Printf.sprintf "CONNECT upstream dial failed (target=%s)"
                 authority_str);
            Error
              (Printf.sprintf "establish CONNECT tunnel to %s: %s"
                 authority_str err)
        | Ok target ->
            log
              (Printf.sprintf
                 "CONNECT upstream dial established (target=%s)"
                 authority_str);
            log
              (Printf.sprintf "CONNECT tunnel forwarding started (target=%s)"
                 authority_str);
            (match forward target with
             | Ok () ->
                 log
                   (Printf.sprintf
                      "CONNECT tunnel forwarding completed (target=%s)"
                      authority_str);
                 Ok ()
             | Error err ->
                 warn
                   (Printf.sprintf
                      "CONNECT tunnel forwarding failed (target=%s)"
                      authority_str);
                 Error
                   (Printf.sprintf "forward CONNECT tunnel to %s: %s"
                      authority_str err))

(* ---------- http_proxy.rs: plain + unix ---------- *)

type host_mitm_requirement =
  | Req_none
  | Req_credential of { http : bool; protocols : string }
  | Req_always

type hook_evaluation = Hooked_host_no_match | Hook_matched | Hook_no_hooks

(* Shared deny tail of http_plain_proxy: audit event,
   record_blocked (result ignored upstream), warn, and
   json_blocked with details. *)
let plain_deny ~audit ~record_blocked ~record ~warn ~host ~port ~method_ ~client
    ~reason ~source ~decision ~mode ~warn_msg =
  audit
    { audit_source = source; audit_reason = reason; audit_protocol = Http;
      audit_host = host; audit_port = port; audit_method = Some method_;
      audit_client = client };
  if record then begin
    record_blocked
      { blocked_host = host; blocked_reason = reason; blocked_client = client;
      blocked_method = Some method_; blocked_mode = mode;
      blocked_protocol = "http"; blocked_decision = Some decision;
      blocked_source = Some (decision_source_str source);
      blocked_port = Some port }
  end;
  warn warn_msg;
  Json_blocked (host, reason)

(* http_plain_proxy, upstream guard order exactly:
   multiple Host -> app state -> method policy ->
   x-unix-socket escape hatch -> request context / Host
   match -> enabled -> host policy (review transaction)
   -> MITM-required -> method -> credential destinations
   -> MITM hook -> inject -> upstream client selection
   (env proxy only when allowed and not reviewed) ->
   strip hop-by-hop -> serve.  Every arm returns a
   response (Infallible). *)
let http_plain_proxy ~host_header_count ~has_app_state ~method_ ~client
    ~method_allowed ~internal_error ~unix_socket_header ~enabled
    ~proxy_disabled_response ~unix_supported ~is_unix_socket_allowed
    ~proxy_via_unix ~request_ctx ~validate_host_header ~evaluate_policy
    ~host_mitm_requirement ~credential_destinations ~evaluate_hook ~inject
    ~allow_upstream_proxy ~strip_hop_by_hop ~serve ~audit ~record_blocked
    ~log ~warn ~error_log =
  if host_header_count > 1 then text_response 400 "multiple Host headers"
  else if not has_app_state then begin
    error_log "missing app state";
    text_response 500 "error"
  end
  else
    match method_allowed () with
    | Error err -> internal_error "failed to evaluate method policy" err
    | Ok method_allowed -> (
        match unix_socket_header with
        | Some header -> (
            match header with
            | Error () ->
                warn "invalid x-unix-socket header value (non-UTF8)";
                text_response 400 "invalid x-unix-socket header"
            | Ok socket_path -> (
                match enabled () with
                | Error err ->
                    internal_error "failed to read enabled state" err
                | Ok false ->
                    warn
                      (Printf.sprintf
                         "unix socket blocked; proxy disabled (client=%s, \
                          path=%s)"
                         (opt_or_empty client) socket_path);
                    proxy_disabled_response socket_path 0 (Some method_)
                      (Some ("unix-socket", 0))
                | Ok true ->
                    if not method_allowed then
                      plain_deny ~audit ~record_blocked ~record:false ~warn
                        ~host:"unix-socket" ~port:0 ~method_ ~client
                        ~reason:reason_method_not_allowed ~source:Mode_guard
                        ~decision:"deny" ~mode:None
                        ~warn_msg:
                          (Printf.sprintf
                             "unix socket blocked by method policy \
                              (client=%s, method=%s, mode=limited, \
                              allowed_methods=GET, HEAD, OPTIONS)"
                             (opt_or_empty client) method_)
                    else if not (unix_supported ()) then begin
                      audit
                        { audit_source = Proxy_state;
                          audit_reason = reason_unix_socket_unsupported;
                          audit_protocol = Http; audit_host = "unix-socket";
                          audit_port = 0; audit_method = Some method_;
                          audit_client = client };
                      warn
                        (Printf.sprintf
                           "unix socket proxy unsupported on this platform \
                            (path=%s)"
                           socket_path);
                      text_response 501 "unix sockets unsupported"
                    end
                    else
                      match is_unix_socket_allowed socket_path with
                      | Ok true ->
                          audit
                            { audit_source = Proxy_state; audit_reason = "allow";
                              audit_protocol = Http;
                              audit_host = "unix-socket"; audit_port = 0;
                              audit_method = Some method_;
                              audit_client = client };
                          log
                            (Printf.sprintf
                               "unix socket allowed (client=%s, path=%s)"
                               (opt_or_empty client) socket_path);
                          (match proxy_via_unix socket_path with
                           | Ok resp -> resp
                           | Error err ->
                               warn ("unix socket proxy failed: " ^ err);
                               text_response 502 "unix socket proxy failed")
                      | Ok false ->
                          plain_deny ~audit ~record_blocked ~record:false ~warn
                            ~host:"unix-socket" ~port:0 ~method_ ~client
                            ~reason:reason_not_allowed ~source:Proxy_state
                            ~decision:"deny" ~mode:None
                            ~warn_msg:
                              (Printf.sprintf
                                 "unix socket blocked (client=%s, path=%s)"
                                 (opt_or_empty client) socket_path)
                      | Error err ->
                          warn ("unix socket check failed: " ^ err);
                          text_response 500 "error"))
        | None -> (
            match request_ctx () with
            | Error err ->
                warn ("missing host: " ^ err);
                text_response 400 "missing host"
            | Ok (host, port) -> (
                match validate_host_header host port with
                | Error reason ->
                    warn
                      (Printf.sprintf
                         "request rejected due to mismatched Host header \
                          (client=%s, target=%s:%d, reason=%s)"
                         (opt_or_empty client) host port reason);
                    text_response 400 reason
                | Ok () -> (
                    match enabled () with
                    | Error err ->
                        internal_error "failed to read enabled state" err
                    | Ok false ->
                        warn
                          (Printf.sprintf
                             "request blocked; proxy disabled (client=%s, \
                              host=%s, method=%s)"
                             (opt_or_empty client) host method_);
                        proxy_disabled_response host port (Some method_) None
                    | Ok true -> (
                        match evaluate_policy host port with
                        | Error err ->
                            error_log
                              (Printf.sprintf "failed to evaluate host for %s: %s"
                                 host err);
                            text_response 500 "error"
                        | Ok (Deny { reason; source; decision }, _reviewed) ->
                            (* No audit event on this arm upstream;
                               record + warn + json_blocked only. *)
                            record_blocked
                              { blocked_host = host; blocked_reason = reason;
                                blocked_client = client;
                                blocked_method = Some method_;
                                blocked_mode = None; blocked_protocol = "http";
                                blocked_decision = Some decision;
                                blocked_source =
                                  Some (decision_source_str source);
                                blocked_port = Some port };
                            warn
                              (Printf.sprintf
                                 "request blocked (client=%s, host=%s, \
                                  reason=%s)"
                                 (opt_or_empty client) host reason);
                            Json_blocked (host, reason)
                        | Ok (Allow, reviewed) -> (
                            match host_mitm_requirement host port with
                            | Error err ->
                                internal_error
                                  "failed to inspect MITM requirements" err
                            | Ok Req_always ->
                                plain_deny ~audit ~record_blocked ~record:true ~warn ~host
                                  ~port ~method_ ~client
                                  ~reason:reason_mitm_required
                                  ~source:Mode_guard ~decision:"deny"
                                  ~mode:None
                                  ~warn_msg:
                                    (Printf.sprintf
                                       "request blocked; MITM required to \
                                        enforce host policy (client=%s, \
                                        host=%s, method=%s)"
                                       (opt_or_empty client) host method_)
                            | Ok (Req_none | Req_credential _) ->
                                if not method_allowed then
                                  plain_deny ~audit ~record_blocked ~record:true ~warn
                                    ~host ~port ~method_ ~client
                                    ~reason:reason_method_not_allowed
                                    ~source:Mode_guard ~decision:"deny"
                                    ~mode:(Some Limited)
                                    ~warn_msg:
                                      (Printf.sprintf
                                         "request blocked by method policy \
                                          (client=%s, host=%s, method=%s, \
                                          mode=limited, \
                                          allowed_methods=GET, HEAD, OPTIONS)"
                                         (opt_or_empty client) host method_)
                                else
                                  match credential_destinations host port with
                                  | Error err ->
                                      internal_error
                                        "failed to read credential injection \
                                         config"
                                        err
                                  | Ok destinations -> (
                                      match
                                        evaluate_hook host destinations
                                      with
                                      | Error err ->
                                          internal_error
                                            "failed to evaluate MITM hook \
                                             policy"
                                            err
                                      | Ok Hooked_host_no_match ->
                                          plain_deny ~audit ~record_blocked ~record:true
                                            ~warn ~host ~port ~method_ ~client
                                            ~reason:reason_mitm_hook_denied
                                            ~source:Mode_guard
                                            ~decision:"deny" ~mode:None
                                            ~warn_msg:
                                              (Printf.sprintf
                                                 "request blocked by MITM \
                                                  hook policy (client=%s, \
                                                  host=%s, method=%s)"
                                                 (opt_or_empty client) host
                                                 method_)
                                      | Ok (Hook_matched | Hook_no_hooks) ->
                                          List.iter inject destinations;
                                          log
                                            (Printf.sprintf
                                               "request allowed (client=%s, \
                                                host=%s, method=%s)"
                                               (opt_or_empty client) host
                                               method_);
                                          (match allow_upstream_proxy () with
                                           | Error err ->
                                               internal_error
                                                 "failed to read upstream \
                                                  proxy config"
                                                 err
                                           | Ok allow ->
                                               let via_env_proxy =
                                                 allow && not reviewed
                                               in
                                               strip_hop_by_hop ();
                                               (match serve via_env_proxy with
                                                | Ok resp -> resp
                                                | Error `Resolved_denied ->
                                                    Json_blocked
                                                      (host,
                                                       reason_policy_denied)
                                                | Error (`Other err) ->
                                                    warn
                                                      ("upstream request \
                                                        failed: "
                                                      ^ err);
                                                    text_response 502
                                                      "upstream failure")))))))))

(* proxy_via_unix_socket: macOS arm rewrites URI to
   path-and-query (default "/"), drops x-unix-socket and
   hop-by-hop headers, serves via unix client; other
   platforms always error. *)
let proxy_via_unix_socket ~is_macos ~path_and_query ~parse_path ~serve =
  if not is_macos then Error "unix sockets not supported"
  else
    let path = match path_and_query with Some p -> p | None -> "/" in
    match parse_path path with
    | Error _ ->
        Error (Printf.sprintf "invalid unix socket request path: %s" path)
    | Ok uri -> serve uri

(* ---------- socks5.rs: run / service ---------- *)

let run_socks5 ~bind ~with_listener addr =
  match bind addr with
  | Error err -> Error (Printf.sprintf "bind SOCKS5 proxy: %s: %s" addr err)
  | Ok listener -> with_listener listener

let run_socks5_with_std_listener ~try_from ~with_listener listener =
  match try_from listener with
  | Error err ->
      Error ("convert std listener to SOCKS5 proxy listener: " ^ err)
  | Ok listener -> with_listener listener

(* run_socks5_with_listener: log addr, limited-mode notice
   (mode read failure only warns), serve_graceful, Ok. *)
let run_socks5_with_listener ~local_addr ~network_mode ~log ~warn
    ~serve_graceful listener =
  (match local_addr listener with
   | Ok addr -> log (Printf.sprintf "SOCKS5 proxy listening on %s" addr)
   | Error _ -> ());
  (match network_mode () with
   | Ok Limited ->
       log
         "SOCKS5 UDP and non-HTTPS SOCKS5 TCP are blocked in limited mode; \
          HTTPS SOCKS5 TCP requires MITM inspection"
   | Ok Full -> ()
   | Error err -> warn ("failed to read network mode: " ^ err));
  serve_graceful listener;
  Ok ()

(* socks5_proxy_service composition: policy TCP connector
   + socks proxy service in DefaultConnector, Socks5
   acceptor, UDP associator only when enabled, connection
   attribution outermost either way. *)
type socks_service_shape = {
  policy_tcp_connector : bool;
  udp_associator : bool;
  attribution_state : string;
  attribution_environment : string option;
}

let socks5_proxy_service ~state ~environment_id ~enable_socks5_udp =
  { policy_tcp_connector = true; udp_associator = enable_socks5_udp;
    attribution_state = state; attribution_environment = environment_id }

(* ---------- socks5.rs: TCP handle / connect / poll ---------- *)

type socks_connection =
  | Socks_direct of string
  | Socks_tunnel of string
  | Socks_mitm of { target : string * int; mode : network_mode }
  | Socks_detect of
      { protocols : string; target : string * int; mode : network_mode }

type socks_mitm_mode =
  | Socks_mitm_disabled
  | Socks_mitm_enabled
  | Socks_mitm_detect of string

(* Shared SOCKS deny tail: audit, record_blocked,
   policy_denied_error carrying reason+details. *)
let socks_deny ~audit ~record_blocked ~protocol ~host ~port ~client ~reason
    ~source ~decision ~mode =
  audit
    { audit_source = source; audit_reason = reason; audit_protocol = protocol;
      audit_host = host; audit_port = port; audit_method = None;
      audit_client = client };
  record_blocked
    { blocked_host = host; blocked_reason = reason; blocked_client = client;
      blocked_method = None; blocked_mode = mode;
      blocked_protocol = protocol_str protocol;
      blocked_decision = Some decision;
      blocked_source = Some (decision_source_str source);
      blocked_port = Some port };
  Error reason

(* handle_socks5_tcp, upstream order: state -> non-empty
   host -> enabled -> mode -> MITM requirement -> limited
   non-HTTPS/non-brokered-http block -> host policy ->
   MITM state -> mode selection (limited forces Enabled
   unless brokered http) -> unsupported-hook / missing
   MITM state block -> MITM/detect connection when state
   present -> opaque dial. *)
let handle_socks5_tcp ~has_app_state ~host ~port ~client ~enabled
    ~network_mode ~host_mitm_requirement ~evaluate_policy ~mitm_state
    ~connect_opaque ~audit ~record_blocked ~log ~warn ~error_log =
  if not has_app_state then Error "missing state"
  else if host = "" then Error "invalid host"
  else
    match enabled () with
    | Error err ->
        error_log ("failed to read enabled state: " ^ err);
        Error "proxy error"
    | Ok false ->
        warn
          (Printf.sprintf "SOCKS blocked; proxy disabled (client=%s, host=%s)"
             (opt_or_empty client) host);
        socks_deny ~audit ~record_blocked ~protocol:Socks5_tcp ~host ~port
          ~client ~reason:reason_proxy_disabled ~source:Proxy_state
          ~decision:"deny" ~mode:None
    | Ok true -> (
        match network_mode () with
        | Error err ->
            error_log ("failed to evaluate method policy: " ^ err);
            Error "proxy error"
        | Ok mode -> (
            match host_mitm_requirement host port with
            | Error err ->
                error_log
                  (Printf.sprintf "failed to inspect MITM requirements for %s: %s"
                     host err);
                Error "proxy error"
            | Ok requirement ->
                let brokered_http =
                  match requirement with
                  | Req_credential { http; _ } -> http
                  | Req_none | Req_always -> false
                in
                let is_https = port = 443 in
                if mode = Limited && not is_https && not brokered_http then begin
                  warn
                    (Printf.sprintf
                       "SOCKS blocked; limited mode only supports HTTPS MITM \
                        (client=%s, host=%s, port=%d)"
                       (opt_or_empty client) host port);
                  socks_deny ~audit ~record_blocked ~protocol:Socks5_tcp ~host
                    ~port ~client ~reason:reason_method_not_allowed
                    ~source:Mode_guard ~decision:"deny" ~mode:(Some Limited)
                end
                else
                  match evaluate_policy host port with
                  | Error err ->
                      error_log ("failed to evaluate host: " ^ err);
                      Error "proxy error"
                  | Ok (Deny { reason; source; decision }) ->
                      warn
                        (Printf.sprintf
                           "SOCKS blocked (client=%s, host=%s, reason=%s)"
                           (opt_or_empty client) host reason);
                      socks_deny ~audit ~record_blocked ~protocol:Socks5_tcp
                        ~host ~port ~client ~reason ~source ~decision
                        ~mode:None
                  | Ok Allow -> (
                      log
                        (Printf.sprintf
                           "SOCKS allowed (client=%s, host=%s, port=%d)"
                           (opt_or_empty client) host port);
                      match mitm_state () with
                      | Error err ->
                          error_log ("failed to load MITM state: " ^ err);
                          Error "proxy error"
                      | Ok has_mitm_state ->
                          let socks_mitm_mode =
                            if mode = Limited && not brokered_http then
                              Socks_mitm_enabled
                            else
                              match requirement with
                              | Req_none -> Socks_mitm_disabled
                              | Req_credential { protocols; _ } ->
                                  Socks_mitm_detect protocols
                              | Req_always -> Socks_mitm_enabled
                          in
                          let unsupported_hook =
                            requirement = Req_always && not is_https
                          in
                          if
                            unsupported_hook
                            || (socks_mitm_mode <> Socks_mitm_disabled
                               && not has_mitm_state)
                          then begin
                            warn
                              (Printf.sprintf
                                 "SOCKS blocked; MITM required to enforce \
                                  HTTPS policy (client=%s, host=%s, mode=%s, \
                                  https_target=%b)"
                                 (opt_or_empty client) host
                                 (network_mode_debug mode) is_https);
                            socks_deny ~audit ~record_blocked
                              ~protocol:Socks5_tcp ~host ~port ~client
                              ~reason:reason_mitm_required ~source:Mode_guard
                              ~decision:"deny" ~mode:(Some mode)
                          end
                          else
                            let conn =
                              if not has_mitm_state then None
                              else
                                match socks_mitm_mode with
                                | Socks_mitm_disabled -> None
                                | Socks_mitm_enabled ->
                                    Some
                                      (Socks_mitm
                                         { target = (host, port); mode })
                                | Socks_mitm_detect protocols ->
                                    Some
                                      (Socks_detect
                                         { protocols; target = (host, port);
                                           mode })
                            in
                            (match conn with
                             | Some conn ->
                                 log
                                   (Printf.sprintf
                                      "SOCKS MITM selected (client=%s, \
                                       host=%s, port=%d, mode=%s)"
                                      (opt_or_empty client) host port
                                      (network_mode_debug mode));
                                 Ok conn
                             | None ->
                                 log
                                   (Printf.sprintf
                                      "SOCKS upstream dial started (host=%s, \
                                       port=%d)"
                                      host port);
                                 let result = connect_opaque () in
                                 (match result with
                                  | Ok _ ->
                                      log
                                        (Printf.sprintf
                                           "SOCKS upstream dial established \
                                            (host=%s, port=%d)"
                                           host port)
                                  | Error _ ->
                                      warn
                                        (Printf.sprintf
                                           "SOCKS upstream dial failed \
                                            (host=%s, port=%d)"
                                           host port));
                                 result))))

(* connect_opaque_tcp: upstream TCP proxy tunnel when
   configured, else target-checked direct connector. *)
let connect_opaque_tcp ~tcp_upstream_proxy ~connect_tunnel ~serve_direct =
  match tcp_upstream_proxy with
  | Some proxy -> (
      match connect_tunnel proxy with
      | Ok tunnel -> Ok (Socks_tunnel tunnel)
      | Error _ as err -> err)
  | None -> (
      match serve_direct () with
      | Ok conn -> Ok (Socks_direct conn)
      | Error _ as err -> err)

(* Socks5TcpConnection AsyncRead/Write polls: Direct and
   Tunnel delegate; Mitm/Detect are inert sinks (read EOF,
   write accepts all bytes, flush/shutdown ready Ok) --
   the real stream is consumed by proxy_socks5_tcp. *)
let poll_read ~delegate conn =
  match conn with
  | Socks_direct s | Socks_tunnel s -> delegate s
  | Socks_mitm _ | Socks_detect _ -> `Ready (Ok 0)

let poll_write ~delegate ~buf_len conn =
  match conn with
  | Socks_direct s | Socks_tunnel s -> delegate s
  | Socks_mitm _ | Socks_detect _ -> `Ready (Ok buf_len)

let poll_flush ~delegate conn =
  match conn with
  | Socks_direct s | Socks_tunnel s -> delegate s
  | Socks_mitm _ | Socks_detect _ -> `Ready (Ok ())

let poll_shutdown ~delegate conn =
  match conn with
  | Socks_direct s | Socks_tunnel s -> delegate s
  | Socks_mitm _ | Socks_detect _ -> `Ready (Ok ())

(* proxy_socks5_tcp: Direct/Tunnel forward; Mitm inserts
   dial-policy/target/mode/state extensions then
   mitm_stream HTTPS; Detect peeks, TLS->HTTPS MITM,
   HTTP->HTTP MITM, Opaque->limited refusal or opaque
   dial + forward. *)
let proxy_socks5_tcp ~forward ~mitm_stream ~peek_protocol ~connect_opaque
    ~log conn =
  match conn with
  | Socks_direct _ | Socks_tunnel _ -> forward conn
  | Socks_mitm _ -> mitm_stream `Https
  | Socks_detect { protocols; target = (host, port); mode } -> (
      match peek_protocol protocols with
      | Error _ as err -> err
      | Ok Tls -> mitm_stream `Https
      | Ok Http_tunnel -> mitm_stream `Http
      | Ok Opaque_tunnel ->
          if mode = Limited then
            Error "opaque tunnels are not allowed in limited mode"
          else begin
            log
              (Printf.sprintf "SOCKS opaque upstream dial started (target=%s:%d)"
                 host port);
            match connect_opaque () with
            | Error _ as err -> err
            | Ok upstream ->
                log
                  (Printf.sprintf
                     "SOCKS opaque upstream dial established (target=%s:%d)"
                     host port);
                forward upstream
          end)

(* inspect_socks5_udp: non-empty host -> enabled ->
   limited block -> host policy; Allow returns payload
   unchanged. *)
let inspect_socks5_udp ~host ~port ~client ~payload ~enabled ~network_mode
    ~evaluate_policy ~audit ~record_blocked ~warn ~error_log =
  if host = "" then Error "invalid host"
  else
    match enabled () with
    | Error err ->
        error_log ("failed to read enabled state: " ^ err);
        Error "proxy error"
    | Ok false ->
        warn
          (Printf.sprintf
             "SOCKS UDP blocked; proxy disabled (client=%s, host=%s)"
             (opt_or_empty client) host);
        socks_deny ~audit ~record_blocked ~protocol:Socks5_udp ~host ~port
          ~client ~reason:reason_proxy_disabled ~source:Proxy_state
          ~decision:"deny" ~mode:None
    | Ok true -> (
        match network_mode () with
        | Error err ->
            error_log ("failed to evaluate method policy: " ^ err);
            Error "proxy error"
        | Ok Limited ->
            socks_deny ~audit ~record_blocked ~protocol:Socks5_udp ~host ~port
              ~client ~reason:reason_method_not_allowed ~source:Mode_guard
              ~decision:"deny" ~mode:(Some Limited)
        | Ok Full -> (
            match evaluate_policy host port with
            | Error err ->
                error_log ("failed to evaluate UDP host: " ^ err);
                Error "proxy error"
            | Ok Allow -> Ok payload
            | Ok (Deny { reason; source; decision }) ->
                warn
                  (Printf.sprintf
                     "SOCKS UDP blocked (client=%s, host=%s, reason=%s)"
                     (opt_or_empty client) host reason);
                socks_deny ~audit ~record_blocked ~protocol:Socks5_udp ~host
                  ~port ~client ~reason ~source ~decision ~mode:None))

(* ---------- mitm.rs ---------- *)

(* tls_acceptor_data_for_host: straight CA delegation. *)
let tls_acceptor_data_for_host ~ca_tls_acceptor_data host =
  ca_tls_acceptor_data host

(* InspectStream poll_next: saturating byte accounting on
   Ready bytes, errors pass through, EOF takes the log
   context exactly once and logs (len, len > max). *)
type inspect_stream = {
  mutable inspect_len : int;
  inspect_max_body_bytes : int;
  mutable inspect_ctx : (int -> bool -> unit) option;
}

let poll_next ~inner_poll stream =
  match inner_poll () with
  | `Ready (Some (Ok bytes)) ->
      let n = String.length bytes in
      stream.inspect_len <-
        (if stream.inspect_len > max_int - n then max_int
         else stream.inspect_len + n);
      `Ready (Some (Ok bytes))
  | `Ready (Some (Error _)) as ready -> ready
  | `Ready None ->
      (match stream.inspect_ctx with
       | Some log ->
           stream.inspect_ctx <- None;
           log stream.inspect_len
             (stream.inspect_len > stream.inspect_max_body_bytes)
       | None -> ());
      `Ready None
  | `Pending -> `Pending

(* ---------- deepened registry ---------- *)

let deepened =
  [ ("network-proxy/src/http_proxy.rs", "run_http_proxy");
    ("network-proxy/src/http_proxy.rs", "run_http_proxy_with_std_listener");
    ("network-proxy/src/http_proxy.rs", "run_http_proxy_with_listener");
    ("network-proxy/src/http_proxy.rs", "http_proxy_service");
    ("network-proxy/src/http_proxy.rs", "http_connect_proxy");
    ("network-proxy/src/http_proxy.rs", "mitm_connect_tunnel");
    ("network-proxy/src/http_proxy.rs", "forward_connect_tunnel");
    ("network-proxy/src/http_proxy.rs", "http_plain_proxy");
    ("network-proxy/src/http_proxy.rs", "proxy_via_unix_socket");
    ("network-proxy/src/socks5.rs", "run_socks5");
    ("network-proxy/src/socks5.rs", "run_socks5_with_std_listener");
    ("network-proxy/src/socks5.rs", "run_socks5_with_listener");
    ("network-proxy/src/socks5.rs", "socks5_proxy_service");
    ("network-proxy/src/socks5.rs", "handle_socks5_tcp");
    ("network-proxy/src/socks5.rs", "connect_opaque_tcp");
    ("network-proxy/src/socks5.rs", "poll_read");
    ("network-proxy/src/socks5.rs", "poll_write");
    ("network-proxy/src/socks5.rs", "poll_flush");
    ("network-proxy/src/socks5.rs", "poll_shutdown");
    ("network-proxy/src/socks5.rs", "proxy_socks5_tcp");
    ("network-proxy/src/socks5.rs", "inspect_socks5_udp");
    ("network-proxy/src/mitm.rs", "tls_acceptor_data_for_host");
    ("network-proxy/src/mitm.rs", "poll_next") ]

let deepened_count = List.length deepened
