(* Completeness deepening round 7 (overall round 6, appserver line):
   behavioral 1:1 transcription of generic-note Partial module
   app-server-protocol/src/protocol/v2/item.rs (openai/codex 52baeae).
   Approval decisions, ThreadItemPayload variants and core->v2
   conversion decisions, guardian review shapes, status enums,
   item notifications and dynamic-tool / user-input wire rules;
   live core item production stays in COVERAGE.md. *)

module J = Codex_json

let transcribed_modules =
  [ ("app-server-protocol/src/protocol/v2/item.rs", 2135) ]

(* Re-exported surface (no local definition): extension items
   GeneratedImageRef/ImageGenerationFailure/ImageGenerationInputImage/
   ImageGenerationItem/SleepItem/WebSearchAction/WebSearchItem and
   core items AgentMessageDelivery/AgentMessageDisplay/
   AsyncUserInputQuestion/FunctionCallOutputKind/McpAppDisplayMode/
   McpAppUi/MessageFileEnvironment/PromptWellbeingResult. *)
let reexported_types =
  [
    "GeneratedImageRef"; "ImageGenerationFailure";
    "ImageGenerationInputImage"; "ImageGenerationItem"; "SleepItem";
    "WebSearchAction"; "WebSearchItem"; "AgentMessageDelivery";
    "AgentMessageDisplay"; "AsyncUserInputQuestion";
    "FunctionCallOutputKind"; "McpAppDisplayMode"; "McpAppUi";
    "MessageFileEnvironment"; "PromptWellbeingResult";
  ]

(* ---------- approval decisions ---------- *)
(* CommandExecutionApprovalDecision: serde rename_all camelCase,
   internally untagged unit variants serialize as bare strings,
   struct variants as single-key objects. *)
let command_execution_approval_decision_variants =
  [
    "accept"; "acceptForSession"; "acceptWithExecpolicyAmendment";
    "applyNetworkPolicyAmendment"; "decline"; "cancel";
  ]

let file_change_approval_decision_variants =
  [ "accept"; "acceptForSession"; "decline"; "cancel" ]

(* From<CoreReviewDecision>: MCP policy amendment fails closed to
   Decline (MCP approvals go through elicitations); Denied/TimedOut
   also Decline; Abort is Cancel. *)
let command_decision_of_core_review = function
  | "Approved" -> Some "accept"
  | "ApprovedMcpPolicyAmendment" -> Some "decline"
  | "ApprovedExecpolicyAmendment" -> Some "acceptWithExecpolicyAmendment"
  | "ApprovedForSession" -> Some "acceptForSession"
  | "NetworkPolicyAmendment" -> Some "applyNetworkPolicyAmendment"
  | "Abort" -> Some "cancel"
  | "Denied" -> Some "decline"
  | "TimedOut" -> Some "decline"
  | _ -> None

let command_decision_to_wire decision payload =
  match (decision, payload) with
  | "acceptWithExecpolicyAmendment", Some amendment ->
      J.Object
        [
          ( "acceptWithExecpolicyAmendment",
            J.Object [ ("execpolicyAmendment", amendment) ] );
        ]
  | "applyNetworkPolicyAmendment", Some amendment ->
      J.Object
        [
          ( "applyNetworkPolicyAmendment",
            J.Object [ ("networkPolicyAmendment", amendment) ] );
        ]
  | ("accept" | "acceptForSession" | "decline" | "cancel"), _ ->
      J.String decision
  | _ -> J.Null

(* ---------- CommandAction ---------- *)
(* tag="type", rename_all camelCase on variants and fields. *)
let command_action_variants = [ "read"; "listFiles"; "search"; "unknown" ]

let command_action_fields = function
  | "read" -> Some [ "type"; "command"; "name"; "path" ]
  | "listFiles" -> Some [ "type"; "command"; "path" ]
  | "search" -> Some [ "type"; "command"; "query"; "path" ]
  | "unknown" -> Some [ "type"; "command" ]
  | _ -> None

(* into_core renames command->cmd and path string->PathBuf;
   from_core_with_cwd joins a relative Read path onto cwd (absolute
   paths replace), other variants pass through unchanged. *)
let is_absolute_path path =
  String.length path > 0
  && (path.[0] = '/'
     || (String.length path >= 3
        && path.[1] = ':'
        && (path.[2] = '\\' || path.[2] = '/')))

let join_cwd cwd path =
  if is_absolute_path path then path
  else if cwd = "" then path
  else if cwd.[String.length cwd - 1] = '/' then cwd ^ path
  else cwd ^ "/" ^ path

let command_action_from_core ~cwd variant fields =
  match variant with
  | "read" ->
      let path =
        match List.assoc_opt "path" fields with
        | Some p -> join_cwd cwd p
        | None -> cwd
      in
      ("read", ("path", path) :: List.remove_assoc "path" fields)
  | other -> (other, fields)

(* ---------- small structs ---------- *)
let agent_message_moderation_fields =
  [ "promptWellbeingResults"; "moderated"; "display" ]

(* MemoryCitation renames core rollout_ids -> threadIds. *)
let memory_citation_fields = [ "entries"; "threadIds" ]
let memory_citation_entry_fields = [ "path"; "lineStart"; "lineEnd"; "note" ]
let intelligent_ui_fields = []

(* AgentMessageDeltaExtension has no public fields; deltaEncoded is
   serde(skip) on AgentMessageDeltaNotification. *)
let agent_message_delta_extension_fields = []
let agent_message_delta_notification_fields =
  [ "threadId"; "turnId"; "itemId"; "delta" ]

(* ---------- ThreadItem envelope ---------- *)
(* payload flattened; startedAtMs/completedAtMs default None and
   serialize as number|null. *)
let thread_item_envelope_fields = [ "startedAtMs"; "completedAtMs" ]

(* ThreadItem::new: a foreign (non-absolute or non-native-convention)
   ImageGeneration savedPath is taken out; if savedPathUri is absent
   the foreign name survives only as savedPathDisplay. *)
type image_saved_path_decision = {
  saved_path : string option;
  saved_path_display : string option;
}

let image_saved_path_decision ~saved_path ~saved_path_uri ~is_native =
  match saved_path with
  | Some path when (not (is_absolute_path path)) || not is_native ->
      {
        saved_path = None;
        saved_path_display =
          (match saved_path_uri with
           | None -> Some path
           | Some _ -> None);
      }
  | _ -> { saved_path; saved_path_display = None }

(* completed(): a zero completed_at_ms (older rollout default)
   becomes None; untimed() sets both timestamps None. *)
let completed_at_ms_of_event completed_at_ms =
  if completed_at_ms = 0 then None else Some completed_at_ms

(* ---------- ThreadItemPayload ---------- *)
(* tag="type", rename_all camelCase; variant field lists in wire
   order.  Extension variants (webSearch/sleep/imageGeneration)
   flatten their inner item struct. *)
let thread_item_payload_variants =
  [
    ("userMessage", [ "id"; "clientId"; "content" ]);
    ("hookPrompt", [ "id"; "fragments" ]);
    ( "agentMessage",
      [
        "moderation"; "id"; "text"; "phase"; "memoryCitation";
        "delivery"; "questions"; "fileEnvironment"; "intelligentUi";
      ] );
    ( "functionCallOutput",
      [ "id"; "name"; "namespace"; "kind"; "isSteer"; "output" ] );
    ("plan", [ "id"; "text" ]);
    ("reasoning", [ "id"; "summary"; "content" ]);
    ( "commandExecution",
      [
        "sandboxType"; "executorEnvironmentId"; "modelContext"; "id";
        "pluginId"; "scriptPath"; "command"; "cwd"; "processId";
        "source"; "status"; "commandActions"; "aggregatedOutput";
        "exitCode"; "durationMs";
      ] );
    ("fileChange", [ "id"; "changes"; "status" ]);
    ( "mcpToolCall",
      [
        "id"; "server"; "environmentId"; "tool"; "status";
        "arguments"; "appContext"; "mcpAppResourceUri"; "mcpAppUi";
        "pluginId"; "readOnlyHint"; "result"; "error"; "durationMs";
      ] );
    ( "dynamicToolCall",
      [
        "id"; "namespace"; "tool"; "arguments"; "status";
        "contentItems"; "success"; "durationMs";
      ] );
    ( "collabAgentToolCall",
      [
        "id"; "tool"; "status"; "senderThreadId";
        "receiverThreadIds"; "prompt"; "model"; "reasoningEffort";
        "agentsStates";
      ] );
    ( "subAgentActivity",
      [
        "model"; "reasoningEffort"; "id"; "kind"; "agentThreadId";
        "agentPath";
      ] );
    ("webSearch", [ "id"; "query"; "action"; "results" ]);
    ("imageView", [ "id"; "path"; "pathUri" ]);
    ("sleep", [ "id" ]);
    ( "imageGeneration",
      [
        "id"; "status"; "revisedPrompt"; "image";
        "transparentBackground"; "failure"; "savedPath";
        "savedPathDisplay"; "savedPathUri"; "inputImages";
        "imagegenRequestId"; "generationId"; "imageMetadata";
      ] );
    ("enteredReviewMode", [ "id"; "review" ]);
    ("exitedReviewMode", [ "id"; "review" ]);
    ("contextCompaction", [ "id" ]);
  ]

let thread_item_payload_fields variant =
  List.assoc_opt variant thread_item_payload_variants

(* id(): every variant carries id directly except the three
   extension items, which delegate to the inner item id. *)
let payload_id_source = function
  | "webSearch" | "sleep" | "imageGeneration" -> Some "innerItem"
  | variant when List.mem_assoc variant thread_item_payload_variants ->
      Some "id"
  | _ -> None

let mcp_tool_call_app_context_fields =
  [ "connectorId"; "linkId"; "resourceUri"; "appName"; "actionName" ]

let hook_prompt_fragment_fields = [ "text"; "hookRunId" ]

(* ---------- guardian review ---------- *)
let guardian_approval_review_status_variants =
  [ "inProgress"; "approved"; "denied"; "timedOut"; "aborted" ]

let auto_review_decision_source_variants = [ "agent" ]

(* GuardianRiskLevel / GuardianUserAuthorization: lowercase. *)
let guardian_risk_level_variants = [ "low"; "medium"; "high"; "critical" ]

let guardian_user_authorization_variants =
  [ "unknown"; "low"; "medium"; "high" ]

let guardian_approval_review_fields =
  [ "status"; "riskLevel"; "userAuthorization"; "rationale" ]

let guardian_command_source_variants = [ "shell"; "unifiedExec" ]

(* GuardianApprovalReviewAction: tag="type" camelCase; the mirrored
   per-action structs carry the same fields without the tag. *)
let guardian_review_action_variants =
  [
    ("command", [ "source"; "command"; "cwd" ]);
    ("execve", [ "source"; "program"; "argv"; "cwd" ]);
    ("writeStdin", [ "approvalId"; "processId"; "stdin"; "cwd" ]);
    ("applyPatch", [ "cwd"; "files" ]);
    ("networkAccess", [ "target"; "host"; "protocol"; "port" ]);
    ( "mcpToolCall",
      [
        "server"; "toolName"; "connectorId"; "connectorName";
        "toolTitle";
      ] );
    ("requestPermissions", [ "reason"; "permissions" ]);
  ]

(* TryFrom to core fails only where a legacy path must localize:
   writeStdin cwd and requestPermissions permissions conversion;
   every other variant is infallible. *)
let guardian_action_to_core_may_fail = function
  | "writeStdin" | "requestPermissions" -> true
  | _ -> false

let guardian_action_to_core_error_kind = "InvalidInput"

(* web_search_action_from_core is the identity on variant+fields. *)
let web_search_action_variants =
  [ "search"; "openPage"; "findInPage"; "other" ]

(* ---------- core TurnItem -> ThreadItemPayload ---------- *)
(* Conversion decisions per core variant. *)
type core_item_conversion = {
  variant : string;
  notes : string list;
}

let core_item_conversion = function
  | "UserMessage" ->
      Some { variant = "userMessage"; notes = [ "content via UserInput::from" ] }
  | "HookPrompt" ->
      Some { variant = "hookPrompt"; notes = [ "fragments via From" ] }
  | "AgentMessage" ->
      Some
        {
          variant = "agentMessage";
          notes =
            [
              "text is display-ready source_text()";
              "intelligentUi always None on this path";
              "moderation/memoryCitation mapped when present";
            ];
        }
  | "FunctionCallOutput" ->
      Some { variant = "functionCallOutput"; notes = [] }
  | "Plan" -> Some { variant = "plan"; notes = [] }
  | "Reasoning" ->
      Some
        {
          variant = "reasoning";
          notes = [ "summary=summary_text"; "content=raw_content" ];
        }
  | "CommandExecution" ->
      Some
        {
          variant = "commandExecution";
          notes =
            [
              "command/commandActions from presentation of raw command";
              "aggregatedOutput dropped when empty";
              "durationMs None when millis overflow i64";
            ];
        }
  | "DynamicToolCall" ->
      Some
        {
          variant = "dynamicToolCall";
          notes = [ "durationMs None when millis overflow i64" ];
        }
  | "CollabAgentToolCall" ->
      Some
        {
          variant = "collabAgentToolCall";
          notes = [ "thread ids stringified"; "agentsStates values mapped" ];
        }
  | "SubAgentActivity" ->
      Some
        {
          variant = "subAgentActivity";
          notes = [ "agentThreadId stringified"; "agentPath stringified" ];
        }
  | "WebSearch" ->
      Some
        {
          variant = "webSearch";
          notes = [ "action always Some(web_search_action_from_core)" ];
        }
  | "ImageView" ->
      Some
        {
          variant = "imageView";
          notes = [ "path/pathUri via LegacyAppPathString::with_file_reference" ];
        }
  | "ExtensionImageGeneration" ->
      Some { variant = "imageGeneration"; notes = [ "passed through" ] }
  | "ExtensionSleep" ->
      Some { variant = "sleep"; notes = [ "passed through" ] }
  | "ExtensionWebSearch" ->
      Some { variant = "webSearch"; notes = [ "passed through" ] }
  | "ImageGeneration" ->
      Some
        {
          variant = "imageGeneration";
          notes =
            [
              "image is Inline result";
              "transparentBackground/failure/savedPathDisplay/savedPathUri None";
              "inputImages empty; request/generation ids None";
            ];
        }
  | "EnteredReviewMode" ->
      Some
        {
          variant = "enteredReviewMode";
          notes = [ "review is user_facing_hint" ];
        }
  | "ExitedReviewMode" ->
      Some
        {
          variant = "exitedReviewMode";
          notes = [ "review is review_output_text(review_output)" ];
        }
  | "FileChange" ->
      Some
        {
          variant = "fileChange";
          notes =
            [
              "changes via convert_patch_changes with environment cwd";
              "missing status defaults inProgress";
            ];
        }
  | "McpToolCall" ->
      Some
        {
          variant = "mcpToolCall";
          notes =
            [
              "appContext present iff connectorId present";
              "appContext.resourceUri duplicates mcpAppResourceUri";
              "durationMs None when millis overflow i64";
            ];
        }
  | "ContextCompaction" ->
      Some { variant = "contextCompaction"; notes = [] }
  | _ -> None

let aggregated_output_of_core = function
  | Some "" -> None
  | other -> other

let file_change_status_of_core = function
  | None -> "inProgress"
  | Some status -> status

let mcp_app_context_present connector_id = Option.is_some connector_id

(* ---------- status enums ---------- *)
(* CoreExecCommandStatus / CorePatchApplyStatus have no InProgress;
   the v2 enums add it for live items. *)
let command_execution_status_variants =
  [ "inProgress"; "completed"; "failed"; "declined" ]

let patch_apply_status_variants = command_execution_status_variants
let mcp_tool_call_status_variants = [ "inProgress"; "completed"; "failed" ]
let dynamic_tool_call_status_variants = mcp_tool_call_status_variants

let collab_agent_tool_call_status_variants =
  [ "inProgress"; "completed"; "failed"; "interrupted" ]

let command_execution_source_variants =
  [ "agent"; "userShell"; "unifiedExecStartup"; "unifiedExecInteraction" ]

let collab_agent_tool_variants =
  [
    "spawnAgent"; "sendInput"; "resumeAgent"; "wait"; "closeAgent";
    "sendMessage"; "followupTask"; "interruptAgent"; "listAgents";
  ]

let sub_agent_activity_kind_variants =
  [ "started"; "interacted"; "interrupted"; "completed" ]

let collab_agent_status_variants =
  [
    "pendingInit"; "running"; "interrupted"; "completed"; "errored";
    "shutdown"; "notFound";
  ]

(* CollabAgentState::from core AgentStatus: message only for
   Completed (as-is, may be None) and Errored (always Some). *)
let collab_agent_state_message status message =
  match status with
  | "completed" -> message
  | "errored" -> message
  | "pendingInit" | "running" | "interrupted" | "shutdown" | "notFound" ->
      None
  | _ -> None

let file_update_change_fields = [ "path"; "pathUri"; "kind"; "diff" ]

(* PatchChangeKind: tag="type"; update carries movePath and the
   optional movePathUri (double-option on the wire). *)
let patch_change_kind_variants =
  [
    ("add", []); ("delete", []);
    ("update", [ "movePath"; "movePathUri" ]);
  ]

(* ---------- item notifications ---------- *)
let item_started_notification_fields =
  [ "item"; "threadId"; "turnId"; "startedAtMs" ]

(* ItemStartedNotification::new stamps item.startedAtMs=started_at_ms
   and completedAtMs=None. *)
let item_started_item_times started_at_ms = (Some started_at_ms, None)

let item_guardian_review_started_fields =
  [
    "threadId"; "turnId"; "startedAtMs"; "reviewId"; "targetItemId";
    "review"; "action";
  ]

let item_guardian_review_completed_fields =
  [
    "threadId"; "turnId"; "startedAtMs"; "completedAtMs"; "reviewId";
    "targetItemId"; "decisionSource"; "review"; "action";
  ]

let item_completed_notification_fields =
  [ "item"; "threadId"; "turnId"; "contentTokenCount"; "completedAtMs" ]

(* ItemCompletedNotification::new: contentTokenCount None; item
   completed time passes through completed() zero->None rule. *)
let item_completed_defaults completed_at_ms =
  (None, completed_at_ms_of_event completed_at_ms)

let raw_response_item_completed_fields = [ "threadId"; "turnId"; "item" ]

let delta_notification_fields extra =
  [ "threadId"; "turnId"; "itemId" ] @ extra

let plan_delta_fields = delta_notification_fields [ "delta" ]

let reasoning_summary_text_delta_fields =
  delta_notification_fields [ "delta"; "summaryIndex" ]

let reasoning_summary_part_added_fields =
  delta_notification_fields [ "summaryIndex" ]

let reasoning_text_delta_fields =
  delta_notification_fields [ "delta"; "contentIndex" ]

let terminal_interaction_fields =
  delta_notification_fields [ "processId"; "stdin" ]

let command_execution_output_delta_fields = plan_delta_fields
let file_change_output_delta_fields = plan_delta_fields

let file_change_patch_updated_fields =
  delta_notification_fields [ "changes" ]

(* ---------- approval request params ---------- *)
let command_execution_approval_kind_variants =
  [ "command"; "humanCommand"; "writeStdin" ]

let command_execution_request_approval_params_fields =
  [
    "kind"; "threadId"; "turnId"; "itemId"; "startedAtMs";
    "approvalId"; "environmentId"; "reason"; "networkApprovalContext";
    "command"; "cwd"; "commandActions"; "additionalPermissions";
    "proposedExecpolicyAmendment"; "proposedNetworkPolicyAmendments";
    "availableDecisions";
  ]

(* strip_experimental_fields clears only additionalPermissions. *)
let strip_experimental_fields fields =
  List.map
    (fun (k, v) -> if k = "additionalPermissions" then (k, J.Null) else (k, v))
    fields

let command_execution_request_approval_response_fields = [ "decision" ]

let file_change_request_approval_params_fields =
  [ "threadId"; "turnId"; "itemId"; "startedAtMs"; "reason"; "grantRoot" ]

let file_change_request_approval_response_fields = [ "decision" ]

(* ---------- dynamic tools ---------- *)
let dynamic_tool_result_format_variants = [ "structuredContent" ]

let dynamic_tool_call_params_fields =
  [
    "supportedResultFormat"; "threadId"; "turnId"; "callId";
    "namespace"; "tool"; "arguments";
  ]

let dynamic_tool_call_response_fields = [ "contentItems"; "success" ]

(* DynamicToolCallOutputContentItem: tag="type" camelCase. *)
let dynamic_tool_output_content_variants =
  [
    ("inputText", [ "text" ]); ("inputImage", [ "imageUrl" ]);
    ("inputAudio", [ "audioUrl" ]);
  ]

(* DynamicToolCallResult is untagged with a hand-written
   Deserialize: exactly one of contentItems / structuredContent /
   errorMessage must be present (null counts as present for the
   field tally but decodes to None); errorMessage requires
   success=false.  Unknown extension fields are ignored. *)
type dynamic_tool_result_class =
  | Result_content_items
  | Result_structured_content
  | Result_error
  | Result_rejected of string

let dynamic_tool_result_classify ~success ~content_items
    ~structured_content ~error_message =
  match (content_items, structured_content, error_message) with
  | Some _, None, None -> Result_content_items
  | None, Some _, None -> Result_structured_content
  | None, None, Some _ when not success -> Result_error
  | None, None, Some _ ->
      Result_rejected "a dynamic tool error requires success: false"
  | _ ->
      Result_rejected
        "expected exactly one of contentItems, structuredContent or \
         errorMessage"

let dynamic_tool_result_classify_json json =
  let present key =
    match J.find key json with
    | Some J.Null -> None
    | other -> other
  in
  let success =
    match J.find "success" json with Some (J.Bool b) -> b | _ -> false
  in
  dynamic_tool_result_classify ~success
    ~content_items:(present "contentItems")
    ~structured_content:(present "structuredContent")
    ~error_message:(present "errorMessage")

(* Into core: Error drops the success flag. *)
let dynamic_tool_result_core_fields = function
  | Result_content_items -> [ "contentItems"; "success" ]
  | Result_structured_content -> [ "structuredContent"; "success" ]
  | Result_error -> [ "errorMessage" ]
  | Result_rejected _ -> []

(* ---------- tool request user input ---------- *)
let tool_request_user_input_option_fields = [ "label"; "description" ]

let tool_request_user_input_question_fields =
  [ "id"; "header"; "question"; "isOther"; "isSecret"; "options" ]

(* isOther/isSecret default false when absent. *)
let user_input_question_flag_default = false

let tool_request_user_input_params_fields =
  [
    "threadId"; "turnId"; "itemId"; "questions"; "isBlocking";
    "autoResolutionMs";
  ]

(* Hand-written Deserialize: missing isBlocking defaults true. *)
let user_input_is_blocking_of_wire = function
  | Some b -> b
  | None -> true

let tool_request_user_input_answer_fields = [ "answers" ]
let tool_request_user_input_response_fields = [ "answers" ]
