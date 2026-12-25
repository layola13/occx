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
   .. src/app/tests/mcp_login_tests.rs:297).  Embodied
   1,400, residual 2,199; next occurrence
   src/app/tests/mcp_login_tests.rs:315
   AppEvent::InsertHistoryCell.  No cross-track sums;
   this ledger counts event-dispatch branch occurrences
   only and says nothing about correctness, which the
   differential re-scan verifies.  ococ overlap
   registered only; no replacement. *)

module S =
  Codex_app_event_occurrence_account_status_to_event_dispatch_surface

module S2 =
  Codex_app_event_occurrence_event_dispatch_to_mcp_login_tests_surface

(* (variant, upstream total, embodied, residual),
   ordered by total descending, then name. *)
let variant_ledger =
  [
    ("InsertHistoryCell", 353, 55, 298);
    ("CodexOp", 151, 32, 119);
    ("SubmitThreadOp", 79, 3, 76);
    ("Dot", 70, 57, 13);
    ("RefreshThreadUsage", 58, 1, 57);
    ("SettingsSelectionClosed", 52, 9, 43);
    ("FollowTranscript", 48, 5, 43);
    ("Exit", 46, 23, 23);
    ("RateLimitsLoaded", 36, 17, 19);
    ("FetchModels", 33, 3, 30);
    ("StartFileSearch", 31, 5, 26);
    ("SelectAgentsOverviewThread", 30, 27, 3);
    ("ForkCurrentSession", 29, 14, 15);
    ("CopySelection", 27, 2, 25);
    ("RefreshRateLimits", 27, 4, 23);
    ("UpdateReasoningEffort", 26, 5, 21);
    ("NewSession", 24, 7, 17);
    ("SaveConfigPreference", 24, 6, 18);
    ("UpdateModel", 24, 7, 17);
    ("OpenUrlInBrowser", 23, 3, 20);
    ("SelectSessionModel", 23, 5, 18);
    ("ModelsLoaded", 22, 4, 18);
    ("ApplyModelSelection", 20, 5, 15);
    ("ConsolidateAgentMessage", 20, 5, 15);
    ("OpenAnalytics", 19, 5, 14);
    ("PersistModelSelection", 19, 7, 12);
    ("OpenResumePicker", 18, 10, 8);
    ("ExportTranscript", 17, 4, 13);
    ("KeymapCaptured", 17, 8, 9);
    ("ResumeSessionByIdOrName", 17, 4, 13);
    ("AppendMessageHistoryEntry", 16, 4, 12);
    ("ApplyAdvancedReasoning", 16, 4, 12);
    ("AstraSelectedFromModelPicker", 16, 9, 7);
    ("LookupMessageHistoryEntry", 16, 1, 15);
    ("NewAgentsOverviewSession", 16, 10, 6);
    ("OlderThreadHistoryLoaded", 16, 8, 8);
    ("OpenConfigEditor", 16, 4, 12);
    ("SetThreadGoalDraft", 16, 3, 13);
    ("ClearUi", 15, 2, 13);
    ("OpenPermissionsPopup", 15, 3, 12);
    ("RevertSessionForPromptEdit", 15, 8, 7);
    ("SearchAgentsOverview", 15, 15, 0);
    ("DynamicToolThreadStarted", 14, 5, 9);
    ("FetchPermissionProfiles", 14, 1, 13);
    ("OpenApprovalsPopup", 14, 2, 12);
    ("RunAgentsOverviewAction", 14, 13, 1);
    ("SelectPermissionProfile", 14, 2, 12);
    ("StartManagedWorktree", 14, 2, 12);
    ("DynamicToolCallCompleted", 13, 6, 7);
    ("OpenReasoningPopup", 13, 2, 11);
    ("Provider", 13, 11, 2);
    ("SidebarDocumentLoaded", 13, 12, 1);
    ("UpdatePlanModeReasoningEffort", 13, 2, 11);
    ("UpdateWarnings", 13, 2, 11);
    ("AgentsOverviewThreadsLoaded", 12, 6, 6);
    ("ApplyPermissionShortcut", 12, 2, 10);
    ("PersistPlanModeReasoningEffort", 12, 3, 9);
    ("PluginMentionsLoaded", 12, 5, 7);
    ("RenameAgentsOverviewThread", 12, 10, 2);
    ("ResumeBackendSession", 12, 10, 2);
    ("SidebarDocumentResolved", 12, 10, 2);
    ("StartSide", 12, 6, 6);
    ("ApiKeyCompatModelsLoaded", 11, 4, 7);
    ("CheckRecap", 11, 7, 4);
    ("ConsolidateProposedPlan", 11, 3, 8);
    ("DynamicToolResumeFailed", 11, 6, 5);
    ("FetchInstalledConnectorMentions", 11, 4, 7);
    ("PermissionProfilesLoaded", 11, 2, 9);
    ("SelectAgentThread", 11, 5, 6);
    ("SettingsSelectionSettled", 11, 2, 9);
    ("BeginWindowsSandboxLegacySetup", 10, 3, 7);
    ("ForkAgentsOverviewThread", 10, 10, 0);
    ("GeneratedThreadTitle", 10, 3, 7);
    ("HideAgentsOverviewThread", 10, 10, 0);
    ("LookupMessageHistoryBatch", 10, 1, 9);
    ("OpenAgentsOverviewFromKey", 10, 5, 5);
    ("OpenQuickDialEditor", 10, 1, 9);
    ("OpenRateLimitResetCredits", 10, 1, 9);
    ("OpenRealtimeSettings", 10, 2, 8);
    ("PersistServiceTierSelection", 10, 3, 7);
    ("RecapStarted", 10, 4, 6);
    ("RefreshCloudPluginPicker", 10, 1, 9);
    ("ResolveCloudTaskRead", 10, 7, 3);
    ("ResumeQueuedInput", 10, 2, 8);
    ("SetThreadGoalStatus", 10, 3, 7);
    ("TaskSearchResult", 10, 3, 7);
    ("AgentPickerThreadsLoaded", 9, 7, 2);
    ("ArchiveFinished", 9, 6, 3);
    ("FetchConnectorsList", 9, 4, 5);
    ("FetchMcpInventory", 9, 1, 8);
    ("ImagesPrepared", 9, 1, 8);
    ("InsertRecoveredHistoryCell", 9, 2, 7);
    ("OpenSidebarAgent", 9, 9, 0);
    ("PersistDaybreakSelection", 9, 2, 7);
    ("SkillsListLoaded", 9, 4, 5);
    ("StartCommitAnimation", 9, 2, 7);
    ("StatusLineSetup", 9, 5, 4);
    ("SubmitFeedback", 9, 1, 8);
    ("SyntaxThemeSelected", 9, 6, 3);
    ("SystemSleep", 9, 1, 8);
    ("YearRecap", 9, 2, 7);
    ("BeginWindowsSandboxElevatedSetup", 8, 3, 5);
    ("ChooseNewSessionCheckout", 8, 4, 4);
    ("ConfiguredPetLoaded", 8, 1, 7);
    ("ConfirmAgentsOverviewAction", 8, 8, 0);
    ("ConfirmDaemonUpdate", 8, 8, 0);
    ("CorrectFlushedAgentMessage", 8, 1, 7);
    ("FetchMcpServerNames", 8, 1, 7);
    ("OpenAgentsOverview", 8, 3, 5);
    ("OpenPlanReasoningScopePrompt", 8, 2, 6);
    ("OpenSidebarDocument", 8, 7, 1);
    ("OpenTranscriptExportFilePrompt", 8, 1, 7);
    ("OpenWarnings", 8, 5, 3);
    ("PluginsLoaded", 8, 3, 5);
    ("RealtimeCallCreated", 8, 2, 6);
    ("ResetTranscriptForThreadSwitch", 8, 4, 4);
    ("RetrySafetyBufferedTurn", 8, 2, 6);
    ("RunningTaskExit", 8, 7, 1);
    ("SavedChatPrepared", 8, 5, 3);
    ("SavedSideChatsLoaded", 8, 6, 2);
    ("SendAddCreditsNudgeEmail", 8, 1, 7);
    ("StatuslineRead", 8, 5, 3);
    ("TaskToolsAvailable", 8, 8, 0);
    ("ThreadReplayFinished", 8, 3, 5);
    ("ThreadViewEvent", 8, 3, 5);
    ("VoiceControl", 8, 2, 6);
    ("AgentsOverviewWorktreeCreated", 7, 7, 0);
    ("ArchiveCurrentThread", 7, 2, 5);
    ("CloudAccountSkillsLoaded", 7, 3, 4);
    ("CompleteBackgroundCommand", 7, 2, 5);
    ("CycleNewConversationBackend", 7, 5, 2);
    ("EnableWindowsSandboxForAgentMode", 7, 5, 2);
    ("ForkAgentsOverviewThreadReady", 7, 7, 0);
    ("ImplementPlanInFreshSession", 7, 2, 5);
    ("InstalledConnectorMentionsLoaded", 7, 3, 4);
    ("KeymapCleared", 7, 5, 2);
    ("ManagedWorktreeAction", 7, 1, 6);
    ("OpenFullAccessConfirmation", 7, 1, 6);
    ("OpenPluginsList", 7, 1, 6);
    ("OpenWindowsSandboxEnablePrompt", 7, 2, 5);
    ("RealtimeSessionLockStopped", 7, 1, 6);
    ("RefreshCloudSkillPicker", 7, 1, 6);
    ("RefreshStatusLineWorkspaceHeadline", 7, 2, 5);
    ("ResolvePermissionProfile", 7, 2, 5);
    ("ResumeUnarchivedThread", 7, 7, 0);
    ("SaveQuickDial", 7, 2, 5);
    ("ScopedModelPicker", 7, 2, 5);
    ("SelectTranscriptCopy", 7, 4, 3);
    ("SideChatRemovalFinished", 7, 4, 3);
    ("SideCreated", 7, 5, 2);
    ("StopAgentsOverviewThread", 7, 7, 0);
    ("UpdateActivePermissionProfile", 7, 4, 3);
    ("UpdateAskForApprovalPolicy", 7, 4, 3);
    ("AgentsOverviewPinToggled", 6, 6, 0);
    ("BackendCompletion", 6, 4, 2);
    ("CheckPlugins", 6, 1, 5);
    ("ChooseStatuslineProvider", 6, 6, 0);
    ("CommitRealtimeTranscriptHistory", 6, 2, 4);
    ("ConfirmQuickDial", 6, 1, 5);
    ("ConnectorsLoaded", 6, 4, 2);
    ("ConsumeRateLimitResetCredit", 6, 1, 5);
    ("CopyWarning", 6, 2, 4);
    ("CreateCustomStatusline", 6, 4, 2);
    ("DeleteCurrentThread", 6, 2, 4);
    ("DiffResult", 6, 3, 3);
    ("DisableUnavailableDaybreak", 6, 2, 4);
    ("EnableFeatureForNewThreads", 6, 3, 3);
    ("FullScreenApprovalRequest", 6, 1, 5);
    ("Logout", 6, 2, 4);
    ("ManagedWorktreeCreated", 6, 3, 3);
    ("McpInventoryLoaded", 6, 2, 4);
    ("McpLoginStarted", 6, 6, 0);
    ("NewAgentsOverviewWorktree", 6, 6, 0);
    ("OpenAgentPicker", 6, 3, 3);
    ("OpenKeymapCapture", 6, 2, 4);
    ("OpenModelSidebarDocument", 6, 5, 1);
    ("OpenRealtimeDevicePicker", 6, 1, 5);
    ("OpenRealtimeSoundDevices", 6, 1, 5);
    ("OpenRealtimeVoices", 6, 2, 4);
    ("OpenReviewCommitPicker", 6, 2, 4);
    ("OpenThreadGoalMenu", 6, 2, 4);
    ("OpenWindowsSandboxFallbackPrompt", 6, 4, 2);
    ("PersistAgentsOverviewGrouping", 6, 6, 0);
    ("PluginRemoteSectionsLoaded", 6, 3, 3);
    ("RawOutputModeChanged", 6, 1, 5);
    ("RefreshConfigReasoningSummary", 6, 5, 1);
    ("RefreshPluginMentions", 6, 1, 5);
    ("RunDaemonUpdate", 6, 6, 0);
    ("SecuritySetupLoaded", 6, 1, 5);
    ("ShowMoreAgentsOverview", 6, 6, 0);
    ("SideChatArchived", 6, 5, 1);
    ("SidebarDiffLoaded", 6, 6, 0);
    ("SidebarFilesLoaded", 6, 4, 2);
    ("StartupThreadStarted", 6, 5, 1);
    ("StopCommitAnimation", 6, 1, 5);
    ("SwitchToDaybreakModel", 6, 2, 4);
    ("SyntaxThemePreviewed", 6, 2, 4);
    ("TerminalTitleSetup", 6, 5, 1);
    ("ThreadHistoryEntryResponse", 6, 2, 4);
    ("TranscriptCopyClosed", 6, 2, 4);
    ("UpdateApprovalsReviewer", 6, 3, 3);
    ("UpdateLunaReserveReasoning", 6, 4, 2);
    ("UserVerificationApproved", 6, 2, 4);
    ("UserVerificationFinished", 6, 4, 2);
    ("AccountEmailLoaded", 5, 2, 3);
    ("ApplyBackendBannerFallback", 5, 3, 2);
    ("BeginInitialHistoryReplayBuffer", 5, 2, 3);
    ("ChangeWorkingDirectory", 5, 1, 4);
    ("ChooseCloudEnvironment", 5, 3, 2);
    ("ConfigToggleSaved", 5, 4, 1);
    ("ContinueMisalignment", 5, 2, 3);
    ("ContinueProviderChat", 5, 3, 2);
    ("DiscardCloudFragment", 5, 1, 4);
    ("EndInitialHistoryReplayBuffer", 5, 3, 2);
    ("FetchPluginDetail", 5, 1, 4);
    ("FetchPluginsList", 5, 1, 4);
    ("FinishPromptRevert", 5, 3, 2);
    ("FullscreenTranscriptSelected", 5, 2, 3);
    ("LaunchExternalEditor", 5, 4, 1);
    ("ManagedWorktreesLoaded", 5, 1, 4);
    ("OpenDaemonMenu", 5, 4, 1);
    ("OpenFeedback", 5, 3, 2);
    ("OpenFeedbackConsent", 5, 1, 4);
    ("OpenFeedbackNote", 5, 1, 4);
    ("OpenPluginDetailLoading", 5, 1, 4);
    ("OpenRateLimitResetConfirmation", 5, 1, 4);
    ("OpenStatuslinePicker", 5, 4, 1);
    ("OpenThreadLink", 5, 4, 1);
    ("PersistModelMigrationPromptAcknowledged", 5, 4, 1);
    ("PersistRealtimeDevice", 5, 2, 3);
    ("PersistRealtimeInputChannel", 5, 2, 3);
    ("PersistRealtimeVoiceSelection", 5, 2, 3);
    ("PetDisabled", 5, 2, 3);
    ("RecapGenerated", 5, 4, 1);
    ("RefreshConnectors", 5, 1, 4);
    ("RefreshWindowsSandbox", 5, 2, 3);
    ("ResetMemories", 5, 3, 2);
    ("ResetRemovedVoice", 5, 5, 0);
    ("RestoreBackgroundTerminals", 5, 1, 4);
    ("ReviewMisalignment", 5, 1, 4);
    ("SaveReasoningSummary", 5, 3, 2);
    ("SetAppEnabled", 5, 2, 3);
    ("SetPluginEnabled", 5, 2, 3);
    ("StartCloudConversation", 5, 5, 0);
    ("StartMcpLogin", 5, 2, 3);
    ("StartQueuedSavedChat", 5, 4, 1);
    ("StopRealtimeConversation", 5, 2, 3);
    ("SuggestThreadName", 5, 2, 3);
    ("SyncThreadGitBranch", 5, 2, 3);
    ("TerminalTitleSetupCancelled", 5, 4, 1);
    ("ThreadNameSaved", 5, 4, 1);
    ("ThreadTitleStarted", 5, 3, 2);
    ("ToggleAgentsOverviewPin", 5, 5, 0);
    ("UpdateFeatureFlags", 5, 2, 3);
    ("UpdateMemorySettings", 5, 3, 2);
    ("AgentsOverviewGroupsUpdated", 4, 4, 0);
    ("BackfillResumedSubagents", 4, 4, 0);
    ("BackgroundVoiceError", 4, 1, 3);
    ("BeginThreadSwitchHistoryReplayBuffer", 4, 3, 1);
    ("ClearThreadGoal", 4, 2, 2);
    ("CloudAccountAccessLost", 4, 3, 1);
    ("CloudAccountLoginChecked", 4, 3, 1);
    ("CommitPendingUsageOutput", 4, 1, 3);
    ("ConfirmSafetyBufferedRetry", 4, 1, 3);
    ("ContinueSafetyRecourse", 4, 2, 2);
    ("CyberModelAutoReviewNotice", 4, 1, 3);
    ("DiscoverSidebarAgents", 4, 4, 0);
    ("ExitFromReconnect", 4, 3, 1);
    ("FatalExitRequest", 4, 3, 1);
    ("FeedbackSubmitted", 4, 3, 1);
    ("FetchExperimentalFeatures", 4, 1, 3);
    ("FetchPluginInstall", 4, 1, 3);
    ("FocusCloudTask", 4, 4, 0);
    ("GenerateRecap", 4, 1, 3);
    ("McpServerNamesLoaded", 4, 3, 1);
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
    ("RealtimeWebrtcConnected", 4, 1, 3);
    ("RemoteControl", 4, 3, 1);
    ("RemoteControlFinished", 4, 4, 0);
    ("RemoteControlForBackend", 4, 4, 0);
    ("RequestOlderScrollbackHistory", 4, 2, 2);
    ("ResetTranscriptForThreadSwitchPreservingScreen", 4, 3, 1);
    ("RetryReconnect", 4, 2, 2);
    ("SaveExperimentalFeatures", 4, 1, 3);
    ("SavedChatReleased", 4, 3, 1);
    ("SendConfigTestNotification", 4, 4, 0);
    ("SetHookEnabled", 4, 2, 2);
    ("ShowManagedWorktreeActions", 4, 1, 3);
    ("StatusLineBranchUpdated", 4, 2, 2);
    ("StatusLineGitSummaryUpdated", 4, 1, 3);
    ("StatusLineSetupCancelled", 4, 2, 2);
    ("StatusLineWorkspaceHeadlineUpdated", 4, 3, 1);
    ("SubmitUserMessageWithMode", 4, 2, 2);
    ("TestConfigNotification", 4, 3, 1);
    ("ThreadInterruptFailed", 4, 3, 1);
    ("ThreadUsageLoaded", 4, 2, 2);
    ("ToggleCloudServiceTier", 4, 1, 3);
    ("TrustHook", 4, 1, 3);
    ("AgentsOverviewUsageLoaded", 3, 3, 0);
    ("ApproveRecentAutoReviewDenial", 3, 2, 1);
    ("ArchivePrimaryChecked", 3, 3, 0);
    ("ArchiveSideThread", 3, 2, 1);
    ("BackgroundTerminalsLoaded", 3, 2, 1);
    ("CloseStatuslinePicker", 3, 3, 0);
    ("CloudFeedbackReady", 3, 3, 0);
    ("CloudRealtimeAttached", 3, 2, 1);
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
    ("PluginUninstallLoaded", 3, 2, 1);
    ("PluginsChecked", 3, 2, 1);
    ("RateLimitResetCreditConsumed", 3, 3, 0);
    ("RealtimeConversationStateChanged", 3, 1, 2);
    ("RealtimeDevicesListed", 3, 2, 1);
    ("RealtimeVoiceSaved", 3, 2, 1);
    ("RealtimeVoicesLoaded", 3, 2, 1);
    ("RealtimeWebrtcOfferCreated", 3, 1, 2);
    ("RemoveManagedWorktree", 3, 1, 2);
    ("ReplayAgentApprovals", 3, 3, 0);
    ("RequestSideArchive", 3, 2, 1);
    ("RetryCloudTask", 3, 3, 0);
    ("RunDaemonRestart", 3, 3, 0);
    ("SetSkillEnabled", 3, 2, 1);
    ("SideReplaySkillsLoaded", 3, 2, 1);
    ("StatuslinePicker", 3, 3, 0);
    ("SyncModelCatalog", 3, 1, 2);
    ("TerminalTitleSetupPreview", 3, 2, 1);
    ("TrustHooks", 3, 1, 2);
    ("TurnTipReady", 3, 1, 2);
    ("AddCreditsNudgeEmailFinished", 2, 2, 0);
    ("AgentsOverviewSearchPage", 2, 2, 0);
    ("BrowseManagedWorktrees", 2, 1, 1);
    ("CloseMisalignmentReview", 2, 1, 1);
    ("CloudRealtimeStopFailed", 2, 1, 1);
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
let embodied_occurrences = 1400
let residual_occurrences = 2199
let upstream_files = 393
let embodied_files = 134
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
            = embodied
         && Codex_app_event.is_variant variant)
       variant_ledger
  && List.length S.embodied_entries
     + List.length S2.embodied_entries
     = embodied_occurrences
  && List.length
       (List.sort_uniq String.compare
          (S.distinct_files @ S2.distinct_files))
     = embodied_files
