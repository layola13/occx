(* AppEvent occurrence semantics surface: fourth embodied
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
   chunk embodies occurrences 2,101..2,800
   (src/app/view_routing.rs:300
   AppEvent::StatusLineWorkspaceHeadlineUpdated ..
   src/chatwidget/tests/composer_submission.rs:694
   AppEvent::InsertHistoryCell; struct-payload
   371, tuple-payload 213, unit/reference 116; most
   frequent InsertHistoryCell 91,
   SubmitThreadOp 40,
   CodexOp 24) across
   116 files, each entry carrying source, line,
   variant, payload-form head character and trimmed
   source line.  Next occurrence:
   src/chatwidget/tests/composer_submission.rs:942
   AppEvent::SubmitThreadOp.
   Embodied 2,800, residual 799 of 3,599.  No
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
  ("src/app/view_routing.rs", 300, "StatusLineWorkspaceHeadlineUpdated", "{", "AppEvent::StatusLineWorkspaceHeadlineUpdated { request_id, result } => {");
  ("src/app/view_routing.rs", 304, "BackgroundTerminalsLoaded", "{", "AppEvent::BackgroundTerminalsLoaded {");
  ("src/app/view_routing.rs", 311, "ThreadUsageLoaded", "{", "AppEvent::ThreadUsageLoaded {");
  ("src/app/view_routing.rs", 319, "ConfiguredPetLoaded", "{", "AppEvent::ConfiguredPetLoaded {");
  ("src/app/view_routing.rs", 329, "FetchModels", "{", "AppEvent::FetchModels { request_id }");
  ("src/app/view_routing.rs", 330, "ModelsLoaded", "{", "| AppEvent::ModelsLoaded { request_id, .. }");
  ("src/app/view_routing.rs", 331, "ApiKeyCompatModelsLoaded", "{", "| AppEvent::ApiKeyCompatModelsLoaded { request_id, .. }");
  ("src/app/view_routing.rs", 336, "FetchInstalledConnectorMentions", "{", "AppEvent::FetchInstalledConnectorMentions { generation, .. }");
  ("src/app/view_routing.rs", 337, "InstalledConnectorMentionsLoaded", "{", "| AppEvent::InstalledConnectorMentionsLoaded { generation, .. }");
  ("src/app/view_routing.rs", 338, "FetchConnectorsList", "{", "| AppEvent::FetchConnectorsList { generation, .. }");
  ("src/app/view_routing.rs", 339, "ConnectorsLoaded", "{", "| AppEvent::ConnectorsLoaded { generation, .. }");
  ("src/app/view_routing.rs", 344, "PluginMentionsLoaded", "{", "AppEvent::PluginMentionsLoaded {");
  ("src/app/view_routing.rs", 353, "FetchPermissionProfiles", "{", "AppEvent::FetchPermissionProfiles { request_id, .. }");
  ("src/app/view_routing.rs", 354, "PermissionProfilesLoaded", "{", "| AppEvent::PermissionProfilesLoaded { request_id, .. }");
  ("src/app/view_routing.rs", 362, "FetchMcpInventory", "{", "AppEvent::FetchMcpInventory { .. }");
  ("src/app/view_routing.rs", 363, "McpInventoryLoaded", "{", "| AppEvent::McpInventoryLoaded { .. }");
  ("src/app/view_routing.rs", 364, "CheckPlugins", "{", "| AppEvent::CheckPlugins { .. }");
  ("src/app/view_routing.rs", 365, "PluginsChecked", "{", "| AppEvent::PluginsChecked { .. }");
  ("src/app/view_routing.rs", 366, "FetchPluginsList", "{", "| AppEvent::FetchPluginsList { .. }");
  ("src/app/view_routing.rs", 367, "PluginsLoaded", "{", "| AppEvent::PluginsLoaded { .. }");
  ("src/app/view_routing.rs", 368, "PluginRemoteSectionsLoaded", "{", "| AppEvent::PluginRemoteSectionsLoaded { .. }");
  ("src/app/view_routing.rs", 369, "OpenPermissionsPopup", "", "| AppEvent::OpenPermissionsPopup");
  ("src/app/view_routing.rs", 370, "OpenApprovalsPopup", "", "| AppEvent::OpenApprovalsPopup");
  ("src/app/view_routing.rs", 371, "SettingsSelectionClosed", "", "| AppEvent::SettingsSelectionClosed");
  ("src/app/view_routing.rs", 372, "SettingsSelectionSettled", "", "| AppEvent::SettingsSelectionSettled");
  ("src/app/view_routing.rs", 373, "FetchPermissionProfiles", "{", "| AppEvent::FetchPermissionProfiles { .. }");
  ("src/app/view_routing.rs", 374, "PermissionProfilesLoaded", "{", "| AppEvent::PermissionProfilesLoaded { .. }");
  ("src/app/view_routing.rs", 375, "SelectPermissionProfile", "(", "| AppEvent::SelectPermissionProfile(_)");
  ("src/app/view_routing.rs", 376, "ApplyPermissionShortcut", "{", "| AppEvent::ApplyPermissionShortcut { .. }");
  ("src/app/view_routing.rs", 377, "ResolvePermissionProfile", "{", "| AppEvent::ResolvePermissionProfile { .. }");
  ("src/app/view_routing.rs", 378, "OpenFullAccessConfirmation", "{", "| AppEvent::OpenFullAccessConfirmation { .. }");
  ("src/app/view_routing.rs", 379, "OpenWindowsSandboxEnablePrompt", "{", "| AppEvent::OpenWindowsSandboxEnablePrompt { .. }");
  ("src/app/view_routing.rs", 380, "OpenWindowsSandboxFallbackPrompt", "{", "| AppEvent::OpenWindowsSandboxFallbackPrompt { .. }");
  ("src/app/view_routing.rs", 381, "BeginWindowsSandboxElevatedSetup", "{", "| AppEvent::BeginWindowsSandboxElevatedSetup { .. }");
  ("src/app/view_routing.rs", 382, "BeginWindowsSandboxLegacySetup", "{", "| AppEvent::BeginWindowsSandboxLegacySetup { .. }");
  ("src/app/view_routing.rs", 383, "EnableWindowsSandboxForAgentMode", "{", "| AppEvent::EnableWindowsSandboxForAgentMode { .. }");
  ("src/app/view_routing.rs", 384, "UpdateAskForApprovalPolicy", "(", "| AppEvent::UpdateAskForApprovalPolicy(_)");
  ("src/app/view_routing.rs", 385, "UpdateActivePermissionProfile", "(", "| AppEvent::UpdateActivePermissionProfile(_)");
  ("src/app/view_routing.rs", 386, "UpdateApprovalsReviewer", "(", "| AppEvent::UpdateApprovalsReviewer(_)");
  ("src/app/view_routing.rs", 387, "ScopedModelPicker", "{", "| AppEvent::ScopedModelPicker { .. }");
  ("src/app/view_routing.rs", 388, "UpdateModel", "(", "| AppEvent::UpdateModel(_)");
  ("src/app/view_routing.rs", 389, "DisableUnavailableDaybreak", "{", "| AppEvent::DisableUnavailableDaybreak { .. }");
  ("src/app/view_routing.rs", 390, "SwitchToDaybreakModel", "{", "| AppEvent::SwitchToDaybreakModel { .. }");
  ("src/app/view_routing.rs", 391, "UpdateReasoningEffort", "(", "| AppEvent::UpdateReasoningEffort(_)");
  ("src/app/view_routing.rs", 392, "UpdatePlanModeReasoningEffort", "(", "| AppEvent::UpdatePlanModeReasoningEffort(_)");
  ("src/app/view_routing.rs", 393, "PersistPlanModeReasoningEffort", "(", "| AppEvent::PersistPlanModeReasoningEffort(_)");
  ("src/app/view_routing.rs", 394, "ApplyModelSelection", "{", "| AppEvent::ApplyModelSelection { .. }");
  ("src/app/view_routing.rs", 395, "PersistModelSelection", "{", "| AppEvent::PersistModelSelection { .. }");
  ("src/app/view_routing.rs", 396, "SelectSessionModel", "{", "| AppEvent::SelectSessionModel { .. }");
  ("src/app/view_routing.rs", 397, "AstraSelectedFromModelPicker", "{", "| AppEvent::AstraSelectedFromModelPicker { .. }");
  ("src/app/view_routing.rs", 398, "ApplyAdvancedReasoning", "{", "| AppEvent::ApplyAdvancedReasoning { .. }");
  ("src/app/view_routing.rs", 399, "UpdateLunaReserveReasoning", "{", "| AppEvent::UpdateLunaReserveReasoning { .. }");
  ("src/app/view_routing.rs", 400, "PersistServiceTierSelection", "{", "| AppEvent::PersistServiceTierSelection { .. }");
  ("src/app/view_routing.rs", 401, "ExportTranscript", "{", "| AppEvent::ExportTranscript { .. }");
  ("src/app/view_routing.rs", 402, "OpenTranscriptExportFilePrompt", "{", "| AppEvent::OpenTranscriptExportFilePrompt { .. }");
  ("src/app/view_routing.rs", 403, "OpenReviewBranchPicker", "(", "| AppEvent::OpenReviewBranchPicker(_)");
  ("src/app/view_routing.rs", 404, "OpenReviewCommitPicker", "(", "| AppEvent::OpenReviewCommitPicker(_)");
  ("src/app/view_routing.rs", 405, "OpenReviewCustomPrompt", "", "| AppEvent::OpenReviewCustomPrompt");
  ("src/app/view_routing.rs", 406, "CodexOp", "(", "| AppEvent::CodexOp(");
  ("src/app/view_routing.rs", 418, "OpenPermissionsPopup", "", "AppEvent::OpenPermissionsPopup | AppEvent::OpenApprovalsPopup");
  ("src/app/view_routing.rs", 418, "OpenApprovalsPopup", "", "AppEvent::OpenPermissionsPopup | AppEvent::OpenApprovalsPopup");
  ("src/app/view_routing.rs", 428, "RefreshThreadUsage", "{", "AppEvent::RefreshThreadUsage { .. }");
  ("src/app/view_routing.rs", 429, "RefreshStatusLineWorkspaceHeadline", "{", "| AppEvent::RefreshStatusLineWorkspaceHeadline { .. }");
  ("src/app/view_routing.rs", 430, "RestoreBackgroundTerminals", "(", "| AppEvent::RestoreBackgroundTerminals(_)");
  ("src/app/view_routing.rs", 431, "RefreshWindowsSandbox", "{", "| AppEvent::RefreshWindowsSandbox { .. }");
  ("src/app/view_routing.rs", 432, "ApplyBackendBannerFallback", "{", "| AppEvent::ApplyBackendBannerFallback { .. }");
  ("src/app/view_routing.rs", 433, "CodexOp", "(", "| AppEvent::CodexOp(AppCommand::ListSkills { .. })");
  ("src/app/view_routing.rs", 434, "SkillsListLoaded", "{", "| AppEvent::SkillsListLoaded { .. }");
  ("src/app/view_routing.rs", 435, "FetchModels", "{", "| AppEvent::FetchModels { .. }");
  ("src/app/view_routing.rs", 436, "ModelsLoaded", "{", "| AppEvent::ModelsLoaded { .. }");
  ("src/app/view_routing.rs", 437, "ApiKeyCompatModelsLoaded", "{", "| AppEvent::ApiKeyCompatModelsLoaded { .. }");
  ("src/app/view_routing.rs", 438, "RefreshCloudSkillPicker", "", "| AppEvent::RefreshCloudSkillPicker");
  ("src/app/view_routing.rs", 439, "RefreshCloudPluginPicker", "", "| AppEvent::RefreshCloudPluginPicker");
  ("src/app/view_routing.rs", 440, "RefreshPluginMentions", "", "| AppEvent::RefreshPluginMentions");
  ("src/app/view_routing.rs", 441, "PluginMentionsLoaded", "{", "| AppEvent::PluginMentionsLoaded { .. }");
  ("src/app/view_routing.rs", 442, "FetchInstalledConnectorMentions", "{", "| AppEvent::FetchInstalledConnectorMentions { .. }");
  ("src/app/view_routing.rs", 443, "InstalledConnectorMentionsLoaded", "{", "| AppEvent::InstalledConnectorMentionsLoaded { .. }");
  ("src/app/view_routing.rs", 444, "FetchConnectorsList", "{", "| AppEvent::FetchConnectorsList { .. }");
  ("src/app/view_routing.rs", 445, "ConnectorsLoaded", "{", "| AppEvent::ConnectorsLoaded { .. }");
  ("src/app/view_routing.rs", 446, "CommitPendingUsageOutput", "", "| AppEvent::CommitPendingUsageOutput");
  ("src/app/view_routing.rs", 447, "CommitPendingUsageOutputAfterStreamShutdown", "", "| AppEvent::CommitPendingUsageOutputAfterStreamShutdown => {");
  ("src/app/view_routing.rs", 450, "CodexOp", "(", "(AppEvent::CodexOp(a), AppEvent::CodexOp(b)) => {");
  ("src/app/view_routing.rs", 450, "CodexOp", "(", "(AppEvent::CodexOp(a), AppEvent::CodexOp(b)) => {");
  ("src/app/voice_owner.rs", 123, "CodexOp", "(", "AppEvent::CodexOp(");
  ("src/app/voice_owner.rs", 128, "StopRealtimeConversation", "{", "| AppEvent::StopRealtimeConversation { thread_id }");
  ("src/app/voice_owner.rs", 129, "RealtimeCallCreated", "{", "| AppEvent::RealtimeCallCreated { thread_id, .. } => *thread_id,");
  ("src/app/warnings_tests.rs", 99, "UpdateWarnings", "{", ".find(|event| matches!(event, AppEvent::UpdateWarnings { kept, .. } if !kept.is_empty()))");
  ("src/app/warnings_tests.rs", 106, "UpdateWarnings", "{", ".find(|event| matches!(event, AppEvent::UpdateWarnings { dismissed, .. } if !dismissed.is_empty()))");
  ("src/app/warnings_tests.rs", 146, "UpdateWarnings", "{", ".find(|event| matches!(event, AppEvent::UpdateWarnings { dismissed, .. } if !dismissed.is_empty()))");
  ("src/app/warnings_tests.rs", 178, "OpenWarnings", "", ".find(|event| matches!(event, AppEvent::OpenWarnings))");
  ("src/app/warnings_tests.rs", 260, "UpdateWarnings", "{", ".find(|event| matches!(event, AppEvent::UpdateWarnings { dismissed, .. } if !dismissed.is_empty()))");
  ("src/app/warnings_tests.rs", 268, "UpdateWarnings", "{", ".find(|event| matches!(event, AppEvent::UpdateWarnings { dismissed, .. } if !dismissed.is_empty()))");
  ("src/app/warnings_tests.rs", 287, "UpdateWarnings", "{", "if matches!(event, AppEvent::UpdateWarnings { .. }) {");
  ("src/app/warnings_tests.rs", 298, "UpdateWarnings", "{", "if matches!(event, AppEvent::UpdateWarnings { .. }) {");
  ("src/app/warnings_tests.rs", 328, "CopyWarning", "(", "if let AppEvent::CopyWarning(text) = event {");
  ("src/app/warnings_tests.rs", 358, "CopyWarning", "(", ".any(|event| matches!(event, AppEvent::CopyWarning(text) if text == diagnostic))");
  ("src/app.rs", 1687, "LaunchExternalEditor", "", "self.app_event_tx.send(AppEvent::LaunchExternalEditor);");
  ("src/app.rs", 1730, "RefreshViewedThread", "{", "AppEvent::RefreshViewedThread {");
  ("src/app_backtrack.rs", 187, "RevertSessionForPromptEdit", "{", ".send(AppEvent::RevertSessionForPromptEdit {");
  ("src/app_backtrack.rs", 489, "OpenThreadLink", "{", ".send(AppEvent::OpenThreadLink { thread_id });");
  ("src/app_event.rs", 8, "Exit", "(", "//! Exit is modelled explicitly via `AppEvent::Exit(ExitMode)` so callers can request shutdown-first");
  ("src/app_event_sender.rs", 58, "CodexOp", "(", "AppEvent::CodexOp(");
  ("src/app_event_sender.rs", 62, "RealtimeWebrtcOfferCreated", "{", ") | AppEvent::RealtimeWebrtcOfferCreated { .. }");
  ("src/app_event_sender.rs", 63, "RealtimeWebrtcConnected", "{", "| AppEvent::RealtimeWebrtcConnected { .. }");
  ("src/app_event_sender.rs", 64, "StopRealtimeConversation", "{", "| AppEvent::StopRealtimeConversation { .. }");
  ("src/app_event_sender.rs", 65, "RealtimeSessionLockStopped", "{", "| AppEvent::RealtimeSessionLockStopped { .. }");
  ("src/app_event_sender.rs", 66, "RealtimeSleepStopTimeout", "{", "| AppEvent::RealtimeSleepStopTimeout { .. }");
  ("src/app_event_sender.rs", 67, "RealtimeConversationStateChanged", "", "| AppEvent::RealtimeConversationStateChanged");
  ("src/app_event_sender.rs", 68, "BackgroundVoiceError", "{", "| AppEvent::BackgroundVoiceError { .. }");
  ("src/app_event_sender.rs", 69, "SyncThreadGitBranch", "{", "| AppEvent::SyncThreadGitBranch { .. }");
  ("src/app_event_sender.rs", 70, "RefreshRateLimits", "{", "| AppEvent::RefreshRateLimits { .. }");
  ("src/app_event_sender.rs", 124, "BackendCompletion", "{", "AppEvent::BackendCompletion { event, .. } => event.as_ref(),");
  ("src/app_event_sender.rs", 127, "ConfigToggleSaved", "(", "if matches!(inner, AppEvent::ConfigToggleSaved(_))");
  ("src/app_event_sender.rs", 128, "ThreadViewEvent", "{", "|| matches!(inner, AppEvent::ThreadViewEvent { view_id, .. }");
  ("src/app_event_sender.rs", 227, "InsertHistoryCell", "(", "AppEvent::InsertHistoryCell(_)");
  ("src/app_event_sender.rs", 228, "StartCommitAnimation", "", "| AppEvent::StartCommitAnimation");
  ("src/app_event_sender.rs", 229, "StopCommitAnimation", "", "| AppEvent::StopCommitAnimation");
  ("src/app_event_sender.rs", 230, "CommitRealtimeTranscriptHistory", "", "| AppEvent::CommitRealtimeTranscriptHistory");
  ("src/app_event_sender.rs", 231, "CompleteBackgroundCommand", "(", "| AppEvent::CompleteBackgroundCommand(_)");
  ("src/app_event_sender.rs", 232, "ConsolidateAgentMessage", "{", "| AppEvent::ConsolidateAgentMessage { .. }");
  ("src/app_event_sender.rs", 233, "ConsolidateProposedPlan", "(", "| AppEvent::ConsolidateProposedPlan(_)");
  ("src/app_event_sender.rs", 234, "DiscardCloudFragment", "{", "| AppEvent::DiscardCloudFragment { .. }");
  ("src/app_event_sender.rs", 235, "CorrectFlushedAgentMessage", "{", "| AppEvent::CorrectFlushedAgentMessage { .. }");
  ("src/app_event_sender.rs", 247, "ThreadViewEvent", "{", "AppEvent::ThreadViewEvent {");
  ("src/app_event_sender.rs", 255, "BackendCompletion", "{", "(Some(backend_id), Some(generation)) => AppEvent::BackendCompletion {");
  ("src/app_event_sender.rs", 274, "CodexOp", "(", "self.send(AppEvent::CodexOp(AppCommand::interrupt()));");
  ("src/app_event_sender.rs", 278, "CodexOp", "(", "self.send(AppEvent::CodexOp(AppCommand::compact()));");
  ("src/app_event_sender.rs", 282, "CodexOp", "(", "self.send(AppEvent::CodexOp(AppCommand::set_thread_name(name)));");
  ("src/app_event_sender.rs", 286, "CodexOp", "(", "self.send(AppEvent::CodexOp(AppCommand::review(target)));");
  ("src/app_event_sender.rs", 295, "SubmitThreadOp", "{", "self.send(AppEvent::SubmitThreadOp {");
  ("src/app_event_sender.rs", 307, "SubmitThreadOp", "{", "self.send(AppEvent::SubmitThreadOp {");
  ("src/app_event_sender.rs", 319, "SubmitThreadOp", "{", "self.send(AppEvent::SubmitThreadOp {");
  ("src/app_event_sender.rs", 331, "SubmitThreadOp", "{", "self.send(AppEvent::SubmitThreadOp {");
  ("src/app_event_sender.rs", 346, "SubmitThreadOp", "{", "self.send(AppEvent::SubmitThreadOp {");
  ("src/app_event_sender.rs", 359, "SubmitThreadOp", "{", "self.send(AppEvent::SubmitThreadOp {");
  ("src/app_server_session/collaboration_catalog_tests.rs", 131, "ModelsLoaded", "{", "matches!(rx.recv().await, Some(crate::app_event::AppEvent::ModelsLoaded { result: Ok(models), .. }) if models.is_empty())");
  ("src/app_server_session/models.rs", 376, "ModelsLoaded", "{", "app_event_tx.send(AppEvent::ModelsLoaded {");
  ("src/app_server_session/models.rs", 412, "ModelsLoaded", "{", "app_event_tx.send(AppEvent::ModelsLoaded { request_id, result });");
  ("src/app_server_session/models_tests.rs", 124, "ModelsLoaded", "{", "Some(AppEvent::ModelsLoaded { request_id, result }) => (request_id, result)");
  ("src/app_server_session/models_tests.rs", 232, "ModelsLoaded", "{", "Some(AppEvent::ModelsLoaded { request_id: loaded, result }) if loaded == request_id => result");
  ("src/backend_banners/render.rs", 52, "OpenUrlInBrowser", "{", "AppEvent::OpenUrlInBrowser { url: url.clone() }");
  ("src/backend_banners/render.rs", 55, "SendAddCreditsNudgeEmail", "{", "AppEvent::SendAddCreditsNudgeEmail {");
  ("src/backend_banners/render.rs", 59, "OpenRateLimitResetCredits", "", "BannerAction::ResetUsage => AppEvent::OpenRateLimitResetCredits,");
  ("src/bottom_pane/app_link_view.rs", 368, "SubmitThreadOp", "{", "self.app_event_tx.send(AppEvent::SubmitThreadOp {");
  ("src/bottom_pane/app_link_view.rs", 394, "OpenUrlInBrowser", "{", "self.app_event_tx.send(AppEvent::OpenUrlInBrowser {");
  ("src/bottom_pane/app_link_view.rs", 409, "RefreshConnectors", "{", "self.app_event_tx.send(AppEvent::RefreshConnectors {");
  ("src/bottom_pane/app_link_view.rs", 426, "SetAppEnabled", "{", "self.app_event_tx.send(AppEvent::SetAppEnabled {");
  ("src/bottom_pane/app_link_view.rs", 1280, "SetAppEnabled", "{", "Ok(AppEvent::SetAppEnabled { id, enabled }) => {");
  ("src/bottom_pane/app_link_view.rs", 1317, "OpenUrlInBrowser", "{", "Ok(AppEvent::OpenUrlInBrowser { url }) => {");
  ("src/bottom_pane/app_link_view.rs", 1327, "SubmitThreadOp", "{", "Ok(AppEvent::SubmitThreadOp { thread_id, op }) => {");
  ("src/bottom_pane/app_link_view.rs", 1466, "OpenUrlInBrowser", "{", "Ok(AppEvent::OpenUrlInBrowser { url }) => {");
  ("src/bottom_pane/app_link_view.rs", 1476, "RefreshConnectors", "{", "Ok(AppEvent::RefreshConnectors { force_refetch }) => {");
  ("src/bottom_pane/app_link_view.rs", 1483, "SubmitThreadOp", "{", "Ok(AppEvent::SubmitThreadOp { thread_id, op }) => {");
  ("src/bottom_pane/app_link_view.rs", 1525, "SubmitThreadOp", "{", "Ok(AppEvent::SubmitThreadOp { thread_id, op }) => {");
  ("src/bottom_pane/app_link_view.rs", 1567, "SetAppEnabled", "{", "Ok(AppEvent::SetAppEnabled { id, enabled }) => {");
  ("src/bottom_pane/app_link_view.rs", 1575, "SubmitThreadOp", "{", "Ok(AppEvent::SubmitThreadOp { thread_id, op }) => {");
  ("src/bottom_pane/approval_overlay/clipping_tests.rs", 86, "FullScreenApprovalRequest", "(", "let AppEvent::FullScreenApprovalRequest(ApprovalRequest::Exec(request)) =");
  ("src/bottom_pane/approval_overlay.rs", 440, "InsertHistoryCell", "(", "self.app_event_tx.send(AppEvent::InsertHistoryCell(cell));");
  ("src/bottom_pane/approval_overlay.rs", 568, "FullScreenApprovalRequest", "(", ".send(AppEvent::FullScreenApprovalRequest(request.clone()));");
  ("src/bottom_pane/approval_overlay.rs", 578, "SelectAgentThread", "(", ".send(AppEvent::SelectAgentThread(request.thread_id()));");
  ("src/bottom_pane/approval_overlay.rs", 1401, "SubmitThreadOp", "{", "if let AppEvent::SubmitThreadOp {");
  ("src/bottom_pane/approval_overlay.rs", 1436, "SubmitThreadOp", "{", "if let AppEvent::SubmitThreadOp {");
  ("src/bottom_pane/approval_overlay.rs", 1458, "SubmitThreadOp", "{", "if matches!(ev, AppEvent::SubmitThreadOp { .. }) {");
  ("src/bottom_pane/approval_overlay.rs", 1494, "SubmitThreadOp", "{", "if let AppEvent::SubmitThreadOp {");
  ("src/bottom_pane/approval_overlay.rs", 1598, "SubmitThreadOp", "{", "if let AppEvent::SubmitThreadOp {");
  ("src/bottom_pane/approval_overlay.rs", 1679, "SelectAgentThread", "(", "matches!(event, AppEvent::SelectAgentThread(id) if id == thread_id),");
  ("src/bottom_pane/approval_overlay.rs", 1724, "SelectAgentThread", "(", "assert!(matches!(event, AppEvent::SelectAgentThread(id) if id == thread_id));");
  ("src/bottom_pane/approval_overlay.rs", 1788, "SubmitThreadOp", "{", "if let AppEvent::SubmitThreadOp {");
  ("src/bottom_pane/approval_overlay.rs", 2073, "SubmitThreadOp", "{", "let Ok(AppEvent::SubmitThreadOp {");
  ("src/bottom_pane/approval_overlay.rs", 2104, "SubmitThreadOp", "{", "if let AppEvent::SubmitThreadOp {");
  ("src/bottom_pane/approval_overlay.rs", 2132, "SubmitThreadOp", "{", "if let AppEvent::SubmitThreadOp {");
  ("src/bottom_pane/approval_overlay.rs", 2469, "FullScreenApprovalRequest", "(", "if matches!(ev, AppEvent::FullScreenApprovalRequest(_)) {");
  ("src/bottom_pane/approval_overlay.rs", 2562, "InsertHistoryCell", "(", "if let AppEvent::InsertHistoryCell(cell) = event {");
  ("src/bottom_pane/approval_overlay.rs", 2596, "SubmitThreadOp", "{", "if let AppEvent::SubmitThreadOp {");
  ("src/bottom_pane/approval_overlay.rs", 2630, "SubmitThreadOp", "{", "if let AppEvent::SubmitThreadOp {");
  ("src/bottom_pane/approval_overlay.rs", 2666, "SubmitThreadOp", "{", "AppEvent::SubmitThreadOp {");
  ("src/bottom_pane/approval_overlay.rs", 2675, "SubmitThreadOp", "{", "if let AppEvent::SubmitThreadOp {");
  ("src/bottom_pane/approval_overlay.rs", 2701, "SubmitThreadOp", "{", "if let AppEvent::SubmitThreadOp {");
  ("src/bottom_pane/chat_composer/agents_navigation.rs", 102, "OpenAgentsOverviewFromKey", "(", ".send(AppEvent::OpenAgentsOverviewFromKey(KeyBinding::from_event(");
  ("src/bottom_pane/chat_composer/agents_navigation_tests.rs", 86, "OpenAgentsOverviewFromKey", "(", "Ok(AppEvent::OpenAgentsOverviewFromKey(_))");
  ("src/bottom_pane/chat_composer/agents_navigation_tests.rs", 109, "OpenAgentsOverviewFromKey", "(", ".any(|event| matches!(event, AppEvent::OpenAgentsOverviewFromKey(_)))");
  ("src/bottom_pane/chat_composer/agents_navigation_tests.rs", 202, "OpenAgentsOverviewFromKey", "(", "Ok(AppEvent::OpenAgentsOverviewFromKey(_))");
  ("src/bottom_pane/chat_composer/agents_navigation_tests.rs", 239, "OpenAgentsOverviewFromKey", "(", "Ok(AppEvent::OpenAgentsOverviewFromKey(_))");
  ("src/bottom_pane/chat_composer/embedded_input_tests.rs", 66, "InsertHistoryCell", "(", "assert!(matches!(rx.try_recv(), Ok(AppEvent::InsertHistoryCell(_))));");
  ("src/bottom_pane/chat_composer/history_search.rs", 137, "StartFileSearch", "(", ".send(AppEvent::StartFileSearch(String::new()));");
  ("src/bottom_pane/chat_composer/paste_input.rs", 363, "InsertHistoryCell", "(", "self.app_event_tx.send(AppEvent::InsertHistoryCell(Box::new(");
  ("src/bottom_pane/chat_composer/paste_tests.rs", 367, "InsertHistoryCell", "(", "let AppEvent::InsertHistoryCell(cell) = rx.try_recv().unwrap() else {");
  ("src/bottom_pane/chat_composer/slash_argument.rs", 301, "FetchMcpServerNames", "{", ".send(crate::app_event::AppEvent::FetchMcpServerNames {");
  ("src/bottom_pane/chat_composer/slash_argument_tests.rs", 109, "FetchMcpServerNames", "{", "let AppEvent::FetchMcpServerNames { request_id, .. } = rx.try_recv().unwrap() else {");
  ("src/bottom_pane/chat_composer/slash_argument_tests.rs", 128, "FetchMcpServerNames", "{", "let AppEvent::FetchMcpServerNames { request_id, .. } = rx.try_recv().unwrap() else {");
  ("src/bottom_pane/chat_composer/slash_argument_tests.rs", 155, "FetchMcpServerNames", "{", "let AppEvent::FetchMcpServerNames { request_id, .. } = rx.try_recv().unwrap() else {");
  ("src/bottom_pane/chat_composer/slash_argument_tests.rs", 183, "FetchMcpServerNames", "{", "AppEvent::FetchMcpServerNames {");
  ("src/bottom_pane/chat_composer.rs", 1003, "StartFileSearch", "(", "self.app_event_tx.send(AppEvent::StartFileSearch(query));");
  ("src/bottom_pane/chat_composer.rs", 2514, "StartFileSearch", "(", ".send(AppEvent::StartFileSearch(String::new()));");
  ("src/bottom_pane/chat_composer.rs", 3201, "InsertHistoryCell", "(", "self.app_event_tx.send(AppEvent::InsertHistoryCell(Box::new(");
  ("src/bottom_pane/chat_composer.rs", 3221, "InsertHistoryCell", "(", "self.app_event_tx.send(AppEvent::InsertHistoryCell(Box::new(");
  ("src/bottom_pane/chat_composer.rs", 3583, "InsertHistoryCell", "(", "self.app_event_tx.send(AppEvent::InsertHistoryCell(Box::new(");
  ("src/bottom_pane/chat_composer.rs", 4101, "RefreshCloudSkillPicker", "", "self.app_event_tx.send(AppEvent::RefreshCloudSkillPicker);");
  ("src/bottom_pane/chat_composer.rs", 4103, "RefreshCloudPluginPicker", "", "self.app_event_tx.send(AppEvent::RefreshCloudPluginPicker);");
  ("src/bottom_pane/chat_composer.rs", 4112, "StartFileSearch", "(", ".send(AppEvent::StartFileSearch(String::new()));");
  ("src/bottom_pane/chat_composer.rs", 4132, "StartFileSearch", "(", ".send(AppEvent::StartFileSearch(String::new()));");
  ("src/bottom_pane/chat_composer.rs", 4175, "StartFileSearch", "(", ".send(AppEvent::StartFileSearch(String::new()));");
  ("src/bottom_pane/chat_composer.rs", 4191, "StartFileSearch", "(", ".send(AppEvent::StartFileSearch(String::new()));");
  ("src/bottom_pane/chat_composer.rs", 4206, "StartFileSearch", "(", ".send(AppEvent::StartFileSearch(String::new()));");
  ("src/bottom_pane/chat_composer.rs", 4310, "StartFileSearch", "(", ".send(AppEvent::StartFileSearch(String::new()));");
  ("src/bottom_pane/chat_composer.rs", 4313, "StartFileSearch", "(", ".send(AppEvent::StartFileSearch(query.clone()));");
  ("src/bottom_pane/chat_composer.rs", 4398, "StartFileSearch", "(", ".send(AppEvent::StartFileSearch(String::new()));");
  ("src/bottom_pane/chat_composer.rs", 4406, "StartFileSearch", "(", ".send(AppEvent::StartFileSearch(String::new()));");
  ("src/bottom_pane/chat_composer.rs", 4410, "StartFileSearch", "(", ".send(AppEvent::StartFileSearch(query.clone()));");
  ("src/bottom_pane/chat_composer.rs", 7939, "RefreshCloudPluginPicker", "", ".filter(|event| matches!(event, AppEvent::RefreshCloudPluginPicker))");
  ("src/bottom_pane/chat_composer.rs", 7954, "StartFileSearch", "(", "Ok(AppEvent::StartFileSearch(query)) if query.is_empty()");
  ("src/bottom_pane/chat_composer.rs", 7960, "StartFileSearch", "(", "Ok(AppEvent::StartFileSearch(query)) if query == \"s\"");
  ("src/bottom_pane/chat_composer.rs", 7973, "StartFileSearch", "(", "Ok(AppEvent::StartFileSearch(query)) if query.is_empty()");
  ("src/bottom_pane/chat_composer.rs", 7977, "StartFileSearch", "(", "Ok(AppEvent::StartFileSearch(query)) if query == \"foo\"");
  ("src/bottom_pane/chat_composer.rs", 7985, "StartFileSearch", "(", "Ok(AppEvent::StartFileSearch(query)) if query.is_empty()");
  ("src/bottom_pane/chat_composer.rs", 7994, "StartFileSearch", "(", "AppEvent::StartFileSearch(query) => Some(query),");
  ("src/bottom_pane/chat_composer.rs", 8012, "StartFileSearch", "(", "AppEvent::StartFileSearch(query) => Some(query),");
  ("src/bottom_pane/chat_composer.rs", 9223, "InsertHistoryCell", "(", "if let AppEvent::InsertHistoryCell(cell) = event {");
  ("src/bottom_pane/chat_composer.rs", 9265, "InsertHistoryCell", "(", "if let AppEvent::InsertHistoryCell(cell) = event {");
  ("src/bottom_pane/chat_composer.rs", 9740, "InsertHistoryCell", "(", "if let AppEvent::InsertHistoryCell(cell) = event {");
  ("src/bottom_pane/chat_composer_history/search_batch.rs", 92, "LookupMessageHistoryBatch", "{", "app_event_tx.send(AppEvent::LookupMessageHistoryBatch {");
  ("src/bottom_pane/chat_composer_history/search_batch.rs", 197, "LookupMessageHistoryBatch", "{", "app_event_tx.send(AppEvent::LookupMessageHistoryBatch {");
  ("src/bottom_pane/chat_composer_history/search_batch_tests.rs", 40, "LookupMessageHistoryBatch", "{", "let AppEvent::LookupMessageHistoryBatch { cursor, log_id, .. } =");
  ("src/bottom_pane/chat_composer_history/search_batch_tests.rs", 49, "LookupMessageHistoryEntry", "{", "let AppEvent::LookupMessageHistoryEntry { offset, log_id, .. } =");
  ("src/bottom_pane/chat_composer_history.rs", 771, "LookupMessageHistoryEntry", "{", "app_event_tx.send(AppEvent::LookupMessageHistoryEntry {");
  ("src/bottom_pane/chat_composer_history.rs", 906, "LookupMessageHistoryEntry", "{", "app_event_tx.send(AppEvent::LookupMessageHistoryEntry {");
  ("src/bottom_pane/chat_composer_history.rs", 1173, "LookupMessageHistoryEntry", "{", "let AppEvent::LookupMessageHistoryEntry {");
  ("src/bottom_pane/chat_composer_history.rs", 1201, "LookupMessageHistoryEntry", "{", "let AppEvent::LookupMessageHistoryEntry {");
  ("src/bottom_pane/chat_composer_history.rs", 1350, "LookupMessageHistoryBatch", "{", "let AppEvent::LookupMessageHistoryBatch { cursor, .. } =");
  ("src/bottom_pane/chat_composer_history.rs", 1398, "LookupMessageHistoryEntry", "{", "let AppEvent::LookupMessageHistoryEntry {");
  ("src/bottom_pane/chat_composer_history.rs", 1419, "LookupMessageHistoryBatch", "{", "let AppEvent::LookupMessageHistoryBatch {");
  ("src/bottom_pane/chat_composer_history.rs", 1494, "LookupMessageHistoryBatch", "{", "let AppEvent::LookupMessageHistoryBatch { cursor, .. } =");
  ("src/bottom_pane/cloud_feedback_consent.rs", 50, "OpenFeedbackNote", "{", "tx.send(AppEvent::OpenFeedbackNote {");
  ("src/bottom_pane/experimental_features_view.rs", 194, "UpdateFeatureFlags", "{", ".send(AppEvent::UpdateFeatureFlags { updates });");
  ("src/bottom_pane/experimental_features_view.rs", 220, "SaveExperimentalFeatures", "{", "self.app_event_tx.send(AppEvent::SaveExperimentalFeatures {");
  ("src/bottom_pane/experimental_features_view_tests.rs", 144, "UpdateFeatureFlags", "{", "matches!(app_rx.try_recv().unwrap(), AppEvent::UpdateFeatureFlags { updates }");
  ("src/bottom_pane/experimental_features_view_tests.rs", 147, "SaveExperimentalFeatures", "{", "let AppEvent::SaveExperimentalFeatures {");
  ("src/bottom_pane/experimental_features_view_tests.rs", 173, "SaveExperimentalFeatures", "{", "let AppEvent::SaveExperimentalFeatures {");
  ("src/bottom_pane/feedback_note_view.rs", 99, "SubmitFeedback", "{", "self.app_event_tx.send(AppEvent::SubmitFeedback {");
  ("src/bottom_pane/feedback_note_view_tests.rs", 251, "SubmitFeedback", "{", "let AppEvent::SubmitFeedback {");
  ("src/bottom_pane/feedback_note_view_tests.rs", 293, "SubmitFeedback", "{", "let AppEvent::SubmitFeedback {");
  ("src/bottom_pane/feedback_note_view_tests.rs", 332, "SubmitFeedback", "{", "AppEvent::SubmitFeedback {");
  ("src/bottom_pane/feedback_note_view_tests.rs", 361, "SubmitFeedback", "{", "AppEvent::SubmitFeedback {");
  ("src/bottom_pane/feedback_note_view_tests.rs", 394, "SubmitFeedback", "{", "assert!(matches!(rx.try_recv(), Ok(AppEvent::SubmitFeedback {");
  ("src/bottom_pane/feedback_view.rs", 208, "OpenFeedbackConsent", "{", "sender.send(AppEvent::OpenFeedbackConsent {");
  ("src/bottom_pane/feedback_view.rs", 234, "OpenFeedbackNote", "{", "sender.send(AppEvent::OpenFeedbackNote {");
  ("src/bottom_pane/hooks_browser_view.rs", 201, "SetHookEnabled", "{", "self.app_event_tx.send(AppEvent::SetHookEnabled {");
  ("src/bottom_pane/hooks_browser_view.rs", 219, "TrustHook", "{", "self.app_event_tx.send(AppEvent::TrustHook {");
  ("src/bottom_pane/hooks_browser_view.rs", 239, "TrustHooks", "{", "self.app_event_tx.send(AppEvent::TrustHooks { updates });");
  ("src/bottom_pane/hooks_browser_view.rs", 1486, "SetHookEnabled", "{", "AppEvent::SetHookEnabled { key, enabled } => {");
  ("src/bottom_pane/hooks_browser_view.rs", 1550, "TrustHook", "{", "AppEvent::TrustHook {");
  ("src/bottom_pane/hooks_browser_view.rs", 1589, "TrustHook", "{", "AppEvent::TrustHook {");
  ("src/bottom_pane/hooks_browser_view.rs", 1660, "TrustHooks", "{", "AppEvent::TrustHooks { updates } => assert_eq!(");
  ("src/bottom_pane/list_selection_view.rs", 2163, "UpdateModel", "(", "tx.send(AppEvent::UpdateModel(\"primary\".into()))");
  ("src/bottom_pane/list_selection_view.rs", 2168, "UpdateModel", "(", "tx.send(AppEvent::UpdateModel(\"secondary\".into()))");
  ("src/bottom_pane/list_selection_view.rs", 2180, "UpdateModel", "(", "AppEvent::UpdateModel(model) => model,");
  ("src/bottom_pane/list_selection_view.rs", 2203, "UpdateModel", "(", "tx.send(AppEvent::UpdateModel(\"accepted\".into()))");
  ("src/bottom_pane/list_selection_view.rs", 2217, "UpdateModel", "(", "Ok(AppEvent::UpdateModel(model)) if model == \"accepted\"");
  ("src/bottom_pane/list_selection_view.rs", 2693, "OpenApprovalsPopup", "", "tx.send(AppEvent::OpenApprovalsPopup);");
  ("src/bottom_pane/list_selection_view.rs", 2736, "OpenApprovalsPopup", "", "tx.send(AppEvent::OpenApprovalsPopup);");
  ("src/bottom_pane/list_selection_view.rs", 2783, "OpenApprovalsPopup", "", "tx.send(AppEvent::OpenApprovalsPopup);");
  ("src/bottom_pane/list_selection_view.rs", 2942, "OpenApprovalsPopup", "", "tx.send(AppEvent::OpenApprovalsPopup);");
  ("src/bottom_pane/list_selection_view.rs", 2954, "OpenApprovalsPopup", "", "Ok(AppEvent::OpenApprovalsPopup) => {}");
  ("src/bottom_pane/list_selection_view.rs", 2972, "OpenApprovalsPopup", "", "tx.send(AppEvent::OpenApprovalsPopup);");
  ("src/bottom_pane/mcp_server_elicitation.rs", 2331, "SubmitThreadOp", "{", "let AppEvent::SubmitThreadOp {");
  ("src/bottom_pane/mcp_server_elicitation.rs", 2520, "SubmitThreadOp", "{", "let AppEvent::SubmitThreadOp {");
  ("src/bottom_pane/mcp_server_elicitation.rs", 2574, "SubmitThreadOp", "{", "let AppEvent::SubmitThreadOp {");
  ("src/bottom_pane/mcp_server_elicitation.rs", 2627, "SubmitThreadOp", "{", "let AppEvent::SubmitThreadOp {");
  ("src/bottom_pane/mcp_server_elicitation.rs", 2711, "SubmitThreadOp", "{", "Ok(AppEvent::SubmitThreadOp {");
  ("src/bottom_pane/mcp_server_elicitation_consent_tests.rs", 43, "SubmitThreadOp", "{", "AppEvent::SubmitThreadOp {");
  ("src/bottom_pane/mcp_server_elicitation_consent_tests.rs", 58, "SubmitThreadOp", "{", "AppEvent::SubmitThreadOp {");
  ("src/bottom_pane/memories_settings_view.rs", 322, "ResetMemories", "", "self.app_event_tx.send(AppEvent::ResetMemories);");
  ("src/bottom_pane/memories_settings_view.rs", 337, "UpdateMemorySettings", "{", "self.app_event_tx.send(AppEvent::UpdateMemorySettings {");
  ("src/bottom_pane/mod.rs", 1396, "AppendMessageHistoryEntry", "{", ".send(AppEvent::AppendMessageHistoryEntry { thread_id, text });");
  ("src/bottom_pane/mod.rs", 3294, "OpenUrlInBrowser", "{", "AppEvent::OpenUrlInBrowser { url } => url,");
  ("src/bottom_pane/mod.rs", 3295, "SendAddCreditsNudgeEmail", "{", "AppEvent::SendAddCreditsNudgeEmail { credit_type } => format!(\"{credit_type:?}\"),");
  ("src/bottom_pane/mod.rs", 3687, "SubmitThreadOp", "{", "!matches!(event, AppEvent::SubmitThreadOp { .. }),");
  ("src/bottom_pane/mod.rs", 3708, "SubmitThreadOp", "{", "if let AppEvent::SubmitThreadOp {");
  ("src/bottom_pane/mod.rs", 4342, "CodexOp", "(", "!matches!(ev, AppEvent::CodexOp(Op::Interrupt)),");
  ("src/bottom_pane/mod.rs", 4403, "CodexOp", "(", "!matches!(ev, AppEvent::CodexOp(Op::Interrupt)),");
  ("src/bottom_pane/mod.rs", 4456, "CodexOp", "(", "!matches!(ev, AppEvent::CodexOp(Op::Interrupt)),");
  ("src/bottom_pane/mod.rs", 4502, "CodexOp", "(", "!matches!(ev, AppEvent::CodexOp(Op::Interrupt)),");
  ("src/bottom_pane/mod.rs", 4533, "CodexOp", "(", "matches!(rx.try_recv(), Ok(AppEvent::CodexOp(Op::Interrupt))),");
  ("src/bottom_pane/mod.rs", 4541, "CodexOp", "(", "Ok(AppEvent::CodexOp(Op::Interrupt))");
  ("src/bottom_pane/mod.rs", 4638, "CodexOp", "(", "matches!(rx.try_recv(), Ok(AppEvent::CodexOp(Op::Interrupt))),");
  ("src/bottom_pane/mod.rs", 4646, "CodexOp", "(", "Ok(AppEvent::CodexOp(Op::Interrupt))");
  ("src/bottom_pane/mod.rs", 4665, "OpenApprovalsPopup", "", "tx.send(AppEvent::OpenApprovalsPopup);");
  ("src/bottom_pane/mod.rs", 4678, "OpenApprovalsPopup", "", "assert!(matches!(rx.try_recv(), Ok(AppEvent::OpenApprovalsPopup)));");
  ("src/bottom_pane/request_user_input/mod.rs", 1546, "CodexOp", "(", "let AppEvent::CodexOp(op) = event else {");
  ("src/bottom_pane/request_user_input/mod.rs", 1711, "SubmitThreadOp", "{", "let AppEvent::SubmitThreadOp {");
  ("src/bottom_pane/skills_toggle_view.rs", 178, "SetSkillEnabled", "{", "self.app_event_tx.send(AppEvent::SetSkillEnabled {");
  ("src/bottom_pane/skills_toggle_view.rs", 189, "ManageSkillsClosed", "", "self.app_event_tx.send(AppEvent::ManageSkillsClosed);");
  ("src/bottom_pane/status_line_setup.rs", 296, "StatusLineSetup", "", "/// - Emits [`AppEvent::StatusLineSetup`] on confirmation");
  ("src/bottom_pane/status_line_setup.rs", 297, "StatusLineSetupCancelled", "", "/// - Emits [`AppEvent::StatusLineSetupCancelled`] on cancellation");
  ("src/bottom_pane/status_line_setup.rs", 332, "OpenStatuslinePicker", "(", "tx.send(AppEvent::OpenStatuslinePicker(key))");
  ("src/bottom_pane/status_line_setup.rs", 341, "CreateCustomStatusline", "{", "tx.send(AppEvent::CreateCustomStatusline {");
  ("src/bottom_pane/status_line_setup.rs", 397, "StatusLineSetup", "{", "app_event.send(AppEvent::StatusLineSetup {");
  ("src/bottom_pane/status_line_setup.rs", 403, "StatusLineSetupCancelled", "", "app_event.send(AppEvent::StatusLineSetupCancelled);");
  ("src/bottom_pane/status_line_setup.rs", 649, "StatusLineSetup", "{", "Ok(AppEvent::StatusLineSetup { use_theme_colors: saved, .. }) if saved == use_theme_colors");
  ("src/bottom_pane/tests/actionable_banner_tests.rs", 25, "OpenUrlInBrowser", "{", "tx.send(AppEvent::OpenUrlInBrowser {");
  ("src/bottom_pane/tests/actionable_banner_tests.rs", 57, "OpenUrlInBrowser", "{", "matches!(rx.try_recv(), Ok(AppEvent::OpenUrlInBrowser { url })");
  ("src/bottom_pane/tests/actionable_banner_tests.rs", 77, "OpenUrlInBrowser", "{", "tx.send(AppEvent::OpenUrlInBrowser {");
  ("src/bottom_pane/tests/actionable_banner_tests.rs", 142, "OpenUrlInBrowser", "{", "matches!(rx.try_recv(), Ok(AppEvent::OpenUrlInBrowser { url })");
  ("src/bottom_pane/tests/actionable_banner_tests.rs", 170, "OpenUrlInBrowser", "{", "tx.send(AppEvent::OpenUrlInBrowser {");
  ("src/bottom_pane/title_setup.rs", 289, "TerminalTitleSetupPreview", "{", "app_event.send(AppEvent::TerminalTitleSetupPreview { items });");
  ("src/bottom_pane/title_setup.rs", 295, "TerminalTitleSetup", "{", "app_event.send(AppEvent::TerminalTitleSetup { items });");
  ("src/bottom_pane/title_setup.rs", 298, "TerminalTitleSetupCancelled", "", "app_event.send(AppEvent::TerminalTitleSetupCancelled);");
  ("src/bottom_pane/user_verification.rs", 148, "FullScreenUserVerificationRequest", "(", "crate::app_event::AppEvent::FullScreenUserVerificationRequest(self.request.clone()),");
  ("src/bottom_pane/user_verification.rs", 354, "UserVerificationApproved", "{", "app_event_tx.send(crate::app_event::AppEvent::UserVerificationApproved {");
  ("src/bottom_pane/user_verification_tests.rs", 147, "FullScreenUserVerificationRequest", "(", "let crate::app_event::AppEvent::FullScreenUserVerificationRequest(request) =");
  ("src/bottom_pane/warnings_view.rs", 87, "UpdateWarnings", "{", "self.tx.send(AppEvent::UpdateWarnings {");
  ("src/bottom_pane/warnings_view.rs", 136, "CopyWarning", "(", "self.tx.send(AppEvent::CopyWarning(entry.details.clone()));");
  ("src/bottom_pane/warnings_view_tests.rs", 69, "CopyWarning", "(", "matches!(rx.try_recv(), Ok(AppEvent::CopyWarning(text)) if text == entries()[index].details)");
  ("src/bottom_pane/warnings_view_tests.rs", 154, "UpdateWarnings", "{", "let Ok(AppEvent::UpdateWarnings { dismissed, .. }) = rx.try_recv() else {");
  ("src/bottom_pane/warnings_view_tests.rs", 197, "UpdateWarnings", "{", "let Ok(AppEvent::UpdateWarnings {");
  ("src/chatwidget/cloud_plugins.rs", 72, "OpenCloudPluginsList", "{", "tx.send(AppEvent::OpenCloudPluginsList { thread_id })");
  ("src/chatwidget/cloud_plugins.rs", 115, "OpenCloudPluginDetail", "{", "tx.send(AppEvent::OpenCloudPluginDetail {");
  ("src/chatwidget/command_lifecycle.rs", 17, "InsertHistoryCell", "(", "self.app_event_tx.send(AppEvent::InsertHistoryCell(cell));");
  ("src/chatwidget/command_lifecycle.rs", 504, "CompleteBackgroundCommand", "(", ".send(AppEvent::CompleteBackgroundCommand(Box::new(cell)));");
  ("src/chatwidget/command_lifecycle.rs", 507, "InsertHistoryCell", "(", ".send(AppEvent::InsertHistoryCell(Box::new(cell)));");
  ("src/chatwidget/config_panel.rs", 34, "Provider", "(", ".send(crate::app_event::AppEvent::Provider(event));");
  ("src/chatwidget/connector_mentions.rs", 21, "FetchInstalledConnectorMentions", "{", ".send(AppEvent::FetchInstalledConnectorMentions {");
  ("src/chatwidget/connectors.rs", 126, "FetchConnectorsList", "{", "self.app_event_tx.send(AppEvent::FetchConnectorsList {");
  ("src/chatwidget/connectors.rs", 250, "RefreshConnectors", "{", "tx.send(AppEvent::RefreshConnectors {");
  ("src/chatwidget/connectors.rs", 317, "OpenAppLink", "{", "tx.send(AppEvent::OpenAppLink {");
  ("src/chatwidget/connectors.rs", 332, "InsertHistoryCell", "(", "tx.send(AppEvent::InsertHistoryCell(Box::new(");
  ("src/chatwidget/copy_picker.rs", 17, "SelectTranscriptCopy", "{", ".send(AppEvent::SelectTranscriptCopy { guard });");
  ("src/chatwidget/copy_picker.rs", 83, "CopySelection", "{", "tx.send(AppEvent::CopySelection {");
  ("src/chatwidget/gateway_organization_notice.rs", 51, "OpenOrganizationAnnouncement", "{", "tx.send(AppEvent::OpenOrganizationAnnouncement { body: body.clone() });");
  ("src/chatwidget/goal_menu.rs", 23, "SetThreadGoalDraft", "{", "tx.send(AppEvent::SetThreadGoalDraft {");
  ("src/chatwidget/goal_menu.rs", 45, "SetThreadGoalStatus", "{", "tx.send(AppEvent::SetThreadGoalStatus {");
  ("src/chatwidget/hook_lifecycle.rs", 85, "InsertHistoryCell", "(", ".send(AppEvent::InsertHistoryCell(Box::new(completed_cell)));");
  ("src/chatwidget/hook_lifecycle.rs", 104, "InsertHistoryCell", "(", ".send(AppEvent::InsertHistoryCell(Box::new(cell)));");
  ("src/chatwidget/hooks.rs", 9, "FetchHooksList", "{", "self.app_event_tx.send(AppEvent::FetchHooksList {");
  ("src/chatwidget/image_submission.rs", 47, "ImagesPrepared", "(", "events.send(AppEvent::ImagesPrepared(id));");
  ("src/chatwidget/input_flow.rs", 82, "FollowTranscript", "", "self.app_event_tx.send(AppEvent::FollowTranscript);");
  ("src/chatwidget/input_flow.rs", 90, "Dot", "(", ".send(AppEvent::Dot(crate::dot::Event::Send {");
  ("src/chatwidget/input_flow.rs", 141, "FollowTranscript", "", "self.app_event_tx.send(AppEvent::FollowTranscript);");
  ("src/chatwidget/input_flow.rs", 155, "FollowTranscript", "", "self.app_event_tx.send(AppEvent::FollowTranscript);");
  ("src/chatwidget/input_flow.rs", 197, "FollowTranscript", "", "self.app_event_tx.send(AppEvent::FollowTranscript);");
  ("src/chatwidget/input_flow.rs", 204, "FollowTranscript", "", "self.app_event_tx.send(AppEvent::FollowTranscript);");
  ("src/chatwidget/input_flow.rs", 243, "SettingsSelectionClosed", "", "self.app_event_tx.send(AppEvent::SettingsSelectionClosed);");
  ("src/chatwidget/input_flow.rs", 254, "ResumeQueuedInput", "(", "self.app_event_tx.send(AppEvent::ResumeQueuedInput(hold));");
  ("src/chatwidget/input_submission.rs", 65, "InsertHistoryCell", "(", "self.app_event_tx.send(AppEvent::InsertHistoryCell(Box::new(");
  ("src/chatwidget/interaction.rs", 277, "CycleNewConversationBackend", "", ".send(AppEvent::CycleNewConversationBackend);");
  ("src/chatwidget/interaction.rs", 283, "ChooseCloudEnvironment", "", "self.app_event_tx.send(AppEvent::ChooseCloudEnvironment);");
  ("src/chatwidget/interaction.rs", 670, "FollowTranscript", "", "self.app_event_tx.send(AppEvent::FollowTranscript);");
  ("src/chatwidget/interaction.rs", 722, "InsertHistoryCell", "(", "tx.send(AppEvent::InsertHistoryCell(Box::new(");
  ("src/chatwidget/interaction.rs", 739, "SuggestThreadName", "{", "self.app_event_tx.send(AppEvent::SuggestThreadName {");
  ("src/chatwidget/interaction.rs", 998, "SetThreadGoalStatus", "{", "self.app_event_tx.send(AppEvent::SetThreadGoalStatus {");
  ("src/chatwidget/luna_reserve_model.rs", 40, "OpenReasoningPopup", "{", "tx.send(scoped(AppEvent::OpenReasoningPopup {");
  ("src/chatwidget/misalignment_policy.rs", 131, "NewSession", "{", "actions: vec![Box::new(|tx| tx.send(AppEvent::NewSession { name: None }))],");
  ("src/chatwidget/misalignment_policy.rs", 137, "OpenResumePicker", "", "actions: vec![Box::new(|tx| tx.send(AppEvent::OpenResumePicker))],");
  ("src/chatwidget/misalignment_policy.rs", 152, "ReviewMisalignment", "(", "tx.send(AppEvent::ReviewMisalignment(Arc::clone(&review)));");
  ("src/chatwidget/misalignment_policy.rs", 162, "OpenAgentsOverview", "", "actions: vec![Box::new(|tx| tx.send(AppEvent::OpenAgentsOverview))],");
  ("src/chatwidget/misalignment_policy.rs", 211, "ContinueMisalignment", "(", "tx.send(AppEvent::ContinueMisalignment(Arc::clone(&review)));");
  ("src/chatwidget/misalignment_policy.rs", 219, "CloseMisalignmentReview", "", "actions: vec![Box::new(|tx| tx.send(AppEvent::CloseMisalignmentReview))],");
  ("src/chatwidget/model_command.rs", 226, "SettingsSelectionClosed", "", "self.app_event_tx.send(AppEvent::SettingsSelectionClosed);");
  ("src/chatwidget/model_command.rs", 255, "InsertHistoryCell", "(", ".send(scoped(AppEvent::InsertHistoryCell(Box::new(");
  ("src/chatwidget/model_popup_state.rs", 65, "ScopedModelPicker", "{", "Some(backend) => AppEvent::ScopedModelPicker {");
  ("src/chatwidget/model_popup_state.rs", 97, "SettingsSelectionClosed", "", "self.app_event_tx.send(AppEvent::SettingsSelectionClosed);");
  ("src/chatwidget/model_popup_state.rs", 126, "SyncModelCatalog", "", "self.app_event_tx.send(AppEvent::SyncModelCatalog);");
  ("src/chatwidget/model_popup_state.rs", 170, "FetchModels", "{", "self.app_event_tx.send(AppEvent::FetchModels { request_id });");
  ("src/chatwidget/model_popups.rs", 57, "FetchModels", "{", "self.app_event_tx.send(AppEvent::FetchModels { request_id });");
  ("src/chatwidget/model_popups.rs", 195, "OpenReasoningPopup", "{", "tx.send(scoped(AppEvent::OpenReasoningPopup {");
  ("src/chatwidget/model_popups.rs", 229, "OpenAllModelsPopup", "", "tx.send(scoped(AppEvent::OpenAllModelsPopup));");
  ("src/chatwidget/model_popups.rs", 325, "OpenReasoningPopup", "{", "tx.send(scoped(AppEvent::OpenReasoningPopup {");
  ("src/chatwidget/model_popups.rs", 374, "UpdateLunaReserveReasoning", "{", "tx.send(scoped(AppEvent::UpdateLunaReserveReasoning {");
  ("src/chatwidget/model_popups.rs", 387, "OpenPlanReasoningScopePrompt", "{", "tx.send(scoped(AppEvent::OpenPlanReasoningScopePrompt {");
  ("src/chatwidget/model_popups.rs", 400, "InsertHistoryCell", "(", "tx.send(scoped(AppEvent::InsertHistoryCell(Box::new(");
  ("src/chatwidget/model_popups.rs", 486, "UpdatePlanModeReasoningEffort", "(", "tx.send(scoped(AppEvent::UpdatePlanModeReasoningEffort(");
  ("src/chatwidget/model_popups.rs", 489, "PersistPlanModeReasoningEffort", "(", "tx.send(scoped(AppEvent::PersistPlanModeReasoningEffort(");
  ("src/chatwidget/model_popups.rs", 493, "InsertHistoryCell", "(", "tx.send(scoped(AppEvent::InsertHistoryCell(Box::new(");
  ("src/chatwidget/model_popups.rs", 505, "UpdateReasoningEffort", "(", "tx.send(scoped(AppEvent::UpdateReasoningEffort(effort.clone())));");
  ("src/chatwidget/model_popups.rs", 506, "UpdatePlanModeReasoningEffort", "(", "tx.send(scoped(AppEvent::UpdatePlanModeReasoningEffort(");
  ("src/chatwidget/model_popups.rs", 509, "PersistPlanModeReasoningEffort", "(", "tx.send(scoped(AppEvent::PersistPlanModeReasoningEffort(");
  ("src/chatwidget/model_popups.rs", 512, "PersistModelSelection", "{", "tx.send(scoped(AppEvent::PersistModelSelection {");
  ("src/chatwidget/model_popups.rs", 517, "InsertHistoryCell", "(", "tx.send(scoped(AppEvent::InsertHistoryCell(Box::new(");
  ("src/chatwidget/model_popups.rs", 678, "OpenAdvancedReasoningPopup", "{", "tx.send(scoped(AppEvent::OpenAdvancedReasoningPopup {");
  ("src/chatwidget/permission_discovery.rs", 67, "SettingsSelectionClosed", "", "self.app_event_tx.send(AppEvent::SettingsSelectionClosed);");
  ("src/chatwidget/permission_discovery.rs", 107, "SettingsSelectionClosed", "", "self.app_event_tx.send(AppEvent::SettingsSelectionClosed);");
  ("src/chatwidget/permission_discovery.rs", 116, "SettingsSelectionClosed", "", "self.app_event_tx.send(AppEvent::SettingsSelectionClosed);");
  ("src/chatwidget/permission_discovery.rs", 165, "FetchPermissionProfiles", "{", "self.app_event_tx.send(AppEvent::FetchPermissionProfiles {");
  ("src/chatwidget/permission_discovery.rs", 177, "SettingsSelectionClosed", "", "self.app_event_tx.send(AppEvent::SettingsSelectionClosed);");
  ("src/chatwidget/permission_discovery.rs", 227, "ResolvePermissionProfile", "{", "tx.send(AppEvent::ResolvePermissionProfile { profile_id: args });");
  ("src/chatwidget/permission_discovery.rs", 229, "OpenPermissionsPopup", "", "tx.send(AppEvent::OpenPermissionsPopup);");
  ("src/chatwidget/permission_popups.rs", 221, "ApproveRecentAutoReviewDenial", "{", "tx.send(AppEvent::ApproveRecentAutoReviewDenial {");
  ("src/chatwidget/permission_popups.rs", 255, "SubmitThreadOp", "{", "self.app_event_tx.send(AppEvent::SubmitThreadOp {");
  ("src/chatwidget/permission_popups.rs", 276, "CodexOp", "(", "tx.send(AppEvent::CodexOp(AppCommand::override_turn_context(");
  ("src/chatwidget/permission_popups.rs", 288, "UpdateAskForApprovalPolicy", "(", "tx.send(AppEvent::UpdateAskForApprovalPolicy(approval));");
  ("src/chatwidget/permission_popups.rs", 289, "UpdateActivePermissionProfile", "(", "tx.send(AppEvent::UpdateActivePermissionProfile(");
  ("src/chatwidget/permission_popups.rs", 292, "UpdateApprovalsReviewer", "(", "tx.send(AppEvent::UpdateApprovalsReviewer(approvals_reviewer));");
  ("src/chatwidget/permission_popups.rs", 293, "InsertHistoryCell", "(", "tx.send(AppEvent::InsertHistoryCell(Box::new(");
  ("src/chatwidget/permission_popups.rs", 306, "SelectPermissionProfile", "(", "tx.send(AppEvent::SelectPermissionProfile(selection.clone()));");
  ("src/chatwidget/permission_popups.rs", 350, "OpenWindowsSandboxEnablePrompt", "{", "tx.send(AppEvent::OpenWindowsSandboxEnablePrompt {");
  ("src/chatwidget/permission_popups.rs", 359, "OpenFullAccessConfirmation", "{", "tx.send(AppEvent::OpenFullAccessConfirmation {");
  ("src/chatwidget/permission_popups.rs", 377, "OpenWindowsSandboxEnablePrompt", "{", "tx.send(AppEvent::OpenWindowsSandboxEnablePrompt {");
  ("src/chatwidget/permission_popups.rs", 488, "OpenPermissionsPopup", "", "tx.send(AppEvent::OpenPermissionsPopup);");
  ("src/chatwidget/permission_popups.rs", 490, "OpenApprovalsPopup", "", "tx.send(AppEvent::OpenApprovalsPopup);");
  ("src/chatwidget/permission_shortcuts.rs", 135, "ApplyPermissionShortcut", "{", "self.app_event_tx.send(AppEvent::ApplyPermissionShortcut {");
  ("src/chatwidget/permissions_menu.rs", 144, "SelectPermissionProfile", "(", ".send(AppEvent::SelectPermissionProfile(selection));");
  ("src/chatwidget/pets.rs", 83, "ConfiguredPetLoaded", "{", "move |result| AppEvent::ConfiguredPetLoaded {");
  ("src/chatwidget/pets.rs", 224, "PetSelected", "{", "self.app_event_tx.send(AppEvent::PetSelected { pet_id });");
  ("src/chatwidget/pets.rs", 364, "PetPreviewLoaded", "{", "move |result| AppEvent::PetPreviewLoaded { request_id, result },");
  ("src/chatwidget/pets_tests.rs", 13, "ConfiguredPetLoaded", "{", "|result| AppEvent::ConfiguredPetLoaded {");
  ("src/chatwidget/pets_tests.rs", 21, "ConfiguredPetLoaded", "{", "AppEvent::ConfiguredPetLoaded { pet_id, result, .. } => {");
  ("src/chatwidget/pets_tests.rs", 50, "ConfiguredPetLoaded", "{", "let AppEvent::ConfiguredPetLoaded {");
  ("src/chatwidget/pets_tests.rs", 63, "ConfiguredPetLoaded", "{", "let AppEvent::ConfiguredPetLoaded {");
  ("src/chatwidget/plan_implementation.rs", 31, "FollowTranscript", "", "tx.send(AppEvent::FollowTranscript);");
  ("src/chatwidget/plan_implementation.rs", 32, "SubmitUserMessageWithMode", "{", "tx.send(AppEvent::SubmitUserMessageWithMode {");
  ("src/chatwidget/plan_implementation.rs", 54, "ImplementPlanInFreshSession", "{", "tx.send(AppEvent::ImplementPlanInFreshSession { plan: plan.clone() });");
  ("src/chatwidget/plugin_catalog.rs", 425, "OpenMarketplaceRemoveLoading", "{", "tx.send(AppEvent::OpenMarketplaceRemoveLoading {");
  ("src/chatwidget/plugin_catalog.rs", 428, "FetchMarketplaceRemove", "{", "tx.send(AppEvent::FetchMarketplaceRemove {");
  ("src/chatwidget/plugin_catalog.rs", 441, "OpenPluginsList", "{", "tx.send(AppEvent::OpenPluginsList {");
  ("src/chatwidget/plugin_catalog.rs", 450, "OpenPluginsList", "{", "tx.send(AppEvent::OpenPluginsList {");
  ("src/chatwidget/plugin_catalog.rs", 588, "OpenMarketplaceAddPrompt", "", "tx.send(AppEvent::OpenMarketplaceAddPrompt);");
  ("src/chatwidget/plugin_catalog.rs", 601, "OpenPluginsList", "{", "tx.send(AppEvent::OpenPluginsList {");
  ("src/chatwidget/plugin_catalog.rs", 639, "OpenMarketplaceRemoveConfirm", "{", "tx.send(AppEvent::OpenMarketplaceRemoveConfirm {");
  ("src/chatwidget/plugin_catalog.rs", 655, "OpenPluginsList", "{", "tx.send(AppEvent::OpenPluginsList {");
  ("src/chatwidget/plugin_catalog.rs", 692, "OpenPluginsList", "{", "tx.send(AppEvent::OpenPluginsList {");
  ("src/chatwidget/plugin_catalog.rs", 970, "OpenMarketplaceAddPrompt", "", "tx.send(AppEvent::OpenMarketplaceAddPrompt);");
  ("src/chatwidget/plugin_catalog.rs", 1037, "OpenPluginsList", "{", "tx.send(AppEvent::OpenPluginsList {");
  ("src/chatwidget/plugin_catalog.rs", 1063, "OpenPluginUninstallLoading", "{", "tx.send(AppEvent::OpenPluginUninstallLoading {");
  ("src/chatwidget/plugin_catalog.rs", 1066, "FetchPluginUninstall", "{", "tx.send(AppEvent::FetchPluginUninstall {");
  ("src/chatwidget/plugin_catalog.rs", 1109, "OpenPluginInstallLoading", "{", "tx.send(AppEvent::OpenPluginInstallLoading {");
  ("src/chatwidget/plugin_catalog.rs", 1112, "FetchPluginInstall", "{", "tx.send(AppEvent::FetchPluginInstall {");
  ("src/chatwidget/plugin_catalog.rs", 1234, "SetPluginEnabled", "{", "tx.send(AppEvent::SetPluginEnabled {");
  ("src/chatwidget/plugin_catalog.rs", 1244, "OpenPluginDetailLoading", "{", "tx.send(AppEvent::OpenPluginDetailLoading {");
  ("src/chatwidget/plugin_catalog.rs", 1249, "FetchPluginDetail", "{", "tx.send(AppEvent::FetchPluginDetail {");
  ("src/chatwidget/plugins.rs", 94, "CheckPlugins", "{", "self.app_event_tx.send(AppEvent::CheckPlugins {");
  ("src/chatwidget/plugins.rs", 277, "FetchPluginsList", "{", "self.app_event_tx.send(AppEvent::FetchPluginsList { cwd });");
  ("src/chatwidget/plugins.rs", 365, "OpenMarketplaceAddLoading", "{", "tx.send(AppEvent::OpenMarketplaceAddLoading {");
  ("src/chatwidget/plugins.rs", 368, "FetchMarketplaceAdd", "{", "tx.send(AppEvent::FetchMarketplaceAdd {");
  ("src/chatwidget/plugins.rs", 802, "OpenMarketplaceUpgradeLoading", "{", ".send(AppEvent::OpenMarketplaceUpgradeLoading {");
  ("src/chatwidget/plugins.rs", 805, "FetchMarketplaceUpgrade", "{", "self.app_event_tx.send(AppEvent::FetchMarketplaceUpgrade {");
  ("src/chatwidget/plugins.rs", 978, "OpenUrlInBrowser", "{", "tx.send(AppEvent::OpenUrlInBrowser {");
  ("src/chatwidget/plugins.rs", 999, "PluginInstallAuthAdvance", "{", "tx.send(AppEvent::PluginInstallAuthAdvance {");
  ("src/chatwidget/plugins.rs", 1015, "PluginInstallAuthAdvance", "{", "tx.send(AppEvent::PluginInstallAuthAdvance {");
  ("src/chatwidget/plugins.rs", 1028, "PluginInstallAuthAbandon", "", "tx.send(AppEvent::PluginInstallAuthAbandon);");
  ("src/chatwidget/protocol.rs", 458, "InsertHistoryCell", "(", "self.app_event_tx.send(AppEvent::InsertHistoryCell(Box::new(");
  ("src/chatwidget/quick_dials.rs", 210, "FollowTranscript", "", "self.app_event_tx.send(AppEvent::FollowTranscript);");
  ("src/chatwidget/quick_dials.rs", 276, "ConfirmQuickDial", "{", "QuickDialPickerMode::Save if has_saved => AppEvent::ConfirmQuickDial {");
  ("src/chatwidget/quick_dials.rs", 280, "SaveQuickDial", "{", "QuickDialPickerMode::Save => AppEvent::SaveQuickDial {");
  ("src/chatwidget/quick_dials.rs", 284, "OpenQuickDialEditor", "{", "QuickDialPickerMode::Edit => AppEvent::OpenQuickDialEditor {");
  ("src/chatwidget/quick_dials.rs", 289, "ConfirmQuickDial", "{", "AppEvent::ConfirmQuickDial { slot, dial: None }");
  ("src/chatwidget/quick_dials.rs", 376, "OpenQuickDialSavePicker", "(", "QuickDialEditorTarget::PickSlot => AppEvent::OpenQuickDialSavePicker(dial),");
  ("src/chatwidget/quick_dials.rs", 377, "ConfirmQuickDial", "{", "QuickDialEditorTarget::Slot(slot) => AppEvent::ConfirmQuickDial {");
  ("src/chatwidget/quick_dials.rs", 437, "OpenQuickDialEditor", "{", "tx.send(AppEvent::OpenQuickDialEditor {");
  ("src/chatwidget/quick_dials.rs", 497, "SaveQuickDial", "{", "tx.send(AppEvent::SaveQuickDial {");
  ("src/chatwidget/quick_dials.rs", 585, "RecallQuickDial", "{", "self.app_event_tx.send(AppEvent::RecallQuickDial {");
  ("src/chatwidget/rate_limits.rs", 688, "CodexOp", "(", "tx.send(AppEvent::CodexOp(AppCommand::override_turn_context(");
  ("src/chatwidget/rate_limits.rs", 700, "UpdateModel", "(", "tx.send(AppEvent::UpdateModel(switch_model_for_events.clone()));");
  ("src/chatwidget/rate_limits.rs", 701, "UpdateReasoningEffort", "(", "tx.send(AppEvent::UpdateReasoningEffort(Some(");
  ("src/chatwidget/rate_limits.rs", 708, "UpdateRateLimitSwitchPromptHidden", "(", "tx.send(AppEvent::UpdateRateLimitSwitchPromptHidden(true));");
  ("src/chatwidget/rate_limits.rs", 709, "PersistRateLimitSwitchPromptHidden", "", "tx.send(AppEvent::PersistRateLimitSwitchPromptHidden);");
  ("src/chatwidget/rate_limits.rs", 778, "SendAddCreditsNudgeEmail", "{", "tx.send(AppEvent::SendAddCreditsNudgeEmail { credit_type });");
  ("src/chatwidget/realtime/session_lock.rs", 42, "RealtimeSessionLockStopped", "{", "tx.send(AppEvent::RealtimeSessionLockStopped { thread_id });");
  ("src/chatwidget/realtime.rs", 424, "RealtimeWebrtcOfferCreated", "{", "app_event_tx.send(AppEvent::RealtimeWebrtcOfferCreated {");
  ("src/chatwidget/realtime.rs", 519, "RealtimeSleepStopTimeout", "{", "tx.send(AppEvent::RealtimeSleepStopTimeout {");
  ("src/chatwidget/realtime.rs", 659, "RealtimeWebrtcConnected", "{", "app_event_tx.send(AppEvent::RealtimeWebrtcConnected {");
  ("src/chatwidget/realtime.rs", 1884, "CommitRealtimeTranscriptHistory", "", ".send(AppEvent::CommitRealtimeTranscriptHistory);");
  ("src/chatwidget/realtime.rs", 2167, "RealtimeConversationStateChanged", "", ".send(AppEvent::RealtimeConversationStateChanged);");
  ("src/chatwidget/realtime_navigation.rs", 10, "BackgroundVoiceError", "{", "self.app_event_tx.send(AppEvent::BackgroundVoiceError {");
  ("src/chatwidget/realtime_settings.rs", 39, "OpenRealtimeSoundDevices", "", "actions: vec![Box::new(|tx| tx.send(AppEvent::OpenRealtimeSoundDevices))],");
  ("src/chatwidget/realtime_settings.rs", 45, "OpenRealtimeVoices", "", "actions: vec![Box::new(|tx| tx.send(AppEvent::OpenRealtimeVoices))],");
  ("src/chatwidget/realtime_settings.rs", 63, "PersistRealtimeVoiceSelection", "{", "tx.send(AppEvent::PersistRealtimeVoiceSelection {");
  ("src/chatwidget/realtime_settings.rs", 71, "OpenRealtimeSettings", "", "items.push(back_item(|| AppEvent::OpenRealtimeSettings));");
  ("src/chatwidget/realtime_settings.rs", 77, "OpenRealtimeSettings", "", "on_cancel: Some(Box::new(|tx| tx.send(AppEvent::OpenRealtimeSettings))),");
  ("src/chatwidget/realtime_settings.rs", 95, "OpenRealtimeDevicePicker", "{", "tx.send(AppEvent::OpenRealtimeDevicePicker { kind })");
  ("src/chatwidget/realtime_settings.rs", 101, "OpenRealtimeSettings", "", "items.push(back_item(|| AppEvent::OpenRealtimeSettings));");
  ("src/chatwidget/realtime_settings.rs", 107, "OpenRealtimeSettings", "", "on_cancel: Some(Box::new(|tx| tx.send(AppEvent::OpenRealtimeSettings))),");
  ("src/chatwidget/realtime_settings.rs", 157, "PersistRealtimeDevice", "{", "tx.send(AppEvent::PersistRealtimeDevice {");
  ("src/chatwidget/realtime_settings.rs", 191, "OpenRealtimeInputChannels", "{", "tx.send(AppEvent::OpenRealtimeInputChannels {");
  ("src/chatwidget/realtime_settings.rs", 200, "OpenRealtimeSoundDevices", "", "items.push(back_item(|| AppEvent::OpenRealtimeSoundDevices));");
  ("src/chatwidget/realtime_settings.rs", 206, "OpenRealtimeSoundDevices", "", "on_cancel: Some(Box::new(|tx| tx.send(AppEvent::OpenRealtimeSoundDevices))),");
  ("src/chatwidget/realtime_settings.rs", 257, "PersistRealtimeInputChannel", "{", "tx.send(AppEvent::PersistRealtimeInputChannel { channel });");
  ("src/chatwidget/realtime_settings.rs", 260, "OpenRealtimeDevicePicker", "{", "tx.send(AppEvent::OpenRealtimeDevicePicker {");
  ("src/chatwidget/realtime_settings_tests.rs", 18, "OpenRealtimeSettings", "", ".any(|event| matches!(event, AppEvent::OpenRealtimeSettings))");
  ("src/chatwidget/realtime_settings_tests.rs", 28, "OpenRealtimeVoices", "", ".any(|event| matches!(event, AppEvent::OpenRealtimeVoices))");
  ("src/chatwidget/realtime_settings_tests.rs", 48, "PersistRealtimeVoiceSelection", "{", "AppEvent::PersistRealtimeVoiceSelection { voice, .. } => Some(voice.voice),");
  ("src/chatwidget/realtime_settings_tests.rs", 72, "OpenRealtimeSoundDevices", "", ".any(|event| matches!(event, AppEvent::OpenRealtimeSoundDevices))");
  ("src/chatwidget/realtime_settings_tests.rs", 86, "OpenRealtimeDevicePicker", "{", "AppEvent::OpenRealtimeDevicePicker {");
  ("src/chatwidget/realtime_settings_tests.rs", 113, "PersistRealtimeInputChannel", "{", "AppEvent::PersistRealtimeInputChannel { channel } => Some(channel),");
  ("src/chatwidget/realtime_settings_tests.rs", 145, "OpenRealtimeDevicePicker", "{", "AppEvent::OpenRealtimeDevicePicker {");
  ("src/chatwidget/realtime_settings_tests.rs", 163, "PersistRealtimeInputChannel", "{", "AppEvent::PersistRealtimeInputChannel { channel: None }");
  ("src/chatwidget/realtime_settings_tests.rs", 214, "OpenRealtimeDevicePicker", "{", "AppEvent::OpenRealtimeDevicePicker {");
  ("src/chatwidget/realtime_settings_tests.rs", 217, "OpenRealtimeSettings", "", ") | (false, AppEvent::OpenRealtimeSettings)");
  ("src/chatwidget/realtime_settings_tests.rs", 270, "PersistRealtimeDevice", "{", "AppEvent::PersistRealtimeDevice { kind, name } => Some((kind, name)),");
  ("src/chatwidget/realtime_settings_tests.rs", 279, "OpenRealtimeInputChannels", "{", "AppEvent::OpenRealtimeInputChannels { device } => Some(device),");
  ("src/chatwidget/realtime_settings_tests.rs", 291, "OpenRealtimeSoundDevices", "", ".any(|event| matches!(event, AppEvent::OpenRealtimeSoundDevices))");
  ("src/chatwidget/realtime_settings_tests.rs", 318, "PersistRealtimeDevice", "{", ".any(|event| matches!(event, AppEvent::PersistRealtimeDevice { .. }))");
  ("src/chatwidget/realtime_tests/caption_replay.rs", 55, "InsertHistoryCell", "(", "AppEvent::InsertHistoryCell(cell) => Some(");
  ("src/chatwidget/realtime_tests/caption_replay.rs", 132, "InsertHistoryCell", "(", "if let AppEvent::InsertHistoryCell(cell) = event {");
  ("src/chatwidget/realtime_tests/caption_replay.rs", 179, "InsertHistoryCell", "(", "if let AppEvent::InsertHistoryCell(cell) = event {");
  ("src/chatwidget/realtime_tests/caption_replay.rs", 223, "InsertHistoryCell", "(", "AppEvent::InsertHistoryCell(cell) => Some(");
  ("src/chatwidget/realtime_tests/caption_replay.rs", 273, "InsertHistoryCell", "(", "AppEvent::InsertHistoryCell(cell) => Some(");
  ("src/chatwidget/realtime_tests/caption_replay.rs", 325, "InsertHistoryCell", "(", "if let AppEvent::InsertHistoryCell(cell) = event {");
  ("src/chatwidget/realtime_tests/caption_replay.rs", 365, "InsertHistoryCell", "(", "AppEvent::InsertHistoryCell(cell) => Some(");
  ("src/chatwidget/realtime_tests/handoff_privacy.rs", 58, "InsertHistoryCell", "(", "if let AppEvent::InsertHistoryCell(cell) = event {");
  ("src/chatwidget/realtime_tests/handoff_privacy.rs", 110, "InsertHistoryCell", "(", "if let AppEvent::InsertHistoryCell(cell) = event");
  ("src/chatwidget/realtime_tests/handoff_privacy.rs", 161, "InsertHistoryCell", "(", "if let AppEvent::InsertHistoryCell(cell) = event {");
  ("src/chatwidget/realtime_tests/handoff_privacy.rs", 254, "InsertHistoryCell", "(", "AppEvent::InsertHistoryCell(cell) => Some(");
  ("src/chatwidget/realtime_tests/handoff_privacy.rs", 340, "InsertHistoryCell", "(", "AppEvent::InsertHistoryCell(cell) => Some(");
  ("src/chatwidget/realtime_tests/handoffs.rs", 38, "InsertHistoryCell", "(", "if let AppEvent::InsertHistoryCell(cell) = event {");
  ("src/chatwidget/realtime_tests/handoffs.rs", 111, "InsertHistoryCell", "(", "if let AppEvent::InsertHistoryCell(cell) = event {");
  ("src/chatwidget/realtime_tests/handoffs.rs", 159, "InsertHistoryCell", "(", "if let AppEvent::InsertHistoryCell(cell) = event");
  ("src/chatwidget/realtime_tests/handoffs.rs", 284, "InsertHistoryCell", "(", "if let AppEvent::InsertHistoryCell(cell) = event {");
  ("src/chatwidget/realtime_tests/handoffs.rs", 332, "InsertHistoryCell", "(", "AppEvent::InsertHistoryCell(cell) if !cell.as_any().is::<FinalMessageSeparator>() => {");
  ("src/chatwidget/realtime_tests/lifecycle.rs", 18, "InsertHistoryCell", "(", "let Ok(AppEvent::InsertHistoryCell(cell)) = events.try_recv() else {");
  ("src/chatwidget/realtime_tests/lifecycle.rs", 61, "InsertHistoryCell", "(", "Ok(AppEvent::InsertHistoryCell(_))");
  ("src/chatwidget/realtime_tests/lifecycle.rs", 76, "ResetTranscriptForThreadSwitch", "", "callback.send(AppEvent::ResetTranscriptForThreadSwitch);");
  ("src/chatwidget/realtime_tests/lifecycle.rs", 78, "RefreshRateLimits", "{", "callback.send(AppEvent::RefreshRateLimits {");
  ("src/chatwidget/realtime_tests/lifecycle.rs", 83, "RefreshRateLimits", "{", "Ok(AppEvent::RefreshRateLimits {");
  ("src/chatwidget/realtime_tests/lifecycle.rs", 87, "ResetTranscriptForThreadSwitch", "", "sender.send(AppEvent::ResetTranscriptForThreadSwitch);");
  ("src/chatwidget/realtime_tests/lifecycle.rs", 139, "InsertHistoryCell", "(", "AppEvent::InsertHistoryCell(cell) => Some(cell),");
  ("src/chatwidget/realtime_tests/lifecycle.rs", 240, "InsertHistoryCell", "(", "AppEvent::InsertHistoryCell(cell) => Some(cell),");
  ("src/chatwidget/realtime_tests/lifecycle.rs", 307, "RealtimeSessionLockStopped", "{", "AppEvent::RealtimeSessionLockStopped { .. }");
  ("src/chatwidget/realtime_tests/lifecycle.rs", 325, "RealtimeSessionLockStopped", "{", "AppEvent::RealtimeSessionLockStopped { .. }");
  ("src/chatwidget/realtime_tests/lifecycle.rs", 364, "InsertHistoryCell", "(", "let Ok(AppEvent::InsertHistoryCell(cell)) = events.try_recv() else {");
  ("src/chatwidget/realtime_tests/lifecycle.rs", 457, "RealtimeSleepStopTimeout", "{", "if let AppEvent::RealtimeSleepStopTimeout {");
  ("src/chatwidget/realtime_tests/lifecycle.rs", 565, "InsertHistoryCell", "(", "if let AppEvent::InsertHistoryCell(cell) = event {");
  ("src/chatwidget/realtime_tests/lifecycle.rs", 689, "RealtimeSessionLockStopped", "{", "matches!(event, AppEvent::RealtimeSessionLockStopped { thread_id: owner } if owner == thread_id)");
  ("src/chatwidget/realtime_tests/lifecycle.rs", 701, "BackgroundVoiceError", "{", "event, AppEvent::BackgroundVoiceError { thread_id: owner, message: reason }");
  ("src/chatwidget/realtime_tests/lifecycle.rs", 734, "RealtimeSessionLockStopped", "{", "AppEvent::RealtimeSessionLockStopped { .. }");
  ("src/chatwidget/realtime_tests/lifecycle.rs", 750, "InsertHistoryCell", "(", "AppEvent::InsertHistoryCell(cell) => Some(cell.display_lines(/*width*/ 80)),");
  ("src/chatwidget/realtime_tests/lifecycle.rs", 792, "InsertHistoryCell", "(", "AppEvent::InsertHistoryCell(cell) => Some(");
  ("src/chatwidget/realtime_tests/lifecycle.rs", 889, "InsertHistoryCell", "(", "AppEvent::InsertHistoryCell(cell) => Some(");
  ("src/chatwidget/realtime_tests/speech_recovery.rs", 9, "InsertHistoryCell", "(", "AppEvent::InsertHistoryCell(cell) if !cell.as_any().is::<FinalMessageSeparator>() => {");
  ("src/chatwidget/realtime_tests/speech_recovery.rs", 252, "InsertHistoryCell", "(", "if let AppEvent::InsertHistoryCell(cell) = event {");
  ("src/chatwidget/realtime_tests/speech_recovery.rs", 323, "InsertHistoryCell", "(", "if let AppEvent::InsertHistoryCell(cell) = event");
  ("src/chatwidget/realtime_tests/speech_recovery.rs", 413, "InsertHistoryCell", "(", "if let AppEvent::InsertHistoryCell(cell) = event {");
  ("src/chatwidget/realtime_tests/speech_recovery.rs", 554, "InsertHistoryCell", "(", "if let AppEvent::InsertHistoryCell(cell) = event {");
  ("src/chatwidget/realtime_tests/speech_recovery.rs", 584, "InsertHistoryCell", "(", "AppEvent::InsertHistoryCell(cell) => Some(");
  ("src/chatwidget/realtime_tests/speech_recovery.rs", 628, "InsertHistoryCell", "(", "AppEvent::InsertHistoryCell(cell) if !cell.as_any().is::<FinalMessageSeparator>() => {");
  ("src/chatwidget/realtime_tests/speech_recovery.rs", 717, "InsertHistoryCell", "(", "AppEvent::InsertHistoryCell(cell) => Some(cell.raw_lines()),");
  ("src/chatwidget/realtime_tests/speech_recovery.rs", 763, "InsertHistoryCell", "(", "let Ok(AppEvent::InsertHistoryCell(cell)) = events.try_recv() else {");
  ("src/chatwidget/realtime_tests/speech_recovery.rs", 800, "InsertHistoryCell", "(", "if let AppEvent::InsertHistoryCell(cell) = event {");
  ("src/chatwidget/realtime_tests/transcripts.rs", 213, "InsertHistoryCell", "(", "let Ok(AppEvent::InsertHistoryCell(cell)) = events.try_recv() else {");
  ("src/chatwidget/realtime_tests/transcripts.rs", 240, "InsertHistoryCell", "(", "if let AppEvent::InsertHistoryCell(cell) = event {");
  ("src/chatwidget/realtime_tests/transcripts.rs", 269, "InsertHistoryCell", "(", "AppEvent::InsertHistoryCell(cell) => Some(");
  ("src/chatwidget/realtime_tests/transcripts.rs", 314, "InsertHistoryCell", "(", "AppEvent::InsertHistoryCell(cell) => Some(");
  ("src/chatwidget/realtime_tests/transcripts.rs", 343, "InsertHistoryCell", "(", "AppEvent::InsertHistoryCell(cell) => Some(");
  ("src/chatwidget/realtime_tests/transcripts.rs", 371, "InsertHistoryCell", "(", "AppEvent::InsertHistoryCell(cell) => Some(");
  ("src/chatwidget/realtime_tests/transcripts.rs", 409, "InsertHistoryCell", "(", "AppEvent::InsertHistoryCell(cell) => Some(");
  ("src/chatwidget/realtime_tests/transcripts.rs", 455, "InsertHistoryCell", "(", "if let AppEvent::InsertHistoryCell(cell) = event {");
  ("src/chatwidget/realtime_tests/transcripts.rs", 492, "InsertHistoryCell", "(", "if let AppEvent::InsertHistoryCell(cell) = event {");
  ("src/chatwidget/realtime_tests/transcripts.rs", 508, "InsertHistoryCell", "(", "if let AppEvent::InsertHistoryCell(cell) = event {");
  ("src/chatwidget/realtime_tests/transcripts.rs", 552, "InsertHistoryCell", "(", "AppEvent::InsertHistoryCell(cell) => Some(");
  ("src/chatwidget/realtime_tests/transcripts.rs", 622, "InsertHistoryCell", "(", "let Ok(AppEvent::InsertHistoryCell(cell)) = events.try_recv() else {");
  ("src/chatwidget/realtime_tests/transcripts.rs", 666, "InsertHistoryCell", "(", "if let AppEvent::InsertHistoryCell(cell) = event {");
  ("src/chatwidget/realtime_tests/transcripts.rs", 724, "InsertHistoryCell", "(", "let Ok(AppEvent::InsertHistoryCell(cell)) = events.try_recv() else {");
  ("src/chatwidget/realtime_tests/transcripts.rs", 763, "InsertHistoryCell", "(", "let Ok(AppEvent::InsertHistoryCell(cell)) = events.try_recv() else {");
  ("src/chatwidget/realtime_tests/transcripts.rs", 857, "InsertHistoryCell", "(", "if let AppEvent::InsertHistoryCell(cell) = event {");
  ("src/chatwidget/realtime_tests.rs", 46, "CommitRealtimeTranscriptHistory", "", "AppEvent::CommitRealtimeTranscriptHistory => forwarded.extend(");
  ("src/chatwidget/realtime_tests.rs", 49, "InsertHistoryCell", "", ".map(AppEvent::InsertHistoryCell),");
  ("src/chatwidget/reasoning_shortcuts.rs", 137, "UpdatePlanModeReasoningEffort", "(", ".send(AppEvent::UpdatePlanModeReasoningEffort(Some(next_effort)));");
  ("src/chatwidget/reasoning_shortcuts.rs", 139, "InsertHistoryCell", "(", "self.app_event_tx.send(AppEvent::InsertHistoryCell(Box::new(");
  ("src/chatwidget/reasoning_shortcuts.rs", 145, "UpdateReasoningEffort", "(", ".send(AppEvent::UpdateReasoningEffort(Some(next_effort)));");
  ("src/chatwidget/reconnect.rs", 354, "RetryReconnect", "", "self.app_event_tx.send(AppEvent::RetryReconnect);");
  ("src/chatwidget/reconnect.rs", 523, "RetryReconnect", "", "actions: vec![Box::new(|tx| tx.send(AppEvent::RetryReconnect))],");
  ("src/chatwidget/reconnect.rs", 529, "ExitFromReconnect", "", "actions: vec![Box::new(|tx| tx.send(AppEvent::ExitFromReconnect))],");
  ("src/chatwidget/replay.rs", 285, "DiscardCloudFragment", "{", "self.app_event_tx.send(AppEvent::DiscardCloudFragment {");
  ("src/chatwidget/review_popups.rs", 24, "OpenReviewBranchPicker", "(", "tx.send(AppEvent::OpenReviewBranchPicker(cwd.clone()));");
  ("src/chatwidget/review_popups.rs", 46, "OpenReviewCommitPicker", "(", "tx.send(AppEvent::OpenReviewCommitPicker(cwd.clone()));");
  ("src/chatwidget/review_popups.rs", 57, "OpenReviewCustomPrompt", "", "tx.send(AppEvent::OpenReviewCustomPrompt);");
  ("src/chatwidget/safety_buffering.rs", 214, "ConfirmSafetyBufferedRetry", "{", "tx.send(AppEvent::ConfirmSafetyBufferedRetry {");
  ("src/chatwidget/safety_buffering.rs", 235, "OpenUrlInBrowser", "{", "tx.send(AppEvent::OpenUrlInBrowser {");
  ("src/chatwidget/safety_buffering.rs", 295, "RetrySafetyBufferedTurn", "{", "tx.send(AppEvent::RetrySafetyBufferedTurn {");
  ("src/chatwidget/safety_recourse.rs", 96, "ContinueSafetyRecourse", "{", "tx.send(AppEvent::ContinueSafetyRecourse {");
  ("src/chatwidget/safety_recourse.rs", 125, "OpenFeedbackConsent", "{", "tx.send(AppEvent::OpenFeedbackConsent {");
  ("src/chatwidget/security_setup.rs", 72, "OpenUrlInBrowser", "{", "tx.send(AppEvent::OpenUrlInBrowser {");
  ("src/chatwidget/service_tiers.rs", 65, "ToggleCloudServiceTier", "{", "self.app_event_tx.send(AppEvent::ToggleCloudServiceTier {");
  ("src/chatwidget/service_tiers.rs", 157, "CodexOp", "(", ".send(AppEvent::CodexOp(AppCommand::override_turn_context(");
  ("src/chatwidget/service_tiers.rs", 170, "PersistServiceTierSelection", "{", ".send(AppEvent::PersistServiceTierSelection { service_tier });");
  ("src/chatwidget/session_flow.rs", 43, "ApplyBackendBannerFallback", "{", ".send(AppEvent::ApplyBackendBannerFallback { thread_id });");
  ("src/chatwidget/session_flow.rs", 188, "RefreshWindowsSandbox", "{", "self.app_event_tx.send(AppEvent::RefreshWindowsSandbox {");
  ("src/chatwidget/session_flow.rs", 247, "Provider", "(", "self.app_event_tx.send(AppEvent::Provider(event));");
  ("src/chatwidget/session_flow.rs", 451, "InsertHistoryCell", "(", "self.app_event_tx.send(AppEvent::InsertHistoryCell(Box::new(");
  ("src/chatwidget/session_flow.rs", 518, "InsertHistoryCell", "(", "self.app_event_tx.send(AppEvent::InsertHistoryCell(Box::new(");
  ("src/chatwidget/session_model_selection.rs", 34, "AstraSelectedFromModelPicker", "{", "Some(thread_id) => AppEvent::AstraSelectedFromModelPicker {");
  ("src/chatwidget/session_model_selection.rs", 45, "UpdateModel", "(", "Self::UpdateModel => AppEvent::UpdateModel(model),");
  ("src/chatwidget/session_model_selection.rs", 46, "ApplyModelSelection", "{", "Self::ApplyModelSelection { effort } => AppEvent::ApplyModelSelection { model, effort },");
  ("src/chatwidget/session_model_selection.rs", 48, "ApplyAdvancedReasoning", "{", "AppEvent::ApplyAdvancedReasoning { model, effort }");
  ("src/chatwidget/session_model_selection.rs", 53, "SelectSessionModel", "{", "} => AppEvent::SelectSessionModel {");
  ("src/chatwidget/session_model_selection.rs", 148, "InsertHistoryCell", "(", "tx.send(scoped(AppEvent::InsertHistoryCell(Box::new(");
  ("src/chatwidget/settings.rs", 309, "SettingsSelectionClosed", "", "self.app_event_tx.send(AppEvent::SettingsSelectionClosed);");
  ("src/chatwidget/settings.rs", 410, "DisableUnavailableDaybreak", "{", ".send(AppEvent::DisableUnavailableDaybreak {");
  ("src/chatwidget/settings.rs", 738, "RefreshWindowsSandbox", "{", ".send(AppEvent::RefreshWindowsSandbox { thread_id });");
  ("src/chatwidget/settings.rs", 940, "SubmitThreadOp", "{", "self.app_event_tx.send(AppEvent::SubmitThreadOp {");
  ("src/chatwidget/settings_popups.rs", 28, "FetchExperimentalFeatures", "{", "self.app_event_tx.send(AppEvent::FetchExperimentalFeatures {");
  ("src/chatwidget/skills.rs", 44, "OpenSkillsList", "", "tx.send(AppEvent::OpenSkillsList);");
  ("src/chatwidget/skills.rs", 53, "OpenManageSkillsPopup", "", "tx.send(AppEvent::OpenManageSkillsPopup);");
  ("src/chatwidget/slash_dispatch.rs", 70, "ArchiveSideThread", "{", "Some(thread_id) => AppEvent::ArchiveSideThread { thread_id, key },");
  ("src/chatwidget/slash_dispatch.rs", 71, "ArchiveCurrentThread", "", "None => AppEvent::ArchiveCurrentThread,");
  ("src/chatwidget/slash_dispatch.rs", 201, "StartSide", "{", "self.app_event_tx.send(AppEvent::StartSide {");
  ("src/chatwidget/slash_dispatch.rs", 230, "RawOutputModeChanged", "{", ".send(AppEvent::RawOutputModeChanged { enabled });");
  ("src/chatwidget/slash_dispatch.rs", 370, "PersistDaybreakSelection", "{", "self.app_event_tx.send(AppEvent::PersistDaybreakSelection {");
  ("src/chatwidget/slash_dispatch.rs", 376, "OpenFeedback", "", "self.app_event_tx.send(AppEvent::OpenFeedback);");
  ("src/chatwidget/slash_dispatch.rs", 384, "RequestSideArchive", "(", "self.app_event_tx.send(AppEvent::RequestSideArchive(target));");
  ("src/chatwidget/slash_dispatch.rs", 396, "Logout", "", "self.app_event_tx.send(AppEvent::Logout);");
  ("src/chatwidget/slash_dispatch.rs", 440, "Logout", "", "AppEvent::Logout");
  ("src/chatwidget/slash_dispatch.rs", 442, "DeleteCurrentThread", "", "AppEvent::DeleteCurrentThread");
  ("src/chatwidget/slash_dispatch.rs", 455, "ClearUi", "{", "self.app_event_tx.send(AppEvent::ClearUi { name: None });");
  ("src/chatwidget/slash_dispatch.rs", 458, "OpenResumePicker", "", "self.app_event_tx.send(AppEvent::OpenResumePicker);");
  ("src/chatwidget/slash_dispatch.rs", 474, "OpenDesktopThread", "{", ".send(AppEvent::OpenDesktopThread { thread_id });");
  ("src/chatwidget/slash_dispatch.rs", 507, "GenerateRecap", "{", ".send(AppEvent::GenerateRecap { thread_id });");
  ("src/chatwidget/slash_dispatch.rs", 541, "OpenThreadGoalMenu", "{", ".send(AppEvent::OpenThreadGoalMenu { thread_id });");
  ("src/chatwidget/slash_dispatch.rs", 551, "VoiceControl", "{", "self.app_event_tx.send(AppEvent::VoiceControl {");
  ("src/chatwidget/slash_dispatch.rs", 561, "Dot", "(", ".send(AppEvent::Dot(crate::dot::Event::Open(");
  ("src/chatwidget/slash_dispatch.rs", 566, "OpenAgentsOverview", "", "self.app_event_tx.send(AppEvent::OpenAgentsOverview);");
  ("src/chatwidget/slash_dispatch.rs", 569, "OpenAgentPicker", "", "self.app_event_tx.send(AppEvent::OpenAgentPicker);");
  ("src/chatwidget/slash_dispatch.rs", 575, "OpenPermissionsPopup", "", "self.app_event_tx.send(AppEvent::OpenPermissionsPopup);");
  ("src/chatwidget/slash_dispatch.rs", 620, "BeginWindowsSandboxElevatedSetup", "{", ".send(AppEvent::BeginWindowsSandboxElevatedSetup {");
  ("src/chatwidget/slash_dispatch.rs", 655, "OpenDiff", "{", "self.app_event_tx.send(AppEvent::OpenDiff {");
  ("src/chatwidget/slash_dispatch.rs", 668, "OpenExternalAgentConfigMigration", "", ".send(AppEvent::OpenExternalAgentConfigMigration);");
  ("src/chatwidget/slash_dispatch.rs", 673, "OpenDaemonMenu", "", "SlashCommand::Daemon => self.app_event_tx.send(AppEvent::OpenDaemonMenu),");
  ("src/chatwidget/slash_dispatch.rs", 674, "RemoteControl", "(", "SlashCommand::Rc => self.app_event_tx.send(AppEvent::RemoteControl(");
  ("src/chatwidget/slash_dispatch.rs", 677, "OpenWarnings", "", "SlashCommand::Warnings => self.app_event_tx.send(AppEvent::OpenWarnings),");
  ("src/chatwidget/slash_dispatch.rs", 682, "RefreshRateLimits", "{", "self.app_event_tx.send(AppEvent::RefreshRateLimits {");
  ("src/chatwidget/slash_dispatch.rs", 720, "RefreshConfigReasoningSummary", "", ".send(AppEvent::RefreshConfigReasoningSummary);");
  ("src/chatwidget/slash_dispatch.rs", 752, "RefreshPluginMentions", "", "self.app_event_tx.send(AppEvent::RefreshPluginMentions);");
  ("src/chatwidget/slash_dispatch.rs", 961, "SettingsSelectionClosed", "", "self.app_event_tx.send(AppEvent::SettingsSelectionClosed);");
  ("src/chatwidget/slash_dispatch.rs", 965, "SettingsSelectionClosed", "", "self.app_event_tx.send(AppEvent::SettingsSelectionClosed);");
  ("src/chatwidget/slash_dispatch.rs", 969, "SettingsSelectionClosed", "", "self.app_event_tx.send(AppEvent::SettingsSelectionClosed);");
  ("src/chatwidget/slash_dispatch.rs", 977, "ResolvePermissionProfile", "{", "self.app_event_tx.send(AppEvent::ResolvePermissionProfile {");
  ("src/chatwidget/slash_dispatch.rs", 984, "ExportTranscript", "{", "self.app_event_tx.send(AppEvent::ExportTranscript {");
  ("src/chatwidget/slash_dispatch.rs", 1000, "OpenAnalytics", "{", ".send(AppEvent::OpenAnalytics { view: Some(view) }),");
  ("src/chatwidget/slash_dispatch.rs", 1011, "OpenRealtimeSettings", "", "\"settings\" => self.app_event_tx.send(AppEvent::OpenRealtimeSettings),");
  ("src/chatwidget/slash_dispatch.rs", 1012, "VoiceControl", "{", "\"mute\" => self.app_event_tx.send(AppEvent::VoiceControl {");
  ("src/chatwidget/slash_dispatch.rs", 1016, "VoiceControl", "{", "\"stop\" => self.app_event_tx.send(AppEvent::VoiceControl {");
  ("src/chatwidget/slash_dispatch.rs", 1060, "StartMcpLogin", "{", "self.app_event_tx.send(AppEvent::StartMcpLogin {");
  ("src/chatwidget/slash_dispatch.rs", 1123, "ClearUi", "{", "self.app_event_tx.send(AppEvent::ClearUi {");
  ("src/chatwidget/slash_dispatch.rs", 1176, "OpenThreadGoalEditor", "{", "self.app_event_tx.send(AppEvent::OpenThreadGoalEditor {");
  ("src/chatwidget/slash_dispatch.rs", 1204, "ClearThreadGoal", "{", ".send(AppEvent::ClearThreadGoal { thread_id });");
  ("src/chatwidget/slash_dispatch.rs", 1208, "SetThreadGoalStatus", "{", ".send(AppEvent::SetThreadGoalStatus { thread_id, status });");
  ("src/chatwidget/slash_dispatch.rs", 1258, "SetThreadGoalDraft", "{", "self.app_event_tx.send(AppEvent::SetThreadGoalDraft {");
  ("src/chatwidget/slash_dispatch.rs", 1293, "ResumeSessionByIdOrName", "(", ".send(AppEvent::ResumeSessionByIdOrName(args));");
  ("src/chatwidget/slash_dispatch.rs", 1301, "PetDisabled", "", "self.app_event_tx.send(AppEvent::PetDisabled);");
  ("src/chatwidget/status_surfaces.rs", 743, "StatusLineBranchUpdated", "{", "tx.send(AppEvent::StatusLineBranchUpdated { cwd, branch });");
  ("src/chatwidget/status_surfaces.rs", 759, "StatusLineGitSummaryUpdated", "{", "tx.send(AppEvent::StatusLineGitSummaryUpdated {");
  ("src/chatwidget/status_surfaces.rs", 780, "RefreshStatusLineWorkspaceHeadline", "{", ".send(AppEvent::RefreshStatusLineWorkspaceHeadline { request_id });");
  ("src/chatwidget/status_view.rs", 106, "CopySelection", "{", "self.tx.send(AppEvent::CopySelection {");
  ("src/chatwidget/status_view.rs", 295, "OpenUrlInBrowser", "{", "self.tx.send(AppEvent::OpenUrlInBrowser { url: url.into() });");
  ("src/chatwidget/statusline_reader.rs", 83, "StatuslineRead", "(", "sender.send(AppEvent::StatuslineRead(Self { token, step }));");
  ("src/chatwidget/statusline_reader_tests.rs", 60, "StatuslineRead", "(", "AppEvent::StatuslineRead(read) => Some(read),");
  ("src/chatwidget/statusline_reader_tests.rs", 98, "RefreshStatusLineWorkspaceHeadline", "{", ".any(|event| matches!(event, AppEvent::RefreshStatusLineWorkspaceHeadline { .. }))");
  ("src/chatwidget/statusline_reader_tests.rs", 100, "RefreshThreadUsage", "{", "assert!(events.iter().any(|event| matches!(event, AppEvent::RefreshThreadUsage { thread_id, .. } if *thread_id == thread)));");
  ("src/chatwidget/statusline_reader_tests.rs", 275, "StatuslineRead", "(", "if let AppEvent::StatuslineRead(event) = event {");
  ("src/chatwidget/streaming.rs", 84, "ConsolidateProposedPlan", "(", ".send(AppEvent::ConsolidateProposedPlan(source));");
  ("src/chatwidget/streaming.rs", 176, "ConsolidateAgentMessage", "{", "self.app_event_tx.send(AppEvent::ConsolidateAgentMessage {");
  ("src/chatwidget/streaming.rs", 203, "StopCommitAnimation", "", "self.app_event_tx.send(AppEvent::StopCommitAnimation);");
  ("src/chatwidget/streaming.rs", 350, "StartCommitAnimation", "", "self.app_event_tx.send(AppEvent::StartCommitAnimation);");
  ("src/chatwidget/streaming.rs", 396, "ConsolidateProposedPlan", "(", ".send(AppEvent::ConsolidateProposedPlan(source));");
  ("src/chatwidget/streaming.rs", 404, "ConsolidateProposedPlan", "(", ".send(AppEvent::ConsolidateProposedPlan(source));");
  ("src/chatwidget/streaming.rs", 724, "CorrectFlushedAgentMessage", "{", ".send(AppEvent::CorrectFlushedAgentMessage {");
  ("src/chatwidget/streaming.rs", 780, "SyncThreadGitBranch", "{", "tx.send(AppEvent::SyncThreadGitBranch {");
  ("src/chatwidget/streaming.rs", 845, "StopCommitAnimation", "", "self.app_event_tx.send(AppEvent::StopCommitAnimation);");
  ("src/chatwidget/streaming.rs", 932, "StartCommitAnimation", "", "self.app_event_tx.send(AppEvent::StartCommitAnimation);");
  ("src/chatwidget/tests/app_server.rs", 328, "ConfirmSafetyBufferedRetry", "{", "Ok(AppEvent::ConfirmSafetyBufferedRetry {");
  ("src/chatwidget/tests/app_server.rs", 338, "RetrySafetyBufferedTurn", "{", "Ok(AppEvent::RetrySafetyBufferedTurn { .. }) => {");
  ("src/chatwidget/tests/app_server.rs", 376, "OpenUrlInBrowser", "{", "Ok(AppEvent::OpenUrlInBrowser { url }) => break url,");
  ("src/chatwidget/tests/app_server.rs", 405, "RetrySafetyBufferedTurn", "{", "assert!(!matches!(event, AppEvent::RetrySafetyBufferedTurn { .. }));");
  ("src/chatwidget/tests/app_server.rs", 412, "RetrySafetyBufferedTurn", "{", "Ok(AppEvent::RetrySafetyBufferedTurn {");
  ("src/chatwidget/tests/app_server.rs", 455, "RetrySafetyBufferedTurn", "{", "assert!(!matches!(event, AppEvent::RetrySafetyBufferedTurn { .. }));");
  ("src/chatwidget/tests/app_server.rs", 726, "OpenUrlInBrowser", "{", "Ok(AppEvent::OpenUrlInBrowser { url }) if url == install_url");
  ("src/chatwidget/tests/app_server.rs", 731, "SubmitThreadOp", "{", "Ok(AppEvent::SubmitThreadOp {");
  ("src/chatwidget/tests/app_server.rs", 778, "SubmitThreadOp", "{", "Ok(AppEvent::SubmitThreadOp {");
  ("src/chatwidget/tests/app_server.rs", 1317, "SubmitFeedback", "{", "Ok(AppEvent::SubmitFeedback {");
  ("src/chatwidget/tests/app_server.rs", 1517, "InsertHistoryCell", "(", "AppEvent::InsertHistoryCell(cell) => Some(Arc::from(cell)),");
  ("src/chatwidget/tests/app_server.rs", 1543, "UpdateWarnings", "{", "AppEvent::UpdateWarnings { dismissed, .. } => Some(dismissed),");
  ("src/chatwidget/tests/app_server.rs", 1710, "InsertHistoryCell", "(", "if let AppEvent::InsertHistoryCell(cell) = event {");
  ("src/chatwidget/tests/app_server.rs", 2011, "ConsolidateAgentMessage", "{", "if let AppEvent::ConsolidateAgentMessage { source, .. } = event {");
  ("src/chatwidget/tests/app_server.rs", 2071, "ConsolidateAgentMessage", "{", "AppEvent::ConsolidateAgentMessage {");
  ("src/chatwidget/tests/app_server.rs", 2131, "CorrectFlushedAgentMessage", "{", "AppEvent::CorrectFlushedAgentMessage { cell, .. } => {");
  ("src/chatwidget/tests/app_server.rs", 2134, "ConsolidateAgentMessage", "{", "AppEvent::ConsolidateAgentMessage {");
  ("src/chatwidget/tests/app_server.rs", 2637, "Exit", "(", "assert_matches!(rx.try_recv(), Ok(AppEvent::Exit(ExitMode::Immediate)));");
  ("src/chatwidget/tests/app_server.rs", 2658, "FetchPermissionProfiles", "{", "let AppEvent::FetchPermissionProfiles { thread_cwd, .. } = rx.try_recv().unwrap() else {");
  ("src/chatwidget/tests/app_server.rs", 2677, "InsertHistoryCell", "(", "AppEvent::InsertHistoryCell(cell) => Some(Arc::from(cell)),");
  ("src/chatwidget/tests/approval_requests.rs", 425, "SubmitThreadOp", "{", "if let AppEvent::SubmitThreadOp {");
  ("src/chatwidget/tests/backend_banners_tests.rs", 61, "SendAddCreditsNudgeEmail", "{", ".is_ok_and(|event| matches!(event, AppEvent::SendAddCreditsNudgeEmail { .. }))");
  ("src/chatwidget/tests/backend_banners_tests.rs", 76, "SendAddCreditsNudgeEmail", "{", ".is_ok_and(|event| matches!(event, AppEvent::SendAddCreditsNudgeEmail { .. }))");
  ("src/chatwidget/tests/bedrock_catalog_tests.rs", 62, "OpenAdvancedReasoningPopup", "{", "AppEvent::OpenAdvancedReasoningPopup { model } => Some(model),");
  ("src/chatwidget/tests/bedrock_catalog_tests.rs", 75, "AstraSelectedFromModelPicker", "{", "AppEvent::AstraSelectedFromModelPicker {");
  ("src/chatwidget/tests/bedrock_catalog_tests.rs", 196, "PersistServiceTierSelection", "{", "matches!(event, AppEvent::PersistServiceTierSelection { service_tier }");
  ("src/chatwidget/tests/cloud_skill_tests.rs", 142, "RefreshCloudSkillPicker", "", ".filter(|event| matches!(event, AppEvent::RefreshCloudSkillPicker))");
  ("src/chatwidget/tests/cloud_skill_tests.rs", 299, "AppendMessageHistoryEntry", "{", "AppEvent::AppendMessageHistoryEntry { text, .. } => Some(text),");
  ("src/chatwidget/tests/completion_styling_tests.rs", 50, "InsertHistoryCell", "(", "AppEvent::InsertHistoryCell(cell)");
  ("src/chatwidget/tests/composer_submission.rs", 55, "InsertHistoryCell", "(", "AppEvent::InsertHistoryCell(cell) if cell.copy_source() == Some(\"Later\") => Some(cell),");
  ("src/chatwidget/tests/composer_submission.rs", 114, "InsertRecoveredHistoryCell", "{", "AppEvent::InsertRecoveredHistoryCell { cell, order }");
  ("src/chatwidget/tests/composer_submission.rs", 134, "InsertHistoryCell", "(", "AppEvent::InsertHistoryCell(cell) if cell.as_any().is::<UserHistoryCell>() => {");
  ("src/chatwidget/tests/composer_submission.rs", 233, "InsertRecoveredHistoryCell", "{", "AppEvent::InsertRecoveredHistoryCell { cell, .. }");
  ("src/chatwidget/tests/composer_submission.rs", 234, "InsertHistoryCell", "(", "| AppEvent::InsertHistoryCell(cell) => cell");
  ("src/chatwidget/tests/composer_submission.rs", 414, "CodexOp", "(", ".any(|event| matches!(event, AppEvent::CodexOp(AppCommand::UserTurn { .. })))");
  ("src/chatwidget/tests/composer_submission.rs", 434, "InsertHistoryCell", "(", "AppEvent::InsertHistoryCell(cell) if cell.as_any().is::<UserHistoryCell>() => {");
  ("src/chatwidget/tests/composer_submission.rs", 437, "CodexOp", "(", "AppEvent::CodexOp(AppCommand::UserTurn {");
  ("src/chatwidget/tests/composer_submission.rs", 507, "FollowTranscript", "", ".filter(|event| matches!(event, AppEvent::FollowTranscript))");
  ("src/chatwidget/tests/composer_submission.rs", 534, "Dot", "(", "AppEvent::Dot(crate::dot::Event::Send {");
  ("src/chatwidget/tests/composer_submission.rs", 573, "Dot", "(", "AppEvent::Dot(crate::dot::Event::Send {");
  ("src/chatwidget/tests/composer_submission.rs", 645, "Dot", "(", "AppEvent::Dot(crate::dot::Event::Send {");
  ("src/chatwidget/tests/composer_submission.rs", 694, "InsertHistoryCell", "(", "if let AppEvent::InsertHistoryCell(cell) = event {");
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
   Upstream chatwidget/input_submission.rs
   submit_shell_command (line 63, cmd = command.trim(),
   Rust Unicode White_Space trim; empty cmd inserts the
   USER_SHELL_COMMAND_HELP info cell, chatwidget.rs lines
   490-491, and returns QueueDrain::Continue with no
   shell op; queued empty bang likewise reports help on
   dequeue and drains the next input,
   tests/slash_commands.rs
   queued_empty_bang_shell_reports_help_when_dequeued_
   and_drains_next_input).  The replica used OCaml
   String.trim (ASCII only), required length > 1 so a
   bare "!" fell through as a model prompt, ran an
   empty/Unicode-space-only command as a shell command,
   and ignored shell_commands_enabled at the chatwidget
   layer.  Now Codex_chatwidget trims via
   Codex_markdown_table_render.trim_whitespace, gates on
   the composer config, commits the help Notice cell
   for an empty command (immediately when idle, on
   dequeue when queued, then drains the next queued
   input), and never starts a turn or shell for it.
   Working spinner, approval overlay and bottom-pane
   semantics untouched. *)
let shell_command_pin =
  let nbsp = "\xc2\xa0" in
  let ideo = "\xe3\x80\x80" in
  let module W = Codex_chatwidget in
  let help_text =
    "Prefix a command with ! to run it locally Example: !ls"
  in
  let has_help chat =
    List.exists
      (function
        | Codex_history_cell.Notice { text } -> text = help_text
        | _ -> false)
      chat.W.transcript.committed
  in
  let chat, effects =
    W.handle_input_result (W.create ())
      (Codex_composer.Submitted "!")
  in
  effects = [ W.Redraw ] && has_help chat
  && chat.W.turn = W.Idle
  &&
  let chat, effects =
    W.handle_input_result (W.create ())
      (Codex_composer.Submitted ("!" ^ nbsp ^ ideo))
  in
  effects = [ W.Redraw ] && has_help chat
  &&
  let _chat, effects =
    W.handle_input_result (W.create ())
      (Codex_composer.Submitted
         ("!" ^ nbsp ^ "echo hi" ^ ideo))
  in
  effects = [ W.Run_shell "echo hi" ]
  &&
  let chat =
    { (W.create ()) with
       W.composer =
         Codex_composer.create
           ~config:Codex_composer.plain_text_config () }
  in
  let _chat, effects =
    W.handle_input_result chat
      (Codex_composer.Submitted "!ls")
  in
  effects = [ W.Start_turn "!ls" ]
  &&
  let chat =
    { (W.create ()) with
       W.turn = W.Running;
       W.input_queue =
         [ { W.text = ""; action = Codex_composer.Run_shell };
           { W.text = "hello after help";
              action = Codex_composer.Plain } ] }
  in
  let chat, effects = W.on_turn_complete chat in
  effects = [ W.Start_turn "hello after help" ]
  && has_help chat && chat.W.input_queue = []

let app_event_view_routing_composer_submission_pin =
  List.length embodied_entries = 700
  && count_form Struct_payload = 371
  && count_form Tuple_payload = 213
  && count_form Unit_or_reference = 116
  && List.length distinct_files = 116
  && count_variant "InsertHistoryCell" = 91
  && (match embodied_entries with
      | (path, line, variant, head, _) :: _ ->
          path = "src/app/view_routing.rs"
          && line = 300 && variant = "StatusLineWorkspaceHeadlineUpdated"
          && head = "{"
      | [] -> false)
  && (match List.nth embodied_entries 699 with
      | path, line, variant, head, _ ->
          path = "src/chatwidget/tests/composer_submission.rs" && line = 694
          && variant = "InsertHistoryCell"
          && head = "("
      | exception _ -> false)
  && List.for_all
       (fun (_, _, variant, _, _) ->
         Codex_app_event.is_variant variant)
       embodied_entries
  && shell_command_pin
