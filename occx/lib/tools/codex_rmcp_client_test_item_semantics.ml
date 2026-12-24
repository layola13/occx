(* Completeness deepening round 18 (2026-12-25, tools
   line): remaining named surface is 0, so this round
   opens the next shallow layer -- non-fn items
   (struct/enum/trait/const/static/type/union/
   macro_rules) at any indent.  Masked census over the
   18 owning crates (upstream 52baeae; registry/selftest/
   named-surface text excluded; CamelCase, acronym-aware
   snake_case and lower-case tokens all checked) finds
   2,065 occurrences, 209 absent from occx/lib/tools
   body text: struct 122, const 72, enum 8, type 5,
   static 2, trait/union/macro_rules 0 absent.  All but
   two are test/bin/test-support items the earlier
   non-test type rounds excluded; the exceptions are
   rmcp-client production private InitializeMode and
   ReadySession.  This module bodies the rmcp-client (including its test-server bins and the two production private items InitializeMode/ReadySession in rmcp_client.rs)
   share (121 occurrences) semantic 1:1: each item is a
   real binding returning its kind, source, visibility,
   attributes, declaration header and ordered members
   (struct fields / enum variants, field attributes
   inline) with upstream text verbatim, whitespace
   outside string literals collapsed; const/static/type
   headers carry the full type and initializer/alias
   verbatim.  Host effects stay with the caller via
   [run]'s check callback.  ococ overlap: registered
   only, no replacement. *)

type item_kind = Struct | Enum | Trait | Const | Static | Type_alias
type item = {
  name : string; source : string; kind : item_kind;
  visibility : string; attributes : string list;
  header : string; members : string list; }
let bodied_occurrences = 121
let run ~check item = check item
let count_kind kind items =
  List.length (List.filter (fun i -> i.kind = kind) items)
let items_of_kind kind items =
  List.filter (fun i -> i.kind = kind) items
let find name items =
  List.filter (fun i -> i.name = name) items
let has_member item member = List.mem member item.members
let is_unit_struct item =
  item.kind = Struct && item.members = []
  && not (String.contains item.header '(')
let is_tuple_struct item =
  item.kind = Struct && item.members = []
  && String.contains item.header '('


module RmcpClientSrcAuthStatus = struct
  let recording_http_client () : item =
    { name = "RecordingHttpClient"; source = "rmcp-client/src/auth_status.rs";
      kind = Struct; visibility = "";
      attributes = ["#[derive(Default)]"];
      header = "struct RecordingHttpClient";
      members = ["headers: Mutex<Option<Vec<(String, String)>>>"; "redirect_policy: Mutex<Option<HttpRedirectPolicy>>"; "timeout_ms: Mutex<Option<Option<u64>>>"] }
  let env_var_guard () : item =
    { name = "EnvVarGuard"; source = "rmcp-client/src/auth_status.rs";
      kind = Struct; visibility = "";
      attributes = [];
      header = "struct EnvVarGuard";
      members = ["key: String"; "original: Option<OsString>"] }
end

module RmcpClientSrcBinRmcpTestServer = struct
  let test_tool_server () : item =
    { name = "TestToolServer"; source = "rmcp-client/src/bin/rmcp_test_server.rs";
      kind = Struct; visibility = "";
      attributes = ["#[derive(Clone)]"];
      header = "struct TestToolServer";
      members = ["tools: Arc<Vec<Tool>>"] }
  let echo_args () : item =
    { name = "EchoArgs"; source = "rmcp-client/src/bin/rmcp_test_server.rs";
      kind = Struct; visibility = "";
      attributes = ["#[derive(Deserialize)]"];
      header = "struct EchoArgs";
      members = ["message: String"; "env_var: Option<String>"] }
end

module RmcpClientSrcBinTestMcp2026StdioServer = struct
  let max_message_bytes () : item =
    { name = "MAX_MESSAGE_BYTES"; source = "rmcp-client/src/bin/test_mcp_2026_stdio_server.rs";
      kind = Const; visibility = "";
      attributes = [];
      header = "const MAX_MESSAGE_BYTES: usize = 8 * 1024 * 1024;";
      members = [] }
end

module RmcpClientSrcBinTestStdioServer = struct
  let test_tool_server () : item =
    { name = "TestToolServer"; source = "rmcp-client/src/bin/test_stdio_server.rs";
      kind = Struct; visibility = "";
      attributes = ["#[derive(Clone)]"];
      header = "struct TestToolServer";
      members = ["tools: Arc<Vec<Tool>>"; "resources: Arc<Vec<Resource>>"; "resource_templates: Arc<Vec<ResourceTemplate>>"; "tools_discovered: Arc<AtomicBool>"; "invalidated_listing: Arc<AtomicBool>"] }
  let statusline_record () : item =
    { name = "STATUSLINE_RECORD"; source = "rmcp-client/src/bin/test_stdio_server.rs";
      kind = Const; visibility = "";
      attributes = [];
      header = "const STATUSLINE_RECORD: &str = \"MCP_TEST_STATUSLINE_RECORD\";";
      members = [] }
  let statusline_uri () : item =
    { name = "STATUSLINE_URI"; source = "rmcp-client/src/bin/test_stdio_server.rs";
      kind = Const; visibility = "";
      attributes = [];
      header = "const STATUSLINE_URI: &str = \"ui://fixture/footer\";";
      members = [] }
  let memo_uri () : item =
    { name = "MEMO_URI"; source = "rmcp-client/src/bin/test_stdio_server.rs";
      kind = Const; visibility = "";
      attributes = [];
      header = "const MEMO_URI: &str = \"memo://codex/example-note\";";
      members = [] }
  let memo_content () : item =
    { name = "MEMO_CONTENT"; source = "rmcp-client/src/bin/test_stdio_server.rs";
      kind = Const; visibility = "";
      attributes = [];
      header = "const MEMO_CONTENT: &str = \"This is a sample MCP resource served by the rmcp test server.\";";
      members = [] }
  let sandbox_state_capability () : item =
    { name = "SANDBOX_STATE_CAPABILITY"; source = "rmcp-client/src/bin/test_stdio_server.rs";
      kind = Const; visibility = "";
      attributes = [];
      header = "const SANDBOX_STATE_CAPABILITY: &str = \"codex/sandbox-state\";";
      members = [] }
  let small_png_base64 () : item =
    { name = "SMALL_PNG_BASE64"; source = "rmcp-client/src/bin/test_stdio_server.rs";
      kind = Const; visibility = "";
      attributes = [];
      header = "const SMALL_PNG_BASE64: &str = \"iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR4nGP4z8DwHwAFAAH/iZk9HQAAAABJRU5ErkJggg==\";";
      members = [] }
  let app_only_cwd_marker_file_env () : item =
    { name = "APP_ONLY_CWD_MARKER_FILE_ENV"; source = "rmcp-client/src/bin/test_stdio_server.rs";
      kind = Const; visibility = "";
      attributes = [];
      header = "const APP_ONLY_CWD_MARKER_FILE_ENV: &str = \"MCP_TEST_APP_ONLY_CWD_MARKER_FILE\";";
      members = [] }
  let dynamic_server_metadata_env () : item =
    { name = "DYNAMIC_SERVER_METADATA_ENV"; source = "rmcp-client/src/bin/test_stdio_server.rs";
      kind = Const; visibility = "";
      attributes = [];
      header = "const DYNAMIC_SERVER_METADATA_ENV: &str = \"MCP_TEST_DYNAMIC_SERVER_METADATA\";";
      members = [] }
  let initialize_barrier_file_env () : item =
    { name = "INITIALIZE_BARRIER_FILE_ENV"; source = "rmcp-client/src/bin/test_stdio_server.rs";
      kind = Const; visibility = "";
      attributes = [];
      header = "const INITIALIZE_BARRIER_FILE_ENV: &str = \"MCP_TEST_INITIALIZE_BARRIER_FILE\";";
      members = [] }
  let server_instructions_env () : item =
    { name = "SERVER_INSTRUCTIONS_ENV"; source = "rmcp-client/src/bin/test_stdio_server.rs";
      kind = Const; visibility = "";
      attributes = [];
      header = "const SERVER_INSTRUCTIONS_ENV: &str = \"MCP_TEST_SERVER_INSTRUCTIONS\";";
      members = [] }
  let lease_events_file_env () : item =
    { name = "LEASE_EVENTS_FILE_ENV"; source = "rmcp-client/src/bin/test_stdio_server.rs";
      kind = Const; visibility = "";
      attributes = [];
      header = "const LEASE_EVENTS_FILE_ENV: &str = \"MCP_TEST_LEASE_EVENTS_FILE\";";
      members = [] }
  let echo_args () : item =
    { name = "EchoArgs"; source = "rmcp-client/src/bin/test_stdio_server.rs";
      kind = Struct; visibility = "";
      attributes = ["#[derive(Deserialize)]"];
      header = "struct EchoArgs";
      members = ["message: String"; "env_var: Option<String>"] }
  let js_args () : item =
    { name = "JsArgs"; source = "rmcp-client/src/bin/test_stdio_server.rs";
      kind = Struct; visibility = "";
      attributes = ["#[derive(Deserialize)]"];
      header = "struct JsArgs";
      members = ["code: String"] }
  let sync_barriers () : item =
    { name = "SYNC_BARRIERS"; source = "rmcp-client/src/bin/test_stdio_server.rs";
      kind = Static; visibility = "";
      attributes = [];
      header = "static SYNC_BARRIERS: OnceLock<tokio::sync::Mutex<HashMap<String, SyncBarrierState>>> = OnceLock::new();";
      members = [] }
  let sync_barrier_state () : item =
    { name = "SyncBarrierState"; source = "rmcp-client/src/bin/test_stdio_server.rs";
      kind = Struct; visibility = "";
      attributes = [];
      header = "struct SyncBarrierState";
      members = ["barrier: Arc<Barrier>"; "participants: usize"] }
  let sync_barrier_args () : item =
    { name = "SyncBarrierArgs"; source = "rmcp-client/src/bin/test_stdio_server.rs";
      kind = Struct; visibility = "";
      attributes = ["#[derive(Debug, Deserialize)]"];
      header = "struct SyncBarrierArgs";
      members = ["id: String"; "participants: usize"; "#[serde(default = \"default_sync_timeout_ms\")] timeout_ms: u64"] }
  let sync_args () : item =
    { name = "SyncArgs"; source = "rmcp-client/src/bin/test_stdio_server.rs";
      kind = Struct; visibility = "";
      attributes = ["#[derive(Debug, Deserialize)]"];
      header = "struct SyncArgs";
      members = ["#[serde(default)] sleep_before_ms: Option<u64>"; "#[serde(default)] sleep_after_ms: Option<u64>"; "#[serde(default)] barrier: Option<SyncBarrierArgs>"] }
  let image_scenario_args () : item =
    { name = "ImageScenarioArgs"; source = "rmcp-client/src/bin/test_stdio_server.rs";
      kind = Struct; visibility = "";
      attributes = ["#[derive(Deserialize, Debug)]"];
      header = "struct ImageScenarioArgs";
      members = ["scenario: ImageScenario"; "#[serde(default)] caption: Option<String>"; "#[serde(default)] data_url: Option<String>"] }
  let create_breakaway_from_job () : item =
    { name = "CREATE_BREAKAWAY_FROM_JOB"; source = "rmcp-client/src/bin/test_stdio_server.rs";
      kind = Const; visibility = "";
      attributes = [];
      header = "const CREATE_BREAKAWAY_FROM_JOB: u32 = 0x0100_0000;";
      members = [] }
  let error_access_denied () : item =
    { name = "ERROR_ACCESS_DENIED"; source = "rmcp-client/src/bin/test_stdio_server.rs";
      kind = Const; visibility = "";
      attributes = [];
      header = "const ERROR_ACCESS_DENIED: i32 = 5;";
      members = [] }
end

module RmcpClientSrcBinTestStreamableHttpServer = struct
  let test_tool_server () : item =
    { name = "TestToolServer"; source = "rmcp-client/src/bin/test_streamable_http_server.rs";
      kind = Struct; visibility = "";
      attributes = ["#[derive(Clone)]"];
      header = "struct TestToolServer";
      members = ["tools: Arc<Vec<Tool>>"; "resources: Arc<Vec<Resource>>"; "resource_templates: Arc<Vec<ResourceTemplate>>"] }
  let memo_uri () : item =
    { name = "MEMO_URI"; source = "rmcp-client/src/bin/test_streamable_http_server.rs";
      kind = Const; visibility = "";
      attributes = [];
      header = "const MEMO_URI: &str = \"memo://codex/example-note\";";
      members = [] }
  let memo_content () : item =
    { name = "MEMO_CONTENT"; source = "rmcp-client/src/bin/test_streamable_http_server.rs";
      kind = Const; visibility = "";
      attributes = [];
      header = "const MEMO_CONTENT: &str = \"This is a sample MCP resource served by the rmcp test server.\";";
      members = [] }
  let mcp_session_id_header () : item =
    { name = "MCP_SESSION_ID_HEADER"; source = "rmcp-client/src/bin/test_streamable_http_server.rs";
      kind = Const; visibility = "";
      attributes = [];
      header = "const MCP_SESSION_ID_HEADER: &str = \"mcp-session-id\";";
      members = [] }
  let max_mcp_post_body_bytes () : item =
    { name = "MAX_MCP_POST_BODY_BYTES"; source = "rmcp-client/src/bin/test_streamable_http_server.rs";
      kind = Const; visibility = "";
      attributes = [];
      header = "const MAX_MCP_POST_BODY_BYTES: usize = 1024 * 1024;";
      members = [] }
  let post_failure_state () : item =
    { name = "PostFailureState"; source = "rmcp-client/src/bin/test_streamable_http_server.rs";
      kind = Struct; visibility = "";
      attributes = ["#[derive(Clone, Default)]"];
      header = "struct PostFailureState";
      members = ["armed_failure: Arc<Mutex<Option<ArmedFailure>>>"] }
  let armed_failure_target () : item =
    { name = "ArmedFailureTarget"; source = "rmcp-client/src/bin/test_streamable_http_server.rs";
      kind = Enum; visibility = "";
      attributes = ["#[derive(Clone, Copy, Debug)]"];
      header = "enum ArmedFailureTarget";
      members = ["Initialize"; "InitializedNotification"; "Session"] }
  let armed_failure () : item =
    { name = "ArmedFailure"; source = "rmcp-client/src/bin/test_streamable_http_server.rs";
      kind = Struct; visibility = "";
      attributes = ["#[derive(Clone, Debug)]"];
      header = "struct ArmedFailure";
      members = ["target: ArmedFailureTarget"; "status: StatusCode"; "remaining: usize"; "www_authenticate_headers: Vec<HeaderValue>"; "content_type: Option<HeaderValue>"; "body: Option<String>"] }
  let arm_session_post_failure_request () : item =
    { name = "ArmSessionPostFailureRequest"; source = "rmcp-client/src/bin/test_streamable_http_server.rs";
      kind = Struct; visibility = "";
      attributes = ["#[derive(Debug, Deserialize)]"];
      header = "struct ArmSessionPostFailureRequest";
      members = ["status: u16"; "remaining: usize"; "#[serde(default)] www_authenticate_headers: Vec<String>"; "content_type: Option<String>"; "body: Option<String>"] }
  let echo_args () : item =
    { name = "EchoArgs"; source = "rmcp-client/src/bin/test_streamable_http_server.rs";
      kind = Struct; visibility = "";
      attributes = ["#[derive(Deserialize)]"];
      header = "struct EchoArgs";
      members = ["message: String"; "#[allow(dead_code)] env_var: Option<String>"] }
  let max_bind_retries () : item =
    { name = "MAX_BIND_RETRIES"; source = "rmcp-client/src/bin/test_streamable_http_server.rs";
      kind = Const; visibility = "";
      attributes = [];
      header = "const MAX_BIND_RETRIES: u32 = 20;";
      members = [] }
  let bind_retry_delay () : item =
    { name = "BIND_RETRY_DELAY"; source = "rmcp-client/src/bin/test_streamable_http_server.rs";
      kind = Const; visibility = "";
      attributes = [];
      header = "const BIND_RETRY_DELAY: Duration = Duration::from_millis(50);";
      members = [] }
end

module RmcpClientSrcEmaHttpClientRegressionTests = struct
  let request_mode () : item =
    { name = "RequestMode"; source = "rmcp-client/src/ema_http_client_regression_tests.rs";
      kind = Enum; visibility = "";
      attributes = ["#[derive(Clone, Copy)]"];
      header = "enum RequestMode";
      members = ["Buffered"; "Streaming"] }
  let pending_request () : item =
    { name = "PendingRequest"; source = "rmcp-client/src/ema_http_client_regression_tests.rs";
      kind = Struct; visibility = "";
      attributes = ["#[derive(Debug)]"];
      header = "struct PendingRequest";
      members = ["params: HttpRequestParams"; "response: oneshot::Sender<u16>"] }
end

module RmcpClientSrcEmaHttpClientTests = struct
  let credential_gate () : item =
    { name = "CredentialGate"; source = "rmcp-client/src/ema_http_client_tests.rs";
      kind = Struct; visibility = "";
      attributes = [];
      header = "struct CredentialGate";
      members = ["entered: tokio::sync::oneshot::Sender<()>"; "release: tokio::sync::oneshot::Receiver<()>"] }
  let credential_lease () : item =
    { name = "CredentialLease"; source = "rmcp-client/src/ema_http_client_tests.rs";
      kind = Struct; visibility = "";
      attributes = [];
      header = "struct CredentialLease";
      members = ["source: Arc<Source>"; "_lock: Option<RefreshCredentialLock>"] }
end

module RmcpClientSrcEnterpriseOauthLoginTests = struct
  let test_keyring () : item =
    { name = "TestKeyring"; source = "rmcp-client/src/enterprise_oauth_login_tests.rs";
      kind = Struct; visibility = "";
      attributes = ["#[derive(Clone, Default)]"];
      header = "struct TestKeyring";
      members = ["values: Arc<Mutex<HashMap<String, Arc<MockCredential>>>>"; "fail: Arc<AtomicBool>"; "accesses: Arc<AtomicUsize>"] }
  let test_credential () : item =
    { name = "TestCredential"; source = "rmcp-client/src/enterprise_oauth_login_tests.rs";
      kind = Struct; visibility = "";
      attributes = [];
      header = "struct TestCredential(Arc<MockCredential>);";
      members = [] }
end

module RmcpClientSrcEnterpriseOauthLogoutTests = struct
  let logout_issuer () : item =
    { name = "LOGOUT_ISSUER"; source = "rmcp-client/src/enterprise_oauth_logout_tests.rs";
      kind = Const; visibility = "";
      attributes = [];
      header = "const LOGOUT_ISSUER: &str = \"CODEX_ENTERPRISE_LOGOUT_TEST_ISSUER\";";
      members = [] }
  let replace_credential () : item =
    { name = "REPLACE_CREDENTIAL"; source = "rmcp-client/src/enterprise_oauth_logout_tests.rs";
      kind = Const; visibility = "";
      attributes = [];
      header = "const REPLACE_CREDENTIAL: &str = \"CODEX_ENTERPRISE_LOGOUT_TEST_REPLACE\";";
      members = [] }
  let paused_setup_http_client () : item =
    { name = "PausedSetupHttpClient"; source = "rmcp-client/src/enterprise_oauth_logout_tests.rs";
      kind = Struct; visibility = "";
      attributes = [];
      header = "struct PausedSetupHttpClient";
      members = ["inner: Arc<dyn HttpClient>"; "should_pause: AtomicBool"; "entered: Notify"; "release: Notify"] }
  let file_credential () : item =
    { name = "FileCredential"; source = "rmcp-client/src/enterprise_oauth_logout_tests.rs";
      kind = Struct; visibility = "";
      attributes = [];
      header = "struct FileCredential(PathBuf);";
      members = [] }
end

module RmcpClientSrcExecutorProcessTransportTests = struct
  let blocking_first_write_process () : item =
    { name = "BlockingFirstWriteProcess"; source = "rmcp-client/src/executor_process_transport_tests.rs";
      kind = Struct; visibility = "";
      attributes = [];
      header = "struct BlockingFirstWriteProcess";
      members = ["process_id: ProcessId"; "writes: StdMutex<Vec<Vec<u8>>>"; "release_first_write: AtomicBool"] }
  let retained_read_process () : item =
    { name = "RetainedReadProcess"; source = "rmcp-client/src/executor_process_transport_tests.rs";
      kind = Struct; visibility = "";
      attributes = [];
      header = "struct RetainedReadProcess";
      members = ["process_id: ProcessId"; "response: ReadResponse"] }
end

module RmcpClientSrcHttpClientAdapterTests = struct
  let async_request_auth () : item =
    { name = "AsyncRequestAuth"; source = "rmcp-client/src/http_client_adapter_tests.rs";
      kind = Struct; visibility = "";
      attributes = [];
      header = "struct AsyncRequestAuth";
      members = ["requests: std::sync::atomic::AtomicUsize"] }
  let selected_request_auth () : item =
    { name = "SelectedRequestAuth"; source = "rmcp-client/src/http_client_adapter_tests.rs";
      kind = Struct; visibility = "";
      attributes = [];
      header = "struct SelectedRequestAuth(usize);";
      members = [] }
  let recovery_handshake () : item =
    { name = "RecoveryHandshake"; source = "rmcp-client/src/http_client_adapter_tests.rs";
      kind = Enum; visibility = "";
      attributes = ["#[derive(Clone, Copy, Default, PartialEq, Eq)]"];
      header = "enum RecoveryHandshake";
      members = ["#[default] Json"; "DelayedInitialize"; "DelayedInitialized"; "InitializedFailure"; "InitializedSse"; "StalledInitializeJson"; "StalledInitializeSse"; "HealthyInitializeSse"] }
  let reply404_fixture_config () : item =
    { name = "Reply404FixtureConfig"; source = "rmcp-client/src/http_client_adapter_tests.rs";
      kind = Struct; visibility = "";
      attributes = ["#[derive(Clone, Copy, Default)]"];
      header = "struct Reply404FixtureConfig";
      members = ["handshake: RecoveryHandshake"; "protocol_mode: crate::McpProtocolMode"; "saturated_queue: bool"; "expire_replacement: bool"] }
  let flood_gate_http_client () : item =
    { name = "FloodGateHttpClient"; source = "rmcp-client/src/http_client_adapter_tests.rs";
      kind = Struct; visibility = "";
      attributes = [];
      header = "struct FloodGateHttpClient";
      members = ["inner: codex_exec_server::RouteAwareHttpClient"; "started: tokio::sync::Notify"; "release: tokio_util::sync::CancellationToken"; "expiry_started: tokio::sync::Notify"; "expiry_release: tokio_util::sync::CancellationToken"; "stall_initialize_body: bool"; "gate_recovery_delete: bool"; "delete_started: tokio::sync::Notify"; "delete_release: tokio_util::sync::CancellationToken"] }
  let routed_reply () : item =
    { name = "RoutedReply"; source = "rmcp-client/src/http_client_adapter_tests.rs";
      kind = Type_alias; visibility = "";
      attributes = [];
      header = "type RoutedReply = ( oneshot::Sender<crate::ElicitationResponse>, oneshot::Receiver<()>, );";
      members = [] }
  let reply404_fixture () : item =
    { name = "Reply404Fixture"; source = "rmcp-client/src/http_client_adapter_tests.rs";
      kind = Struct; visibility = "";
      attributes = [];
      header = "struct Reply404Fixture";
      members = ["server: MockServer"; "initializations: Arc<AtomicUsize>"; "slow_started: Arc<Notify>"; "sibling_started: Arc<Notify>"; "deleted: Arc<Notify>"; "old_deleted: Arc<Notify>"; "http: Arc<FloodGateHttpClient>"; "client: Arc<crate::RmcpClient>"; "route_rx: mpsc::UnboundedReceiver<RoutedReply>"; "reply: Option<RoutedReply>"; "parent: Option<ToolTask>"] }
end

module RmcpClientSrcHttpClientRedirectTests = struct
  let proxy_headers_helper () : item =
    { name = "PROXY_HEADERS_HELPER"; source = "rmcp-client/src/http_client_redirect_tests.rs";
      kind = Const; visibility = "";
      attributes = [];
      header = "const PROXY_HEADERS_HELPER: &str = if cfg!(windows) { r#\"echo {\"Proxy-Authorization\":\"Bearer proxy-token\"}\"# } else { r#\"printf '{\"Proxy-Authorization\":\"Bearer proxy-token\"}'\"# };";
      members = [] }
  let recording_redirect_http_client () : item =
    { name = "RecordingRedirectHttpClient"; source = "rmcp-client/src/http_client_redirect_tests.rs";
      kind = Struct; visibility = "";
      attributes = ["#[derive(Default)]"];
      header = "struct RecordingRedirectHttpClient";
      members = ["requests: Mutex<Vec<HttpRequestParams>>"; "delay: Duration"; "loop_redirects: bool"] }
end

module RmcpClientSrcOauthEmaIdentityTests = struct
  let tracing_keyring_store () : item =
    { name = "TracingKeyringStore"; source = "rmcp-client/src/oauth/ema_identity_tests.rs";
      kind = Struct; visibility = "";
      attributes = ["#[derive(Clone, Debug, Default)]"];
      header = "struct TracingKeyringStore(MockKeyringStore);";
      members = [] }
end

module RmcpClientSrcOauthTestSupport = struct
  let reread_panic_sentinel () : item =
    { name = "REREAD_PANIC_SENTINEL"; source = "rmcp-client/src/oauth/test_support.rs";
      kind = Const; visibility = "";
      attributes = [];
      header = "const REREAD_PANIC_SENTINEL: &str = \"credential-panic-payload-sentinel\";";
      members = [] }
end

module RmcpClientSrcOauthTestsPersistorTests = struct
  let refresh_lock_contention_event_target () : item =
    { name = "REFRESH_LOCK_CONTENTION_EVENT_TARGET"; source = "rmcp-client/src/oauth/tests/persistor_tests.rs";
      kind = Const; visibility = "";
      attributes = [];
      header = "const REFRESH_LOCK_CONTENTION_EVENT_TARGET: &str = \"codex_rmcp_client::oauth::refresh_lock::contention\";";
      members = [] }
  let lock_contention_subscriber () : item =
    { name = "LockContentionSubscriber"; source = "rmcp-client/src/oauth/tests/persistor_tests.rs";
      kind = Struct; visibility = "";
      attributes = [];
      header = "struct LockContentionSubscriber";
      members = ["contended_tx: mpsc::Sender<()>"] }
end

module RmcpClientSrcOauthTestsStoreLockTests = struct
  let store_lock_contention_event_target () : item =
    { name = "STORE_LOCK_CONTENTION_EVENT_TARGET"; source = "rmcp-client/src/oauth/tests/store_lock_tests.rs";
      kind = Const; visibility = "";
      attributes = [];
      header = "const STORE_LOCK_CONTENTION_EVENT_TARGET: &str = \"codex_rmcp_client::oauth::store_lock::contention\";";
      members = [] }
  let store_lock_contention_event_timeout () : item =
    { name = "STORE_LOCK_CONTENTION_EVENT_TIMEOUT"; source = "rmcp-client/src/oauth/tests/store_lock_tests.rs";
      kind = Const; visibility = "";
      attributes = [];
      header = "const STORE_LOCK_CONTENTION_EVENT_TIMEOUT: Duration = Duration::from_secs(/*secs*/ 10);";
      members = [] }
  let lock_holder_child_test () : item =
    { name = "LOCK_HOLDER_CHILD_TEST"; source = "rmcp-client/src/oauth/tests/store_lock_tests.rs";
      kind = Const; visibility = "";
      attributes = [];
      header = "const LOCK_HOLDER_CHILD_TEST: &str = \"oauth::store_lock::tests::store_lock_is_released_when_holder_process_exits_child\";";
      members = [] }
  let lock_holder_ready_path_env () : item =
    { name = "LOCK_HOLDER_READY_PATH_ENV"; source = "rmcp-client/src/oauth/tests/store_lock_tests.rs";
      kind = Const; visibility = "";
      attributes = [];
      header = "const LOCK_HOLDER_READY_PATH_ENV: &str = \"CODEX_OAUTH_STORE_LOCK_CHILD_READY_PATH\";";
      members = [] }
  let lock_contention_subscriber () : item =
    { name = "LockContentionSubscriber"; source = "rmcp-client/src/oauth/tests/store_lock_tests.rs";
      kind = Struct; visibility = "";
      attributes = [];
      header = "struct LockContentionSubscriber";
      members = ["contended_tx: mpsc::Sender<()>"] }
end

module RmcpClientSrcOauthTestsTelemetryTests = struct
  let metric_record () : item =
    { name = "MetricRecord"; source = "rmcp-client/src/oauth/tests/telemetry_tests.rs";
      kind = Type_alias; visibility = "";
      attributes = [];
      header = "type MetricRecord = (String, u64, BTreeMap<String, String>);";
      members = [] }
end

module RmcpClientSrcOauthClientRegistrationTests = struct
  let resource_authorization () : item =
    { name = "RESOURCE_AUTHORIZATION"; source = "rmcp-client/src/oauth_client_registration_tests.rs";
      kind = Const; visibility = "";
      attributes = [];
      header = "const RESOURCE_AUTHORIZATION: &str = \"Bearer resource-only-secret\";";
      members = [] }
  let resource_api_key () : item =
    { name = "RESOURCE_API_KEY"; source = "rmcp-client/src/oauth_client_registration_tests.rs";
      kind = Const; visibility = "";
      attributes = [];
      header = "const RESOURCE_API_KEY: &str = \"resource-api-key-secret\";";
      members = [] }
  let dummy_client_id () : item =
    { name = "DUMMY_CLIENT_ID"; source = "rmcp-client/src/oauth_client_registration_tests.rs";
      kind = Const; visibility = "";
      attributes = [];
      header = "const DUMMY_CLIENT_ID: &str = \"dummy-test-client-id\";";
      members = [] }
  let dummy_client_secret () : item =
    { name = "DUMMY_CLIENT_SECRET"; source = "rmcp-client/src/oauth_client_registration_tests.rs";
      kind = Const; visibility = "";
      attributes = [];
      header = "const DUMMY_CLIENT_SECRET: &str = \"dummy-test-client-secret\";";
      members = [] }
end

module RmcpClientSrcOauthHttpClientSecurityTests = struct
  let delayed_metadata_http_client () : item =
    { name = "DelayedMetadataHttpClient"; source = "rmcp-client/src/oauth_http_client_security_tests.rs";
      kind = Struct; visibility = "";
      attributes = [];
      header = "struct DelayedMetadataHttpClient;";
      members = [] }
  let resource_api_key () : item =
    { name = "RESOURCE_API_KEY"; source = "rmcp-client/src/oauth_http_client_security_tests.rs";
      kind = Const; visibility = "";
      attributes = [];
      header = "const RESOURCE_API_KEY: &str = \"resource-api-key-secret\";";
      members = [] }
  let resource_user_agent () : item =
    { name = "RESOURCE_USER_AGENT"; source = "rmcp-client/src/oauth_http_client_security_tests.rs";
      kind = Const; visibility = "";
      attributes = [];
      header = "const RESOURCE_USER_AGENT: &str = \"resource-only-user-agent\";";
      members = [] }
end

module RmcpClientSrcPerformOauthLogin = struct
  let recording_http_client () : item =
    { name = "RecordingHttpClient"; source = "rmcp-client/src/perform_oauth_login.rs";
      kind = Struct; visibility = "";
      attributes = ["#[derive(Default)]"];
      header = "struct RecordingHttpClient";
      members = ["requests: AtomicUsize"] }
end

module RmcpClientSrcProgramResolver = struct
  let test_executable_env () : item =
    { name = "TestExecutableEnv"; source = "rmcp-client/src/program_resolver.rs";
      kind = Struct; visibility = "";
      attributes = [];
      header = "struct TestExecutableEnv";
      members = ["_temp_dir: TempDir"; "program_name: String"; "mcp_env: HashMap<OsString, OsString>"] }
  let test_program () : item =
    { name = "TEST_PROGRAM"; source = "rmcp-client/src/program_resolver.rs";
      kind = Const; visibility = "";
      attributes = [];
      header = "const TEST_PROGRAM: &'static str = \"test_mcp_server\";";
      members = [] }
end

module RmcpClientSrcRecoveryHandshakeCleanupTests = struct
  let gated_delete_client () : item =
    { name = "GatedDeleteClient"; source = "rmcp-client/src/recovery_handshake_cleanup_tests.rs";
      kind = Struct; visibility = "";
      attributes = [];
      header = "struct GatedDeleteClient";
      members = ["inner: RouteAwareHttpClient"; "started: Notify"; "release: CancellationToken"; "completed: Notify"] }
end

module RmcpClientSrcRequestHookTests = struct
  let prepare_once () : item =
    { name = "PrepareOnce"; source = "rmcp-client/src/request_hook_tests.rs";
      kind = Struct; visibility = "";
      attributes = ["#[derive(Default)]"];
      header = "struct PrepareOnce(AtomicUsize);";
      members = [] }
end

module RmcpClientSrcRmcpClient = struct
  let initialize_mode () : item =
    { name = "InitializeMode"; source = "rmcp-client/src/rmcp_client.rs";
      kind = Enum; visibility = "";
      attributes = ["#[derive(Clone, Copy)]"];
      header = "enum InitializeMode";
      members = ["Normal"; "ExpiredReplyRecovery(Option<Instant>)"] }
  let ready_session () : item =
    { name = "ReadySession"; source = "rmcp-client/src/rmcp_client.rs";
      kind = Struct; visibility = "";
      attributes = [];
      header = "struct ReadySession";
      members = ["service: Arc<RunningService<RoleClient, ElicitationClientService>>"; "oauth: Option<OAuthRuntime>"; "session_expired: CancellationToken"] }
end

module RmcpClientSrcUserVerificationCancellationTests = struct
  let elicitation_test_server () : item =
    { name = "ElicitationTestServer"; source = "rmcp-client/src/user_verification_cancellation_tests.rs";
      kind = Struct; visibility = "";
      attributes = [];
      header = "struct ElicitationTestServer;";
      members = [] }
  let elicitation_test_transport () : item =
    { name = "ElicitationTestTransport"; source = "rmcp-client/src/user_verification_cancellation_tests.rs";
      kind = Struct; visibility = "";
      attributes = [];
      header = "struct ElicitationTestTransport";
      members = ["servers: mpsc::UnboundedSender<tokio::io::DuplexStream>"] }
  let lifecycle_timeout () : item =
    { name = "LIFECYCLE_TIMEOUT"; source = "rmcp-client/src/user_verification_cancellation_tests.rs";
      kind = Const; visibility = "";
      attributes = [];
      header = "const LIFECYCLE_TIMEOUT: Duration = Duration::from_secs(/*secs*/ 5);";
      members = [] }
end

module RmcpClientSrcUtils = struct
  let env_var_guard () : item =
    { name = "EnvVarGuard"; source = "rmcp-client/src/utils.rs";
      kind = Struct; visibility = "";
      attributes = [];
      header = "struct EnvVarGuard";
      members = ["key: String"; "original: Option<OsString>"] }
end

module RmcpClientTestsForeignStdioCwd = struct
  let recording_exec_backend () : item =
    { name = "RecordingExecBackend"; source = "rmcp-client/tests/foreign_stdio_cwd.rs";
      kind = Struct; visibility = "";
      attributes = ["#[derive(Default)]"];
      header = "struct RecordingExecBackend";
      members = ["params: Mutex<Option<ExecParams>>"] }
end

module RmcpClientTestsMcp2026MrtrTasks = struct
  let method_hook () : item =
    { name = "MethodHook"; source = "rmcp-client/tests/mcp_2026_mrtr/tasks.rs";
      kind = Struct; visibility = "";
      attributes = [];
      header = "struct MethodHook;";
      members = [] }
end

module RmcpClientTestsMcp2026OauthDiscovery = struct
  let resource_authorization () : item =
    { name = "RESOURCE_AUTHORIZATION"; source = "rmcp-client/tests/mcp_2026_oauth_discovery.rs";
      kind = Const; visibility = "";
      attributes = [];
      header = "const RESOURCE_AUTHORIZATION: &str = \"Bearer resource-only-secret\";";
      members = [] }
  let resource_api_key () : item =
    { name = "RESOURCE_API_KEY"; source = "rmcp-client/tests/mcp_2026_oauth_discovery.rs";
      kind = Const; visibility = "";
      attributes = [];
      header = "const RESOURCE_API_KEY: &str = \"resource-api-key-secret\";";
      members = [] }
  let resource_user_agent () : item =
    { name = "RESOURCE_USER_AGENT"; source = "rmcp-client/tests/mcp_2026_oauth_discovery.rs";
      kind = Const; visibility = "";
      attributes = [];
      header = "const RESOURCE_USER_AGENT: &str = \"resource-only-user-agent\";";
      members = [] }
  let redirect_discovery_test_timeout () : item =
    { name = "REDIRECT_DISCOVERY_TEST_TIMEOUT"; source = "rmcp-client/tests/mcp_2026_oauth_discovery.rs";
      kind = Const; visibility = "";
      attributes = [];
      header = "const REDIRECT_DISCOVERY_TEST_TIMEOUT: Duration = Duration::from_secs(5);";
      members = [] }
  let discovery_result () : item =
    { name = "DiscoveryResult"; source = "rmcp-client/tests/mcp_2026_oauth_discovery.rs";
      kind = Type_alias; visibility = "";
      attributes = [];
      header = "type DiscoveryResult = anyhow::Result<Option<StreamableHttpOAuthDiscovery>>;";
      members = [] }
end

module RmcpClientTestsMcpEvents = struct
  let revocable_auth () : item =
    { name = "RevocableAuth"; source = "rmcp-client/tests/mcp_events.rs";
      kind = Struct; visibility = "";
      attributes = ["#[derive(Default)]"];
      header = "struct RevocableAuth";
      members = ["unavailable: AtomicBool"] }
  let stream_closed () : item =
    { name = "StreamClosed"; source = "rmcp-client/tests/mcp_events.rs";
      kind = Struct; visibility = "";
      attributes = [];
      header = "struct StreamClosed";
      members = ["event_name: String"; "closed: mpsc::UnboundedSender<String>"] }
end

module RmcpClientTestsStdioStderrCleanup = struct
  let escaped_child () : item =
    { name = "EscapedChild"; source = "rmcp-client/tests/stdio_stderr_cleanup.rs";
      kind = Struct; visibility = "";
      attributes = [];
      header = "struct EscapedChild(i32);";
      members = [] }
end

module RmcpClientTestsStreamableHttpOauthStartup = struct
  let expired_access_token () : item =
    { name = "EXPIRED_ACCESS_TOKEN"; source = "rmcp-client/tests/streamable_http_oauth_startup.rs";
      kind = Const; visibility = "";
      attributes = [];
      header = "const EXPIRED_ACCESS_TOKEN: &str = \"expired-access-token\";";
      members = [] }
  let refreshed_access_token () : item =
    { name = "REFRESHED_ACCESS_TOKEN"; source = "rmcp-client/tests/streamable_http_oauth_startup.rs";
      kind = Const; visibility = "";
      attributes = [];
      header = "const REFRESHED_ACCESS_TOKEN: &str = \"refreshed-access-token\";";
      members = [] }
  let resource_api_key () : item =
    { name = "RESOURCE_API_KEY"; source = "rmcp-client/tests/streamable_http_oauth_startup.rs";
      kind = Const; visibility = "";
      attributes = [];
      header = "const RESOURCE_API_KEY: &str = \"resource-api-key-secret\";";
      members = [] }
  let resource_user_agent () : item =
    { name = "RESOURCE_USER_AGENT"; source = "rmcp-client/tests/streamable_http_oauth_startup.rs";
      kind = Const; visibility = "";
      attributes = [];
      header = "const RESOURCE_USER_AGENT: &str = \"resource-only-user-agent\";";
      members = [] }
  let child_server_url_env () : item =
    { name = "CHILD_SERVER_URL_ENV"; source = "rmcp-client/tests/streamable_http_oauth_startup.rs";
      kind = Const; visibility = "";
      attributes = [];
      header = "const CHILD_SERVER_URL_ENV: &str = \"MCP_TEST_OAUTH_STARTUP_SERVER_URL\";";
      members = [] }
  let child_confidential_client_id_env () : item =
    { name = "CHILD_CONFIDENTIAL_CLIENT_ID_ENV"; source = "rmcp-client/tests/streamable_http_oauth_startup.rs";
      kind = Const; visibility = "";
      attributes = [];
      header = "const CHILD_CONFIDENTIAL_CLIENT_ID_ENV: &str = \"MCP_TEST_OAUTH_CONFIDENTIAL_CLIENT_ID\";";
      members = [] }
  let child_refresh_mode_env () : item =
    { name = "CHILD_REFRESH_MODE_ENV"; source = "rmcp-client/tests/streamable_http_oauth_startup.rs";
      kind = Const; visibility = "";
      attributes = [];
      header = "const CHILD_REFRESH_MODE_ENV: &str = \"MCP_TEST_OAUTH_REFRESH_MODE\";";
      members = [] }
  let child_helper_command_env () : item =
    { name = "CHILD_HELPER_COMMAND_ENV"; source = "rmcp-client/tests/streamable_http_oauth_startup.rs";
      kind = Const; visibility = "";
      attributes = [];
      header = "const CHILD_HELPER_COMMAND_ENV: &str = \"MCP_TEST_OAUTH_STARTUP_HELPER_COMMAND\";";
      members = [] }
  let child_resource_api_key_env () : item =
    { name = "CHILD_RESOURCE_API_KEY_ENV"; source = "rmcp-client/tests/streamable_http_oauth_startup.rs";
      kind = Const; visibility = "";
      attributes = [];
      header = "const CHILD_RESOURCE_API_KEY_ENV: &str = \"MCP_TEST_OAUTH_STARTUP_RESOURCE_API_KEY\";";
      members = [] }
  let child_stored_issuer_env () : item =
    { name = "CHILD_STORED_ISSUER_ENV"; source = "rmcp-client/tests/streamable_http_oauth_startup.rs";
      kind = Const; visibility = "";
      attributes = [];
      header = "const CHILD_STORED_ISSUER_ENV: &str = \"MCP_TEST_OAUTH_STARTUP_STORED_ISSUER\";";
      members = [] }
  let child_access_token_expiry_env () : item =
    { name = "CHILD_ACCESS_TOKEN_EXPIRY_ENV"; source = "rmcp-client/tests/streamable_http_oauth_startup.rs";
      kind = Const; visibility = "";
      attributes = [];
      header = "const CHILD_ACCESS_TOKEN_EXPIRY_ENV: &str = \"MCP_TEST_OAUTH_STARTUP_ACCESS_TOKEN_EXPIRY\";";
      members = [] }
  let child_refresh_succeeds_env () : item =
    { name = "CHILD_REFRESH_SUCCEEDS_ENV"; source = "rmcp-client/tests/streamable_http_oauth_startup.rs";
      kind = Const; visibility = "";
      attributes = [];
      header = "const CHILD_REFRESH_SUCCEEDS_ENV: &str = \"MCP_TEST_REFRESH_SUCCEEDS\";";
      members = [] }
  let legacy_refreshable_server_url () : item =
    { name = "LEGACY_REFRESHABLE_SERVER_URL"; source = "rmcp-client/tests/streamable_http_oauth_startup.rs";
      kind = Const; visibility = "";
      attributes = [];
      header = "const LEGACY_REFRESHABLE_SERVER_URL: &str = \"https://legacy-refreshable.example/mcp\";";
      members = [] }
  let unexpired_server_url () : item =
    { name = "UNEXPIRED_SERVER_URL"; source = "rmcp-client/tests/streamable_http_oauth_startup.rs";
      kind = Const; visibility = "";
      attributes = [];
      header = "const UNEXPIRED_SERVER_URL: &str = \"https://unexpired.example/mcp\";";
      members = [] }
  let refreshable_server_url () : item =
    { name = "REFRESHABLE_SERVER_URL"; source = "rmcp-client/tests/streamable_http_oauth_startup.rs";
      kind = Const; visibility = "";
      attributes = [];
      header = "const REFRESHABLE_SERVER_URL: &str = \"https://refreshable.example/mcp\";";
      members = [] }
end

module RmcpClientTestsStreamableHttpOauthStorePinning = struct
  let child_server_url_env () : item =
    { name = "CHILD_SERVER_URL_ENV"; source = "rmcp-client/tests/streamable_http_oauth_store_pinning.rs";
      kind = Const; visibility = "";
      attributes = [];
      header = "const CHILD_SERVER_URL_ENV: &str = \"MCP_TEST_OAUTH_PINNED_STORE_SERVER_URL\";";
      members = [] }
  let recording_http_client () : item =
    { name = "RecordingHttpClient"; source = "rmcp-client/tests/streamable_http_oauth_store_pinning.rs";
      kind = Struct; visibility = "";
      attributes = ["#[derive(Clone)]"];
      header = "struct RecordingHttpClient";
      members = ["inner: Arc<dyn HttpClient>"; "bearer_tokens: Arc<Mutex<Vec<String>>>"; "redirect_policies: Arc<Mutex<Vec<HttpRedirectPolicy>>>"] }
  let test_keyring_state () : item =
    { name = "TestKeyringState"; source = "rmcp-client/tests/streamable_http_oauth_store_pinning.rs";
      kind = Struct; visibility = "";
      attributes = ["#[derive(Debug, Default)]"];
      header = "struct TestKeyringState";
      members = ["secret: Mutex<Option<Vec<u8>>>"; "fail_reads: AtomicBool"; "entries_built: AtomicUsize"] }
  let test_credential () : item =
    { name = "TestCredential"; source = "rmcp-client/tests/streamable_http_oauth_store_pinning.rs";
      kind = Struct; visibility = "";
      attributes = ["#[derive(Clone, Debug)]"];
      header = "struct TestCredential";
      members = ["state: Arc<TestKeyringState>"] }
  let test_credential_builder () : item =
    { name = "TestCredentialBuilder"; source = "rmcp-client/tests/streamable_http_oauth_store_pinning.rs";
      kind = Struct; visibility = "";
      attributes = ["#[derive(Debug)]"];
      header = "struct TestCredentialBuilder";
      members = ["state: Arc<TestKeyringState>"] }
end

module RmcpClientTestsStreamableHttpOauthToolCall = struct
  let scenario_env () : item =
    { name = "SCENARIO_ENV"; source = "rmcp-client/tests/streamable_http_oauth_tool_call.rs";
      kind = Const; visibility = "";
      attributes = [];
      header = "const SCENARIO_ENV: &str = \"MCP_TEST_RUNTIME_OAUTH_SCENARIO\";";
      members = [] }
end

module RmcpClientTestsStreamableHttpRecovery = struct
  let simulated_no_response_message () : item =
    { name = "SIMULATED_NO_RESPONSE_MESSAGE"; source = "rmcp-client/tests/streamable_http_recovery.rs";
      kind = Const; visibility = "";
      attributes = [];
      header = "const SIMULATED_NO_RESPONSE_MESSAGE: &str = \"http/request failed: error sending request for url (simulated no response)\";";
      members = [] }
  let fail_first_initialize_http_client () : item =
    { name = "FailFirstInitializeHttpClient"; source = "rmcp-client/tests/streamable_http_recovery.rs";
      kind = Struct; visibility = "";
      attributes = ["#[derive(Clone)]"];
      header = "struct FailFirstInitializeHttpClient";
      members = ["inner: Arc<dyn HttpClient>"; "failures_remaining: Arc<AtomicUsize>"; "initialize_attempts: Arc<AtomicUsize>"] }
end

module RmcpClientTestsStreamableHttpTestSupport = struct
  let exec_server_process () : item =
    { name = "ExecServerProcess"; source = "rmcp-client/tests/streamable_http_test_support.rs";
      kind = Struct; visibility = "pub(crate)";
      attributes = [];
      header = "pub(crate) struct ExecServerProcess";
      members = ["_codex_home: TempDir"; "child: Child"; "pub(crate) client: ExecServerClient"] }
end

let all_items =
  [ RmcpClientSrcAuthStatus.recording_http_client ();
    RmcpClientSrcAuthStatus.env_var_guard ();
    RmcpClientSrcBinRmcpTestServer.test_tool_server ();
    RmcpClientSrcBinRmcpTestServer.echo_args ();
    RmcpClientSrcBinTestMcp2026StdioServer.max_message_bytes ();
    RmcpClientSrcBinTestStdioServer.test_tool_server ();
    RmcpClientSrcBinTestStdioServer.statusline_record ();
    RmcpClientSrcBinTestStdioServer.statusline_uri ();
    RmcpClientSrcBinTestStdioServer.memo_uri ();
    RmcpClientSrcBinTestStdioServer.memo_content ();
    RmcpClientSrcBinTestStdioServer.sandbox_state_capability ();
    RmcpClientSrcBinTestStdioServer.small_png_base64 ();
    RmcpClientSrcBinTestStdioServer.app_only_cwd_marker_file_env ();
    RmcpClientSrcBinTestStdioServer.dynamic_server_metadata_env ();
    RmcpClientSrcBinTestStdioServer.initialize_barrier_file_env ();
    RmcpClientSrcBinTestStdioServer.server_instructions_env ();
    RmcpClientSrcBinTestStdioServer.lease_events_file_env ();
    RmcpClientSrcBinTestStdioServer.echo_args ();
    RmcpClientSrcBinTestStdioServer.js_args ();
    RmcpClientSrcBinTestStdioServer.sync_barriers ();
    RmcpClientSrcBinTestStdioServer.sync_barrier_state ();
    RmcpClientSrcBinTestStdioServer.sync_barrier_args ();
    RmcpClientSrcBinTestStdioServer.sync_args ();
    RmcpClientSrcBinTestStdioServer.image_scenario_args ();
    RmcpClientSrcBinTestStdioServer.create_breakaway_from_job ();
    RmcpClientSrcBinTestStdioServer.error_access_denied ();
    RmcpClientSrcBinTestStreamableHttpServer.test_tool_server ();
    RmcpClientSrcBinTestStreamableHttpServer.memo_uri ();
    RmcpClientSrcBinTestStreamableHttpServer.memo_content ();
    RmcpClientSrcBinTestStreamableHttpServer.mcp_session_id_header ();
    RmcpClientSrcBinTestStreamableHttpServer.max_mcp_post_body_bytes ();
    RmcpClientSrcBinTestStreamableHttpServer.post_failure_state ();
    RmcpClientSrcBinTestStreamableHttpServer.armed_failure_target ();
    RmcpClientSrcBinTestStreamableHttpServer.armed_failure ();
    RmcpClientSrcBinTestStreamableHttpServer.arm_session_post_failure_request ();
    RmcpClientSrcBinTestStreamableHttpServer.echo_args ();
    RmcpClientSrcBinTestStreamableHttpServer.max_bind_retries ();
    RmcpClientSrcBinTestStreamableHttpServer.bind_retry_delay ();
    RmcpClientSrcEmaHttpClientRegressionTests.request_mode ();
    RmcpClientSrcEmaHttpClientRegressionTests.pending_request ();
    RmcpClientSrcEmaHttpClientTests.credential_gate ();
    RmcpClientSrcEmaHttpClientTests.credential_lease ();
    RmcpClientSrcEnterpriseOauthLoginTests.test_keyring ();
    RmcpClientSrcEnterpriseOauthLoginTests.test_credential ();
    RmcpClientSrcEnterpriseOauthLogoutTests.logout_issuer ();
    RmcpClientSrcEnterpriseOauthLogoutTests.replace_credential ();
    RmcpClientSrcEnterpriseOauthLogoutTests.paused_setup_http_client ();
    RmcpClientSrcEnterpriseOauthLogoutTests.file_credential ();
    RmcpClientSrcExecutorProcessTransportTests.blocking_first_write_process ();
    RmcpClientSrcExecutorProcessTransportTests.retained_read_process ();
    RmcpClientSrcHttpClientAdapterTests.async_request_auth ();
    RmcpClientSrcHttpClientAdapterTests.selected_request_auth ();
    RmcpClientSrcHttpClientAdapterTests.recovery_handshake ();
    RmcpClientSrcHttpClientAdapterTests.reply404_fixture_config ();
    RmcpClientSrcHttpClientAdapterTests.flood_gate_http_client ();
    RmcpClientSrcHttpClientAdapterTests.routed_reply ();
    RmcpClientSrcHttpClientAdapterTests.reply404_fixture ();
    RmcpClientSrcHttpClientRedirectTests.proxy_headers_helper ();
    RmcpClientSrcHttpClientRedirectTests.recording_redirect_http_client ();
    RmcpClientSrcOauthEmaIdentityTests.tracing_keyring_store ();
    RmcpClientSrcOauthTestSupport.reread_panic_sentinel ();
    RmcpClientSrcOauthTestsPersistorTests.refresh_lock_contention_event_target ();
    RmcpClientSrcOauthTestsPersistorTests.lock_contention_subscriber ();
    RmcpClientSrcOauthTestsStoreLockTests.store_lock_contention_event_target ();
    RmcpClientSrcOauthTestsStoreLockTests.store_lock_contention_event_timeout ();
    RmcpClientSrcOauthTestsStoreLockTests.lock_holder_child_test ();
    RmcpClientSrcOauthTestsStoreLockTests.lock_holder_ready_path_env ();
    RmcpClientSrcOauthTestsStoreLockTests.lock_contention_subscriber ();
    RmcpClientSrcOauthTestsTelemetryTests.metric_record ();
    RmcpClientSrcOauthClientRegistrationTests.resource_authorization ();
    RmcpClientSrcOauthClientRegistrationTests.resource_api_key ();
    RmcpClientSrcOauthClientRegistrationTests.dummy_client_id ();
    RmcpClientSrcOauthClientRegistrationTests.dummy_client_secret ();
    RmcpClientSrcOauthHttpClientSecurityTests.delayed_metadata_http_client ();
    RmcpClientSrcOauthHttpClientSecurityTests.resource_api_key ();
    RmcpClientSrcOauthHttpClientSecurityTests.resource_user_agent ();
    RmcpClientSrcPerformOauthLogin.recording_http_client ();
    RmcpClientSrcProgramResolver.test_executable_env ();
    RmcpClientSrcProgramResolver.test_program ();
    RmcpClientSrcRecoveryHandshakeCleanupTests.gated_delete_client ();
    RmcpClientSrcRequestHookTests.prepare_once ();
    RmcpClientSrcRmcpClient.initialize_mode ();
    RmcpClientSrcRmcpClient.ready_session ();
    RmcpClientSrcUserVerificationCancellationTests.elicitation_test_server ();
    RmcpClientSrcUserVerificationCancellationTests.elicitation_test_transport ();
    RmcpClientSrcUserVerificationCancellationTests.lifecycle_timeout ();
    RmcpClientSrcUtils.env_var_guard ();
    RmcpClientTestsForeignStdioCwd.recording_exec_backend ();
    RmcpClientTestsMcp2026MrtrTasks.method_hook ();
    RmcpClientTestsMcp2026OauthDiscovery.resource_authorization ();
    RmcpClientTestsMcp2026OauthDiscovery.resource_api_key ();
    RmcpClientTestsMcp2026OauthDiscovery.resource_user_agent ();
    RmcpClientTestsMcp2026OauthDiscovery.redirect_discovery_test_timeout ();
    RmcpClientTestsMcp2026OauthDiscovery.discovery_result ();
    RmcpClientTestsMcpEvents.revocable_auth ();
    RmcpClientTestsMcpEvents.stream_closed ();
    RmcpClientTestsStdioStderrCleanup.escaped_child ();
    RmcpClientTestsStreamableHttpOauthStartup.expired_access_token ();
    RmcpClientTestsStreamableHttpOauthStartup.refreshed_access_token ();
    RmcpClientTestsStreamableHttpOauthStartup.resource_api_key ();
    RmcpClientTestsStreamableHttpOauthStartup.resource_user_agent ();
    RmcpClientTestsStreamableHttpOauthStartup.child_server_url_env ();
    RmcpClientTestsStreamableHttpOauthStartup.child_confidential_client_id_env ();
    RmcpClientTestsStreamableHttpOauthStartup.child_refresh_mode_env ();
    RmcpClientTestsStreamableHttpOauthStartup.child_helper_command_env ();
    RmcpClientTestsStreamableHttpOauthStartup.child_resource_api_key_env ();
    RmcpClientTestsStreamableHttpOauthStartup.child_stored_issuer_env ();
    RmcpClientTestsStreamableHttpOauthStartup.child_access_token_expiry_env ();
    RmcpClientTestsStreamableHttpOauthStartup.child_refresh_succeeds_env ();
    RmcpClientTestsStreamableHttpOauthStartup.legacy_refreshable_server_url ();
    RmcpClientTestsStreamableHttpOauthStartup.unexpired_server_url ();
    RmcpClientTestsStreamableHttpOauthStartup.refreshable_server_url ();
    RmcpClientTestsStreamableHttpOauthStorePinning.child_server_url_env ();
    RmcpClientTestsStreamableHttpOauthStorePinning.recording_http_client ();
    RmcpClientTestsStreamableHttpOauthStorePinning.test_keyring_state ();
    RmcpClientTestsStreamableHttpOauthStorePinning.test_credential ();
    RmcpClientTestsStreamableHttpOauthStorePinning.test_credential_builder ();
    RmcpClientTestsStreamableHttpOauthToolCall.scenario_env ();
    RmcpClientTestsStreamableHttpRecovery.simulated_no_response_message ();
    RmcpClientTestsStreamableHttpRecovery.fail_first_initialize_http_client ();
    RmcpClientTestsStreamableHttpTestSupport.exec_server_process () ]
let total_members =
  List.fold_left
    (fun acc i -> acc + List.length i.members) 0 all_items
