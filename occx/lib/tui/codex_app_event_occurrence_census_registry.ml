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
   .. src/app/view_routing.rs:297).  Embodied
   2,100, residual 1,499; next occurrence
   src/app/view_routing.rs:300
   AppEvent::StatusLineWorkspaceHeadlineUpdated.  No cross-track sums;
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

(* (variant, upstream total, embodied, residual),
   ordered by total descending, then name. *)
let variant_ledger =
  [
    ("InsertHistoryCell", 353, 178, 175);
    ("CodexOp", 151, 96, 55);
    ("SubmitThreadOp", 79, 34, 45);
    ("Dot", 70, 58, 12);
    ("RefreshThreadUsage", 58, 4, 54);
    ("SettingsSelectionClosed", 52, 13, 39);
    ("FollowTranscript", 48, 9, 39);
    ("Exit", 46, 34, 12);
    ("RateLimitsLoaded", 36, 35, 1);
    ("FetchModels", 33, 24, 9);
    ("StartFileSearch", 31, 7, 24);
    ("SelectAgentsOverviewThread", 30, 30, 0);
    ("ForkCurrentSession", 29, 21, 8);
    ("CopySelection", 27, 2, 25);
    ("RefreshRateLimits", 27, 5, 22);
    ("UpdateReasoningEffort", 26, 9, 17);
    ("NewSession", 24, 12, 12);
    ("SaveConfigPreference", 24, 6, 18);
    ("UpdateModel", 24, 12, 12);
    ("OpenUrlInBrowser", 23, 3, 20);
    ("SelectSessionModel", 23, 9, 14);
    ("ModelsLoaded", 22, 15, 7);
    ("ApplyModelSelection", 20, 8, 12);
    ("ConsolidateAgentMessage", 20, 10, 10);
    ("OpenAnalytics", 19, 10, 9);
    ("PersistModelSelection", 19, 9, 10);
    ("OpenResumePicker", 18, 12, 6);
    ("ExportTranscript", 17, 6, 11);
    ("KeymapCaptured", 17, 8, 9);
    ("ResumeSessionByIdOrName", 17, 12, 5);
    ("AppendMessageHistoryEntry", 16, 6, 10);
    ("ApplyAdvancedReasoning", 16, 8, 8);
    ("AstraSelectedFromModelPicker", 16, 10, 6);
    ("LookupMessageHistoryEntry", 16, 5, 11);
    ("NewAgentsOverviewSession", 16, 16, 0);
    ("OlderThreadHistoryLoaded", 16, 16, 0);
    ("OpenConfigEditor", 16, 5, 11);
    ("SetThreadGoalDraft", 16, 5, 11);
    ("ClearUi", 15, 6, 9);
    ("OpenPermissionsPopup", 15, 5, 10);
    ("RevertSessionForPromptEdit", 15, 14, 1);
    ("SearchAgentsOverview", 15, 15, 0);
    ("DynamicToolThreadStarted", 14, 12, 2);
    ("FetchPermissionProfiles", 14, 4, 10);
    ("OpenApprovalsPopup", 14, 3, 11);
    ("RunAgentsOverviewAction", 14, 14, 0);
    ("SelectPermissionProfile", 14, 3, 11);
    ("StartManagedWorktree", 14, 10, 4);
    ("DynamicToolCallCompleted", 13, 13, 0);
    ("OpenReasoningPopup", 13, 2, 11);
    ("Provider", 13, 11, 2);
    ("SidebarDocumentLoaded", 13, 13, 0);
    ("UpdatePlanModeReasoningEffort", 13, 3, 10);
    ("UpdateWarnings", 13, 2, 11);
    ("AgentsOverviewThreadsLoaded", 12, 12, 0);
    ("ApplyPermissionShortcut", 12, 4, 8);
    ("PersistPlanModeReasoningEffort", 12, 5, 7);
    ("PluginMentionsLoaded", 12, 10, 2);
    ("RenameAgentsOverviewThread", 12, 12, 0);
    ("ResumeBackendSession", 12, 12, 0);
    ("SidebarDocumentResolved", 12, 12, 0);
    ("StartSide", 12, 9, 3);
    ("ApiKeyCompatModelsLoaded", 11, 9, 2);
    ("CheckRecap", 11, 11, 0);
    ("ConsolidateProposedPlan", 11, 6, 5);
    ("DynamicToolResumeFailed", 11, 7, 4);
    ("FetchInstalledConnectorMentions", 11, 5, 6);
    ("PermissionProfilesLoaded", 11, 5, 6);
    ("SelectAgentThread", 11, 8, 3);
    ("SettingsSelectionSettled", 11, 8, 3);
    ("BeginWindowsSandboxLegacySetup", 10, 4, 6);
    ("ForkAgentsOverviewThread", 10, 10, 0);
    ("GeneratedThreadTitle", 10, 10, 0);
    ("HideAgentsOverviewThread", 10, 10, 0);
    ("LookupMessageHistoryBatch", 10, 4, 6);
    ("OpenAgentsOverviewFromKey", 10, 5, 5);
    ("OpenQuickDialEditor", 10, 1, 9);
    ("OpenRateLimitResetCredits", 10, 1, 9);
    ("OpenRealtimeSettings", 10, 3, 7);
    ("PersistServiceTierSelection", 10, 4, 6);
    ("RecapStarted", 10, 10, 0);
    ("RefreshCloudPluginPicker", 10, 7, 3);
    ("ResolveCloudTaskRead", 10, 9, 1);
    ("ResumeQueuedInput", 10, 5, 5);
    ("SetThreadGoalStatus", 10, 4, 6);
    ("TaskSearchResult", 10, 4, 6);
    ("AgentPickerThreadsLoaded", 9, 9, 0);
    ("ArchiveFinished", 9, 9, 0);
    ("FetchConnectorsList", 9, 4, 5);
    ("FetchMcpInventory", 9, 4, 5);
    ("ImagesPrepared", 9, 1, 8);
    ("InsertRecoveredHistoryCell", 9, 5, 4);
    ("OpenSidebarAgent", 9, 9, 0);
    ("PersistDaybreakSelection", 9, 4, 5);
    ("SkillsListLoaded", 9, 8, 1);
    ("StartCommitAnimation", 9, 6, 3);
    ("StatusLineSetup", 9, 5, 4);
    ("SubmitFeedback", 9, 1, 8);
    ("SyntaxThemeSelected", 9, 6, 3);
    ("SystemSleep", 9, 1, 8);
    ("YearRecap", 9, 2, 7);
    ("BeginWindowsSandboxElevatedSetup", 8, 3, 5);
    ("ChooseNewSessionCheckout", 8, 6, 2);
    ("ConfiguredPetLoaded", 8, 1, 7);
    ("ConfirmAgentsOverviewAction", 8, 8, 0);
    ("ConfirmDaemonUpdate", 8, 8, 0);
    ("CorrectFlushedAgentMessage", 8, 5, 3);
    ("FetchMcpServerNames", 8, 2, 6);
    ("OpenAgentsOverview", 8, 5, 3);
    ("OpenPlanReasoningScopePrompt", 8, 2, 6);
    ("OpenSidebarDocument", 8, 8, 0);
    ("OpenTranscriptExportFilePrompt", 8, 1, 7);
    ("OpenWarnings", 8, 6, 2);
    ("PluginsLoaded", 8, 7, 1);
    ("RealtimeCallCreated", 8, 7, 1);
    ("ResetTranscriptForThreadSwitch", 8, 6, 2);
    ("RetrySafetyBufferedTurn", 8, 3, 5);
    ("RunningTaskExit", 8, 8, 0);
    ("SavedChatPrepared", 8, 8, 0);
    ("SavedSideChatsLoaded", 8, 8, 0);
    ("SendAddCreditsNudgeEmail", 8, 1, 7);
    ("StatuslineRead", 8, 5, 3);
    ("TaskToolsAvailable", 8, 8, 0);
    ("ThreadReplayFinished", 8, 8, 0);
    ("ThreadViewEvent", 8, 6, 2);
    ("VoiceControl", 8, 5, 3);
    ("AgentsOverviewWorktreeCreated", 7, 7, 0);
    ("ArchiveCurrentThread", 7, 5, 2);
    ("CloudAccountSkillsLoaded", 7, 7, 0);
    ("CompleteBackgroundCommand", 7, 3, 4);
    ("CycleNewConversationBackend", 7, 6, 1);
    ("EnableWindowsSandboxForAgentMode", 7, 6, 1);
    ("ForkAgentsOverviewThreadReady", 7, 7, 0);
    ("ImplementPlanInFreshSession", 7, 5, 2);
    ("InstalledConnectorMentionsLoaded", 7, 5, 2);
    ("KeymapCleared", 7, 5, 2);
    ("ManagedWorktreeAction", 7, 1, 6);
    ("OpenFullAccessConfirmation", 7, 1, 6);
    ("OpenPluginsList", 7, 1, 6);
    ("OpenWindowsSandboxEnablePrompt", 7, 2, 5);
    ("RealtimeSessionLockStopped", 7, 1, 6);
    ("RefreshCloudSkillPicker", 7, 4, 3);
    ("RefreshStatusLineWorkspaceHeadline", 7, 3, 4);
    ("ResolvePermissionProfile", 7, 3, 4);
    ("ResumeUnarchivedThread", 7, 7, 0);
    ("SaveQuickDial", 7, 2, 5);
    ("ScopedModelPicker", 7, 3, 4);
    ("SelectTranscriptCopy", 7, 4, 3);
    ("SideChatRemovalFinished", 7, 7, 0);
    ("SideCreated", 7, 7, 0);
    ("StopAgentsOverviewThread", 7, 7, 0);
    ("UpdateActivePermissionProfile", 7, 4, 3);
    ("UpdateAskForApprovalPolicy", 7, 4, 3);
    ("AgentsOverviewPinToggled", 6, 6, 0);
    ("BackendCompletion", 6, 4, 2);
    ("CheckPlugins", 6, 1, 5);
    ("ChooseStatuslineProvider", 6, 6, 0);
    ("CommitRealtimeTranscriptHistory", 6, 3, 3);
    ("ConfirmQuickDial", 6, 1, 5);
    ("ConnectorsLoaded", 6, 4, 2);
    ("ConsumeRateLimitResetCredit", 6, 1, 5);
    ("CopyWarning", 6, 2, 4);
    ("CreateCustomStatusline", 6, 5, 1);
    ("DeleteCurrentThread", 6, 3, 3);
    ("DiffResult", 6, 6, 0);
    ("DisableUnavailableDaybreak", 6, 4, 2);
    ("EnableFeatureForNewThreads", 6, 3, 3);
    ("FullScreenApprovalRequest", 6, 3, 3);
    ("Logout", 6, 2, 4);
    ("ManagedWorktreeCreated", 6, 6, 0);
    ("McpInventoryLoaded", 6, 5, 1);
    ("McpLoginStarted", 6, 6, 0);
    ("NewAgentsOverviewWorktree", 6, 6, 0);
    ("OpenAgentPicker", 6, 5, 1);
    ("OpenKeymapCapture", 6, 2, 4);
    ("OpenModelSidebarDocument", 6, 5, 1);
    ("OpenRealtimeDevicePicker", 6, 1, 5);
    ("OpenRealtimeSoundDevices", 6, 1, 5);
    ("OpenRealtimeVoices", 6, 4, 2);
    ("OpenReviewCommitPicker", 6, 2, 4);
    ("OpenThreadGoalMenu", 6, 2, 4);
    ("OpenWindowsSandboxFallbackPrompt", 6, 4, 2);
    ("PersistAgentsOverviewGrouping", 6, 6, 0);
    ("PluginRemoteSectionsLoaded", 6, 5, 1);
    ("RawOutputModeChanged", 6, 2, 4);
    ("RefreshConfigReasoningSummary", 6, 5, 1);
    ("RefreshPluginMentions", 6, 3, 3);
    ("RunDaemonUpdate", 6, 6, 0);
    ("SecuritySetupLoaded", 6, 5, 1);
    ("ShowMoreAgentsOverview", 6, 6, 0);
    ("SideChatArchived", 6, 6, 0);
    ("SidebarDiffLoaded", 6, 6, 0);
    ("SidebarFilesLoaded", 6, 6, 0);
    ("StartupThreadStarted", 6, 6, 0);
    ("StopCommitAnimation", 6, 3, 3);
    ("SwitchToDaybreakModel", 6, 2, 4);
    ("SyntaxThemePreviewed", 6, 2, 4);
    ("TerminalTitleSetup", 6, 5, 1);
    ("ThreadHistoryEntryResponse", 6, 6, 0);
    ("TranscriptCopyClosed", 6, 2, 4);
    ("UpdateApprovalsReviewer", 6, 3, 3);
    ("UpdateLunaReserveReasoning", 6, 4, 2);
    ("UserVerificationApproved", 6, 5, 1);
    ("UserVerificationFinished", 6, 6, 0);
    ("AccountEmailLoaded", 5, 5, 0);
    ("ApplyBackendBannerFallback", 5, 3, 2);
    ("BeginInitialHistoryReplayBuffer", 5, 5, 0);
    ("ChangeWorkingDirectory", 5, 2, 3);
    ("ChooseCloudEnvironment", 5, 4, 1);
    ("ConfigToggleSaved", 5, 4, 1);
    ("ContinueMisalignment", 5, 2, 3);
    ("ContinueProviderChat", 5, 5, 0);
    ("DiscardCloudFragment", 5, 3, 2);
    ("EndInitialHistoryReplayBuffer", 5, 5, 0);
    ("FetchPluginDetail", 5, 1, 4);
    ("FetchPluginsList", 5, 3, 2);
    ("FinishPromptRevert", 5, 5, 0);
    ("FullscreenTranscriptSelected", 5, 4, 1);
    ("LaunchExternalEditor", 5, 4, 1);
    ("ManagedWorktreesLoaded", 5, 4, 1);
    ("OpenDaemonMenu", 5, 4, 1);
    ("OpenFeedback", 5, 3, 2);
    ("OpenFeedbackConsent", 5, 1, 4);
    ("OpenFeedbackNote", 5, 1, 4);
    ("OpenPluginDetailLoading", 5, 1, 4);
    ("OpenRateLimitResetConfirmation", 5, 1, 4);
    ("OpenStatuslinePicker", 5, 4, 1);
    ("OpenThreadLink", 5, 4, 1);
    ("PersistModelMigrationPromptAcknowledged", 5, 5, 0);
    ("PersistRealtimeDevice", 5, 2, 3);
    ("PersistRealtimeInputChannel", 5, 2, 3);
    ("PersistRealtimeVoiceSelection", 5, 3, 2);
    ("PetDisabled", 5, 2, 3);
    ("RecapGenerated", 5, 5, 0);
    ("RefreshConnectors", 5, 1, 4);
    ("RefreshWindowsSandbox", 5, 2, 3);
    ("ResetMemories", 5, 3, 2);
    ("ResetRemovedVoice", 5, 5, 0);
    ("RestoreBackgroundTerminals", 5, 4, 1);
    ("ReviewMisalignment", 5, 3, 2);
    ("SaveReasoningSummary", 5, 3, 2);
    ("SetAppEnabled", 5, 2, 3);
    ("SetPluginEnabled", 5, 2, 3);
    ("StartCloudConversation", 5, 5, 0);
    ("StartMcpLogin", 5, 2, 3);
    ("StartQueuedSavedChat", 5, 5, 0);
    ("StopRealtimeConversation", 5, 2, 3);
    ("SuggestThreadName", 5, 2, 3);
    ("SyncThreadGitBranch", 5, 3, 2);
    ("TerminalTitleSetupCancelled", 5, 4, 1);
    ("ThreadNameSaved", 5, 5, 0);
    ("ThreadTitleStarted", 5, 5, 0);
    ("ToggleAgentsOverviewPin", 5, 5, 0);
    ("UpdateFeatureFlags", 5, 2, 3);
    ("UpdateMemorySettings", 5, 3, 2);
    ("AgentsOverviewGroupsUpdated", 4, 4, 0);
    ("BackfillResumedSubagents", 4, 4, 0);
    ("BackgroundVoiceError", 4, 1, 3);
    ("BeginThreadSwitchHistoryReplayBuffer", 4, 4, 0);
    ("ClearThreadGoal", 4, 2, 2);
    ("CloudAccountAccessLost", 4, 4, 0);
    ("CloudAccountLoginChecked", 4, 4, 0);
    ("CommitPendingUsageOutput", 4, 1, 3);
    ("ConfirmSafetyBufferedRetry", 4, 2, 2);
    ("ContinueSafetyRecourse", 4, 3, 1);
    ("CyberModelAutoReviewNotice", 4, 4, 0);
    ("DiscoverSidebarAgents", 4, 4, 0);
    ("ExitFromReconnect", 4, 3, 1);
    ("FatalExitRequest", 4, 4, 0);
    ("FeedbackSubmitted", 4, 4, 0);
    ("FetchExperimentalFeatures", 4, 1, 3);
    ("FetchPluginInstall", 4, 1, 3);
    ("FocusCloudTask", 4, 4, 0);
    ("GenerateRecap", 4, 2, 2);
    ("McpServerNamesLoaded", 4, 4, 0);
    ("NewSessionInCurrentWorktree", 4, 2, 2);
    ("OpenAdvancedReasoningPopup", 4, 1, 3);
    ("OpenAllModelsPopup", 4, 1, 3);
    ("OpenDiff", 4, 3, 1);
    ("OpenExternalAgentConfigMigration", 4, 2, 2);
    ("OpenKeymapActionMenu", 4, 2, 2);
    ("OpenMarketplaceAddPrompt", 4, 1, 3);
    ("OpenPluginInstallLoading", 4, 1, 3);
    ("OpenReviewBranchPicker", 4, 2, 2);
    ("OpenReviewCustomPrompt", 4, 1, 3);
    ("OpenThreadGoalEditor", 4, 2, 2);
    ("PetSelected", 4, 1, 3);
    ("RealtimeSleepStopTimeout", 4, 1, 3);
    ("RealtimeWebrtcConnected", 4, 2, 2);
    ("RemoteControl", 4, 3, 1);
    ("RemoteControlFinished", 4, 4, 0);
    ("RemoteControlForBackend", 4, 4, 0);
    ("RequestOlderScrollbackHistory", 4, 4, 0);
    ("ResetTranscriptForThreadSwitchPreservingScreen", 4, 4, 0);
    ("RetryReconnect", 4, 2, 2);
    ("SaveExperimentalFeatures", 4, 1, 3);
    ("SavedChatReleased", 4, 4, 0);
    ("SendConfigTestNotification", 4, 4, 0);
    ("SetHookEnabled", 4, 2, 2);
    ("ShowManagedWorktreeActions", 4, 1, 3);
    ("StatusLineBranchUpdated", 4, 3, 1);
    ("StatusLineGitSummaryUpdated", 4, 2, 2);
    ("StatusLineSetupCancelled", 4, 2, 2);
    ("StatusLineWorkspaceHeadlineUpdated", 4, 3, 1);
    ("SubmitUserMessageWithMode", 4, 2, 2);
    ("TestConfigNotification", 4, 3, 1);
    ("ThreadInterruptFailed", 4, 4, 0);
    ("ThreadUsageLoaded", 4, 3, 1);
    ("ToggleCloudServiceTier", 4, 3, 1);
    ("TrustHook", 4, 1, 3);
    ("AgentsOverviewUsageLoaded", 3, 3, 0);
    ("ApproveRecentAutoReviewDenial", 3, 2, 1);
    ("ArchivePrimaryChecked", 3, 3, 0);
    ("ArchiveSideThread", 3, 2, 1);
    ("BackgroundTerminalsLoaded", 3, 2, 1);
    ("CloseStatuslinePicker", 3, 3, 0);
    ("CloudFeedbackReady", 3, 3, 0);
    ("CloudRealtimeAttached", 3, 3, 0);
    ("CommitPendingUsageOutputAfterStreamShutdown", 3, 1, 2);
    ("ConfirmDaemonRestart", 3, 3, 0);
    ("ConfirmedEmbeddedExit", 3, 3, 0);
    ("FetchMarketplaceAdd", 3, 1, 2);
    ("FetchMarketplaceRemove", 3, 1, 2);
    ("FetchMarketplaceUpgrade", 3, 1, 2);
    ("FetchPluginUninstall", 3, 1, 2);
    ("FileSearchResult", 3, 2, 1);
    ("FocusParentAfterAgentReplay", 3, 3, 0);
    ("FullScreenUserVerificationRequest", 3, 1, 2);
    ("GuardAgentsTaskKey", 3, 3, 0);
    ("HookTrusted", 3, 3, 0);
    ("OpenCloudPluginDetail", 3, 1, 2);
    ("OpenCloudPluginsList", 3, 1, 2);
    ("OpenDesktopThread", 3, 1, 2);
    ("OpenKeymapDebug", 3, 2, 1);
    ("OpenKeymapReplaceBindingMenu", 3, 2, 1);
    ("OpenMarketplaceAddLoading", 3, 1, 2);
    ("OpenMarketplaceRemoveLoading", 3, 1, 2);
    ("OpenMarketplaceUpgradeLoading", 3, 1, 2);
    ("OpenOrganizationAnnouncement", 3, 1, 2);
    ("OpenPluginUninstallLoading", 3, 1, 2);
    ("OpenQuickDialSavePicker", 3, 1, 2);
    ("OpenRealtimeInputChannels", 3, 1, 2);
    ("PersistRateLimitSwitchPromptHidden", 3, 2, 1);
    ("PetSelectionLoaded", 3, 3, 0);
    ("PluginInstallAuthAdvance", 3, 1, 2);
    ("PluginUninstallLoaded", 3, 3, 0);
    ("PluginsChecked", 3, 2, 1);
    ("RateLimitResetCreditConsumed", 3, 3, 0);
    ("RealtimeConversationStateChanged", 3, 1, 2);
    ("RealtimeDevicesListed", 3, 3, 0);
    ("RealtimeVoiceSaved", 3, 3, 0);
    ("RealtimeVoicesLoaded", 3, 3, 0);
    ("RealtimeWebrtcOfferCreated", 3, 1, 2);
    ("RemoveManagedWorktree", 3, 1, 2);
    ("ReplayAgentApprovals", 3, 3, 0);
    ("RequestSideArchive", 3, 2, 1);
    ("RetryCloudTask", 3, 3, 0);
    ("RunDaemonRestart", 3, 3, 0);
    ("SetSkillEnabled", 3, 2, 1);
    ("SideReplaySkillsLoaded", 3, 3, 0);
    ("StatuslinePicker", 3, 3, 0);
    ("SyncModelCatalog", 3, 1, 2);
    ("TerminalTitleSetupPreview", 3, 2, 1);
    ("TrustHooks", 3, 1, 2);
    ("TurnTipReady", 3, 3, 0);
    ("AddCreditsNudgeEmailFinished", 2, 2, 0);
    ("AgentsOverviewSearchPage", 2, 2, 0);
    ("BrowseManagedWorktrees", 2, 1, 1);
    ("CloseMisalignmentReview", 2, 1, 1);
    ("CloudRealtimeStopFailed", 2, 2, 0);
    ("ConfirmManagedWorktreeRemoval", 2, 1, 1);
    ("FetchHooksList", 2, 1, 1);
    ("HooksLoaded", 2, 2, 0);
    ("ManageSkillsClosed", 2, 1, 1);
    ("ManagedWorktreeRemoved", 2, 2, 0);
    ("MarketplaceAddLoaded", 2, 2, 0);
    ("MarketplaceRemoveLoaded", 2, 2, 0);
    ("MarketplaceUpgradeLoaded", 2, 2, 0);
    ("OpenAppLink", 2, 1, 1);
    ("OpenManageSkillsPopup", 2, 1, 1);
    ("OpenMarketplaceRemoveConfirm", 2, 1, 1);
    ("OpenSkillsList", 2, 1, 1);
    ("PetPreviewLoaded", 2, 1, 1);
    ("PetPreviewRequested", 2, 1, 1);
    ("PluginDetailLoaded", 2, 2, 0);
    ("PluginInstallAuthAbandon", 2, 1, 1);
    ("PluginInstallLoaded", 2, 2, 0);
    ("RecallQuickDial", 2, 1, 1);
    ("RefreshViewedThread", 2, 1, 1);
    ("SidePanePressAfterReplay", 2, 2, 0);
    ("UpdateRateLimitSwitchPromptHidden", 2, 1, 1);
  ]

let total_occurrences = 3599
let embodied_occurrences = 2100
let residual_occurrences = 1499
let upstream_files = 393
let embodied_files = 188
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
            + S3.count_variant variant
            = embodied
         && Codex_app_event.is_variant variant)
       variant_ledger
  && List.length S.embodied_entries
     + List.length S2.embodied_entries
     + List.length S3.embodied_entries
     = embodied_occurrences
  && List.length
       (List.sort_uniq String.compare
          (S.distinct_files @ S2.distinct_files @ S3.distinct_files))
     = embodied_files
