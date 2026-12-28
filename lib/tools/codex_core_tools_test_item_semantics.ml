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
   ReadySession.  This module bodies the core/tools, core/unified_exec, tools, shell-command, git-utils, ext/goal, file-watcher and exec-server-protocol
   share (51 occurrences) semantic 1:1: each item is a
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
let bodied_occurrences = 51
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


module CoreSrcToolsCodeModeDelegateTests = struct
  let dispatch_fields () : item =
    { name = "DispatchFields"; source = "core/src/tools/code_mode/delegate_tests.rs";
      kind = Struct; visibility = "";
      attributes = ["#[derive(Default)]"];
      header = "struct DispatchFields(BTreeMap<String, String>);";
      members = [] }
  let dispatch_records () : item =
    { name = "DispatchRecords"; source = "core/src/tools/code_mode/delegate_tests.rs";
      kind = Type_alias; visibility = "";
      attributes = [];
      header = "type DispatchRecords = Arc<Mutex<Vec<(BTreeMap<String, String>, bool)>>>;";
      members = [] }
  let dispatch_capture () : item =
    { name = "DispatchCapture"; source = "core/src/tools/code_mode/delegate_tests.rs";
      kind = Struct; visibility = "";
      attributes = [];
      header = "struct DispatchCapture";
      members = ["dispatch_records: DispatchRecords"; "router_parents: RouterParents"] }
end

module CoreSrcToolsExecutedToolCallsRequestMetadataTests = struct
  let metadata_lookup () : item =
    { name = "MetadataLookup"; source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs";
      kind = Struct; visibility = "";
      attributes = [];
      header = "struct MetadataLookup<'a>(std::cell::Cell<usize>, JsonValue, &'a ExecutedToolCalls);";
      members = [] }
end

module CoreSrcToolsHandlersExtensionTools = struct
  let stub_extension_executor () : item =
    { name = "StubExtensionExecutor"; source = "core/src/tools/handlers/extension_tools.rs";
      kind = Struct; visibility = "";
      attributes = [];
      header = "struct StubExtensionExecutor;";
      members = [] }
  let capturing_extension_executor () : item =
    { name = "CapturingExtensionExecutor"; source = "core/src/tools/handlers/extension_tools.rs";
      kind = Struct; visibility = "";
      attributes = [];
      header = "struct CapturingExtensionExecutor";
      members = ["captured_call: Arc<Mutex<Option<codex_tools::ToolCall<'static>>>>"; "captured_sandbox_cwds: Arc<Mutex<Vec<PathUri>>>"] }
end

module CoreSrcToolsHandlersMultiAgentsTests = struct
  let listed_agent_result () : item =
    { name = "ListedAgentResult"; source = "core/src/tools/handlers/multi_agents_tests.rs";
      kind = Struct; visibility = "";
      attributes = ["#[derive(Debug, Deserialize)]"];
      header = "struct ListedAgentResult";
      members = ["agent_name: String"; "agent_status: serde_json::Value"] }
end

module CoreSrcToolsHandlersTestSync = struct
  let git_enrichment_timeout () : item =
    { name = "GIT_ENRICHMENT_TIMEOUT"; source = "core/src/tools/handlers/test_sync.rs";
      kind = Const; visibility = "";
      attributes = [];
      header = "const GIT_ENRICHMENT_TIMEOUT: Duration = Duration::from_secs(10);";
      members = [] }
  let barriers () : item =
    { name = "BARRIERS"; source = "core/src/tools/handlers/test_sync.rs";
      kind = Static; visibility = "";
      attributes = [];
      header = "static BARRIERS: OnceLock<tokio::sync::Mutex<HashMap<String, BarrierState>>> = OnceLock::new();";
      members = [] }
  let barrier_state () : item =
    { name = "BarrierState"; source = "core/src/tools/handlers/test_sync.rs";
      kind = Struct; visibility = "";
      attributes = [];
      header = "struct BarrierState";
      members = ["barrier: Arc<Barrier>"; "participants: usize"] }
  let barrier_args () : item =
    { name = "BarrierArgs"; source = "core/src/tools/handlers/test_sync.rs";
      kind = Struct; visibility = "";
      attributes = ["#[derive(Debug, Deserialize)]"];
      header = "struct BarrierArgs";
      members = ["id: String"; "participants: usize"; "#[serde(default = \"default_timeout_ms\")] timeout_ms: u64"] }
  let test_sync_args () : item =
    { name = "TestSyncArgs"; source = "core/src/tools/handlers/test_sync.rs";
      kind = Struct; visibility = "";
      attributes = ["#[derive(Debug, Deserialize)]"];
      header = "struct TestSyncArgs";
      members = ["#[serde(default)] sleep_before_ms: Option<u64>"; "#[serde(default)] sleep_after_ms: Option<u64>"; "#[serde(default)] barrier: Option<BarrierArgs>"; "#[serde(default)] wait_for_git_enrichment: bool"] }
end

module CoreSrcToolsHandlersUnifiedExecTests = struct
  let test_truncation_policy () : item =
    { name = "TEST_TRUNCATION_POLICY"; source = "core/src/tools/handlers/unified_exec_tests.rs";
      kind = Const; visibility = "";
      attributes = [];
      header = "const TEST_TRUNCATION_POLICY: TruncationPolicy = TruncationPolicy::Tokens(10_000);";
      members = [] }
end

module CoreSrcToolsNetworkApprovalTests = struct
  let execution_cancellation_timing () : item =
    { name = "ExecutionCancellationTiming"; source = "core/src/tools/network_approval_tests.rs";
      kind = Enum; visibility = "";
      attributes = [];
      header = "enum ExecutionCancellationTiming";
      members = ["PendingReview"; "AcceptedReview"; "TurnFinished"] }
  let wake_count () : item =
    { name = "WakeCount"; source = "core/src/tools/network_approval_tests.rs";
      kind = Struct; visibility = "";
      attributes = ["#[derive(Default)]"];
      header = "struct WakeCount(AtomicUsize);";
      members = [] }
end

module CoreSrcToolsParallel = struct
  let immediate_handler () : item =
    { name = "ImmediateHandler"; source = "core/src/tools/parallel.rs";
      kind = Struct; visibility = "";
      attributes = [];
      header = "struct ImmediateHandler";
      members = ["tool_name: codex_tools::ToolName"; "supports_parallel: bool"; "calls: AtomicUsize"] }
  let paused_tool_lifecycle () : item =
    { name = "PausedToolLifecycle"; source = "core/src/tools/parallel.rs";
      kind = Struct; visibility = "";
      attributes = ["#[derive(Default)]"];
      header = "struct PausedToolLifecycle";
      members = ["finishes: std::sync::Mutex<Vec<(String, ToolCallOutcome)>>"; "at_start: Notify"; "release_start: Notify"; "at_finish: Notify"; "release_finish: Notify"] }
end

module CoreSrcToolsParallelTraceTests = struct
  let result_scopes () : item =
    { name = "ResultScopes"; source = "core/src/tools/parallel_trace_tests.rs";
      kind = Struct; visibility = "";
      attributes = ["#[derive(Clone, Default)]"];
      header = "struct ResultScopes(Arc<Mutex<Vec<Vec<String>>>>);";
      members = [] }
end

module CoreSrcToolsRegistryTests = struct
  let echo_input_hook () : item =
    { name = "EchoInputHook"; source = "core/src/tools/registry_tests.rs";
      kind = Struct; visibility = "";
      attributes = [];
      header = "struct EchoInputHook";
      members = ["calls: AtomicUsize"] }
  let readiness_test_handler () : item =
    { name = "ReadinessTestHandler"; source = "core/src/tools/registry_tests.rs";
      kind = Struct; visibility = "";
      attributes = [];
      header = "struct ReadinessTestHandler";
      members = ["handler: TestHandler"; "readiness_waits: Arc<AtomicUsize>"] }
  let lifecycle_test_result () : item =
    { name = "LifecycleTestResult"; source = "core/src/tools/registry_tests.rs";
      kind = Enum; visibility = "";
      attributes = ["#[derive(Clone)]"];
      header = "enum LifecycleTestResult";
      members = ["Ok { success: bool }"; "Err"; "ErrAfterSideEffect { path: std::path::PathBuf }"] }
  let lifecycle_test_handler () : item =
    { name = "LifecycleTestHandler"; source = "core/src/tools/registry_tests.rs";
      kind = Struct; visibility = "";
      attributes = [];
      header = "struct LifecycleTestHandler";
      members = ["tool_name: codex_tools::ToolName"; "result: LifecycleTestResult"] }
  let recorded_tool_lifecycle () : item =
    { name = "RecordedToolLifecycle"; source = "core/src/tools/registry_tests.rs";
      kind = Enum; visibility = "";
      attributes = ["#[derive(Debug, PartialEq, Eq)]"];
      header = "enum RecordedToolLifecycle";
      members = ["Start { call_id: String, tool_name: codex_tools::ToolName, root_turn_id: Option<String>, }"; "Finish { call_id: String, tool_name: codex_tools::ToolName, outcome: codex_extension_api::ToolCallOutcome, }"] }
  let tool_lifecycle_recorder () : item =
    { name = "ToolLifecycleRecorder"; source = "core/src/tools/registry_tests.rs";
      kind = Struct; visibility = "";
      attributes = [];
      header = "struct ToolLifecycleRecorder";
      members = ["records: Arc<std::sync::Mutex<Vec<RecordedToolLifecycle>>>"] }
end

module CoreSrcToolsRouterTests = struct
  let extension_echo_contributor () : item =
    { name = "ExtensionEchoContributor"; source = "core/src/tools/router_tests.rs";
      kind = Struct; visibility = "";
      attributes = [];
      header = "struct ExtensionEchoContributor;";
      members = [] }
  let extension_echo_executor () : item =
    { name = "ExtensionEchoExecutor"; source = "core/src/tools/router_tests.rs";
      kind = Struct; visibility = "";
      attributes = [];
      header = "struct ExtensionEchoExecutor;";
      members = [] }
end

module CoreSrcToolsRuntimesModTests = struct
  let static_reloader () : item =
    { name = "StaticReloader"; source = "core/src/tools/runtimes/mod_tests.rs";
      kind = Struct; visibility = "";
      attributes = [];
      header = "struct StaticReloader;";
      members = [] }
end

module CoreSrcToolsSpecPlanTests = struct
  let test_namespace_extension_tool () : item =
    { name = "TestNamespaceExtensionTool"; source = "core/src/tools/spec_plan_tests.rs";
      kind = Struct; visibility = "";
      attributes = [];
      header = "struct TestNamespaceExtensionTool";
      members = ["namespace: &'static str"; "tool_name: &'static str"] }
  let deferred_extension_tool () : item =
    { name = "DeferredExtensionTool"; source = "core/src/tools/spec_plan_tests.rs";
      kind = Struct; visibility = "";
      attributes = [];
      header = "struct DeferredExtensionTool;";
      members = [] }
  let native_search_plan_contributor () : item =
    { name = "NativeSearchPlanContributor"; source = "core/src/tools/spec_plan_tests.rs";
      kind = Struct; visibility = "";
      attributes = [];
      header = "struct NativeSearchPlanContributor;";
      members = [] }
end

module CoreSrcToolsToolDispatchTraceTests = struct
  let wait_test_session_provider () : item =
    { name = "WaitTestSessionProvider"; source = "core/src/tools/tool_dispatch_trace_tests.rs";
      kind = Struct; visibility = "";
      attributes = [];
      header = "struct WaitTestSessionProvider;";
      members = [] }
  let wait_test_session () : item =
    { name = "WaitTestSession"; source = "core/src/tools/tool_dispatch_trace_tests.rs";
      kind = Struct; visibility = "";
      attributes = [];
      header = "struct WaitTestSession;";
      members = [] }
end

module CoreSrcToolsUserMessagingTests = struct
  let long_message_bytes () : item =
    { name = "LONG_MESSAGE_BYTES"; source = "core/src/tools/user_messaging_tests.rs";
      kind = Const; visibility = "";
      attributes = [];
      header = "const LONG_MESSAGE_BYTES: usize = 4_000;";
      members = [] }
end

module CoreSrcUnifiedExecModTests = struct
  let blocking_terminate_exec_process () : item =
    { name = "BlockingTerminateExecProcess"; source = "core/src/unified_exec/mod_tests.rs";
      kind = Struct; visibility = "";
      attributes = [];
      header = "struct BlockingTerminateExecProcess";
      members = ["process_id: ProcessId"; "terminate_started: watch::Sender<bool>"; "allow_terminate: Arc<Notify>"; "wake_tx: watch::Sender<u64>"] }
end

module CoreSrcUnifiedExecProcessTests = struct
  let mock_exec_process () : item =
    { name = "MockExecProcess"; source = "core/src/unified_exec/process_tests.rs";
      kind = Struct; visibility = "";
      attributes = [];
      header = "struct MockExecProcess";
      members = ["process_id: ProcessId"; "write_response: WriteResponse"; "read_responses: Mutex<VecDeque<ReadResponse>>"; "terminate_error: Option<String>"; "wake_tx: watch::Sender<u64>"; "cleanup: mpsc::UnboundedSender<Cleanup>"] }
end

module ToolsTestsJsonSchemaPolicyFixtures = struct
  let fixture_paths () : item =
    { name = "FIXTURE_PATHS"; source = "tools/tests/json_schema_policy_fixtures.rs";
      kind = Const; visibility = "";
      attributes = [];
      header = "const FIXTURE_PATHS: [&str; 5] = [ \"tests/fixtures/json_schema_policy/slack.json\", \"tests/fixtures/json_schema_policy/google_calendar.json\", \"tests/fixtures/json_schema_policy/google_drive.json\", \"tests/fixtures/json_schema_policy/notion.json\", \"tests/fixtures/json_schema_policy/microsoft_outlook_email.json\", ];";
      members = [] }
  let oversized_notion_create_page_schema_path () : item =
    { name = "OVERSIZED_NOTION_CREATE_PAGE_SCHEMA_PATH"; source = "tools/tests/json_schema_policy_fixtures.rs";
      kind = Const; visibility = "";
      attributes = [];
      header = "const OVERSIZED_NOTION_CREATE_PAGE_SCHEMA_PATH: &str = \"tests/fixtures/json_schema_policy/oversized_notion_create_page_input_schema.json\";";
      members = [] }
  let fixture_file () : item =
    { name = "FixtureFile"; source = "tools/tests/json_schema_policy_fixtures.rs";
      kind = Struct; visibility = "";
      attributes = ["#[derive(Debug, Deserialize)]"];
      header = "struct FixtureFile";
      members = ["source: String"; "tools: Vec<FixtureTool>"] }
end

module FileWatcherSrcFileWatcherTests = struct
  let test_throttle_interval () : item =
    { name = "TEST_THROTTLE_INTERVAL"; source = "file-watcher/src/file_watcher_tests.rs";
      kind = Const; visibility = "";
      attributes = [];
      header = "const TEST_THROTTLE_INTERVAL: Duration = Duration::from_millis(50);";
      members = [] }
end

module ExecServerProtocolSrcRpcTests = struct
  let repro_value_count () : item =
    { name = "REPRO_VALUE_COUNT"; source = "exec-server-protocol/src/rpc_tests.rs";
      kind = Const; visibility = "";
      attributes = [];
      header = "const REPRO_VALUE_COUNT: usize = 2_097_137;";
      members = [] }
end

module ShellCommandSrcCommandSafetyPowershellTreeSitterTests = struct
  let fixture_case () : item =
    { name = "FixtureCase"; source = "shell-command/src/command_safety/powershell_tree_sitter_tests.rs";
      kind = Struct; visibility = "";
      attributes = ["#[derive(Debug, Deserialize)]"];
      header = "struct FixtureCase";
      members = ["name: String"; "script: String"; "expected: Option<Vec<Vec<String>>>"] }
end

module ShellCommandSrcShellSnapshotTests = struct
  let capture_all () : item =
    { name = "CAPTURE_ALL"; source = "shell-command/src/shell_snapshot_tests.rs";
      kind = Const; visibility = "";
      attributes = [];
      header = "const CAPTURE_ALL: SnapshotCaptureOptions = SnapshotCaptureOptions { startup: SnapshotStartup::Interactive, declarations: true, environment: true, };";
      members = [] }
  let capture_non_interactive () : item =
    { name = "CAPTURE_NON_INTERACTIVE"; source = "shell-command/src/shell_snapshot_tests.rs";
      kind = Const; visibility = "";
      attributes = [];
      header = "const CAPTURE_NON_INTERACTIVE: SnapshotCaptureOptions = SnapshotCaptureOptions { startup: SnapshotStartup::NonInteractive, ..CAPTURE_ALL };";
      members = [] }
end

module GitUtilsSrcBaselineRecoveryTests = struct
  let child_root () : item =
    { name = "CHILD_ROOT"; source = "git-utils/src/baseline_recovery_tests.rs";
      kind = Const; visibility = "";
      attributes = [];
      header = "const CHILD_ROOT: &str = \"CODEX_TEST_BASELINE_LOCK_ROOT\";";
      members = [] }
end

module GitUtilsSrcDiffTests = struct
  let gated_git () : item =
    { name = "GatedGit"; source = "git-utils/src/diff_tests.rs";
      kind = Struct; visibility = "";
      attributes = ["#[cfg(target_os = \"linux\")]"];
      header = "struct GatedGit";
      members = ["directory: tempfile::TempDir"; "gates: Vec<std::fs::File>"; "ready: std::fs::File"; "events: futures::channel::mpsc::UnboundedReceiver<String>"; "reader: Option<std::thread::JoinHandle<()>>"] }
end

module GitUtilsSrcFsmonitorTests = struct
  let probe_response () : item =
    { name = "ProbeResponse"; source = "git-utils/src/fsmonitor_tests.rs";
      kind = Struct; visibility = "";
      attributes = [];
      header = "struct ProbeResponse";
      members = ["args: Vec<&'static str>"; "output: Option<Vec<u8>>"] }
  let fake_runner () : item =
    { name = "FakeRunner"; source = "git-utils/src/fsmonitor_tests.rs";
      kind = Struct; visibility = "";
      attributes = [];
      header = "struct FakeRunner";
      members = ["responses: VecDeque<ProbeResponse>"] }
end

module GitUtilsSrcGitProcessTests = struct
  let git_wrapper_lifetime () : item =
    { name = "GitWrapperLifetime"; source = "git-utils/src/git_process_tests.rs";
      kind = Enum; visibility = "";
      attributes = ["#[derive(Clone, Copy)]"];
      header = "enum GitWrapperLifetime";
      members = ["WaitForChild"; "ExitBeforeTimeout"] }
end

module GitUtilsSrcInfoRemotesTests = struct
  let child_repo () : item =
    { name = "CHILD_REPO"; source = "git-utils/src/info/remotes_tests.rs";
      kind = Const; visibility = "";
      attributes = [];
      header = "const CHILD_REPO: &str = \"CODEX_GIT_UTILS_REMOTE_CONFIG_CHILD_REPO\";";
      members = [] }
end

module ExtGoalTestsGoalExtensionBackend = struct
  let goal_extension_harness () : item =
    { name = "GoalExtensionHarness"; source = "ext/goal/tests/goal_extension_backend.rs";
      kind = Struct; visibility = "";
      attributes = [];
      header = "struct GoalExtensionHarness";
      members = ["registry: Arc<codex_extension_api::ExtensionRegistry<()>>"; "session_store: ExtensionData"; "thread_store: ExtensionData"; "goal_service: Arc<GoalService>"; "sink: Arc<RecordingEventSink>"] }
  let recording_event_sink () : item =
    { name = "RecordingEventSink"; source = "ext/goal/tests/goal_extension_backend.rs";
      kind = Struct; visibility = "";
      attributes = ["#[derive(Debug, Default)]"];
      header = "struct RecordingEventSink";
      members = ["events: Mutex<Vec<Event>>"] }
end

let all_items =
  [ CoreSrcToolsCodeModeDelegateTests.dispatch_fields ();
    CoreSrcToolsCodeModeDelegateTests.dispatch_records ();
    CoreSrcToolsCodeModeDelegateTests.dispatch_capture ();
    CoreSrcToolsExecutedToolCallsRequestMetadataTests.metadata_lookup ();
    CoreSrcToolsHandlersExtensionTools.stub_extension_executor ();
    CoreSrcToolsHandlersExtensionTools.capturing_extension_executor ();
    CoreSrcToolsHandlersMultiAgentsTests.listed_agent_result ();
    CoreSrcToolsHandlersTestSync.git_enrichment_timeout ();
    CoreSrcToolsHandlersTestSync.barriers ();
    CoreSrcToolsHandlersTestSync.barrier_state ();
    CoreSrcToolsHandlersTestSync.barrier_args ();
    CoreSrcToolsHandlersTestSync.test_sync_args ();
    CoreSrcToolsHandlersUnifiedExecTests.test_truncation_policy ();
    CoreSrcToolsNetworkApprovalTests.execution_cancellation_timing ();
    CoreSrcToolsNetworkApprovalTests.wake_count ();
    CoreSrcToolsParallel.immediate_handler ();
    CoreSrcToolsParallel.paused_tool_lifecycle ();
    CoreSrcToolsParallelTraceTests.result_scopes ();
    CoreSrcToolsRegistryTests.echo_input_hook ();
    CoreSrcToolsRegistryTests.readiness_test_handler ();
    CoreSrcToolsRegistryTests.lifecycle_test_result ();
    CoreSrcToolsRegistryTests.lifecycle_test_handler ();
    CoreSrcToolsRegistryTests.recorded_tool_lifecycle ();
    CoreSrcToolsRegistryTests.tool_lifecycle_recorder ();
    CoreSrcToolsRouterTests.extension_echo_contributor ();
    CoreSrcToolsRouterTests.extension_echo_executor ();
    CoreSrcToolsRuntimesModTests.static_reloader ();
    CoreSrcToolsSpecPlanTests.test_namespace_extension_tool ();
    CoreSrcToolsSpecPlanTests.deferred_extension_tool ();
    CoreSrcToolsSpecPlanTests.native_search_plan_contributor ();
    CoreSrcToolsToolDispatchTraceTests.wait_test_session_provider ();
    CoreSrcToolsToolDispatchTraceTests.wait_test_session ();
    CoreSrcToolsUserMessagingTests.long_message_bytes ();
    CoreSrcUnifiedExecModTests.blocking_terminate_exec_process ();
    CoreSrcUnifiedExecProcessTests.mock_exec_process ();
    ToolsTestsJsonSchemaPolicyFixtures.fixture_paths ();
    ToolsTestsJsonSchemaPolicyFixtures.oversized_notion_create_page_schema_path ();
    ToolsTestsJsonSchemaPolicyFixtures.fixture_file ();
    FileWatcherSrcFileWatcherTests.test_throttle_interval ();
    ExecServerProtocolSrcRpcTests.repro_value_count ();
    ShellCommandSrcCommandSafetyPowershellTreeSitterTests.fixture_case ();
    ShellCommandSrcShellSnapshotTests.capture_all ();
    ShellCommandSrcShellSnapshotTests.capture_non_interactive ();
    GitUtilsSrcBaselineRecoveryTests.child_root ();
    GitUtilsSrcDiffTests.gated_git ();
    GitUtilsSrcFsmonitorTests.probe_response ();
    GitUtilsSrcFsmonitorTests.fake_runner ();
    GitUtilsSrcGitProcessTests.git_wrapper_lifetime ();
    GitUtilsSrcInfoRemotesTests.child_repo ();
    ExtGoalTestsGoalExtensionBackend.goal_extension_harness ();
    ExtGoalTestsGoalExtensionBackend.recording_event_sink () ]
let total_members =
  List.fold_left
    (fun acc i -> acc + List.length i.members) 0 all_items
