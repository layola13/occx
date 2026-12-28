(* Completeness round 33 (2026-12-25), protocol line: derive-set
   layer.  Census (codex_derive_set_census.ml): 1,934 type
   declarations (1,395 struct, 539 enum), 1,840 with a derive
   set, 94 with none, 144 distinct sets, 12,679 per-type trait
   memberships.  Lexical derive attrs are 1,826 with 12,499
   trait occurrences: the delta against per-type membership is
   the v2_enum_from_core macro template (1 attr, 9 traits,
   instantiated by 21 app-server enums whose sets are recorded
   expanded in the registry) plus the second derive(Default)
   attr on app-server SessionSource.  The one cfg_attr is
   #[cfg_attr(test, derive(Debug, PartialEq, Eq,
   serde::Serialize))] on PrecomputedExports (test-only, so not
   in its production set: Deserialize only).

   Absent at round start: no per-type derive-set home existed
   for any of the 1,840 deriving types, and the rare-trait
   obligations (Display 33, Ord/PartialOrd 12, Hash 52,
   IntoStaticStr 5 + EnumDiscriminants 1, EnumIter 5,
   AsRefStr/EnumString 1, FromRow 2) had no exact-name bodies.
   This module homes the trait-obligation engine and the rare
   bodies; the registries home every type's set.  Common-trait
   semantics were already bodied in production: Clone/Copy are
   OCaml value semantics, PartialEq/Eq structural equality
   (ProfileWorkspaceRoot is the one Eq-without-PartialEq type;
   its manual PartialEq impl is the equality body),
   Serialize/Deserialize the wire codecs, JsonSchema/TS the
   schema/TS generators, Debug the debug renderings,
   ExperimentalApi codex_experimental_api_registry, Default
   the *_default bodies (62 enum #[default] variants, 171
   struct field-default sets).  ococ overlap registered only;
   nothing reused. *)

module Aux = Codex_protocol_auxiliary_types
module Approvals = Codex_approvals
module Payloads = Codex_event_payloads

(* ---- trait obligation engine ---- *)

type trait_obligation =
  | Value_semantics (* Clone, Copy *)
  | Debug_rendering (* Debug, incl. derive_more::Debug *)
  | Structural_equality (* PartialEq, Eq *)
  | Wire_codec (* Serialize, Deserialize *)
  | Schema_generation (* JsonSchema, TS *)
  | Default_value (* Default *)
  | Hash_consistency (* Hash: equal values hash equal *)
  | Total_order (* PartialOrd, Ord: declaration/field order *)
  | Display_string (* Display, IntoStaticStr, AsRefStr *)
  | Variant_iteration (* EnumIter *)
  | Variant_parsing (* EnumString *)
  | Discriminant_type (* EnumDiscriminants *)
  | Error_message (* thiserror Error *)
  | Row_decoding (* sqlx FromRow *)
  | Experimental_gating (* ExperimentalApi *)

let obligation_of_trait = function
  | "Clone" | "Copy" -> Some Value_semantics
  | "Debug" -> Some Debug_rendering
  | "PartialEq" | "Eq" -> Some Structural_equality
  | "Serialize" | "Deserialize" -> Some Wire_codec
  | "JsonSchema" | "TS" -> Some Schema_generation
  | "Default" -> Some Default_value
  | "Hash" -> Some Hash_consistency
  | "PartialOrd" | "Ord" -> Some Total_order
  | "Display" | "IntoStaticStr" | "AsRefStr" -> Some Display_string
  | "EnumIter" -> Some Variant_iteration
  | "EnumString" -> Some Variant_parsing
  | "EnumDiscriminants" -> Some Discriminant_type
  | "Error" -> Some Error_message
  | "FromRow" -> Some Row_decoding
  | "ExperimentalApi" -> Some Experimental_gating
  | _ -> None

let known_traits =
  [
    "AsRefStr"; "Clone"; "Copy"; "Debug"; "Default"; "Deserialize";
    "Display"; "EnumDiscriminants"; "EnumIter"; "EnumString"; "Eq";
    "Error"; "ExperimentalApi"; "FromRow"; "Hash"; "IntoStaticStr";
    "JsonSchema"; "Ord"; "PartialEq"; "PartialOrd"; "Serialize"; "TS";
  ]

(* Consistency laws a derived set must satisfy upstream.
   Returns the violated law names; [] for every registry entry
   except ProfileWorkspaceRoot (Eq with manual PartialEq). *)
let derive_set_violations traits =
  let has t = List.mem t traits in
  List.filter_map
    (fun (law, ok) -> if ok then None else Some law)
    [
      ("copy_implies_clone", (not (has "Copy")) || has "Clone");
      ("eq_implies_partial_eq", (not (has "Eq")) || has "PartialEq");
      ("ord_implies_partial_ord", (not (has "Ord")) || has "PartialOrd");
      ("ord_implies_eq", (not (has "Ord")) || has "Eq");
      ("partial_ord_implies_partial_eq",
       (not (has "PartialOrd")) || has "PartialEq");
      ("hash_implies_eq", (not (has "Hash")) || has "Eq");
    ]

(* ---- strum rename engine (heck word splitting) ---- *)

let heck_words s =
  let n = String.length s in
  let is_upper c = c >= 'A' && c <= 'Z' in
  let is_lower c = c >= 'a' && c <= 'z' in
  let is_digit c = c >= '0' && c <= '9' in
  let rec go i cur acc =
    if i >= n then List.rev (if cur = "" then acc else cur :: acc)
    else
      let c = s.[i] in
      let boundary =
        is_upper c && cur <> ""
        && (is_lower cur.[String.length cur - 1]
            || is_digit cur.[String.length cur - 1]
            || (i + 1 < n && is_lower s.[i + 1]))
      in
      if boundary then go (i + 1) (String.make 1 c) (cur :: acc)
      else go (i + 1) (cur ^ String.make 1 c) acc
  in
  go 0 "" []

type strum_rule =
  | Strum_verbatim
  | Strum_snake_case
  | Strum_kebab_case
  | Strum_camel_case
  | Strum_lowercase

let strum_apply rule variant =
  match rule with
  | Strum_verbatim -> variant
  | Strum_lowercase -> String.lowercase_ascii variant
  | Strum_snake_case ->
      String.concat "_" (List.map String.lowercase_ascii (heck_words variant))
  | Strum_kebab_case ->
      String.concat "-" (List.map String.lowercase_ascii (heck_words variant))
  | Strum_camel_case -> (
      match heck_words variant with
      | [] -> ""
      | first :: rest ->
          String.lowercase_ascii first
          ^ String.concat ""
              (List.map
                 (fun w ->
                   String.capitalize_ascii (String.lowercase_ascii w))
                 rest))

(* ---- Display / IntoStaticStr / AsRefStr bodies ----
   (variant, rendered) per type.  Payloads are ignored by strum
   Display unless a to_string attr says otherwise; none of the
   33 Display types has one.  Where display differs from the
   serde wire form it is called out: AuthMode, ExecCommandSource
   and ReviewDecision have no serialize_all (verbatim variant
   names; AuthMode's later variants carry explicit strum
   serialize spellings), EventMsg TurnStarted/TurnComplete
   render turn_started/turn_complete against wire
   task_started/task_complete, MultiAgentMode/AskForApproval
   drop payloads.  Production bodies for the three verbatim
   types live in their home modules and are pinned below. *)


let auth_mode_display_table =
  [
    ("ApiKey", "ApiKey"); ("Chatgpt", "Chatgpt");
    ("ChatgptAuthTokens", "chatgptAuthTokens"); ("Headers", "headers");
    ("AgentIdentity", "agentIdentity"); ("PersonalAccessToken", "personalAccessToken");
    ("BedrockApiKey", "bedrockApiKey"); ("BedrockAccessKeys", "bedrockAccessKeys");
  ]

let auto_compact_token_limit_scope_display =
  [
    ("Total", "total"); ("BodyAfterPrefix", "body_after_prefix");
  ]

let reasoning_summary_display =
  [
    ("Auto", "auto"); ("Concise", "concise");
    ("Detailed", "detailed"); ("None", "none");
  ]

let verbosity_display =
  [
    ("Low", "low"); ("Medium", "medium");
    ("High", "high");
  ]

let sandbox_mode_display =
  [
    ("ReadOnly", "read-only"); ("WorkspaceWrite", "workspace-write");
    ("DangerFullAccess", "danger-full-access");
  ]

let approvals_reviewer_display =
  [
    ("User", "user"); ("AutoReview", "auto_review");
  ]

let windows_sandbox_level_display =
  [
    ("Disabled", "disabled"); ("RestrictedToken", "restricted-token");
    ("Elevated", "elevated");
  ]

let personality_display =
  [
    ("None", "none"); ("Friendly", "friendly");
    ("Pragmatic", "pragmatic");
  ]

let multi_agent_mode_display =
  [
    ("Custom", "custom"); ("ExplicitRequestOnly", "explicitRequestOnly");
    ("Proactive", "proactive");
  ]

let web_search_mode_display =
  [
    ("Disabled", "disabled"); ("Cached", "cached");
    ("Indexed", "indexed"); ("Live", "live");
  ]

let tool_exposure_surface_display =
  [
    ("CodeMode", "code_mode"); ("Deferred", "deferred");
    ("Direct", "direct");
  ]

let web_search_context_size_display =
  [
    ("Low", "low"); ("Medium", "medium");
    ("High", "high");
  ]

let web_search_user_location_type_display =
  [
    ("Approximate", "approximate");
  ]

let service_tier_display =
  [
    ("Fast", "fast"); ("Flex", "flex");
  ]

let forced_login_method_display_table =
  [
    ("Chatgpt", "chatgpt"); ("Api", "api");
  ]

let trust_level_display =
  [
    ("Trusted", "trusted"); ("Untrusted", "untrusted");
  ]

let alt_screen_mode_display =
  [
    ("Auto", "auto"); ("Always", "always");
    ("Never", "never");
  ]

let input_modality_display =
  [
    ("Text", "text"); ("Image", "image");
    ("Audio", "audio");
  ]

let model_visibility_display =
  [
    ("List", "list"); ("Hide", "hide");
    ("None", "none");
  ]

let config_shell_tool_type_display =
  [
    ("UnifiedExec", "unified_exec"); ("Disabled", "disabled");
  ]

let network_sandbox_policy_display =
  [
    ("Restricted", "restricted"); ("Enabled", "enabled");
  ]

let file_system_access_mode_display =
  [
    ("Read", "read"); ("Write", "write");
    ("Deny", "deny");
  ]

let file_system_sandbox_kind_display =
  [
    ("Restricted", "restricted"); ("Unrestricted", "unrestricted");
    ("ExternalSandbox", "external-sandbox");
  ]

let ask_for_approval_display =
  [
    ("UnlessTrusted", "untrusted"); ("OnRequest", "on-request");
    ("Granular", "granular"); ("Never", "never");
  ]

let network_access_display =
  [
    ("Restricted", "restricted"); ("Enabled", "enabled");
  ]

let sandbox_policy_display =
  [
    ("DangerFullAccess", "danger-full-access"); ("ReadOnly", "read-only");
    ("ExternalSandbox", "external-sandbox"); ("WorkspaceWrite", "workspace-write");
  ]

let exec_command_source_display_table =
  [
    ("Agent", "Agent"); ("UserShell", "UserShell");
    ("UnifiedExecStartup", "UnifiedExecStartup"); ("UnifiedExecInteraction", "UnifiedExecInteraction");
  ]

let review_decision_display_table =
  [
    ("Approved", "Approved"); ("ApprovedExecpolicyAmendment", "ApprovedExecpolicyAmendment");
    ("ApprovedForSession", "ApprovedForSession"); ("ApprovedMcpPolicyAmendment", "ApprovedMcpPolicyAmendment");
    ("NetworkPolicyAmendment", "NetworkPolicyAmendment"); ("Denied", "Denied");
    ("TimedOut", "TimedOut"); ("Abort", "Abort");
  ]

let directional_thread_spawn_edge_status_display =
  [
    ("Open", "open"); ("Closed", "closed");
  ]

let agent_error_context_into_static_str =
  [
    ("ExecutionCapacity", "execution_capacity"); ("ResidencyCapacity", "residency_capacity");
    ("RegistryCapacity", "registry_capacity"); ("DuplicatePath", "duplicate_path");
    ("NicknameUnavailable", "nickname_unavailable"); ("ManagerUnavailable", "manager_unavailable");
    ("RuntimeShutdown", "runtime_shutdown"); ("ForkHistory", "fork_history");
    ("ChildStartup", "child_startup"); ("InputAdmission", "input_admission");
  ]

let guardian_review_reason_into_static_str =
  [
    ("Policy", "policy"); ("FreshRequired", "fresh_required");
    ("MissingScore", "missing_score"); ("StaleScore", "stale_score");
    ("InvalidScore", "invalid_score"); ("IncompatibleCompaction", "incompatible_compaction");
    ("ElevatedRisk", "elevated_risk"); ("ScoringFailure", "scoring_failure");
    ("AuthorizationChanged", "authorization_changed"); ("Unknown", "unknown");
  ]

let agent_status_into_static_str =
  [
    ("PendingInit", "pending_init"); ("Running", "running");
    ("Interrupted", "interrupted"); ("Completed", "completed");
    ("Errored", "errored"); ("Shutdown", "shutdown");
    ("NotFound", "not_found");
  ]

let codex_error_info_into_static_str =
  [
    ("ContextWindowExceeded", "context_window_exceeded"); ("SessionBudgetExceeded", "session_budget_exceeded");
    ("UsageLimitExceeded", "usage_limit_exceeded"); ("ApiKeySpendLimitExceeded", "api_key_spend_limit_exceeded");
    ("ProjectSpendLimitExceeded", "project_spend_limit_exceeded"); ("OrganizationSpendLimitExceeded", "organization_spend_limit_exceeded");
    ("GatewaySpendLimitExceeded", "gateway_spend_limit_exceeded"); ("RateLimitExceeded", "rate_limit_exceeded");
    ("FlexUnavailable", "flex_unavailable"); ("ServerOverloaded", "server_overloaded");
    ("ModelNotFound", "model_not_found"); ("PolicyCapacityUnavailable", "policy_capacity_unavailable");
    ("InferenceHookDenied", "inference_hook_denied"); ("CyberPolicy", "cyber_policy");
    ("BioPolicy", "bio_policy"); ("MisalignmentPolicyViolation", "misalignment_policy_violation");
    ("TooManyDenials", "too_many_denials"); ("HttpConnectionFailed", "http_connection_failed");
    ("ResponseStreamConnectionFailed", "response_stream_connection_failed"); ("InternalServerError", "internal_server_error");
    ("Unauthorized", "unauthorized"); ("BadRequest", "bad_request");
    ("InvalidPrompt", "invalid_prompt"); ("SandboxError", "sandbox_error");
    ("ResponseStreamDisconnected", "response_stream_disconnected"); ("ResponseTooManyFailedAttempts", "response_too_many_failed_attempts");
    ("ActiveTurnNotSteerable", "active_turn_not_steerable"); ("ThreadRollbackFailed", "thread_rollback_failed");
    ("Other", "other");
  ]

let turn_abort_reason_into_static_str =
  [
    ("Interrupted", "interrupted"); ("Replaced", "replaced");
    ("ReviewEnded", "review_ended"); ("BudgetLimited", "budget_limited");
  ]

(* EventMsg: strum snake_case over variant names (88). *)

let event_msg_display =
  [
    ("Error", "error"); ("Warning", "warning");
    ("AuthRecoveryStarted", "auth_recovery_started"); ("AuthRecoveryCompleted", "auth_recovery_completed");
    ("GuardianWarning", "guardian_warning"); ("RealtimeConversationStarted", "realtime_conversation_started");
    ("RealtimeConversationRealtime", "realtime_conversation_realtime"); ("RealtimeConversationClosed", "realtime_conversation_closed");
    ("RealtimeConversationSdp", "realtime_conversation_sdp"); ("ModelReroute", "model_reroute");
    ("ModelVerification", "model_verification"); ("TurnModerationMetadata", "turn_moderation_metadata");
    ("SafetyBuffering", "safety_buffering"); ("ContextCompacted", "context_compacted");
    ("ThreadRolledBack", "thread_rolled_back"); ("TurnStarted", "turn_started");
    ("ThreadSettingsApplied", "thread_settings_applied"); ("TurnComplete", "turn_complete");
    ("TokenCount", "token_count"); ("AgentMessage", "agent_message");
    ("UserMessage", "user_message"); ("AgentReasoning", "agent_reasoning");
    ("AgentReasoningRawContent", "agent_reasoning_raw_content"); ("AgentReasoningSectionBreak", "agent_reasoning_section_break");
    ("SessionConfigured", "session_configured"); ("EnvironmentConnected", "environment_connected");
    ("EnvironmentDisconnected", "environment_disconnected"); ("ThreadGoalUpdated", "thread_goal_updated");
    ("ThreadQueueChanged", "thread_queue_changed"); ("McpStartupUpdate", "mcp_startup_update");
    ("McpStartupComplete", "mcp_startup_complete"); ("McpToolCallBegin", "mcp_tool_call_begin");
    ("McpToolCallProgress", "mcp_tool_call_progress"); ("McpToolCallEnd", "mcp_tool_call_end");
    ("WebSearchBegin", "web_search_begin"); ("WebSearchEnd", "web_search_end");
    ("ImageGenerationBegin", "image_generation_begin"); ("ImageGenerationEnd", "image_generation_end");
    ("ExecCommandBegin", "exec_command_begin"); ("ExecCommandOutputDelta", "exec_command_output_delta");
    ("TerminalInteraction", "terminal_interaction"); ("ExecCommandEnd", "exec_command_end");
    ("ViewImageToolCall", "view_image_tool_call"); ("ExecApprovalRequest", "exec_approval_request");
    ("NetworkApprovalResolved", "network_approval_resolved"); ("PermissionReplyError", "permission_reply_error");
    ("RequestPermissions", "request_permissions"); ("RequestUserInput", "request_user_input");
    ("DynamicToolCallRequest", "dynamic_tool_call_request"); ("DynamicToolCallResponse", "dynamic_tool_call_response");
    ("ElicitationRequest", "elicitation_request"); ("ElicitationAbandoned", "elicitation_abandoned");
    ("ApplyPatchApprovalRequest", "apply_patch_approval_request"); ("GuardianAssessment", "guardian_assessment");
    ("DeprecationNotice", "deprecation_notice"); ("StreamError", "stream_error");
    ("PatchApplyBegin", "patch_apply_begin"); ("PatchApplyUpdated", "patch_apply_updated");
    ("PatchApplyEnd", "patch_apply_end"); ("TurnDiff", "turn_diff");
    ("RealtimeConversationListVoicesResponse", "realtime_conversation_list_voices_response"); ("PlanUpdate", "plan_update");
    ("TurnAborted", "turn_aborted"); ("ShutdownComplete", "shutdown_complete");
    ("EnteredReviewMode", "entered_review_mode"); ("ExitedReviewMode", "exited_review_mode");
    ("RawResponseItem", "raw_response_item"); ("RawResponseCompleted", "raw_response_completed");
    ("PrivateSessionEvent", "private_session_event"); ("ItemStarted", "item_started");
    ("ItemCompleted", "item_completed"); ("HookStarted", "hook_started");
    ("HookCompleted", "hook_completed"); ("AgentMessageContentDelta", "agent_message_content_delta");
    ("PlanDelta", "plan_delta"); ("ReasoningContentDelta", "reasoning_content_delta");
    ("ReasoningRawContentDelta", "reasoning_raw_content_delta"); ("CollabAgentSpawnBegin", "collab_agent_spawn_begin");
    ("CollabAgentSpawnEnd", "collab_agent_spawn_end"); ("CollabAgentInteractionBegin", "collab_agent_interaction_begin");
    ("CollabAgentInteractionEnd", "collab_agent_interaction_end"); ("CollabWaitingBegin", "collab_waiting_begin");
    ("CollabWaitingEnd", "collab_waiting_end"); ("CollabCloseBegin", "collab_close_begin");
    ("CollabCloseEnd", "collab_close_end"); ("CollabResumeBegin", "collab_resume_begin");
    ("CollabResumeEnd", "collab_resume_end"); ("SubAgentActivity", "sub_agent_activity");
  ]

(* ServerNotification: strum serialize = wire method (90). *)

let server_notification_display =
  [
    ("Error", "error"); ("ThreadStarted", "thread/started");
    ("ThreadStatusChanged", "thread/status/changed"); ("ThreadReadStateChanged", "thread/readState/changed");
    ("ThreadArchived", "thread/archived"); ("ThreadDeleted", "thread/deleted");
    ("ThreadUnarchived", "thread/unarchived"); ("ThreadClosed", "thread/closed");
    ("ThreadReverted", "thread/reverted"); ("SkillsChanged", "skills/changed");
    ("ThreadNameUpdated", "thread/name/updated"); ("ThreadSectionChanged", "thread/section/changed");
    ("ThreadAttachmentUpdated", "thread/attachment/updated"); ("ThreadGoalUpdated", "thread/goal/updated");
    ("ThreadPredictionUpdated", "thread/prediction/updated"); ("ThreadGoalCleared", "thread/goal/cleared");
    ("ThreadQueueChanged", "thread/queue/changed"); ("ProjectChanged", "project/changed");
    ("ThreadProjectUpdated", "thread/project/updated"); ("EnvironmentConnected", "thread/environment/connected");
    ("EnvironmentDisconnected", "thread/environment/disconnected"); ("ThreadSettingsUpdated", "thread/settings/updated");
    ("ThreadTokenUsageUpdated", "thread/tokenUsage/updated"); ("ThreadSampleTextDelta", "thread/sample/textDelta");
    ("TurnStarted", "turn/started"); ("HookStarted", "hook/started");
    ("TurnCompleted", "turn/completed"); ("HookCompleted", "hook/completed");
    ("TurnDiffUpdated", "turn/diff/updated"); ("TurnPlanUpdated", "turn/plan/updated");
    ("ItemStarted", "item/started"); ("ItemGuardianApprovalReviewStarted", "item/autoApprovalReview/started");
    ("ItemGuardianApprovalReviewCompleted", "item/autoApprovalReview/completed"); ("StrictReviewRequired", "autoApprovalReview/strictReviewRequired");
    ("ItemCompleted", "item/completed"); ("RawResponseItemCompleted", "rawResponseItem/completed");
    ("RawResponseCompleted", "rawResponse/completed"); ("AgentMessageDelta", "item/agentMessage/delta");
    ("PlanDelta", "item/plan/delta"); ("CommandExecOutputDelta", "command/exec/outputDelta");
    ("ProcessOutputDelta", "process/outputDelta"); ("ThreadSearchPartial", "thread/search/partial");
    ("ProcessExited", "process/exited"); ("CommandExecutionOutputDelta", "item/commandExecution/outputDelta");
    ("TerminalInteraction", "item/commandExecution/terminalInteraction"); ("FileChangeOutputDelta", "item/fileChange/outputDelta");
    ("FileChangePatchUpdated", "item/fileChange/patchUpdated"); ("ServerRequestResolved", "serverRequest/resolved");
    ("McpToolCallProgress", "item/mcpToolCall/progress"); ("McpServerOauthLoginCompleted", "mcpServer/oauthLogin/completed");
    ("McpServerStatusUpdated", "mcpServer/startupStatus/updated"); ("McpServerEventStream", "mcpServer/event/stream/notification");
    ("AccountUpdated", "account/updated"); ("GatewayOAuthChanged", "account/gatewayOAuth/changed");
    ("AccountRateLimitsUpdated", "account/rateLimits/updated"); ("AppListUpdated", "app/list/updated");
    ("RemoteControlStatusChanged", "remoteControl/status/changed"); ("ExternalAgentConfigImportProgress", "externalAgentConfig/import/progress");
    ("ExternalAgentConfigImportCompleted", "externalAgentConfig/import/completed"); ("FsChanged", "fs/changed");
    ("ReasoningSummaryTextDelta", "item/reasoning/summaryTextDelta"); ("ReasoningSummaryPartAdded", "item/reasoning/summaryPartAdded");
    ("ReasoningTextDelta", "item/reasoning/textDelta"); ("ContextCompacted", "thread/compacted");
    ("ModelRerouted", "model/rerouted"); ("ModelVerification", "model/verification");
    ("AuthRecoveryStarted", "modelProvider/authRecoveryStarted"); ("AuthRecoveryCompleted", "modelProvider/authRecoveryCompleted");
    ("TurnModerationMetadata", "turn/moderationMetadata"); ("ModelSafetyBufferingUpdated", "model/safetyBuffering/updated");
    ("Warning", "warning"); ("GuardianWarning", "guardianWarning");
    ("DeprecationNotice", "deprecationNotice"); ("ConfigWarning", "configWarning");
    ("FuzzyFileSearchSessionUpdated", "fuzzyFileSearch/sessionUpdated"); ("FuzzyFileSearchSessionCompleted", "fuzzyFileSearch/sessionCompleted");
    ("ThreadRealtimeStarted", "thread/realtime/started"); ("ThreadRealtimeItemAdded", "thread/realtime/itemAdded");
    ("ThreadRealtimeItemStarted", "thread/realtime/item/started"); ("ThreadRealtimeItemTranscriptDelta", "thread/realtime/item/transcript/delta");
    ("ThreadRealtimeItemCompleted", "thread/realtime/item/completed"); ("ThreadRealtimeTranscriptDelta", "thread/realtime/transcript/delta");
    ("ThreadRealtimeTranscriptDone", "thread/realtime/transcript/done"); ("ThreadRealtimeOutputAudioDelta", "thread/realtime/outputAudio/delta");
    ("ThreadRealtimeSdp", "thread/realtime/sdp"); ("ThreadRealtimeError", "thread/realtime/error");
    ("ThreadRealtimeClosed", "thread/realtime/closed"); ("WindowsWorldWritableWarning", "windows/worldWritableWarning");
    ("WindowsSandboxSetupCompleted", "windowsSandbox/setupCompleted"); ("AccountLoginCompleted", "");
  ]

(* ClientNotification: camelCase, one variant. *)

let client_notification_display =
  [
    ("Initialized", "initialized");
  ]

(* CodexErrKind discriminants of CodexErrorDetails: strum
   snake_case with two explicit serialize overrides. *)

let codex_err_kind_into_static_str =
  [
    ("TurnAborted", "turn_aborted"); ("SessionBudgetExceeded", "session_budget_exceeded");
    ("Stream", "stream"); ("WebsocketMessageTooLarge", "websocket_message_too_large");
    ("ContentFilter", "content_filter"); ("ResponseIncomplete", "response_incomplete");
    ("RateLimitExceeded", "rate_limit_exceeded"); ("ContextWindowExceeded", "context_window_exceeded");
    ("ThreadNotFound", "thread_not_found"); ("AgentLimitReached", "agent_limit_reached");
    ("SessionConfiguredNotFirstEvent", "session_configured_not_first_event"); ("Timeout", "timeout");
    ("RequestTimeout", "request_timeout"); ("Spawn", "spawn");
    ("Interrupted", "interrupted"); ("WorkspaceAccessDenied", "workspace_access_denied");
    ("AccessProgramNotEnabled", "access_program_not_enabled"); ("StrongSessionRequired", "strong_session_required");
    ("UnexpectedStatus", "unexpected_status"); ("InvalidRequest", "invalid_request");
    ("InvalidAudioInput", "invalid_audio_input"); ("ModelNotFound", "model_not_found");
    ("InvalidPrompt", "invalid_prompt"); ("InferenceHookDenied", "inference_hook_denied");
    ("ContentPolicyViolation", "content_policy_violation"); ("ToolCollision", "tool_collision");
    ("InvalidImageRequest", "invalid_image_request"); ("UsageLimitReached", "usage_limit_reached");
    ("ServerOverloaded", "server_overloaded"); ("PolicyCapacityUnavailable", "policy_capacity_unavailable");
    ("FlexUnavailable", "flex_unavailable"); ("CyberPolicy", "cyber_policy");
    ("BioPolicy", "bio_policy"); ("MisalignmentPolicyViolation", "misalignment_policy_violation");
    ("ResponseStreamFailed", "response_stream_failed"); ("ConnectionFailed", "connection_failed");
    ("QuotaExceeded", "quota_exceeded"); ("APISpendLimitExceeded", "api_spend_limit_exceeded");
    ("GatewaySpendLimitExceeded", "gateway_spend_limit_exceeded"); ("UsageNotIncluded", "usage_not_included");
    ("InternalServerError", "internal_server_error"); ("RetryLimit", "retry_limit");
    ("InternalAgentDied", "internal_agent_died"); ("Sandbox", "sandbox");
    ("LinuxSandboxExecutableNotProvided", "landlock_sandbox_executable_not_provided"); ("UnsupportedOperation", "unsupported_operation");
    ("RefreshTokenFailed", "refresh_token_failed"); ("GatewayLoginRequired", "gateway_login_required");
    ("Fatal", "fatal"); ("UsageAccountingFailed", "usage_accounting_failed");
    ("Io", "io"); ("Json", "json");
    ("TokioJoin", "tokio_join"); ("EnvVar", "env_var");
  ]


let display_of table variant = List.assoc_opt variant table

(* EnumString for DirectionalThreadSpawnEdgeStatus is the exact
   inverse of its AsRefStr/Display table; unknown spellings are
   the strum ParseError (VariantNotFound). *)
let directional_thread_spawn_edge_status_of_str s =
  match
    List.find_opt
      (fun (_, rendered) -> rendered = s)
      directional_thread_spawn_edge_status_display
  with
  | Some (variant, _) -> Ok variant
  | None -> Error "VariantNotFound"

(* ---- EnumIter bodies (declaration order) ---- *)

let personality_iter = [ "None"; "Friendly"; "Pragmatic" ]
let input_modality_iter = [ "Text"; "Image"; "Audio" ]
let model_visibility_iter = [ "List"; "Hide"; "None" ]
let config_shell_tool_type_iter = [ "UnifiedExec"; "Disabled" ]

let hook_event_name_iter =
  [
    "PreToolUse"; "PermissionRequest"; "PostToolUse"; "PreCompact";
    "PostCompact"; "SessionStart"; "SessionEnd"; "UserPromptSubmit";
    "SubagentStart"; "SubagentStop"; "Stop"; "Interrupt";
    "PreModelRequest"; "PostModelRequest";
  ]

(* ---- Ord bodies ----
   Derived Ord: enums by declaration order then payload, structs
   field by field in declaration order, newtypes by inner value.
   PathBuf Ord is component-wise, not byte-wise. *)

let rank_of table variant =
  let rec go i = function
    | [] -> None
    | v :: rest -> if v = variant then Some i else go (i + 1) rest
  in
  go 0 table

let compare_by_rank table a b =
  match (rank_of table a, rank_of table b) with
  | Some x, Some y -> compare x y
  | _ -> invalid_arg "compare_by_rank: unknown variant"

let thread_turn_metadata_resource_activity_order =
  [ "Read"; "Created"; "Updated" ]

let personality_order = personality_iter
let file_system_access_mode_order = [ "Read"; "Write"; "Deny" ]

let realtime_voice_order =
  [
    "Alloy"; "Arbor"; "Ash"; "Aube"; "Ballad"; "Breeze"; "Bubbie";
    "Cedar"; "Coral"; "Cove"; "Echo"; "Ember"; "Haetsal"; "Hanul";
    "Himari"; "Juniper"; "Leher"; "Maple"; "Marin"; "Miko"; "Neer";
    "Porto"; "Rindo"; "Rio"; "Rivage"; "Sage"; "Selva"; "Shimmer";
    "Sol"; "Sonna"; "Spruce"; "Tinta"; "Vale"; "Verse"; "Viola";
  ]

(* RequestId: String(_) < Integer(_) regardless of payload. *)
type request_id_order_key = Req_string of string | Req_integer of int64

let compare_request_id a b =
  match (a, b) with
  | Req_string x, Req_string y -> String.compare x y
  | Req_integer x, Req_integer y -> Int64.compare x y
  | Req_string _, Req_integer _ -> -1
  | Req_integer _, Req_string _ -> 1

(* RetainedContextOrder: Inherited(_) < Local(_). *)
type retained_context_order_key =
  | Retained_inherited of int64
  | Retained_local of int64

let compare_retained_context_order a b =
  match (a, b) with
  | Retained_inherited x, Retained_inherited y -> Int64.compare x y
  | Retained_local x, Retained_local y -> Int64.compare x y
  | Retained_inherited _, Retained_local _ -> -1
  | Retained_local _, Retained_inherited _ -> 1

(* RolloutMigrationCursor: (thread_created_at, thread_id). *)
let compare_rollout_migration_cursor (a_at, a_id) (b_at, b_id) =
  match Int64.compare a_at b_at with
  | 0 -> String.compare a_id b_id
  | c -> c

(* ModelFacingId: (salt, ordinal, value) field order. *)
let compare_model_facing_id (a_salt, a_ord, a_val) (b_salt, b_ord, b_val) =
  match String.compare a_salt b_salt with
  | 0 -> (
      match Int64.compare a_ord b_ord with
      | 0 -> Int64.compare a_val b_val
      | c -> c)
  | c -> c

(* String newtypes AgentPath / SanitizedGitUrl /
   RegisteredEnvironmentId order by inner string. *)
let compare_string_newtype = String.compare

(* AbsolutePathBuf: PathBuf component-wise order.  Components
   split on '/', empty and '.' components dropped (Rust
   Components normalization), prefix/root sorts first. *)
let path_components path =
  String.split_on_char '/' path
  |> List.filter (fun c -> c <> "" && c <> ".")

let compare_absolute_path_buf a b =
  let rec go xs ys =
    match (xs, ys) with
    | [], [] -> 0
    | [], _ -> -1
    | _, [] -> 1
    | x :: xs', y :: ys' -> (
        match String.compare x y with 0 -> go xs' ys' | c -> c)
  in
  go (path_components a) (path_components b)

(* ---- Hash body (modelled) ----
   Derived Hash feeds fields/variant discriminant into the
   hasher in declaration order; the only observable law is
   equal values hash equal (HashMap iteration order is not
   part of the surface).  Canonical-string hashing preserves
   the law for the 52 Hash types. *)
let derived_hash_of_canonical canonical = Hashtbl.hash canonical

(* ---- Error message bodies (thiserror) ----
   Struct errors are functions; enum errors are
   (variant, template) with {0}/{message} placeholders filled
   by the payload rendering.  CodexErrorDetails wording was
   already bodied in codex_protocol_error_state_decisions;
   its template table is registered here for completeness. *)

let deferred_item_output_error ~turn_id ~item_id =
  Printf.sprintf "output for item %s in turn %s is deferred" item_id turn_id

let turn_error_error message = message
let refresh_token_failed_error message = message

let response_incomplete_error reason =
  "Incomplete response returned, reason: " ^ reason

let invalid_request_country_error =
  "request country must be two ASCII letters or T1"

let sandbox_err_templates =
  [
    ("Denied",
     "sandbox denied exec error, exit code: {}, stdout: {}, stderr: {}");
    ("SeccompInstall", "seccomp setup error");
    ("SeccompBackend", "seccomp backend error");
    ("Timeout", "command timed out");
    ("Signal", "command was killed by a signal");
  ]

let provider_rejection_templates =
  [ ("Http", "{0}"); ("Stream", "{0}") ]

let permission_intersection_error_templates =
  [
    ("ExternalSandbox",
     "externally enforced filesystem permissions cannot be intersected safely");
    ("PlatformDefaults",
     "platform-default filesystem permissions cannot be intersected safely");
    ("UnsupportedPath", "unsupported permission path: {0}");
  ]

let restore_error_templates =
  [
    ("UnsupportedVersion", "unsupported model-facing ID generator version {0}");
    ("InvalidSalt", "a model ID salt must be nonempty");
  ]

let legacy_app_path_string_error_templates =
  [
    ("OpaqueFallback",
     "opaque fallback path URI `{path}` cannot be recovered as a native path");
    ("IncompatibleConvention",
     "path URI `{path}` cannot be rendered using {convention} path syntax");
    ("InvalidNativePath", "path `{path}` is not absolute{convention}");
    ("UnsupportedConfigPath",
     "unsupported configuration path {path:?} using {convention} path syntax");
    ("MissingBaseConvention", "path URI `{cwd}` has no path convention");
    ("MissingHomeDirectory",
     "cannot resolve home-relative path `{path}` without an executor home");
    ("MismatchedConvention",
     "path {path} uses {path_convention} paths, but executor cwd {cwd} uses {convention} paths");
    ("PathUri", "{0}");
  ]

let path_uri_parse_error_templates =
  [
    ("InvalidReference", "{0}");
    ("InvalidUri", "invalid URI: {0}");
    ("UnsupportedScheme", "unsupported path URI scheme `{0}`");
    ("InvalidFileUriPath", "'{path}' is invalid on '{os}'");
    ("CredentialsNotAllowed", "credentials are not allowed in path URIs");
    ("PortNotAllowed", "ports are not allowed in path URIs");
    ("QueryNotAllowed", "query parameters are not allowed in path URIs");
    ("FragmentNotAllowed", "fragments are not allowed in path URIs");
    ("JoinPathMustBeDescendant",
     "path `{0}` must resolve to a relative descendant when joining a path URI");
    ("ParentComponent", "path contains a parent component: {0}");
  ]

(* ---- FromRow bodies (sqlx) ----
   Column name = field name; a missing column is sqlx
   ColumnNotFound, a NULL in a non-Option field is a decode
   error.  Values are modelled as strings with the column
   type recorded. *)

type row_column = { rc_name : string; rc_type : string; rc_optional : bool }

let log_row_columns =
  [
    { rc_name = "id"; rc_type = "i64"; rc_optional = false };
    { rc_name = "ts"; rc_type = "i64"; rc_optional = false };
    { rc_name = "ts_nanos"; rc_type = "i64"; rc_optional = false };
    { rc_name = "level"; rc_type = "String"; rc_optional = false };
    { rc_name = "target"; rc_type = "String"; rc_optional = false };
    { rc_name = "message"; rc_type = "String"; rc_optional = true };
    { rc_name = "thread_id"; rc_type = "String"; rc_optional = true };
    { rc_name = "process_uuid"; rc_type = "String"; rc_optional = true };
    { rc_name = "file"; rc_type = "String"; rc_optional = true };
    { rc_name = "line"; rc_type = "i64"; rc_optional = true };
  ]

let feedback_log_row_columns =
  [
    { rc_name = "ts"; rc_type = "i64"; rc_optional = false };
    { rc_name = "ts_nanos"; rc_type = "i64"; rc_optional = false };
    { rc_name = "level"; rc_type = "String"; rc_optional = false };
    { rc_name = "feedback_log_body"; rc_type = "String"; rc_optional = false };
  ]

let decode_row columns row =
  let rec go = function
    | [] -> Ok []
    | col :: rest -> (
        match List.assoc_opt col.rc_name row with
        | None -> Error ("ColumnNotFound: " ^ col.rc_name)
        | Some None when not col.rc_optional ->
            Error ("decode error: NULL in " ^ col.rc_name)
        | Some value -> (
            match go rest with
            | Ok values -> Ok ((col.rc_name, value) :: values)
            | Error e -> Error e))
  in
  go columns

(* ---- checks ---- *)

let checks =
  [
    ( "trait vocabulary is exactly the 22 derived traits",
      List.length known_traits = 22
      && List.for_all
           (fun t -> obligation_of_trait t <> None)
           known_traits
      && obligation_of_trait "Clone" = Some Value_semantics
      && obligation_of_trait "ExperimentalApi" = Some Experimental_gating
      && obligation_of_trait "Nope" = None );
    ( "derive set laws",
      derive_set_violations [ "Copy" ] = [ "copy_implies_clone" ]
      && derive_set_violations [ "Eq" ] = [ "eq_implies_partial_eq" ]
      && derive_set_violations
           [ "Clone"; "Copy"; "PartialEq"; "Eq"; "PartialOrd"; "Ord"; "Hash" ]
         = [] );
    ( "strum rename engine heck splitting",
      strum_apply Strum_snake_case "APISpendLimitExceeded"
      = "api_spend_limit_exceeded"
      && strum_apply Strum_snake_case "McpStartupUpdate"
         = "mcp_startup_update"
      && strum_apply Strum_kebab_case "DangerFullAccess"
         = "danger-full-access"
      && strum_apply Strum_camel_case "ExplicitRequestOnly"
         = "explicitRequestOnly"
      && strum_apply Strum_lowercase "Chatgpt" = "chatgpt"
      && strum_apply Strum_verbatim "UserShell" = "UserShell" );
    ( "auth mode display is not wire",
      Aux.auth_mode_display Aux.Auth_api_key = "ApiKey"
      && Aux.auth_mode_display Aux.Auth_chatgpt = "Chatgpt"
      && Aux.auth_mode_to_string Aux.Auth_api_key = "apikey"
      && display_of auth_mode_display_table "BedrockApiKey"
         = Some "bedrockApiKey" );
    ( "exec command source display is verbatim",
      Payloads.exec_command_source_display Payloads.Exec_source_user_shell
      = "UserShell"
      && Payloads.exec_command_source_to_string Payloads.Exec_source_user_shell
         = "user_shell" );
    ( "review decision display is verbatim",
      Approvals.review_decision_display Approvals.Approved = "Approved"
      && Approvals.review_decision_display
           (Approvals.Denied { rejection = "x" })
         = "Denied"
      && Approvals.review_decision_display Approvals.Timed_out = "TimedOut" );
    ( "display tables sizes",
      List.length event_msg_display = 88
      && List.length server_notification_display = 90
      && List.length client_notification_display = 1
      && display_of event_msg_display "TurnStarted" = Some "turn_started"
      && display_of event_msg_display "TurnComplete" = Some "turn_complete"
      && display_of server_notification_display "ThreadStarted"
         = Some "thread/started"
      && display_of client_notification_display "Initialized"
         = Some "initialized" );
    ( "display payload-dropping and overrides",
      display_of multi_agent_mode_display "Custom" = Some "custom"
      && display_of ask_for_approval_display "UnlessTrusted"
         = Some "untrusted"
      && display_of ask_for_approval_display "Granular" = Some "granular"
      && display_of approvals_reviewer_display "AutoReview"
         = Some "auto_review"
      && display_of sandbox_policy_display "WorkspaceWrite"
         = Some "workspace-write" );
    ( "into static str tables",
      display_of agent_status_into_static_str "PendingInit"
      = Some "pending_init"
      && display_of codex_error_info_into_static_str "ApiKeySpendLimitExceeded"
         = Some "api_key_spend_limit_exceeded"
      && display_of guardian_review_reason_into_static_str "FreshRequired"
         = Some "fresh_required"
      && display_of turn_abort_reason_into_static_str "BudgetLimited"
         = Some "budget_limited"
      && display_of agent_error_context_into_static_str "ForkHistory"
         = Some "fork_history" );
    ( "codex err kind discriminants",
      List.length codex_err_kind_into_static_str = 54
      && display_of codex_err_kind_into_static_str "APISpendLimitExceeded"
         = Some "api_spend_limit_exceeded"
      && display_of codex_err_kind_into_static_str
           "LinuxSandboxExecutableNotProvided"
         = Some "landlock_sandbox_executable_not_provided"
      && display_of codex_err_kind_into_static_str "Io" = Some "io" );
    ( "enum string inverse",
      directional_thread_spawn_edge_status_of_str "open" = Ok "Open"
      && directional_thread_spawn_edge_status_of_str "closed" = Ok "Closed"
      && directional_thread_spawn_edge_status_of_str "Open"
         = Error "VariantNotFound" );
    ( "enum iter declaration order",
      List.length hook_event_name_iter = 14
      && List.hd hook_event_name_iter = "PreToolUse"
      && personality_iter = [ "None"; "Friendly"; "Pragmatic" ]
      && config_shell_tool_type_iter = [ "UnifiedExec"; "Disabled" ] );
    ( "ord declaration order",
      compare_by_rank file_system_access_mode_order "Read" "Deny" < 0
      && compare_by_rank file_system_access_mode_order "Write" "Deny" < 0
      && compare_by_rank personality_order "None" "Pragmatic" < 0
      && compare_by_rank thread_turn_metadata_resource_activity_order "Read"
           "Updated"
         < 0
      && List.length realtime_voice_order = 35
      && compare_by_rank realtime_voice_order "Alloy" "Viola" < 0 );
    ( "ord payload and field order",
      compare_request_id (Req_string "z") (Req_integer (-1L)) < 0
      && compare_retained_context_order (Retained_inherited 99L)
           (Retained_local 0L)
         < 0
      && compare_rollout_migration_cursor (1L, "z") (2L, "a") < 0
      && compare_model_facing_id ("a", 9L, 9L) ("b", 0L, 0L) < 0
      && compare_string_newtype "/root" "/root/a" < 0 );
    ( "absolute path buf component order",
      compare_absolute_path_buf "/a/b" "/a-b" < 0
      && compare_absolute_path_buf "/a" "/a/b" < 0
      && compare_absolute_path_buf "/a/./b" "/a/b" = 0
      && compare_absolute_path_buf "/b" "/a/z" > 0 );
    ( "hash consistency law",
      derived_hash_of_canonical "x" = derived_hash_of_canonical "x" );
    ( "error message bodies",
      deferred_item_output_error ~turn_id:"t" ~item_id:"i"
      = "output for item i in turn t is deferred"
      && response_incomplete_error "content_filter"
         = "Incomplete response returned, reason: content_filter"
      && display_of sandbox_err_templates "SeccompInstall"
         = Some "seccomp setup error"
      && display_of restore_error_templates "InvalidSalt"
         = Some "a model ID salt must be nonempty"
      && List.length path_uri_parse_error_templates = 10
      && List.length legacy_app_path_string_error_templates = 8 );
    ( "from row decoding",
      List.length log_row_columns = 10
      && List.length feedback_log_row_columns = 4
      && (match
            decode_row feedback_log_row_columns
              [
                ("ts", Some "1"); ("ts_nanos", Some "2");
                ("level", Some "INFO"); ("feedback_log_body", Some "x");
              ]
          with
          | Ok values -> List.length values = 4
          | Error _ -> false)
      && decode_row feedback_log_row_columns [ ("ts", Some "1") ]
         = Error "ColumnNotFound: ts_nanos"
      && decode_row feedback_log_row_columns
           [
             ("ts", None); ("ts_nanos", Some "2"); ("level", Some "INFO");
             ("feedback_log_body", Some "x");
           ]
         = Error "decode error: NULL in ts" );
  ]

let check_count = List.length checks
