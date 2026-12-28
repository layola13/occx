(* Server-notification payload descriptors: struct fields
   transcribed 1:1 from upstream openai/codex 52baeae
   app-server-protocol/src/protocol (notification payload
   types absent from the params/responses descriptor
   tables).  Field: (rust_name, rust_type, serde_rename,
   container_rename_all, has_serde_default,
   skip_serializing). *)

type field = {
  rust_name : string;
  rust_type : string;
  rename : string;
  rename_all : string;
  has_default : bool;
  skip_serializing : bool;
}

let table : (string * field list) list =
  [
    ("AccountLoginCompletedNotification",
     [
       { rust_name = "login_id"; rust_type = "Option<String>"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "success"; rust_type = "bool"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "error"; rust_type = "Option<String>"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "onboarding_entrypoint"; rust_type = "Option<DesktopOnboardingEntrypoint>"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
     ]);
    ("AccountRateLimitsUpdatedNotification",
     [
       { rust_name = "rate_limits"; rust_type = "RateLimitSnapshot"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
     ]);
    ("AccountUpdatedNotification",
     [
       { rust_name = "auth_mode"; rust_type = "Option<AuthMode>"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "plan_type"; rust_type = "Option<PlanType>"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "reason"; rust_type = "Option<AccountUpdateReason>"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
     ]);
    ("AgentMessageDeltaNotification",
     [
       { rust_name = "thread_id"; rust_type = "String"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "turn_id"; rust_type = "String"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "item_id"; rust_type = "String"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "delta"; rust_type = "String"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "delta_encoded"; rust_type = "Option<AgentMessageDeltaExtension>"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
     ]);
    ("AppListUpdatedNotification",
     [
       { rust_name = "data"; rust_type = "Vec<AppInfo>"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
     ]);
    ("AuthRecoveryNotification",
     [
       { rust_name = "thread_id"; rust_type = "String"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "turn_id"; rust_type = "String"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "provider"; rust_type = "String"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "message"; rust_type = "String"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
     ]);
    ("CommandExecOutputDeltaNotification",
     [
       { rust_name = "process_id"; rust_type = "String"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "stream"; rust_type = "CommandExecOutputStream"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "delta_base64"; rust_type = "String"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "cap_reached"; rust_type = "bool"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
     ]);
    ("CommandExecutionOutputDeltaNotification",
     [
       { rust_name = "thread_id"; rust_type = "String"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "turn_id"; rust_type = "String"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "item_id"; rust_type = "String"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "delta"; rust_type = "String"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
     ]);
    ("ConfigWarningNotification",
     [
       { rust_name = "summary"; rust_type = "String"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "details"; rust_type = "Option<String>"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "path"; rust_type = "Option<String>"; rename = "";
         rename_all = "camelCase"; has_default = true; skip_serializing = false };
       { rust_name = "range"; rust_type = "Option<TextRange>"; rename = "";
         rename_all = "camelCase"; has_default = true; skip_serializing = false };
     ]);
    ("ContextCompactedNotification",
     [
       { rust_name = "thread_id"; rust_type = "String"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "turn_id"; rust_type = "String"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
     ]);
    ("DeprecationNoticeNotification",
     [
       { rust_name = "summary"; rust_type = "String"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "details"; rust_type = "Option<String>"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
     ]);
    ("EnvironmentConnectionNotification",
     [
       { rust_name = "thread_id"; rust_type = "String"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "environment_id"; rust_type = "String"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
     ]);
    ("ErrorNotification",
     [
       { rust_name = "error"; rust_type = "TurnError"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "will_retry"; rust_type = "bool"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "thread_id"; rust_type = "String"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "turn_id"; rust_type = "String"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
     ]);
    ("ExternalAgentConfigImportCompletedNotification",
     [
       { rust_name = "import_id"; rust_type = "String"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "item_type_results"; rust_type = "Vec<ExternalAgentConfigImportTypeResult>"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
     ]);
    ("ExternalAgentConfigImportProgressNotification",
     [
       { rust_name = "import_id"; rust_type = "String"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "item_type_results"; rust_type = "Vec<ExternalAgentConfigImportTypeResult>"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
     ]);
    ("FileChangeOutputDeltaNotification",
     [
       { rust_name = "thread_id"; rust_type = "String"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "turn_id"; rust_type = "String"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "item_id"; rust_type = "String"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "delta"; rust_type = "String"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
     ]);
    ("FileChangePatchUpdatedNotification",
     [
       { rust_name = "thread_id"; rust_type = "String"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "turn_id"; rust_type = "String"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "item_id"; rust_type = "String"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "changes"; rust_type = "Vec<FileUpdateChange>"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
     ]);
    ("FsChangedNotification",
     [
       { rust_name = "watch_id"; rust_type = "String"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "changed_paths"; rust_type = "Vec<AbsolutePathBuf>"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
     ]);
    ("FuzzyFileSearchSessionCompletedNotification",
     [
       { rust_name = "session_id"; rust_type = "String"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
     ]);
    ("FuzzyFileSearchSessionUpdatedNotification",
     [
       { rust_name = "session_id"; rust_type = "String"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "query"; rust_type = "String"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "files"; rust_type = "Vec<FuzzyFileSearchResult>"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
     ]);
    ("GatewayOAuthChangedNotification",
     [
       { rust_name = "login_id"; rust_type = "Option<String>"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "auth_url"; rust_type = "Option<String>"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "provider_id"; rust_type = "String"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "status"; rust_type = "GatewayOAuthStatus"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "error"; rust_type = "Option<String>"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
     ]);
    ("GuardianWarningNotification",
     [
       { rust_name = "thread_id"; rust_type = "String"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "message"; rust_type = "String"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
     ]);
    ("HookCompletedNotification",
     [
       { rust_name = "thread_id"; rust_type = "String"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "turn_id"; rust_type = "Option<String>"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "run"; rust_type = "HookRunSummary"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
     ]);
    ("HookStartedNotification",
     [
       { rust_name = "thread_id"; rust_type = "String"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "turn_id"; rust_type = "Option<String>"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "run"; rust_type = "HookRunSummary"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
     ]);
    ("ItemCompletedNotification",
     [
       { rust_name = "item"; rust_type = "ThreadItem"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "thread_id"; rust_type = "String"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "turn_id"; rust_type = "String"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "content_token_count"; rust_type = "Option<u64>"; rename = "";
         rename_all = "camelCase"; has_default = true; skip_serializing = false };
       { rust_name = "completed_at_ms"; rust_type = "i64"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
     ]);
    ("ItemGuardianApprovalReviewCompletedNotification",
     [
       { rust_name = "thread_id"; rust_type = "String"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "turn_id"; rust_type = "String"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "started_at_ms"; rust_type = "i64"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "completed_at_ms"; rust_type = "i64"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "review_id"; rust_type = "String"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "target_item_id"; rust_type = "Option<String>"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "decision_source"; rust_type = "AutoReviewDecisionSource"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "review"; rust_type = "GuardianApprovalReview"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "action"; rust_type = "GuardianApprovalReviewAction"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
     ]);
    ("ItemGuardianApprovalReviewStartedNotification",
     [
       { rust_name = "thread_id"; rust_type = "String"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "turn_id"; rust_type = "String"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "started_at_ms"; rust_type = "i64"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "review_id"; rust_type = "String"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "target_item_id"; rust_type = "Option<String>"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "review"; rust_type = "GuardianApprovalReview"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "action"; rust_type = "GuardianApprovalReviewAction"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
     ]);
    ("ItemStartedNotification",
     [
       { rust_name = "item"; rust_type = "ThreadItem"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "thread_id"; rust_type = "String"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "turn_id"; rust_type = "String"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "started_at_ms"; rust_type = "i64"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
     ]);
    ("McpServerEventNotification",
     [
       { rust_name = "method"; rust_type = "String"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "params"; rust_type = "JsonValue"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
     ]);
    ("McpServerEventStreamNotification",
     [
       { rust_name = "subscription_id"; rust_type = "String"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "notification"; rust_type = "McpServerEventNotification"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
     ]);
    ("McpServerOauthLoginCompletedNotification",
     [
       { rust_name = "name"; rust_type = "String"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "thread_id"; rust_type = "Option<String>"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "login_id"; rust_type = "Option<String>"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "success"; rust_type = "bool"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "error"; rust_type = "Option<String>"; rename = "";
         rename_all = "camelCase"; has_default = true; skip_serializing = false };
     ]);
    ("McpServerStatusUpdatedNotification",
     [
       { rust_name = "thread_id"; rust_type = "Option<String>"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "name"; rust_type = "String"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "environment_id"; rust_type = "Option<String>"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "status"; rust_type = "McpServerStartupState"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "duration_ms"; rust_type = "Option<u64>"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "error"; rust_type = "Option<String>"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "failure_reason"; rust_type = "Option<McpServerStartupFailureReason>"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
     ]);
    ("McpToolCallProgressNotification",
     [
       { rust_name = "thread_id"; rust_type = "String"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "turn_id"; rust_type = "String"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "item_id"; rust_type = "String"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "message"; rust_type = "String"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
     ]);
    ("ModelReroutedNotification",
     [
       { rust_name = "thread_id"; rust_type = "String"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "turn_id"; rust_type = "String"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "from_model"; rust_type = "String"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "to_model"; rust_type = "String"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "reason"; rust_type = "ModelRerouteReason"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
     ]);
    ("ModelSafetyBufferingUpdatedNotification",
     [
       { rust_name = "thread_id"; rust_type = "String"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "turn_id"; rust_type = "String"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "model"; rust_type = "String"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "use_cases"; rust_type = "Vec<String>"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "reasons"; rust_type = "Vec<String>"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "show_buffering_ui"; rust_type = "bool"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "faster_model"; rust_type = "Option<String>"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
     ]);
    ("ModelVerificationNotification",
     [
       { rust_name = "thread_id"; rust_type = "String"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "turn_id"; rust_type = "String"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "verifications"; rust_type = "Vec<ModelVerification>"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
     ]);
    ("PlanDeltaNotification",
     [
       { rust_name = "thread_id"; rust_type = "String"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "turn_id"; rust_type = "String"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "item_id"; rust_type = "String"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "delta"; rust_type = "String"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
     ]);
    ("ProcessExitedNotification",
     [
       { rust_name = "process_handle"; rust_type = "String"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "exit_code"; rust_type = "i32"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "output_drain_timed_out"; rust_type = "Option<bool>"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "stdout"; rust_type = "String"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "stdout_cap_reached"; rust_type = "bool"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "stderr"; rust_type = "String"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "stderr_cap_reached"; rust_type = "bool"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
     ]);
    ("ProcessOutputDeltaNotification",
     [
       { rust_name = "process_handle"; rust_type = "String"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "stream"; rust_type = "ProcessOutputStream"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "delta_base64"; rust_type = "String"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "cap_reached"; rust_type = "bool"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
     ]);
    ("ProjectChangedNotification",
     [
       { rust_name = "project_id"; rust_type = "String"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "change_type"; rust_type = "ProjectChangeType"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
     ]);
    ("RawResponseCompletedNotification",
     [
       { rust_name = "thread_id"; rust_type = "String"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "turn_id"; rust_type = "String"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "response_id"; rust_type = "String"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "usage"; rust_type = "Option<TokenUsageBreakdown>"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "usage_metadata"; rust_type = "Option<ResponseUsageMetadata>"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
     ]);
    ("RawResponseItemCompletedNotification",
     [
       { rust_name = "thread_id"; rust_type = "String"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "turn_id"; rust_type = "String"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "item"; rust_type = "ResponseItem"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
     ]);
    ("ReasoningSummaryPartAddedNotification",
     [
       { rust_name = "thread_id"; rust_type = "String"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "turn_id"; rust_type = "String"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "item_id"; rust_type = "String"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "summary_index"; rust_type = "i64"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
     ]);
    ("ReasoningSummaryTextDeltaNotification",
     [
       { rust_name = "thread_id"; rust_type = "String"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "turn_id"; rust_type = "String"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "item_id"; rust_type = "String"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "delta"; rust_type = "String"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "summary_index"; rust_type = "i64"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
     ]);
    ("ReasoningTextDeltaNotification",
     [
       { rust_name = "thread_id"; rust_type = "String"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "turn_id"; rust_type = "String"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "item_id"; rust_type = "String"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "delta"; rust_type = "String"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "content_index"; rust_type = "i64"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
     ]);
    ("RemoteControlStatusChangedNotification",
     [
       { rust_name = "status"; rust_type = "RemoteControlConnectionStatus"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "server_name"; rust_type = "String"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "installation_id"; rust_type = "String"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "environment_id"; rust_type = "Option<String>"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
     ]);
    ("ServerRequestResolvedNotification",
     [
       { rust_name = "thread_id"; rust_type = "String"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "request_id"; rust_type = "RequestId"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
     ]);
    ("StartupGatewayOAuthChangedNotification",
     [
       { rust_name = "target"; rust_type = "GatewayOAuthTarget"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "status"; rust_type = "GatewayOAuthStatus"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "auth_url"; rust_type = "String"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
     ]);
    ("StrictReviewRequiredNotification",
     [
       { rust_name = "thread_id"; rust_type = "String"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "turn_id"; rust_type = "String"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "started_at_ms"; rust_type = "i64"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
     ]);
    ("TerminalInteractionNotification",
     [
       { rust_name = "thread_id"; rust_type = "String"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "turn_id"; rust_type = "String"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "item_id"; rust_type = "String"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "process_id"; rust_type = "String"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "stdin"; rust_type = "String"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
     ]);
    ("ThreadArchivedNotification",
     [
       { rust_name = "thread_id"; rust_type = "String"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
     ]);
    ("ThreadAttachmentUpdatedNotification",
     [
       { rust_name = "thread_id"; rust_type = "String"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "attachment_type"; rust_type = "String"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "identity_key"; rust_type = "String"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "attachment_id"; rust_type = "String"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "operation"; rust_type = "ThreadAttachmentOperation"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
     ]);
    ("ThreadClosedNotification",
     [
       { rust_name = "thread_id"; rust_type = "String"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
     ]);
    ("ThreadDeletedNotification",
     [
       { rust_name = "thread_id"; rust_type = "String"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
     ]);
    ("ThreadGoalClearedNotification",
     [
       { rust_name = "thread_id"; rust_type = "String"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
     ]);
    ("ThreadGoalUpdatedNotification",
     [
       { rust_name = "thread_id"; rust_type = "String"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "turn_id"; rust_type = "Option<String>"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "goal"; rust_type = "ThreadGoal"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
     ]);
    ("ThreadNameUpdatedNotification",
     [
       { rust_name = "thread_id"; rust_type = "String"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "thread_name"; rust_type = "Option<String>"; rename = "";
         rename_all = "camelCase"; has_default = true; skip_serializing = false };
     ]);
    ("ThreadPredictionUpdatedNotification",
     [
       { rust_name = "thread_id"; rust_type = "String"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "source_turn_id"; rust_type = "String"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "result"; rust_type = "ThreadPredictionResult"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
     ]);
    ("ThreadProjectUpdatedNotification",
     [
       { rust_name = "thread_id"; rust_type = "String"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "project_id"; rust_type = "Option<String>"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
     ]);
    ("ThreadQueueChangedNotification",
     [
       { rust_name = "thread_id"; rust_type = "String"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
     ]);
    ("ThreadReadStateChangedNotification",
     [
       { rust_name = "thread_id"; rust_type = "String"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "read_state"; rust_type = "ThreadReadState"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
     ]);
    ("ThreadRealtimeClosedNotification",
     [
       { rust_name = "thread_id"; rust_type = "String"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "reason"; rust_type = "Option<String>"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
     ]);
    ("ThreadRealtimeErrorNotification",
     [
       { rust_name = "thread_id"; rust_type = "String"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "message"; rust_type = "String"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
     ]);
    ("ThreadRealtimeItemAddedNotification",
     [
       { rust_name = "thread_id"; rust_type = "String"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "item"; rust_type = "JsonValue"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
     ]);
    ("ThreadRealtimeItemCompletedNotification",
     [
       { rust_name = "thread_id"; rust_type = "String"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "item"; rust_type = "ThreadRealtimeItem"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
     ]);
    ("ThreadRealtimeItemStartedNotification",
     [
       { rust_name = "thread_id"; rust_type = "String"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "item"; rust_type = "ThreadRealtimeItem"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
     ]);
    ("ThreadRealtimeItemTranscriptDeltaNotification",
     [
       { rust_name = "thread_id"; rust_type = "String"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "item_id"; rust_type = "String"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "delta"; rust_type = "String"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
     ]);
    ("ThreadRealtimeOutputAudioDeltaNotification",
     [
       { rust_name = "thread_id"; rust_type = "String"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "audio"; rust_type = "ThreadRealtimeAudioChunk"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
     ]);
    ("ThreadRealtimeSdpNotification",
     [
       { rust_name = "thread_id"; rust_type = "String"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "sdp"; rust_type = "String"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
     ]);
    ("ThreadRealtimeStartedNotification",
     [
       { rust_name = "thread_id"; rust_type = "String"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "realtime_session_id"; rust_type = "Option<String>"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "version"; rust_type = "RealtimeConversationVersion"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
     ]);
    ("ThreadRealtimeTranscriptDeltaNotification",
     [
       { rust_name = "thread_id"; rust_type = "String"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "role"; rust_type = "String"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "delta"; rust_type = "String"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
     ]);
    ("ThreadRealtimeTranscriptDoneNotification",
     [
       { rust_name = "thread_id"; rust_type = "String"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "role"; rust_type = "String"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "text"; rust_type = "String"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
     ]);
    ("ThreadRevertedNotification",
     [
       { rust_name = "thread_id"; rust_type = "String"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
     ]);
    ("ThreadSampleTextDeltaNotification",
     [
       { rust_name = "request_id"; rust_type = "RequestId"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "delta"; rust_type = "String"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
     ]);
    ("ThreadSearchPartialNotification",
     [
       { rust_name = "request_id"; rust_type = "RequestId"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "data"; rust_type = "Vec<ThreadSearchResult>"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
     ]);
    ("ThreadSectionChangedNotification",
     [
       { rust_name = "thread_id"; rust_type = "String"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "section_id"; rust_type = "Option<String>"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
     ]);
    ("ThreadSettingsUpdatedNotification",
     [
       { rust_name = "thread_id"; rust_type = "String"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "thread_settings"; rust_type = "ThreadSettings"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
     ]);
    ("ThreadStartedNotification",
     [
       { rust_name = "thread"; rust_type = "Thread"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
     ]);
    ("ThreadStatusChangedNotification",
     [
       { rust_name = "thread_id"; rust_type = "String"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "status"; rust_type = "ThreadStatus"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
     ]);
    ("ThreadTokenUsageUpdatedNotification",
     [
       { rust_name = "thread_id"; rust_type = "String"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "turn_id"; rust_type = "String"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "token_usage"; rust_type = "ThreadTokenUsage"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
     ]);
    ("ThreadUnarchivedNotification",
     [
       { rust_name = "thread_id"; rust_type = "String"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
     ]);
    ("TurnCompletedNotification",
     [
       { rust_name = "thread_id"; rust_type = "String"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "turn"; rust_type = "Turn"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
     ]);
    ("TurnDiffUpdatedNotification",
     [
       { rust_name = "thread_id"; rust_type = "String"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "turn_id"; rust_type = "String"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "diff"; rust_type = "String"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
     ]);
    ("TurnModerationMetadataNotification",
     [
       { rust_name = "thread_id"; rust_type = "String"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "turn_id"; rust_type = "String"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "metadata"; rust_type = "JsonValue"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
     ]);
    ("TurnPlanUpdatedNotification",
     [
       { rust_name = "thread_id"; rust_type = "String"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "turn_id"; rust_type = "String"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "explanation"; rust_type = "Option<String>"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "plan"; rust_type = "Vec<TurnPlanStep>"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
     ]);
    ("TurnStartedNotification",
     [
       { rust_name = "thread_id"; rust_type = "String"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "turn"; rust_type = "Turn"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
     ]);
    ("WarningNotification",
     [
       { rust_name = "thread_id"; rust_type = "Option<String>"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "message"; rust_type = "String"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
     ]);
    ("WindowsSandboxSetupCompletedNotification",
     [
       { rust_name = "mode"; rust_type = "WindowsSandboxSetupMode"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "success"; rust_type = "bool"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "error"; rust_type = "Option<String>"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
     ]);
    ("WindowsWorldWritableWarningNotification",
     [
       { rust_name = "sample_paths"; rust_type = "Vec<String>"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "extra_count"; rust_type = "usize"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
       { rust_name = "failed_scan"; rust_type = "bool"; rename = "";
         rename_all = "camelCase"; has_default = false; skip_serializing = false };
     ]);
  ]
