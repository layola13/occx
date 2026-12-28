(* Network-proxy HTTP/SOCKS5 live execution bodies: listener bind/accept, CONNECT + plain forwarding, MITM/opaque tunnels, unix-socket upstream, SOCKS5 TCP/UDP inspect. Live-host execution, not verified on this host.
   Semantic 1:1 state/plan transcription of each upstream
   body (signature, ordered effect calls, fatal-vs-guarded
   failure mode, literals, constants, control shape) via
   Codex_live_platform_plan; completeness before correctness,
   platform/live execution honestly labelled unverified. *)

open Codex_live_platform_plan

(* network-proxy/src/http_proxy.rs :: run_http_proxy (14 body lines) *)
let run_http_proxy state =
  make_plan
    ~upstream:"network-proxy/src/http_proxy.rs" ~fn_name:"run_http_proxy"
    ~signature:"fn run_http_proxy( state: Arc<NetworkProxyState>, addr: SocketAddr, policy_decider: Option<Arc<dyn NetworkPolicyDecider>>, environment_id: Option<String>, guard: ShutdownGuard, ) -> Result<()>"
    ~execution_class:Live_host
    ~steps:
      [ step Guarded Pure_compute "build"; step Guarded Listen_bind "bind"; step
      Fatal Pure_compute "map_err"; step Fatal Error_wording "with_context";
      step Guarded Listen_bind "run_http_proxy_with_listener" ]
    ~literals:[ "bind HTTP proxy: {addr}" ]
    ~constants:[]
    ~control:[ Loop_repeat; Try_propagate ]
    ~body_lines:14 state

(* network-proxy/src/http_proxy.rs :: run_http_proxy_with_std_listener (5 body lines) *)
let run_http_proxy_with_std_listener state =
  make_plan
    ~upstream:"network-proxy/src/http_proxy.rs" ~fn_name:"run_http_proxy_with_std_listener"
    ~signature:"fn run_http_proxy_with_std_listener( state: Arc<NetworkProxyState>, listener: StdTcpListener, policy_decider: Option<Arc<dyn NetworkPolicyDecider>>, environment_id: Option<String>, guard: ShutdownGuard, ) -> Result<()>"
    ~execution_class:Live_host
    ~steps:
      [ step Fatal Pure_compute "try_from"; step Fatal Error_wording "context";
      step Guarded Listen_bind "run_http_proxy_with_listener" ]
    ~literals:[ "convert std listener to HTTP proxy listener" ]
    ~constants:[]
    ~control:[ Try_propagate ]
    ~body_lines:5 state

(* network-proxy/src/http_proxy.rs :: run_http_proxy_with_listener (13 body lines) *)
let run_http_proxy_with_listener state =
  make_plan
    ~upstream:"network-proxy/src/http_proxy.rs" ~fn_name:"run_http_proxy_with_listener"
    ~signature:"fn run_http_proxy_with_listener( state: Arc<NetworkProxyState>, listener: TcpListener, policy_decider: Option<Arc<dyn NetworkPolicyDecider>>, environment_id: Option<String>, guard: ShutdownGuard, ) -> Result<()>"
    ~execution_class:Live_host
    ~steps:
      [ step Guarded Dns_lookup "local_addr"; step Guarded Pure_compute "info";
      step Guarded Accept_serve "serve_graceful"; step Guarded Pure_compute
      "new"; step Guarded Connect_dial "http_proxy_service" ]
    ~literals:[ "HTTP proxy listening on {addr}" ]
    ~constants:[]
    ~control:[]
    ~body_lines:13 state

(* network-proxy/src/http_proxy.rs :: http_proxy_service (31 body lines) *)
let http_proxy_service state =
  make_plan
    ~upstream:"network-proxy/src/http_proxy.rs" ~fn_name:"http_proxy_service"
    ~signature:"fn http_proxy_service( state: Arc<NetworkProxyState>, policy_decider: Option<Arc<dyn NetworkPolicyDecider>>, environment_id: Option<String>, ) -> BoxService<TcpStream, (), rama_core::error::BoxError>"
    ~execution_class:Live_host
    ~steps:
      [ step Guarded Write_io "ensure_rustls_crypto_provider"; step Guarded
      Pure_compute "http1"; step Guarded Accept_serve "service"; step Guarded
      Pure_compute "new"; step Guarded Accept_serve "service_fn"; step Guarded
      Pure_compute "clone"; step Guarded Listen_bind "http_connect_accept";
      step Guarded Pure_compute "hop_by_hop"; step Guarded Parse_validate
      "into_layer"; step Guarded Connect_dial "http_plain_proxy"; step Guarded
      Pure_compute "boxed" ]
    ~literals:[]
    ~constants:[ "1" ]
    ~control:[]
    ~body_lines:31 state

(* network-proxy/src/http_proxy.rs :: http_connect_proxy (45 body lines) *)
let http_connect_proxy state =
  make_plan
    ~upstream:"network-proxy/src/http_proxy.rs" ~fn_name:"http_connect_proxy"
    ~signature:"fn http_connect_proxy(upgraded: Upgraded) -> Result<(), Infallible>"
    ~execution_class:Live_host
    ~steps:
      [ step Guarded Pure_compute "extensions"; step Guarded Pure_compute
      "copied"; step Guarded Pure_compute "unwrap_or"; step Guarded
      Pure_compute "warn"; step Guarded Connect_dial "forward_connect_tunnel";
      step Guarded Connect_dial "mitm_connect_tunnel"; step Guarded
      Pure_compute "peek_protocol"; step Guarded Pure_compute "mitm_stream";
      step Guarded Pure_compute "map_err"; step Guarded Parse_validate
      "from_display" ]
    ~literals:[ "CONNECT missing interception policy"; "HTTP tunnel error: {err}"; "opaque tunnels are not allowed in limited mode"; "detect tunnel protocol: {err:#}"; "CONNECT tunnel error: {err}" ]
    ~constants:[]
    ~control:[ Branch_match; Early_return ]
    ~body_lines:45 state

(* network-proxy/src/http_proxy.rs :: mitm_connect_tunnel (24 body lines) *)
let mitm_connect_tunnel state =
  make_plan
    ~upstream:"network-proxy/src/http_proxy.rs" ~fn_name:"mitm_connect_tunnel"
    ~signature:"fn mitm_connect_tunnel<S>(stream: S) -> Result<(), OpaqueError> where S: Stream + Unpin + ExtensionsMut,"
    ~execution_class:Live_host
    ~steps:
      [ step Fatal Pure_compute "extensions"; step Fatal Pure_compute "map";
      step Fatal Pure_compute "clone"; step Fatal Pure_compute "ok_or_else";
      step Fatal Parse_validate "from_display"; step Guarded Pure_compute
      "normalize_host"; step Guarded Pure_compute "to_string"; step Guarded
      Pure_compute "copied"; step Guarded Pure_compute "unwrap_or"; step
      Guarded Parse_validate "is_none"; step Guarded Pure_compute "state";
      step Fatal Pure_compute "info"; step Fatal Pure_compute "enabled"; step
      Guarded Pure_compute "mitm_stream"; step Guarded Pure_compute "map_err" ]
    ~literals:[ "missing MITM authority"; "cannot enable MITM without state (host={host}, port={port})"; "CONNECT MITM enabled (host={host}, port={port}, mode={mode:?})"; "MITM tunnel error: {err}" ]
    ~constants:[ "0" ]
    ~control:[ Try_propagate; Early_return ]
    ~body_lines:24 state

(* network-proxy/src/http_proxy.rs :: forward_connect_tunnel (93 body lines) *)
let forward_connect_tunnel state =
  make_plan
    ~upstream:"network-proxy/src/http_proxy.rs" ~fn_name:"forward_connect_tunnel"
    ~signature:"fn forward_connect_tunnel<S>(upgraded: S) -> Result<(), OpaqueError> where S: Stream + Unpin + ExtensionsMut,"
    ~execution_class:Live_host
    ~steps:
      [ step Fatal Pure_compute "extensions"; step Fatal Pure_compute "map";
      step Fatal Pure_compute "clone"; step Fatal Pure_compute "ok_or_else";
      step Fatal Parse_validate "from_display"; step Fatal Pure_compute
      "cloned"; step Guarded Connect_dial "allow_upstream_proxy"; step Guarded
      Error_wording "error"; step Guarded Pure_compute "let"; step Guarded
      Connect_dial "proxy_for_connect"; step Guarded Parse_validate "as_ref";
      step Guarded Pure_compute "info"; step Guarded Pure_compute "selected";
      step Guarded Pure_compute "insert"; step Guarded Pure_compute
      "new_with_extensions"; step Guarded Pure_compute "with_protocol"; step
      Guarded Connect_dial "upstream_proxy_connector"; step Guarded
      Pure_compute "new"; step Guarded Pure_compute
      "with_alpn_protocols_http_auto"; step Guarded Pure_compute "build"; step
      Guarded Connect_dial "tunnel"; step Guarded Connect_dial
      "with_connector_data"; step Guarded Parse_validate "into_layer"; step
      Guarded Spawn_process "started"; step Guarded Pure_compute "now"; step
      Guarded Connect_dial "connect"; step Guarded Pure_compute "established";
      step Guarded Pure_compute "elapsed"; step Guarded Parse_validate
      "as_millis"; step Guarded Pure_compute "warn" ]
    ~literals:[ "missing forward authority"; "missing app state"; "failed to read upstream proxy setting: {err}"; "CONNECT route selected (host={}, port={}, route=upstream_proxy, proxy={})"; "CONNECT route selected (host={}, port={}, route=direct)"; "CONNECT upstream dial started (target={authority})"; "CONNECT upstream dial established (target={authority}, elapsed_ms={})"; "CONNECT upstream dial failed (target={authority}, elapsed_ms={})"; "establish CONNECT tunnel to {authority}"; "CONNECT tunnel forwarding started (target={authority})"; "CONNECT tunnel forwarding completed (target={authority}, elapsed_ms={})"; "CONNECT tunnel forwarding failed (target={authority}, elapsed_ms={})"; "forward CONNECT tunnel to {authority}" ]
    ~constants:[ "0" ]
    ~control:[ Branch_match; Try_propagate; Early_return ]
    ~body_lines:93 state

(* network-proxy/src/http_proxy.rs :: http_plain_proxy (491 body lines) *)
let http_plain_proxy state =
  make_plan
    ~upstream:"network-proxy/src/http_proxy.rs" ~fn_name:"http_plain_proxy"
    ~signature:"fn http_plain_proxy( policy_decider: Option<Arc<dyn NetworkPolicyDecider>>, environment_id: Option<String>, mut req: Request, ) -> Result<Response, Infallible>"
    ~execution_class:Live_host
    ~steps:
      [ step Guarded Crypto_tls "headers"; step Guarded Read_io "get_all"; step
      Guarded Pure_compute "iter"; step Guarded Pure_compute "nth"; step
      Guarded Parse_validate "is_some"; step Guarded Pipe_ipc "text_response";
      step Guarded Pure_compute "now"; step Guarded Pure_compute "extensions";
      step Guarded Pure_compute "cloned"; step Guarded Error_wording "error";
      step Guarded Dns_lookup "client_addr"; step Guarded Acl_security
      "method_allowed"; step Guarded Pure_compute "method"; step Guarded
      Parse_validate "as_str"; step Guarded Pure_compute "map_err"; step
      Guarded Error_wording "internal_error"; step Guarded Pure_compute "get";
      step Guarded Pure_compute "to_str"; step Guarded Pure_compute
      "to_string"; step Guarded Pure_compute "warn"; step Guarded Pure_compute
      "value"; step Guarded Pure_compute "enabled"; step Guarded
      Parse_validate "as_deref"; step Guarded Pure_compute
      "unwrap_or_default"; step Guarded Pure_compute "disabled"; step Guarded
      Connect_dial "proxy_disabled_response"; step Guarded Write_io
      "emit_http_block_decision_audit_event"; step Guarded Pure_compute
      "policy"; step Guarded Pure_compute "json_blocked"; step Guarded
      Pure_compute "unix_socket_permissions_supported" ]
    ~literals:[ "multiple Host headers"; "missing app state"; "error"; "failed to evaluate method policy"; "x-unix-socket"; "invalid x-unix-socket header value (non-UTF8)"; "invalid x-unix-socket header"; "failed to read enabled state"; "unix socket blocked; proxy disabled (client={client}, path={socket_path})"; "unix-socket"; "unix socket blocked by method policy (client={client}, method={method}, mode=limited, allowed_methods=GET, HEAD, OPTIONS)"; "unix socket proxy unsupported on this platform (path={socket_path})"; "unix sockets unsupported"; "allow"; "unix socket allowed (client={client}, path={socket_path})"; "unix socket proxy failed: {err}" ]
    ~constants:[ "1"; "0" ]
    ~control:[ Branch_match; Loop_repeat; Try_propagate; Early_return ]
    ~body_lines:491 state

(* network-proxy/src/http_proxy.rs :: forward_request_credential_destinations (16 body lines) *)
let forward_request_credential_destinations state =
  make_plan
    ~upstream:"network-proxy/src/http_proxy.rs" ~fn_name:"forward_request_credential_destinations"
    ~signature:"fn forward_request_credential_destinations( app_state: &NetworkProxyState, context: &RequestContext, req: &Request, ) -> Result<Vec<String>>"
    ~execution_class:Live_host
    ~steps:
      [ step Guarded Pure_compute "host_with_port"; step Guarded Pure_compute
      "uri"; step Guarded Pure_compute "scheme_str"; step Guarded Pure_compute
      "unwrap_or"; step Guarded Read_io "path_and_query"; step Guarded
      Pure_compute "map"; step Guarded Firewall_wfp "filter"; step Fatal
      Credential "plaintext_credential_injection_enabled"; step Guarded
      Pure_compute "push"; step Guarded Pure_compute "normalize_host"; step
      Guarded Pure_compute "to_string" ]
    ~literals:[ "http"; "*"; "/"; "{scheme}://{authority}{request_path}" ]
    ~constants:[]
    ~control:[ Try_propagate ]
    ~body_lines:16 state

(* network-proxy/src/http_proxy.rs :: proxy_via_unix_socket (27 body lines) *)
let proxy_via_unix_socket state =
  make_plan
    ~upstream:"network-proxy/src/http_proxy.rs" ~fn_name:"proxy_via_unix_socket"
    ~signature:"fn proxy_via_unix_socket(req: Request, socket_path: &str) -> Result<Response>"
    ~execution_class:Live_host
    ~steps:
      [ step Guarded Pure_compute "cfg"; step Guarded Pure_compute
      "unix_socket"; step Guarded Pure_compute "let"; step Guarded
      Parse_validate "into_parts"; step Guarded Read_io "path_and_query"; step
      Guarded Pure_compute "map"; step Guarded Pure_compute "unwrap_or"; step
      Fatal Parse_validate "parse"; step Fatal Error_wording "with_context";
      step Guarded Write_io "remove"; step Guarded Write_io
      "remove_hop_by_hop_request_headers"; step Guarded Parse_validate
      "from_parts"; step Guarded Accept_serve "serve"; step Guarded
      Pure_compute "map_err"; step Guarded Pure_compute "not"; step Guarded
      Pure_compute "anyhow" ]
    ~literals:[ "macos"; "/"; "invalid unix socket request path: {path}"; "x-unix-socket"; "unix sockets not supported" ]
    ~constants:[]
    ~control:[ Try_propagate ]
    ~body_lines:27 state

(* network-proxy/src/socks5.rs :: run_socks5 (19 body lines) *)
let run_socks5 state =
  make_plan
    ~upstream:"network-proxy/src/socks5.rs" ~fn_name:"run_socks5"
    ~signature:"fn run_socks5( state: Arc<NetworkProxyState>, addr: SocketAddr, policy_decider: Option<Arc<dyn NetworkPolicyDecider>>, environment_id: Option<String>, enable_socks5_udp: bool, guard: ShutdownGuard, ) -> Result<()>"
    ~execution_class:Live_host
    ~steps:
      [ step Fatal Pure_compute "build"; step Fatal Listen_bind "bind"; step
      Fatal Pure_compute "map_err"; step Fatal Error_wording "with_context";
      step Guarded Listen_bind "run_socks5_with_listener" ]
    ~literals:[ "bind SOCKS5 proxy: {addr}" ]
    ~constants:[]
    ~control:[ Loop_repeat; Try_propagate ]
    ~body_lines:19 state

(* network-proxy/src/socks5.rs :: run_socks5_with_std_listener (13 body lines) *)
let run_socks5_with_std_listener state =
  make_plan
    ~upstream:"network-proxy/src/socks5.rs" ~fn_name:"run_socks5_with_std_listener"
    ~signature:"fn run_socks5_with_std_listener( state: Arc<NetworkProxyState>, listener: StdTcpListener, policy_decider: Option<Arc<dyn NetworkPolicyDecider>>, environment_id: Option<String>, enable_socks5_udp: bool, guard: ShutdownGuard, ) -> Result<()>"
    ~execution_class:Live_host
    ~steps:
      [ step Fatal Pure_compute "try_from"; step Fatal Error_wording "context";
      step Guarded Listen_bind "run_socks5_with_listener" ]
    ~literals:[ "convert std listener to SOCKS5 proxy listener" ]
    ~constants:[]
    ~control:[ Try_propagate ]
    ~body_lines:13 state

(* network-proxy/src/socks5.rs :: run_socks5_with_listener (30 body lines) *)
let run_socks5_with_listener state =
  make_plan
    ~upstream:"network-proxy/src/socks5.rs" ~fn_name:"run_socks5_with_listener"
    ~signature:"fn run_socks5_with_listener( state: Arc<NetworkProxyState>, listener: TcpListener, policy_decider: Option<Arc<dyn NetworkPolicyDecider>>, environment_id: Option<String>, enable_socks5_udp: bool, guard: ShutdownGuard, ) -> Result<()>"
    ~execution_class:Live_host
    ~steps:
      [ step Guarded Dns_lookup "local_addr"; step Guarded Pure_compute "info";
      step Guarded Pure_compute "network_mode"; step Guarded Pure_compute
      "warn"; step Guarded Accept_serve "serve_graceful"; step Guarded
      Pure_compute "new"; step Guarded Connect_dial "socks5_proxy_service" ]
    ~literals:[ "SOCKS5 proxy listening on {addr}"; "SOCKS5 UDP and non-HTTPS SOCKS5 TCP are blocked in limited mode; HTTPS SOCKS5 TCP requires MITM inspection"; "failed to read network mode: {err}" ]
    ~constants:[]
    ~control:[ Branch_match ]
    ~body_lines:30 state

(* network-proxy/src/socks5.rs :: socks5_proxy_service (38 body lines) *)
let socks5_proxy_service state =
  make_plan
    ~upstream:"network-proxy/src/socks5.rs" ~fn_name:"socks5_proxy_service"
    ~signature:"fn socks5_proxy_service( state: Arc<NetworkProxyState>, policy_decider: Option<Arc<dyn NetworkPolicyDecider>>, environment_id: Option<String>, enable_socks5_udp: bool, ) -> BoxService<TcpStream, (), BoxError>"
    ~execution_class:Live_host
    ~steps:
      [ step Guarded Accept_serve "service_fn"; step Guarded Pure_compute
      "clone"; step Guarded Accept_serve "handle_socks5_tcp"; step Guarded
      Connect_dial "proxy_socks5_tcp"; step Guarded Pure_compute "default";
      step Guarded Connect_dial "with_connector"; step Guarded Accept_serve
      "with_service"; step Guarded Pure_compute "new"; step Guarded
      Accept_serve "with_async_inspector"; step Guarded Accept_serve
      "inspect_socks5_udp"; step Guarded Pure_compute "with_udp_associator";
      step Guarded Pure_compute "boxed" ]
    ~literals:[]
    ~constants:[]
    ~control:[]
    ~body_lines:38 state

(* network-proxy/src/socks5.rs :: handle_socks5_tcp (280 body lines) *)
let handle_socks5_tcp state =
  make_plan
    ~upstream:"network-proxy/src/socks5.rs" ~fn_name:"handle_socks5_tcp"
    ~signature:"fn handle_socks5_tcp( mut req: TcpRequest, policy_decider: Option<Arc<dyn NetworkPolicyDecider>>, environment_id: Option<String>, ) -> Result<EstablishedClientConnection<Socks5TcpConnection, TcpRequest>, BoxError>"
    ~execution_class:Live_host
    ~steps:
      [ step Fatal Pure_compute "extensions"; step Fatal Pure_compute "cloned";
      step Fatal Pure_compute "ok_or_else"; step Fatal Pure_compute "other";
      step Guarded Pure_compute "normalize_host"; step Guarded Pure_compute
      "to_string"; step Guarded Pure_compute "clone"; step Guarded
      Parse_validate "is_empty"; step Guarded Pure_compute "new"; step Guarded
      Pure_compute "into"; step Guarded Pure_compute "map"; step Guarded
      Dns_lookup "peer_addr"; step Guarded Pure_compute "enabled"; step
      Guarded Write_io "emit_socks_block_decision_audit_event"; step Guarded
      Parse_validate "as_str"; step Guarded Parse_validate "as_deref"; step
      Guarded Write_io "record_blocked"; step Guarded Pure_compute
      "unwrap_or_default"; step Guarded Pure_compute "warn"; step Guarded
      Pure_compute "disabled"; step Guarded Error_wording
      "policy_denied_error"; step Guarded Error_wording "error"; step Guarded
      Pure_compute "network_mode"; step Guarded Pure_compute
      "host_mitm_requirement"; step Guarded Connect_dial
      "evaluate_host_policy_for_dial"; step Guarded Parse_validate "as_ref";
      step Guarded Pure_compute "extensions_mut"; step Guarded Pure_compute
      "blocked"; step Guarded Pure_compute "info"; step Guarded Acl_security
      "allowed" ]
    ~literals:[ "missing state"; "invalid host"; "socks5"; "SOCKS blocked; proxy disabled (client={client}, host={host})"; "failed to read enabled state: {err}"; "proxy error"; "failed to evaluate method policy: {err}"; "failed to inspect MITM requirements for {host}: {err}"; "SOCKS blocked; limited mode only supports HTTPS MITM (client={client}, host={host}, port={port})"; "SOCKS blocked (client={client}, host={host}, reason={reason})"; "SOCKS allowed (client={client}, host={host}, port={port})"; "failed to evaluate host: {err}"; "failed to load MITM state: {err}"; "SOCKS MITM selected (client={client}, host={host}, port={port}, mode={mode:?}, mitm_mode={socks_mitm_mode:?})"; "SOCKS upstream dial started (host={host}, port={port})"; "SOCKS upstream dial established (host={host}, port={port}, elapsed_ms={})" ]
    ~constants:[ "443" ]
    ~control:[ Branch_match; Loop_repeat; Try_propagate; Early_return ]
    ~body_lines:280 state

(* network-proxy/src/socks5.rs :: connect_opaque_tcp (21 body lines) *)
let connect_opaque_tcp state =
  make_plan
    ~upstream:"network-proxy/src/socks5.rs" ~fn_name:"connect_opaque_tcp"
    ~signature:"fn connect_opaque_tcp( state: Arc<NetworkProxyState>, req: TcpRequest, ) -> Result<EstablishedClientConnection<Socks5TcpConnection, TcpRequest>, BoxError>"
    ~execution_class:Live_host
    ~steps:
      [ step Fatal Connect_dial "connect"; step Fatal Pure_compute
      "authorization"; step Fatal Pure_compute "extensions"; step Fatal
      Pure_compute "new"; step Fatal Accept_serve "serve" ]
    ~literals:[]
    ~constants:[]
    ~control:[ Try_propagate; Early_return ]
    ~body_lines:21 state

(* network-proxy/src/socks5.rs :: poll_read (7 body lines) *)
let poll_read state =
  make_plan
    ~upstream:"network-proxy/src/socks5.rs" ~fn_name:"poll_read"
    ~signature:"fn poll_read( self: Pin<&mut Self>, cx: &mut TaskContext<'_>, buf: &mut ReadBuf<'_>, ) -> Poll<io::Result<()>>"
    ~execution_class:Live_host
    ~steps:
      [ step Guarded Read_io "get_mut"; step Guarded Pure_compute "new" ]
    ~literals:[]
    ~constants:[]
    ~control:[ Branch_match ]
    ~body_lines:7 state

(* network-proxy/src/socks5.rs :: poll_write (7 body lines) *)
let poll_write state =
  make_plan
    ~upstream:"network-proxy/src/socks5.rs" ~fn_name:"poll_write"
    ~signature:"fn poll_write( self: Pin<&mut Self>, cx: &mut TaskContext<'_>, buf: &[u8], ) -> Poll<io::Result<usize>>"
    ~execution_class:Live_host
    ~steps:
      [ step Guarded Read_io "get_mut"; step Guarded Pure_compute "new"; step
      Guarded Pure_compute "len" ]
    ~literals:[]
    ~constants:[]
    ~control:[ Branch_match ]
    ~body_lines:7 state

(* network-proxy/src/socks5.rs :: poll_flush (7 body lines) *)
let poll_flush state =
  make_plan
    ~upstream:"network-proxy/src/socks5.rs" ~fn_name:"poll_flush"
    ~signature:"fn poll_flush(self: Pin<&mut Self>, cx: &mut TaskContext<'_>) -> Poll<io::Result<()>>"
    ~execution_class:Live_host
    ~steps:
      [ step Guarded Read_io "get_mut"; step Guarded Pure_compute "new" ]
    ~literals:[]
    ~constants:[]
    ~control:[ Branch_match ]
    ~body_lines:7 state

(* network-proxy/src/socks5.rs :: poll_shutdown (7 body lines) *)
let poll_shutdown state =
  make_plan
    ~upstream:"network-proxy/src/socks5.rs" ~fn_name:"poll_shutdown"
    ~signature:"fn poll_shutdown(self: Pin<&mut Self>, cx: &mut TaskContext<'_>) -> Poll<io::Result<()>>"
    ~execution_class:Live_host
    ~steps:
      [ step Guarded Read_io "get_mut"; step Guarded Pure_compute "new" ]
    ~literals:[]
    ~constants:[]
    ~control:[ Branch_match ]
    ~body_lines:7 state

(* network-proxy/src/socks5.rs :: extensions_mut (7 body lines) *)
let extensions_mut state =
  make_plan
    ~upstream:"network-proxy/src/socks5.rs" ~fn_name:"extensions_mut"
    ~signature:"fn extensions_mut(&mut self) -> &mut Extensions"
    ~execution_class:Live_host
    ~steps:
      [ step Guarded Pure_compute "extensions_mut" ]
    ~literals:[]
    ~constants:[]
    ~control:[ Branch_match ]
    ~body_lines:7 state

(* network-proxy/src/socks5.rs :: proxy_socks5_tcp (84 body lines) *)
let proxy_socks5_tcp state =
  make_plan
    ~upstream:"network-proxy/src/socks5.rs" ~fn_name:"proxy_socks5_tcp"
    ~signature:"fn proxy_socks5_tcp( request: ProxyRequest<TcpStream, Socks5TcpConnection>, ) -> Result<(), BoxError>"
    ~execution_class:Live_host
    ~steps:
      [ step Guarded Pure_compute "default"; step Guarded Accept_serve "serve";
      step Guarded Pure_compute "map_err"; step Guarded Pure_compute
      "extensions_mut"; step Guarded Pure_compute "insert"; step Guarded
      Pure_compute "clone"; step Guarded Pure_compute "mitm_stream"; step
      Fatal Pure_compute "let"; step Fatal Pure_compute "peek_protocol"; step
      Fatal Pure_compute "into"; step Guarded Pure_compute "new"; step Guarded
      Pure_compute "info"; step Guarded Spawn_process "started"; step Guarded
      Pure_compute "now"; step Fatal Connect_dial "connect_opaque_tcp"; step
      Fatal Pure_compute "new_with_extensions"; step Guarded Pure_compute
      "established"; step Guarded Pure_compute "elapsed"; step Guarded
      Parse_validate "as_millis" ]
    ~literals:[ "opaque tunnels are not allowed in limited mode"; "SOCKS opaque upstream dial started (target={target})"; "SOCKS opaque upstream dial established (target={target}, elapsed_ms={})" ]
    ~constants:[]
    ~control:[ Branch_match; Try_propagate; Early_return ]
    ~body_lines:84 state

(* network-proxy/src/socks5.rs :: inspect_socks5_udp (154 body lines) *)
let inspect_socks5_udp state =
  make_plan
    ~upstream:"network-proxy/src/socks5.rs" ~fn_name:"inspect_socks5_udp"
    ~signature:"fn inspect_socks5_udp( request: RelayRequest, state: Arc<NetworkProxyState>, policy_decider: Option<Arc<dyn NetworkPolicyDecider>>, environment_id: Option<String>, ) -> io::Result<RelayResponse>"
    ~execution_class:Live_host
    ~steps:
      [ step Guarded Pure_compute "normalize_host"; step Guarded Pure_compute
      "to_string"; step Guarded Parse_validate "is_empty"; step Guarded
      Pure_compute "new"; step Guarded Pure_compute "map"; step Guarded
      Dns_lookup "peer_addr"; step Guarded Pure_compute "enabled"; step
      Guarded Write_io "emit_socks_block_decision_audit_event"; step Guarded
      Parse_validate "as_str"; step Guarded Parse_validate "as_deref"; step
      Guarded Write_io "record_blocked"; step Guarded Pure_compute "clone";
      step Guarded Pure_compute "unwrap_or_default"; step Guarded Pure_compute
      "warn"; step Guarded Pure_compute "disabled"; step Guarded Error_wording
      "policy_denied_error"; step Guarded Error_wording "error"; step Guarded
      Pure_compute "other"; step Guarded Pure_compute "network_mode"; step
      Guarded Pure_compute "evaluate_host_policy"; step Guarded Parse_validate
      "as_ref"; step Guarded Pure_compute "blocked" ]
    ~literals:[ "invalid host"; "socks5-udp"; "SOCKS UDP blocked; proxy disabled (client={client}, host={host})"; "failed to read enabled state: {err}"; "proxy error"; "failed to evaluate method policy: {err}"; "SOCKS UDP blocked (client={client}, host={host}, reason={reason})"; "failed to evaluate UDP host: {err}" ]
    ~constants:[]
    ~control:[ Branch_match; Early_return ]
    ~body_lines:154 state

let group_count = 23
let all_plans state =
  [ run_http_proxy state ; run_http_proxy_with_std_listener state ; run_http_proxy_with_listener state ; http_proxy_service state ; http_connect_proxy state ; mitm_connect_tunnel state ; forward_connect_tunnel state ; http_plain_proxy state ; forward_request_credential_destinations state ; proxy_via_unix_socket state ; run_socks5 state ; run_socks5_with_std_listener state ; run_socks5_with_listener state ; socks5_proxy_service state ; handle_socks5_tcp state ; connect_opaque_tcp state ; poll_read state ; poll_write state ; poll_flush state ; poll_shutdown state ; extensions_mut state ; proxy_socks5_tcp state ; inspect_socks5_udp state ]

let group_complete state =
  group_is_complete group_count (all_plans state)
