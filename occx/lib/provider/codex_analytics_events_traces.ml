(* Provider analytics events traces semantics.
   Scope (COVERAGE.md remaining long tail, item by item):
   1. Analytics reducer/facts/events wire schema (analytics/src/
      {facts,events,reducer,model_fallback,thread_hint,
      mcp_runtime_refresh,guardian_v2,turn_critical_path,
      accepted_lines}.rs): fact variant registry, event envelope
      (untagged, event_type + event_params), per-event field
      registries in wire order with skip/flatten marks, serde
      rename spellings, reducer state tables and bounds, ingest
      dispatch, turn eviction/discard cascade, voice windows,
      tool-count recording, outcome/review-result mappings,
      missing-context drop sites, skill-id path normalisation.
   2. OTEL logs/traces provider bodies (otel/src/{provider,
      provider/exporters,otlp,network_policy,trace_context,
      targets,resource_attributes,auth_storage}.rs,
      otel/src/events/{shared,session_telemetry}.rs): exporter
      scope matrix, construction order and global installation,
      resource attributes and merge protection, log/trace export
      filters, shutdown worker semantics, OTLP HTTP/gRPC client
      construction decisions, timeout env resolution, policy
      exporter and gateway-auth send rules, W3C traceparent/
      tracestate validation and merge, session-telemetry bounded
      tags and timing fields, auth-storage observation tags.
   3. OTLP protobuf encoding semantics (the opentelemetry-otlp
      http-proto / tonic wire format the provider selects):
      proto3 varint/tag/length-delimited/fixed encoding, default
      omission, AnyValue/KeyValue/Resource/Scope messages, and
      Export{Logs,Trace,Metrics}ServiceRequest builders with
      the OTLP field numbers. Field numbers are the OTLP proto
      schema the external SDK encodes; byte-exact differential
      verification stays pending per hard instruction.
   4. Statsig SDK boundary semantics (statsig/src/{lib,
      evaluations,telemetry}.rs over the external
      oai-statsig-rust-client 0.1.1 / statsig_client crate, whose
      internals are not in this repo): client surface used
      (with_options, initialize_local Bootstrap vs
      initialize_with_opts RequireFresh, update_user_with_opts,
      get_feature_gate/get_dynamic_config details.reason,
      current_state().user, shutdown_with_opts), endpoint URLs,
      bootstrap JSON shape, tier propagation, anonymous user.
   5. Native media/platform semantics: voice-host and
      realtime-webrtc helper boundary (media executes only in
      the helper / on its OS), macOS rustls transport arm,
      hostname normalisation, runtime-flavour client choice.
   6. Telemetry root wiring adoption: provider construction/
      shutdown order bound to the analytics_otel root plan, checkable list.
   7. Crate goldens registry extension measured at 52baeae.
   8. Precision corners, fourth table.
   Reuse (iron rule, copy-style): occx does not link
   ocaml_opencode_lib. Sending stays the sqrequest subprocess
   engine through Codex_transport / Codex_root_wiring /
   Codex_root_contract_bodies senders (ococ mechanism); JSON is Codex_json,
   base64/UTF-8 helpers are Codex_encoding_utilities, live_interpreter/cloud_oauth/analytics_otel precision
   surfaces are executed, not re-derived. Credential-shaped
   constants (Statsig API key, gateway tokens) are NOT
   transcribed; only header names, endpoints and shapes are.
   Transcription only: no network, login or dialogue testing. *)
module Analytics_otel = Codex_analytics_statsig_otel
module Cloud_oauth = Codex_cloud_oauth_feedback
module Live_interpreter = Codex_live_interpreter
let starts_with s prefix =
  let n = String.length s and m = String.length prefix in
  n >= m && String.sub s 0 m = prefix
let contains_sub s sub =
  let n = String.length s and m = String.length sub in
  let rec go i = i + m <= n && (String.sub s i m = sub || go (i + 1)) in
  m = 0 || go 0
let lowercase = String.lowercase_ascii
let trim s =
  let n = String.length s in
  let i = ref 0 and j = ref (n - 1) in
  while !i < n && (s.[!i] = ' ' || s.[!i] = '\t' || s.[!i] = '\n' || s.[!i] = '\r') do
    incr i
  done;
  while !j >= !i && (s.[!j] = ' ' || s.[!j] = '\t' || s.[!j] = '\n' || s.[!j] = '\r') do
    decr j
  done;
  if !j < !i then "" else String.sub s !i (!j - !i + 1)
let is_lower_hex c = (c >= '0' && c <= '9') || (c >= 'a' && c <= 'f')

(* ================================================================== *)
(* 1. Analytics facts wire schema (analytics/src/facts.rs)            *)
(* ================================================================== *)
(* Serde rename_all = "snake_case" spelling tables. Each pair is
   (Rust variant, wire spelling); order is declaration order. *)
let artifact_operation_lifecycle_wire = [ ("Started", "started") ]
let image_detail_setting_wire = [ ("High", "high"); ("Original", "original") ]
let turn_submission_type_wire = [ ("Default", "default"); ("Queued", "queued") ]
let thread_initialization_mode_wire =
  [ ("New", "new"); ("Forked", "forked"); ("Resumed", "resumed") ]
let turn_status_wire =
  [ ("Completed", "completed"); ("Failed", "failed"); ("Interrupted", "interrupted") ]
let turn_steer_result_wire = [ ("Accepted", "accepted"); ("Rejected", "rejected") ]
let turn_steer_rejection_reason_wire =
  [ ("NoActiveTurn", "no_active_turn");
    ("ExpectedTurnMismatch", "expected_turn_mismatch");
    ("NonSteerableReview", "non_steerable_review");
    ("NonSteerableCompact", "non_steerable_compact");
    ("EmptyInput", "empty_input");
    ("InputTooLarge", "input_too_large") ]
(* InvocationType is rename_all = "lowercase", not snake_case. *)
let invocation_type_wire = [ ("Explicit", "explicit"); ("Implicit", "implicit") ]
let elicitation_type_wire =
  [ ("AuthOrLink", "auth_or_link"); ("Approval", "approval") ]
let compaction_trigger_wire = [ ("Manual", "manual"); ("Auto", "auto") ]
let compaction_reason_wire =
  [ ("UserRequested", "user_requested");
    ("ContextLimit", "context_limit");
    ("ModelDownshift", "model_downshift");
    ("CompHashChanged", "comp_hash_changed") ]
let compaction_implementation_wire =
  [ ("Responses", "responses"); ("ResponsesCompactionV2", "responses_compaction_v2") ]
let compaction_phase_wire =
  [ ("StandaloneTurn", "standalone_turn");
    ("PreTurn", "pre_turn");
    ("MidTurn", "mid_turn");
    ("PostTurn", "post_turn") ]
let compaction_strategy_wire =
  [ ("Memento", "memento"); ("PrefixCompaction", "prefix_compaction") ]
let compaction_status_wire = turn_status_wire
let goal_event_kind_wire =
  [ ("Created", "created");
    ("UsageAccounted", "usage_accounted");
    ("StatusChanged", "status_changed");
    ("Cleared", "cleared") ]
let plugin_install_request_source_wire =
  [ ("EndpointRecommendation", "endpoint_recommendation");
    ("LegacyDiscovery", "legacy_discovery") ]
let plugin_install_source_wire =
  [ ("Manual", "manual"); ("ExternalAgentMigration", "external_agent_migration") ]
let app_server_rpc_transport_wire =
  [ ("Stdio", "stdio"); ("Websocket", "websocket"); ("InProcess", "in_process") ]
let thread_archive_action_wire =
  [ ("Archived", "archived"); ("Unarchived", "unarchived") ]
let guardian_review_decision_wire =
  [ ("Approved", "approved"); ("Denied", "denied"); ("Aborted", "aborted") ]
let guardian_review_terminal_status_wire =
  guardian_review_decision_wire
  @ [ ("TimedOut", "timed_out"); ("FailedClosed", "failed_closed") ]
let guardian_review_failure_reason_wire =
  [ ("StaleAuthorization", "stale_authorization");
    ("Timeout", "timeout");
    ("Cancelled", "cancelled");
    ("PromptBuildError", "prompt_build_error");
    ("SessionError", "session_error");
    ("ParseError", "parse_error") ]
let guardian_review_session_kind_wire =
  [ ("TrunkNew", "trunk_new");
    ("TrunkReused", "trunk_reused");
    ("EphemeralForked", "ephemeral_forked") ]
let guardian_approval_request_source_wire =
  [ ("MainTurn", "main_turn"); ("DelegatedSubagent", "delegated_subagent") ]
let final_approval_outcome_wire =
  [ ("Unknown", "unknown");
    ("NotNeeded", "not_needed");
    ("ConfigAllowed", "config_allowed");
    ("PolicyForbidden", "policy_forbidden");
    ("GuardianApproved", "guardian_approved");
    ("GuardianDenied", "guardian_denied");
    ("GuardianAborted", "guardian_aborted");
    ("UserApproved", "user_approved");
    ("UserApprovedForSession", "user_approved_for_session");
    ("UserDenied", "user_denied");
    ("UserAborted", "user_aborted") ]
let tool_item_terminal_status_wire =
  turn_status_wire @ [ ("Rejected", "rejected") ]
let tool_item_failure_kind_wire =
  [ ("ToolError", "tool_error");
    ("ApprovalDenied", "approval_denied");
    ("ApprovalAborted", "approval_aborted");
    ("SandboxDenied", "sandbox_denied");
    ("PolicyForbidden", "policy_forbidden") ]
let tool_event_type_wire =
  [ ("ModelToolCall", "model_tool_call"); ("InnerToolCall", "inner_tool_call") ]
let review_subject_kind_wire =
  [ ("CommandExecution", "command_execution");
    ("WriteStdin", "write_stdin");
    ("FileChange", "file_change");
    ("McpToolCall", "mcp_tool_call");
    ("Permissions", "permissions");
    ("NetworkAccess", "network_access") ]
let reviewer_wire = [ ("Guardian", "guardian"); ("User", "user") ]
let review_trigger_wire =
  [ ("Initial", "initial");
    ("SandboxDenial", "sandbox_denial");
    ("NetworkPolicyDenial", "network_policy_denial");
    ("ExecveIntercept", "execve_intercept") ]
let review_status_wire =
  [ ("Approved", "approved");
    ("Denied", "denied");
    ("Aborted", "aborted");
    ("TimedOut", "timed_out") ]
let review_resolution_wire =
  [ ("None", "none");
    ("SessionApproval", "session_approval");
    ("ExecPolicyAmendment", "exec_policy_amendment");
    ("NetworkPolicyAmendment", "network_policy_amendment") ]
let web_search_action_kind_wire =
  [ ("Search", "search");
    ("OpenPage", "open_page");
    ("FindInPage", "find_in_page");
    ("Other", "other") ]
let model_fallback_mode_wire = [ ("Offer", "offer"); ("Auto", "auto") ]
let thread_hint_status_wire = [ ("Succeeded", "succeeded"); ("Failed", "failed") ]
let wire_spelling table variant = List.assoc_opt variant table
let all_wire_tables =
  [ artifact_operation_lifecycle_wire; image_detail_setting_wire;
    turn_submission_type_wire; thread_initialization_mode_wire; turn_status_wire;
    turn_steer_result_wire; turn_steer_rejection_reason_wire; invocation_type_wire;
    elicitation_type_wire; compaction_trigger_wire; compaction_reason_wire;
    compaction_implementation_wire; compaction_phase_wire; compaction_strategy_wire;
    goal_event_kind_wire; plugin_install_request_source_wire;
    plugin_install_source_wire; app_server_rpc_transport_wire;
    thread_archive_action_wire; guardian_review_decision_wire;
    guardian_review_terminal_status_wire; guardian_review_failure_reason_wire;
    guardian_review_session_kind_wire; guardian_approval_request_source_wire;
    final_approval_outcome_wire; tool_item_terminal_status_wire;
    tool_item_failure_kind_wire; tool_event_type_wire; review_subject_kind_wire;
    reviewer_wire; review_trigger_wire; review_status_wire; review_resolution_wire;
    web_search_action_kind_wire; model_fallback_mode_wire; thread_hint_status_wire ]
(* Fact registries: AnalyticsFact (protocol-shaped) and
   CustomAnalyticsFact (facts that do not naturally exist on the
   app-server protocol surface), declaration order preserved. *)
let analytics_fact_variants =
  [ "Initialize"; "ClientRequest"; "ExplicitClientInterruptRequest";
    "ClientResponse"; "ErrorResponse"; "ServerRequest"; "ServerResponse";
    "EffectivePermissionsApprovalResponse"; "ServerRequestAborted";
    "RealtimeHandoffRequested"; "RealtimeSessionStarted";
    "RealtimeSessionUpdated"; "RealtimeSessionClosed"; "Notification"; "Custom" ]
let custom_analytics_fact_variants =
  [ "ArtifactOperation"; "CodeModeToolCall"; "ControlToolCall";
    "SubAgentThreadStarted"; "Compaction"; "Goal"; "ModelFallback";
    "ThreadHintStatus"; "McpRuntimeRefresh"; "GuardianReview"; "GuardianV2";
    "TurnResolvedConfig"; "TurnTokenUsage"; "TurnProfile"; "TurnCodexError";
    "AcceptedUserInput"; "ImagePreparation"; "SkillInvoked"; "AppMentioned";
    "AppUsed"; "McpToolCallElicitation"; "HookRun"; "PluginUsed";
    "PluginInstallRequested"; "PluginStateChanged"; "PluginInstallFailed";
    "PluginMeasurements"; "ExternalAgentConfigImportCompleted";
    "ExternalAgentConfigImportFailure" ]
let code_mode_tool_call_fact_variants =
  [ "CellStarted"; "ChildStarted"; "CellClosed"; "SamplingResponseCompleted";
    "Completed" ]
(* Non-Serialize status enums keep Rust spelling internally; the
   reducer maps them onto ToolItemTerminalStatus wire values. *)
let code_mode_tool_call_status = [ "Completed"; "Failed"; "Interrupted" ]
let control_tool_call_status = [ "Completed"; "Failed"; "Rejected"; "Interrupted" ]
let plugin_state_variants = [ "Installed"; "Uninstalled"; "Enabled"; "Disabled" ]
(* plugin_state_event_type (events.rs). *)
let plugin_state_event_type = function
  | "Installed" -> Some "codex_plugin_installed"
  | "Uninstalled" -> Some "codex_plugin_uninstalled"
  | "Enabled" -> Some "codex_plugin_enabled"
  | "Disabled" -> Some "codex_plugin_disabled"
  | _ -> None
(* TurnSteer error -> rejection reason (facts.rs From impls). *)
let steer_rejection_of_request_error = function
  | "NoActiveTurn" -> Some "no_active_turn"
  | "ExpectedTurnMismatch" -> Some "expected_turn_mismatch"
  | "NonSteerableReview" -> Some "non_steerable_review"
  | "NonSteerableCompact" -> Some "non_steerable_compact"
  | _ -> None
let steer_rejection_of_input_error = function
  | "Empty" -> Some "empty_input"
  | "TooLarge" -> Some "input_too_large"
  | _ -> None
(* TurnCodexError::from_codex_err: usage_limit_window_minutes is
   Some only for UsageLimitReached details; http status and
   subreason pass through. *)
type turn_codex_error = {
  kind : string;
  subreason : string option;
  http_status_code : int option;
  usage_limit_window_minutes : int option;
}
let turn_codex_error_of ~kind ~subreason ~http_status_code ~details =
  let usage_limit_window_minutes =
    match details with
    | `Usage_limit_reached minutes -> minutes
    | `Other -> None
  in
  { kind; subreason; http_status_code; usage_limit_window_minutes }
(* TurnAnalyticsMetadata: root_turn_id / turn_trigger /
   codex_turn_source are read at event construction because
   steering can invalidate a root after config resolution;
   implementations return None for unknown/ambiguous roots. *)
type turn_analytics_metadata = {
  root_turn_id : string option;
  turn_trigger : string option;
  codex_turn_source : string option;
}
let unknown_turn_metadata =
  { root_turn_id = None; turn_trigger = None; codex_turn_source = None }

(* ================================================================== *)
(* 2. Analytics events wire schema (analytics/src/events.rs)          *)
(* ================================================================== *)
(* TrackEventsRequest { events: Vec<TrackEventRequest> };
   TrackEventRequest is #[serde(untagged)]: each variant serializes
   as its request struct { event_type, event_params } with no
   variant tag. SkillInvocation additionally carries skill_id and
   skill_name at top level; AcceptedLineFingerprints repeats
   event_type inside event_params. *)
type event_schema = {
  variant : string;
  event_type : string;
  params_struct : string;
  params_fields : string list; (* wire order *)
  skip_none_fields : string list; (* skip_serializing_if Option::is_none *)
  flatten_fields : string list;
  top_level_extra : string list;
}
let schema variant event_type params_struct params_fields =
  { variant; event_type; params_struct; params_fields; skip_none_fields = [];
    flatten_fields = []; top_level_extra = [] }
let app_server_client_fields =
  [ "product_client_id"; "client_name"; "client_version"; "rpc_transport";
    "experimental_api_enabled" ]
let runtime_metadata_fields =
  [ "codex_rs_version"; "runtime_os"; "runtime_os_version"; "runtime_arch" ]
let tool_item_base_fields =
  [ "turn_trigger"; "thread_id"; "session_id"; "turn_id"; "root_turn_id";
    "item_id"; "cell_id"; "parent_call_id"; "originating_response_id";
    "subsequent_response_id"; "app_server_client"; "runtime"; "thread_source";
    "subagent_source"; "parent_thread_id"; "tool_name"; "tool_event_type";
    "started_at_ms"; "completed_at_ms"; "duration_ms"; "execution_duration_ms";
    "review_count"; "guardian_review_count"; "user_review_count";
    "final_approval_outcome"; "terminal_status"; "failure_kind";
    "requested_additional_permissions"; "requested_network_access" ]
let plugin_metadata_fields =
  [ "install_telemetry"; "plugin_id"; "remote_plugin_id"; "plugin_name";
    "marketplace_name"; "has_skills"; "mcp_server_count"; "connector_ids";
    "product_client_id" ]
let event_schemas =
  [ { (schema "SkillInvocation" "skill_invocation" "SkillInvocationEventParams"
         [ "turn_trigger"; "product_client_id"; "skill_scope"; "plugin_id";
           "remote_plugin_id"; "thread_id"; "turn_id"; "voice_session_id";
           "invoke_type"; "model_slug" ])
      with skip_none_fields = [ "turn_trigger" ];
           top_level_extra = [ "skill_id"; "skill_name" ] };
    schema "ThreadInitialized" "codex_thread_initialized"
      "ThreadInitializedEventParams"
      [ "thread_id"; "session_id"; "app_server_client"; "runtime"; "model";
        "ephemeral"; "is_worktree"; "thread_source"; "initialization_mode";
        "subagent_source"; "parent_thread_id"; "forked_from_thread_id";
        "created_at" ];
    schema "ThreadArchive" "codex_thread_archive_event" "ThreadArchiveEventParams"
      [ "thread_id"; "action"; "occurred_at_ms"; "app_server_client"; "runtime";
        "thread_source"; "parent_thread_id" ];
    { (schema "GuardianReview" "codex_guardian_review"
         "GuardianReviewEventPayload"
         [ "session_id"; "app_server_client"; "runtime"; "guardian_review" ])
      with flatten_fields = [ "guardian_review" ] };
    { (schema "GuardianV2" "codex_guardian_v2_classification"
         "GuardianV2EventParams"
         [ "session_id"; "app_server_client"; "runtime"; "thread_source";
           "subagent_source"; "parent_thread_id"; "guardian_v2" ])
      with flatten_fields = [ "guardian_v2" ] };
    schema "AppMentioned" "codex_app_mentioned" "CodexAppMetadata"
      [ "turn_trigger"; "connector_id"; "thread_id"; "turn_id"; "app_name";
        "product_client_id"; "invoke_type"; "model_slug" ];
    schema "AppUsed" "codex_app_used" "CodexAppUsedMetadata"
      [ "app"; "voice_session_id"; "elicitation_type" ];
    { (schema "HookRun" "codex_hook_run" "CodexHookRunMetadata"
         [ "turn_trigger"; "thread_id"; "turn_id"; "product_client_id";
           "model_slug"; "hook_name"; "hook_source"; "handler_type";
           "execution_mode"; "status" ])
      with skip_none_fields = [ "turn_trigger" ] };
    schema "Compaction" "codex_compaction_event" "CodexCompactionEventParams"
      [ "thread_id"; "session_id"; "turn_id"; "app_server_client"; "runtime";
        "thread_source"; "subagent_source"; "parent_thread_id"; "trigger";
        "reason"; "implementation"; "phase"; "strategy"; "status";
        "voice_session_id"; "codex_error_kind"; "codex_error_http_status_code";
        "usage_limit_window_minutes"; "active_context_tokens_before";
        "active_context_tokens_after"; "retained_image_count";
        "compaction_summary_tokens"; "cached_input_tokens";
        "cache_write_input_tokens"; "started_at"; "completed_at"; "duration_ms" ];
    schema "Goal" "codex_goal_event" "CodexGoalEventParams"
      [ "thread_id"; "session_id"; "turn_id"; "app_server_client"; "runtime";
        "thread_source"; "subagent_source"; "parent_thread_id"; "goal_id";
        "event_kind"; "goal_status"; "has_token_budget";
        "cumulative_tokens_accounted"; "cumulative_time_accounted_seconds" ];
    { (schema "ModelFallback" "codex_model_fallback"
         "ModelFallbackEventParams"
         [ "schema_version"; "occurred_at_ms"; "session_id";
           "app_server_client"; "runtime"; "event" ])
      with flatten_fields = [ "event" ] };
    schema "ThreadHintStatus" "codex_thread_hint_status"
      "ThreadHintStatusEventParams"
      [ "thread_id"; "session_id"; "app_server_client"; "runtime";
        "thread_source"; "subagent_source"; "parent_thread_id"; "status";
        "occurred_at_ms" ];
    schema "McpRuntimeRefresh" "codex_mcp_runtime_refresh_event"
      "McpRuntimeRefreshEventParams"
      [ "thread_id"; "session_id"; "app_server_client"; "runtime"; "reasons";
        "occurred_at_ms"; "thread_source"; "subagent_source";
        "parent_thread_id" ];
    { (schema "TurnEvent" "codex_turn_event" "CodexTurnEventParams"
         [ "critical_path"; "thread_id"; "session_id"; "turn_id";
           "active_plugin_ids_at_turn_start"; "voice_session_id"; "root_turn_id";
           "turn_trigger"; "codex_turn_source"; "submission_type";
           "app_server_client"; "runtime"; "ephemeral"; "thread_source";
           "initialization_mode"; "subagent_source"; "parent_thread_id"; "model";
           "model_provider"; "sandbox_policy"; "reasoning_effort";
           "reasoning_summary"; "service_tier"; "approval_policy";
           "granular_approval_config"; "approvals_reviewer";
           "guardian_v2_enabled"; "multi_agent_version"; "sandbox_network_access";
           "windows_mxc_opt_out"; "collaboration_mode"; "personality";
           "workspace_kind"; "num_input_images"; "image_preparations";
           "is_first_turn"; "status"; "explicit_client_interrupt_requested_at_ms";
           "turn_error"; "codex_error_kind"; "codex_error_subreason";
           "codex_error_http_status_code"; "usage_limit_window_minutes";
           "steer_count"; "used_dictation"; "total_tool_call_count";
           "shell_command_count"; "file_change_count"; "mcp_tool_call_count";
           "dynamic_tool_call_count"; "subagent_tool_call_count";
           "web_search_count"; "image_generation_count"; "token_usage";
           "turn_profile" ])
      with flatten_fields = [ "critical_path" ];
           skip_none_fields =
             [ "granular_approval_config"; "used_dictation" ] };
    schema "TurnSteer" "codex_turn_steer_event" "CodexTurnSteerEventParams"
      [ "thread_id"; "session_id"; "expected_turn_id"; "accepted_turn_id";
        "app_server_client"; "runtime"; "thread_source"; "subagent_source";
        "parent_thread_id"; "num_input_images"; "result"; "rejection_reason";
        "created_at" ];
    { (schema "ArtifactOperation" "codex_artifact_operation"
         "CodexArtifactOperationEventParams"
         [ "turn_trigger"; "thread_id"; "turn_id"; "item_id"; "lifecycle";
           "occurred_at_ms"; "product_client_id"; "runtime"; "model_slug";
           "plugin_id"; "script_path"; "skill"; "artifact_type";
           "operation_kind"; "expected_output_count"; "output_format";
           "execution_backend" ])
      with skip_none_fields = [ "turn_trigger" ] };
    schema "CommandExecution" "codex_command_execution_event"
      "CodexCommandExecutionEventParams"
      ([ "sandbox_backend"; "executor_environment_id"; "model_slug";
         "reasoning_effort"; "base"; "plugin_id"; "script_path";
         "command_execution_source"; "exit_code"; "command_total_action_count";
         "command_read_action_count"; "command_list_files_action_count";
         "command_search_action_count"; "command_unknown_action_count" ]);
    schema "PluginMeasurement" "codex_plugin_measurement_event"
      "CodexPluginMeasurementEventParams"
      [ "thread_id"; "turn_id"; "item_id"; "originator"; "model_slug";
        "reasoning_effort"; "plugin_id"; "execution_id"; "operation";
        "measurement_name"; "number_value"; "dimensions" ];
    schema "FileChange" "codex_file_change_event" "CodexFileChangeEventParams"
      [ "base"; "file_change_count"; "file_add_count"; "file_update_count";
        "file_delete_count"; "file_move_count" ];
    { (schema "CuaToolCallStarted" "codex_cua_tool_call_started"
         "CodexCuaToolCallStartedEventParams"
         [ "turn_trigger"; "thread_id"; "session_id"; "turn_id"; "root_turn_id";
           "item_id"; "cell_id"; "parent_call_id"; "originating_response_id";
           "app_server_client"; "runtime"; "thread_source"; "subagent_source";
           "parent_thread_id"; "tool_event_type"; "started_at_ms";
           "mcp_server_name"; "mcp_tool_name"; "plugin_id"; "connector_id" ])
      with skip_none_fields = [ "turn_trigger" ] };
    schema "McpToolCall" "codex_mcp_tool_call_event" "CodexMcpToolCallEventParams"
      [ "base"; "mcp_server_name"; "mcp_tool_name"; "mcp_error_present";
        "plugin_id"; "connector_id"; "voice_session_id"; "elicitation_type" ];
    schema "DynamicToolCall" "codex_dynamic_tool_call_event"
      "CodexDynamicToolCallEventParams"
      [ "base"; "dynamic_tool_name"; "success"; "output_content_item_count";
        "output_text_item_count"; "output_image_item_count";
        "output_audio_item_count" ];
    schema "ControlToolCall" "codex_control_tool_call_event"
      "CodexControlToolCallEventParams" [ "base"; "success" ];
    schema "CollabAgentToolCall" "codex_collab_agent_tool_call_event"
      "CodexCollabAgentToolCallEventParams"
      [ "base"; "sender_thread_id"; "receiver_thread_count"; "receiver_thread_ids";
        "requested_model"; "requested_reasoning_effort"; "agent_state_count";
        "completed_agent_count"; "failed_agent_count" ];
    schema "WebSearch" "codex_web_search_event" "CodexWebSearchEventParams"
      [ "base"; "web_search_action"; "query_present"; "query_count" ];
    schema "ImageGeneration" "codex_image_generation_event"
      "CodexImageGenerationEventParams"
      [ "base"; "revised_prompt_present"; "saved_path_present";
        "transparent_background"; "imagegen_request_id"; "generation_id" ];
    schema "AcceptedLineFingerprints" "codex_accepted_line_fingerprints"
      "CodexAcceptedLineFingerprintsEventParams"
      [ "event_type"; "turn_id"; "thread_id"; "product_surface"; "model_slug";
        "completed_at"; "repo_hash"; "accepted_added_lines";
        "accepted_deleted_lines"; "line_fingerprints" ];
    schema "ReviewEvent" "codex_review_event" "CodexReviewEventParams"
      [ "thread_id"; "turn_id"; "item_id"; "review_id"; "app_server_client";
        "runtime"; "thread_source"; "subagent_source"; "parent_thread_id";
        "subject_kind"; "subject_name"; "reviewer"; "trigger"; "status";
        "resolution"; "started_at_ms"; "completed_at_ms"; "duration_ms" ];
    schema "PluginUsed" "codex_plugin_used" "CodexPluginUsedMetadata"
      [ "turn_trigger"; "plugin"; "mcp_server_names"; "thread_id"; "turn_id";
        "model_slug" ];
    schema "PluginInstallRequested" "codex_plugin_install_requested"
      "CodexPluginInstallRequestedMetadata"
      [ "suggestion_id"; "plugins"; "source"; "thread_id"; "turn_id";
        "model_slug"; "product_client_id" ];
    schema "PluginInstalled" "codex_plugin_installed" "CodexPluginMetadata"
      plugin_metadata_fields;
    schema "PluginUninstalled" "codex_plugin_uninstalled" "CodexPluginMetadata"
      plugin_metadata_fields;
    schema "PluginEnabled" "codex_plugin_enabled" "CodexPluginMetadata"
      plugin_metadata_fields;
    schema "PluginDisabled" "codex_plugin_disabled" "CodexPluginMetadata"
      plugin_metadata_fields;
    schema "PluginInstallFailed" "codex_plugin_install_failed"
      "CodexPluginInstallFailedMetadata"
      [ "plugin"; "source"; "error_type"; "sub_error_type" ];
    schema "ExternalAgentConfigImportCompleted"
      "codex_onboarding_external_agent_import_complete"
      "CodexOnboardingExternalAgentImportCompleteMetadata"
      [ "import_id"; "source"; "provider_id"; "item_type"; "success_count";
        "failed_count"; "product_client_id" ];
    schema "ExternalAgentConfigImportFailure"
      "codex_onboarding_external_agent_import_failure"
      "CodexOnboardingExternalAgentImportFailureMetadata"
      [ "import_id"; "source"; "provider_id"; "item_type"; "failure_stage";
        "error_type"; "sub_error_type"; "product_client_id" ] ]
let event_schema_of_variant v =
  List.find_opt (fun s -> s.variant = v) event_schemas
let event_type_of_variant v =
  Option.map (fun s -> s.event_type) (event_schema_of_variant v)
(* GuardianV2 event_type depends on kind, not variant alone. *)
let guardian_v2_event_type = function
  | "Classification" -> Some "codex_guardian_v2_classification"
  | "FastDecision" -> Some "codex_guardian_v2_fast_decision"
  | _ -> None
(* should_send_in_isolated_request: AcceptedLineFingerprints only. *)
let should_send_in_isolated_request variant =
  variant = "AcceptedLineFingerprints"
(* can_send_with_api_key_auth: six kinds, each gated on a present
   (Option) or non-empty (String) plugin_id; everything else false.
   Note PluginUsed/SkillInvocation/Cua/Mcp use Option presence,
   ArtifactOperation/PluginMeasurement use non-empty string. *)
let can_send_with_api_key_auth ~variant ~plugin_id =
  match variant with
  | "PluginUsed" | "SkillInvocation" | "CuaToolCallStarted" | "McpToolCall" ->
      plugin_id <> None
  | "ArtifactOperation" | "PluginMeasurement" ->
      (match plugin_id with Some s -> s <> "" | None -> false)
  | _ -> false
(* GuardianReviewedAction: #[serde(tag = "type", rename_all =
   "snake_case")] internally tagged enum. *)
let guardian_reviewed_action_wire =
  [ ("NativeToolCall", "native_tool_call", []);
    ("Shell", "shell", [ "sandbox_permissions"; "additional_permissions" ]);
    ( "UnifiedExec", "unified_exec",
      [ "sandbox_permissions"; "additional_permissions"; "tty" ] );
    ("WriteStdin", "write_stdin", [ "tty" ]);
    ( "Execve", "execve",
      [ "source"; "additional_permissions" ] );
    ("ApplyPatch", "apply_patch", []);
    ("NetworkAccess", "network_access", [ "protocol"; "port" ]);
    ( "McpToolCall", "mcp_tool_call",
      [ "server"; "tool_name"; "connector_id"; "connector_name";
        "tool_title" ] );
    ("RequestPermissions", "request_permissions", []) ]
let guardian_additional_permissions_fields = [ "network" ]
let guardian_network_permissions_fields = [ "enabled" ]
(* ModelFallback inner event (model_fallback.rs): phase is an
   internally tagged enum; schema_version is pinned to 1 by the
   reducer; policy_version is a &'static str on the fact. *)
let model_fallback_event_fields =
  [ "thread_id"; "turn_id"; "recovery_id"; "policy_version"; "source_model";
    "target_model"; "mode"; "requested_program"; "resolved_program"; "phase" ]
let model_fallback_schema_version = 1
let model_fallback_event_type = "codex_model_fallback"
let model_fallback_skip_reasons =
  [ "gate_disabled"; "unsupported_host"; "unsupported_turn"; "access_unknown";
    "daybreak_off"; "source_ineligible"; "no_eligible_target"; "model_locked";
    "incompatible_settings"; "context_limit"; "budget_exhausted";
    "attempt_unsafe"; "listener_unavailable" ]
let model_fallback_outcomes =
  [ "answered"; "cyber_refusal"; "other_refusal"; "access_denied";
    "usage_limit"; "cancelled"; "failed"; "no_answer" ]
(* TurnCriticalPath flattening (turn_critical_path.rs): Disabled
   and Incomplete keep every duration field present as null;
   incomplete_reasons is skipped entirely when empty (Disabled
   and Complete), present only for Incomplete. *)
let critical_path_fields =
  [ "critical_path_status"; "critical_path_duration_ms";
    "critical_path_inference_ms"; "critical_path_sampling_ms";
    "critical_path_sampling_engine_ttft_ms";
    "critical_path_sampling_engine_generation_ms"; "critical_path_compaction_ms";
    "critical_path_auto_review_ms"; "critical_path_auto_review_overhead_ms";
    "critical_path_user_wait_ms"; "critical_path_tools_ms";
    "critical_path_overhead_ms"; "critical_path_unknown_ms";
    "critical_path_incomplete_reasons" ]
let critical_path_incomplete_reasons =
  [ "code_mode_unsupported"; "unsupported_operation"; "missing_turn_start";
    "unattributed_review"; "unattributed_user_wait"; "forced_teardown";
    "unclassified" ]
let critical_path_status = function
  | `Disabled -> "disabled"
  | `Incomplete _ -> "incomplete"
  | `Complete -> "complete"
(* Accepted lines: line_fingerprints is statically empty ([(); 0])
   because warehouse schemas require the field; the reducer input
   event_type uses a dot ("codex.accepted_line_fingerprints")
   while the wire event_type uses underscores. *)
let accepted_line_input_event_type = "codex.accepted_line_fingerprints"
let accepted_line_product_surface = "codex"

(* ================================================================== *)
(* 3. Analytics reducer (analytics/src/reducer.rs)                    *)
(* ================================================================== *)
let max_tool_response_entries = 256
let max_recent_voice_session_windows = 16
let max_plugin_measurements_per_batch = 100
let max_plugin_measurement_dimensions = 8
let max_plugin_measurement_identifier_bytes = 64
(* Matches the fact queue capacity: incomplete turns are not
   retained without bound when lifecycle facts are dropped. *)
let max_pending_turns = 256
let max_pending_mcp_runtime_refreshes = 256
let max_pending_mcp_tool_elicitations = 256
(* valid_plugin_measurement_identifier: first char a-z, total
   <= 64 bytes, rest [a-z0-9_]. Byte length, not char count. *)
let valid_plugin_measurement_identifier value =
  let n = String.length value in
  n >= 1 && n <= max_plugin_measurement_identifier_bytes
  && value.[0] >= 'a' && value.[0] <= 'z'
  &&
  let rec go i =
    i >= n
    || ((value.[i] >= 'a' && value.[i] <= 'z')
        || (value.[i] >= '0' && value.[i] <= '9')
        || value.[i] = '_')
       && go (i + 1)
  in
  go 1
type plugin_measurement_row = {
  measurement_name : string;
  number_value : float;
  dimensions : (string * string) list; (* BTreeMap: sorted keys *)
}
let valid_plugin_measurement_row row =
  Float.is_finite row.number_value
  && valid_plugin_measurement_identifier row.measurement_name
  && List.length row.dimensions <= max_plugin_measurement_dimensions
  && List.for_all
       (fun (name, value) ->
         valid_plugin_measurement_identifier name
         && valid_plugin_measurement_identifier value)
       row.dimensions
(* Reducer state tables (field, key, value) in declaration order. *)
let reducer_state_tables =
  [ ("requests", "(connection_id, RequestId)", "RequestState");
    ("turns", "turn_id", "TurnState");
    ("turn_order", "VecDeque<turn_id>", "eviction order");
    ("connections", "connection_id", "ConnectionState");
    ("threads", "thread_id", "ThreadAnalyticsState");
    ("tool_items_started_at_ms", "ToolItemKey",
     "(started_at_ms, Option<ModelInvocationContext>)");
    ("tool_response_states", "(thread_id, turn_id)", "ToolResponseState");
    ("code_mode_cells", "thread_id -> call_id", "CodeModeCellState");
    ("pending_reviews", "RequestId", "PendingReviewState");
    ("item_review_summaries", "ToolItemKey", "ItemReviewSummary");
    ("pending_mcp_tool_elicitations", "VecDeque<(ToolItemKey, ElicitationType)>",
     "bounded 256, evict oldest");
    ("pending_mcp_runtime_refreshes", "VecDeque<McpRuntimeRefreshEvent>",
     "bounded 256") ]
let request_state_variants =
  [ "TurnStart"; "TurnSteer"; "ExplicitClientInterrupt" ]
let turn_dictation_variants = [ "NoUserInput(default)"; "Unknown"; "Known(bool)" ]
let tool_event_emission_variants = [ "ImmediateUnlessCorrelated"; "AwaitResponse" ]
let missing_analytics_context_variants =
  [ "ThreadConnection"; "TurnConnection"; "Connection{connection_id}";
    "ThreadMetadata" ]
(* Drop-site event names used in missing-context warnings. *)
let drop_site_event_names =
  [ "guardian"; "review"; "compaction"; "goal"; "tool item";
    "CUA tool call start"; "turn steer"; "turn" ]
(* ThreadMetadataState::from_thread_metadata: subagent_source is
   Some only for SessionSource::SubAgent; Cli/VSCode/Exec/Mcp/
   Custom/Internal/Unknown all yield None. *)
let subagent_source_of_session_source = function
  | `Sub_agent name -> Some name
  | `Cli | `VSCode | `Exec | `Mcp | `Custom _ | `Internal _ | `Unknown -> None
(* app_server_client: thread originator, when present, replaces
   product_client_id on a clone of the connection metadata. *)
let app_server_client_product_id ~connection_product_id ~originator =
  match originator with Some o -> o | None -> connection_product_id
type voice_session_window = {
  session_id : string option;
  started_at : int;
  closed_at : int option;
}
(* voice_session_id_at: active window first, then recent windows
   newest-first; a window matches when started_at <= ts and
   (closed_at is None or ts <= closed_at) — both bounds inclusive. *)
let voice_session_id_at ~active ~recent ts =
  let windows = (match active with Some w -> [ w ] | None -> []) @ List.rev recent in
  match
    List.find_opt
      (fun w ->
        w.started_at <= ts
        && (match w.closed_at with None -> true | Some c -> ts <= c))
      windows
  with
  | Some w -> w.session_id
  | None -> None
(* RealtimeHandoffRequested: queued only when no turn is active;
   the queued value is the then-active voice session id (possibly
   None). *)
let realtime_handoff_queued ~active_turn_id = active_turn_id = None
(* turn_state eviction: stale order entries are retained-out
   first; at capacity the oldest retained turn is discarded
   (which may drop incomplete/background-tool analytics) before
   the new turn is appended. Existing turns never re-order. *)
type turn_eviction = Keep | Evict_oldest of string | Append_only
let turn_insertion_decision ~existing ~turn_count ~order =
  if existing then Keep
  else if turn_count >= max_pending_turns then
    match order with oldest :: _ -> Evict_oldest oldest | [] -> Append_only
  else Append_only
(* discard_turn cascade: removes the turn plus every per-turn
   entry in tool_items_started_at_ms, tool_response_states,
   pending_reviews, item_review_summaries and
   pending_mcp_tool_elicitations. Connections/threads/code-mode
   cells are NOT touched. *)
let discard_turn_cascade =
  [ "turns"; "tool_items_started_at_ms"; "tool_response_states";
    "pending_reviews"; "item_review_summaries";
    "pending_mcp_tool_elicitations" ]
(* TurnToolCounts::record: non-tool items return before total
   increments; SubAgentActivity Completed returns; collab/subagent
   ids dedupe through subagent_tool_call_ids (duplicate id returns
   without counting). *)
type turn_tool_counts = {
  total : int;
  shell_command : int;
  file_change : int;
  mcp_tool_call : int;
  dynamic_tool_call : int;
  subagent_tool_call : int;
  subagent_tool_call_ids : string list;
  web_search : int;
  image_generation : int;
}
let empty_tool_counts =
  { total = 0; shell_command = 0; file_change = 0; mcp_tool_call = 0;
    dynamic_tool_call = 0; subagent_tool_call = 0; subagent_tool_call_ids = [];
    web_search = 0; image_generation = 0 }
let record_tool_item counts item =
  let bump f = { (f counts) with total = counts.total + 1 } in
  match item with
  | `Command_execution ->
      bump (fun c -> { c with shell_command = c.shell_command + 1 })
  | `File_change -> bump (fun c -> { c with file_change = c.file_change + 1 })
  | `Mcp_tool_call ->
      bump (fun c -> { c with mcp_tool_call = c.mcp_tool_call + 1 })
  | `Dynamic_tool_call ->
      bump (fun c -> { c with dynamic_tool_call = c.dynamic_tool_call + 1 })
  | `Sub_agent_activity_completed -> counts
  | `Collab_agent_tool_call id | `Sub_agent_activity id ->
      if List.mem id counts.subagent_tool_call_ids then counts
      else
        bump (fun c ->
            { c with subagent_tool_call = c.subagent_tool_call + 1;
                     subagent_tool_call_ids = id :: c.subagent_tool_call_ids })
  | `Web_search -> bump (fun c -> { c with web_search = c.web_search + 1 })
  | `Image_generation ->
      bump (fun c -> { c with image_generation = c.image_generation + 1 })
  | `User_message | `Hook_prompt | `Agent_message | `Function_call_output
  | `Plan | `Reasoning | `Image_view | `Sleep | `Entered_review_mode
  | `Exited_review_mode | `Context_compaction ->
      counts
(* Ingest dispatch: fact -> handler. ClientResponse first converts
   via into_client_response(request_id); a None conversion drops
   the fact silently. ErrorResponse ignores the error body. *)
let ingest_dispatch =
  [ ("Initialize", "ingest_initialize");
    ("ClientRequest", "ingest_request");
    ("ExplicitClientInterruptRequest", "requests.insert(ExplicitClientInterrupt)");
    ("ClientResponse", "into_client_response? then ingest_response");
    ("ErrorResponse", "ingest_error_response (error body ignored)");
    ("Notification", "ingest_notification");
    ("ServerRequest", "ingest_server_request");
    ("ServerResponse", "ingest_server_response");
    ("EffectivePermissionsApprovalResponse",
     "ingest_effective_permissions_approval_response");
    ("ServerRequestAborted", "ingest_server_request_aborted");
    ("RealtimeHandoffRequested", "queue pending voice handoff if no active turn");
    ("RealtimeSessionStarted", "start_voice_session");
    ("RealtimeSessionUpdated", "set_active_voice_session_id");
    ("RealtimeSessionClosed", "close_voice_session") ]
let custom_ingest_dispatch =
  [ ("ArtifactOperation", "ingest_artifact_operation");
    ("CodeModeToolCall", "ingest_code_mode_tool_call");
    ("ControlToolCall", "ingest_control_tool_call");
    ("SubAgentThreadStarted", "ingest_subagent_thread_started");
    ("Compaction", "ingest_compaction");
    ("Goal", "ingest_goal");
    ("ModelFallback", "inline: turn-connection gate, schema_version=1");
    ("ThreadHintStatus", "inline: thread_context_or_warn");
    ("McpRuntimeRefresh", "ingest_mcp_runtime_refresh (pending queue)");
    ("GuardianReview", "ingest_guardian_review");
    ("GuardianV2", "inline: kind selects event_type");
    ("TurnResolvedConfig", "ingest_turn_resolved_config");
    ("TurnTokenUsage", "ingest_turn_token_usage");
    ("TurnProfile", "ingest_turn_profile");
    ("TurnCodexError", "ingest_turn_codex_error (stored, emitted with turn)");
    ("AcceptedUserInput", "dictation state on TurnState");
    ("ImagePreparation", "ingest_image_preparation (stored on TurnState)");
    ("SkillInvoked", "ingest_skill_invoked");
    ("AppMentioned", "ingest_app_mentioned");
    ("AppUsed", "ingest_app_used");
    ("McpToolCallElicitation", "pending elicitation queue (bounded 256)");
    ("HookRun", "ingest_hook_run");
    ("PluginUsed", "ingest_plugin_used");
    ("PluginInstallRequested", "ingest_plugin_install_requested");
    ("PluginStateChanged", "ingest_plugin_state_changed");
    ("PluginInstallFailed", "ingest_plugin_install_failed");
    ("PluginMeasurements", "ingest_plugin_measurements");
    ("ExternalAgentConfigImportCompleted",
     "ingest_external_agent_config_import_completed");
    ("ExternalAgentConfigImportFailure",
     "ingest_external_agent_config_import_failure") ]
(* ModelFallback gate: without a turn connection, only the
   Evaluated phase may proceed (it still needs thread context);
   later phases warn TurnConnection and drop. The turn must also
   belong to the event's thread. *)
let model_fallback_admission ~turn_connection ~phase_is_evaluated =
  match turn_connection with
  | Some _ -> `Proceed
  | None -> if phase_is_evaluated then `Proceed else `Drop_turn_connection
(* Outcome mappings: InProgress yields None (no event yet). *)
type tool_outcome = (string * string option) option
let outcome_completed : tool_outcome = Some ("completed", None)
let outcome_failed_tool_error : tool_outcome = Some ("failed", Some "tool_error")
let outcome_rejected_approval : tool_outcome =
  Some ("rejected", Some "approval_denied")
let command_execution_outcome = function
  | "InProgress" -> None
  | "Completed" -> outcome_completed
  | "Failed" -> outcome_failed_tool_error
  | "Declined" -> outcome_rejected_approval
  | _ -> None
let patch_apply_outcome = command_execution_outcome
let mcp_tool_call_outcome = function
  | "InProgress" -> None
  | "Completed" -> outcome_completed
  | "Failed" -> outcome_failed_tool_error
  | _ -> None
let dynamic_tool_call_outcome = mcp_tool_call_outcome
let collab_tool_call_outcome = function
  | "InProgress" -> None
  | "Completed" -> outcome_completed
  | "Interrupted" -> Some ("interrupted", None)
  | "Failed" -> outcome_failed_tool_error
  | _ -> None
(* Image generation status is a free string: only failed/error
   fail; every other spelling completes. *)
let image_generation_outcome = function
  | "failed" | "error" -> ("failed", Some "tool_error")
  | _ -> ("completed", None)
let command_execution_tool_name = function
  | "UnifiedExecStartup" | "UnifiedExecInteraction" -> Some "unified_exec"
  | "UserShell" -> Some "user_shell"
  | "Agent" -> Some "shell"
  | _ -> None
let collab_agent_tool_name = function
  | "SpawnAgent" -> Some "spawn_agent"
  | "SendInput" -> Some "send_input"
  | "ResumeAgent" -> Some "resume_agent"
  | "Wait" -> Some "wait_agent"
  | "CloseAgent" -> Some "close_agent"
  | "SendMessage" -> Some "send_message"
  | "FollowupTask" -> Some "followup_task"
  | "InterruptAgent" -> Some "interrupt_agent"
  | "ListAgents" -> Some "list_agents"
  | _ -> None
(* Review results. *)
let command_execution_review_result = function
  | "Accept" -> Some ("approved", "none")
  | "AcceptForSession" -> Some ("approved", "session_approval")
  | "AcceptWithExecpolicyAmendment" -> Some ("approved", "exec_policy_amendment")
  | "ApplyNetworkPolicyAmendmentAllow" ->
      Some ("approved", "network_policy_amendment")
  | "ApplyNetworkPolicyAmendmentDeny" ->
      Some ("denied", "network_policy_amendment")
  | "Decline" -> Some ("denied", "none")
  | "Cancel" -> Some ("aborted", "none")
  | _ -> None
let file_change_review_result = function
  | "Accept" -> Some ("approved", "none")
  | "AcceptForSession" -> Some ("approved", "session_approval")
  | "Decline" -> Some ("denied", "none")
  | "Cancel" -> Some ("aborted", "none")
  | _ -> None
(* Empty granted permissions deny regardless of scope. *)
let effective_permissions_review_result ~permissions_empty ~scope =
  if permissions_empty then ("denied", "none")
  else
    match scope with
    | "Session" -> ("approved", "session_approval")
    | _ -> ("approved", "none")
let guardian_review_result = function
  | "InProgress" -> None
  | "Approved" -> Some ("approved", "none")
  | "Denied" -> Some ("denied", "none")
  | "TimedOut" -> Some ("timed_out", "none")
  | "Aborted" -> Some ("aborted", "none")
  | _ -> None
let user_review_id request_id = "user:" ^ request_id
(* observed_duration_ms: checked_sub; clock skew yields None,
   never a wrapped or clamped duration. *)
let observed_duration_ms ~started_at_ms ~completed_at_ms =
  if completed_at_ms >= started_at_ms then Some (completed_at_ms - started_at_ms)
  else None
(* Counts. *)
let file_change_counts kinds =
  List.fold_left
    (fun (add, update, delete, move) -> function
      | `Add -> (add + 1, update, delete, move)
      | `Delete -> (add, update, delete + 1, move)
      | `Update_move -> (add, update, delete, move + 1)
      | `Update -> (add, update + 1, delete, move))
    (0, 0, 0, 0) kinds
let dynamic_content_counts items =
  let text, image, audio =
    List.fold_left
      (fun (t, i, a) -> function
        | `Text -> (t + 1, i, a)
        | `Image -> (t, i + 1, a)
        | `Audio -> (t, i, a + 1))
      (0, 0, 0) items
  in
  (List.length items, text, image, audio)
let command_action_count_kinds =
  [ "command_total_action_count"; "command_read_action_count";
    "command_list_files_action_count"; "command_search_action_count";
    "command_unknown_action_count" ]
(* web_search_query_count: Search with queries list counts the
   list; Search with only a query counts 1; Search with neither
   is None; other actions are None; no action falls back to the
   item query being non-blank after trim. *)
let web_search_query_count ~query ~action =
  match action with
  | Some (`Search (q, queries)) ->
      (match queries with
       | Some qs -> Some (List.length qs)
       | None -> Option.map (fun _ -> 1) q)
  | Some (`Open_page | `Find_in_page | `Other) -> None
  | None -> if trim query <> "" then Some 1 else None
(* sandbox_policy_mode: managed full-disk-write splits on network
   (enabled -> full_access, disabled -> external_sandbox); no
   writable roots -> read_only; otherwise workspace_write. *)
let sandbox_policy_mode ~profile ~full_disk_write ~network_enabled
    ~writable_roots_empty =
  match profile with
  | `Disabled -> "full_access"
  | `External -> "external_sandbox"
  | `Managed ->
      if full_disk_write then
        if network_enabled then "full_access" else "external_sandbox"
      else if writable_roots_empty then "read_only"
      else "workspace_write"
let collaboration_mode_mode = function
  | "Plan" -> Some "plan"
  | "Default" -> Some "default"
  | _ -> None
(* reasoning_summary/personality: None variant and absent both
   serialize as None; other values use Display spelling. *)
let optional_mode = function None | Some "None" -> None | Some s -> Some s
let analytics_turn_status = function
  | "Completed" -> Some "completed"
  | "Failed" -> Some "failed"
  | "Interrupted" -> Some "interrupted"
  | "InProgress" -> None
  | _ -> None
let num_input_images kinds =
  List.length (List.filter (function `Image | `Local_image -> true | _ -> false) kinds)
let rejection_reason_from_error_type = function
  | Some (`Turn_steer e) -> steer_rejection_of_request_error e
  | Some (`Input e) -> steer_rejection_of_input_error e
  | None -> None
(* accepted_line_event_input: needs latest_diff, non-zero counts,
   thread_id and resolved_config; repo_hash is always None,
   product_surface always "codex", completed_at is unix seconds,
   and the cwd rides along for repo hashing downstream. *)
let accepted_line_admission ~has_diff ~added ~deleted ~has_thread ~has_config =
  has_diff && (added <> 0 || deleted <> 0) && has_thread && has_config
(* skill_id_for_local_skill: sha1 hex of
   "{repo_<url>|personal}_{normalized_path}_{skill_name}".
   normalize_path: foreign paths keep native spelling with
   backslashes replaced; repo skills relativize to the
   canonicalized repo root (falling back to the absolute path
   when strip_prefix fails); others use the canonicalized
   absolute path. Canonicalize failure falls back to the raw
   path. The SHA-1 itself is the ococ-carried digest surface;
   only the preimage shape is transcribed here. *)
let skill_id_preimage ~repo_url ~normalized_path ~skill_name =
  let prefix = match repo_url with Some url -> "repo_" ^ url | None -> "personal" in
  prefix ^ "_" ^ normalized_path ^ "_" ^ skill_name
let backslashes_to_slashes s =
  String.map (fun c -> if c = '\\' then '/' else c) s
let safe_plugin_relative_script_path_note =
  "script paths are rejected when unsafe (absolute/traversal) before \
   they reach command-execution analytics; see reducer \
   safe_plugin_relative_script_path"
(* Flush surface: flush drains all threads; flush_thread scopes
   to one thread; pending tool events flush when their sampling
   response correlation arrives or at flush time. *)
let reducer_flush_surface =
  [ "flush"; "flush_thread"; "flush_pending_tool_events";
    "flush_pending_mcp_runtime_refreshes"; "maybe_emit_turn_event" ]
(* maybe_emit_turn_event gate: a turn event emits once
   (turn_event_emitted), only after completion is known and no
   pending tool items remain for the turn. *)
let turn_event_emission ~already_emitted ~completed ~pending_tool_items =
  (not already_emitted) && completed && not pending_tool_items

(* ================================================================== *)
(* 4. OTEL logs/traces provider (otel/src/provider.rs et al.)          *)
(* ================================================================== *)
(* ExporterScope compile-time matrix (provider/exporters.rs):
   ALL/TRACES/METRICS/CONFIGURE_HTTP_CLIENT. TRACES and METRICS
   default to ALL. SdkDefault<E> keeps E's signals but disables
   HTTP-client configuration (SDK default client). *)
type exporter_scope = {
  scope_name : string;
  all : bool;
  traces : bool;
  metrics : bool;
  configure_http_client : bool;
}
let exporter_scopes =
  [ { scope_name = "AllExporters"; all = true; traces = true; metrics = true;
      configure_http_client = true };
    { scope_name = "HttpTraces"; all = false; traces = true; metrics = false;
      configure_http_client = true };
    { scope_name = "HttpMetrics"; all = false; traces = false; metrics = true;
      configure_http_client = true };
    { scope_name = "SdkDefault<HttpTraces>"; all = false; traces = true;
      metrics = false; configure_http_client = false };
    { scope_name = "SdkDefault<HttpMetrics>"; all = false; traces = false;
      metrics = true; configure_http_client = false } ]
let unsupported_exporter_error =
  "configured exporter is not supported by this provider"
let http_traces_grpc_error = "this provider requires OTLP/HTTP for traces"
(* try_new_with_exporters admission, in order:
   1. scope check: a configured signal outside the scope errors
      (logs need ALL, traces need TRACES, metrics need METRICS);
   2. enabled = scope && configured (metrics compares the
      *resolved* exporter, so Statsig counts as configured);
   3. nothing enabled -> clear tracestate entries, install noop
      global tracer, return None;
   4. validate span attributes (only when traces enabled),
      tracestate entries, resource attributes — before any
      process-global mutation;
   5. headers helper starts only if it applies to at least one
      OTLP/HTTP signal and the scope configures HTTP clients;
   6. build metrics, then logger, then tracer provider;
   7. prepare shutdown worker, then set tracestate, install
      global tracer + propagator, install global metrics. *)
type provider_admission =
  | Unsupported_signal
  | Disabled_noop
  | Build of { logs : bool; traces : bool; metrics : bool }
let provider_admission scope ~log_configured ~trace_configured
    ~metrics_configured ~metrics_resolved_none =
  if
    ((not scope.all) && log_configured)
    || ((not scope.traces) && trace_configured)
    || ((not scope.metrics) && metrics_configured)
  then Unsupported_signal
  else
    let logs = scope.all && log_configured in
    let traces = scope.traces && trace_configured in
    let metrics = scope.metrics && not metrics_resolved_none in
    if (not logs) && (not traces) && not metrics then Disabled_noop
    else Build { logs; traces; metrics }
(* try_new_for_process: when the built provider has no metrics,
   buffered startup operations are disabled (owner None);
   try_new leaves that decision to its host. *)
let process_provider_disables_buffered ~has_metrics = not has_metrics
let provider_construction_order =
  [ "scope admission"; "validate span/tracestate/resource attributes";
    "start headers helper (if applies)"; "build metrics client";
    "make log resource"; "make trace resource"; "build logger";
    "build tracer provider"; "prepare shutdown worker";
    "set tracestate entries"; "install global tracer + propagator";
    "install global metrics" ]
(* shutdown(): at most once (AtomicBool swap AcqRel); order is
   tracer provider, metrics, logger, headers helper; errors are
   swallowed. Drop calls shutdown. *)
let provider_shutdown_order =
  [ "tracer_provider"; "metrics"; "logger"; "headers_helper" ]
let shutdown_worker_thread_name = "codex-otel-shutdown"
let shutdown_worker_channel_bound = 1
let shutdown_worker_errors =
  [ "telemetry shutdown worker stopped before initializing";
    "telemetry shutdown worker was not initialized";
    "telemetry shutdown worker stopped before receiving the provider";
    "telemetry shutdown worker stopped before completing";
    "telemetry shutdown exceeded its time budget" ]
(* shutdown_with_timeout: without a prepared worker it errors
   NotConnected and leaks the provider via ManuallyDrop rather
   than running a blocking destructor inline. *)
type shutdown_with_timeout_outcome =
  | Shutdown_ok
  | Shutdown_not_connected_leaked
  | Shutdown_broken_pipe of string
  | Shutdown_timed_out
(* Resource attributes: service.name (builder), service.version,
   env; host.name only for Logs and only when the detected
   hostname normalizes non-empty; configured attributes merge
   only for OTLP HTTP/gRPC exporters (not None/Statsig). *)
let env_attribute = "env"
let host_name_attribute = "host.name"
let service_name_attribute = "service.name"
let service_version_attribute = "service.version"
let normalize_host_name host =
  let t = trim host in
  if t = "" then None else Some t
let resource_attribute_keys ~kind ~host_name ~exporter_is_otlp
    ~configured_keys =
  let base = [ service_version_attribute; env_attribute ] in
  let base =
    match (kind, Option.bind host_name normalize_host_name) with
    | `Logs, Some _ -> base @ [ host_name_attribute ]
    | _ -> base
  in
  if not exporter_is_otlp then base
  else
    let reserved =
      [ service_name_attribute; service_version_attribute; env_attribute;
        host_name_attribute ]
    in
    base
    @ List.filter
        (fun k -> (not (List.mem k reserved)) && not (List.mem k base))
        configured_keys
(* validate_resource_attributes: empty key is InvalidInput with
   this exact wording; checked before global mutation. *)
let validate_resource_attributes keys =
  if List.exists (fun k -> k = "") keys then
    Error "configured resource attribute key must not be empty"
  else Ok ()
(* SpanAttributesProcessor: configured span attributes attach in
   on_start; on_end/force_flush/shutdown are no-ops. The
   processor is installed only when span_attributes is non-empty. *)
let span_attributes_processor_installed attrs = attrs <> []
(* Export filters (targets.rs + provider.rs):
   log export = target starts "codex_otel" and is NOT trace-safe;
   trace-safe = starts "codex_otel.trace_safe";
   trace export: spans pass unless their root module is h2,
   tokio or runtime (exporter self-instrumentation); events pass
   only when trace-safe. *)
let otel_target_prefix = "codex_otel"
let otel_log_only_target = "codex_otel.log_only"
let otel_trace_safe_target = "codex_otel.trace_safe"
let is_trace_safe_target target = starts_with target otel_trace_safe_target
let is_log_export_target target =
  starts_with target otel_target_prefix && not (is_trace_safe_target target)
let trace_export_filter ~is_span ~target =
  if is_span then
    let root =
      match String.index_opt target ':' with
      | Some i -> String.sub target 0 i
      | None -> target
    in
    not (List.mem root [ "h2"; "tokio"; "runtime" ])
  else is_trace_safe_target target
(* install_global_tracer_provider: Some installs provider +
   TraceContextPropagator; None installs NoopTracerProvider
   (propagator left as-is). *)
let global_tracer_install = function
  | Some _ -> [ "set_tracer_provider"; "set_text_map_propagator(TraceContext)" ]
  | None -> [ "set_tracer_provider(Noop)" ]
(* BlockingHttpService (exporters.rs): single-signal OTLP/HTTP
   JSON via SDK default client; settings pin ReqwestDefault
   proxy policy, no helper, runtime_metrics off, empty
   resource/span attributes and tracestate. traces() errors if
   the provider comes back disabled; metrics() may return None
   (Statsig destination resolves to None in debug). *)
let blocking_http_service_settings =
  [ ("proxy_policy", "ReqwestDefault"); ("headers_helper", "None");
    ("runtime_metrics", "false"); ("protocol", "Json");
    ("resource_attributes", "{}"); ("span_attributes", "{}");
    ("tracestate", "{}") ]
let blocking_traces_disabled_error =
  "OTLP/HTTP trace exporter was unexpectedly disabled"
(* build_logger / build_tracer_provider exporter arms:
   resolved None -> bare builder (no exporter);
   Statsig -> unreachable (must be resolved first);
   gRPC -> tonic, enabled roots, assume_http2, metadata from
   headers (invalid name/value pairs silently dropped);
   HTTP -> protocol Binary/Json, configure_http_exporter,
   batch exporter wrapped in PolicyExporter.
   Traces: gRPC under a non-ALL scope errors; HTTP with
   CONFIGURE_HTTP_CLIENT on a multi-thread runtime uses the
   Tokio batch processor + Async transport, otherwise the
   blocking BatchSpanProcessor. *)
let otlp_protocol_of_http = function
  | "Binary" -> Some "HttpBinary"
  | "Json" -> Some "HttpJson"
  | _ -> None
let trace_processor_choice ~configure_http_client ~multi_thread_runtime =
  if configure_http_client && multi_thread_runtime then
    ("TokioBatchSpanProcessor", "Async")
  else ("BatchSpanProcessor", "PreferBlocking")
(* build_header_map: pairs whose name or value fails to parse are
   skipped, never an error; later duplicates replace earlier. *)
let header_map_admission ~name_valid ~value_valid = name_valid && value_valid

(* ================================================================== *)
(* 5. OTLP client construction (otel/src/otlp.rs)                     *)
(* ================================================================== *)
let mtls_pair_error =
  "client_certificate and client_private_key must both be provided for mTLS"
let grpc_endpoint_host_error endpoint =
  "OTLP gRPC endpoint " ^ endpoint ^ " does not include a host"
(* gRPC TLS: domain_name = endpoint host; CA cert replaces roots
   via from_pem; client identity needs both cert and key. *)
let mtls_decision ~cert ~key =
  match (cert, key) with
  | Some _, Some _ -> `Identity
  | Some _, None | None, Some _ -> `Error mtls_pair_error
  | None, None -> `No_identity
(* Blocking HTTP client: CA cert disables built-in roots and adds
   the custom root; identity concatenates cert PEM + key PEM,
   forces rustls and https_only. Parse errors name the file(s):
   "failed to parse certificate {path}: {err}" /
   "failed to parse client identity using {cert} and {key}: {err}".
   read_bytes errors: "failed to read {path}: {err}" keeping the
   io error kind. *)
let http_client_tls_decisions =
  [ ("ca_certificate", "built_in_root_certs=false + add_root_certificate");
    ("client_identity", "cert_pem ++ key_pem, rustls, https_only");
    ("timeout", "resolve_otlp_timeout(signal_var)") ]
(* build_http_client threading: multi-thread runtime ->
   block_in_place; current-thread runtime -> spawn a builder
   thread and join (join failure wording below); no runtime ->
   build inline. *)
let blocking_client_threading ~multi_thread ~runtime_present =
  if multi_thread then `Block_in_place
  else if runtime_present then `Spawn_and_join
  else `Inline
let blocking_client_join_error =
  "failed to join OTLP blocking HTTP client builder thread"
(* configure_http_exporter: managed policy binds the exporter to
   the current account (revoked binding errors); async client is
   installed when helper/auth/account-binding/Async transport is
   present, else a TLS-only blocking client when tls is set,
   else the SDK default. The outer PolicyExporter guard is
   returned only when there is no account-bound factory (managed
   HTTP enforces policy per request/redirect itself). *)
let configure_http_exporter_decision ~managed ~helper ~auth ~async_transport
    ~tls =
  let account_bound = managed in
  let install =
    if helper || auth || account_bound || async_transport then `Async_client
    else if tls then `Blocking_tls_client
    else `Sdk_default
  in
  (install, not account_bound)
(* build_async_http_client: no request logging; helper+auth is
   an error; helper or auth disables redirects (credential
   headers must not follow collector redirects); route class
   Other; macOS MacosRustls arm builds with macos rustls and
   arms the once-only TLS warning; runtime comes from the
   headers helper when present, else the current handle
   (error if none). *)
let gateway_helper_conflict_error =
  "gateway OAuth cannot be combined with an OTLP headers helper"
let async_client_redirects_disabled ~helper ~auth = helper || auth
(* resolve_otlp_timeout: signal var, then OTEL_EXPORTER_OTLP_
   TIMEOUT, then SDK default (10s). Values parse as i64
   milliseconds; unparseable or negative values are ignored
   (fall through), zero is a real zero timeout. *)
let otlp_timeout_default_ms = 10_000
let otlp_timeout_env = "OTEL_EXPORTER_OTLP_TIMEOUT"
let otlp_logs_timeout_env = "OTEL_EXPORTER_OTLP_LOGS_TIMEOUT"
let otlp_traces_timeout_env = "OTEL_EXPORTER_OTLP_TRACES_TIMEOUT"
let otlp_metrics_timeout_env = "OTEL_EXPORTER_OTLP_METRICS_TIMEOUT"
let parse_timeout_env value =
  match int_of_string_opt (trim value) with
  | Some n when n >= 0 -> Some n
  | _ -> None
let resolve_otlp_timeout_ms ~signal ~generic =
  match Option.bind signal parse_timeout_env with
  | Some n -> n
  | None -> (
      match Option.bind generic parse_timeout_env with
      | Some n -> n
      | None -> otlp_timeout_default_ms)

(* ================================================================== *)
(* 6. Network policy exporter + gateway auth (network_policy.rs)       *)
(* ================================================================== *)
(* PolicyExporter: with an unsupported-SDK policy, export first
   acquires a permit and runs under it; denial maps to
   OTelSdkError::InternalFailure(denied.to_string()). Without a
   policy the export runs directly. shutdown/force_flush/
   set_resource/temporality delegate unwrapped. *)
let policy_export_decision ~has_unsupported_policy =
  if has_unsupported_policy then `Acquire_permit_then_export else `Export_direct
(* GatewayAuth::send checks, in order, before any credential
   lookup: delivery must be Header (else error A); request URI
   must equal the bound endpoint exactly; the delivery header,
   Authorization and Host must all be absent (else error B).
   Then all SDK headers are stripped except Content-Type and
   Content-Encoding, the token is fetched (error C), inserted,
   and sent; on 401 exactly one refresh of the rejected token
   (error D) and one retry. Redirects are disabled upstream. *)
let gateway_errors =
  [ "OTLP gateway export requires OAuth header delivery";
    "unexpected gateway OTLP destination or credentials";
    "no usable gateway OAuth login for OTLP";
    "gateway OAuth refresh failed for OTLP" ]
let gateway_kept_headers = [ "content-type"; "content-encoding" ]
let gateway_send_admission ~delivery_is_header ~uri_matches ~has_delivery_header
    ~has_authorization ~has_host =
  if not delivery_is_header then Error (List.nth gateway_errors 0)
  else if (not uri_matches) || has_delivery_header || has_authorization || has_host
  then Error (List.nth gateway_errors 1)
  else Ok ()
let gateway_retry_on_status = function 401 -> `Refresh_once_and_retry | _ -> `Return
(* RuntimeHttpClient::send_bytes: work spawns onto the bound
   runtime in a JoinSet (dropping the export future aborts the
   request); helper headers extend (replace case-insensitively)
   from static headers each export; error_for_status applies,
   then any non-success status (redirect) errors with
   "unexpected OTLP redirect"; a vanished task errors with
   "telemetry request task disappeared". The macOS Statsig TLS
   warning fires at most once, only for TlsError failures. *)
let runtime_http_errors =
  [ "unexpected OTLP redirect"; "telemetry request task disappeared" ]
let statsig_tls_warning_event = "codex.statsig.tls_error"
let statsig_tls_warning_message = "TLS failure exporting Statsig metrics on macOS"
let statsig_tls_warning_fires ~armed ~is_tls_error ~warn_enabled =
  armed && is_tls_error && warn_enabled

(* ================================================================== *)
(* 7. W3C trace context (otel/src/trace_context.rs)                   *)
(* ================================================================== *)
let traceparent_env_var = "TRACEPARENT"
let tracestate_env_var = "TRACESTATE"
(* verified_callback_parent wire check before SDK parsing (the
   SDK zero-pads short IDs): fields widths 2/32/16/2, lowercase
   hex only; version "00" forbids extra fields. The callback
   trace_id must equal the captured trace_id; the resulting
   context keeps captured flags/tracestate, takes only the
   callback span_id, and is marked remote. *)
let traceparent_field_widths = [ 2; 32; 16; 2 ]
let traceparent_wire_valid s =
  let fields = String.split_on_char '-' s in
  let rec check widths fields =
    match (widths, fields) with
    | [], rest -> not (starts_with s "00-" && rest <> [])
    | w :: ws, f :: fs ->
        String.length f = w
        && String.for_all is_lower_hex f
        && check ws fs
    | _ -> false
  in
  check traceparent_field_widths fields
let callback_parent_admission ~wire ~captured_trace_id ~callback_trace_id =
  traceparent_wire_valid wire && captured_trace_id = callback_trace_id
(* SpanLink::capture requires valid IDs; add_to links without
   changing the parent. current_span_trace_id is lowercase hex
   or None when invalid. *)
let span_link_capture ~is_valid = is_valid
(* inject_span_w3c_trace_headers replaces existing traceparent/
   tracestate; a missing component removes the header; invalid
   header values are skipped silently; returns false only when
   there is no valid span context at all. *)
let inject_header_action = function
  | Some _ -> `Insert_replace
  | None -> `Remove
(* context_from_trace_headers: traceparent is required,
   tracestate optional; extraction starts from an empty context
   so invalid headers never fall back to an active span. *)
let context_from_headers_admission ~has_traceparent ~extracted_valid =
  has_traceparent && extracted_valid
(* Env context loads once (OnceLock): valid -> debug
   "TRACEPARENT detected; continuing trace from parent context";
   set-but-invalid -> warn "TRACEPARENT is set but invalid;
   ignoring trace context" and None forever. *)
let traceparent_env_messages =
  [ "TRACEPARENT detected; continuing trace from parent context";
    "TRACEPARENT is set but invalid; ignoring trace context" ]
(* Configured tracestate: member fields encode as
   "key:value;key:value" in BTreeMap (sorted) order. Field keys:
   non-empty printable ASCII except ':' ';' ',' '='. Field
   values: tracestate value bytes (space..~ except ',' '=')
   and additionally no ';'. The joined value must be header-safe:
   empty, or all value bytes and not ending in space. Errors:
   "invalid configured tracestate field key {member}.{field}",
   "invalid configured tracestate value for {member}.{field}",
   "invalid configured tracestate value for {member}", and SDK
   list validation wrapped as "invalid configured tracestate:
   {err}" (InvalidInput). *)
let tracestate_field_key_valid k =
  k <> ""
  && String.for_all
       (fun c -> c >= '!' && c <= '~' && c <> ':' && c <> ';' && c <> ',' && c <> '=')
       k
let tracestate_value_byte c = c >= ' ' && c <= '~' && c <> ',' && c <> '='
let tracestate_field_value_valid v =
  String.for_all (fun c -> tracestate_value_byte c && c <> ';') v
let tracestate_member_value_header_safe v =
  v = ""
  || (String.for_all tracestate_value_byte v && v.[String.length v - 1] <> ' ')
let encode_tracestate_member_fields fields =
  String.concat ";" (List.map (fun (k, v) -> k ^ ":" ^ v) fields)
let validate_tracestate_member ~member_key ~fields =
  match
    List.find_opt (fun (k, _) -> not (tracestate_field_key_valid k)) fields
  with
  | Some (k, _) ->
      Error ("invalid configured tracestate field key " ^ member_key ^ "." ^ k)
  | None -> (
      match
        List.find_opt (fun (_, v) -> not (tracestate_field_value_valid v)) fields
      with
      | Some (k, _) ->
          Error
            ("invalid configured tracestate value for " ^ member_key ^ "." ^ k)
      | None ->
          let value = encode_tracestate_member_fields fields in
          if tracestate_member_value_header_safe value then Ok value
          else
            Error ("invalid configured tracestate value for " ^ member_key))
(* merge_tracestate_member_fields: existing fields keep order;
   a configured field replaces the first existing occurrence in
   place (later duplicates of that key drop); fields without
   ':' pass through untouched; unseen configured fields append
   in sorted order. *)
let merge_tracestate_member_fields ~existing ~configured =
  let seen = ref [] in
  let kept =
    match existing with
    | None -> []
    | Some s ->
        List.filter_map
          (fun field ->
            if field = "" then None
            else
              match String.index_opt field ':' with
              | Some i ->
                  let key = String.sub field 0 i in
                  (match List.assoc_opt key configured with
                   | Some value ->
                       if List.mem key !seen then None
                       else (
                         seen := key :: !seen;
                         Some (key ^ ":" ^ value))
                   | None ->
                       seen := key :: !seen;
                       Some field)
              | None -> Some field)
          (String.split_on_char ';' s)
  in
  let appended =
    List.filter_map
      (fun (k, v) -> if List.mem k !seen then None else Some (k ^ ":" ^ v))
      configured
  in
  String.concat ";" (kept @ appended)
(* merge_tracestate_entries: invalid incoming tracestate warns
   and is dropped; configured members insert in reverse sorted
   order (TraceState::insert fronts each member, so final order
   is sorted); an insert error warns and stops merging further
   members; empty result is None. *)
let tracestate_merge_warnings =
  [ "ignoring invalid tracestate while propagating trace context: {err}";
    "ignoring configured tracestate while propagating trace context: {err}" ]

(* ================================================================== *)
(* 8. Session telemetry + auth storage (events/session_telemetry.rs,  *)
(*    events/shared.rs, auth_storage.rs)                              *)
(* ================================================================== *)
(* shared.rs macros: log_only events target OTEL_LOG_ONLY_TARGET,
   trace_safe events target OTEL_TRACE_SAFE_TARGET; tool_namespace
   splits the tool name at its namespace separator. *)
let session_telemetry_targets = [ otel_log_only_target; otel_trace_safe_target ]
let sse_unknown_kind = "unknown"
let websocket_unknown_kind = "unknown"
let responses_websocket_timing_kind = "responsesapi.websocket_timing"
let responses_timing_fields =
  [ "timing_metrics"; "responses_duration_excl_engine_and_client_tool_time_ms";
    "engine_service_total_ms"; "engine_iapi_ttft_total_ms";
    "engine_service_ttft_total_ms"; "engine_iapi_tbt_across_engine_calls_ms";
    "engine_service_tbt_across_engine_calls_ms" ]
(* bounded_product_sku: absent/empty is None; a known SKU
   passes verbatim; anything else bounds to "other" (never an
   unbounded tag value, and never dropped). *)
let known_product_skus = [ "codex" ]
let bounded_product_sku = function
  | None | Some "" -> None
  | Some sku ->
      Some
        (match List.find_opt (fun known -> known = sku) known_product_skus with
         | Some known -> known
         | None -> "other")

(* events/shared.rs tool_namespace: a present non-empty
   namespace wins, otherwise the default function namespace. *)
let tool_namespace = function
  | Some namespace when namespace <> "" -> namespace
  | _ -> "functions"

(* record_turn_cost micro-USD parse: split_once('.'), dollars
   parse::<u64> (leading '+' accepted, no sign/space/grouping),
   fractional must be all ASCII digits, first six digits scale
   to micro, a seventh digit >= '5' rounds up, checked u64
   arithmetic, result must fit i64. *)
let turn_cost_microusd estimated_usd =
  let dollars_text, fractional =
    match String.index_opt estimated_usd '.' with
    | Some i ->
        ( String.sub estimated_usd 0 i,
          String.sub estimated_usd (i + 1)
            (String.length estimated_usd - i - 1) )
    | None -> (estimated_usd, "")
  in
  let parse_u64 text =
    let text =
      if String.length text > 0 && text.[0] = '+' then
        String.sub text 1 (String.length text - 1)
      else text
    in
    if text = "" then None
    else
      let rec go i acc =
        if i = String.length text then Some acc
        else
          let c = text.[i] in
          if c < '0' || c > '9' then None
          else
            let digit = Int64.of_int (Char.code c - Char.code '0') in
            (* checked mul/add on the u64 bit pattern *)
            if
              Int64.unsigned_compare acc
                (Int64.unsigned_div (-1L) 10L)
              > 0
              || (Int64.unsigned_compare acc
                    (Int64.unsigned_div (-1L) 10L)
                  = 0
                  && Int64.unsigned_compare digit
                       (Int64.unsigned_rem (-1L) 10L)
                     > 0)
            then None
            else go (i + 1) (Int64.add (Int64.mul acc 10L) digit)
      in
      go 0 0L
  in
  match parse_u64 dollars_text with
  | None -> None
  | Some dollars ->
      let frac_len = String.length fractional in
      let rec all_digits i =
        i = frac_len
        || (fractional.[i] >= '0' && fractional.[i] <= '9'
            && all_digits (i + 1))
      in
      if not (all_digits 0) then None
      else
        let take = min 6 frac_len in
        let rec fold i acc =
          if i = take then acc
          else
            fold (i + 1)
              (Int64.add (Int64.mul acc 10L)
                 (Int64.of_int (Char.code fractional.[i] - Char.code '0')))
        in
        let scale =
          let rec pow n = if n = 0 then 1L else Int64.mul 10L (pow (n - 1)) in
          pow (6 - take)
        in
        let fractional_microusd = Int64.mul (fold 0 0L) scale in
        let round_up =
          if frac_len > 6 && fractional.[6] >= '5' then 1L else 0L
        in
        (* checked: dollars * 1_000_000 + fractional + round_up,
           then i64::try_from (so <= i64::MAX). *)
        if
          Int64.unsigned_compare dollars
            (Int64.unsigned_div Int64.max_int 1_000_000L)
          > 0
        then None
        else
          let total =
            Int64.add
              (Int64.add (Int64.mul dollars 1_000_000L) fractional_microusd)
              round_up
          in
          if total < 0L then None else Some total

(* f64_ms_value / duration_from_ms_value: any JSON number,
   finite and non-negative, clamped to u64::MAX as f64;
   duration rounds half away from zero to whole ms. *)
let f64_ms_value = function
  | Some (Codex_json.Num text) -> (
      match float_of_string_opt text with
      | Some ms when ms = ms && ms <> infinity && ms >= 0.0 ->
          Some (min ms 18446744073709551616.0)
      | _ -> None)
  | _ -> None

let duration_ms_from_value value =
  Option.map
    (fun ms -> floor (ms +. 0.5))
    (f64_ms_value value)

(* record_api_request success: a 2xx status and no error;
   record_websocket_connect success: no error and a 2xx or
   absent status. *)
let api_request_success status error_present =
  (match status with Some code -> 200 <= code && code <= 299 | None -> false)
  && not error_present

let websocket_connect_success status error_present =
  (not error_present)
  &&
  match status with
  | Some code -> 200 <= code && code <= 299
  | None -> true

(* responses_type / responses_item_type otel.name spellings. *)
let responses_item_type = function
  | "AdditionalTools" -> "additional_tools"
  | "AgentMessage" -> "agent_message"
  | "Reasoning" -> "reasoning"
  | "LocalShellCall" -> "local_shell_call"
  | "FunctionCall" -> "function_call"
  | "ToolSearchCall" -> "tool_search_call"
  | "FunctionCallOutput" -> "function_call_output"
  | "ToolSearchOutput" -> "tool_search_output"
  | "CustomToolCall" -> "custom_tool_call"
  | "CustomToolCallOutput" -> "custom_tool_call_output"
  | "WebSearchCall" -> "web_search_call"
  | "ImageGenerationCall" -> "image_generation_call"
  | "Compaction" -> "compaction"
  | "ConfigurationUpdate" -> "configuration_update"
  | "CompactionTrigger" -> "compaction_trigger"
  | "ContextCompaction" -> "context_compaction"
  | _ -> "other"

let responses_type event item_kind role =
  match event with
  | "Created" -> "created"
  | "OutputItemDone" | "OutputItemAdded" -> (
      match item_kind with
      | Some "Message" -> "message_from_" ^ Option.value role ~default:""
      | Some kind -> responses_item_type kind
      | None -> "other")
  | "Completed" -> "completed"
  | "OutputTextDelta" -> "text_delta"
  | "ToolCallInputDelta" -> "tool_input_delta"
  | "ReasoningSummaryDelta" -> "reasoning_summary_delta"
  | "ReasoningSummaryDone" -> "reasoning_summary_done"
  | "ReasoningContentDelta" -> "reasoning_content_delta"
  | "ReasoningSummaryPartAdded" -> "reasoning_summary_part_added"
  | "ServerModel" -> "server_model"
  | "ModelVerifications" -> "model_verifications"
  | "TurnModerationMetadata" -> "turn_moderation_metadata"
  | "GuardianAssessment" -> "guardian_assessment"
  | "SafetyBuffering" -> "safety_buffering"
  | "ServerReasoningIncluded" -> "server_reasoning_included"
  | "RateLimits" -> "rate_limits"
  | "ModelsEtag" -> "models_etag"
  | "ModelEtag" -> "model_etag"
  | other -> other
let session_telemetry_surface =
  [ "counter"; "histogram"; "histogram_with_boundaries"; "record_duration";
    "record_world_state_wait"; "record_multi_agent_spawn_phase";
    "record_multi_agent_spawn_failure"; "record_startup_phase";
    "record_turn_ttft"; "record_turn_cost";
    "record_plugin_install_elicitation_sent";
    "record_plugin_install_suggestion"; "start_timer"; "shutdown_metrics";
    "snapshot_metrics"; "reset_runtime_metrics"; "runtime_metrics_summary";
    "record_responses"; "conversation_starts"; "record_api_request";
    "record_websocket_connect"; "record_websocket_request";
    "record_auth_recovery"; "record_websocket_receive_failure";
    "record_websocket_text_event"; "log_sse_event"; "sse_event_failed";
    "see_event_completed_failed"; "sse_event_completed"; "user_prompt";
    "tool_decision"; "sandbox_outcome"; "tool_result_with_tags" ]
(* Auth storage observation: bounded classifications only, never
   credentials or paths. Tag order is fixed; fallback_reason is
   secure_error / secure_entry_missing only for Auto mode +
   Policy phase + File actual store + Error/NotFound secure
   outcome, else "none" (and only non-"none" warns
   "credential storage file fallback completed"). *)
let auth_storage_tag_order =
  [ "credential_kind"; "store_mode"; "selected_store"; "actual_store";
    "operation"; "secure_outcome"; "outcome"; "fallback_reason";
    "secure_error"; "storage_phase"; "originator" ]
let auth_storage_fallback_reason ~mode ~phase ~actual_store ~secure_outcome =
  match (mode, phase, actual_store, secure_outcome) with
  | "auto", "policy", "file", "error" -> "secure_error"
  | "auto", "policy", "file", "not_found" -> "secure_entry_missing"
  | _ -> "none"
let auth_storage_metric_names = function
  | "refresh_persist" ->
      ("codex.auth_storage.refresh_persist",
       "codex.auth_storage.refresh_persist.duration")
  | _ -> ("codex.auth_storage.operation", "codex.auth_storage.duration")
let secure_error_kind = function
  | "PermissionDenied" -> Some "access_denied"
  | "NotConnected" -> Some "unavailable"
  | "WouldBlock" -> Some "locked"
  | "Unsupported" -> Some "unsupported"
  | "TimedOut" -> Some "timeout"
  | _ -> None
(* Detailed save tags append failure_stage/failure_reason only
   for Codex credential + Save + secure Error + recorded
   failure; reason defaults to the secure_error category, with
   "other" mapped to "unknown". The observation is kept even
   when a later file fallback succeeds. *)
let auth_storage_detailed_reason ~recorded ~secure_error =
  match recorded with
  | Some r -> r
  | None -> if secure_error = "other" then "unknown" else secure_error
let auth_storage_enum_wire =
  [ ("CredentialKind", [ "codex"; "mcp" ]);
    ("StoreMode", [ "file"; "auto"; "keyring"; "ephemeral" ]);
    ("Store", [ "file"; "direct_keyring"; "secrets"; "ephemeral"; "multiple" ]);
    ( "Operation",
      [ "load"; "save"; "delete"; "cleanup"; "refresh_persist" ] );
    ("Outcome", [ "not_attempted"; "success"; "not_found"; "error" ]) ]

(* ================================================================== *)
(* 9. OTLP protobuf encoding (opentelemetry-otlp http-proto/tonic)    *)
(* ================================================================== *)
(* Proto3 wire: tag = (field << 3) | wire_type; varint is
   little-endian base-128; signed int32/int64 negatives encode
   as 10-byte two's-complement varints; default scalars (0,
   false, empty string/bytes, empty repeated) are omitted;
   message fields are length-delimited and present even when
   empty if explicitly set. Wire types: 0 varint, 1 fixed64,
   2 length-delimited, 5 fixed32. *)
let pb_varint n =
  let rec go acc n =
    let byte = Int64.logand n 0x7fL in
    let rest = Int64.shift_right_logical n 7 in
    if rest = 0L then acc @ [ Int64.to_int byte ]
    else go (acc @ [ Int64.to_int byte lor 0x80 ]) rest
  in
  go [] n
let pb_tag field wire_type = pb_varint (Int64.of_int ((field lsl 3) lor wire_type))
let pb_bytes_of_ints ints = String.of_seq (List.to_seq (List.map Char.chr ints))
let pb_field_varint field n =
  if n = 0L then "" else pb_bytes_of_ints (pb_tag field 0 @ pb_varint n)
let pb_field_bool field b = if b then pb_field_varint field 1L else ""
let pb_field_len field payload =
  if payload = "" then ""
  else
    pb_bytes_of_ints (pb_tag field 2 @ pb_varint (Int64.of_int (String.length payload)))
    ^ payload
(* Message-typed field: present even when the submessage is empty. *)
let pb_field_msg field payload =
  pb_bytes_of_ints (pb_tag field 2 @ pb_varint (Int64.of_int (String.length payload)))
  ^ payload
let pb_field_fixed64 field bits =
  let bytes =
    List.init 8 (fun i ->
        Int64.to_int
          (Int64.logand (Int64.shift_right_logical bits (8 * i)) 0xffL))
  in
  pb_bytes_of_ints (pb_tag field 1 @ bytes)
let pb_field_double field f =
  if f = 0.0 then "" else pb_field_fixed64 field (Int64.bits_of_float f)
let pb_packed_varints field values =
  match values with
  | [] -> ""
  | _ ->
      pb_field_len field
        (pb_bytes_of_ints (List.concat_map pb_varint values))
let pb_packed_doubles field values =
  match values with
  | [] -> ""
  | _ ->
      let payload =
        String.concat ""
          (List.map
             (fun f ->
               let bits = Int64.bits_of_float f in
               pb_bytes_of_ints
                 (List.init 8 (fun i ->
                      Int64.to_int
                        (Int64.logand
                           (Int64.shift_right_logical bits (8 * i))
                           0xffL))))
             values)
      in
      pb_field_len field payload
(* common.proto: AnyValue oneof string=1 bool=2 int=3 double=4
   array=5 kvlist=6 bytes=7; KeyValue key=1 value=2;
   ArrayValue values=1; KeyValueList values=1;
   InstrumentationScope name=1 version=2 attributes=3
   dropped_attributes_count=4. resource.proto: Resource
   attributes=1 dropped_attributes_count=2. *)
type any_value =
  | Av_string of string
  | Av_bool of bool
  | Av_int of int64
  | Av_double of float
  | Av_array of any_value list
  | Av_kvlist of (string * any_value) list
  | Av_bytes of string
let rec pb_any_value = function
  | Av_string s -> pb_field_len 1 s
  | Av_bool b -> pb_field_bool 2 b
  | Av_int n -> pb_field_varint 3 n
  | Av_double f -> pb_field_double 4 f
  | Av_array values ->
      pb_field_msg 5
        (String.concat "" (List.map (fun v -> pb_field_msg 1 (pb_any_value v)) values))
  | Av_kvlist pairs ->
      pb_field_msg 6
        (String.concat "" (List.map (fun p -> pb_field_msg 1 (pb_key_value p)) pairs))
  | Av_bytes b -> pb_field_len 7 b
and pb_key_value (key, value) =
  pb_field_len 1 key ^ pb_field_msg 2 (pb_any_value value)
let pb_attributes attrs =
  String.concat "" (List.map (fun p -> pb_field_msg 6 (pb_key_value p)) attrs)
let pb_resource attrs dropped =
  String.concat "" (List.map (fun p -> pb_field_msg 1 (pb_key_value p)) attrs)
  ^ pb_field_varint 2 (Int64.of_int dropped)
let pb_scope ~name ~version ~attrs ~dropped =
  pb_field_len 1 name ^ pb_field_len 2 version
  ^ String.concat "" (List.map (fun p -> pb_field_msg 3 (pb_key_value p)) attrs)
  ^ pb_field_varint 4 (Int64.of_int dropped)
(* logs.proto: ExportLogsServiceRequest resource_logs=1;
   ResourceLogs resource=1 scope_logs=2 schema_url=3;
   ScopeLogs scope=1 log_records=2 schema_url=3;
   LogRecord time_unix_nano=1 severity_number=2 severity_text=3
   body=5 attributes=6 dropped_attributes_count=7 flags=8
   trace_id=9 span_id=10 observed_time_unix_nano=11.
   SeverityNumber: TRACE 1-4, DEBUG 5-8, INFO 9-12, WARN 13-16,
   ERROR 17-20, FATAL 21-24 (base = first of each band). *)
let severity_number_base = function
  | "TRACE" -> Some 1
  | "DEBUG" -> Some 5
  | "INFO" -> Some 9
  | "WARN" -> Some 13
  | "ERROR" -> Some 17
  | "FATAL" -> Some 21
  | _ -> None
type log_record = {
  time_unix_nano : int64;
  severity_number : int;
  severity_text : string;
  body : any_value option;
  attributes : (string * any_value) list;
  dropped_attributes_count : int;
  flags : int;
  trace_id : string;
  span_id : string;
  observed_time_unix_nano : int64;
}
let pb_log_record r =
  pb_field_varint 1 r.time_unix_nano
  ^ pb_field_varint 2 (Int64.of_int r.severity_number)
  ^ pb_field_len 3 r.severity_text
  ^ (match r.body with
     | Some b -> pb_field_msg 5 (pb_any_value b)
     | None -> "")
  ^ pb_attributes r.attributes
  ^ pb_field_varint 7 (Int64.of_int r.dropped_attributes_count)
  ^ pb_field_varint 8 (Int64.of_int r.flags)
  ^ pb_field_len 9 r.trace_id ^ pb_field_len 10 r.span_id
  ^ pb_field_varint 11 r.observed_time_unix_nano
let pb_export_logs_request ~resource ~scope ~records =
  let scope_logs =
    pb_field_msg 1 scope
    ^ String.concat "" (List.map (fun r -> pb_field_msg 2 (pb_log_record r)) records)
  in
  pb_field_msg 1 (pb_field_msg 1 resource ^ pb_field_msg 2 scope_logs)
(* trace.proto: ExportTraceServiceRequest resource_spans=1;
   ResourceSpans resource=1 scope_spans=2 schema_url=3;
   ScopeSpans scope=1 spans=2 schema_url=3;
   Span trace_id=1 span_id=2 trace_state=3 parent_span_id=4
   name=5 kind=6 start_time_unix_nano=7 end_time_unix_nano=8
   attributes=9 dropped_attributes_count=10 events=11
   dropped_events_count=12 links=13 dropped_links_count=14
   status=15 flags=16;
   Span.Event time_unix_nano=1 name=2 attributes=3
   dropped_attributes_count=4;
   Span.Link trace_id=1 span_id=2 trace_state=3 attributes=4
   dropped_attributes_count=5 flags=6;
   Status message=2 code=3.
   SpanKind unspecified=0 internal=1 server=2 client=3
   producer=4 consumer=5; StatusCode unset=0 ok=1 error=2. *)
let span_kind_number = function
  | "unspecified" -> Some 0
  | "internal" -> Some 1
  | "server" -> Some 2
  | "client" -> Some 3
  | "producer" -> Some 4
  | "consumer" -> Some 5
  | _ -> None
let status_code_number = function
  | "unset" -> Some 0
  | "ok" -> Some 1
  | "error" -> Some 2
  | _ -> None
type span = {
  trace_id : string;
  span_id : string;
  trace_state : string;
  parent_span_id : string;
  name : string;
  kind : int;
  start_time_unix_nano : int64;
  end_time_unix_nano : int64;
  attributes : (string * any_value) list;
  dropped_attributes_count : int;
  events : (int64 * string * (string * any_value) list * int) list;
  dropped_events_count : int;
  links : (string * string * string * (string * any_value) list * int * int) list;
  dropped_links_count : int;
  status : (string * int) option;
  flags : int;
}
let pb_span s =
  let attrs field pairs =
    String.concat "" (List.map (fun p -> pb_field_msg field (pb_key_value p)) pairs)
  in
  pb_field_len 1 s.trace_id ^ pb_field_len 2 s.span_id
  ^ pb_field_len 3 s.trace_state ^ pb_field_len 4 s.parent_span_id
  ^ pb_field_len 5 s.name ^ pb_field_varint 6 (Int64.of_int s.kind)
  ^ pb_field_varint 7 s.start_time_unix_nano
  ^ pb_field_varint 8 s.end_time_unix_nano
  ^ attrs 9 s.attributes
  ^ pb_field_varint 10 (Int64.of_int s.dropped_attributes_count)
  ^ String.concat ""
      (List.map
         (fun (time, name, ev_attrs, dropped) ->
           pb_field_msg 11
             (pb_field_varint 1 time ^ pb_field_len 2 name ^ attrs 3 ev_attrs
              ^ pb_field_varint 4 (Int64.of_int dropped)))
         s.events)
  ^ pb_field_varint 12 (Int64.of_int s.dropped_events_count)
  ^ String.concat ""
      (List.map
         (fun (tid, sid, state, link_attrs, dropped, link_flags) ->
           pb_field_msg 13
             (pb_field_len 1 tid ^ pb_field_len 2 sid ^ pb_field_len 3 state
              ^ attrs 4 link_attrs
              ^ pb_field_varint 5 (Int64.of_int dropped)
              ^ pb_field_varint 6 (Int64.of_int link_flags)))
         s.links)
  ^ pb_field_varint 14 (Int64.of_int s.dropped_links_count)
  ^ (match s.status with
     | Some (message, code) ->
         pb_field_msg 15
           (pb_field_len 2 message ^ pb_field_varint 3 (Int64.of_int code))
     | None -> "")
  ^ pb_field_varint 16 (Int64.of_int s.flags)
let pb_export_traces_request ~resource ~scope ~spans =
  let scope_spans =
    pb_field_msg 1 scope
    ^ String.concat "" (List.map (fun s -> pb_field_msg 2 (pb_span s)) spans)
  in
  pb_field_msg 1 (pb_field_msg 1 resource ^ pb_field_msg 2 scope_spans)
(* metrics.proto: ExportMetricsServiceRequest resource_metrics=1;
   ResourceMetrics resource=1 scope_metrics=2 schema_url=3;
   ScopeMetrics scope=1 metrics=2 schema_url=3;
   Metric name=1 description=2 unit=3 gauge=5 sum=7 histogram=9
   exponential_histogram=10 summary=11 metadata=12;
   Gauge data_points=1; Sum data_points=1
   aggregation_temporality=2 is_monotonic=3;
   Histogram data_points=1 aggregation_temporality=2;
   NumberDataPoint start_time_unix_nano=2 time_unix_nano=3
   as_double=4 exemplars=5 as_int=6 attributes=7 flags=8;
   HistogramDataPoint start=2 time=3 count=4 sum=5
   bucket_counts=6 (packed) explicit_bounds=7 (packed double)
   exemplars=8 attributes=9 flags=10 min=11 max=12;
   AggregationTemporality unspecified=0 delta=1 cumulative=2. *)
let aggregation_temporality_number = function
  | "unspecified" -> Some 0
  | "delta" -> Some 1
  | "cumulative" -> Some 2
  | _ -> None
type number_data_point = {
  start_time_unix_nano : int64;
  time_unix_nano : int64;
  value : [ `Double of float | `Int of int64 ];
  attributes : (string * any_value) list;
  flags : int;
}
let pb_number_data_point p =
  pb_field_varint 2 p.start_time_unix_nano
  ^ pb_field_varint 3 p.time_unix_nano
  ^ (match p.value with
     | `Double f -> pb_field_fixed64 4 (Int64.bits_of_float f)
     | `Int n -> pb_field_varint 6 n)
  ^ String.concat ""
      (List.map (fun kv -> pb_field_msg 7 (pb_key_value kv)) p.attributes)
  ^ pb_field_varint 8 (Int64.of_int p.flags)
let pb_metric ~name ~description ~unit ~data =
  pb_field_len 1 name ^ pb_field_len 2 description ^ pb_field_len 3 unit ^ data
let pb_gauge points =
  pb_field_msg 5
    (String.concat ""
       (List.map (fun p -> pb_field_msg 1 (pb_number_data_point p)) points))
let pb_sum ~temporality ~is_monotonic points =
  pb_field_msg 7
    (String.concat ""
       (List.map (fun p -> pb_field_msg 1 (pb_number_data_point p)) points)
     ^ pb_field_varint 2 (Int64.of_int temporality)
     ^ pb_field_bool 3 is_monotonic)
let pb_histogram_data_point ~start ~time ~count ~sum ~bucket_counts
    ~explicit_bounds ~attributes ~flags ~min ~max =
  pb_field_varint 2 start ^ pb_field_varint 3 time
  ^ pb_field_varint 4 count
  ^ (match sum with Some f -> pb_field_double 5 f | None -> "")
  ^ pb_packed_varints 6 bucket_counts
  ^ pb_packed_doubles 7 explicit_bounds
  ^ String.concat ""
      (List.map (fun kv -> pb_field_msg 9 (pb_key_value kv)) attributes)
  ^ pb_field_varint 10 (Int64.of_int flags)
  ^ (match min with Some f -> pb_field_double 11 f | None -> "")
  ^ (match max with Some f -> pb_field_double 12 f | None -> "")
let pb_histogram ~temporality points =
  pb_field_msg 9
    (String.concat "" (List.map (fun p -> pb_field_msg 1 p) points)
     ^ pb_field_varint 2 (Int64.of_int temporality))
let pb_export_metrics_request ~resource ~scope ~metrics =
  let scope_metrics =
    pb_field_msg 1 scope
    ^ String.concat "" (List.map (fun m -> pb_field_msg 2 m) metrics)
  in
  pb_field_msg 1 (pb_field_msg 1 resource ^ pb_field_msg 2 scope_metrics)
(* Content types the SDK selects: HttpBinary ->
   application/x-protobuf, HttpJson -> application/json;
   gRPC -> application/grpc with the collector service paths. *)
let otlp_content_type = function
  | "HttpBinary" -> Some "application/x-protobuf"
  | "HttpJson" -> Some "application/json"
  | "Grpc" -> Some "application/grpc"
  | _ -> None
let otlp_grpc_service_paths =
  [ ("logs", "/opentelemetry.proto.collector.logs.v1.LogsService/Export");
    ("traces", "/opentelemetry.proto.collector.trace.v1.TraceService/Export");
    ( "metrics",
      "/opentelemetry.proto.collector.metrics.v1.MetricsService/Export" ) ]
