(* Completeness deepening round 7 (overall round 6, appserver line):
   behavioral 1:1 transcription of generic-note Partial module
   app-server-protocol/src/protocol/v2/thread.rs (openai/codex
   52baeae).  Thread lifecycle params/responses wire shapes,
   experimental-field markers, double-option and default/skip
   rules, status/sort enums, paging shapes and notifications;
   live thread store/core backends stay in COVERAGE.md. *)

module J = Codex_json

let transcribed_modules =
  [ ("app-server-protocol/src/protocol/v2/thread.rs", 2598) ]

(* Re-exported: CapabilityRootLocation, SelectedCapabilityRoot,
   DynamicToolFunctionSpec, DynamicToolNamespaceSpec,
   DynamicToolNamespaceTool, DynamicToolSpec. *)
let reexported_types =
  [
    "CapabilityRootLocation"; "SelectedCapabilityRoot";
    "DynamicToolFunctionSpec"; "DynamicToolNamespaceSpec";
    "DynamicToolNamespaceTool"; "DynamicToolSpec";
  ]

(* Every struct below is serde rename_all camelCase unless noted;
   field lists are wire names in declaration order.  Experimental
   markers are (wire field, experimental key); "nested" means the
   nested value's own experimental fields are gated. *)

let thread_start_source_variants = [ "startup"; "clear" ]

let thread_start_params_fields =
  [
    "useSearchMcp"; "model"; "modelProvider";
    "allowProviderModelFallback"; "serviceTier"; "cwd";
    "disableImplicitProjectTrust"; "runtimeWorkspaceRoots";
    "approvalPolicy"; "approvalsReviewer"; "sandbox"; "permissions";
    "config"; "serviceName"; "baseInstructions";
    "developerInstructions"; "personality"; "multiAgentMode";
    "ephemeral"; "historyMode"; "sessionStartSource"; "threadSource";
    "projectId"; "daybreakEnabled";
    "daybreakProgramPropagationEnrolled"; "environments";
    "isolatedDynamicTools"; "dynamicTools"; "selectedCapabilityRoots";
    "mockExperimentalField"; "experimentalRawEvents";
  ]

let thread_start_params_experimental =
  [
    ("useSearchMcp", "thread/start.useSearchMcp");
    ("allowProviderModelFallback", "thread/start.allowProviderModelFallback");
    ("disableImplicitProjectTrust", "thread/start.disableImplicitProjectTrust");
    ("runtimeWorkspaceRoots", "thread/start.runtimeWorkspaceRoots");
    ("approvalPolicy", "nested");
    ("permissions", "thread/start.permissions");
    ("multiAgentMode", "thread/start.multiAgentMode");
    ("historyMode", "thread/start.historyMode");
    ("projectId", "thread/start.projectId");
    ("daybreakEnabled", "thread/start.daybreakEnabled");
    ( "daybreakProgramPropagationEnrolled",
      "thread/start.daybreakProgramPropagationEnrolled" );
    ("environments", "thread/start.environments");
    ("isolatedDynamicTools", "thread/start.isolatedDynamicTools");
    ("dynamicTools", "thread/start.dynamicTools");
    ("selectedCapabilityRoots", "thread/start.selectedCapabilityRoots");
    ("mockExperimentalField", "thread/start.mockExperimentalField");
    ("experimentalRawEvents", "thread/start.experimentalRawEvents");
  ]

(* Bool fields with default + skip_serializing_if Not::not:
   absent on the wire when false, default false when missing. *)
let skip_when_false_fields =
  [
    "allowProviderModelFallback"; "disableImplicitProjectTrust";
    "isolatedDynamicTools"; "experimentalRawEvents";
    "experimentalPredictionMode"; "experimentalDisablePredictionMcp";
    "ephemeral"; "attachToSource"; "excludeTurns";
    "deferGoalContinuation"; "deferImages"; "outputDeferred";
    "commandExecution"; "mcpToolCall"; "usedRootEvidence";
    "includeAttachedThreads"; "currentAccountOnly";
    "useStateDbOnly"; "includeTurns";
  ]

let bool_field_wire ~field value =
  if (not value) && List.mem field skip_when_false_fields then None
  else Some (J.Bool value)

let bool_field_of_wire = function
  | Some (J.Bool b) -> b
  | _ -> false

(* Double-option fields (Option<Option<T>>): absent = leave
   unchanged, explicit null = clear, value = set.  Serialization
   skips only the outer None. *)
let double_option_fields =
  [
    "serviceTier"; "tokenBudget"; "sha"; "branch"; "originUrl";
    "appearance"; "sectionId"; "projectId";
  ]

type double_option = Absent | Clear | Set of J.t

let double_option_of_json json field =
  match J.find field json with
  | None -> Absent
  | Some J.Null -> Clear
  | Some value -> Set value

let double_option_to_wire = function
  | Absent -> None
  | Clear -> Some J.Null
  | Set value -> Some value

(* deserialize_empty_path_as_none: "" path decodes to None. *)
let path_of_wire = function
  | Some "" -> None
  | other -> other

let mock_experimental_method_params_fields = [ "value" ]
let mock_experimental_method_response_fields = [ "echoed" ]

let thread_start_response_fields =
  [
    "isolatedDynamicTools"; "thread"; "model"; "modelProvider";
    "serviceTier"; "disabledPluginIds"; "cwd"; "runtimeWorkspaceRoots";
    "instructionSources"; "approvalPolicy"; "approvalsReviewer";
    "sandbox"; "activePermissionProfile"; "reasoningEffort";
    "multiAgentMode";
  ]

let thread_start_response_experimental =
  [
    ("isolatedDynamicTools", "thread/start.isolatedDynamicTools");
    ("runtimeWorkspaceRoots", "thread/start.runtimeWorkspaceRoots");
    ("approvalPolicy", "nested");
    ("activePermissionProfile", "thread/start.activePermissionProfile");
    ("multiAgentMode", "thread/start.multiAgentMode");
  ]

(* instruction_source_path_uris (start/resume/fork): advisory only;
   malformed legacy paths are warned about and dropped, never an
   error (fail open). *)
let instruction_source_path_uris ~to_uri sources =
  List.filter_map to_uri sources

let thread_settings_update_params_fields =
  [
    "threadId"; "disabledPluginIds"; "cwd"; "environments";
    "approvalPolicy"; "approvalsReviewer"; "sandboxPolicy";
    "permissions"; "model"; "serviceTier"; "effort"; "summary";
    "collaborationMode"; "multiAgentMode"; "personality";
  ]

let thread_settings_update_params_experimental =
  [
    ("environments", "thread/settings/update.environments");
    ("approvalPolicy", "nested");
    ("permissions", "thread/settings/update.permissions");
    ("collaborationMode", "thread/settings/update.collaborationMode");
    ("multiAgentMode", "thread/settings/update.multiAgentMode");
  ]

let thread_settings_update_response_fields = []

(* ThreadEnvironmentAttachParams is deny_unknown_fields. *)
let thread_environment_attach_params_fields =
  [ "threadId"; "turnId"; "environmentId"; "cwd" ]

let deny_unknown_fields_types =
  [ "ThreadEnvironmentAttachParams"; "GuardianRootEvidence";
    "GuardianRootEvidenceMessage" ]

let unknown_fields_rejected type_name fields known =
  List.mem type_name deny_unknown_fields_types
  && List.exists (fun f -> not (List.mem f known)) fields

let thread_environment_attach_response_fields = []

let thread_settings_fields =
  [
    "disabledPluginIds"; "cwd"; "environments"; "approvalPolicy";
    "approvalsReviewer"; "sandboxPolicy"; "activePermissionProfile";
    "model"; "modelProvider"; "serviceTier"; "effort"; "summary";
    "collaborationMode"; "multiAgentMode"; "personality";
  ]

let thread_settings_experimental =
  [
    ("environments", "thread/settings.environments");
    ("multiAgentMode", "thread/settings.multiAgentMode");
  ]

let thread_settings_updated_notification_fields =
  [ "threadId"; "threadSettings" ]

let thread_resume_params_fields =
  [
    "useSearchMcp"; "threadId"; "history"; "path"; "model";
    "modelProvider"; "serviceTier"; "cwd"; "runtimeWorkspaceRoots";
    "approvalPolicy"; "approvalsReviewer"; "sandbox"; "permissions";
    "config"; "baseInstructions"; "developerInstructions";
    "personality"; "excludeTurns"; "initialTurnsPage";
  ]

let thread_resume_params_experimental =
  [
    ("useSearchMcp", "thread/resume.useSearchMcp");
    ("history", "thread/resume.history");
    ("path", "thread/resume.path");
    ("runtimeWorkspaceRoots", "thread/resume.runtimeWorkspaceRoots");
    ("approvalPolicy", "nested");
    ("permissions", "thread/resume.permissions");
    ("initialTurnsPage", "thread/resume.initialTurnsPage");
  ]

let thread_resume_response_fields =
  [
    "thread"; "model"; "modelProvider"; "serviceTier";
    "disabledPluginIds"; "cwd"; "runtimeWorkspaceRoots";
    "instructionSources"; "approvalPolicy"; "approvalsReviewer";
    "sandbox"; "activePermissionProfile"; "reasoningEffort";
    "collaborationMode"; "multiAgentMode"; "initialTurnsPage";
    "turnsBackwardsCursor"; "itemsBackwardsCursor"; "itemsRevision";
  ]

let thread_resume_response_experimental =
  [
    ("runtimeWorkspaceRoots", "thread/resume.runtimeWorkspaceRoots");
    ("approvalPolicy", "nested");
    ("activePermissionProfile", "thread/resume.activePermissionProfile");
    ("multiAgentMode", "thread/resume.multiAgentMode");
    ("initialTurnsPage", "thread/resume.initialTurnsPage");
  ]

let thread_resume_initial_turns_page_params_fields =
  [ "limit"; "sortDirection"; "itemsView" ]

let turns_page_fields = [ "data"; "nextCursor"; "backwardsCursor" ]

(* TurnsPage::from ThreadTurnsListResponse drops per-turn metadata,
   keeping turn rows and both cursors. *)
let turns_page_of_turns_list rows next_cursor backwards_cursor =
  (List.map fst rows, next_cursor, backwards_cursor)

let thread_fork_params_fields =
  [
    "useSearchMcp"; "threadId"; "experimentalPredictionMode";
    "experimentalDisablePredictionMcp"; "lastTurnId"; "beforeTurnId";
    "path"; "model"; "modelProvider"; "serviceTier"; "cwd";
    "runtimeWorkspaceRoots"; "approvalPolicy"; "approvalsReviewer";
    "sandbox"; "permissions"; "config"; "baseInstructions";
    "developerInstructions"; "ephemeral"; "attachToSource";
    "threadSource"; "excludeTurns"; "deferGoalContinuation";
  ]

let thread_fork_params_experimental =
  [
    ("useSearchMcp", "thread/fork.useSearchMcp");
    ("experimentalPredictionMode", "thread/fork.experimentalPredictionMode");
    ( "experimentalDisablePredictionMcp",
      "thread/fork.experimentalDisablePredictionMcp" );
    ("beforeTurnId", "thread/fork.beforeTurnId");
    ("path", "thread/fork.path");
    ("runtimeWorkspaceRoots", "thread/fork.runtimeWorkspaceRoots");
    ("approvalPolicy", "nested");
    ("permissions", "thread/fork.permissions");
    ("attachToSource", "thread/fork.attachToSource");
    ("deferGoalContinuation", "thread/fork.deferGoalContinuation");
  ]

let thread_fork_response_fields =
  [
    "thread"; "model"; "modelProvider"; "serviceTier";
    "disabledPluginIds"; "cwd"; "runtimeWorkspaceRoots";
    "instructionSources"; "approvalPolicy"; "approvalsReviewer";
    "sandbox"; "activePermissionProfile"; "reasoningEffort";
    "multiAgentMode";
  ]

let thread_fork_response_experimental =
  [
    ("runtimeWorkspaceRoots", "thread/fork.runtimeWorkspaceRoots");
    ("approvalPolicy", "nested");
    ("activePermissionProfile", "thread/fork.activePermissionProfile");
    ("multiAgentMode", "thread/fork.multiAgentMode");
  ]

(* ---------- simple lifecycle ---------- *)
let thread_archive_params_fields = [ "threadId" ]
let thread_archive_response_fields = []
let thread_delete_params_fields = [ "threadId"; "savedSideChatIds" ]
let thread_delete_response_fields = []
let thread_unsubscribe_params_fields = [ "threadId" ]
let thread_unsubscribe_response_fields = [ "status" ]

let thread_unsubscribe_status_variants =
  [ "notLoaded"; "notSubscribed"; "unsubscribed" ]

let thread_increment_elicitation_params_fields = [ "threadId" ]
let thread_increment_elicitation_response_fields = [ "count"; "paused" ]
let thread_decrement_elicitation_params_fields = [ "threadId" ]
let thread_decrement_elicitation_response_fields = [ "count"; "paused" ]
let thread_set_name_params_fields = [ "threadId"; "name" ]
let thread_unarchive_params_fields = [ "threadId" ]
let thread_set_name_response_fields = []
let thread_unarchive_response_fields = [ "thread" ]

(* ---------- goal ---------- *)
let thread_goal_fields =
  [
    "threadId"; "objective"; "status"; "tokenBudget"; "tokensUsed";
    "timeUsedSeconds"; "createdAt"; "updatedAt";
  ]

(* From core ThreadGoal: thread_id stringified, rest identity. *)
let thread_goal_mutation_origin_variants = [ "user"; "automatic" ]
let thread_goal_set_params_fields =
  [ "threadId"; "origin"; "objective"; "status"; "tokenBudget" ]

let thread_goal_set_response_fields = [ "goal" ]
let thread_goal_get_params_fields = [ "threadId" ]
let thread_goal_get_response_fields = [ "goal" ]
let thread_goal_clear_params_fields = [ "threadId"; "origin" ]
let thread_goal_clear_response_fields = [ "cleared" ]

(* ---------- queue ---------- *)
let queued_submission_fields =
  [ "id"; "input"; "clientUserMessageId"; "responsesapiClientMetadata" ]

let thread_queue_add_params_fields =
  [ "threadId"; "input"; "clientUserMessageId"; "responsesapiClientMetadata" ]

let thread_queue_add_response_fields = [ "queuedSubmission" ]
let thread_queue_list_params_fields = [ "threadId"; "cursor"; "limit" ]
let thread_queue_list_response_fields = [ "data"; "nextCursor" ]

let thread_queue_update_params_fields =
  [ "threadId"; "queuedSubmissionId"; "input"; "responsesapiClientMetadata" ]

let thread_queue_update_response_fields = [ "queuedSubmission" ]
let thread_queue_delete_params_fields = [ "threadId"; "queuedSubmissionId" ]
let thread_queue_delete_response_fields = [ "deleted" ]

let thread_queue_reorder_params_fields =
  [ "threadId"; "queuedSubmissionIds" ]

let thread_queue_reorder_response_fields = []
let thread_queue_start_params_fields = [ "threadId"; "queuedSubmissionId" ]
let thread_queue_start_response_fields = [ "turn" ]

(* ---------- metadata / sections / memory ---------- *)
let thread_metadata_update_params_fields =
  [ "threadId"; "projectId"; "gitInfo"; "daybreakEnabled" ]

let thread_metadata_git_info_update_params_fields =
  [ "sha"; "branch"; "originUrl" ]

let thread_metadata_update_response_fields = [ "thread" ]

(* sectionId is required-but-nullable (deserialize_with
   Option::deserialize): absent is an error, null unassigns. *)
let thread_section_move_params_fields =
  [ "threadId"; "sectionId"; "beforeThreadId" ]

let required_nullable_fields =
  [ ("ThreadSectionMoveParams", "sectionId");
    ("ThreadSectionChangedNotification", "sectionId") ]

let required_nullable_of_json json field =
  match J.find field json with
  | None -> Error ("missing field `" ^ field ^ "`")
  | Some J.Null -> Ok None
  | Some (J.String s) -> Ok (Some s)
  | Some _ -> Error "invalid type: expected a string or null"

let thread_section_move_response_fields = []
let thread_section_changed_notification_fields = [ "threadId"; "sectionId" ]

(* ThreadMemoryMode: lowercase wire, as_str identical. *)
let thread_memory_mode_variants = [ "enabled"; "disabled" ]

let thread_memory_mode_as_str mode =
  if List.mem mode thread_memory_mode_variants then Some mode else None

let thread_memory_mode_set_params_fields = [ "threadId"; "mode" ]
let thread_memory_mode_set_response_fields = []
let memory_reset_response_fields = []
let thread_compact_start_params_fields = [ "threadId" ]
let thread_compact_start_response_fields = []
let thread_shell_command_params_fields = [ "threadId"; "command"; "timeoutMs" ]
let thread_shell_command_response_fields = []

let thread_approve_guardian_denied_action_params_fields =
  [ "threadId"; "event" ]

let thread_approve_guardian_denied_action_response_fields = []
let thread_background_terminals_clean_params_fields = [ "threadId" ]
let thread_background_terminals_clean_response_fields = []

let thread_background_terminals_list_params_fields =
  [ "threadId"; "cursor"; "limit" ]

let thread_background_terminal_fields =
  [
    "itemId"; "processId"; "command"; "cwd"; "osPid"; "cpuPercent";
    "rssKb";
  ]

let thread_background_terminals_list_response_fields =
  [ "data"; "nextCursor" ]

let thread_background_terminals_terminate_params_fields =
  [ "threadId"; "processId" ]

let thread_background_terminals_terminate_response_fields = [ "terminated" ]
let thread_revert_params_fields = [ "threadId"; "beforeTurnId" ]

let thread_revert_response_fields =
  [ "thread"; "turnsBackwardsCursor"; "itemsBackwardsCursor" ]

let thread_section_list_params_fields = [ "cursor"; "limit" ]
let thread_section_list_response_fields = [ "data"; "nextCursor" ]
let thread_section_create_params_fields = [ "name"; "appearance" ]
let thread_section_create_response_fields = [ "section" ]

let thread_section_update_params_fields =
  [ "sectionId"; "name"; "appearance" ]

let thread_section_update_response_fields = [ "section" ]
let thread_section_delete_params_fields = [ "sectionId" ]
let thread_section_delete_response_fields = []

(* ---------- list / search ---------- *)
let thread_list_params_fields =
  [
    "includeAttachedThreads"; "currentAccountOnly"; "cursor"; "limit";
    "includedThreadIds"; "excludedThreadIds"; "sortKey";
    "sortDirection"; "modelProviders"; "sourceKinds"; "originators";
    "archived"; "sectionId"; "projectId"; "cwd"; "useStateDbOnly";
    "searchTerm"; "parentThreadId"; "ancestorThreadId";
    "attachedToThreadId";
  ]

let thread_list_params_experimental =
  [
    ("includeAttachedThreads", "thread/list.includeAttachedThreads");
    ("projectId", "thread/list.projectId");
    ("parentThreadId", "thread/list.parentThreadId");
    ("ancestorThreadId", "thread/list.ancestorThreadId");
    ("attachedToThreadId", "thread/list.attachedToThreadId");
  ]

let thread_search_params_fields =
  [
    "includeAttachedThreads"; "currentAccountOnly"; "cursor"; "limit";
    "sortKey"; "sortDirection"; "sourceKinds"; "archived";
    "searchTerm";
  ]

(* ThreadListCwdFilter untagged: bare string or array of strings. *)
type cwd_filter = Cwd_one of string | Cwd_many of string list

let cwd_filter_of_json = function
  | J.String s -> Some (Cwd_one s)
  | J.Array items ->
      let strings =
        List.filter_map (function J.String s -> Some s | _ -> None) items
      in
      if List.length strings = List.length items then Some (Cwd_many strings)
      else None
  | _ -> None

(* ThreadSourceKind camelCase except VsCode renamed "vscode". *)
let thread_source_kind_variants =
  [
    "cli"; "vscode"; "exec"; "appServer"; "subAgent";
    "subAgentReview"; "subAgentCompact"; "subAgentThreadSpawn";
    "subAgentOther"; "unknown";
  ]

(* Sort keys / direction are snake_case. *)
let thread_sort_key_variants =
  [ "created_at"; "updated_at"; "recency_at"; "section_position" ]

let thread_search_sort_key_variants =
  [ "created_at"; "updated_at"; "recency_at" ]

let sort_direction_variants = [ "asc"; "desc" ]

let thread_list_response_fields =
  [ "data"; "readStates"; "nextCursor"; "backwardsCursor" ]

let thread_list_response_experimental =
  [ ("readStates", "thread/list.readStates") ]

let thread_search_result_fields = [ "thread"; "snippet" ]

let thread_search_response_fields =
  [ "data"; "nextCursor"; "backwardsCursor" ]

let thread_search_partial_notification_fields = [ "requestId"; "data" ]
let thread_search_cancel_params_fields = [ "requestId" ]
let thread_search_cancel_response_fields = []

let thread_search_occurrences_params_fields =
  [ "threadId"; "searchTerm"; "cursor"; "limit" ]

let thread_search_text_range_fields = [ "start"; "end" ]

let thread_search_occurrence_fields =
  [ "turnId"; "itemId"; "snippet"; "snippetMatchRange"; "turnCursor" ]

let thread_search_occurrences_response_fields = [ "data"; "nextCursor" ]
let thread_loaded_list_params_fields = [ "cursor"; "limit" ]
let thread_loaded_list_response_fields = [ "data"; "nextCursor" ]

(* ---------- status / read ---------- *)
(* ThreadStatus tag="type" camelCase; active carries activeFlags. *)
let thread_status_variants =
  [
    ("notLoaded", []); ("idle", []); ("systemError", []);
    ("active", [ "activeFlags" ]);
  ]

let thread_active_flag_variants = [ "waitingOnApproval"; "waitingOnUserInput" ]
let thread_read_params_fields = [ "threadId"; "includeTurns" ]
let thread_read_response_fields = [ "thread"; "readState" ]

let thread_read_response_experimental =
  [ ("readState", "thread/read.readState") ]

(* ---------- guardian review params ---------- *)
let thread_guardian_review_params_fields =
  [ "threadId"; "toolCall"; "rootEvidence" ]

let guardian_root_evidence_fields =
  [ "messages"; "missingUserInstructions"; "missingAssistantContext" ]

(* Debug for GuardianRootEvidence and
   ThreadPrepareApprovedPlanParams is non-exhaustive: contents
   (messages / markdown / attachmentPath) never print. *)
let guardian_root_evidence_debug = "GuardianRootEvidence { .. }"

let prepare_approved_plan_debug thread_id =
  "ThreadPrepareApprovedPlanParams { thread_id: \"" ^ thread_id
  ^ "\", .. }"

(* GuardianRootEvidenceMessage: adjacent tagging
   tag="role" content="text", deny_unknown_fields. *)
let guardian_root_evidence_message_variants = [ "user"; "assistant" ]

let guardian_root_evidence_message_to_wire role text =
  if List.mem role guardian_root_evidence_message_variants then
    Some (J.Object [ ("role", J.String role); ("text", J.String text) ])
  else None

let thread_guardian_review_response_fields =
  [ "usedRootEvidence"; "callId"; "assessment" ]

let thread_guardian_assessment_fields =
  [ "outcome"; "riskLevel"; "userAuthorization"; "rationale" ]

let thread_inject_items_params_fields = [ "threadId"; "items" ]
let thread_inject_items_response_fields = []

let thread_prepare_approved_plan_params_fields =
  [ "threadId"; "markdown"; "attachmentPath" ]

let thread_prepare_approved_plan_response_fields = [ "prompt" ]

(* ---------- turns / items paging ---------- *)
let thread_turns_list_params_fields =
  [ "threadId"; "deferImages"; "cursor"; "limit"; "sortDirection"; "itemsView" ]

let thread_turns_list_params_experimental =
  [ ("deferImages", "thread/turns/list.deferImages") ]

let thread_turns_list_turn_fields = [ "turn"; "metadata" ]

let thread_turns_list_turn_experimental =
  [ ("metadata", "thread/turns/list.metadata") ]

(* From<Turn> wraps with metadata None. *)
let thread_turns_list_turn_of_turn turn = (turn, None)

let thread_turns_list_page_fields =
  [ "data"; "itemsRevision"; "nextCursor"; "backwardsCursor" ]

let thread_items_list_params_fields =
  [
    "threadId"; "deferImages"; "turnId"; "cursor"; "limit";
    "sortDirection"; "deferOutput";
  ]

let thread_items_list_params_experimental =
  [
    ("deferImages", "thread/items/list.deferImages");
    ("deferOutput", "nested");
  ]

let thread_item_output_deferral_fields = [ "commandExecution"; "mcpToolCall" ]

let thread_item_output_deferral_experimental =
  [
    ("commandExecution", "thread/items/list.deferOutput.commandExecution");
    ("mcpToolCall", "thread/items/list.deferOutput.mcpToolCall");
  ]

(* ThreadItemsListCursor untagged: opaque string, or anchor object
   {"type":"item","itemId":...}. *)
type items_list_cursor = Cursor_opaque of string | Cursor_anchor_item of string

let items_list_cursor_of_json = function
  | J.String s -> Some (Cursor_opaque s)
  | J.Object _ as json -> (
      match (J.string_field "type" json, J.string_field "itemId" json) with
      | Some "item", Some item_id -> Some (Cursor_anchor_item item_id)
      | _ -> None)
  | _ -> None

let thread_item_entry_fields =
  [ "turnId"; "item"; "outputDeferred"; "startedAtMs"; "completedAtMs" ]

let thread_item_entry_experimental =
  [ ("outputDeferred", "thread/items/list.outputDeferred") ]

(* TryFrom<ThreadItemEntry> for ThreadItem: deferred output is an
   error naming item and turn; otherwise entry timestamps fill in
   only where the item's own are None (item wins). *)
let deferred_item_output_error ~turn_id ~item_id =
  "output for item " ^ item_id ^ " in turn " ^ turn_id ^ " is deferred"

let thread_item_times_of_entry ~item_started ~item_completed ~entry_started
    ~entry_completed ~output_deferred ~turn_id ~item_id =
  if output_deferred then
    Error (deferred_item_output_error ~turn_id ~item_id)
  else
    Ok
      ( (match item_started with
         | Some _ as t -> t
         | None -> entry_started),
        match item_completed with
        | Some _ as t -> t
        | None -> entry_completed )

let thread_items_list_page_fields =
  [ "data"; "nextCursor"; "backwardsCursor" ]

let thread_items_read_params_fields =
  [ "threadId"; "turnId"; "itemIds"; "deferImages"; "deferOutput" ]

let thread_items_read_response_fields = [ "data" ]

let thread_image_read_params_fields =
  [ "threadId"; "turnId"; "itemId"; "index"; "sourceKey" ]

(* ThreadImageReadResponse untagged: {"url":...} input image or
   {"result":...} generated image; sourceKey skipped when None. *)
type image_read_response = Image_input of string | Image_generated of string

let image_read_response_of_json json =
  match (J.string_field "url" json, J.string_field "result" json) with
  | Some url, _ -> Some (Image_input url)
  | None, Some result -> Some (Image_generated result)
  | None, None -> None

let thread_timeline_list_params_fields = [ "threadId"; "cursor"; "limit" ]

(* ThreadTimelineEntry tag="type" camelCase fields. *)
let thread_timeline_entry_variants =
  [
    ("item", [ "position"; "turnId"; "item" ]);
    ("realtime", [ "position"; "item" ]);
    ("turnStarted", [ "position"; "turnId"; "startedAt" ]);
    ( "turnCompleted",
      [
        "position"; "turnId"; "status"; "error"; "startedAt";
        "completedAt"; "durationMs";
      ] );
  ]

let thread_timeline_list_response_fields =
  [ "data"; "nextCursor"; "activeRealtimeSessionAtPageStart" ]

(* ---------- token usage ---------- *)
let thread_token_usage_updated_notification_fields =
  [ "threadId"; "turnId"; "tokenUsage" ]

let raw_response_completed_notification_fields =
  [ "threadId"; "turnId"; "responseId"; "usage"; "usageMetadata" ]

let response_usage_metadata_fields = [ "amount"; "metadata" ]

let thread_token_usage_fields = [ "total"; "last"; "modelContextWindow" ]

let token_usage_breakdown_fields =
  [
    "totalTokens"; "inputTokens"; "cachedInputTokens";
    "cacheWriteInputTokens"; "outputTokens"; "reasoningOutputTokens";
  ]

(* cacheWriteInputTokens defaults 0 for older payloads. *)
let token_usage_breakdown_of_json json =
  let get key =
    match J.find key json with
    | Some (J.Number n) -> int_of_string_opt n
    | _ -> None
  in
  match
    ( get "totalTokens", get "inputTokens", get "cachedInputTokens",
      get "outputTokens", get "reasoningOutputTokens" )
  with
  | Some total, Some input, Some cached, Some output, Some reasoning ->
      Some
        ( total, input, cached,
          Option.value (get "cacheWriteInputTokens") ~default:0, output,
          reasoning )
  | _ -> None

(* ---------- lifecycle notifications ---------- *)
let thread_started_notification_fields = [ "thread" ]
let thread_status_changed_notification_fields = [ "threadId"; "status" ]
let thread_read_state_fields = [ "firstUnread"; "revision" ]

(* ThreadUnreadPosition tag="type": threadStart | turn{turnId}. *)
let thread_unread_position_variants =
  [ ("threadStart", []); ("turn", [ "turnId" ]) ]

let thread_read_state_operation_variants = [ "read"; "unread" ]

let thread_read_state_update_params_fields =
  [ "threadId"; "operation"; "expectedRevision" ]

let thread_read_state_update_response_fields = [ "readState" ]
let thread_read_state_changed_notification_fields = [ "threadId"; "readState" ]
let thread_archived_notification_fields = [ "threadId" ]
let thread_deleted_notification_fields = [ "threadId" ]
let thread_unarchived_notification_fields = [ "threadId" ]
let thread_closed_notification_fields = [ "threadId" ]
let thread_reverted_notification_fields = [ "threadId" ]
let thread_name_updated_notification_fields = [ "threadId"; "threadName" ]

let thread_goal_updated_notification_fields =
  [ "threadId"; "turnId"; "goal" ]

let thread_goal_cleared_notification_fields = [ "threadId" ]
let thread_queue_changed_notification_fields = [ "threadId" ]
let context_compacted_notification_fields = [ "threadId"; "turnId" ]

(* Empty response structs serialize as {}. *)
let empty_response_types =
  [
    "ThreadSettingsUpdateResponse"; "ThreadEnvironmentAttachResponse";
    "ThreadArchiveResponse"; "ThreadDeleteResponse";
    "ThreadSetNameResponse"; "ThreadMemoryModeSetResponse";
    "MemoryResetResponse"; "ThreadCompactStartResponse";
    "ThreadShellCommandResponse";
    "ThreadApproveGuardianDeniedActionResponse";
    "ThreadBackgroundTerminalsCleanResponse";
    "ThreadSectionMoveResponse"; "ThreadSectionDeleteResponse";
    "ThreadQueueReorderResponse"; "ThreadSearchCancelResponse";
    "ThreadInjectItemsResponse";
  ]
