(* AppEvent occurrence semantics surface: third embodied
   chunk of the app-event dispatch census opened in round
   sixty-nine (new caliber, own sequence; not residual of
   the closed inline-test, attribute or key-code
   sequences).  Census definition: every named-variant
   occurrence of AppEvent (regex
   (?<![A-Za-z0-9_])AppEvent::([A-Za-z]+)) in .rs files
   under upstream codex-rs/tui (src + tests) at 52baeae,
   ordered by path components, then line, then column.
   Denominator 3,599 occurrences in 393 files across all
   391 variants of the app_event.rs enum (inventory in
   Codex_app_event.variant_names; every variant occurs at
   least once, no occurrence names a non-variant).  This
   chunk embodies occurrences 1,401..2,100
   (src/app/tests/mcp_login_tests.rs:315
   AppEvent::InsertHistoryCell ..
   src/app/view_routing.rs:297
   AppEvent::StatusLineGitSummaryUpdated; struct-payload
   383, tuple-payload 250, unit/reference 67; most
   frequent InsertHistoryCell 123,
   CodexOp 64,
   SubmitThreadOp 31) across
   55 files, each entry carrying source, line,
   variant, payload-form head character and trimmed
   source line.  Next occurrence:
   src/app/view_routing.rs:300
   AppEvent::StatusLineWorkspaceHeadlineUpdated.
   Embodied 2,100, residual 1,499 of 3,599.  No
   cross-track sums; this ledger counts event-dispatch
   branch occurrences only and says nothing about
   correctness, which the differential re-scan verifies.
   ococ overlap: lib/bus.ml event semantics registered
   only, no replacement. *)

type payload_form =
  | Struct_payload
  | Tuple_payload
  | Unit_or_reference

let form_of_head = function
  | "{" -> Struct_payload
  | "(" -> Tuple_payload
  | _ -> Unit_or_reference

type entry = string * int * string * string * string

let embodied_entries : entry list =
  [
  ("src/app/tests/mcp_login_tests.rs", 315, "InsertHistoryCell", "(", "if let AppEvent::InsertHistoryCell(cell) = event {");
  ("src/app/tests/mcp_startup.rs", 113, "Exit", "(", ".any(|event| matches!(event, AppEvent::Exit(ExitMode::ShutdownFirst)))");
  ("src/app/tests/mcp_startup.rs", 179, "InsertHistoryCell", "(", "if let AppEvent::InsertHistoryCell(cell) = event {");
  ("src/app/tests/misalignment_policy_tests.rs", 102, "FetchModels", "{", "AppEvent::FetchModels { request_id } => Some(request_id),");
  ("src/app/tests/misalignment_policy_tests.rs", 136, "ReviewMisalignment", "(", "AppEvent::ReviewMisalignment(review) => Some(review),");
  ("src/app/tests/misalignment_policy_tests.rs", 144, "ReviewMisalignment", "(", "AppEvent::ReviewMisalignment(Arc::clone(&review)),");
  ("src/app/tests/misalignment_policy_tests.rs", 204, "InsertHistoryCell", "(", "AppEvent::InsertHistoryCell(cell) => {");
  ("src/app/tests/model_catalog.rs", 49, "ScopedModelPicker", "{", "let queued = AppEvent::ScopedModelPicker {");
  ("src/app/tests/model_catalog.rs", 53, "SelectSessionModel", "{", "event: Box::new(AppEvent::SelectSessionModel {");
  ("src/app/tests/model_catalog.rs", 63, "InsertHistoryCell", "(", ".any(|event| matches!(event, AppEvent::InsertHistoryCell(_)))");
  ("src/app/tests/model_catalog.rs", 96, "FetchModels", "{", "AppEvent::FetchModels { request_id } => Some(request_id),");
  ("src/app/tests/model_catalog.rs", 107, "ModelsLoaded", "{", "AppEvent::ModelsLoaded {");
  ("src/app/tests/model_catalog.rs", 116, "FetchModels", "{", ".find(|event| matches!(event, AppEvent::FetchModels { .. }))");
  ("src/app/tests/model_catalog.rs", 122, "ModelsLoaded", "{", "if let Some(event @ AppEvent::ModelsLoaded { .. }) = rx.recv().await {");
  ("src/app/tests/model_catalog.rs", 128, "ModelsLoaded", "{", "let AppEvent::ModelsLoaded {");
  ("src/app/tests/model_catalog.rs", 163, "ModelsLoaded", "{", "let stale = AppEvent::ModelsLoaded {");
  ("src/app/tests/model_catalog.rs", 183, "FetchModels", "{", "AppEvent::FetchModels { request_id } => Some(request_id),");
  ("src/app/tests/model_catalog.rs", 192, "ApiKeyCompatModelsLoaded", "{", "AppEvent::ApiKeyCompatModelsLoaded {");
  ("src/app/tests/model_catalog.rs", 206, "FetchModels", "{", "AppEvent::FetchModels { request_id } => Some(request_id),");
  ("src/app/tests/model_catalog.rs", 223, "ApiKeyCompatModelsLoaded", "{", "AppEvent::ApiKeyCompatModelsLoaded {");
  ("src/app/tests/model_catalog.rs", 620, "PersistModelMigrationPromptAcknowledged", "{", "AppEvent::PersistModelMigrationPromptAcknowledged { from_model, to_model }");
  ("src/app/tests/model_catalog.rs", 627, "UpdateModel", "(", "AppEvent::UpdateModel(updated_model) if updated_model == replacement");
  ("src/app/tests/model_catalog.rs", 633, "UpdateReasoningEffort", "(", "AppEvent::UpdateReasoningEffort(Some(effort)) if effort == target_effort");
  ("src/app/tests/model_catalog.rs", 639, "PersistModelSelection", "{", "AppEvent::PersistModelSelection { model: selected_model, effort }");
  ("src/app/tests/model_catalog.rs", 890, "FetchModels", "{", "AppEvent::FetchModels { request_id } => Some(request_id),");
  ("src/app/tests/model_catalog.rs", 903, "FetchModels", "{", "AppEvent::FetchModels { request_id } => Some(request_id),");
  ("src/app/tests/model_catalog.rs", 916, "UpdateReasoningEffort", "(", ".find(|event| matches!(event, AppEvent::UpdateReasoningEffort(_)))");
  ("src/app/tests/model_catalog.rs", 940, "ModelsLoaded", "{", "AppEvent::ModelsLoaded {");
  ("src/app/tests/model_catalog.rs", 1005, "FetchModels", "{", "AppEvent::FetchModels { request_id } => Some(request_id),");
  ("src/app/tests/model_catalog.rs", 1022, "FetchModels", "{", "AppEvent::FetchModels { request_id }");
  ("src/app/tests/model_catalog.rs", 1036, "ModelsLoaded", "{", "AppEvent::ModelsLoaded {");
  ("src/app/tests/model_catalog.rs", 1048, "ModelsLoaded", "{", "AppEvent::ModelsLoaded {");
  ("src/app/tests/model_defaults_tests.rs", 52, "InsertHistoryCell", "(", "if let AppEvent::InsertHistoryCell(cell) = &event {");
  ("src/app/tests/model_defaults_tests.rs", 83, "SelectSessionModel", "{", "AppEvent::SelectSessionModel { .. }");
  ("src/app/tests/model_defaults_tests.rs", 84, "AstraSelectedFromModelPicker", "{", "| AppEvent::AstraSelectedFromModelPicker { .. }");
  ("src/app/tests/model_defaults_tests.rs", 86, "InsertHistoryCell", "(", "if let AppEvent::InsertHistoryCell(cell) = &event {");
  ("src/app/tests/model_defaults_tests.rs", 192, "FetchModels", "{", "AppEvent::FetchModels { request_id } => Some(request_id),");
  ("src/app/tests/model_defaults_tests.rs", 223, "ToggleCloudServiceTier", "{", ".find(|event| matches!(event, AppEvent::ToggleCloudServiceTier { .. }))");
  ("src/app/tests/model_defaults_tests.rs", 231, "InsertHistoryCell", "(", "AppEvent::InsertHistoryCell(cell) => {");
  ("src/app/tests/model_defaults_tests.rs", 317, "FetchModels", "{", "AppEvent::FetchModels { request_id } => Some(request_id),");
  ("src/app/tests/model_defaults_tests.rs", 340, "ModelsLoaded", "{", "let event = AppEvent::ModelsLoaded {");
  ("src/app/tests/model_defaults_tests.rs", 348, "ApplyModelSelection", "{", "let select_model = || AppEvent::ApplyModelSelection {");
  ("src/app/tests/model_defaults_tests.rs", 362, "ToggleCloudServiceTier", "{", ".find(|event| matches!(event, AppEvent::ToggleCloudServiceTier { .. }))");
  ("src/app/tests/model_defaults_tests.rs", 382, "InsertHistoryCell", "(", "AppEvent::InsertHistoryCell(cell) => {");
  ("src/app/tests/model_defaults_tests.rs", 477, "ApplyModelSelection", "{", "let pick = || AppEvent::ApplyModelSelection {");
  ("src/app/tests/model_defaults_tests.rs", 508, "SelectSessionModel", "{", "AppEvent::SelectSessionModel {");
  ("src/app/tests/model_defaults_tests.rs", 513, "ApplyAdvancedReasoning", "{", "AppEvent::ApplyAdvancedReasoning {");
  ("src/app/tests/model_defaults_tests.rs", 650, "FetchModels", "{", "AppEvent::FetchModels { request_id } => Some(request_id),");
  ("src/app/tests/model_defaults_tests.rs", 673, "ApplyModelSelection", "{", "let event = AppEvent::ApplyModelSelection {");
  ("src/app/tests/model_defaults_tests.rs", 700, "InsertHistoryCell", "(", "AppEvent::InsertHistoryCell(cell) => {");
  ("src/app/tests/model_defaults_tests.rs", 791, "InsertHistoryCell", "(", "if let AppEvent::InsertHistoryCell(cell) = &event {");
  ("src/app/tests/model_defaults_tests.rs", 929, "PersistModelSelection", "{", "AppEvent::PersistModelSelection {");
  ("src/app/tests/model_defaults_tests.rs", 933, "PersistPlanModeReasoningEffort", "(", "AppEvent::PersistPlanModeReasoningEffort(Some(ReasoningEffortConfig::High)),");
  ("src/app/tests/model_defaults_tests.rs", 934, "PersistServiceTierSelection", "{", "AppEvent::PersistServiceTierSelection {");
  ("src/app/tests/model_defaults_tests.rs", 937, "ApplyAdvancedReasoning", "{", "AppEvent::ApplyAdvancedReasoning {");
  ("src/app/tests/model_defaults_tests.rs", 947, "InsertHistoryCell", "(", "AppEvent::InsertHistoryCell(cell) => {");
  ("src/app/tests/model_defaults_tests.rs", 1022, "UpdatePlanModeReasoningEffort", "(", "AppEvent::UpdatePlanModeReasoningEffort(plan.clone()),");
  ("src/app/tests/model_defaults_tests.rs", 1023, "PersistPlanModeReasoningEffort", "(", "AppEvent::PersistPlanModeReasoningEffort(plan.clone()),");
  ("src/app/tests/model_defaults_tests.rs", 1172, "CodexOp", "(", "AppEvent::CodexOp(op @ Op::UserTurn { .. })");
  ("src/app/tests/model_defaults_tests.rs", 1173, "SubmitThreadOp", "{", "| AppEvent::SubmitThreadOp {");
  ("src/app/tests/model_defaults_tests.rs", 1316, "CodexOp", "(", ".filter(|event| matches!(event, AppEvent::CodexOp(Op::UserTurn { .. })))");
  ("src/app/tests/model_defaults_tests.rs", 1350, "NewSession", "{", "AppEvent::NewSession { name: None },");
  ("src/app/tests/model_defaults_tests.rs", 1351, "NewAgentsOverviewSession", "{", "AppEvent::NewAgentsOverviewSession {");
  ("src/app/tests/model_defaults_tests.rs", 1372, "NewAgentsOverviewSession", "{", "AppEvent::NewAgentsOverviewSession {");
  ("src/app/tests/model_defaults_tests.rs", 1412, "NewAgentsOverviewSession", "{", "AppEvent::NewAgentsOverviewSession {");
  ("src/app/tests/model_defaults_tests.rs", 1478, "NewSession", "{", "AppEvent::NewSession { name: None },");
  ("src/app/tests/navigation_reconnect_tests.rs", 392, "InsertHistoryCell", "(", "if let AppEvent::InsertHistoryCell(cell) = &event {");
  ("src/app/tests/navigation_reconnect_tests.rs", 416, "AgentsOverviewThreadsLoaded", "{", "if matches!(event, AppEvent::AgentsOverviewThreadsLoaded { .. }) {");
  ("src/app/tests/navigation_reconnect_tests.rs", 480, "NewAgentsOverviewSession", "{", ".any(|event| matches!(event, AppEvent::NewAgentsOverviewSession { .. }))");
  ("src/app/tests/navigation_reconnect_tests.rs", 551, "CodexOp", "(", ".any(|event| matches!(event, AppEvent::CodexOp(AppCommand::UserTurn { .. })))");
  ("src/app/tests/navigation_reconnect_tests.rs", 562, "OpenAgentsOverview", "", "AppEvent::OpenAgentsOverview");
  ("src/app/tests/navigation_reconnect_tests.rs", 613, "SelectAgentsOverviewThread", "{", "AppEvent::SelectAgentsOverviewThread { thread_id: id },");
  ("src/app/tests/navigation_reconnect_tests.rs", 637, "RunningTaskExit", "{", ".any(|event| matches!(event, AppEvent::RunningTaskExit { action: RunningTaskExitAction::CancelTask, thread_id } if thread_id == id)));");
  ("src/app/tests/navigation_reconnect_tests.rs", 656, "CodexOp", "(", "if matches!(event, AppEvent::CodexOp(AppCommand::UserTurn { .. })) {");
  ("src/app/tests/new_session_tests.rs", 61, "ResumeSessionByIdOrName", "(", "AppEvent::ResumeSessionByIdOrName(id.to_string()),");
  ("src/app/tests/new_session_tests.rs", 102, "ResumeSessionByIdOrName", "(", "let resume = AppEvent::ResumeSessionByIdOrName(id.to_string());");
  ("src/app/tests/new_session_tests.rs", 138, "SubmitThreadOp", "{", "AppEvent::SubmitThreadOp { thread_id, .. } => Some(thread_id),");
  ("src/app/tests/new_session_tests.rs", 149, "ResumeSessionByIdOrName", "(", "AppEvent::ResumeSessionByIdOrName(target) => {");
  ("src/app/tests/new_session_tests.rs", 154, "ResumeQueuedInput", "(", "release @ AppEvent::ResumeQueuedInput(_) => {");
  ("src/app/tests/new_session_tests.rs", 182, "ResumeSessionByIdOrName", "(", "let event = AppEvent::ResumeSessionByIdOrName(ThreadId::new().to_string());");
  ("src/app/tests/new_session_tests.rs", 362, "RateLimitsLoaded", "{", "let late_read = AppEvent::RateLimitsLoaded {");
  ("src/app/tests/new_session_tests.rs", 413, "ResumeSessionByIdOrName", "(", "let resume = AppEvent::ResumeSessionByIdOrName(id.to_string());");
  ("src/app/tests/new_session_tests.rs", 447, "RateLimitsLoaded", "{", "assert_matches!(&read, AppEvent::RateLimitsLoaded { result: Err(_), .. });");
  ("src/app/tests/new_session_tests.rs", 473, "RateLimitsLoaded", "{", "AppEvent::RateLimitsLoaded {");
  ("src/app/tests/new_session_tests.rs", 500, "RateLimitsLoaded", "{", "assert_matches!(&read, AppEvent::RateLimitsLoaded { result: Ok(_), .. });");
  ("src/app/tests/new_session_tests.rs", 618, "InsertHistoryCell", "(", "AppEvent::InsertHistoryCell(cell) => {");
  ("src/app/tests/new_session_tests.rs", 728, "RateLimitsLoaded", "{", "let reply = AppEvent::RateLimitsLoaded {");
  ("src/app/tests/new_session_tests.rs", 737, "CodexOp", "(", "matches!(event, AppEvent::CodexOp(Op::UserTurn { items, .. })");
  ("src/app/tests/new_session_tests.rs", 797, "RateLimitsLoaded", "{", "AppEvent::RateLimitsLoaded {");
  ("src/app/tests/new_session_tests.rs", 1324, "AgentsOverviewThreadsLoaded", "{", "if matches!(event, AppEvent::AgentsOverviewThreadsLoaded { .. }) {");
  ("src/app/tests/new_session_tests.rs", 1393, "ImplementPlanInFreshSession", "{", "AppEvent::ImplementPlanInFreshSession { plan: plan.clone() },");
  ("src/app/tests/new_session_tests.rs", 1433, "InsertHistoryCell", "(", "AppEvent::InsertHistoryCell(cell) if cell.as_any().is::<UserHistoryCell>() => {");
  ("src/app/tests/new_session_tests.rs", 1437, "SubmitThreadOp", "{", "event @ (AppEvent::SubmitThreadOp { .. } | AppEvent::CodexOp(_)) => {");
  ("src/app/tests/new_session_tests.rs", 1437, "CodexOp", "(", "event @ (AppEvent::SubmitThreadOp { .. } | AppEvent::CodexOp(_)) => {");
  ("src/app/tests/new_session_tests.rs", 1592, "ImplementPlanInFreshSession", "{", "AppEvent::ImplementPlanInFreshSession { plan: plan.clone() },");
  ("src/app/tests/new_session_tests.rs", 1613, "SubmitThreadOp", "{", "AppEvent::SubmitThreadOp { .. } | AppEvent::CodexOp(_)");
  ("src/app/tests/new_session_tests.rs", 1613, "CodexOp", "(", "AppEvent::SubmitThreadOp { .. } | AppEvent::CodexOp(_)");
  ("src/app/tests/new_session_tests.rs", 1687, "InsertHistoryCell", "(", "AppEvent::InsertHistoryCell(cell) => {");
  ("src/app/tests/new_session_tests.rs", 1889, "ForkCurrentSession", "{", "let fork = AppEvent::ForkCurrentSession {");
  ("src/app/tests/new_session_tests.rs", 2087, "SelectAgentsOverviewThread", "{", "event @ AppEvent::SelectAgentsOverviewThread { .. } => {");
  ("src/app/tests/new_session_tests.rs", 2090, "ResumeBackendSession", "(", "AppEvent::ResumeBackendSession(target) => break target,");
  ("src/app/tests/new_session_tests.rs", 2656, "InsertHistoryCell", "(", "AppEvent::InsertHistoryCell(cell) =>");
  ("src/app/tests/new_session_tests.rs", 3068, "CreateCustomStatusline", "{", ".find(|event| matches!(event, AppEvent::CreateCustomStatusline { .. }))");
  ("src/app/tests/new_session_tests.rs", 3098, "CodexOp", "(", ".any(|event| matches!(event, AppEvent::CodexOp(Op::UserTurn { .. })))");
  ("src/app/tests/new_session_tests.rs", 3201, "ContinueProviderChat", "{", ".find(|event| matches!(event, AppEvent::ContinueProviderChat { .. }))");
  ("src/app/tests/new_session_tests.rs", 3219, "SubmitThreadOp", "{", "AppEvent::SubmitThreadOp {");
  ("src/app/tests/new_session_tests.rs", 3226, "CodexOp", "(", "AppEvent::CodexOp(Op::UserTurn { items, .. }) => submissions.push(items),");
  ("src/app/tests/new_session_tests.rs", 3248, "ContinueProviderChat", "{", "AppEvent::ContinueProviderChat {");
  ("src/app/tests/new_session_tests.rs", 3262, "SubmitThreadOp", "{", "AppEvent::SubmitThreadOp {");
  ("src/app/tests/new_session_tests.rs", 3269, "CodexOp", "(", "AppEvent::CodexOp(Op::UserTurn { items, .. }) => submissions.push(items),");
  ("src/app/tests/new_session_tests.rs", 3448, "CodexOp", "(", "AppEvent::CodexOp(AppCommand::UserTurn { .. }) | AppEvent::UpdateReasoningEffort(_)");
  ("src/app/tests/new_session_tests.rs", 3448, "UpdateReasoningEffort", "(", "AppEvent::CodexOp(AppCommand::UserTurn { .. }) | AppEvent::UpdateReasoningEffort(_)");
  ("src/app/tests/new_session_tests.rs", 3481, "Exit", "(", "AppEvent::Exit(mode) => Some(mode),");
  ("src/app/tests/new_session_tests.rs", 3516, "AppendMessageHistoryEntry", "{", "AppEvent::AppendMessageHistoryEntry { thread_id, text } => Some((thread_id, text)),");
  ("src/app/tests/new_session_tests.rs", 3517, "Exit", "(", "AppEvent::Exit(_) => panic!(\"the first Ctrl+C should clear the draft\"),");
  ("src/app/tests/new_session_tests.rs", 3527, "Exit", "(", ".any(|event| matches!(event, AppEvent::Exit(ExitMode::ShutdownFirst)))");
  ("src/app/tests/new_session_tests.rs", 3562, "Exit", "(", "AppEvent::Exit(mode) => Some(mode),");
  ("src/app/tests/pagination_completion_tests.rs", 193, "OlderThreadHistoryLoaded", "{", "if first_page && let AppEvent::OlderThreadHistoryLoaded { cursor, .. } = &event {");
  ("src/app/tests/pagination_completion_tests.rs", 212, "OlderThreadHistoryLoaded", "{", "let loaded = matches!(event, AppEvent::OlderThreadHistoryLoaded { .. });");
  ("src/app/tests/pagination_completion_tests.rs", 410, "OlderThreadHistoryLoaded", "{", "AppEvent::OlderThreadHistoryLoaded { result: Ok(page), .. }");
  ("src/app/tests/pagination_completion_tests.rs", 581, "OlderThreadHistoryLoaded", "{", "let failure = AppEvent::OlderThreadHistoryLoaded {");
  ("src/app/tests/pagination_completion_tests.rs", 796, "ThreadReplayFinished", "(", "AppEvent::ThreadReplayFinished(thread_id),");
  ("src/app/tests/pagination_completion_tests.rs", 813, "SidebarFilesLoaded", "{", "assert!(matches!(event, AppEvent::SidebarFilesLoaded { .. }));");
  ("src/app/tests/pagination_completion_tests.rs", 844, "SidebarFilesLoaded", "{", "if matches!(event, AppEvent::SidebarFilesLoaded { .. }) {");
  ("src/app/tests/patch_approval_tests.rs", 98, "FullScreenApprovalRequest", "(", "AppEvent::FullScreenApprovalRequest(ApprovalRequest::ApplyPatch(request)) => {");
  ("src/app/tests/patch_approval_tests.rs", 101, "SubmitThreadOp", "{", "AppEvent::SubmitThreadOp { .. } => panic!(\"opening the pager must not decide approval\"),");
  ("src/app/tests/patch_approval_tests.rs", 126, "SubmitThreadOp", "{", "if let AppEvent::SubmitThreadOp { thread_id, op } = event {");
  ("src/app/tests/patch_approval_tests.rs", 175, "InsertHistoryCell", "(", "if let AppEvent::InsertHistoryCell(cell) = event {");
  ("src/app/tests/patch_approval_tests.rs", 215, "FullScreenApprovalRequest", "(", "AppEvent::FullScreenApprovalRequest(ApprovalRequest::ApplyPatch(request)),");
  ("src/app/tests/permission_selection_tests.rs", 121, "SettingsSelectionClosed", ")", "app.app_event_tx.send(AppEvent::SettingsSelectionClosed);");
  ("src/app/tests/permission_selection_tests.rs", 151, "OpenPermissionsPopup", ")", "if matches!(event, AppEvent::OpenPermissionsPopup) {");
  ("src/app/tests/permission_selection_tests.rs", 259, "SettingsSelectionSettled", ")", "let settled = matches!(event, AppEvent::SettingsSelectionSettled);");
  ("src/app/tests/permission_selection_tests.rs", 507, "ForkCurrentSession", "{", "AppEvent::ForkCurrentSession { name: None },");
  ("src/app/tests/plugin_catalog.rs", 25, "PluginUninstallLoaded", "{", "AppEvent::PluginUninstallLoaded {");
  ("src/app/tests/plugin_catalog.rs", 41, "PluginsLoaded", "{", "Some(AppEvent::PluginsLoaded {");
  ("src/app/tests/projectless_tests.rs", 203, "CodexOp", "(", "AppEvent::CodexOp(op @ AppCommand::UserTurn { .. }) => Some(op),");
  ("src/app/tests/quick_dials_tests.rs", 133, "InsertHistoryCell", "(", "AppEvent::InsertHistoryCell(cell) => {");
  ("src/app/tests/quick_dials_tests.rs", 183, "InsertHistoryCell", "(", "AppEvent::InsertHistoryCell(cell) => {");
  ("src/app/tests/rate_limits.rs", 142, "RateLimitsLoaded", "{", "assert_matches!(&loaded, AppEvent::RateLimitsLoaded { result: Ok(_), .. });");
  ("src/app/tests/rate_limits.rs", 195, "InsertHistoryCell", "(", "matches!(event, AppEvent::InsertHistoryCell(cell)");
  ("src/app/tests/rate_limits.rs", 355, "RateLimitsLoaded", "{", "assert_matches!(&loaded, AppEvent::RateLimitsLoaded { result: Ok(_), .. });");
  ("src/app/tests/rate_limits.rs", 390, "RateLimitsLoaded", "{", "assert_matches!(&late, AppEvent::RateLimitsLoaded { result: Ok(_), .. });");
  ("src/app/tests/rate_limits.rs", 406, "ResumeSessionByIdOrName", "(", "let resume = AppEvent::ResumeSessionByIdOrName(second.to_string());");
  ("src/app/tests/rate_limits.rs", 424, "RateLimitsLoaded", "{", "assert_matches!(&loaded, AppEvent::RateLimitsLoaded { result: Err(_), .. });");
  ("src/app/tests/rate_limits.rs", 450, "RateLimitsLoaded", "{", "assert_matches!(&loaded, AppEvent::RateLimitsLoaded { result: Err(_), .. });");
  ("src/app/tests/rate_limits.rs", 500, "ResumeSessionByIdOrName", "(", "let resume = AppEvent::ResumeSessionByIdOrName(id.to_string());");
  ("src/app/tests/rate_limits.rs", 639, "RateLimitsLoaded", "{", "AppEvent::RateLimitsLoaded {");
  ("src/app/tests/rate_limits.rs", 653, "RefreshThreadUsage", "{", "matches!(event, AppEvent::RefreshThreadUsage { thread_id, .. } if thread_id == thread)));");
  ("src/app/tests/rate_limits.rs", 768, "RefreshRateLimits", "{", "Ok(AppEvent::RefreshRateLimits { origin }) => break origin,");
  ("src/app/tests/rate_limits.rs", 797, "RateLimitsLoaded", "{", "AppEvent::RateLimitsLoaded {");
  ("src/app/tests/rate_limits.rs", 882, "RateLimitsLoaded", "{", "AppEvent::RateLimitsLoaded {");
  ("src/app/tests/rate_limits.rs", 931, "RateLimitsLoaded", "{", "AppEvent::RateLimitsLoaded {");
  ("src/app/tests/rate_limits.rs", 992, "RateLimitsLoaded", "{", "AppEvent::RateLimitsLoaded {");
  ("src/app/tests/rate_limits.rs", 1064, "RateLimitsLoaded", "{", "AppEvent::RateLimitsLoaded {");
  ("src/app/tests/realtime_handoff_e2e.rs", 137, "OpenRealtimeSettings", ",", "AppEvent::OpenRealtimeSettings,");
  ("src/app/tests/realtime_handoff_e2e.rs", 138, "VoiceControl", "{", "AppEvent::VoiceControl {");
  ("src/app/tests/realtime_handoff_e2e.rs", 207, "InsertHistoryCell", "(", "if let AppEvent::InsertHistoryCell(cell) = &event {");
  ("src/app/tests/realtime_handoff_e2e.rs", 217, "CodexOp", "(", "app.handle_event(&mut tui, &mut app_server, AppEvent::CodexOp(op)).await?;");
  ("src/app/tests/realtime_handoff_e2e.rs", 227, "CodexOp", "(", "app.handle_event(&mut tui, &mut app_server, AppEvent::CodexOp(speech))");
  ("src/app/tests/realtime_handoff_e2e.rs", 319, "InsertHistoryCell", "(", "if let AppEvent::InsertHistoryCell(cell) = &event {");
  ("src/app/tests/realtime_handoff_e2e.rs", 327, "CodexOp", "(", "app.handle_event(&mut tui, &mut app_server, AppEvent::CodexOp(op)).await?;");
  ("src/app/tests/realtime_handoff_e2e.rs", 334, "InsertHistoryCell", "(", "if let AppEvent::InsertHistoryCell(cell) = &event {");
  ("src/app/tests/realtime_requests.rs", 134, "RealtimeCallCreated", "{", "AppEvent::RealtimeCallCreated { .. }");
  ("src/app/tests/realtime_requests.rs", 135, "RealtimeVoicesLoaded", "{", "| AppEvent::RealtimeVoicesLoaded { .. }");
  ("src/app/tests/realtime_requests.rs", 136, "PersistRealtimeVoiceSelection", "{", "| AppEvent::PersistRealtimeVoiceSelection { .. }");
  ("src/app/tests/realtime_requests.rs", 137, "RealtimeVoiceSaved", "{", "| AppEvent::RealtimeVoiceSaved { .. }");
  ("src/app/tests/realtime_requests.rs", 213, "OpenRealtimeVoices", ")", "Box::pin(app.handle_event(&mut tui, &mut app_server, AppEvent::OpenRealtimeVoices)).await?;");
  ("src/app/tests/realtime_requests.rs", 244, "CodexOp", "(", "AppEvent::CodexOp(Op::RealtimeConversationStart {");
  ("src/app/tests/realtime_requests.rs", 357, "CodexOp", "(", "let command = AppEvent::CodexOp(Op::RealtimeConversationStart {");
  ("src/app/tests/realtime_requests.rs", 383, "VoiceControl", "{", "AppEvent::VoiceControl {");
  ("src/app/tests/realtime_requests.rs", 464, "CodexOp", "(", "Box::pin(app.handle_event(&mut tui, &mut server, AppEvent::CodexOp(ops.try_recv()?))),");
  ("src/app/tests/realtime_requests.rs", 616, "CodexOp", "(", "Box::pin(app.handle_event(&mut tui, &mut app_server, AppEvent::CodexOp(speech))).await?;");
  ("src/app/tests/realtime_requests.rs", 624, "VoiceControl", "{", "AppEvent::VoiceControl {");
  ("src/app/tests/realtime_requests.rs", 645, "CodexOp", "(", "Box::pin(app.handle_event(&mut tui, &mut app_server, AppEvent::CodexOp(stop))).await?;");
  ("src/app/tests/realtime_requests.rs", 666, "InsertHistoryCell", "(", "matches!(event, AppEvent::InsertHistoryCell(cell) if cell.display_lines(/*width*/ 80)");
  ("src/app/tests/realtime_requests.rs", 699, "InsertHistoryCell", "(", "if let AppEvent::InsertHistoryCell(cell) = event {");
  ("src/app/tests/realtime_requests.rs", 733, "InsertHistoryCell", "(", "AppEvent::InsertHistoryCell(cell) => Some(");
  ("src/app/tests/realtime_requests.rs", 756, "InsertHistoryCell", "(", "if let AppEvent::InsertHistoryCell(cell) = event {");
  ("src/app/tests/realtime_requests.rs", 873, "InsertHistoryCell", "(", "if let AppEvent::InsertHistoryCell(cell) = event {");
  ("src/app/tests/realtime_requests.rs", 892, "InsertHistoryCell", "(", "AppEvent::InsertHistoryCell(cell) => Some(");
  ("src/app/tests/realtime_requests.rs", 971, "InsertHistoryCell", "(", "AppEvent::InsertHistoryCell(cell) => Some(");
  ("src/app/tests/realtime_requests.rs", 1155, "InsertHistoryCell", "(", "AppEvent::InsertHistoryCell(cell) => Some(");
  ("src/app/tests/realtime_requests.rs", 1260, "InsertHistoryCell", "(", "AppEvent::InsertHistoryCell(cell) => Some(");
  ("src/app/tests/realtime_requests.rs", 1331, "InsertHistoryCell", "(", "AppEvent::InsertHistoryCell(cell) => Some(");
  ("src/app/tests/realtime_requests.rs", 1359, "InsertHistoryCell", "(", "if let AppEvent::InsertHistoryCell(cell) = event {");
  ("src/app/tests/realtime_requests.rs", 1390, "InsertHistoryCell", "(", "AppEvent::InsertHistoryCell(cell) => Some(");
  ("src/app/tests/realtime_requests.rs", 1471, "InsertHistoryCell", "(", "AppEvent::InsertHistoryCell(cell) => Some(");
  ("src/app/tests/realtime_requests.rs", 1550, "CodexOp", "(", "Box::pin(app.handle_event(&mut tui, &mut app_server, AppEvent::CodexOp(speech))).await?;");
  ("src/app/tests/realtime_requests.rs", 1559, "InsertHistoryCell", "(", "if let AppEvent::InsertHistoryCell(cell) = event {");
  ("src/app/tests/realtime_requests.rs", 1669, "CodexOp", "(", "Box::pin(app.handle_event(&mut tui, &mut app_server, AppEvent::CodexOp(speech))).await?;");
  ("src/app/tests/realtime_requests.rs", 1672, "InsertHistoryCell", "(", "if let AppEvent::InsertHistoryCell(cell) = event {");
  ("src/app/tests/realtime_requests.rs", 1696, "InsertHistoryCell", "(", "if let AppEvent::InsertHistoryCell(cell) = event");
  ("src/app/tests/realtime_requests.rs", 1738, "InsertHistoryCell", "(", "if let AppEvent::InsertHistoryCell(cell) = event {");
  ("src/app/tests/realtime_requests.rs", 1806, "InsertHistoryCell", "(", "if let AppEvent::InsertHistoryCell(cell) = event");
  ("src/app/tests/realtime_requests.rs", 1841, "InsertHistoryCell", "(", "AppEvent::InsertHistoryCell(cell) => Some(cell.raw_lines()),");
  ("src/app/tests/realtime_requests.rs", 1965, "CodexOp", "(", "Box::pin(app.handle_event(&mut tui, &mut app_server, AppEvent::CodexOp(speech.clone())))");
  ("src/app/tests/realtime_requests.rs", 1981, "CodexOp", "(", "Box::pin(app.handle_event(&mut tui, &mut app_server, AppEvent::CodexOp(speech))).await?;");
  ("src/app/tests/realtime_requests.rs", 2046, "CodexOp", "(", "Box::pin(app.handle_event(&mut tui, &mut app_server, AppEvent::CodexOp(queued))).await?;");
  ("src/app/tests/realtime_requests.rs", 2057, "InsertHistoryCell", "(", "AppEvent::InsertHistoryCell(cell) => Some(");
  ("src/app/tests/realtime_requests.rs", 2101, "OpenRealtimeVoices", ",", "AppEvent::OpenRealtimeVoices,");
  ("src/app/tests/realtime_requests.rs", 2214, "InsertHistoryCell", "(", "AppEvent::InsertHistoryCell(cell) => Some(");
  ("src/app/tests/realtime_requests.rs", 2352, "RealtimeDevicesListed", "{", "AppEvent::RealtimeDevicesListed {");
  ("src/app/tests/realtime_start.rs", 29, "RealtimeCallCreated", "{", "let created = AppEvent::RealtimeCallCreated {");
  ("src/app/tests/realtime_start.rs", 50, "CodexOp", "(", "let stop = AppEvent::CodexOp(ops.try_recv()?);");
  ("src/app/tests/realtime_start.rs", 73, "CloudRealtimeAttached", "{", "AppEvent::CloudRealtimeAttached {");
  ("src/app/tests/realtime_start.rs", 109, "CodexOp", "(", "AppEvent::CodexOp(Op::RealtimeConversationStart {");
  ("src/app/tests/realtime_start.rs", 121, "InsertHistoryCell", "(", "AppEvent::InsertHistoryCell(cell) => Some(");
  ("src/app/tests/realtime_start.rs", 163, "CodexOp", "(", "AppEvent::CodexOp(Op::RealtimeConversationStop { thread_id }),");
  ("src/app/tests/realtime_start.rs", 438, "InsertHistoryCell", "(", "matches!(event, AppEvent::InsertHistoryCell(cell) if cell.display_lines(/*width*/ 80)");
  ("src/app/tests/reasoning_resume_tests.rs", 170, "InsertHistoryCell", "(", "AppEvent::InsertHistoryCell(cell)");
  ("src/app/tests/recap_generation_tests.rs", 143, "CheckRecap", "{", "AppEvent::CheckRecap { thread_id },");
  ("src/app/tests/recap_generation_tests.rs", 149, "RecapStarted", "{", "assert!(matches!(started_event, AppEvent::RecapStarted { .. }));");
  ("src/app/tests/recap_generation_tests.rs", 158, "RecapGenerated", "{", "if matches!(event, AppEvent::RecapGenerated { .. }) {");
  ("src/app/tests/recap_generation_tests.rs", 253, "GenerateRecap", "{", "AppEvent::GenerateRecap { thread_id },");
  ("src/app/tests/recap_generation_tests.rs", 264, "RecapStarted", "{", "AppEvent::RecapStarted {");
  ("src/app/tests/recap_generation_tests.rs", 303, "InsertHistoryCell", "(", "Ok(AppEvent::InsertHistoryCell(cell)) => cell,");
  ("src/app/tests/recap_generation_tests.rs", 323, "RecapStarted", "{", "assert!(matches!(stale, AppEvent::RecapStarted { .. }));");
  ("src/app/tests/recap_generation_tests.rs", 331, "RecapStarted", "{", "matches!(next, Some(AppEvent::RecapStarted { .. })),");
  ("src/app/tests/recap_generation_tests.rs", 361, "RecapStarted", "{", ".any(|event| matches!(event, AppEvent::RecapStarted { .. }))");
  ("src/app/tests/recap_generation_tests.rs", 366, "InsertHistoryCell", "(", "AppEvent::InsertHistoryCell(cell) => {");
  ("src/app/tests/recap_generation_tests.rs", 392, "CheckRecap", "{", "AppEvent::CheckRecap { thread_id },");
  ("src/app/tests/recap_generation_tests.rs", 413, "RecapStarted", "{", "assert!(matches!(started_event, AppEvent::RecapStarted { .. }));");
  ("src/app/tests/recap_generation_tests.rs", 606, "CheckRecap", "{", "AppEvent::CheckRecap {");
  ("src/app/tests/recap_generation_tests.rs", 641, "CheckRecap", "{", "AppEvent::CheckRecap { thread_id },");
  ("src/app/tests/resume_shutdown_tests.rs", 35, "Exit", "(", ".any(|event| matches!(event, AppEvent::Exit(_)))");
  ("src/app/tests/resume_shutdown_tests.rs", 57, "Exit", "(", ".any(|event| matches!(event, AppEvent::Exit(ExitMode::Immediate)))");
  ("src/app/tests/resume_shutdown_tests.rs", 144, "Exit", "(", ".any(|event| matches!(event, AppEvent::Exit(_) | AppEvent::FatalExitRequest(_))),");
  ("src/app/tests/resume_shutdown_tests.rs", 144, "FatalExitRequest", "(", ".any(|event| matches!(event, AppEvent::Exit(_) | AppEvent::FatalExitRequest(_))),");
  ("src/app/tests/safety_buffering.rs", 93, "CodexOp", "(", "if let AppEvent::CodexOp(turn @ AppCommand::UserTurn { .. }) = event {");
  ("src/app/tests/safety_buffering.rs", 276, "InsertHistoryCell", "(", "if let AppEvent::InsertHistoryCell(cell) = event {");
  ("src/app/tests/safety_buffering.rs", 313, "ContinueSafetyRecourse", "{", ".find(|event| matches!(event, AppEvent::ContinueSafetyRecourse { .. }))");
  ("src/app/tests/safety_buffering.rs", 331, "FetchModels", "{", "AppEvent::FetchModels { .. }");
  ("src/app/tests/safety_buffering.rs", 332, "ModelsLoaded", "{", "| AppEvent::ModelsLoaded { .. }");
  ("src/app/tests/safety_buffering.rs", 333, "ApiKeyCompatModelsLoaded", "{", "| AppEvent::ApiKeyCompatModelsLoaded { .. }");
  ("src/app/tests/safety_buffering.rs", 859, "ThreadReplayFinished", "(", ".send(AppEvent::ThreadReplayFinished(parent));");
  ("src/app/tests/safety_buffering.rs", 1095, "Exit", "(", "let quit = AppEvent::Exit(ExitMode::ShutdownFirst);");
  ("src/app/tests/safety_buffering.rs", 1380, "InsertHistoryCell", "(", "Ok(AppEvent::InsertHistoryCell(_))");
  ("src/app/tests/safety_buffering.rs", 1396, "CodexOp", "(", ".all(|event| !matches!(event, AppEvent::CodexOp(AppCommand::UserTurn { .. })))");
  ("src/app/tests/safety_buffering.rs", 1827, "InsertHistoryCell", "(", "AppEvent::InsertHistoryCell(cell) => Some(cell),");
  ("src/app/tests/safety_buffering.rs", 1926, "InsertHistoryCell", "(", "AppEvent::InsertHistoryCell(cell) => Some(cell),");
  ("src/app/tests/safety_buffering.rs", 1982, "ConfirmSafetyBufferedRetry", "{", "Ok(event @ AppEvent::ConfirmSafetyBufferedRetry { .. }) => {");
  ("src/app/tests/safety_buffering.rs", 1989, "RetrySafetyBufferedTurn", "{", "Ok(AppEvent::RetrySafetyBufferedTurn {");
  ("src/app/tests/safety_buffering.rs", 2046, "InsertHistoryCell", "(", "if let AppEvent::InsertHistoryCell(cell) = event {");
  ("src/app/tests/saved_chat_loading_tests.rs", 58, "CodexOp", "(", ".send(AppEvent::CodexOp(AppCommand::list_skills(");
  ("src/app/tests/saved_chat_loading_tests.rs", 63, "ThreadReplayFinished", "(", ".send(AppEvent::ThreadReplayFinished(thread_id));");
  ("src/app/tests/saved_chat_loading_tests.rs", 87, "SideReplaySkillsLoaded", "{", "AppEvent::SideReplaySkillsLoaded { thread_id: loaded_thread_id, result: Ok(_), .. }");
  ("src/app/tests/saved_chat_loading_tests.rs", 201, "DynamicToolResumeFailed", "{", "let event = AppEvent::DynamicToolResumeFailed {");
  ("src/app/tests/saved_chat_loading_tests.rs", 243, "SideChatArchived", "{", "if matches!(&event, AppEvent::SideChatArchived { target, .. } if *target == expected)");
  ("src/app/tests/saved_chat_loading_tests.rs", 264, "SavedChatPrepared", "{", "let finished = matches!(&event, AppEvent::SavedChatPrepared { target, .. } if target.child == expected);");
  ("src/app/tests/saved_chat_loading_tests.rs", 276, "StartQueuedSavedChat", ")", "assert!(matches!(event, AppEvent::StartQueuedSavedChat));");
  ("src/app/tests/security_setup_tests.rs", 70, "SecuritySetupLoaded", "{", "if let AppEvent::SecuritySetupLoaded {");
  ("src/app/tests/security_setup_tests.rs", 97, "SecuritySetupLoaded", "{", "AppEvent::SecuritySetupLoaded {");
  ("src/app/tests/security_setup_tests.rs", 128, "SecuritySetupLoaded", "{", "AppEvent::SecuritySetupLoaded {");
  ("src/app/tests/security_setup_tests.rs", 151, "AccountEmailLoaded", "{", "if matches!(event, AppEvent::AccountEmailLoaded { .. }) {");
  ("src/app/tests/security_setup_tests.rs", 154, "SecuritySetupLoaded", "{", "} else if let AppEvent::SecuritySetupLoaded {");
  ("src/app/tests/security_setup_tests.rs", 173, "AccountEmailLoaded", "{", "AppEvent::AccountEmailLoaded {");
  ("src/app/tests/session_lifecycle_requests.rs", 82, "DiffResult", "{", "let stale = AppEvent::DiffResult {");
  ("src/app/tests/session_lifecycle_requests.rs", 91, "DiffResult", "{", "let current = AppEvent::DiffResult {");
  ("src/app/tests/session_lifecycle_requests.rs", 110, "SkillsListLoaded", "{", "let startup = AppEvent::SkillsListLoaded {");
  ("src/app/tests/session_lifecycle_requests.rs", 162, "CodexOp", "(", "AppEvent::CodexOp(refresh),");
  ("src/app/tests/session_lifecycle_requests.rs", 163, "SkillsListLoaded", "{", "AppEvent::SkillsListLoaded {");
  ("src/app/tests/session_lifecycle_requests.rs", 176, "CloudAccountSkillsLoaded", "{", "let AppEvent::CloudAccountSkillsLoaded {");
  ("src/app/tests/session_lifecycle_requests.rs", 187, "RefreshCloudSkillPicker", ")", "app.handle_event(&mut tui, &mut server, AppEvent::RefreshCloudSkillPicker)");
  ("src/app/tests/session_lifecycle_requests.rs", 193, "CloudAccountSkillsLoaded", "{", "AppEvent::CloudAccountSkillsLoaded {");
  ("src/app/tests/session_lifecycle_requests.rs", 206, "RefreshCloudSkillPicker", ")", "app.handle_event(&mut tui, &mut server, AppEvent::RefreshCloudSkillPicker)");
  ("src/app/tests/session_lifecycle_requests.rs", 313, "InsertHistoryCell", "(", "AppEvent::InsertHistoryCell(cell) => {");
  ("src/app/tests/session_lifecycle_requests.rs", 382, "SubmitThreadOp", "{", "let (AppEvent::SubmitThreadOp { op, .. } | AppEvent::CodexOp(op)) = event else {");
  ("src/app/tests/session_lifecycle_requests.rs", 382, "CodexOp", "(", "let (AppEvent::SubmitThreadOp { op, .. } | AppEvent::CodexOp(op)) = event else {");
  ("src/app/tests/session_lifecycle_requests.rs", 509, "CorrectFlushedAgentMessage", "{", "let corrected = AppEvent::CorrectFlushedAgentMessage {");
  ("src/app/tests/session_lifecycle_requests.rs", 564, "CorrectFlushedAgentMessage", "{", "AppEvent::CorrectFlushedAgentMessage {");
  ("src/app/tests/session_lifecycle_requests.rs", 928, "CodexOp", "(", ".any(|event| matches!(event, AppEvent::CodexOp(Op::Interrupt)))");
  ("src/app/tests/session_lifecycle_requests.rs", 1337, "InsertRecoveredHistoryCell", "{", "AppEvent::InsertRecoveredHistoryCell { cell, order }");
  ("src/app/tests/session_lifecycle_requests.rs", 1353, "InsertHistoryCell", "(", "AppEvent::InsertHistoryCell(cell) => {");
  ("src/app/tests/session_lifecycle_requests.rs", 1363, "ExportTranscript", "{", "assert!(app_events.iter().any(|e| matches!(e,AppEvent::ExportTranscript {destination:TranscriptExportDestination::File(p), loaded_only: false} if p.to_string_lossy().contains(\".draft\"))));");
  ("src/app/tests/session_lifecycle_requests.rs", 1417, "InsertHistoryCell", "(", "AppEvent::InsertHistoryCell(cell) => {");
  ("src/app/tests/session_lifecycle_requests.rs", 2190, "OpenResumePicker", ")", "app.handle_event(&mut tui, &mut server, AppEvent::OpenResumePicker)");
  ("src/app/tests/session_lifecycle_requests.rs", 2478, "InsertHistoryCell", "(", "AppEvent::InsertHistoryCell(cell) => {");
  ("src/app/tests/session_lifecycle_requests.rs", 2512, "CodexOp", "(", "AppEvent::CodexOp(op) | AppEvent::SubmitThreadOp { op, .. } => Some(op),");
  ("src/app/tests/session_lifecycle_requests.rs", 2512, "SubmitThreadOp", "{", "AppEvent::CodexOp(op) | AppEvent::SubmitThreadOp { op, .. } => Some(op),");
  ("src/app/tests/session_lifecycle_requests.rs", 2797, "CodexOp", ")", ".chain(std::iter::from_fn(|| ops.try_recv().ok()).map(AppEvent::CodexOp))");
  ("src/app/tests/session_lifecycle_requests.rs", 2799, "SubmitThreadOp", "{", "AppEvent::SubmitThreadOp {");
  ("src/app/tests/session_lifecycle_requests.rs", 2803, "CodexOp", "(", "| AppEvent::CodexOp(Op::UserTurn { items, .. }) => Some(items),");
  ("src/app/tests/session_lifecycle_requests.rs", 3032, "InsertHistoryCell", "(", "AppEvent::InsertHistoryCell(cell) => {");
  ("src/app/tests/session_lifecycle_requests.rs", 3288, "SubmitThreadOp", "{", "AppEvent::SubmitThreadOp { op, .. } | AppEvent::CodexOp(op) => Some(op),");
  ("src/app/tests/session_lifecycle_requests.rs", 3288, "CodexOp", "(", "AppEvent::SubmitThreadOp { op, .. } | AppEvent::CodexOp(op) => Some(op),");
  ("src/app/tests/session_lifecycle_requests.rs", 4277, "FetchModels", "{", "AppEvent::FetchModels { request_id } => Some(request_id),");
  ("src/app/tests/session_lifecycle_requests.rs", 4361, "ResumeBackendSession", "(", "let AppEvent::ResumeBackendSession(target) = events.try_recv()? else {");
  ("src/app/tests/session_lifecycle_requests.rs", 4741, "FetchModels", "{", "AppEvent::FetchModels { request_id } => Some(request_id),");
  ("src/app/tests/session_lifecycle_requests.rs", 4776, "PersistDaybreakSelection", "{", ".find(|event| matches!(event, AppEvent::PersistDaybreakSelection { .. }))");
  ("src/app/tests/session_lifecycle_requests.rs", 4872, "FetchModels", "{", "AppEvent::FetchModels { request_id } => Some(request_id),");
  ("src/app/tests/session_lifecycle_requests.rs", 4879, "DisableUnavailableDaybreak", "{", ".find(|event| matches!(event, AppEvent::DisableUnavailableDaybreak { .. }))");
  ("src/app/tests/session_lifecycle_requests.rs", 4890, "DisableUnavailableDaybreak", "{", "Some(AppEvent::DisableUnavailableDaybreak { thread_id: id, model })");
  ("src/app/tests/session_lifecycle_requests.rs", 4972, "PersistDaybreakSelection", "{", ".any(|event| matches!(event, AppEvent::PersistDaybreakSelection { .. }))");
  ("src/app/tests/session_lifecycle_requests.rs", 5019, "ManagedWorktreeCreated", "(", "if matches!(event, AppEvent::ManagedWorktreeCreated(_)) {");
  ("src/app/tests/session_lifecycle_requests.rs", 5867, "ForkCurrentSession", "{", "AppEvent::ForkCurrentSession { name: None },");
  ("src/app/tests/session_lifecycle_requests.rs", 6461, "DeleteCurrentThread", ")", "Box::pin(app.handle_event(&mut tui, &mut server, AppEvent::DeleteCurrentThread))");
  ("src/app/tests/session_lifecycle_requests.rs", 6482, "AgentsOverviewThreadsLoaded", "{", "let refreshed = matches!(&event, AppEvent::AgentsOverviewThreadsLoaded { .. });");
  ("src/app/tests/session_lifecycle_requests.rs", 6609, "TaskSearchResult", "{", "let AppEvent::TaskSearchResult { matches, .. } = event else {");
  ("src/app/tests/session_lifecycle_requests.rs", 6636, "ArchiveFinished", "{", "Some(AppEvent::ArchiveFinished { thread_id: id, result: Ok(()), .. }) if id == thread_id");
  ("src/app/tests/session_lifecycle_requests.rs", 6704, "ArchiveCurrentThread", ")", "Box::pin(app.handle_event(&mut tui, &mut server, AppEvent::ArchiveCurrentThread))");
  ("src/app/tests/session_lifecycle_requests.rs", 6747, "ArchiveFinished", "{", "assert_matches!(&event, AppEvent::ArchiveFinished { .. });");
  ("src/app/tests/session_lifecycle_requests.rs", 6836, "ArchiveCurrentThread", ")", "Box::pin(app.handle_event(&mut tui, &mut server, AppEvent::ArchiveCurrentThread));");
  ("src/app/tests/session_lifecycle_requests.rs", 6966, "ArchiveCurrentThread", ")", "Box::pin(app.handle_event(&mut tui, &mut server, AppEvent::ArchiveCurrentThread))");
  ("src/app/tests/session_lifecycle_requests.rs", 6980, "ArchiveFinished", "{", "AppEvent::ArchiveFinished { result, .. } => {");
  ("src/app/tests/session_lifecycle_requests.rs", 6984, "AgentsOverviewThreadsLoaded", "{", "AppEvent::AgentsOverviewThreadsLoaded { .. } => refreshed = true,");
  ("src/app/tests/session_lifecycle_requests.rs", 7236, "ResolveCloudTaskRead", "{", ".any(|event| matches!(event, AppEvent::ResolveCloudTaskRead { .. }))");
  ("src/app/tests/session_lifecycle_requests.rs", 7245, "ResolveCloudTaskRead", "{", "let Some(AppEvent::ResolveCloudTaskRead {");
  ("src/app/tests/session_lifecycle_requests.rs", 7322, "DynamicToolThreadStarted", "{", "let AppEvent::DynamicToolThreadStarted {");
  ("src/app/tests/session_lifecycle_requests.rs", 7360, "DynamicToolThreadStarted", "{", "let AppEvent::DynamicToolThreadStarted { thread, .. } = &registration else {");
  ("src/app/tests/session_lifecycle_requests.rs", 7534, "DynamicToolCallCompleted", "{", "let AppEvent::DynamicToolCallCompleted { response, .. } =");
  ("src/app/tests/session_lifecycle_requests.rs", 7738, "DynamicToolCallCompleted", "{", "let AppEvent::DynamicToolCallCompleted {");
  ("src/app/tests/session_lifecycle_requests.rs", 7759, "DynamicToolCallCompleted", "{", "AppEvent::DynamicToolCallCompleted {");
  ("src/app/tests/session_lifecycle_requests.rs", 7796, "DynamicToolCallCompleted", "{", "let AppEvent::DynamicToolCallCompleted { response, .. } =");
  ("src/app/tests/session_lifecycle_requests.rs", 7831, "DynamicToolCallCompleted", "{", "let AppEvent::DynamicToolCallCompleted { response, .. } = events");
  ("src/app/tests/session_lifecycle_requests.rs", 7915, "DynamicToolThreadStarted", "{", "let AppEvent::DynamicToolThreadStarted {");
  ("src/app/tests/session_lifecycle_requests.rs", 7929, "DynamicToolThreadStarted", "{", "let stale = AppEvent::DynamicToolThreadStarted {");
  ("src/app/tests/session_lifecycle_requests.rs", 7942, "DynamicToolThreadStarted", "{", "AppEvent::DynamicToolThreadStarted {");
  ("src/app/tests/session_lifecycle_requests.rs", 7961, "DynamicToolCallCompleted", "{", "let AppEvent::DynamicToolCallCompleted { response, .. } =");
  ("src/app/tests/session_lifecycle_requests.rs", 8062, "DynamicToolThreadStarted", "{", "let AppEvent::DynamicToolThreadStarted {");
  ("src/app/tests/session_lifecycle_requests.rs", 8078, "DynamicToolThreadStarted", "{", "AppEvent::DynamicToolThreadStarted {");
  ("src/app/tests/session_lifecycle_requests.rs", 8086, "DynamicToolCallCompleted", "{", "let AppEvent::DynamicToolCallCompleted { response, .. } =");
  ("src/app/tests/session_lifecycle_requests.rs", 8474, "ExportTranscript", "{", "AppEvent::ExportTranscript {");
  ("src/app/tests/session_lifecycle_requests.rs", 8514, "OlderThreadHistoryLoaded", "{", "if matches!(event, AppEvent::OlderThreadHistoryLoaded { .. }) {");
  ("src/app/tests/session_lifecycle_requests.rs", 8953, "RequestOlderScrollbackHistory", "{", "Some(event @ AppEvent::RequestOlderScrollbackHistory { .. }) => break event,");
  ("src/app/tests/session_lifecycle_requests.rs", 8977, "OlderThreadHistoryLoaded", "{", "&& let AppEvent::OlderThreadHistoryLoaded { result, .. } = &mut loaded");
  ("src/app/tests/session_lifecycle_requests.rs", 9006, "RequestOlderScrollbackHistory", "{", "AppEvent::RequestOlderScrollbackHistory { .. }");
  ("src/app/tests/session_lifecycle_requests.rs", 9056, "ResetTranscriptForThreadSwitch", ")", "let reset = matches!(event, AppEvent::ResetTranscriptForThreadSwitch);");
  ("src/app/tests/session_lifecycle_requests.rs", 9309, "AgentsOverviewThreadsLoaded", "{", "let Some(AppEvent::AgentsOverviewThreadsLoaded { request_id, result }) =");
  ("src/app/tests/session_lifecycle_requests.rs", 9742, "StartManagedWorktree", "{", "AppEvent::StartManagedWorktree {");
  ("src/app/tests/session_lifecycle_requests.rs", 9769, "InsertHistoryCell", "(", "AppEvent::InsertHistoryCell(cell) => {");
  ("src/app/tests/session_lifecycle_requests.rs", 9785, "InsertHistoryCell", "(", "AppEvent::InsertHistoryCell(cell) => {");
  ("src/app/tests/session_lifecycle_requests.rs", 9815, "StartManagedWorktree", "{", "AppEvent::StartManagedWorktree {");
  ("src/app/tests/session_lifecycle_requests.rs", 9839, "StartManagedWorktree", "{", "AppEvent::StartManagedWorktree {");
  ("src/app/tests/session_lifecycle_requests.rs", 9852, "ManagedWorktreeCreated", "(", "if let AppEvent::ManagedWorktreeCreated(created) = event {");
  ("src/app/tests/session_lifecycle_requests.rs", 9874, "ManagedWorktreeCreated", "(", "AppEvent::ManagedWorktreeCreated(created),");
  ("src/app/tests/session_lifecycle_requests.rs", 9887, "InsertHistoryCell", "(", "AppEvent::InsertHistoryCell(cell) => {");
  ("src/app/tests/session_lifecycle_requests.rs", 9924, "StartManagedWorktree", "{", "AppEvent::StartManagedWorktree {");
  ("src/app/tests/session_lifecycle_requests.rs", 10066, "ManagedWorktreesLoaded", "{", "let Some(AppEvent::ManagedWorktreesLoaded {");
  ("src/app/tests/session_lifecycle_requests.rs", 10120, "StartManagedWorktree", "{", "AppEvent::StartManagedWorktree { mode, name: None },");
  ("src/app/tests/session_lifecycle_requests.rs", 10179, "ManagedWorktreesLoaded", "{", "let Some(AppEvent::ManagedWorktreesLoaded {");
  ("src/app/tests/session_lifecycle_requests.rs", 10202, "ManagedWorktreesLoaded", "{", "let Some(AppEvent::ManagedWorktreesLoaded {");
  ("src/app/tests/session_lifecycle_requests.rs", 10321, "InsertHistoryCell", "(", "AppEvent::InsertHistoryCell(cell) => Some(cell),");
  ("src/app/tests/session_lifecycle_requests.rs", 10327, "ChangeWorkingDirectory", "{", "let change = |thread_id, path: &str| AppEvent::ChangeWorkingDirectory {");
  ("src/app/tests/session_lifecycle_requests.rs", 10604, "SkillsListLoaded", "{", "let skills = AppEvent::SkillsListLoaded { cwd, result };");
  ("src/app/tests/session_lifecycle_requests.rs", 10609, "PluginMentionsLoaded", "{", "let plugin_mentions = |cwd, request_id| AppEvent::PluginMentionsLoaded {");
  ("src/app/tests/session_lifecycle_requests.rs", 10618, "DiffResult", "{", "let diff = AppEvent::DiffResult {");
  ("src/app/tests/session_lifecycle_requests.rs", 10623, "SyncThreadGitBranch", "{", "let branch = AppEvent::SyncThreadGitBranch {");
  ("src/app/tests/session_lifecycle_requests.rs", 10736, "OpenConfigEditor", "(", "AppEvent::OpenConfigEditor(handoff) => Some(handoff),");
  ("src/app/tests/session_lifecycle_requests.rs", 10897, "ChooseNewSessionCheckout", "{", "AppEvent::ChooseNewSessionCheckout { name: None },");
  ("src/app/tests/session_lifecycle_requests.rs", 11113, "ForkCurrentSession", "{", "AppEvent::ForkCurrentSession {");
  ("src/app/tests/session_lifecycle_requests.rs", 11141, "ForkCurrentSession", "{", "AppEvent::ForkCurrentSession {");
  ("src/app/tests/session_lifecycle_requests.rs", 11151, "InsertHistoryCell", "(", "AppEvent::InsertHistoryCell(cell) => {");
  ("src/app/tests/session_lifecycle_requests.rs", 11288, "AgentPickerThreadsLoaded", "{", "if matches!(event, AppEvent::AgentPickerThreadsLoaded { .. }) {");
  ("src/app/tests/session_lifecycle_requests.rs", 11294, "AgentPickerThreadsLoaded", "{", "if let AppEvent::AgentPickerThreadsLoaded {");
  ("src/app/tests/session_lifecycle_requests.rs", 11382, "Exit", "(", "assert_matches!(events.try_recv(), Ok(AppEvent::Exit(ExitMode::Immediate)));");
  ("src/app/tests/session_lifecycle_requests.rs", 11395, "AgentsOverviewThreadsLoaded", "{", "let refreshed = matches!(&event, AppEvent::AgentsOverviewThreadsLoaded { .. });");
  ("src/app/tests/session_lifecycle_requests.rs", 11405, "SelectAgentsOverviewThread", "{", "AppEvent::SelectAgentsOverviewThread { thread_id },");
  ("src/app/tests/session_lifecycle_requests.rs", 11620, "InsertHistoryCell", "(", "AppEvent::InsertHistoryCell(cell) => {");
  ("src/app/tests/session_lifecycle_requests.rs", 11713, "InsertHistoryCell", "(", "AppEvent::InsertHistoryCell(cell) => {");
  ("src/app/tests/side_chat_policy_tests.rs", 236, "SideChatRemovalFinished", "{", "matches!(&event, AppEvent::SideChatRemovalFinished { target, .. } if *target == child);");
  ("src/app/tests/side_chat_policy_tests.rs", 237, "SideChatRemovalFinished", "{", "if let AppEvent::SideChatRemovalFinished { result, .. } = &event {");
  ("src/app/tests/side_chat_policy_tests.rs", 465, "SideCreated", "{", "if parked && matches!(event, AppEvent::SideCreated { .. }) {");
  ("src/app/tests/side_chat_policy_tests.rs", 514, "OlderThreadHistoryLoaded", "{", "let page = AppEvent::OlderThreadHistoryLoaded {");
  ("src/app/tests/side_chat_policy_tests.rs", 547, "InsertHistoryCell", "(", "original.send(AppEvent::InsertHistoryCell(Box::new(");
  ("src/app/tests/side_chat_policy_tests.rs", 769, "SavedChatPrepared", "{", "let prepared = matches!(event, AppEvent::SavedChatPrepared { .. });");
  ("src/app/tests/side_chat_policy_tests.rs", 962, "RunAgentsOverviewAction", "{", "let delete = || AppEvent::RunAgentsOverviewAction {");
  ("src/app/tests/sidebar_file_path_tests.rs", 155, "SidebarDocumentLoaded", "{", "let loaded = matches!(event, AppEvent::SidebarDocumentLoaded { .. });");
  ("src/app/tests/sidebar_file_path_tests.rs", 185, "OpenSidebarDocument", "{", ".find(|event| matches!(event, AppEvent::OpenSidebarDocument { .. }))");
  ("src/app/tests/sidebar_file_path_tests.rs", 190, "SidebarDocumentResolved", "{", "if matches!(event, AppEvent::SidebarDocumentResolved { .. }) {");
  ("src/app/tests/sidebar_file_path_tests.rs", 296, "SidebarDocumentResolved", "{", "let resolved = matches!(event, AppEvent::SidebarDocumentResolved { .. });");
  ("src/app/tests/startup.rs", 122, "InsertHistoryCell", "(", "Ok(AppEvent::InsertHistoryCell(cell)) => cell,");
  ("src/app/tests/startup.rs", 152, "FetchPermissionProfiles", "{", "let AppEvent::FetchPermissionProfiles { request_id, .. } = events.try_recv()? else {");
  ("src/app/tests/startup.rs", 188, "EnableWindowsSandboxForAgentMode", "{", "Ok(AppEvent::EnableWindowsSandboxForAgentMode {");
  ("src/app/tests/startup.rs", 196, "SettingsSelectionClosed", ")", "app.handle_event(&mut tui, &mut app_server, AppEvent::SettingsSelectionClosed)");
  ("src/app/tests/startup.rs", 288, "BeginWindowsSandboxLegacySetup", "{", "Ok(AppEvent::BeginWindowsSandboxLegacySetup { .. })");
  ("src/app/tests/startup.rs", 606, "SubmitThreadOp", "{", "!matches!(event, AppEvent::SubmitThreadOp { .. }),");
  ("src/app/tests/startup.rs", 682, "SubmitThreadOp", "{", "!matches!(event, AppEvent::SubmitThreadOp { .. }),");
  ("src/app/tests/startup.rs", 812, "SubmitThreadOp", "{", "!matches!(event, AppEvent::SubmitThreadOp { .. }),");
  ("src/app/tests/startup.rs", 892, "InsertHistoryCell", "(", ".any(|event| matches!(event, AppEvent::InsertHistoryCell(_))),");
  ("src/app/tests/startup.rs", 899, "InsertHistoryCell", "(", ".any(|event| matches!(event, AppEvent::InsertHistoryCell(_))),");
  ("src/app/tests/startup.rs", 954, "SubmitThreadOp", "{", "!matches!(event, AppEvent::SubmitThreadOp { .. }),");
  ("src/app/tests/startup.rs", 1026, "ThreadReplayFinished", "(", "let finished = matches!(event, AppEvent::ThreadReplayFinished(id) if id == thread_id);");
  ("src/app/tests/startup.rs", 1104, "NewAgentsOverviewSession", "{", ".any(|event| matches!(event, AppEvent::NewAgentsOverviewSession { .. })),");
  ("src/app/tests/startup.rs", 1115, "NewAgentsOverviewSession", "{", ".any(|event| matches!(event, AppEvent::NewAgentsOverviewSession { .. })),");
  ("src/app/tests/startup.rs", 1167, "SubmitThreadOp", "{", "Ok(AppEvent::SubmitThreadOp {");
  ("src/app/tests/startup.rs", 1237, "SubmitThreadOp", "{", "AppEvent::SubmitThreadOp {");
  ("src/app/tests/startup.rs", 1277, "StartupThreadStarted", "{", "AppEvent::StartupThreadStarted {");
  ("src/app/tests/startup.rs", 1325, "StartFileSearch", "(", "AppEvent::StartFileSearch(_) | AppEvent::SubmitThreadOp { .. }");
  ("src/app/tests/startup.rs", 1325, "SubmitThreadOp", "{", "AppEvent::StartFileSearch(_) | AppEvent::SubmitThreadOp { .. }");
  ("src/app/tests/startup.rs", 1343, "OpenApprovalsPopup", ")", "app.app_event_tx.send(AppEvent::OpenApprovalsPopup);");
  ("src/app/tests/startup.rs", 1375, "StartFileSearch", "(", "!matches!(event, AppEvent::StartFileSearch(_)),");
  ("src/app/tests/startup.rs", 1514, "InsertHistoryCell", "(", "AppEvent::InsertHistoryCell(cell) if !cell.warning_entries().is_empty() => {");
  ("src/app/tests/startup.rs", 1571, "InsertHistoryCell", "(", "AppEvent::InsertHistoryCell(cell) => Some(cell),");
  ("src/app/tests/startup.rs", 2012, "InsertHistoryCell", "(", "Ok(AppEvent::InsertHistoryCell(cell)) => cell,");
  ("src/app/tests/startup.rs", 2115, "SubmitThreadOp", "{", "AppEvent::SubmitThreadOp {");
  ("src/app/tests/startup.rs", 2118, "CodexOp", "(", "} | AppEvent::CodexOp(Op::UserTurn { .. })");
  ("src/app/tests/startup.rs", 2157, "InsertHistoryCell", "(", "AppEvent::InsertHistoryCell(cell) => cell,");
  ("src/app/tests/startup.rs", 2175, "ResolvePermissionProfile", "{", "AppEvent::ResolvePermissionProfile {");
  ("src/app/tests/startup.rs", 2184, "FetchPermissionProfiles", "{", "Ok(AppEvent::FetchPermissionProfiles { .. })");
  ("src/app/tests/startup.rs", 2332, "CycleNewConversationBackend", ",", "AppEvent::CycleNewConversationBackend,");
  ("src/app/tests/startup.rs", 2333, "ChooseNewSessionCheckout", "{", "AppEvent::ChooseNewSessionCheckout { name: None },");
  ("src/app/tests/startup.rs", 2342, "ChooseCloudEnvironment", ")", "app.app_event_tx.send(AppEvent::ChooseCloudEnvironment);");
  ("src/app/tests/startup_frame_tests.rs", 39, "InsertHistoryCell", "(", "if let AppEvent::InsertHistoryCell(cell) = event {");
  ("src/app/tests/startup_frame_tests.rs", 95, "InsertHistoryCell", "(", "if let AppEvent::InsertHistoryCell(cell) = event {");
  ("src/app/tests/startup_frame_tests.rs", 117, "FetchModels", "{", ".any(|event| matches!(event, AppEvent::FetchModels { .. }))");
  ("src/app/tests/startup_frame_tests.rs", 321, "BeginInitialHistoryReplayBuffer", ")", ".send(AppEvent::BeginInitialHistoryReplayBuffer);");
  ("src/app/tests/startup_frame_tests.rs", 351, "BeginInitialHistoryReplayBuffer", ")", ".send(AppEvent::BeginInitialHistoryReplayBuffer);");
  ("src/app/tests/startup_warnings_tests.rs", 39, "InsertHistoryCell", "(", "if let AppEvent::InsertHistoryCell(cell) = event {");
  ("src/app/tests/startup_warnings_tests.rs", 294, "SkillsListLoaded", "{", "AppEvent::SkillsListLoaded {");
  ("src/app/tests/stream_animation_tests.rs", 17, "StartCommitAnimation", ")", "app.handle_event(&mut tui, &mut app_server, AppEvent::StartCommitAnimation)");
  ("src/app/tests/stream_animation_tests.rs", 20, "StartCommitAnimation", ")", "app.handle_event(&mut tui, &mut app_server, AppEvent::StartCommitAnimation)");
  ("src/app/tests/stream_animation_tests.rs", 39, "StopCommitAnimation", ")", "app.handle_event(&mut tui, &mut app_server, AppEvent::StopCommitAnimation)");
  ("src/app/tests/stream_animation_tests.rs", 42, "StartCommitAnimation", ")", "app.handle_event(&mut tui, &mut app_server, AppEvent::StartCommitAnimation)");
  ("src/app/tests/streaming_interleave_e2e.rs", 110, "CodexOp", "(", "AppEvent::CodexOp(turn @ Op::UserTurn { .. }) => Some(turn),");
  ("src/app/tests/thread_usage.rs", 35, "RefreshThreadUsage", "{", "Ok(AppEvent::RefreshThreadUsage {");
  ("src/app/tests/thread_usage.rs", 45, "ThreadUsageLoaded", "{", "AppEvent::ThreadUsageLoaded {");
  ("src/app/tests/thread_usage.rs", 84, "FetchModels", "{", "assert_matches!(app_event_rx.try_recv(), Ok(AppEvent::FetchModels { .. }));");
  ("src/app/tests/thread_usage.rs", 85, "RefreshPluginMentions", ")", "assert_matches!(app_event_rx.try_recv(), Ok(AppEvent::RefreshPluginMentions));");
  ("src/app/tests/thread_usage.rs", 89, "RefreshThreadUsage", "{", "Ok(AppEvent::RefreshThreadUsage {");
  ("src/app/tests/thread_usage.rs", 135, "RateLimitsLoaded", "{", "AppEvent::RateLimitsLoaded {");
  ("src/app/tests/transcript_composer.rs", 55, "ConsolidateProposedPlan", "(", "AppEvent::ConsolidateProposedPlan(crate::streaming::controller::FinalizedPlan {");
  ("src/app/tests/transcript_composer.rs", 184, "OpenAnalytics", "{", "AppEvent::OpenAnalytics { view: None },");
  ("src/app/tests/transcript_composer.rs", 203, "OpenAnalytics", "{", "AppEvent::OpenAnalytics { view: None },");
  ("src/app/tests/transcript_composer.rs", 214, "OpenAnalytics", "{", "AppEvent::OpenAnalytics { view: None },");
  ("src/app/tests/transcript_composer.rs", 269, "OpenAnalytics", "{", "AppEvent::OpenAnalytics { view: explicit },");
  ("src/app/tests/transcript_composer.rs", 337, "OpenAnalytics", "{", "AppEvent::OpenAnalytics { view: None },");
  ("src/app/tests/transcript_composer.rs", 436, "RevertSessionForPromptEdit", "{", "AppEvent::RevertSessionForPromptEdit {");
  ("src/app/tests/turn_submission.rs", 105, "StartManagedWorktree", "{", "AppEvent::StartManagedWorktree { mode, name: None },");
  ("src/app/tests/turn_submission.rs", 111, "InsertHistoryCell", "(", "AppEvent::InsertHistoryCell(cell) => {");
  ("src/app/tests/turn_submission.rs", 148, "StartManagedWorktree", "{", "AppEvent::StartManagedWorktree {");
  ("src/app/tests/turn_submission.rs", 159, "InsertHistoryCell", "(", "AppEvent::InsertHistoryCell(cell) => {");
  ("src/app/tests/turn_submission.rs", 209, "CodexOp", "(", ".handle_event(&mut tui, &mut app_server, AppEvent::CodexOp(op))");
  ("src/app/tests/turn_submission.rs", 216, "InsertHistoryCell", "(", "AppEvent::InsertHistoryCell(cell) => Some(cell),");
  ("src/app/tests/turn_submission.rs", 307, "CodexOp", "(", "AppEvent::CodexOp(queued_turn),");
  ("src/app/tests/turn_submission.rs", 308, "CodexOp", "(", "AppEvent::CodexOp(crate::app_command::AppCommand::ExecApproval {");
  ("src/app/tests/turn_submission.rs", 313, "SetThreadGoalStatus", "{", "AppEvent::SetThreadGoalStatus {");
  ("src/app/tests/turn_submission.rs", 317, "SetThreadGoalDraft", "{", "AppEvent::SetThreadGoalDraft {");
  ("src/app/tests/turn_submission.rs", 325, "StartSide", "{", "AppEvent::StartSide {");
  ("src/app/tests/turn_submission.rs", 330, "ForkCurrentSession", "{", "AppEvent::ForkCurrentSession { name: None },");
  ("src/app/tests/turn_submission.rs", 331, "StartManagedWorktree", "{", "AppEvent::StartManagedWorktree {");
  ("src/app/tests/turn_submission.rs", 335, "OpenAgentPicker", ",", "AppEvent::OpenAgentPicker,");
  ("src/app/tests/turn_submission.rs", 336, "SelectAgentThread", "(", "AppEvent::SelectAgentThread(thread_id),");
  ("src/app/tests/turn_submission.rs", 537, "CodexOp", "(", ".handle_event(&mut tui, &mut app_server, AppEvent::CodexOp(op))");
  ("src/app/tests/turn_submission.rs", 544, "InsertHistoryCell", "(", "AppEvent::InsertHistoryCell(cell) => Some(cell),");
  ("src/app/tests/turn_submission.rs", 556, "SettingsSelectionSettled", ",", "AppEvent::SettingsSelectionSettled,");
  ("src/app/tests/turn_submission.rs", 573, "SettingsSelectionSettled", ",", "AppEvent::SettingsSelectionSettled,");
  ("src/app/tests/turn_submission.rs", 651, "CodexOp", ")", ".chain(std::iter::from_fn(|| ops.try_recv().ok()).map(AppEvent::CodexOp))");
  ("src/app/tests/turn_submission.rs", 652, "CodexOp", "(", ".any(|event| matches!(event, AppEvent::CodexOp(Op::Interrupt)))");
  ("src/app/tests/unavailable_commands_tests.rs", 45, "CodexOp", "(", "result = Box::pin(app.handle_event(&mut tui, &mut session, AppEvent::CodexOp(shell))) => result?,");
  ("src/app/tests/unavailable_commands_tests.rs", 110, "ClearUi", "{", "(\"/clear recovery\", AppEvent::ClearUi { name: Some(name) }) if name == \"recovery\"");
  ("src/app/tests/unavailable_commands_tests.rs", 114, "NewSession", "{", "(\"/new\", AppEvent::NewSession { name: None })");
  ("src/app/tests/unavailable_commands_tests.rs", 115, "OpenResumePicker", ")", "| (\"/resume\", AppEvent::OpenResumePicker)");
  ("src/app/tests/unavailable_commands_tests.rs", 116, "OpenAgentsOverview", ")", "| (\"/agents\", AppEvent::OpenAgentsOverview)");
  ("src/app/tests/unavailable_commands_tests.rs", 117, "OpenAgentPicker", ")", "| (\"/subagents\", AppEvent::OpenAgentPicker)");
  ("src/app/tests/unavailable_commands_tests.rs", 118, "RawOutputModeChanged", "{", "| (\"/raw on\", AppEvent::RawOutputModeChanged { enabled: true })");
  ("src/app/tests/unavailable_commands_tests.rs", 119, "OpenWarnings", ")", "| (\"/warnings\", AppEvent::OpenWarnings)");
  ("src/app/tests/unavailable_commands_tests.rs", 120, "Exit", "(", "| (\"/quit\" | \"/exit\", AppEvent::Exit(_))");
  ("src/app/tests/unavailable_commands_tests.rs", 161, "CodexOp", "(", "assert!(!matches!(event, AppEvent::CodexOp(_)));");
  ("src/app/tests/unavailable_commands_tests.rs", 248, "NewSession", "{", "AppEvent::NewSession { .. } | AppEvent::ClearUi { .. }");
  ("src/app/tests/unavailable_commands_tests.rs", 248, "ClearUi", "{", "AppEvent::NewSession { .. } | AppEvent::ClearUi { .. }");
  ("src/app/tests/user_verification_routes_tests.rs", 31, "SubmitThreadOp", "{", "Some(AppEvent::SubmitThreadOp { thread_id, op }) => break (thread_id, op),");
  ("src/app/tests/user_verification_routes_tests.rs", 100, "SubmitThreadOp", "{", ".any(|event| matches!(event, AppEvent::SubmitThreadOp { .. }))");
  ("src/app/tests/user_verification_routes_tests.rs", 219, "SubmitThreadOp", "{", ".any(|event| matches!(event, AppEvent::SubmitThreadOp { .. }))");
  ("src/app/tests/user_verification_routes_tests.rs", 295, "UserVerificationApproved", "{", "AppEvent::UserVerificationApproved {");
  ("src/app/tests/user_verification_routes_tests.rs", 301, "InsertHistoryCell", "(", "AppEvent::InsertHistoryCell(cell) => app.insert_history_cell(&mut tui, cell),");
  ("src/app/tests/user_verification_routes_tests.rs", 302, "ConsolidateAgentMessage", "{", "AppEvent::ConsolidateAgentMessage {");
  ("src/app/tests/view_routing_tests.rs", 353, "InsertHistoryCell", "(", "AppEvent::InsertHistoryCell(Box::new(PlainHistoryCell::new(vec![line])))");
  ("src/app/tests/view_routing_tests.rs", 499, "InsertHistoryCell", "(", "sender.send(AppEvent::InsertHistoryCell(Box::new(tool.clone())));");
  ("src/app/tests/view_routing_tests.rs", 535, "RefreshStatusLineWorkspaceHeadline", ";", "use AppEvent::RefreshStatusLineWorkspaceHeadline;");
  ("src/app/tests/view_routing_tests.rs", 548, "FetchModels", "{", "let [AppEvent::FetchModels { request_id }] = fetch.as_slice() else {");
  ("src/app/tests/view_routing_tests.rs", 553, "FetchModels", "{", "sender.send(AppEvent::FetchModels { request_id: stale });");
  ("src/app/tests/view_routing_tests.rs", 555, "ModelsLoaded", "{", "sender.send(AppEvent::ModelsLoaded {");
  ("src/app/tests/view_routing_tests.rs", 559, "ApiKeyCompatModelsLoaded", "{", "sender.send(AppEvent::ApiKeyCompatModelsLoaded {");
  ("src/app/tests/view_routing_tests.rs", 578, "NewSession", "{", "sender.send(AppEvent::NewSession { name: None });");
  ("src/app/tests/view_routing_tests.rs", 586, "InstalledConnectorMentionsLoaded", "{", "sender.send(AppEvent::InstalledConnectorMentionsLoaded {");
  ("src/app/tests/view_routing_tests.rs", 599, "FetchModels", "{", "AppEvent::FetchModels { request_id: fetch },");
  ("src/app/tests/view_routing_tests.rs", 600, "ModelsLoaded", "{", "AppEvent::ModelsLoaded { request_id: loaded, .. },");
  ("src/app/tests/view_routing_tests.rs", 601, "ApiKeyCompatModelsLoaded", "{", "AppEvent::ApiKeyCompatModelsLoaded { request_id: checked, .. },");
  ("src/app/tests/view_routing_tests.rs", 602, "CodexOp", "(", "AppEvent::CodexOp(AppCommand::ListSkills { cwd, force_reload: true }),");
  ("src/app/tests/view_routing_tests.rs", 604, "InstalledConnectorMentionsLoaded", "{", "AppEvent::InstalledConnectorMentionsLoaded { generation, .. },");
  ("src/app/tests/view_routing_tests.rs", 665, "RefreshCloudPluginPicker", ")", "first_sender.send(AppEvent::RefreshCloudPluginPicker);");
  ("src/app/tests/view_routing_tests.rs", 668, "RefreshPluginMentions", ")", "first_sender.send(AppEvent::RefreshPluginMentions);");
  ("src/app/tests/view_routing_tests.rs", 706, "CloudAccountAccessLost", "{", "assert_matches!(event, AppEvent::CloudAccountAccessLost { backend } if backend == owner);");
  ("src/app/tests/view_routing_tests.rs", 713, "RefreshCloudPluginPicker", ")", "first_sender.send(AppEvent::RefreshCloudPluginPicker);");
  ("src/app/tests/view_routing_tests.rs", 714, "RefreshCloudPluginPicker", ")", "first_sender.send(AppEvent::RefreshCloudPluginPicker);");
  ("src/app/tests/view_routing_tests.rs", 715, "RefreshCloudPluginPicker", ")", "second_sender.send(AppEvent::RefreshCloudPluginPicker);");
  ("src/app/tests/view_routing_tests.rs", 720, "PluginMentionsLoaded", "{", "AppEvent::PluginMentionsLoaded { .. } | AppEvent::RefreshCloudPluginPicker");
  ("src/app/tests/view_routing_tests.rs", 720, "RefreshCloudPluginPicker", "", "AppEvent::PluginMentionsLoaded { .. } | AppEvent::RefreshCloudPluginPicker");
  ("src/app/tests/view_routing_tests.rs", 726, "PluginMentionsLoaded", "{", "AppEvent::PluginMentionsLoaded {");
  ("src/app/tests/view_routing_tests.rs", 730, "RefreshCloudPluginPicker", "", "AppEvent::RefreshCloudPluginPicker");
  ("src/app/tests/view_routing_tests.rs", 750, "FetchMcpInventory", "{", "sender.send(AppEvent::FetchMcpInventory { detail, thread_id });");
  ("src/app/tests/view_routing_tests.rs", 753, "McpInventoryLoaded", "{", "sender.send(AppEvent::McpInventoryLoaded {");
  ("src/app/tests/view_routing_tests.rs", 761, "FetchPluginsList", "{", "sender.send(AppEvent::FetchPluginsList { cwd: cwd.clone() });");
  ("src/app/tests/view_routing_tests.rs", 762, "PluginsLoaded", "{", "sender.send(AppEvent::PluginsLoaded {");
  ("src/app/tests/view_routing_tests.rs", 767, "PluginRemoteSectionsLoaded", "{", "sender.send(AppEvent::PluginRemoteSectionsLoaded {");
  ("src/app/tests/view_routing_tests.rs", 777, "FetchMcpInventory", "{", "AppEvent::FetchMcpInventory { detail: ToolsAndAuthOnly, thread_id: a },");
  ("src/app/tests/view_routing_tests.rs", 778, "FetchMcpInventory", "{", "AppEvent::FetchMcpInventory { detail: Full, thread_id: b },");
  ("src/app/tests/view_routing_tests.rs", 779, "McpInventoryLoaded", "{", "AppEvent::McpInventoryLoaded { detail: Full, thread_id: c, .. },");
  ("src/app/tests/view_routing_tests.rs", 780, "McpInventoryLoaded", "{", "AppEvent::McpInventoryLoaded { detail: ToolsAndAuthOnly, thread_id: d, .. },");
  ("src/app/tests/view_routing_tests.rs", 781, "FetchPluginsList", "{", "AppEvent::FetchPluginsList { .. },");
  ("src/app/tests/view_routing_tests.rs", 782, "PluginsLoaded", "{", "AppEvent::PluginsLoaded { result: Err(_), .. },");
  ("src/app/tests/view_routing_tests.rs", 783, "PluginRemoteSectionsLoaded", "{", "AppEvent::PluginRemoteSectionsLoaded { .. },");
  ("src/app/tests/view_routing_tests.rs", 817, "CloudAccountLoginChecked", "{", "assert_matches!(event, AppEvent::CloudAccountLoginChecked { .. });");
  ("src/app/tests/view_routing_tests.rs", 850, "CloudAccountSkillsLoaded", "{", "let loaded = |request_id, name: &str| AppEvent::CloudAccountSkillsLoaded {");
  ("src/app/tests/view_routing_tests.rs", 877, "RefreshCloudSkillPicker", ")", ".filter(|event| matches!(event, AppEvent::RefreshCloudSkillPicker))");
  ("src/app/tests/view_routing_tests.rs", 912, "CloudAccountSkillsLoaded", "{", "Some(AppEvent::CloudAccountSkillsLoaded { request_id, .. }) if request_id == background);");
  ("src/app/tests/view_routing_tests.rs", 1011, "FollowTranscript", ")", "sender.send(AppEvent::FollowTranscript);");
  ("src/app/tests/view_routing_tests.rs", 1012, "ThreadViewEvent", "{", "assert_matches!(app.accept_backend_completion(events.try_recv()?), Some(AppEvent::ThreadViewEvent { view_id, .. }) if &view_id == widget.view_id());");
  ("src/app/tests/view_routing_tests.rs", 1014, "FollowTranscript", ")", "release.send(AppEvent::FollowTranscript).unwrap();");
  ("src/app/tests/view_routing_tests.rs", 1068, "PluginsLoaded", "{", "let late_list = AppEvent::PluginsLoaded {");
  ("src/app/tests/view_routing_tests.rs", 1082, "AccountEmailLoaded", "{", "let identity = AppEvent::AccountEmailLoaded {");
  ("src/app/tests/view_routing_tests.rs", 1124, "PluginMentionsLoaded", "{", "sender.send(AppEvent::PluginMentionsLoaded {");
  ("src/app/tests/view_routing_tests.rs", 1138, "FetchInstalledConnectorMentions", "{", "Some(AppEvent::FetchInstalledConnectorMentions { force_refresh: true, generation: active }) if active == generation);");
  ("src/app/tests/view_routing_tests.rs", 1140, "PluginMentionsLoaded", "{", "Some(AppEvent::PluginMentionsLoaded { generation: active, .. }) if *active == generation);");
  ("src/app/tests/view_routing_tests.rs", 1180, "ClearUi", "{", "Box::pin(app.handle_event(&mut tui, &mut server, AppEvent::ClearUi { name: None })).await?;");
  ("src/app/tests/view_routing_tests.rs", 1218, "CodexOp", "(", "if let Some(AppEvent::CodexOp(AppCommand::UserTurn {");
  ("src/app/tests/view_routing_tests.rs", 1276, "ThreadViewEvent", "{", "if let AppEvent::ThreadViewEvent { view_id, event } = event");
  ("src/app/tests/view_routing_tests.rs", 1277, "StartSide", "{", "&& let AppEvent::StartSide {");
  ("src/app/tests/view_routing_tests.rs", 1311, "InsertRecoveredHistoryCell", "{", "sender.send(AppEvent::InsertRecoveredHistoryCell {");
  ("src/app/tests/view_routing_tests.rs", 1440, "LookupMessageHistoryEntry", "{", "let entry = AppEvent::LookupMessageHistoryEntry {");
  ("src/app/tests/view_routing_tests.rs", 1445, "LookupMessageHistoryBatch", "{", "let batch = AppEvent::LookupMessageHistoryBatch {");
  ("src/app/tests/view_routing_tests.rs", 1450, "LookupMessageHistoryEntry", "{", "assert_matches!(route(entry), Some(AppEvent::LookupMessageHistoryEntry {thread_id, ..}) if thread_id == id);");
  ("src/app/tests/view_routing_tests.rs", 1451, "LookupMessageHistoryBatch", "{", "assert_matches!(route(batch), Some(AppEvent::LookupMessageHistoryBatch {thread_id, ..}) if thread_id == id);");
  ("src/app/tests/view_routing_tests.rs", 1452, "SubmitThreadOp", "{", "let interrupt = AppEvent::SubmitThreadOp {");
  ("src/app/tests/view_routing_tests.rs", 1631, "CodexOp", "(", "Some(AppEvent::CodexOp(AppCommand::UserTurn { .. })) => submissions += 1,");
  ("src/app/tests/view_routing_tests.rs", 1667, "SettingsSelectionClosed", ")", "let closed = |event: &AppEvent| matches!(event, AppEvent::SettingsSelectionClosed);");
  ("src/app/tests/view_routing_tests.rs", 1674, "SettingsSelectionClosed", ")", "&& matches!(event, AppEvent::SettingsSelectionClosed)");
  ("src/app/tests/view_routing_tests.rs", 1683, "SettingsSelectionSettled", ")", "let settled = |event: &AppEvent| matches!(event, AppEvent::SettingsSelectionSettled);");
  ("src/app/tests/view_routing_tests.rs", 1744, "FetchPermissionProfiles", "{", "if let Some(AppEvent::FetchPermissionProfiles { request_id, .. }) =");
  ("src/app/tests/view_routing_tests.rs", 1753, "PermissionProfilesLoaded", "{", "sender.send(AppEvent::PermissionProfilesLoaded {");
  ("src/app/tests/view_routing_tests.rs", 1757, "PermissionProfilesLoaded", "{", "sender.send(AppEvent::PermissionProfilesLoaded {");
  ("src/app/tests/view_routing_tests.rs", 1766, "PermissionProfilesLoaded", "{", "[AppEvent::PermissionProfilesLoaded { .. }]");
  ("src/app/tests/view_routing_tests.rs", 1787, "CodexOp", "(", "sender.send(AppEvent::CodexOp(AppCommand::Compact));");
  ("src/app/tests/view_routing_tests.rs", 1788, "CodexOp", "(", "sender.send(AppEvent::CodexOp(AppCommand::list_skills(");
  ("src/app/tests/view_routing_tests.rs", 1800, "ApplyPermissionShortcut", "{", "Some(event @ AppEvent::ApplyPermissionShortcut { .. }) => {");
  ("src/app/tests/view_routing_tests.rs", 1804, "SelectPermissionProfile", "(", "Some(AppEvent::SelectPermissionProfile(profile)) => actions.push(profile.profile_id),");
  ("src/app/tests/view_routing_tests.rs", 1805, "CodexOp", "(", "Some(AppEvent::CodexOp(AppCommand::Compact)) => actions.push(\"compact\".into()),");
  ("src/app/tests/view_routing_tests.rs", 1806, "CodexOp", "(", "Some(AppEvent::CodexOp(AppCommand::ListSkills { .. })) => actions.push(\"skills\".into()),");
  ("src/app/tests/view_routing_tests.rs", 1818, "ApplyPermissionShortcut", "{", "if matches!(next, Some(AppEvent::ApplyPermissionShortcut { .. })) {");
  ("src/app/tests/view_routing_tests.rs", 1846, "LookupMessageHistoryEntry", "{", "AppEvent::LookupMessageHistoryEntry { offset, log_id, .. } => {");
  ("src/app/tests/view_routing_tests.rs", 2031, "InsertHistoryCell", "(", ".scope_event(AppEvent::InsertHistoryCell(Box::new(image)));");
  ("src/app/tests/voice_merge_tests.rs", 319, "RealtimeCallCreated", "{", "AppEvent::RealtimeCallCreated {");
  ("src/app/tests/voice_merge_tests.rs", 330, "RealtimeWebrtcConnected", "{", "AppEvent::RealtimeWebrtcConnected {");
  ("src/app/tests/voice_merge_tests.rs", 383, "CodexOp", "(", "app.handle_event(&mut tui, &mut server, AppEvent::CodexOp(op)).await?;");
  ("src/app/tests.rs", 431, "ResumeSessionByIdOrName", "(", "AppEvent::ResumeSessionByIdOrName(label.clone()),");
  ("src/app/tests.rs", 435, "InsertHistoryCell", "(", "if let AppEvent::InsertHistoryCell(cell) = event {");
  ("src/app/tests.rs", 601, "CyberModelAutoReviewNotice", ",", "AppEvent::CyberModelAutoReviewNotice,");
  ("src/app/tests.rs", 606, "InsertHistoryCell", "(", "Ok(AppEvent::InsertHistoryCell(cell)) => cell,");
  ("src/app/tests.rs", 653, "InsertHistoryCell", "(", "Ok(AppEvent::InsertHistoryCell(cell)) => cell,");
  ("src/app/tests.rs", 786, "SubmitThreadOp", "{", "AppEvent::SubmitThreadOp { thread_id, op } => Some((thread_id, op)),");
  ("src/app/tests.rs", 861, "SubmitThreadOp", "{", "!matches!(app_event, AppEvent::SubmitThreadOp { .. }),");
  ("src/app/tests.rs", 968, "InsertHistoryCell", "(", "AppEvent::InsertHistoryCell(cell) => {");
  ("src/app/tests.rs", 973, "SubmitThreadOp", "{", "AppEvent::SubmitThreadOp {");
  ("src/app/tests.rs", 980, "CodexOp", "(", "AppEvent::CodexOp(Op::UserTurn { items, .. }) => {");
  ("src/app/tests.rs", 1129, "ThreadHistoryEntryResponse", "{", "let AppEvent::ThreadHistoryEntryResponse {");
  ("src/app/tests.rs", 1152, "ThreadHistoryEntryResponse", "{", "let AppEvent::ThreadHistoryEntryResponse {");
  ("src/app/tests.rs", 1379, "InsertHistoryCell", "(", "if let AppEvent::InsertHistoryCell(cell) = event {");
  ("src/app/tests.rs", 2502, "InsertHistoryCell", "(", "if let AppEvent::InsertHistoryCell(cell) = event {");
  ("src/app/tests.rs", 2689, "SelectAgentThread", "(", "Ok(AppEvent::SelectAgentThread(selected_thread_id)) if selected_thread_id == thread_id");
  ("src/app/tests.rs", 2988, "InsertHistoryCell", "(", "if let AppEvent::InsertHistoryCell(cell) = event {");
  ("src/app/tests.rs", 3026, "InsertHistoryCell", "(", "if let AppEvent::InsertHistoryCell(cell) = event {");
  ("src/app/tests.rs", 3075, "CodexOp", "(", ".any(|event| matches!(event, AppEvent::CodexOp(Op::UserTurn { .. })))");
  ("src/app/tests.rs", 3090, "CodexOp", "(", ".any(|event| matches!(event, AppEvent::CodexOp(Op::UserTurn { .. })))");
  ("src/app/tests.rs", 3119, "CodexOp", "(", ".any(|event| matches!(event, AppEvent::CodexOp(Op::UserTurn { .. })))");
  ("src/app/tests.rs", 3418, "SavedSideChatsLoaded", "{", "let empty = AppEvent::SavedSideChatsLoaded {");
  ("src/app/tests.rs", 3429, "SavedSideChatsLoaded", "{", "let failure = |request, message: &str| AppEvent::SavedSideChatsLoaded {");
  ("src/app/tests.rs", 3619, "SavedChatPrepared", "{", "if matches!(&event, AppEvent::SavedChatPrepared { .. }) {");
  ("src/app/tests.rs", 3662, "ForkCurrentSession", "{", "AppEvent::ForkCurrentSession { name: None }");
  ("src/app/tests.rs", 3679, "SavedChatReleased", "{", "matches!(released, AppEvent::SavedChatReleased { target, .. } if target.child == child)");
  ("src/app/tests.rs", 3786, "RenameAgentsOverviewThread", "{", "let edit = AppEvent::RenameAgentsOverviewThread {");
  ("src/app/tests.rs", 3964, "SideChatRemovalFinished", "{", "let finished = matches!(&event, AppEvent::SideChatRemovalFinished { target, .. } if *target == child);");
  ("src/app/tests.rs", 4027, "InsertHistoryCell", "(", "AppEvent::InsertHistoryCell(cell) => {");
  ("src/app/tests.rs", 4173, "SideCreated", "{", "let created = matches!(event, AppEvent::SideCreated { .. });");
  ("src/app/tests.rs", 4195, "CodexOp", "(", "AppEvent::CodexOp(AppCommand::UserTurn { .. })");
  ("src/app/tests.rs", 4319, "StartSide", "{", "app.app_event_tx.send(AppEvent::StartSide {");
  ("src/app/tests.rs", 5313, "FeedbackSubmitted", "{", "app.app_event_tx.send(AppEvent::FeedbackSubmitted {");
  ("src/app/tests.rs", 6211, "SettingsSelectionSettled", ")", "app.handle_event(&mut tui, &mut server, AppEvent::SettingsSelectionSettled)");
  ("src/app/tests.rs", 6278, "CodexOp", "(", "Ok(AppEvent::CodexOp(op)) => op,");
  ("src/app/tests.rs", 6297, "InsertHistoryCell", "(", "Ok(AppEvent::InsertHistoryCell(cell)) => cell,");
  ("src/app/tests.rs", 6394, "InsertHistoryCell", "(", "Ok(AppEvent::InsertHistoryCell(cell)) => cell,");
  ("src/app/tests.rs", 6487, "InsertHistoryCell", "(", "Ok(AppEvent::InsertHistoryCell(cell)) => cell,");
  ("src/app/tests.rs", 6654, "SelectAgentThread", "(", "Ok(AppEvent::SelectAgentThread(selected_thread_id)) if selected_thread_id == thread_id");
  ("src/app/tests.rs", 6868, "InsertHistoryCell", "(", "if let AppEvent::InsertHistoryCell(cell) = event {");
  ("src/app/tests.rs", 7140, "InsertHistoryCell", "(", "Ok(AppEvent::InsertHistoryCell(cell)) => cell,");
  ("src/app/tests.rs", 7405, "SubmitThreadOp", "{", "Ok(AppEvent::SubmitThreadOp {");
  ("src/app/tests.rs", 8336, "InsertHistoryCell", "(", "if let AppEvent::InsertHistoryCell(cell) = event {");
  ("src/app/tests.rs", 8430, "InsertHistoryCell", "(", "if let AppEvent::InsertHistoryCell(cell) = event {");
  ("src/app/tests.rs", 8535, "InsertHistoryCell", "(", "if let AppEvent::InsertHistoryCell(cell) = event {");
  ("src/app/tests.rs", 10073, "ClearUi", "{", "AppEvent::ClearUi { .. }");
  ("src/app/tests.rs", 10074, "ImplementPlanInFreshSession", "{", "| AppEvent::ImplementPlanInFreshSession { .. }");
  ("src/app/tests.rs", 10075, "InsertHistoryCell", "(", "| AppEvent::InsertHistoryCell(_)");
  ("src/app/tests.rs", 10076, "ConsolidateAgentMessage", "{", "| AppEvent::ConsolidateAgentMessage { .. }");
  ("src/app/tests.rs", 10772, "InsertHistoryCell", "(", "if let AppEvent::InsertHistoryCell(cell) = event {");
  ("src/app/tests.rs", 10787, "InsertHistoryCell", "(", "AppEvent::InsertHistoryCell(cell) => Some(cell),");
  ("src/app/tests.rs", 11068, "RevertSessionForPromptEdit", "{", ".find(|event| matches!(event, AppEvent::RevertSessionForPromptEdit { .. }))");
  ("src/app/tests.rs", 11072, "RevertSessionForPromptEdit", "{", "AppEvent::RevertSessionForPromptEdit {");
  ("src/app/tests.rs", 11103, "InsertHistoryCell", "(", "Ok(AppEvent::InsertHistoryCell(cell)) => cell,");
  ("src/app/tests.rs", 11146, "InsertHistoryCell", "(", "Ok(AppEvent::InsertHistoryCell(cell)) => cell,");
  ("src/app/tests.rs", 11192, "InsertHistoryCell", "(", "Ok(AppEvent::InsertHistoryCell(cell)) => cell,");
  ("src/app/tests.rs", 11238, "InsertHistoryCell", "(", "Ok(AppEvent::InsertHistoryCell(cell)) => cell,");
  ("src/app/tests.rs", 11885, "InsertHistoryCell", "(", "if let AppEvent::InsertHistoryCell(cell) = event {");
  ("src/app/tests.rs", 11954, "UpdateModel", "(", "AppEvent::UpdateModel(\"gpt-5.4\".into()),");
  ("src/app/tests.rs", 11975, "RevertSessionForPromptEdit", "{", "AppEvent::RevertSessionForPromptEdit {");
  ("src/app/tests.rs", 11995, "RevertSessionForPromptEdit", "{", "let selection = AppEvent::RevertSessionForPromptEdit {");
  ("src/app/tests.rs", 12026, "InsertHistoryCell", "(", "AppEvent::InsertHistoryCell(cell) => app.transcript_cells.push(Arc::from(cell)),");
  ("src/app/tests.rs", 12027, "FinishPromptRevert", "{", "event @ AppEvent::FinishPromptRevert { .. } => {");
  ("src/app/tests.rs", 12118, "RevertSessionForPromptEdit", "{", "AppEvent::RevertSessionForPromptEdit {");
  ("src/app/tests.rs", 12128, "FinishPromptRevert", "{", "if matches!(event, AppEvent::FinishPromptRevert { .. }) {");
  ("src/app/tests.rs", 12159, "OlderThreadHistoryLoaded", "{", "if let AppEvent::OlderThreadHistoryLoaded { .. } = event {");
  ("src/app/tests.rs", 12258, "InsertHistoryCell", "(", "if let AppEvent::InsertHistoryCell(cell) = event {");
  ("src/app/tests.rs", 12349, "InsertHistoryCell", "(", "if let AppEvent::InsertHistoryCell(cell) = event {");
  ("src/app/tests.rs", 12755, "ApplyAdvancedReasoning", "{", "AppEvent::ApplyAdvancedReasoning {");
  ("src/app/tests.rs", 12775, "UpdateModel", "(", "AppEvent::UpdateModel(\"gpt-5.5\".to_string()),");
  ("src/app/tests.rs", 12792, "OpenPermissionsPopup", ")", ".find(|event| matches!(event, AppEvent::OpenPermissionsPopup))");
  ("src/app/tests.rs", 12897, "SelectSessionModel", "{", "AppEvent::SelectSessionModel {");
  ("src/app/tests.rs", 12920, "ApplyAdvancedReasoning", "{", "AppEvent::ApplyAdvancedReasoning {");
  ("src/app/tests.rs", 12931, "UpdateModel", "(", "AppEvent::UpdateModel(model_name.clone()),");
  ("src/app/tests.rs", 12938, "UpdateReasoningEffort", "(", "AppEvent::UpdateReasoningEffort(Some(effort.clone())),");
  ("src/app/tests.rs", 13068, "UpdateModel", "(", "AppEvent::UpdateModel(\"gpt-5.5\".to_string()),");
  ("src/app/tests.rs", 13084, "CyberModelAutoReviewNotice", ")", ".all(|event| !matches!(event, AppEvent::CyberModelAutoReviewNotice))");
  ("src/app/tests.rs", 13393, "InsertHistoryCell", "(", "Ok(AppEvent::InsertHistoryCell(cell)) => cell,");
  ("src/app/thread_goal_actions.rs", 363, "SetThreadGoalDraft", "{", "tx.send(AppEvent::SetThreadGoalDraft {");
  ("src/app/thread_links.rs", 139, "ResumeQueuedInput", "(", "let release = AppEvent::ResumeQueuedInput(widget.pause_input_for_resume_handoff());");
  ("src/app/thread_rename.rs", 104, "ThreadNameSaved", "{", "tx.send(AppEvent::ThreadNameSaved { key, saved });");
  ("src/app/thread_routing.rs", 789, "ThreadHistoryEntryResponse", "{", "AppEvent::ThreadHistoryEntryResponse {");
  ("src/app/thread_routing.rs", 843, "ThreadHistoryEntryResponse", "{", "AppEvent::ThreadHistoryEntryResponse { thread_id, event }");
  ("src/app/thread_routing.rs", 928, "ThreadInterruptFailed", "(", "app_event_tx.send(AppEvent::ThreadInterruptFailed(failure));");
  ("src/app/thread_routing.rs", 1032, "RealtimeCallCreated", "{", "tx.send(AppEvent::RealtimeCallCreated {");
  ("src/app/thread_routing.rs", 1053, "CloudRealtimeStopFailed", "{", "Some(AppEvent::CloudRealtimeStopFailed {");
  ("src/app/thread_routing.rs", 1222, "InsertHistoryCell", "(", ".send(AppEvent::InsertHistoryCell(cell));");
  ("src/app/thread_routing.rs", 1571, "SettingsSelectionSettled", ")", ".send(AppEvent::SettingsSelectionSettled);");
  ("src/app/thread_routing.rs", 1918, "RestoreBackgroundTerminals", "(", ".send(AppEvent::RestoreBackgroundTerminals(thread_id));");
  ("src/app/thread_routing.rs", 1942, "BeginInitialHistoryReplayBuffer", ")", ".send(AppEvent::BeginInitialHistoryReplayBuffer);");
  ("src/app/thread_routing.rs", 1959, "EndInitialHistoryReplayBuffer", ")", ".send(AppEvent::EndInitialHistoryReplayBuffer);");
  ("src/app/thread_routing.rs", 1961, "RestoreBackgroundTerminals", "(", ".send(AppEvent::RestoreBackgroundTerminals(thread_id));");
  ("src/app/thread_routing.rs", 2168, "BeginThreadSwitchHistoryReplayBuffer", ")", ".send(AppEvent::BeginThreadSwitchHistoryReplayBuffer);");
  ("src/app/thread_routing.rs", 2273, "EndInitialHistoryReplayBuffer", ")", ".send(AppEvent::EndInitialHistoryReplayBuffer);");
  ("src/app/thread_routing.rs", 2345, "InsertHistoryCell", "(", "widget_event_tx.send(AppEvent::InsertHistoryCell(Box::new(");
  ("src/app/thread_settings.rs", 74, "CyberModelAutoReviewNotice", ")", "self.app_event_tx.send(AppEvent::CyberModelAutoReviewNotice);");
  ("src/app/thread_title.rs", 155, "GeneratedThreadTitle", "{", "event_sender.send(AppEvent::GeneratedThreadTitle {");
  ("src/app/thread_title.rs", 213, "ThreadTitleStarted", "{", "event_sender.send(AppEvent::ThreadTitleStarted {");
  ("src/app/thread_title.rs", 327, "GeneratedThreadTitle", "{", "event_sender.send(AppEvent::GeneratedThreadTitle {");
  ("src/app/thread_title_tests.rs", 188, "GeneratedThreadTitle", "{", "if matches!(&event, AppEvent::GeneratedThreadTitle { .. }) {");
  ("src/app/thread_title_tests.rs", 268, "GeneratedThreadTitle", "{", "AppEvent::GeneratedThreadTitle {");
  ("src/app/thread_title_tests.rs", 568, "ThreadTitleStarted", "{", "if let AppEvent::ThreadTitleStarted { result, .. } = event.as_ref() {");
  ("src/app/thread_title_tests.rs", 572, "GeneratedThreadTitle", "{", "generated |= matches!(event.as_ref(), AppEvent::GeneratedThreadTitle { .. });");
  ("src/app/thread_title_tests.rs", 597, "CodexOp", "(", "AppEvent::CodexOp(AppCommand::set_thread_name(name))");
  ("src/app/thread_title_tests.rs", 600, "RenameAgentsOverviewThread", "{", "AppEvent::RenameAgentsOverviewThread { thread_id, name }");
  ("src/app/thread_title_tests.rs", 781, "GeneratedThreadTitle", "{", "AppEvent::GeneratedThreadTitle {");
  ("src/app/thread_title_tests.rs", 1161, "GeneratedThreadTitle", "{", "AppEvent::GeneratedThreadTitle {");
  ("src/app/thread_view_lifecycle.rs", 229, "ResetTranscriptForThreadSwitchPreservingScreen", "", "AppEvent::ResetTranscriptForThreadSwitchPreservingScreen");
  ("src/app/thread_view_lifecycle.rs", 231, "ResetTranscriptForThreadSwitch", "", "AppEvent::ResetTranscriptForThreadSwitch");
  ("src/app/thread_view_lifecycle.rs", 235, "RestoreBackgroundTerminals", "(", ".send(AppEvent::RestoreBackgroundTerminals(thread_id));");
  ("src/app/thread_view_lifecycle.rs", 249, "ThreadReplayFinished", "(", ".send(AppEvent::ThreadReplayFinished(thread_id));");
  ("src/app/transcript_export_tests.rs", 33, "InsertHistoryCell", "(", "AppEvent::InsertHistoryCell(cell) => Some(Arc::from(cell)),");
  ("src/app/tui_mode_picker_tests.rs", 33, "FullscreenTranscriptSelected", "{", "AppEvent::FullscreenTranscriptSelected { .. }");
  ("src/app/tui_mode_picker_tests.rs", 41, "FullscreenTranscriptSelected", "{", "if let AppEvent::FullscreenTranscriptSelected { enabled } = event {");
  ("src/app/tui_mode_picker_tests.rs", 111, "InsertHistoryCell", "(", "if let AppEvent::InsertHistoryCell(cell) = event {");
  ("src/app/turn_tips.rs", 109, "TurnTipReady", "{", "return Some(AppEvent::TurnTipReady {");
  ("src/app/turn_tips_tests.rs", 249, "InsertHistoryCell", "(", "AppEvent::InsertHistoryCell(cell) => {");
  ("src/app/turn_tips_tests.rs", 253, "TurnTipReady", "{", "AppEvent::TurnTipReady { thread_id, turn_id } => {");
  ("src/app/turn_tips_tests.rs", 639, "InsertHistoryCell", "(", "AppEvent::InsertHistoryCell(cell) => {");
  ("src/app/turn_tips_tests.rs", 642, "ConsolidateAgentMessage", "{", "AppEvent::ConsolidateAgentMessage { .. } => {");
  ("src/app/user_verification.rs", 88, "UserVerificationFinished", "{", "app_event_tx.send(AppEvent::UserVerificationFinished {");
  ("src/app/user_verification_tests.rs", 243, "UserVerificationApproved", "{", "AppEvent::UserVerificationApproved {");
  ("src/app/user_verification_tests.rs", 259, "SubmitThreadOp", "{", "let AppEvent::SubmitThreadOp { thread_id, op } =");
  ("src/app/user_verification_tests.rs", 293, "UserVerificationFinished", "{", "AppEvent::UserVerificationFinished { .. }");
  ("src/app/user_verification_tests.rs", 301, "SubmitThreadOp", "{", "let AppEvent::SubmitThreadOp { thread_id, op } = event_rx.try_recv()? else {");
  ("src/app/user_verification_tests.rs", 367, "InsertHistoryCell", "(", "let AppEvent::InsertHistoryCell(cell) = event_rx.recv().await.expect(\"warning history\")");
  ("src/app/view_history.rs", 172, "ConsolidateAgentMessage", "{", "AppEvent::ConsolidateAgentMessage {");
  ("src/app/view_history.rs", 202, "ConsolidateProposedPlan", "(", "AppEvent::ConsolidateProposedPlan(plan) => {");
  ("src/app/view_history.rs", 230, "DiscardCloudFragment", "{", "AppEvent::DiscardCloudFragment {");
  ("src/app/view_history.rs", 281, "CorrectFlushedAgentMessage", "{", "AppEvent::CorrectFlushedAgentMessage {");
  ("src/app/view_routing.rs", 130, "FollowTranscript", ")", ".send(AppEvent::FollowTranscript);");
  ("src/app/view_routing.rs", 141, "ThreadViewEvent", "{", "let AppEvent::ThreadViewEvent { view_id, mut event } = event else {");
  ("src/app/view_routing.rs", 145, "CodexOp", "(", "if let AppEvent::CodexOp(AppCommand::UserTurn {");
  ("src/app/view_routing.rs", 160, "AppendMessageHistoryEntry", "{", "AppEvent::AppendMessageHistoryEntry { .. }");
  ("src/app/view_routing.rs", 161, "LookupMessageHistoryEntry", "{", "| AppEvent::LookupMessageHistoryEntry { .. }");
  ("src/app/view_routing.rs", 162, "LookupMessageHistoryBatch", "{", "| AppEvent::LookupMessageHistoryBatch { .. }");
  ("src/app/view_routing.rs", 163, "Dot", "(", "| AppEvent::Dot(crate::dot::Event::Send { .. })");
  ("src/app/view_routing.rs", 181, "InsertHistoryCell", "(", "if let AppEvent::InsertHistoryCell(cell) = &mut *event {");
  ("src/app/view_routing.rs", 215, "ResumeQueuedInput", "(", ".push_back(AppEvent::ResumeQueuedInput(hold));");
  ("src/app/view_routing.rs", 248, "SubmitThreadOp", "{", "AppEvent::SubmitThreadOp { .. }");
  ("src/app/view_routing.rs", 249, "UserVerificationApproved", "{", "| AppEvent::UserVerificationApproved { .. }");
  ("src/app/view_routing.rs", 250, "RealtimeCallCreated", "{", "| AppEvent::RealtimeCallCreated { .. }");
  ("src/app/view_routing.rs", 259, "InsertHistoryCell", "(", "AppEvent::InsertHistoryCell(cell) => self.insert_history_cell(&mut output, cell),");
  ("src/app/view_routing.rs", 260, "CommitRealtimeTranscriptHistory", "=", "AppEvent::CommitRealtimeTranscriptHistory => {");
  ("src/app/view_routing.rs", 265, "InsertRecoveredHistoryCell", "{", "AppEvent::InsertRecoveredHistoryCell { cell, order } => {");
  ("src/app/view_routing.rs", 268, "CompleteBackgroundCommand", "(", "AppEvent::CompleteBackgroundCommand(cell) => {");
  ("src/app/view_routing.rs", 271, "McpServerNamesLoaded", "{", "AppEvent::McpServerNamesLoaded { request_id, names } => {");
  ("src/app/view_routing.rs", 274, "FetchMcpServerNames", "{", "AppEvent::FetchMcpServerNames { request_id, .. } => {");
  ("src/app/view_routing.rs", 278, "ConsolidateAgentMessage", "{", "AppEvent::ConsolidateAgentMessage { .. }");
  ("src/app/view_routing.rs", 279, "ConsolidateProposedPlan", "(", "| AppEvent::ConsolidateProposedPlan(_)");
  ("src/app/view_routing.rs", 280, "DiscardCloudFragment", "{", "| AppEvent::DiscardCloudFragment { .. }");
  ("src/app/view_routing.rs", 281, "CorrectFlushedAgentMessage", "{", "| AppEvent::CorrectFlushedAgentMessage { .. } => {");
  ("src/app/view_routing.rs", 289, "StartCommitAnimation", "=", "AppEvent::StartCommitAnimation => self");
  ("src/app/view_routing.rs", 292, "StopCommitAnimation", "=", "AppEvent::StopCommitAnimation => self.commit_animation = None,");
  ("src/app/view_routing.rs", 293, "FollowTranscript", "=", "AppEvent::FollowTranscript => self.transcript_view.jump_to_latest(),");
  ("src/app/view_routing.rs", 294, "StatusLineBranchUpdated", "{", "AppEvent::StatusLineBranchUpdated { cwd, branch } => {");
  ("src/app/view_routing.rs", 297, "StatusLineGitSummaryUpdated", "{", "AppEvent::StatusLineGitSummaryUpdated { task, summary } => {");
  ]

let count_variant variant =
  List.fold_left
    (fun acc (_, _, v, _, _) ->
      if v = variant then acc + 1 else acc)
    0 embodied_entries

let count_form form =
  List.fold_left
    (fun acc (_, _, _, head, _) ->
      if form_of_head head = form then acc + 1 else acc)
    0 embodied_entries

let distinct_files =
  List.sort_uniq String.compare
    (List.map (fun (path, _, _, _, _) -> path)
       embodied_entries)

(* Production deviations fixed this round, pinned below.
   Both are OCaml String.trim (ASCII whitespace only)
   where upstream uses Rust str::trim (Unicode
   White_Space), now via
   Codex_markdown_table_render.trim_whitespace:
   Codex_guardian_transcript.permission_request_summary
   against chatwidget/tool_requests.rs (line 41,
   reason.map(str::trim) filtered non-empty): an
   NBSP/ideographic-space-only reason was kept and
   appended after the subject, and Unicode padding
   survived in the stored reason.
   Codex_interactive_session /rename handling against
   chatwidget/slash_dispatch.rs (lines 949, 1104,
   trimmed = args.trim(), Rename only when non-empty):
   NBSP-only rename args were accepted as a thread name
   instead of falling through to the empty-args
   dispatch, and Unicode padding survived in the name.
   Working spinner, approval overlay and bottom-pane
   semantics untouched.  Negative probes pin the
   guardian summary directly and the shared trim
   predicate behind the rename guard. *)
let unicode_trim_pin =
  let nbsp = "\xc2\xa0" in
  let ideo = "\xe3\x80\x80" in
  let module G = Codex_guardian_transcript in
  let module T = Codex_markdown_table_render in
  G.permission_request_summary "permission request"
    (Some nbsp)
  = "permission request"
  && G.permission_request_summary "permission request"
       (Some ideo)
     = "permission request"
  && G.permission_request_summary "permission request"
       (Some (nbsp ^ "need write" ^ ideo))
     = "permission request: need write"
  && G.permission_request_summary "permission request" None
     = "permission request"
  && T.trim_whitespace nbsp = ""
  && T.trim_whitespace ideo = ""
  && T.trim_whitespace (nbsp ^ "name" ^ ideo) = "name"

let app_event_mcp_login_tests_view_routing_pin =
  List.length embodied_entries = 700
  && count_form Struct_payload = 383
  && count_form Tuple_payload = 250
  && count_form Unit_or_reference = 67
  && List.length distinct_files = 55
  && count_variant "InsertHistoryCell" = 123
  && (match embodied_entries with
      | (path, line, variant, head, _) :: _ ->
          path = "src/app/tests/mcp_login_tests.rs"
          && line = 315 && variant = "InsertHistoryCell"
          && head = "("
      | [] -> false)
  && (match List.nth embodied_entries 699 with
      | path, line, variant, head, _ ->
          path = "src/app/view_routing.rs" && line = 297
          && variant = "StatusLineGitSummaryUpdated"
          && head = "{"
      | exception _ -> false)
  && List.for_all
       (fun (_, _, variant, _, _) ->
         Codex_app_event.is_variant variant)
       embodied_entries
  && unicode_trim_pin
