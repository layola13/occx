(* AppEvent occurrence census registry (opened round
   sixty-nine, new caliber with its own sequence; not
   residual of the closed inline-test, attribute 11,877
   or key-code 7,416 sequences, and not mixed with them).
   Definition: every named-variant occurrence of AppEvent
   (regex (?<![A-Za-z0-9_])AppEvent::([A-Za-z]+)) in .rs
   files under upstream codex-rs/tui (src + tests) at
   52baeae, ordered by path components, then line, then
   column.  Denominator 3,599 occurrences in 393 files
   across all 391 variants of the app_event.rs enum;
   every variant occurs at least once and no occurrence
   names a non-variant (checked against
   Codex_app_event.variant_names).  Round sixty-nine
   embodied occurrences 1..700 in
   codex_app_event_occurrence_account_status_to_event_
   dispatch_surface (src/app/account_status.rs:54 ..
   src/app/event_dispatch.rs:1258); round seventy
   embodied 701..1,400 in
   codex_app_event_occurrence_event_dispatch_to_mcp_
   login_tests_surface (src/app/event_dispatch.rs:1276
   .. src/app/tests/mcp_login_tests.rs:297); round
   seventy-one embodied 1,401..2,100 in
   codex_app_event_occurrence_mcp_login_tests_to_view_
   routing_surface (src/app/tests/mcp_login_tests.rs:315
   .. src/app/view_routing.rs:297); round seventy-two
   embodied 2,101..2,800 in
   codex_app_event_occurrence_view_routing_to_composer_
   submission_surface (src/app/view_routing.rs:300 ..
   src/chatwidget/tests/composer_submission.rs:694);
   round seventy-three embodied the remaining
   2,801..3,599 in
   codex_app_event_occurrence_composer_submission_to_
   worktree_browser_surface
   (src/chatwidget/tests/composer_submission.rs:942 ..
   src/worktree_browser.rs:114).
   Embodied 3,599, residual 0 of 3,599: the AppEvent
   occurrence census is closed, every variant head
   exhausted.  No cross-track sums;
   this ledger counts event-dispatch branch occurrences
   only and says nothing about correctness, which the
   differential re-scan verifies.  ococ overlap
   registered only; no replacement. *)

module S =
  Codex_app_event_occurrence_account_status_to_event_dispatch_surface

module S2 =
  Codex_app_event_occurrence_event_dispatch_to_mcp_login_tests_surface

module S3 =
  Codex_app_event_occurrence_mcp_login_tests_to_view_routing_surface

module S4 =
  Codex_app_event_occurrence_view_routing_to_composer_submission_surface

module S5 =
  Codex_app_event_occurrence_composer_submission_to_worktree_browser_surface

(* (variant, upstream total, embodied, residual),
   ordered by total descending, then name. *)
let variant_ledger =
  [
    ("InsertHistoryCell", 353, 353, 0);
    ("CodexOp", 151, 151, 0);
    ("SubmitThreadOp", 79, 79, 0);
    ("Dot", 70, 70, 0);
    ("RefreshThreadUsage", 58, 58, 0);
    ("SettingsSelectionClosed", 52, 52, 0);
    ("FollowTranscript", 48, 48, 0);
    ("Exit", 46, 46, 0);
    ("RateLimitsLoaded", 36, 36, 0);
    ("FetchModels", 33, 33, 0);
    ("StartFileSearch", 31, 31, 0);
    ("SelectAgentsOverviewThread", 30, 30, 0);
    ("ForkCurrentSession", 29, 29, 0);
    ("CopySelection", 27, 27, 0);
    ("RefreshRateLimits", 27, 27, 0);
    ("UpdateReasoningEffort", 26, 26, 0);
    ("NewSession", 24, 24, 0);
    ("SaveConfigPreference", 24, 24, 0);
    ("UpdateModel", 24, 24, 0);
    ("OpenUrlInBrowser", 23, 23, 0);
    ("SelectSessionModel", 23, 23, 0);
    ("ModelsLoaded", 22, 22, 0);
    ("ApplyModelSelection", 20, 20, 0);
    ("ConsolidateAgentMessage", 20, 20, 0);
    ("OpenAnalytics", 19, 19, 0);
    ("PersistModelSelection", 19, 19, 0);
    ("OpenResumePicker", 18, 18, 0);
    ("ExportTranscript", 17, 17, 0);
    ("KeymapCaptured", 17, 17, 0);
    ("ResumeSessionByIdOrName", 17, 17, 0);
    ("AppendMessageHistoryEntry", 16, 16, 0);
    ("ApplyAdvancedReasoning", 16, 16, 0);
    ("AstraSelectedFromModelPicker", 16, 16, 0);
    ("LookupMessageHistoryEntry", 16, 16, 0);
    ("NewAgentsOverviewSession", 16, 16, 0);
    ("OlderThreadHistoryLoaded", 16, 16, 0);
    ("OpenConfigEditor", 16, 16, 0);
    ("SetThreadGoalDraft", 16, 16, 0);
    ("ClearUi", 15, 15, 0);
    ("OpenPermissionsPopup", 15, 15, 0);
    ("RevertSessionForPromptEdit", 15, 15, 0);
    ("SearchAgentsOverview", 15, 15, 0);
    ("DynamicToolThreadStarted", 14, 14, 0);
    ("FetchPermissionProfiles", 14, 14, 0);
    ("OpenApprovalsPopup", 14, 14, 0);
    ("RunAgentsOverviewAction", 14, 14, 0);
    ("SelectPermissionProfile", 14, 14, 0);
    ("StartManagedWorktree", 14, 14, 0);
    ("DynamicToolCallCompleted", 13, 13, 0);
    ("OpenReasoningPopup", 13, 13, 0);
    ("Provider", 13, 13, 0);
    ("SidebarDocumentLoaded", 13, 13, 0);
    ("UpdatePlanModeReasoningEffort", 13, 13, 0);
    ("UpdateWarnings", 13, 13, 0);
    ("AgentsOverviewThreadsLoaded", 12, 12, 0);
    ("ApplyPermissionShortcut", 12, 12, 0);
    ("PersistPlanModeReasoningEffort", 12, 12, 0);
    ("PluginMentionsLoaded", 12, 12, 0);
    ("RenameAgentsOverviewThread", 12, 12, 0);
    ("ResumeBackendSession", 12, 12, 0);
    ("SidebarDocumentResolved", 12, 12, 0);
    ("StartSide", 12, 12, 0);
    ("ApiKeyCompatModelsLoaded", 11, 11, 0);
    ("CheckRecap", 11, 11, 0);
    ("ConsolidateProposedPlan", 11, 11, 0);
    ("DynamicToolResumeFailed", 11, 11, 0);
    ("FetchInstalledConnectorMentions", 11, 11, 0);
    ("PermissionProfilesLoaded", 11, 11, 0);
    ("SelectAgentThread", 11, 11, 0);
    ("SettingsSelectionSettled", 11, 11, 0);
    ("BeginWindowsSandboxLegacySetup", 10, 10, 0);
    ("ForkAgentsOverviewThread", 10, 10, 0);
    ("GeneratedThreadTitle", 10, 10, 0);
    ("HideAgentsOverviewThread", 10, 10, 0);
    ("LookupMessageHistoryBatch", 10, 10, 0);
    ("OpenAgentsOverviewFromKey", 10, 10, 0);
    ("OpenQuickDialEditor", 10, 10, 0);
    ("OpenRateLimitResetCredits", 10, 10, 0);
    ("OpenRealtimeSettings", 10, 10, 0);
    ("PersistServiceTierSelection", 10, 10, 0);
    ("RecapStarted", 10, 10, 0);
    ("RefreshCloudPluginPicker", 10, 10, 0);
    ("ResolveCloudTaskRead", 10, 10, 0);
    ("ResumeQueuedInput", 10, 10, 0);
    ("SetThreadGoalStatus", 10, 10, 0);
    ("TaskSearchResult", 10, 10, 0);
    ("AgentPickerThreadsLoaded", 9, 9, 0);
    ("ArchiveFinished", 9, 9, 0);
    ("FetchConnectorsList", 9, 9, 0);
    ("FetchMcpInventory", 9, 9, 0);
    ("ImagesPrepared", 9, 9, 0);
    ("InsertRecoveredHistoryCell", 9, 9, 0);
    ("OpenSidebarAgent", 9, 9, 0);
    ("PersistDaybreakSelection", 9, 9, 0);
    ("SkillsListLoaded", 9, 9, 0);
    ("StartCommitAnimation", 9, 9, 0);
    ("StatusLineSetup", 9, 9, 0);
    ("SubmitFeedback", 9, 9, 0);
    ("SyntaxThemeSelected", 9, 9, 0);
    ("SystemSleep", 9, 9, 0);
    ("YearRecap", 9, 9, 0);
    ("BeginWindowsSandboxElevatedSetup", 8, 8, 0);
    ("ChooseNewSessionCheckout", 8, 8, 0);
    ("ConfiguredPetLoaded", 8, 8, 0);
    ("ConfirmAgentsOverviewAction", 8, 8, 0);
    ("ConfirmDaemonUpdate", 8, 8, 0);
    ("CorrectFlushedAgentMessage", 8, 8, 0);
    ("FetchMcpServerNames", 8, 8, 0);
    ("OpenAgentsOverview", 8, 8, 0);
    ("OpenPlanReasoningScopePrompt", 8, 8, 0);
    ("OpenSidebarDocument", 8, 8, 0);
    ("OpenTranscriptExportFilePrompt", 8, 8, 0);
    ("OpenWarnings", 8, 8, 0);
    ("PluginsLoaded", 8, 8, 0);
    ("RealtimeCallCreated", 8, 8, 0);
    ("ResetTranscriptForThreadSwitch", 8, 8, 0);
    ("RetrySafetyBufferedTurn", 8, 8, 0);
    ("RunningTaskExit", 8, 8, 0);
    ("SavedChatPrepared", 8, 8, 0);
    ("SavedSideChatsLoaded", 8, 8, 0);
    ("SendAddCreditsNudgeEmail", 8, 8, 0);
    ("StatuslineRead", 8, 8, 0);
    ("TaskToolsAvailable", 8, 8, 0);
    ("ThreadReplayFinished", 8, 8, 0);
    ("ThreadViewEvent", 8, 8, 0);
    ("VoiceControl", 8, 8, 0);
    ("AgentsOverviewWorktreeCreated", 7, 7, 0);
    ("ArchiveCurrentThread", 7, 7, 0);
    ("CloudAccountSkillsLoaded", 7, 7, 0);
    ("CompleteBackgroundCommand", 7, 7, 0);
    ("CycleNewConversationBackend", 7, 7, 0);
    ("EnableWindowsSandboxForAgentMode", 7, 7, 0);
    ("ForkAgentsOverviewThreadReady", 7, 7, 0);
    ("ImplementPlanInFreshSession", 7, 7, 0);
    ("InstalledConnectorMentionsLoaded", 7, 7, 0);
    ("KeymapCleared", 7, 7, 0);
    ("ManagedWorktreeAction", 7, 7, 0);
    ("OpenFullAccessConfirmation", 7, 7, 0);
    ("OpenPluginsList", 7, 7, 0);
    ("OpenWindowsSandboxEnablePrompt", 7, 7, 0);
    ("RealtimeSessionLockStopped", 7, 7, 0);
    ("RefreshCloudSkillPicker", 7, 7, 0);
    ("RefreshStatusLineWorkspaceHeadline", 7, 7, 0);
    ("ResolvePermissionProfile", 7, 7, 0);
    ("ResumeUnarchivedThread", 7, 7, 0);
    ("SaveQuickDial", 7, 7, 0);
    ("ScopedModelPicker", 7, 7, 0);
    ("SelectTranscriptCopy", 7, 7, 0);
    ("SideChatRemovalFinished", 7, 7, 0);
    ("SideCreated", 7, 7, 0);
    ("StopAgentsOverviewThread", 7, 7, 0);
    ("UpdateActivePermissionProfile", 7, 7, 0);
    ("UpdateAskForApprovalPolicy", 7, 7, 0);
    ("AgentsOverviewPinToggled", 6, 6, 0);
    ("BackendCompletion", 6, 6, 0);
    ("CheckPlugins", 6, 6, 0);
    ("ChooseStatuslineProvider", 6, 6, 0);
    ("CommitRealtimeTranscriptHistory", 6, 6, 0);
    ("ConfirmQuickDial", 6, 6, 0);
    ("ConnectorsLoaded", 6, 6, 0);
    ("ConsumeRateLimitResetCredit", 6, 6, 0);
    ("CopyWarning", 6, 6, 0);
    ("CreateCustomStatusline", 6, 6, 0);
    ("DeleteCurrentThread", 6, 6, 0);
    ("DiffResult", 6, 6, 0);
    ("DisableUnavailableDaybreak", 6, 6, 0);
    ("EnableFeatureForNewThreads", 6, 6, 0);
    ("FullScreenApprovalRequest", 6, 6, 0);
    ("Logout", 6, 6, 0);
    ("ManagedWorktreeCreated", 6, 6, 0);
    ("McpInventoryLoaded", 6, 6, 0);
    ("McpLoginStarted", 6, 6, 0);
    ("NewAgentsOverviewWorktree", 6, 6, 0);
    ("OpenAgentPicker", 6, 6, 0);
    ("OpenKeymapCapture", 6, 6, 0);
    ("OpenModelSidebarDocument", 6, 6, 0);
    ("OpenRealtimeDevicePicker", 6, 6, 0);
    ("OpenRealtimeSoundDevices", 6, 6, 0);
    ("OpenRealtimeVoices", 6, 6, 0);
    ("OpenReviewCommitPicker", 6, 6, 0);
    ("OpenThreadGoalMenu", 6, 6, 0);
    ("OpenWindowsSandboxFallbackPrompt", 6, 6, 0);
    ("PersistAgentsOverviewGrouping", 6, 6, 0);
    ("PluginRemoteSectionsLoaded", 6, 6, 0);
    ("RawOutputModeChanged", 6, 6, 0);
    ("RefreshConfigReasoningSummary", 6, 6, 0);
    ("RefreshPluginMentions", 6, 6, 0);
    ("RunDaemonUpdate", 6, 6, 0);
    ("SecuritySetupLoaded", 6, 6, 0);
    ("ShowMoreAgentsOverview", 6, 6, 0);
    ("SideChatArchived", 6, 6, 0);
    ("SidebarDiffLoaded", 6, 6, 0);
    ("SidebarFilesLoaded", 6, 6, 0);
    ("StartupThreadStarted", 6, 6, 0);
    ("StopCommitAnimation", 6, 6, 0);
    ("SwitchToDaybreakModel", 6, 6, 0);
    ("SyntaxThemePreviewed", 6, 6, 0);
    ("TerminalTitleSetup", 6, 6, 0);
    ("ThreadHistoryEntryResponse", 6, 6, 0);
    ("TranscriptCopyClosed", 6, 6, 0);
    ("UpdateApprovalsReviewer", 6, 6, 0);
    ("UpdateLunaReserveReasoning", 6, 6, 0);
    ("UserVerificationApproved", 6, 6, 0);
    ("UserVerificationFinished", 6, 6, 0);
    ("AccountEmailLoaded", 5, 5, 0);
    ("ApplyBackendBannerFallback", 5, 5, 0);
    ("BeginInitialHistoryReplayBuffer", 5, 5, 0);
    ("ChangeWorkingDirectory", 5, 5, 0);
    ("ChooseCloudEnvironment", 5, 5, 0);
    ("ConfigToggleSaved", 5, 5, 0);
    ("ContinueMisalignment", 5, 5, 0);
    ("ContinueProviderChat", 5, 5, 0);
    ("DiscardCloudFragment", 5, 5, 0);
    ("EndInitialHistoryReplayBuffer", 5, 5, 0);
    ("FetchPluginDetail", 5, 5, 0);
    ("FetchPluginsList", 5, 5, 0);
    ("FinishPromptRevert", 5, 5, 0);
    ("FullscreenTranscriptSelected", 5, 5, 0);
    ("LaunchExternalEditor", 5, 5, 0);
    ("ManagedWorktreesLoaded", 5, 5, 0);
    ("OpenDaemonMenu", 5, 5, 0);
    ("OpenFeedback", 5, 5, 0);
    ("OpenFeedbackConsent", 5, 5, 0);
    ("OpenFeedbackNote", 5, 5, 0);
    ("OpenPluginDetailLoading", 5, 5, 0);
    ("OpenRateLimitResetConfirmation", 5, 5, 0);
    ("OpenStatuslinePicker", 5, 5, 0);
    ("OpenThreadLink", 5, 5, 0);
    ("PersistModelMigrationPromptAcknowledged", 5, 5, 0);
    ("PersistRealtimeDevice", 5, 5, 0);
    ("PersistRealtimeInputChannel", 5, 5, 0);
    ("PersistRealtimeVoiceSelection", 5, 5, 0);
    ("PetDisabled", 5, 5, 0);
    ("RecapGenerated", 5, 5, 0);
    ("RefreshConnectors", 5, 5, 0);
    ("RefreshWindowsSandbox", 5, 5, 0);
    ("ResetMemories", 5, 5, 0);
    ("ResetRemovedVoice", 5, 5, 0);
    ("RestoreBackgroundTerminals", 5, 5, 0);
    ("ReviewMisalignment", 5, 5, 0);
    ("SaveReasoningSummary", 5, 5, 0);
    ("SetAppEnabled", 5, 5, 0);
    ("SetPluginEnabled", 5, 5, 0);
    ("StartCloudConversation", 5, 5, 0);
    ("StartMcpLogin", 5, 5, 0);
    ("StartQueuedSavedChat", 5, 5, 0);
    ("StopRealtimeConversation", 5, 5, 0);
    ("SuggestThreadName", 5, 5, 0);
    ("SyncThreadGitBranch", 5, 5, 0);
    ("TerminalTitleSetupCancelled", 5, 5, 0);
    ("ThreadNameSaved", 5, 5, 0);
    ("ThreadTitleStarted", 5, 5, 0);
    ("ToggleAgentsOverviewPin", 5, 5, 0);
    ("UpdateFeatureFlags", 5, 5, 0);
    ("UpdateMemorySettings", 5, 5, 0);
    ("AgentsOverviewGroupsUpdated", 4, 4, 0);
    ("BackfillResumedSubagents", 4, 4, 0);
    ("BackgroundVoiceError", 4, 4, 0);
    ("BeginThreadSwitchHistoryReplayBuffer", 4, 4, 0);
    ("ClearThreadGoal", 4, 4, 0);
    ("CloudAccountAccessLost", 4, 4, 0);
    ("CloudAccountLoginChecked", 4, 4, 0);
    ("CommitPendingUsageOutput", 4, 4, 0);
    ("ConfirmSafetyBufferedRetry", 4, 4, 0);
    ("ContinueSafetyRecourse", 4, 4, 0);
    ("CyberModelAutoReviewNotice", 4, 4, 0);
    ("DiscoverSidebarAgents", 4, 4, 0);
    ("ExitFromReconnect", 4, 4, 0);
    ("FatalExitRequest", 4, 4, 0);
    ("FeedbackSubmitted", 4, 4, 0);
    ("FetchExperimentalFeatures", 4, 4, 0);
    ("FetchPluginInstall", 4, 4, 0);
    ("FocusCloudTask", 4, 4, 0);
    ("GenerateRecap", 4, 4, 0);
    ("McpServerNamesLoaded", 4, 4, 0);
    ("NewSessionInCurrentWorktree", 4, 4, 0);
    ("OpenAdvancedReasoningPopup", 4, 4, 0);
    ("OpenAllModelsPopup", 4, 4, 0);
    ("OpenDiff", 4, 4, 0);
    ("OpenExternalAgentConfigMigration", 4, 4, 0);
    ("OpenKeymapActionMenu", 4, 4, 0);
    ("OpenMarketplaceAddPrompt", 4, 4, 0);
    ("OpenPluginInstallLoading", 4, 4, 0);
    ("OpenReviewBranchPicker", 4, 4, 0);
    ("OpenReviewCustomPrompt", 4, 4, 0);
    ("OpenThreadGoalEditor", 4, 4, 0);
    ("PetSelected", 4, 4, 0);
    ("RealtimeSleepStopTimeout", 4, 4, 0);
    ("RealtimeWebrtcConnected", 4, 4, 0);
    ("RemoteControl", 4, 4, 0);
    ("RemoteControlFinished", 4, 4, 0);
    ("RemoteControlForBackend", 4, 4, 0);
    ("RequestOlderScrollbackHistory", 4, 4, 0);
    ("ResetTranscriptForThreadSwitchPreservingScreen", 4, 4, 0);
    ("RetryReconnect", 4, 4, 0);
    ("SaveExperimentalFeatures", 4, 4, 0);
    ("SavedChatReleased", 4, 4, 0);
    ("SendConfigTestNotification", 4, 4, 0);
    ("SetHookEnabled", 4, 4, 0);
    ("ShowManagedWorktreeActions", 4, 4, 0);
    ("StatusLineBranchUpdated", 4, 4, 0);
    ("StatusLineGitSummaryUpdated", 4, 4, 0);
    ("StatusLineSetupCancelled", 4, 4, 0);
    ("StatusLineWorkspaceHeadlineUpdated", 4, 4, 0);
    ("SubmitUserMessageWithMode", 4, 4, 0);
    ("TestConfigNotification", 4, 4, 0);
    ("ThreadInterruptFailed", 4, 4, 0);
    ("ThreadUsageLoaded", 4, 4, 0);
    ("ToggleCloudServiceTier", 4, 4, 0);
    ("TrustHook", 4, 4, 0);
    ("AgentsOverviewUsageLoaded", 3, 3, 0);
    ("ApproveRecentAutoReviewDenial", 3, 3, 0);
    ("ArchivePrimaryChecked", 3, 3, 0);
    ("ArchiveSideThread", 3, 3, 0);
    ("BackgroundTerminalsLoaded", 3, 3, 0);
    ("CloseStatuslinePicker", 3, 3, 0);
    ("CloudFeedbackReady", 3, 3, 0);
    ("CloudRealtimeAttached", 3, 3, 0);
    ("CommitPendingUsageOutputAfterStreamShutdown", 3, 3, 0);
    ("ConfirmDaemonRestart", 3, 3, 0);
    ("ConfirmedEmbeddedExit", 3, 3, 0);
    ("FetchMarketplaceAdd", 3, 3, 0);
    ("FetchMarketplaceRemove", 3, 3, 0);
    ("FetchMarketplaceUpgrade", 3, 3, 0);
    ("FetchPluginUninstall", 3, 3, 0);
    ("FileSearchResult", 3, 3, 0);
    ("FocusParentAfterAgentReplay", 3, 3, 0);
    ("FullScreenUserVerificationRequest", 3, 3, 0);
    ("GuardAgentsTaskKey", 3, 3, 0);
    ("HookTrusted", 3, 3, 0);
    ("OpenCloudPluginDetail", 3, 3, 0);
    ("OpenCloudPluginsList", 3, 3, 0);
    ("OpenDesktopThread", 3, 3, 0);
    ("OpenKeymapDebug", 3, 3, 0);
    ("OpenKeymapReplaceBindingMenu", 3, 3, 0);
    ("OpenMarketplaceAddLoading", 3, 3, 0);
    ("OpenMarketplaceRemoveLoading", 3, 3, 0);
    ("OpenMarketplaceUpgradeLoading", 3, 3, 0);
    ("OpenOrganizationAnnouncement", 3, 3, 0);
    ("OpenPluginUninstallLoading", 3, 3, 0);
    ("OpenQuickDialSavePicker", 3, 3, 0);
    ("OpenRealtimeInputChannels", 3, 3, 0);
    ("PersistRateLimitSwitchPromptHidden", 3, 3, 0);
    ("PetSelectionLoaded", 3, 3, 0);
    ("PluginInstallAuthAdvance", 3, 3, 0);
    ("PluginUninstallLoaded", 3, 3, 0);
    ("PluginsChecked", 3, 3, 0);
    ("RateLimitResetCreditConsumed", 3, 3, 0);
    ("RealtimeConversationStateChanged", 3, 3, 0);
    ("RealtimeDevicesListed", 3, 3, 0);
    ("RealtimeVoiceSaved", 3, 3, 0);
    ("RealtimeVoicesLoaded", 3, 3, 0);
    ("RealtimeWebrtcOfferCreated", 3, 3, 0);
    ("RemoveManagedWorktree", 3, 3, 0);
    ("ReplayAgentApprovals", 3, 3, 0);
    ("RequestSideArchive", 3, 3, 0);
    ("RetryCloudTask", 3, 3, 0);
    ("RunDaemonRestart", 3, 3, 0);
    ("SetSkillEnabled", 3, 3, 0);
    ("SideReplaySkillsLoaded", 3, 3, 0);
    ("StatuslinePicker", 3, 3, 0);
    ("SyncModelCatalog", 3, 3, 0);
    ("TerminalTitleSetupPreview", 3, 3, 0);
    ("TrustHooks", 3, 3, 0);
    ("TurnTipReady", 3, 3, 0);
    ("AddCreditsNudgeEmailFinished", 2, 2, 0);
    ("AgentsOverviewSearchPage", 2, 2, 0);
    ("BrowseManagedWorktrees", 2, 2, 0);
    ("CloseMisalignmentReview", 2, 2, 0);
    ("CloudRealtimeStopFailed", 2, 2, 0);
    ("ConfirmManagedWorktreeRemoval", 2, 2, 0);
    ("FetchHooksList", 2, 2, 0);
    ("HooksLoaded", 2, 2, 0);
    ("ManageSkillsClosed", 2, 2, 0);
    ("ManagedWorktreeRemoved", 2, 2, 0);
    ("MarketplaceAddLoaded", 2, 2, 0);
    ("MarketplaceRemoveLoaded", 2, 2, 0);
    ("MarketplaceUpgradeLoaded", 2, 2, 0);
    ("OpenAppLink", 2, 2, 0);
    ("OpenManageSkillsPopup", 2, 2, 0);
    ("OpenMarketplaceRemoveConfirm", 2, 2, 0);
    ("OpenSkillsList", 2, 2, 0);
    ("PetPreviewLoaded", 2, 2, 0);
    ("PetPreviewRequested", 2, 2, 0);
    ("PluginDetailLoaded", 2, 2, 0);
    ("PluginInstallAuthAbandon", 2, 2, 0);
    ("PluginInstallLoaded", 2, 2, 0);
    ("RecallQuickDial", 2, 2, 0);
    ("RefreshViewedThread", 2, 2, 0);
    ("SidePanePressAfterReplay", 2, 2, 0);
    ("UpdateRateLimitSwitchPromptHidden", 2, 2, 0);
  ]

let total_occurrences = 3599
let embodied_occurrences = 3599
let residual_occurrences = 0
let upstream_files = 393
let embodied_files = 393
let upstream_variants = 391

let census_pins_hold =
  List.length variant_ledger = upstream_variants
  && List.fold_left (fun acc (_, t, _, _) -> acc + t) 0
       variant_ledger
     = total_occurrences
  && List.fold_left (fun acc (_, _, e, _) -> acc + e) 0
       variant_ledger
     = embodied_occurrences
  && List.fold_left (fun acc (_, _, _, r) -> acc + r) 0
       variant_ledger
     = residual_occurrences
  && embodied_occurrences + residual_occurrences
     = total_occurrences
  && List.for_all
       (fun (variant, total, embodied, residual) ->
         embodied + residual = total
         && S.count_variant variant + S2.count_variant variant
            + S3.count_variant variant + S4.count_variant variant
            + S5.count_variant variant
            = embodied
         && Codex_app_event.is_variant variant)
       variant_ledger
  && List.length S.embodied_entries
     + List.length S2.embodied_entries
     + List.length S3.embodied_entries
     + List.length S4.embodied_entries
     + List.length S5.embodied_entries
     = embodied_occurrences
  && List.length
       (List.sort_uniq String.compare
          (S.distinct_files @ S2.distinct_files @ S3.distinct_files
           @ S4.distinct_files @ S5.distinct_files))
     = embodied_files
