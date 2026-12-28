(* Completeness round 32 (2026-12-25), protocol line: field-type
   census + absent-component registry + affected-field registry.
   Method and triage are in codex_field_type_surface.ml, which
   homes every absent component under an exact-name submodule.
   ococ overlap registered only; nothing reused. *)

module S = Codex_field_type_surface

type crate_census = {
  cc_crate : string;
  cc_fields : int;
  cc_unique_types : int;
  cc_option_headed : int;
  cc_affected_fields : int;
}

let crate_censuses =
  [
    { cc_crate = "protocol"; cc_fields = 2075; cc_unique_types = 525; cc_option_headed = 931; cc_affected_fields = 31 };
    { cc_crate = "history"; cc_fields = 193; cc_unique_types = 112; cc_option_headed = 71; cc_affected_fields = 9 };
    { cc_crate = "rollout"; cc_fields = 257; cc_unique_types = 118; cc_option_headed = 88; cc_affected_fields = 18 };
    { cc_crate = "state"; cc_fields = 362; cc_unique_types = 91; cc_option_headed = 123; cc_affected_fields = 19 };
    { cc_crate = "app-server-protocol"; cc_fields = 3101; cc_unique_types = 669; cc_option_headed = 1347; cc_affected_fields = 25 };
    { cc_crate = "prompts"; cc_fields = 89; cc_unique_types = 24; cc_option_headed = 8; cc_affected_fields = 0 };
    { cc_crate = "utils/absolute-path"; cc_fields = 0; cc_unique_types = 0; cc_option_headed = 0; cc_affected_fields = 0 };
    { cc_crate = "utils/string"; cc_fields = 4; cc_unique_types = 4; cc_option_headed = 0; cc_affected_fields = 0 };
    { cc_crate = "utils/output-truncation"; cc_fields = 3; cc_unique_types = 1; cc_option_headed = 0; cc_affected_fields = 0 };
    { cc_crate = "utils/json-equality"; cc_fields = 4; cc_unique_types = 3; cc_option_headed = 0; cc_affected_fields = 0 };
    { cc_crate = "utils/path-uri"; cc_fields = 16; cc_unique_types = 5; cc_option_headed = 1; cc_affected_fields = 1 };
    { cc_crate = "utils/model-facing-id"; cc_fields = 12; cc_unique_types = 7; cc_option_headed = 0; cc_affected_fields = 0 };
    { cc_crate = "utils/redacted-string"; cc_fields = 0; cc_unique_types = 0; cc_option_headed = 0; cc_affected_fields = 0 };
  ]

type layer_census = {
  lc_fields : int;
  lc_struct_fields : int;
  lc_variant_fields : int;
  lc_pub_fields : int;
  lc_unique_type_texts : int;
  lc_distinct_heads : int;
  lc_unique_components : int;
  lc_absent_components : int;
  lc_absent_occurrences : int;
  lc_affected_fields : int;
  lc_round31_fields : int;
  lc_recount_delta : int;
}

let layer_census =
  { lc_fields = 6116; lc_struct_fields = 5184;
    lc_variant_fields = 932; lc_pub_fields = 4550;
    lc_unique_type_texts = 1266; lc_distinct_heads = 452;
    lc_unique_components = 947; lc_absent_components = 60;
    lc_absent_occurrences = 104; lc_affected_fields = 103;
    lc_round31_fields = 5978; lc_recount_delta = 138 }

(* Shape table over all 6,116 field types. *)
type shape_census = {
  sc_option_depth_0 : int;
  sc_option_depth_1 : int;
  sc_option_depth_2 : int;
  sc_contains_vec : int;
  sc_contains_map : int;
  sc_contains_set : int;
  sc_contains_arc : int;
  sc_contains_box : int;
  sc_contains_dyn : int;
  sc_contains_ref : int;
  sc_path_qualified : int;
  sc_generic_depth_0 : int;
  sc_generic_depth_1 : int;
  sc_generic_depth_2 : int;
  sc_generic_depth_3 : int;
}

let shape_census =
  { sc_option_depth_0 = 3537; sc_option_depth_1 = 2541;
    sc_option_depth_2 = 38; sc_contains_vec = 554;
    sc_contains_map = 98; sc_contains_set = 12;
    sc_contains_arc = 45; sc_contains_box = 28;
    sc_contains_dyn = 3; sc_contains_ref = 94;
    sc_path_qualified = 176; sc_generic_depth_0 = 2937;
    sc_generic_depth_1 = 2863; sc_generic_depth_2 = 301;
    sc_generic_depth_3 = 15 }

let head_census =
  [
    ("Option", 2569);
    ("String", 1310);
    ("Vec", 402);
    ("bool", 349);
    ("i64", 123);
    ("ref", 72);
    ("ThreadId", 57);
    ("PathBuf", 53);
    ("AbsolutePathBuf", 46);
    ("usize", 42);
    ("Arc", 33);
    ("u32", 33);
    ("HashMap", 32);
    ("LegacyAppPathString", 31);
    ("u64", 27);
    ("JsonValue", 24);
    ("Sender", 20);
    ("ResolvedMessage", 18);
    ("i32", 17);
    ("CodexCachedStr", 16);
    ("Cow", 16);
    ("BTreeMap", 15);
    ("PathUri", 13);
    ("RequestId", 12);
    ("other", 786);
  ]

type absent_component = {
  ac_name : string;
  ac_kind : S.component_kind;
  ac_origin : string;
  ac_occurrences : int;
  ac_home : string;
}

let absent_components =
  [
    { ac_name = "ReasoningEffortConfig"; ac_kind = S.Alias; ac_origin = "protocol/src/items.rs: use openai_models::ReasoningEffort as ReasoningEffortConfig"; ac_occurrences = 12; ac_home = "ReasoningEffortConfig" };
    { ac_name = "SqlitePool"; ac_kind = S.External; ac_origin = "sqlx::SqlitePool"; ac_occurrences = 8; ac_home = "SqlitePool" };
    { ac_name = "ReasoningSummaryConfig"; ac_kind = S.Alias; ac_origin = "protocol/src/protocol.rs: use config_types::ReasoningSummary as ReasoningSummaryConfig"; ac_occurrences = 5; ac_home = "ReasoningSummaryConfig" };
    { ac_name = "SanitizedGitUrl"; ac_kind = S.Owned; ac_origin = "protocol/src/sanitized_git_url.rs"; ac_occurrences = 5; ac_home = "SanitizedGitUrl" };
    { ac_name = "ItemPayload"; ac_kind = S.Owned; ac_origin = "history/src/rollout_payload.rs"; ac_occurrences = 4; ac_home = "ItemPayload" };
    { ac_name = "OffsetDateTime"; ac_kind = S.External; ac_origin = "time::OffsetDateTime"; ac_occurrences = 4; ac_home = "OffsetDateTime" };
    { ac_name = "OnceCell"; ac_kind = S.External; ac_origin = "tokio::sync::OnceCell / std::sync::OnceCell"; ac_occurrences = 4; ac_home = "OnceCell" };
    { ac_name = "StatusCode"; ac_kind = S.External; ac_origin = "http::StatusCode"; ac_occurrences = 4; ac_home = "StatusCode" };
    { ac_name = "AtomicI64"; ac_kind = S.External; ac_origin = "std::sync::atomic::AtomicI64"; ac_occurrences = 2; ac_home = "AtomicI64" };
    { ac_name = "HttpError"; ac_kind = S.External; ac_origin = "codex_http_client::HttpError"; ac_occurrences = 2; ac_home = "HttpError" };
    { ac_name = "IgnoredAny"; ac_kind = S.External; ac_origin = "serde::de::IgnoredAny"; ac_occurrences = 2; ac_home = "IgnoredAny" };
    { ac_name = "MetricsClient"; ac_kind = S.External; ac_origin = "codex_otel::MetricsClient"; ac_occurrences = 2; ac_home = "MetricsClient" };
    { ac_name = "SerdeRedactedString"; ac_kind = S.Owned; ac_origin = "utils/redacted-string/src/lib.rs"; ac_occurrences = 2; ac_home = "SerdeRedactedString" };
    { ac_name = "WriterLockCoordinator"; ac_kind = S.Owned; ac_origin = "rollout/src/writer_lock.rs"; ac_occurrences = 2; ac_home = "WriterLockCoordinator" };
    { ac_name = "AccountSessionsResponse"; ac_kind = S.Owned; ac_origin = "app-server-protocol/src/protocol/v2/account.rs"; ac_occurrences = 1; ac_home = "AccountSessionsResponse" };
    { ac_name = "BedrockAwsProfile"; ac_kind = S.Owned; ac_origin = "app-server-protocol/src/protocol/v2/bedrock.rs"; ac_occurrences = 1; ac_home = "BedrockAwsProfile" };
    { ac_name = "BedrockEnvironmentCredential"; ac_kind = S.Owned; ac_origin = "app-server-protocol/src/protocol/v2/bedrock.rs"; ac_occurrences = 1; ac_home = "BedrockEnvironmentCredential" };
    { ac_name = "BufReader"; ac_kind = S.External; ac_origin = "std::io::BufReader"; ac_occurrences = 1; ac_home = "BufReader" };
    { ac_name = "CompiledDenyGlobs"; ac_kind = S.Owned; ac_origin = "protocol/src/permissions.rs"; ac_occurrences = 1; ac_home = "CompiledDenyGlobs" };
    { ac_name = "CyberFallbackProgressSink"; ac_kind = S.Trait; ac_origin = "protocol/src/turn_input.rs"; ac_occurrences = 1; ac_home = "CyberFallbackProgressSink" };
    { ac_name = "DynamicToolsUpdatedPayload"; ac_kind = S.Owned; ac_origin = "history/src/rollout_payload.rs"; ac_occurrences = 1; ac_home = "DynamicToolsUpdatedPayload" };
    { ac_name = "EnvironmentCapabilityRoots"; ac_kind = S.Owned; ac_origin = "protocol/src/capabilities.rs"; ac_occurrences = 1; ac_home = "EnvironmentCapabilityRoots" };
    { ac_name = "EnvironmentShellInfo"; ac_kind = S.Owned; ac_origin = "app-server-protocol/src/protocol/v2/environment.rs"; ac_occurrences = 1; ac_home = "EnvironmentShellInfo" };
    { ac_name = "EnvironmentStatusKind"; ac_kind = S.Owned; ac_origin = "app-server-protocol/src/protocol/v2/environment.rs"; ac_occurrences = 1; ac_home = "EnvironmentStatusKind" };
    { ac_name = "FailureDetails"; ac_kind = S.Owned; ac_origin = "rollout/src/compression/read_diagnostics.rs"; ac_occurrences = 1; ac_home = "FailureDetails" };
    { ac_name = "FeedbackModelRequestShare"; ac_kind = S.Owned; ac_origin = "app-server-protocol/src/protocol/v2/feedback.rs"; ac_occurrences = 1; ac_home = "FeedbackModelRequestShare" };
    { ac_name = "GuardianRootEvidence"; ac_kind = S.Owned; ac_origin = "app-server-protocol/src/protocol/v2/thread.rs"; ac_occurrences = 1; ac_home = "GuardianRootEvidence" };
    { ac_name = "GuardianRootEvidenceMessage"; ac_kind = S.Owned; ac_origin = "app-server-protocol/src/protocol/v2/thread.rs"; ac_occurrences = 1; ac_home = "GuardianRootEvidenceMessage" };
    { ac_name = "HookHandlerMetadata"; ac_kind = S.Owned; ac_origin = "app-server-protocol/src/protocol/v2/plugin.rs"; ac_occurrences = 1; ac_home = "HookHandlerMetadata" };
    { ac_name = "InterAgentCommunicationMetadataPayload"; ac_kind = S.Owned; ac_origin = "history/src/rollout_payload.rs"; ac_occurrences = 1; ac_home = "InterAgentCommunicationMetadataPayload" };
    { ac_name = "JSONRPCErrorError"; ac_kind = S.Owned; ac_origin = "app-server-protocol/src/rpc.rs"; ac_occurrences = 1; ac_home = "JSONRPCErrorError" };
    { ac_name = "JsonlWriter"; ac_kind = S.Owned; ac_origin = "rollout/src/recorder.rs"; ac_occurrences = 1; ac_home = "JsonlWriter" };
    { ac_name = "LogWriteFailureReporter"; ac_kind = S.Trait; ac_origin = "state/src/log_db.rs"; ac_occurrences = 1; ac_home = "LogWriteFailureReporter" };
    { ac_name = "McpResourceContent"; ac_kind = S.Alias; ac_origin = "app-server-protocol/src/protocol/v2/mcp.rs: pub use codex_protocol::mcp::ResourceContent as McpResourceContent"; ac_occurrences = 1; ac_home = "McpResourceContent" };
    { ac_name = "McpResourceTemplate"; ac_kind = S.Alias; ac_origin = "app-server-protocol/src/protocol/v2/mcp.rs: use codex_protocol::mcp::ResourceTemplate as McpResourceTemplate"; ac_occurrences = 1; ac_home = "McpResourceTemplate" };
    { ac_name = "McpServerElicitationRequest"; ac_kind = S.Owned; ac_origin = "app-server-protocol/src/protocol/v2/mcp.rs"; ac_occurrences = 1; ac_home = "McpServerElicitationRequest" };
    { ac_name = "McpTool"; ac_kind = S.Alias; ac_origin = "app-server-protocol/src/protocol/v2/mcp.rs: use codex_protocol::mcp::Tool as McpTool"; ac_occurrences = 1; ac_home = "McpTool" };
    { ac_name = "NetworkDecisionSource"; ac_kind = S.External; ac_origin = "codex_network_policy_types::NetworkDecisionSource"; ac_occurrences = 1; ac_home = "NetworkDecisionSource" };
    { ac_name = "OwnedHandle"; ac_kind = S.External; ac_origin = "std::os::windows::io::OwnedHandle"; ac_occurrences = 1; ac_home = "OwnedHandle" };
    { ac_name = "RawMcpServerIdentity"; ac_kind = S.Owned; ac_origin = "protocol/src/mcp_policy.rs"; ac_occurrences = 1; ac_home = "RawMcpServerIdentity" };
    { ac_name = "RealtimeFrameChannels"; ac_kind = S.Owned; ac_origin = "protocol/src/realtime.rs"; ac_occurrences = 1; ac_home = "RealtimeFrameChannels" };
    { ac_name = "Regex"; ac_kind = S.External; ac_origin = "regex::Regex"; ac_occurrences = 1; ac_home = "Regex" };
    { ac_name = "RegisteredEnvironmentId"; ac_kind = S.Owned; ac_origin = "utils/model-facing-id/src/environment.rs"; ac_occurrences = 1; ac_home = "RegisteredEnvironmentId" };
    { ac_name = "RemoteControlClient"; ac_kind = S.Owned; ac_origin = "app-server-protocol/src/protocol/v2/remote_control.rs"; ac_occurrences = 1; ac_home = "RemoteControlClient" };
    { ac_name = "RolloutEventMetadata"; ac_kind = S.Owned; ac_origin = "history/src/lib.rs"; ac_occurrences = 1; ac_home = "RolloutEventMetadata" };
    { ac_name = "RolloutImageDb"; ac_kind = S.Owned; ac_origin = "state/src/sqlite/rollout_images.rs"; ac_occurrences = 1; ac_home = "RolloutImageDb" };
    { ac_name = "SessionModelIdStore"; ac_kind = S.Trait; ac_origin = "state/src/runtime/model_ids.rs"; ac_occurrences = 1; ac_home = "SessionModelIdStore" };
    { ac_name = "SqliteConnection"; ac_kind = S.External; ac_origin = "sqlx::SqliteConnection"; ac_occurrences = 1; ac_home = "SqliteConnection" };
    { ac_name = "ThreadBackgroundTerminal"; ac_kind = S.Owned; ac_origin = "app-server-protocol/src/protocol/v2/thread.rs"; ac_occurrences = 1; ac_home = "ThreadBackgroundTerminal" };
    { ac_name = "ThreadContextIds"; ac_kind = S.External; ac_origin = "codex_thread_context_ids::ThreadContextIds"; ac_occurrences = 1; ac_home = "ThreadContextIds" };
    { ac_name = "ThreadGuardianAssessment"; ac_kind = S.Owned; ac_origin = "app-server-protocol/src/protocol/v2/thread.rs"; ac_occurrences = 1; ac_home = "ThreadGuardianAssessment" };
    { ac_name = "ThreadItemPayload"; ac_kind = S.Owned; ac_origin = "app-server-protocol/src/protocol/v2/item.rs"; ac_occurrences = 1; ac_home = "ThreadItemPayload" };
    { ac_name = "ThreadSearchOccurrence"; ac_kind = S.Owned; ac_origin = "app-server-protocol/src/protocol/v2/thread.rs"; ac_occurrences = 1; ac_home = "ThreadSearchOccurrence" };
    { ac_name = "ThreadSearchTextRange"; ac_kind = S.Owned; ac_origin = "app-server-protocol/src/protocol/v2/thread.rs"; ac_occurrences = 1; ac_home = "ThreadSearchTextRange" };
    { ac_name = "TurnInput"; ac_kind = S.Owned; ac_origin = "protocol/src/turn_input.rs"; ac_occurrences = 1; ac_home = "TurnInput" };
    { ac_name = "UserVerificationCancellationReason"; ac_kind = S.Owned; ac_origin = "app-server-protocol/src/protocol/v2/user_verification.rs"; ac_occurrences = 1; ac_home = "UserVerificationCancellationReason" };
    { ac_name = "UserVerificationFailureReason"; ac_kind = S.Owned; ac_origin = "app-server-protocol/src/protocol/v2/user_verification.rs"; ac_occurrences = 1; ac_home = "UserVerificationFailureReason" };
    { ac_name = "UserVerificationInvalidRequestReason"; ac_kind = S.Owned; ac_origin = "app-server-protocol/src/protocol/v2/user_verification.rs"; ac_occurrences = 1; ac_home = "UserVerificationInvalidRequestReason" };
    { ac_name = "WindowIdWire"; ac_kind = S.Owned; ac_origin = "history/src/rollout_payload.rs"; ac_occurrences = 1; ac_home = "WindowIdWire" };
    { ac_name = "WriterLockGuard"; ac_kind = S.Owned; ac_origin = "rollout/src/writer_lock.rs"; ac_occurrences = 1; ac_home = "WriterLockGuard" };
  ]

type affected_field = {
  af_crate : string;
  af_file : string;
  af_owner : string;
  af_variant : string option;
  af_name : string;
  af_type : string;
  af_absent : string list;
}

let affected_fields =
  [
    { af_crate = "protocol"; af_file = "protocol/src/environment.rs"; af_owner = "TurnEnvironmentSelection"; af_variant = None; af_name = "selected_capability_roots"; af_type = "EnvironmentCapabilityRoots"; af_absent = [ "EnvironmentCapabilityRoots" ] };
    { af_crate = "protocol"; af_file = "protocol/src/error.rs"; af_owner = "CodexErrorDetails"; af_variant = (Some "ModelNotFound"); af_name = "status"; af_type = "Option<StatusCode>"; af_absent = [ "StatusCode" ] };
    { af_crate = "protocol"; af_file = "protocol/src/error.rs"; af_owner = "CodexErrorDetails"; af_variant = (Some "ContentPolicyViolation"); af_name = "status"; af_type = "Option<StatusCode>"; af_absent = [ "StatusCode" ] };
    { af_crate = "protocol"; af_file = "protocol/src/error.rs"; af_owner = "ConnectionFailedError"; af_variant = None; af_name = "source"; af_type = "HttpError"; af_absent = [ "HttpError" ] };
    { af_crate = "protocol"; af_file = "protocol/src/error.rs"; af_owner = "ResponseStreamFailed"; af_variant = None; af_name = "source"; af_type = "HttpError"; af_absent = [ "HttpError" ] };
    { af_crate = "protocol"; af_file = "protocol/src/error.rs"; af_owner = "UnexpectedResponseError"; af_variant = None; af_name = "status"; af_type = "StatusCode"; af_absent = [ "StatusCode" ] };
    { af_crate = "protocol"; af_file = "protocol/src/error.rs"; af_owner = "RetryLimitReachedError"; af_variant = None; af_name = "status"; af_type = "StatusCode"; af_absent = [ "StatusCode" ] };
    { af_crate = "protocol"; af_file = "protocol/src/items.rs"; af_owner = "CollabAgentToolCallItem"; af_variant = None; af_name = "reasoning_effort"; af_type = "Option<ReasoningEffortConfig>"; af_absent = [ "ReasoningEffortConfig" ] };
    { af_crate = "protocol"; af_file = "protocol/src/items.rs"; af_owner = "SubAgentActivityItem"; af_variant = None; af_name = "reasoning_effort"; af_type = "Option<ReasoningEffortConfig>"; af_absent = [ "ReasoningEffortConfig" ] };
    { af_crate = "protocol"; af_file = "protocol/src/mcp_policy.rs"; af_owner = "RawMcpServerRequirement"; af_variant = None; af_name = "identity"; af_type = "RawMcpServerIdentity"; af_absent = [ "RawMcpServerIdentity" ] };
    { af_crate = "protocol"; af_file = "protocol/src/network_policy.rs"; af_owner = "NetworkPolicyDecisionPayload"; af_variant = None; af_name = "source"; af_type = "NetworkDecisionSource"; af_absent = [ "NetworkDecisionSource" ] };
    { af_crate = "protocol"; af_file = "protocol/src/permissions.rs"; af_owner = "PreparedReadDenyMatcher"; af_variant = None; af_name = "deny_globs"; af_type = "Option<CompiledDenyGlobs>"; af_absent = [ "CompiledDenyGlobs" ] };
    { af_crate = "protocol"; af_file = "protocol/src/protocol.rs"; af_owner = "TurnSettingsUpdate"; af_variant = None; af_name = "effort"; af_type = "Option<Option<ReasoningEffortConfig>>"; af_absent = [ "ReasoningEffortConfig" ] };
    { af_crate = "protocol"; af_file = "protocol/src/protocol.rs"; af_owner = "TurnSettingsUpdate"; af_variant = None; af_name = "summary"; af_type = "Option<ReasoningSummaryConfig>"; af_absent = [ "ReasoningSummaryConfig" ] };
    { af_crate = "protocol"; af_file = "protocol/src/protocol.rs"; af_owner = "ThreadSettingsOverrides"; af_variant = None; af_name = "effort"; af_type = "Option<Option<ReasoningEffortConfig>>"; af_absent = [ "ReasoningEffortConfig" ] };
    { af_crate = "protocol"; af_file = "protocol/src/protocol.rs"; af_owner = "ThreadSettingsOverrides"; af_variant = None; af_name = "summary"; af_type = "Option<ReasoningSummaryConfig>"; af_absent = [ "ReasoningSummaryConfig" ] };
    { af_crate = "protocol"; af_file = "protocol/src/protocol.rs"; af_owner = "ThreadSettingsSnapshot"; af_variant = None; af_name = "reasoning_effort"; af_type = "Option<ReasoningEffortConfig>"; af_absent = [ "ReasoningEffortConfig" ] };
    { af_crate = "protocol"; af_file = "protocol/src/protocol.rs"; af_owner = "ThreadSettingsSnapshot"; af_variant = None; af_name = "reasoning_summary"; af_type = "Option<ReasoningSummaryConfig>"; af_absent = [ "ReasoningSummaryConfig" ] };
    { af_crate = "protocol"; af_file = "protocol/src/protocol.rs"; af_owner = "TurnContextItem"; af_variant = None; af_name = "effort"; af_type = "Option<ReasoningEffortConfig>"; af_absent = [ "ReasoningEffortConfig" ] };
    { af_crate = "protocol"; af_file = "protocol/src/protocol.rs"; af_owner = "TurnContextItem"; af_variant = None; af_name = "summary"; af_type = "Option<ReasoningSummaryConfig>"; af_absent = [ "ReasoningSummaryConfig" ] };
    { af_crate = "protocol"; af_file = "protocol/src/protocol.rs"; af_owner = "Wire"; af_variant = None; af_name = "effort"; af_type = "Option<ReasoningEffortConfig>"; af_absent = [ "ReasoningEffortConfig" ] };
    { af_crate = "protocol"; af_file = "protocol/src/protocol.rs"; af_owner = "Wire"; af_variant = None; af_name = "summary"; af_type = "Option<ReasoningSummaryConfig>"; af_absent = [ "ReasoningSummaryConfig" ] };
    { af_crate = "protocol"; af_file = "protocol/src/protocol.rs"; af_owner = "GitInfo"; af_variant = None; af_name = "repository_url"; af_type = "Option<SanitizedGitUrl>"; af_absent = [ "SanitizedGitUrl" ] };
    { af_crate = "protocol"; af_file = "protocol/src/protocol.rs"; af_owner = "SessionConfiguredEvent"; af_variant = None; af_name = "reasoning_effort"; af_type = "Option<ReasoningEffortConfig>"; af_absent = [ "ReasoningEffortConfig" ] };
    { af_crate = "protocol"; af_file = "protocol/src/protocol.rs"; af_owner = "Wire"; af_variant = None; af_name = "reasoning_effort"; af_type = "Option<ReasoningEffortConfig>"; af_absent = [ "ReasoningEffortConfig" ] };
    { af_crate = "protocol"; af_file = "protocol/src/protocol.rs"; af_owner = "CollabAgentSpawnBeginEvent"; af_variant = None; af_name = "reasoning_effort"; af_type = "ReasoningEffortConfig"; af_absent = [ "ReasoningEffortConfig" ] };
    { af_crate = "protocol"; af_file = "protocol/src/protocol.rs"; af_owner = "CollabAgentSpawnEndEvent"; af_variant = None; af_name = "reasoning_effort"; af_type = "ReasoningEffortConfig"; af_absent = [ "ReasoningEffortConfig" ] };
    { af_crate = "protocol"; af_file = "protocol/src/protocol.rs"; af_owner = "SubAgentActivityEvent"; af_variant = None; af_name = "reasoning_effort"; af_type = "Option<ReasoningEffortConfig>"; af_absent = [ "ReasoningEffortConfig" ] };
    { af_crate = "protocol"; af_file = "protocol/src/realtime.rs"; af_owner = "RealtimeItemContent"; af_variant = (Some "Frame"); af_name = "channels"; af_type = "RealtimeFrameChannels"; af_absent = [ "RealtimeFrameChannels" ] };
    { af_crate = "protocol"; af_file = "protocol/src/turn_input.rs"; af_owner = "TurnInputRequest"; af_variant = None; af_name = "input"; af_type = "TurnInput<I>"; af_absent = [ "TurnInput" ] };
    { af_crate = "protocol"; af_file = "protocol/src/turn_input.rs"; af_owner = "CyberFallbackRequest"; af_variant = None; af_name = "progress"; af_type = "Arc<dyn CyberFallbackProgressSink>"; af_absent = [ "CyberFallbackProgressSink" ] };
    { af_crate = "history"; af_file = "history/src/guardian_history.rs"; af_owner = "Entry"; af_variant = None; af_name = "item"; af_type = "ItemPayload<'a, ResponseItem>"; af_absent = [ "ItemPayload" ] };
    { af_crate = "history"; af_file = "history/src/initial_context_ids.rs"; af_owner = "InitialContextIds"; af_variant = None; af_name = "context_ids"; af_type = "ThreadContextIds"; af_absent = [ "ThreadContextIds" ] };
    { af_crate = "history"; af_file = "history/src/lib.rs"; af_owner = "RolloutItem"; af_variant = (Some "EventMsg"); af_name = "metadata"; af_type = "Option<RolloutEventMetadata>"; af_absent = [ "RolloutEventMetadata" ] };
    { af_crate = "history"; af_file = "history/src/rollout_payload.rs"; af_owner = "RolloutItemWire"; af_variant = (Some "DynamicToolsUpdated"); af_name = "payload"; af_type = "DynamicToolsUpdatedPayload<'a>"; af_absent = [ "DynamicToolsUpdatedPayload" ] };
    { af_crate = "history"; af_file = "history/src/rollout_payload.rs"; af_owner = "RolloutItemWire"; af_variant = (Some "ResponseItem"); af_name = "payload"; af_type = "ItemPayload<'a, ResponseItem>"; af_absent = [ "ItemPayload" ] };
    { af_crate = "history"; af_file = "history/src/rollout_payload.rs"; af_owner = "RolloutItemWire"; af_variant = (Some "InterAgentCommunication"); af_name = "payload"; af_type = "ItemPayload<'a, InterAgentCommunication>"; af_absent = [ "ItemPayload" ] };
    { af_crate = "history"; af_file = "history/src/rollout_payload.rs"; af_owner = "RolloutItemWire"; af_variant = (Some "InterAgentCommunicationMetadata"); af_name = "payload"; af_type = "InterAgentCommunicationMetadataPayload"; af_absent = [ "InterAgentCommunicationMetadataPayload" ] };
    { af_crate = "history"; af_file = "history/src/rollout_payload.rs"; af_owner = "CompactedItemWire"; af_variant = None; af_name = "replacement_history"; af_type = "Option<Vec<ItemPayload<'a, ResponseItem>>>"; af_absent = [ "ItemPayload" ] };
    { af_crate = "history"; af_file = "history/src/rollout_payload.rs"; af_owner = "CompactedItemWire"; af_variant = None; af_name = "window_id"; af_type = "Option<WindowIdWire<'a>>"; af_absent = [ "WindowIdWire" ] };
    { af_crate = "rollout"; af_file = "rollout/src/compression.rs"; af_owner = "CompressionPass"; af_variant = None; af_name = "writer_locks"; af_type = "crate::WriterLockCoordinator"; af_absent = [ "WriterLockCoordinator" ] };
    { af_crate = "rollout"; af_file = "rollout/src/list.rs"; af_owner = "ThreadItem"; af_variant = None; af_name = "git_origin_url"; af_type = "Option<SanitizedGitUrl>"; af_absent = [ "SanitizedGitUrl" ] };
    { af_crate = "rollout"; af_file = "rollout/src/list.rs"; af_owner = "HeadTailSummary"; af_variant = None; af_name = "git_origin_url"; af_type = "Option<SanitizedGitUrl>"; af_absent = [ "SanitizedGitUrl" ] };
    { af_crate = "rollout"; af_file = "rollout/src/list.rs"; af_owner = "Cursor"; af_variant = None; af_name = "ts"; af_type = "OffsetDateTime"; af_absent = [ "OffsetDateTime" ] };
    { af_crate = "rollout"; af_file = "rollout/src/list.rs"; af_owner = "AnchorState"; af_variant = None; af_name = "ts"; af_type = "OffsetDateTime"; af_absent = [ "OffsetDateTime" ] };
    { af_crate = "rollout"; af_file = "rollout/src/list.rs"; af_owner = "ThreadCandidate"; af_variant = None; af_name = "updated_at"; af_type = "Option<OffsetDateTime>"; af_absent = [ "OffsetDateTime" ] };
    { af_crate = "rollout"; af_file = "rollout/src/model_context.rs"; af_owner = "Call"; af_variant = None; af_name = "_arguments"; af_type = "IgnoredAny"; af_absent = [ "IgnoredAny" ] };
    { af_crate = "rollout"; af_file = "rollout/src/model_context.rs"; af_owner = "Call"; af_variant = None; af_name = "_result"; af_type = "Option<IgnoredAny>"; af_absent = [ "IgnoredAny" ] };
    { af_crate = "rollout"; af_file = "rollout/src/persistence_metrics.rs"; af_owner = "RolloutPersistenceTelemetry"; af_variant = None; af_name = "metrics"; af_type = "Option<MetricsClient>"; af_absent = [ "MetricsClient" ] };
    { af_crate = "rollout"; af_file = "rollout/src/recorder.rs"; af_owner = "RolloutWriterTask"; af_variant = None; af_name = "_writer_lock"; af_type = "Option<Arc<crate::WriterLockGuard>>"; af_absent = [ "WriterLockGuard" ] };
    { af_crate = "rollout"; af_file = "rollout/src/recorder.rs"; af_owner = "RolloutWriterState"; af_variant = None; af_name = "writer"; af_type = "Option<JsonlWriter>"; af_absent = [ "JsonlWriter" ] };
    { af_crate = "rollout"; af_file = "rollout/src/recorder.rs"; af_owner = "RolloutWriterState"; af_variant = None; af_name = "image_db"; af_type = "tokio::sync::OnceCell<crate::RolloutImageDb>"; af_absent = [ "OnceCell"; "RolloutImageDb" ] };
    { af_crate = "rollout"; af_file = "rollout/src/rollout_file_name.rs"; af_owner = "RolloutFileName"; af_variant = None; af_name = "timestamp"; af_type = "OffsetDateTime"; af_absent = [ "OffsetDateTime" ] };
    { af_crate = "rollout"; af_file = "rollout/src/sqlite_metrics.rs"; af_owner = "OtelDbTelemetry"; af_variant = None; af_name = "metrics"; af_type = "codex_otel::MetricsClient"; af_absent = [ "MetricsClient" ] };
    { af_crate = "rollout"; af_file = "rollout/src/writer_lock.rs"; af_owner = "WriterLockGuard"; af_variant = None; af_name = "coordinator"; af_type = "Arc<WriterLockCoordinator>"; af_absent = [ "WriterLockCoordinator" ] };
    { af_crate = "rollout"; af_file = "rollout/src/compression/read_diagnostics.rs"; af_owner = "DiagnosticDecoder"; af_variant = None; af_name = "decoder"; af_type = "zstd::stream::read::Decoder<'static, BufReader<Source>>"; af_absent = [ "BufReader" ] };
    { af_crate = "rollout"; af_file = "rollout/src/compression/read_diagnostics.rs"; af_owner = "DiagnosticDecoder"; af_variant = None; af_name = "failure"; af_type = "Option<FailureDetails>"; af_absent = [ "FailureDetails" ] };
    { af_crate = "rollout"; af_file = "rollout/src/search/snippet_matcher.rs"; af_owner = "RolloutSnippetMatcher"; af_variant = None; af_name = "patterns"; af_type = "Option<Arc<(Regex, Regex)>>"; af_absent = [ "Regex" ] };
    { af_crate = "state"; af_file = "state/src/log_db.rs"; af_owner = "LogDbLayer"; af_variant = None; af_name = "failure_reporter"; af_type = "Arc<RwLock<Arc<dyn LogWriteFailureReporter>>>"; af_absent = [ "LogWriteFailureReporter" ] };
    { af_crate = "state"; af_file = "state/src/runtime.rs"; af_owner = "StateRuntime"; af_variant = None; af_name = "pool"; af_type = "Arc<sqlx::SqlitePool>"; af_absent = [ "SqlitePool" ] };
    { af_crate = "state"; af_file = "state/src/runtime.rs"; af_owner = "StateRuntime"; af_variant = None; af_name = "logs_pool"; af_type = "Option<Arc<sqlx::SqlitePool>>"; af_absent = [ "SqlitePool" ] };
    { af_crate = "state"; af_file = "state/src/runtime.rs"; af_owner = "StateRuntime"; af_variant = None; af_name = "memories_v2"; af_type = "Arc<tokio::sync::OnceCell<MemoryStore>>"; af_absent = [ "OnceCell" ] };
    { af_crate = "state"; af_file = "state/src/runtime.rs"; af_owner = "StateRuntime"; af_variant = None; af_name = "thread_updated_at_millis"; af_type = "Arc<AtomicI64>"; af_absent = [ "AtomicI64" ] };
    { af_crate = "state"; af_file = "state/src/runtime.rs"; af_owner = "StateRuntime"; af_variant = None; af_name = "thread_recency_at_millis"; af_type = "Arc<AtomicI64>"; af_absent = [ "AtomicI64" ] };
    { af_crate = "state"; af_file = "state/src/runtime.rs"; af_owner = "ThreadHistoryDb"; af_variant = None; af_name = "pool"; af_type = "SqlitePool"; af_absent = [ "SqlitePool" ] };
    { af_crate = "state"; af_file = "state/src/sqlite.rs"; af_owner = "SqliteConfig"; af_variant = None; af_name = "is_nfs"; af_type = "Arc<OnceCell<bool>>"; af_absent = [ "OnceCell" ] };
    { af_crate = "state"; af_file = "state/src/sqlite.rs"; af_owner = "SqliteConfig"; af_variant = None; af_name = "logs_is_nfs"; af_type = "Arc<OnceCell<bool>>"; af_absent = [ "OnceCell" ] };
    { af_crate = "state"; af_file = "state/src/model/thread_metadata.rs"; af_owner = "ThreadMetadata"; af_variant = None; af_name = "git_origin_url"; af_type = "Option<SanitizedGitUrl>"; af_absent = [ "SanitizedGitUrl" ] };
    { af_crate = "state"; af_file = "state/src/model/thread_metadata_builder.rs"; af_owner = "ThreadMetadataBuilder"; af_variant = None; af_name = "git_origin_url"; af_type = "Option<SanitizedGitUrl>"; af_absent = [ "SanitizedGitUrl" ] };
    { af_crate = "state"; af_file = "state/src/runtime/goals.rs"; af_owner = "GoalStore"; af_variant = None; af_name = "pool"; af_type = "Arc<SqlitePool>"; af_absent = [ "SqlitePool" ] };
    { af_crate = "state"; af_file = "state/src/runtime/memories.rs"; af_owner = "MemoryStore"; af_variant = None; af_name = "pool"; af_type = "Arc<SqlitePool>"; af_absent = [ "SqlitePool" ] };
    { af_crate = "state"; af_file = "state/src/runtime/memories.rs"; af_owner = "MemoryStore"; af_variant = None; af_name = "state_pool"; af_type = "Arc<SqlitePool>"; af_absent = [ "SqlitePool" ] };
    { af_crate = "state"; af_file = "state/src/runtime/model_ids.rs"; af_owner = "SessionModelIdMapping"; af_variant = None; af_name = "store"; af_type = "Result<Arc<dyn SessionModelIdStore>>"; af_absent = [ "SessionModelIdStore" ] };
    { af_crate = "state"; af_file = "state/src/runtime/queued_items.rs"; af_owner = "SqliteQueueStore"; af_variant = None; af_name = "pool"; af_type = "Arc<SqlitePool>"; af_absent = [ "SqlitePool" ] };
    { af_crate = "state"; af_file = "state/src/runtime/queued_items.rs"; af_owner = "SqliteQueueStore"; af_variant = None; af_name = "change_version_connection"; af_type = "Arc<Mutex<Option<SqliteConnection>>>"; af_absent = [ "SqliteConnection" ] };
    { af_crate = "state"; af_file = "state/src/sqlite/private.rs"; af_owner = "PrivateDbPath"; af_variant = None; af_name = "_directory"; af_type = "std::os::windows::io::OwnedHandle"; af_absent = [ "OwnedHandle" ] };
    { af_crate = "state"; af_file = "state/src/sqlite/rollout_images.rs"; af_owner = "RolloutImageDb"; af_variant = None; af_name = "pool"; af_type = "SqlitePool"; af_absent = [ "SqlitePool" ] };
    { af_crate = "app-server-protocol"; af_file = "app-server-protocol/src/rpc.rs"; af_owner = "JSONRPCError"; af_variant = None; af_name = "error"; af_type = "JSONRPCErrorError"; af_absent = [ "JSONRPCErrorError" ] };
    { af_crate = "app-server-protocol"; af_file = "app-server-protocol/src/protocol/thread_history.rs"; af_owner = "PendingTurn"; af_variant = None; af_name = "items"; af_type = "Vec<ThreadItemPayload>"; af_absent = [ "ThreadItemPayload" ] };
    { af_crate = "app-server-protocol"; af_file = "app-server-protocol/src/protocol/v2/account.rs"; af_owner = "AccountSessionsSwitchResponse"; af_variant = (Some "Switched"); af_name = "sessions"; af_type = "AccountSessionsResponse"; af_absent = [ "AccountSessionsResponse" ] };
    { af_crate = "app-server-protocol"; af_file = "app-server-protocol/src/protocol/v2/bedrock.rs"; af_owner = "BedrockDiscoverResponse"; af_variant = None; af_name = "profiles"; af_type = "Vec<BedrockAwsProfile>"; af_absent = [ "BedrockAwsProfile" ] };
    { af_crate = "app-server-protocol"; af_file = "app-server-protocol/src/protocol/v2/bedrock.rs"; af_owner = "BedrockDiscoverResponse"; af_variant = None; af_name = "environment_credentials"; af_type = "Vec<BedrockEnvironmentCredential>"; af_absent = [ "BedrockEnvironmentCredential" ] };
    { af_crate = "app-server-protocol"; af_file = "app-server-protocol/src/protocol/v2/config.rs"; af_owner = "OtelExporter"; af_variant = (Some "OtlpHttp"); af_name = "headers"; af_type = "HashMap<String, SerdeRedactedString>"; af_absent = [ "SerdeRedactedString" ] };
    { af_crate = "app-server-protocol"; af_file = "app-server-protocol/src/protocol/v2/config.rs"; af_owner = "OtelExporter"; af_variant = (Some "OtlpGrpc"); af_name = "headers"; af_type = "HashMap<String, SerdeRedactedString>"; af_absent = [ "SerdeRedactedString" ] };
    { af_crate = "app-server-protocol"; af_file = "app-server-protocol/src/protocol/v2/environment.rs"; af_owner = "EnvironmentInfoResponse"; af_variant = None; af_name = "shell"; af_type = "EnvironmentShellInfo"; af_absent = [ "EnvironmentShellInfo" ] };
    { af_crate = "app-server-protocol"; af_file = "app-server-protocol/src/protocol/v2/environment.rs"; af_owner = "EnvironmentStatusResponse"; af_variant = None; af_name = "status"; af_type = "EnvironmentStatusKind"; af_absent = [ "EnvironmentStatusKind" ] };
    { af_crate = "app-server-protocol"; af_file = "app-server-protocol/src/protocol/v2/feedback.rs"; af_owner = "FeedbackUploadParams"; af_variant = None; af_name = "model_request_share"; af_type = "Option<FeedbackModelRequestShare>"; af_absent = [ "FeedbackModelRequestShare" ] };
    { af_crate = "app-server-protocol"; af_file = "app-server-protocol/src/protocol/v2/mcp.rs"; af_owner = "McpServerStatus"; af_variant = None; af_name = "tools"; af_type = "std::collections::HashMap<String, McpTool>"; af_absent = [ "McpTool" ] };
    { af_crate = "app-server-protocol"; af_file = "app-server-protocol/src/protocol/v2/mcp.rs"; af_owner = "McpServerStatus"; af_variant = None; af_name = "resource_templates"; af_type = "Vec<McpResourceTemplate>"; af_absent = [ "McpResourceTemplate" ] };
    { af_crate = "app-server-protocol"; af_file = "app-server-protocol/src/protocol/v2/mcp.rs"; af_owner = "McpResourceReadResponse"; af_variant = None; af_name = "contents"; af_type = "Vec<McpResourceContent>"; af_absent = [ "McpResourceContent" ] };
    { af_crate = "app-server-protocol"; af_file = "app-server-protocol/src/protocol/v2/mcp.rs"; af_owner = "McpServerElicitationRequestParams"; af_variant = None; af_name = "request"; af_type = "McpServerElicitationRequest"; af_absent = [ "McpServerElicitationRequest" ] };
    { af_crate = "app-server-protocol"; af_file = "app-server-protocol/src/protocol/v2/plugin.rs"; af_owner = "HookMetadata"; af_variant = None; af_name = "handler"; af_type = "HookHandlerMetadata"; af_absent = [ "HookHandlerMetadata" ] };
    { af_crate = "app-server-protocol"; af_file = "app-server-protocol/src/protocol/v2/remote_control.rs"; af_owner = "RemoteControlClientsListResponse"; af_variant = None; af_name = "data"; af_type = "Vec<RemoteControlClient>"; af_absent = [ "RemoteControlClient" ] };
    { af_crate = "app-server-protocol"; af_file = "app-server-protocol/src/protocol/v2/thread.rs"; af_owner = "ThreadBackgroundTerminalsListResponse"; af_variant = None; af_name = "data"; af_type = "Vec<ThreadBackgroundTerminal>"; af_absent = [ "ThreadBackgroundTerminal" ] };
    { af_crate = "app-server-protocol"; af_file = "app-server-protocol/src/protocol/v2/thread.rs"; af_owner = "ThreadSearchOccurrence"; af_variant = None; af_name = "snippet_match_range"; af_type = "ThreadSearchTextRange"; af_absent = [ "ThreadSearchTextRange" ] };
    { af_crate = "app-server-protocol"; af_file = "app-server-protocol/src/protocol/v2/thread.rs"; af_owner = "ThreadSearchOccurrencesResponse"; af_variant = None; af_name = "data"; af_type = "Vec<ThreadSearchOccurrence>"; af_absent = [ "ThreadSearchOccurrence" ] };
    { af_crate = "app-server-protocol"; af_file = "app-server-protocol/src/protocol/v2/thread.rs"; af_owner = "ThreadGuardianReviewParams"; af_variant = None; af_name = "root_evidence"; af_type = "Option<GuardianRootEvidence>"; af_absent = [ "GuardianRootEvidence" ] };
    { af_crate = "app-server-protocol"; af_file = "app-server-protocol/src/protocol/v2/thread.rs"; af_owner = "GuardianRootEvidence"; af_variant = None; af_name = "messages"; af_type = "Vec<GuardianRootEvidenceMessage>"; af_absent = [ "GuardianRootEvidenceMessage" ] };
    { af_crate = "app-server-protocol"; af_file = "app-server-protocol/src/protocol/v2/thread.rs"; af_owner = "ThreadGuardianReviewResponse"; af_variant = None; af_name = "assessment"; af_type = "ThreadGuardianAssessment"; af_absent = [ "ThreadGuardianAssessment" ] };
    { af_crate = "app-server-protocol"; af_file = "app-server-protocol/src/protocol/v2/user_verification.rs"; af_owner = "UserVerificationErrorDetails"; af_variant = (Some "InvalidRequest"); af_name = "reason"; af_type = "UserVerificationInvalidRequestReason"; af_absent = [ "UserVerificationInvalidRequestReason" ] };
    { af_crate = "app-server-protocol"; af_file = "app-server-protocol/src/protocol/v2/user_verification.rs"; af_owner = "UserVerificationErrorDetails"; af_variant = (Some "Cancelled"); af_name = "reason"; af_type = "UserVerificationCancellationReason"; af_absent = [ "UserVerificationCancellationReason" ] };
    { af_crate = "app-server-protocol"; af_file = "app-server-protocol/src/protocol/v2/user_verification.rs"; af_owner = "UserVerificationErrorDetails"; af_variant = (Some "Failed"); af_name = "reason"; af_type = "UserVerificationFailureReason"; af_absent = [ "UserVerificationFailureReason" ] };
    { af_crate = "utils/path-uri"; af_file = "utils/path-uri/src/registered_path.rs"; af_owner = "RegisteredPath"; af_variant = None; af_name = "environment_id"; af_type = "RegisteredEnvironmentId"; af_absent = [ "RegisteredEnvironmentId" ] };
  ]

let checks =
  [
    ( "crate census totals reconcile",
      List.fold_left (fun a c -> a + c.cc_fields) 0 crate_censuses
      = layer_census.lc_fields
      && List.fold_left (fun a c -> a + c.cc_affected_fields) 0
           crate_censuses
         = layer_census.lc_affected_fields
      && layer_census.lc_struct_fields + layer_census.lc_variant_fields
         = layer_census.lc_fields
      && layer_census.lc_fields - layer_census.lc_round31_fields
         = layer_census.lc_recount_delta );
    ( "shape census totals reconcile",
      shape_census.sc_option_depth_0 + shape_census.sc_option_depth_1
      + shape_census.sc_option_depth_2
      = layer_census.lc_fields
      && shape_census.sc_generic_depth_0 + shape_census.sc_generic_depth_1
         + shape_census.sc_generic_depth_2
         + shape_census.sc_generic_depth_3
         = layer_census.lc_fields
      && List.fold_left (fun a (_, n) -> a + n) 0 head_census
         = layer_census.lc_fields );
    ( "absent registry agrees with surface descriptors",
      List.length absent_components = layer_census.lc_absent_components
      && List.fold_left (fun a c -> a + c.ac_occurrences) 0
           absent_components
         = layer_census.lc_absent_occurrences
      && List.sort compare
           (List.map (fun c -> (c.ac_name, c.ac_occurrences))
              absent_components)
         = List.sort compare
             (List.map
                (fun (d : S.component_descriptor) ->
                  (d.cd_name, d.cd_occurrences))
                S.all_descriptors) );
    ( "affected field registry shape agreement",
      List.length affected_fields = layer_census.lc_affected_fields
      && List.for_all
           (fun af ->
             af.af_absent <> []
             && List.for_all
                  (fun name ->
                    List.mem name (S.components_of_type af.af_type)
                    && List.exists
                         (fun c -> c.ac_name = name)
                         absent_components)
                  af.af_absent)
           affected_fields );
    ( "affected occurrences reconcile with absent total",
      (* one field carries two absent components
         (RolloutWriterState.image_db: OnceCell + RolloutImageDb),
         so 103 fields carry 104 component occurrences *)
      List.fold_left
        (fun a af -> a + List.length af.af_absent)
        0 affected_fields
      = layer_census.lc_absent_occurrences );
  ]

let check_count = List.length checks
