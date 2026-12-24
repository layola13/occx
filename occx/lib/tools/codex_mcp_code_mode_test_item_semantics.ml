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
   ReadySession.  This module bodies the codex-mcp, code-mode-host and code-mode-runtime
   share (37 occurrences) semantic 1:1: each item is a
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
let bodied_occurrences = 37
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


module CodexMcpSrcBindingTests = struct
  let test_in_process_transport_factory () : item =
    { name = "TestInProcessTransportFactory"; source = "codex-mcp/src/binding_tests.rs";
      kind = Struct; visibility = "";
      attributes = [];
      header = "struct TestInProcessTransportFactory;";
      members = [] }
end

module CodexMcpSrcCatalogTests = struct
  let test_auth () : item =
    { name = "TestAuth"; source = "codex-mcp/src/catalog_tests.rs";
      kind = Struct; visibility = "";
      attributes = [];
      header = "struct TestAuth;";
      members = [] }
end

module CodexMcpSrcConnectionManagerNetworkPolicyTests = struct
  let metadata_echo_server () : item =
    { name = "MetadataEchoServer"; source = "codex-mcp/src/connection_manager/network_policy_tests.rs";
      kind = Struct; visibility = "";
      attributes = ["#[derive(Clone)]"];
      header = "struct MetadataEchoServer";
      members = ["supports_policy: bool"] }
  let captured_policy () : item =
    { name = "CapturedPolicy"; source = "codex-mcp/src/connection_manager/network_policy_tests.rs";
      kind = Struct; visibility = "";
      attributes = ["#[derive(Default)]"];
      header = "struct CapturedPolicy(AtomicUsize);";
      members = [] }
end

module CodexMcpSrcConnectionManagerTests = struct
  let test_in_process_transport_factory () : item =
    { name = "TestInProcessTransportFactory"; source = "codex-mcp/src/connection_manager_tests.rs";
      kind = Struct; visibility = "";
      attributes = [];
      header = "struct TestInProcessTransportFactory;";
      members = [] }
  let pending_http_client () : item =
    { name = "PendingHttpClient"; source = "codex-mcp/src/connection_manager_tests.rs";
      kind = Struct; visibility = "";
      attributes = [];
      header = "struct PendingHttpClient;";
      members = [] }
  let refresh_test_transport_factory () : item =
    { name = "RefreshTestTransportFactory"; source = "codex-mcp/src/connection_manager_tests.rs";
      kind = Struct; visibility = "";
      attributes = ["#[derive(Clone)]"];
      header = "struct RefreshTestTransportFactory";
      members = ["tool: Tool"; "list_started: Option<Arc<Notify>>"; "release_list: Option<Arc<Notify>>"; "next_cursor: Option<String>"; "list_requests: Arc<AtomicUsize>"] }
  let mutable_tools_server () : item =
    { name = "MutableToolsServer"; source = "codex-mcp/src/connection_manager_tests.rs";
      kind = Struct; visibility = "";
      attributes = ["#[derive(Clone)]"];
      header = "struct MutableToolsServer";
      members = ["tools: Arc<tokio::sync::RwLock<Vec<Tool>>>"; "block_tool_listing: Arc<AtomicBool>"] }
  let mutable_tools_transport_factory () : item =
    { name = "MutableToolsTransportFactory"; source = "codex-mcp/src/connection_manager_tests.rs";
      kind = Struct; visibility = "";
      attributes = [];
      header = "struct MutableToolsTransportFactory";
      members = ["server: MutableToolsServer"] }
  let disconnecting_tools_transport_factory () : item =
    { name = "DisconnectingToolsTransportFactory"; source = "codex-mcp/src/connection_manager_tests.rs";
      kind = Struct; visibility = "";
      attributes = [];
      header = "struct DisconnectingToolsTransportFactory";
      members = ["server: MutableToolsServer"; "disconnect: CancellationToken"] }
  let declining_elicitation_reviewer () : item =
    { name = "DecliningElicitationReviewer"; source = "codex-mcp/src/connection_manager_tests.rs";
      kind = Struct; visibility = "";
      attributes = ["#[derive(Default)]"];
      header = "struct DecliningElicitationReviewer";
      members = ["review_count: AtomicUsize"] }
end

module CodexMcpSrcConnectionPoolTests = struct
  let lease_frame () : item =
    { name = "LeaseFrame"; source = "codex-mcp/src/connection_pool_tests.rs";
      kind = Struct; visibility = "";
      attributes = [];
      header = "struct LeaseFrame";
      members = ["message: serde_json::Value"; "replies: mpsc::UnboundedSender<serde_json::Value>"] }
  let lease_transport () : item =
    { name = "LeaseTransport"; source = "codex-mcp/src/connection_pool_tests.rs";
      kind = Struct; visibility = "";
      attributes = ["#[derive(Clone)]"];
      header = "struct LeaseTransport(mpsc::UnboundedSender<LeaseFrame>);";
      members = [] }
  let lease_peer () : item =
    { name = "LeasePeer"; source = "codex-mcp/src/connection_pool_tests.rs";
      kind = Struct; visibility = "";
      attributes = [];
      header = "struct LeasePeer";
      members = ["pool: McpConnectionPool"; "key: ConnectionKey"; "transport: LeaseTransport"; "frames: mpsc::UnboundedReceiver<LeaseFrame>"] }
end

module CodexMcpSrcElicitationTests = struct
  let reviewer_response () : item =
    { name = "ReviewerResponse"; source = "codex-mcp/src/elicitation_tests.rs";
      kind = Type_alias; visibility = "";
      attributes = [];
      header = "type ReviewerResponse = std::result::Result<Option<ElicitationResponse>, &'static str>;";
      members = [] }
  let recording_reviewer () : item =
    { name = "RecordingReviewer"; source = "codex-mcp/src/elicitation_tests.rs";
      kind = Struct; visibility = "";
      attributes = [];
      header = "struct RecordingReviewer";
      members = ["calls: AtomicUsize"; "active_elicitations: Arc<AtomicUsize>"; "response: ReviewerResponse"] }
end

module CodexMcpSrcOpenaiDocsSourceAttributionTests = struct
  let recording_http_client () : item =
    { name = "RecordingHttpClient"; source = "codex-mcp/src/openai_docs_source_attribution_tests.rs";
      kind = Struct; visibility = "";
      attributes = ["#[derive(Default)]"];
      header = "struct RecordingHttpClient";
      members = ["urls: Mutex<Vec<String>>"] }
end

module CodexMcpSrcRmcpClientAppsStartupTests = struct
  let apps_startup () : item =
    { name = "AppsStartup"; source = "codex-mcp/src/rmcp_client/apps_startup_tests.rs";
      kind = Struct; visibility = "";
      attributes = [];
      header = "struct AppsStartup";
      members = ["task: tokio::task::JoinHandle<Result<ManagedClient, StartupOutcomeError>>"; "list_started: Arc<Notify>"; "release_list: Arc<Notify>"; "list_requests: Arc<AtomicUsize>"] }
end

module CodexMcpSrcServerTests = struct
  let test_auth () : item =
    { name = "TestAuth"; source = "codex-mcp/src/server_tests.rs";
      kind = Struct; visibility = "";
      attributes = [];
      header = "struct TestAuth;";
      members = [] }
end

module CodexMcpSrcTrustedAccessTests = struct
  let recording_http_client () : item =
    { name = "RecordingHttpClient"; source = "codex-mcp/src/trusted_access_tests.rs";
      kind = Struct; visibility = "";
      attributes = [];
      header = "struct RecordingHttpClient";
      members = ["requests: Mutex<Vec<HttpRequestParams>>"; "status: u16"; "response: Vec<u8>"; "response_chunks: Option<Vec<Vec<u8>>>"; "response_gate: Option<(Notify, Notify)>"] }
end

module CodeModeHostTestsCapacity = struct
  let blocking_delegate () : item =
    { name = "BlockingDelegate"; source = "code-mode-host/tests/capacity.rs";
      kind = Struct; visibility = "";
      attributes = [];
      header = "struct BlockingDelegate";
      members = ["started: Semaphore"; "release: Semaphore"] }
end

module CodeModeHostTestsGrpc = struct
  let panicking_delegate () : item =
    { name = "PanickingDelegate"; source = "code-mode-host/tests/grpc.rs";
      kind = Struct; visibility = "";
      attributes = [];
      header = "struct PanickingDelegate;";
      members = [] }
  let self_cancelling_tool_delegate () : item =
    { name = "SelfCancellingToolDelegate"; source = "code-mode-host/tests/grpc.rs";
      kind = Struct; visibility = "";
      attributes = [];
      header = "struct SelfCancellingToolDelegate;";
      members = [] }
end

module CodeModeHostTestsGrpcNotifications = struct
  let blocking_notification_delegate () : item =
    { name = "BlockingNotificationDelegate"; source = "code-mode-host/tests/grpc_notifications.rs";
      kind = Struct; visibility = "";
      attributes = [];
      header = "struct BlockingNotificationDelegate";
      members = ["started: Semaphore"; "release: Semaphore"; "delivered: Semaphore"; "cancelled: Semaphore"; "closed: Semaphore"] }
end

module CodeModeHostTestsSettled = struct
  let slow_delegate () : item =
    { name = "SlowDelegate"; source = "code-mode-host/tests/settled.rs";
      kind = Struct; visibility = "";
      attributes = ["#[derive(Default)]"];
      header = "struct SlowDelegate";
      members = ["release: Notify"] }
end

module CodeModeHostTestsStdio = struct
  let cancellation_delegate () : item =
    { name = "CancellationDelegate"; source = "code-mode-host/tests/stdio.rs";
      kind = Struct; visibility = "";
      attributes = [];
      header = "struct CancellationDelegate";
      members = ["events_tx: mpsc::UnboundedSender<CallbackEvent>"; "fast_tool_release: Semaphore"; "slow_tool_started: Semaphore"; "slow_cancellation: OnceLock<CancellationToken>"] }
  let oversized_result_delegate () : item =
    { name = "OversizedResultDelegate"; source = "code-mode-host/tests/stdio.rs";
      kind = Struct; visibility = "";
      attributes = [];
      header = "struct OversizedResultDelegate;";
      members = [] }
end

module CodeModeRuntimeSrcCellActorCallbacksTests = struct
  let panicking_callback_host () : item =
    { name = "PanickingCallbackHost"; source = "code-mode-runtime/src/cell_actor/callbacks_tests.rs";
      kind = Struct; visibility = "";
      attributes = [];
      header = "struct PanickingCallbackHost;";
      members = [] }
end

module CodeModeRuntimeSrcCellActorTests = struct
  let test_host () : item =
    { name = "TestHost"; source = "code-mode-runtime/src/cell_actor/tests.rs";
      kind = Struct; visibility = "";
      attributes = ["#[derive(Default)]"];
      header = "struct TestHost";
      members = ["commit_started: CancellationToken"; "resume_commit: Option<CancellationToken>"] }
  let recording_host () : item =
    { name = "RecordingHost"; source = "code-mode-runtime/src/cell_actor/tests.rs";
      kind = Struct; visibility = "";
      attributes = ["#[derive(Default)]"];
      header = "struct RecordingHost";
      members = ["notified: AtomicBool"] }
  let cell_actor_harness () : item =
    { name = "CellActorHarness"; source = "code-mode-runtime/src/cell_actor/tests.rs";
      kind = Struct; visibility = "";
      attributes = [];
      header = "struct CellActorHarness";
      members = ["event_tx: RuntimeEventSender"; "handle: CellHandle"; "yield_signal: CancellationToken"; "initial_event_rx: oneshot::Receiver<Result<CellEvent, CellError>>"; "task: tokio::task::JoinHandle<()>"; "runtime_control_rx: std_mpsc::Receiver<RuntimeControlCommand>"; "_runtime_event_rx: mpsc::UnboundedReceiver<RuntimeEvent>"] }
end

module CodeModeRuntimeSrcServiceAudioTests = struct
  let short_audio_omission_text () : item =
    { name = "SHORT_AUDIO_OMISSION_TEXT"; source = "code-mode-runtime/src/service_audio_tests.rs";
      kind = Const; visibility = "";
      attributes = [];
      header = "const SHORT_AUDIO_OMISSION_TEXT: &str = \"Audio output omitted because the clip is shorter than 25 ms; use a longer clip.\";";
      members = [] }
end

module CodeModeRuntimeSrcServiceContractTests = struct
  let blocking_delegate () : item =
    { name = "BlockingDelegate"; source = "code-mode-runtime/src/service_contract_tests.rs";
      kind = Struct; visibility = "";
      attributes = [];
      header = "struct BlockingDelegate";
      members = ["events_tx: mpsc::UnboundedSender<DelegateEvent>"; "notification_finished: AtomicBool"; "tool_finished: AtomicBool"; "tool_release: Notify"] }
  let held_notification_delegate () : item =
    { name = "HeldNotificationDelegate"; source = "code-mode-runtime/src/service_contract_tests.rs";
      kind = Struct; visibility = "";
      attributes = [];
      header = "struct HeldNotificationDelegate";
      members = ["events_tx: mpsc::UnboundedSender<DelegateEvent>"; "notification_release: Notify"] }
end

module CodeModeRuntimeSrcServiceTests = struct
  let releasable_tool_delegate () : item =
    { name = "ReleasableToolDelegate"; source = "code-mode-runtime/src/service_tests.rs";
      kind = Struct; visibility = "";
      attributes = ["#[derive(Default)]"];
      header = "struct ReleasableToolDelegate";
      members = ["tool_release: Notify"; "tool_started: Notify"; "cell_closed: CancellationToken"] }
  let returns_undefined () : item =
    { name = "returnsUndefined"; source = "code-mode-runtime/src/service_tests.rs";
      kind = Const; visibility = "";
      attributes = [];
      header = "const returnsUndefined = [ text(\"first\"), image(\"data:image/png;base64,AAA\"), audio(\"data:audio/wav;base64,YXVkaW8=\"), notify(\"ping\"), ].map((value) => value === undefined);";
      members = [] }
end

module CodeModeRuntimeSrcSessionRuntimeTests = struct
  let panicking_closed_delegate () : item =
    { name = "PanickingClosedDelegate"; source = "code-mode-runtime/src/session_runtime/tests.rs";
      kind = Struct; visibility = "";
      attributes = [];
      header = "struct PanickingClosedDelegate;";
      members = [] }
end

let all_items =
  [ CodexMcpSrcBindingTests.test_in_process_transport_factory ();
    CodexMcpSrcCatalogTests.test_auth ();
    CodexMcpSrcConnectionManagerNetworkPolicyTests.metadata_echo_server ();
    CodexMcpSrcConnectionManagerNetworkPolicyTests.captured_policy ();
    CodexMcpSrcConnectionManagerTests.test_in_process_transport_factory ();
    CodexMcpSrcConnectionManagerTests.pending_http_client ();
    CodexMcpSrcConnectionManagerTests.refresh_test_transport_factory ();
    CodexMcpSrcConnectionManagerTests.mutable_tools_server ();
    CodexMcpSrcConnectionManagerTests.mutable_tools_transport_factory ();
    CodexMcpSrcConnectionManagerTests.disconnecting_tools_transport_factory ();
    CodexMcpSrcConnectionManagerTests.declining_elicitation_reviewer ();
    CodexMcpSrcConnectionPoolTests.lease_frame ();
    CodexMcpSrcConnectionPoolTests.lease_transport ();
    CodexMcpSrcConnectionPoolTests.lease_peer ();
    CodexMcpSrcElicitationTests.reviewer_response ();
    CodexMcpSrcElicitationTests.recording_reviewer ();
    CodexMcpSrcOpenaiDocsSourceAttributionTests.recording_http_client ();
    CodexMcpSrcRmcpClientAppsStartupTests.apps_startup ();
    CodexMcpSrcServerTests.test_auth ();
    CodexMcpSrcTrustedAccessTests.recording_http_client ();
    CodeModeHostTestsCapacity.blocking_delegate ();
    CodeModeHostTestsGrpc.panicking_delegate ();
    CodeModeHostTestsGrpc.self_cancelling_tool_delegate ();
    CodeModeHostTestsGrpcNotifications.blocking_notification_delegate ();
    CodeModeHostTestsSettled.slow_delegate ();
    CodeModeHostTestsStdio.cancellation_delegate ();
    CodeModeHostTestsStdio.oversized_result_delegate ();
    CodeModeRuntimeSrcCellActorCallbacksTests.panicking_callback_host ();
    CodeModeRuntimeSrcCellActorTests.test_host ();
    CodeModeRuntimeSrcCellActorTests.recording_host ();
    CodeModeRuntimeSrcCellActorTests.cell_actor_harness ();
    CodeModeRuntimeSrcServiceAudioTests.short_audio_omission_text ();
    CodeModeRuntimeSrcServiceContractTests.blocking_delegate ();
    CodeModeRuntimeSrcServiceContractTests.held_notification_delegate ();
    CodeModeRuntimeSrcServiceTests.releasable_tool_delegate ();
    CodeModeRuntimeSrcServiceTests.returns_undefined ();
    CodeModeRuntimeSrcSessionRuntimeTests.panicking_closed_delegate () ]
let total_members =
  List.fold_left
    (fun acc i -> acc + List.length i.members) 0 all_items
