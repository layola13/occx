(* App long tail (T7 stub-clearing, 2026-12-23 night).
   Upstream: codex-rs/tui/app/event_dispatch.rs, app/thread_routing.rs, app/startup.rs
   app/session_lifecycle.rs, app/event_dispatch/legacy.rs
   app/config_persistence.rs, app/agents_overview.rs
   app/owned_transcript.rs, app/background_requests.rs
   app/thread_events.rs, app/sidebar_document.rs
   app/resume_preparation.rs, app/side.rs, app/app_server_events.rs
   app/app_server_requests.rs, app/agents_overview_view.rs
   app/input.rs, app/dots/mod.rs, app/backend_selection.rs
   app/sidebar.rs, app/reconnect.rs, app/agents_overview_threads.rs
   app/working_directory.rs, app/agents_overview_discovery.rs
   app/resize_reflow.rs, app/agents_overview_actions.rs
   app/history_pagination.rs, app/side_pane.rs, app/recap.rs
   app/dots/sync.rs, app/side_focus.rs
   app/pending_interactive_replay.rs, app/agent_navigation.rs
   app/cloud_rows.rs, app/thread_title.rs, app/model_defaults.rs
   app/root_view.rs, app/thread_goal_actions.rs
   app/thread_views.rs, app/startup_prompts.rs
   app/agent_center/rows.rs, app/backend_threads.rs
   app/sidebar_subagents.rs, app/conversation_workspace.rs
   app/thread_view_lifecycle.rs, app/new_session.rs
   app/sidebar_files.rs, app/model_welcome.rs
   app/thread_session_state.rs, app/dots/replies.rs
   app/transcript_export.rs, app/dots/history.rs
   app/sidebar_document/watch.rs, app/view_routing.rs
   app/realtime_delivery.rs at 52baeae.
   Per file: module doc, constants, enum variants (state
   machines), struct fields, function order (event-handling
   order), match-arm order (dispatch order), AppEvent/KeyCode
   references in first-use order, and UI wording verbatim.
   Deep wiring (async providers, app-server calls, ratatui
   Buffer painting) remains pending; rendering text/order
   transcribed here, painting delegated at wiring.
   ococ reuse (CONTRACT section 6, no dune dep): mini/
   mini_live scrollback+footer+loop, tui_notty paint/events,
   tui_input editor kernel, tui_dialog picker, permission.ml
   hybrid Once/Always/Reject interaction. Codex-surface
   semantics/wording below transcribed new per lion
   criterion. *)

let index_of x xs =
  let rec go i = function
    | [] -> None
    | y :: _ when y = x -> Some i
    | _ :: rest -> go (i + 1) rest
  in
  go 0 xs

let lookup key pairs =
  try Some (List.assoc key pairs) with Not_found -> None

(* ---- app/event_dispatch.rs (2982 upstream lines) ---- *)
(* AppEvent dispatch for the TUI app.  Every new event must go throug *)
(* h the synchronous match in `dispatch_event`. For requests, use `Ap *)
(* pEventSender::send_when_ready` to deliver a scoped completion. Kee *)
(* p the event loop free to handle input and draw while the worker is *)
(*  running. *)
module App_event_dispatch = struct
  let upstream_lines = 2982
  let constants = [
    ("SHUTDOWN_FIRST_EXIT_TIMEOUT", "Duration::from_secs( 2)");
    ("MAX_PENDING_PER_THREAD", "8");
  ]
  let enums = [
    ("Dispatch", [
       "Done"; "Legacy";
     ]);
  ]
  let structs = [
    ("LegacyEvent", [
       "event: AppEvent"; "from_agents_overview: bool"; "sparkle_model: Option<String>"; "verify_daemon: bool";
     ]);
  ]
  let functions_in_order = [
    "finish_thread_input_drain"; "handle_event"; "dispatch_event";
    "apply_keymap_capture"; "refresh_plugin_mentions_after_config_write"; "apply_keymap_clear";
    "handle_exit_mode"; "reset_after_leaving_thread"; "archive_current_thread";
    "resume_archive_work"; "reset_removed_voice"; "queue_archive";
    "delete_current_thread";
  ]
  let match_arms_in_order = [
    "Dispatch::Done(control)";
    "Dispatch::Legacy(pending)";
    "| AppEvent::StopAgentsOverviewThread { thread_id }";
    "| AppEvent::NewAgentsOverviewWorktree { backend_id, .. }";
    "event";
    "AppEvent::SystemSleep";
    "AppEvent::ThreadViewEvent { .. } | AppEvent::BackendCompletion { .. }";
    "AppEvent::ThreadInterruptFailed(failure)";
    "AppEvent::RetryReconnect";
    "AppEvent::ExitFromReconnect";
    "AppEvent::ConfirmDaemonRestart";
    "AppEvent::RunDaemonRestart";
    "AppEvent::ReviewMisalignment(review)";
    "AppEvent::CloseMisalignmentReview";
    "|| cwds_differ(cwd, self.config.cwd.as_path())";
    "AppEvent::StartManagedWorktree { mode, name }";
    "AppEvent::ManagedWorktreeCreated(created)";
    "AppEvent::BrowseManagedWorktrees";
    "AppEvent::ManagedWorktreesLoaded { request, result }";
    "AppEvent::ManagedWorktreeAction { request, action }";
    "AppEvent::ShowManagedWorktreeActions { request, entry }";
    "AppEvent::ConfirmManagedWorktreeRemoval { request, root }";
    "AppEvent::RemoveManagedWorktree { request, root }";
    "AppEvent::ManagedWorktreeRemoved { root, result }";
    "Ok(())";
    "Err(error)";
    "Ok(metadata) if metadata.is_dir()";
    "Ok(_)";
    "AppEvent::DynamicToolResumeFailed { backend_id, thread_id, release }";
    "Some(channel)";
    "None";
    "AppEvent::ResolveCloudTaskRead { caller, target, cloud_epoch, reply }";
    "AppEvent::OpenStatuslinePicker(key)";
    "AppEvent::CloseStatuslinePicker(scan)";
    "AppEvent::StatuslinePicker { scan, updates }";
    "AppEvent::TaskToolsAvailable { backend_id, thread_id }";
    "AppEvent::RequestOlderScrollbackHistory { thread_id }";
    "AppEvent::UpdateWarnings { transcript, dismissed, kept }";
    "AppEvent::CopyWarning(text)";
    "Some(path)";
    "AppEvent::ResumeQueuedInput(hold)";
    "AppEvent::TranscriptCopyClosed";
    "AppEvent::SelectTranscriptCopy { guard }";
    "AppEvent::CopySelection { text, label, format, feedback }";
    "AppEvent::RawOutputModeChanged { enabled }";
    "AppEvent::OpenResumePicker";
    "AppEvent::RetryCloudTask(key)";
    "| AppEvent::StartCloudConversation { .. }";
    "AppEvent::ArchivePrimaryChecked(key, removes_primary)";
    "AppEvent::FinishPromptRevert { thread_id, nth_user_message }";
    "AppEvent::BeginInitialHistoryReplayBuffer";
    "AppEvent::BeginThreadSwitchHistoryReplayBuffer";
    "AppEvent::ResetTranscriptForThreadSwitch";
    "AppEvent::ResetTranscriptForThreadSwitchPreservingScreen";
    "AppEvent::CommitRealtimeTranscriptHistory";
    "AppEvent::FollowTranscript";
    "AppEvent::InsertHistoryCell(mut cell)";
    "AppEvent::InsertRecoveredHistoryCell { cell, order }";
    "AppEvent::CompleteBackgroundCommand(cell)";
    "AppEvent::TurnTipReady { thread_id, turn_id }";
    "AppEvent::EndInitialHistoryReplayBuffer";
    "| AppEvent::ConsolidateProposedPlan(_))";
    "AppEvent::StartCommitAnimation";
    "AppEvent::StopCommitAnimation";
    "AppEvent::FatalExitRequest(message)";
    "AppEvent::ImagesPrepared(id)";
    "AppEvent::AppendMessageHistoryEntry { thread_id, text }";
    "AppEvent::ApproveRecentAutoReviewDenial { thread_id, id }";
    "AppEvent::OpenOrganizationAnnouncement { body }";
    "AppEvent::DiffResult { thread_id, cwd, text }";
    "AppEvent::SecuritySetupLoaded { request_id, identity, notice }";
    "AppEvent::OpenUrlInBrowser { url }";
    "AppEvent::OpenDesktopThread { thread_id }";
    "AppEvent::PetSelected { pet_id }";
    "AppEvent::PetPreviewRequested { pet_id }";
    "AppEvent::PetPreviewLoaded { request_id, result }";
    "AppEvent::RefreshConnectors { force_refetch }";
    "AppEvent::PluginInstallAuthAdvance { refresh_connectors }";
    "AppEvent::PluginInstallAuthAbandon";
    "AppEvent::CheckPlugins { thread_id, request_id }";
    "AppEvent::PluginsChecked { request_id, enabled }";
    "AppEvent::FetchPluginsList { cwd }";
    "AppEvent::FetchHooksList { target }";
    "AppEvent::OpenMarketplaceAddPrompt";
    "AppEvent::OpenMarketplaceAddLoading { source }";
    "AppEvent::OpenMarketplaceUpgradeLoading { marketplace_name }";
    "AppEvent::PluginsLoaded { cwd, result, .. }";
    "AppEvent::OpenPluginsList { cwd, response }";
    "AppEvent::HooksLoaded { target, result }";
    "AppEvent::FetchMarketplaceAdd { cwd, source }";
    "AppEvent::MarketplaceUpgradeLoaded { owner, cwd, result }";
    "AppEvent::FetchPluginDetail { cwd, params }";
    "AppEvent::PluginDetailLoaded { cwd, result }";
    "AppEvent::ConfigToggleSaved(saved)";
    "AppEvent::FetchMcpInventory { detail, thread_id }";
    "AppEvent::FetchMcpServerNames { request_id, environment_id }";
    "AppEvent::McpServerNamesLoaded { request_id, names }";
    "AppEvent::StartMcpLogin { name, environment_id, thread_id }";
    "AppEvent::CloudAccountLoginChecked { backend, check_id, current }";
    "AppEvent::CloudAccountAccessLost { backend }";
    "AppEvent::CloudAccountSkillsLoaded { backend, request_id, result }";
    "AppEvent::SkillsListLoaded { result, .. }";
    "AppEvent::FileSearchResult { query, matches }";
    "AppEvent::RefreshRateLimits { origin }";
    "AppEvent::RestoreBackgroundTerminals(thread_id)";
    "AppEvent::BackgroundTerminalsLoaded { request_id, terminals }";
    "AppEvent::RefreshStatusLineWorkspaceHeadline { request_id }";
    "AppEvent::SendAddCreditsNudgeEmail { credit_type }";
    "AppEvent::AddCreditsNudgeEmailFinished { request_id, result }";
    "AppEvent::OpenAnalytics { view: summary_view }";
    "AppEvent::OpenRateLimitResetCredits";
    "AppEvent::AgentsOverviewUsageLoaded { thread_id, request_id, result }";
    "AppEvent::CommitPendingUsageOutput";
    "AppEvent::CommitPendingUsageOutputAfterStreamShutdown";
    "AppEvent::BackgroundVoiceError { thread_id, message }";
    "AppEvent::RealtimeConversationStateChanged";
    "AppEvent::ResetRemovedVoice(key, thread_id, revoked, ready)";
    "AppEvent::RealtimeSleepStopTimeout { thread_id, attempt_id }";
    "AppEvent::RealtimeSessionLockStopped { thread_id }";
    "AppEvent::CloudRealtimeStopFailed { thread_id, attempt_id, error }";
    "AppEvent::SettingsSelectionClosed";
    "AppEvent::SettingsSelectionSettled";
    "AppEvent::FetchPermissionProfiles { request_id, thread_cwd }";
    "AppEvent::PermissionProfilesLoaded { request_id, result }";
    "AppEvent::SyncModelCatalog";
    "AppEvent::FetchModels { request_id }";
    "&& self.chat_widget.daybreak_uses_api_key_auth()";
    "AppEvent::OpenReasoningPopup { model }";
    "AppEvent::OpenAdvancedReasoningPopup { model }";
    "AppEvent::OpenAllModelsPopup";
    "AppEvent::OpenFeedbackConsent { category, share }";
    "AppEvent::CloudFeedbackReady(key, cell)";
    "AppEvent::OpenQuickDialEditor { target, dial }";
    "AppEvent::OpenQuickDialSavePicker(dial)";
    "AppEvent::ConfirmQuickDial { slot, dial }";
    "AppEvent::RecallQuickDial { slot, thread_id }";
    "AppEvent::CyberModelAutoReviewNotice";
    "AppEvent::RefreshCloudSkillPicker";
    "AppEvent::RefreshCloudPluginPicker";
    "AppEvent::RefreshPluginMentions";
    "AppEvent::PluginMentionsLoaded { mut result, .. }";
    "AppEvent::OpenCloudPluginDetail { thread_id, plugin_id }";
    "AppEvent::OpenCloudPluginsList { thread_id }";
    "AppEvent::OpenRealtimeSoundDevices";
    "AppEvent::OpenRealtimeVoices";
    "AppEvent::RealtimeVoicesLoaded { origin, result }";
    "Ok(settings)";
    "AppEvent::OpenRealtimeDevicePicker { kind }";
    "AppEvent::OpenRealtimeInputChannels { device }";
    "AppEvent::RealtimeDevicesListed { origin, kind, result }";
    "Ok(devices)";
    "AppEvent::PersistRealtimeVoiceSelection { voice }";
    "AppEvent::RealtimeVoiceSaved { origin, result }";
    "Ok(name)";
    "AppEvent::ToggleCloudServiceTier { thread_id, tier }";
    "Some(tier)";
    "codex_protocol::config_types::SERVICE_TIER_DEFAULT_REQUEST_VALUE";
    "\"priority\"";
    "tier";
    "AppEvent::FetchExperimentalFeatures { thread_id, response_tx }";
    "AppEvent::SaveExperimentalFeatures { thread_id, updates, response_tx }";
    "AppEvent::UpdateRateLimitSwitchPromptHidden(hidden)";
    "AppEvent::Dot(_)";
    "AppEvent::OpenAgentsOverview";
    "AppEvent::GuardAgentsTaskKey(key)";
    "AppEvent::OpenAgentsOverviewFromKey(key)";
    "AppEvent::SearchAgentsOverview(id, limit)";
    "AppEvent::ShowMoreAgentsOverview";
    "AppEvent::RefreshViewedThread { backend_id, thread_id, revision }";
    "AppEvent::AgentsOverviewGroupsUpdated";
    "AppEvent::AgentsOverviewThreadsLoaded { request_id, result }";
    "AppEvent::ForkAgentsOverviewThreadReady { .. }";
    "AppEvent::RenameAgentsOverviewThread { thread_id, name }";
    "AppEvent::ToggleAgentsOverviewPin { thread_id, pinned, target }";
    "AppEvent::HideAgentsOverviewThread { thread_id }";
    "AppEvent::ConfirmAgentsOverviewAction { thread_id, action }";
    "AppEvent::DiscoverSidebarAgents(root)";
    "AppEvent::SavedChatReleased { target, request }";
    "AppEvent::OpenModelSidebarDocument { backend, thread_id, document }";
    "AppEvent::SidebarFilesLoaded { backend_id, parent, request, page }";
    "AppEvent::OpenSkillsList";
    "AppEvent::OpenManageSkillsPopup";
    "AppEvent::SetHookEnabled { key, enabled }";
    "AppEvent::TrustHook { key, current_hash }";
    "AppEvent::TrustHooks { updates }";
    "AppEvent::HookTrusted { result }";
    "AppEvent::OpenReviewCustomPrompt";
    "AppEvent::ManageSkillsClosed";
    "AppEvent::FullScreenUserVerificationRequest(request)";
    "AppEvent::FullScreenApprovalRequest(request)";
    "ApprovalRequest::ApplyPatch(request)";
    "ApprovalRequest::Exec(request)";
    "ApprovalRequest::Permissions(request)";
    "ApprovalRequest::McpElicitation(request)";
    "AppEvent::StatusLineBranchUpdated { cwd, branch }";
    "AppEvent::StatusLineGitSummaryUpdated { task, summary }";
    "AppEvent::StatusLineWorkspaceHeadlineUpdated { request_id, result }";
    "AppEvent::StatusLineSetupCancelled";
    "AppEvent::TerminalTitleSetupPreview { items }";
    "AppEvent::TerminalTitleSetupCancelled";
    "AppEvent::Provider(event)";
    "AppEvent::OpenConfigEditor(handoff)";
    "AppEvent::TestConfigNotification";
    "AppEvent::SendConfigTestNotification { generation }";
    "AppEvent::SyntaxThemePreviewed";
    "AppEvent::OpenKeymapActionMenu { context, action }";
    "AppEvent::OpenKeymapReplaceBindingMenu { context, action }";
    "AppEvent::OpenKeymapDebug";
    "AppEvent::GenerateRecap { thread_id }";
    "AppEvent::CheckRecap { thread_id }";
    "| AppEvent::YearRecap(..)";
    "Ok(outcome)";
    "Err(err)";
    "crate::keymap_setup::KeymapEditOutcome::Unchanged { message }";
    "Ok(runtime_keymap)";
    "[binding]";
    "bindings";
    "Ok(keymap_config)";
    "ExitMode::ShutdownFirst | ExitMode::ShutdownAfterInterrupt";
    "ExitMode::Immediate";
  ]
  let app_events_in_order = [
    "Dot"; "ForkAgentsOverviewThreadReady"; "ForkCurrentSession";
    "RevertSessionForPromptEdit"; "Exit"; "OpenFeedback";
    "DynamicToolThreadStarted"; "DynamicToolResumeFailed"; "ResolveCloudTaskRead";
    "TaskToolsAvailable"; "RetryReconnect"; "CloudAccountAccessLost";
    "CloudAccountLoginChecked"; "CloudAccountSkillsLoaded"; "ExitFromReconnect";
    "OpenDaemonMenu"; "OpenWarnings"; "StatusLineSetup";
    "OpenStatuslinePicker"; "CloseStatuslinePicker"; "ChooseStatuslineProvider";
    "CreateCustomStatusline"; "StatuslinePicker"; "StatusLineSetupCancelled";
    "TerminalTitleSetup"; "TerminalTitleSetupPreview"; "TerminalTitleSetupCancelled";
    "OpenConfigEditor"; "Provider"; "SyntaxThemeSelected";
    "SyntaxThemePreviewed"; "OpenKeymapActionMenu"; "OpenKeymapReplaceBindingMenu";
    "OpenKeymapCapture"; "OpenKeymapDebug"; "KeymapCaptured";
    "KeymapCleared"; "TestConfigNotification"; "SendConfigTestNotification";
    "SaveConfigPreference"; "SaveReasoningSummary"; "RefreshConfigReasoningSummary";
    "CopyWarning"; "UpdateWarnings"; "CopySelection";
    "SelectTranscriptCopy"; "ResumeQueuedInput"; "TranscriptCopyClosed";
    "ConfirmDaemonUpdate"; "RunDaemonUpdate"; "ThreadInterruptFailed";
    "OlderThreadHistoryLoaded"; "InsertHistoryCell"; "CloudFeedbackReady";
    "InsertRecoveredHistoryCell"; "CompleteBackgroundCommand"; "CommitRealtimeTranscriptHistory";
    "SideCreated"; "SideChatRemovalFinished"; "SideChatArchived";
    "SavedChatPrepared"; "SavedChatReleased"; "StartQueuedSavedChat";
    "OpenSidebarAgent"; "OpenSidebarDocument"; "OpenModelSidebarDocument";
    "SidebarDocumentResolved"; "SidebarDocumentLoaded"; "SidebarFilesLoaded";
    "SavedSideChatsLoaded"; "ThreadReplayFinished"; "ResetTranscriptForThreadSwitch";
    "ResetTranscriptForThreadSwitchPreservingScreen"; "FinishPromptRevert"; "ManagedWorktreeCreated";
    "AgentsOverviewWorktreeCreated"; "ConfirmAgentsOverviewAction"; "RunAgentsOverviewAction";
    "ToggleAgentsOverviewPin"; "AgentsOverviewPinToggled"; "ThreadNameSaved";
    "ConfigToggleSaved"; "ArchivePrimaryChecked"; "ArchiveFinished";
    "ResetRemovedVoice"; "OpenAgentsOverview"; "OpenAgentsOverviewFromKey";
    "ShowMoreAgentsOverview"; "AgentsOverviewGroupsUpdated"; "AgentsOverviewThreadsLoaded";
    "AgentsOverviewUsageLoaded"; "AppendMessageHistoryEntry"; "BeginInitialHistoryReplayBuffer";
    "BeginThreadSwitchHistoryReplayBuffer"; "EndInitialHistoryReplayBuffer"; "UserVerificationFinished";
    "DynamicToolCallCompleted"; "ThreadTitleStarted"; "GeneratedThreadTitle";
    "RecapStarted"; "RecapGenerated"; "FatalExitRequest";
    "ForkAgentsOverviewThread"; "RenameAgentsOverviewThread"; "StopAgentsOverviewThread";
    "NewAgentsOverviewSession"; "NewAgentsOverviewWorktree"; "OpenWindowsSandboxEnablePrompt";
    "OpenWindowsSandboxFallbackPrompt"; "BeginWindowsSandboxElevatedSetup"; "BeginWindowsSandboxLegacySetup";
    "EnableWindowsSandboxForAgentMode"; "OpenAgentPicker"; "SelectAgentThread";
    "StartSide"; "StartManagedWorktree"; "SetThreadGoalDraft";
    "SetThreadGoalStatus"; "ScopedModelPicker"; "AstraSelectedFromModelPicker";
    "SystemSleep"; "ThreadViewEvent"; "BackendCompletion";
    "RemoteControl"; "RemoteControlForBackend"; "RemoteControlFinished";
    "ConfirmDaemonRestart"; "RunDaemonRestart"; "ReviewMisalignment";
    "CloseMisalignmentReview"; "SkillsListLoaded"; "PluginMentionsLoaded";
    "ChooseNewSessionCheckout"; "BrowseManagedWorktrees"; "ManagedWorktreesLoaded";
    "ManagedWorktreeAction"; "ShowManagedWorktreeActions"; "ConfirmManagedWorktreeRemoval";
    "RemoveManagedWorktree"; "ManagedWorktreeRemoved"; "ChangeWorkingDirectory";
    "RequestOlderScrollbackHistory"; "OpenTranscriptExportFilePrompt"; "RawOutputModeChanged";
    "OpenResumePicker"; "RetryCloudTask"; "FocusCloudTask";
    "ResumeBackendSession"; "CycleNewConversationBackend"; "ChooseCloudEnvironment";
    "StartCloudConversation"; "SidePanePressAfterReplay"; "FollowTranscript";
    "TurnTipReady"; "ConsolidateAgentMessage"; "DiscardCloudFragment";
    "CorrectFlushedAgentMessage"; "ConsolidateProposedPlan"; "StartCommitAnimation";
    "StopCommitAnimation"; "ImagesPrepared"; "CodexOp";
    "SideReplaySkillsLoaded"; "ConfirmSafetyBufferedRetry"; "LookupMessageHistoryEntry";
    "LookupMessageHistoryBatch"; "ApproveRecentAutoReviewDenial"; "OpenOrganizationAnnouncement";
    "DiffResult"; "OpenAppLink"; "AccountEmailLoaded";
    "SecuritySetupLoaded"; "OpenUrlInBrowser"; "OpenDesktopThread";
    "PetSelected"; "PetPreviewRequested"; "PetPreviewLoaded";
    "ConfiguredPetLoaded"; "RefreshConnectors"; "FetchConnectorsList";
    "FetchInstalledConnectorMentions"; "PluginInstallAuthAdvance"; "PluginInstallAuthAbandon";
    "CheckPlugins"; "PluginsChecked"; "FetchPluginsList";
    "FetchHooksList"; "OpenMarketplaceAddPrompt"; "OpenMarketplaceAddLoading";
    "OpenMarketplaceRemoveConfirm"; "OpenMarketplaceRemoveLoading"; "OpenMarketplaceUpgradeLoading";
    "OpenPluginDetailLoading"; "OpenPluginInstallLoading"; "OpenPluginUninstallLoading";
    "PluginsLoaded"; "PluginRemoteSectionsLoaded"; "OpenPluginsList";
    "HooksLoaded"; "FetchMarketplaceAdd"; "FetchMarketplaceUpgrade";
    "MarketplaceAddLoaded"; "MarketplaceUpgradeLoaded"; "FetchMarketplaceRemove";
    "MarketplaceRemoveLoaded"; "FetchPluginDetail"; "PluginDetailLoaded";
    "FetchPluginInstall"; "FetchPluginUninstall"; "SetPluginEnabled";
    "PluginInstallLoaded"; "FetchMcpInventory"; "FetchMcpServerNames";
    "McpServerNamesLoaded"; "StartMcpLogin"; "McpInventoryLoaded";
    "FileSearchResult"; "TaskSearchResult"; "RefreshRateLimits";
    "RestoreBackgroundTerminals"; "BackgroundTerminalsLoaded"; "RefreshThreadUsage";
    "RefreshStatusLineWorkspaceHeadline"; "SendAddCreditsNudgeEmail"; "AddCreditsNudgeEmailFinished";
    "OpenAnalytics"; "OpenRateLimitResetCredits"; "OpenRateLimitResetConfirmation";
    "ConsumeRateLimitResetCredit"; "RateLimitResetCreditConsumed"; "ThreadUsageLoaded";
    "CommitPendingUsageOutput"; "CommitPendingUsageOutputAfterStreamShutdown"; "ConnectorsLoaded";
    "InstalledConnectorMentionsLoaded"; "BackgroundVoiceError"; "RealtimeConversationStateChanged";
    "RealtimeSleepStopTimeout"; "RealtimeSessionLockStopped"; "RealtimeWebrtcOfferCreated";
    "CloudRealtimeAttached"; "CloudRealtimeStopFailed"; "RealtimeWebrtcConnected";
    "SettingsSelectionClosed"; "SettingsSelectionSettled"; "FetchPermissionProfiles";
    "PermissionProfilesLoaded"; "SyncModelCatalog"; "FetchModels";
    "ModelsLoaded"; "ApiKeyCompatModelsLoaded"; "OpenReasoningPopup";
    "OpenAdvancedReasoningPopup"; "OpenAllModelsPopup"; "OpenFullAccessConfirmation";
    "OpenFeedbackNote"; "OpenFeedbackConsent"; "SubmitFeedback";
    "OpenQuickDialEditor"; "OpenQuickDialSavePicker"; "ConfirmQuickDial";
    "RecallQuickDial"; "CyberModelAutoReviewNotice"; "PluginUninstallLoaded";
    "RefreshCloudSkillPicker"; "RefreshCloudPluginPicker"; "RefreshPluginMentions";
    "OpenCloudPluginDetail"; "OpenCloudPluginsList"; "OpenRealtimeSoundDevices";
    "OpenRealtimeVoices"; "PersistRealtimeVoiceSelection"; "RealtimeVoicesLoaded";
    "OpenRealtimeDevicePicker"; "OpenRealtimeInputChannels"; "RealtimeDevicesListed";
    "RealtimeVoiceSaved"; "ToggleCloudServiceTier"; "FetchExperimentalFeatures";
    "SaveExperimentalFeatures"; "UpdateRateLimitSwitchPromptHidden"; "GuardAgentsTaskKey";
    "SearchAgentsOverview"; "AgentsOverviewSearchPage"; "RefreshViewedThread";
    "SelectAgentsOverviewThread"; "HideAgentsOverviewThread"; "DiscoverSidebarAgents";
    "OpenSkillsList"; "OpenManageSkillsPopup"; "SetHookEnabled";
    "TrustHook"; "TrustHooks"; "HookTrusted";
    "OpenReviewCustomPrompt"; "SubmitUserMessageWithMode"; "ManageSkillsClosed";
    "FullScreenUserVerificationRequest"; "FullScreenApprovalRequest"; "StatusLineBranchUpdated";
    "StatusLineGitSummaryUpdated"; "StatusLineWorkspaceHeadlineUpdated"; "GenerateRecap";
    "CheckRecap"; "UserVerificationApproved"; "ContinueMisalignment";
    "NewSession"; "NewSessionInCurrentWorktree"; "ContinueProviderChat";
    "StartupThreadStarted"; "StatuslineRead"; "ExportTranscript";
    "ClearUi"; "ImplementPlanInFreshSession"; "OpenExternalAgentConfigMigration";
    "ResumeUnarchivedThread"; "ResumeSessionByIdOrName"; "ArchiveCurrentThread";
    "RequestSideArchive"; "ArchiveSideThread"; "DeleteCurrentThread";
    "FocusParentAfterAgentReplay"; "ConfirmedEmbeddedExit"; "RunningTaskExit";
    "Logout"; "RetrySafetyBufferedTurn"; "ContinueSafetyRecourse";
    "SyncThreadGitBranch"; "SubmitThreadOp"; "ThreadHistoryEntryResponse";
    "OpenDiff"; "SidebarDiffLoaded"; "PetDisabled";
    "PetSelectionLoaded"; "McpLoginStarted"; "StartFileSearch";
    "ApplyBackendBannerFallback"; "OpenThreadGoalMenu"; "OpenThreadGoalEditor";
    "ClearThreadGoal"; "RateLimitsLoaded"; "UpdateReasoningEffort";
    "UpdateLunaReserveReasoning"; "UpdateModel"; "ApplyModelSelection";
    "VoiceControl"; "RealtimeCallCreated"; "StopRealtimeConversation";
    "ApplyAdvancedReasoning"; "OpenPlanReasoningScopePrompt"; "ApplyPermissionShortcut";
    "FeedbackSubmitted"; "LaunchExternalEditor"; "RefreshWindowsSandbox";
    "PersistModelSelection"; "PersistDaybreakSelection"; "SwitchToDaybreakModel";
    "DisableUnavailableDaybreak"; "SelectSessionModel"; "SaveQuickDial";
    "OpenRealtimeSettings"; "PersistRealtimeDevice"; "PersistRealtimeInputChannel";
    "PersistServiceTierSelection"; "UpdateAskForApprovalPolicy"; "UpdateActivePermissionProfile";
    "SelectPermissionProfile"; "UpdateApprovalsReviewer"; "EnableFeatureForNewThreads";
    "UpdateFeatureFlags"; "UpdateMemorySettings"; "ResetMemories";
    "UpdatePlanModeReasoningEffort"; "PersistRateLimitSwitchPromptHidden"; "PersistPlanModeReasoningEffort";
    "PersistModelMigrationPromptAcknowledged"; "OpenThreadLink"; "BackfillResumedSubagents";
    "SuggestThreadName"; "ReplayAgentApprovals"; "AgentPickerThreadsLoaded";
    "SetSkillEnabled"; "SetAppEnabled"; "ResolvePermissionProfile";
    "OpenPermissionsPopup"; "OpenApprovalsPopup"; "OpenReviewBranchPicker";
    "OpenReviewCommitPicker"; "FullscreenTranscriptSelected"; "PersistAgentsOverviewGrouping";
    "YearRecap";
  ]
  let wording = [
    "Thread ID unavailable.";
    "Thread ID {id}";
    "Reconnect and retry /feedback.";
    "Open this task before using that action.";
    "Windows sandbox setup requires local connections and executors.";
    "A worktree is already being created.";
    "Removed worktree at {}. Thread history was kept.";
    "Could not remove worktree at {}: {error}";
    "Changing directories requires an idle primary session without queued input.";
    "Changing directories is not supported for remote workspaces or remote execution environments.";
    "Not a directory: {}";
    "Cannot access directory {}: {error}";
    "Nothing to copy";
    "backend selection is handled by the session manager";
    "Organization announcement";
    "No changes detected.";
    "D I F F";
    "handling security setup notice";
    "Plugin check was interrupted";
    "MCP sign-in is starting. Wait for it to finish before trying again.";
    "failed to refresh skills";
    "failed to load skills on startup";
    "Usage analytics are unavailable.";
    "Analytics is only available with a local app server.";
    "account/rateLimitResetCredit/consume failed during TUI request: {err}";
    "picker event unwrapped";
    "Voice conversation failed: {error:#}";
    "Cyber models default to \"Approve for me\" for safety reasons.";
    "Voice settings request in progress.";
    "failed to read voice settings";
    "Failed to read voice settings";
    "Voice set to {name}.";
    "failed to save voice";
    "Failed to save voice";
    "The selected Cloud model does not support that speed.";
    "Selected {label} speed for the next new turn in this conversation";
    "The Cloud account changed. Reopen the conversation before choosing a speed.";
    "Dot events have a separate dispatch path";
    "normalized above";
    "U S E R  V E R I F I C A T I O N";
    "P A T C H";
    "E X E C";
    "Environment:";
    "Reason:";
    "Permission rule:";
    "P E R M I S S I O N S";
    "Server:";
    "E L I C I T A T I O N";
    "failed to discard input before opening config editor";
    "Failed to open setting because terminal input could not be cleared: {err}";
    "failed to persist keymap binding";
    "Failed to save shortcut: {err}";
    "Failed to refresh shortcuts: {err}";
    "Removed custom shortcut for `{context}.{action}`.";
    "failed to clear keymap binding";
    "Failed to remove shortcut: {err}";
  ]
  let dispatch_index p = index_of p match_arms_in_order
  let handles_app_event e = List.mem e app_events_in_order
  let enum_variants n = lookup n enums
  let struct_fields n = lookup n structs
  let constant n = lookup n constants
end

(* ---- app/thread_routing.rs (2652 upstream lines) ---- *)
(* Thread routing, buffering, and app-server operation submission for *)
(*  the TUI app.  This module manages active thread channels, routes  *)
(* server requests and notifications into those channels, submits thr *)
(* ead-scoped operations through the app server, and replays buffered *)
(*  events when the visible thread chan *)
module App_thread_routing = struct
  let upstream_lines = 2652
  let constants = [
    ("REALTIME_STOP_TIMEOUT", "Duration::from_secs( 1)");
  ]
  let enums : (string * string list) list = []
  let structs : (string * string list) list = []
  let functions_in_order = [
    "channel_backend_id"; "thread_backend_id"; "check_thread_owner";
    "claim_thread_owner"; "take_voice_stop"; "stop_realtime_conversation";
    "stop_thread_voice"; "shutdown_current_thread"; "shutdown_side_threads";
    "abort_thread_event_listener"; "abort_all_thread_event_listeners"; "ensure_thread_channel";
    "active_thread_channel"; "has_queued_thread_events"; "ready_thread_event";
    "pop_active_thread_event"; "activate_thread_channel"; "save_active_thread_state";
    "retain_thread_subscriptions"; "snapshot_for_replay"; "clear_active_thread";
    "note_thread_outbound_op"; "note_active_thread_outbound_op"; "active_turn_id_for_thread";
    "thread_label"; "ignore_same_thread_resume"; "sync_active_agent_label";
    "thread_cwd"; "interactive_request_for_thread_request"; "push_thread_interactive_request";
    "render_inactive_patch_preview"; "pending_inactive_thread_requests"; "surface_pending_inactive_thread_interactive_requests";
    "submit_active_thread_op"; "submit_thread_op"; "append_message_history_entry";
    "lookup_message_history_entry"; "lookup_message_history_batch"; "try_submit_active_thread_op_via_app_server";
    "turn_permissions_override_from_config"; "handle_skills_list_result"; "try_resolve_app_server_request";
    "refresh_pending_thread_approvals"; "refresh_side_parent_status_from_store"; "report_interrupt_failure";
    "enqueue_thread_notification"; "cache_collab_receiver_threads_for_notification"; "infer_session_for_started_thread";
    "enqueue_thread_request"; "enqueue_thread_history_entry_response"; "enqueue_primary_thread_session";
    "sync_session_permissions"; "reconcile_local_permissions"; "enqueue_primary_thread_session_with_presentation";
    "finish_primary_session"; "refresh_snapshot_session_if_needed"; "should_refresh_snapshot_session";
    "apply_refreshed_snapshot_thread"; "drain_active_thread_events"; "drain_active_thread_events_until";
    "closed_agent_return_target"; "replay_thread_snapshot"; "should_wait_for_initial_session";
    "should_prompt_for_paused_goal_after_startup_resume"; "should_handle_active_thread_events"; "should_stop_waiting_for_initial_session";
    "handle_skills_list_response"; "startup_request_may_open_protected_view"; "handle_thread_event_now";
    "handle_thread_event_replay"; "handle_active_thread_event";
  ]
  let match_arms_in_order = [
    "Ok(Ok(()))";
    "Ok(Err(error))";
    "Err(_)";
    "ServerRequest::CommandExecutionRequestApproval { params, .. }";
    "ServerRequest::FileChangeRequestApproval { params, .. }";
    "ServerRequest::McpServerElicitationRequest { request_id, params }";
    "| codex_app_server_protocol::McpServerElicitationRequest::Url { .. }";
    "ServerRequest::PermissionsRequestApproval { request_id, params }";
    "ThreadInteractiveRequest::AppLink(params)";
    "ThreadInteractiveRequest::Approval(request)";
    "ThreadInteractiveRequest::UserVerification { thread_id, request }";
    "ThreadInteractiveRequest::McpServerElicitation(request)";
    "Ok(submitted)";
    "Err(error)";
    "Ok(Ok(batch))";
    "Ok(Err(err))";
    "Err(err)";
    "AppCommand::Interrupt";
    "Ok(_)";
    "AppCommand::ListSkills { cwd, force_reload }";
    "AppCommand::Compact";
    "AppCommand::SetThreadName { name }";
    "AppCommand::Review { target }";
    "AppCommand::CleanBackgroundTerminals";
    "AppServerRequestHandle::Cloud(cloud)";
    "AppServerRequestHandle::InProcess(_)";
    "AppServerRequestHandle::Remote(_)";
    "AppCommand::RunUserShellCommand { command }";
    "AppCommand::ReloadUserConfig";
    "AppCommand::OverrideTurnContext { .. }";
    "AppCommand::ApproveGuardianDeniedAction { event }";
    "Ok(response)";
    "ServerNotification::TurnCompleted(notification)";
    "Some(channel)";
    "None";
    "| ThreadAttachPresentation::SessionLineageAfterClear";
    "ThreadBufferedEvent::Notification(notification)";
    "ThreadBufferedEvent::Request(request)";
    "ThreadBufferedEvent::HistoryEntryResponse(event)";
    "ThreadBufferedEvent::InterruptFailure(failure)";
    "ThreadBufferedEvent::FeedbackSubmission(event)";
    "Ok(started)";
    "(ThreadBufferedEvent::Request(request), Some(changes))";
    "(event, _)";
    "codex_app_server_protocol::McpServerElicitationRequest::Form { .. }";
  ]
  let app_events_in_order = [
    "ThreadHistoryEntryResponse"; "ThreadInterruptFailed"; "RealtimeCallCreated";
    "CloudRealtimeStopFailed"; "InsertHistoryCell"; "SettingsSelectionSettled";
    "RestoreBackgroundTerminals"; "BeginInitialHistoryReplayBuffer"; "EndInitialHistoryReplayBuffer";
    "BeginThreadSwitchHistoryReplayBuffer";
  ]
  let wording = [
    "voice backend disconnected before stop";
    "failed to stop voice conversation";
    "timed out stopping voice conversation";
    "Main [default]";
    "Agent";
    "Already viewing {}.";
    "No active thread is available.";
    "This conversation is read-only or unavailable; no operation was sent.";
    "Not available in TUI yet for thread {thread_id}.";
    "failed to append to message history";
    "history lookup task failed";
    "history batch lookup failed";
    "history batch lookup task failed";
    "turn/interrupt failed in TUI";
    "Failed to interrupt turn: {error}";
    "failed to refresh skills";
    "review/start returned invalid review thread id";
    "Shell commands starting with ! are unavailable in Cloud conversations.";
    "Missing original app-server connection for pending request";
    "failed to resolve app-server request";
    "Failed to resolve app-server request for thread {thread_id}: {err}";
    "ignoring collab receiver with invalid thread id during local caching";
    "failed to sync app approval policy from thread session";
    "failed to sync app permissions from thread session";
    "failed to refresh inferred thread session before replay";
    "Agent thread {closed_thread_id} closed. Switched back to main thread.";
    "Agent thread {closed_thread_id} closed. Failed to switch back to main thread {root_thread_id}.";
  ]
  let dispatch_index p = index_of p match_arms_in_order
  let handles_app_event e = List.mem e app_events_in_order
  let enum_variants n = lookup n enums
  let struct_fields n = lookup n structs
  let constant n = lookup n constants
end

(* ---- app/startup.rs (2584 upstream lines) ---- *)
(* Startup bootstrap, draft handoff, and protected-input orchestratio *)
(* n for the TUI app.  Owns the main app run loop from app-server boo *)
(* tstrap through terminal shutdown. Startup input remains isolated f *)
(* rom protected interactive requests until the initialized composer  *)
(* owns it. Queued resume history repla *)
module App_startup = struct
  let upstream_lines = 2584
  let constants : (string * string) list = []
  let enums : (string * string list) list = []
  let structs : (string * string list) list = []
  let functions_in_order = [
    "spawn_startup_thread_start"; "startup_config_cwd"; "statusline_enabled";
    "prepare_fresh_startup_config"; "startup_model"; "retain_explicit_permission_overrides";
    "prepare_fresh_permission_overrides"; "remember_launch_permissions"; "awaiting_side_replay";
    "cloud_navigation_active"; "can_read_terminal_after_thread_switch"; "protect_new_view_input";
    "render_startup_frame"; "discard_startup_modal_input"; "has_queued_startup_protected_request";
    "ready_for_migration_hint"; "probe_startup_colors"; "apply_startup_palette";
    "ready_for_terminal_color_probe"; "run"; "shutdown_startup_sessions";
    "shutdown_on_startup_error"; "cancel_startup_sessions";
  ]
  let match_arms_in_order = [
    "AppServerTarget::Embedded | AppServerTarget::LocalDaemon { .. }";
    "AppServerTarget::Remote { .. }";
    "AppServerTarget::Cloud";
    "Some(value)";
    "None";
    "Some(active)";
    "Ok(())";
    "Err(err)";
    "Ok(value)";
    "Err(error) if other_backends.is_empty()";
    "Err(error)";
    "Ok(bootstrap)";
    "SessionSelection::Resume(target)";
    "Ok(Ok(config))";
    "Ok(Err(err))";
    "Some(defaults) if fresh_start";
    "Ok(environment)";
    "Some(bootstrap)";
    "| SessionSelection::AgentsOverview";
    "Ok(tooltip_override)";
    "SessionSelection::Resume(target_session)";
    "Ok(Ok(resumed))";
    "Ok(result)";
    "Ok(resumed)";
    "SessionStartOutcome::Started(started)";
    "SessionStartOutcome::CommandCenter";
    "SessionStartOutcome::Exit";
    "SessionSelection::Fork(target_session)";
    "Ok(forked)";
    "AppRunControl::Continue";
    "AppRunControl::Exit(exit_reason)";
    "Ok(AppRunControl::Continue)";
    "Ok(AppRunControl::Exit(reason))";
    "Err(err) if app.recover_transport_error(&err)";
    "&& notice_fetch.is_none() && tui.is_terminal_focused()";
    "Ok(response)";
    "Err(_)";
    "AppEvent::ChooseCloudEnvironment";
    "AppEvent::StartCloudConversation { .. }";
    "AppEvent::CycleNewConversationBackend";
    "AppEvent::OpenAnalytics { .. }";
    "Ok(slot)";
    "Err(message)";
    "| AppEvent::StartupThreadStarted { backend_id, .. }";
    "Some(owner)";
    "Ok(control)";
    "BackendUpdate::Reconnected(owner, result)";
    "BackendUpdate::Event(owner, event)";
    "Some(event) if app.defer_side_startup_notification(&event)";
    "event";
    "Some(_)";
    "Ok(connected)";
    "AppRunControl::Exit(reason)";
    "Ok(exit_reason)";
  ]
  let app_events_in_order = [
    "StartupThreadStarted"; "InsertHistoryCell"; "RemoteControl";
    "RemoteControlForBackend"; "RemoteControlFinished"; "ChooseCloudEnvironment";
    "StartCloudConversation"; "ChooseNewSessionCheckout"; "NewSession";
    "CycleNewConversationBackend"; "FocusCloudTask"; "ResumeBackendSession";
    "OpenAnalytics"; "RunAgentsOverviewAction"; "SideCreated";
    "DynamicToolThreadStarted"; "DynamicToolResumeFailed"; "ResolveCloudTaskRead";
    "TaskToolsAvailable"; "OlderThreadHistoryLoaded"; "UserVerificationFinished";
    "ThreadTitleStarted"; "GeneratedThreadTitle"; "RecapStarted";
    "RecapGenerated"; "SavedSideChatsLoaded"; "SidebarDocumentResolved";
    "SidebarDocumentLoaded"; "SidebarFilesLoaded"; "SideChatArchived";
    "ExitFromReconnect";
  ]
  let wording = [
    "The initial app-server connection did not provide a startup model.";
    "keeping startup modal input quarantined";
    "app-server shutdown failed: {shutdown_error}";
    "connected app-server platform";
    "TUI task delegation is unavailable without its MCP server";
    "cli session source should deserialize: {err}";
    "Permission overrides are not supported when resuming a remote task.";
    "Cannot confirm --add-dir in the current workspace before resuming.";
    "Permission overrides are not supported when forking a remote task.";
  ]
  let dispatch_index p = index_of p match_arms_in_order
  let handles_app_event e = List.mem e app_events_in_order
  let enum_variants n = lookup n enums
  let struct_fields n = lookup n structs
  let constant n = lookup n constants
end

(* ---- app/session_lifecycle.rs (2521 upstream lines) ---- *)
(* Session, resume, fork, and subagent selection lifecycle for the TU *)
(* I app.  This module owns the high-level transitions between app-se *)
(* rver threads: starting fresh sessions, resuming/forking saved sess *)
(* ions, replacing ChatWidget instances, and maintaining the agent pi *)
(* cker cache used for multi-agent navi *)
module App_session_lifecycle = struct
  let upstream_lines = 2521
  let constants : (string * string) list = []
  let enums = [
    ("ResumeOrigin", [
       "Manual"; "BackendSwitch";
     ]);
    ("ThreadAttachPresentation", [
       "Fresh"; "FreshAfterClear"; "FreshWithDraft"; "SessionLineage";
       "SessionLineageAfterClear";
     ]);
    ("FreshSessionStart", [
       "NewConversation"; "PreserveCurrentView";
     ]);
  ]
  let structs = [
    ("PreparedFreshSession", [
       "started: AppServerStartedThread"; "provider_fallback: Option<crate::app_server_session::ProviderModelFallback>"; "provider_warning: Option<crate::model_catalog::ModelListWarning>"; "thread: Box<codex_app_server_protocol::Thread>";
       "config: Config"; "local_settings: crate::local_settings::LocalSettings"; "saved_cloud_environment: Option<( crate::backend_id::BackendId, codex_app_server_clie";
     ]);
    ("LoadedSubagentBackfill", [
       "completed: bool"; "refreshed_thread_ids: HashSet<ThreadId>";
     ]);
  ]
  let functions_in_order = [
    "open_agent_picker"; "agent_picker_selection_view_params"; "is_terminal_thread_read_error";
    "closed_state_for_thread_read_error"; "can_fallback_from_include_turns_error"; "upsert_agent_picker_thread";
    "record_sub_agent_activity"; "restore_discovered_agent"; "sync_agent_picker_thread";
    "mark_primary_thread_parent_owned"; "mark_agent_picker_thread_closed"; "refresh_agent_picker_thread_liveness";
    "attach_live_thread_for_selection"; "install_thread_attachment"; "select_agent_thread";
    "can_select_thread"; "commit_thread_selection"; "replay_selection";
    "save_dot_bookmark"; "finish_thread_selection"; "should_attach_live_thread_for_selection";
    "reset_for_thread_switch"; "reset_thread_event_state"; "reset_thread_event_state_for";
    "handle_startup_thread_started"; "start_fresh_session"; "start_statusline_authoring";
    "prepare_fresh_session"; "implement_plan_in_fresh_session"; "adopt_fresh_session";
    "replace_chat_widget_with_app_server_thread"; "drain_outgoing_thread_events"; "apply_session_account";
    "replace_chat_widget_with_account"; "backfill_loaded_subagent_threads"; "adjacent_thread_id_with_backfill";
    "resume_target_session"; "activate_prepared_session"; "prepare_resume_handoff";
    "activate_prepared_session_after_clear";
  ]
  let match_arms_in_order = [
    "Ok(store)";
    "Err(_)";
    "Ok(thread)";
    "Err(err)";
    "ChannelMode::ReplaceLive";
    "ChannelMode::Reuse(updates)";
    "PreparedAttachment::Live(started)";
    "Some(channel)";
    "None";
    "Ok(true)";
    "Ok(false)";
    "Err(_) if self.threads.thread_event_channels.contains_key(&thread_id)";
    "Ok(started)";
    "ThreadBufferedEvent::Notification(notification)";
    "ThreadBufferedEvent::Request(request)";
    "| ThreadBufferedEvent::FeedbackSubmission(_)";
    "Err(err) if self.recover_transport_error(&err)";
    "FreshSessionStart::NewConversation";
    "FreshSessionStart::PreserveCurrentView(source)";
    "Ok(prepared)";
    "Some((_, environment))";
    "Ok(prompt)";
    "Ok(())";
    "Ok(account)";
    "ThreadAttachPresentation::FreshAfterClear";
    "ThreadAttachPresentation::SessionLineageAfterClear";
    "ThreadAttachPresentation::FreshWithDraft";
    "Ok(response)";
    "Err(control)";
  ]
  let app_events_in_order = [
    "SelectAgentThread"; "ReplayAgentApprovals"; "Dot";
    "Exit"; "ResetTranscriptForThreadSwitchPreservingScreen"; "ResetTranscriptForThreadSwitch";
  ]
  let wording = [
    "No agents available yet.";
    "{name} (needs approval)";
    "Subagents";
    "thread not loaded:";
    "includeTurns is unavailable before first user message";
    "thread/turns/list is unavailable before first user message";
    "ephemeral threads do not support includeTurns";
    "Side chat is still closing. Try again in a moment.";
    "Agent thread {thread_id} is no longer available.";
    "Failed to attach to agent thread {thread_id}: {err}";
    "Finish Windows sandbox setup before switching threads.";
    "Failed to refresh history for thread {thread_id}.";
    "Agent thread {thread_id} could not be resumed live. Replaying saved transcript.";
    "Agent thread {thread_id} is closed. Replaying saved transcript.";
    "failed to unsubscribe stale startup thread: {err}";
    "Your ChatGPT model list doesn't include `{model}`. Check the spelling or use /model to choose another model.";
    "Startup warnings: {}";
    "Failed to start a fresh session through the app server: {err}{warnings}";
    "Reconnect to the app server to create a custom statusline.";
    "Help me build and enable a custom statusline.";
    "Use $create-statusline to help me build and enable a custom statusline.";
    "Failed to read new session defaults: {err}";
    "Failed to start a fresh session through the app server: {err}";
    "approved plan attachment unavailable";
    "Failed to hand off the approved plan: {err:#}";
    "Failed to name the new session: {err}";
    "Failed to attach to fresh app-server thread: {err}";
    "Could not load account details for this chat: {err}";
    "failed to list loaded threads for subagent backfill";
    "ignoring loaded thread with invalid id during subagent backfill";
    "failed to read loaded thread";
  ]
  let dispatch_index p = index_of p match_arms_in_order
  let handles_app_event e = List.mem e app_events_in_order
  let enum_variants n = lookup n enums
  let struct_fields n = lookup n structs
  let constant n = lookup n constants
end

(* ---- app/event_dispatch/legacy.rs (2446 upstream lines) ---- *)
(* Ordered transitions carried over from the original event loop.  On *)
(* ly the explicit cases at the end of the synchronous dispatcher rea *)
(* ch this module. Do new asynchronous work on a worker and deliver i *)
(* ts result as an app event. *)
module App_event_dispatch_legacy = struct
  let upstream_lines = 2446
  let constants : (string * string) list = []
  let enums : (string * string list) list = []
  let structs : (string * string list) list = []
  let functions_in_order = [
    "run_legacy_event";
  ]
  let match_arms_in_order = [
    "AppEvent::OpenDaemonMenu";
    "AppEvent::ConfirmDaemonUpdate(source)";
    "Ok(())";
    "Err(error)";
    "AppEvent::RunDaemonUpdate(source)";
    "AppEvent::ContinueMisalignment(review)";
    "| AppEvent::NewSessionInCurrentWorktree { name }";
    "AppEvent::ContinueProviderChat { thread_id }";
    "AppEvent::StartupThreadStarted { result, cloud_environment, .. }";
    "AppEvent::ChooseStatuslineProvider { scan, id, key }";
    "AppEvent::CreateCustomStatusline { backend, thread_id, key }";
    "AppEvent::StatuslineRead(event)";
    "AppEvent::OlderThreadHistoryLoaded { key, cursor, result }";
    "AppEvent::OpenWarnings";
    "AppEvent::ExportTranscript { destination, loaded_only }";
    "AppEvent::ClearUi { name }";
    "AppEvent::ImplementPlanInFreshSession { plan }";
    "AppEvent::OpenExternalAgentConfigMigration";
    "Ok(ExternalAgentConfigMigrationFlowOutcome::Started(lines))";
    "Ok(ExternalAgentConfigMigrationFlowOutcome::NoItems)";
    "Ok(ExternalAgentConfigMigrationFlowOutcome::Cancelled)";
    "Ok(ExternalAgentConfigMigrationFlowOutcome::TerminalError(err))";
    "Err(error_message)";
    "AppEvent::ResumeUnarchivedThread(thread_id)";
    "AppEvent::ResumeSessionByIdOrName(id_or_name)";
    "Ok(Some(target_session))";
    "Ok(None)";
    ".is_some_and(crate::app_server_session::is_detached_cloud_thread_read)";
    "Err(err)";
    "AppEvent::ArchiveCurrentThread";
    "AppEvent::RequestSideArchive(target)";
    "AppEvent::ArchiveSideThread { thread_id, key }";
    "AppEvent::DeleteCurrentThread";
    "AppEvent::ForkCurrentSession { name }";
    "Ok(mut forked)";
    "Ok(selection)";
    "Ok(reverted)";
    "AppEvent::ThreadReplayFinished(id)";
    "Some(channel)";
    "None";
    "AppEvent::FocusParentAfterAgentReplay { parent, agent }";
    "}) || self.running_side_thread_id().await.is_some())";
    "AppEvent::Exit(mode) | AppEvent::ConfirmedEmbeddedExit(mode)";
    "AppEvent::RunningTaskExit { action, thread_id }";
    "RunningTaskExitAction::RunInBackground";
    "RunningTaskExitAction::CancelTask";
    "RunningTaskExitAction::Exit";
    "AppEvent::Logout";
    "AppEvent::CodexOp(mut op)";
    "AppCommand::RealtimeConversationSpeech { delivery_id, .. }";
    "AppEvent::SubmitThreadOp { thread_id, op }";
    "AppEvent::ThreadHistoryEntryResponse { thread_id, event }";
    "AppEvent::OpenDiff { thread_id, cwd }";
    "AppEvent::SidebarDiffLoaded { request, text }";
    "AppEvent::PetDisabled";
    "AppEvent::McpLoginStarted { request_id, result }";
    "Ok(response)";
    "AppEvent::StartFileSearch(query)";
    "AppEvent::ApplyBackendBannerFallback { thread_id }";
    "AppEvent::OpenThreadGoalMenu { thread_id }";
    "AppEvent::OpenThreadGoalEditor { thread_id }";
    "AppEvent::SetThreadGoalStatus { thread_id, status }";
    "AppEvent::ClearThreadGoal { thread_id }";
    "RateLimitRefreshOutcome::Apply";
    "RateLimitRefreshOutcome::Ignore";
    "RateLimitRefreshOutcome::RefreshRecovery";
    "RateLimitSource::Provider { .. } if accepted";
    "RateLimitSource::Account if accepted";
    "RateLimitSource::Account | RateLimitSource::Provider { .. }";
    "RateLimitRefreshOrigin::Recovery | RateLimitRefreshOrigin::Periodic";
    "RateLimitRefreshOrigin::ResetConsume { request_id }";
    "RateLimitRefreshOrigin::StatusCommand { request_id }";
    "RateLimitRefreshOrigin::UsageMenu { request_id }";
    "RateLimitRefreshOrigin::ResetPicker { request_id }";
    "Err(RateLimitReadError::UsageUnavailable)";
    "Err(RateLimitReadError::Failed(err))";
    "AppEvent::UpdateReasoningEffort(effort)";
    "AppEvent::UpdateLunaReserveReasoning { thread_id, effort }";
    "AppEvent::UpdateModel(model)";
    "AppEvent::ApplyModelSelection { model, effort }";
    "AppEvent::VoiceControl { thread_id, control }";
    "AppEvent::RealtimeCallCreated { thread_id, attempt_id, result }";
    "Ok(call)";
    "AppEvent::StopRealtimeConversation { thread_id }";
    "Ok(Ok(()))";
    "Ok(Err(error))";
    "Err(_)";
    "| AppEvent::ApiKeyCompatModelsLoaded { request_id, result }";
    "AppEvent::ApplyAdvancedReasoning { model, effort }";
    "AppEvent::OpenPlanReasoningScopePrompt { model, effort }";
    "AppEvent::ApplyPermissionShortcut { thread_id, selection }";
    "AppEvent::OpenFeedback";
    "AppEvent::LaunchExternalEditor";
    "AppEvent::RefreshWindowsSandbox { thread_id }";
    "WindowsSandboxEnableMode::Elevated";
    "WindowsSandboxEnableMode::Legacy";
    "AppEvent::PersistModelSelection { model, effort }";
    "AppEvent::PersistDaybreakSelection { thread_id, enabled }";
    "AppEvent::SwitchToDaybreakModel { thread_id, model }";
    "AppEvent::DisableUnavailableDaybreak { thread_id, model }";
    "AppEvent::SelectSessionModel { model, effort, service_tier }";
    "AppEvent::SaveQuickDial { slot, dial }";
    "AppEvent::OpenRealtimeSettings";
    "AppEvent::PersistRealtimeDevice { kind, name }";
    "AppEvent::PersistRealtimeInputChannel { channel }";
    "AppEvent::PersistServiceTierSelection { service_tier }";
    "Ok(_)";
    "AppEvent::UpdateAskForApprovalPolicy(policy)";
    "AppEvent::UpdateActivePermissionProfile(active_permission_profile)";
    "AppEvent::SelectPermissionProfile(selection)";
    "AppEvent::UpdateApprovalsReviewer(policy)";
    "AppEvent::EnableFeatureForNewThreads(feature)";
    "AppEvent::UpdateFeatureFlags { updates }";
    "AppEvent::ResetMemories";
    "AppEvent::UpdatePlanModeReasoningEffort(effort)";
    "AppEvent::PersistRateLimitSwitchPromptHidden";
    "AppEvent::PersistPlanModeReasoningEffort(effort)";
    "Ok(DefaultSave::Saved)";
    "Ok(DefaultSave::SessionOnly)";
    "AppEvent::NewAgentsOverviewSession { cwd, .. }";
    "AppEvent::OpenThreadLink { thread_id }";
    "AppEvent::SelectAgentsOverviewThread { thread_id }";
    "&& self.overview_selected_index().is_none()";
    "AppRunControl::Continue";
    "AppRunControl::Exit(reason)";
    "AppEvent::BackfillResumedSubagents { thread_id, backend_id }";
    "AppEvent::ForkAgentsOverviewThread { thread_id }";
    "AppEvent::NewAgentsOverviewWorktree { cwd, .. }";
    "AppEvent::AgentsOverviewWorktreeCreated(result)";
    "Ok(mut pending)";
    "AppEvent::ThreadNameSaved { key, saved }";
    "AppEvent::RunAgentsOverviewAction { thread_id, action }";
    "AppEvent::StopAgentsOverviewThread { thread_id }";
    "AppEvent::OpenAgentPicker";
    "AppEvent::ReplayAgentApprovals(root)";
    "AppEvent::SelectAgentThread(thread_id)";
    "(sidebar_close::Action::Archive, Ok(()))";
    "(sidebar_close::Action::CloseTab, Ok(()))";
    "(_, Err(message))";
    "AppEvent::SideChatArchived { backend_id, target }";
    "AppEvent::SavedChatPrepared { target, request, result }";
    "AppEvent::StartQueuedSavedChat";
    "AppEvent::OpenSidebarAgent { backend, source, agent }";
    "Ok(path)";
    "Err(error) if focus";
    "AppEvent::SavedSideChatsLoaded { backend_id, parent, request, result }";
    "Ok(SavedSideChatData::LatestPrompts(prompts))";
    "Ok(SavedSideChatData::Choices(mut chats))";
    "AppEvent::SetSkillEnabled { path, enabled }";
    "AppEvent::SetAppEnabled { id, enabled }";
    "AppEvent::ResolvePermissionProfile { profile_id }";
    "AppEvent::OpenPermissionsPopup | AppEvent::OpenApprovalsPopup";
    "AppEvent::OpenReviewBranchPicker(cwd)";
    "AppEvent::OpenReviewCommitPicker(cwd)";
    "AppEvent::FullscreenTranscriptSelected { enabled }";
    "AppEvent::TerminalTitleSetup { items }";
    "AppEvent::SaveConfigPreference(preference)";
    "AppEvent::SaveReasoningSummary { backend, summary }";
    "AppEvent::RefreshConfigReasoningSummary";
    "AppEvent::PersistAgentsOverviewGrouping(grouping)";
    "AppEvent::SyntaxThemeSelected { name }";
    "AppEvent::KeymapCleared { context, action }";
    "AppEvent::YearRecap(action)";
  ]
  let app_events_in_order = [
    "OpenDaemonMenu"; "ConfirmDaemonUpdate"; "RunDaemonUpdate";
    "UserVerificationApproved"; "UserVerificationFinished"; "ContinueMisalignment";
    "ChooseNewSessionCheckout"; "NewSession"; "NewSessionInCurrentWorktree";
    "ContinueProviderChat"; "StartupThreadStarted"; "ChooseStatuslineProvider";
    "CreateCustomStatusline"; "StatuslineRead"; "OlderThreadHistoryLoaded";
    "OpenWarnings"; "ExportTranscript"; "ClearUi";
    "ImplementPlanInFreshSession"; "OpenExternalAgentConfigMigration"; "ResumeUnarchivedThread";
    "ResumeSessionByIdOrName"; "ArchiveCurrentThread"; "RequestSideArchive";
    "ArchiveSideThread"; "ArchiveFinished"; "ResumeBackendSession";
    "DeleteCurrentThread"; "ForkCurrentSession"; "RevertSessionForPromptEdit";
    "FinishPromptRevert"; "ThreadReplayFinished"; "FocusParentAfterAgentReplay";
    "Exit"; "ConfirmedEmbeddedExit"; "RunningTaskExit";
    "Logout"; "CodexOp"; "RetrySafetyBufferedTurn";
    "ContinueSafetyRecourse"; "SyncThreadGitBranch"; "SubmitThreadOp";
    "ThreadHistoryEntryResponse"; "OpenDiff"; "SidebarDiffLoaded";
    "PetDisabled"; "PetSelectionLoaded"; "McpLoginStarted";
    "StartFileSearch"; "ApplyBackendBannerFallback"; "OpenThreadGoalMenu";
    "OpenThreadGoalEditor"; "SetThreadGoalDraft"; "SetThreadGoalStatus";
    "ClearThreadGoal"; "RateLimitsLoaded"; "UpdateReasoningEffort";
    "UpdateLunaReserveReasoning"; "UpdateModel"; "ApplyModelSelection";
    "VoiceControl"; "RealtimeCallCreated"; "CloudRealtimeAttached";
    "StopRealtimeConversation"; "ModelsLoaded"; "ApiKeyCompatModelsLoaded";
    "ApplyAdvancedReasoning"; "OpenPlanReasoningScopePrompt"; "ApplyPermissionShortcut";
    "OpenFeedback"; "FeedbackSubmitted"; "LaunchExternalEditor";
    "RefreshWindowsSandbox"; "BeginWindowsSandboxElevatedSetup"; "BeginWindowsSandboxLegacySetup";
    "EnableWindowsSandboxForAgentMode"; "SettingsSelectionClosed"; "UpdateAskForApprovalPolicy";
    "UpdateActivePermissionProfile"; "PersistModelSelection"; "PersistDaybreakSelection";
    "SwitchToDaybreakModel"; "DisableUnavailableDaybreak"; "SelectSessionModel";
    "SaveQuickDial"; "OpenRealtimeSettings"; "PersistRealtimeDevice";
    "PersistRealtimeInputChannel"; "PersistServiceTierSelection"; "SelectPermissionProfile";
    "UpdateApprovalsReviewer"; "EnableFeatureForNewThreads"; "UpdateFeatureFlags";
    "UpdateMemorySettings"; "ResetMemories"; "UpdatePlanModeReasoningEffort";
    "PersistRateLimitSwitchPromptHidden"; "PersistPlanModeReasoningEffort"; "PersistModelMigrationPromptAcknowledged";
    "NewAgentsOverviewSession"; "OpenThreadLink"; "SelectAgentsOverviewThread";
    "BackfillResumedSubagents"; "ForkAgentsOverviewThread"; "ForkAgentsOverviewThreadReady";
    "NewAgentsOverviewWorktree"; "AgentsOverviewWorktreeCreated"; "ThreadNameSaved";
    "SuggestThreadName"; "RunAgentsOverviewAction"; "StopAgentsOverviewThread";
    "OpenAgentPicker"; "ReplayAgentApprovals"; "AgentPickerThreadsLoaded";
    "SelectAgentThread"; "StartSide"; "SideCreated";
    "SideChatRemovalFinished"; "SideChatArchived"; "SavedChatPrepared";
    "StartQueuedSavedChat"; "OpenSidebarAgent"; "SidebarDocumentResolved";
    "SavedSideChatsLoaded"; "SetSkillEnabled"; "SetAppEnabled";
    "ResolvePermissionProfile"; "OpenPermissionsPopup"; "OpenApprovalsPopup";
    "OpenReviewBranchPicker"; "OpenReviewCommitPicker"; "FullscreenTranscriptSelected";
    "StatusLineSetup"; "TerminalTitleSetup"; "SaveConfigPreference";
    "SaveReasoningSummary"; "RefreshConfigReasoningSummary"; "PersistAgentsOverviewGrouping";
    "SyntaxThemeSelected"; "KeymapCaptured"; "KeymapCleared";
    "YearRecap";
  ]
  let wording = [
    "our previous conversation";
    "Read {name} and let’s continue where we left off.  Saved conversation: {}";
    "failed to load older transcript history";
    "Export failed: {error}";
    "No saved chat found matching '{id_or_name}'.";
    "Run /resume without an ID and select the Cloud chat from the picker.";
    "Failed to archive thread {thread_id}: {error}";
    "Wait for permissions to update before forking.";
    "forking the thread";
    "Failed to name the forked session: {err}";
    "Fork created. You can continue here.";
    "Failed to attach to forked app-server thread: {err}";
    "Failed to fork current session through the app server: {err}";
    "A thread must contain at least one turn before it can be forked.";
    "Wait for permissions to update before editing this prompt.";
    "the selected prompt is no longer visible";
    "the selected thread is no longer available";
    "thread history changed; reload the session before editing this prompt";
    "prompt edit could not be confirmed; resume this session to reload its history";
    "app-server disconnected";
    "history was reverted, but refreshing the session timed out; resume this session to reload it";
    "history was reverted, but refreshing retained items failed; resume this session to reload it";
    "reverted thread is no longer available";
    "reverted thread has no session";
    "Quit and stop running sessions?";
    "Quitting this TUI will stop its running sessions.";
    "Stay in Codex";
    "Stop sessions and quit";
    "Failed to interrupt task: {error}";
    "Failed to pause task goal: {error}";
    "failed to logout: {err}";
    "Logout failed: {err}";
    "Failed to start turn: {err:#}";
    "Voice conversation failed: {err:#}";
    "realtime conversation request failed";
    "failed to start turn through app server";
    "failed to sync thread git branch from directive: {err}";
    "account/rateLimits/read response did not include rateLimitResetCredits";
    "account/rateLimits/read failed during TUI refresh: {err}";
    "failed to stop voice conversation after switching threads";
    "timed out stopping voice conversation after switching threads";
    "Cloud model catalog account changed.";
    "default model and reasoning effort";
    "failed to persist conversation model";
    "Failed to save default model: {error}";
    "Model changed to {model} {effort} for this conversation";
    "Sandbox ready";
    "Codex can now safely edit files and execute commands in your computer";
    "default service tier";
    "Service tier set to {service_tier}";
    "Service tier cleared";
    "failed to persist service tier selection";
    ");                     self.chat_widget                         .add_error_message(format!(";
    ");                     self.chat_widget.add_error_message(format!(";
    ");                         self.chat_widget.add_error_message(format!(";
    "),                             serde_json::json!(";
  ]
  let dispatch_index p = index_of p match_arms_in_order
  let handles_app_event e = List.mem e app_events_in_order
  let enum_variants n = lookup n enums
  let struct_fields n = lookup n structs
  let constant n = lookup n constants
end

(* ---- app/config_persistence.rs (2287 upstream lines) ---- *)
(* Runtime configuration persistence helpers for the TUI app.  This m *)
(* odule owns the app-level glue between config.toml edits, in-memory *)
(*  `Config` refreshes, and the ChatWidget copy of session settings,  *)
(* keeping persistence-heavy code out of the main app loop. *)
module App_config_persistence = struct
  let upstream_lines = 2287
  let constants : (string * string) list = []
  let enums : (string * string list) list = []
  let structs : (string * string list) list = []
  let functions_in_order = [
    "build_config_on_runtime_worker"; "resume_model_settings_for_overrides"; "rebuild_config_for_cwd";
    "rebuild_config_for_cwd_from"; "rebuild_config_for_permission_profile"; "apply_permission_profile_selection";
    "select_permission_profile"; "reject_pending_permission_change"; "reject_pending_permission_root_switch";
    "selected_server_profile"; "clear_runtime_permission_overrides"; "adopt_attached_permissions";
    "adopt_server_permissions"; "adopt_inherited_server_selection"; "refresh_in_memory_config_from_disk";
    "refresh_live_preferences"; "refresh_in_memory_config_from_disk_best_effort"; "read_effective_config_after_overridden_write";
    "rebuild_config_for_resume_or_fallback"; "apply_runtime_policy_overrides"; "apply_runtime_policy_overrides_from";
    "set_approvals_reviewer_in_app_and_widget"; "try_set_approval_policy_on_config"; "try_set_builtin_active_permission_profile_on_config";
    "update_feature_flags"; "update_memory_settings"; "update_memory_settings_with_app_server";
    "reset_memories_with_app_server"; "reasoning_label"; "reasoning_label_for";
    "token_usage"; "on_update_reasoning_effort"; "on_update_plan_mode_reasoning_effort";
    "on_apply_advanced_reasoning"; "default_reasoning_effort_for_conversation_model"; "resume_model_settings";
    "sync_tui_theme_selection"; "sync_tui_pet_selection"; "sync_tui_pet_disabled";
    "restore_runtime_theme_from_config"; "sync_feature_state_from_effective_config"; "remember_selected_profile";
    "sync_auto_review_runtime_state_from_effective_config"; "sync_memory_state_from_effective_config"; "verify_windows_sandbox_mode_after_setup";
    "overridden_write_message"; "feature_enabled_from_effective_config"; "approvals_reviewer_from_effective_config";
    "approval_policy_from_effective_config"; "sandbox_mode_from_effective_config"; "memories_from_effective_config";
    "features_toml_from_json";
  ]
  let match_arms_in_order = [
    "Ok(build_result)";
    "Err(err) if err.is_panic()";
    "Err(err)";
    "Ok(config)";
    "Ok(true)";
    "Ok(false)";
    "Err(error)";
    "Ok(response)";
    "RuntimePermissionProfileTurnOverride::LegacySandbox";
    "RuntimePermissionProfileTurnOverride::Preserve";
    "RuntimePermissionProfileTurnOverride::DirectoryGuard";
    "Ok(())";
    "None | Some(ReasoningEffortConfig::None)";
    "Some(reasoning_effort)";
  ]
  let app_events_in_order = [
    "CodexOp"; "InsertHistoryCell";
  ]
  let wording = [
    "{error_context} task failed";
    "Failed to rebuild config for cwd {cwd_display}";
    "Failed to rebuild config for permission profile {profile_id}";
    "failed to resolve selected permission profile";
    "Failed to set permission profile `{profile_id}`: {err}";
    "Failed to set approval policy";
    "failed to set selected permission profile approval policy on app config";
    "failed to set selected permission profile on app config";
    "failed to set selected permission profile on chat config";
    "Permissions updated to {display_label}";
    "Wait for the task to connect before selecting permissions.";
    "Permission selection requested: {}";
    "Permission selection requires a newer app server.";
    "Failed to select permissions: {error:#}";
    "Wait for permissions to update before changing permissions.";
    "Wait for permissions to update before switching tasks.";
    "failed to refresh config before thread transition; continuing with current in-memory config";
    "failed to refresh effective config after an overridden write";
    "{setting} were saved, but Codex could not refresh the effective config: {err}";
    "failed to rebuild config for same-cwd resume; using current in-memory config";
    "Failed to carry forward approval policy override";
    "failed to carry forward approval policy override";
    "Failed to carry forward approval policy override: {err}";
    "Failed to carry forward approvals reviewer";
    "Failed to carry forward permission profile override";
    "failed to carry forward permission profile override";
    "Failed to carry forward permission profile override: {err}";
    "{log_message}: unsupported active permission profile";
    "{user_message_prefix}: unsupported active permission profile `{}`";
    "failed to update constrained feature flags";
    "Failed to update experimental feature `{feature_key}`: {err}";
    "Approve for me";
    "Ask for approval";
    "Failed to enable Approve for me";
    "failed to set auto-review approval policy on staged config";
    "failed to set auto-review permission profile on staged config";
    "failed to persist feature flags";
    "Failed to update experimental features: {error}";
    "feature flag config write was overridden by effective config";
    "Experimental feature changes were saved but not applied: {message}";
    "Experimental feature changes";
    "failed to set auto-review permission profile on chat config";
    "Failed to enable Approve for me: {err}";
    "Permissions updated to {label}";
    "failed to persist memory settings";
    "Failed to save memory settings: {err}";
    "memory settings config write was overridden by effective config";
    "Memory setting changes were saved but not applied: {message}";
    "Memory setting changes";
    "failed to update thread memory mode";
    "Saved memory settings, but failed to update the current thread: {err}";
    "failed to reset memories";
    "Failed to reset memories: {err}";
    "Reset local memories.";
    "failed to sync effective feature state after an overridden write";
    "failed to sync effective approval policy after an overridden write";
  ]
  let dispatch_index p = index_of p match_arms_in_order
  let handles_app_event e = List.mem e app_events_in_order
  let enum_variants n = lookup n enums
  let struct_fields n = lookup n structs
  let constant n = lookup n constants
end

(* ---- app/agents_overview.rs (1954 upstream lines) ---- *)
(* Overview of recent and locally retained sessions across registered *)
(*  backends. Selecting a task on another backend prepares its owner  *)
(* before switching the UI. Only the immediate attachment of a dashbo *)
(* ard-created task is treated as fresh. *)
module App_agents_overview = struct
  let upstream_lines = 1954
  let constants = [
    ("AGENTS_OVERVIEW_VIEW_ID", "\"agents-overview\"");
    ("CLOUD_ARCHIVE_LOGIN_TIMEOUT", "Duration::from_secs( 8)");
  ]
  let enums = [
    ("BlankRelease", [
       "Queued"; "Unsubscribing"; "RetryAfter"; "Released";
     ]);
  ]
  let structs = [
    ("PendingArchive", [
       "preflight_by: tokio::time::Instant"; "unchecked_primary: Option<ThreadId>"; "targets: HashSet<ThreadId>"; "restored: HashSet<ThreadId>";
       "input_hold: Option<(ThreadKey, Arc<()>)>"; "resume: Option<SessionTarget>"; "outcome: futures::future::Shared<oneshot::Receiver<ArchiveOutcome>>";
     ]);
    ("OverviewThreads", [
       "established_tasks: HashSet<ThreadId>"; "draft_tasks: HashSet<ThreadId>"; "threads: HashMap<ThreadId, Option<Thread>>"; "search_matches: HashMap<ThreadId, Thread>";
       "archived_threads: HashSet<ThreadId>"; "archived_pins: Vec<ThreadId>"; "removed_threads: HashSet<ThreadId>"; "hidden_threads: HashSet<ThreadId>";
       "pending_archives: HashMap<ThreadKey, PendingArchive>"; "voice_stop: Option<ThreadId>"; "unread: HashSet<ThreadId>"; "last_messages: HashMap<ThreadId, String>";
       "usage: HashMap<ThreadId, super::agents_overview_usage::AgentsOvervi"; "activity: HashMap<ThreadId, super::agents_overview_details::AgentsOver"; "refresh_thread_ids: HashSet<ThreadId>"; "refresh_notifications: HashMap<ThreadId, Vec<ServerNotification>>";
       "selected_permission_profiles: HashMap<ThreadId, String>"; "requested_permission_profiles: HashMap<ThreadId, PermissionProfileSelection>"; "blank_sessions: HashMap<ThreadId, crate::app_server_session::AppServerStarte"; "pending_blank_releases: HashMap<ThreadKey, BlankRelease>";
       "unused_startup_thread: Option<(BackendId, ThreadId)>"; "draft_cloud_environments: HashMap<ThreadId, (BackendId, codex_app_server_client::Saved"; "dispatched_requests: HashMap<ThreadId, Vec<BufferedServerRequest>>";
     ]);
    ("AgentsOverviewState", [
       "cloud_rows: super::cloud_rows::CloudRows"; "workspace: super::conversation_workspace::Workspace"; "cloud_previews: super::agents_overview_preload::CloudPreviews"; "cloud_open: Option<Box<super::cloud_open::CloudOpen>>";
       "search_id: Uuid"; "pending_usage: Option<(ThreadId, Uuid)>"; "usage_disabled: bool"; "initialized: HashSet<BackendId>";
       "discovery: HashMap<BackendId, AgentsOverviewDiscovery>"; "show_more_backends: HashSet<BackendId>"; "refresh_show_more: bool"; "refresh_recent_backends: HashSet<BackendId>";
       "cloud_inventory_dirty: HashSet<BackendId>"; "active_refresh_recent: bool"; "refresh_failed_backends: HashSet<BackendId>"; "refill_by_backend: HashMap<BackendId, usize>";
       "active_refresh: Option<(Uuid, BackendId)>"; "pending_refresh_backends: VecDeque<BackendId>"; "pin_refresh_requested: bool"; "active_refresh_thread_ids: HashSet<ThreadId>";
       "retry_reads: HashMap<BackendId, HashSet<ThreadId>>"; "pins_by_backend: std::collections::BTreeMap<BackendId, OverviewPins>"; "pending_pin_change: Option<(Uuid, BackendId)>"; "refresh_task: Option<tokio::task::JoinHandle<()>>";
       "rendered_full_screen: bool"; "visible_thread_ids: Vec<ThreadId>"; "selection_after_removal: Option<ThreadId>"; "view_state: Arc<std::sync::Mutex<super::agents_overview_view::AgentsOver";
     ]);
  ]
  let functions_in_order = [
    "protects"; "has_task_status"; "has_task_content";
    "wait_for_blank_release"; "should_retain"; "update_draft";
    "listed"; "start_archive"; "is_archiving";
    "archive_blocks_work"; "blocks_open"; "blocks_archive";
    "retain_search_match"; "is_unused_startup"; "clear_unused_startup";
    "retain_listed_startup"; "view"; "cloud_refresh_pending";
    "refill_count"; "has_more"; "drop";
    "agents_overview_present"; "overview_selected_index"; "overview_selected_thread_id";
    "archive_blocks_chat"; "agents_overview_has_focus"; "open_agents_overview_from_key";
    "open_agents_overview"; "apply_agents_overview_thread_refresh"; "drain_agents_overview_refresh_queue";
    "reset_agents_overview_discovery"; "cancel_agents_overview_refresh"; "repaint_agents_overview";
    "has_overview_draft"; "agents_overview_view"; "finish_selected_search";
    "viewing_overview_thread"; "select_agents_overview_thread"; "redraw_during_task_attach";
    "attach_agents_overview_thread"; "restore_session_draft"; "replay_agents_overview_requests";
    "agents_overview_session_config"; "stop_agents_overview_thread"; "agents_overview_group";
  ]
  let match_arms_in_order = [
    "Ok(())";
    "Err(error)";
    "Ok(mut refresh)";
    "super::dots::Discovery::Loading(_) if dots.is_empty()";
    "super::dots::Discovery::Failed if dots.is_empty()";
    "super::dots::Discovery::Failed";
    "| super::dots::Discovery::Loaded(_)";
    "Some(draft)";
    "None";
    "Ok(thread)";
    "Ok(config)";
    "Err(control)";
    "Ok(Some(reloaded))";
    "Ok(None)";
    "Ok((resumed, view))";
    "Some(active)";
    "crate::app_server_session::ThreadParamsMode::Embedded";
    "| crate::app_server_session::ThreadParamsMode::Cloud";
    "Some(settings)";
    "Ok(settings)";
    "Ok(Some(defaults))";
    "Ok(choices)";
    "Some(turn_id)";
    "ThreadHistoryMode::Legacy | ThreadHistoryMode::Paginated";
    "Ok(turn_id)";
  ]
  let app_events_in_order = [
    "FocusCloudTask"; "ResumeBackendSession"; "BackfillResumedSubagents";
  ]
  let key_codes_in_order = [
    "Left"; "Esc";
  ]
  let wording = [
    "failed to unsubscribe blank thread";
    "failed to refresh agents overview";
    "The rename target disappeared. Unsubmitted title: {}";
    "◌ Loading Dots…";
    "Couldn’t load Dots";
    "Couldn’t refresh Dots";
    "Agent session {thread_id} is unavailable. Refresh Command Center and try again.";
    "Agent session {root_thread_id} is unavailable: {error}";
    "Failed to load task settings: {error}";
    "Failed to load read-only conversation history";
    "Couldn't load this conversation. Please try again.";
    "Failed to attach to task: {error}";
    "failed to unsubscribe previous agent thread";
    "Wait for permissions to update before starting a session.";
    "Failed to load project settings: {error}";
    "Permission profile has different settings.";
    "Failed to load new session settings: {error}";
    "Failed to stop background task: {error}";
  ]
  let dispatch_index p = index_of p match_arms_in_order
  let handles_app_event e = List.mem e app_events_in_order
  let enum_variants n = lookup n enums
  let struct_fields n = lookup n structs
  let constant n = lookup n constants
end

(* ---- app/owned_transcript.rs (1953 upstream lines) ---- *)
(* Compose the owned transcript above the composer and route their se *)
(* lection gestures. A docked side conversation paints its neighbor b *)
(* efore the centered dialog. Painting records the screen regions use *)
(* d by selection and pointer input. Input that depends on those regi *)
(* ons refreshes the layout before usin *)
module App_owned_transcript = struct
  let upstream_lines = 1953
  let constants : (string * string) list = []
  let enums : (string * string list) list = []
  let structs = [
    ("ConversationFrame", [
       "inset: Option<Rect>"; "command_center: Option<Rect>"; "sidebar: Option<sidebar::SidebarLayout>"; "chat_strip: Option<Rect>";
       "restore_header: Option<Rect>"; "sidebar_input: Option<sidebar::SidebarInputState>"; "sidebar_targets: Vec<(SidebarTarget, Rect)>"; "close_buttons: [Rect; 2]";
       "behind_dialog: Option<ratatui::buffer::Buffer>"; "caller_images: Vec<ImagePlacement>";
     ]);
    ("PreparedConversation", [
       "hint_focus: HintFocus"; "floating_shortcuts: bool"; "area: Rect"; "transcript_width: u16";
       "composer: Option<ComposerState>"; "composer_hint: Option<HyperlinkLine>"; "latest_navigation: &'static str"; "motion: MotionMode";
       "now: Instant"; "turn_tip: Option<(TipSurface, TurnTip)>";
     ]);
    ("PaintedConversation", [
       "image_range: std::ops::Range<usize>"; "bottom_area: Rect"; "shown_tip: Option<TipSurface>"; "welcome: Option<(model_welcome::Offer, Rect)>";
       "welcome_tick: Option<Duration>"; "needs_redraw: bool"; "delayed_frames: [Option<Duration>; 3]";
     ]);
  ]
  let functions_in_order = [
    "has_caller_inset"; "side_pane"; "panel_covers_transcript";
    "panel_area"; "sidebar_tab_strip"; "divider_area";
    "paint_foreground"; "can_scroll_without_refresh"; "resize_owned_conversation";
    "sync_owned_transcript"; "local_transcript_files"; "terminal_file_link_workspace";
    "copy_composer_selection"; "handle_composer_copy_event"; "handle_composer_selection_release";
    "render_owned_transcript"; "render_owned_frame"; "prepare_conversation";
    "paint_conversation"; "paint_agent_reader"; "finish_conversation";
    "paint_centered_dialog"; "conversation_area"; "refresh_owned_transcript";
    "handle_owned_transcript_event"; "enter_returns_to_latest"; "request_owned_history";
  ]
  let match_arms_in_order = [
    "Some(sidebar::SidebarLayout::Chat(panes))";
    "Some(sidebar::SidebarLayout::Panel { sidebar, .. })";
    "Some(_)";
    "None";
    "Some(sidebar::SidebarLayout::Panel { main, .. })";
    "&& self.side_retention_enabled(tui)";
    "Some(PaneFocus::Sidebar) if conversation_available";
    "Some(PaneFocus::Main) if conversation_available";
    "Some(sidebar::SidebarLayout::Panel { sidebar, focus, .. })";
    "CreationState::Waiting { started, .. }";
    "CreationState::Failed { message, .. }";
    "Some((TipSurface::Working, tip))";
    "Some((TipSurface::Completion, tip))";
    "KeyCode::Char(_)";
    "KeyCode::Enter";
    "KeyCode::Tab";
    "TuiEvent::Key(key) if self.keymap.chat.scroll_up.is_pressed(*key)";
    "TuiEvent::Key(key) if self.keymap.chat.scroll_down.is_pressed(*key)";
    "&& self.keymap.app.find_transcript.is_pressed(*key)";
    "TuiEvent::Key(key)";
    "TuiEvent::Mouse(mouse) if modal_transcript_mouse";
    "TuiEvent::Mouse(mouse)";
    "TuiEvent::Paste(text)";
    "| TuiEvent::FocusLost";
    "Ok(crate::clipboard_copy::CopyStatus::Confirmed)";
    "Ok(crate::clipboard_copy::CopyStatus::Pending(id))";
    "| Err(_)";
  ]
  let app_events_in_order = [
    "OpenSidebarAgent";
  ]
  let key_codes_in_order = [
    "Char"; "Enter"; "Tab"; "Esc";
    "PageUp"; "PageDown";
  ]
  let wording = [
    "focus Command Center";
    "focus sidebar";
    "Starting side chat…";
    "enter/esc latest";
    "esc latest";
    "Selecting text · esc cancel";
    "Loading…";
    "Watch only";
    "back to agents";
    "{} {action} · Watch only";
    "end latest";
  ]
  let dispatch_index p = index_of p match_arms_in_order
  let handles_app_event e = List.mem e app_events_in_order
  let enum_variants n = lookup n enums
  let struct_fields n = lookup n structs
  let constant n = lookup n constants
end

(* ---- app/background_requests.rs (1844 upstream lines) ---- *)
(* Background app-server requests launched by the TUI app.  This modu *)
(* le owns fire-and-forget fetch/write helpers for MCP inventory, ski *)
(* lls, plugins, rate limits, add-credit nudges, and feedback uploads *)
(* . Results are routed back through `AppEvent` so the main event loo *)
(* p remains single-threaded. *)
module App_background_requests = struct
  let upstream_lines = 1844
  let constants = [
    ("THREAD_USAGE_FETCH_TIMEOUT", "std::time::Duration::from_secs( 65)");
    ("RATE_LIMIT_RESET_REQUEST_TIMEOUT", "std::time::Duration::from_secs( 15)");
    ("WORKSPACE_HEADLINE_FETCH_TIMEOUT", "std::time::Duration::from_millis( 2000)");
    ("CLI_HIDDEN_PLUGIN_MARKETPLACES", "&[\"openai-bundled\"]");
  ]
  let enums : (string * string list) list = []
  let structs : (string * string list) list = []
  let functions_in_order = [
    "start_mcp_login"; "fetch_mcp_inventory"; "fetch_mcp_server_names";
    "mcp_inventory_request_thread_id"; "live_rate_limit_thread_id"; "rate_limit_source";
    "rate_limit_poll_deadline"; "refresh_rate_limits"; "refresh_thread_usage";
    "consume_rate_limit_reset_credit"; "refresh_status_line_workspace_headline"; "send_add_credits_nudge_email";
    "refresh_startup_skills"; "refresh_cloud_account_skills"; "fetch_connectors_list";
    "fetch_plugins_list"; "fetch_hooks_list"; "fetch_plugin_detail";
    "fetch_marketplace_add"; "fetch_marketplace_remove"; "fetch_marketplace_upgrade";
    "fetch_plugin_install"; "fetch_plugin_uninstall"; "trust_hook";
    "trust_hooks"; "refresh_plugin_mentions"; "feedback_share_target";
    "submit_feedback"; "flush_cloud_feedback"; "handle_feedback_thread_event";
    "enqueue_thread_feedback_event"; "handle_feedback_submitted"; "handle_mcp_inventory_result";
    "clear_committed_mcp_inventory_loading"; "fetch_all_mcp_server_statuses"; "fetch_account_rate_limits";
    "fetch_thread_usage"; "consume_rate_limit_reset_credit_request"; "fetch_workspace_messages";
    "fetch_skills_list"; "fetch_additional_plugin_remote_sections"; "plugin_remote_section_error_message";
    "plugin_remote_section_error_next_step"; "plugin_sharing_disabled_remote_section_error"; "hide_cli_only_plugin_marketplaces";
    "request_plugin_list"; "request_plugin_list_for_kinds"; "request_plugin_list_with_marketplace_kinds";
    "marketplace_add_source_for_request"; "build_feedback_params";
  ]
  let match_arms_in_order = [
    "RateLimitSource::Account";
    "RateLimitSource::Provider { thread_id, .. }";
    "| RateLimitRefreshOrigin::Recovery";
    "| RateLimitRefreshOrigin::ResetPicker { .. }";
    "| RateLimitRefreshOrigin::UsageMenu { .. }";
    "FeedbackConsent::CloudHistory(id)";
    "FeedbackConsent::SessionLogs | FeedbackConsent::NoteOnly";
    "Ok(report)";
    "Err(err)";
    "Ok(FeedbackReceipt::Uploaded { thread_id })";
    "Ok(FeedbackReceipt::Saved { path })";
    "Ok(statuses)";
    "&& error.message.contains(\"invalid type: map, expected unit\")";
    "result";
    "Ok(mut response)";
    "FeedbackConsent::CloudHistory(_)";
    "FeedbackConsent::NoteOnly | FeedbackConsent::SessionLogs";
  ]
  let app_events_in_order = [
    "McpLoginStarted"; "McpInventoryLoaded"; "McpServerNamesLoaded";
    "RateLimitsLoaded"; "ThreadUsageLoaded"; "RateLimitResetCreditConsumed";
    "StatusLineWorkspaceHeadlineUpdated"; "AddCreditsNudgeEmailFinished"; "SkillsListLoaded";
    "CloudAccountSkillsLoaded"; "ConnectorsLoaded"; "PluginsLoaded";
    "PluginRemoteSectionsLoaded"; "HooksLoaded"; "PluginDetailLoaded";
    "MarketplaceAddLoaded"; "MarketplaceRemoveLoaded"; "MarketplaceUpgradeLoaded";
    "PluginInstallLoaded"; "PluginUninstallLoaded"; "HookTrusted";
    "PluginMentionsLoaded"; "CloudAccountAccessLost"; "CloudFeedbackReady";
    "FeedbackSubmitted";
  ]
  let wording = [
    "account/rateLimits/read timed out in TUI";
    "thread usage request timed out in TUI";
    "account/rateLimitResetCredit/consume timed out in TUI";
    "account/workspaceMessages/read timed out in TUI";
    "Cloud skill discovery timed out";
    "Failed to add marketplace: {err}";
    "Failed to remove marketplace: {err}";
    "Failed to upgrade marketplace: {err}";
    "Failed to install plugin: {err}";
    "Failed to uninstall plugin: {err}";
    "Failed to trust hook: {}";
    "Failed to trust hooks: {}";
    "Saving a feedback ZIP requires a local app server.";
    "The thread or feedback settings changed. Reopen /feedback to send a report.";
    "Feedback ZIP saved to {path}";
    "Failed to load MCP inventory: {err}";
    "mcpServerStatus/list failed in TUI";
    "usageUnavailable";
    "invalid type: map, expected unit";
    "account/rateLimits/read failed in TUI";
    "usage unavailable for this provider";
    "account/usage/read failed for thread usage in TUI";
    "account/rateLimitResetCredit/consume failed in TUI";
    "account/workspaceMessages/read failed in TUI";
    "account/sendAddCreditsNudgeEmail failed in TUI";
    "skills/list failed in TUI";
    "app/list failed in TUI";
    "plugin/list failed while loading the plugins menu";
    "OpenAI Curated";
    "Workspace";
    "Shared with me";
    "api key auth is not supported";
    "Sign in with ChatGPT auth; API key auth cannot load remote plugin catalogs";
    "authentication required";
    "not signed in";
    "not logged in";
    "Sign in to ChatGPT, then try loading this section again";
    "codex plugins are disabled";
    "plugin sharing is disabled";
    "plugin sharing is not enabled";
    "feature disabled";
    "Ask a workspace admin to enable Codex plugins or plugin sharing";
    "Switch to the matching workspace or ask the sharer for access";
    "not found";
    "status 404";
    "Check that you are signed in to the correct workspace and still have access";
    "old build";
    "update codex";
    "Update Codex, then try opening the shared plugin again";
    "service unavailable";
    "temporarily unavailable";
    "status 503";
    "failed to send";
    "Try again later; local plugin functionality is still available";
    "disabled by admin";
    "admin disabled";
  ]
  let dispatch_index p = index_of p match_arms_in_order
  let handles_app_event e = List.mem e app_events_in_order
  let enum_variants n = lookup n enums
  let struct_fields n = lookup n structs
  let constant n = lookup n constants
end

(* ---- app/thread_events.rs (1785 upstream lines) ---- *)
(* Thread event buffering and replay state for the TUI app.  This mod *)
(* ule owns the per-thread event store used when the TUI switches bet *)
(* ween the main conversation, subagents, and side conversations. It  *)
(* keeps buffered app-server notifications, pending interactive reque *)
(* st replay state, active-turn trackin *)
module App_thread_events = struct
  let upstream_lines = 1785
  let constants : (string * string) list = []
  let enums = [
    ("ThreadBufferedEvent", [
       "Notification"; "Request"; "HistoryEntryResponse"; "FeedbackSubmission";
       "InterruptFailure";
     ]);
    ("ThreadEventAttachment", [
       "Live"; "ReplayOnly"; "ExternalWriter";
     ]);
  ]
  let structs = [
    ("ThreadEventSnapshot", [
       "session: Option<ThreadSessionState>"; "delegated_turns: Vec<String>"; "turns: Vec<Turn>"; "events: Vec<ThreadBufferedEvent>";
       "active_reasoning_item: Option<codex_app_server_protocol::ItemStartedNotification>"; "input_state: Option<ThreadInputState>";
     ]);
    ("ThreadInterruptFailure", [
       "key: crate::backend_id::ThreadKey"; "source: std::sync::Weak<Mutex<ThreadEventStore>>"; "warning: codex_app_server_protocol::WarningNotification"; "displayed: AtomicBool";
     ]);
    ("FeedbackThreadEvent", [
       "category: FeedbackCategory"; "include_logs: bool"; "feedback_audience: FeedbackAudience"; "result: Result<crate::app_event::FeedbackReceipt, String>";
     ]);
    ("ThreadEventStore", [
       "session: Option<ThreadSessionState>"; "cloud_reads: super::cloud_task_reads::CloudTaskReads"; "turns: Vec<Turn>"; "buffer: VecDeque<ThreadBufferedEvent>";
       "attachment_prefix: Option<usize>"; "pending_interactive_replay: PendingInteractiveReplayState"; "active_turn_id: Option<String>"; "mcp_progress: BTreeMap<String, Option<McpToolCallProgressNotification>>";
       "parked_cloud_probe: Option<String>"; "pending_cloud_turn: Option<tokio::sync::oneshot::Receiver<String>>"; "evicted_active_turn: Option<Box<Turn>>"; "discarded_fragments: HashMap<String, String>";
       "preloaded: bool"; "buffer_truncated: bool"; "active_reasoning_item: Option<codex_app_server_protocol::ItemStartedNotification>"; "latest_turn_id: Option<String>";
       "feedback_turn_stale: bool"; "pending_interrupt_turn_id: Option<String>"; "input_state: Option<ThreadInputState>"; "capacity: usize";
       "replay_may_have_output: bool"; "buffered_agent_message_delta_bytes: usize"; "delegated_turns: VecDeque<String>"; "recap_progress: recap::RecapProgress";
     ]);
    ("ThreadEventChannel", [
       "backend_id: Option<BackendId>"; "pending_events: VecDeque<ThreadBufferedEvent>"; "store: Arc<Mutex<ThreadEventStore>>"; "history_may_be_incomplete: bool";
       "local_workspace_after_gap: Option<PathUri>"; "recovered_cloud_history: bool"; "confirmed_cloud_turn: Option<String>"; "attachment: ThreadEventAttachment";
       "archived: bool";
     ]);
  ]
  let functions_in_order = [
    "turn"; "display"; "confirmed_user_message_ids";
    "is_voice_handoff_item"; "hide_private_items_after_voice_handoff"; "event_survives_session_refresh";
    "new"; "new_with_session"; "replays_discarded_fragment";
    "repeats_cloud_history"; "set_session"; "rebase_buffer_after_session_refresh";
    "rebase_buffer"; "set_turns"; "feedback_turn_id";
    "set_active_turn_id"; "push_notification"; "poll_cloud_turn";
    "has_parked_turn"; "push_notification_ref"; "is_realtime_delegated_turn";
    "push_notification_inner"; "trim_delegated_turns"; "push_request";
    "pending_replay_requests"; "file_change_changes"; "retain_notifications";
    "can_resume_parked_turn"; "resume_parked_turn"; "snapshot";
    "recap_progress"; "merge_recap_progress"; "note_outbound_op";
    "op_can_change_pending_replay_state"; "has_pending_thread_approvals"; "side_parent_pending_status";
    "active_turn_id"; "clear_active_turn_id"; "turn_id_matches";
    "file_change_item_changes"; "with_store"; "mark_history_gap";
    "observe_live_workspace"; "mark_live"; "mark_replay_only";
    "mark_external_writer"; "attachment";
  ]
  let match_arms_in_order = [
    "ServerNotification::TurnStarted(n)";
    "ServerNotification::TurnCompleted(n)";
    "ThreadBufferedEvent::Notification(notification)";
    "ThreadBufferedEvent::InterruptFailure(failure)";
    "ThreadBufferedEvent::HistoryEntryResponse(_)";
    "ServerNotification::AgentMessageDelta(n)";
    "ServerNotification::ItemStarted(n)";
    "ServerNotification::ItemCompleted(n)";
    "Ok(id)";
    "Err(TryRecvError::Closed)";
    "Err(TryRecvError::Empty)";
    "ServerNotification::ThreadReverted(_)";
    "ServerNotification::McpToolCallProgress(progress)";
    "ServerNotification::TurnStarted(turn)";
    "ServerNotification::TurnCompleted(turn)";
    "ServerNotification::ThreadClosed(_)";
    "ServerNotification::ItemCompleted(item)";
    "ServerNotification::AgentMessageDelta(delta)";
    "ServerNotification::ReasoningSummaryTextDelta(delta)";
    "ServerNotification::ReasoningTextDelta(delta)";
    "ServerNotification::ReasoningSummaryPartAdded(part)";
    ".should_replay_snapshot_request(request.as_ref())";
    "| ThreadBufferedEvent::FeedbackSubmission(_)";
    "ThreadBufferedEvent::Request(request)";
    "ServerNotification::ReasoningSummaryTextDelta(n)";
    "ServerNotification::ReasoningTextDelta(n)";
    "ServerNotification::ReasoningSummaryPartAdded(n)";
    "ServerNotification::TurnCompleted(n) if delegated.contains(&n.turn.id)";
    "ServerNotification::ItemStarted(notification)";
    "ServerNotification::ItemCompleted(notification)";
  ]
  let app_events_in_order : string list = []
  let wording : string list = []
  let dispatch_index p = index_of p match_arms_in_order
  let handles_app_event e = List.mem e app_events_in_order
  let enum_variants n = lookup n enums
  let struct_fields n = lookup n structs
  let constant n = lookup n constants
end

(* ---- app/sidebar_document.rs (1605 upstream lines) ---- *)
(* Files, folders and diffs share sidebar tabs. Folder visits stay wi *)
(* thin their tab, separate from the link history used to restore the *)
(*  sidebar when a tab closes. *)
module App_sidebar_document = struct
  let upstream_lines = 1605
  let constants = [
    ("MAX_MODEL_DOCUMENTS", "8");
    ("MAX_SOURCE_BYTES", "1024 * 1024");
    ("MAX_SOURCE_LINES", "10_000");
  ]
  let enums = [
    ("DocumentOrigin", [
       "User"; "Model";
     ]);
    ("DocumentAccess", [
       "User"; "Model";
     ]);
    ("DocumentSource", [
       "File"; "Diff";
     ]);
    ("State", [
       "Loading"; "Failed"; "Image"; "Directory";
       "Ready";
     ]);
  ]
  let structs = [
    ("FileCell", [
       "source: String"; "language: Option<String>";
     ]);
    ("DocumentRenderOptions", [
       "motion: MotionMode"; "frames: &'a tui::FrameRequester"; "keymap: &'a RuntimeKeymap"; "resize_preview: bool";
       "resize_hint: Option<&'a str>"; "hint_focus: HintFocus"; "image_protocol: Option<ImageProtocol>"; "cell_size: Option<(u32, u32)>";
     ]);
    ("FolderVisit", [
       "path: PathUri"; "original_path: AppServerPath"; "choice: usize"; "scroll: ChooserScroll";
     ]);
    ("Document", [
       "source: DocumentSource"; "parents: Vec<FolderVisit>"; "row_parent: Option<Arc<(u64, u64)>>"; "path: PathUri";
       "watch: Option<watch::Subscription>"; "backend: crate::backend_id::BackendId"; "link: Option<usize>"; "target: PreviewTarget";
       "highlight_dismissed: bool"; "state: State"; "path_actions: PathActions"; "access: DocumentAccess";
     ]);
  ]
  let functions_in_order = [
    "load_model_document"; "decode_document"; "copy_source";
    "display_lines"; "transcript_hyperlink_lines"; "display_hyperlink_lines";
    "raw_lines"; "remember_file"; "navigate";
    "new"; "is_diff"; "is_cloud_file";
    "same_file"; "can_go_back"; "back_key_available";
    "directory"; "link_view"; "owns_interaction_key";
    "allows_tab_shortcut"; "path_actions_available"; "is_select_mode";
    "is_search_editing"; "reader"; "title";
    "opens_live_on_enter"; "is_model_snapshot"; "model_loading";
    "connection_replaced"; "position"; "ready";
    "loaded"; "go_to"; "paint";
    "source_target"; "cancel_hidden_sidebar_primary"; "focused_document";
    "document_preview_available"; "refresh_transcript_document_links"; "can_open_on_desktop";
    "open_transcript_link"; "queue_document_open"; "document_request_is_current";
    "open_document"; "open_resolved_document"; "document_event_sender";
    "open_document_tab"; "refresh_visible_snapshot"; "handle_document_input";
  ]
  let match_arms_in_order = [
    "Ok(image)";
    "Err(image_error)";
    "(FileAction::OpenEntry(index), State::Directory(dir))";
    "(FileAction::Back, _)";
    "(None, None)";
    "(Some(a), Some(b))";
    "State::Directory(directory) if self.path_actions.scroll.is_none()";
    "State::Ready { view, target, .. }";
    "State::Ready { view, .. }";
    "State::Ready { view, cells, .. }";
    "State::Ready { .. } | State::Image(_)";
    "State::Failed { error, .. }";
    "State::Loading(..) | State::Directory(_)";
    "State::Loading(_, position) | State::Failed { position, .. }";
    "State::Image(_) | State::Directory(_)";
    "Some(position)";
    "None";
    "Ok(DocumentContent::Directory(identity, entries))";
    "State::Directory(previous)";
    "Ok(DocumentContent::Image(image))";
    "Ok(DocumentContent::Text(source))";
    "Err(error)";
    "State::Directory(directory)";
    "State::Image(_)";
    "State::Loading(..)";
    "State::Ready { .. }";
    "State::Directory(dir)";
    "State::Image(image)";
    "State::Loading(started, _)";
    "PreviewTarget::Folder";
    "PreviewTarget::File(_)";
    "PreviewTarget::Unknown";
    "(DocumentOrigin::User { focus: false }, _)";
    "(DocumentOrigin::Model, DocumentAccess::User)";
    "DocumentOrigin::User { .. }";
    "DocumentOrigin::Model";
    "TuiEvent::Key(key) if focused";
    "TuiEvent::Paste(text) if focused";
    "MouseEventKind::ScrollUp";
    "MouseEventKind::ScrollDown";
    "Some(ViewAction::OpenDocument(link))";
    "Ok(path)";
    "Some(ViewAction::OpenLink(url))";
    "Some(action)";
  ]
  let app_events_in_order = [
    "OpenSidebarDocument"; "SidebarDocumentResolved"; "SidebarDocumentLoaded";
  ]
  let key_codes_in_order = [
    "Backspace"; "Esc"; "Enter"; "Tab";
    "BackTab";
  ]
  let wording = [
    "Preview closed";
    "Connection changed. Reopen this file to try again.";
    "Source preview limit is 1 MiB";
    "Source preview limit is {MAX_SOURCE_LINES} lines";
    "open live";
    "Snapshot";
    "Opening…";
    "Esc close";
    "clear link";
    "clear highlight";
    "open link";
    "Tab";
    "Refreshing…";
    "The safe read needs both paths, and the caller supplies navigation and focus.";
    "Close a model-opened sidebar tab to open another model preview.";
  ]
  let dispatch_index p = index_of p match_arms_in_order
  let handles_app_event e = List.mem e app_events_in_order
  let enum_variants n = lookup n enums
  let struct_fields n = lookup n structs
  let constant n = lookup n constants
end

(* ---- app/resume_preparation.rs (1361 upstream lines) ---- *)
(* Prepare saved-thread attachment before replacing the active conver *)
(* sation UI.  Stored-backend preparation leaves active settings unch *)
(* anged; active-backend resume retains its eager preference refresh. *)
(*  Neither detaches the active thread or replaces its composer. The  *)
(* prepared result retains the connecti *)
module App_resume_preparation = struct
  let upstream_lines = 1361
  let constants = [
    ("CLOUD_REQUEST_TIMEOUT", "Duration::from_secs( 15)");
    ("REOPEN_CLOUD_THREAD", "\"Cloud stream ended. Reopen the conversation to reconnect.\"");
    ("LAST_SAMPLE_MS", "1000");
  ]
  let enums = [
    ("ResumeSource", [
       "Active"; "DuringTurn"; "Backend";
     ]);
    ("CloudHistoryCheck", [
       "PendingReply"; "LockTimedOut"; "Unavailable";
     ]);
    ("ResumePhase", [
       "Preparing"; "Installing"; "InstallInterruptedByNavigation";
     ]);
  ]
  let structs = [
    ("BackendSettings", [
       "config: Config"; "local_settings: crate::local_settings::LocalSettings"; "target: AppServerTarget"; "runtime: RuntimeOverrides";
     ]);
    ("RuntimeOverrides", [
       "working_directory: Option<PathBuf>"; "approval_policy: Option<RuntimeApprovalPolicyOverride>"; "approvals_reviewer: Option<ApprovalsReviewer>"; "permission_profile: Option<RuntimePermissionProfileOverride>";
     ]);
    ("PreparedResume", [
       "backend_id: crate::backend_id::BackendId"; "config: Config"; "local_settings: crate::local_settings::LocalSettings"; "thread: AppServerStartedThread";
       "restored_blank_session: bool"; "view: ThreadOpenState";
     ]);
    ("CloudResume", [
       "backend_id: BackendId"; "thread_id: ThreadId"; "store: Arc<Mutex<super::thread_events::ThreadEventStore>>"; "_input_hold: Arc<()>";
       "phase: ResumePhase"; "task: AbortOnDropHandle<CloudResumeOutcome>";
     ]);
    ("VisibleReply", [
       "turn_id: &'a str"; "id: &'a str"; "text: &'a str"; "started: Option<&'a ThreadItem>";
       "streaming: bool"; "neighbors: Option<&'a HashMap<String, usize>>";
     ]);
  ]
  let functions_in_order = [
    "needs_remote_provider_config"; "runtime_overrides"; "confirm_cloud_idle";
    "cloud_history_error"; "installing"; "confirmed_turn_ready";
    "restore_visible_reply"; "adopt_runtime_overrides"; "interrupted_replies";
    "start_cloud_resume"; "interrupt_cloud_resume_for_navigation"; "finish_cloud_resume";
    "backend_settings"; "live_blank_session"; "open_thread_for_navigation";
    "prepare_target_session";
  ]
  let match_arms_in_order = [
    "Self::Active | Self::DuringTurn";
    "Self::Backend(settings)";
    "Ok(Ok(Some(refresh)))";
    "Ok(Ok(None)) | Err(_)";
    "Ok(Err(error))";
    "TypedRequestError::Transport { source, .. }";
    "TypedRequestError::Server { source, .. }";
    "TypedRequestError::Deserialize { .. }";
    "Some(ranks)";
    "None";
    "(Some(start), Some(end))";
    "(None, Some(_))";
    "(_, None)";
    "ThreadItemPayload::UserMessage { id, client_id, .. }";
    "ThreadItemPayload::AgentMessage { id, .. }";
    "ServerNotification::ItemStarted(n)";
    "ServerNotification::ItemCompleted(n)";
    "ServerNotification::AgentMessageDelta(n)";
    "Some(t)";
    "TurnStatus::Interrupted";
    "(None, None) if corrected.discarded_fragments.contains_key(id)";
    "(Some(known), Some(ThreadItemPayload::AgentMessage { text, .. }))";
    "Ok((resumed, Some(release)))";
    "Ok((resumed, None))";
    "Err(error) if attempt.installing()";
    "Err(error)";
    "Ok(error)";
    "Ok(reason)";
    "Err(_)";
    "Some(None)";
    "Some(Some(original))";
    "Ok(page)";
    "Err(error) if Self::can_fallback_from_include_turns_error(&error)";
    "Some(untouched)";
    "Ok(thread)";
    "Ok(crate::app_server_session::PreparedNavigation::Attached(resumed))";
    "Ok(crate::app_server_session::PreparedNavigation::Cloud(candidate))";
    "Ok(resumed)";
    "Some(thread)";
    "Ok(opened)";
    "Err(err)";
  ]
  let app_events_in_order : string list = []
  let wording = [
    "Cloud stream ended. Reopen the conversation to reconnect.";
    "Cloud history is still catching up to a live reply.";
    "Cloud could not restore the reply stream in time. Your draft is still here.";
    "Cloud conversation history is unavailable. Sending is paused and your draft is saved here.";
    "Cloud history mismatch";
    "incomplete history";
    "finished turn still running";
    "required turn missing or stale";
    "cannot place visible reply";
    "terminal turn not ready";
    "missing or shortened item";
    "This task is still being archived.";
    "Failed to resume session from {path_display}: {err}";
  ]
  let dispatch_index p = index_of p match_arms_in_order
  let handles_app_event e = List.mem e app_events_in_order
  let enum_variants n = lookup n enums
  let struct_fields n = lookup n structs
  let constant n = lookup n constants
end

(* ---- app/side.rs (1290 upstream lines) ---- *)
(* Side-conversation thread lifecycle.  A side conversation is a fork *)
(*  used for a quick /side question while keeping the primary thread  *)
(* focused. This module owns the app-level lifecycle for those forks: *)
(*  switching into them, returning to their parent, retaining them ac *)
(* ross normal navigation, and explicit *)
module App_side = struct
  let upstream_lines = 1290
  let constants = [
    ("SIDE_RENAME_BLOCK_MESSAGE", "\"Side conversations cannot be renamed.\"");
    ("SIDE_MAIN_THREAD_UNAVAILABLE_MESSAGE", "\"'/side' is unavailable until the main thread is ready.\"");
    ("SIDE_ALREADY_OPEN_MESSAGE", "\"A side conversation is already open. Press ctrl + c to return before starting another.\"");
  ]
  let enums = [
    ("SideParentStatus", [
       "NeedsInput"; "NeedsApproval"; "Failed"; "Interrupted";
       "Closed"; "Finished";
     ]);
  ]
  let structs : (string * string list) list = []
  let functions_in_order = [
    "label"; "is_actionable"; "for_request";
  ]
  let match_arms_in_order = [
    "(SideParentStatus::NeedsInput, true)";
    "(SideParentStatus::NeedsInput, false)";
    "(SideParentStatus::NeedsApproval, true)";
    "(SideParentStatus::NeedsApproval, false)";
    "(SideParentStatus::Failed, true)";
    "(SideParentStatus::Failed, false)";
    "(SideParentStatus::Interrupted, true)";
    "(SideParentStatus::Interrupted, false)";
    "(SideParentStatus::Closed, true)";
    "(SideParentStatus::Closed, false)";
    "(SideParentStatus::Finished, true)";
    "(SideParentStatus::Finished, false)";
    "ServerRequest::ToolRequestUserInput { .. }";
    "| ServerRequest::ExecCommandApproval { .. }";
    "| ServerRequest::ChatgptAuthTokensRefresh { .. }";
  ]
  let app_events_in_order : string list = []
  let wording = [
    "Side conversations cannot be renamed.";
    "'/side' is unavailable until the main thread is ready.";
    "'/side' is unavailable until the current conversation has started.";
    "Send a message first, then try /side again.";
    "A side conversation is already open. Press ctrl + c to return before starting another.";
    "main needs input";
    "parent needs input";
    "main needs approval";
    "parent needs approval";
    "main failed";
    "parent failed";
    "main interrupted";
    "parent interrupted";
    "main closed";
    "parent closed";
    "main finished";
    "parent finished";
  ]
  let dispatch_index p = index_of p match_arms_in_order
  let handles_app_event e = List.mem e app_events_in_order
  let enum_variants n = lookup n enums
  let struct_fields n = lookup n structs
  let constant n = lookup n constants
end

(* ---- app/app_server_events.rs (1287 upstream lines) ---- *)
(* App-server event stream handling for the TUI app. Hidden structure *)
(* d threads reject requests instead of entering interactive routing. *)
module App_app_server_events = struct
  let upstream_lines = 1287
  let constants : (string * string) list = []
  let enums : (string * string list) list = []
  let structs : (string * string list) list = []
  let functions_in_order = [
    "refresh_connector_directories"; "reject_unsupported_app_server_request"; "drain_ready_cloud_events";
    "ensure_cloud_idle_check"; "start_cloud_idle_check"; "finish_cloud_idle_check";
    "handle_app_server_event"; "handle_server_notification_event"; "handle_server_request_event";
  ]
  let match_arms_in_order = [
    "Ok(refresh)";
    "Err(error)";
    "AppServerEvent::CloudInventoryChanged(lifecycle)";
    "AppServerEvent::Lagged { skipped }";
    "AppServerEvent::ServerNotification(notification)";
    "AppServerEvent::ServerRequest(request)";
    "AppServerEvent::ThreadStreamReconnected(thread_id)";
    "AppServerEvent::ThreadStreamDisconnected(mut error)";
    "AppServerEvent::Disconnected { message }";
    "Ok(Ok(_))";
    "Ok(Err(_)) | Err(_)";
    "ServerNotification::ServerRequestResolved(notification)";
    "ServerNotification::McpServerOauthLoginCompleted(notification)";
    "ServerNotification::AccountRateLimitsUpdated(notification)";
    "ServerNotification::AccountUpdated(notification)";
    "ServerNotification::ExternalAgentConfigImportCompleted(notification)";
    "ServerNotification::AppListUpdated(notification)";
    "ServerNotificationThreadTarget::Thread(thread_id)";
    "Some(channel)";
    "None";
    "ServerNotificationThreadTarget::InvalidThreadId(thread_id)";
    "ServerNotificationThreadTarget::AppScoped";
    "ServerNotificationThreadTarget::Global";
    "WindowsSandboxEnableMode::Elevated";
    "WindowsSandboxEnableMode::Legacy";
  ]
  let app_events_in_order = [
    "FatalExitRequest"; "EnableWindowsSandboxForAgentMode"; "OpenWindowsSandboxFallbackPrompt";
    "SettingsSelectionClosed"; "DynamicToolCallCompleted"; "TaskToolsAvailable";
  ]
  let wording = [
    "rejecting unsupported app-server request";
    "failed to reject app-server request: {err}";
    "app-server event consumer lagged; dropping ignored events";
    "app-server event stream disconnected: {message}";
    "could not confirm displayed thread closure";
    "failed to refresh config after external agent config import";
    "failed to enqueue app-server notification: {err}";
    "ignoring app-server notification with invalid thread_id";
    "ignoring app-scoped MCP startup notification without a TUI app-level target";
    "Windows sandbox setup failed: {}";
    "unknown error";
    "temporary structured threads cannot request tools or user interaction";
    "TUI task tools require the approval-gated MCP server";
    "TUI dynamic tools require an active task in the TUI namespace";
    "threadId";
    "Could not verify a pending tool call";
    "side conversation was closed";
    "failed to localize requested filesystem paths: {err}";
    "ignoring threadless app-server request";
    "failed to enqueue app-server request: {err}";
  ]
  let dispatch_index p = index_of p match_arms_in_order
  let handles_app_event e = List.mem e app_events_in_order
  let enum_variants n = lookup n enums
  let struct_fields n = lookup n structs
  let constant n = lookup n constants
end

(* ---- app/app_server_requests.rs (1204 upstream lines) ---- *)
(* Tracks pending approvals and questions on their originating connec *)
(* tions. A question or permission reply consumes only the matching t *)
(* hread and RPC ID. *)
module App_app_server_requests = struct
  let upstream_lines = 1204
  let constants : (string * string) list = []
  let enums = [
    ("ResolvedAppServerRequest", [
       "ExecApproval"; "FileChangeApproval"; "PermissionsApproval"; "UserInput";
       "AppSignIn"; "McpElicitation";
     ]);
  ]
  let structs = [
    ("AppServerRequestResolution", [
       "request_id: AppServerRequestId"; "result: serde_json::Value";
     ]);
    ("UnsupportedAppServerRequest", [
       "request_id: AppServerRequestId"; "message: String";
     ]);
    ("ResolvedThreadAppServerRequest", [
       "thread_id: String"; "request: ResolvedAppServerRequest";
     ]);
    ("BufferedServerRequest", [
       "request: ServerRequest"; "reply: AppServerReplyHandle";
     ]);
    ("PendingAppServerRequests", [
       "exec_approvals: HashMap<(String, String), PendingServerRequest>"; "file_change_approvals: HashMap<(String, String), PendingServerRequest>"; "permissions_approvals: HashMap<(String, AppServerRequestId), PendingServerRequest>"; "user_inputs: HashMap<(String, AppServerRequestId), PendingUserInputReques";
       "mcp_requests: HashMap<McpRequestKey, PendingServerRequest>"; "user_verification: super::user_verification_requests::UserVerificationRequests";
     ]);
    ("PendingUserInputRequest", [
       "questions: Vec<ToolRequestUserInputQuestion>"; "request: PendingServerRequest";
     ]);
    ("PendingServerRequest", [
       "app_sign_in: bool"; "request_id: AppServerRequestId"; "reply: Option<AppServerReplyHandle>";
     ]);
    ("PendingResolution", [
       "request: PendingServerRequest"; "result: serde_json::Value"; "history: Option<Box<dyn history_cell::HistoryCell>>";
     ]);
    ("McpRequestKey", [
       "thread_id: String"; "server_name: String"; "request_id: AppServerRequestId";
     ]);
  ]
  let functions_in_order = [
    "new"; "canonical_thread_id"; "clear";
    "retain_threads"; "retain_replayable_requests"; "cancel_thread_verification";
    "note_server_request"; "note_server_request_owned"; "note_buffered_request";
    "take_resolution"; "take_resolution_record"; "resolve_notification";
    "contains_server_request"; "pending_request"; "buffered_request";
  ]
  let match_arms_in_order = [
    "ServerRequest::CommandExecutionRequestApproval { request_id, params }";
    "ServerRequest::FileChangeRequestApproval { request_id, params }";
    "ServerRequest::PermissionsRequestApproval { request_id, params }";
    "ServerRequest::ToolRequestUserInput { request_id, params }";
    "ServerRequest::McpServerElicitationRequest { request_id, params }";
    "ServerRequest::DynamicToolCall { .. }";
    "ServerRequest::ChatgptAuthTokensRefresh { .. }";
    "ServerRequest::AttestationGenerate { request_id, .. }";
    "ServerRequest::ApplyPatchApproval { request_id, .. }";
    "ServerRequest::ExecCommandApproval { request_id, .. }";
    "crate::app_command::UserVerificationResponse::Accept { proof }";
    "crate::app_command::UserVerificationResponse::Cancel";
    "crate::app_command::UserVerificationResponse::Failed { error }";
    "AppCommand::ExecApproval { id, decision, .. }";
    "AppCommand::PatchApproval { id, decision }";
    "AppCommand::RequestPermissionsResponse { id, response }";
    "AppCommand::UserInputAnswer { id, response }";
    "| ServerRequest::ExecCommandApproval { .. }";
  ]
  let app_events_in_order : string list = []
  let wording = [
    "failed to localize requested filesystem paths: {err}";
    "Attestation generation is not available in TUI.";
    "Legacy patch approval requests are not available in TUI yet.";
    "Legacy command approval requests are not available in TUI yet.";
    "Invalid verification proof";
    "openai/userVerificationReason";
    "userCancelled";
    "Invalid verification error";
    "failed to serialize command execution approval response: {err}";
    "failed to serialize file change approval response: {err}";
    "You did not grant additional permissions";
    "You granted additional permissions with strict auto review";
    "You granted additional permissions for this session";
    "You granted additional permissions";
    "failed to serialize permissions approval response: {err}";
    "failed to serialize request_user_input response: {err}";
    "failed to serialize MCP elicitation response: {err}";
  ]
  let dispatch_index p = index_of p match_arms_in_order
  let handles_app_event e = List.mem e app_events_in_order
  let enum_variants n = lookup n enums
  let struct_fields n = lookup n structs
  let constant n = lookup n constants
end

(* ---- app/agents_overview_view.rs (1181 upstream lines) ---- *)
(* Dashboard for inspecting and managing the TUI's retained daemon ta *)
(* sks. Search, rename, status filters and selection survive metadata *)
(*  refreshes. The caller supplies rows in status, descending update  *)
(* time, and thread ID order. *)
module App_agents_overview_view = struct
  let upstream_lines = 1181
  let constants = [
    ("DOT_SLOT_START", "usize::MAX - 1");
  ]
  let enums = [
    ("AgentsOverviewGroup", [
       "NeedsYou"; "Working"; "Ready"; "Finished";
     ]);
    ("RowTarget", [
       "Thread"; "Dot"; "ShowMore";
     ]);
  ]
  let structs = [
    ("AgentsOverviewRow", [
       "backend_id: Option<crate::backend_id::BackendId>"; "pin_target: Option<PinTarget>"; "label_style: ThreadLabelStyle"; "search_id: Option<uuid::Uuid>";
       "archived: bool"; "details: AgentsOverviewDetails"; "thread: Thread"; "thread_id: ThreadId";
       "group: AgentsOverviewGroup"; "is_current: bool"; "unread: bool"; "has_voice: bool";
     ]);
    ("AgentsOverviewProjectGroup", [
       "key: (PathBuf, PathBuf)"; "heading: PathBuf";
     ]);
    ("OpeningTask", [
       "thread_id: ThreadId"; "started_at: Instant";
     ]);
    ("AgentsOverviewViewState", [
       "filter_hits: Vec<(usize, Rect)>"; "workspace_groups: WorkspaceGroups"; "row_hits: Vec<(RowTarget, Rect)>"; "revealed_threads: Vec<crate::backend_id::ThreadKey>";
       "list_area: Rect"; "help_area: Rect"; "scroll: usize"; "scroll_area: Rect";
       "scroll_limit: usize"; "short_page_starts: Vec<usize>"; "wheel_scrolled: bool"; "selection_offscreen: bool";
       "list_width: u16"; "status_filter: usize"; "dot_slots: HashMap<String, usize>"; "help_top: Option<usize>";
       "input: TextArea"; "vim_enabled: bool"; "creating_worktree: bool"; "refresh_failed: bool";
       "loading: bool"; "initial_discovery_started_at: Option<Instant>"; "has_more: bool"; "opening_task: Option<OpeningTask>";
       "show_more_selected: bool"; "connection_notice: Option<&'static str>"; "removal: Option<AgentsOverviewAction>"; "server_version_notice: Option<String>";
     ]);
    ("StartingTask", [
       "name: String"; "started_at: Instant"; "cwd: PathBuf";
     ]);
    ("AgentsOverviewView", [
       "dock_motion: Option<(crate::motion::MotionMode, crate::tui::FrameRequeste"; "starting_task: Option<StartingTask>"; "dock_focused: Option<bool>"; "hint_focus: crate::footer_hint::HintFocus";
       "dock_id: Option<uuid::Uuid>"; "dot_rows: Vec<(usize, command_center::DotRow)>"; "dot_notice: Option<&'static str>"; "use_theme_colors: bool";
       "rows: Vec<AgentsOverviewRow>"; "project_groups: Vec<AgentsOverviewProjectGroup>"; "directory_group_keys: Vec<PathBuf>"; "pinned_thread_ranks: HashMap<ThreadId, usize>";
       "pin_action_pending: bool"; "can_return_to_chat: bool"; "selected: usize"; "state: Arc<Mutex<AgentsOverviewViewState>>";
       "app_event_tx: AppEventSender"; "keymap: ListKeymap"; "agents_keymap: AgentsKeymap"; "center_shortcut_keys: Vec<crate::key_hint::KeyBinding>";
       "worktrees_enabled: bool"; "editor_keymap: RuntimeKeymap";
     ]);
  ]
  let functions_in_order = [
    "for_thread"; "label"; "is_subagent";
    "display_title"; "task_title"; "for_cwd";
    "directory_group_key"; "finish_loading"; "set_rename_input";
    "effective_search_sort"; "restart_history_search"; "finish_search";
    "includes_status"; "includes_row"; "more_available";
    "task_actions_blocked"; "editing_metadata"; "new";
    "owns_nested_input"; "follow_changed_conversation"; "select_first_ranked_match";
    "thread_ids"; "update_revealed_threads"; "selection_after_removal";
    "title_style"; "state"; "selected_row";
    "selected_active_row"; "selected_pin_target"; "move_selection";
    "load_search_matches"; "activate"; "edit_input";
    "status"; "render_details"; "cancel_vim_count";
    "view_id"; "selected_index"; "keymap_contexts";
    "completion"; "is_complete"; "prefer_esc_to_handle_key_event";
    "on_ctrl_c"; "handle_paste"; "handle_key_event";
    "browse_while_blocked"; "handle_task_key";
  ]
  let match_arms_in_order = [
    "|| active_flags.contains(&ThreadActiveFlag::WaitingOnUserInput)";
    "ThreadStatus::Active { .. }";
    "ThreadStatus::Idle";
    "ThreadStatus::SystemError | ThreadStatus::NotLoaded";
    "Self::NeedsYou";
    "Self::Working";
    "Self::Ready";
    "Self::Finished";
    "AgentsOverviewGroup::NeedsYou";
    "AgentsOverviewGroup::Working";
    "AgentsOverviewGroup::Ready";
    "AgentsOverviewGroup::Finished";
    "preview";
    "Some(ListAction::MoveUp)";
    "Some(ListAction::MoveDown)";
    "AgentsOverviewGrouping::Project";
    "AgentsOverviewGrouping::Directory";
    "AgentsOverviewGrouping::Status";
    "AgentsOverviewGrouping::Model";
    "ListAction::MoveUp";
    "ListAction::MoveDown";
    "ListAction::JumpTop | ListAction::JumpBottom";
    "ListAction::Accept";
    "ListAction::Cancel";
    "ListAction::PageUp | ListAction::PageDown";
    "ListAction::MoveLeft | ListAction::MoveRight";
  ]
  let app_events_in_order = [
    "SearchAgentsOverview"; "ShowMoreAgentsOverview"; "RenameAgentsOverviewThread";
    "SelectAgentsOverviewThread"; "GuardAgentsTaskKey"; "OpenResumePicker";
    "PersistAgentsOverviewGrouping"; "ToggleAgentsOverviewPin"; "NewAgentsOverviewSession";
    "NewAgentsOverviewWorktree"; "ForkAgentsOverviewThread"; "ConfirmAgentsOverviewAction";
    "HideAgentsOverviewThread"; "StopAgentsOverviewThread";
  ]
  let key_codes_in_order = [
    "Char"; "BackTab"; "Tab"; "Backspace";
  ]
  let wording = [
    "Needs input";
    "Working";
    "Ready";
    "Inactive";
    "Untitled task";
    "Error";
    "Model:";
    "Reasoning:";
    "Unknown";
    "Task details";
    "Project";
    "Branch";
    "Prompt";
    "No prompt available.";
    "Last message";
  ]
  let dispatch_index p = index_of p match_arms_in_order
  let handles_app_event e = List.mem e app_events_in_order
  let enum_variants n = lookup n enums
  let struct_fields n = lookup n structs
  let constant n = lookup n constants
end

(* ---- app/input.rs (1112 upstream lines) ---- *)
(* Keyboard input, external editor, and status-line dispatch for the  *)
(* TUI app.  This module owns global key bindings that sit above Chat *)
(* Widget, including transcript overlay entry, Ctrl-L clear, external *)
(*  editor launch, agent navigation shortcuts, and legacy Vim Escape  *)
(* recovery for the active composer or  *)
module App_input = struct
  let upstream_lines = 1112
  let constants : (string * string) list = []
  let enums = [
    ("KeyAction", [
       "Handled"; "Recover"; "SelectAdjacent"; "Interrupt";
       "OpenWarnings"; "AdvanceConversation";
     ]);
  ]
  let structs : (string * string list) list = []
  let functions_in_order = [
    "update_chat_keymap"; "resolve_key_layout"; "overlay_owns_input";
    "inactive_pane_prefix"; "fixed_composer_shortcut"; "should_recover_vim_insert_escape";
    "route_key_chord_event"; "expire_pending_key_chord"; "cancel_focused_vim_count";
    "cancel_pending_key_chord"; "focused_sidebar_chooser"; "key_chord_contexts";
    "active_keymap_contexts"; "voice_toggle_pressed"; "toggle_voice_from_key";
    "launch_external_editor"; "defer_input_for_editor"; "request_external_editor_launch";
    "reset_external_editor_state"; "apply_raw_output_mode"; "dispatch_key_event";
    "dispatch_composer_key"; "is_side_toggle"; "dispatch_shared_key";
    "should_handle_unavailable_thread_key"; "should_handle_backtrack_esc"; "should_reject_side_backtrack_esc";
    "reject_side_backtrack_esc"; "app_keymap_shortcuts_available"; "refresh_status_line";
  ]
  let match_arms_in_order = [
    "KeyChordMatch::Pending(prefix)";
    "KeyChordMatch::Completed(_)";
    "crate::keymap::KeyChordMatch::Completed(event)";
    "crate::keymap::KeyChordMatch::Pending(prefix)";
    "| crate::keymap::KeyChordMatch::Ignored";
    "crate::keymap::KeyChordMatch::PassThrough";
    "crate::keymap::KeyChordMatch::Pending(_)";
    "crate::keymap::KeyChordMatch::Completed(dispatch_event)";
    "crate::keymap::KeyChordMatch::Cancelled";
    "crate::keymap::KeyChordMatch::Ignored";
    "Some(view) if view.is_search_editing()";
    "Some(view) if view.is_select_mode()";
    "_ if self.backtrack.overlay_preview_active";
    "Some(_)";
    "None";
    "Ok(cmd)";
    "Err(external_editor::EditorError::MissingEditor)";
    "Err(err)";
    "Ok(new_text)";
    "KeyCode::Char('c') if self.chat_widget.rollout_path().is_some()";
    "KeyCode::Char('n')";
    "KeyCode::Esc";
    "KeyCode::Char('q' | 'Q')";
    "KeyCode::Char('c' | 'C')";
    "&& self.chat_widget.composer_is_empty()";
  ]
  let app_events_in_order = [
    "Exit"; "ContinueProviderChat"; "NewSession";
    "OpenResumePicker"; "ForkCurrentSession";
  ]
  let key_codes_in_order = [
    "Esc"; "Char"; "Enter";
  ]
  let wording = [
    "Cannot open external editor: set $VISUAL or $EDITOR before starting Codex.";
    "Failed to open editor: {err}";
    "failed to reflow transcript after raw output mode toggle";
    "Failed to redraw transcript: {err}";
    "failed to clear terminal UI";
    "Failed to clear terminal UI: {err}";
  ]
  let dispatch_index p = index_of p match_arms_in_order
  let handles_app_event e = List.mem e app_events_in_order
  let enum_variants n = lookup n enums
  let struct_fields n = lookup n structs
  let constant n = lookup n constants
end

(* ---- app/dots/mod.rs (1035 upstream lines) ---- *)
(* Switch between native coding threads and the signed-in account's D *)
(* ot rooms. A room has its own composer and retained transcript but  *)
(* never submits an app-server turn. *)
module App_dots_mod = struct
  let upstream_lines = 1035
  let constants : (string * string) list = []
  let enums = [
    ("HistoryState", [
       "NeedsSnapshot"; "AwaitingPresentation"; "Presented";
     ]);
  ]
  let structs = [
    ("State", [
       "directory: directory::Directory"; "primary_id: Option<String>"; "memberships: HashMap<ThreadId, String>"; "origin: Option<ThreadId>";
       "room: Option<Room>"; "decoder: crate::dot::transport::PreviewDecoder"; "exchange_opener: Option<Box<Overlay>>"; "reaction_target: std::rc::Weak<crate::dot::reactions::Target>";
       "dismiss_press: bool"; "parked: HashMap<String, Room>"; "saved_views: HashMap<ThreadId, crate::transcript_view::TranscriptBookmark";
     ]);
    ("Room", [
       "history: HistoryState"; "previews: images::Previews"; "reactions: HashMap<String, reactions::Write>"; "reply_histories: Vec<reply_history::ReplyThreadHistory>";
       "reply_target: Option<crate::dot::transport::ReplyTo>"; "reply_draft_source: Option<replies::DraftSource>"; "profile: Profile"; "client: Client";
       "input: Option<ThreadInputState>"; "retry_draft: Option<crate::dot::RetryDraft>"; "bookmark: Option<crate::transcript_view::TranscriptBookmark>"; "generation: Uuid";
       "links: links::TaskLinks"; "messages: Vec<Arc<Message>>"; "pending_sends: Vec<sending::PendingSend>"; "sends: sending::SendQueue";
       "sync: sync::RoomSync"; "viewer: String"; "before: Option<String>"; "paging: Option<AbortOnDropHandle<()>>";
       "member: String"; "retries: VecDeque<sending::Retry>";
     ]);
  ]
  let functions_in_order = [
    "room_by_id"; "rooms_mut"; "room_for_generation";
    "room_for_key"; "invalidate"; "append_new_messages";
    "cancel_dot_open"; "dot_needs_initial_history"; "sync_dot_footer";
    "request_dot"; "dot_open_owns_dock"; "handle_dot";
    "park_dot"; "leave_dot"; "dot_parent";
    "cycle_dot";
  ]
  let match_arms_in_order = [
    "Self::AwaitingPresentation(origin) | Self::NeedsSnapshot(origin)";
    "Self::Presented";
    "Some(id)";
    "None";
    "Event::IdentityChanged(id)";
    "Event::Links(generation, job, links)";
    "Event::Automations(generation, job, result)";
    "Lookup::Complete(labels)";
    "Lookup::Transient(labels)";
    "Event::LatestMessage(id, at)";
    "Event::Discover";
    "Event::Discovered(id, catalog)";
    "Event::RestoreCodingView(id)";
    "Event::Open(target, origin)";
    "Event::OptOut(id)";
    "Event::Loaded(id, result)";
    "Ok(Some(mut room))";
    "other";
    "OpenOrigin::SideConversation(parent)";
    "OpenOrigin::CommandCenter(_) | OpenOrigin::Conversation";
    "Ok(Some(loaded))";
    "Some(room)";
    "Ok(None)";
    "Err(err)";
    "Event::PresentHistory(id, snapshot)";
    "Event::Older(id, result)";
    "Ok(page)";
    "(false, _)";
    "(true, true)";
    "(true, false)";
    "Err(_)";
    "Event::Live(id, batch)";
    "Event::TypingExpired(id, until)";
    "Event::Retry(id)";
    "Event::PageUpdated(id, result)";
    "Event::Refreshed(id, result)";
    "Event::ReadFinished(id, at, ok)";
    "Event::Replies(id, result)";
    "Event::React(generation, message, emoji)";
    "Event::ReactionFinished(message, attempt, delivery)";
    "Event::FilePreview(job, id, preview)";
  ]
  let app_events_in_order = [
    "Dot";
  ]
  let key_codes_in_order = [
    "Esc";
  ]
  let wording = [
    "Dot · {} · {hints}";
    "Dot conversations require a local Codex session.";
    "Wait for the coding thread to start, then use /dot.";
    "No primary Dot is set. Use the agent command center to open another Dot.";
    "Could not open your Dot: {err}";
    "Could not verify your Dot login. Reopen /dot to try again.";
  ]
  let dispatch_index p = index_of p match_arms_in_order
  let handles_app_event e = List.mem e app_events_in_order
  let enum_variants n = lookup n enums
  let struct_fields n = lookup n structs
  let constant n = lookup n constants
end

(* ---- app/backend_selection.rs (1024 upstream lines) ---- *)
(* Prepare conversations through their owning backend before replacin *)
(* g the UI. *)
module App_backend_selection = struct
  let upstream_lines = 1024
  let constants : (string * string) list = []
  let enums = [
    ("NewBackendSession", [
       "Fresh"; "CarryDraft"; "ChangeCloudEnvironment";
     ]);
  ]
  let structs : (string * string list) list = []
  let functions_in_order = [
    "release_abandoned_startup"; "release_blank_session"; "discard_blank_session";
    "remember_attached_host_project"; "new_thread_host_preference"; "preferred_cloud_environment";
    "other_new_session_backend"; "backend_draft"; "current_blank_editor";
    "start_new_session_on_other_backend"; "switch_to_new_backend_session"; "claim_started_thread";
    "accept_primary_session"; "switch_backend_context"; "bind_account";
    "cancel_cloud_inventory_refresh"; "resume_backend_session"; "resume_backend_session_inner";
  ]
  let match_arms_in_order = [
    "BlankRelease::Queued | BlankRelease::Released";
    "BlankRelease::Unsubscribing(_)";
    "BlankRelease::RetryAfter(root)";
    "Ok(true)";
    "Ok(false)";
    "Err(error)";
    "NewBackendSession::ChangeCloudEnvironment { source, .. }";
    "NewBackendSession::CarryDraft | NewBackendSession::Fresh { .. }";
    "NewBackendSession::Fresh { name }";
    "NewBackendSession::CarryDraft";
    "NewBackendSession::ChangeCloudEnvironment { environment, .. }";
    "Some(environment)";
    "None";
    "Ok(handoff)";
    "Ok(())";
    "Some(id)";
    "Ok(warm)";
    "Err(control)";
    "Ok(bootstrap)";
    "Ok(prepared)";
  ]
  let app_events_in_order = [
    "Exit";
  ]
  let wording = [
    "failed to unsubscribe blank thread";
    "That connection is unavailable. Choose another and try again.";
    "End the voice call before switching.";
    "Connection settings are unavailable.";
    "Failed to prepare the new conversation: {error}";
    "Failed to read new session defaults: {error}";
    "Failed to start the new conversation: {error}";
    "Failed to open the new conversation: {error}";
    "failed to unsubscribe replaced blank thread {thread_id}";
    "Switched, but could not save the default for this project: {error}";
    "failed to release conflicting conversation";
    "Connection settings are unavailable. Open the session picker again.";
    "The connection for this conversation is unavailable. Open the session picker again.";
  ]
  let dispatch_index p = index_of p match_arms_in_order
  let handles_app_event e = List.mem e app_events_in_order
  let enum_variants n = lookup n enums
  let struct_fields n = lookup n structs
  let constant n = lookup n constants
end

(* ---- app/sidebar.rs (966 upstream lines) ---- *)
(* Each parent owns one sidebar. Its content survives hiding so the s *)
(* ame surface can paint the closing frames and reverse direction if  *)
(* reopened mid-slide. *)
module App_sidebar = struct
  let upstream_lines = 966
  let constants : (string * string) list = []
  let enums = [
    ("SidebarContent", [
       "Chooser"; "Chat"; "Document"; "Subagents";
     ]);
    ("PaneFocus", [
       "Main"; "Sidebar";
     ]);
    ("CreationState", [
       "Waiting"; "Failed";
     ]);
    ("ChooserSelection", [
       "Agent"; "New"; "Chat"; "Retry";
       "File";
     ]);
    ("SidebarLayout", [
       "Panel"; "Chat";
     ]);
  ]
  let structs = [
    ("SideCreation", [
       "saved: Option<tokio::sync::oneshot::Receiver<super::ThreadSessionSt"; "owner: crate::backend_id::BackendId"; "state: CreationState"; "message: Option<crate::chatwidget::UserMessage>";
     ]);
    ("SidebarInputState", [
       "revision: usize"; "selected_tab: Option<SidebarTab>"; "choice: ChooserSelection"; "directory: Option<(usize, ChooserScroll, uuid::Uuid)>";
       "scroll: ChooserScroll"; "content: SidebarContent"; "focus: Option<PaneFocus>"; "showing_file_path: bool";
       "file_path_scroll: usize";
     ]);
    ("SidebarPane", [
       "creation: Option<SideCreation>"; "close: Option<super::sidebar_close::Confirmation>"; "files: Option<super::sidebar_files::Files>"; "opened_files: Vec<codex_utils_path_uri::PathUri>";
       "documents: HashMap<uuid::Uuid, super::sidebar_document::Document>"; "pending_documents: HashMap< crate::backend_id::BackendId, std::collections::Vec"; "focus_document_request: Option<uuid::Uuid>"; "desktop_click: Option<tokio_util::task::AbortOnDropHandle<()>>";
       "content: SidebarContent"; "tabs: Vec<SidebarTab>"; "agents: super::sidebar_subagents::Overview"; "choices: Vec<SideChat>";
       "latest_prompts: HashMap<ThreadId, String>"; "opening: Option<crate::sidebar_chooser::Opening>"; "discovery: Discovery"; "closing_chats: HashMap<ThreadId, JoinHandle<()>>";
       "visits: Vec<SidebarTab>"; "link_history: Vec<super::sidebar_visibility::LinkOrigin>"; "choice: usize"; "chooser_scroll: ChooserScroll";
       "showing_file_path: bool"; "file_path_scroll: usize"; "file_preview_unavailable: Option<&'static str>"; "tabs_revision: usize";
       "focus: Option<PaneFocus>"; "hidden: bool"; "motion: PaneMotion";
     ]);
  ]
  let functions_in_order = [
    "tab"; "request"; "cancel_scrollback_cycle";
    "visible_link_view"; "finish_document_copy"; "cancel_hidden_document_primary";
    "show"; "restore_content"; "clear_files";
    "chat_tabs"; "sync_agent_rows"; "restore_choice";
    "set_discovery"; "invalidate_discovery"; "update_saved_chats";
    "reset_choice"; "visit"; "recent_tab";
    "has_content"; "adjacent_tab"; "selected_chat";
    "active_document"; "diff_tab"; "document_title";
    "add_document_tab"; "remove_document"; "close_agents";
    "input_state"; "add_tab"; "visit_chat";
    "select_chat"; "chat_ready"; "can_hide";
    "hide"; "dismiss"; "remove_chat";
    "remove_choice"; "hidden_content"; "visible_content";
    "chooser_area"; "invalidate_saved_chat_discovery"; "refresh_visible_side_chat_prompts";
    "track_side_chat_title"; "side_creation_pending"; "defer_side_startup_notification";
    "sidebar_parent"; "sidebar"; "sidebar_mut";
    "chooser_focus"; "panel_focus"; "sidebar_has_focus";
    "divider_area"; "paint_layout"; "content_layout";
  ]
  let match_arms_in_order = [
    "Self::Chooser";
    "Self::Chat(id)";
    "Self::Document(id)";
    "Self::Subagents";
    "CreationState::Waiting { request, .. }";
    "CreationState::Failed { .. }";
    "SidebarContent::Chat(id)";
    "SidebarContent::Document(id)";
    "SidebarContent::Subagents";
    "SidebarContent::Chooser";
    "ChooserSelection::New";
    "ChooserSelection::Chat(id)";
    "ChooserSelection::Agent(id)";
    "ChooserSelection::File(offset)";
    "ChooserSelection::Retry";
    "SidebarTab::Chat(id)";
    "SidebarTab::Document(_) | SidebarTab::Subagents";
    "Some(SidebarTab::Chat(child))";
    "Some(SidebarTab::Subagents)";
    "Some(SidebarTab::Document(doc))";
    "None";
    "Some(SidebarLayout::Panel { sidebar, .. })";
    "ServerNotification::ThreadNameUpdated(update)";
    "ServerNotification::ItemCompleted(update)";
    "ThreadItemPayload::UserMessage { content, .. }";
    "ServerNotification::ThreadStarted(started) if started.thread.ephemeral";
    "ServerNotification::McpServerStatusUpdated(status)";
    "Self::Panel { main, .. }";
    "Self::Chat(panes)";
    "SidebarContent::Subagents if app.docked_agent().is_some()";
    "SidebarContent::Chat(child)";
  ]
  let app_events_in_order = [
    "SavedSideChatsLoaded";
  ]
  let wording = [
    "Diff";
  ]
  let dispatch_index p = index_of p match_arms_in_order
  let handles_app_event e = List.mem e app_events_in_order
  let enum_variants n = lookup n enums
  let struct_fields n = lookup n structs
  let constant n = lookup n constants
end

(* ---- app/reconnect.rs (886 upstream lines) ---- *)
(* TUI-only out-of-process reconnection. Each attempt initializes a f *)
(* resh client and rejoins existing threads using ordinary resume/his *)
(* tory semantics. Confirmed submissions are reconciled before unsent *)
(*  queues resume; uncertain submissions and old async completions re *)
(* main quarantined. *)
module App_reconnect = struct
  let upstream_lines = 886
  let constants : (string * string) list = []
  let enums = [
    ("ReconnectPresentation", [
       "Conversation"; "Overview"; "Background"; "Startup";
     ]);
  ]
  let structs = [
    ("ReconnectState", [
       "startup_cloud_losses: HashMap< (crate::backend_id::BackendId, ThreadId), Box<codex"; "interrupted_daybreak_switch: Option<(crate::backend_id::ThreadKey, String)>"; "offline: bool"; "failed: bool";
       "presentation: ReconnectPresentation"; "seen_version_notice: Option<String>"; "cloud_resume: Option<super::resume_preparation::CloudResume>";
     ]);
    ("Reconnected", [
       "session: AppServerSession"; "bootstrap: AppServerBootstrap"; "thread: Option<AppServerStartedThread>"; "archived_thread: Option<ThreadId>";
     ]);
  ]
  let functions_in_order = [
    "reconnect"; "prepare_reconnect"; "is_offline";
    "thread_unavailable"; "recover_transport_error"; "begin_reconnect";
    "begin_reconnect_for_rejected_startup"; "reconnect_failed"; "confirm_reconnect_exit";
    "offline_overview_notice"; "can_retry_reconnect"; "leave_reconnect_overview";
    "retry_reconnect"; "reconnect_thread_id"; "begin_reconnect_inner";
    "bind_backend_workspace"; "rotate_event_receiver"; "finish_reconnect";
  ]
  let match_arms_in_order = [
    "ReconnectPresentation::Startup(deadline)";
    "ReconnectPresentation::Conversation | ReconnectPresentation::Overview";
    "ReconnectPresentation::Background";
    "Ok(mut thread)";
    "Err(error)";
    "Ok(Ok(mut connected))";
    "Ok(Err(_))";
    "Err(_) if foreground_deadline.is_none()";
    "Err(_)";
    "ReconnectPresentation::Conversation";
    "ReconnectPresentation::Overview";
    "ReconnectPresentation::Background | ReconnectPresentation::Startup(_)";
  ]
  let app_events_in_order = [
    "Exit"; "RefreshConfigReasoningSummary"; "Dot";
  ]
  let key_codes_in_order = [
    "Null";
  ]
  let wording = [
    "retain logical ownership across connection replacement";
    "Reopen Codex to reconnect the cloud backend.";
    "in-process sessions have no connection to restore";
    "connecting to the server";
    "loading session settings";
    "resuming the conversation";
    "restoring Daybreak settings";
    "thread {thread_id} is closing;";
    "session {thread_id} is archived.";
    "automatic reconnect timed out";
    "Automatic reconnect timed out while {stage}.";
    "Exit Codex?";
    "Any unsent work will be lost.";
    "Stay in Codex";
    "Discard and exit";
    "Offline — Ctrl+R to retry";
    "Reconnect failed — agent list is stale; relaunch to retry";
    "Reconnecting — agent list is stale";
    "failed to discard input after reconnecting";
    "Windows sandbox setup was interrupted. Restart Codex before using Agent mode.";
    "The server did not confirm your permission change. Check /permissions before sending.";
  ]
  let dispatch_index p = index_of p match_arms_in_order
  let handles_app_event e = List.mem e app_events_in_order
  let enum_variants n = lookup n enums
  let struct_fields n = lookup n structs
  let constant n = lookup n constants
end

(* ---- app/agents_overview_threads.rs (868 upstream lines) ---- *)
(* Retains overview membership for this TUI, independently of server  *)
(* subscriptions. Each backend owns its initialization and discovery  *)
(* cursor. A bounded recent seed runs at startup, after reconnect, an *)
(* d after event lag. Reopening also checks the newest rows on parked *)
(*  backends. Discovery merges into ret *)
module App_agents_overview_threads = struct
  let upstream_lines = 868
  let constants = [
    ("RECENT_DETAIL_LIMIT", "10");
  ]
  let enums : (string * string list) list = []
  let structs : (string * string list) list = []
  let functions_in_order = [
    "detail_thread_ids"; "establishes_task"; "show_started_task";
    "remove_agents_overview_thread"; "show_more_agents_overview"; "track_agents_overview_notification";
    "refresh_agents_overview_threads"; "refresh_changed_agents_overview_threads"; "start_agents_overview_refresh";
    "start_agents_overview_refresh_for_backend";
  ]
  let match_arms_in_order = [
    "ServerNotification::ThreadStarted(n)";
    "| ServerNotification::ThreadUnarchived(_)";
    "ServerNotification::ThreadNameUpdated(n)";
    "ServerNotification::ThreadSectionChanged(n)";
    "ServerNotification::ThreadStatusChanged(n)";
    "ServerNotification::ThreadReadStateChanged(change)";
    "ServerNotification::ThreadTokenUsageUpdated(usage)";
    "ServerNotification::ThreadStarted(started)";
    "ServerNotification::ThreadUnarchived(_)";
    "ServerNotification::ThreadClosed(_)";
    "ServerNotification::ThreadReverted(_)";
    "ServerNotification::ThreadStatusChanged(status)";
    "ServerNotification::ThreadNameUpdated(name)";
    "ServerNotification::ThreadSettingsUpdated(settings)";
    "ServerNotification::ThreadSectionChanged(_)";
    "Ok(Some(pinned_threads))";
    "Ok(None)";
    "Err(error)";
    "Ok(mut response)";
    "ThreadItemPayload::AgentMessage { text, .. }";
  ]
  let app_events_in_order = [
    "AgentsOverviewThreadsLoaded";
  ]
  let wording = [
    "failed to list pinned agent threads";
    "failed to read agent thread";
  ]
  let dispatch_index p = index_of p match_arms_in_order
  let handles_app_event e = List.mem e app_events_in_order
  let enum_variants n = lookup n enums
  let struct_fields n = lookup n structs
  let constant n = lookup n constants
end

(* ---- app/working_directory.rs (865 upstream lines) ---- *)
(* Local directory transitions and managed worktrees with fresh or pr *)
(* eserved conversation history. Managed transitions and widget attac *)
(* hment run separately at the top of the event loop. *)
module App_working_directory = struct
  let upstream_lines = 865
  let constants : (string * string) list = []
  let enums = [
    ("DestinationConfig", [
       "Load"; "Prepared";
     ]);
  ]
  let structs = [
    ("ManagedWorktreeAttach", [
       "started: AppServerStartedThread"; "config: Box<Config>"; "local_settings: crate::local_settings::LocalSettings"; "keymap: RuntimeKeymap";
       "cwd: AbsolutePathBuf"; "name_error: Option<String>"; "selected_profile: Option<PermissionProfileSelection>"; "worktree_choices: Option<StartupLaunchChoices>";
     ]);
    ("PendingWorkingDirectoryChange", [
       "source_thread_id: ThreadId"; "source_cwd: AbsolutePathBuf"; "destination: AbsolutePathBuf";
     ]);
  ]
  let functions_in_order = [
    "finish_working_directory_change"; "working_directory_error"; "switch_to_managed_worktree";
    "change_working_directory"; "change_working_directory_with_managed"; "attach_working_directory";
    "review_folder_hooks_after_attach";
  ]
  let match_arms_in_order = [
    "DestinationConfig::Prepared(config)";
    "DestinationConfig::Load";
    "Ok(config)";
    "Err(err)";
    "Ok(settings)";
    "Err(_)";
    "Ok(Some(defaults))";
    "Ok(None)";
    "Err(error)";
    "Some(settings)";
    "None";
    "Ok(keymap)";
    "Ok(choices)";
    "Ok(_)";
    "Ok(value)";
    "Err(e)";
    "Ok(())";
  ]
  let app_events_in_order : string list = []
  let wording = [
    "Changing directories requires an idle primary session without queued input.";
    "Changing directories is not supported for remote workspaces or remote execution environments.";
    "This task cannot be safely replaced.";
    "Wait for permissions to update before changing directories.";
    "Changing directories with a named profile is not supported.";
    "Changing directories with an unconfirmed named profile is not supported.";
    "MCP inventory is still loading.";
    "Cannot change: another agent is running.";
    "Conversation history is not saved.";
    "Cannot load {cwd:?}: {err}";
    "Cannot read defaults: {error:#}";
    "Permission profile has different settings.";
    "Permission profile cannot be preserved by /cd.";
    "Cannot check agent status.";
    "Cannot change: a task is running.";
    "Cannot check task status: {error}";
    "Failed to change: {e}";
    "Requested directory or permissions not applied.";
    "Cannot register managed worktree ownership: {error}";
    "Failed to name the worktree session: {error}";
    "Cannot change directories: {error}";
    "failed to unsubscribe tracked thread {tracked_id}: {error}";
    "failed to clear ambient pet image";
    "Could not restore session: {error}";
    "Working directory changed to: {}";
  ]
  let dispatch_index p = index_of p match_arms_in_order
  let handles_app_event e = List.mem e app_events_in_order
  let enum_variants n = lookup n enums
  let struct_fields n = lookup n structs
  let constant n = lookup n constants
end

(* ---- app/agents_overview_discovery.rs (807 upstream lines) ---- *)
(* Demand-driven history discovery. Each source retains its cursor an *)
(* d unshown rows. Cloud refresh walks the displayed history independ *)
(* ently of Show more. Each new query scans the active backend from t *)
(* he start with its own paging cursor. *)
module App_agents_overview_discovery = struct
  let upstream_lines = 807
  let constants = [
    ("PAGE_SIZE", "10");
    ("NO_STATE_DB", "\"state DB unavailable for section-ordered thread listing\"");
  ]
  let enums = [
    ("HistorySort", [
       "Relevance"; "Created"; "Updated";
     ]);
    ("TitleMatch", [
       "Exact"; "Prefix"; "Contains"; "Other";
     ]);
  ]
  let structs = [
    ("FirstPage", [
       "newest: i64"; "oldest: i64"; "continuation: Option<(String, String)>";
     ]);
    ("SourcePage", [
       "cursor: Option<String>"; "rows: VecDeque<(Thread, bool)>"; "first_page: Option<FirstPage>"; "exhausted: bool";
       "sort_key: ThreadSortKey"; "page_size: u32"; "archived: bool";
     ]);
    ("AgentsOverviewDiscovery", [
       "sources: [SourcePage; 2]"; "cloud_frontier: Option<(i64, String)>"; "cloud_refresh: Option<SourcePage>"; "listed_startup: Option<ThreadId>";
       "listed_local_tasks: Vec<ThreadId>"; "fresh_cloud_page_ids: Vec<ThreadId>"; "unavailable_cloud_pins: Vec<ThreadId>";
     ]);
    ("HistoryCursor", [
       "discovery: AgentsOverviewDiscovery"; "include_archived: bool"; "archived: bool"; "pins: Option<Vec<ThreadId>>";
       "refresh_pins: bool";
     ]);
    ("HistorySearch", [
       "starts: crate::reactive::Resources<(BackendId, HistorySort, usize, b"; "deeper_scan: Option<tokio::time::Instant>"; "id: Uuid"; "scan_id: Uuid";
       "retained: HashSet<ThreadId>"; "initial_selection: Option<ThreadId>"; "cursor: HistoryCursor"; "archive_changes: HashSet<ThreadId>";
       "changed_receipts: HashSet<ThreadId>"; "target: usize"; "loading: bool"; "failed: bool";
       "task: Option<AbortOnDropHandle<()>>";
     ]);
  ]
  let functions_in_order = [
    "listed_threads"; "list_pinned_threads"; "is_visible_in_agents_overview";
    "is_overview_root"; "supports_pinning"; "default";
    "has_more"; "next_batch"; "has_cloud_refresh_pending";
    "restart_cloud_refresh"; "next_overview_page"; "fill";
    "order_key"; "label"; "sort_key";
    "timestamp"; "invalidate_backend"; "matches_query";
    "invalidate_search_starts"; "search_agents_overview"; "apply_agents_overview_search_page";
  ]
  let match_arms_in_order = [
    "Ok(page)";
    "&& source.message.ends_with(NO_STATE_DB))";
    "Err(error)";
    "Some(sort)";
    "None";
    "&& source.message.contains(\"recency_at\")";
    "ThreadSortKey::RecencyAt";
    "ThreadSortKey::UpdatedAt | ThreadSortKey::SectionPosition";
    "ThreadSortKey::CreatedAt";
    "Self::Relevance";
    "Self::Created";
    "Self::Updated";
    "Self::Relevance | Self::Updated";
    "Ok(pins)";
    "Some(owner)";
    "Ok(batch)";
    "Err(_)";
  ]
  let app_events_in_order = [
    "AgentsOverviewSearchPage";
  ]
  let wording = [
    "state DB unavailable for section-ordered thread listing";
    "Pinned history returned a repeated cursor";
    "failed to list more agent threads";
    "Relevance";
    "Created";
    "Updated";
    "failed to list archived pins";
  ]
  let dispatch_index p = index_of p match_arms_in_order
  let handles_app_event e = List.mem e app_events_in_order
  let enum_variants n = lookup n enums
  let struct_fields n = lookup n structs
  let constant n = lookup n constants
end

(* ---- app/resize_reflow.rs (770 upstream lines) ---- *)
(* Connects terminal resize events to source-backed transcript scroll *)
(* back rebuilds.  The app stores conversation history as `HistoryCel *)
(* l`s, but it also writes finalized history into terminal scrollback *)
(*  for the normal chat view. When the terminal width changes, this m *)
(* odule uses the stored cells as sourc *)
module App_resize_reflow = struct
  let upstream_lines = 770
  let constants : (string * string) list = []
  let enums : (string * string list) list = []
  let structs = [
    ("ReflowCellDisplay", [
       "lines: Vec<HyperlinkLine>"; "is_stream_continuation: bool";
     ]);
    ("ReflowRenderResult", [
       "lines: Vec<HyperlinkLine>";
     ]);
  ]
  let functions_in_order = [
    "from"; "trailing_run_start"; "reset_history_emission_state";
    "display_lines_for_history_insert"; "insert_history_cell_lines"; "insert_rendered_history_lines";
    "begin_initial_history_replay_buffer"; "begin_thread_switch_history_replay_buffer"; "finish_initial_history_replay_buffer";
    "insert_history_cell_lines_with_initial_replay_buffer"; "history_line_wrap_policy"; "buffer_initial_history_replay_display_lines";
    "schedule_resize_reflow"; "resize_reflow_max_rows"; "update_visible_history_rows";
    "maybe_finish_stream_reflow"; "schedule_immediate_resize_reflow"; "finish_required_stream_reflow";
    "handle_draw_size_change"; "maybe_clear_resize_reflow_without_terminal"; "handle_draw_pre_render";
    "maybe_run_resize_reflow"; "reflow_transcript_now"; "scrollback_history_needs_top_up";
    "request_scrollback_history_top_up"; "rebuild_transcript_after_backtrack"; "discard_scrollback_render_work";
    "render_transcript_lines_for_reflow"; "prepend_scrollback_history_notice"; "prepend_transcript_hint";
    "should_mark_reflow_as_stream_time";
  ]
  let match_arms_in_order : string list = []
  let app_events_in_order = [
    "RequestOlderScrollbackHistory";
  ]
  let wording = [
    "refilling underfilled terminal scrollback from paginated history";
    "Earlier messages are available — press {} to view the full transcript";
  ]
  let dispatch_index p = index_of p match_arms_in_order
  let handles_app_event e = List.mem e app_events_in_order
  let enum_variants n = lookup n enums
  let struct_fields n = lookup n structs
  let constant n = lookup n constants
end

(* ---- app/agents_overview_actions.rs (754 upstream lines) ---- *)
(* Server RPCs own lifecycle outcomes; cache cleanup follows the back *)
(* end's removal scope. Archives finish in the background. Deletes de *)
(* fer task notifications in a modal. Removing the current root leave *)
(* s an unattached dashboard unless a Dot is open. *)
module App_agents_overview_actions = struct
  let upstream_lines = 754
  let constants = [
    ("ACTION_VIEW_ID", "\"agents-overview-action\"");
    ("ARCHIVE_SIGN_IN_ERROR", "\"Could not verify Cloud sign-in. Sign in again and reopen Codex.\"");
  ]
  let enums : (string * string list) list = []
  let structs : (string * string list) list = []
  let functions_in_order = [
    "render"; "desired_height"; "run_lifecycle_modal";
    "overview_archive_session"; "complete_agents_overview_pin"; "refresh_after_overview_action";
    "confirm_agents_overview_action"; "known_thread_subtree"; "finish_overview_removal";
  ]
  let match_arms_in_order = [
    "tui::TuiEvent::Key(key) if dashboard_active";
    "tui::TuiEvent::Paste(text) if dashboard_active";
    "Ok(target)";
    "Err(PinError::SignIn)";
    "Err(PinError::DeviceCleanup)";
    "Err(PinError::Failed(error))";
    ".is_some_and(|owner| self.backend_registry.is_cloud(owner))";
    "AgentsOverviewAction::Archive";
    "AgentsOverviewAction::Delete";
  ]
  let app_events_in_order = [
    "AgentsOverviewPinToggled"; "RunAgentsOverviewAction"; "ResetRemovedVoice";
    "ArchivePrimaryChecked";
  ]
  let wording = [
    "Could not verify Cloud sign-in. Sign in again and reopen Codex.";
    "Reconnect to this task before archiving it.";
    "Reconnect to this task before changing its pin.";
    "Unpinned in Cloud";
    "Still pinned on this device. Unpin again to remove the device pin.";
    "Failed to {} task: {error}";
    "Untitled task";
    "Archive “{name}”?";
    "Archive task";
    "Archive task and child agents";
    "Permanently delete “{name}”?";
    "This stops running work and permanently deletes this task, its child agents, and its saved side chats.";
    "Permanently delete task and history";
    "Cancel";
    "No valid response from the server.";
    "no rollout found for thread id {thread_id}";
    "No saved history for this task.";
    "Close this task or its agents in the other session.";
    "Could not archive task {error}";
    "Could not {verb} task";
    "Work may have stopped. Resume the task to continue, or retry the action.";
    "Back to agents";
  ]
  let dispatch_index p = index_of p match_arms_in_order
  let handles_app_event e = List.mem e app_events_in_order
  let enum_variants n = lookup n enums
  let struct_fields n = lookup n structs
  let constant n = lookup n constants
end

(* ---- app/history_pagination.rs (703 upstream lines) ---- *)
(* Load bounded history pages into the transcript before updating its *)
(*  owned or inline viewport. *)
module App_history_pagination = struct
  let upstream_lines = 703
  let constants = [
    ("SCROLLBACK_REFILL_MAX_WAIT", "Duration::from_secs(5)");
  ]
  let enums : (string * string list) list = []
  let structs : (string * string list) list = []
  let functions_in_order = [
    "refill_after_draw"; "request_older_history_page"; "load_older_history_page";
    "resume_visible_history"; "resume_parked_history"; "handle_older_history_page";
    "fail_older_history_page"; "project_older_history_cells"; "insert_recovered_history_cell";
    "insert_transcript_hint"; "finish_owned_history_page"; "finish_inline_history_page";
    "generated_image"; "split_image_insertion"; "hidden_review_item_ids";
    "merge_older_turns";
  ]
  let match_arms_in_order = [
    "ThreadItemPayload::EnteredReviewMode { .. }";
    "ThreadItemPayload::ExitedReviewMode { .. }";
  ]
  let app_events_in_order = [
    "OlderThreadHistoryLoaded";
  ]
  let wording = [
    "loading older transcript history page";
    "history request timed out";
    "Projection needs the thread context and whether its split turn has a rendered end.";
  ]
  let dispatch_index p = index_of p match_arms_in_order
  let handles_app_event e = List.mem e app_events_in_order
  let enum_variants n = lookup n enums
  let struct_fields n = lookup n structs
  let constant n = lookup n constants
end

(* ---- app/side_pane.rs (677 upstream lines) ---- *)
(* Lay out paired conversations and handle pointer resizing for both  *)
(* workspace dividers. *)
module App_side_pane = struct
  let upstream_lines = 677
  let constants = [
    ("GAP", "1");
    ("MIN_SPLIT_WIDTH", "100");
    ("RESIZE_HINT", "\"Resize · ←/h →/l · Shift+←/→ 10 cols · Enter/Esc done\"");
  ]
  let enums = [
    ("ResizeTarget", [
       "Sidebar"; "CommandCenter";
     ]);
  ]
  let structs = [
    ("PaneResize", [
       "parent: Option<ThreadId>"; "preview_width: Option<u16>";
     ]);
    ("DividerDrag", [
       "target: ResizeTarget"; "screen: Rect"; "press: u16"; "initial_width: u16";
       "width: u16"; "guide_only: bool";
     ]);
    ("SidePaneLayout", [
       "focused: Rect"; "passive_thread: ThreadId"; "passive: Rect"; "divider: u16";
       "tab_strip: Rect";
     ]);
  ]
  let functions_in_order = [
    "is_live_preview"; "is_center"; "center_preview";
    "matches_sidebar"; "valid"; "width_at";
    "width_percent"; "sidebar_width"; "preferred_width";
    "layout"; "visible_split"; "split_layout";
    "pair_layout"; "tab_and_body"; "sidebar_areas";
    "sidebar_resize_target"; "begin_pane_resize"; "handle_pane_resize";
    "set_focused_pane_width"; "can_resize_sidebar"; "divider_is_settled";
    "can_nudge_side_width"; "nudge_side_width"; "save_sidebar_width";
    "finish_divider_drag"; "handle_divider_event"; "composer_height_limit";
    "paint_companion"; "paint_divider";
  ]
  let match_arms_in_order = [
    "ResizeTarget::CommandCenter";
    "ResizeTarget::Sidebar { .. }";
    "SidebarLayout::Chat(panes)";
    "SidebarLayout::Panel { .. }";
    "(Some(width), _, _)";
    "(None, Some(width), _)";
    "TuiEvent::Resize(size)";
    "(KeyCode::Left | KeyCode::Char('h'), KeyModifiers::NONE)";
    "(KeyCode::Right | KeyCode::Char('l'), KeyModifiers::NONE)";
    "(KeyCode::Left, KeyModifiers::SHIFT)";
    "(KeyCode::Right, KeyModifiers::SHIFT)";
    "TuiEvent::FocusGained";
    "| TuiEvent::Mouse(_)";
  ]
  let app_events_in_order : string list = []
  let key_codes_in_order = [
    "Left"; "Char"; "Right"; "Enter";
    "Esc";
  ]
  let wording = [
    "Resize · ←/h →/l · Shift+←/→ 10 cols · Enter/Esc done";
    "Could not save sidebar width: {err}";
  ]
  let dispatch_index p = index_of p match_arms_in_order
  let handles_app_event e = List.mem e app_events_in_order
  let enum_variants n = lookup n enums
  let struct_fields n = lookup n structs
  let constant n = lookup n constants
end

(* ---- app/recap.rs (658 upstream lines) ---- *)
(* Schedules and generates bounded recaps through the existing tempor *)
(* ary request path. The TUI opt-out suppresses automatic scheduling  *)
(* and requests, but not manual `/recap`. *)
module App_recap = struct
  let upstream_lines = 658
  let constants = [
    ("MIN_COMPLETED_TURNS", "3");
    ("MIN_TURNS_BETWEEN_RECAPS", "2");
    ("RECAP_DELAY", "Duration::from_secs( 30 * 60)");
    ("RECAP_MAX_CHARS", "700");
    ("RECAP_NEXT_MAX_CHARS", "200");
    ("RECAP_RETRY_DELAY", "Duration::from_secs( 30)");
    ("MANUAL_RECAP_FAILURE_MESSAGE", "\"Could not generate a recap. Please try again.\"");
    ("MANUAL_RECAP_IN_PROGRESS_MESSAGE", "\"A recap is already being generated.\"");
    ("MANUAL_RECAP_EMPTY_HISTORY_MESSAGE", "\"There is no conversation history to recap.\"");
    ("CLOUD_RECAP_UNAVAILABLE_MESSAGE", "\"Conversation recaps are not available for cloud conversations.\"");
    ("RECAP_PROMPT_MAX_BYTES", "RecapPrompt::MAX_BYTES");
  ]
  let enums : (string * string list) list = []
  let structs = [
    ("GeneratedRecap", [
       "summary: String"; "next_action: Option<String>";
     ]);
    ("RecapRequest", [
       "thread_id: ThreadId"; "request_id: Uuid"; "trigger: RecapTrigger"; "completed_turn_count: usize";
       "turn_revision: usize";
     ]);
    ("RecapProgress", [
       "completed_turns: usize"; "last_recapped_turn_count: Option<usize>";
     ]);
    ("RecapState", [
       "unfocused_since: Option<Instant>"; "last_turn_finished_at: Option<Instant>"; "completed_turns: usize"; "last_recapped_turn_count: Option<usize>";
       "turn_revision: usize"; "scheduled_check: Option<JoinHandle<()>>"; "retry_revision: Option<usize>"; "in_flight_request_id: Option<Uuid>";
       "in_flight_trigger: Option<RecapTrigger>"; "in_flight_thread_id: Option<ThreadId>"; "in_flight_request: Option<JoinHandle<()>>";
     ]);
  ]
  let functions_in_order = [
    "recap_prompt"; "recap_output_schema"; "parse_recap";
    "recap_trigger_enabled"; "schedule_recap_check"; "clear_recap_request";
    "retry_or_report_recap_failure"; "request_recap"; "handle_recap_started";
    "recap_is_current"; "handle_generated_recap"; "from_turns";
    "merge"; "prepare_for_selection"; "schedule_check";
    "has_in_flight_request"; "clear_in_flight_request"; "seed_from_turns";
    "seed_from_progress"; "progress"; "reset_for_new_thread";
    "note_focus_lost"; "note_focus_gained"; "note_turn_finished";
    "schedule_retry"; "should_generate"; "mark_recapped";
    "next_check_deadline"; "drop";
  ]
  let match_arms_in_order = [
    "RecapTrigger::Automatic";
    "RecapTrigger::Manual";
    "Ok(temporary_thread_id)";
    "Err(error)";
    "Ok(response)";
  ]
  let app_events_in_order = [
    "RecapStarted"; "RecapGenerated"; "CheckRecap";
  ]
  let wording = [
    "Could not generate a recap. Please try again.";
    "A recap is already being generated.";
    "There is no conversation history to recap.";
    "Conversation recaps are not available for cloud conversations.";
    "Option::deserialize";
    "minLength";
    "maxLength";
    "additionalProperties";
    "There are no completed turns to recap yet.";
    "failed to start thread recap request";
    "thread recap request returned an invalid thread ID";
    "generated thread recap was invalid";
    "failed to generate thread recap";
  ]
  let dispatch_index p = index_of p match_arms_in_order
  let handles_app_event e = List.mem e app_events_in_order
  let enum_variants n = lookup n enums
  let struct_fields n = lookup n structs
  let constant n = lookup n constants
end

(* ---- app/dots/sync.rs (657 upstream lines) ---- *)
(* Serialize room history reads. Socket checkpoints and unfinished re *)
(* ads survive parking together. *)
module App_dots_sync = struct
  let upstream_lines = 657
  let constants = [
    ("CONNECTED_REFRESH_INTERVAL", "Duration::from_secs(60)");
    ("ANNOUNCEMENT_TTL", "Duration::from_secs(180)");
  ]
  let enums = [
    ("Read", [
       "Snapshot"; "After"; "Before";
     ]);
  ]
  let structs = [
    ("RoomSync", [
       "poll: Option<AbortOnDropHandle<()>>"; "activity: Option<crate::dot::live::Activity>"; "read: Option<Receipt>"; "offsets: Offsets";
       "viewer_read: Option<DateTime<Utc>>"; "observed: Option<String>"; "observed_reviews: Vec<String>"; "read_task: Option<AbortOnDropHandle<()>>";
       "subscribed: bool"; "snapshot: bool"; "tail: bool"; "live_since_read: bool";
       "after: Option<String>"; "announced: HashMap<String, (DateTime<Utc>, Instant)>"; "refresh_older_page: bool"; "acknowledged_reactions: HashMap<String, Option<String>>";
       "last_snapshot: Option<Instant>"; "targets: HashSet<String>"; "deferred: HashSet<String>"; "before: HashMap<String, String>";
       "visible_target: Option<String>"; "targeted_reads: u8"; "pending: Option<(Read, AbortOnDropHandle<()>)>"; "retry: bool";
       "typing: crate::dot::typing::State"; "heartbeat: Option<AbortOnDropHandle<()>>"; "last_edit: Option<Instant>"; "last_ack: Option<Instant>";
     ]);
  ]
  let functions_in_order = [
    "reply_counts_known"; "request_snapshot"; "refresh_message";
    "retry"; "restart"; "refresh_after_paging";
    "blur"; "observe_tail"; "last_visible_message";
    "apply_receipt"; "start_read"; "observe_dot_input";
    "dot_draft_edited"; "acknowledge_visible_dot"; "dot_live_batch";
    "finish_dot_snapshot"; "dot_page_updated";
  ]
  let match_arms_in_order = [
    "Some(after)";
    "None";
    "Some(cursor)";
    "Read::Snapshot { .. }";
    "Read::After(after)";
    "Read::Before { anchor, .. }";
    "TuiEvent::FocusGained | TuiEvent::Paste(_)";
    "TuiEvent::Key(key)";
    "TuiEvent::Mouse(mouse)";
    "Some(Overlay::Transcript(overlay))";
    "None if tui.is_owned_screen()";
    "Update::Subscribed { gap }";
    "Update::Disconnected";
    "Update::Refresh";
    "Update::Changed(message)";
    "Update::Added(message)";
    "Update::Receipt(receipt)";
    "Update::ViewerRead(at)";
    "Update::Activity(activity)";
    "Update::Typing(heartbeat)";
    "Some((Read::Snapshot { targets }, _task))";
    "Ok(snapshot)";
    "Err(_)";
    "Read::After(anchor)";
    "Ok(page)";
    "Read::Before { targets, anchor }";
  ]
  let app_events_in_order = [
    "Dot";
  ]
  let wording : string list = []
  let dispatch_index p = index_of p match_arms_in_order
  let handles_app_event e = List.mem e app_events_in_order
  let enum_variants n = lookup n enums
  let struct_fields n = lookup n structs
  let constant n = lookup n constants
end

(* ---- app/side_focus.rs (656 upstream lines) ---- *)
(* Composer and side-conversation focus shortcuts. *)
module App_side_focus = struct
  let upstream_lines = 656
  let constants : (string * string) list = []
  let enums : (string * string list) list = []
  let structs : (string * string list) list = []
  let functions_in_order = [
    "hovered_sidebar_target"; "sidebar_chooser_available"; "open_sidebar_tabs";
    "refresh_saved_chats"; "discover_saved_chats"; "activate_sidebar_tab";
    "close_sidebar_tab"; "step_sidebar_tab"; "handle_side_focus_key";
    "chord_completion_inserts_text"; "focus_main_composer"; "focus_current_parent_view";
    "focus_parent_after_switch"; "focus_returned_parent_composer"; "clear_transcript_interaction";
  ]
  let match_arms_in_order = [
    "SidebarTab::Chat(id)";
    "SidebarTab::Document(_) | SidebarTab::Subagents";
    "SidebarTab::Document(id)";
    "SidebarTab::Subagents";
    "SidebarTab::Chat(_)";
    "SidebarContent::Document(id)";
  ]
  let app_events_in_order = [
    "SavedSideChatsLoaded";
  ]
  let key_codes_in_order = [
    "Backspace"; "Esc"; "Left"; "Right";
    "Char";
  ]
  let wording : string list = []
  let dispatch_index p = index_of p match_arms_in_order
  let handles_app_event e = List.mem e app_events_in_order
  let enum_variants n = lookup n enums
  let struct_fields n = lookup n structs
  let constant n = lookup n constants
end

(* ---- app/pending_interactive_replay.rs (647 upstream lines) ---- *)
(* Tracks unresolved interactive requests in the thread replay buffer *)
(* . *)
module App_pending_interactive_replay = struct
  let upstream_lines = 647
  let constants : (string * string) list = []
  let enums = [
    ("PendingInteractiveRequest", [
       "ExecApproval"; "PatchApproval"; "Elicitation"; "RequestPermissions";
       "RequestUserInput";
     ]);
  ]
  let structs = [
    ("PendingInteractiveReplayState", [
       "requests: Vec<(AppServerRequestId, PendingInteractiveRequest)>";
     ]);
  ]
  let functions_in_order = [
    "from_server_request"; "turn_id"; "op_can_change_state";
    "note_outbound_op"; "note_server_request"; "note_server_notification";
    "forget_turn"; "note_evicted_server_request"; "should_replay_snapshot_request";
    "has_pending_thread_approvals"; "has_pending_thread_user_input";
  ]
  let match_arms_in_order = [
    "ServerRequest::CommandExecutionRequestApproval { params, .. }";
    "ServerRequest::FileChangeRequestApproval { params, .. }";
    "ServerRequest::McpServerElicitationRequest { request_id, params }";
    "ServerRequest::PermissionsRequestApproval { request_id, params }";
    "ServerRequest::ToolRequestUserInput { request_id, params }";
    "| Self::RequestUserInput { turn_id, .. }";
    "Self::Elicitation { .. }";
    "ServerNotification::ItemStarted(notification)";
    "ServerNotification::TurnCompleted(event)";
    "ServerNotification::ServerRequestResolved(notification)";
    "ServerNotification::ThreadClosed(_)";
  ]
  let app_events_in_order : string list = []
  let wording : string list = []
  let dispatch_index p = index_of p match_arms_in_order
  let handles_app_event e = List.mem e app_events_in_order
  let enum_variants n = lookup n enums
  let struct_fields n = lookup n structs
  let constant n = lookup n constants
end

(* ---- app/agent_navigation.rs (642 upstream lines) ---- *)
(* Multi-agent picker navigation and labeling state for the TUI app.  *)
(*  This module exists to keep the pure parts of multi-agent navigati *)
(* on out of [`crate::app::App`]. It owns the stable spawn-order cach *)
(* e used by the `/subagents` picker, keyboard next/previous navigati *)
(* on, and the contextual footer label  *)
module App_agent_navigation = struct
  let upstream_lines = 642
  let constants : (string * string) list = []
  let enums = [
    ("AgentNavigationDirection", [
       "Previous"; "Next";
     ]);
    ("AgentPickerThreadVisibility", [
       "Visible"; "Hidden";
     ]);
  ]
  let structs = [
    ("AgentNavigationState", [
       "threads: HashMap<ThreadId, AgentPickerThreadEntry>"; "order: Vec<ThreadId>"; "stopped_threads: HashSet<ThreadId>"; "parent_owned_threads: HashSet<ThreadId>";
       "picker_excluded_threads: HashSet<ThreadId>"; "pending_approvals: HashSet<ThreadId>"; "picker_row_ids: Vec<ThreadId>"; "picker_refresh: Option<AgentPickerRefreshState>";
       "needs_discovery: bool"; "backfilled: bool";
     ]);
    ("AgentPickerRefreshState", [
       "root: ThreadId"; "request_id: Uuid"; "visibility_changed_threads: HashSet<ThreadId>"; "follow_up_requested: bool";
     ]);
  ]
  let functions_in_order = [
    "for_notification"; "begin_visit"; "begin_picker_refresh";
    "queue_picker_refresh"; "finish_picker_refresh"; "get";
    "is_parent_owned"; "mark_parent_owned"; "is_empty";
    "upsert"; "record_sub_agent_activity"; "mark_running";
    "mark_stopped"; "set_running"; "set_agent_path";
    "mark_closed"; "clear"; "remove";
    "has_child_thread"; "ordered_threads"; "visible_threads";
    "pending_approval_threads"; "set_picker_thread_visibility"; "prune_untracked_picker_exclusions";
    "ordered_path_backed_subagent_threads"; "tracked_thread_ids"; "adjacent_thread_id";
    "active_agent_label"; "picker_subtitle"; "ordered_thread_ids";
  ]
  let match_arms_in_order = [
    "ServerNotification::ThreadArchived(_)";
    "ServerNotification::ThreadUnarchived(_)";
    "AgentPickerThreadVisibility::Visible";
    "AgentPickerThreadVisibility::Hidden";
    "AgentNavigationDirection::Next";
    "AgentNavigationDirection::Previous";
  ]
  let app_events_in_order : string list = []
  let wording = [
    "Select an agent to watch. {} previous, {} next.";
  ]
  let dispatch_index p = index_of p match_arms_in_order
  let handles_app_event e = List.mem e app_events_in_order
  let enum_variants n = lookup n enums
  let struct_fields n = lookup n structs
  let constant n = lookup n constants
end

(* ---- app/cloud_rows.rs (634 upstream lines) ---- *)
(* Maintain read-only Cloud subscriptions for tasks revealed in Comma *)
(* nd Center. *)
module App_cloud_rows = struct
  let upstream_lines = 634
  let constants = [
    ("MAX_SUBSCRIBED_THREADS", "128");
    ("CONCURRENT_PRELOADS", "32");
    ("BATCH", "8");
  ]
  let enums = [
    ("Progress", [
       "Prepared"; "Loaded"; "Committed"; "Selected";
     ]);
  ]
  let structs = [
    ("CloudRows", [
       "switching: std::sync::Weak<()>"; "login: Arc<()>"; "owner: Option<BackendId>"; "login_revoked: CancellationToken";
       "manual: HashSet<ThreadKey>"; "wanted: Vec<ThreadKey>"; "reserved: HashSet<ThreadKey>"; "capacity_check: Option<ThreadKey>";
       "handle: Option<CloudRequestHandle>"; "rows: HashMap<ThreadKey, Row>"; "bootstrap: Arc<OnceCell<AppServerBootstrap>>"; "opens: OrderedStarts";
     ]);
    ("Row", [
       "work: Option<Task<Result<Progress>>>"; "cache: Option<Box<Cached>>"; "preview: Option<Box<super::cloud_open::CloudOpen>>"; "listed_name: Option<String>";
       "rename: Option<Option<String>>"; "selection: Option<selection::Admission>"; "retry: Duration"; "retry_at: Option<Instant>";
     ]);
    ("Cached", [
       "store: ThreadEventStore"; "metadata: AttachmentMetadata"; "blocks_direct_input: bool";
     ]);
  ]
  let functions_in_order = [
    "cancel_selection"; "retry"; "manages";
    "sign_in_required"; "login_revocation"; "require_sign_in";
    "check_access"; "contains"; "preparing";
    "needs_preview"; "preview"; "clear_previews";
    "reset"; "next"; "cancel_cloud_selection";
    "cancel_archived_cloud_send"; "check_cloud_access"; "observe_cloud_row";
    "cloud_settings"; "eligible_cloud_row"; "update_cloud_rows";
    "finish_cloud_row";
  ]
  let match_arms_in_order = [
    "AppServerEvent::Disconnected { .. } | AppServerEvent::Lagged { .. }";
    "AppServerEvent::ThreadStreamDisconnected(error)";
    "| AppServerEvent::CloudInventoryChanged(Some(n))";
    "ServerNotification::ThreadNameUpdated(n)";
    "ServerNotification::ThreadClosed(_)";
    "| ServerNotification::ThreadAttachmentUpdated(_)";
    "Ok(Progress::Loaded(ids))";
    "Ok(Progress::Prepared(cache, scoped))";
    "Ok(Progress::Selected) if editing && selecting";
    "Ok(Progress::Selected | Progress::Committed)";
    "Err(err) if crate::session_start::is_archived_session_error(&err, id)";
    "Err(err)";
  ]
  let app_events_in_order : string list = []
  let wording = [
    "Cloud sign-in changed. Sign in again and reopen Codex.";
    "Cloud connection changed. Reopen Codex to continue.";
    "Cloud attachment changed";
    "failed to prepare visible Cloud thread";
  ]
  let dispatch_index p = index_of p match_arms_in_order
  let handles_app_event e = List.mem e app_events_in_order
  let enum_variants n = lookup n enums
  let struct_fields n = lookup n structs
  let constant n = lookup n constants
end

(* ---- app/thread_title.rs (624 upstream lines) ---- *)
(* Structured-output schema and normalization for generated TUI threa *)
(* d titles.  Automatic titles use the first prompt as a fallback. Cl *)
(* oud reads it from saved history. A saved side chat may also replac *)
(* e the name it inherited at fork. Editable suggestions use two rece *)
(* nt exchanges and the current name. M *)
module App_thread_title = struct
  let upstream_lines = 624
  let constants = [
    ("THREAD_TITLE_MAX_CHARS", "36");
    ("THREAD_TITLE_MODEL", "\"gpt-5.6-luna\"");
    ("TITLE_INPUT_MAX_CHARS", "2_000");
    ("MAX_CHARS", "60");
  ]
  let enums : (string * string list) list = []
  let structs = [
    ("GeneratedThreadTitle", [
       "title: String";
     ]);
    ("Exchange", [
       "id: Option<&'a str>"; "user: Option<String>"; "answer: Option<&'a str>"; "legacy_answer: Option<&'a str>";
     ]);
  ]
  let functions_in_order = [
    "finish_thread_title_generation"; "cancel_thread_title_generation"; "generate_thread_title";
    "on_thread_title_started"; "suggest_thread_name"; "first_cloud_prompt";
    "thread_title_output_schema"; "fallback_thread_title"; "title_excerpt";
    "thread_title_instructions"; "thread_title_prompt"; "user_message_text";
    "rename_suggestion_prompt"; "parse_thread_title";
  ]
  let match_arms_in_order = [
    "Some(text)";
    "None";
    "ThreadTitleDestination::Automatic";
    "ThreadTitleDestination::RenameSuggestion { .. }";
    "Ok(id)";
    "Err(error)";
    "Event::Text(value) | Event::Code(value)";
    "UserInput::Text { text, .. }";
    "ThreadItemPayload::UserMessage { content, .. }";
  ]
  let app_events_in_order = [
    "GeneratedThreadTitle"; "ThreadTitleStarted";
  ]
  let wording = [
    "shutting down";
    "failed to start title-generation thread";
    "First Cloud prompt unavailable";
    "minLength";
    "maxLength";
    "additionalProperties";
    ": title_excerpt(user_message) });     format!(";
    ": turn.answer.or(turn.legacy_answer).map(title_excerpt),";
    ": previous_title.map(title_excerpt),";
    ": turns,     });     Some(format!(";
  ]
  let dispatch_index p = index_of p match_arms_in_order
  let handles_app_event e = List.mem e app_events_in_order
  let enum_variants n = lookup n enums
  let struct_fields n = lookup n structs
  let constant n = lookup n constants
end

(* ---- app/model_defaults.rs (605 upstream lines) ---- *)
(* Apply session model choices and save defaults for new conversation *)
(* s.  A successful config write can still be overridden. Report that *)
(*  distinction without replacing the active task's explicit selectio *)
(* n with launch-time configuration. *)
module App_model_defaults = struct
  let upstream_lines = 605
  let constants : (string * string) list = []
  let enums = [
    ("ModelSelectionScope", [
       "Session"; "CloudDefault";
     ]);
    ("DefaultSave", [
       "Saved"; "SessionOnly";
     ]);
  ]
  let structs : (string * string list) list = []
  let functions_in_order = [
    "server_provider"; "picker_matches_saved_provider"; "apply_default_model_selection";
    "persist_default_model_selection"; "has_model_flag"; "save_cloud_model_default";
    "select_session_model"; "apply_local_session_model"; "opt_out_edit";
    "persist_model_defaults"; "session_model_confirmation";
  ]
  let match_arms_in_order = [
    "Ok(DefaultSave::SessionOnly)";
    "Ok(DefaultSave::Saved)";
    "Err(err)";
    "Ok(dropped_tier)";
    "Ok(Some(saved))";
    "Ok(None)";
    "Err(reason)";
    "Err(())";
    "Some(tier)";
    "None";
    "result";
  ]
  let app_events_in_order : string list = []
  let wording = [
    "disabledReason";
    "sessionFlags";
    "default model and reasoning effort";
    "Selected model: {model}, Selected effort: {effort_label}";
    "Model changed to {model}";
    "failed to persist model selection";
    "Failed to save default model: {error}";
    "Could not reload your user config.";
    "Local uses a custom provider or endpoint. Kept its saved default.";
    "Check your user config and file permissions.";
    "(ultra this session)";
    "Saved {model}{suffix} as your default{note}.";
    "Your model flag takes priority on /new.";
    "Local settings override it here.";
    "Open the Cloud conversation before choosing a model.";
    "Choose a supported Cloud model and effort at the current speed.";
    "Failed to save the default model. {reason}";
    "{model} does not support {tier} speed. Cleared the pending speed change.";
    "The Cloud account changed. Reopen the conversation before choosing a model.";
    "This cloud conversation does not support changing its model from the TUI.";
    "Model selection requires an app server with thread/settings/update support.";
    "configVersionConflict";
    "Saved {setting}, but a higher-priority configuration layer overrides the saved value.";
    "for this session only";
  ]
  let dispatch_index p = index_of p match_arms_in_order
  let handles_app_event e = List.mem e app_events_in_order
  let enum_variants n = lookup n enums
  let struct_fields n = lookup n structs
  let constant n = lookup n constants
end

(* ---- app/root_view.rs (592 upstream lines) ---- *)
(* Command Center root handoffs for conversations whose original subs *)
(* cription survived navigation. Only the original parked event store *)
(*  can vouch for a root widget's continuity. *)
module App_root_view = struct
  let upstream_lines = 592
  let constants : (string * string) list = []
  let enums : (string * string list) list = []
  let structs = [
    ("RootContext", [
       "settings: BackendSettings"; "parked_at: std::time::Instant"; "feedback_audience: FeedbackAudience";
     ]);
    ("LoadedRoot", [
       "store: Arc<Mutex<ThreadEventStore>>"; "session: ThreadSessionState"; "runtime: RuntimeOverrides";
     ]);
  ]
  let functions_in_order = [
    "root_runtime"; "target"; "forget_parked_root";
    "invalidate_parked_view"; "invalidate_parked_views"; "capture_root_for_navigation";
    "prepare_loaded_root"; "begin_loaded_handoff"; "select_loaded_root";
    "activate_loaded_root"; "observe_parked_child_lifecycle"; "observe_parked_subagent";
    "shares_parked_child"; "update_parked_child";
  ]
  let match_arms_in_order = [
    "Some(ResumeCwdMode::Current)";
    "Some(ResumeCwdMode::Session)";
    "None";
    "AppServerRequestHandle::Cloud(cloud)";
    "Ok(Some(prepared))";
    "Ok(None)";
    "Err(control)";
    "ServerNotification::TurnStarted(_)";
    "ServerNotification::ThreadDeleted(_)";
    "ServerNotification::ThreadClosed(_)";
    "ServerNotification::ThreadStatusChanged(event)";
    "| ServerNotification::ItemCompleted(_)";
  ]
  let app_events_in_order : string list = []
  let wording = [
    "the prepared root owns its retained widget";
    "the rooted view was validated before handoff";
  ]
  let dispatch_index p = index_of p match_arms_in_order
  let handles_app_event e = List.mem e app_events_in_order
  let enum_variants n = lookup n enums
  let struct_fields n = lookup n structs
  let constant n = lookup n constants
end

(* ---- app/thread_goal_actions.rs (592 upstream lines) ---- *)
module App_thread_goal_actions = struct
  let upstream_lines = 592
  let constants = [
    ("PERSISTENT_GOAL_USAGE", "\"Use /goal to enable persistent mode, then send your task.\"");
  ]
  let enums : (string * string list) list = []
  let structs : (string * string list) list = []
  let functions_in_order = [
    "goal_tools_disabled"; "open_thread_goal_menu"; "maybe_prompt_resume_paused_goal_after_resume";
    "open_thread_goal_editor"; "set_thread_goal_draft"; "set_thread_goal_status";
    "clear_thread_goal"; "show_replace_thread_goal_confirmation"; "show_missing_thread_goal";
    "cleanup_materialized_goal_files"; "thread_goal_error_message"; "is_missing_goal_error";
    "is_ephemeral_thread_goal_error"; "should_confirm_before_replacing_goal";
  ]
  let match_arms_in_order = [
    "Ok(response)";
    "Err(err)";
    "Ok(objective)";
    "Some(goal) if should_confirm_before_replacing_goal(goal)";
    "Some(_)";
    "None";
    "Ok(materialized)";
    "Err(_) if confirmed_missing";
    "ThreadGoalStatus::Complete";
    "| ThreadGoalStatus::BudgetLimited";
  ]
  let app_events_in_order = [
    "SetThreadGoalDraft";
  ]
  let wording = [
    "Use /goal to enable persistent mode, then send your task.";
    "Goals need a saved session. This session is temporary.";
    "Run `codex` to start a saved session, or `codex resume` / `/resume` to reopen one.";
    "Could not check whether goals are enabled. Try again.";
    "Goal tools are disabled in this chat. Use /new to start a chat with goals.";
    "No goal is currently set.";
    "failed to read thread goal after resume: {err}";
    "Goal {}";
    "No goal is set. Use `/goal <objective>` to create one.";
    "Goal cleared";
    "No goal to clear";
    "This thread does not currently have a goal.";
    "Replace current goal";
    "Set the new objective and start it now";
    "Cancel";
    "Keep the current goal";
    "Replace goal?";
    "New objective: {}";
    "Create a goal before editing it.";
    "failed to clean up materialized goal files at {output_dir}: {err}";
    "Couldn't update the goal. Use `/goal edit` to check the current objective before retrying.";
    "Failed to {action} thread goal: {err}";
    ": no goal exists";
    "ephemeral thread does not support goals";
    "thread goals require a persisted thread; this thread is ephemeral";
  ]
  let dispatch_index p = index_of p match_arms_in_order
  let handles_app_event e = List.mem e app_events_in_order
  let enum_variants n = lookup n enums
  let struct_fields n = lookup n structs
  let constant n = lookup n constants
end

(* ---- app/thread_views.rs (592 upstream lines) ---- *)
(* The selected conversation's identity and local presentation. The s *)
(* election identifies the visible transcript even while its event ch *)
(* annel is detached. *)
module App_thread_views = struct
  let upstream_lines = 592
  let constants : (string * string) list = []
  let enums = [
    ("ParkedView", [
       "Root"; "Agent";
     ]);
    ("ViewAddress", [
       "Pending"; "Thread";
     ]);
  ]
  let structs = [
    ("ThreadView", [
       "source: Option<Weak<Mutex<ThreadEventStore>>>"; "task_root: Option<ThreadKey>"; "startup_events: VecDeque<super::ThreadBufferedEvent>"; "focus_updates: VecDeque<super::AppEvent>";
       "parked: Option<ParkedView>"; "chat_widget: ChatWidget"; "provider_fallback: Option<crate::app_server_session::ProviderModelFallback>"; "transcript_cells: Vec<Arc<dyn HistoryCell>>";
       "transcript_view: TranscriptView"; "before_replay: Option<TranscriptView>"; "native_history: NativeHistory"; "deferred_history_lines: Vec<HyperlinkLine>";
       "has_emitted_history_lines: bool"; "transcript_reflow: TranscriptReflowState"; "initial_history_replay_buffer: Option<InitialHistoryReplayBuffer>"; "scrollback_has_older_history: bool";
       "commit_animation: Option<tokio::time::Interval>"; "skill_load_warnings: SkillLoadWarningState"; "backtrack: BacktrackState"; "backtrack_render_pending: bool";
       "recap: RecapState";
     ]);
    ("ThreadViews", [
       "selected: ViewAddress"; "views: HashMap<ViewAddress, Box<ThreadView>>"; "linked_child: Weak<ThreadKey>";
     ]);
  ]
  let functions_in_order = [
    "root_thread_id"; "detach"; "retire_subscription";
    "take_reading_for_replay"; "can_park"; "matches_backend_config";
    "matches_account"; "event_store"; "receives_from";
    "new"; "open_warnings"; "sync_warnings";
    "retain_native_history"; "transcript_needs_history"; "scroll_transcript";
    "jump_to_transcript_entry"; "transcript_bookmark"; "begin_transcript_selection";
    "end_transcript_selection"; "tick_transcript_selection"; "key";
    "current_key"; "selected_backend_id"; "bind_pending";
    "current"; "current_mut"; "get";
    "get_mut"; "retire_passive_subscription"; "iter_mut";
    "insert"; "switch"; "remove";
    "owns_parked_view"; "bind_current"; "view_for_thread";
    "view_for_thread_mut"; "invalidate_thread_view"; "retains_current_side";
    "retain_views_for_reset"; "note_thread_stream_gap"; "note_backend_stream_gap";
    "bind_test_backend"; "bind_task_root"; "active_thread_id";
    "current_displayed_thread_id"; "displayed_backend_editors"; "refresh_parked_plugin_inventory";
    "thread_view_key"; "thread_event_source"; "insert_attached_widget";
    "bind_thread_view"; "deref"; "deref_mut";
  ]
  let match_arms_in_order = [
    "Self::Pending(_)";
    "Self::Thread(key)";
    "ViewAddress::Pending(backend_id)";
    "ViewAddress::Thread(key)";
    "ViewAddress::Pending(_)";
    "Some(id)";
    "None";
  ]
  let app_events_in_order : string list = []
  let wording = [
    "the selected key always has a view";
  ]
  let dispatch_index p = index_of p match_arms_in_order
  let handles_app_event e = List.mem e app_events_in_order
  let enum_variants n = lookup n enums
  let struct_fields n = lookup n structs
  let constant n = lookup n constants
end

(* ---- app/startup_prompts.rs (575 upstream lines) ---- *)
(* Startup warnings, model migration prompts, and bootstrap prompt he *)
(* lpers.  These helpers run before or during `App::run` bootstrap. T *)
(* hey translate configuration and model catalog state into one-time  *)
(* TUI prompts or warning cells without owning the main event loop. *)
module App_startup_prompts = struct
  let upstream_lines = 575
  let constants = [
    ("MODEL_AVAILABILITY_NUX_MAX_SHOW_COUNT", "4");
  ]
  let enums : (string * string list) list = []
  let structs = [
    ("SkillLoadWarningKey", [
       "path: PathBuf"; "message: String";
     ]);
    ("SkillLoadWarningState", [
       "active: HashSet<SkillLoadWarningKey>"; "startup_complete: bool";
     ]);
    ("StartupTooltipOverride", [
       "model_slug: String"; "message: String";
     ]);
  ]
  let functions_in_order = [
    "clear"; "newly_active_errors"; "skill_load_warning_messages";
    "project_config_warning"; "emit_system_bwrap_warning"; "model_upgrade_for_migration";
    "should_show_model_migration_prompt"; "migration_prompt_hidden"; "target_preset_for_upgrade";
    "apply_accepted_model_migration"; "select_model_availability_nux"; "prepare_startup_tooltip_override";
    "handle_model_migration_prompt_if_needed"; "normalize_harness_overrides_for_cwd";
  ]
  let match_arms_in_order = [
    "(OPENAI_PROVIDER_ID, \"gpt-5.4\")";
    "(AMAZON_BEDROCK_PROVIDER_ID, \"openai.gpt-5.4\")";
    "(OPENAI_PROVIDER_ID, \"gpt-5.4-mini\")";
    "HIDE_GPT_5_1_CODEX_MAX_MIGRATION_PROMPT_CONFIG";
    "HIDE_GPT5_1_MIGRATION_PROMPT_CONFIG";
    "ModelMigrationOutcome::Accepted";
    "ModelMigrationOutcome::Rejected";
    "ModelMigrationOutcome::Exit";
  ]
  let app_events_in_order = [
    "InsertHistoryCell"; "PersistModelMigrationPromptAcknowledged"; "UpdateModel";
    "UpdateReasoningEffort"; "PersistModelSelection";
  ]
  let wording = [
    "Skipped loading {error_count} skill(s) due to invalid SKILL.md files.";
    "Project-local config, hooks, and exec policies are disabled in the following folders";
    "until the project is trusted, but skills still load.";
    "GPT-5.4";
    "GPT-6 Sol";
    "GPT-5.4 on Amazon Bedrock";
    "GPT-6 Sol on Amazon Bedrock";
    "GPT-5.4 Mini";
    "GPT-6 Luna";
    "no longer offered in Codex";
    "no longer available";
    "failed to persist model availability nux count";
  ]
  let dispatch_index p = index_of p match_arms_in_order
  let handles_app_event e = List.mem e app_events_in_order
  let enum_variants n = lookup n enums
  let struct_fields n = lookup n structs
  let constant n = lookup n constants
end

(* ---- app/agent_center/rows.rs (570 upstream lines) ---- *)
(* Grouped live tasks with shared identity colors and stable title, s *)
(* tatus and age columns. Narrow lists put status and branch on a sec *)
(* ond row. The final cell stays blank inside the full-width selectio *)
(* n highlight. *)
module App_agent_center_rows = struct
  let upstream_lines = 570
  let constants = [
    ("STARTING_STATUS", "\"Starting…\"");
  ]
  let enums : (string * string list) list = []
  let structs = [
    ("TaskListLayout", [
       "area: Rect"; "padding: u16"; "heading: &'static str"; "indices: Vec<usize>";
       "entries: Vec<TaskListRow>"; "selected: usize"; "page: Range<usize>";
     ]);
  ]
  let functions_in_order = [
    "columns"; "layout_task_viewport"; "render_task_spinner";
    "render_center_rows";
  ]
  let match_arms_in_order = [
    "Some((status, updated))";
    "None";
    "TaskListRow::StartingGroup";
    "TaskListRow::Starting | TaskListRow::StartingContext";
    "TaskListRow::Group(index) if self.dot_row(*index).is_some()";
    "TaskListRow::Group(index) | TaskListRow::Task(index)";
    "TaskListRow::Context(index)";
    "Some(branch)";
    "TaskListRow::DotNotice(notice)";
    "TaskListRow::Dot(index)";
    "TaskListRow::Archived";
    "TaskListRow::Gap";
    "TaskListRow::ShowMore";
    "AgentsOverviewGrouping::Status";
    "_ if self.is_pinned(index)";
    "AgentsOverviewGrouping::Project";
    "AgentsOverviewGrouping::Directory";
    "AgentsOverviewGrouping::Model";
  ]
  let app_events_in_order : string list = []
  let wording = [
    "Tasks";
    "Name";
    "Reconnecting…";
    "No matching tasks";
    "Loading tasks…";
    "Could not load tasks";
    "No tasks yet";
    "Opening…";
    "Starting…";
    "Status";
    "Shared with me  {count}";
    "Archived";
    "Searching history…";
    "Show more (retry)";
    "Show more matches";
    "Loading more…";
    "Show more";
    "Pinned";
  ]
  let dispatch_index p = index_of p match_arms_in_order
  let handles_app_event e = List.mem e app_events_in_order
  let enum_variants n = lookup n enums
  let struct_fields n = lookup n structs
  let constant n = lookup n constants
end

(* ---- app/backend_threads.rs (554 upstream lines) ---- *)
(* Retained state for TUI conversations. *)
module App_backend_threads = struct
  let upstream_lines = 554
  let constants : (string * string) list = []
  let enums : (string * string list) list = []
  let structs = [
    ("ParkedSubscription", [
       "store: Arc<Mutex<ThreadEventStore>>"; "invalidated: Option<ThreadKey>";
     ]);
    ("BackendThreads", [
       "overview: agents_overview::OverviewThreads"; "thread_event_channels: HashMap<ThreadId, ThreadEventChannel>"; "input_states: HashMap<ThreadKey, ThreadInputState>"; "parked_stores: HashMap<ThreadKey, ParkedSubscription>";
       "thread_event_listener_tasks: HashMap<ThreadId, JoinHandle<()>>"; "agents: TaskAgents"; "pending_server_profiles: HashMap<ThreadId, PermissionProfileSelection>"; "rename_errors: HashMap<ThreadKey, String>";
       "pending_feedback: HashMap<ThreadKey, Vec<Box<dyn HistoryCell>>>"; "renames: HashMap<ThreadKey, (super::RenameOrigin, crate::reactive::ed"; "side_threads: HashMap<ThreadId, SideThreadState>"; "sidebars: HashMap<Option<ThreadId>, sidebar::SidebarPane>";
       "abandoned_side_threads: HashSet<ThreadId>"; "pending_realtime_speech_replay: HashMap<ThreadId, Vec<(String, ThreadItemPayload)>>"; "pending_realtime_transcript_replay: HashMap<ThreadId, VecDeque<crate::chatwidget::RealtimeTransc"; "realtime_replay_order: VecDeque<ThreadId>";
       "background_voice_error: Option<(ThreadId, String)>"; "temporary_structured_requests: HashMap< ThreadId, ( crate::temporary_structured_request::Te"; "pending_thread_titles: HashMap<(ThreadId, ThreadTitleDestination), CancellationToke"; "pending_app_server_requests: PendingAppServerRequests";
       "dynamic_tool_tasks: HashMap< ( crate::backend_id::BackendId, codex_app_server_pr"; "turn_tips: turn_tips::TurnTips"; "dots: dots::State";
     ]);
  ]
  let functions_in_order = [
    "capture_agents_for_navigation"; "restore_parked_agents"; "unsubscribe_idle_thread";
    "detach_idle_threads_for_navigation"; "release_idle_threads"; "new";
    "side_channel"; "live_side_channel"; "retains_side_view";
    "prune_parked_stores"; "retire_parked_subscription"; "forget_parked_stores";
    "observe_parked_root_event"; "observe_parked_notification";
  ]
  let match_arms_in_order = [
    "Some(ParkedView::Root(root))";
    "_ if parked.invalidated.is_some()";
    "Ok(true)";
    "Ok(false)";
    "Err(err)";
    "| AppServerEvent::CloudInventoryChanged(Some(n))";
    "AppServerEvent::Lagged { .. } | AppServerEvent::Disconnected { .. }";
    "AppServerEvent::ThreadStreamDisconnected(error)";
    "AppServerEvent::ThreadStreamReconnected(id)";
    "| ServerNotification::AppListUpdated(_)";
  ]
  let app_events_in_order : string list = []
  let wording = [
    "failed to unsubscribe idle parked thread";
  ]
  let dispatch_index p = index_of p match_arms_in_order
  let handles_app_event e = List.mem e app_events_in_order
  let enum_variants n = lookup n enums
  let struct_fields n = lookup n structs
  let constant n = lookup n constants
end

(* ---- app/sidebar_subagents.rs (541 upstream lines) ---- *)
(* Sidebar subagents follow the primary conversation's spawn tree and *)
(*  retain observed outcomes. *)
module App_sidebar_subagents = struct
  let upstream_lines = 541
  let constants : (string * string) list = []
  let enums = [
    ("OutcomeReplay", [
       "History"; "Reconnect";
     ]);
  ]
  let structs = [
    ("PendingLink", [
       "backend: BackendId"; "source: ThreadId"; "agent: ThreadId";
     ]);
    ("Overview", [
       "members: HashSet<ThreadId>"; "confirmed_members: HashSet<ThreadId>"; "pending_link: Option<PendingLink>"; "states: HashMap<ThreadId, State>";
       "restored_outcomes: HashSet<ThreadId>"; "rows: Vec<AgentRow>"; "detail: Option<ThreadId>"; "pending_reading: Option<Box<crate::transcript_view::TranscriptView>>";
     ]);
  ]
  let functions_in_order = [
    "observe_status"; "observe_parked_child"; "chooser_rows";
    "observe_parked_spawn"; "handle_docked_agent_input"; "release_detached_peer";
    "close_sidebar_agent"; "displayed_docked_agent"; "docked_agent";
    "open_sidebar_agent"; "sidebar_agent_link_root"; "is_confirmed_sidebar_agent";
    "confirm_sidebar_agent"; "is_sidebar_agent"; "restore_sidebar_agent_outcomes";
    "seed_discovered_sidebar_agent"; "register_sidebar_agent"; "queue_sidebar_agent_discovery";
    "discover_observed_sidebar_agent"; "observe_sidebar_agent_event";
  ]
  let match_arms_in_order = [
    "ThreadStatus::Idle | ThreadStatus::NotLoaded";
    "ThreadStatus::Active { .. } | ThreadStatus::SystemError";
    "ServerNotification::ThreadStarted(e)";
    "ServerNotification::ThreadStatusChanged(e)";
    "ServerNotification::ItemStarted(e)";
    "ServerNotification::ItemCompleted(e)";
  ]
  let app_events_in_order = [
    "DiscoverSidebarAgents";
  ]
  let wording = [
    "Loading transcript…";
    "Transcript unavailable";
  ]
  let dispatch_index p = index_of p match_arms_in_order
  let handles_app_event e = List.mem e app_events_in_order
  let enum_variants n = lookup n enums
  let struct_fields n = lookup n structs
  let constant n = lookup n constants
end

(* ---- app/conversation_workspace.rs (536 upstream lines) ---- *)
(* The docked Command Center requires the owned transcript renderer.  *)
(* Its view stays in the workspace when focus moves to the conversati *)
(* on. *)
module App_conversation_workspace = struct
  let upstream_lines = 536
  let constants = [
    ("CENTER_WIDTH", "36");
    ("GUTTER_WIDTH", "2");
    ("MIN_CHAT_WIDTH", "48");
    ("MIN_SPLIT_WIDTH", "CENTER_WIDTH + GUTTER_WIDTH + MIN_CHAT_WIDTH");
  ]
  let enums = [
    ("WorkspaceAction", [
       "Handled"; "ToggleVoice"; "FocusMain"; "HideSidebars";
       "Close";
     ]);
    ("Pane", [
       "Center"; "Conversation";
     ]);
  ]
  let structs = [
    ("DraftCommandCenter", [
       "view: Box<AgentsOverviewView>"; "width: Option<u16>";
     ]);
    ("Workspace", [
       "view: Option<AgentsOverviewView>"; "focus: Option<Pane>"; "motion: super::pane_motion::PaneMotion"; "fraction: Option<f64>";
       "width: Option<u16>";
     ]);
  ]
  let functions_in_order = [
    "dispatch_docked_key"; "split_areas"; "set_starting_directory";
    "cancel_start"; "areas"; "paint";
    "is_open"; "focus_center"; "dock_id";
    "replace_view"; "selected_index"; "center_width";
    "command_center_motion"; "draft_command_center"; "center_divider_area";
    "workspace_center_owns_input"; "can_hide_all_sidebars"; "workspace_chat_area";
    "workspace_areas"; "focus_workspace_composer"; "close_command_center";
    "handle_workspace_key"; "return_to_workspace_composer"; "dispatch_workspace_key";
    "dispatch_workspace_view_key"; "handle_workspace_mouse"; "paint_command_center";
  ]
  let match_arms_in_order = [
    "WorkspaceAction::Handled";
    "WorkspaceAction::ToggleVoice(key)";
    "WorkspaceAction::FocusMain(activation)";
    "WorkspaceAction::HideSidebars(key)";
    "WorkspaceAction::Close";
  ]
  let app_events_in_order = [
    "Exit";
  ]
  let key_codes_in_order = [
    "Esc"; "Char";
  ]
  let wording : string list = []
  let dispatch_index p = index_of p match_arms_in_order
  let handles_app_event e = List.mem e app_events_in_order
  let enum_variants n = lookup n enums
  let struct_fields n = lookup n structs
  let constant n = lookup n constants
end

(* ---- app/thread_view_lifecycle.rs (536 upstream lines) ---- *)
(* Selection of a conversation that is still attached to its original *)
(*  event stream.  A retained view owns the live widget and its trans *)
(* cript. Selecting it transfers terminal-wide state and repaints the *)
(*  retained cells. Cold attachments still replay a snapshot. The wea *)
(* k store reference prevents a new sub *)
module App_thread_view_lifecycle = struct
  let upstream_lines = 536
  let constants : (string * string) list = []
  let enums = [
    ("WidgetSelection", [
       "Replace"; "Install"; "Select";
     ]);
  ]
  let structs : (string * string list) list = []
  let functions_in_order = [
    "live_thread_view"; "can_park_view"; "can_select_resident_view";
    "has_compatible_model_catalog"; "show_resident_thread_view"; "switch_resident_view";
    "finish_resident_selection"; "render_thread_snapshot"; "queue_thread_replay_finished";
    "selection_side_parent"; "prepare_screen_for_selection"; "prepare_focused_widget";
    "install_thread_widget"; "prepare_view_for_selection"; "replace_chat_widget";
    "select_loaded_view"; "replace_chat_widget_for_session"; "select_widget";
  ]
  let match_arms_in_order = [
    "WidgetSelection::Replace(..)";
    "WidgetSelection::Select(key) | WidgetSelection::Install(key)";
    "WidgetSelection::Replace(widget, thread_id)";
    "Some(widget)";
    "None";
  ]
  let app_events_in_order = [
    "ResetTranscriptForThreadSwitchPreservingScreen"; "ResetTranscriptForThreadSwitch"; "RestoreBackgroundTerminals";
    "ThreadReplayFinished";
  ]
  let wording = [
    "both views were validated before selecting the destination";
  ]
  let dispatch_index p = index_of p match_arms_in_order
  let handles_app_event e = List.mem e app_events_in_order
  let enum_variants n = lookup n enums
  let struct_fields n = lookup n structs
  let constant n = lookup n constants
end

(* ---- app/new_session.rs (523 upstream lines) ---- *)
(* New-session configuration from server defaults and explicit launch *)
(*  settings.  Build the replacement configuration without replacing  *)
(* the active task's settings. *)
module App_new_session = struct
  let upstream_lines = 523
  let constants : (string * string) list = []
  let enums : (string * string list) list = []
  let structs : (string * string list) list = []
  let functions_in_order = [
    "has_launch_setting"; "overlay_reasoning_summary"; "overlay_model_providers";
    "overlay_startup_defaults"; "has_session_override"; "fallback_defaults";
    "resolve_new_chat_model"; "new_session_defaults"; "ensure_provider_save_complete";
    "try_lock_provider_change"; "new_session_execution"; "finish_model_discovery";
    "stage_new_model"; "new_session_permission_selection"; "load_new_session_config";
    "load_new_session_config_from"; "apply_new_session_permissions";
  ]
  let match_arms_in_order = [
    "ModelListWarning::SourceChanged";
    "Some(connection) if connection.is_managed_daemon";
    "Some(_)";
    "None";
    "ModelListWarning::Unavailable if switched";
    "ModelListWarning::Unavailable";
    "crate::app_server_session::ThreadParamsMode::Embedded";
    "| crate::app_server_session::ThreadParamsMode::Cloud";
    "Ok(config)";
    "Err(err)";
  ]
  let app_events_in_order : string list = []
  let wording = [
    "disabledReason";
    "sessionFlags";
    "Saving the default provider. Try /new after the save finishes.";
    "Use /daemon → Restart background server to refresh /model.";
    "Restart the app server to refresh /model.";
    "Restart Codex to refresh /model.";
    "{name} settings changed. The model list may be out of date. {restart}";
    "Couldn't load models from {name}. Using your saved model, {model}. Try /model to refresh.";
    "Only a Cloud switch can be canceled";
    "failed to refresh local settings before a new thread";
  ]
  let dispatch_index p = index_of p match_arms_in_order
  let handles_app_event e = List.mem e app_events_in_order
  let enum_variants n = lookup n enums
  let struct_fields n = lookup n structs
  let constant n = lookup n constants
end

(* ---- app/sidebar_files.rs (519 upstream lines) ---- *)
(* Inventory files and links for the owning conversation without movi *)
(* ng its history cursor. *)
module App_sidebar_files = struct
  let upstream_lines = 519
  let constants = [
    ("LINK_SCAN_WIDTH", "100");
  ]
  let enums : (string * string list) list = []
  let structs = [
    ("Files", [
       "entries: Vec<FileRow>"; "by_destination: HashMap<FileRow, usize>"; "confirmed: usize"; "cwd: Option<PathUri>";
       "inspect_local_paths: bool"; "scan: Option<(uuid::Uuid, AbortOnDropHandle<()>)>"; "next: Option<String>"; "needs_history_cursor: bool";
       "seen_cursors: HashSet<String>"; "older_turn: Vec<codex_app_server_protocol::ThreadItemEntry>"; "review_mode: bool";
     ]);
  ]
  let functions_in_order = [
    "new"; "connection_replaced"; "apply_page";
    "finish_older_turn"; "extend"; "promote";
    "extend_page"; "merge_history"; "restore";
    "promote_files"; "restore_file_selection"; "valid_path";
    "resolve"; "is_voice_handoff"; "server_path";
    "server_reader_path"; "item_entries"; "newest_item_entries";
    "refresh_sidebar_files"; "start_sidebar_files_scan"; "notice_sidebar_file_item";
  ]
  let match_arms_in_order = [
    "ThreadItemPayload::ExitedReviewMode { .. }";
    "ThreadItemPayload::EnteredReviewMode { .. }";
    "ThreadItemPayload::UserMessage { .. } if self.review_mode";
    "&& crate::chatwidget::is_private_realtime_agent_item(item)";
    "Some(uri)";
    "None";
    "ThreadItemPayload::AgentMessage { text, .. }";
    "ThreadItemPayload::Plan { text, .. }";
    "PatchChangeKind::Delete";
    "Some(\"local\")";
    "Some(_)";
  ]
  let app_events_in_order = [
    "SidebarFilesLoaded";
  ]
  let wording = [
    "Requires workspace on server host";
    "Preview unavailable on Windows";
  ]
  let dispatch_index p = index_of p match_arms_in_order
  let handles_app_event e = List.mem e app_events_in_order
  let enum_variants n = lookup n enums
  let struct_fields n = lookup n structs
  let constant n = lookup n constants
end

(* ---- app/model_welcome.rs (512 upstream lines) ---- *)
(* One-time model introductions and catalog-gated upgrades for restor *)
(* ed threads. *)
module App_model_welcome = struct
  let upstream_lines = 512
  let constants : (string * string) list = []
  let enums = [
    ("Candidate", [
       "Screen"; "Restore";
     ]);
  ]
  let structs = [
    ("Introductions", [
       "seen: HashSet<String>"; "now: Option<i64>";
     ]);
    ("ModelWelcome", [
       "blocked: bool"; "save_pinned: bool"; "resumed: bool"; "dismissed: bool";
       "seen: Option<String>"; "visible: Option<(Offer, Rect)>"; "pending: Option<Box<Trial>>"; "writes: std::ops::Range<usize>";
       "recent: std::collections::VecDeque<(Box<ThreadSettingsUpdateParams>,"; "before_switch: usize";
     ]);
    ("Trial", [
       "pick: Offer"; "mode: ModeKind"; "acks: std::ops::Range<usize>";
     ]);
    ("Offer", [
       "thread: crate::backend_id::ThreadKey"; "provider: String"; "source: String"; "target: String";
       "name: String"; "effort: Option<ReasoningEffort>"; "other_effort: Option<ReasoningEffort>"; "save_default: bool";
       "tier: Option<String>"; "shortcut: Option<ShortcutHint>"; "pointer: bool"; "resumed: bool";
       "key: String"; "started: Option<Instant>"; "drift: Option<Rect>";
     ]);
  ]
  let functions_in_order = [
    "park"; "dismiss"; "resume_welcome";
    "model_offer"; "model_candidate"; "present_model_welcome";
    "presented_trial"; "try_model_welcome"; "apply_model_change";
    "track_welcome_write"; "reconcile_model_trial"; "usable";
    "action_line"; "compact_hint"; "render_inline";
    "compact"; "render";
  ]
  let match_arms_in_order = [
    "TuiEvent::Key(key)";
    "TuiEvent::Mouse(mouse)";
    "(None, _)";
    "(_, Some(key))";
    "(_, None) if self.pointer";
    "(_, None)";
    "Some(_)";
    "None";
  ]
  let app_events_in_order : string list = []
  let wording = [
    "Use and set as default";
    "Try in this thread";
    "Active in this thread";
    "Available in /model";
    "Using {}";
  ]
  let dispatch_index p = index_of p match_arms_in_order
  let handles_app_event e = List.mem e app_events_in_order
  let enum_variants n = lookup n enums
  let struct_fields n = lookup n structs
  let constant n = lookup n constants
end

(* ---- app/thread_session_state.rs (509 upstream lines) ---- *)
module App_thread_session_state = struct
  let upstream_lines = 509
  let constants : (string * string) list = []
  let enums : (string * string list) list = []
  let structs : (string * string list) list = []
  let functions_in_order = [
    "root_channel"; "root_session"; "sync_active_thread_service_tier_to_cached_session";
    "sync_active_thread_permission_settings_to_cached_session"; "session_state_for_thread_read"; "current_permission_profile";
    "current_active_permission_profile";
  ]
  let match_arms_in_order : string list = []
  let app_events_in_order : string list = []
  let wording : string list = []
  let dispatch_index p = index_of p match_arms_in_order
  let handles_app_event e = List.mem e app_events_in_order
  let enum_variants n = lookup n enums
  let struct_fields n = lookup n structs
  let constant n = lookup n constants
end

(* ---- app/dots/replies.rs (484 upstream lines) ---- *)
(* Project the current reply thread in a temporary reader, preserving *)
(*  the room view. *)
module App_dots_replies = struct
  let upstream_lines = 484
  let constants : (string * string) list = []
  let enums : (string * string list) list = []
  let structs = [
    ("DraftSource", [
       "message: Arc<Message>"; "task: Option<Id>";
     ]);
  ]
  let functions_in_order = [
    "root_id"; "loaded_messages"; "message_index";
    "reply_preview"; "project_message"; "find_message";
    "action_target"; "linked_messages"; "reply_parent";
    "can_send_reply"; "refresh_reply_draft"; "dot_composer_focused";
    "dot_overlay_has_input_view"; "close_dot_exchange"; "guard_dot_focus_key";
    "leave_dot_composer"; "restore_dot_exchange_opener"; "dot_action_view";
    "dot_action_notice"; "dot_message_action"; "update_exchange";
  ]
  let match_arms_in_order = [
    "| MessageAction::Exchange(id)";
    "MessageAction::React { from_composer, .. }";
    "MessageAction::Reply(_)";
    "Attachment::Automation { id, label: Some(_) }";
    "MessageAction::Exchange(_)";
    "Some(Overlay::Transcript(reader)) if reader.is_dot_exchange()";
  ]
  let app_events_in_order : string list = []
  let key_codes_in_order = [
    "Esc";
  ]
  let wording = [
    "That message is no longer available.";
    "Original message deleted";
    "Original message unavailable";
  ]
  let dispatch_index p = index_of p match_arms_in_order
  let handles_app_event e = List.mem e app_events_in_order
  let enum_variants n = lookup n enums
  let struct_fields n = lookup n structs
  let constant n = lookup n constants
end

(* ---- app/transcript_export.rs (472 upstream lines) ---- *)
(* Complete, Markdown-preserving conversation exports. *)
module App_transcript_export = struct
  let upstream_lines = 472
  let constants : (string * string) list = []
  let enums = [
    ("SaveOutcome", [
       "Saved"; "AlreadyExists";
     ]);
  ]
  let structs = [
    ("ExportConflict", [
       "path: PathBuf"; "directory: (u64, u64)"; "file: Option<(u64, u64)>";
     ]);
  ]
  let functions_in_order = [
    "export_transcript"; "load_export_transcript"; "export_activity_cell";
    "visible_export_items"; "render_markdown_transcript"; "open_directory_nofollow";
    "new"; "can_replace"; "replace";
    "write_transcript";
  ]
  let match_arms_in_order = [
    "TranscriptExportDestination::Clipboard";
    "TranscriptExportDestination::File(path)";
    "SaveOutcome::Saved(path)";
    "SaveOutcome::AlreadyExists(conflict)";
    "TranscriptExportDestination::ReplaceFile(conflict)";
    "&& (allow_excerpt || legacy.turns.iter().all(full))";
    "_ if allow_excerpt";
    "Ok(rmcp::model::ContentBlock::Text(text))";
    "Ok(rmcp::model::ContentBlock::Image(_))";
    "Ok(rmcp::model::ContentBlock::Audio(_))";
    "Ok(rmcp::model::ContentBlock::Resource(_))";
    "Ok(rmcp::model::ContentBlock::ResourceLink(link))";
    "| ThreadItemPayload::ExitedReviewMode { .. }";
    "Ok(_)";
    "Err(error)";
  ]
  let app_events_in_order : string list = []
  let wording = [
    "No active conversation to export.";
    "A turn started. Wait for it to finish to export the full conversation.";
    "could not replace {}: {error}";
    "loaded conversation";
    "Saved {what} to {}";
    "could not load conversation: {error}";
    "could not load conversation history: {error}";
    "file changes: {status:?} · {} changes";
    "mcp tool: {server}/{tool}({arguments}) · {status:?}";
    "Returned image";
    "<audio content>";
    "<unknown embedded resource>";
    "embedded resource: {uri}";
    "structured result: {content}";
    "# Codex conversation";
    "• Saved conversation to";
    "• Saved loaded conversation to";
    "• Copied conversation to clipboard";
    "■ Export failed:";
    "■ Copy failed:";
    "User";
    "Assistant";
    "Plan";
    "Reasoning";
    "Activity";
    "No conversation content to export.";
    "cannot replace exports on network shares. Choose another name";
    "export directory changed. Run /export again";
    "export destination changed. Run /export again";
    "could not determine the home directory";
    "could not create {}: {error}";
    "could not write {}: {error}";
    "could not inspect {}: {error}";
  ]
  let dispatch_index p = index_of p match_arms_in_order
  let handles_app_event e = List.mem e app_events_in_order
  let enum_variants n = lookup n enums
  let struct_fields n = lookup n structs
  let constant n = lookup n constants
end

(* ---- app/dots/history.rs (467 upstream lines) ---- *)
(* Merge room pages into chronological transcript cells, retaining un *)
(* changed cell identities for scrolling. *)
module App_dots_history = struct
  let upstream_lines = 467
  let constants : (string * string) list = []
  let enums = [
    ("Window", [
       "Room"; "OlderRoom"; "Replies";
     ]);
  ]
  let structs : (string * string list) list = []
  let functions_in_order = [
    "messages_with_receipt"; "version"; "is_visible";
    "latest_messages"; "store_messages"; "start_older_read";
    "request_older_dot_messages"; "update_dot_history"; "merge_dot_messages";
    "paint_dot_messages";
  ]
  let match_arms_in_order = [
    "Window::OlderRoom";
    "Window::Room | Window::Replies(_)";
    "std::cmp::Ordering::Less";
    "std::cmp::Ordering::Greater";
    "std::cmp::Ordering::Equal";
    "Window::Replies(index)";
    "Window::Room | Window::OlderRoom";
    "(true, true)";
    "(true, false)";
    "(false, true)";
    "(false, false)";
  ]
  let app_events_in_order = [
    "Dot";
  ]
  let wording = [
    "Sending…";
  ]
  let dispatch_index p = index_of p match_arms_in_order
  let handles_app_event e = List.mem e app_events_in_order
  let enum_variants n = lookup n enums
  let struct_fields n = lookup n structs
  let constant n = lookup n constants
end

(* ---- app/sidebar_document/watch.rs (464 upstream lines) ---- *)
(* List local folders and read Cloud snapshots once per visit. Other  *)
(* file tabs stay live. *)
module App_sidebar_document_watch = struct
  let upstream_lines = 464
  let constants = [
    ("FOLDER_TIMEOUT", "Duration::from_secs(3)");
  ]
  let enums = [
    ("Status", [
       "Reading"; "FolderComplete"; "SymlinkTarget";
     ]);
  ]
  let structs = [
    ("Subscription", [
       "request: uuid::Uuid"; "refresh: watch::Sender<()>"; "status: watch::Receiver<Status>";
     ]);
  ]
  let functions_in_order = [
    "folder_complete"; "changed"; "folder_io";
    "read_directory"; "watch_parent"; "unwatch_target";
    "watch_symlink"; "subscribe"; "poll_windows_file";
  ]
  let match_arms_in_order = [
    "Ok(Ok(true))";
    "Ok(Ok(false))";
  ]
  let app_events_in_order = [
    "SidebarDocumentLoaded";
  ]
  let wording = [
    "File changed. Reopen preview.";
  ]
  let dispatch_index p = index_of p match_arms_in_order
  let handles_app_event e = List.mem e app_events_in_order
  let enum_variants n = lookup n enums
  let struct_fields n = lookup n structs
  let constant n = lookup n constants
end

(* ---- app/view_routing.rs (463 upstream lines) ---- *)
(* Keep a resident widget current while another thread owns the termi *)
(* nal. App events emitted by a widget follow its lifetime, even acro *)
(* ss a rapid A → B → A. A new subscription with the same native ID s *)
(* tarts a fresh presentation. *)
module App_view_routing = struct
  let upstream_lines = 463
  let constants : (string * string) list = []
  let enums : (string * string list) list = []
  let structs : (string * string list) list = []
  let functions_in_order = [
    "local_thread_event_store"; "deliver_view_event"; "handle_background_notification";
    "inactive_view_key"; "inactive_view_key_from_store"; "request_follow_transcript";
    "route_thread_view_event"; "pop_deferred_view_event"; "resume_thread_view_events";
    "has_independent_destination"; "apply_background_event";
  ]
  let match_arms_in_order = [
    "ThreadBufferedEvent::Notification(notification)";
    "ThreadBufferedEvent::InterruptFailure(failure)";
    "ThreadBufferedEvent::HistoryEntryResponse(response)";
    "ThreadBufferedEvent::FeedbackSubmission(feedback)";
    "ThreadBufferedEvent::Request(_)";
    "ParkedView::Root(root)";
    "ParkedView::Agent";
    "AppEvent::InsertHistoryCell(cell)";
    "AppEvent::CommitRealtimeTranscriptHistory";
    "AppEvent::InsertRecoveredHistoryCell { cell, order }";
    "AppEvent::CompleteBackgroundCommand(cell)";
    "AppEvent::McpServerNamesLoaded { request_id, names }";
    "AppEvent::FetchMcpServerNames { request_id, .. }";
    "| AppEvent::CorrectFlushedAgentMessage { .. }";
    "AppEvent::StartCommitAnimation";
    "AppEvent::StopCommitAnimation";
    "AppEvent::FollowTranscript";
    "AppEvent::StatusLineBranchUpdated { cwd, branch }";
    "AppEvent::StatusLineGitSummaryUpdated { task, summary }";
    "AppEvent::StatusLineWorkspaceHeadlineUpdated { request_id, result }";
    ".permission_popup_request_is_current(request_id)";
    "| AppEvent::CommitPendingUsageOutputAfterStreamShutdown";
    "(AppEvent::CodexOp(a), AppEvent::CodexOp(b))";
  ]
  let app_events_in_order = [
    "FollowTranscript"; "ThreadViewEvent"; "CodexOp";
    "AppendMessageHistoryEntry"; "LookupMessageHistoryEntry"; "LookupMessageHistoryBatch";
    "Dot"; "InsertHistoryCell"; "ResumeQueuedInput";
    "SubmitThreadOp"; "UserVerificationApproved"; "RealtimeCallCreated";
    "CommitRealtimeTranscriptHistory"; "InsertRecoveredHistoryCell"; "CompleteBackgroundCommand";
    "McpServerNamesLoaded"; "FetchMcpServerNames"; "ConsolidateAgentMessage";
    "ConsolidateProposedPlan"; "DiscardCloudFragment"; "CorrectFlushedAgentMessage";
    "StartCommitAnimation"; "StopCommitAnimation"; "StatusLineBranchUpdated";
    "StatusLineGitSummaryUpdated"; "StatusLineWorkspaceHeadlineUpdated"; "BackgroundTerminalsLoaded";
    "ThreadUsageLoaded"; "ConfiguredPetLoaded"; "FetchModels";
    "ModelsLoaded"; "ApiKeyCompatModelsLoaded"; "FetchInstalledConnectorMentions";
    "InstalledConnectorMentionsLoaded"; "FetchConnectorsList"; "ConnectorsLoaded";
    "PluginMentionsLoaded"; "FetchPermissionProfiles"; "PermissionProfilesLoaded";
    "FetchMcpInventory"; "McpInventoryLoaded"; "CheckPlugins";
    "PluginsChecked"; "FetchPluginsList"; "PluginsLoaded";
    "PluginRemoteSectionsLoaded"; "OpenPermissionsPopup"; "OpenApprovalsPopup";
    "SettingsSelectionClosed"; "SettingsSelectionSettled"; "SelectPermissionProfile";
    "ApplyPermissionShortcut"; "ResolvePermissionProfile"; "OpenFullAccessConfirmation";
    "OpenWindowsSandboxEnablePrompt"; "OpenWindowsSandboxFallbackPrompt"; "BeginWindowsSandboxElevatedSetup";
    "BeginWindowsSandboxLegacySetup"; "EnableWindowsSandboxForAgentMode"; "UpdateAskForApprovalPolicy";
    "UpdateActivePermissionProfile"; "UpdateApprovalsReviewer"; "ScopedModelPicker";
    "UpdateModel"; "DisableUnavailableDaybreak"; "SwitchToDaybreakModel";
    "UpdateReasoningEffort"; "UpdatePlanModeReasoningEffort"; "PersistPlanModeReasoningEffort";
    "ApplyModelSelection"; "PersistModelSelection"; "SelectSessionModel";
    "AstraSelectedFromModelPicker"; "ApplyAdvancedReasoning"; "UpdateLunaReserveReasoning";
    "PersistServiceTierSelection"; "ExportTranscript"; "OpenTranscriptExportFilePrompt";
    "OpenReviewBranchPicker"; "OpenReviewCommitPicker"; "OpenReviewCustomPrompt";
    "RefreshThreadUsage"; "RefreshStatusLineWorkspaceHeadline"; "RestoreBackgroundTerminals";
    "RefreshWindowsSandbox"; "ApplyBackendBannerFallback"; "SkillsListLoaded";
    "RefreshCloudSkillPicker"; "RefreshCloudPluginPicker"; "RefreshPluginMentions";
    "CommitPendingUsageOutput"; "CommitPendingUsageOutputAfterStreamShutdown";
  ]
  let wording : string list = []
  let dispatch_index p = index_of p match_arms_in_order
  let handles_app_event e = List.mem e app_events_in_order
  let enum_variants n = lookup n enums
  let struct_fields n = lookup n structs
  let constant n = lookup n constants
end

(* ---- app/realtime_delivery.rs (452 upstream lines) ---- *)
(* Preserve voice answers and accepted transcripts across thread-widg *)
(* et replacement.  A queued speech command can outlive its widget. R *)
(* etain its bounded final item by original thread until replay eithe *)
(* r renders that item or needs a fallback, without adding history to *)
(*  whichever thread is currently visib *)
module App_realtime_delivery = struct
  let upstream_lines = 452
  let constants = [
    ("MAX_INACTIVE_REALTIME_REPLAY_THREADS", "16");
  ]
  let enums : (string * string list) list = []
  let structs : (string * string list) list = []
  let functions_in_order = [
    "normalized_replay_text"; "record_voice_item"; "replayed_voice_texts_from_turns";
    "count_replayed_voice_texts"; "replayed_voice_texts"; "note_realtime_replay_thread";
    "forget_realtime_replay_thread"; "retain_inactive_realtime_transcript"; "retain_realtime_replay_state";
    "prepare_realtime_transcript_replay"; "restore_realtime_replay_state_after_replay"; "completed_agent_items";
    "completed_agent_items_from_turns";
  ]
  let match_arms_in_order = [
    "ThreadItemPayload::UserMessage { id, content, .. }";
    "ServerNotification::ItemStarted(n)";
    "ServerNotification::ItemCompleted(n)";
    "ServerNotification::ThreadRealtimeTranscriptDelta(n)";
    "ServerNotification::ThreadRealtimeTranscriptDone(n)";
    "ServerNotification::ItemCompleted(completed_item)";
  ]
  let app_events_in_order : string list = []
  let wording = [
    "[FINAL]";
  ]
  let dispatch_index p = index_of p match_arms_in_order
  let handles_app_event e = List.mem e app_events_in_order
  let enum_variants n = lookup n enums
  let struct_fields n = lookup n structs
  let constant n = lookup n constants
end

let covered_files = [
  "src/app/event_dispatch.rs";
  "src/app/thread_routing.rs";
  "src/app/startup.rs";
  "src/app/session_lifecycle.rs";
  "src/app/event_dispatch/legacy.rs";
  "src/app/config_persistence.rs";
  "src/app/agents_overview.rs";
  "src/app/owned_transcript.rs";
  "src/app/background_requests.rs";
  "src/app/thread_events.rs";
  "src/app/sidebar_document.rs";
  "src/app/resume_preparation.rs";
  "src/app/side.rs";
  "src/app/app_server_events.rs";
  "src/app/app_server_requests.rs";
  "src/app/agents_overview_view.rs";
  "src/app/input.rs";
  "src/app/dots/mod.rs";
  "src/app/backend_selection.rs";
  "src/app/sidebar.rs";
  "src/app/reconnect.rs";
  "src/app/agents_overview_threads.rs";
  "src/app/working_directory.rs";
  "src/app/agents_overview_discovery.rs";
  "src/app/resize_reflow.rs";
  "src/app/agents_overview_actions.rs";
  "src/app/history_pagination.rs";
  "src/app/side_pane.rs";
  "src/app/recap.rs";
  "src/app/dots/sync.rs";
  "src/app/side_focus.rs";
  "src/app/pending_interactive_replay.rs";
  "src/app/agent_navigation.rs";
  "src/app/cloud_rows.rs";
  "src/app/thread_title.rs";
  "src/app/model_defaults.rs";
  "src/app/root_view.rs";
  "src/app/thread_goal_actions.rs";
  "src/app/thread_views.rs";
  "src/app/startup_prompts.rs";
  "src/app/agent_center/rows.rs";
  "src/app/backend_threads.rs";
  "src/app/sidebar_subagents.rs";
  "src/app/conversation_workspace.rs";
  "src/app/thread_view_lifecycle.rs";
  "src/app/new_session.rs";
  "src/app/sidebar_files.rs";
  "src/app/model_welcome.rs";
  "src/app/thread_session_state.rs";
  "src/app/dots/replies.rs";
  "src/app/transcript_export.rs";
  "src/app/dots/history.rs";
  "src/app/sidebar_document/watch.rs";
  "src/app/view_routing.rs";
  "src/app/realtime_delivery.rs";
]
let covered_count = 55

(* ==== Hand-transcribed core semantics (app priority) ==== *)

(* app/event_dispatch.rs: handle_event order is
   route_thread_view_event (None -> Continue) -> Dot fast
   path (skipped offline unless PresentHistory) ->
   dispatch_event synchronous match -> Done(control) |
   Legacy(pending) run boxed. dispatch_event prelude, in
   order: ForkAgentsOverviewThreadReady rewrite to
   ForkCurrentSession{name:None} (rejected when not the
   displayed thread, or unavailable and not external-writer
   view; clears fork_in_progress), RevertSessionForPromptEdit
   clears backtrack.revert_queued, ForkCurrentSession clears
   fork_in_progress, then the offline gates below. *)
type dispatch_outcome =
  | Done_continue
  | Done_exit_user_requested
  | Done_exit_fatal of string
  | Legacy_pending

let shutdown_first_exit_timeout_secs = 2
let max_pending_per_thread = 8
let realtime_stop_timeout_secs = 1

(* Offline (reconnect) gate: ShutdownFirst exits at once;
   OpenFeedback shows the thread id (or the unavailable
   wording) plus the reconnect hint and continues; dynamic-
   tool/cloud events for the selected backend are dropped;
   everything not in the allowlist transcribed in
   App_event_dispatch.match_arms_in_order is dropped. *)
let offline_feedback_lines thread_id =
  [
    (match thread_id with
     | None -> "Thread ID unavailable."
     | Some id -> "Thread ID " ^ id);
    "Reconnect and retry /feedback.";
  ]

let offline_dropped_backend_events =
  [
    "DynamicToolThreadStarted";
    "DynamicToolResumeFailed";
    "ResolveCloudTaskRead";
    "TaskToolsAvailable";
  ]

(* app/thread_routing.rs: per-thread FIFO pending_events.
   ready_thread_event defers a closed agent's return while
   its root is guarded by the overview or the action view
   is active; pop only succeeds when ready. *)
type 'a thread_queue = { pending : 'a list }

let has_queued_thread_events q = q.pending <> []

let ready_thread_event ~deferred q =
  match q.pending with [] -> None | next :: _ -> if deferred next then None else Some next

let pop_thread_event ~deferred q =
  match ready_thread_event ~deferred q with
  | None -> (None, q)
  | Some _ -> (
      match q.pending with
      | [] -> (None, q)
      | next :: rest -> (Some next, { pending = rest }))

(* ignore_same_thread_resume: true only when no provider
   error, stream connected, target is the active thread,
   overview does not block it, and its channel has no
   state forcing a reload (see generated arms). *)
let ignore_same_thread_resume ~provider_error ~stream_disconnected
    ~active_thread ~target_thread ~overview_blocks ~channel_forces_reload =
  (not provider_error)
  && (not stream_disconnected)
  && active_thread = Some target_thread
  && (not overview_blocks)
  && not channel_forces_reload

(* app/session_lifecycle.rs presentation states. *)
type thread_attach_presentation =
  | Fresh
  | Fresh_after_clear
  | Fresh_with_draft
  | Session_lineage
  | Session_lineage_after_clear

type fresh_session_start = New_conversation | Preserve_current_view
type resume_origin = Manual | Backend_switch

(* app/startup.rs: startup input stays isolated from
   protected interactive requests until the initialized
   composer owns it; queued resume history replays after
   bootstrap; shutdown order is sessions then terminal. *)
let startup_phases =
  [
    "bootstrap_app_server";
    "probe_terminal_colors";
    "render_startup_frame";
    "discard_startup_modal_input";
    "spawn_startup_thread_start";
    "replay_queued_resume_history";
    "run_event_loop";
    "shutdown_startup_sessions";
  ]
