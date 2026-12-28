(* Method registry transcribed verbatim from upstream
   codex-rs/app-server-protocol/src/protocol/common.rs at baseline
   52baeae: client_request_definitions! (200 entries),
   server_request_definitions! (10 entries: 8 current + 2 deprecated
   v1 approval requests whose wire names are the serde camelCase
   variant names applyPatchApproval / execCommandApproval),
   server_notification_definitions! (90 entries) and
   client_notification_definitions! (1 entry: Initialized, wire
   "initialized" via serde rename_all = "camelCase").
   Variant names, wire method names, params/response type names,
   experimental reasons and serialization-scope expressions are copied
   character-for-character; only the OCaml record shape is new.
   Regeneration: re-extract the three macro invocations from common.rs
   and diff against this table (counts asserted in codex_selftest). *)

type client_request = {
  variant : string;
  wire : string;
  params_type : string;
  response_type : string;
  experimental : string option;
  serialization : string;
}

type server_request = {
  variant : string;
  wire : string;
  params_type : string;
  response_type : string;
  experimental : string option;
}

type server_notification = {
  variant : string;
  wire : string;
  payload_type : string;
  experimental : string option;
}

let client_requests : client_request list =
  [
    { variant = "Initialize"; wire = "initialize"; params_type = "v1::InitializeParams"; response_type = "v1::InitializeResponse"; experimental = None; serialization = "None" };
    { variant = "ServerDiagnostics"; wire = "server/diagnostics"; params_type = "v2::ServerDiagnosticsParams"; response_type = "v2::ServerDiagnosticsResponse"; experimental = Some "server/diagnostics"; serialization = "None" };
    { variant = "UserVerificationStatus"; wire = "userVerification/status"; params_type = "v2::UserVerificationStatusParams"; response_type = "v2::UserVerificationStatusResponse"; experimental = Some "userVerification/status"; serialization = "None" };
    { variant = "UserVerificationEnroll"; wire = "userVerification/enroll"; params_type = "v2::UserVerificationEnrollParams"; response_type = "v2::UserVerificationEnrollResponse"; experimental = Some "userVerification/enroll"; serialization = "None" };
    { variant = "UserVerificationDelete"; wire = "userVerification/delete"; params_type = "v2::UserVerificationDeleteParams"; response_type = "v2::UserVerificationDeleteResponse"; experimental = Some "userVerification/delete"; serialization = "None" };
    { variant = "UserVerificationVerify"; wire = "userVerification/verify"; params_type = "v2::UserVerificationVerifyParams"; response_type = "v2::UserVerificationVerifyResponse"; experimental = Some "userVerification/verify"; serialization = "None" };
    { variant = "UserVerificationCancel"; wire = "userVerification/cancel"; params_type = "v2::UserVerificationCancelParams"; response_type = "v2::UserVerificationCancelResponse"; experimental = Some "userVerification/cancel"; serialization = "None" };
    { variant = "ThreadStart"; wire = "thread/start"; params_type = "v2::ThreadStartParams"; response_type = "v2::ThreadStartResponse"; experimental = None; serialization = "None" };
    { variant = "ThreadResume"; wire = "thread/resume"; params_type = "v2::ThreadResumeParams"; response_type = "v2::ThreadResumeResponse"; experimental = None; serialization = "thread_or_path(params.thread_id, params.path)" };
    { variant = "ThreadFork"; wire = "thread/fork"; params_type = "v2::ThreadForkParams"; response_type = "v2::ThreadForkResponse"; experimental = None; serialization = "thread_or_path(params.thread_id, params.path)" };
    { variant = "ThreadSample"; wire = "thread/sample"; params_type = "v2::ThreadSampleParams"; response_type = "v2::ThreadSampleResponse"; experimental = Some "thread/sample"; serialization = "None" };
    { variant = "ThreadSampleCancel"; wire = "thread/sample/cancel"; params_type = "v2::ThreadSampleCancelParams"; response_type = "v2::ThreadSampleCancelResponse"; experimental = Some "thread/sample/cancel"; serialization = "None" };
    { variant = "ThreadArchive"; wire = "thread/archive"; params_type = "v2::ThreadArchiveParams"; response_type = "v2::ThreadArchiveResponse"; experimental = None; serialization = "thread_id(params.thread_id)" };
    { variant = "ThreadDelete"; wire = "thread/delete"; params_type = "v2::ThreadDeleteParams"; response_type = "v2::ThreadDeleteResponse"; experimental = None; serialization = "thread_id(params.thread_id)" };
    { variant = "ThreadUnsubscribe"; wire = "thread/unsubscribe"; params_type = "v2::ThreadUnsubscribeParams"; response_type = "v2::ThreadUnsubscribeResponse"; experimental = None; serialization = "thread_id(params.thread_id)" };
    { variant = "ThreadIncrementElicitation"; wire = "thread/increment_elicitation"; params_type = "v2::ThreadIncrementElicitationParams"; response_type = "v2::ThreadIncrementElicitationResponse"; experimental = Some "thread/increment_elicitation"; serialization = "thread_id(params.thread_id)" };
    { variant = "ThreadDecrementElicitation"; wire = "thread/decrement_elicitation"; params_type = "v2::ThreadDecrementElicitationParams"; response_type = "v2::ThreadDecrementElicitationResponse"; experimental = Some "thread/decrement_elicitation"; serialization = "thread_id(params.thread_id)" };
    { variant = "ThreadSetName"; wire = "thread/name/set"; params_type = "v2::ThreadSetNameParams"; response_type = "v2::ThreadSetNameResponse"; experimental = None; serialization = "thread_id(params.thread_id)" };
    { variant = "ThreadPredictionRequest"; wire = "thread/prediction/request"; params_type = "v2::ThreadPredictionRequestParams"; response_type = "v2::ThreadPredictionRequestResponse"; experimental = Some "thread/prediction/request"; serialization = "thread_id(params.thread_id)" };
    { variant = "ThreadGoalSet"; wire = "thread/goal/set"; params_type = "v2::ThreadGoalSetParams"; response_type = "v2::ThreadGoalSetResponse"; experimental = None; serialization = "thread_id(params.thread_id)" };
    { variant = "ThreadGoalGet"; wire = "thread/goal/get"; params_type = "v2::ThreadGoalGetParams"; response_type = "v2::ThreadGoalGetResponse"; experimental = None; serialization = "thread_id(params.thread_id)" };
    { variant = "ThreadGoalClear"; wire = "thread/goal/clear"; params_type = "v2::ThreadGoalClearParams"; response_type = "v2::ThreadGoalClearResponse"; experimental = None; serialization = "thread_id(params.thread_id)" };
    { variant = "ThreadQueueAdd"; wire = "thread/queue/add"; params_type = "v2::ThreadQueueAddParams"; response_type = "v2::ThreadQueueAddResponse"; experimental = Some "thread/queue/add"; serialization = "thread_id(params.thread_id)" };
    { variant = "ThreadQueueList"; wire = "thread/queue/list"; params_type = "v2::ThreadQueueListParams"; response_type = "v2::ThreadQueueListResponse"; experimental = Some "thread/queue/list"; serialization = "thread_id(params.thread_id)" };
    { variant = "ThreadQueueUpdate"; wire = "thread/queue/update"; params_type = "v2::ThreadQueueUpdateParams"; response_type = "v2::ThreadQueueUpdateResponse"; experimental = Some "thread/queue/update"; serialization = "thread_id(params.thread_id)" };
    { variant = "ThreadQueueDelete"; wire = "thread/queue/delete"; params_type = "v2::ThreadQueueDeleteParams"; response_type = "v2::ThreadQueueDeleteResponse"; experimental = Some "thread/queue/delete"; serialization = "thread_id(params.thread_id)" };
    { variant = "ThreadQueueReorder"; wire = "thread/queue/reorder"; params_type = "v2::ThreadQueueReorderParams"; response_type = "v2::ThreadQueueReorderResponse"; experimental = Some "thread/queue/reorder"; serialization = "thread_id(params.thread_id)" };
    { variant = "ThreadQueueStart"; wire = "thread/queue/start"; params_type = "v2::ThreadQueueStartParams"; response_type = "v2::ThreadQueueStartResponse"; experimental = Some "thread/queue/start"; serialization = "thread_id(params.thread_id)" };
    { variant = "ThreadMetadataUpdate"; wire = "thread/metadata/update"; params_type = "v2::ThreadMetadataUpdateParams"; response_type = "v2::ThreadMetadataUpdateResponse"; experimental = None; serialization = "thread_id(params.thread_id)" };
    { variant = "ThreadAttachmentAdd"; wire = "thread/attachment/add"; params_type = "v2::ThreadAttachmentAddParams"; response_type = "v2::ThreadAttachmentAddResponse"; experimental = None; serialization = "thread_id(params.thread_id)" };
    { variant = "ThreadAttachmentList"; wire = "thread/attachment/list"; params_type = "v2::ThreadAttachmentListParams"; response_type = "v2::ThreadAttachmentListResponse"; experimental = None; serialization = "None" };
    { variant = "ThreadAttachmentOwnerList"; wire = "thread/attachmentOwner/list"; params_type = "v2::ThreadAttachmentOwnerListParams"; response_type = "v2::ThreadAttachmentOwnerListResponse"; experimental = None; serialization = "None" };
    { variant = "ThreadAttachmentRemove"; wire = "thread/attachment/remove"; params_type = "v2::ThreadAttachmentRemoveParams"; response_type = "v2::ThreadAttachmentRemoveResponse"; experimental = None; serialization = "thread_id(params.thread_id)" };
    { variant = "ThreadSectionMove"; wire = "thread/section/move"; params_type = "v2::ThreadSectionMoveParams"; response_type = "v2::ThreadSectionMoveResponse"; experimental = None; serialization = "thread_id(params.thread_id)" };
    { variant = "ThreadEnvironmentAttach"; wire = "thread/environment/attach"; params_type = "v2::ThreadEnvironmentAttachParams"; response_type = "v2::ThreadEnvironmentAttachResponse"; experimental = Some "thread/environment/attach"; serialization = "thread_id(params.thread_id)" };
    { variant = "ThreadSettingsUpdate"; wire = "thread/settings/update"; params_type = "v2::ThreadSettingsUpdateParams"; response_type = "v2::ThreadSettingsUpdateResponse"; experimental = Some "thread/settings/update"; serialization = "thread_id(params.thread_id)" };
    { variant = "ThreadMemoryModeSet"; wire = "thread/memoryMode/set"; params_type = "v2::ThreadMemoryModeSetParams"; response_type = "v2::ThreadMemoryModeSetResponse"; experimental = Some "thread/memoryMode/set"; serialization = "thread_id(params.thread_id)" };
    { variant = "ThreadMemoryRead"; wire = "thread/memory/read"; params_type = "v2::ThreadMemoryReadParams"; response_type = "v2::ThreadMemoryReadResponse"; experimental = Some "thread/memory/read"; serialization = "thread_id(params.thread_id)" };
    { variant = "MemoryStatus"; wire = "memory/status"; params_type = "v2::MemoryStatusParams"; response_type = "v2::MemoryStatusResponse"; experimental = Some "memory/status"; serialization = "global(\"memory\")" };
    { variant = "MemoryReset"; wire = "memory/reset"; params_type = "Option<()>"; response_type = "v2::MemoryResetResponse"; experimental = Some "memory/reset"; serialization = "global(\"memory\")" };
    { variant = "RolloutCompress"; wire = "rollout/compress"; params_type = "Option<()>"; response_type = "v2::RolloutCompressResponse"; experimental = Some "rollout/compress"; serialization = "None" };
    { variant = "ThreadUnarchive"; wire = "thread/unarchive"; params_type = "v2::ThreadUnarchiveParams"; response_type = "v2::ThreadUnarchiveResponse"; experimental = None; serialization = "thread_id(params.thread_id)" };
    { variant = "ThreadCompactStart"; wire = "thread/compact/start"; params_type = "v2::ThreadCompactStartParams"; response_type = "v2::ThreadCompactStartResponse"; experimental = None; serialization = "thread_id(params.thread_id)" };
    { variant = "ThreadShellCommand"; wire = "thread/shellCommand"; params_type = "v2::ThreadShellCommandParams"; response_type = "v2::ThreadShellCommandResponse"; experimental = None; serialization = "thread_id(params.thread_id)" };
    { variant = "ThreadApproveGuardianDeniedAction"; wire = "thread/approveGuardianDeniedAction"; params_type = "v2::ThreadApproveGuardianDeniedActionParams"; response_type = "v2::ThreadApproveGuardianDeniedActionResponse"; experimental = None; serialization = "thread_id(params.thread_id)" };
    { variant = "ThreadBackgroundTerminalsClean"; wire = "thread/backgroundTerminals/clean"; params_type = "v2::ThreadBackgroundTerminalsCleanParams"; response_type = "v2::ThreadBackgroundTerminalsCleanResponse"; experimental = Some "thread/backgroundTerminals/clean"; serialization = "thread_id(params.thread_id)" };
    { variant = "ThreadBackgroundTerminalsList"; wire = "thread/backgroundTerminals/list"; params_type = "v2::ThreadBackgroundTerminalsListParams"; response_type = "v2::ThreadBackgroundTerminalsListResponse"; experimental = Some "thread/backgroundTerminals/list"; serialization = "thread_id(params.thread_id)" };
    { variant = "ThreadBackgroundTerminalsTerminate"; wire = "thread/backgroundTerminals/terminate"; params_type = "v2::ThreadBackgroundTerminalsTerminateParams"; response_type = "v2::ThreadBackgroundTerminalsTerminateResponse"; experimental = Some "thread/backgroundTerminals/terminate"; serialization = "thread_id(params.thread_id)" };
    { variant = "ThreadRevert"; wire = "thread/revert"; params_type = "v2::ThreadRevertParams"; response_type = "v2::ThreadRevertResponse"; experimental = None; serialization = "thread_id(params.thread_id)" };
    { variant = "ThreadList"; wire = "thread/list"; params_type = "v2::ThreadListParams"; response_type = "v2::ThreadListResponse"; experimental = None; serialization = "None" };
    { variant = "ProjectList"; wire = "project/list"; params_type = "v2::ProjectListParams"; response_type = "v2::ProjectListResponse"; experimental = Some "project/list"; serialization = "global_shared_read(\"projects\")" };
    { variant = "ProjectRead"; wire = "project/read"; params_type = "v2::ProjectReadParams"; response_type = "v2::ProjectReadResponse"; experimental = Some "project/read"; serialization = "global_shared_read(\"projects\")" };
    { variant = "ProjectCreate"; wire = "project/create"; params_type = "v2::ProjectCreateParams"; response_type = "v2::ProjectCreateResponse"; experimental = Some "project/create"; serialization = "global(\"projects\")" };
    { variant = "ProjectImport"; wire = "project/import"; params_type = "v2::ProjectImportParams"; response_type = "v2::ProjectImportResponse"; experimental = Some "project/import"; serialization = "global(\"projects\")" };
    { variant = "ProjectUpdate"; wire = "project/update"; params_type = "v2::ProjectUpdateParams"; response_type = "v2::ProjectUpdateResponse"; experimental = Some "project/update"; serialization = "global(\"projects\")" };
    { variant = "ProjectMove"; wire = "project/move"; params_type = "v2::ProjectMoveParams"; response_type = "v2::ProjectMoveResponse"; experimental = Some "project/move"; serialization = "global(\"projects\")" };
    { variant = "ProjectDelete"; wire = "project/delete"; params_type = "v2::ProjectDeleteParams"; response_type = "v2::ProjectDeleteResponse"; experimental = Some "project/delete"; serialization = "global(\"projects\")" };
    { variant = "ThreadSectionList"; wire = "threadSection/list"; params_type = "v2::ThreadSectionListParams"; response_type = "v2::ThreadSectionListResponse"; experimental = None; serialization = "global_shared_read(\"thread-sections\")" };
    { variant = "ThreadSectionCreate"; wire = "threadSection/create"; params_type = "v2::ThreadSectionCreateParams"; response_type = "v2::ThreadSectionCreateResponse"; experimental = None; serialization = "global(\"thread-sections\")" };
    { variant = "ThreadSectionUpdate"; wire = "threadSection/update"; params_type = "v2::ThreadSectionUpdateParams"; response_type = "v2::ThreadSectionUpdateResponse"; experimental = None; serialization = "global(\"thread-sections\")" };
    { variant = "ThreadSectionDelete"; wire = "threadSection/delete"; params_type = "v2::ThreadSectionDeleteParams"; response_type = "v2::ThreadSectionDeleteResponse"; experimental = None; serialization = "global(\"thread-sections\")" };
    { variant = "ThreadSearch"; wire = "thread/search"; params_type = "v2::ThreadSearchParams"; response_type = "v2::ThreadSearchResponse"; experimental = Some "thread/search"; serialization = "None" };
    { variant = "ThreadSearchStream"; wire = "thread/search/stream"; params_type = "v2::ThreadSearchParams"; response_type = "v2::ThreadSearchResponse"; experimental = Some "thread/search/stream"; serialization = "None" };
    { variant = "ThreadSearchCancel"; wire = "thread/search/cancel"; params_type = "v2::ThreadSearchCancelParams"; response_type = "v2::ThreadSearchCancelResponse"; experimental = Some "thread/search/cancel"; serialization = "None" };
    { variant = "ThreadSearchStreamCancel"; wire = "thread/search/stream/cancel"; params_type = "v2::ThreadSearchCancelParams"; response_type = "v2::ThreadSearchCancelResponse"; experimental = Some "thread/search/stream/cancel"; serialization = "None" };
    { variant = "ThreadSearchOccurrences"; wire = "thread/searchOccurrences"; params_type = "v2::ThreadSearchOccurrencesParams"; response_type = "v2::ThreadSearchOccurrencesResponse"; experimental = Some "thread/searchOccurrences"; serialization = "None" };
    { variant = "ThreadLoadedList"; wire = "thread/loaded/list"; params_type = "v2::ThreadLoadedListParams"; response_type = "v2::ThreadLoadedListResponse"; experimental = None; serialization = "None" };
    { variant = "ThreadRead"; wire = "thread/read"; params_type = "v2::ThreadReadParams"; response_type = "v2::ThreadReadResponse"; experimental = None; serialization = "thread_id(params.thread_id)" };
    { variant = "ThreadReadStateUpdate"; wire = "thread/readState/update"; params_type = "v2::ThreadReadStateUpdateParams"; response_type = "v2::ThreadReadStateUpdateResponse"; experimental = Some "thread/readState/update"; serialization = "thread_id(params.thread_id)" };
    { variant = "ThreadTurnsList"; wire = "thread/turns/list"; params_type = "v2::ThreadTurnsListParams"; response_type = "v2::ThreadTurnsListResponse"; experimental = None; serialization = "None" };
    { variant = "ThreadMetadataList"; wire = "thread/metadata/list"; params_type = "v2::ThreadMetadataListParams"; response_type = "v2::ThreadMetadataListResponse"; experimental = Some "thread/metadata/list"; serialization = "None" };
    { variant = "ThreadItemsList"; wire = "thread/items/list"; params_type = "v2::ThreadItemsListParams"; response_type = "v2::ThreadItemsListResponse"; experimental = None; serialization = "None" };
    { variant = "ThreadItemsRead"; wire = "thread/items/read"; params_type = "v2::ThreadItemsReadParams"; response_type = "v2::ThreadItemsReadResponse"; experimental = Some "thread/items/read"; serialization = "None" };
    { variant = "ThreadImageRead"; wire = "thread/images/read"; params_type = "v2::ThreadImageReadParams"; response_type = "v2::ThreadImageReadResponse"; experimental = Some "thread/images/read"; serialization = "None" };
    { variant = "ThreadGuardianReview"; wire = "thread/guardianReview"; params_type = "v2::ThreadGuardianReviewParams"; response_type = "v2::ThreadGuardianReviewResponse"; experimental = Some "thread/guardianReview"; serialization = "thread_id(params.thread_id)" };
    { variant = "ThreadInjectItems"; wire = "thread/inject_items"; params_type = "v2::ThreadInjectItemsParams"; response_type = "v2::ThreadInjectItemsResponse"; experimental = None; serialization = "thread_id(params.thread_id)" };
    { variant = "ThreadPrepareApprovedPlan"; wire = "thread/prepareApprovedPlan"; params_type = "v2::ThreadPrepareApprovedPlanParams"; response_type = "v2::ThreadPrepareApprovedPlanResponse"; experimental = Some "thread/prepareApprovedPlan"; serialization = "thread_id(params.thread_id)" };
    { variant = "SkillsList"; wire = "skills/list"; params_type = "v2::SkillsListParams"; response_type = "v2::SkillsListResponse"; experimental = None; serialization = "global_shared_read(\"config\")" };
    { variant = "SkillsExtraRootsSet"; wire = "skills/extraRoots/set"; params_type = "v2::SkillsExtraRootsSetParams"; response_type = "v2::SkillsExtraRootsSetResponse"; experimental = None; serialization = "global(\"config\")" };
    { variant = "HooksList"; wire = "hooks/list"; params_type = "v2::HooksListParams"; response_type = "v2::HooksListResponse"; experimental = None; serialization = "global_shared_read(\"config\")" };
    { variant = "MarketplaceAdd"; wire = "marketplace/add"; params_type = "v2::MarketplaceAddParams"; response_type = "v2::MarketplaceAddResponse"; experimental = None; serialization = "global(\"config\")" };
    { variant = "MarketplaceRemove"; wire = "marketplace/remove"; params_type = "v2::MarketplaceRemoveParams"; response_type = "v2::MarketplaceRemoveResponse"; experimental = None; serialization = "global(\"config\")" };
    { variant = "MarketplaceUpgrade"; wire = "marketplace/upgrade"; params_type = "v2::MarketplaceUpgradeParams"; response_type = "v2::MarketplaceUpgradeResponse"; experimental = None; serialization = "global(\"config\")" };
    { variant = "PluginList"; wire = "plugin/list"; params_type = "v2::PluginListParams"; response_type = "v2::PluginListResponse"; experimental = None; serialization = "None" };
    { variant = "PluginSearch"; wire = "plugin/search"; params_type = "v2::PluginSearchParams"; response_type = "v2::PluginSearchResponse"; experimental = Some "plugin/search"; serialization = "None" };
    { variant = "PluginInstalled"; wire = "plugin/installed"; params_type = "v2::PluginInstalledParams"; response_type = "v2::PluginInstalledResponse"; experimental = None; serialization = "None" };
    { variant = "PluginReconcile"; wire = "plugin/reconcile"; params_type = "v2::PluginReconcileParams"; response_type = "v2::PluginReconcileResponse"; experimental = None; serialization = "None" };
    { variant = "PluginRead"; wire = "plugin/read"; params_type = "v2::PluginReadParams"; response_type = "v2::PluginReadResponse"; experimental = None; serialization = "None" };
    { variant = "PluginSkillRead"; wire = "plugin/skill/read"; params_type = "v2::PluginSkillReadParams"; response_type = "v2::PluginSkillReadResponse"; experimental = None; serialization = "global(\"config\")" };
    { variant = "PluginShareSave"; wire = "plugin/share/save"; params_type = "v2::PluginShareSaveParams"; response_type = "v2::PluginShareSaveResponse"; experimental = None; serialization = "global(\"config\")" };
    { variant = "PluginShareUpdateTargets"; wire = "plugin/share/updateTargets"; params_type = "v2::PluginShareUpdateTargetsParams"; response_type = "v2::PluginShareUpdateTargetsResponse"; experimental = None; serialization = "global(\"config\")" };
    { variant = "PluginShareList"; wire = "plugin/share/list"; params_type = "v2::PluginShareListParams"; response_type = "v2::PluginShareListResponse"; experimental = None; serialization = "global(\"config\")" };
    { variant = "PluginShareCheckout"; wire = "plugin/share/checkout"; params_type = "v2::PluginShareCheckoutParams"; response_type = "v2::PluginShareCheckoutResponse"; experimental = None; serialization = "global(\"config\")" };
    { variant = "PluginShareDelete"; wire = "plugin/share/delete"; params_type = "v2::PluginShareDeleteParams"; response_type = "v2::PluginShareDeleteResponse"; experimental = None; serialization = "global(\"config\")" };
    { variant = "AppsRead"; wire = "app/read"; params_type = "v2::AppsReadParams"; response_type = "v2::AppsReadResponse"; experimental = None; serialization = "None" };
    { variant = "AppsList"; wire = "app/list"; params_type = "v2::AppsListParams"; response_type = "v2::AppsListResponse"; experimental = None; serialization = "None" };
    { variant = "AppsInstalled"; wire = "app/installed"; params_type = "v2::AppsInstalledParams"; response_type = "v2::AppsInstalledResponse"; experimental = None; serialization = "None" };
    { variant = "FsReadFile"; wire = "fs/readFile"; params_type = "v2::FsReadFileParams"; response_type = "v2::FsReadFileResponse"; experimental = None; serialization = "None" };
    { variant = "FsWriteFile"; wire = "fs/writeFile"; params_type = "v2::FsWriteFileParams"; response_type = "v2::FsWriteFileResponse"; experimental = None; serialization = "None" };
    { variant = "FsCreateDirectory"; wire = "fs/createDirectory"; params_type = "v2::FsCreateDirectoryParams"; response_type = "v2::FsCreateDirectoryResponse"; experimental = None; serialization = "None" };
    { variant = "FsCreateUniqueDirectory"; wire = "fs/createUniqueDirectory"; params_type = "v2::FsCreateUniqueDirectoryParams"; response_type = "v2::FsCreateUniqueDirectoryResponse"; experimental = Some "fs/createUniqueDirectory"; serialization = "None" };
    { variant = "FsGetMetadata"; wire = "fs/getMetadata"; params_type = "v2::FsGetMetadataParams"; response_type = "v2::FsGetMetadataResponse"; experimental = None; serialization = "None" };
    { variant = "FsReadDirectory"; wire = "fs/readDirectory"; params_type = "v2::FsReadDirectoryParams"; response_type = "v2::FsReadDirectoryResponse"; experimental = None; serialization = "None" };
    { variant = "FsRemove"; wire = "fs/remove"; params_type = "v2::FsRemoveParams"; response_type = "v2::FsRemoveResponse"; experimental = None; serialization = "None" };
    { variant = "FsCopy"; wire = "fs/copy"; params_type = "v2::FsCopyParams"; response_type = "v2::FsCopyResponse"; experimental = None; serialization = "None" };
    { variant = "FsWatch"; wire = "fs/watch"; params_type = "v2::FsWatchParams"; response_type = "v2::FsWatchResponse"; experimental = None; serialization = "fs_watch_id(params.watch_id)" };
    { variant = "FsUnwatch"; wire = "fs/unwatch"; params_type = "v2::FsUnwatchParams"; response_type = "v2::FsUnwatchResponse"; experimental = None; serialization = "fs_watch_id(params.watch_id)" };
    { variant = "SkillsConfigWrite"; wire = "skills/config/write"; params_type = "v2::SkillsConfigWriteParams"; response_type = "v2::SkillsConfigWriteResponse"; experimental = None; serialization = "global(\"config\")" };
    { variant = "PluginInstall"; wire = "plugin/install"; params_type = "v2::PluginInstallParams"; response_type = "v2::PluginInstallResponse"; experimental = None; serialization = "global(\"config\")" };
    { variant = "PluginUninstall"; wire = "plugin/uninstall"; params_type = "v2::PluginUninstallParams"; response_type = "v2::PluginUninstallResponse"; experimental = None; serialization = "global(\"config\")" };
    { variant = "TurnStart"; wire = "turn/start"; params_type = "v2::TurnStartParams"; response_type = "v2::TurnStartResponse"; experimental = None; serialization = "thread_id(params.thread_id)" };
    { variant = "TurnSettingsUpdate"; wire = "turn/settings/update"; params_type = "v2::TurnSettingsUpdateParams"; response_type = "v2::TurnSettingsUpdateResponse"; experimental = Some "turn/settings/update"; serialization = "thread_id(params.thread_id)" };
    { variant = "TurnSteer"; wire = "turn/steer"; params_type = "v2::TurnSteerParams"; response_type = "v2::TurnSteerResponse"; experimental = None; serialization = "thread_id(params.thread_id)" };
    { variant = "TurnInterrupt"; wire = "turn/interrupt"; params_type = "v2::TurnInterruptParams"; response_type = "v2::TurnInterruptResponse"; experimental = None; serialization = "thread_id(params.thread_id)" };
    { variant = "ThreadRealtimeStart"; wire = "thread/realtime/start"; params_type = "v2::ThreadRealtimeStartParams"; response_type = "v2::ThreadRealtimeStartResponse"; experimental = Some "thread/realtime/start"; serialization = "thread_id(params.thread_id)" };
    { variant = "ThreadRealtimeAppendAudio"; wire = "thread/realtime/appendAudio"; params_type = "v2::ThreadRealtimeAppendAudioParams"; response_type = "v2::ThreadRealtimeAppendAudioResponse"; experimental = Some "thread/realtime/appendAudio"; serialization = "thread_id(params.thread_id)" };
    { variant = "ThreadRealtimeAppendText"; wire = "thread/realtime/appendText"; params_type = "v2::ThreadRealtimeAppendTextParams"; response_type = "v2::ThreadRealtimeAppendTextResponse"; experimental = Some "thread/realtime/appendText"; serialization = "thread_id(params.thread_id)" };
    { variant = "ThreadRealtimeAppendSpeech"; wire = "thread/realtime/appendSpeech"; params_type = "v2::ThreadRealtimeAppendSpeechParams"; response_type = "v2::ThreadRealtimeAppendSpeechResponse"; experimental = Some "thread/realtime/appendSpeech"; serialization = "thread_id(params.thread_id)" };
    { variant = "ThreadRealtimeStop"; wire = "thread/realtime/stop"; params_type = "v2::ThreadRealtimeStopParams"; response_type = "v2::ThreadRealtimeStopResponse"; experimental = Some "thread/realtime/stop"; serialization = "thread_id(params.thread_id)" };
    { variant = "ThreadTimelineList"; wire = "thread/timeline/list"; params_type = "v2::ThreadTimelineListParams"; response_type = "v2::ThreadTimelineListResponse"; experimental = Some "thread/timeline/list"; serialization = "thread_id(params.thread_id)" };
    { variant = "ThreadRealtimeList"; wire = "thread/realtime/list"; params_type = "v2::ThreadRealtimeListParams"; response_type = "v2::ThreadRealtimeListResponse"; experimental = Some "thread/realtime/list"; serialization = "thread_id(params.thread_id)" };
    { variant = "ThreadRealtimeListVoices"; wire = "thread/realtime/listVoices"; params_type = "v2::ThreadRealtimeListVoicesParams"; response_type = "v2::ThreadRealtimeListVoicesResponse"; experimental = Some "thread/realtime/listVoices"; serialization = "None" };
    { variant = "ReviewStart"; wire = "review/start"; params_type = "v2::ReviewStartParams"; response_type = "v2::ReviewStartResponse"; experimental = None; serialization = "thread_id(params.thread_id)" };
    { variant = "ModelList"; wire = "model/list"; params_type = "v2::ModelListParams"; response_type = "v2::ModelListResponse"; experimental = None; serialization = "None" };
    { variant = "GatewayOAuthRead"; wire = "account/gatewayOAuth/read"; params_type = "v2::NullableGatewayOAuthReadParams"; response_type = "v2::GatewayOAuthReadResponse"; experimental = None; serialization = "None" };
    { variant = "GatewayOAuthLogin"; wire = "account/gatewayOAuth/login"; params_type = "v2::NullableGatewayOAuthLoginParams"; response_type = "v2::GatewayOAuthLoginResponse"; experimental = None; serialization = "None" };
    { variant = "GatewayOAuthCancel"; wire = "account/gatewayOAuth/cancel"; params_type = "Option<()>"; response_type = "v2::GatewayOAuthCancelResponse"; experimental = None; serialization = "None" };
    { variant = "ModelProviderList"; wire = "modelProvider/list"; params_type = "v2::ModelProviderListParams"; response_type = "v2::ModelProviderListResponse"; experimental = None; serialization = "global_shared_read(\"config\")" };
    { variant = "ModelProviderConfigWrite"; wire = "modelProvider/config/write"; params_type = "v2::ModelProviderConfigWriteParams"; response_type = "v2::ModelProviderConfigWriteResponse"; experimental = None; serialization = "global(\"config\")" };
    { variant = "ModelProviderDefaultSet"; wire = "modelProvider/default/set"; params_type = "v2::ModelProviderDefaultSetParams"; response_type = "v2::ConfigWriteResponse"; experimental = None; serialization = "global(\"config\")" };
    { variant = "ModelProviderCapabilitiesRead"; wire = "modelProvider/capabilities/read"; params_type = "v2::ModelProviderCapabilitiesReadParams"; response_type = "v2::ModelProviderCapabilitiesReadResponse"; experimental = None; serialization = "None" };
    { variant = "ExperimentalFeatureList"; wire = "experimentalFeature/list"; params_type = "v2::ExperimentalFeatureListParams"; response_type = "v2::ExperimentalFeatureListResponse"; experimental = None; serialization = "global(\"config\")" };
    { variant = "PermissionProfileList"; wire = "permissionProfile/list"; params_type = "v2::PermissionProfileListParams"; response_type = "v2::PermissionProfileListResponse"; experimental = None; serialization = "global_shared_read(\"config\")" };
    { variant = "ExperimentalFeatureEnablementSet"; wire = "experimentalFeature/enablement/set"; params_type = "v2::ExperimentalFeatureEnablementSetParams"; response_type = "v2::ExperimentalFeatureEnablementSetResponse"; experimental = None; serialization = "global(\"config\")" };
    { variant = "RemoteControlEnable"; wire = "remoteControl/enable"; params_type = "v2::NullableRemoteControlEnableParams"; response_type = "v2::RemoteControlEnableResponse"; experimental = Some "remoteControl/enable"; serialization = "global(\"remote-control\")" };
    { variant = "RemoteControlDisable"; wire = "remoteControl/disable"; params_type = "v2::NullableRemoteControlDisableParams"; response_type = "v2::RemoteControlDisableResponse"; experimental = Some "remoteControl/disable"; serialization = "global(\"remote-control\")" };
    { variant = "RemoteControlStatusRead"; wire = "remoteControl/status/read"; params_type = "Option<()>"; response_type = "v2::RemoteControlStatusReadResponse"; experimental = Some "remoteControl/status/read"; serialization = "global_shared_read(\"remote-control\")" };
    { variant = "RemoteControlPairingStart"; wire = "remoteControl/pairing/start"; params_type = "v2::RemoteControlPairingStartParams"; response_type = "v2::RemoteControlPairingStartResponse"; experimental = Some "remoteControl/pairing/start"; serialization = "global(\"remote-control-pairing\")" };
    { variant = "RemoteControlPairingStatus"; wire = "remoteControl/pairing/status"; params_type = "v2::RemoteControlPairingStatusParams"; response_type = "v2::RemoteControlPairingStatusResponse"; experimental = Some "remoteControl/pairing/status"; serialization = "global_shared_read(\"remote-control-pairing\")" };
    { variant = "RemoteControlClientsList"; wire = "remoteControl/client/list"; params_type = "v2::RemoteControlClientsListParams"; response_type = "v2::RemoteControlClientsListResponse"; experimental = Some "remoteControl/client/list"; serialization = "global_shared_read(\"remote-control-clients\")" };
    { variant = "RemoteControlClientsRevoke"; wire = "remoteControl/client/revoke"; params_type = "v2::RemoteControlClientsRevokeParams"; response_type = "v2::RemoteControlClientsRevokeResponse"; experimental = Some "remoteControl/client/revoke"; serialization = "global(\"remote-control-clients\")" };
    { variant = "CollaborationModeList"; wire = "collaborationMode/list"; params_type = "v2::CollaborationModeListParams"; response_type = "v2::CollaborationModeListResponse"; experimental = Some "collaborationMode/list"; serialization = "None" };
    { variant = "MockExperimentalMethod"; wire = "mock/experimentalMethod"; params_type = "v2::MockExperimentalMethodParams"; response_type = "v2::MockExperimentalMethodResponse"; experimental = Some "mock/experimentalMethod"; serialization = "None" };
    { variant = "EnvironmentAdd"; wire = "environment/add"; params_type = "v2::EnvironmentAddParams"; response_type = "v2::EnvironmentAddResponse"; experimental = Some "environment/add"; serialization = "global(\"environment\")" };
    { variant = "EnvironmentInfo"; wire = "environment/info"; params_type = "v2::EnvironmentInfoParams"; response_type = "v2::EnvironmentInfoResponse"; experimental = Some "environment/info"; serialization = "global_shared_read(\"environment\")" };
    { variant = "EnvironmentStatus"; wire = "environment/status"; params_type = "v2::EnvironmentStatusParams"; response_type = "v2::EnvironmentStatusResponse"; experimental = Some "environment/status"; serialization = "global_shared_read(\"environment\")" };
    { variant = "McpServerOauthLogin"; wire = "mcpServer/oauth/login"; params_type = "v2::McpServerOauthLoginParams"; response_type = "v2::McpServerOauthLoginResponse"; experimental = None; serialization = "mcp_oauth_server(params.name)" };
    { variant = "McpServerRefresh"; wire = "config/mcpServer/reload"; params_type = "Option<()>"; response_type = "v2::McpServerRefreshResponse"; experimental = None; serialization = "global(\"mcp-registry\")" };
    { variant = "McpServerStatusList"; wire = "mcpServerStatus/list"; params_type = "v2::ListMcpServerStatusParams"; response_type = "v2::ListMcpServerStatusResponse"; experimental = None; serialization = "global(\"mcp-registry\")" };
    { variant = "McpResourceRead"; wire = "mcpServer/resource/read"; params_type = "v2::McpResourceReadParams"; response_type = "v2::McpResourceReadResponse"; experimental = None; serialization = "optional_thread_id(params.thread_id)" };
    { variant = "McpServerEventStreamStart"; wire = "mcpServer/event/stream/start"; params_type = "v2::McpServerEventStreamStartParams"; response_type = "v2::McpServerEventStreamStartResponse"; experimental = Some "mcpServer/event/stream/start"; serialization = "None" };
    { variant = "McpServerEventStreamStop"; wire = "mcpServer/event/stream/stop"; params_type = "v2::McpServerEventStreamStopParams"; response_type = "v2::McpServerEventStreamStopResponse"; experimental = Some "mcpServer/event/stream/stop"; serialization = "None" };
    { variant = "McpServerToolCall"; wire = "mcpServer/tool/call"; params_type = "v2::McpServerToolCallParams"; response_type = "v2::McpServerToolCallResponse"; experimental = None; serialization = "thread_id(params.thread_id)" };
    { variant = "WindowsSandboxSetupStart"; wire = "windowsSandbox/setupStart"; params_type = "v2::WindowsSandboxSetupStartParams"; response_type = "v2::WindowsSandboxSetupStartResponse"; experimental = None; serialization = "global(\"windows-sandbox-setup\")" };
    { variant = "WindowsSandboxReadiness"; wire = "windowsSandbox/readiness"; params_type = "Option<()>"; response_type = "v2::WindowsSandboxReadinessResponse"; experimental = None; serialization = "global(\"config\")" };
    { variant = "LoginAccount"; wire = "account/login/start"; params_type = "v2::LoginAccountParams"; response_type = "v2::LoginAccountResponse"; experimental = None; serialization = "global(\"account-auth\")" };
    { variant = "BedrockDiscover"; wire = "account/bedrock/discover"; params_type = "v2::BedrockDiscoverParams"; response_type = "v2::BedrockDiscoverResponse"; experimental = Some "account/bedrock/discover"; serialization = "global_shared_read(\"account-auth\")" };
    { variant = "BedrockSetup"; wire = "account/bedrock/setup"; params_type = "v2::BedrockSetupParams"; response_type = "v2::BedrockSetupResponse"; experimental = Some "account/bedrock/setup"; serialization = "global(\"account-auth\")" };
    { variant = "GcpSetup"; wire = "account/gcp/setup"; params_type = "v2::GcpSetupParams"; response_type = "v2::GcpSetupResponse"; experimental = Some "account/gcp/setup"; serialization = "global(\"account-auth\")" };
    { variant = "BedrockCheckGovCloudRequirements"; wire = "account/bedrock/checkGovCloudRequirements"; params_type = "v2::BedrockCheckGovCloudRequirementsParams"; response_type = "v2::BedrockCheckGovCloudRequirementsResponse"; experimental = Some "account/bedrock/checkGovCloudRequirements"; serialization = "global(\"account-auth\")" };
    { variant = "CancelLoginAccount"; wire = "account/login/cancel"; params_type = "v2::CancelLoginAccountParams"; response_type = "v2::CancelLoginAccountResponse"; experimental = None; serialization = "global(\"account-auth\")" };
    { variant = "AccountSessionsAdd"; wire = "accountSession/add"; params_type = "v2::AccountSessionsAddParams"; response_type = "v2::AccountSessionsAddResponse"; experimental = Some "accountSession/add"; serialization = "global(\"account-auth\")" };
    { variant = "AccountSessionsList"; wire = "accountSession/list"; params_type = "v2::AccountSessionsListParams"; response_type = "v2::AccountSessionsResponse"; experimental = Some "accountSession/list"; serialization = "global(\"account-auth\")" };
    { variant = "AccountSessionsSwitch"; wire = "accountSession/switch"; params_type = "v2::AccountSessionsSwitchParams"; response_type = "v2::AccountSessionsSwitchResponse"; experimental = Some "accountSession/switch"; serialization = "global(\"account-auth\")" };
    { variant = "LogoutAccount"; wire = "account/logout"; params_type = "Option<()>"; response_type = "v2::LogoutAccountResponse"; experimental = None; serialization = "global(\"account-auth\")" };
    { variant = "GetAccountSecuritySetup"; wire = "account/securitySetup/read"; params_type = "Option<()>"; response_type = "v2::GetAccountSecuritySetupResponse"; experimental = None; serialization = "None" };
    { variant = "GetAccountRateLimits"; wire = "account/rateLimits/read"; params_type = "v2::NullableGetAccountRateLimitsParams"; response_type = "v2::GetAccountRateLimitsResponse"; experimental = None; serialization = "None" };
    { variant = "ConsumeAccountRateLimitResetCredit"; wire = "account/rateLimitResetCredit/consume"; params_type = "v2::ConsumeAccountRateLimitResetCreditParams"; response_type = "v2::ConsumeAccountRateLimitResetCreditResponse"; experimental = None; serialization = "global(\"account-auth\")" };
    { variant = "GetAccountTokenUsage"; wire = "account/usage/read"; params_type = "v2::NullableGetAccountTokenUsageParams"; response_type = "v2::GetAccountTokenUsageResponse"; experimental = None; serialization = "None" };
    { variant = "AccountVoiceSettingsRead"; wire = "account/voiceSettings/read"; params_type = "v2::NullableAccountVoiceSettingsReadParams"; response_type = "v2::AccountVoiceSettingsReadResponse"; experimental = Some "account/voiceSettings/read"; serialization = "None" };
    { variant = "AccountVoiceSettingsWrite"; wire = "account/voiceSettings/write"; params_type = "v2::AccountVoiceSettingsWriteParams"; response_type = "v2::AccountVoiceSettingsWriteResponse"; experimental = Some "account/voiceSettings/write"; serialization = "global(\"account-auth\")" };
    { variant = "GetWorkspaceMessages"; wire = "account/workspaceMessages/read"; params_type = "Option<()>"; response_type = "v2::GetWorkspaceMessagesResponse"; experimental = None; serialization = "None" };
    { variant = "DismissOrganizationMessage"; wire = "account/organizationMessages/dismiss"; params_type = "v2::DismissOrganizationMessageParams"; response_type = "v2::DismissOrganizationMessageResponse"; experimental = None; serialization = "global(\"organization-messages\")" };
    { variant = "SendAddCreditsNudgeEmail"; wire = "account/sendAddCreditsNudgeEmail"; params_type = "v2::SendAddCreditsNudgeEmailParams"; response_type = "v2::SendAddCreditsNudgeEmailResponse"; experimental = None; serialization = "global(\"account-auth\")" };
    { variant = "FeedbackUpload"; wire = "feedback/upload"; params_type = "v2::FeedbackUploadParams"; response_type = "v2::FeedbackUploadResponse"; experimental = None; serialization = "None" };
    { variant = "FeedbackSave"; wire = "feedback/save"; params_type = "v2::FeedbackSaveParams"; response_type = "v2::FeedbackSaveResponse"; experimental = None; serialization = "None" };
    { variant = "OneOffCommandExec"; wire = "command/exec"; params_type = "v2::CommandExecParams"; response_type = "v2::CommandExecResponse"; experimental = None; serialization = "optional_command_process_id(params.process_id)" };
    { variant = "CommandExecWrite"; wire = "command/exec/write"; params_type = "v2::CommandExecWriteParams"; response_type = "v2::CommandExecWriteResponse"; experimental = None; serialization = "command_process_id(params.process_id)" };
    { variant = "CommandExecTerminate"; wire = "command/exec/terminate"; params_type = "v2::CommandExecTerminateParams"; response_type = "v2::CommandExecTerminateResponse"; experimental = None; serialization = "command_process_id(params.process_id)" };
    { variant = "CommandExecResize"; wire = "command/exec/resize"; params_type = "v2::CommandExecResizeParams"; response_type = "v2::CommandExecResizeResponse"; experimental = None; serialization = "command_process_id(params.process_id)" };
    { variant = "ProcessSpawn"; wire = "process/spawn"; params_type = "v2::ProcessSpawnParams"; response_type = "v2::ProcessSpawnResponse"; experimental = Some "process/spawn"; serialization = "process_handle(params.process_handle)" };
    { variant = "ProcessWriteStdin"; wire = "process/writeStdin"; params_type = "v2::ProcessWriteStdinParams"; response_type = "v2::ProcessWriteStdinResponse"; experimental = Some "process/writeStdin"; serialization = "process_handle(params.process_handle)" };
    { variant = "ProcessKill"; wire = "process/kill"; params_type = "v2::ProcessKillParams"; response_type = "v2::ProcessKillResponse"; experimental = Some "process/kill"; serialization = "process_handle(params.process_handle)" };
    { variant = "ProcessResizePty"; wire = "process/resizePty"; params_type = "v2::ProcessResizePtyParams"; response_type = "v2::ProcessResizePtyResponse"; experimental = Some "process/resizePty"; serialization = "process_handle(params.process_handle)" };
    { variant = "ConfigRead"; wire = "config/read"; params_type = "v2::ConfigReadParams"; response_type = "v2::ConfigReadResponse"; experimental = None; serialization = "global_shared_read(\"config\")" };
    { variant = "ExternalAgentConfigDetect"; wire = "externalAgentConfig/detect"; params_type = "v2::ExternalAgentConfigDetectParams"; response_type = "v2::ExternalAgentConfigDetectResponse"; experimental = None; serialization = "global(\"external-agent-detect\")" };
    { variant = "ExternalAgentConfigImport"; wire = "externalAgentConfig/import"; params_type = "v2::ExternalAgentConfigImportParams"; response_type = "v2::ExternalAgentConfigImportResponse"; experimental = None; serialization = "global(\"config\")" };
    { variant = "ExternalAgentConfigImportHistoryRecord"; wire = "externalAgentConfig/import/recordHistory"; params_type = "v2::ExternalAgentConfigImportHistoryRecordParams"; response_type = "v2::ExternalAgentConfigImportHistoryRecordResponse"; experimental = None; serialization = "global(\"config\")" };
    { variant = "ExternalAgentConfigImportHistoriesRead"; wire = "externalAgentConfig/import/readHistories"; params_type = "Option<()>"; response_type = "v2::ExternalAgentConfigImportHistoriesReadResponse"; experimental = None; serialization = "global_shared_read(\"config\")" };
    { variant = "ConfigValueWrite"; wire = "config/value/write"; params_type = "v2::ConfigValueWriteParams"; response_type = "v2::ConfigWriteResponse"; experimental = None; serialization = "global(\"config\")" };
    { variant = "ConfigBatchWrite"; wire = "config/batchWrite"; params_type = "v2::ConfigBatchWriteParams"; response_type = "v2::ConfigWriteResponse"; experimental = None; serialization = "global(\"config\")" };
    { variant = "ConfigRequirementsRead"; wire = "configRequirements/read"; params_type = "Option<()>"; response_type = "v2::ConfigRequirementsReadResponse"; experimental = None; serialization = "global_shared_read(\"config\")" };
    { variant = "GetAccount"; wire = "account/read"; params_type = "v2::GetAccountParams"; response_type = "v2::GetAccountResponse"; experimental = None; serialization = "global(\"account-auth\")" };
    { variant = "GetConversationSummary"; wire = "getConversationSummary"; params_type = "v1::GetConversationSummaryParams"; response_type = "v1::GetConversationSummaryResponse"; experimental = None; serialization = "None" };
    { variant = "GitDiffToRemote"; wire = "gitDiffToRemote"; params_type = "v1::GitDiffToRemoteParams"; response_type = "v1::GitDiffToRemoteResponse"; experimental = None; serialization = "None" };
    { variant = "GetAuthStatus"; wire = "getAuthStatus"; params_type = "v1::GetAuthStatusParams"; response_type = "v1::GetAuthStatusResponse"; experimental = None; serialization = "global(\"account-auth\")" };
    { variant = "FuzzyFileSearch"; wire = "fuzzyFileSearch"; params_type = "FuzzyFileSearchParams"; response_type = "FuzzyFileSearchResponse"; experimental = None; serialization = "None" };
    { variant = "FuzzyFileSearchSessionStart"; wire = "fuzzyFileSearch/sessionStart"; params_type = "FuzzyFileSearchSessionStartParams"; response_type = "FuzzyFileSearchSessionStartResponse"; experimental = Some "fuzzyFileSearch/sessionStart"; serialization = "fuzzy_session_id(params.session_id)" };
    { variant = "FuzzyFileSearchSessionUpdate"; wire = "fuzzyFileSearch/sessionUpdate"; params_type = "FuzzyFileSearchSessionUpdateParams"; response_type = "FuzzyFileSearchSessionUpdateResponse"; experimental = Some "fuzzyFileSearch/sessionUpdate"; serialization = "fuzzy_session_id(params.session_id)" };
    { variant = "FuzzyFileSearchSessionStop"; wire = "fuzzyFileSearch/sessionStop"; params_type = "FuzzyFileSearchSessionStopParams"; response_type = "FuzzyFileSearchSessionStopResponse"; experimental = Some "fuzzyFileSearch/sessionStop"; serialization = "fuzzy_session_id(params.session_id)" };
  ]

let server_requests : server_request list =
  [
    { variant = "CommandExecutionRequestApproval"; wire = "item/commandExecution/requestApproval"; params_type = "v2::CommandExecutionRequestApprovalParams"; response_type = "v2::CommandExecutionRequestApprovalResponse"; experimental = None };
    { variant = "FileChangeRequestApproval"; wire = "item/fileChange/requestApproval"; params_type = "v2::FileChangeRequestApprovalParams"; response_type = "v2::FileChangeRequestApprovalResponse"; experimental = None };
    { variant = "ToolRequestUserInput"; wire = "item/tool/requestUserInput"; params_type = "v2::ToolRequestUserInputParams"; response_type = "v2::ToolRequestUserInputResponse"; experimental = None };
    { variant = "McpServerElicitationRequest"; wire = "mcpServer/elicitation/request"; params_type = "v2::McpServerElicitationRequestParams"; response_type = "v2::McpServerElicitationRequestResponse"; experimental = None };
    { variant = "PermissionsRequestApproval"; wire = "item/permissions/requestApproval"; params_type = "v2::PermissionsRequestApprovalParams"; response_type = "v2::PermissionsRequestApprovalResponse"; experimental = None };
    { variant = "DynamicToolCall"; wire = "item/tool/call"; params_type = "v2::DynamicToolCallParams"; response_type = "v2::DynamicToolCallResult"; experimental = None };
    { variant = "ChatgptAuthTokensRefresh"; wire = "account/chatgptAuthTokens/refresh"; params_type = "v2::ChatgptAuthTokensRefreshParams"; response_type = "v2::ChatgptAuthTokensRefreshResponse"; experimental = None };
    { variant = "AttestationGenerate"; wire = "attestation/generate"; params_type = "v2::AttestationGenerateParams"; response_type = "v2::AttestationGenerateResponse"; experimental = None };
    { variant = "ApplyPatchApproval"; wire = "applyPatchApproval"; params_type = "v1::ApplyPatchApprovalParams"; response_type = "v1::ApplyPatchApprovalResponse"; experimental = None };
    { variant = "ExecCommandApproval"; wire = "execCommandApproval"; params_type = "v1::ExecCommandApprovalParams"; response_type = "v1::ExecCommandApprovalResponse"; experimental = None };
  ]

let server_notifications : server_notification list =
  [
    { variant = "Error"; wire = "error"; payload_type = "v2::ErrorNotification"; experimental = None };
    { variant = "ThreadStarted"; wire = "thread/started"; payload_type = "v2::ThreadStartedNotification"; experimental = None };
    { variant = "ThreadStatusChanged"; wire = "thread/status/changed"; payload_type = "v2::ThreadStatusChangedNotification"; experimental = None };
    { variant = "ThreadReadStateChanged"; wire = "thread/readState/changed"; payload_type = "v2::ThreadReadStateChangedNotification"; experimental = None };
    { variant = "ThreadArchived"; wire = "thread/archived"; payload_type = "v2::ThreadArchivedNotification"; experimental = None };
    { variant = "ThreadDeleted"; wire = "thread/deleted"; payload_type = "v2::ThreadDeletedNotification"; experimental = None };
    { variant = "ThreadUnarchived"; wire = "thread/unarchived"; payload_type = "v2::ThreadUnarchivedNotification"; experimental = None };
    { variant = "ThreadClosed"; wire = "thread/closed"; payload_type = "v2::ThreadClosedNotification"; experimental = None };
    { variant = "ThreadReverted"; wire = "thread/reverted"; payload_type = "v2::ThreadRevertedNotification"; experimental = None };
    { variant = "SkillsChanged"; wire = "skills/changed"; payload_type = "v2::SkillsChangedNotification"; experimental = None };
    { variant = "ThreadNameUpdated"; wire = "thread/name/updated"; payload_type = "v2::ThreadNameUpdatedNotification"; experimental = None };
    { variant = "ThreadSectionChanged"; wire = "thread/section/changed"; payload_type = "v2::ThreadSectionChangedNotification"; experimental = None };
    { variant = "ThreadAttachmentUpdated"; wire = "thread/attachment/updated"; payload_type = "v2::ThreadAttachmentUpdatedNotification"; experimental = None };
    { variant = "ThreadGoalUpdated"; wire = "thread/goal/updated"; payload_type = "v2::ThreadGoalUpdatedNotification"; experimental = None };
    { variant = "ThreadPredictionUpdated"; wire = "thread/prediction/updated"; payload_type = "v2::ThreadPredictionUpdatedNotification"; experimental = None };
    { variant = "ThreadGoalCleared"; wire = "thread/goal/cleared"; payload_type = "v2::ThreadGoalClearedNotification"; experimental = None };
    { variant = "ThreadQueueChanged"; wire = "thread/queue/changed"; payload_type = "v2::ThreadQueueChangedNotification"; experimental = None };
    { variant = "ProjectChanged"; wire = "project/changed"; payload_type = "v2::ProjectChangedNotification"; experimental = None };
    { variant = "ThreadProjectUpdated"; wire = "thread/project/updated"; payload_type = "v2::ThreadProjectUpdatedNotification"; experimental = None };
    { variant = "EnvironmentConnected"; wire = "thread/environment/connected"; payload_type = "v2::EnvironmentConnectionNotification"; experimental = None };
    { variant = "EnvironmentDisconnected"; wire = "thread/environment/disconnected"; payload_type = "v2::EnvironmentConnectionNotification"; experimental = None };
    { variant = "ThreadSettingsUpdated"; wire = "thread/settings/updated"; payload_type = "v2::ThreadSettingsUpdatedNotification"; experimental = None };
    { variant = "ThreadTokenUsageUpdated"; wire = "thread/tokenUsage/updated"; payload_type = "v2::ThreadTokenUsageUpdatedNotification"; experimental = None };
    { variant = "ThreadSampleTextDelta"; wire = "thread/sample/textDelta"; payload_type = "v2::ThreadSampleTextDeltaNotification"; experimental = None };
    { variant = "TurnStarted"; wire = "turn/started"; payload_type = "v2::TurnStartedNotification"; experimental = None };
    { variant = "HookStarted"; wire = "hook/started"; payload_type = "v2::HookStartedNotification"; experimental = None };
    { variant = "TurnCompleted"; wire = "turn/completed"; payload_type = "v2::TurnCompletedNotification"; experimental = None };
    { variant = "HookCompleted"; wire = "hook/completed"; payload_type = "v2::HookCompletedNotification"; experimental = None };
    { variant = "TurnDiffUpdated"; wire = "turn/diff/updated"; payload_type = "v2::TurnDiffUpdatedNotification"; experimental = None };
    { variant = "TurnPlanUpdated"; wire = "turn/plan/updated"; payload_type = "v2::TurnPlanUpdatedNotification"; experimental = None };
    { variant = "ItemStarted"; wire = "item/started"; payload_type = "v2::ItemStartedNotification"; experimental = None };
    { variant = "ItemGuardianApprovalReviewStarted"; wire = "item/autoApprovalReview/started"; payload_type = "v2::ItemGuardianApprovalReviewStartedNotification"; experimental = None };
    { variant = "ItemGuardianApprovalReviewCompleted"; wire = "item/autoApprovalReview/completed"; payload_type = "v2::ItemGuardianApprovalReviewCompletedNotification"; experimental = None };
    { variant = "StrictReviewRequired"; wire = "autoApprovalReview/strictReviewRequired"; payload_type = "v2::StrictReviewRequiredNotification"; experimental = None };
    { variant = "ItemCompleted"; wire = "item/completed"; payload_type = "v2::ItemCompletedNotification"; experimental = None };
    { variant = "RawResponseItemCompleted"; wire = "rawResponseItem/completed"; payload_type = "v2::RawResponseItemCompletedNotification"; experimental = None };
    { variant = "RawResponseCompleted"; wire = "rawResponse/completed"; payload_type = "v2::RawResponseCompletedNotification"; experimental = None };
    { variant = "AgentMessageDelta"; wire = "item/agentMessage/delta"; payload_type = "v2::AgentMessageDeltaNotification"; experimental = None };
    { variant = "PlanDelta"; wire = "item/plan/delta"; payload_type = "v2::PlanDeltaNotification"; experimental = None };
    { variant = "CommandExecOutputDelta"; wire = "command/exec/outputDelta"; payload_type = "v2::CommandExecOutputDeltaNotification"; experimental = None };
    { variant = "ProcessOutputDelta"; wire = "process/outputDelta"; payload_type = "v2::ProcessOutputDeltaNotification"; experimental = None };
    { variant = "ThreadSearchPartial"; wire = "thread/search/partial"; payload_type = "v2::ThreadSearchPartialNotification"; experimental = None };
    { variant = "ProcessExited"; wire = "process/exited"; payload_type = "v2::ProcessExitedNotification"; experimental = None };
    { variant = "CommandExecutionOutputDelta"; wire = "item/commandExecution/outputDelta"; payload_type = "v2::CommandExecutionOutputDeltaNotification"; experimental = None };
    { variant = "TerminalInteraction"; wire = "item/commandExecution/terminalInteraction"; payload_type = "v2::TerminalInteractionNotification"; experimental = None };
    { variant = "FileChangeOutputDelta"; wire = "item/fileChange/outputDelta"; payload_type = "v2::FileChangeOutputDeltaNotification"; experimental = None };
    { variant = "FileChangePatchUpdated"; wire = "item/fileChange/patchUpdated"; payload_type = "v2::FileChangePatchUpdatedNotification"; experimental = None };
    { variant = "ServerRequestResolved"; wire = "serverRequest/resolved"; payload_type = "v2::ServerRequestResolvedNotification"; experimental = None };
    { variant = "McpToolCallProgress"; wire = "item/mcpToolCall/progress"; payload_type = "v2::McpToolCallProgressNotification"; experimental = None };
    { variant = "McpServerOauthLoginCompleted"; wire = "mcpServer/oauthLogin/completed"; payload_type = "v2::McpServerOauthLoginCompletedNotification"; experimental = None };
    { variant = "McpServerStatusUpdated"; wire = "mcpServer/startupStatus/updated"; payload_type = "v2::McpServerStatusUpdatedNotification"; experimental = None };
    { variant = "McpServerEventStream"; wire = "mcpServer/event/stream/notification"; payload_type = "v2::McpServerEventStreamNotification"; experimental = None };
    { variant = "AccountUpdated"; wire = "account/updated"; payload_type = "v2::AccountUpdatedNotification"; experimental = None };
    { variant = "GatewayOAuthChanged"; wire = "account/gatewayOAuth/changed"; payload_type = "v2::GatewayOAuthChangedNotification"; experimental = None };
    { variant = "AccountRateLimitsUpdated"; wire = "account/rateLimits/updated"; payload_type = "v2::AccountRateLimitsUpdatedNotification"; experimental = None };
    { variant = "AppListUpdated"; wire = "app/list/updated"; payload_type = "v2::AppListUpdatedNotification"; experimental = None };
    { variant = "RemoteControlStatusChanged"; wire = "remoteControl/status/changed"; payload_type = "v2::RemoteControlStatusChangedNotification"; experimental = None };
    { variant = "ExternalAgentConfigImportProgress"; wire = "externalAgentConfig/import/progress"; payload_type = "v2::ExternalAgentConfigImportProgressNotification"; experimental = None };
    { variant = "ExternalAgentConfigImportCompleted"; wire = "externalAgentConfig/import/completed"; payload_type = "v2::ExternalAgentConfigImportCompletedNotification"; experimental = None };
    { variant = "FsChanged"; wire = "fs/changed"; payload_type = "v2::FsChangedNotification"; experimental = None };
    { variant = "ReasoningSummaryTextDelta"; wire = "item/reasoning/summaryTextDelta"; payload_type = "v2::ReasoningSummaryTextDeltaNotification"; experimental = None };
    { variant = "ReasoningSummaryPartAdded"; wire = "item/reasoning/summaryPartAdded"; payload_type = "v2::ReasoningSummaryPartAddedNotification"; experimental = None };
    { variant = "ReasoningTextDelta"; wire = "item/reasoning/textDelta"; payload_type = "v2::ReasoningTextDeltaNotification"; experimental = None };
    { variant = "ContextCompacted"; wire = "thread/compacted"; payload_type = "v2::ContextCompactedNotification"; experimental = None };
    { variant = "ModelRerouted"; wire = "model/rerouted"; payload_type = "v2::ModelReroutedNotification"; experimental = None };
    { variant = "ModelVerification"; wire = "model/verification"; payload_type = "v2::ModelVerificationNotification"; experimental = None };
    { variant = "AuthRecoveryStarted"; wire = "modelProvider/authRecoveryStarted"; payload_type = "v2::AuthRecoveryNotification"; experimental = None };
    { variant = "AuthRecoveryCompleted"; wire = "modelProvider/authRecoveryCompleted"; payload_type = "v2::AuthRecoveryNotification"; experimental = None };
    { variant = "TurnModerationMetadata"; wire = "turn/moderationMetadata"; payload_type = "v2::TurnModerationMetadataNotification"; experimental = None };
    { variant = "ModelSafetyBufferingUpdated"; wire = "model/safetyBuffering/updated"; payload_type = "v2::ModelSafetyBufferingUpdatedNotification"; experimental = None };
    { variant = "Warning"; wire = "warning"; payload_type = "v2::WarningNotification"; experimental = None };
    { variant = "GuardianWarning"; wire = "guardianWarning"; payload_type = "v2::GuardianWarningNotification"; experimental = None };
    { variant = "DeprecationNotice"; wire = "deprecationNotice"; payload_type = "v2::DeprecationNoticeNotification"; experimental = None };
    { variant = "ConfigWarning"; wire = "configWarning"; payload_type = "v2::ConfigWarningNotification"; experimental = None };
    { variant = "FuzzyFileSearchSessionUpdated"; wire = "fuzzyFileSearch/sessionUpdated"; payload_type = "FuzzyFileSearchSessionUpdatedNotification"; experimental = None };
    { variant = "FuzzyFileSearchSessionCompleted"; wire = "fuzzyFileSearch/sessionCompleted"; payload_type = "FuzzyFileSearchSessionCompletedNotification"; experimental = None };
    { variant = "ThreadRealtimeStarted"; wire = "thread/realtime/started"; payload_type = "v2::ThreadRealtimeStartedNotification"; experimental = None };
    { variant = "ThreadRealtimeItemAdded"; wire = "thread/realtime/itemAdded"; payload_type = "v2::ThreadRealtimeItemAddedNotification"; experimental = None };
    { variant = "ThreadRealtimeItemStarted"; wire = "thread/realtime/item/started"; payload_type = "v2::ThreadRealtimeItemStartedNotification"; experimental = None };
    { variant = "ThreadRealtimeItemTranscriptDelta"; wire = "thread/realtime/item/transcript/delta"; payload_type = "v2::ThreadRealtimeItemTranscriptDeltaNotification"; experimental = None };
    { variant = "ThreadRealtimeItemCompleted"; wire = "thread/realtime/item/completed"; payload_type = "v2::ThreadRealtimeItemCompletedNotification"; experimental = None };
    { variant = "ThreadRealtimeTranscriptDelta"; wire = "thread/realtime/transcript/delta"; payload_type = "v2::ThreadRealtimeTranscriptDeltaNotification"; experimental = None };
    { variant = "ThreadRealtimeTranscriptDone"; wire = "thread/realtime/transcript/done"; payload_type = "v2::ThreadRealtimeTranscriptDoneNotification"; experimental = None };
    { variant = "ThreadRealtimeOutputAudioDelta"; wire = "thread/realtime/outputAudio/delta"; payload_type = "v2::ThreadRealtimeOutputAudioDeltaNotification"; experimental = None };
    { variant = "ThreadRealtimeSdp"; wire = "thread/realtime/sdp"; payload_type = "v2::ThreadRealtimeSdpNotification"; experimental = None };
    { variant = "ThreadRealtimeError"; wire = "thread/realtime/error"; payload_type = "v2::ThreadRealtimeErrorNotification"; experimental = None };
    { variant = "ThreadRealtimeClosed"; wire = "thread/realtime/closed"; payload_type = "v2::ThreadRealtimeClosedNotification"; experimental = None };
    { variant = "WindowsWorldWritableWarning"; wire = "windows/worldWritableWarning"; payload_type = "v2::WindowsWorldWritableWarningNotification"; experimental = None };
    { variant = "WindowsSandboxSetupCompleted"; wire = "windowsSandbox/setupCompleted"; payload_type = "v2::WindowsSandboxSetupCompletedNotification"; experimental = None };
    { variant = "AccountLoginCompleted"; wire = "account/login/completed"; payload_type = "v2::AccountLoginCompletedNotification"; experimental = None };
  ]

(* client_notification_definitions! { Initialized } *)
let client_notifications : string list = [ "initialized" ]

let find_client_request wire =
  List.find_opt (fun (r : client_request) -> r.wire = wire) client_requests

let find_server_request wire =
  List.find_opt (fun (r : server_request) -> r.wire = wire) server_requests

let find_server_notification wire =
  List.find_opt
    (fun (n : server_notification) -> n.wire = wire)
    server_notifications
