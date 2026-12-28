(* Bespoke event / outgoing message / remote-control websocket
   runtime bodies (T8 appserver): the precision bodies behind
   bespoke_event_handling.rs (event-to-notification routing,
   turn completion, approval/elicitation/permission response
   mapping), outgoing_message.rs (request contexts and
   cancellation scopes, callback registry and human-approval /
   verification ownership, replay, notification routing), and
   remote_control/websocket.rs runtime semantics (bounded
   outbound buffer ack algebra, client chunk observation,
   status publishing, reconnect backoff, connect request
   headers and HTTP outcome handling, writer/reader loops).
   Transcribed as executable pure folds / decision functions /
   ordered plans: nothing sends a notification, opens a
   websocket, or runs a login/dialogue flow (12h hard rule to
   2026-12-24 07:36 CST); live execution and differential
   execution stay deferred past the hard rule.  All 1:1 first,
   masking later (user rule): upstream constants and wordings
   in scope are copied verbatim; the authorization header is
   registered by name and scheme only, no credential value is
   materialised.

   Upstream (openai/codex 52baeae):
   - Bespoke_*   app-server/src/bespoke_event_handling.rs
                 (4,139 lines, tests from 2,186)
   - Outgoing_*  app-server/src/outgoing_message.rs
                 (2,087 lines, tests from 1,271)
   - Remote_*    app-server-transport/src/transport/
                 remote_control/websocket.rs (3,722 lines,
                 tests from 1,992) + segment.rs constants
   - Upstream_test_bodies  the three test bodies above
   - Differential_scan / Precision / Filename_scan

   Reuse (iron rule, CONTRACT section 6, copy-style only):
   Codex_json/Codex_rpc (ococ json/mcp framing ancestry);
   Codex_appserver_thread_daemon_remote string helpers.
   ococ has no bespoke/outgoing/remote-control runtime, so
   those bodies are new writes over the reused shapes. *)

module J = Codex_json
module R = Codex_rpc
module H = Codex_appserver_thread_daemon_remote

let contains_sub = H.contains_sub

(* ---------------------------------------------------------------- *)
(* Bespoke_event_routing: apply_bespoke_event_handling match arms.   *)
(* ---------------------------------------------------------------- *)

module Bespoke_event_routing = struct
  (* TurnComplete/TurnAborted are finishes_latest_turn: pending
     interrupts for that turn are answered and latest-turn
     bookkeeping settles before/around the arm body. *)
  let finishes_latest_turn = [ "TurnComplete"; "TurnAborted" ]

  (* Event -> server notification, in match order.  Arms with
     no notification are state-only (listed separately). *)
  let event_notification_table =
    [ ("TurnStarted", "TurnStarted");
      ("TurnComplete", "TurnCompleted");
      ("TurnAborted", "TurnCompleted:Interrupted");
      ("McpStartupUpdate", "McpServerStatusUpdated");
      ("EnvironmentConnected", "EnvironmentConnected");
      ("EnvironmentDisconnected", "EnvironmentDisconnected");
      ("AuthRecoveryStarted", "AuthRecoveryStarted");
      ("AuthRecoveryCompleted", "AuthRecoveryCompleted");
      ("Warning", "Warning");
      ("GuardianWarning", "GuardianWarning");
      ("GuardianAssessment", "StrictReviewRequired+ItemStarted/Completed");
      ("ModelReroute", "ModelRerouted");
      ("ModelVerification", "ModelVerification");
      ("TurnModerationMetadata", "TurnModerationMetadata");
      ("SafetyBuffering", "SafetyBuffering");
      ("RealtimeConversationStarted", "ThreadRealtimeStarted");
      ("RealtimeConversationSdp", "ThreadRealtimeSdp");
      ("RealtimeConversationRealtime", "ThreadRealtimeItemAdded");
      ("RealtimeConversationClosed", "ThreadRealtimeClosed");
      ("ApplyPatchApprovalRequest", "FileChangeRequestApproval:request");
      ("ExecApprovalRequest", "CommandExecutionRequestApproval:request");
      ("RequestUserInput", "ToolRequestUserInput:request");
      ("ElicitationRequest", "McpServerElicitationRequest:request");
      ("RequestPermissions", "PermissionsRequestApproval:request");
      ("DynamicToolCallRequest", "DynamicToolCall:request");
      ("SubAgentActivity", "ItemStarted/Completed");
      ("EnteredReviewMode", "ItemStarted:EnteredReviewMode");
      ("ExitedReviewMode", "ItemCompleted:ExitedReviewMode");
      ("AgentMessageContentDelta", "AgentMessageDelta");
      ("McpToolCallProgress", "McpToolCallProgress");
      ("PlanDelta", "PlanDelta");
      ("ReasoningContentDelta", "ReasoningSummaryTextDelta");
      ("ReasoningRawContentDelta", "ReasoningTextDelta");
      ("AgentReasoningSectionBreak", "ReasoningSummaryPartAdded");
      ("ContextCompacted", "ContextCompacted");
      ("DeprecationNotice", "DeprecationNotice");
      ("TokenCount", "ThreadTokenUsageUpdated+AccountRateLimitsUpdated");
      ("Error", "Error:will_retry=false");
      ("StreamError", "Error:will_retry=true");
      ("ItemStarted", "ItemStarted");
      ("ItemCompleted", "ItemCompleted");
      ("PatchApplyUpdated", "FileChangePatchUpdated");
      ("TerminalInteraction", "TerminalInteraction");
      ("HookStarted", "HookStarted");
      ("HookCompleted", "HookCompleted");
      ("ThreadGoalUpdated", "ThreadGoalUpdated");
      ("ThreadRolledBack", "ThreadRolledBack");
      ("ThreadQueueChanged", "ThreadQueueChanged");
      ("ThreadSettingsApplied", "ThreadSettingsApplied");
      ("TurnDiff", "TurnDiffUpdated");
      ("PlanUpdate", "TurnPlanUpdated") ]

  (* State-only / swallowed arms: collab spawn/interaction/
     waiting/close/resume begin+end, exec and mcp tool call
     begin/end (canonical items cover them), dynamic tool
     response, network approval resolved bookkeeping, patch
     apply begin/end and exec output deltas (item deltas cover
     them), view-image, private session, raw response items,
     permission reply error, shutdown complete. *)
  let state_only_events =
    [ "CollabAgentSpawnBegin"; "CollabAgentSpawnEnd";
      "CollabAgentInteractionBegin"; "CollabAgentInteractionEnd";
      "CollabWaitingBegin"; "CollabWaitingEnd"; "CollabCloseBegin";
      "CollabCloseEnd"; "CollabResumeBegin"; "CollabResumeEnd";
      "ExecCommandBegin"; "ExecCommandEnd"; "McpToolCallBegin";
      "McpToolCallEnd"; "DynamicToolCallResponse";
      "NetworkApprovalResolved"; "PatchApplyBegin"; "PatchApplyEnd";
      "ExecCommandOutputDelta"; "ViewImageToolCall";
      "PrivateSessionEvent"; "RawResponseItem";
      "RawResponseCompleted"; "PermissionReplyError";
      "ShutdownComplete" ]

  (* McpStartupUpdate status mapping: Starting/Ready carry no
     error; Failed carries error + failure_reason; Cancelled
     is its own status with no error. *)
  let mcp_startup_status_map =
    [ ("Starting", "starting"); ("Ready", "ready");
      ("Failed", "failed:error+reason"); ("Cancelled", "cancelled") ]

  (* GuardianAssessment: an empty assessment turn_id falls
     back to the event turn id; InProgress with a command item
     starts the command execution item and may emit
     StrictReviewRequired; completion status exists only for
     Aborted/TimedOut (and denied-style endings) -- Approved
     completes silently with no completion status. *)
  let guardian_turn_id ~assessment_turn_id ~event_turn_id =
    if assessment_turn_id = "" then event_turn_id
    else assessment_turn_id

  let guardian_completion_status = function
    | "Aborted" -> Some "aborted"
    | "TimedOut" -> Some "timed_out"
    | "Approved" -> None
    | "InProgress" -> None
    | _ -> None

  (* track_and_send: the notification is recorded in thread
     state (for replay to late subscribers) and then sent to
     the thread's connections; global notifications skip the
     thread-state record. *)
  let track_and_send_order =
    [ "record_in_thread_state"; "send_to_thread_connections" ]

  (* handle_turn_diff / handle_turn_plan_update are thin:
     wrap and send, no state mutation. *)
  let thin_handlers =
    [ ("TurnDiff", "TurnDiffUpdated"); ("PlanUpdate", "TurnPlanUpdated") ]
end

(* ---------------------------------------------------------------- *)
(* Bespoke_turn_completion: complete/interrupted/token/error.        *)
(* ---------------------------------------------------------------- *)

module Bespoke_turn_completion = struct
  (* turn_completed_notification: a present last agent message
     becomes the single summary item; absent means no items
     and NotLoaded view. *)
  let completion_items = function
    | Some _ -> ([ "last_agent_message" ], "Summary")
    | None -> ([], "NotLoaded")

  let completion_metadata_fields =
    [ "status"; "client_turn_id"; "root_turn_id"; "error";
      "last_agent_message"; "started_at"; "completed_at";
      "duration_ms" ]

  (* handle_turn_complete: the summary is TAKEN (removed) from
     thread state; a recorded last_error makes the turn Failed
     with that error and NO last agent message, even if one
     was recorded.  Otherwise Completed with the message. *)
  let complete_outcome ~has_last_error ~has_last_agent_message =
    if has_last_error then ("Failed", true, false)
    else ("Completed", false, has_last_agent_message)

  (* handle_turn_interrupted: always Interrupted, error from
     the abort event (converted), last agent message always
     None, started_at still from the taken summary. *)
  let interrupted_outcome = ("Interrupted", "abort_error", false)

  (* respond_to_pending_interrupts: only pending interrupts
     for THIS turn are extracted (others stay), each answered
     with the empty TurnInterruptResponse in extraction order. *)
  let pending_interrupt_filter ~pending ~event_turn_id =
    List.filter (fun (turn_id, _) -> turn_id = event_turn_id) pending

  (* handle_token_count_event: usage and rate limits are
     independent options -- usage first, then rate limits;
     either may be absent without affecting the other. *)
  let token_count_order =
    [ "ThreadTokenUsageUpdated:if_info";
      "AccountRateLimitsUpdated:if_rate_limits" ]

  (* handle_error records last_error only if the turn summary
     still exists (a completed turn's late error is dropped);
     handle_error_notification records first, then sends the
     Error notification with will_retry=false.  StreamError
     sends will_retry=true and does not record. *)
  let error_notification ~stream =
    [ ("will_retry", if stream then "true" else "false");
      ("records_last_error", if stream then "false" else "true") ]

  (* Canonical item-completed side effects: a completed
     command execution and an interrupted sub-agent activity
     clean up watches; a completed CloseAgent collab call
     removes the missing-thread watch; everything else none. *)
  let canonical_side_effects =
    [ ("CommandExecution", "command_cleanup");
      ("SubAgentActivity:Interrupted", "remove_missing_thread_watch");
      ("CollabAgentToolCall:CloseAgent", "remove_missing_thread_watch") ]

  (* Command execution item start/complete emit ItemStarted /
     ItemCompleted exactly once: a second start for the same
     item, or completing an already-completed item, emits
     nothing; completing a pending (never started) command
     emits the declined completion once. *)
  let command_item_emission ~already_started ~already_completed =
    if already_completed then `Emit_nothing
    else if already_started then `Emit_completed_once
    else `Emit_started_or_declined_once
end

(* ---------------------------------------------------------------- *)
(* Bespoke_approval_responses: client reply -> core decision.        *)
(* ---------------------------------------------------------------- *)

module Bespoke_approval_responses = struct
  (* Shared reply taxonomy for every prompt: Ok(Ok(value)) is
     the client result; Ok(Err(turn-transition)) returns
     silently (the turn moved on; no decision is submitted);
     Ok(Err(other)) logs the rejection; Err(recv) logs the
     closed channel.  finish_prompt returning None (prompt
     already finished/withdrawn) returns before any mapping. *)
  let reply_taxonomy =
    [ "Ok(Ok(value)):map"; "Ok(Err(turn_transition)):silent_return";
      "Ok(Err(other)):log_and_fallback"; "Err(recv):log_and_fallback" ]

  (* User input: deserialize failure and client rejection both
     fall back to EMPTY answers (the turn continues), never to
     an abort; only turn-transition returns silently. *)
  let user_input_fallback = "empty_answers"

  let user_input_logs =
    [ "failed to deserialize ToolRequestUserInputResponse";
      "client rejected user input request";
      "request failed: {err:?}";
      "failed to submit UserInputAnswer: {err}" ]

  (* MCP elicitation: meta defaults to an empty object when
     absent or non-object; turn-transition maps to a Cancel
     elicitation response instead of returning silently. *)
  let elicitation_meta_default = "empty_object"
  let elicitation_transition_outcome = "Cancel"

  let elicitation_logs =
    [ "failed to deserialize McpServerElicitationRequestResponse: {err}";
      "request failed with client error: {err:?}";
      "request failed: {err:?}";
      "failed to submit ResolveElicitation: {err}" ]

  (* Permissions: turn-transition is IGNORED (Ok(None), no
     submission); strict auto review is only supported for
     turn-scoped grants -- session-scoped strict auto review
     is rejected with that exact log line; network and
     filesystem grants deserialize together; a path
     localization failure interrupts the turn. *)
  let permissions_transition_outcome = "ignored_none"

  let strict_auto_review_rule =
    "strict auto review is only supported for turn-scoped permission grants"

  let permissions_logs =
    [ "client rejected permission request"; "request failed: {err:?}";
      "failed to deserialize PermissionsRequestApprovalResponse";
      "failed to localize granted filesystem paths: {err}";
      "failed to interrupt turn after invalid permission paths: {err}";
      "failed to submit RequestPermissionsResponse: {err}" ]

  (* File change approval mapping, verbatim: Decline denies
     with "rejected by user"; Cancel aborts; every failure
     mode denies with "approval request failed" (never
     approves).  Abort submits Op::CancelPatchApproval, every
     other decision Op::PatchApproval. *)
  let file_change_decision_map =
    [ ("Accept", "Approved"); ("AcceptForSession", "ApprovedForSession");
      ("Decline", "denied:rejected by user"); ("Cancel", "Abort");
      ("deserialize_error", "denied:approval request failed");
      ("client_error", "denied:approval request failed");
      ("channel_closed", "denied:approval request failed") ]

  let file_change_op = function
    | "Abort" -> "CancelPatchApproval"
    | _ -> "PatchApproval"

  (* Command execution approval: Accept/AcceptForSession map
     as above; accept-with-execpolicy-amendment and network
     policy amendment carry their amendments through; Decline
     denies "rejected by user"; Cancel aborts.  Client error
     is "client approval request failed", closed channel is
     "approval response channel closed"; both log and deny. *)
  let command_decision_map =
    [ ("Accept", "Approved"); ("AcceptForSession", "ApprovedForSession");
      ("AcceptWithExecpolicyAmendment", "ApprovedExecpolicyAmendment");
      ("ApplyNetworkPolicyAmendment", "NetworkPolicyAmendment");
      ("Decline", "denied:rejected by user"); ("Cancel", "Abort");
      ("client_error", "client approval request failed");
      ("channel_closed", "approval response channel closed") ]

  let submit_logs =
    [ "failed to submit PatchApproval: {err}";
      "failed to submit ExecApproval: {err}" ]

  (* now_unix_timestamp_ms is i64 here (outgoing uses u64);
     pre-epoch clocks saturate rather than wrap. *)
  let timestamp_type = "i64"
end

(* ---------------------------------------------------------------- *)
(* Outgoing_request_context: contexts, scopes, gauges.               *)
(* ---------------------------------------------------------------- *)

module Outgoing_request_context = struct
  let gauges =
    [ ("IN_FLIGHT_REQUESTS", "app.requests.in_flight");
      ("PENDING_SERVER_REQUESTS", "app.server_requests.pending") ]

  (* Cancellation scope is decided by method name at context
     creation, exactly: four userVerification methods, thread/
     sample, thread/search, thread/search/stream; everything
     else Unavailable (its token can never be cancelled by a
     cancel request). *)
  let cancellation_scope = function
    | "userVerification/status" | "userVerification/enroll"
    | "userVerification/delete" | "userVerification/verify" ->
        "UserVerification"
    | "thread/sample" -> "ThreadSample"
    | "thread/search" -> "ThreadSearch"
    | "thread/search/stream" -> "ThreadSearchStream"
    | _ -> "Unavailable"

  (* is_process_request: the four process methods route their
     replies through the process reply sender. *)
  let process_methods =
    [ "process/spawn"; "process/writeStdin"; "process/resizePty";
      "process/kill" ]

  let is_process_request method_name =
    List.mem method_name process_methods

  (* request_trace prefers the live span context, falling back
     to the parent trace captured at ingress. *)
  let trace_preference = [ "span_w3c_trace_context"; "parent_trace" ]
  let turn_id_span_field = "turn.id"

  (* register_request_context replaces an unresolved context
     with the same id and warns; the replaced context's gauge
     guard drops. *)
  let register_replace_warn = "replaced unresolved request context"

  (* Cancel entry points check scope equality before
     cancelling: a cancel for a reused id whose current
     context has a different scope does nothing.  Search
     targets are captured as tokens at ingress for the same
     reason. *)
  let cancel_scope_gate ~context_scope ~wanted_scope =
    context_scope = wanted_scope

  (* connection_closed on outgoing: stop replays, drop human
     approval membership, disconnect verification, then retain
     only other connections' contexts -- cancelling search/
     stream-search tokens of the closing connection, but not
     user-verification or sample tokens. *)
  let close_cancels_scope = function
    | "ThreadSearch" | "ThreadSearchStream" -> true
    | _ -> false

  (* Server request ids are AtomicI64 starting at 0, fetch_add
     Relaxed: first id is Integer(0). *)
  let first_server_request_id = 0
  let request_id_counter = "AtomicI64:fetch_add(1,Relaxed)"
end

(* ---------------------------------------------------------------- *)
(* Outgoing_callback_registry: send/replay/notify/cancel algebra.    *)
(* ---------------------------------------------------------------- *)

module Outgoing_callback_registry = struct
  (* requires_human_approval: only CommandExecutionRequest-
     Approval with kind HumanCommand.  Such requests go only
     to eligible human-approval connections intersected with
     the requested set (broadcast becomes the eligible set);
     an empty intersection returns the id and receiver WITHOUT
     registering a callback or sending anything. *)
  let requires_human_approval ~request_kind ~approval_kind =
    request_kind = "CommandExecutionRequestApproval"
    && approval_kind = "HumanCommand"

  let human_approval_empty_outcome = "return_id_and_receiver_unregistered"

  (* User-verification elicitation: exactly one owner, the
     first eligible connection in the requested list; no owner
     or an auth revision/identity change during setup returns
     unregistered; after registering, eligibility and auth are
     rechecked and the callback is removed on failure.  The
     request is then sent to the owner only. *)
  let verification_owner_plan =
    [ "first_eligible_connection"; "auth_change_aborts";
      "register_callback"; "recheck_eligibility_and_auth";
      "send_to_owner_only" ]

  (* Callback registration precedes sending; a send failure
     removes the callback and warns.  Targeted sends stop at
     the first failed connection (later connections do not
     receive it) and track analytics per successful send;
     broadcast tracks none here. *)
  let send_failure_warn =
    "failed to send request {id:?} to client: {err:?}"

  let targeted_send_stops_at_first_failure = true

  (* Replay: per connection, one at a time under the replay
     turn semaphore (disconnect wins biased select); wait for
     the previous write receipt before reserving the next;
     human-approval requests skip ineligible connections
     (continue, not return); a vanished callback skips; the
     recipient set gains the connection for approval requests;
     the pending receipt is stored on the connection, not the
     task, so a replacement listener cannot bypass a queued
     write.  A dropped receipt still counts as left-the-queue:
     only logical disconnect ends replay. *)
  let replay_order =
    [ "acquire_turn_biased_disconnect"; "wait_pending_receipt";
      "reserve_sender_biased_disconnect";
      "human_approval_eligibility_skip";
      "callback_still_present_skip"; "send_with_write_receipt";
      "store_pending_on_connection"; "wait_pending_receipt" ]

  (* notify_client_response: unknown id warns "could not find
     callback"; verification-owned responses skip analytics
     decoding; PermissionsRequestApproval responses are not
     tracked as server responses; a dropped receiver warns. *)
  let notify_logs =
    [ "could not find callback for {id:?}";
      "could not notify callback for {id:?}: receiver dropped";
      "client responded with error for {id:?}" ]

  let analytics_exclusions =
    [ "verification_owned_response"; "PermissionsRequestApproval" ]

  (* take_connection_callback gates: human-approval requests
     answer only from a recorded recipient that is still
     human-approval eligible (else None, callback KEPT);
     verification requests answer only from the owner, and an
     identity/revision mismatch REMOVES the callback and
     returns None. *)
  let callback_gate ~human_approval ~recipient ~eligible ~owner_match
      ~auth_match =
    if human_approval && not (eligible && recipient) then
      `Keep_callback_none
    else if not owner_match then `Keep_callback_none
    else if not auth_match then `Remove_callback_none
    else `Take_callback

  (* pending_requests_for_thread excludes verification-owned
     requests and sorts by request id.  cancel_requests_for_
     thread and cancel_all_requests drain first, then track
     aborted and optionally send the error per entry; a
     dropped receiver warns per entry. *)
  let pending_for_thread_rules =
    [ "thread_id_matches"; "verification_owner_none";
      "sort_by_request_id" ]

  let cancel_all_order =
    [ "drain_callbacks"; "track_aborted_each";
      "send_error_if_present_each" ]

  (* Thread-scoped sender: notifications track analytics even
     when the connection list is empty (then return);
     withdraw_prompt takes the callback and tracks aborted
     (a racing reply may already have taken it; the reducer
     closes a review once); resolve_server_request cancels
     then sends ServerRequestResolved; abort_pending sends the
     turn-transition internal error with reason data. *)
  let abort_pending_error =
    "client request resolved because the turn state was changed"

  let thread_scoped_rules =
    [ "track_notification_before_empty_check";
      "withdraw_takes_callback_then_tracks_aborted";
      "resolve_cancels_then_notifies_resolved";
      "global_notification_bypasses_thread_scope" ]
end

(* ---------------------------------------------------------------- *)
(* Outgoing_notification_routing: responses/errors/notifications.    *)
(* ---------------------------------------------------------------- *)

module Outgoing_notification_routing = struct
  (* send_response_as_checked reserves sender capacity BEFORE
     taking the request context and running the check, so the
     checked reply cannot be overtaken; check failure sends
     the error instead of the response, same id. *)
  let checked_response_order =
    [ "reserve_sender"; "take_request_context"; "run_check";
      "track_response_if_ok"; "send_response_or_error" ]

  (* Plain response: analytics first (with thread originator
     when given), then take context, then send.  Error: take
     context, then send.  Both route process requests through
     the process reply sender and await the write receipt only
     when that sender is a different channel -- the spawn
     reply must reach the embedder before collectors publish. *)
  let response_order =
    [ "track_analytics"; "take_request_context";
      "send_to_connection"; "await_write_if_process_channel" ]

  let send_failure_warn_kind =
    "failed to send {message_kind} to client: {err:?}"

  (* Broadcast notifications: ThreadArchived/ThreadClosed/
     ThreadUnarchived track analytics on the broadcast path;
     targeted sends do not.  Empty connection list means
     broadcast.  McpToolCallProgress is optional: try-send per
     connection, leaving room for required messages. *)
  let broadcast_tracked_notifications =
    [ "ThreadArchived"; "ThreadClosed"; "ThreadUnarchived" ]

  let optional_progress_notification = "McpToolCallProgress"

  (* try_send_optional: reserve failure warns only for
     broadcast targets; a targeted send additionally refuses
     when sender capacity is 0 after reserving (keeps one slot
     free).  Returns whether it queued. *)
  let try_send_plan ~target_broadcast ~reserve_ok ~capacity =
    if not reserve_ok then (false, target_broadcast)
    else if (not target_broadcast) && capacity = 0 then (false, false)
    else (true, false)

  (* Targeted notification sends reuse ONE timestamped
     envelope for every connection (same emitted_at_ms);
     send_and_wait reports whether the write receipt arrived,
     false on send failure. *)
  let timestamped_envelope_fields = [ "notification"; "emitted_at_ms" ]
  let shared_timestamp_across_connections = true

  (* now_unix_timestamp_ms (u64): pre-epoch or overflow both
     saturate to 0 via unwrap_or_default. *)
  let timestamp_saturation = "unwrap_or_default_zero"
end

(* ---------------------------------------------------------------- *)
(* Remote_websocket_constants: timing/header constants verbatim.     *)
(* ---------------------------------------------------------------- *)

module Remote_websocket_constants = struct
  let subscribe_cursor_header = "x-codex-subscribe-cursor"
  let ping_interval_secs = 10
  let pong_timeout_secs = 60

  (* Active idle timeout is three ping intervals of complete
     silence: 30s, derived by saturating_mul, not a literal. *)
  let active_idle_timeout_secs = ping_interval_secs * 3
  let account_id_retry_interval_secs = 1
  let reconnect_backoff_initial_secs = 5
  let reconnect_backoff_reset_after_secs = 60
  let reconnect_backoff_cap_secs = 30
  let websocket_connect_timeout_secs = 30
  let connection_shutdown_timeout_secs = 5
  let idle_sweep_interval_secs = 30
  let segment_max_bytes = 150 * 1024
  let protocol_version = "3"
  let installation_id_header = "x-codex-installation-id"
  let host_device_kind_header = "x-codex-host-device-kind"
  let not_found_detail = "Remote app server not found"

  let connect_outcome_variants = [ "Connected"; "Disabled"; "Shutdown" ]

  let connection_end_reasons =
    [ "AuthOwnerChanged"; "Shutdown"; "Disabled";
      "EnabledWatchClosed"; "ConnectionWorkerStopped" ]

  let websocket_fields =
    [ "remote_control_url"; "installation_id"; "server_name";
      "remote_control_target"; "state_db"; "auth_manager";
      "status_publisher"; "shutdown_token"; "reconnect_attempt";
      "auth_recovery"; "auth_change_rx"; "current_enrollment";
      "pairing_persistence_key"; "client_tracker"; "state";
      "server_event_rx"; "used_rx"; "desired_state_tx";
      "desired_state_rx"; "persistence" ]

  let state_fields =
    [ "outbound_buffer"; "subscribe_cursor";
      "next_seq_id_by_stream";
      "last_completed_client_chunk_seq_id_by_stream";
      "client_segment_reassembler" ]
end

(* ---------------------------------------------------------------- *)
(* Bounded_outbound_buffer: insert/ack cursor algebra.               *)
(* ---------------------------------------------------------------- *)

module Bounded_outbound_buffer = struct
  (* Per (client, stream) FIFO queues plus a watch counter of
     total buffered envelopes.  Insert appends and increments;
     ack retains envelopes whose (seq_id, segment_id or 0)
     cursor is GREATER than the acked (seq_id, segment_id or
     MAX) cursor, decrementing per removed envelope; an
     emptied stream entry is removed from the map.  A
     segmentless ack therefore acks the whole seq, while a
     segmented ack acks up to that segment of that seq.
     Acking an unknown stream is a no-op. *)
  type envelope = { seq_id : int; segment_id : int option }

  let envelope_cursor envelope =
    (envelope.seq_id, match envelope.segment_id with
      | Some segment -> segment
      | None -> 0)

  let ack_cursor ~acked_seq_id ~acked_segment_id =
    ( acked_seq_id,
      match acked_segment_id with Some segment -> segment | None -> max_int )

  let ack_retain ~acked_seq_id ~acked_segment_id envelopes =
    let acked = ack_cursor ~acked_seq_id ~acked_segment_id in
    List.filter
      (fun envelope -> envelope_cursor envelope > acked)
      envelopes

  let ack_removed_count ~acked_seq_id ~acked_segment_id envelopes =
    List.length envelopes
    - List.length (ack_retain ~acked_seq_id ~acked_segment_id envelopes)

  (* server_envelopes iterates map values flat: stream order
     is hash order, FIFO only within a stream -- replay after
     reconnect does not promise cross-stream ordering. *)
  let iteration_order = "hash_map_values_flat_fifo_within_stream"
end

(* ---------------------------------------------------------------- *)
(* Websocket_client_state: observe/record/invalidate semantics.      *)
(* ---------------------------------------------------------------- *)

module Websocket_client_state = struct
  (* client_message_key exists only for ClientMessageChunk
     events WITH a seq_id: ((client, stream option), seq).
     Every other event bypasses dedup and oversized checks. *)
  let message_key ~event_kind ~has_seq_id =
    event_kind = "ClientMessageChunk" && has_seq_id

  (* observe order: completed-chunk replay drop (last
     completed >= seq) first; reassembler should_ignore for
     stale/duplicate chunks second; oversized wire frame
     (> segment max) third -- warn, invalidate that stream's
     assembly, drop; otherwise the reassembler observes.
     Oversized STALE or DUPLICATE chunks are caught by the
     first two checks and do not invalidate the newer/current
     assembly. *)
  let observe_order =
    [ "completed_replay_drop"; "reassembler_should_ignore_drop";
      "oversized_invalidate_and_drop"; "reassembler_observe" ]

  let oversized_warn =
    "dropping oversized segmented remote-control client envelope"

  let observe_decision ~completed_replay ~should_ignore ~oversized =
    if completed_replay then `Dropped_replay
    else if should_ignore then `Dropped_ignored
    else if oversized then `Dropped_oversized_invalidate_stream
    else `Observe

  (* record_client_message_delivery: cursor updates the
     subscribe cursor whenever present (any event kind); the
     completed-chunk cursor records only for chunk keys; Ack
     events with seq and stream ack the outbound buffer.
     Recording happens on delivery, so a chunk dropped before
     completion may be replayed and accepted. *)
  let record_rules =
    [ "cursor_updates_subscribe_cursor";
      "chunk_key_records_completed_seq";
      "ack_event_acks_outbound_buffer" ]

  (* Invalidation: stream invalidation removes only that
     (client, Some stream) completed cursor; client
     invalidation retains other clients' cursors. *)
  let invalidate_stream_key = "(client, Some(stream))"
  let invalidate_client_rule = "retain_other_clients"
end

(* ---------------------------------------------------------------- *)
(* Remote_status_publisher: publish-if-changed semantics.            *)
(* ---------------------------------------------------------------- *)

module Remote_status_publisher = struct
  (* publish_status replaces only the connection status,
     keeping server name/installation/environment; an
     unchanged status publishes nothing and logs nothing.
     publish_environment_id is refused while Disabled, keeps
     the current status, and likewise suppresses no-ops. *)
  let publish_status_plan ~changed =
    if changed then `Publish_and_log else `Suppress

  let publish_environment_plan ~disabled ~changed =
    if disabled then `Refuse_while_disabled
    else if changed then `Publish_and_log
    else `Suppress

  let status_fields =
    [ "status"; "server_name"; "installation_id"; "environment_id" ]

  let status_log_messages =
    [ "remote control websocket status changed";
      "remote control websocket environment changed" ]

  (* Connect loop status transitions: Connecting at attempt
     start; Connected on success; Errored on invalid URL and
     on connect failure (before backoff); Disabled when the
     desired state turns off mid-connection. *)
  let status_transitions =
    [ ("attempt_start", "Connecting"); ("connect_ok", "Connected");
      ("invalid_url", "Errored"); ("connect_failed", "Errored");
      ("desired_disabled", "Disabled") ]

  let invalid_url_warn =
    "remote control is enabled but the URL is invalid: {err}"
end

(* ---------------------------------------------------------------- *)
(* Remote_reconnect_backoff: next_reconnect_delay algebra.           *)
(* ---------------------------------------------------------------- *)

module Remote_reconnect_backoff = struct
  (* A newly attached controller resets the attempt counter
     once (retried_with_controller latch): the first delay
     with a controller after none restarts from attempt 0.
     With a controller, four extra attempts stay at the
     initial delay (five initial attempts total) before the
     exponent grows; without, exponent = attempt.  Backoff =
     min(5s * 2^exponent, 30s), attempt increments saturating,
     jitter multiplies by uniform [0.5, 1.0] -- including at
     the cap, so capped delays land in [15s, 30s]. *)
  let extra_attempts_with_controller = 4
  let jitter_low = 0.5
  let jitter_high = 1.0

  let exponent ~attempt ~has_controller =
    let extra = if has_controller then extra_attempts_with_controller else 0 in
    max 0 (attempt - extra)

  let backoff_secs ~attempt ~has_controller =
    let exp = exponent ~attempt ~has_controller in
    let scaled =
      Remote_websocket_constants.reconnect_backoff_initial_secs
      * (1 lsl min exp 20)
    in
    min Remote_websocket_constants.reconnect_backoff_cap_secs scaled

  let reset_attempt ~has_controller ~retried_with_controller =
    has_controller && not retried_with_controller

  (* wait_for_auth_change sleeps the server retry delay FIRST
     when present, then waits for the auth change: a queued
     auth change cannot shorten the server-mandated delay.
     In the connect loop, auth changes may shorten LOCAL
     backoff only after that server deadline; the sleep is
     max(server delay, local delay) in effect via
     reconnect_delay = server.or(local) selection upstream. *)
  let auth_change_wait_order =
    [ "sleep_server_retry_delay_if_present"; "wait_auth_changed" ]

  (* Preference resolution retry: shutdown ends it (false), a
     desired-state change ends it (changed.is_ok), otherwise
     the 1s account-id interval elapses and resolution
     retries (true). *)
  let preference_retry_outcomes =
    [ ("shutdown", false); ("desired_state_changed", true);
      ("interval_elapsed", true) ]

  let preference_retry_warn =
    "failed to resolve persisted remote control preference; retrying"
end

(* ---------------------------------------------------------------- *)
(* Remote_connect_request: headers + connect outcome handling.       *)
(* ---------------------------------------------------------------- *)

module Remote_connect_request = struct
  (* Header order in build_remote_control_websocket_request:
     server id, base64 server name, protocol version,
     authorization bearer, installation id, host device kind
     (only when known), subscribe cursor (only when present).
     Any invalid header value is InvalidInput naming the
     header; an invalid URL is InvalidInput naming the URL;
     a missing server token is Other "missing remote control
     server token" and is detected while building the
     authorization header, after the first three headers. *)
  let header_order =
    [ "x-codex-server-id"; "x-codex-name:base64";
      "x-codex-protocol-version"; "authorization:Bearer";
      "x-codex-installation-id"; "x-codex-host-device-kind:if_known";
      "x-codex-subscribe-cursor:if_present" ]

  let invalid_header_error name =
    "invalid remote control header `" ^ name ^ "`: {err}"

  let invalid_url_error url =
    "invalid remote control websocket URL `" ^ url ^ "`: {err}"

  let missing_token_error = "missing remote control server token"

  let missing_enrollment_error =
    "missing remote control enrollment after enrollment step"

  (* Connect sequence: ensure crypto provider; lock enrollment
     for request; prepare enrollment (record retry-after on
     the auth result either way); clone enrollment or error;
     build request; check retry-after gate; connect under the
     30s timeout with connector fallback to tungstenite TLS
     defaults when the primary connector construction fails;
     timeout is TimedOut naming URL and duration. *)
  let connect_order =
    [ "ensure_rustls_crypto_provider"; "lock_enrollment_for_request";
      "prepare_enrollment"; "record_retry_after";
      "build_request_headers"; "check_retry_after";
      "connect_timeout_30s"; "classify_http_outcome" ]

  let connect_timeout_error url =
    "timed out connecting to remote control websocket at `" ^ url
    ^ "` after 30s"

  (* HTTP outcome classification, in order: network policy
     denial -> PermissionDenied; 404 with detail exactly
     "Remote app server not found" -> replace stale enrollment
     then still return the connect error; other 404 -> warn
     and preserve enrollment; 429/503 -> record retry-after
     with jittered Retry-After; 401/403 -> clear the server
     token if it still matches, error naming the status;
     anything else -> formatted connect error. *)
  let http_outcome ~status ~detail_matches ~policy_denied =
    if policy_denied then `Permission_denied
    else if status = 404 && detail_matches then
      `Replace_stale_enrollment
    else if status = 404 then `Preserve_enrollment_warn
    else if status = 429 || status = 503 then `Record_retry_after
    else if status = 401 || status = 403 then
      `Clear_token_refresh
    else `Formatted_connect_error

  let auth_failed_error status =
    "remote control websocket auth failed with HTTP "
    ^ string_of_int status
    ^ "; refreshing server token before reconnect"

  let unrecognized_404_warn =
    "remote control websocket returned unrecognized HTTP 404; \
     preserving enrollment before retry"

  (* format connect error: base line always; HTTP responses
     append status, request-id summary, and a body preview
     when a body exists. *)
  let connect_error_base url =
    "failed to connect app-server remote control websocket `" ^ url
    ^ "`: {err}"

  (* Enrollment replacement/clearing is compare-and-swap: it
     acts only when the current enrollment still matches the
     one that failed; a mismatch is NotFound for replace and
     a silent Ok for token clear.  Enroll-and-persist
     distinguishes ReuseOrCreate from ReplaceExisting, and an
     interrupted enrollment is ErrorKind::Interrupted. *)
  let enrollment_cas_rules =
    [ "replace_only_if_matches_else_not_found";
      "clear_token_only_if_matches_else_ok";
      "reuse_or_create_vs_replace_existing";
      "interrupted_enrollment_error_kind" ]

  let auth_recovery_suffix = "; retrying after auth recovery"
end

(* ---------------------------------------------------------------- *)
(* Remote_writer_reader: writer/reader loop semantics.               *)
(* ---------------------------------------------------------------- *)

module Remote_writer_reader = struct
  (* Writer: ping ticker starts one interval out, missed ticks
     skip (no catch-up burst).  Each queued server envelope
     takes the next per-stream seq id (saturating +1 stored
     back), splits into segment payloads, inserts into the
     outbound buffer, and writes; split/serialize failures log
     and drop that envelope.  A closed server-event channel is
     UnexpectedEof "server event channel closed"; a closed
     usage channel is its own error. *)
  let writer_rules =
    [ "ping_first_tick_after_interval"; "missed_ticks_skip";
      "per_stream_seq_id_saturating";
      "segment_split_then_buffer_then_write";
      "split_or_serialize_failure_drops_envelope" ]

  let writer_errors =
    [ "server event channel closed";
      "outbound buffer usage channel closed";
      "failed to split remote-control server event: {err}";
      "failed to serialize remote-control server event: {err}";
      "remote control websocket writer disconnected, err: {err}";
      "remote control websocket writer was stopped" ]

  (* Reader: client tracking stays serialized under one lock
     for the whole loop.  Pong deadline (60s) resets on pong;
     active idle deadline (30s) resets on activity and, when
     it fires with NO controller attached, simply re-arms
     instead of disconnecting.  Idle sweep every 30s closes
     expired clients and invalidates their reassembler state;
     bookkeeping join completions close that client.  Binary
     frames are dropped with a warn; undeserializable text
     warns and continues. *)
  let reader_rules =
    [ "client_tracker_lock_whole_loop"; "pong_deadline_resets_on_pong";
      "idle_deadline_rearms_without_controller";
      "idle_sweep_closes_expired_clients";
      "binary_frames_dropped"; "bad_text_warns_and_continues" ]

  let reader_errors =
    [ "remote control websocket idle timeout";
      "remote control websocket pong timeout";
      "dropping unsupported binary remote-control websocket message";
      "failed to deserialize remote-control client event: {err}";
      "remote control websocket reader disconnected, err: {err}";
      "remote control websocket reader was stopped" ]

  (* run_connection end reasons race: shutdown, auth owner
     invalidation, desired-state disable (publishes Disabled),
     enabled-watch closure, first worker stopping.  Worker
     join drains under the 5s shutdown timeout, then aborts
     stuck workers with a warn. *)
  let connection_end_race =
    [ "shutdown"; "auth_owner_invalidated"; "desired_disabled";
      "enabled_watch_closed"; "worker_stopped" ]

  let join_workers_rule =
    "drain_under_shutdown_timeout_then_abort_stuck"

  (* wait_until_enabled / wait_for_app_server_client_name:
     shutdown or a dropped name sender ends the wait; no name
     channel means Ok(None) immediately. *)
  let wait_rules =
    [ "shutdown_ends_wait"; "dropped_name_sender_ends_wait";
      "no_name_channel_ok_none" ]
end

(* ---------------------------------------------------------------- *)
(* Upstream_test_bodies: bespoke/outgoing/websocket test registry.   *)
(* ---------------------------------------------------------------- *)

module Upstream_test_bodies = struct
  (* bespoke_event_handling.rs tests (26): guardian lifecycle,
     command item once-only emission, approval mapping,
     elicitation/permissions transition handling, turn
     complete/interrupted/failed, plan/token/diff events. *)
  let bespoke_test_subjects =
    [ "inline_review_replays_forwarded_reasoning";
      "guardian_assessment_started_uses_event_turn_id_fallback";
      "guardian_assessment_completed_emits_review_payload";
      "guardian_assessment_aborted_emits_completed_review_payload";
      "command_execution_started_helper_emits_once";
      "complete_command_execution_item_emits_declined_once_for_pending_command";
      "guardian_command_execution_notifications_wrap_review_lifecycle";
      "file_change_accept_for_session_maps_to_approved_for_session";
      "mcp_server_elicitation_turn_transition_error_maps_to_cancel";
      "request_permissions_turn_transition_error_is_ignored";
      "request_permissions_response_deserializes_network_and_file_system_grants";
      "request_permissions_response_preserves_session_scope";
      "request_permissions_response_rejects_session_scoped_strict_auto_review";
      "request_permissions_response_preserves_turn_scoped_strict_auto_review";
      "test_handle_error_records_failed_turn";
      "turn_started_uses_event_metadata_and_omits_active_snapshot_items";
      "interrupted_subagent_activity_removes_missing_thread_watch";
      "canonical_dynamic_tool_start_emits_item_and_requests_client";
      "test_handle_turn_complete_emits_completed_without_error";
      "test_handle_turn_interrupted_emits_interrupted_without_error";
      "test_handle_turn_complete_emits_failed_with_error";
      "test_handle_turn_plan_update_emits_notification_for_v2";
      "test_handle_token_count_event_emits_usage_and_rate_limits";
      "test_handle_token_count_event_without_usage_info";
      "test_handle_turn_complete_emits_error_multiple_turns";
      "test_handle_turn_diff_emits_v2_notification" ]

  (* outgoing_message.rs tests (21): notification serialization
     goldens, routing, cancellation scoping, context cleanup,
     optional progress room, shared timestamp, write wait,
     pending order, cancel-for-thread. *)
  let outgoing_test_subjects =
    [ "verify_server_notification_serialization";
      "verify_account_login_completed_notification_serialization";
      "verify_account_rate_limits_notification_serialization";
      "verify_account_updated_notification_serialization";
      "verify_config_warning_notification_serialization";
      "verify_guardian_warning_notification_serialization";
      "verify_model_rerouted_notification_serialization";
      "verify_model_verification_notification_serialization";
      "verify_turn_moderation_metadata_notification_serialization";
      "server_request_response_from_result_decodes_typed_response";
      "send_response_routes_to_target_connection";
      "thread_search_cancellation_is_connection_scoped";
      "send_response_clears_registered_request_context";
      "send_error_routes_to_target_connection";
      "thread_mcp_progress_leaves_room_for_required_messages";
      "send_server_notification_to_connections_reuses_timestamp";
      "send_server_notification_to_connection_and_wait_tracks_write_completion";
      "connection_closed_clears_registered_request_contexts";
      "notify_client_error_forwards_error_to_waiter";
      "pending_requests_for_thread_returns_thread_requests_in_request_id_order";
      "cancel_requests_for_thread_cancels_all_thread_requests" ]

  (* websocket.rs tests (30) plus retry/refresh files:
     outbound ack algebra, chunk dedup/replay/oversized rules,
     status publish suppression, ping/pong timing, connect
     HTTP outcomes, enrollment recovery, backoff. *)
  let websocket_test_subjects =
    [ "queued_auth_change_waits_for_server_delay";
      "websocket_404_only_reports_explicit_missing_remote_app_server";
      "mark_recovery_auth_change_seen_marks_only_recovery_revision_seen";
      "mark_recovery_auth_change_seen_preserves_racing_auth_change";
      "remote_control_websocket_reaches_server_with_invalid_custom_ca";
      "connect_remote_control_websocket_includes_http_error_details";
      "connect_remote_control_websocket_invalidates_unauthorized_server_token";
      "connect_remote_control_websocket_recovers_after_unauthorized_enrollment";
      "connect_remote_control_websocket_recovers_after_unauthorized_refresh";
      "connect_remote_control_websocket_requires_sqlite_state_db";
      "connect_remote_control_websocket_requires_chatgpt_auth";
      "run_remote_control_websocket_loop_shutdown_cancels_reconnect_backoff";
      "publish_status_if_changed_sends_only_status_changes";
      "run_server_writer_inner_sends_periodic_ping_frames";
      "join_connection_workers_aborts_stuck_worker_after_timeout";
      "run_server_writer_inner_assigns_contiguous_seq_ids_per_stream";
      "run_websocket_reader_inner_times_out_without_pong_frames";
      "outbound_buffer_acks_by_stream_id";
      "outbound_buffer_retains_unacked_messages_until_ack_advances";
      "outbound_buffer_advances_segmented_acks_by_wire_cursor";
      "outbound_buffer_treats_segmentless_acks_as_seq_level_acks";
      "websocket_state_drops_duplicate_client_chunks_while_pending";
      "websocket_state_drops_replayed_client_chunks_after_completion";
      "websocket_state_allows_replay_before_completed_chunk_delivery";
      "websocket_state_allows_replay_after_rejected_out_of_order_chunk";
      "websocket_state_allows_replay_after_later_chunk_drops";
      "websocket_state_drops_oversized_client_chunk_frames";
      "websocket_state_ignores_oversized_stale_chunks_without_dropping_newer_assembly";
      "websocket_state_ignores_oversized_duplicate_chunks_without_dropping_current_assembly";
      "websocket_state_clears_chunk_cursor_when_stream_is_invalidated" ]

  let counts =
    [ ("bespoke", List.length bespoke_test_subjects);
      ("outgoing", List.length outgoing_test_subjects);
      ("websocket", List.length websocket_test_subjects) ]
end

module Filename_scan = struct
  let forbidden_fragments =
    [ "round"; "_r"; "tail"; "longtail"; "deep"; "misc"; "extra";
      "part"; "v2" ]

  let filename_ok name =
    not
      (List.exists
         (fun fragment -> contains_sub name fragment)
         forbidden_fragments)
end

module Differential_scan = struct
  let entries =
    [ "bespoke event routing table|app-server/src/bespoke_event_handling.rs|codex_appserver_bespoke_outgoing_remote_runtime Bespoke_event_routing|notification-order|finishes latest turn state only arms";
      "bespoke guardian assessment|app-server/src/bespoke_event_handling.rs|codex_appserver_bespoke_outgoing_remote_runtime Bespoke_event_routing|notification-order|empty turn id fallback approved silent";
      "bespoke turn completion|app-server/src/bespoke_event_handling.rs|codex_appserver_bespoke_outgoing_remote_runtime Bespoke_turn_completion|notification-order|last error fails and drops agent message";
      "bespoke pending interrupts|app-server/src/bespoke_event_handling.rs|codex_appserver_bespoke_outgoing_remote_runtime Bespoke_turn_completion|notification-order|only this turn extracted empty response";
      "bespoke token count|app-server/src/bespoke_event_handling.rs|codex_appserver_bespoke_outgoing_remote_runtime Bespoke_turn_completion|notification-order|usage then rate limits independent options";
      "bespoke error recording|app-server/src/bespoke_event_handling.rs|codex_appserver_bespoke_outgoing_remote_runtime Bespoke_turn_completion|notification-order|will retry false records stream true does not";
      "bespoke reply taxonomy|app-server/src/bespoke_event_handling.rs|codex_appserver_bespoke_outgoing_remote_runtime Bespoke_approval_responses|state-compare|turn transition silent per prompt kind";
      "bespoke user input fallback|app-server/src/bespoke_event_handling.rs|codex_appserver_bespoke_outgoing_remote_runtime Bespoke_approval_responses|state-compare|empty answers never abort";
      "bespoke elicitation transition|app-server/src/bespoke_event_handling.rs|codex_appserver_bespoke_outgoing_remote_runtime Bespoke_approval_responses|state-compare|cancel response meta empty object default";
      "bespoke permissions strict review|app-server/src/bespoke_event_handling.rs|codex_appserver_bespoke_outgoing_remote_runtime Bespoke_approval_responses|state-compare|session scoped strict rejected turn scoped kept";
      "bespoke file change decision|app-server/src/bespoke_event_handling.rs|codex_appserver_bespoke_outgoing_remote_runtime Bespoke_approval_responses|state-compare|failures deny approval request failed abort op";
      "bespoke command decision|app-server/src/bespoke_event_handling.rs|codex_appserver_bespoke_outgoing_remote_runtime Bespoke_approval_responses|state-compare|amendments carried client error wording";
      "outgoing cancellation scopes|app-server/src/outgoing_message.rs|codex_appserver_bespoke_outgoing_remote_runtime Outgoing_request_context|state-compare|method name decides scope unavailable default";
      "outgoing process reply routing|app-server/src/outgoing_message.rs|codex_appserver_bespoke_outgoing_remote_runtime Outgoing_request_context|notification-order|four process methods separate sender";
      "outgoing human approval gate|app-server/src/outgoing_message.rs|codex_appserver_bespoke_outgoing_remote_runtime Outgoing_callback_registry|state-compare|empty intersection unregistered return";
      "outgoing verification owner|app-server/src/outgoing_message.rs|codex_appserver_bespoke_outgoing_remote_runtime Outgoing_callback_registry|state-compare|first eligible auth recheck after register";
      "outgoing replay algebra|app-server/src/outgoing_message.rs|codex_appserver_bespoke_outgoing_remote_runtime Outgoing_callback_registry|notification-order|receipt on connection skip not return";
      "outgoing callback gates|app-server/src/outgoing_message.rs|codex_appserver_bespoke_outgoing_remote_runtime Outgoing_callback_registry|state-compare|human gate keeps verification mismatch removes";
      "outgoing pending for thread|app-server/src/outgoing_message.rs|codex_appserver_bespoke_outgoing_remote_runtime Outgoing_callback_registry|state-compare|verification excluded sorted by id";
      "outgoing checked response|app-server/src/outgoing_message.rs|codex_appserver_bespoke_outgoing_remote_runtime Outgoing_notification_routing|jsonrpc-bytes|reserve before context and check";
      "outgoing optional progress|app-server/src/outgoing_message.rs|codex_appserver_bespoke_outgoing_remote_runtime Outgoing_notification_routing|notification-order|try send leaves required room capacity zero";
      "outgoing shared timestamp|app-server/src/outgoing_message.rs|codex_appserver_bespoke_outgoing_remote_runtime Outgoing_notification_routing|notification-order|one envelope all connections same emitted at";
      "remote websocket constants|app-server-transport/src/transport/remote_control/websocket.rs|codex_appserver_bespoke_outgoing_remote_runtime Remote_websocket_constants|state-compare|ping ten pong sixty idle thirty derived";
      "remote outbound ack algebra|app-server-transport/src/transport/remote_control/websocket.rs|codex_appserver_bespoke_outgoing_remote_runtime Bounded_outbound_buffer|state-compare|segmentless ack whole seq segmented cursor";
      "remote chunk observation|app-server-transport/src/transport/remote_control/websocket.rs|codex_appserver_bespoke_outgoing_remote_runtime Websocket_client_state|state-compare|replay then ignore then oversized invalidate";
      "remote delivery recording|app-server-transport/src/transport/remote_control/websocket.rs|codex_appserver_bespoke_outgoing_remote_runtime Websocket_client_state|state-compare|cursor any event completed only on delivery";
      "remote status publisher|app-server-transport/src/transport/remote_control/websocket.rs|codex_appserver_bespoke_outgoing_remote_runtime Remote_status_publisher|notification-order|no op suppressed environment refused disabled";
      "remote reconnect backoff|app-server-transport/src/transport/remote_control/websocket.rs|codex_appserver_bespoke_outgoing_remote_runtime Remote_reconnect_backoff|state-compare|controller five initial jitter half to one cap";
      "remote auth change wait|app-server-transport/src/transport/remote_control/websocket.rs|codex_appserver_bespoke_outgoing_remote_runtime Remote_reconnect_backoff|state-compare|server delay slept before auth wait";
      "remote connect headers|app-server-transport/src/transport/remote_control/websocket.rs|codex_appserver_bespoke_outgoing_remote_runtime Remote_connect_request|state-compare|header order optional kind and cursor last";
      "remote connect http outcomes|app-server-transport/src/transport/remote_control/websocket.rs|codex_appserver_bespoke_outgoing_remote_runtime Remote_connect_request|state-compare|404 detail replace other preserve 429 503 retry";
      "remote enrollment cas|app-server-transport/src/transport/remote_control/websocket.rs|codex_appserver_bespoke_outgoing_remote_runtime Remote_connect_request|state-compare|replace mismatch not found clear mismatch ok";
      "remote writer loop|app-server-transport/src/transport/remote_control/websocket.rs|codex_appserver_bespoke_outgoing_remote_runtime Remote_writer_reader|notification-order|ping skip missed per stream seq saturating";
      "remote reader loop|app-server-transport/src/transport/remote_control/websocket.rs|codex_appserver_bespoke_outgoing_remote_runtime Remote_writer_reader|notification-order|idle rearm without controller pong sixty";
      "upstream test bodies bespoke outgoing websocket|app-server/src|codex_appserver_bespoke_outgoing_remote_runtime Upstream_test_bodies|state-compare|twenty six twenty one thirty registered not run";
      "filename norm scan bespoke outgoing remote|occx/lib/appserver|codex_appserver_bespoke_outgoing_remote_runtime Filename_scan|file-compare|standing item zero residue" ]

  let entry_count = List.length entries
  let first_index = 479
  let last_index = first_index + entry_count - 1
  let verdict = "not-run"
end

module Precision = struct
  let constants =
    [ ("ping_interval_secs", "10"); ("pong_timeout_secs", "60");
      ("active_idle_timeout_secs", "30");
      ("reconnect_backoff_initial_secs", "5");
      ("reconnect_backoff_cap_secs", "30");
      ("reconnect_backoff_reset_after_secs", "60");
      ("websocket_connect_timeout_secs", "30");
      ("connection_shutdown_timeout_secs", "5");
      ("segment_max_bytes", "153600");
      ("protocol_version", "3");
      ("first_server_request_id", "0") ]

  let ordering_corners =
    [ "turn complete with last error drops the agent message";
      "user input failure answers empty, never aborts";
      "elicitation turn transition cancels, permissions ignores";
      "approval failure modes deny, never approve";
      "human approval empty intersection registers no callback";
      "verification auth mismatch removes the callback";
      "checked response reserves capacity before the check";
      "segmentless ack covers the whole sequence";
      "oversized stale chunk does not invalidate newer assembly";
      "controller gets five initial-delay reconnect attempts";
      "server retry delay is slept before waiting on auth change";
      "unrecognized 404 preserves the enrollment";
      "idle timeout re-arms when no controller is attached" ]

  let wire_anchors =
    (J.obj [ ("jsonrpc", J.str R.jsonrpc_version) ], R.jsonrpc_version)

  let self_check_values =
    [ Remote_websocket_constants.ping_interval_secs;
      Remote_websocket_constants.segment_max_bytes;
      List.length Bespoke_event_routing.event_notification_table;
      List.length Outgoing_callback_registry.replay_order;
      Differential_scan.entry_count;
      List.length Upstream_test_bodies.websocket_test_subjects ]
end
