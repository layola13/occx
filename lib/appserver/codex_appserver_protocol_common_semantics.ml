(* Completeness deepening round 8 (appserver line): behavioral 1:1
   transcription of generic-note Partial module
   app-server-protocol/src/protocol/common.rs (openai/codex 52baeae).
   AuthMode, the client/server request + notification definition
   macro tables (variant, wire, params/response types, experimental
   reason, inspect_params, serialization scope, manual payload
   conversion, stable/experimental schema split), serialization-scope
   resolution, experimental gating precedence, JSON-RPC conversion
   shapes, fuzzy-file-search wire types and the notification
   envelope; schema/TS export execution stays in COVERAGE.md.
   Overlap note (ococ reuse registry only): wire names overlap
   codex_methods.ml dispatch table; no code linked or copied. *)

module J = Codex_json

let transcribed_modules =
  [ ("app-server-protocol/src/protocol/common.rs", 4864) ]

let message_board_client_name = "codex_message_board"

(* ---------- AuthMode (serde lowercase + explicit renames) ---------- *)
let auth_mode_variants =
  [
    ("ApiKey", "apikey"); ("Chatgpt", "chatgpt");
    ("ChatgptAuthTokens", "chatgptAuthTokens"); ("Headers", "headers");
    ("AgentIdentity", "agentIdentity");
    ("PersonalAccessToken", "personalAccessToken");
    ("BedrockApiKey", "bedrockApiKey");
    ("BedrockAccessKeys", "bedrockAccessKeys");
  ]

let auth_mode_of_wire wire =
  List.find_map
    (fun (variant, w) -> if w = wire then Some variant else None)
    auth_mode_variants

let has_chatgpt_account = function
  | "Chatgpt" | "ChatgptAuthTokens" | "PersonalAccessToken" -> true
  | _ -> false

let uses_codex_backend = function
  | "Chatgpt" | "ChatgptAuthTokens" | "Headers" | "AgentIdentity"
  | "PersonalAccessToken" ->
      true
  | _ -> false

(* ---------- definition tables ---------- *)
type client_request_def = {
  variant : string;
  wire : string;
  params_type : string;
  response_type : string;
  experimental_reason : string option;
  inspect_params : bool;
  serialization : string; (* macro form, e.g. thread_id(params.thread_id) *)
  manual_payload_conversion : bool;
  stable_schema : string option;
  experimental_schema : string option;
}

let client_request_defs : client_request_def list =
  [
    { variant = "Initialize"; wire = "initialize"; params_type = "v1::InitializeParams"; response_type = "v1::InitializeResponse"; experimental_reason = None; inspect_params = false; serialization = "None"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "ServerDiagnostics"; wire = "server/diagnostics"; params_type = "v2::ServerDiagnosticsParams"; response_type = "v2::ServerDiagnosticsResponse"; experimental_reason = (Some "server/diagnostics"); inspect_params = false; serialization = "None"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "UserVerificationStatus"; wire = "userVerification/status"; params_type = "v2::UserVerificationStatusParams"; response_type = "v2::UserVerificationStatusResponse"; experimental_reason = (Some "userVerification/status"); inspect_params = false; serialization = "None"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "UserVerificationEnroll"; wire = "userVerification/enroll"; params_type = "v2::UserVerificationEnrollParams"; response_type = "v2::UserVerificationEnrollResponse"; experimental_reason = (Some "userVerification/enroll"); inspect_params = false; serialization = "None"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "UserVerificationDelete"; wire = "userVerification/delete"; params_type = "v2::UserVerificationDeleteParams"; response_type = "v2::UserVerificationDeleteResponse"; experimental_reason = (Some "userVerification/delete"); inspect_params = false; serialization = "None"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "UserVerificationVerify"; wire = "userVerification/verify"; params_type = "v2::UserVerificationVerifyParams"; response_type = "v2::UserVerificationVerifyResponse"; experimental_reason = (Some "userVerification/verify"); inspect_params = false; serialization = "None"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "UserVerificationCancel"; wire = "userVerification/cancel"; params_type = "v2::UserVerificationCancelParams"; response_type = "v2::UserVerificationCancelResponse"; experimental_reason = (Some "userVerification/cancel"); inspect_params = false; serialization = "None"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "ThreadStart"; wire = "thread/start"; params_type = "v2::ThreadStartParams"; response_type = "v2::ThreadStartResponse"; experimental_reason = None; inspect_params = true; serialization = "None"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "ThreadResume"; wire = "thread/resume"; params_type = "v2::ThreadResumeParams"; response_type = "v2::ThreadResumeResponse"; experimental_reason = None; inspect_params = true; serialization = "thread_or_path(params.thread_id, params.path)"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "ThreadFork"; wire = "thread/fork"; params_type = "v2::ThreadForkParams"; response_type = "v2::ThreadForkResponse"; experimental_reason = None; inspect_params = true; serialization = "thread_or_path(params.thread_id, params.path)"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "ThreadSample"; wire = "thread/sample"; params_type = "?"; response_type = "v2::ThreadSampleResponse"; experimental_reason = (Some "thread/sample"); inspect_params = false; serialization = "None"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "ThreadSampleCancel"; wire = "thread/sample/cancel"; params_type = "v2::ThreadSampleCancelParams"; response_type = "v2::ThreadSampleCancelResponse"; experimental_reason = (Some "thread/sample/cancel"); inspect_params = false; serialization = "None"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "ThreadArchive"; wire = "thread/archive"; params_type = "v2::ThreadArchiveParams"; response_type = "v2::ThreadArchiveResponse"; experimental_reason = None; inspect_params = false; serialization = "thread_id(params.thread_id)"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "ThreadDelete"; wire = "thread/delete"; params_type = "v2::ThreadDeleteParams"; response_type = "v2::ThreadDeleteResponse"; experimental_reason = None; inspect_params = true; serialization = "thread_id(params.thread_id)"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "ThreadUnsubscribe"; wire = "thread/unsubscribe"; params_type = "v2::ThreadUnsubscribeParams"; response_type = "v2::ThreadUnsubscribeResponse"; experimental_reason = None; inspect_params = false; serialization = "thread_id(params.thread_id)"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "ThreadIncrementElicitation"; wire = "thread/increment_elicitation"; params_type = "v2::ThreadIncrementElicitationParams"; response_type = "v2::ThreadIncrementElicitationResponse"; experimental_reason = (Some "thread/increment_elicitation"); inspect_params = false; serialization = "thread_id(params.thread_id)"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "ThreadDecrementElicitation"; wire = "thread/decrement_elicitation"; params_type = "v2::ThreadDecrementElicitationParams"; response_type = "v2::ThreadDecrementElicitationResponse"; experimental_reason = (Some "thread/decrement_elicitation"); inspect_params = false; serialization = "thread_id(params.thread_id)"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "ThreadSetName"; wire = "thread/name/set"; params_type = "v2::ThreadSetNameParams"; response_type = "v2::ThreadSetNameResponse"; experimental_reason = None; inspect_params = false; serialization = "thread_id(params.thread_id)"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "ThreadPredictionRequest"; wire = "thread/prediction/request"; params_type = "v2::ThreadPredictionRequestParams"; response_type = "v2::ThreadPredictionRequestResponse"; experimental_reason = (Some "thread/prediction/request"); inspect_params = false; serialization = "thread_id(params.thread_id)"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "ThreadGoalSet"; wire = "thread/goal/set"; params_type = "v2::ThreadGoalSetParams"; response_type = "v2::ThreadGoalSetResponse"; experimental_reason = None; inspect_params = false; serialization = "thread_id(params.thread_id)"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "ThreadGoalGet"; wire = "thread/goal/get"; params_type = "v2::ThreadGoalGetParams"; response_type = "v2::ThreadGoalGetResponse"; experimental_reason = None; inspect_params = false; serialization = "thread_id(params.thread_id)"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "ThreadGoalClear"; wire = "thread/goal/clear"; params_type = "v2::ThreadGoalClearParams"; response_type = "v2::ThreadGoalClearResponse"; experimental_reason = None; inspect_params = false; serialization = "thread_id(params.thread_id)"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "ThreadQueueAdd"; wire = "thread/queue/add"; params_type = "v2::ThreadQueueAddParams"; response_type = "v2::ThreadQueueAddResponse"; experimental_reason = (Some "thread/queue/add"); inspect_params = false; serialization = "thread_id(params.thread_id)"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "ThreadQueueList"; wire = "thread/queue/list"; params_type = "v2::ThreadQueueListParams"; response_type = "v2::ThreadQueueListResponse"; experimental_reason = (Some "thread/queue/list"); inspect_params = false; serialization = "thread_id(params.thread_id)"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "ThreadQueueUpdate"; wire = "thread/queue/update"; params_type = "v2::ThreadQueueUpdateParams"; response_type = "v2::ThreadQueueUpdateResponse"; experimental_reason = (Some "thread/queue/update"); inspect_params = false; serialization = "thread_id(params.thread_id)"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "ThreadQueueDelete"; wire = "thread/queue/delete"; params_type = "v2::ThreadQueueDeleteParams"; response_type = "v2::ThreadQueueDeleteResponse"; experimental_reason = (Some "thread/queue/delete"); inspect_params = false; serialization = "thread_id(params.thread_id)"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "ThreadQueueReorder"; wire = "thread/queue/reorder"; params_type = "v2::ThreadQueueReorderParams"; response_type = "v2::ThreadQueueReorderResponse"; experimental_reason = (Some "thread/queue/reorder"); inspect_params = false; serialization = "thread_id(params.thread_id)"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "ThreadQueueStart"; wire = "thread/queue/start"; params_type = "v2::ThreadQueueStartParams"; response_type = "v2::ThreadQueueStartResponse"; experimental_reason = (Some "thread/queue/start"); inspect_params = false; serialization = "thread_id(params.thread_id)"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "ThreadMetadataUpdate"; wire = "thread/metadata/update"; params_type = "v2::ThreadMetadataUpdateParams"; response_type = "v2::ThreadMetadataUpdateResponse"; experimental_reason = None; inspect_params = true; serialization = "thread_id(params.thread_id)"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "ThreadAttachmentAdd"; wire = "thread/attachment/add"; params_type = "v2::ThreadAttachmentAddParams"; response_type = "v2::ThreadAttachmentAddResponse"; experimental_reason = None; inspect_params = false; serialization = "thread_id(params.thread_id)"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "ThreadAttachmentList"; wire = "thread/attachment/list"; params_type = "v2::ThreadAttachmentListParams"; response_type = "v2::ThreadAttachmentListResponse"; experimental_reason = None; inspect_params = false; serialization = "None"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "ThreadAttachmentOwnerList"; wire = "thread/attachmentOwner/list"; params_type = "v2::ThreadAttachmentOwnerListParams"; response_type = "v2::ThreadAttachmentOwnerListResponse"; experimental_reason = None; inspect_params = false; serialization = "None"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "ThreadAttachmentRemove"; wire = "thread/attachment/remove"; params_type = "v2::ThreadAttachmentRemoveParams"; response_type = "v2::ThreadAttachmentRemoveResponse"; experimental_reason = None; inspect_params = false; serialization = "thread_id(params.thread_id)"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "ThreadSectionMove"; wire = "thread/section/move"; params_type = "v2::ThreadSectionMoveParams"; response_type = "v2::ThreadSectionMoveResponse"; experimental_reason = None; inspect_params = false; serialization = "thread_id(params.thread_id)"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "ThreadEnvironmentAttach"; wire = "thread/environment/attach"; params_type = "v2::ThreadEnvironmentAttachParams"; response_type = "v2::ThreadEnvironmentAttachResponse"; experimental_reason = (Some "thread/environment/attach"); inspect_params = false; serialization = "thread_id(params.thread_id)"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "ThreadSettingsUpdate"; wire = "thread/settings/update"; params_type = "v2::ThreadSettingsUpdateParams"; response_type = "v2::ThreadSettingsUpdateResponse"; experimental_reason = (Some "thread/settings/update"); inspect_params = true; serialization = "thread_id(params.thread_id)"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "ThreadMemoryModeSet"; wire = "thread/memoryMode/set"; params_type = "v2::ThreadMemoryModeSetParams"; response_type = "v2::ThreadMemoryModeSetResponse"; experimental_reason = (Some "thread/memoryMode/set"); inspect_params = false; serialization = "thread_id(params.thread_id)"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "ThreadMemoryRead"; wire = "thread/memory/read"; params_type = "v2::ThreadMemoryReadParams"; response_type = "v2::ThreadMemoryReadResponse"; experimental_reason = (Some "thread/memory/read"); inspect_params = false; serialization = "thread_id(params.thread_id)"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "MemoryStatus"; wire = "memory/status"; params_type = "v2::MemoryStatusParams"; response_type = "v2::MemoryStatusResponse"; experimental_reason = (Some "memory/status"); inspect_params = false; serialization = "global(\"memory\")"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "MemoryReset"; wire = "memory/reset"; params_type = "Option<()>"; response_type = "v2::MemoryResetResponse"; experimental_reason = (Some "memory/reset"); inspect_params = false; serialization = "global(\"memory\")"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "RolloutCompress"; wire = "rollout/compress"; params_type = "Option<()>"; response_type = "v2::RolloutCompressResponse"; experimental_reason = (Some "rollout/compress"); inspect_params = false; serialization = "None"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "ThreadUnarchive"; wire = "thread/unarchive"; params_type = "v2::ThreadUnarchiveParams"; response_type = "v2::ThreadUnarchiveResponse"; experimental_reason = None; inspect_params = false; serialization = "thread_id(params.thread_id)"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "ThreadCompactStart"; wire = "thread/compact/start"; params_type = "v2::ThreadCompactStartParams"; response_type = "v2::ThreadCompactStartResponse"; experimental_reason = None; inspect_params = false; serialization = "thread_id(params.thread_id)"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "ThreadShellCommand"; wire = "thread/shellCommand"; params_type = "v2::ThreadShellCommandParams"; response_type = "v2::ThreadShellCommandResponse"; experimental_reason = None; inspect_params = false; serialization = "thread_id(params.thread_id)"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "ThreadApproveGuardianDeniedAction"; wire = "thread/approveGuardianDeniedAction"; params_type = "v2::ThreadApproveGuardianDeniedActionParams"; response_type = "v2::ThreadApproveGuardianDeniedActionResponse"; experimental_reason = None; inspect_params = false; serialization = "thread_id(params.thread_id)"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "ThreadBackgroundTerminalsClean"; wire = "thread/backgroundTerminals/clean"; params_type = "v2::ThreadBackgroundTerminalsCleanParams"; response_type = "v2::ThreadBackgroundTerminalsCleanResponse"; experimental_reason = (Some "thread/backgroundTerminals/clean"); inspect_params = false; serialization = "thread_id(params.thread_id)"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "ThreadBackgroundTerminalsList"; wire = "thread/backgroundTerminals/list"; params_type = "v2::ThreadBackgroundTerminalsListParams"; response_type = "v2::ThreadBackgroundTerminalsListResponse"; experimental_reason = (Some "thread/backgroundTerminals/list"); inspect_params = false; serialization = "thread_id(params.thread_id)"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "ThreadBackgroundTerminalsTerminate"; wire = "thread/backgroundTerminals/terminate"; params_type = "v2::ThreadBackgroundTerminalsTerminateParams"; response_type = "v2::ThreadBackgroundTerminalsTerminateResponse"; experimental_reason = (Some "thread/backgroundTerminals/terminate"); inspect_params = false; serialization = "thread_id(params.thread_id)"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "ThreadRevert"; wire = "thread/revert"; params_type = "v2::ThreadRevertParams"; response_type = "v2::ThreadRevertResponse"; experimental_reason = None; inspect_params = false; serialization = "thread_id(params.thread_id)"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "ThreadList"; wire = "thread/list"; params_type = "v2::ThreadListParams"; response_type = "v2::ThreadListResponse"; experimental_reason = None; inspect_params = true; serialization = "None"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "ProjectList"; wire = "project/list"; params_type = "v2::ProjectListParams"; response_type = "v2::ProjectListResponse"; experimental_reason = (Some "project/list"); inspect_params = false; serialization = "global_shared_read(\"projects\")"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "ProjectRead"; wire = "project/read"; params_type = "v2::ProjectReadParams"; response_type = "v2::ProjectReadResponse"; experimental_reason = (Some "project/read"); inspect_params = false; serialization = "global_shared_read(\"projects\")"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "ProjectCreate"; wire = "project/create"; params_type = "v2::ProjectCreateParams"; response_type = "v2::ProjectCreateResponse"; experimental_reason = (Some "project/create"); inspect_params = false; serialization = "global(\"projects\")"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "ProjectImport"; wire = "project/import"; params_type = "v2::ProjectImportParams"; response_type = "v2::ProjectImportResponse"; experimental_reason = (Some "project/import"); inspect_params = false; serialization = "global(\"projects\")"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "ProjectUpdate"; wire = "project/update"; params_type = "v2::ProjectUpdateParams"; response_type = "v2::ProjectUpdateResponse"; experimental_reason = (Some "project/update"); inspect_params = false; serialization = "global(\"projects\")"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "ProjectMove"; wire = "project/move"; params_type = "v2::ProjectMoveParams"; response_type = "v2::ProjectMoveResponse"; experimental_reason = (Some "project/move"); inspect_params = false; serialization = "global(\"projects\")"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "ProjectDelete"; wire = "project/delete"; params_type = "v2::ProjectDeleteParams"; response_type = "v2::ProjectDeleteResponse"; experimental_reason = (Some "project/delete"); inspect_params = false; serialization = "global(\"projects\")"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "ThreadSectionList"; wire = "threadSection/list"; params_type = "v2::ThreadSectionListParams"; response_type = "v2::ThreadSectionListResponse"; experimental_reason = None; inspect_params = false; serialization = "global_shared_read(\"thread-sections\")"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "ThreadSectionCreate"; wire = "threadSection/create"; params_type = "v2::ThreadSectionCreateParams"; response_type = "v2::ThreadSectionCreateResponse"; experimental_reason = None; inspect_params = false; serialization = "global(\"thread-sections\")"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "ThreadSectionUpdate"; wire = "threadSection/update"; params_type = "v2::ThreadSectionUpdateParams"; response_type = "v2::ThreadSectionUpdateResponse"; experimental_reason = None; inspect_params = false; serialization = "global(\"thread-sections\")"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "ThreadSectionDelete"; wire = "threadSection/delete"; params_type = "v2::ThreadSectionDeleteParams"; response_type = "v2::ThreadSectionDeleteResponse"; experimental_reason = None; inspect_params = false; serialization = "global(\"thread-sections\")"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "ThreadSearch"; wire = "thread/search"; params_type = "v2::ThreadSearchParams"; response_type = "v2::ThreadSearchResponse"; experimental_reason = (Some "thread/search"); inspect_params = false; serialization = "None"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "ThreadSearchStream"; wire = "thread/search/stream"; params_type = "v2::ThreadSearchParams"; response_type = "v2::ThreadSearchResponse"; experimental_reason = (Some "thread/search/stream"); inspect_params = false; serialization = "None"; manual_payload_conversion = true; stable_schema = None; experimental_schema = None };
    { variant = "ThreadSearchCancel"; wire = "thread/search/cancel"; params_type = "v2::ThreadSearchCancelParams"; response_type = "v2::ThreadSearchCancelResponse"; experimental_reason = (Some "thread/search/cancel"); inspect_params = false; serialization = "None"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "ThreadSearchStreamCancel"; wire = "thread/search/stream/cancel"; params_type = "v2::ThreadSearchCancelParams"; response_type = "v2::ThreadSearchCancelResponse"; experimental_reason = (Some "thread/search/stream/cancel"); inspect_params = false; serialization = "None"; manual_payload_conversion = true; stable_schema = None; experimental_schema = None };
    { variant = "ThreadSearchOccurrences"; wire = "thread/searchOccurrences"; params_type = "?"; response_type = "v2::ThreadSearchOccurrencesResponse"; experimental_reason = (Some "thread/searchOccurrences"); inspect_params = false; serialization = "None"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "ThreadLoadedList"; wire = "thread/loaded/list"; params_type = "v2::ThreadLoadedListParams"; response_type = "v2::ThreadLoadedListResponse"; experimental_reason = None; inspect_params = false; serialization = "None"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "ThreadRead"; wire = "thread/read"; params_type = "v2::ThreadReadParams"; response_type = "v2::ThreadReadResponse"; experimental_reason = None; inspect_params = false; serialization = "thread_id(params.thread_id)"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "ThreadReadStateUpdate"; wire = "thread/readState/update"; params_type = "v2::ThreadReadStateUpdateParams"; response_type = "v2::ThreadReadStateUpdateResponse"; experimental_reason = (Some "thread/readState/update"); inspect_params = false; serialization = "thread_id(params.thread_id)"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "ThreadTurnsList"; wire = "thread/turns/list"; params_type = "v2::ThreadTurnsListParams"; response_type = "v2::ThreadTurnsListPage<v2::ThreadTurnRows>"; experimental_reason = None; inspect_params = true; serialization = "None"; manual_payload_conversion = false; stable_schema = (Some "v2::ThreadTurnsListResponse"); experimental_schema = (Some "v2::ThreadTurnsListPage") };
    { variant = "ThreadMetadataList"; wire = "thread/metadata/list"; params_type = "v2::ThreadMetadataListParams"; response_type = "v2::ThreadMetadataListResponse"; experimental_reason = (Some "thread/metadata/list"); inspect_params = false; serialization = "None"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "ThreadItemsList"; wire = "thread/items/list"; params_type = "v2::ThreadItemsListParams"; response_type = "v2::ThreadItemsListPage<v2::ThreadItemRows>"; experimental_reason = None; inspect_params = true; serialization = "None"; manual_payload_conversion = false; stable_schema = (Some "v2::ThreadItemsListResponse"); experimental_schema = (Some "v2::ThreadItemsListPage") };
    { variant = "ThreadItemsRead"; wire = "thread/items/read"; params_type = "?"; response_type = "v2::ThreadItemsReadResponse<v2::ThreadItemRows>"; experimental_reason = (Some "thread/items/read"); inspect_params = false; serialization = "None"; manual_payload_conversion = false; stable_schema = (Some "v2::ThreadItemsReadResponse"); experimental_schema = (Some "v2::ThreadItemsReadResponse") };
    { variant = "ThreadImageRead"; wire = "thread/images/read"; params_type = "v2::ThreadImageReadParams"; response_type = "v2::ThreadImageReadResponse"; experimental_reason = (Some "thread/images/read"); inspect_params = false; serialization = "None"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "ThreadGuardianReview"; wire = "thread/guardianReview"; params_type = "v2::ThreadGuardianReviewParams"; response_type = "v2::ThreadGuardianReviewResponse"; experimental_reason = (Some "thread/guardianReview"); inspect_params = false; serialization = "thread_id(params.thread_id)"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "ThreadInjectItems"; wire = "thread/inject_items"; params_type = "v2::ThreadInjectItemsParams"; response_type = "v2::ThreadInjectItemsResponse"; experimental_reason = None; inspect_params = false; serialization = "thread_id(params.thread_id)"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "ThreadPrepareApprovedPlan"; wire = "thread/prepareApprovedPlan"; params_type = "v2::ThreadPrepareApprovedPlanParams"; response_type = "v2::ThreadPrepareApprovedPlanResponse"; experimental_reason = (Some "thread/prepareApprovedPlan"); inspect_params = false; serialization = "thread_id(params.thread_id)"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "SkillsList"; wire = "skills/list"; params_type = "v2::SkillsListParams"; response_type = "v2::SkillsListResponse"; experimental_reason = None; inspect_params = false; serialization = "global_shared_read(\"config\")"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "SkillsExtraRootsSet"; wire = "skills/extraRoots/set"; params_type = "v2::SkillsExtraRootsSetParams"; response_type = "v2::SkillsExtraRootsSetResponse"; experimental_reason = None; inspect_params = false; serialization = "global(\"config\")"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "HooksList"; wire = "hooks/list"; params_type = "v2::HooksListParams"; response_type = "v2::HooksListResponse"; experimental_reason = None; inspect_params = false; serialization = "global_shared_read(\"config\")"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "MarketplaceAdd"; wire = "marketplace/add"; params_type = "v2::MarketplaceAddParams"; response_type = "v2::MarketplaceAddResponse"; experimental_reason = None; inspect_params = false; serialization = "global(\"config\")"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "MarketplaceRemove"; wire = "marketplace/remove"; params_type = "v2::MarketplaceRemoveParams"; response_type = "v2::MarketplaceRemoveResponse"; experimental_reason = None; inspect_params = false; serialization = "global(\"config\")"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "MarketplaceUpgrade"; wire = "marketplace/upgrade"; params_type = "v2::MarketplaceUpgradeParams"; response_type = "v2::MarketplaceUpgradeResponse"; experimental_reason = None; inspect_params = false; serialization = "global(\"config\")"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "PluginList"; wire = "plugin/list"; params_type = "v2::PluginListParams"; response_type = "v2::PluginListResponse"; experimental_reason = None; inspect_params = false; serialization = "None"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "PluginSearch"; wire = "plugin/search"; params_type = "v2::PluginSearchParams"; response_type = "v2::PluginSearchResponse"; experimental_reason = (Some "plugin/search"); inspect_params = false; serialization = "None"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "PluginInstalled"; wire = "plugin/installed"; params_type = "v2::PluginInstalledParams"; response_type = "v2::PluginInstalledResponse"; experimental_reason = None; inspect_params = false; serialization = "None"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "PluginReconcile"; wire = "plugin/reconcile"; params_type = "v2::PluginReconcileParams"; response_type = "v2::PluginReconcileResponse"; experimental_reason = None; inspect_params = false; serialization = "None"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "PluginRead"; wire = "plugin/read"; params_type = "v2::PluginReadParams"; response_type = "v2::PluginReadResponse"; experimental_reason = None; inspect_params = false; serialization = "None"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "PluginSkillRead"; wire = "plugin/skill/read"; params_type = "v2::PluginSkillReadParams"; response_type = "v2::PluginSkillReadResponse"; experimental_reason = None; inspect_params = false; serialization = "global(\"config\")"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "PluginShareSave"; wire = "plugin/share/save"; params_type = "v2::PluginShareSaveParams"; response_type = "v2::PluginShareSaveResponse"; experimental_reason = None; inspect_params = false; serialization = "global(\"config\")"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "PluginShareUpdateTargets"; wire = "plugin/share/updateTargets"; params_type = "v2::PluginShareUpdateTargetsParams"; response_type = "v2::PluginShareUpdateTargetsResponse"; experimental_reason = None; inspect_params = false; serialization = "global(\"config\")"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "PluginShareList"; wire = "plugin/share/list"; params_type = "v2::PluginShareListParams"; response_type = "v2::PluginShareListResponse"; experimental_reason = None; inspect_params = false; serialization = "global(\"config\")"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "PluginShareCheckout"; wire = "plugin/share/checkout"; params_type = "v2::PluginShareCheckoutParams"; response_type = "v2::PluginShareCheckoutResponse"; experimental_reason = None; inspect_params = false; serialization = "global(\"config\")"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "PluginShareDelete"; wire = "plugin/share/delete"; params_type = "v2::PluginShareDeleteParams"; response_type = "v2::PluginShareDeleteResponse"; experimental_reason = None; inspect_params = false; serialization = "global(\"config\")"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "AppsRead"; wire = "app/read"; params_type = "v2::AppsReadParams"; response_type = "v2::AppsReadResponse"; experimental_reason = None; inspect_params = false; serialization = "None"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "AppsList"; wire = "app/list"; params_type = "v2::AppsListParams"; response_type = "v2::AppsListResponse"; experimental_reason = None; inspect_params = false; serialization = "None"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "AppsInstalled"; wire = "app/installed"; params_type = "v2::AppsInstalledParams"; response_type = "v2::AppsInstalledResponse"; experimental_reason = None; inspect_params = false; serialization = "None"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "FsReadFile"; wire = "fs/readFile"; params_type = "v2::FsReadFileParams"; response_type = "v2::FsReadFileResponse"; experimental_reason = None; inspect_params = false; serialization = "None"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "FsWriteFile"; wire = "fs/writeFile"; params_type = "v2::FsWriteFileParams"; response_type = "v2::FsWriteFileResponse"; experimental_reason = None; inspect_params = false; serialization = "None"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "FsCreateDirectory"; wire = "fs/createDirectory"; params_type = "v2::FsCreateDirectoryParams"; response_type = "v2::FsCreateDirectoryResponse"; experimental_reason = None; inspect_params = false; serialization = "None"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "FsCreateUniqueDirectory"; wire = "fs/createUniqueDirectory"; params_type = "v2::FsCreateUniqueDirectoryParams"; response_type = "v2::FsCreateUniqueDirectoryResponse"; experimental_reason = (Some "fs/createUniqueDirectory"); inspect_params = false; serialization = "None"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "FsGetMetadata"; wire = "fs/getMetadata"; params_type = "v2::FsGetMetadataParams"; response_type = "v2::FsGetMetadataResponse"; experimental_reason = None; inspect_params = false; serialization = "None"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "FsReadDirectory"; wire = "fs/readDirectory"; params_type = "v2::FsReadDirectoryParams"; response_type = "v2::FsReadDirectoryResponse"; experimental_reason = None; inspect_params = false; serialization = "None"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "FsRemove"; wire = "fs/remove"; params_type = "v2::FsRemoveParams"; response_type = "v2::FsRemoveResponse"; experimental_reason = None; inspect_params = false; serialization = "None"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "FsCopy"; wire = "fs/copy"; params_type = "v2::FsCopyParams"; response_type = "v2::FsCopyResponse"; experimental_reason = None; inspect_params = false; serialization = "None"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "FsWatch"; wire = "fs/watch"; params_type = "v2::FsWatchParams"; response_type = "v2::FsWatchResponse"; experimental_reason = None; inspect_params = false; serialization = "fs_watch_id(params.watch_id)"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "FsUnwatch"; wire = "fs/unwatch"; params_type = "v2::FsUnwatchParams"; response_type = "v2::FsUnwatchResponse"; experimental_reason = None; inspect_params = false; serialization = "fs_watch_id(params.watch_id)"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "SkillsConfigWrite"; wire = "skills/config/write"; params_type = "v2::SkillsConfigWriteParams"; response_type = "v2::SkillsConfigWriteResponse"; experimental_reason = None; inspect_params = false; serialization = "global(\"config\")"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "PluginInstall"; wire = "plugin/install"; params_type = "v2::PluginInstallParams"; response_type = "v2::PluginInstallResponse"; experimental_reason = None; inspect_params = false; serialization = "global(\"config\")"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "PluginUninstall"; wire = "plugin/uninstall"; params_type = "v2::PluginUninstallParams"; response_type = "v2::PluginUninstallResponse"; experimental_reason = None; inspect_params = false; serialization = "global(\"config\")"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "TurnStart"; wire = "turn/start"; params_type = "v2::TurnStartParams"; response_type = "v2::TurnStartResponse"; experimental_reason = None; inspect_params = true; serialization = "thread_id(params.thread_id)"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "TurnSettingsUpdate"; wire = "turn/settings/update"; params_type = "v2::TurnSettingsUpdateParams"; response_type = "v2::TurnSettingsUpdateResponse"; experimental_reason = (Some "turn/settings/update"); inspect_params = true; serialization = "thread_id(params.thread_id)"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "TurnSteer"; wire = "turn/steer"; params_type = "v2::TurnSteerParams"; response_type = "v2::TurnSteerResponse"; experimental_reason = None; inspect_params = true; serialization = "thread_id(params.thread_id)"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "TurnInterrupt"; wire = "turn/interrupt"; params_type = "v2::TurnInterruptParams"; response_type = "v2::TurnInterruptResponse"; experimental_reason = None; inspect_params = false; serialization = "thread_id(params.thread_id)"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "ThreadRealtimeStart"; wire = "thread/realtime/start"; params_type = "v2::ThreadRealtimeStartParams"; response_type = "v2::ThreadRealtimeStartResponse"; experimental_reason = (Some "thread/realtime/start"); inspect_params = false; serialization = "thread_id(params.thread_id)"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "ThreadRealtimeAppendAudio"; wire = "thread/realtime/appendAudio"; params_type = "v2::ThreadRealtimeAppendAudioParams"; response_type = "v2::ThreadRealtimeAppendAudioResponse"; experimental_reason = (Some "thread/realtime/appendAudio"); inspect_params = false; serialization = "thread_id(params.thread_id)"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "ThreadRealtimeAppendText"; wire = "thread/realtime/appendText"; params_type = "v2::ThreadRealtimeAppendTextParams"; response_type = "v2::ThreadRealtimeAppendTextResponse"; experimental_reason = (Some "thread/realtime/appendText"); inspect_params = false; serialization = "thread_id(params.thread_id)"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "ThreadRealtimeAppendSpeech"; wire = "thread/realtime/appendSpeech"; params_type = "v2::ThreadRealtimeAppendSpeechParams"; response_type = "v2::ThreadRealtimeAppendSpeechResponse"; experimental_reason = (Some "thread/realtime/appendSpeech"); inspect_params = false; serialization = "thread_id(params.thread_id)"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "ThreadRealtimeStop"; wire = "thread/realtime/stop"; params_type = "v2::ThreadRealtimeStopParams"; response_type = "v2::ThreadRealtimeStopResponse"; experimental_reason = (Some "thread/realtime/stop"); inspect_params = false; serialization = "thread_id(params.thread_id)"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "ThreadTimelineList"; wire = "thread/timeline/list"; params_type = "v2::ThreadTimelineListParams"; response_type = "v2::ThreadTimelineListResponse"; experimental_reason = (Some "thread/timeline/list"); inspect_params = false; serialization = "thread_id(params.thread_id)"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "ThreadRealtimeList"; wire = "thread/realtime/list"; params_type = "v2::ThreadRealtimeListParams"; response_type = "v2::ThreadRealtimeListResponse"; experimental_reason = (Some "thread/realtime/list"); inspect_params = false; serialization = "thread_id(params.thread_id)"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "ThreadRealtimeListVoices"; wire = "thread/realtime/listVoices"; params_type = "v2::ThreadRealtimeListVoicesParams"; response_type = "v2::ThreadRealtimeListVoicesResponse"; experimental_reason = (Some "thread/realtime/listVoices"); inspect_params = false; serialization = "None"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "ReviewStart"; wire = "review/start"; params_type = "v2::ReviewStartParams"; response_type = "v2::ReviewStartResponse"; experimental_reason = None; inspect_params = false; serialization = "thread_id(params.thread_id)"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "ModelList"; wire = "model/list"; params_type = "v2::ModelListParams"; response_type = "v2::ModelListResponse"; experimental_reason = None; inspect_params = false; serialization = "None"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "GatewayOAuthRead"; wire = "account/gatewayOAuth/read"; params_type = "v2::NullableGatewayOAuthReadParams"; response_type = "v2::GatewayOAuthReadResponse"; experimental_reason = None; inspect_params = false; serialization = "None"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "GatewayOAuthLogin"; wire = "account/gatewayOAuth/login"; params_type = "v2::NullableGatewayOAuthLoginParams"; response_type = "v2::GatewayOAuthLoginResponse"; experimental_reason = None; inspect_params = false; serialization = "None"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "GatewayOAuthCancel"; wire = "account/gatewayOAuth/cancel"; params_type = "Option<()>"; response_type = "v2::GatewayOAuthCancelResponse"; experimental_reason = None; inspect_params = false; serialization = "None"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "ModelProviderList"; wire = "modelProvider/list"; params_type = "v2::ModelProviderListParams"; response_type = "v2::ModelProviderListResponse"; experimental_reason = None; inspect_params = false; serialization = "global_shared_read(\"config\")"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "ModelProviderConfigWrite"; wire = "modelProvider/config/write"; params_type = "v2::ModelProviderConfigWriteParams"; response_type = "v2::ModelProviderConfigWriteResponse"; experimental_reason = None; inspect_params = false; serialization = "global(\"config\")"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "ModelProviderDefaultSet"; wire = "modelProvider/default/set"; params_type = "v2::ModelProviderDefaultSetParams"; response_type = "v2::ConfigWriteResponse"; experimental_reason = None; inspect_params = false; serialization = "global(\"config\")"; manual_payload_conversion = true; stable_schema = None; experimental_schema = None };
    { variant = "ModelProviderCapabilitiesRead"; wire = "modelProvider/capabilities/read"; params_type = "v2::ModelProviderCapabilitiesReadParams"; response_type = "v2::ModelProviderCapabilitiesReadResponse"; experimental_reason = None; inspect_params = false; serialization = "None"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "ExperimentalFeatureList"; wire = "experimentalFeature/list"; params_type = "v2::ExperimentalFeatureListParams"; response_type = "v2::ExperimentalFeatureListResponse"; experimental_reason = None; inspect_params = false; serialization = "global(\"config\")"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "PermissionProfileList"; wire = "permissionProfile/list"; params_type = "v2::PermissionProfileListParams"; response_type = "v2::PermissionProfileListResponse"; experimental_reason = None; inspect_params = false; serialization = "global_shared_read(\"config\")"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "ExperimentalFeatureEnablementSet"; wire = "experimentalFeature/enablement/set"; params_type = "v2::ExperimentalFeatureEnablementSetParams"; response_type = "v2::ExperimentalFeatureEnablementSetResponse"; experimental_reason = None; inspect_params = false; serialization = "global(\"config\")"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "RemoteControlEnable"; wire = "remoteControl/enable"; params_type = "v2::NullableRemoteControlEnableParams"; response_type = "v2::RemoteControlEnableResponse"; experimental_reason = (Some "remoteControl/enable"); inspect_params = false; serialization = "global(\"remote-control\")"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "RemoteControlDisable"; wire = "remoteControl/disable"; params_type = "v2::NullableRemoteControlDisableParams"; response_type = "v2::RemoteControlDisableResponse"; experimental_reason = (Some "remoteControl/disable"); inspect_params = false; serialization = "global(\"remote-control\")"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "RemoteControlStatusRead"; wire = "remoteControl/status/read"; params_type = "Option<()>"; response_type = "v2::RemoteControlStatusReadResponse"; experimental_reason = (Some "remoteControl/status/read"); inspect_params = false; serialization = "global_shared_read(\"remote-control\")"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "RemoteControlPairingStart"; wire = "remoteControl/pairing/start"; params_type = "v2::RemoteControlPairingStartParams"; response_type = "v2::RemoteControlPairingStartResponse"; experimental_reason = (Some "remoteControl/pairing/start"); inspect_params = false; serialization = "global(\"remote-control-pairing\")"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "RemoteControlPairingStatus"; wire = "remoteControl/pairing/status"; params_type = "v2::RemoteControlPairingStatusParams"; response_type = "v2::RemoteControlPairingStatusResponse"; experimental_reason = (Some "remoteControl/pairing/status"); inspect_params = false; serialization = "global_shared_read(\"remote-control-pairing\")"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "RemoteControlClientsList"; wire = "remoteControl/client/list"; params_type = "v2::RemoteControlClientsListParams"; response_type = "v2::RemoteControlClientsListResponse"; experimental_reason = (Some "remoteControl/client/list"); inspect_params = false; serialization = "global_shared_read(\"remote-control-clients\")"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "RemoteControlClientsRevoke"; wire = "remoteControl/client/revoke"; params_type = "v2::RemoteControlClientsRevokeParams"; response_type = "v2::RemoteControlClientsRevokeResponse"; experimental_reason = (Some "remoteControl/client/revoke"); inspect_params = false; serialization = "global(\"remote-control-clients\")"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "CollaborationModeList"; wire = "collaborationMode/list"; params_type = "v2::CollaborationModeListParams"; response_type = "v2::CollaborationModeListResponse"; experimental_reason = (Some "collaborationMode/list"); inspect_params = false; serialization = "None"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "MockExperimentalMethod"; wire = "mock/experimentalMethod"; params_type = "v2::MockExperimentalMethodParams"; response_type = "v2::MockExperimentalMethodResponse"; experimental_reason = (Some "mock/experimentalMethod"); inspect_params = false; serialization = "None"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "EnvironmentAdd"; wire = "environment/add"; params_type = "v2::EnvironmentAddParams"; response_type = "v2::EnvironmentAddResponse"; experimental_reason = (Some "environment/add"); inspect_params = false; serialization = "global(\"environment\")"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "EnvironmentInfo"; wire = "environment/info"; params_type = "v2::EnvironmentInfoParams"; response_type = "v2::EnvironmentInfoResponse"; experimental_reason = (Some "environment/info"); inspect_params = false; serialization = "global_shared_read(\"environment\")"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "EnvironmentStatus"; wire = "environment/status"; params_type = "v2::EnvironmentStatusParams"; response_type = "v2::EnvironmentStatusResponse"; experimental_reason = (Some "environment/status"); inspect_params = false; serialization = "global_shared_read(\"environment\")"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "McpServerOauthLogin"; wire = "mcpServer/oauth/login"; params_type = "v2::McpServerOauthLoginParams"; response_type = "v2::McpServerOauthLoginResponse"; experimental_reason = None; inspect_params = false; serialization = "mcp_oauth_server(params.name)"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "McpServerRefresh"; wire = "config/mcpServer/reload"; params_type = "Option<()>"; response_type = "v2::McpServerRefreshResponse"; experimental_reason = None; inspect_params = false; serialization = "global(\"mcp-registry\")"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "McpServerStatusList"; wire = "mcpServerStatus/list"; params_type = "v2::ListMcpServerStatusParams"; response_type = "v2::ListMcpServerStatusResponse"; experimental_reason = None; inspect_params = false; serialization = "global(\"mcp-registry\")"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "McpResourceRead"; wire = "mcpServer/resource/read"; params_type = "v2::McpResourceReadParams"; response_type = "v2::McpResourceReadResponse"; experimental_reason = None; inspect_params = false; serialization = "optional_thread_id(params.thread_id)"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "McpServerEventStreamStart"; wire = "mcpServer/event/stream/start"; params_type = "v2::McpServerEventStreamStartParams"; response_type = "v2::McpServerEventStreamStartResponse"; experimental_reason = (Some "mcpServer/event/stream/start"); inspect_params = false; serialization = "None"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "McpServerEventStreamStop"; wire = "mcpServer/event/stream/stop"; params_type = "v2::McpServerEventStreamStopParams"; response_type = "v2::McpServerEventStreamStopResponse"; experimental_reason = (Some "mcpServer/event/stream/stop"); inspect_params = false; serialization = "None"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "McpServerToolCall"; wire = "mcpServer/tool/call"; params_type = "v2::McpServerToolCallParams"; response_type = "v2::McpServerToolCallResponse"; experimental_reason = None; inspect_params = false; serialization = "thread_id(params.thread_id)"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "WindowsSandboxSetupStart"; wire = "windowsSandbox/setupStart"; params_type = "v2::WindowsSandboxSetupStartParams"; response_type = "v2::WindowsSandboxSetupStartResponse"; experimental_reason = None; inspect_params = false; serialization = "global(\"windows-sandbox-setup\")"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "WindowsSandboxReadiness"; wire = "windowsSandbox/readiness"; params_type = "Option<()>"; response_type = "v2::WindowsSandboxReadinessResponse"; experimental_reason = None; inspect_params = false; serialization = "global(\"config\")"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "LoginAccount"; wire = "account/login/start"; params_type = "v2::LoginAccountParams"; response_type = "v2::LoginAccountResponse"; experimental_reason = None; inspect_params = true; serialization = "global(\"account-auth\")"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "BedrockDiscover"; wire = "account/bedrock/discover"; params_type = "v2::BedrockDiscoverParams"; response_type = "v2::BedrockDiscoverResponse"; experimental_reason = (Some "account/bedrock/discover"); inspect_params = false; serialization = "global_shared_read(\"account-auth\")"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "BedrockSetup"; wire = "account/bedrock/setup"; params_type = "v2::BedrockSetupParams"; response_type = "v2::BedrockSetupResponse"; experimental_reason = (Some "account/bedrock/setup"); inspect_params = false; serialization = "global(\"account-auth\")"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "GcpSetup"; wire = "account/gcp/setup"; params_type = "v2::GcpSetupParams"; response_type = "v2::GcpSetupResponse"; experimental_reason = (Some "account/gcp/setup"); inspect_params = false; serialization = "global(\"account-auth\")"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "BedrockCheckGovCloudRequirements"; wire = "account/bedrock/checkGovCloudRequirements"; params_type = "v2::BedrockCheckGovCloudRequirementsParams"; response_type = "v2::BedrockCheckGovCloudRequirementsResponse"; experimental_reason = (Some "account/bedrock/checkGovCloudRequirements"); inspect_params = false; serialization = "global(\"account-auth\")"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "CancelLoginAccount"; wire = "account/login/cancel"; params_type = "v2::CancelLoginAccountParams"; response_type = "v2::CancelLoginAccountResponse"; experimental_reason = None; inspect_params = false; serialization = "global(\"account-auth\")"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "AccountSessionsAdd"; wire = "accountSession/add"; params_type = "v2::AccountSessionsAddParams"; response_type = "v2::AccountSessionsAddResponse"; experimental_reason = (Some "accountSession/add"); inspect_params = false; serialization = "global(\"account-auth\")"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "AccountSessionsList"; wire = "accountSession/list"; params_type = "v2::AccountSessionsListParams"; response_type = "v2::AccountSessionsResponse"; experimental_reason = (Some "accountSession/list"); inspect_params = false; serialization = "global(\"account-auth\")"; manual_payload_conversion = true; stable_schema = None; experimental_schema = None };
    { variant = "AccountSessionsSwitch"; wire = "accountSession/switch"; params_type = "v2::AccountSessionsSwitchParams"; response_type = "v2::AccountSessionsSwitchResponse"; experimental_reason = (Some "accountSession/switch"); inspect_params = false; serialization = "global(\"account-auth\")"; manual_payload_conversion = true; stable_schema = None; experimental_schema = None };
    { variant = "LogoutAccount"; wire = "account/logout"; params_type = "Option<()>"; response_type = "v2::LogoutAccountResponse"; experimental_reason = None; inspect_params = false; serialization = "global(\"account-auth\")"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "GetAccountSecuritySetup"; wire = "account/securitySetup/read"; params_type = "Option<()>"; response_type = "v2::GetAccountSecuritySetupResponse"; experimental_reason = None; inspect_params = false; serialization = "None"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "GetAccountRateLimits"; wire = "account/rateLimits/read"; params_type = "v2::NullableGetAccountRateLimitsParams"; response_type = "v2::GetAccountRateLimitsResponse"; experimental_reason = None; inspect_params = false; serialization = "None"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "ConsumeAccountRateLimitResetCredit"; wire = "account/rateLimitResetCredit/consume"; params_type = "v2::ConsumeAccountRateLimitResetCreditParams"; response_type = "v2::ConsumeAccountRateLimitResetCreditResponse"; experimental_reason = None; inspect_params = false; serialization = "global(\"account-auth\")"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "GetAccountTokenUsage"; wire = "account/usage/read"; params_type = "v2::NullableGetAccountTokenUsageParams"; response_type = "v2::GetAccountTokenUsageResponse"; experimental_reason = None; inspect_params = false; serialization = "None"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "AccountVoiceSettingsRead"; wire = "account/voiceSettings/read"; params_type = "v2::NullableAccountVoiceSettingsReadParams"; response_type = "v2::AccountVoiceSettingsReadResponse"; experimental_reason = (Some "account/voiceSettings/read"); inspect_params = false; serialization = "None"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "AccountVoiceSettingsWrite"; wire = "account/voiceSettings/write"; params_type = "v2::AccountVoiceSettingsWriteParams"; response_type = "v2::AccountVoiceSettingsWriteResponse"; experimental_reason = (Some "account/voiceSettings/write"); inspect_params = false; serialization = "global(\"account-auth\")"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "GetWorkspaceMessages"; wire = "account/workspaceMessages/read"; params_type = "Option<()>"; response_type = "v2::GetWorkspaceMessagesResponse"; experimental_reason = None; inspect_params = false; serialization = "None"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "DismissOrganizationMessage"; wire = "account/organizationMessages/dismiss"; params_type = "v2::DismissOrganizationMessageParams"; response_type = "v2::DismissOrganizationMessageResponse"; experimental_reason = None; inspect_params = false; serialization = "global(\"organization-messages\")"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "SendAddCreditsNudgeEmail"; wire = "account/sendAddCreditsNudgeEmail"; params_type = "v2::SendAddCreditsNudgeEmailParams"; response_type = "v2::SendAddCreditsNudgeEmailResponse"; experimental_reason = None; inspect_params = false; serialization = "global(\"account-auth\")"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "FeedbackUpload"; wire = "feedback/upload"; params_type = "v2::FeedbackUploadParams"; response_type = "v2::FeedbackUploadResponse"; experimental_reason = None; inspect_params = true; serialization = "None"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "FeedbackSave"; wire = "feedback/save"; params_type = "v2::FeedbackSaveParams"; response_type = "v2::FeedbackSaveResponse"; experimental_reason = None; inspect_params = false; serialization = "None"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "OneOffCommandExec"; wire = "command/exec"; params_type = "v2::CommandExecParams"; response_type = "v2::CommandExecResponse"; experimental_reason = None; inspect_params = true; serialization = "optional_command_process_id(params.process_id)"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "CommandExecWrite"; wire = "command/exec/write"; params_type = "v2::CommandExecWriteParams"; response_type = "v2::CommandExecWriteResponse"; experimental_reason = None; inspect_params = false; serialization = "command_process_id(params.process_id)"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "CommandExecTerminate"; wire = "command/exec/terminate"; params_type = "v2::CommandExecTerminateParams"; response_type = "v2::CommandExecTerminateResponse"; experimental_reason = None; inspect_params = false; serialization = "command_process_id(params.process_id)"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "CommandExecResize"; wire = "command/exec/resize"; params_type = "v2::CommandExecResizeParams"; response_type = "v2::CommandExecResizeResponse"; experimental_reason = None; inspect_params = false; serialization = "command_process_id(params.process_id)"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "ProcessSpawn"; wire = "process/spawn"; params_type = "v2::ProcessSpawnParams"; response_type = "v2::ProcessSpawnResponse"; experimental_reason = (Some "process/spawn"); inspect_params = false; serialization = "process_handle(params.process_handle)"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "ProcessWriteStdin"; wire = "process/writeStdin"; params_type = "v2::ProcessWriteStdinParams"; response_type = "v2::ProcessWriteStdinResponse"; experimental_reason = (Some "process/writeStdin"); inspect_params = false; serialization = "process_handle(params.process_handle)"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "ProcessKill"; wire = "process/kill"; params_type = "v2::ProcessKillParams"; response_type = "v2::ProcessKillResponse"; experimental_reason = (Some "process/kill"); inspect_params = false; serialization = "process_handle(params.process_handle)"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "ProcessResizePty"; wire = "process/resizePty"; params_type = "v2::ProcessResizePtyParams"; response_type = "v2::ProcessResizePtyResponse"; experimental_reason = (Some "process/resizePty"); inspect_params = false; serialization = "process_handle(params.process_handle)"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "ConfigRead"; wire = "config/read"; params_type = "v2::ConfigReadParams"; response_type = "v2::ConfigReadResponse"; experimental_reason = None; inspect_params = false; serialization = "global_shared_read(\"config\")"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "ExternalAgentConfigDetect"; wire = "externalAgentConfig/detect"; params_type = "v2::ExternalAgentConfigDetectParams"; response_type = "v2::ExternalAgentConfigDetectResponse"; experimental_reason = None; inspect_params = false; serialization = "global(\"external-agent-detect\")"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "ExternalAgentConfigImport"; wire = "externalAgentConfig/import"; params_type = "v2::ExternalAgentConfigImportParams"; response_type = "v2::ExternalAgentConfigImportResponse"; experimental_reason = None; inspect_params = false; serialization = "global(\"config\")"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "ExternalAgentConfigImportHistoryRecord"; wire = "externalAgentConfig/import/recordHistory"; params_type = "v2::ExternalAgentConfigImportHistoryRecordParams"; response_type = "v2::ExternalAgentConfigImportHistoryRecordResponse"; experimental_reason = None; inspect_params = false; serialization = "global(\"config\")"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "ExternalAgentConfigImportHistoriesRead"; wire = "externalAgentConfig/import/readHistories"; params_type = "Option<()>"; response_type = "v2::ExternalAgentConfigImportHistoriesReadResponse"; experimental_reason = None; inspect_params = false; serialization = "global_shared_read(\"config\")"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "ConfigValueWrite"; wire = "config/value/write"; params_type = "v2::ConfigValueWriteParams"; response_type = "v2::ConfigWriteResponse"; experimental_reason = None; inspect_params = false; serialization = "global(\"config\")"; manual_payload_conversion = true; stable_schema = None; experimental_schema = None };
    { variant = "ConfigBatchWrite"; wire = "config/batchWrite"; params_type = "v2::ConfigBatchWriteParams"; response_type = "v2::ConfigWriteResponse"; experimental_reason = None; inspect_params = false; serialization = "global(\"config\")"; manual_payload_conversion = true; stable_schema = None; experimental_schema = None };
    { variant = "ConfigRequirementsRead"; wire = "configRequirements/read"; params_type = "Option<()>"; response_type = "v2::ConfigRequirementsReadResponse"; experimental_reason = None; inspect_params = false; serialization = "global_shared_read(\"config\")"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "GetAccount"; wire = "account/read"; params_type = "v2::GetAccountParams"; response_type = "v2::GetAccountResponse"; experimental_reason = None; inspect_params = false; serialization = "global(\"account-auth\")"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "GetConversationSummary"; wire = "getConversationSummary"; params_type = "v1::GetConversationSummaryParams"; response_type = "v1::GetConversationSummaryResponse"; experimental_reason = None; inspect_params = false; serialization = "None"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "GitDiffToRemote"; wire = "gitDiffToRemote"; params_type = "v1::GitDiffToRemoteParams"; response_type = "v1::GitDiffToRemoteResponse"; experimental_reason = None; inspect_params = false; serialization = "None"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "GetAuthStatus"; wire = "getAuthStatus"; params_type = "v1::GetAuthStatusParams"; response_type = "v1::GetAuthStatusResponse"; experimental_reason = None; inspect_params = false; serialization = "global(\"account-auth\")"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "FuzzyFileSearch"; wire = "fuzzyFileSearch"; params_type = "FuzzyFileSearchParams"; response_type = "FuzzyFileSearchResponse"; experimental_reason = None; inspect_params = false; serialization = "None"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "FuzzyFileSearchSessionStart"; wire = "fuzzyFileSearch/sessionStart"; params_type = "FuzzyFileSearchSessionStartParams"; response_type = "FuzzyFileSearchSessionStartResponse"; experimental_reason = (Some "fuzzyFileSearch/sessionStart"); inspect_params = false; serialization = "fuzzy_session_id(params.session_id)"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "FuzzyFileSearchSessionUpdate"; wire = "fuzzyFileSearch/sessionUpdate"; params_type = "FuzzyFileSearchSessionUpdateParams"; response_type = "FuzzyFileSearchSessionUpdateResponse"; experimental_reason = (Some "fuzzyFileSearch/sessionUpdate"); inspect_params = false; serialization = "fuzzy_session_id(params.session_id)"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
    { variant = "FuzzyFileSearchSessionStop"; wire = "fuzzyFileSearch/sessionStop"; params_type = "FuzzyFileSearchSessionStopParams"; response_type = "FuzzyFileSearchSessionStopResponse"; experimental_reason = (Some "fuzzyFileSearch/sessionStop"); inspect_params = false; serialization = "fuzzy_session_id(params.session_id)"; manual_payload_conversion = false; stable_schema = None; experimental_schema = None };
  ]

type server_request_def = {
  s_variant : string;
  s_wire : string;
  s_params_type : string;
  s_response_type : string;
}

(* Deprecated ApplyPatchApproval/ExecCommandApproval carry no explicit
   wire rename: serde rename_all=camelCase applies. *)
let server_request_defs : server_request_def list =
  [
    { s_variant = "CommandExecutionRequestApproval"; s_wire = "item/commandExecution/requestApproval"; s_params_type = "v2::CommandExecutionRequestApprovalParams"; s_response_type = "v2::CommandExecutionRequestApprovalResponse" };
    { s_variant = "FileChangeRequestApproval"; s_wire = "item/fileChange/requestApproval"; s_params_type = "v2::FileChangeRequestApprovalParams"; s_response_type = "v2::FileChangeRequestApprovalResponse" };
    { s_variant = "ToolRequestUserInput"; s_wire = "item/tool/requestUserInput"; s_params_type = "v2::ToolRequestUserInputParams"; s_response_type = "v2::ToolRequestUserInputResponse" };
    { s_variant = "McpServerElicitationRequest"; s_wire = "mcpServer/elicitation/request"; s_params_type = "v2::McpServerElicitationRequestParams"; s_response_type = "v2::McpServerElicitationRequestResponse" };
    { s_variant = "PermissionsRequestApproval"; s_wire = "item/permissions/requestApproval"; s_params_type = "v2::PermissionsRequestApprovalParams"; s_response_type = "v2::PermissionsRequestApprovalResponse" };
    { s_variant = "DynamicToolCall"; s_wire = "item/tool/call"; s_params_type = "v2::DynamicToolCallParams"; s_response_type = "v2::DynamicToolCallResult" };
    { s_variant = "ChatgptAuthTokensRefresh"; s_wire = "account/chatgptAuthTokens/refresh"; s_params_type = "v2::ChatgptAuthTokensRefreshParams"; s_response_type = "v2::ChatgptAuthTokensRefreshResponse" };
    { s_variant = "AttestationGenerate"; s_wire = "attestation/generate"; s_params_type = "v2::AttestationGenerateParams"; s_response_type = "v2::AttestationGenerateResponse" };
    { s_variant = "ApplyPatchApproval"; s_wire = "applyPatchApproval"; s_params_type = "v1::ApplyPatchApprovalParams"; s_response_type = "v1::ApplyPatchApprovalResponse" };
    { s_variant = "ExecCommandApproval"; s_wire = "execCommandApproval"; s_params_type = "v1::ExecCommandApprovalParams"; s_response_type = "v1::ExecCommandApprovalResponse" };
  ]

type server_notification_def = {
  n_variant : string;
  n_wire : string;
  n_payload_type : string;
  n_experimental_reason : string option;
}

let server_notification_defs : server_notification_def list =
  [
    { n_variant = "Error"; n_wire = "error"; n_payload_type = "v2::ErrorNotification"; n_experimental_reason = None };
    { n_variant = "ThreadStarted"; n_wire = "thread/started"; n_payload_type = "v2::ThreadStartedNotification"; n_experimental_reason = None };
    { n_variant = "ThreadStatusChanged"; n_wire = "thread/status/changed"; n_payload_type = "v2::ThreadStatusChangedNotification"; n_experimental_reason = None };
    { n_variant = "ThreadReadStateChanged"; n_wire = "thread/readState/changed"; n_payload_type = "v2::ThreadReadStateChangedNotification"; n_experimental_reason = (Some "thread/readState/changed") };
    { n_variant = "ThreadArchived"; n_wire = "thread/archived"; n_payload_type = "v2::ThreadArchivedNotification"; n_experimental_reason = None };
    { n_variant = "ThreadDeleted"; n_wire = "thread/deleted"; n_payload_type = "v2::ThreadDeletedNotification"; n_experimental_reason = None };
    { n_variant = "ThreadUnarchived"; n_wire = "thread/unarchived"; n_payload_type = "v2::ThreadUnarchivedNotification"; n_experimental_reason = None };
    { n_variant = "ThreadClosed"; n_wire = "thread/closed"; n_payload_type = "v2::ThreadClosedNotification"; n_experimental_reason = None };
    { n_variant = "ThreadReverted"; n_wire = "thread/reverted"; n_payload_type = "v2::ThreadRevertedNotification"; n_experimental_reason = None };
    { n_variant = "SkillsChanged"; n_wire = "skills/changed"; n_payload_type = "v2::SkillsChangedNotification"; n_experimental_reason = None };
    { n_variant = "ThreadNameUpdated"; n_wire = "thread/name/updated"; n_payload_type = "v2::ThreadNameUpdatedNotification"; n_experimental_reason = None };
    { n_variant = "ThreadSectionChanged"; n_wire = "thread/section/changed"; n_payload_type = "v2::ThreadSectionChangedNotification"; n_experimental_reason = None };
    { n_variant = "ThreadAttachmentUpdated"; n_wire = "thread/attachment/updated"; n_payload_type = "v2::ThreadAttachmentUpdatedNotification"; n_experimental_reason = None };
    { n_variant = "ThreadGoalUpdated"; n_wire = "thread/goal/updated"; n_payload_type = "v2::ThreadGoalUpdatedNotification"; n_experimental_reason = None };
    { n_variant = "ThreadPredictionUpdated"; n_wire = "thread/prediction/updated"; n_payload_type = "v2::ThreadPredictionUpdatedNotification"; n_experimental_reason = (Some "thread/prediction/updated") };
    { n_variant = "ThreadGoalCleared"; n_wire = "thread/goal/cleared"; n_payload_type = "v2::ThreadGoalClearedNotification"; n_experimental_reason = None };
    { n_variant = "ThreadQueueChanged"; n_wire = "thread/queue/changed"; n_payload_type = "v2::ThreadQueueChangedNotification"; n_experimental_reason = (Some "thread/queue/changed") };
    { n_variant = "ProjectChanged"; n_wire = "project/changed"; n_payload_type = "v2::ProjectChangedNotification"; n_experimental_reason = (Some "project/changed") };
    { n_variant = "ThreadProjectUpdated"; n_wire = "thread/project/updated"; n_payload_type = "v2::ThreadProjectUpdatedNotification"; n_experimental_reason = (Some "thread/project/updated") };
    { n_variant = "EnvironmentConnected"; n_wire = "thread/environment/connected"; n_payload_type = "v2::EnvironmentConnectionNotification"; n_experimental_reason = (Some "thread/environment/connected") };
    { n_variant = "EnvironmentDisconnected"; n_wire = "thread/environment/disconnected"; n_payload_type = "v2::EnvironmentConnectionNotification"; n_experimental_reason = (Some "thread/environment/disconnected") };
    { n_variant = "ThreadSettingsUpdated"; n_wire = "thread/settings/updated"; n_payload_type = "v2::ThreadSettingsUpdatedNotification"; n_experimental_reason = (Some "thread/settings/updated") };
    { n_variant = "ThreadTokenUsageUpdated"; n_wire = "thread/tokenUsage/updated"; n_payload_type = "v2::ThreadTokenUsageUpdatedNotification"; n_experimental_reason = None };
    { n_variant = "ThreadSampleTextDelta"; n_wire = "thread/sample/textDelta"; n_payload_type = "v2::ThreadSampleTextDeltaNotification"; n_experimental_reason = (Some "thread/sample/textDelta") };
    { n_variant = "TurnStarted"; n_wire = "turn/started"; n_payload_type = "v2::TurnStartedNotification"; n_experimental_reason = None };
    { n_variant = "HookStarted"; n_wire = "hook/started"; n_payload_type = "v2::HookStartedNotification"; n_experimental_reason = None };
    { n_variant = "TurnCompleted"; n_wire = "turn/completed"; n_payload_type = "v2::TurnCompletedNotification"; n_experimental_reason = None };
    { n_variant = "HookCompleted"; n_wire = "hook/completed"; n_payload_type = "v2::HookCompletedNotification"; n_experimental_reason = None };
    { n_variant = "TurnDiffUpdated"; n_wire = "turn/diff/updated"; n_payload_type = "v2::TurnDiffUpdatedNotification"; n_experimental_reason = None };
    { n_variant = "TurnPlanUpdated"; n_wire = "turn/plan/updated"; n_payload_type = "v2::TurnPlanUpdatedNotification"; n_experimental_reason = None };
    { n_variant = "ItemStarted"; n_wire = "item/started"; n_payload_type = "v2::ItemStartedNotification"; n_experimental_reason = None };
    { n_variant = "ItemGuardianApprovalReviewStarted"; n_wire = "item/autoApprovalReview/started"; n_payload_type = "v2::ItemGuardianApprovalReviewStartedNotification"; n_experimental_reason = None };
    { n_variant = "ItemGuardianApprovalReviewCompleted"; n_wire = "item/autoApprovalReview/completed"; n_payload_type = "v2::ItemGuardianApprovalReviewCompletedNotification"; n_experimental_reason = None };
    { n_variant = "StrictReviewRequired"; n_wire = "autoApprovalReview/strictReviewRequired"; n_payload_type = "v2::StrictReviewRequiredNotification"; n_experimental_reason = (Some "autoApprovalReview/strictReviewRequired") };
    { n_variant = "ItemCompleted"; n_wire = "item/completed"; n_payload_type = "v2::ItemCompletedNotification"; n_experimental_reason = None };
    { n_variant = "RawResponseItemCompleted"; n_wire = "rawResponseItem/completed"; n_payload_type = "v2::RawResponseItemCompletedNotification"; n_experimental_reason = None };
    { n_variant = "RawResponseCompleted"; n_wire = "rawResponse/completed"; n_payload_type = "v2::RawResponseCompletedNotification"; n_experimental_reason = None };
    { n_variant = "AgentMessageDelta"; n_wire = "item/agentMessage/delta"; n_payload_type = "v2::AgentMessageDeltaNotification"; n_experimental_reason = None };
    { n_variant = "PlanDelta"; n_wire = "item/plan/delta"; n_payload_type = "v2::PlanDeltaNotification"; n_experimental_reason = None };
    { n_variant = "CommandExecOutputDelta"; n_wire = "command/exec/outputDelta"; n_payload_type = "v2::CommandExecOutputDeltaNotification"; n_experimental_reason = None };
    { n_variant = "ProcessOutputDelta"; n_wire = "process/outputDelta"; n_payload_type = "v2::ProcessOutputDeltaNotification"; n_experimental_reason = (Some "process/outputDelta") };
    { n_variant = "ThreadSearchPartial"; n_wire = "thread/search/partial"; n_payload_type = "v2::ThreadSearchPartialNotification"; n_experimental_reason = (Some "thread/search/partial") };
    { n_variant = "ProcessExited"; n_wire = "process/exited"; n_payload_type = "v2::ProcessExitedNotification"; n_experimental_reason = (Some "process/exited") };
    { n_variant = "CommandExecutionOutputDelta"; n_wire = "item/commandExecution/outputDelta"; n_payload_type = "v2::CommandExecutionOutputDeltaNotification"; n_experimental_reason = None };
    { n_variant = "TerminalInteraction"; n_wire = "item/commandExecution/terminalInteraction"; n_payload_type = "v2::TerminalInteractionNotification"; n_experimental_reason = None };
    { n_variant = "FileChangeOutputDelta"; n_wire = "item/fileChange/outputDelta"; n_payload_type = "v2::FileChangeOutputDeltaNotification"; n_experimental_reason = None };
    { n_variant = "FileChangePatchUpdated"; n_wire = "item/fileChange/patchUpdated"; n_payload_type = "v2::FileChangePatchUpdatedNotification"; n_experimental_reason = None };
    { n_variant = "ServerRequestResolved"; n_wire = "serverRequest/resolved"; n_payload_type = "v2::ServerRequestResolvedNotification"; n_experimental_reason = None };
    { n_variant = "McpToolCallProgress"; n_wire = "item/mcpToolCall/progress"; n_payload_type = "v2::McpToolCallProgressNotification"; n_experimental_reason = None };
    { n_variant = "McpServerOauthLoginCompleted"; n_wire = "mcpServer/oauthLogin/completed"; n_payload_type = "v2::McpServerOauthLoginCompletedNotification"; n_experimental_reason = None };
    { n_variant = "McpServerStatusUpdated"; n_wire = "mcpServer/startupStatus/updated"; n_payload_type = "v2::McpServerStatusUpdatedNotification"; n_experimental_reason = None };
    { n_variant = "McpServerEventStream"; n_wire = "mcpServer/event/stream/notification"; n_payload_type = "v2::McpServerEventStreamNotification"; n_experimental_reason = (Some "mcpServer/event/stream/notification") };
    { n_variant = "AccountUpdated"; n_wire = "account/updated"; n_payload_type = "v2::AccountUpdatedNotification"; n_experimental_reason = None };
    { n_variant = "GatewayOAuthChanged"; n_wire = "account/gatewayOAuth/changed"; n_payload_type = "v2::GatewayOAuthChangedNotification"; n_experimental_reason = None };
    { n_variant = "AccountRateLimitsUpdated"; n_wire = "account/rateLimits/updated"; n_payload_type = "v2::AccountRateLimitsUpdatedNotification"; n_experimental_reason = None };
    { n_variant = "AppListUpdated"; n_wire = "app/list/updated"; n_payload_type = "v2::AppListUpdatedNotification"; n_experimental_reason = None };
    { n_variant = "RemoteControlStatusChanged"; n_wire = "remoteControl/status/changed"; n_payload_type = "v2::RemoteControlStatusChangedNotification"; n_experimental_reason = None };
    { n_variant = "ExternalAgentConfigImportProgress"; n_wire = "externalAgentConfig/import/progress"; n_payload_type = "v2::ExternalAgentConfigImportProgressNotification"; n_experimental_reason = None };
    { n_variant = "ExternalAgentConfigImportCompleted"; n_wire = "externalAgentConfig/import/completed"; n_payload_type = "v2::ExternalAgentConfigImportCompletedNotification"; n_experimental_reason = None };
    { n_variant = "FsChanged"; n_wire = "fs/changed"; n_payload_type = "v2::FsChangedNotification"; n_experimental_reason = None };
    { n_variant = "ReasoningSummaryTextDelta"; n_wire = "item/reasoning/summaryTextDelta"; n_payload_type = "v2::ReasoningSummaryTextDeltaNotification"; n_experimental_reason = None };
    { n_variant = "ReasoningSummaryPartAdded"; n_wire = "item/reasoning/summaryPartAdded"; n_payload_type = "v2::ReasoningSummaryPartAddedNotification"; n_experimental_reason = None };
    { n_variant = "ReasoningTextDelta"; n_wire = "item/reasoning/textDelta"; n_payload_type = "v2::ReasoningTextDeltaNotification"; n_experimental_reason = None };
    { n_variant = "ContextCompacted"; n_wire = "thread/compacted"; n_payload_type = "v2::ContextCompactedNotification"; n_experimental_reason = None };
    { n_variant = "ModelRerouted"; n_wire = "model/rerouted"; n_payload_type = "v2::ModelReroutedNotification"; n_experimental_reason = None };
    { n_variant = "ModelVerification"; n_wire = "model/verification"; n_payload_type = "v2::ModelVerificationNotification"; n_experimental_reason = None };
    { n_variant = "AuthRecoveryStarted"; n_wire = "modelProvider/authRecoveryStarted"; n_payload_type = "v2::AuthRecoveryNotification"; n_experimental_reason = None };
    { n_variant = "AuthRecoveryCompleted"; n_wire = "modelProvider/authRecoveryCompleted"; n_payload_type = "v2::AuthRecoveryNotification"; n_experimental_reason = None };
    { n_variant = "TurnModerationMetadata"; n_wire = "turn/moderationMetadata"; n_payload_type = "v2::TurnModerationMetadataNotification"; n_experimental_reason = (Some "turn/moderationMetadata") };
    { n_variant = "ModelSafetyBufferingUpdated"; n_wire = "model/safetyBuffering/updated"; n_payload_type = "v2::ModelSafetyBufferingUpdatedNotification"; n_experimental_reason = None };
    { n_variant = "Warning"; n_wire = "warning"; n_payload_type = "v2::WarningNotification"; n_experimental_reason = None };
    { n_variant = "GuardianWarning"; n_wire = "guardianWarning"; n_payload_type = "v2::GuardianWarningNotification"; n_experimental_reason = None };
    { n_variant = "DeprecationNotice"; n_wire = "deprecationNotice"; n_payload_type = "v2::DeprecationNoticeNotification"; n_experimental_reason = None };
    { n_variant = "ConfigWarning"; n_wire = "configWarning"; n_payload_type = "v2::ConfigWarningNotification"; n_experimental_reason = None };
    { n_variant = "FuzzyFileSearchSessionUpdated"; n_wire = "fuzzyFileSearch/sessionUpdated"; n_payload_type = "FuzzyFileSearchSessionUpdatedNotification"; n_experimental_reason = None };
    { n_variant = "FuzzyFileSearchSessionCompleted"; n_wire = "fuzzyFileSearch/sessionCompleted"; n_payload_type = "FuzzyFileSearchSessionCompletedNotification"; n_experimental_reason = None };
    { n_variant = "ThreadRealtimeStarted"; n_wire = "thread/realtime/started"; n_payload_type = "v2::ThreadRealtimeStartedNotification"; n_experimental_reason = (Some "thread/realtime/started") };
    { n_variant = "ThreadRealtimeItemAdded"; n_wire = "thread/realtime/itemAdded"; n_payload_type = "v2::ThreadRealtimeItemAddedNotification"; n_experimental_reason = (Some "thread/realtime/itemAdded") };
    { n_variant = "ThreadRealtimeItemStarted"; n_wire = "thread/realtime/item/started"; n_payload_type = "v2::ThreadRealtimeItemStartedNotification"; n_experimental_reason = (Some "thread/realtime/item/started") };
    { n_variant = "ThreadRealtimeItemTranscriptDelta"; n_wire = "thread/realtime/item/transcript/delta"; n_payload_type = "v2::ThreadRealtimeItemTranscriptDeltaNotification"; n_experimental_reason = (Some "thread/realtime/item/transcript/delta") };
    { n_variant = "ThreadRealtimeItemCompleted"; n_wire = "thread/realtime/item/completed"; n_payload_type = "v2::ThreadRealtimeItemCompletedNotification"; n_experimental_reason = (Some "thread/realtime/item/completed") };
    { n_variant = "ThreadRealtimeTranscriptDelta"; n_wire = "thread/realtime/transcript/delta"; n_payload_type = "v2::ThreadRealtimeTranscriptDeltaNotification"; n_experimental_reason = (Some "thread/realtime/transcript/delta") };
    { n_variant = "ThreadRealtimeTranscriptDone"; n_wire = "thread/realtime/transcript/done"; n_payload_type = "v2::ThreadRealtimeTranscriptDoneNotification"; n_experimental_reason = (Some "thread/realtime/transcript/done") };
    { n_variant = "ThreadRealtimeOutputAudioDelta"; n_wire = "thread/realtime/outputAudio/delta"; n_payload_type = "v2::ThreadRealtimeOutputAudioDeltaNotification"; n_experimental_reason = (Some "thread/realtime/outputAudio/delta") };
    { n_variant = "ThreadRealtimeSdp"; n_wire = "thread/realtime/sdp"; n_payload_type = "v2::ThreadRealtimeSdpNotification"; n_experimental_reason = (Some "thread/realtime/sdp") };
    { n_variant = "ThreadRealtimeError"; n_wire = "thread/realtime/error"; n_payload_type = "v2::ThreadRealtimeErrorNotification"; n_experimental_reason = (Some "thread/realtime/error") };
    { n_variant = "ThreadRealtimeClosed"; n_wire = "thread/realtime/closed"; n_payload_type = "v2::ThreadRealtimeClosedNotification"; n_experimental_reason = (Some "thread/realtime/closed") };
    { n_variant = "WindowsWorldWritableWarning"; n_wire = "windows/worldWritableWarning"; n_payload_type = "v2::WindowsWorldWritableWarningNotification"; n_experimental_reason = None };
    { n_variant = "WindowsSandboxSetupCompleted"; n_wire = "windowsSandbox/setupCompleted"; n_payload_type = "v2::WindowsSandboxSetupCompletedNotification"; n_experimental_reason = None };
    { n_variant = "AccountLoginCompleted"; n_wire = "account/login/completed"; n_payload_type = "v2::AccountLoginCompletedNotification"; n_experimental_reason = None };
  ]

(* ClientNotification: single unit variant, tag=method/content=params,
   camelCase. *)
let client_notification_defs = [ ("Initialized", "initialized", None) ]

let client_request_by_wire wire =
  List.find_opt (fun d -> d.wire = wire) client_request_defs

let client_request_by_variant variant =
  List.find_opt (fun d -> d.variant = variant) client_request_defs

let server_request_by_wire wire =
  List.find_opt (fun d -> d.s_wire = wire) server_request_defs

let server_notification_by_wire wire =
  List.find_opt (fun d -> d.n_wire = wire) server_notification_defs

(* ---------- experimental gating ---------- *)
(* experimental_reason_expr: an explicit variant marker wins; else
   inspect_params delegates to the params type; else stable. *)
type experimental_gate =
  | Gate_stable
  | Gate_variant of string
  | Gate_inspect_params

let experimental_gate_of_def (d : client_request_def) =
  match d.experimental_reason with
  | Some reason -> Gate_variant reason
  | None -> if d.inspect_params then Gate_inspect_params else Gate_stable

let experimental_client_wires =
  List.filter_map
    (fun d ->
      match d.experimental_reason with
      | Some _ -> Some d.wire
      | None -> None)
    client_request_defs

let experimental_notification_wires =
  List.filter_map
    (fun d ->
      match d.n_experimental_reason with
      | Some _ -> Some d.n_wire
      | None -> None)
    server_notification_defs

(* Test-only EXPERIMENTAL_* tables keep one slot per definition,
   empty string when stable (experimental_method_entry/type_entry). *)
let experimental_method_entries =
  List.map
    (fun d -> Option.value d.experimental_reason ~default:"")
    client_request_defs

(* ---------- serialization scope ---------- *)
type serialization_scope =
  | Scope_none
  | Global of string
  | Global_shared_read of string
  | Thread of string
  | Thread_path of string
  | Command_exec_process of string
  | Process_handle of string
  | Fuzzy_file_search_session of string
  | Fs_watch of string
  | Mcp_oauth of string

(* Resolve serialization_scope_expr against already-extracted field
   values: [field] is the primary key value (thread/process/session/
   watch/server id or global key), [optional_field] its Option form,
   [path] the thread_or_path fallback. *)
let resolve_serialization_scope (d : client_request_def) ~field
    ~optional_field ~path =
  let s = d.serialization in
  let starts prefix =
    String.length s >= String.length prefix
    && String.sub s 0 (String.length prefix) = prefix
  in
  if s = "None" then Scope_none
  else if starts "global_shared_read(" then Global_shared_read field
  else if starts "global(" then Global field
  else if starts "optional_thread_id(" then
    match optional_field with Some id -> Thread id | None -> Scope_none
  else if starts "thread_or_path(" then
    if field <> "" then Thread field
    else match path with Some p -> Thread_path p | None -> Thread field
  else if starts "thread_id(" then Thread field
  else if starts "optional_command_process_id(" then
    match optional_field with
    | Some id -> Command_exec_process id
    | None -> Scope_none
  else if starts "command_process_id(" then Command_exec_process field
  else if starts "process_handle(" then Process_handle field
  else if starts "fuzzy_session_id(" then Fuzzy_file_search_session field
  else if starts "fs_watch_id(" then Fs_watch field
  else if starts "mcp_oauth_server(" then Mcp_oauth field
  else Scope_none

(* The global key literal inside global("..")/global_shared_read(".."). *)
let serialization_global_key (d : client_request_def) =
  match String.index_opt d.serialization '"' with
  | None -> None
  | Some i -> (
      match String.index_from_opt d.serialization (i + 1) '"' with
      | None -> None
      | Some j -> Some (String.sub d.serialization (i + 1) (j - i - 1)))

(* ---------- JSON-RPC conversion shapes ---------- *)
(* ClientRequest TryFrom<JSONRPCRequest>: rebuild {id, method,
   params?} (trace dropped, params omitted when None) and decode as
   the internally-tagged enum. *)
let client_request_jsonrpc_object ~id ~method_ ~params =
  J.Object
    ([ ("id", id); ("method", J.String method_) ]
    @ match params with None -> [] | Some p -> [ ("params", p) ])

(* ClientResponse/ServerResponse: {id, method, response} tagged enum;
   into_jsonrpc_parts yields (id, serialized payload).  The two extra
   ClientResponsePayload variants: FsReadFileBytes folds into
   FsReadFile, InterruptConversation has no ClientResponse (None). *)
let client_response_payload_extra =
  [ ("FsReadFileBytes", "FsReadFile"); ("InterruptConversation", "") ]

let payload_into_client_response_variant = function
  | "FsReadFileBytes" -> Some "FsReadFile"
  | "InterruptConversation" -> None
  | variant ->
      if List.exists (fun d -> d.variant = variant) client_request_defs
      then Some variant
      else None

(* Manual payload conversion: no generated From<response> impl. *)
let has_generated_payload_from (d : client_request_def) =
  not d.manual_payload_conversion

(* ServerResponse::method re-serializes and reads "method", falling
   back to "<unknown>". *)
let server_response_method_of_json = function
  | J.Object fields -> (
      match List.assoc_opt "method" fields with
      | Some (J.String m) -> m
      | _ -> "<unknown>")
  | _ -> "<unknown>"

(* Schema/TS export: stable set exports stable_schema when present,
   experimental set the experimental_schema (or response); the public
   schema name is always the stable name when present. *)
let export_schema_type (d : client_request_def) ~experimental_api =
  if experimental_api then
    Option.value d.experimental_schema ~default:d.response_type
  else Option.value d.stable_schema ~default:d.response_type

let export_schema_name (d : client_request_def) =
  Option.value d.stable_schema ~default:d.response_type

(* Server request schema names are variant^"Params"/"Response". *)
let server_schema_names (d : server_request_def) =
  (d.s_variant ^ "Params", d.s_variant ^ "Response")

(* ---------- fuzzy file search wire types ---------- *)
(* FuzzyFileSearchParams has NO camelCase rename: query/roots/
   cancellation_token stay snake_case on the wire. *)
let fuzzy_file_search_params_fields = [ "query"; "roots"; "cancellation_token" ]
let fuzzy_file_search_result_fields =
  [ "root"; "path"; "match_type"; "file_name"; "score"; "indices" ]
let fuzzy_match_type_variants = [ ("File", "file"); ("Directory", "directory") ]
let fuzzy_session_start_params_fields = [ "sessionId"; "roots" ]
let fuzzy_session_update_params_fields = [ "sessionId"; "query" ]
let fuzzy_session_stop_params_fields = [ "sessionId" ]
(* Session start/update/stop responses are empty structs: {}. *)
let fuzzy_session_empty_response = J.Object []
let fuzzy_session_updated_fields = [ "sessionId"; "query"; "files" ]
let fuzzy_session_completed_fields = [ "sessionId" ]

(* ---------- ServerNotificationEnvelope ---------- *)
(* Flattened notification + optional emittedAtMs (skip when None,
   default when absent: older servers decode). *)
let envelope_json ~notification_fields ~emitted_at_ms =
  J.Object
    (notification_fields
    @ match emitted_at_ms with
      | None -> []
      | Some ms -> [ ("emittedAtMs", J.int ms) ])

let envelope_emitted_at_ms_of_json = function
  | J.Object fields -> (
      match List.assoc_opt "emittedAtMs" fields with
      | Some (J.Number n) -> int_of_string_opt n
      | _ -> None)
  | _ -> None

