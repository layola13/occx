(* AppEvent occurrence semantics surface: second embodied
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
   chunk embodies occurrences 701..1,400
   (src/app/event_dispatch.rs:1276
   AppEvent::McpInventoryLoaded ..
   src/app/tests/mcp_login_tests.rs:297
   AppEvent::McpLoginStarted; struct-payload 439,
   tuple-payload 185, unit/reference 76; most
   frequent InsertHistoryCell 45,
   CodexOp 19,
   RateLimitsLoaded 15) across
   83 files, each entry carrying source, line,
   variant, payload-form head character and trimmed
   source line.  Next occurrence:
   src/app/tests/mcp_login_tests.rs:315
   AppEvent::InsertHistoryCell.  Embodied 1,400,
   residual 2,199 of 3,599.  No cross-track sums; this
   ledger counts event-dispatch branch occurrences only
   and says nothing about correctness, which the
   differential re-scan verifies.  ococ overlap: lib/bus.ml
   event semantics registered only, no replacement. *)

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
  ("src/app/event_dispatch.rs", 1276, "McpInventoryLoaded", "{", "AppEvent::McpInventoryLoaded {");
  ("src/app/event_dispatch.rs", 1283, "SideReplaySkillsLoaded", "{", "AppEvent::SideReplaySkillsLoaded { request_id, thread_id, cwd, result } => {");
  ("src/app/event_dispatch.rs", 1297, "CloudAccountLoginChecked", "{", "AppEvent::CloudAccountLoginChecked { backend, check_id, current } => {");
  ("src/app/event_dispatch.rs", 1300, "CloudAccountAccessLost", "{", "AppEvent::CloudAccountAccessLost { backend } => {");
  ("src/app/event_dispatch.rs", 1303, "CloudAccountSkillsLoaded", "{", "AppEvent::CloudAccountSkillsLoaded { backend, request_id, result } => {");
  ("src/app/event_dispatch.rs", 1306, "SkillsListLoaded", "{", "AppEvent::SkillsListLoaded { result, .. } => {");
  ("src/app/event_dispatch.rs", 1313, "FileSearchResult", "{", "AppEvent::FileSearchResult { query, matches } => {");
  ("src/app/event_dispatch.rs", 1316, "TaskSearchResult", "{", "AppEvent::TaskSearchResult {");
  ("src/app/event_dispatch.rs", 1329, "RefreshRateLimits", "{", "AppEvent::RefreshRateLimits { origin } => {");
  ("src/app/event_dispatch.rs", 1337, "RestoreBackgroundTerminals", "(", "AppEvent::RestoreBackgroundTerminals(thread_id) => {");
  ("src/app/event_dispatch.rs", 1343, "BackgroundTerminalsLoaded", "{", "AppEvent::BackgroundTerminalsLoaded { request_id, terminals }");
  ("src/app/event_dispatch.rs", 1347, "BackgroundTerminalsLoaded", "{", "AppEvent::BackgroundTerminalsLoaded { request_id, terminals } => {");
  ("src/app/event_dispatch.rs", 1350, "RefreshThreadUsage", "{", "AppEvent::RefreshThreadUsage {");
  ("src/app/event_dispatch.rs", 1356, "RefreshStatusLineWorkspaceHeadline", "{", "AppEvent::RefreshStatusLineWorkspaceHeadline { request_id } => {");
  ("src/app/event_dispatch.rs", 1359, "SendAddCreditsNudgeEmail", "{", "AppEvent::SendAddCreditsNudgeEmail { credit_type } => {");
  ("src/app/event_dispatch.rs", 1367, "AddCreditsNudgeEmailFinished", "{", "AppEvent::AddCreditsNudgeEmailFinished { request_id, result } => {");
  ("src/app/event_dispatch.rs", 1371, "OpenAnalytics", "{", "AppEvent::OpenAnalytics { .. } if crate::analytics::member_usage_hidden() => {");
  ("src/app/event_dispatch.rs", 1374, "OpenAnalytics", "{", "AppEvent::OpenAnalytics { .. }");
  ("src/app/event_dispatch.rs", 1379, "OpenAnalytics", "{", "AppEvent::OpenAnalytics { view: summary_view } => {");
  ("src/app/event_dispatch.rs", 1397, "OpenRateLimitResetCredits", "=", "AppEvent::OpenRateLimitResetCredits => {");
  ("src/app/event_dispatch.rs", 1404, "OpenRateLimitResetConfirmation", "{", "AppEvent::OpenRateLimitResetConfirmation {");
  ("src/app/event_dispatch.rs", 1421, "ConsumeRateLimitResetCredit", "{", "AppEvent::ConsumeRateLimitResetCredit {");
  ("src/app/event_dispatch.rs", 1437, "RateLimitResetCreditConsumed", "{", "AppEvent::RateLimitResetCreditConsumed {");
  ("src/app/event_dispatch.rs", 1465, "ThreadUsageLoaded", "{", "AppEvent::ThreadUsageLoaded {");
  ("src/app/event_dispatch.rs", 1472, "AgentsOverviewUsageLoaded", "{", "AppEvent::AgentsOverviewUsageLoaded { thread_id, request_id, result } => {");
  ("src/app/event_dispatch.rs", 1475, "CommitPendingUsageOutput", "=", "AppEvent::CommitPendingUsageOutput => {");
  ("src/app/event_dispatch.rs", 1478, "CommitPendingUsageOutputAfterStreamShutdown", "=", "AppEvent::CommitPendingUsageOutputAfterStreamShutdown => {");
  ("src/app/event_dispatch.rs", 1481, "ConnectorsLoaded", "{", "AppEvent::ConnectorsLoaded {");
  ("src/app/event_dispatch.rs", 1495, "InstalledConnectorMentionsLoaded", "{", "AppEvent::InstalledConnectorMentionsLoaded {");
  ("src/app/event_dispatch.rs", 1509, "ScopedModelPicker", "{", "AppEvent::ScopedModelPicker { .. } | AppEvent::AstraSelectedFromModelPicker { .. } => unreachable!(\"picker event unwrapped\"),");
  ("src/app/event_dispatch.rs", 1509, "AstraSelectedFromModelPicker", "{", "AppEvent::ScopedModelPicker { .. } | AppEvent::AstraSelectedFromModelPicker { .. } => unreachable!(\"picker event unwrapped\"),");
  ("src/app/event_dispatch.rs", 1510, "BackgroundVoiceError", "{", "AppEvent::BackgroundVoiceError { thread_id, message } => {");
  ("src/app/event_dispatch.rs", 1517, "RealtimeConversationStateChanged", "=", "AppEvent::RealtimeConversationStateChanged => {");
  ("src/app/event_dispatch.rs", 1520, "ResetRemovedVoice", "(", "AppEvent::ResetRemovedVoice(key, thread_id, revoked, ready) => {");
  ("src/app/event_dispatch.rs", 1523, "RealtimeSleepStopTimeout", "{", "AppEvent::RealtimeSleepStopTimeout { thread_id, attempt_id } => {");
  ("src/app/event_dispatch.rs", 1528, "RealtimeSessionLockStopped", "{", "AppEvent::RealtimeSessionLockStopped { thread_id } => {");
  ("src/app/event_dispatch.rs", 1533, "RealtimeWebrtcOfferCreated", "{", "AppEvent::RealtimeWebrtcOfferCreated {");
  ("src/app/event_dispatch.rs", 1544, "CloudRealtimeAttached", "{", "AppEvent::CloudRealtimeAttached {");
  ("src/app/event_dispatch.rs", 1555, "CloudRealtimeStopFailed", "{", "AppEvent::CloudRealtimeStopFailed { thread_id, attempt_id, error } => {");
  ("src/app/event_dispatch.rs", 1568, "RealtimeWebrtcConnected", "{", "AppEvent::RealtimeWebrtcConnected {");
  ("src/app/event_dispatch.rs", 1577, "SettingsSelectionClosed", "=", "AppEvent::SettingsSelectionClosed => {");
  ("src/app/event_dispatch.rs", 1589, "SettingsSelectionSettled", ")", "self.chat_widget.event_sender().send(AppEvent::SettingsSelectionSettled);");
  ("src/app/event_dispatch.rs", 1591, "SettingsSelectionSettled", "=", "AppEvent::SettingsSelectionSettled => {");
  ("src/app/event_dispatch.rs", 1642, "FetchPermissionProfiles", "{", "AppEvent::FetchPermissionProfiles { request_id, thread_cwd } => {");
  ("src/app/event_dispatch.rs", 1653, "PermissionProfilesLoaded", "{", "AppEvent::PermissionProfilesLoaded { request_id, result } => {");
  ("src/app/event_dispatch.rs", 1656, "SyncModelCatalog", "=", "AppEvent::SyncModelCatalog => {");
  ("src/app/event_dispatch.rs", 1659, "FetchModels", "{", "AppEvent::FetchModels { request_id } => {");
  ("src/app/event_dispatch.rs", 1667, "ModelsLoaded", "{", "AppEvent::ModelsLoaded { request_id, result: Ok(models) }");
  ("src/app/event_dispatch.rs", 1678, "ApiKeyCompatModelsLoaded", "{", "AppEvent::ApiKeyCompatModelsLoaded { request_id, result: Ok(checked.await) }");
  ("src/app/event_dispatch.rs", 1681, "OpenReasoningPopup", "{", "AppEvent::OpenReasoningPopup { model } => {");
  ("src/app/event_dispatch.rs", 1684, "OpenAdvancedReasoningPopup", "{", "AppEvent::OpenAdvancedReasoningPopup { model } => {");
  ("src/app/event_dispatch.rs", 1687, "OpenAllModelsPopup", "=", "AppEvent::OpenAllModelsPopup => {");
  ("src/app/event_dispatch.rs", 1690, "OpenFullAccessConfirmation", "{", "AppEvent::OpenFullAccessConfirmation {");
  ("src/app/event_dispatch.rs", 1701, "OpenFeedbackNote", "{", "AppEvent::OpenFeedbackNote {");
  ("src/app/event_dispatch.rs", 1714, "OpenFeedbackConsent", "{", "AppEvent::OpenFeedbackConsent { category, share } => {");
  ("src/app/event_dispatch.rs", 1717, "SubmitFeedback", "{", "AppEvent::SubmitFeedback {");
  ("src/app/event_dispatch.rs", 1726, "CloudFeedbackReady", "(", "AppEvent::CloudFeedbackReady(key, cell) => {");
  ("src/app/event_dispatch.rs", 1729, "OpenWindowsSandboxEnablePrompt", "{", "AppEvent::OpenWindowsSandboxEnablePrompt {");
  ("src/app/event_dispatch.rs", 1736, "OpenWindowsSandboxFallbackPrompt", "{", "AppEvent::OpenWindowsSandboxFallbackPrompt {");
  ("src/app/event_dispatch.rs", 1760, "OpenQuickDialEditor", "{", "AppEvent::OpenQuickDialEditor { target, dial } => {");
  ("src/app/event_dispatch.rs", 1763, "OpenQuickDialSavePicker", "(", "AppEvent::OpenQuickDialSavePicker(dial) => {");
  ("src/app/event_dispatch.rs", 1766, "ConfirmQuickDial", "{", "AppEvent::ConfirmQuickDial { slot, dial } => self.chat_widget.confirm_quick_dial(slot, dial),");
  ("src/app/event_dispatch.rs", 1767, "RecallQuickDial", "{", "AppEvent::RecallQuickDial { slot, thread_id } => {");
  ("src/app/event_dispatch.rs", 1772, "CyberModelAutoReviewNotice", "=", "AppEvent::CyberModelAutoReviewNotice => {");
  ("src/app/event_dispatch.rs", 1777, "PluginUninstallLoaded", "{", "AppEvent::PluginUninstallLoaded {");
  ("src/app/event_dispatch.rs", 1800, "RefreshCloudSkillPicker", "=", "AppEvent::RefreshCloudSkillPicker => {");
  ("src/app/event_dispatch.rs", 1805, "RefreshCloudPluginPicker", "=", "AppEvent::RefreshCloudPluginPicker => {");
  ("src/app/event_dispatch.rs", 1813, "RefreshPluginMentions", "=", "AppEvent::RefreshPluginMentions => {");
  ("src/app/event_dispatch.rs", 1816, "PluginMentionsLoaded", "{", "AppEvent::PluginMentionsLoaded { mut result, .. } => {");
  ("src/app/event_dispatch.rs", 1827, "OpenCloudPluginDetail", "{", "AppEvent::OpenCloudPluginDetail { thread_id, plugin_id } => {");
  ("src/app/event_dispatch.rs", 1834, "OpenCloudPluginsList", "{", "AppEvent::OpenCloudPluginsList { thread_id } => {");
  ("src/app/event_dispatch.rs", 1841, "OpenRealtimeSoundDevices", "=", "AppEvent::OpenRealtimeSoundDevices => self.chat_widget.open_realtime_sound_devices(),");
  ("src/app/event_dispatch.rs", 1842, "OpenRealtimeVoices", "|", "AppEvent::OpenRealtimeVoices | AppEvent::PersistRealtimeVoiceSelection { .. }");
  ("src/app/event_dispatch.rs", 1842, "PersistRealtimeVoiceSelection", "{", "AppEvent::OpenRealtimeVoices | AppEvent::PersistRealtimeVoiceSelection { .. }");
  ("src/app/event_dispatch.rs", 1850, "OpenRealtimeVoices", "=", "AppEvent::OpenRealtimeVoices => self.load_realtime_voices(app_server),");
  ("src/app/event_dispatch.rs", 1851, "RealtimeVoicesLoaded", "{", "AppEvent::RealtimeVoicesLoaded { origin, result } => {");
  ("src/app/event_dispatch.rs", 1865, "OpenRealtimeDevicePicker", "{", "AppEvent::OpenRealtimeDevicePicker { kind } => self.list_realtime_devices(kind),");
  ("src/app/event_dispatch.rs", 1866, "OpenRealtimeInputChannels", "{", "AppEvent::OpenRealtimeInputChannels { device } => self.chat_widget.open_realtime_input_channels(device),");
  ("src/app/event_dispatch.rs", 1867, "RealtimeDevicesListed", "{", "AppEvent::RealtimeDevicesListed { origin, kind, result } => {");
  ("src/app/event_dispatch.rs", 1875, "PersistRealtimeVoiceSelection", "{", "AppEvent::PersistRealtimeVoiceSelection { voice } => {");
  ("src/app/event_dispatch.rs", 1878, "RealtimeVoiceSaved", "{", "AppEvent::RealtimeVoiceSaved { origin, result } => {");
  ("src/app/event_dispatch.rs", 1893, "ToggleCloudServiceTier", "{", "AppEvent::ToggleCloudServiceTier { thread_id, tier } => {");
  ("src/app/event_dispatch.rs", 1926, "FetchExperimentalFeatures", "{", "AppEvent::FetchExperimentalFeatures { thread_id, response_tx } => {");
  ("src/app/event_dispatch.rs", 1929, "SaveExperimentalFeatures", "{", "AppEvent::SaveExperimentalFeatures { thread_id, updates, response_tx } => {");
  ("src/app/event_dispatch.rs", 1932, "UpdateRateLimitSwitchPromptHidden", "(", "AppEvent::UpdateRateLimitSwitchPromptHidden(hidden) => {");
  ("src/app/event_dispatch.rs", 1935, "Dot", "(", "AppEvent::Dot(_) => unreachable!(\"Dot events have a separate dispatch path\"),");
  ("src/app/event_dispatch.rs", 1936, "OpenAgentsOverview", "=", "AppEvent::OpenAgentsOverview => self.open_agents_overview(app_server),");
  ("src/app/event_dispatch.rs", 1937, "GuardAgentsTaskKey", "(", "AppEvent::GuardAgentsTaskKey(key) => {");
  ("src/app/event_dispatch.rs", 1942, "OpenAgentsOverviewFromKey", "(", "AppEvent::OpenAgentsOverviewFromKey(key) => {");
  ("src/app/event_dispatch.rs", 1945, "SearchAgentsOverview", "(", "AppEvent::SearchAgentsOverview(id, limit) => {");
  ("src/app/event_dispatch.rs", 1948, "AgentsOverviewSearchPage", "{", "AppEvent::AgentsOverviewSearchPage { id, backend_id, rows, cursor, ok } => {");
  ("src/app/event_dispatch.rs", 1951, "ShowMoreAgentsOverview", "=", "AppEvent::ShowMoreAgentsOverview => self.show_more_agents_overview(app_server),");
  ("src/app/event_dispatch.rs", 1952, "RefreshViewedThread", "{", "AppEvent::RefreshViewedThread { backend_id, thread_id, revision } => {");
  ("src/app/event_dispatch.rs", 1959, "AgentsOverviewGroupsUpdated", "=", "AppEvent::AgentsOverviewGroupsUpdated => self.repaint_agents_overview(),");
  ("src/app/event_dispatch.rs", 1960, "AgentsOverviewThreadsLoaded", "{", "AppEvent::AgentsOverviewThreadsLoaded { request_id, result } => {");
  ("src/app/event_dispatch.rs", 1963, "SelectAgentsOverviewThread", "{", "AppEvent::SelectAgentsOverviewThread { thread_id }");
  ("src/app/event_dispatch.rs", 1965, "ForkAgentsOverviewThreadReady", "{", "AppEvent::ForkAgentsOverviewThreadReady { .. } => unreachable!(\"normalized above\"),");
  ("src/app/event_dispatch.rs", 1966, "RenameAgentsOverviewThread", "{", "AppEvent::RenameAgentsOverviewThread { thread_id, name } => {");
  ("src/app/event_dispatch.rs", 1970, "ToggleAgentsOverviewPin", "{", "AppEvent::ToggleAgentsOverviewPin { thread_id, pinned, target } => {");
  ("src/app/event_dispatch.rs", 1975, "AgentsOverviewPinToggled", "{", "AppEvent::AgentsOverviewPinToggled {");
  ("src/app/event_dispatch.rs", 1986, "ThreadTitleStarted", "{", "AppEvent::ThreadTitleStarted {");
  ("src/app/event_dispatch.rs", 2013, "GeneratedThreadTitle", "{", "AppEvent::GeneratedThreadTitle {");
  ("src/app/event_dispatch.rs", 2037, "HideAgentsOverviewThread", "{", "AppEvent::HideAgentsOverviewThread { thread_id } => {");
  ("src/app/event_dispatch.rs", 2042, "ConfirmAgentsOverviewAction", "{", "AppEvent::ConfirmAgentsOverviewAction { thread_id, action } => {");
  ("src/app/event_dispatch.rs", 2045, "DiscoverSidebarAgents", "(", "AppEvent::DiscoverSidebarAgents(root) => {");
  ("src/app/event_dispatch.rs", 2051, "SavedChatReleased", "{", "AppEvent::SavedChatReleased { target, request } => {");
  ("src/app/event_dispatch.rs", 2054, "OpenSidebarDocument", "{", "AppEvent::OpenSidebarDocument { fallback_for, backend_id, source, focused_thread, link } => {");
  ("src/app/event_dispatch.rs", 2064, "OpenModelSidebarDocument", "{", "AppEvent::OpenModelSidebarDocument { backend, thread_id, document } => {");
  ("src/app/event_dispatch.rs", 2075, "SidebarDocumentLoaded", "{", "AppEvent::SidebarDocumentLoaded { backend_id, parent, tab, request, local_file, result } => {");
  ("src/app/event_dispatch.rs", 2099, "SidebarFilesLoaded", "{", "AppEvent::SidebarFilesLoaded { backend_id, parent, request, page } => {");
  ("src/app/event_dispatch.rs", 2120, "OpenSkillsList", "=", "AppEvent::OpenSkillsList => {");
  ("src/app/event_dispatch.rs", 2123, "OpenManageSkillsPopup", "=", "AppEvent::OpenManageSkillsPopup => {");
  ("src/app/event_dispatch.rs", 2126, "SetHookEnabled", "{", "AppEvent::SetHookEnabled { key, enabled } => {");
  ("src/app/event_dispatch.rs", 2129, "TrustHook", "{", "AppEvent::TrustHook { key, current_hash } => {");
  ("src/app/event_dispatch.rs", 2132, "TrustHooks", "{", "AppEvent::TrustHooks { updates } => {");
  ("src/app/event_dispatch.rs", 2135, "HookTrusted", "{", "AppEvent::HookTrusted { result } => {");
  ("src/app/event_dispatch.rs", 2140, "OpenReviewCustomPrompt", "=", "AppEvent::OpenReviewCustomPrompt => {");
  ("src/app/event_dispatch.rs", 2143, "SubmitUserMessageWithMode", "{", "AppEvent::SubmitUserMessageWithMode {");
  ("src/app/event_dispatch.rs", 2150, "ManageSkillsClosed", "=", "AppEvent::ManageSkillsClosed => {");
  ("src/app/event_dispatch.rs", 2153, "FullScreenUserVerificationRequest", "(", "AppEvent::FullScreenUserVerificationRequest(request) => {");
  ("src/app/event_dispatch.rs", 2161, "FullScreenApprovalRequest", "(", "AppEvent::FullScreenApprovalRequest(request) => match request {");
  ("src/app/event_dispatch.rs", 2224, "StatusLineBranchUpdated", "{", "AppEvent::StatusLineBranchUpdated { cwd, branch } => {");
  ("src/app/event_dispatch.rs", 2228, "StatusLineGitSummaryUpdated", "{", "AppEvent::StatusLineGitSummaryUpdated { task, summary } => {");
  ("src/app/event_dispatch.rs", 2232, "StatusLineWorkspaceHeadlineUpdated", "{", "AppEvent::StatusLineWorkspaceHeadlineUpdated { request_id, result } => {");
  ("src/app/event_dispatch.rs", 2240, "StatusLineSetupCancelled", "=", "AppEvent::StatusLineSetupCancelled => {");
  ("src/app/event_dispatch.rs", 2244, "TerminalTitleSetupPreview", "{", "AppEvent::TerminalTitleSetupPreview { items } => {");
  ("src/app/event_dispatch.rs", 2247, "TerminalTitleSetupCancelled", "=", "AppEvent::TerminalTitleSetupCancelled => {");
  ("src/app/event_dispatch.rs", 2251, "Provider", "(", "AppEvent::Provider(event) => super::provider::handle(self, tui, app_server, event),");
  ("src/app/event_dispatch.rs", 2252, "OpenConfigEditor", "(", "AppEvent::OpenConfigEditor(handoff) => {");
  ("src/app/event_dispatch.rs", 2274, "TestConfigNotification", "=", "AppEvent::TestConfigNotification => self.schedule_config_notification_test(),");
  ("src/app/event_dispatch.rs", 2275, "SendConfigTestNotification", "{", "AppEvent::SendConfigTestNotification { generation } => {");
  ("src/app/event_dispatch.rs", 2278, "SyntaxThemePreviewed", "=", "AppEvent::SyntaxThemePreviewed => {");
  ("src/app/event_dispatch.rs", 2282, "OpenKeymapActionMenu", "{", "AppEvent::OpenKeymapActionMenu { context, action } => {");
  ("src/app/event_dispatch.rs", 2286, "OpenKeymapReplaceBindingMenu", "{", "AppEvent::OpenKeymapReplaceBindingMenu { context, action } => {");
  ("src/app/event_dispatch.rs", 2290, "OpenKeymapCapture", "{", "AppEvent::OpenKeymapCapture {");
  ("src/app/event_dispatch.rs", 2304, "OpenKeymapDebug", "=", "AppEvent::OpenKeymapDebug => {");
  ("src/app/event_dispatch.rs", 2307, "GenerateRecap", "{", "AppEvent::GenerateRecap { thread_id } => {");
  ("src/app/event_dispatch.rs", 2312, "CheckRecap", "{", "AppEvent::CheckRecap { thread_id } => {");
  ("src/app/event_dispatch.rs", 2322, "RecapStarted", "{", "AppEvent::RecapStarted {");
  ("src/app/event_dispatch.rs", 2347, "RecapGenerated", "{", "AppEvent::RecapGenerated {");
  ("src/app/event_dispatch.rs", 2374, "OpenDaemonMenu", "", "AppEvent::OpenDaemonMenu");
  ("src/app/event_dispatch.rs", 2375, "ConfirmDaemonUpdate", "(", "| AppEvent::ConfirmDaemonUpdate(..)");
  ("src/app/event_dispatch.rs", 2376, "RunDaemonUpdate", "(", "| AppEvent::RunDaemonUpdate(..)");
  ("src/app/event_dispatch.rs", 2377, "UserVerificationApproved", "{", "| AppEvent::UserVerificationApproved { .. }");
  ("src/app/event_dispatch.rs", 2378, "UserVerificationFinished", "{", "| AppEvent::UserVerificationFinished { .. }");
  ("src/app/event_dispatch.rs", 2379, "ContinueMisalignment", "(", "| AppEvent::ContinueMisalignment(..)");
  ("src/app/event_dispatch.rs", 2380, "ChooseNewSessionCheckout", "{", "| AppEvent::ChooseNewSessionCheckout { .. }");
  ("src/app/event_dispatch.rs", 2381, "NewSession", "{", "| AppEvent::NewSession { .. }");
  ("src/app/event_dispatch.rs", 2382, "NewSessionInCurrentWorktree", "{", "| AppEvent::NewSessionInCurrentWorktree { .. }");
  ("src/app/event_dispatch.rs", 2383, "ContinueProviderChat", "{", "| AppEvent::ContinueProviderChat { .. }");
  ("src/app/event_dispatch.rs", 2384, "StartupThreadStarted", "{", "| AppEvent::StartupThreadStarted { .. }");
  ("src/app/event_dispatch.rs", 2385, "ChooseStatuslineProvider", "{", "| AppEvent::ChooseStatuslineProvider { .. }");
  ("src/app/event_dispatch.rs", 2386, "CreateCustomStatusline", "{", "| AppEvent::CreateCustomStatusline { .. }");
  ("src/app/event_dispatch.rs", 2387, "StatuslineRead", "(", "| AppEvent::StatuslineRead(..)");
  ("src/app/event_dispatch.rs", 2388, "OlderThreadHistoryLoaded", "{", "| AppEvent::OlderThreadHistoryLoaded { .. }");
  ("src/app/event_dispatch.rs", 2389, "OpenWarnings", "", "| AppEvent::OpenWarnings");
  ("src/app/event_dispatch.rs", 2390, "ExportTranscript", "{", "| AppEvent::ExportTranscript { .. }");
  ("src/app/event_dispatch.rs", 2391, "ClearUi", "{", "| AppEvent::ClearUi { .. }");
  ("src/app/event_dispatch.rs", 2392, "ImplementPlanInFreshSession", "{", "| AppEvent::ImplementPlanInFreshSession { .. }");
  ("src/app/event_dispatch.rs", 2393, "OpenExternalAgentConfigMigration", "", "| AppEvent::OpenExternalAgentConfigMigration");
  ("src/app/event_dispatch.rs", 2394, "ResumeUnarchivedThread", "(", "| AppEvent::ResumeUnarchivedThread(..)");
  ("src/app/event_dispatch.rs", 2395, "ResumeSessionByIdOrName", "(", "| AppEvent::ResumeSessionByIdOrName(..)");
  ("src/app/event_dispatch.rs", 2396, "ArchiveCurrentThread", "", "| AppEvent::ArchiveCurrentThread");
  ("src/app/event_dispatch.rs", 2397, "RequestSideArchive", "(", "| AppEvent::RequestSideArchive(..)");
  ("src/app/event_dispatch.rs", 2398, "ArchiveSideThread", "{", "| AppEvent::ArchiveSideThread { .. }");
  ("src/app/event_dispatch.rs", 2399, "ArchiveFinished", "{", "| AppEvent::ArchiveFinished { .. }");
  ("src/app/event_dispatch.rs", 2400, "DeleteCurrentThread", "", "| AppEvent::DeleteCurrentThread");
  ("src/app/event_dispatch.rs", 2401, "ForkCurrentSession", "{", "| AppEvent::ForkCurrentSession { .. }");
  ("src/app/event_dispatch.rs", 2402, "RevertSessionForPromptEdit", "{", "| AppEvent::RevertSessionForPromptEdit { .. }");
  ("src/app/event_dispatch.rs", 2403, "ThreadReplayFinished", "(", "| AppEvent::ThreadReplayFinished(..)");
  ("src/app/event_dispatch.rs", 2404, "FocusParentAfterAgentReplay", "{", "| AppEvent::FocusParentAfterAgentReplay { .. }");
  ("src/app/event_dispatch.rs", 2405, "Exit", "(", "| AppEvent::Exit(..)");
  ("src/app/event_dispatch.rs", 2406, "ConfirmedEmbeddedExit", "(", "| AppEvent::ConfirmedEmbeddedExit(..)");
  ("src/app/event_dispatch.rs", 2407, "RunningTaskExit", "{", "| AppEvent::RunningTaskExit { .. }");
  ("src/app/event_dispatch.rs", 2408, "Logout", "", "| AppEvent::Logout");
  ("src/app/event_dispatch.rs", 2409, "CodexOp", "(", "| AppEvent::CodexOp(..)");
  ("src/app/event_dispatch.rs", 2410, "RetrySafetyBufferedTurn", "{", "| AppEvent::RetrySafetyBufferedTurn { .. }");
  ("src/app/event_dispatch.rs", 2411, "ContinueSafetyRecourse", "{", "| AppEvent::ContinueSafetyRecourse { .. }");
  ("src/app/event_dispatch.rs", 2412, "SyncThreadGitBranch", "{", "| AppEvent::SyncThreadGitBranch { .. }");
  ("src/app/event_dispatch.rs", 2413, "SubmitThreadOp", "{", "| AppEvent::SubmitThreadOp { .. }");
  ("src/app/event_dispatch.rs", 2414, "ThreadHistoryEntryResponse", "{", "| AppEvent::ThreadHistoryEntryResponse { .. }");
  ("src/app/event_dispatch.rs", 2415, "OpenDiff", "{", "| AppEvent::OpenDiff { .. }");
  ("src/app/event_dispatch.rs", 2416, "SidebarDiffLoaded", "{", "| AppEvent::SidebarDiffLoaded { .. }");
  ("src/app/event_dispatch.rs", 2417, "PetDisabled", "", "| AppEvent::PetDisabled");
  ("src/app/event_dispatch.rs", 2418, "PetSelectionLoaded", "{", "| AppEvent::PetSelectionLoaded { .. }");
  ("src/app/event_dispatch.rs", 2419, "McpLoginStarted", "{", "| AppEvent::McpLoginStarted { .. }");
  ("src/app/event_dispatch.rs", 2420, "StartFileSearch", "(", "| AppEvent::StartFileSearch(..)");
  ("src/app/event_dispatch.rs", 2421, "ApplyBackendBannerFallback", "{", "| AppEvent::ApplyBackendBannerFallback { .. }");
  ("src/app/event_dispatch.rs", 2422, "OpenThreadGoalMenu", "{", "| AppEvent::OpenThreadGoalMenu { .. }");
  ("src/app/event_dispatch.rs", 2423, "OpenThreadGoalEditor", "{", "| AppEvent::OpenThreadGoalEditor { .. }");
  ("src/app/event_dispatch.rs", 2424, "SetThreadGoalDraft", "{", "| AppEvent::SetThreadGoalDraft { .. }");
  ("src/app/event_dispatch.rs", 2425, "SetThreadGoalStatus", "{", "| AppEvent::SetThreadGoalStatus { .. }");
  ("src/app/event_dispatch.rs", 2426, "ClearThreadGoal", "{", "| AppEvent::ClearThreadGoal { .. }");
  ("src/app/event_dispatch.rs", 2427, "RateLimitsLoaded", "{", "| AppEvent::RateLimitsLoaded { .. }");
  ("src/app/event_dispatch.rs", 2428, "UpdateReasoningEffort", "(", "| AppEvent::UpdateReasoningEffort(..)");
  ("src/app/event_dispatch.rs", 2429, "UpdateLunaReserveReasoning", "{", "| AppEvent::UpdateLunaReserveReasoning { .. }");
  ("src/app/event_dispatch.rs", 2430, "UpdateModel", "(", "| AppEvent::UpdateModel(..)");
  ("src/app/event_dispatch.rs", 2431, "ApplyModelSelection", "{", "| AppEvent::ApplyModelSelection { .. }");
  ("src/app/event_dispatch.rs", 2432, "VoiceControl", "{", "| AppEvent::VoiceControl { .. }");
  ("src/app/event_dispatch.rs", 2433, "RealtimeCallCreated", "{", "| AppEvent::RealtimeCallCreated { .. }");
  ("src/app/event_dispatch.rs", 2434, "StopRealtimeConversation", "{", "| AppEvent::StopRealtimeConversation { .. }");
  ("src/app/event_dispatch.rs", 2435, "ModelsLoaded", "{", "| AppEvent::ModelsLoaded { .. }");
  ("src/app/event_dispatch.rs", 2436, "ApiKeyCompatModelsLoaded", "{", "| AppEvent::ApiKeyCompatModelsLoaded { .. }");
  ("src/app/event_dispatch.rs", 2437, "ApplyAdvancedReasoning", "{", "| AppEvent::ApplyAdvancedReasoning { .. }");
  ("src/app/event_dispatch.rs", 2438, "OpenPlanReasoningScopePrompt", "{", "| AppEvent::OpenPlanReasoningScopePrompt { .. }");
  ("src/app/event_dispatch.rs", 2439, "ApplyPermissionShortcut", "{", "| AppEvent::ApplyPermissionShortcut { .. }");
  ("src/app/event_dispatch.rs", 2440, "OpenFeedback", "", "| AppEvent::OpenFeedback");
  ("src/app/event_dispatch.rs", 2441, "FeedbackSubmitted", "{", "| AppEvent::FeedbackSubmitted { .. }");
  ("src/app/event_dispatch.rs", 2442, "LaunchExternalEditor", "", "| AppEvent::LaunchExternalEditor");
  ("src/app/event_dispatch.rs", 2443, "RefreshWindowsSandbox", "{", "| AppEvent::RefreshWindowsSandbox { .. }");
  ("src/app/event_dispatch.rs", 2444, "BeginWindowsSandboxElevatedSetup", "{", "| AppEvent::BeginWindowsSandboxElevatedSetup { .. }");
  ("src/app/event_dispatch.rs", 2445, "BeginWindowsSandboxLegacySetup", "{", "| AppEvent::BeginWindowsSandboxLegacySetup { .. }");
  ("src/app/event_dispatch.rs", 2446, "EnableWindowsSandboxForAgentMode", "{", "| AppEvent::EnableWindowsSandboxForAgentMode { .. }");
  ("src/app/event_dispatch.rs", 2447, "PersistModelSelection", "{", "| AppEvent::PersistModelSelection { .. }");
  ("src/app/event_dispatch.rs", 2448, "PersistDaybreakSelection", "{", "| AppEvent::PersistDaybreakSelection { .. }");
  ("src/app/event_dispatch.rs", 2449, "SwitchToDaybreakModel", "{", "| AppEvent::SwitchToDaybreakModel { .. }");
  ("src/app/event_dispatch.rs", 2450, "DisableUnavailableDaybreak", "{", "| AppEvent::DisableUnavailableDaybreak { .. }");
  ("src/app/event_dispatch.rs", 2451, "SelectSessionModel", "{", "| AppEvent::SelectSessionModel { .. }");
  ("src/app/event_dispatch.rs", 2452, "SaveQuickDial", "{", "| AppEvent::SaveQuickDial { .. }");
  ("src/app/event_dispatch.rs", 2453, "OpenRealtimeSettings", "", "| AppEvent::OpenRealtimeSettings");
  ("src/app/event_dispatch.rs", 2454, "PersistRealtimeDevice", "{", "| AppEvent::PersistRealtimeDevice { .. }");
  ("src/app/event_dispatch.rs", 2455, "PersistRealtimeInputChannel", "{", "| AppEvent::PersistRealtimeInputChannel { .. }");
  ("src/app/event_dispatch.rs", 2456, "PersistServiceTierSelection", "{", "| AppEvent::PersistServiceTierSelection { .. }");
  ("src/app/event_dispatch.rs", 2457, "UpdateAskForApprovalPolicy", "(", "| AppEvent::UpdateAskForApprovalPolicy(..)");
  ("src/app/event_dispatch.rs", 2458, "UpdateActivePermissionProfile", "(", "| AppEvent::UpdateActivePermissionProfile(..)");
  ("src/app/event_dispatch.rs", 2459, "SelectPermissionProfile", "(", "| AppEvent::SelectPermissionProfile(..)");
  ("src/app/event_dispatch.rs", 2460, "UpdateApprovalsReviewer", "(", "| AppEvent::UpdateApprovalsReviewer(..)");
  ("src/app/event_dispatch.rs", 2461, "EnableFeatureForNewThreads", "(", "| AppEvent::EnableFeatureForNewThreads(..)");
  ("src/app/event_dispatch.rs", 2462, "UpdateFeatureFlags", "{", "| AppEvent::UpdateFeatureFlags { .. }");
  ("src/app/event_dispatch.rs", 2463, "UpdateMemorySettings", "{", "| AppEvent::UpdateMemorySettings { .. }");
  ("src/app/event_dispatch.rs", 2464, "ResetMemories", "", "| AppEvent::ResetMemories");
  ("src/app/event_dispatch.rs", 2465, "UpdatePlanModeReasoningEffort", "(", "| AppEvent::UpdatePlanModeReasoningEffort(..)");
  ("src/app/event_dispatch.rs", 2466, "PersistRateLimitSwitchPromptHidden", "", "| AppEvent::PersistRateLimitSwitchPromptHidden");
  ("src/app/event_dispatch.rs", 2467, "PersistPlanModeReasoningEffort", "(", "| AppEvent::PersistPlanModeReasoningEffort(..)");
  ("src/app/event_dispatch.rs", 2468, "PersistModelMigrationPromptAcknowledged", "{", "| AppEvent::PersistModelMigrationPromptAcknowledged { .. }");
  ("src/app/event_dispatch.rs", 2469, "NewAgentsOverviewSession", "{", "| AppEvent::NewAgentsOverviewSession { .. }");
  ("src/app/event_dispatch.rs", 2470, "OpenThreadLink", "{", "| AppEvent::OpenThreadLink { .. }");
  ("src/app/event_dispatch.rs", 2471, "SelectAgentsOverviewThread", "{", "| AppEvent::SelectAgentsOverviewThread { .. }");
  ("src/app/event_dispatch.rs", 2472, "BackfillResumedSubagents", "{", "| AppEvent::BackfillResumedSubagents { .. }");
  ("src/app/event_dispatch.rs", 2473, "ForkAgentsOverviewThread", "{", "| AppEvent::ForkAgentsOverviewThread { .. }");
  ("src/app/event_dispatch.rs", 2474, "NewAgentsOverviewWorktree", "{", "| AppEvent::NewAgentsOverviewWorktree { .. }");
  ("src/app/event_dispatch.rs", 2475, "AgentsOverviewWorktreeCreated", "(", "| AppEvent::AgentsOverviewWorktreeCreated(..)");
  ("src/app/event_dispatch.rs", 2476, "ThreadNameSaved", "{", "| AppEvent::ThreadNameSaved { .. }");
  ("src/app/event_dispatch.rs", 2477, "SuggestThreadName", "{", "| AppEvent::SuggestThreadName { .. }");
  ("src/app/event_dispatch.rs", 2478, "RunAgentsOverviewAction", "{", "| AppEvent::RunAgentsOverviewAction { .. }");
  ("src/app/event_dispatch.rs", 2479, "StopAgentsOverviewThread", "{", "| AppEvent::StopAgentsOverviewThread { .. }");
  ("src/app/event_dispatch.rs", 2480, "OpenAgentPicker", "", "| AppEvent::OpenAgentPicker");
  ("src/app/event_dispatch.rs", 2481, "ReplayAgentApprovals", "(", "| AppEvent::ReplayAgentApprovals(..)");
  ("src/app/event_dispatch.rs", 2482, "AgentPickerThreadsLoaded", "{", "| AppEvent::AgentPickerThreadsLoaded { .. }");
  ("src/app/event_dispatch.rs", 2483, "SelectAgentThread", "(", "| AppEvent::SelectAgentThread(..)");
  ("src/app/event_dispatch.rs", 2484, "StartSide", "{", "| AppEvent::StartSide { .. }");
  ("src/app/event_dispatch.rs", 2485, "SideCreated", "{", "| AppEvent::SideCreated { .. }");
  ("src/app/event_dispatch.rs", 2486, "SideChatRemovalFinished", "{", "| AppEvent::SideChatRemovalFinished { .. }");
  ("src/app/event_dispatch.rs", 2487, "SideChatArchived", "{", "| AppEvent::SideChatArchived { .. }");
  ("src/app/event_dispatch.rs", 2488, "SavedChatPrepared", "{", "| AppEvent::SavedChatPrepared { .. }");
  ("src/app/event_dispatch.rs", 2489, "StartQueuedSavedChat", "", "| AppEvent::StartQueuedSavedChat");
  ("src/app/event_dispatch.rs", 2490, "OpenSidebarAgent", "{", "| AppEvent::OpenSidebarAgent { .. }");
  ("src/app/event_dispatch.rs", 2491, "SidebarDocumentResolved", "{", "| AppEvent::SidebarDocumentResolved { .. }");
  ("src/app/event_dispatch.rs", 2492, "SavedSideChatsLoaded", "{", "| AppEvent::SavedSideChatsLoaded { .. }");
  ("src/app/event_dispatch.rs", 2493, "SetSkillEnabled", "{", "| AppEvent::SetSkillEnabled { .. }");
  ("src/app/event_dispatch.rs", 2494, "SetAppEnabled", "{", "| AppEvent::SetAppEnabled { .. }");
  ("src/app/event_dispatch.rs", 2495, "ResolvePermissionProfile", "{", "| AppEvent::ResolvePermissionProfile { .. }");
  ("src/app/event_dispatch.rs", 2496, "OpenPermissionsPopup", "", "| AppEvent::OpenPermissionsPopup");
  ("src/app/event_dispatch.rs", 2497, "OpenApprovalsPopup", "", "| AppEvent::OpenApprovalsPopup");
  ("src/app/event_dispatch.rs", 2498, "OpenReviewBranchPicker", "(", "| AppEvent::OpenReviewBranchPicker(..)");
  ("src/app/event_dispatch.rs", 2499, "OpenReviewCommitPicker", "(", "| AppEvent::OpenReviewCommitPicker(..)");
  ("src/app/event_dispatch.rs", 2500, "FullscreenTranscriptSelected", "{", "| AppEvent::FullscreenTranscriptSelected { .. }");
  ("src/app/event_dispatch.rs", 2501, "StatusLineSetup", "{", "| AppEvent::StatusLineSetup { .. }");
  ("src/app/event_dispatch.rs", 2502, "TerminalTitleSetup", "{", "| AppEvent::TerminalTitleSetup { .. }");
  ("src/app/event_dispatch.rs", 2503, "SaveConfigPreference", "(", "| AppEvent::SaveConfigPreference(..)");
  ("src/app/event_dispatch.rs", 2504, "SaveReasoningSummary", "{", "| AppEvent::SaveReasoningSummary { .. }");
  ("src/app/event_dispatch.rs", 2505, "RefreshConfigReasoningSummary", "", "| AppEvent::RefreshConfigReasoningSummary");
  ("src/app/event_dispatch.rs", 2506, "PersistAgentsOverviewGrouping", "(", "| AppEvent::PersistAgentsOverviewGrouping(..)");
  ("src/app/event_dispatch.rs", 2507, "SyntaxThemeSelected", "{", "| AppEvent::SyntaxThemeSelected { .. }");
  ("src/app/event_dispatch.rs", 2508, "KeymapCaptured", "{", "| AppEvent::KeymapCaptured { .. }");
  ("src/app/event_dispatch.rs", 2509, "KeymapCleared", "{", "| AppEvent::KeymapCleared { .. }");
  ("src/app/event_dispatch.rs", 2510, "YearRecap", "(", "| AppEvent::YearRecap(..) => {");
  ("src/app/event_dispatch.rs", 2766, "ResetTranscriptForThreadSwitch", ")", ".send(AppEvent::ResetTranscriptForThreadSwitch);");
  ("src/app/event_dispatch.rs", 2909, "ArchiveFinished", "{", "tx.send(AppEvent::ArchiveFinished {");
  ("src/app/experimental_features.rs", 108, "InsertHistoryCell", "(", "tx.send(AppEvent::InsertHistoryCell(Box::new(");
  ("src/app/experimental_features_tests.rs", 71, "InsertHistoryCell", "(", "assert!(matches!(events.try_recv()?, AppEvent::InsertHistoryCell(_)));");
  ("src/app/experimental_features_tests.rs", 158, "InsertHistoryCell", "(", "Some(AppEvent::InsertHistoryCell(_))");
  ("src/app/history_pagination.rs", 102, "OlderThreadHistoryLoaded", "{", "app_event_tx.send(AppEvent::OlderThreadHistoryLoaded {");
  ("src/app/history_pagination.rs", 130, "OlderThreadHistoryLoaded", "{", ".send(AppEvent::OlderThreadHistoryLoaded {");
  ("src/app/history_pagination_tests.rs", 191, "InsertHistoryCell", "(", "if let AppEvent::InsertHistoryCell(cell) = event {");
  ("src/app/history_ui.rs", 143, "OpenThreadLink", "{", ".send(AppEvent::OpenThreadLink { thread_id });");
  ("src/app/input/legacy.rs", 162, "RunningTaskExit", "{", "tx.send(AppEvent::RunningTaskExit { action, thread_id });");
  ("src/app/input.rs", 692, "Exit", "(", ".send(AppEvent::Exit(ExitMode::ShutdownFirst));");
  ("src/app/input.rs", 737, "ContinueProviderChat", "{", ".send(AppEvent::ContinueProviderChat { thread_id });");
  ("src/app/input.rs", 742, "NewSession", "{", "self.app_event_tx.send(AppEvent::NewSession { name: None });");
  ("src/app/input.rs", 746, "OpenResumePicker", ")", "self.app_event_tx.send(AppEvent::OpenResumePicker);");
  ("src/app/input.rs", 773, "Exit", "(", "self.app_event_tx.send(AppEvent::Exit(ExitMode::Immediate));");
  ("src/app/input.rs", 782, "ForkCurrentSession", "{", ".send(AppEvent::ForkCurrentSession { name: None });");
  ("src/app/link_hover.rs", 293, "OpenSidebarAgent", "{", "self.app_event_tx.send(AppEvent::OpenSidebarAgent {");
  ("src/app/managed_worktree_creation.rs", 254, "ManagedWorktreeCreated", "(", "sender.send(AppEvent::ManagedWorktreeCreated(Box::new(");
  ("src/app/native_history_tests.rs", 27, "InsertHistoryCell", "(", "if let AppEvent::InsertHistoryCell(cell) = event {");
  ("src/app/owned_transcript.rs", 1873, "OpenSidebarAgent", "{", "self.app_event_tx.send(AppEvent::OpenSidebarAgent {");
  ("src/app/owned_transcript_browsing_tests.rs", 48, "OpenResumePicker", ")", ".any(|event| matches!(event, AppEvent::OpenResumePicker))");
  ("src/app/owned_transcript_browsing_tests.rs", 67, "OpenResumePicker", ")", ".filter(|event| matches!(event, AppEvent::OpenResumePicker))");
  ("src/app/owned_transcript_browsing_tests.rs", 501, "RevertSessionForPromptEdit", "{", ".any(|event| matches!(event, AppEvent::RevertSessionForPromptEdit { .. }))");
  ("src/app/owned_transcript_input_tests.rs", 307, "InsertHistoryCell", "(", "if matches!(event, AppEvent::InsertHistoryCell(_)) {");
  ("src/app/owned_transcript_input_tests.rs", 371, "FollowTranscript", "=", "AppEvent::FollowTranscript => follows += 1,");
  ("src/app/owned_transcript_input_tests.rs", 372, "SubmitUserMessageWithMode", "{", "AppEvent::SubmitUserMessageWithMode {");
  ("src/app/owned_transcript_input_tests.rs", 406, "InsertHistoryCell", "(", "if matches!(event, AppEvent::InsertHistoryCell(_)) {");
  ("src/app/owned_transcript_input_tests.rs", 636, "FollowTranscript", ")", "if matches!(event, AppEvent::FollowTranscript) {");
  ("src/app/owned_transcript_tests.rs", 839, "SelectTranscriptCopy", "{", "AppEvent::SelectTranscriptCopy { guard },");
  ("src/app/owned_transcript_tests.rs", 1036, "CodexOp", "(", ".filter(|event| matches!(event, AppEvent::CodexOp(AppCommand::Interrupt)))");
  ("src/app/owned_transcript_tests.rs", 1079, "RevertSessionForPromptEdit", "{", "AppEvent::RevertSessionForPromptEdit {");
  ("src/app/owned_transcript_tests.rs", 1837, "RevertSessionForPromptEdit", "{", ".any(|event| matches!(event, AppEvent::RevertSessionForPromptEdit { .. }))");
  ("src/app/owned_transcript_tests.rs", 2047, "RevertSessionForPromptEdit", "{", ".any(|event| matches!(event, AppEvent::RevertSessionForPromptEdit { .. }))");
  ("src/app/owned_transcript_tests.rs", 2451, "CodexOp", "(", "Box::pin(app.handle_event(&mut tui, &mut server, AppEvent::CodexOp(turn))).await?;");
  ("src/app/pets.rs", 127, "PetSelectionLoaded", "{", "tx.send(AppEvent::PetSelectionLoaded {");
  ("src/app/platform_actions.rs", 118, "InsertHistoryCell", "(", "self.chat_widget.event_sender().send(AppEvent::InsertHistoryCell(Box::new(");
  ("src/app/provider/write.rs", 127, "Provider", "(", "tx.send(AppEvent::Provider(Event::Written(Completion {");
  ("src/app/provider/write.rs", 281, "Provider", "(", "app.app_event_tx.send(AppEvent::Provider(load));");
  ("src/app/provider.rs", 139, "Provider", "(", "tx.send(AppEvent::Provider(Event::Loaded {");
  ("src/app/provider.rs", 192, "Provider", "(", "tx.send(AppEvent::Provider(Event::Edit {");
  ("src/app/provider.rs", 298, "Provider", "(", "tx.send(AppEvent::Provider(Event::Write {");
  ("src/app/provider.rs", 315, "Provider", "(", "tx.send(AppEvent::Provider(Event::Details {");
  ("src/app/provider.rs", 331, "Provider", "(", "tx.send(AppEvent::Provider(Event::Edit {");
  ("src/app/provider.rs", 367, "Provider", "(", "tx.send(AppEvent::Provider(Event::Write {");
  ("src/app/provider_tests.rs", 32, "Provider", "(", "if let AppEvent::Provider(event) = rx.recv().await.expect(\"open event channel\") {");
  ("src/app/provider_tests.rs", 222, "InsertHistoryCell", "(", "matches!(event, AppEvent::InsertHistoryCell(cell) if cell.display_lines(/*width*/ 100)[0]");
  ("src/app/provider_tests.rs", 290, "InsertHistoryCell", "(", "AppEvent::InsertHistoryCell(cell) => Some(cell),");
  ("src/app/provider_tests.rs", 312, "InsertHistoryCell", "(", "AppEvent::InsertHistoryCell(cell) if !cell.warning_entries().is_empty() => {");
  ("src/app/provider_tests.rs", 835, "InsertHistoryCell", "(", "matches!(event, AppEvent::InsertHistoryCell(cell) if cell.display_lines(/*width*/ 120)[0].to_string().contains(\"Update the connected app server to change the default model provider.\"))");
  ("src/app/provider_tests.rs", 847, "FetchModels", "{", "AppEvent::FetchModels { request_id } => Some(request_id),");
  ("src/app/realtime_settings.rs", 146, "RealtimeDevicesListed", "{", "tx.send(AppEvent::RealtimeDevicesListed {");
  ("src/app/realtime_settings.rs", 176, "RealtimeVoicesLoaded", "{", "tx.send(AppEvent::RealtimeVoicesLoaded { origin, result });");
  ("src/app/realtime_settings.rs", 197, "RealtimeVoiceSaved", "{", "tx.send(AppEvent::RealtimeVoiceSaved { origin, result });");
  ("src/app/recap.rs", 256, "RecapStarted", "{", "event_sender.send(AppEvent::RecapStarted {");
  ("src/app/recap.rs", 368, "RecapGenerated", "{", "event_sender.send(AppEvent::RecapGenerated {");
  ("src/app/recap.rs", 523, "CheckRecap", "{", "app_event_tx.send(AppEvent::CheckRecap { thread_id });");
  ("src/app/recap.rs", 611, "CheckRecap", "{", "app_event_tx.send(AppEvent::CheckRecap { thread_id });");
  ("src/app/recap_tests.rs", 505, "CheckRecap", "{", "Ok(AppEvent::CheckRecap {");
  ("src/app/recap_tests.rs", 543, "CheckRecap", "{", "Ok(AppEvent::CheckRecap {");
  ("src/app/recap_tests.rs", 1152, "CheckRecap", "{", "Ok(AppEvent::CheckRecap {");
  ("src/app/reconnect.rs", 308, "Exit", "(", "tx.send(AppEvent::Exit(ExitMode::ShutdownFirst))");
  ("src/app/reconnect.rs", 792, "RefreshConfigReasoningSummary", ")", ".send(AppEvent::RefreshConfigReasoningSummary);");
  ("src/app/reconnect.rs", 801, "Dot", "(", ".send(AppEvent::Dot(crate::dot::Event::RestoreCodingView(id)));");
  ("src/app/remote_control.rs", 104, "RemoteControlForBackend", "{", "tx.send(AppEvent::RemoteControlForBackend { backend_id, action });");
  ("src/app/remote_control.rs", 144, "RemoteControl", "(", "AppEvent::RemoteControl(action) => (action, None),");
  ("src/app/remote_control.rs", 145, "RemoteControlForBackend", "{", "AppEvent::RemoteControlForBackend { backend_id, action } => (action, Some(backend_id)),");
  ("src/app/remote_control.rs", 146, "RemoteControlFinished", "{", "AppEvent::RemoteControlFinished { backend_id, result } => {");
  ("src/app/remote_control.rs", 233, "RemoteControlFinished", "{", "let _ = tx.send(AppEvent::RemoteControlFinished { backend_id, result });");
  ("src/app/resize_reflow.rs", 598, "RequestOlderScrollbackHistory", "{", ".send(crate::app_event::AppEvent::RequestOlderScrollbackHistory { thread_id });");
  ("src/app/resume_config.rs", 207, "Exit", "(", "self.app_event_tx.send(AppEvent::Exit(ExitMode::Immediate));");
  ("src/app/retained_reply_tests.rs", 279, "ThreadViewEvent", "{", "let AppEvent::ThreadViewEvent { view_id, event } = events.try_recv()? else {");
  ("src/app/retained_reply_tests.rs", 283, "InsertHistoryCell", "(", "assert!(matches!(*event, AppEvent::InsertHistoryCell(_)));");
  ("src/app/session_lifecycle.rs", 240, "SelectAgentThread", "(", "tx.send(AppEvent::SelectAgentThread(thread_id));");
  ("src/app/session_lifecycle.rs", 314, "ReplayAgentApprovals", "(", "self.app_event_tx.send(AppEvent::ReplayAgentApprovals(root));");
  ("src/app/session_lifecycle.rs", 963, "Dot", "(", ".send(AppEvent::Dot(crate::dot::Event::RestoreCodingView(");
  ("src/app/session_lifecycle.rs", 1458, "Exit", "(", "self.app_event_tx.send(AppEvent::Exit(ExitMode::Immediate));");
  ("src/app/session_lifecycle.rs", 1931, "ResetTranscriptForThreadSwitchPreservingScreen", "", "AppEvent::ResetTranscriptForThreadSwitchPreservingScreen");
  ("src/app/session_lifecycle.rs", 1933, "ResetTranscriptForThreadSwitch", "", "AppEvent::ResetTranscriptForThreadSwitch");
  ("src/app/session_picker.rs", 119, "ResetRemovedVoice", "(", "Some(AppEvent::ResetRemovedVoice(key, id, revoked, ready)) =");
  ("src/app/session_picker.rs", 159, "ResumeBackendSession", "(", ".send(AppEvent::ResumeBackendSession(target_session));");
  ("src/app/side.rs", 880, "SelectAgentThread", "(", ".send(AppEvent::SelectAgentThread(thread_id));");
  ("src/app/side.rs", 1024, "SideCreated", "{", "tx.send(AppEvent::SideCreated {");
  ("src/app/side_focus.rs", 119, "SavedSideChatsLoaded", "{", "tx.send(AppEvent::SavedSideChatsLoaded {");
  ("src/app/sidebar.rs", 765, "SavedSideChatsLoaded", "{", "tx.send(AppEvent::SavedSideChatsLoaded {");
  ("src/app/sidebar_agent_status_tests.rs", 264, "DiscoverSidebarAgents", "(", "matches!(event, crate::app_event::AppEvent::DiscoverSidebarAgents(key) if key.thread_id == root)");
  ("src/app/sidebar_agent_status_tests.rs", 289, "DiscoverSidebarAgents", "(", "matches!(event, crate::app_event::AppEvent::DiscoverSidebarAgents(key) if key.thread_id == root)");
  ("src/app/sidebar_agent_status_tests.rs", 356, "AgentPickerThreadsLoaded", "{", "if let crate::app_event::AppEvent::AgentPickerThreadsLoaded { request_id, .. } =");
  ("src/app/sidebar_agent_status_tests.rs", 526, "AgentPickerThreadsLoaded", "{", "crate::app_event::AppEvent::AgentPickerThreadsLoaded { .. }");
  ("src/app/sidebar_agent_status_tests.rs", 534, "AgentPickerThreadsLoaded", "{", "let crate::app_event::AppEvent::AgentPickerThreadsLoaded { result, .. } = &mut discovery else {");
  ("src/app/sidebar_agent_status_tests.rs", 636, "OpenSidebarAgent", "{", "crate::app_event::AppEvent::OpenSidebarAgent {");
  ("src/app/sidebar_agent_status_tests.rs", 651, "OpenSidebarAgent", "{", "crate::app_event::AppEvent::OpenSidebarAgent {");
  ("src/app/sidebar_agent_status_tests.rs", 939, "OpenSidebarAgent", "{", "let nested_link = |source| crate::app_event::AppEvent::OpenSidebarAgent {");
  ("src/app/sidebar_close.rs", 312, "SideChatRemovalFinished", "{", "tx.send(AppEvent::SideChatRemovalFinished {");
  ("src/app/sidebar_close.rs", 374, "SideChatArchived", "{", ".send(AppEvent::SideChatArchived { backend_id, target });");
  ("src/app/sidebar_document/cloud_tests.rs", 57, "ConsolidateAgentMessage", "{", "event, AppEvent::ConsolidateAgentMessage { file_environment: Some(slot), .. }");
  ("src/app/sidebar_document/cloud_tests.rs", 81, "SidebarDocumentResolved", "{", "let resolved = matches!(event, AppEvent::SidebarDocumentResolved { .. });");
  ("src/app/sidebar_document/cloud_tests.rs", 182, "SidebarDocumentLoaded", "{", "let AppEvent::SidebarDocumentLoaded {");
  ("src/app/sidebar_document/cloud_tests.rs", 255, "InsertHistoryCell", "(", "if let AppEvent::InsertHistoryCell(cell) = event {");
  ("src/app/sidebar_document/diff.rs", 79, "DiffResult", "{", "tx.send(AppEvent::DiffResult {");
  ("src/app/sidebar_document/diff.rs", 91, "SidebarDiffLoaded", "{", "tx.send(AppEvent::SidebarDiffLoaded {");
  ("src/app/sidebar_document/diff_tests.rs", 26, "OpenDiff", "{", "AppEvent::OpenDiff { .. } => {");
  ("src/app/sidebar_document/diff_tests.rs", 29, "SidebarDiffLoaded", "{", "AppEvent::SidebarDiffLoaded { request, .. } => return Ok(request),");
  ("src/app/sidebar_document/diff_tests.rs", 30, "DiffResult", "{", "AppEvent::DiffResult { .. } => panic!(\"expected sidebar\"),");
  ("src/app/sidebar_document/diff_tests.rs", 58, "SidebarDiffLoaded", "{", "let complete = |request, patch: &str| AppEvent::SidebarDiffLoaded {");
  ("src/app/sidebar_document/diff_tests.rs", 172, "SidebarDiffLoaded", "{", "let loaded = AppEvent::SidebarDiffLoaded {");
  ("src/app/sidebar_document/watch.rs", 248, "SidebarDocumentLoaded", "{", "tx.send(AppEvent::SidebarDocumentLoaded {");
  ("src/app/sidebar_document.rs", 984, "OpenSidebarDocument", "{", "tx.send(AppEvent::OpenSidebarDocument {");
  ("src/app/sidebar_document.rs", 1008, "OpenSidebarDocument", "{", "self.app_event_tx.send(AppEvent::OpenSidebarDocument {");
  ("src/app/sidebar_document.rs", 1064, "SidebarDocumentResolved", "{", "AppEvent::SidebarDocumentResolved {");
  ("src/app/sidebar_document.rs", 1238, "SidebarDocumentLoaded", "{", "task_tx.send(AppEvent::SidebarDocumentLoaded {");
  ("src/app/sidebar_document_tests.rs", 48, "OpenSidebarDocument", "{", "let stale = AppEvent::OpenSidebarDocument {");
  ("src/app/sidebar_document_tests.rs", 76, "SidebarDocumentResolved", "{", "if matches!(event, AppEvent::SidebarDocumentResolved { .. }) {");
  ("src/app/sidebar_document_tests.rs", 82, "SidebarDocumentResolved", "{", "AppEvent::SidebarDocumentResolved { path: Ok(_), .. }");
  ("src/app/sidebar_document_tests.rs", 199, "OpenSidebarDocument", "{", ".all(|event| !matches!(event, AppEvent::OpenSidebarDocument { .. }))");
  ("src/app/sidebar_document_tests.rs", 224, "OpenSidebarDocument", "{", ".find(|event| matches!(event, AppEvent::OpenSidebarDocument { .. }))");
  ("src/app/sidebar_document_tests.rs", 233, "SidebarDocumentResolved", "{", "if (resolved && matches!(event, AppEvent::SidebarDocumentResolved { .. }))");
  ("src/app/sidebar_document_tests.rs", 234, "SidebarDocumentLoaded", "{", "|| (!resolved && matches!(event, AppEvent::SidebarDocumentLoaded { .. }))");
  ("src/app/sidebar_document_tests.rs", 1093, "InsertHistoryCell", "(", "matches!(event, AppEvent::InsertHistoryCell(cell) if cell.display_lines(/*width*/ 120).iter()");
  ("src/app/sidebar_document_tests.rs", 1276, "SidebarDocumentLoaded", "{", "if let Some(event @ AppEvent::SidebarDocumentLoaded { .. }) = events.recv().await {");
  ("src/app/sidebar_document_tests.rs", 1355, "SidebarDocumentLoaded", "{", "Some(event @ AppEvent::SidebarDocumentLoaded { .. }) = events.recv() => {");
  ("src/app/sidebar_files.rs", 484, "SidebarFilesLoaded", "{", "tx.send(AppEvent::SidebarFilesLoaded {");
  ("src/app/sidebar_input_chooser.rs", 352, "StartSide", "{", "self.app_event_tx.send(AppEvent::StartSide {");
  ("src/app/sidebar_input_chooser.rs", 397, "StartSide", "{", "self.app_event_tx.send(AppEvent::StartSide {");
  ("src/app/sidebar_loading.rs", 290, "SavedChatPrepared", "{", "tx.send(AppEvent::SavedChatPrepared {");
  ("src/app/sidebar_loading.rs", 358, "SavedChatPrepared", "{", "tx.send(AppEvent::SavedChatPrepared {");
  ("src/app/sidebar_loading.rs", 412, "SavedChatReleased", "{", "tx.send(AppEvent::SavedChatReleased { target, request });");
  ("src/app/sidebar_loading.rs", 430, "StartQueuedSavedChat", ")", "self.saved_openings.tx.send(AppEvent::StartQueuedSavedChat);");
  ("src/app/sidebar_open_in_codex_tests.rs", 159, "OpenModelSidebarDocument", "{", "assert!(!matches!(event, AppEvent::OpenModelSidebarDocument { .. }));");
  ("src/app/sidebar_open_in_codex_tests.rs", 170, "OpenModelSidebarDocument", "{", "let request = |thread_id, name: &str| AppEvent::OpenModelSidebarDocument {");
  ("src/app/sidebar_open_in_codex_tests.rs", 218, "SidebarDocumentLoaded", "{", "AppEvent::SidebarDocumentLoaded {");
  ("src/app/sidebar_open_in_codex_tests.rs", 221, "SidebarDocumentLoaded", "{", "AppEvent::SidebarDocumentLoaded { .. }");
  ("src/app/sidebar_open_in_codex_tests.rs", 222, "SidebarDocumentResolved", "{", "| AppEvent::SidebarDocumentResolved { .. } => Ok(()),");
  ("src/app/sidebar_open_in_codex_tests.rs", 352, "OpenModelSidebarDocument", "{", "if let AppEvent::OpenModelSidebarDocument { document, .. } = &mut revisit {");
  ("src/app/sidebar_subagents.rs", 422, "DiscoverSidebarAgents", "(", ".send(AppEvent::DiscoverSidebarAgents(root));");
  ("src/app/sidebar_visibility.rs", 166, "FocusParentAfterAgentReplay", "{", ".send(AppEvent::FocusParentAfterAgentReplay { parent, agent });");
  ("src/app/sidebar_windows_preview_tests.rs", 111, "SidebarDocumentLoaded", "{", "let Some(AppEvent::SidebarDocumentLoaded {");
  ("src/app/startup.rs", 73, "StartupThreadStarted", "{", "app_event_tx.send(AppEvent::StartupThreadStarted {");
  ("src/app/startup.rs", 530, "InsertHistoryCell", "(", "app_event_tx.send(AppEvent::InsertHistoryCell(Box::new(");
  ("src/app/startup.rs", 1346, "InsertHistoryCell", "(", "app_event_tx.send(AppEvent::InsertHistoryCell(Box::new(");
  ("src/app/startup.rs", 1584, "InsertHistoryCell", "(", "app.app_event_tx.send(AppEvent::InsertHistoryCell(Box::new(");
  ("src/app/startup.rs", 1683, "InsertHistoryCell", "(", "AppEvent::InsertHistoryCell(Box::new(UpdateAvailableHistoryCell::new(");
  ("src/app/startup.rs", 2087, "RemoteControl", "(", "if matches!(&event, AppEvent::RemoteControl(_) | AppEvent::RemoteControlForBackend { .. } | AppEvent::RemoteControlFinished { .. }) {");
  ("src/app/startup.rs", 2087, "RemoteControlForBackend", "{", "if matches!(&event, AppEvent::RemoteControl(_) | AppEvent::RemoteControlForBackend { .. } | AppEvent::RemoteControlFinished { .. }) {");
  ("src/app/startup.rs", 2087, "RemoteControlFinished", "{", "if matches!(&event, AppEvent::RemoteControl(_) | AppEvent::RemoteControlForBackend { .. } | AppEvent::RemoteControlFinished { .. }) {");
  ("src/app/startup.rs", 2097, "ChooseCloudEnvironment", "=", "AppEvent::ChooseCloudEnvironment => {");
  ("src/app/startup.rs", 2110, "StartCloudConversation", "{", "AppEvent::StartCloudConversation { source, saved_environment }");
  ("src/app/startup.rs", 2121, "StartCloudConversation", "{", "AppEvent::StartCloudConversation { .. } => continue,");
  ("src/app/startup.rs", 2122, "ChooseNewSessionCheckout", "{", "AppEvent::ChooseNewSessionCheckout { name } | AppEvent::NewSession { name }");
  ("src/app/startup.rs", 2122, "NewSession", "{", "AppEvent::ChooseNewSessionCheckout { name } | AppEvent::NewSession { name }");
  ("src/app/startup.rs", 2125, "CycleNewConversationBackend", "=", "AppEvent::CycleNewConversationBackend => {");
  ("src/app/startup.rs", 2137, "FocusCloudTask", "(", "if let AppEvent::FocusCloudTask(target) = event {");
  ("src/app/startup.rs", 2143, "ResumeBackendSession", "(", "if let AppEvent::ResumeBackendSession(target) = event {");
  ("src/app/startup.rs", 2160, "InsertHistoryCell", "(", "AppEvent::InsertHistoryCell(cell)");
  ("src/app/startup.rs", 2165, "OpenAnalytics", "{", "AppEvent::OpenAnalytics { .. } => local_session.unwrap_or(displayed_session),");
  ("src/app/startup.rs", 2166, "RunAgentsOverviewAction", "{", "AppEvent::RunAgentsOverviewAction { thread_id, action: AgentsOverviewAction::Archive } => {");
  ("src/app/startup.rs", 2176, "SideCreated", "{", "AppEvent::SideCreated { backend_id, .. } if *backend_id != displayed_owner => {");
  ("src/app/startup.rs", 2180, "DynamicToolThreadStarted", "{", "AppEvent::DynamicToolThreadStarted { backend_id: Some(backend_id), .. }");
  ("src/app/startup.rs", 2181, "DynamicToolResumeFailed", "{", "| AppEvent::DynamicToolResumeFailed { backend_id: Some(backend_id), .. }");
  ("src/app/startup.rs", 2182, "ResolveCloudTaskRead", "{", "| AppEvent::ResolveCloudTaskRead { caller: crate::backend_id::ThreadKey { backend_id, .. }, .. }");
  ("src/app/startup.rs", 2183, "TaskToolsAvailable", "{", "| AppEvent::TaskToolsAvailable { backend_id, .. }");
  ("src/app/startup.rs", 2184, "OlderThreadHistoryLoaded", "{", "| AppEvent::OlderThreadHistoryLoaded { key: crate::backend_id::ThreadKey { backend_id, .. }, .. }");
  ("src/app/startup.rs", 2185, "UserVerificationFinished", "{", "| AppEvent::UserVerificationFinished { backend_id, .. }");
  ("src/app/startup.rs", 2186, "ThreadTitleStarted", "{", "| AppEvent::ThreadTitleStarted { backend_id, .. }");
  ("src/app/startup.rs", 2187, "GeneratedThreadTitle", "{", "| AppEvent::GeneratedThreadTitle { backend_id, .. }");
  ("src/app/startup.rs", 2188, "RecapStarted", "{", "| AppEvent::RecapStarted { backend_id, .. }");
  ("src/app/startup.rs", 2189, "RecapGenerated", "{", "| AppEvent::RecapGenerated { backend_id, .. }");
  ("src/app/startup.rs", 2190, "SavedSideChatsLoaded", "{", "| AppEvent::SavedSideChatsLoaded { backend_id, .. }");
  ("src/app/startup.rs", 2191, "SidebarDocumentResolved", "{", "| AppEvent::SidebarDocumentResolved { backend_id, .. }");
  ("src/app/startup.rs", 2192, "SidebarDocumentLoaded", "{", "| AppEvent::SidebarDocumentLoaded { backend_id, .. }");
  ("src/app/startup.rs", 2193, "SidebarFilesLoaded", "{", "| AppEvent::SidebarFilesLoaded { backend_id, .. }");
  ("src/app/startup.rs", 2194, "SideChatArchived", "{", "| AppEvent::SideChatArchived { backend_id, .. }");
  ("src/app/startup.rs", 2195, "StartupThreadStarted", "{", "| AppEvent::StartupThreadStarted { backend_id, .. } => {");
  ("src/app/startup.rs", 2214, "ExitFromReconnect", ")", "let confirm_exit = matches!(event, AppEvent::ExitFromReconnect);");
  ("src/app/startup_prompts.rs", 111, "InsertHistoryCell", "(", "app_event_tx.send(AppEvent::InsertHistoryCell(Box::new(");
  ("src/app/startup_prompts.rs", 227, "PersistModelMigrationPromptAcknowledged", "{", "app_event_tx.send(AppEvent::PersistModelMigrationPromptAcknowledged {");
  ("src/app/startup_prompts.rs", 237, "UpdateModel", "(", "app_event_tx.send(AppEvent::UpdateModel(target_model.clone()));");
  ("src/app/startup_prompts.rs", 238, "UpdateReasoningEffort", "(", "app_event_tx.send(AppEvent::UpdateReasoningEffort(Some(");
  ("src/app/startup_prompts.rs", 241, "PersistModelSelection", "{", "app_event_tx.send(AppEvent::PersistModelSelection {");
  ("src/app/startup_prompts.rs", 399, "PersistModelMigrationPromptAcknowledged", "{", "app_event_tx.send(AppEvent::PersistModelMigrationPromptAcknowledged {");
  ("src/app/startup_prompts.rs", 483, "InsertHistoryCell", "(", "app_event_tx.send(AppEvent::InsertHistoryCell(Box::new(");
  ("src/app/startup_prompts.rs", 489, "InsertHistoryCell", "(", "while let Ok(AppEvent::InsertHistoryCell(cell)) = rx.try_recv() {");
  ("src/app/statusline_picker.rs", 90, "ChooseStatuslineProvider", "{", "tx.send(AppEvent::ChooseStatuslineProvider {");
  ("src/app/statusline_picker.rs", 158, "CloseStatuslinePicker", "(", "tx.send(AppEvent::CloseStatuslinePicker(scan))");
  ("src/app/statusline_picker.rs", 191, "StatuslinePicker", "{", "events.send(AppEvent::StatuslinePicker {");
  ("src/app/statusline_picker_tests.rs", 49, "OpenStatuslinePicker", "(", ".find(|event| matches!(event, AppEvent::OpenStatuslinePicker(_)))");
  ("src/app/statusline_picker_tests.rs", 64, "ChooseStatuslineProvider", "{", ".any(|event| matches!(event, AppEvent::ChooseStatuslineProvider { .. }))");
  ("src/app/statusline_picker_tests.rs", 68, "ChooseStatuslineProvider", "{", ".find(|event| matches!(event, AppEvent::ChooseStatuslineProvider { .. }))");
  ("src/app/statusline_picker_tests.rs", 80, "OpenStatuslinePicker", "(", ".any(|event| matches!(event, AppEvent::OpenStatuslinePicker(_)))");
  ("src/app/statusline_picker_tests.rs", 93, "CreateCustomStatusline", "{", ".find(|event| matches!(event, AppEvent::CreateCustomStatusline { .. }))");
  ("src/app/statusline_picker_tests.rs", 138, "StatusLineSetup", "{", "AppEvent::StatusLineSetup {");
  ("src/app/statusline_picker_tests.rs", 250, "StatuslineRead", "(", ".any(|event| matches!(event, AppEvent::StatuslineRead(_)))");
  ("src/app/statusline_picker_tests.rs", 261, "StatuslineRead", "(", ".find(|event| matches!(event, AppEvent::StatuslineRead(_)))");
  ("src/app/terminal_input.rs", 156, "SidePanePressAfterReplay", "{", "self.app_event_tx.send(AppEvent::SidePanePressAfterReplay {");
  ("src/app/tests/active_reconnect_tests.rs", 384, "TaskToolsAvailable", "{", "source_sender.send(AppEvent::TaskToolsAvailable {");
  ("src/app/tests/active_reconnect_tests.rs", 388, "TaskToolsAvailable", "{", "stale_sender.send(AppEvent::TaskToolsAvailable {");
  ("src/app/tests/active_reconnect_tests.rs", 405, "TaskToolsAvailable", "{", "matches!(completions.as_slice(), [AppEvent::TaskToolsAvailable { backend_id, thread_id }] if *backend_id == foreign_owner && *thread_id == foreign_thread)");
  ("src/app/tests/active_reconnect_tests.rs", 474, "CheckRecap", "{", "if matches!(event, AppEvent::CheckRecap { thread_id } if thread_id == id) {");
  ("src/app/tests/active_reconnect_tests.rs", 739, "CodexOp", "(", "if matches!(event, AppEvent::CodexOp(AppCommand::UserTurn { .. })) {");
  ("src/app/tests/active_reconnect_tests.rs", 1137, "InsertHistoryCell", "(", "AppEvent::InsertHistoryCell(_)");
  ("src/app/tests/active_reconnect_tests.rs", 1138, "CodexOp", "(", "| AppEvent::CodexOp(AppCommand::UserTurn { .. })");
  ("src/app/tests/active_reconnect_tests.rs", 1139, "BeginThreadSwitchHistoryReplayBuffer", "", "| AppEvent::BeginThreadSwitchHistoryReplayBuffer");
  ("src/app/tests/active_reconnect_tests.rs", 1140, "EndInitialHistoryReplayBuffer", "", "| AppEvent::EndInitialHistoryReplayBuffer");
  ("src/app/tests/active_reconnect_tests.rs", 1183, "ThreadInterruptFailed", "(", "let Some(event @ AppEvent::ThreadInterruptFailed(_)) =");
  ("src/app/tests/advanced_reasoning_tests.rs", 47, "ForkCurrentSession", "{", "AppEvent::ForkCurrentSession { name: None },");
  ("src/app/tests/agents_navigation_tests.rs", 40, "RefreshStatusLineWorkspaceHeadline", "{", "let Some(AppEvent::RefreshStatusLineWorkspaceHeadline { request_id }) =");
  ("src/app/tests/agents_navigation_tests.rs", 52, "StatusLineBranchUpdated", "{", "sender.send(AppEvent::StatusLineBranchUpdated {");
  ("src/app/tests/agents_navigation_tests.rs", 56, "StatusLineWorkspaceHeadlineUpdated", "{", "sender.send(AppEvent::StatusLineWorkspaceHeadlineUpdated {");
  ("src/app/tests/agents_navigation_tests.rs", 132, "LaunchExternalEditor", ")", "widget.event_sender().send(AppEvent::LaunchExternalEditor);");
  ("src/app/tests/agents_navigation_tests.rs", 248, "OpenAgentsOverviewFromKey", "(", "assert_matches!(event, AppEvent::OpenAgentsOverviewFromKey(_));");
  ("src/app/tests/agents_navigation_tests.rs", 280, "OpenAgentsOverviewFromKey", "(", ".any(|event| matches!(event, AppEvent::OpenAgentsOverviewFromKey(_)))");
  ("src/app/tests/agents_navigation_tests.rs", 286, "OpenAgentsOverviewFromKey", "(", ".find(|event| matches!(event, AppEvent::OpenAgentsOverviewFromKey(_)))");
  ("src/app/tests/agents_navigation_tests.rs", 465, "InsertHistoryCell", "(", "Ok(AppEvent::InsertHistoryCell(cell)) => cell,");
  ("src/app/tests/agents_navigation_tests.rs", 676, "SelectAgentsOverviewThread", "{", "AppEvent::SelectAgentsOverviewThread { thread_id: target }");
  ("src/app/tests/agents_navigation_tests.rs", 680, "OpenThreadLink", "{", "assert_matches!(&event, AppEvent::OpenThreadLink { thread_id } if *thread_id == target);");
  ("src/app/tests/agents_navigation_tests.rs", 721, "Exit", "(", "if matches!(event, AppEvent::Exit(ExitMode::Immediate)) {");
  ("src/app/tests/agents_navigation_tests.rs", 909, "AgentPickerThreadsLoaded", "{", "if matches!(event, AppEvent::AgentPickerThreadsLoaded { .. }) {");
  ("src/app/tests/approvals_reviewer_error_tests.rs", 22, "UpdateApprovalsReviewer", "(", "AppEvent::UpdateApprovalsReviewer(ApprovalsReviewer::User),");
  ("src/app/tests/approvals_reviewer_error_tests.rs", 28, "InsertHistoryCell", "(", "Ok(AppEvent::InsertHistoryCell(cell)) => cell,");
  ("src/app/tests/archived_thread_tests.rs", 129, "ResumeUnarchivedThread", "(", ".find(|event| matches!(event, AppEvent::ResumeUnarchivedThread(id) if *id == thread_id))");
  ("src/app/tests/archived_thread_tests.rs", 148, "ResumeSessionByIdOrName", "(", "AppEvent::ResumeSessionByIdOrName(background_id.to_string()),");
  ("src/app/tests/archived_thread_tests.rs", 201, "ResumeUnarchivedThread", "(", "AppEvent::ResumeUnarchivedThread(thread_id),");
  ("src/app/tests/archived_thread_tests.rs", 267, "ResumeUnarchivedThread", "(", "AppEvent::ResumeUnarchivedThread(child),");
  ("src/app/tests/backend_banner_fallback_tests.rs", 84, "RateLimitsLoaded", "{", "AppEvent::RateLimitsLoaded {");
  ("src/app/tests/backend_banner_fallback_tests.rs", 124, "OpenUrlInBrowser", "{", "assert!(queued.iter().any(|event| matches!(event, AppEvent::OpenUrlInBrowser { url } if url == \"https://chatgpt.com/settings/usage\")));");
  ("src/app/tests/backend_banner_fallback_tests.rs", 128, "InsertHistoryCell", "(", "AppEvent::InsertHistoryCell(cell) => {");
  ("src/app/tests/backend_banner_fallback_tests.rs", 138, "PersistModelSelection", "{", "AppEvent::PersistModelSelection { .. } | AppEvent::CodexOp(_)");
  ("src/app/tests/backend_banner_fallback_tests.rs", 138, "CodexOp", "(", "AppEvent::PersistModelSelection { .. } | AppEvent::CodexOp(_)");
  ("src/app/tests/backend_banner_fallback_tests.rs", 157, "InsertHistoryCell", "(", ".any(|event| matches!(event, AppEvent::InsertHistoryCell(_)))");
  ("src/app/tests/backend_banner_fallback_tests.rs", 205, "RateLimitsLoaded", "{", "AppEvent::RateLimitsLoaded {");
  ("src/app/tests/backend_banner_fallback_tests.rs", 262, "ApplyBackendBannerFallback", "{", ".find(|event| matches!(event, AppEvent::ApplyBackendBannerFallback { thread_id } if *thread_id == id))");
  ("src/app/tests/backend_banner_fallback_tests.rs", 361, "UpdateModel", "(", "manual_selection_tx.send(AppEvent::UpdateModel(\"gpt-5.5\".into()));");
  ("src/app/tests/backend_banner_fallback_tests.rs", 391, "CodexOp", "(", ".find(|event| matches!(event, AppEvent::CodexOp(AppCommand::UserTurn { .. })))");
  ("src/app/tests/backend_banner_fallback_tests.rs", 408, "InsertHistoryCell", "(", "AppEvent::InsertHistoryCell(cell) => {");
  ("src/app/tests/backend_banner_fallback_tests.rs", 427, "UpdateModel", "(", ".find(|event| matches!(event, AppEvent::UpdateModel(_)))");
  ("src/app/tests/backend_banner_fallback_tests.rs", 449, "OpenUrlInBrowser", "{", ".any(|event| matches!(event, AppEvent::OpenUrlInBrowser { .. }))");
  ("src/app/tests/backend_banner_fallback_tests.rs", 469, "CodexOp", "(", ".any(|event| matches!(event, AppEvent::CodexOp(AppCommand::UserTurn { .. })))");
  ("src/app/tests/backend_banner_recovery_tests.rs", 49, "RateLimitsLoaded", "{", "if matches!(event, AppEvent::RateLimitsLoaded { .. }) {");
  ("src/app/tests/backend_banner_recovery_tests.rs", 91, "RefreshRateLimits", "{", "AppEvent::RefreshRateLimits {");
  ("src/app/tests/backend_banner_recovery_tests.rs", 101, "CodexOp", "(", "AppEvent::CodexOp(Op::UserTurn { items, .. })");
  ("src/app/tests/backend_banner_recovery_tests.rs", 108, "RateLimitsLoaded", "{", "AppEvent::RateLimitsLoaded {");
  ("src/app/tests/backend_banner_recovery_tests.rs", 171, "RateLimitsLoaded", "{", "assert_matches!(&loaded, AppEvent::RateLimitsLoaded { result: Ok(_), .. });");
  ("src/app/tests/backend_banner_recovery_tests.rs", 284, "RefreshRateLimits", "{", "AppEvent::RefreshRateLimits {");
  ("src/app/tests/backend_banner_recovery_tests.rs", 295, "RefreshRateLimits", "{", "AppEvent::RefreshRateLimits {");
  ("src/app/tests/backend_banner_recovery_tests.rs", 318, "RateLimitsLoaded", "{", "AppEvent::RateLimitsLoaded {");
  ("src/app/tests/backend_banner_recovery_tests.rs", 417, "RateLimitsLoaded", "{", "AppEvent::RateLimitsLoaded {");
  ("src/app/tests/backend_banner_recovery_tests.rs", 469, "RateLimitsLoaded", "{", "AppEvent::RateLimitsLoaded {");
  ("src/app/tests/backend_banner_recovery_tests.rs", 527, "RateLimitResetCreditConsumed", "{", "AppEvent::RateLimitResetCreditConsumed {");
  ("src/app/tests/backend_banner_recovery_tests.rs", 550, "RateLimitsLoaded", "{", "AppEvent::RateLimitsLoaded {");
  ("src/app/tests/backend_banner_recovery_tests.rs", 568, "RateLimitsLoaded", "{", "AppEvent::RateLimitsLoaded {");
  ("src/app/tests/backend_banner_startup_tests.rs", 38, "RateLimitsLoaded", "{", "AppEvent::RateLimitsLoaded {");
  ("src/app/tests/backend_banner_startup_tests.rs", 63, "CodexOp", "(", "if let AppEvent::CodexOp(AppCommand::UserTurn { model, items, .. }) = event {");
  ("src/app/tests/backend_ownership_tests.rs", 52, "ResumeBackendSession", "(", "AppEvent::ResumeBackendSession(routed)");
  ("src/app/tests/backend_ownership_tests.rs", 66, "InsertHistoryCell", "(", "AppEvent::InsertHistoryCell(cell) => {");
  ("src/app/tests/backend_ownership_tests.rs", 303, "DynamicToolResumeFailed", "{", "let event = AppEvent::DynamicToolResumeFailed {");
  ("src/app/tests/backend_ownership_tests.rs", 324, "DynamicToolResumeFailed", "{", "let event = AppEvent::DynamicToolResumeFailed {");
  ("src/app/tests/backend_ownership_tests.rs", 572, "InsertHistoryCell", "(", "let Some(AppEvent::InsertHistoryCell(cell)) = events.recv().await else {");
  ("src/app/tests/backend_ownership_tests.rs", 777, "CodexOp", "(", "AppEvent::CodexOp(AppCommand::UserTurn { .. })");
  ("src/app/tests/backend_sessions_tests.rs", 65, "TaskSearchResult", "{", "if revoke && let AppEvent::TaskSearchResult { cloud_epoch: Some(_), query, matches, .. } = &event {");
  ("src/app/tests/backend_sessions_tests.rs", 80, "StartFileSearch", "(", "app.handle_event(&mut tui, server, AppEvent::StartFileSearch(\"bluebird\".into())).await?;");
  ("src/app/tests/backend_sessions_tests.rs", 83, "StartFileSearch", "(", "if matches!(event, AppEvent::StartFileSearch(_) | AppEvent::TaskSearchResult { .. } | AppEvent::FileSearchResult { .. }) {");
  ("src/app/tests/backend_sessions_tests.rs", 83, "TaskSearchResult", "{", "if matches!(event, AppEvent::StartFileSearch(_) | AppEvent::TaskSearchResult { .. } | AppEvent::FileSearchResult { .. }) {");
  ("src/app/tests/backend_sessions_tests.rs", 83, "FileSearchResult", "{", "if matches!(event, AppEvent::StartFileSearch(_) | AppEvent::TaskSearchResult { .. } | AppEvent::FileSearchResult { .. }) {");
  ("src/app/tests/backend_sessions_tests.rs", 121, "AppendMessageHistoryEntry", "{", "AppEvent::AppendMessageHistoryEntry { text, .. } => Some(text),");
  ("src/app/tests/backend_sessions_tests.rs", 186, "ResolveCloudTaskRead", "{", "let read = |reply| AppEvent::ResolveCloudTaskRead {");
  ("src/app/tests/backend_sessions_tests.rs", 209, "ResolveCloudTaskRead", "{", "if matches!(event, AppEvent::ResolveCloudTaskRead { .. }) {");
  ("src/app/tests/backend_sessions_tests.rs", 281, "StartFileSearch", "(", "AppEvent::StartFileSearch(query) if !query.is_empty() => Some(query),");
  ("src/app/tests/background_exit_tests.rs", 26, "LaunchExternalEditor", ")", ".is_ok_and(|event| matches!(event, AppEvent::LaunchExternalEditor))");
  ("src/app/tests/background_exit_tests.rs", 36, "Exit", "(", "Ok(AppEvent::Exit(ExitMode::Immediate))");
  ("src/app/tests/background_exit_tests.rs", 59, "Exit", "(", "app.handle_event(&mut tui, &mut server, AppEvent::Exit(ExitMode::Immediate))");
  ("src/app/tests/background_exit_tests.rs", 485, "RunningTaskExit", "{", "AppEvent::RunningTaskExit {");
  ("src/app/tests/background_exit_tests.rs", 517, "RunningTaskExit", "{", "AppEvent::RunningTaskExit {");
  ("src/app/tests/background_exit_tests.rs", 643, "RunningTaskExit", "{", "AppEvent::RunningTaskExit {");
  ("src/app/tests/background_exit_tests.rs", 653, "Exit", "(", "assert_matches!(exit_event, AppEvent::Exit(ExitMode::ShutdownAfterInterrupt));");
  ("src/app/tests/background_exit_tests.rs", 739, "RunningTaskExit", "{", "AppEvent::RunningTaskExit {");
  ("src/app/tests/background_exit_tests.rs", 812, "AppendMessageHistoryEntry", "{", "Ok(AppEvent::AppendMessageHistoryEntry { text, .. }) if text == \"draft\"");
  ("src/app/tests/background_task_defaults_tests.rs", 603, "InsertHistoryCell", "(", "AppEvent::InsertHistoryCell(cell) => {");
  ("src/app/tests/background_task_defaults_tests.rs", 1000, "CodexOp", "(", "if matches!(event, AppEvent::CodexOp(_)) {");
  ("src/app/tests/background_task_defaults_tests.rs", 1187, "AgentsOverviewWorktreeCreated", "(", "AppEventSender::new(tx).send(AppEvent::AgentsOverviewWorktreeCreated(Ok(");
  ("src/app/tests/background_task_defaults_tests.rs", 1234, "OpenPermissionsPopup", ")", "Box::pin(app.handle_event(&mut tui, &mut server, AppEvent::OpenPermissionsPopup)).await?;");
  ("src/app/tests/background_task_defaults_tests.rs", 1237, "PermissionProfilesLoaded", "{", "let loaded = matches!(&event, AppEvent::PermissionProfilesLoaded { .. });");
  ("src/app/tests/background_task_defaults_tests.rs", 1261, "AgentsOverviewWorktreeCreated", "(", "if let Some(AppEvent::AgentsOverviewWorktreeCreated(result)) = events.recv().await {");
  ("src/app/tests/background_task_defaults_tests.rs", 1278, "AgentsOverviewWorktreeCreated", "(", "AppEvent::AgentsOverviewWorktreeCreated(Ok(result)),");
  ("src/app/tests/browsing_pagination_tests.rs", 83, "OlderThreadHistoryLoaded", "{", "let AppEvent::OlderThreadHistoryLoaded { cursor, .. } = first_event else {");
  ("src/app/tests/buffered_replay.rs", 173, "InsertHistoryCell", "(", "AppEvent::InsertHistoryCell(cell)");
  ("src/app/tests/buffered_replay.rs", 602, "InsertHistoryCell", "(", "AppEvent::InsertHistoryCell(cell)");
  ("src/app/tests/buffered_replay.rs", 678, "InsertHistoryCell", "(", "if let AppEvent::InsertHistoryCell(cell) = event {");
  ("src/app/tests/buffered_replay.rs", 746, "InsertHistoryCell", "(", "AppEvent::InsertHistoryCell(cell) => lines.extend(cell.display_lines(/*width*/ 80)),");
  ("src/app/tests/buffered_replay.rs", 747, "StartCommitAnimation", "|", "AppEvent::StartCommitAnimation | AppEvent::ConsolidateAgentMessage { .. } => {");
  ("src/app/tests/buffered_replay.rs", 747, "ConsolidateAgentMessage", "{", "AppEvent::StartCommitAnimation | AppEvent::ConsolidateAgentMessage { .. } => {");
  ("src/app/tests/buffered_replay.rs", 835, "InsertHistoryCell", "(", "AppEvent::InsertHistoryCell(cell) => {");
  ("src/app/tests/cloud_rows_tests.rs", 189, "ResumeBackendSession", "(", ".any(|e| matches!(e, AppEvent::ResumeBackendSession(t) if t.thread_id == id))");
  ("src/app/tests/cloud_rows_tests.rs", 207, "SelectAgentsOverviewThread", "{", "event @ AppEvent::SelectAgentsOverviewThread { .. } => {");
  ("src/app/tests/cloud_rows_tests.rs", 210, "FocusCloudTask", "(", "AppEvent::FocusCloudTask(target) => break target,");
  ("src/app/tests/cloud_rows_tests.rs", 424, "ForkAgentsOverviewThread", "{", ".find(|e| matches!(e, AppEvent::ForkAgentsOverviewThread { .. }))");
  ("src/app/tests/cloud_rows_tests.rs", 431, "ForkAgentsOverviewThreadReady", "{", ".find(|e| matches!(e, AppEvent::ForkAgentsOverviewThreadReady { thread_id } if *thread_id == id))");
  ("src/app/tests/cloud_rows_tests.rs", 571, "RetryCloudTask", "(", "if let AppEvent::RetryCloudTask(retry) = event {");
  ("src/app/tests/command_auth_daybreak_tests.rs", 137, "FetchModels", "{", "AppEvent::FetchModels { request_id } => Some(request_id),");
  ("src/app/tests/command_auth_daybreak_tests.rs", 142, "ModelsLoaded", "{", "let loaded = AppEvent::ModelsLoaded {");
  ("src/app/tests/command_auth_daybreak_tests.rs", 150, "ApiKeyCompatModelsLoaded", "{", "if matches!(event, AppEvent::ApiKeyCompatModelsLoaded { .. }) {");
  ("src/app/tests/config_toggles_tests.rs", 19, "SetPluginEnabled", "{", "AppEvent::SetPluginEnabled {");
  ("src/app/tests/config_toggles_tests.rs", 31, "BackendCompletion", "{", "if matches!(&event, AppEvent::BackendCompletion { event, .. }");
  ("src/app/tests/config_toggles_tests.rs", 32, "ConfigToggleSaved", "(", "if matches!(event.as_ref(), AppEvent::ConfigToggleSaved(_)))");
  ("src/app/tests/config_toggles_tests.rs", 64, "SetHookEnabled", "{", "let hook = |enabled: bool| AppEvent::SetHookEnabled {");
  ("src/app/tests/config_toggles_tests.rs", 252, "ThreadViewEvent", "{", "if let AppEvent::ThreadViewEvent { view_id, event } = event");
  ("src/app/tests/config_toggles_tests.rs", 253, "InsertHistoryCell", "(", "&& let AppEvent::InsertHistoryCell(cell) = *event");
  ("src/app/tests/connector_policy.rs", 46, "InstalledConnectorMentionsLoaded", "{", "AppEvent::InstalledConnectorMentionsLoaded {");
  ("src/app/tests/connector_policy.rs", 148, "FetchInstalledConnectorMentions", "{", "Ok(AppEvent::FetchInstalledConnectorMentions {");
  ("src/app/tests/connector_policy.rs", 157, "FetchConnectorsList", "{", "Ok(AppEvent::FetchConnectorsList {");
  ("src/app/tests/connector_policy.rs", 194, "FetchInstalledConnectorMentions", "{", "Ok(AppEvent::FetchInstalledConnectorMentions {");
  ("src/app/tests/connector_policy.rs", 216, "FetchInstalledConnectorMentions", "{", "Ok(AppEvent::FetchInstalledConnectorMentions {");
  ("src/app/tests/connector_policy.rs", 229, "ConnectorsLoaded", "{", "AppEvent::ConnectorsLoaded {");
  ("src/app/tests/connector_policy.rs", 241, "FetchConnectorsList", "{", "Ok(AppEvent::FetchConnectorsList {");
  ("src/app/tests/connector_policy.rs", 277, "ConnectorsLoaded", "{", "AppEvent::ConnectorsLoaded {");
  ("src/app/tests/connector_policy.rs", 289, "FetchConnectorsList", "{", "Ok(AppEvent::FetchConnectorsList {");
  ("src/app/tests/copy_mode_tests.rs", 16, "SelectTranscriptCopy", "{", "AppEvent::SelectTranscriptCopy { guard },");
  ("src/app/tests/copy_mode_tests.rs", 21, "InsertHistoryCell", "(", "AppEvent::InsertHistoryCell(cell) => Some(cell.display_lines(/*width*/ 80)),");
  ("src/app/tests/disconnect_tests.rs", 90, "CodexOp", "(", "actions: vec![Box::new(|tx| tx.send(AppEvent::CodexOp(Op::Interrupt)))],");
  ("src/app/tests/disconnect_tests.rs", 96, "CodexOp", "(", "app.handle_event(&mut tui, &mut session, AppEvent::CodexOp(op))");
  ("src/app/tests/disconnect_tests.rs", 122, "NewSession", "{", "app.handle_event(&mut tui, &mut session, AppEvent::NewSession { name: None })");
  ("src/app/tests/disconnect_tests.rs", 232, "Exit", "(", ".any(|e| matches!(e, AppEvent::Exit(_)))");
  ("src/app/tests/disconnect_tests.rs", 240, "Exit", "(", ".find(|event| matches!(event, AppEvent::Exit(_)))");
  ("src/app/tests/disconnect_tests.rs", 299, "NewAgentsOverviewSession", "{", "AppEvent::NewAgentsOverviewSession { .. }");
  ("src/app/tests/disconnect_tests.rs", 300, "NewAgentsOverviewWorktree", "{", "| AppEvent::NewAgentsOverviewWorktree { .. }");
  ("src/app/tests/disconnect_tests.rs", 301, "OpenResumePicker", "", "| AppEvent::OpenResumePicker");
  ("src/app/tests/disconnect_tests.rs", 302, "ForkAgentsOverviewThread", "{", "| AppEvent::ForkAgentsOverviewThread { .. }");
  ("src/app/tests/disconnect_tests.rs", 323, "RefreshConfigReasoningSummary", ")", "assert!(matches!(refresh, AppEvent::RefreshConfigReasoningSummary));");
  ("src/app/tests/disconnect_tests.rs", 354, "TerminalTitleSetupCancelled", ")", "tx.send(AppEvent::TerminalTitleSetupCancelled)");
  ("src/app/tests/disconnect_tests.rs", 370, "TerminalTitleSetupCancelled", ")", "Ok(AppEvent::TerminalTitleSetupCancelled)");
  ("src/app/tests/disconnect_tests.rs", 415, "CodexOp", "(", "AppEvent::CodexOp(Op::RealtimeConversationStop { thread_id }),");
  ("src/app/tests/disconnect_tests.rs", 586, "StatuslineRead", "(", ".any(|event| matches!(event, AppEvent::StatuslineRead(_))),");
  ("src/app/tests/disconnect_tests.rs", 654, "StartupThreadStarted", "{", "AppEvent::StartupThreadStarted {");
  ("src/app/tests/disconnect_tests.rs", 819, "CodexOp", "(", "AppEvent::CodexOp(Op::UserTurn { items, .. }) => Some(items),");
  ("src/app/tests/dynamic_tool_test_support.rs", 43, "DynamicToolCallCompleted", "{", "app_event_tx.send(AppEvent::DynamicToolCallCompleted {");
  ("src/app/tests/external_writer_fork_tests.rs", 32, "ForkCurrentSession", "{", ".any(|event| matches!(event, AppEvent::ForkCurrentSession { .. }))");
  ("src/app/tests/external_writer_fork_tests.rs", 66, "ForkCurrentSession", "{", ".filter(|event| matches!(event, AppEvent::ForkCurrentSession { name: None }))");
  ("src/app/tests/external_writer_fork_tests.rs", 97, "ForkCurrentSession", "{", ".any(|event| matches!(event, AppEvent::ForkCurrentSession { .. }))");
  ("src/app/tests/external_writer_fork_tests.rs", 112, "ForkCurrentSession", "{", ".any(|event| matches!(event, AppEvent::ForkCurrentSession { .. }))");
  ("src/app/tests/external_writer_fork_tests.rs", 200, "ForkCurrentSession", "{", "assert!(matches!(event, AppEvent::ForkCurrentSession { name: None }));");
  ("src/app/tests/external_writer_fork_tests.rs", 209, "InsertHistoryCell", "(", "AppEvent::InsertHistoryCell(cell) => {");
  ("src/app/tests/external_writer_fork_tests.rs", 270, "ForkCurrentSession", "{", "assert!(matches!(event, AppEvent::ForkCurrentSession { name: None }));");
  ("src/app/tests/external_writer_fork_tests.rs", 287, "InsertHistoryCell", "(", "AppEvent::InsertHistoryCell(cell) => {");
  ("src/app/tests/fork_workspace_roots_tests.rs", 163, "ForkCurrentSession", "{", "AppEvent::ForkCurrentSession { name: None },");
  ("src/app/tests/fresh_sparkle_tests.rs", 66, "OpenReasoningPopup", "{", "AppEvent::OpenReasoningPopup { .. }");
  ("src/app/tests/fresh_sparkle_tests.rs", 67, "UpdateModel", "(", "| AppEvent::UpdateModel(_)");
  ("src/app/tests/fresh_sparkle_tests.rs", 68, "ApplyModelSelection", "{", "| AppEvent::ApplyModelSelection { .. }");
  ("src/app/tests/fresh_sparkle_tests.rs", 69, "SelectSessionModel", "{", "| AppEvent::SelectSessionModel { .. }");
  ("src/app/tests/fresh_sparkle_tests.rs", 70, "AstraSelectedFromModelPicker", "{", "| AppEvent::AstraSelectedFromModelPicker { .. }");
  ("src/app/tests/fresh_sparkle_tests.rs", 72, "AstraSelectedFromModelPicker", "{", "if let AppEvent::AstraSelectedFromModelPicker { thread_id, .. } = &event {");
  ("src/app/tests/fresh_sparkle_tests.rs", 75, "AstraSelectedFromModelPicker", "{", "let changes_model = matches!(&event, AppEvent::AstraSelectedFromModelPicker { model, .. }");
  ("src/app/tests/fresh_sparkle_tests.rs", 463, "AstraSelectedFromModelPicker", "{", "AppEvent::AstraSelectedFromModelPicker {");
  ("src/app/tests/fresh_sparkle_tests.rs", 552, "UpdateModel", "(", "AppEvent::UpdateModel(_)");
  ("src/app/tests/fresh_sparkle_tests.rs", 553, "ApplyModelSelection", "{", "| AppEvent::ApplyModelSelection { .. }");
  ("src/app/tests/fresh_sparkle_tests.rs", 554, "UpdateReasoningEffort", "(", "| AppEvent::UpdateReasoningEffort(_)");
  ("src/app/tests/fresh_sparkle_tests.rs", 555, "SelectSessionModel", "{", "| AppEvent::SelectSessionModel { .. }");
  ("src/app/tests/fresh_sparkle_tests.rs", 556, "ApplyAdvancedReasoning", "{", "| AppEvent::ApplyAdvancedReasoning { .. }");
  ("src/app/tests/fresh_sparkle_tests.rs", 557, "AstraSelectedFromModelPicker", "{", "| AppEvent::AstraSelectedFromModelPicker { .. }");
  ("src/app/tests/fresh_sparkle_tests.rs", 627, "AstraSelectedFromModelPicker", "{", "confirmed |= matches!(event, AppEvent::AstraSelectedFromModelPicker { .. });");
  ("src/app/tests/fresh_sparkle_tests.rs", 630, "AstraSelectedFromModelPicker", "{", "AppEvent::AstraSelectedFromModelPicker { .. }");
  ("src/app/tests/fresh_sparkle_tests.rs", 631, "ApplyModelSelection", "{", "| AppEvent::ApplyModelSelection { .. }");
  ("src/app/tests/fresh_sparkle_tests.rs", 632, "UpdateReasoningEffort", "(", "| AppEvent::UpdateReasoningEffort(_)");
  ("src/app/tests/fresh_sparkle_tests.rs", 633, "PersistModelSelection", "{", "| AppEvent::PersistModelSelection { .. }");
  ("src/app/tests/history_hydration_tests.rs", 236, "OlderThreadHistoryLoaded", "{", "AppEvent::OlderThreadHistoryLoaded {");
  ("src/app/tests/history_hydration_tests.rs", 427, "ExportTranscript", "{", "let event = AppEvent::ExportTranscript {");
  ("src/app/tests/history_hydration_tests.rs", 482, "ExportTranscript", "{", "let confirm = AppEvent::ExportTranscript {");
  ("src/app/tests/key_chords.rs", 131, "Exit", "(", ".any(|event| matches!(event, AppEvent::Exit(_)))");
  ("src/app/tests/key_chords.rs", 137, "Exit", "(", ".any(|event| matches!(event, AppEvent::Exit(super::ExitMode::ShutdownFirst)))");
  ("src/app/tests/key_chords.rs", 186, "SubmitThreadOp", "{", "AppEvent::SubmitThreadOp {");
  ("src/app/tests/key_chords.rs", 258, "UpdateAskForApprovalPolicy", "(", "AppEvent::UpdateAskForApprovalPolicy(_)");
  ("src/app/tests/key_chords.rs", 259, "UpdateActivePermissionProfile", "(", "| AppEvent::UpdateActivePermissionProfile(_)");
  ("src/app/tests/key_chords.rs", 341, "ApproveRecentAutoReviewDenial", "{", ".filter(|event| matches!(event, AppEvent::ApproveRecentAutoReviewDenial { thread_id: target, id } if *target == thread_id && id == \"denied-action\"))");
  ("src/app/tests/key_chords.rs", 387, "ChooseCloudEnvironment", ")", ".any(|event| matches!(event, AppEvent::ChooseCloudEnvironment))");
  ("src/app/tests/key_chords.rs", 404, "CycleNewConversationBackend", ")", ".any(|event| matches!(event, AppEvent::CycleNewConversationBackend))");
  ("src/app/tests/key_chords.rs", 415, "CycleNewConversationBackend", ")", ".any(|event| matches!(event, AppEvent::CycleNewConversationBackend))");
  ("src/app/tests/key_chords.rs", 428, "CycleNewConversationBackend", ")", ".any(|event| matches!(event, AppEvent::CycleNewConversationBackend))");
  ("src/app/tests/key_chords.rs", 763, "OpenWarnings", ")", ".any(|event| matches!(event, AppEvent::OpenWarnings))");
  ("src/app/tests/key_chords.rs", 847, "OpenConfigEditor", "(", "crate::app_event::AppEvent::OpenConfigEditor(handoff) => Some(handoff),");
  ("src/app/tests/key_chords.rs", 876, "TerminalTitleSetup", "{", ".any(|event| matches!(event, crate::app_event::AppEvent::TerminalTitleSetup { .. }))");
  ("src/app/tests/key_chords.rs", 903, "OpenConfigEditor", "(", "crate::app_event::AppEvent::OpenConfigEditor(handoff) => Some(handoff),");
  ("src/app/tests/key_chords.rs", 2317, "StartSide", "{", ".any(|event| matches!(event, AppEvent::StartSide { parent_thread_id, .. } if parent_thread_id == parent));");
  ("src/app/tests/key_chords.rs", 2460, "KeymapCaptured", "{", "let AppEvent::KeymapCaptured {");
  ("src/app/tests/key_chords.rs", 2520, "KeymapCaptured", "{", "matches!(rx.try_recv()?, crate::app_event::AppEvent::KeymapCaptured { key: captured, .. } if captured == expected)");
  ("src/app/tests/local_command_scroll_tests.rs", 115, "SyntaxThemeSelected", "{", "if let AppEvent::SyntaxThemeSelected { name } = &event {");
  ("src/app/tests/local_command_scroll_tests.rs", 161, "SyntaxThemeSelected", "{", "AppEvent::SyntaxThemeSelected {");
  ("src/app/tests/local_command_scroll_tests.rs", 164, "StatusLineSetup", "{", "AppEvent::StatusLineSetup {");
  ("src/app/tests/local_command_scroll_tests.rs", 168, "TerminalTitleSetup", "{", "AppEvent::TerminalTitleSetup { items: vec![] },");
  ("src/app/tests/local_command_scroll_tests.rs", 169, "PersistModelSelection", "{", "AppEvent::PersistModelSelection {");
  ("src/app/tests/local_command_scroll_tests.rs", 173, "ApplyAdvancedReasoning", "{", "AppEvent::ApplyAdvancedReasoning {");
  ("src/app/tests/local_command_scroll_tests.rs", 177, "PersistPlanModeReasoningEffort", "(", "AppEvent::PersistPlanModeReasoningEffort(Some(ReasoningEffortConfig::High)),");
  ("src/app/tests/local_command_scroll_tests.rs", 178, "UpdateMemorySettings", "{", "AppEvent::UpdateMemorySettings {");
  ("src/app/tests/local_command_scroll_tests.rs", 182, "EnableFeatureForNewThreads", "(", "AppEvent::EnableFeatureForNewThreads(Feature::MemoryTool),");
  ("src/app/tests/local_command_scroll_tests.rs", 183, "KeymapCaptured", "{", "AppEvent::KeymapCaptured {");
  ("src/app/tests/local_command_scroll_tests.rs", 189, "KeymapCleared", "{", "AppEvent::KeymapCleared {");
  ("src/app/tests/local_command_scroll_tests.rs", 197, "SyntaxThemeSelected", "{", "let is_theme = matches!(event, AppEvent::SyntaxThemeSelected { .. });");
  ("src/app/tests/local_command_scroll_tests.rs", 261, "SelectSessionModel", "{", "AppEvent::SelectSessionModel {");
  ("src/app/tests/local_command_scroll_tests.rs", 269, "UpdateLunaReserveReasoning", "{", "AppEvent::UpdateLunaReserveReasoning {");
  ("src/app/tests/local_command_scroll_tests.rs", 275, "ResetMemories", ",", "(AppEvent::ResetMemories, \"Reset local memories.\"),");
  ("src/app/tests/local_command_scroll_tests.rs", 277, "KeymapCaptured", "{", "AppEvent::KeymapCaptured {");
  ("src/app/tests/local_command_scroll_tests.rs", 286, "KeymapCleared", "{", "AppEvent::KeymapCleared {");
  ("src/app/tests/local_command_scroll_tests.rs", 295, "UpdateLunaReserveReasoning", "{", "if matches!(event, AppEvent::UpdateLunaReserveReasoning { .. }) {");
  ("src/app/tests/local_command_scroll_tests.rs", 348, "KeymapCaptured", "{", "AppEvent::KeymapCaptured {");
  ("src/app/tests/local_command_scroll_tests.rs", 419, "InsertHistoryCell", "(", "if matches!(event, AppEvent::InsertHistoryCell(_)) {");
  ("src/app/tests/local_command_scroll_tests.rs", 525, "FollowTranscript", ")", "assert_matches!(&follow, AppEvent::FollowTranscript);");
  ("src/app/tests/local_command_scroll_tests.rs", 531, "PersistServiceTierSelection", "{", "AppEvent::PersistServiceTierSelection { service_tier: Some(tier) }");
  ("src/app/tests/local_command_scroll_tests.rs", 562, "FollowTranscript", ")", "assert_matches!(&follow, AppEvent::FollowTranscript);");
  ("src/app/tests/local_command_scroll_tests.rs", 571, "OpenAnalytics", "{", "assert_matches!(&open, AppEvent::OpenAnalytics { view: None });");
  ("src/app/tests/local_command_scroll_tests.rs", 595, "InsertHistoryCell", "(", "AppEvent::InsertHistoryCell(Box::new(PlainHistoryCell::new(vec![");
  ("src/app/tests/luna_reserve_recovery_tests.rs", 136, "CodexOp", "(", ".find(|event| matches!(event, AppEvent::CodexOp(AppCommand::UserTurn { .. })))");
  ("src/app/tests/luna_reserve_recovery_tests.rs", 144, "RateLimitsLoaded", "{", "AppEvent::RateLimitsLoaded {");
  ("src/app/tests/luna_reserve_recovery_tests.rs", 205, "RateLimitsLoaded", "{", "AppEvent::RateLimitsLoaded {");
  ("src/app/tests/luna_reserve_recovery_tests.rs", 225, "CodexOp", "(", "AppEvent::CodexOp(op @ AppCommand::UserTurn { .. }) => Some(op),");
  ("src/app/tests/luna_reserve_recovery_tests.rs", 249, "RateLimitsLoaded", "{", "AppEvent::RateLimitsLoaded {");
  ("src/app/tests/luna_reserve_recovery_tests.rs", 290, "CodexOp", "(", "AppEvent::CodexOp(_) | AppEvent::PersistModelSelection { .. }");
  ("src/app/tests/luna_reserve_recovery_tests.rs", 290, "PersistModelSelection", "{", "AppEvent::CodexOp(_) | AppEvent::PersistModelSelection { .. }");
  ("src/app/tests/luna_reserve_recovery_tests.rs", 297, "InsertHistoryCell", "(", "AppEvent::InsertHistoryCell(cell) => {");
  ("src/app/tests/math_interruption_tests.rs", 73, "ConsolidateAgentMessage", "{", "if let AppEvent::ConsolidateAgentMessage { source, .. }");
  ("src/app/tests/math_interruption_tests.rs", 74, "ConsolidateProposedPlan", "(", "| AppEvent::ConsolidateProposedPlan(");
  ("src/app/tests/math_interruption_tests.rs", 82, "InsertHistoryCell", "(", "AppEvent::InsertHistoryCell(_)");
  ("src/app/tests/math_interruption_tests.rs", 83, "ConsolidateAgentMessage", "{", "| AppEvent::ConsolidateAgentMessage { .. }");
  ("src/app/tests/math_interruption_tests.rs", 84, "ConsolidateProposedPlan", "(", "| AppEvent::ConsolidateProposedPlan(_)");
  ("src/app/tests/mcp_login_tests.rs", 26, "StartMcpLogin", "{", "AppEvent::StartMcpLogin {");
  ("src/app/tests/mcp_login_tests.rs", 42, "McpLoginStarted", "{", "AppEvent::McpLoginStarted {");
  ("src/app/tests/mcp_login_tests.rs", 114, "McpLoginStarted", "{", "AppEvent::McpLoginStarted {");
  ("src/app/tests/mcp_login_tests.rs", 297, "McpLoginStarted", "{", "AppEvent::McpLoginStarted {");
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
   All are OCaml String.trim (ASCII whitespace only)
   where upstream uses Rust str::trim (Unicode
   White_Space), now via
   Codex_markdown_table_render.trim_whitespace:
   Codex_stream_controller_core.push_delta against
   streaming/controller.rs push_delta (line 154): a
   first delta of NBSP/ideographic space only counted
   as text and was displayed, where upstream returns
   false and keeps has_text unset.
   Codex_markdown_table_render.first_non_empty_only_text
   against markdown_render.rs (lines 2419, 2424): an
   NBSP-only first cell counted as content and an
   NBSP-only rest cell blocked the spillover verdict.
   Codex_markdown_render_writer.style_link_label and
   pop_link has_label against markdown_render.rs
   (lines 2510, 2563): an NBSP-only link label counted
   as visible, suppressing the target-label fallback.
   Working spinner, approval overlay and bottom-pane
   semantics untouched.  Negative probes pin each. *)
let unicode_trim_pin =
  let nbsp = "\xc2\xa0" in
  let ideo = "\xe3\x80\x80" in
  let module T = Codex_markdown_table_render in
  let cell text =
    { (T.table_cell_default ()) with
      T.cell_lines =
        [ T.hyperlink_line_new
            (T.line_of_spans [ T.span text "" ]) ] }
  in
  let module C = Codex_stream_controller_core in
  let core = C.stream_core_new (Some 80) "/tmp" C.Rich None in
  T.first_non_empty_only_text [ cell nbsp ] = None
  && T.first_non_empty_only_text [ cell ideo ] = None
  && T.first_non_empty_only_text [ cell "x"; cell nbsp ]
     = Some "x"
  && T.first_non_empty_only_text [ cell " x " ] = Some " x "
  && T.first_non_empty_only_text [ cell "x"; cell "y" ] = None
  && C.push_delta core nbsp = false
  && not core.C.state.C.has_text
  && C.push_delta core ideo = false
  && not core.C.state.C.has_text
  && C.push_delta core "x"
  && core.C.state.C.has_text

let app_event_event_dispatch_mcp_login_tests_pin =
  List.length embodied_entries = 700

  && count_form Struct_payload = 439
  && count_form Tuple_payload = 185
  && count_form Unit_or_reference = 76
  && List.length distinct_files = 83
  && count_variant "InsertHistoryCell" = 45
  && (match embodied_entries with
      | (path, line, variant, head, _) :: _ ->
          path = "src/app/event_dispatch.rs" && line = 1276
          && variant = "McpInventoryLoaded" && head = "{"
      | [] -> false)
  && (match List.nth embodied_entries 699 with
      | path, line, variant, head, _ ->
          path = "src/app/tests/mcp_login_tests.rs"
          && line = 297 && variant = "McpLoginStarted"
          && head = "{"
      | exception _ -> false)
  && List.for_all
       (fun (_, _, variant, _, _) ->
         Codex_app_event.is_variant variant)
       embodied_entries
  && unicode_trim_pin
