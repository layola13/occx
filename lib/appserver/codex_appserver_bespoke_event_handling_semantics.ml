(* Completeness deepening round 7 (overall round 6, appserver line):
   behavioral 1:1 transcription of generic-note Partial module
   app-server/src/bespoke_event_handling.rs (openai/codex 52baeae).
   Core EventMsg -> v2 notification / server-request dispatch
   decisions, approval/elicitation/permissions response mapping and
   turn completion assembly; live core thread, watch manager and
   transport channels stay in COVERAGE.md. *)

module J = Codex_json

let transcribed_modules =
  [ ("app-server/src/bespoke_event_handling.rs", 4139) ]

(* ---------- dispatch classification ---------- *)
(* apply_bespoke_event_handling match arms, classified by effect.
   Anything unlisted falls into the catch-all no-op arm. *)
type dispatch =
  | Notify of string (* ServerNotification variant *)
  | Notify_tracked of string (* observe in thread state, then send *)
  | Notify_global of string
  | Server_request of string (* ServerRequestPayload variant *)
  | Deprecated_noop (* fanned out for raw/rollout consumers only *)
  | Noop
  | Special of string

let dispatch_of_event = function
  | "TurnStarted" -> Special "turnStarted"
  | "TurnComplete" -> Special "turnComplete"
  | "TurnAborted" -> Special "turnAborted"
  | "McpStartupUpdate" -> Notify "McpServerStatusUpdated"
  | "EnvironmentConnected" -> Notify "EnvironmentConnected"
  | "EnvironmentDisconnected" -> Notify "EnvironmentDisconnected"
  | "AuthRecoveryStarted" -> Notify "AuthRecoveryStarted"
  | "AuthRecoveryCompleted" -> Notify "AuthRecoveryCompleted"
  | "Warning" -> Notify "Warning"
  | "GuardianWarning" -> Notify "GuardianWarning"
  | "GuardianAssessment" -> Special "guardianAssessment"
  | "ModelReroute" -> Notify "ModelRerouted"
  | "ModelVerification" -> Notify "ModelVerification"
  | "TurnModerationMetadata" -> Notify "TurnModerationMetadata"
  | "SafetyBuffering" -> Notify "ModelSafetyBufferingUpdated"
  | "RealtimeConversationStarted" -> Notify "ThreadRealtimeStarted"
  | "RealtimeConversationSdp" -> Notify "ThreadRealtimeSdp"
  | "RealtimeConversationRealtime" -> Special "realtimePayload"
  | "RealtimeConversationClosed" -> Notify "ThreadRealtimeClosed"
  | "ApplyPatchApprovalRequest" -> Server_request "FileChangeRequestApproval"
  | "ExecApprovalRequest" -> Server_request "CommandExecutionRequestApproval"
  | "NetworkApprovalResolved" -> Special "networkApprovalResolved"
  | "RequestUserInput" -> Server_request "ToolRequestUserInput"
  | "ElicitationRequest" -> Server_request "McpServerElicitationRequest"
  | "RequestPermissions" -> Server_request "PermissionsRequestApproval"
  | "DynamicToolCallRequest" | "DynamicToolCallResponse"
  | "CollabAgentSpawnBegin" | "CollabAgentSpawnEnd"
  | "CollabAgentInteractionBegin" | "CollabAgentInteractionEnd"
  | "CollabWaitingBegin" | "CollabWaitingEnd" | "CollabCloseBegin"
  | "CollabCloseEnd" | "CollabResumeBegin" | "CollabResumeEnd"
  | "SubAgentActivity" | "ExecCommandBegin" | "ExecCommandEnd"
  | "EnteredReviewMode" | "ExitedReviewMode" | "McpToolCallBegin"
  | "McpToolCallEnd" | "ContextCompacted" | "PatchApplyBegin"
  | "PatchApplyEnd" ->
      Deprecated_noop
  | "AgentMessageContentDelta" | "McpToolCallProgress" | "PlanDelta"
  | "ReasoningContentDelta" | "ReasoningRawContentDelta"
  | "AgentReasoningSectionBreak" | "PatchApplyUpdated"
  | "TerminalInteraction" | "ExecCommandOutputDelta" ->
      Notify_tracked "itemEventToServerNotification"
  | "DeprecationNotice" -> Notify "DeprecationNotice"
  | "TokenCount" -> Special "tokenCount"
  | "PermissionReplyError" -> Special "permissionReplyError"
  | "Error" -> Special "error"
  | "StreamError" -> Notify "Error"
  | "ViewImageToolCall" -> Noop
  | "ItemStarted" -> Special "itemStarted"
  | "ItemCompleted" -> Special "itemCompleted"
  | "HookStarted" -> Notify "HookStarted"
  | "HookCompleted" -> Notify "HookCompleted"
  | "PrivateSessionEvent" -> Special "privateSessionEvent"
  | "RawResponseItem" -> Notify "RawResponseItemCompleted"
  | "RawResponseCompleted" -> Notify "RawResponseCompleted"
  | "ThreadGoalUpdated" -> Notify_global "ThreadGoalUpdated"
  | "ThreadRolledBack" | "ThreadQueueChanged" -> Noop
  | "ThreadSettingsApplied" -> Special "threadSettingsApplied"
  | "TurnDiff" -> Notify "TurnDiffUpdated"
  | "PlanUpdate" -> Notify "TurnPlanUpdated"
  | "ShutdownComplete" -> Special "shutdownComplete"
  | _ -> Noop

(* A late terminal event must preserve the newer turn's requests:
   pending server requests abort only when the finishing turn is
   the latest started (or none was recorded). *)
let finishes_latest_turn ~event ~last_started_turn_id ~event_turn_id =
  (event = "TurnComplete" || event = "TurnAborted")
  &&
  match last_started_turn_id with
  | None -> true
  | Some latest -> latest = event_turn_id

(* TurnStarted always aborts pending requests and notes the watch;
   the Turn carries empty items / notLoaded view / inProgress. *)
let turn_started_turn_fields =
  [
    "id"; "clientTurnId"; "rootTurnId"; "items"; "itemsView"; "error";
    "status"; "startedAt"; "completedAt"; "durationMs";
  ]

let turn_started_defaults =
  [ ("items", "[]"); ("itemsView", "notLoaded"); ("status", "inProgress") ]

(* McpStartupUpdate status projection: error/failureReason only on
   Failed; threadId always Some. *)
let mcp_startup_projection = function
  | "Starting" -> Some ("starting", false)
  | "Ready" -> Some ("ready", false)
  | "Failed" -> Some ("failed", true)
  | "Cancelled" -> Some ("cancelled", false)
  | _ -> None

(* Warning threadId is Some; DeprecationNotice has no thread id. *)
let warning_notification_fields = [ "threadId"; "message" ]
let deprecation_notice_fields = [ "summary"; "details" ]

(* ---------- guardian assessment ---------- *)
(* Assessment turn id falls back to the event turn id when empty. *)
let assessment_turn_id ~assessment_turn_id ~event_turn_id =
  if assessment_turn_id = "" then event_turn_id else assessment_turn_id

(* StrictReviewRequired only for an in-progress assessment whose
   review reason is one of the strict reasons. *)
let strict_review_reasons =
  [
    "ElevatedRisk"; "StaleScore"; "IncompatibleCompaction";
    "ScoringFailure"; "AuthorizationChanged";
  ]

let strict_review_required ~status ~review_reason =
  status = "InProgress"
  &&
  match review_reason with
  | Some reason -> List.mem reason strict_review_reasons
  | None -> false

(* Command item completion synthesized from the assessment:
   Denied/Aborted -> declined, TimedOut -> failed, InProgress/
   Approved -> no completion (approval lets the real item run). *)
let guardian_completion_status = function
  | "Denied" | "Aborted" -> Some "declined"
  | "TimedOut" -> Some "failed"
  | "InProgress" | "Approved" -> None
  | _ -> None

(* The pending command item exists only when the guardian-built
   item is a CommandExecution; start is emitted only when the
   assessment starts a command and no in-progress item exists. *)
let guardian_start_decision ~assessment_starts_command ~has_pending_command
    ~already_in_progress =
  assessment_starts_command && has_pending_command
  && not already_in_progress

(* Synthesized command item: source agent, no process/exit/output/
   duration, sandboxType and executorEnvironmentId None. *)
let synthesized_command_item_fields =
  [
    ("sandboxType", "null"); ("executorEnvironmentId", "null");
    ("processId", "null"); ("source", "agent");
    ("aggregatedOutput", "null"); ("exitCode", "null");
    ("durationMs", "null");
  ]

(* complete_command_execution_item is a no-op without a recorded
   in-progress start; completed time defaults to now. *)
let guardian_complete_decision ~in_progress_started_at_ms =
  Option.is_some in_progress_started_at_ms

let completed_at_ms_or_now ~completed_at_ms ~now_ms =
  Option.value completed_at_ms ~default:now_ms

(* now_unix_timestamp_ms: pre-epoch clock yields 0. *)
let now_unix_timestamp_ms ~duration_since_epoch_ms =
  Option.value duration_since_epoch_ms ~default:0

(* ---------- realtime payload ---------- *)
type realtime_dispatch =
  | Realtime_notify of string
  | Realtime_track_session
  | Realtime_noop

let realtime_dispatch ~payload ~history_content =
  match payload with
  | ("HistoryItemStarted" | "HistoryItemCompleted")
    when history_content = Some "TurnInputAccepted"
         || history_content = Some "SessionInputSaved" ->
      Realtime_noop
  | "HistoryItemStarted" -> Realtime_notify "ThreadRealtimeItemStarted"
  | "HistoryTranscriptDelta" ->
      Realtime_notify "ThreadRealtimeItemTranscriptDelta"
  | "HistoryItemCompleted" -> Realtime_notify "ThreadRealtimeItemCompleted"
  | "SessionUpdated" -> Realtime_track_session
  | "InputAudioSpeechStarted" -> Realtime_notify "ThreadRealtimeItemAdded"
  | "InputTranscriptDelta" | "OutputTranscriptDelta" ->
      Realtime_notify "ThreadRealtimeTranscriptDelta"
  | "InputTranscriptDone" | "OutputTranscriptDone" ->
      Realtime_notify "ThreadRealtimeTranscriptDone"
  | "AudioOut" -> Realtime_notify "ThreadRealtimeOutputAudioDelta"
  | "ResponseCreated" | "ResponseDone" | "ConversationItemDone"
  | "NoopRequested" ->
      Realtime_noop
  | "ResponseCancelled" | "ConversationItemAdded" | "HandoffRequested" ->
      Realtime_notify "ThreadRealtimeItemAdded"
  | "Error" -> Realtime_notify "ThreadRealtimeError"
  | _ -> Realtime_noop

let realtime_transcript_role = function
  | "InputTranscriptDelta" | "InputTranscriptDone" -> Some "user"
  | "OutputTranscriptDelta" | "OutputTranscriptDone" -> Some "assistant"
  | _ -> None

let realtime_speech_started_item item_id =
  J.Object
    [
      ("type", J.String "input_audio_buffer.speech_started");
      ("item_id", J.String item_id);
    ]

let realtime_response_cancelled_item response_id =
  J.Object
    [
      ("type", J.String "response.cancelled");
      ("response_id", J.String response_id);
    ]

let realtime_handoff_item ~handoff_id ~item_id ~input_transcript
    ~active_transcript =
  J.Object
    [
      ("type", J.String "handoff_request");
      ("handoff_id", J.String handoff_id);
      ("item_id", J.String item_id);
      ("input_transcript", J.String input_transcript);
      ("active_transcript", J.String active_transcript);
    ]

(* ---------- approval requests ---------- *)
(* Every approval/user-input/elicitation/permissions request first
   notes the watch (permission, or user-input for RequestUserInput)
   and spawns the response handler on response_tasks. *)
let watch_note_of_event = function
  | "ApplyPatchApprovalRequest" | "ExecApprovalRequest"
  | "ElicitationRequest" | "RequestPermissions" ->
      Some "permissionRequested"
  | "RequestUserInput" -> Some "userInputRequested"
  | "TurnStarted" -> Some "turnStarted"
  | "Error" -> Some "systemError"
  | "ShutdownComplete" -> Some "threadShutdown"
  | _ -> None

(* ExecApprovalRequest: an invalid cwd rejects immediately with
   denied("invalid command approval cwd") under approval_id or
   call_id, without sending a server request. *)
let invalid_cwd_denial_reason = "invalid command approval cwd"

let exec_approval_id ~approval_id ~call_id =
  Option.value approval_id ~default:call_id

(* Command actions come from parsed_cmd against the native cwd;
   a non-native cwd falls back to a single Unknown action holding
   the shlex-joined command.  Approval requests retain the exact
   command (only history is redacted). *)
type command_actions_source = Parsed_with_cwd | Unknown_shlex_joined

let command_actions_source ~native_cwd_ok =
  if native_cwd_ok then Parsed_with_cwd else Unknown_shlex_joined

(* A network approval context blanks command/cwd/commandActions on
   the params; the permission guard moves into network_approvals
   keyed by approval_id or call_id instead of the response task. *)
let exec_approval_params_blanked ~has_network_context = has_network_context

let network_approval_key ~approval_id ~call_id =
  exec_approval_id ~approval_id ~call_id

(* NetworkApprovalResolved removes the pending entry and resolves
   the server request, dropping the guard; unknown ids are no-ops.
   ShutdownComplete drains all remaining network approvals the
   same way before noting shutdown. *)
let network_resolved_decision ~pending_present = pending_present

(* RequestUserInput / RequestPermissions: no live reply handle
   (question_reply/permissions_reply None) drops the event before
   any watch note or request. *)
let prompt_request_decision ~has_reply = has_reply

(* ElicitationRequest: turn id falls back to the active turn;
   mcp-tool-approval is detected from form meta approval kind,
   user-verification from the request variant.  A schema parse
   failure resolves the elicitation as Cancel with no content. *)
let elicitation_turn_id ~request_turn_id ~active_turn_id =
  match request_turn_id with
  | Some _ as t -> t
  | None -> active_turn_id

let elicitation_is_mcp_tool_approval ~request_kind ~meta_approval_kind =
  request_kind = "Form" && meta_approval_kind = Some "mcp_tool_call"

let elicitation_is_user_verification request_kind =
  request_kind = "UserVerification"

let elicitation_parse_failure_action = "cancel"

(* RequestPermissions cwd falls back to the config snapshot cwd. *)
let permissions_request_cwd ~request_cwd ~config_cwd =
  Option.value request_cwd ~default:config_cwd

(* ---------- item lifecycle ---------- *)
(* ItemStarted: a CommandExecution start already observed (guardian
   emitted it first) is suppressed; other items always emit.
   A DynamicToolCall start additionally sends the dynamic-tool
   server request with structuredContent support advertised. *)
let item_started_should_emit ~item_kind ~already_in_progress =
  not (item_kind = "CommandExecution" && already_in_progress)

let dynamic_tool_request_of_item_start item_kind =
  if item_kind = "DynamicToolCall" then Some "structuredContent" else None

(* ItemCompleted side effects run before the notification:
   command started_at_ms prefers the observed approval-time start;
   interrupted sub-agent activity and close-agent collab calls
   remove watches for threads the manager no longer has. *)
let completed_started_at_ms ~observed_start ~event_started_at_ms =
  match observed_start with
  | Some _ as t -> t
  | None -> event_started_at_ms

let completed_watch_removal = function
  | ("SubAgentActivity", "Interrupted") -> Some "agentThreadId"
  | ("CollabAgentToolCall", "CloseAgent") -> Some "receiverThreadIds"
  | _ -> None

let remove_watch_decision ~thread_still_loaded = not thread_still_loaded

(* track_and_send_notification observes the full notification in
   thread state first; media omission applies only to the sent
   copy.  The thread-notification wrapper never omits media. *)
let media_omission_applies ~omit_media ~is_sent_copy =
  omit_media && is_sent_copy

(* RawResponseItem / recorded private items clear executed tool
   calls before notifying; media omission follows the feature. *)
let raw_item_clears_executed_tool_calls = true

(* PrivateSessionEvent TurnAborted notifies observers with an
   interrupted TurnCompleted without touching the parent turn. *)
let private_aborted_status = "interrupted"

(* ---------- errors / token count ---------- *)
(* Error always notes system error; a non-turn-affecting error then
   returns without notifying.  StreamError notifies willRetry=true
   and never touches the turn summary.  PermissionReplyError and
   Error notify willRetry=false via handle_error_notification,
   which records last_error only if the turn summary still exists. *)
let error_notification_decision ~affects_turn_status = affects_turn_status
let stream_error_will_retry = true
let handled_error_will_retry = false

let record_last_error_decision ~summary_present = summary_present

(* TokenCount: usage and rate-limit notifications are independent;
   each fires only when its payload is present. *)
let token_count_notifications ~has_info ~has_rate_limits =
  (if has_info then [ "ThreadTokenUsageUpdated" ] else [])
  @ if has_rate_limits then [ "AccountRateLimitsUpdated" ] else []

(* ThreadSettingsApplied: no notification when settings cannot be
   built; send only when the noted settings actually changed. *)
let settings_applied_decision ~has_notification ~changed =
  has_notification && changed

(* ThreadGoalUpdated is a global (all-connection) notification. *)
let goal_updated_scope = "global"

(* ---------- turn completion ---------- *)
(* turn_completed_notification: last agent message becomes the sole
   summary item; without one items are empty / notLoaded. *)
let turn_completed_items_view ~has_last_agent_message =
  if has_last_agent_message then "summary" else "notLoaded"

(* handle_turn_complete: a recorded last_error fails the turn and
   suppresses the last agent message; otherwise completed. *)
let turn_complete_outcome ~has_last_error =
  if has_last_error then ("failed", false) else ("completed", true)

(* Watch note on completion only for the latest turn, carrying the
   failed flag; interruption notes only for the latest turn too.
   Pending interrupts for the event turn are answered first, in
   both paths. *)
let completion_watch_decision ~finishes_latest = finishes_latest

let pending_interrupts_answered ~pending ~event_turn_id =
  List.filter_map
    (fun (turn_id, request_id) ->
      if turn_id = event_turn_id then Some request_id else None)
    pending

(* ---------- client response mapping ---------- *)
(* Shared shape: turn-transition errors abandon the prompt silently
   (the turn moved on); other client errors and closed channels
   fall back per prompt kind. *)
type client_result =
  | Client_ok
  | Client_turn_transition_error
  | Client_other_error
  | Client_channel_closed
  | Client_invalid_payload

(* User input: any failure yields empty answers, except
   turn-transition which returns without replying. *)
let user_input_answers_decision = function
  | Client_ok -> `Answers
  | Client_turn_transition_error -> `Abandon
  | Client_other_error | Client_channel_closed | Client_invalid_payload ->
      `Empty_answers

(* MCP elicitation: invalid payload / other error / closed channel
   decline; turn-transition cancels.  User-verification replies
   take their own conversion path. *)
let elicitation_action_of_result = function
  | Client_ok -> "clientAction"
  | Client_turn_transition_error -> "cancel"
  | Client_other_error | Client_channel_closed | Client_invalid_payload ->
      "decline"

(* Interrupted MCP tool approvals synthesized as Cancel get the
   cancellation-reason meta stamped (preserving other meta);
   successful client replies keep their provenance untouched. *)
let stamp_cancellation_reason ~mcp_tool_approval ~interrupted ~action =
  mcp_tool_approval && interrupted && action = "cancel"

let cancellation_reason_value = "interrupted"

(* Permissions: turn-transition abandons; other failures grant
   nothing, turn-scoped, no strict review.  Strict auto review
   with session scope is rejected to the same empty grant.
   Granted paths that fail localization withdraw the prompt and
   interrupt the turn via invalid_paths. *)
type permissions_decision =
  | Permissions_abandon
  | Permissions_empty_grant
  | Permissions_grant of string * bool (* scope, strict_auto_review *)
  | Permissions_invalid_paths

let permissions_decision_of_result result ~scope ~strict_auto_review
    ~localize_ok =
  match result with
  | Client_turn_transition_error -> Permissions_abandon
  | Client_other_error | Client_channel_closed -> Permissions_empty_grant
  | Client_ok | Client_invalid_payload ->
      let strict = Option.value strict_auto_review ~default:false in
      if strict && scope = "session" then Permissions_empty_grant
      else if not localize_ok then Permissions_invalid_paths
      else Permissions_grant (scope, strict)

(* File-change approval: accept/acceptForSession/decline/cancel map
   to approved/approvedForSession/denied("rejected by user")/abort;
   abort submits CancelPatchApproval, the rest PatchApproval.
   Failures deny with "approval request failed". *)
let file_change_review_decision = function
  | "accept" -> Some "approved"
  | "acceptForSession" -> Some "approvedForSession"
  | "decline" -> Some "denied:rejected by user"
  | "cancel" -> Some "abort"
  | _ -> None

let file_change_op_of_decision = function
  | "abort" -> "CancelPatchApproval"
  | _ -> "PatchApproval"

let file_change_failure_decision = "denied:approval request failed"

(* Command approval: decisions map like the v2 enum inverse;
   decline denies "rejected by user", cancel aborts.  Any response
   failure fails the exec approval instead of submitting, with a
   per-cause log message. *)
let command_review_decision = function
  | "accept" -> Some "approved"
  | "acceptForSession" -> Some "approvedForSession"
  | "acceptWithExecpolicyAmendment" -> Some "approvedExecpolicyAmendment"
  | "applyNetworkPolicyAmendment" -> Some "networkPolicyAmendment"
  | "decline" -> Some "denied:rejected by user"
  | "cancel" -> Some "abort"
  | _ -> None

let command_approval_failure_message = function
  | Client_invalid_payload -> Some "invalid approval response"
  | Client_other_error -> Some "client approval request failed"
  | Client_channel_closed -> Some "approval response channel closed"
  | Client_ok | Client_turn_transition_error -> None

(* Network approvals: the response task does not resolve the
   server request (core resolves in event order); a closed channel
   with the approval already gone returns silently.  Non-network
   approvals resolve and drop the guard first. *)
let command_response_resolves_request ~is_network = not is_network

let network_closed_channel_abandon ~channel_closed ~still_pending =
  channel_closed && not still_pending

(* finish_prompt (thread_state.rs) races the reply-closed
   (withdrawn) future against the receiver with biased select:
   withdrawal wins ties, withdraws the prompt replay and abandons;
   either way the server request is resolved on the listener and
   the watch guard dropped. *)
let finish_prompt_decision ~withdrawn = not withdrawn
