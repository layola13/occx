(* Completeness deepening round 10: plan-only / network-proxy
   SOCKS5 accept surface + launch/profile recheck (2026-12-24).

   Census at b16bc685 vs upstream 52baeae: remaining plan-only 0
   (round 4), exact-name network-proxy census 845/845 (round 6),
   http_proxy.rs deepened round 9 -- but socks5.rs (1,238 lines;
   899 non-test) was only reached through its tail in round 9
   (SocksMitmMode, Socks5TcpConnection poll/local/peer/extensions
   arms, emit_socks_block_decision_audit_event,
   policy_denied_error) and round-4 stream plans.  Its accept
   decision bodies -- run_socks5{,_with_std_listener,_with_
   listener}, socks5_proxy_service, handle_socks5_tcp (missing
   state, invalid host, disabled, mode/MITM-requirement reads,
   brokered-HTTP limited-mode exception, evaluate-for-dial,
   MITM-mode selection, MITM-required block, DialPolicy
   extension carry, opaque dial logs), connect_opaque_tcp
   (tcp-upstream tunnel vs target-checked direct),
   proxy_socks5_tcp (forward / MITM / DetectProtocol peek
   dispatch incl. opaque-in-limited refusal and opaque dial
   logs) and inspect_socks5_udp (disabled, limited-mode block,
   evaluate-host, payload pass-through) -- had no executable
   semantic body.

   This module transcribes those bodies semantic 1:1 under
   upstream names, reusing round 9's proxy_state_ops / audit /
   blocked-record / policy-details shapes and its
   emit_socks_block_decision_audit_event / policy_denied_error
   verbatim (copy-style reuse of existing occx modules, no ococ
   library linking; ococ has no network proxy).  Host effects
   enter as injected inputs at the upstream call boundary:
   listener bind/convert/local-addr/serve, state reads, policy
   evaluation, audit/record/tracing sinks, clock elapsed,
   upstream tunnel/direct dial, stream forward, protocol peek,
   MITM stream execution.  Live listener/TLS/stream execution
   remains unverified on this Linux host
   (platform_verified = false), not claimed executed. *)

let platform_verified = false

module A = Codex_network_policy_audit_transaction_semantics
module Cfg = Codex_proxy_config_dial_policy
module Dm = Codex_domain_matcher
module H = Codex_http_proxy_accept_semantics

(* io::Error shape: kind spelling + message, as upstream renders
   it into BoxError. *)
type io_error = { io_kind : string; io_message : string }

let io_error kind message = { io_kind = kind; io_message = message }
let io_other message = io_error "Other" message

(* TcpRequest projection: authority, SocketInfo peer, the
   Arc<NetworkProxyState> extension presence and the DialPolicy
   extension presence (its value is opaque here; only presence
   and carry-over are observable in socks5.rs). *)
type tcp_request = {
  req_authority : H.authority;
  req_client_addr : string option;
  req_has_state : bool;
  req_dial_policy : bool;
  req_extensions : string list ref;
}

let make_tcp_request ?(client_addr = None) ?(has_state = true)
    ?(dial_policy = false) authority =
  { req_authority = authority;
    req_client_addr = client_addr;
    req_has_state = has_state;
    req_dial_policy = dial_policy;
    req_extensions = ref [] }

(* EstablishedClientConnection<Socks5TcpConnection, TcpRequest>:
   the input request is returned alongside the connection. *)
type established = {
  established_input : tcp_request;
  established_conn : H.socks5_tcp_connection;
}

(* Host effects beyond round 9's proxy_state_ops, one field per
   upstream call in socks5.rs. *)
type socks_ops = {
  state : H.proxy_state_ops;
  (* evaluate_host_policy_for_dial (TCP) / evaluate_host_policy
     (UDP); the request shape is round 9's policy_request. *)
  evaluate_for_dial :
    H.policy_request -> (H.network_decision, string) result;
  evaluate_host : H.policy_request -> (H.network_decision, string) result;
  (* state.tcp_upstream_proxy presence + its connect: Ok carries
     the tunnel connection's extensions cell. *)
  tcp_upstream_proxy : bool;
  tcp_upstream_connect :
    H.authority -> bool -> (string list ref, io_error) result;
  (* TargetCheckedTcpConnector::new(state).serve(req). *)
  target_checked_connect :
    tcp_request -> (H.socks5_tcp_connection, io_error) result;
  (* Instant::elapsed().as_millis() at each dial log site. *)
  elapsed_ms : unit -> int;
  (* StreamForwardService::default().serve(...). *)
  stream_forward : H.socks5_tcp_connection -> (unit, io_error) result;
  (* brokered_tunnel::peek_protocol. *)
  peek_protocol :
    H.brokered_protocols -> (H.tunnel_protocol, io_error) result;
  (* mitm::mitm_stream(source, scheme); scheme is "https"/"http"
     and the source extensions inserted before the call are
     observable, in upstream insertion order. *)
  mitm_stream : string -> string list -> (unit, io_error) result;
}

let default_socks_ops =
  { state = H.default_proxy_state_ops;
    evaluate_for_dial = (fun _ -> Ok H.Decision_allow);
    evaluate_host = (fun _ -> Ok H.Decision_allow);
    tcp_upstream_proxy = false;
    tcp_upstream_connect = (fun _ _ -> Ok (ref []));
    target_checked_connect =
      (fun _ ->
        Ok
          (H.Socks_direct
             { direct_local_addr = Ok "127.0.0.1:0";
               direct_peer_addr = Ok "127.0.0.1:443";
               direct_extensions = ref [] }));
    elapsed_ms = (fun () -> 0);
    stream_forward = (fun _ -> Ok ());
    peek_protocol = (fun _ -> Ok H.Tunnel_tls);
    mitm_stream = (fun _ _ -> Ok ()) }

let policy_details ~decision ~reason ~source ~protocol ~host ~port :
    H.policy_decision_details =
  { details_decision = decision;
    details_reason = reason;
    details_source = source;
    details_protocol = protocol;
    details_host = host;
    details_port = port }

(* The record_blocked shape every socks5.rs block site builds:
   method None, decision/source as_str, port Some; only mode
   and the protocol literal ("socks5" / "socks5-udp") vary. *)
let record_socks_blocked ops ~host ~reason ~client ~mode ~protocol_literal
    (details : H.policy_decision_details) =
  ops.state.record_blocked
    { record_host = host;
      record_reason = reason;
      record_client = client;
      record_method = None;
      record_mode = mode;
      record_protocol = protocol_literal;
      record_decision =
        Some (A.network_policy_decision_as_str details.details_decision);
      record_source =
        Some (A.network_decision_source_as_str details.details_source);
      record_port = Some details.details_port }

let emit_socks_block ops ~source ~reason ~protocol ~host ~port ~client =
  H.emit_socks_block_decision_audit_event ops.state ~source ~reason ~protocol
    ~host ~port ~client_addr:client

let denied_io reason details =
  let kind, message = H.policy_denied_error reason details in
  io_error kind message

(* ============================================================ *)
(* run_socks5 / run_socks5_with_std_listener /                  *)
(* run_socks5_with_listener / socks5_proxy_service              *)
(* ============================================================ *)

(* socks5_proxy_service layer stack, as data: policy TCP
   connector (handle_socks5_tcp) + socks service
   (proxy_socks5_tcp) inside DefaultConnector, Socks5Acceptor,
   optional UDP associator (inspect_socks5_udp), wrapped in
   BindConnectionAttribution.  policy_decider / environment_id
   are cloned into each closure upstream; presence is what the
   stack shape records. *)
type socks5_service = {
  service_policy_decider : bool;
  service_environment_id : string option;
  service_enable_socks5_udp : bool;
  service_layers : string list;
}

let socks5_proxy_service ~policy_decider ~environment_id ~enable_socks5_udp =
  let layers =
    [ "BindConnectionAttribution";
      "Socks5Acceptor";
      "DefaultConnector(policy_tcp_connector=handle_socks5_tcp, \
       service=proxy_socks5_tcp)" ]
    @
    if enable_socks5_udp then
      [ "DefaultUdpRelay(async_inspector=inspect_socks5_udp)" ]
    else []
  in
  { service_policy_decider = policy_decider;
    service_environment_id = environment_id;
    service_enable_socks5_udp = enable_socks5_udp;
    service_layers = layers }

type listener_ops = {
  (* TcpListener::build().bind(addr): error already wrapped
     OpaqueError -> anyhow upstream; wording is the context. *)
  bind_listener : string -> (string, string) result;
  (* TcpListener::try_from(std listener). *)
  convert_std_listener : string -> (string, string) result;
  (* listener.local_addr(): logged only on Ok. *)
  listener_local_addr : string -> (string, string) result;
  (* listener.serve_graceful(guard, CancelOnShutdown::new(svc)):
     always Ok(()) after serve returns upstream. *)
  serve_graceful : socks5_service -> unit;
}

let default_listener_ops =
  { bind_listener = (fun addr -> Ok addr);
    convert_std_listener = (fun listener -> Ok listener);
    listener_local_addr = (fun listener -> Ok listener);
    serve_graceful = (fun _ -> ()) }

let run_socks5_with_listener ops listener_ops ~listener ~policy_decider
    ~environment_id ~enable_socks5_udp =
  (match listener_ops.listener_local_addr listener with
   | Ok addr ->
       ops.state.log "info" (Printf.sprintf "SOCKS5 proxy listening on %s" addr)
   | Error _ -> ());
  (match ops.state.network_mode () with
   | Ok Cfg.Limited ->
       ops.state.log "info"
         "SOCKS5 UDP and non-HTTPS SOCKS5 TCP are blocked in limited mode; \
          HTTPS SOCKS5 TCP requires MITM inspection"
   | Ok Cfg.Full -> ()
   | Error err ->
       ops.state.log "warn"
         (Printf.sprintf "failed to read network mode: %s" err));
  listener_ops.serve_graceful
    (socks5_proxy_service ~policy_decider ~environment_id ~enable_socks5_udp);
  Ok ()

let run_socks5 ops listener_ops ~addr ~policy_decider ~environment_id
    ~enable_socks5_udp =
  match listener_ops.bind_listener addr with
  | Error err -> Error (Printf.sprintf "bind SOCKS5 proxy: %s: %s" addr err)
  | Ok listener ->
      run_socks5_with_listener ops listener_ops ~listener ~policy_decider
        ~environment_id ~enable_socks5_udp

let run_socks5_with_std_listener ops listener_ops ~listener ~policy_decider
    ~environment_id ~enable_socks5_udp =
  match listener_ops.convert_std_listener listener with
  | Error err ->
      Error
        (Printf.sprintf "convert std listener to SOCKS5 proxy listener: %s"
           err)
  | Ok listener ->
      run_socks5_with_listener ops listener_ops ~listener ~policy_decider
        ~environment_id ~enable_socks5_udp

(* ============================================================ *)
(* connect_opaque_tcp                                           *)
(* ============================================================ *)

(* tcp-upstream proxy wins when configured: its connect takes
   DialPolicy::authorization(extensions, authority) -- modelled
   as the DialPolicy presence -- and yields a Tunnel (rewound)
   connection; otherwise the target-checked connector yields
   Direct.  Errors propagate unchanged (BoxError). *)
let connect_opaque_tcp ops req =
  if ops.tcp_upstream_proxy then
    match
      ops.tcp_upstream_connect req.req_authority req.req_dial_policy
    with
    | Error err -> Error err
    | Ok tunnel_extensions ->
        Ok
          { established_input = req;
            established_conn = H.Socks_tunnel { tunnel_extensions } }
  else
    match ops.target_checked_connect req with
    | Error err -> Error err
    | Ok conn -> Ok { established_input = req; established_conn = conn }

(* ============================================================ *)
(* handle_socks5_tcp                                            *)
(* ============================================================ *)

let handle_socks5_tcp ops ~policy_decider:_ ~environment_id req =
  if not req.req_has_state then Error (io_other "missing state")
  else
    let host = Dm.normalize_host req.req_authority.authority_host in
    let port = req.req_authority.authority_port in
    let target = req.req_authority in
    if host = "" then Error (io_error "InvalidInput" "invalid host")
    else
      let client = req.req_client_addr in
      let client_or_default =
        match client with Some client -> client | None -> ""
      in
      match ops.state.enabled () with
      | Error err ->
          ops.state.log "error"
            (Printf.sprintf "failed to read enabled state: %s" err);
          Error (io_other "proxy error")
      | Ok false ->
          emit_socks_block ops ~source:A.Proxy_state
            ~reason:H.reason_proxy_disabled ~protocol:A.Socks5_tcp ~host ~port
            ~client;
          let details =
            policy_details ~decision:A.Decision_deny
              ~reason:H.reason_proxy_disabled ~source:A.Proxy_state
              ~protocol:A.Socks5_tcp ~host ~port
          in
          record_socks_blocked ops ~host ~reason:H.reason_proxy_disabled
            ~client ~mode:None ~protocol_literal:"socks5" details;
          ops.state.log "warn"
            (Printf.sprintf "SOCKS blocked; proxy disabled (client=%s, host=%s)"
               client_or_default host);
          Error (denied_io H.reason_proxy_disabled details)
      | Ok true -> (
          match ops.state.network_mode () with
          | Error err ->
              (* Upstream wording really is "method policy" here. *)
              ops.state.log "error"
                (Printf.sprintf "failed to evaluate method policy: %s" err);
              Error (io_other "proxy error")
          | Ok mode -> (
              match ops.state.host_mitm_requirement host port with
              | Error err ->
                  ops.state.log "error"
                    (Printf.sprintf
                       "failed to inspect MITM requirements for %s: %s" host
                       err);
                  Error (io_other "proxy error")
              | Ok host_mitm_requirement ->
                  (* Otherwise retain the existing limited-mode
                     restriction to the default HTTPS port. *)
                  let brokered_http =
                    match host_mitm_requirement with
                    | H.Mitm_credential protocols -> protocols.proto_http
                    | H.Mitm_none | H.Mitm_always -> false
                  in
                  let socks5_tcp_target_is_https = port = 443 in
                  if
                    mode = Cfg.Limited
                    && (not socks5_tcp_target_is_https)
                    && not brokered_http
                  then begin
                    emit_socks_block ops ~source:A.Mode_guard
                      ~reason:H.reason_method_not_allowed
                      ~protocol:A.Socks5_tcp ~host ~port ~client;
                    let details =
                      policy_details ~decision:A.Decision_deny
                        ~reason:H.reason_method_not_allowed
                        ~source:A.Mode_guard ~protocol:A.Socks5_tcp ~host
                        ~port
                    in
                    record_socks_blocked ops ~host
                      ~reason:H.reason_method_not_allowed ~client
                      ~mode:(Some Cfg.Limited) ~protocol_literal:"socks5"
                      details;
                    ops.state.log "warn"
                      (Printf.sprintf
                         "SOCKS blocked; limited mode only supports HTTPS \
                          MITM (client=%s, host=%s, port=%d)"
                         client_or_default host port);
                    Error (denied_io H.reason_method_not_allowed details)
                  end
                  else
                    let request =
                      H.policy_request_new ~protocol:A.Socks5_tcp ~host ~port
                        ~environment_id ~client_addr:client ~method_:None
                    in
                    match ops.evaluate_for_dial request with
                    | Error err ->
                        ops.state.log "error"
                          (Printf.sprintf "failed to evaluate host: %s" err);
                        Error (io_other "proxy error")
                    | Ok
                        (H.Decision_deny
                           { deny_reason; deny_source; deny_decision }) ->
                        let details =
                          policy_details ~decision:deny_decision
                            ~reason:deny_reason ~source:deny_source
                            ~protocol:A.Socks5_tcp ~host ~port
                        in
                        record_socks_blocked ops ~host ~reason:deny_reason
                          ~client ~mode:None ~protocol_literal:"socks5"
                          details;
                        ops.state.log "warn"
                          (Printf.sprintf
                             "SOCKS blocked (client=%s, host=%s, reason=%s)"
                             client_or_default host deny_reason);
                        Error (denied_io deny_reason details)
                    | Ok H.Decision_allow -> (
                        ops.state.log "info"
                          (Printf.sprintf
                             "SOCKS allowed (client=%s, host=%s, port=%d)"
                             client_or_default host port);
                        match ops.state.mitm_state () with
                        | Error err ->
                            ops.state.log "error"
                              (Printf.sprintf "failed to load MITM state: %s"
                                 err);
                            Error (io_other "proxy error")
                        | Ok mitm_state_present ->
                            let socks_mitm_mode =
                              if mode = Cfg.Limited && not brokered_http then
                                H.Socks_enabled
                              else
                                match host_mitm_requirement with
                                | H.Mitm_none -> H.Socks_disabled
                                | H.Mitm_credential protocols ->
                                    H.Socks_detect_protocol protocols
                                | H.Mitm_always -> H.Socks_enabled
                            in
                            let unsupported_hook_protocol =
                              host_mitm_requirement = H.Mitm_always
                              && not socks5_tcp_target_is_https
                            in
                            if
                              unsupported_hook_protocol
                              || (socks_mitm_mode <> H.Socks_disabled
                                  && not mitm_state_present)
                            then begin
                              emit_socks_block ops ~source:A.Mode_guard
                                ~reason:H.reason_mitm_required
                                ~protocol:A.Socks5_tcp ~host ~port ~client;
                              let details =
                                policy_details ~decision:A.Decision_deny
                                  ~reason:H.reason_mitm_required
                                  ~source:A.Mode_guard ~protocol:A.Socks5_tcp
                                  ~host ~port
                              in
                              record_socks_blocked ops ~host
                                ~reason:H.reason_mitm_required ~client
                                ~mode:(Some mode) ~protocol_literal:"socks5"
                                details;
                              ops.state.log "warn"
                                (Printf.sprintf
                                   "SOCKS blocked; MITM required to enforce \
                                    HTTPS policy (client=%s, host=%s, \
                                    mode=%s, host_mitm_requirement=%s, \
                                    https_target=%b)"
                                   client_or_default host
                                   (H.network_mode_debug mode)
                                   (H.host_mitm_requirement_debug
                                      host_mitm_requirement)
                                   socks5_tcp_target_is_https);
                              Error (denied_io H.reason_mitm_required details)
                            end
                            else
                              (* MITM connections carry target
                                 metadata, not a socket; the
                                 DialPolicy extension is carried
                                 into their extension map.  Disabled
                                 mode, or no MITM state at all,
                                 falls through to the opaque dial. *)
                              let mitm_conn =
                                if not mitm_state_present then None
                                else
                                  let extensions =
                                    ref
                                      (if req.req_dial_policy then
                                         [ "DialPolicy" ]
                                       else [])
                                  in
                                  match socks_mitm_mode with
                                  | H.Socks_disabled -> None
                                  | H.Socks_enabled ->
                                      Some
                                        (H.Socks_mitm
                                           { mitm_target = target;
                                             mitm_mode = mode;
                                             mitm_extensions = extensions })
                                  | H.Socks_detect_protocol protocols ->
                                      Some
                                        (H.Socks_detect_protocol
                                           { detect_protocols = protocols;
                                             detect_target = target;
                                             detect_mode = mode;
                                             detect_extensions = extensions })
                              in
                              match mitm_conn with
                              | Some conn ->
                                  ops.state.log "info"
                                    (Printf.sprintf
                                       "SOCKS MITM selected (client=%s, \
                                        host=%s, port=%d, mode=%s, \
                                        mitm_mode=%s)"
                                       client_or_default host port
                                       (H.network_mode_debug mode)
                                       (match socks_mitm_mode with
                                        | H.Socks_disabled -> "Disabled"
                                        | H.Socks_enabled -> "Enabled"
                                        | H.Socks_detect_protocol protocols ->
                                            Printf.sprintf
                                              "DetectProtocol(%s)"
                                              (H.brokered_protocols_debug
                                                 protocols)));
                                  Ok
                                    { established_input = req;
                                      established_conn = conn }
                              | None ->
                                  ops.state.log "info"
                                    (Printf.sprintf
                                       "SOCKS upstream dial started \
                                        (host=%s, port=%d)"
                                       host port);
                                  let result = connect_opaque_tcp ops req in
                                  (match result with
                                   | Ok _ ->
                                       ops.state.log "info"
                                         (Printf.sprintf
                                            "SOCKS upstream dial established \
                                             (host=%s, port=%d, \
                                             elapsed_ms=%d)"
                                            host port (ops.elapsed_ms ()))
                                   | Error _ ->
                                       ops.state.log "warn"
                                         (Printf.sprintf
                                            "SOCKS upstream dial failed \
                                             (host=%s, port=%d, \
                                             elapsed_ms=%d)"
                                            host port (ops.elapsed_ms ())));
                                  result)))

(* ============================================================ *)
(* proxy_socks5_tcp                                             *)
(* ============================================================ *)

(* Source extensions inserted before mitm_stream, in upstream
   order: DialPolicy (when carried), ProxyTarget, NetworkMode,
   Arc<MitmState>. *)
let mitm_source_extensions ~dial_policy ~target ~mode =
  (if dial_policy then [ "DialPolicy" ] else [])
  @ [ Printf.sprintf "ProxyTarget(%s)" (H.authority_display target);
      Printf.sprintf "NetworkMode(%s)" (H.network_mode_debug mode);
      "MitmState" ]

let proxy_socks5_tcp ops ~source_extensions:_ target_conn =
  match target_conn with
  | H.Socks_direct _ | H.Socks_tunnel _ -> ops.stream_forward target_conn
  | H.Socks_mitm { mitm_target; mitm_mode; mitm_extensions } ->
      let dial_policy = List.mem "DialPolicy" !mitm_extensions in
      ops.mitm_stream "https"
        (mitm_source_extensions ~dial_policy ~target:mitm_target
           ~mode:mitm_mode)
  | H.Socks_detect_protocol
      { detect_protocols; detect_target; detect_mode; detect_extensions } -> (
      let dial_policy = List.mem "DialPolicy" !detect_extensions in
      let extensions =
        mitm_source_extensions ~dial_policy ~target:detect_target
          ~mode:detect_mode
      in
      match ops.peek_protocol detect_protocols with
      | Error err -> Error err
      | Ok H.Tunnel_tls -> ops.mitm_stream "https" extensions
      | Ok H.Tunnel_http -> ops.mitm_stream "http" extensions
      | Ok H.Tunnel_opaque ->
          if detect_mode = Cfg.Limited then
            Error
              (io_error "PermissionDenied"
                 "opaque tunnels are not allowed in limited mode")
          else begin
            ops.state.log "info"
              (Printf.sprintf "SOCKS opaque upstream dial started (target=%s)"
                 (H.authority_display detect_target));
            (* TcpRequest::new_with_extensions(target, extensions):
               the carried DialPolicy rides along. *)
            let req =
              make_tcp_request ~dial_policy detect_target
            in
            match connect_opaque_tcp ops req with
            | Error err -> Error err
            | Ok established ->
                ops.state.log "info"
                  (Printf.sprintf
                     "SOCKS opaque upstream dial established (target=%s, \
                      elapsed_ms=%d)"
                     (H.authority_display detect_target) (ops.elapsed_ms ()));
                ops.stream_forward established.established_conn
          end)

(* ============================================================ *)
(* inspect_socks5_udp                                           *)
(* ============================================================ *)

(* RelayRequest projection: server ip/port, payload, SocketInfo
   peer.  RelayResponse carries the payload back unchanged with
   the request extensions. *)
type relay_request = {
  relay_server_host : string;
  relay_server_port : int;
  relay_payload : string;
  relay_client_addr : string option;
  relay_extensions : string list;
}

type relay_response = {
  relay_maybe_payload : string option;
  relay_response_extensions : string list;
}

let inspect_socks5_udp ops ~policy_decider:_ ~environment_id request =
  let host = Dm.normalize_host request.relay_server_host in
  let port = request.relay_server_port in
  if host = "" then Error (io_error "InvalidInput" "invalid host")
  else
    let client = request.relay_client_addr in
    let client_or_default =
      match client with Some client -> client | None -> ""
    in
    match ops.state.enabled () with
    | Error err ->
        ops.state.log "error"
          (Printf.sprintf "failed to read enabled state: %s" err);
        Error (io_other "proxy error")
    | Ok false ->
        emit_socks_block ops ~source:A.Proxy_state
          ~reason:H.reason_proxy_disabled ~protocol:A.Socks5_udp ~host ~port
          ~client;
        let details =
          policy_details ~decision:A.Decision_deny
            ~reason:H.reason_proxy_disabled ~source:A.Proxy_state
            ~protocol:A.Socks5_udp ~host ~port
        in
        record_socks_blocked ops ~host ~reason:H.reason_proxy_disabled ~client
          ~mode:None ~protocol_literal:"socks5-udp" details;
        ops.state.log "warn"
          (Printf.sprintf
             "SOCKS UDP blocked; proxy disabled (client=%s, host=%s)"
             client_or_default host);
        Error (denied_io H.reason_proxy_disabled details)
    | Ok true -> (
        match ops.state.network_mode () with
        | Error err ->
            ops.state.log "error"
              (Printf.sprintf "failed to evaluate method policy: %s" err);
            Error (io_other "proxy error")
        | Ok Cfg.Limited ->
            (* No warn line on this arm upstream. *)
            emit_socks_block ops ~source:A.Mode_guard
              ~reason:H.reason_method_not_allowed ~protocol:A.Socks5_udp ~host
              ~port ~client;
            let details =
              policy_details ~decision:A.Decision_deny
                ~reason:H.reason_method_not_allowed ~source:A.Mode_guard
                ~protocol:A.Socks5_udp ~host ~port
            in
            record_socks_blocked ops ~host
              ~reason:H.reason_method_not_allowed ~client
              ~mode:(Some Cfg.Limited) ~protocol_literal:"socks5-udp" details;
            Error (denied_io H.reason_method_not_allowed details)
        | Ok Cfg.Full ->
            let policy_request =
              H.policy_request_new ~protocol:A.Socks5_udp ~host ~port
                ~environment_id ~client_addr:client ~method_:None
            in
            match ops.evaluate_host policy_request with
            | Error err ->
                ops.state.log "error"
                  (Printf.sprintf "failed to evaluate UDP host: %s" err);
                Error (io_other "proxy error")
            | Ok
                (H.Decision_deny { deny_reason; deny_source; deny_decision })
              ->
                let details =
                  policy_details ~decision:deny_decision ~reason:deny_reason
                    ~source:deny_source ~protocol:A.Socks5_udp ~host ~port
                in
                record_socks_blocked ops ~host ~reason:deny_reason ~client
                  ~mode:None ~protocol_literal:"socks5-udp" details;
                ops.state.log "warn"
                  (Printf.sprintf
                     "SOCKS UDP blocked (client=%s, host=%s, reason=%s)"
                     client_or_default host deny_reason);
                Error (denied_io deny_reason details)
            | Ok H.Decision_allow ->
                Ok
                  { relay_maybe_payload = Some request.relay_payload;
                    relay_response_extensions = request.relay_extensions })

(* ---- deepened registry ---- *)

let deepened =
  List.map
    (fun fn -> ("network-proxy/src/socks5.rs", fn))
    [ "run_socks5"; "run_socks5_with_std_listener";
      "run_socks5_with_listener"; "socks5_proxy_service";
      "handle_socks5_tcp"; "connect_opaque_tcp"; "proxy_socks5_tcp";
      "inspect_socks5_udp" ]

let deepened_count = List.length deepened
