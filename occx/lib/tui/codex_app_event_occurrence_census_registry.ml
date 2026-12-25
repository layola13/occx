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
   embodies the first 700 in
   codex_app_event_occurrence_account_status_to_event_
   dispatch_surface (src/app/account_status.rs:54 ..
   src/app/event_dispatch.rs:1258).  Embodied 700,
   residual 2,899; next occurrence
   src/app/event_dispatch.rs:1276
   AppEvent::McpInventoryLoaded.  No cross-track sums;
   this ledger counts event-dispatch branch occurrences
   only and says nothing about correctness, which the
   differential re-scan verifies.  ococ overlap
   registered only; no replacement. *)

module S =
  Codex_app_event_occurrence_account_status_to_event_dispatch_surface

(* (variant, upstream total, embodied, residual),
   ordered by total descending, then name. *)
let variant_ledger =
  [
    ("InsertHistoryCell", 353, 10, 343);
    ("CodexOp", 151, 13, 138);
    ("SubmitThreadOp", 79, 1, 78);
    ("Dot", 70, 54, 16);
    ("RefreshThreadUsage", 58, 0, 58);
    ("SettingsSelectionClosed", 52, 8, 44);
    ("FollowTranscript", 48, 1, 47);
    ("Exit", 46, 9, 37);
    ("RateLimitsLoaded", 36, 2, 34);
    ("FetchModels", 33, 0, 33);
    ("StartFileSearch", 31, 1, 30);
    ("SelectAgentsOverviewThread", 30, 23, 7);
    ("ForkCurrentSession", 29, 4, 25);
    ("CopySelection", 27, 2, 25);
    ("RefreshRateLimits", 27, 0, 27);
    ("UpdateReasoningEffort", 26, 1, 25);
    ("NewSession", 24, 3, 21);
    ("SaveConfigPreference", 24, 5, 19);
    ("UpdateModel", 24, 1, 23);
    ("OpenUrlInBrowser", 23, 1, 22);
    ("SelectSessionModel", 23, 1, 22);
    ("ModelsLoaded", 22, 1, 21);
    ("ApplyModelSelection", 20, 1, 19);
    ("ConsolidateAgentMessage", 20, 1, 19);
    ("OpenAnalytics", 19, 0, 19);
    ("PersistModelSelection", 19, 1, 18);
    ("OpenResumePicker", 18, 6, 12);
    ("ExportTranscript", 17, 1, 16);
    ("KeymapCaptured", 17, 2, 15);
    ("ResumeSessionByIdOrName", 17, 2, 15);
    ("AppendMessageHistoryEntry", 16, 2, 14);
    ("ApplyAdvancedReasoning", 16, 1, 15);
    ("AstraSelectedFromModelPicker", 16, 1, 15);
    ("LookupMessageHistoryEntry", 16, 1, 15);
    ("NewAgentsOverviewSession", 16, 8, 8);
    ("OlderThreadHistoryLoaded", 16, 2, 14);
    ("OpenConfigEditor", 16, 1, 15);
    ("SetThreadGoalDraft", 16, 2, 14);
    ("ClearUi", 15, 1, 14);
    ("OpenPermissionsPopup", 15, 1, 14);
    ("RevertSessionForPromptEdit", 15, 3, 12);
    ("SearchAgentsOverview", 15, 14, 1);
    ("DynamicToolThreadStarted", 14, 4, 10);
    ("FetchPermissionProfiles", 14, 0, 14);
    ("OpenApprovalsPopup", 14, 1, 13);
    ("RunAgentsOverviewAction", 14, 11, 3);
    ("SelectPermissionProfile", 14, 1, 13);
    ("StartManagedWorktree", 14, 2, 12);
    ("DynamicToolCallCompleted", 13, 5, 8);
    ("OpenReasoningPopup", 13, 0, 13);
    ("Provider", 13, 1, 12);
    ("SidebarDocumentLoaded", 13, 1, 12);
    ("UpdatePlanModeReasoningEffort", 13, 1, 12);
    ("UpdateWarnings", 13, 2, 11);
    ("AgentsOverviewThreadsLoaded", 12, 5, 7);
    ("ApplyPermissionShortcut", 12, 1, 11);
    ("PersistPlanModeReasoningEffort", 12, 1, 11);
    ("PluginMentionsLoaded", 12, 4, 8);
    ("RenameAgentsOverviewThread", 12, 9, 3);
    ("ResumeBackendSession", 12, 6, 6);
    ("SidebarDocumentResolved", 12, 2, 10);
    ("StartSide", 12, 2, 10);
    ("ApiKeyCompatModelsLoaded", 11, 1, 10);
    ("CheckRecap", 11, 0, 11);
    ("ConsolidateProposedPlan", 11, 1, 10);
    ("DynamicToolResumeFailed", 11, 3, 8);
    ("FetchInstalledConnectorMentions", 11, 1, 10);
    ("PermissionProfilesLoaded", 11, 0, 11);
    ("SelectAgentThread", 11, 2, 9);
    ("SettingsSelectionSettled", 11, 0, 11);
    ("BeginWindowsSandboxLegacySetup", 10, 2, 8);
    ("ForkAgentsOverviewThread", 10, 7, 3);
    ("GeneratedThreadTitle", 10, 1, 9);
    ("HideAgentsOverviewThread", 10, 9, 1);
    ("LookupMessageHistoryBatch", 10, 1, 9);
    ("OpenAgentsOverviewFromKey", 10, 1, 9);
    ("OpenQuickDialEditor", 10, 0, 10);
    ("OpenRateLimitResetCredits", 10, 0, 10);
    ("OpenRealtimeSettings", 10, 1, 9);
    ("PersistServiceTierSelection", 10, 1, 9);
    ("RecapStarted", 10, 1, 9);
    ("RefreshCloudPluginPicker", 10, 0, 10);
    ("ResolveCloudTaskRead", 10, 4, 6);
    ("ResumeQueuedInput", 10, 2, 8);
    ("SetThreadGoalStatus", 10, 2, 8);
    ("TaskSearchResult", 10, 0, 10);
    ("AgentPickerThreadsLoaded", 9, 2, 7);
    ("ArchiveFinished", 9, 4, 5);
    ("FetchConnectorsList", 9, 1, 8);
    ("FetchMcpInventory", 9, 1, 8);
    ("ImagesPrepared", 9, 1, 8);
    ("InsertRecoveredHistoryCell", 9, 2, 7);
    ("OpenSidebarAgent", 9, 3, 6);
    ("PersistDaybreakSelection", 9, 1, 8);
    ("SkillsListLoaded", 9, 3, 6);
    ("StartCommitAnimation", 9, 1, 8);
    ("StatusLineSetup", 9, 2, 7);
    ("SubmitFeedback", 9, 0, 9);
    ("SyntaxThemeSelected", 9, 2, 7);
    ("SystemSleep", 9, 1, 8);
    ("YearRecap", 9, 1, 8);
    ("BeginWindowsSandboxElevatedSetup", 8, 2, 6);
    ("ChooseNewSessionCheckout", 8, 2, 6);
    ("ConfiguredPetLoaded", 8, 1, 7);
    ("ConfirmAgentsOverviewAction", 8, 7, 1);
    ("ConfirmDaemonUpdate", 8, 7, 1);
    ("CorrectFlushedAgentMessage", 8, 1, 7);
    ("FetchMcpServerNames", 8, 1, 7);
    ("OpenAgentsOverview", 8, 2, 6);
    ("OpenPlanReasoningScopePrompt", 8, 1, 7);
    ("OpenSidebarDocument", 8, 1, 7);
    ("OpenTranscriptExportFilePrompt", 8, 1, 7);
    ("OpenWarnings", 8, 3, 5);
    ("PluginsLoaded", 8, 3, 5);
    ("RealtimeCallCreated", 8, 1, 7);
    ("ResetTranscriptForThreadSwitch", 8, 2, 6);
    ("RetrySafetyBufferedTurn", 8, 1, 7);
    ("RunningTaskExit", 8, 1, 7);
    ("SavedChatPrepared", 8, 2, 6);
    ("SavedSideChatsLoaded", 8, 2, 6);
    ("SendAddCreditsNudgeEmail", 8, 0, 8);
    ("StatuslineRead", 8, 1, 7);
    ("TaskToolsAvailable", 8, 4, 4);
    ("ThreadReplayFinished", 8, 2, 6);
    ("ThreadViewEvent", 8, 1, 7);
    ("VoiceControl", 8, 1, 7);
    ("AgentsOverviewWorktreeCreated", 7, 3, 4);
    ("ArchiveCurrentThread", 7, 1, 6);
    ("CloudAccountSkillsLoaded", 7, 2, 5);
    ("CompleteBackgroundCommand", 7, 2, 5);
    ("CycleNewConversationBackend", 7, 1, 6);
    ("EnableWindowsSandboxForAgentMode", 7, 4, 3);
    ("ForkAgentsOverviewThreadReady", 7, 5, 2);
    ("ImplementPlanInFreshSession", 7, 1, 6);
    ("InstalledConnectorMentionsLoaded", 7, 1, 6);
    ("KeymapCleared", 7, 2, 5);
    ("ManagedWorktreeAction", 7, 1, 6);
    ("OpenFullAccessConfirmation", 7, 0, 7);
    ("OpenPluginsList", 7, 1, 6);
    ("OpenWindowsSandboxEnablePrompt", 7, 1, 6);
    ("RealtimeSessionLockStopped", 7, 0, 7);
    ("RefreshCloudSkillPicker", 7, 0, 7);
    ("RefreshStatusLineWorkspaceHeadline", 7, 0, 7);
    ("ResolvePermissionProfile", 7, 1, 6);
    ("ResumeUnarchivedThread", 7, 3, 4);
    ("SaveQuickDial", 7, 1, 6);
    ("ScopedModelPicker", 7, 1, 6);
    ("SelectTranscriptCopy", 7, 2, 5);
    ("SideChatRemovalFinished", 7, 2, 5);
    ("SideCreated", 7, 2, 5);
    ("StopAgentsOverviewThread", 7, 6, 1);
    ("UpdateActivePermissionProfile", 7, 2, 5);
    ("UpdateAskForApprovalPolicy", 7, 2, 5);
    ("AgentsOverviewPinToggled", 6, 5, 1);
    ("BackendCompletion", 6, 3, 3);
    ("CheckPlugins", 6, 1, 5);
    ("ChooseStatuslineProvider", 6, 2, 4);
    ("CommitRealtimeTranscriptHistory", 6, 2, 4);
    ("ConfirmQuickDial", 6, 0, 6);
    ("ConnectorsLoaded", 6, 1, 5);
    ("ConsumeRateLimitResetCredit", 6, 0, 6);
    ("CopyWarning", 6, 2, 4);
    ("CreateCustomStatusline", 6, 2, 4);
    ("DeleteCurrentThread", 6, 1, 5);
    ("DiffResult", 6, 1, 5);
    ("DisableUnavailableDaybreak", 6, 1, 5);
    ("EnableFeatureForNewThreads", 6, 1, 5);
    ("FullScreenApprovalRequest", 6, 0, 6);
    ("Logout", 6, 1, 5);
    ("ManagedWorktreeCreated", 6, 2, 4);
    ("McpInventoryLoaded", 6, 1, 5);
    ("McpLoginStarted", 6, 2, 4);
    ("NewAgentsOverviewWorktree", 6, 4, 2);
    ("OpenAgentPicker", 6, 2, 4);
    ("OpenKeymapCapture", 6, 1, 5);
    ("OpenModelSidebarDocument", 6, 1, 5);
    ("OpenRealtimeDevicePicker", 6, 0, 6);
    ("OpenRealtimeSoundDevices", 6, 0, 6);
    ("OpenRealtimeVoices", 6, 0, 6);
    ("OpenReviewCommitPicker", 6, 1, 5);
    ("OpenThreadGoalMenu", 6, 1, 5);
    ("OpenWindowsSandboxFallbackPrompt", 6, 3, 3);
    ("PersistAgentsOverviewGrouping", 6, 5, 1);
    ("PluginRemoteSectionsLoaded", 6, 3, 3);
    ("RawOutputModeChanged", 6, 1, 5);
    ("RefreshConfigReasoningSummary", 6, 2, 4);
    ("RefreshPluginMentions", 6, 0, 6);
    ("RunDaemonUpdate", 6, 5, 1);
    ("SecuritySetupLoaded", 6, 1, 5);
    ("ShowMoreAgentsOverview", 6, 5, 1);
    ("SideChatArchived", 6, 2, 4);
    ("SidebarDiffLoaded", 6, 1, 5);
    ("SidebarFilesLoaded", 6, 1, 5);
    ("StartupThreadStarted", 6, 1, 5);
    ("StopCommitAnimation", 6, 1, 5);
    ("SwitchToDaybreakModel", 6, 1, 5);
    ("SyntaxThemePreviewed", 6, 1, 5);
    ("TerminalTitleSetup", 6, 2, 4);
    ("ThreadHistoryEntryResponse", 6, 1, 5);
    ("TranscriptCopyClosed", 6, 2, 4);
    ("UpdateApprovalsReviewer", 6, 1, 5);
    ("UpdateLunaReserveReasoning", 6, 1, 5);
    ("UserVerificationApproved", 6, 1, 5);
    ("UserVerificationFinished", 6, 2, 4);
    ("AccountEmailLoaded", 5, 2, 3);
    ("ApplyBackendBannerFallback", 5, 1, 4);
    ("BeginInitialHistoryReplayBuffer", 5, 2, 3);
    ("ChangeWorkingDirectory", 5, 1, 4);
    ("ChooseCloudEnvironment", 5, 1, 4);
    ("ConfigToggleSaved", 5, 3, 2);
    ("ContinueMisalignment", 5, 1, 4);
    ("ContinueProviderChat", 5, 1, 4);
    ("DiscardCloudFragment", 5, 1, 4);
    ("EndInitialHistoryReplayBuffer", 5, 2, 3);
    ("FetchPluginDetail", 5, 1, 4);
    ("FetchPluginsList", 5, 1, 4);
    ("FinishPromptRevert", 5, 3, 2);
    ("FullscreenTranscriptSelected", 5, 1, 4);
    ("LaunchExternalEditor", 5, 1, 4);
    ("ManagedWorktreesLoaded", 5, 1, 4);
    ("OpenDaemonMenu", 5, 3, 2);
    ("OpenFeedback", 5, 2, 3);
    ("OpenFeedbackConsent", 5, 0, 5);
    ("OpenFeedbackNote", 5, 0, 5);
    ("OpenPluginDetailLoading", 5, 1, 4);
    ("OpenRateLimitResetConfirmation", 5, 0, 5);
    ("OpenStatuslinePicker", 5, 2, 3);
    ("OpenThreadLink", 5, 1, 4);
    ("PersistModelMigrationPromptAcknowledged", 5, 1, 4);
    ("PersistRealtimeDevice", 5, 1, 4);
    ("PersistRealtimeInputChannel", 5, 1, 4);
    ("PersistRealtimeVoiceSelection", 5, 0, 5);
    ("PetDisabled", 5, 1, 4);
    ("RecapGenerated", 5, 1, 4);
    ("RefreshConnectors", 5, 1, 4);
    ("RefreshWindowsSandbox", 5, 1, 4);
    ("ResetMemories", 5, 1, 4);
    ("ResetRemovedVoice", 5, 3, 2);
    ("RestoreBackgroundTerminals", 5, 0, 5);
    ("ReviewMisalignment", 5, 1, 4);
    ("SaveReasoningSummary", 5, 2, 3);
    ("SetAppEnabled", 5, 1, 4);
    ("SetPluginEnabled", 5, 1, 4);
    ("StartCloudConversation", 5, 3, 2);
    ("StartMcpLogin", 5, 1, 4);
    ("StartQueuedSavedChat", 5, 2, 3);
    ("StopRealtimeConversation", 5, 1, 4);
    ("SuggestThreadName", 5, 1, 4);
    ("SyncThreadGitBranch", 5, 1, 4);
    ("TerminalTitleSetupCancelled", 5, 1, 4);
    ("ThreadNameSaved", 5, 3, 2);
    ("ThreadTitleStarted", 5, 1, 4);
    ("ToggleAgentsOverviewPin", 5, 4, 1);
    ("UpdateFeatureFlags", 5, 1, 4);
    ("UpdateMemorySettings", 5, 1, 4);
    ("AgentsOverviewGroupsUpdated", 4, 3, 1);
    ("BackfillResumedSubagents", 4, 3, 1);
    ("BackgroundVoiceError", 4, 0, 4);
    ("BeginThreadSwitchHistoryReplayBuffer", 4, 2, 2);
    ("ClearThreadGoal", 4, 1, 3);
    ("CloudAccountAccessLost", 4, 2, 2);
    ("CloudAccountLoginChecked", 4, 2, 2);
    ("CommitPendingUsageOutput", 4, 0, 4);
    ("ConfirmSafetyBufferedRetry", 4, 1, 3);
    ("ContinueSafetyRecourse", 4, 1, 3);
    ("CyberModelAutoReviewNotice", 4, 0, 4);
    ("DiscoverSidebarAgents", 4, 0, 4);
    ("ExitFromReconnect", 4, 2, 2);
    ("FatalExitRequest", 4, 3, 1);
    ("FeedbackSubmitted", 4, 2, 2);
    ("FetchExperimentalFeatures", 4, 0, 4);
    ("FetchPluginInstall", 4, 1, 3);
    ("FocusCloudTask", 4, 2, 2);
    ("GenerateRecap", 4, 0, 4);
    ("McpServerNamesLoaded", 4, 3, 1);
    ("NewSessionInCurrentWorktree", 4, 1, 3);
    ("OpenAdvancedReasoningPopup", 4, 0, 4);
    ("OpenAllModelsPopup", 4, 0, 4);
    ("OpenDiff", 4, 1, 3);
    ("OpenExternalAgentConfigMigration", 4, 1, 3);
    ("OpenKeymapActionMenu", 4, 1, 3);
    ("OpenMarketplaceAddPrompt", 4, 1, 3);
    ("OpenPluginInstallLoading", 4, 1, 3);
    ("OpenReviewBranchPicker", 4, 1, 3);
    ("OpenReviewCustomPrompt", 4, 0, 4);
    ("OpenThreadGoalEditor", 4, 1, 3);
    ("PetSelected", 4, 1, 3);
    ("RealtimeSleepStopTimeout", 4, 0, 4);
    ("RealtimeWebrtcConnected", 4, 0, 4);
    ("RemoteControl", 4, 1, 3);
    ("RemoteControlFinished", 4, 1, 3);
    ("RemoteControlForBackend", 4, 1, 3);
    ("RequestOlderScrollbackHistory", 4, 1, 3);
    ("ResetTranscriptForThreadSwitchPreservingScreen", 4, 2, 2);
    ("RetryReconnect", 4, 2, 2);
    ("SaveExperimentalFeatures", 4, 0, 4);
    ("SavedChatReleased", 4, 1, 3);
    ("SendConfigTestNotification", 4, 3, 1);
    ("SetHookEnabled", 4, 0, 4);
    ("ShowManagedWorktreeActions", 4, 1, 3);
    ("StatusLineBranchUpdated", 4, 0, 4);
    ("StatusLineGitSummaryUpdated", 4, 0, 4);
    ("StatusLineSetupCancelled", 4, 1, 3);
    ("StatusLineWorkspaceHeadlineUpdated", 4, 1, 3);
    ("SubmitUserMessageWithMode", 4, 0, 4);
    ("TestConfigNotification", 4, 2, 2);
    ("ThreadInterruptFailed", 4, 2, 2);
    ("ThreadUsageLoaded", 4, 1, 3);
    ("ToggleCloudServiceTier", 4, 0, 4);
    ("TrustHook", 4, 0, 4);
    ("AgentsOverviewUsageLoaded", 3, 2, 1);
    ("ApproveRecentAutoReviewDenial", 3, 1, 2);
    ("ArchivePrimaryChecked", 3, 3, 0);
    ("ArchiveSideThread", 3, 1, 2);
    ("BackgroundTerminalsLoaded", 3, 0, 3);
    ("CloseStatuslinePicker", 3, 2, 1);
    ("CloudFeedbackReady", 3, 2, 1);
    ("CloudRealtimeAttached", 3, 1, 2);
    ("CommitPendingUsageOutputAfterStreamShutdown", 3, 0, 3);
    ("ConfirmDaemonRestart", 3, 3, 0);
    ("ConfirmedEmbeddedExit", 3, 2, 1);
    ("FetchMarketplaceAdd", 3, 1, 2);
    ("FetchMarketplaceRemove", 3, 1, 2);
    ("FetchMarketplaceUpgrade", 3, 1, 2);
    ("FetchPluginUninstall", 3, 1, 2);
    ("FileSearchResult", 3, 0, 3);
    ("FocusParentAfterAgentReplay", 3, 1, 2);
    ("FullScreenUserVerificationRequest", 3, 0, 3);
    ("GuardAgentsTaskKey", 3, 2, 1);
    ("HookTrusted", 3, 2, 1);
    ("OpenCloudPluginDetail", 3, 0, 3);
    ("OpenCloudPluginsList", 3, 0, 3);
    ("OpenDesktopThread", 3, 1, 2);
    ("OpenKeymapDebug", 3, 1, 2);
    ("OpenKeymapReplaceBindingMenu", 3, 1, 2);
    ("OpenMarketplaceAddLoading", 3, 1, 2);
    ("OpenMarketplaceRemoveLoading", 3, 1, 2);
    ("OpenMarketplaceUpgradeLoading", 3, 1, 2);
    ("OpenOrganizationAnnouncement", 3, 1, 2);
    ("OpenPluginUninstallLoading", 3, 1, 2);
    ("OpenQuickDialSavePicker", 3, 0, 3);
    ("OpenRealtimeInputChannels", 3, 0, 3);
    ("PersistRateLimitSwitchPromptHidden", 3, 1, 2);
    ("PetSelectionLoaded", 3, 1, 2);
    ("PluginInstallAuthAdvance", 3, 1, 2);
    ("PluginUninstallLoaded", 3, 1, 2);
    ("PluginsChecked", 3, 2, 1);
    ("RateLimitResetCreditConsumed", 3, 1, 2);
    ("RealtimeConversationStateChanged", 3, 0, 3);
    ("RealtimeDevicesListed", 3, 0, 3);
    ("RealtimeVoiceSaved", 3, 0, 3);
    ("RealtimeVoicesLoaded", 3, 0, 3);
    ("RealtimeWebrtcOfferCreated", 3, 0, 3);
    ("RemoveManagedWorktree", 3, 1, 2);
    ("ReplayAgentApprovals", 3, 1, 2);
    ("RequestSideArchive", 3, 1, 2);
    ("RetryCloudTask", 3, 2, 1);
    ("RunDaemonRestart", 3, 3, 0);
    ("SetSkillEnabled", 3, 1, 2);
    ("SideReplaySkillsLoaded", 3, 1, 2);
    ("StatuslinePicker", 3, 2, 1);
    ("SyncModelCatalog", 3, 0, 3);
    ("TerminalTitleSetupPreview", 3, 1, 2);
    ("TrustHooks", 3, 0, 3);
    ("TurnTipReady", 3, 1, 2);
    ("AddCreditsNudgeEmailFinished", 2, 1, 1);
    ("AgentsOverviewSearchPage", 2, 1, 1);
    ("BrowseManagedWorktrees", 2, 1, 1);
    ("CloseMisalignmentReview", 2, 1, 1);
    ("CloudRealtimeStopFailed", 2, 0, 2);
    ("ConfirmManagedWorktreeRemoval", 2, 1, 1);
    ("FetchHooksList", 2, 1, 1);
    ("HooksLoaded", 2, 2, 0);
    ("ManageSkillsClosed", 2, 0, 2);
    ("ManagedWorktreeRemoved", 2, 2, 0);
    ("MarketplaceAddLoaded", 2, 2, 0);
    ("MarketplaceRemoveLoaded", 2, 2, 0);
    ("MarketplaceUpgradeLoaded", 2, 2, 0);
    ("OpenAppLink", 2, 1, 1);
    ("OpenManageSkillsPopup", 2, 0, 2);
    ("OpenMarketplaceRemoveConfirm", 2, 1, 1);
    ("OpenSkillsList", 2, 0, 2);
    ("PetPreviewLoaded", 2, 1, 1);
    ("PetPreviewRequested", 2, 1, 1);
    ("PluginDetailLoaded", 2, 2, 0);
    ("PluginInstallAuthAbandon", 2, 1, 1);
    ("PluginInstallLoaded", 2, 2, 0);
    ("RecallQuickDial", 2, 0, 2);
    ("RefreshViewedThread", 2, 0, 2);
    ("SidePanePressAfterReplay", 2, 1, 1);
    ("UpdateRateLimitSwitchPromptHidden", 2, 0, 2);
  ]

let total_occurrences = 3599
let embodied_occurrences = 700
let residual_occurrences = 2899
let upstream_files = 393
let embodied_files = 52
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
         && S.count_variant variant = embodied
         && Codex_app_event.is_variant variant)
       variant_ledger
  && List.length S.embodied_entries = embodied_occurrences
  && List.length S.distinct_files = embodied_files
