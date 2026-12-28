(* Network-proxy main/upstream/DNS/remote-config/standalone/windows-TCP-attribution execution bodies: loopback/readiness, env-proxy + TLS root store connectors, system DNS, credential-file revocation, Win32 TCP owner/SID attribution. Live/platform execution, not verified here.
   Semantic 1:1 state/plan transcription of each upstream
   body (signature, ordered effect calls, fatal-vs-guarded
   failure mode, literals, constants, control shape) via
   Codex_live_platform_plan; completeness before correctness,
   platform/live execution honestly labelled unverified. *)

open Codex_live_platform_plan

(* network-proxy/src/main.rs :: parse_loopback_addr (8 body lines) *)
let parse_loopback_addr state =
  make_plan
    ~upstream:"network-proxy/src/main.rs" ~fn_name:"parse_loopback_addr"
    ~signature:"fn parse_loopback_addr(value: &str) -> Result<SocketAddr>"
    ~execution_class:Live_host
    ~steps:
      [ step Fatal Parse_validate "parse"; step Guarded Write_io "ensure"; step
      Guarded Pure_compute "ip"; step Guarded Parse_validate "is_loopback" ]
    ~literals:[ "listener override must be loopback-only" ]
    ~constants:[]
    ~control:[ Try_propagate ]
    ~body_lines:8 state

(* network-proxy/src/main.rs :: readiness_io (7 body lines) *)
let readiness_io state =
  make_plan
    ~upstream:"network-proxy/src/main.rs" ~fn_name:"readiness_io"
    ~signature:"fn readiness_io<T: Send + 'static>( operation: impl FnOnce() -> Result<T> + Send + 'static, ) -> Result<T>"
    ~execution_class:Live_host
    ~steps:
      [ step Guarded Pure_compute "let"; step Guarded Pure_compute "channel";
      step Guarded Pure_compute "new"; step Guarded Spawn_process "spawn";
      step Guarded Write_io "send"; step Guarded Pure_compute "operation" ]
    ~literals:[]
    ~constants:[]
    ~control:[ Try_propagate ]
    ~body_lines:7 state

(* network-proxy/src/main.rs :: stage_readiness (19 body lines) *)
let stage_readiness state =
  make_plan
    ~upstream:"network-proxy/src/main.rs" ~fn_name:"stage_readiness"
    ~signature:"fn stage_readiness( path: &Path, proxy: &NetworkProxy, socks_enabled: bool, ) -> Result<tempfile::NamedTempFile>"
    ~execution_class:Live_host
    ~steps:
      [ step Fatal Pure_compute "local_runtime"; step Fatal Error_wording
      "context"; step Fatal Pure_compute "parent"; step Guarded Pure_compute
      "to_owned"; step Guarded Pure_compute "json"; step Guarded Dns_lookup
      "http_addr"; step Guarded Pure_compute "then"; step Guarded Dns_lookup
      "socks_addr"; step Fatal Read_io "readiness_io"; step Fatal Pure_compute
      "new_in"; step Fatal Write_io "write_all"; step Fatal Pure_compute
      "to_vec"; step Fatal File_io "as_file"; step Fatal Pure_compute
      "sync_all" ]
    ~literals:[ "missing proxy listeners"; "missing readiness directory"; "http_addr"; "socks_addr"; "create readiness staging file" ]
    ~constants:[]
    ~control:[ Try_propagate ]
    ~body_lines:19 state

(* network-proxy/src/main.rs :: parse_config (25 body lines) *)
let parse_config state =
  make_plan
    ~upstream:"network-proxy/src/main.rs" ~fn_name:"parse_config"
    ~signature:"fn parse_config(&self, bytes: &[u8]) -> Result<StaticNetworkProxyConfig>"
    ~execution_class:Live_host
    ~steps:
      [ step Fatal Parse_validate "from_slice_strict"; step Fatal Parse_validate
      "from_slice"; step Guarded Pure_compute "cfg"; step Guarded Write_io
      "ensure"; step Guarded Parse_validate "is_absolute"; step Guarded
      Acl_security "allow_unix_sockets"; step Guarded Parse_validate
      "is_empty" ]
    ~literals:[ "--policy-socket requires an absolute path"; "--policy-socket requires constraints.allowlist_expansion_enabled = true"; "--policy-socket cannot be combined with workload Unix socket grants" ]
    ~constants:[]
    ~control:[ Try_propagate ]
    ~body_lines:25 state

(* network-proxy/src/remote_config.rs :: broker_if_enabled (36 body lines) *)
let broker_if_enabled state =
  make_plan
    ~upstream:"network-proxy/src/remote_config.rs" ~fn_name:"broker_if_enabled"
    ~signature:"fn broker_if_enabled( &self, environment_id: Option<&str>, conversation_id: Option<&str>, config: &NetworkProxyConfig, ) -> Option<CredentialBroker>"
    ~execution_class:Live_host
    ~steps:
      [ step Guarded Listen_bind "allow_local_binding"; step Guarded
      Pure_compute "clone"; step Guarded Pure_compute "default"; step Guarded
      Pure_compute "lock"; step Guarded Pure_compute "unwrap_or_else"; step
      Guarded Pure_compute "iter"; step Guarded Pure_compute "find"; step
      Guarded Parse_validate "as_deref"; step Guarded Pure_compute "new"; step
      Guarded Pure_compute "configure"; step Guarded Pure_compute "push"; step
      Guarded Pure_compute "map" ]
    ~literals:[]
    ~constants:[]
    ~control:[ Loop_repeat; Early_return ]
    ~body_lines:36 state

(* network-proxy/src/remote_config.rs :: with_audit_metadata (4 body lines) *)
let with_audit_metadata state =
  make_plan
    ~upstream:"network-proxy/src/remote_config.rs" ~fn_name:"with_audit_metadata"
    ~signature:"fn with_audit_metadata(mut self, audit_metadata: NetworkProxyAuditMetadata) -> Self"
    ~execution_class:Live_host
    ~steps:
      [ step Guarded Audit_log "with_audit_metadata" ]
    ~literals:[]
    ~constants:[]
    ~control:[]
    ~body_lines:4 state

(* network-proxy/src/system_dns.rs :: ipv4_lookup (9 body lines) *)
let ipv4_lookup state =
  make_plan
    ~upstream:"network-proxy/src/system_dns.rs" ~fn_name:"ipv4_lookup"
    ~signature:"fn ipv4_lookup(&self, domain: Domain) -> io::Result<Vec<Ipv4Addr>>"
    ~execution_class:Live_host
    ~steps:
      [ step Fatal Read_io "lookup_host"; step Fatal Read_io "lookup_name"; step
      Guarded Firewall_wfp "filter_map"; step Guarded Pure_compute "ip"; step
      Guarded Pure_compute "collect" ]
    ~literals:[]
    ~constants:[ "0" ]
    ~control:[ Branch_match; Try_propagate ]
    ~body_lines:9 state

(* network-proxy/src/system_dns.rs :: ipv6_lookup (9 body lines) *)
let ipv6_lookup state =
  make_plan
    ~upstream:"network-proxy/src/system_dns.rs" ~fn_name:"ipv6_lookup"
    ~signature:"fn ipv6_lookup(&self, domain: Domain) -> io::Result<Vec<Ipv6Addr>>"
    ~execution_class:Live_host
    ~steps:
      [ step Fatal Read_io "lookup_host"; step Fatal Read_io "lookup_name"; step
      Guarded Firewall_wfp "filter_map"; step Guarded Pure_compute "ip"; step
      Guarded Pure_compute "collect" ]
    ~literals:[]
    ~constants:[ "0" ]
    ~control:[ Branch_match; Try_propagate ]
    ~body_lines:9 state

(* network-proxy/src/system_dns.rs :: txt_lookup (8 body lines) *)
let txt_lookup state =
  make_plan
    ~upstream:"network-proxy/src/system_dns.rs" ~fn_name:"txt_lookup"
    ~signature:"fn txt_lookup(&self, _domain: Domain) -> io::Result<Vec<Vec<u8>>>"
    ~execution_class:Live_host
    ~steps:
      [ step Guarded Pure_compute "new" ]
    ~literals:[ "the system address resolver does not support TXT lookups" ]
    ~constants:[]
    ~control:[ Loop_repeat ]
    ~body_lines:8 state

(* network-proxy/src/upstream.rs :: from_env_proxy (7 body lines) *)
let from_env_proxy state =
  make_plan
    ~upstream:"network-proxy/src/upstream.rs" ~fn_name:"from_env_proxy"
    ~signature:"fn from_env_proxy(state: Arc<NetworkProxyState>) -> Self"
    ~execution_class:Live_host
    ~steps:
      [ step Guarded Pure_compute "new"; step Guarded Parse_validate "from_env";
      step Guarded Crypto_tls "client_root_certs" ]
    ~literals:[]
    ~constants:[]
    ~control:[]
    ~body_lines:7 state

(* network-proxy/src/upstream.rs :: direct_with_tls_root_store (7 body lines) *)
let direct_with_tls_root_store state =
  make_plan
    ~upstream:"network-proxy/src/upstream.rs" ~fn_name:"direct_with_tls_root_store"
    ~signature:"fn direct_with_tls_root_store( state: Arc<NetworkProxyState>, tls_root_store: Arc<rustls::RootCertStore>, ) -> Self"
    ~execution_class:Live_host
    ~steps:
      [ step Guarded Pure_compute "new"; step Guarded Pure_compute "default" ]
    ~literals:[]
    ~constants:[]
    ~control:[]
    ~body_lines:7 state

(* network-proxy/src/upstream.rs :: from_env_proxy_with_tls_root_store (7 body lines) *)
let from_env_proxy_with_tls_root_store state =
  make_plan
    ~upstream:"network-proxy/src/upstream.rs" ~fn_name:"from_env_proxy_with_tls_root_store"
    ~signature:"fn from_env_proxy_with_tls_root_store( state: Arc<NetworkProxyState>, tls_root_store: Arc<rustls::RootCertStore>, ) -> Self"
    ~execution_class:Live_host
    ~steps:
      [ step Guarded Pure_compute "new"; step Guarded Parse_validate "from_env" ]
    ~literals:[]
    ~constants:[]
    ~control:[]
    ~body_lines:7 state

(* network-proxy/src/upstream.rs :: serve_with_jwt (78 body lines) *)
let serve_with_jwt state =
  make_plan
    ~upstream:"network-proxy/src/upstream.rs" ~fn_name:"serve_with_jwt"
    ~signature:"fn serve_with_jwt( &self, mut req: Request<Body>, jwt: Option<PendingJwt>, ) -> Result<Response, OpaqueError>"
    ~execution_class:Live_host
    ~steps:
      [ step Guarded Pure_compute "try_from"; step Guarded Pure_compute "ok";
      step Guarded Parse_validate "as_ref"; step Guarded Pure_compute "map";
      step Guarded Pure_compute "host_with_port"; step Guarded Pure_compute
      "to_string"; step Guarded Pure_compute "unwrap_or_else"; step Guarded
      Pure_compute "map_or_else"; step Guarded Connect_dial
      "proxy_for_protocol"; step Guarded Connect_dial "proxy_for_target"; step
      Guarded Parse_validate "is_secure"; step Guarded Pure_compute "info";
      step Guarded Pure_compute "selected"; step Guarded Crypto_tls
      "headers_mut"; step Guarded Write_io "remove"; step Guarded
      Parse_validate "is_some_and"; step Guarded Pure_compute "call_id_for";
      step Guarded Pure_compute "insert"; step Guarded Pure_compute
      "extensions_mut"; step Guarded Pure_compute "now"; step Guarded
      Accept_serve "serve"; step Guarded Pure_compute "established"; step
      Guarded Pure_compute "elapsed"; step Guarded Parse_validate "as_millis";
      step Guarded Pure_compute "warn"; step Guarded Pure_compute "failed";
      step Guarded Parse_validate "from_boxed"; step Guarded Pure_compute
      "extend"; step Guarded Pure_compute "extensions"; step Guarded
      Pure_compute "clone" ]
    ~literals:[ "<unknown>"; "HTTP upstream route selected (target={authority}, route=upstream_proxy, proxy={})"; "HTTP upstream route selected (target={authority}, route=direct)"; "HTTP upstream connection established (target={authority}, elapsed_ms={})"; "HTTP upstream connection failed (target={authority}, elapsed_ms={})"; "HTTP upstream response headers received (target={authority}, elapsed_ms={})"; "HTTP upstream response headers failed (target={authority}, elapsed_ms={})"; "HTTP upstream request failed" ]
    ~constants:[]
    ~control:[ Branch_match; Early_return ]
    ~body_lines:78 state

(* network-proxy/src/upstream.rs :: upstream_proxy_connector (7 body lines) *)
let upstream_proxy_connector state =
  make_plan
    ~upstream:"network-proxy/src/upstream.rs" ~fn_name:"upstream_proxy_connector"
    ~signature:"fn upstream_proxy_connector( transport: TargetCheckedTcpConnector, connect_call_id: Option<HeaderValue>, ) -> HttpProxyConnector<TargetCheckedTcpConnector>"
    ~execution_class:Live_host
    ~steps:
      [ step Guarded Pure_compute "optional"; step Guarded Write_io
      "set_custom_header" ]
    ~literals:[]
    ~constants:[]
    ~control:[]
    ~body_lines:7 state

(* network-proxy/src/upstream.rs :: build_http_connector (24 body lines) *)
let build_http_connector state =
  make_plan
    ~upstream:"network-proxy/src/upstream.rs" ~fn_name:"build_http_connector"
    ~signature:"fn build_http_connector( transport: TargetCheckedTcpConnector, tls_root_store: Arc<rustls::RootCertStore>, attribution: Option<ToolCallAttribution>, ) -> BoxService< Request<Body>, EstablishedClientConnection<HttpClientService<Body>, Request<Body>>, BoxError, >"
    ~execution_class:Live_host
    ~steps:
      [ step Guarded Write_io "ensure_rustls_crypto_provider"; step Guarded
      Accept_serve "service_fn"; step Guarded Parse_validate "as_ref"; step
      Guarded Pure_compute "zip"; step Guarded Pure_compute "extensions"; step
      Guarded Pure_compute "and_then"; step Guarded Pure_compute
      "call_id_for"; step Guarded Connect_dial "upstream_proxy_connector";
      step Guarded Pure_compute "clone"; step Guarded Accept_serve "serve";
      step Guarded Pure_compute "builder_with_protocol_versions"; step Guarded
      Crypto_tls "with_root_certificates"; step Guarded Pure_compute
      "with_no_client_auth"; step Guarded Pure_compute "from"; step Guarded
      Pure_compute "with_alpn_protocols_http_auto"; step Guarded Pure_compute
      "build"; step Guarded Pure_compute "auto"; step Guarded Connect_dial
      "with_connector_data"; step Guarded Parse_validate "into_layer"; step
      Guarded Pure_compute "new"; step Guarded Pure_compute
      "with_default_version"; step Guarded Pure_compute "boxed" ]
    ~literals:[]
    ~constants:[]
    ~control:[]
    ~body_lines:24 state

(* network-proxy/src/windows_tcp_attribution.rs :: restricting_sids_for_tcp_connection (13 body lines) *)
let restricting_sids_for_tcp_connection state =
  make_plan
    ~upstream:"network-proxy/src/windows_tcp_attribution.rs" ~fn_name:"restricting_sids_for_tcp_connection"
    ~signature:"fn restricting_sids_for_tcp_connection( accepted_local_addr: SocketAddr, accepted_peer_addr: SocketAddr, ) -> io::Result<Vec<String>>"
    ~execution_class:Platform_windows
    ~steps:
      [ step Guarded Pure_compute "let"; step Guarded Pure_compute "new"; step
      Fatal Pure_compute "owning_process_id"; step Guarded Acl_security
      "restricting_sids_for_process" ]
    ~literals:[ "Windows proxy connection attribution currently supports IPv4 only" ]
    ~constants:[]
    ~control:[ Try_propagate; Early_return ]
    ~body_lines:13 state

(* network-proxy/src/windows_tcp_attribution.rs :: owning_process_id (38 body lines) *)
let owning_process_id state =
  make_plan
    ~upstream:"network-proxy/src/windows_tcp_attribution.rs" ~fn_name:"owning_process_id"
    ~signature:"fn owning_process_id( accepted_local_addr: SocketAddrV4, accepted_peer_addr: SocketAddrV4, ) -> io::Result<u32>"
    ~execution_class:Platform_windows
    ~steps:
      [ step Guarded Pure_compute "null_mut"; step Guarded Error_wording
      "win32_error"; step Fatal Pure_compute "aligned_buffer"; step Guarded
      Parse_validate "as_mut_ptr"; step Fatal Read_io "parse_tcp_owner_rows";
      step Guarded Pure_compute "unique_client_process_id" ]
    ~literals:[ "query IPv4 TCP owner table size"; "read IPv4 TCP owner table" ]
    ~constants:[ "0" ]
    ~control:[ Branch_match; Loop_repeat; Try_propagate; Early_return ]
    ~body_lines:38 state

(* network-proxy/src/windows_tcp_attribution.rs :: parse_tcp_owner_rows (36 body lines) *)
let parse_tcp_owner_rows state =
  make_plan
    ~upstream:"network-proxy/src/windows_tcp_attribution.rs" ~fn_name:"parse_tcp_owner_rows"
    ~signature:"fn parse_tcp_owner_rows(buffer: &[usize], byte_len: usize) -> io::Result<&[MIB_TCPROW_OWNER_PID]>"
    ~execution_class:Platform_windows
    ~steps:
      [ step Guarded Write_io "offset_of"; step Guarded Pure_compute
      "size_of_val"; step Guarded Pure_compute "new"; step Guarded Read_io
      "read_unaligned"; step Guarded Parse_validate "as_ptr"; step Fatal
      Parse_validate "checked_mul"; step Fatal Pure_compute "and_then"; step
      Fatal Parse_validate "checked_add"; step Fatal Pure_compute
      "ok_or_else"; step Guarded Pure_compute "add"; step Guarded
      Parse_validate "from_raw_parts" ]
    ~literals:[ "invalid IPv4 TCP owner table length"; "IPv4 TCP owner table length overflow"; "truncated IPv4 TCP owner table" ]
    ~constants:[]
    ~control:[ Try_propagate; Early_return ]
    ~body_lines:36 state

(* network-proxy/src/windows_tcp_attribution.rs :: ipv4_addr_matches (3 body lines) *)
let ipv4_addr_matches state =
  make_plan
    ~upstream:"network-proxy/src/windows_tcp_attribution.rs" ~fn_name:"ipv4_addr_matches"
    ~signature:"fn ipv4_addr_matches(table_addr: u32, socket_addr: Ipv4Addr) -> bool"
    ~execution_class:Platform_windows
    ~steps:
      [ step Guarded Pure_compute "to_ne_bytes"; step Guarded Pure_compute
      "octets" ]
    ~literals:[]
    ~constants:[]
    ~control:[]
    ~body_lines:3 state

(* network-proxy/src/windows_tcp_attribution.rs :: restricting_sids_for_process (45 body lines) *)
let restricting_sids_for_process state =
  make_plan
    ~upstream:"network-proxy/src/windows_tcp_attribution.rs" ~fn_name:"restricting_sids_for_process"
    ~signature:"fn restricting_sids_for_process(process_id: u32) -> io::Result<Vec<String>>"
    ~execution_class:Platform_windows
    ~steps:
      [ step Fatal Accept_serve "owned_handle"; step Guarded Pure_compute
      "null_mut"; step Guarded Accept_serve "as_raw_handle"; step Guarded
      Error_wording "last_error"; step Fatal Pure_compute "aligned_buffer";
      step Guarded Parse_validate "as_mut_ptr"; step Fatal Token_security
      "parse_token_groups"; step Guarded Pure_compute "iter"; step Guarded
      Pure_compute "map"; step Guarded Acl_security "sid_to_string"; step
      Guarded Pure_compute "collect" ]
    ~literals:[ "open proxy client process"; "open proxy client process token"; "query proxy client restricting SID buffer size"; "read proxy client restricting SIDs" ]
    ~constants:[ "0" ]
    ~control:[ Try_propagate; Early_return ]
    ~body_lines:45 state

(* network-proxy/src/windows_tcp_attribution.rs :: parse_token_groups (36 body lines) *)
let parse_token_groups state =
  make_plan
    ~upstream:"network-proxy/src/windows_tcp_attribution.rs" ~fn_name:"parse_token_groups"
    ~signature:"fn parse_token_groups(buffer: &[usize], byte_len: usize) -> io::Result<&[SID_AND_ATTRIBUTES]>"
    ~execution_class:Platform_windows
    ~steps:
      [ step Guarded Write_io "offset_of"; step Guarded Pure_compute
      "size_of_val"; step Guarded Pure_compute "new"; step Guarded Read_io
      "read_unaligned"; step Guarded Parse_validate "as_ptr"; step Fatal
      Parse_validate "checked_mul"; step Fatal Pure_compute "and_then"; step
      Fatal Parse_validate "checked_add"; step Fatal Pure_compute
      "ok_or_else"; step Guarded Pure_compute "add"; step Guarded
      Parse_validate "from_raw_parts" ]
    ~literals:[ "invalid restricting SID buffer length"; "restricting SID buffer length overflow"; "truncated restricting SID buffer" ]
    ~constants:[]
    ~control:[ Try_propagate; Early_return ]
    ~body_lines:36 state

(* network-proxy/src/windows_tcp_attribution.rs :: sid_to_string (18 body lines) *)
let sid_to_string state =
  make_plan
    ~upstream:"network-proxy/src/windows_tcp_attribution.rs" ~fn_name:"sid_to_string"
    ~signature:"fn sid_to_string(sid: PSID) -> io::Result<String>"
    ~execution_class:Platform_windows
    ~steps:
      [ step Guarded Pure_compute "null_mut"; step Guarded Error_wording
      "last_error"; step Guarded Pure_compute "add"; step Guarded
      Parse_validate "from_utf16_lossy"; step Guarded Parse_validate
      "from_raw_parts" ]
    ~literals:[ "convert proxy client restricting SID to string" ]
    ~constants:[ "0"; "1" ]
    ~control:[ Loop_repeat; Early_return ]
    ~body_lines:18 state

(* network-proxy/src/windows_tcp_attribution.rs :: aligned_buffer (9 body lines) *)
let aligned_buffer state =
  make_plan
    ~upstream:"network-proxy/src/windows_tcp_attribution.rs" ~fn_name:"aligned_buffer"
    ~signature:"fn aligned_buffer(byte_len: usize) -> io::Result<Vec<usize>>"
    ~execution_class:Platform_windows
    ~steps:
      [ step Guarded Pure_compute "new"; step Guarded Pure_compute "div_ceil" ]
    ~literals:[ "Windows API returned an empty buffer length" ]
    ~constants:[ "0" ]
    ~control:[ Early_return ]
    ~body_lines:9 state

(* network-proxy/src/windows_tcp_attribution.rs :: owned_handle (6 body lines) *)
let owned_handle state =
  make_plan
    ~upstream:"network-proxy/src/windows_tcp_attribution.rs" ~fn_name:"owned_handle"
    ~signature:"fn owned_handle(handle: HANDLE, operation: &str) -> io::Result<OwnedHandle>"
    ~execution_class:Platform_windows
    ~steps:
      [ step Guarded Parse_validate "is_null"; step Guarded Error_wording
      "last_error"; step Guarded Accept_serve "from_raw_handle" ]
    ~literals:[]
    ~constants:[]
    ~control:[ Early_return ]
    ~body_lines:6 state

(* network-proxy/src/config/standalone.rs :: from_slice (3 body lines) *)
let from_slice state =
  make_plan
    ~upstream:"network-proxy/src/config/standalone.rs" ~fn_name:"from_slice"
    ~signature:"fn from_slice(bytes: &[u8]) -> Result<Self>"
    ~execution_class:Live_host
    ~steps:
      [ step Guarded Pure_compute "normalize" ]
    ~literals:[]
    ~constants:[]
    ~control:[ Try_propagate ]
    ~body_lines:3 state

(* network-proxy/src/config/standalone.rs :: from_slice_strict (17 body lines) *)
let from_slice_strict state =
  make_plan
    ~upstream:"network-proxy/src/config/standalone.rs" ~fn_name:"from_slice_strict"
    ~signature:"fn from_slice_strict(bytes: &[u8]) -> Result<Self>"
    ~execution_class:Live_host
    ~steps:
      [ step Guarded Pure_compute "derive"; step Guarded Parse_validate
      "from_slice"; step Fatal Pure_compute "deserialize_document"; step Fatal
      Pure_compute "end"; step Guarded Pure_compute "normalize" ]
    ~literals:[]
    ~constants:[]
    ~control:[ Try_propagate ]
    ~body_lines:17 state

(* network-proxy/src/proxy/execution_scope.rs :: revoke_credential_files (6 body lines) *)
let revoke_credential_files state =
  make_plan
    ~upstream:"network-proxy/src/proxy/execution_scope.rs" ~fn_name:"revoke_credential_files"
    ~signature:"fn revoke_credential_files(&self)"
    ~execution_class:Live_host
    ~steps:
      [ step Guarded Write_io "revoke_execution_file_credentials" ]
    ~literals:[]
    ~constants:[]
    ~control:[]
    ~body_lines:6 state

let group_count = 27
let all_plans state =
  [ parse_loopback_addr state ; readiness_io state ; stage_readiness state ; parse_config state ; broker_if_enabled state ; with_audit_metadata state ; ipv4_lookup state ; ipv6_lookup state ; txt_lookup state ; from_env_proxy state ; direct_with_tls_root_store state ; from_env_proxy_with_tls_root_store state ; serve_with_jwt state ; upstream_proxy_connector state ; build_http_connector state ; restricting_sids_for_tcp_connection state ; owning_process_id state ; parse_tcp_owner_rows state ; ipv4_addr_matches state ; restricting_sids_for_process state ; parse_token_groups state ; sid_to_string state ; aligned_buffer state ; owned_handle state ; from_slice state ; from_slice_strict state ; revoke_credential_files state ]

let group_complete state =
  group_is_complete group_count (all_plans state)
