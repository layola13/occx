(* Completeness deepening round 25 (sandbox): guardian-reviewer
   pool / review orchestration / routing / reporting / blocking /
   circuit-breaker / retry bodies (2026-12-25).

   Census at 360a58cb vs upstream 52baeae: remaining plan-only 0
   (round 4, re-verified; platform arms stay labelled unverified,
   never fake-green).  A non-test function-name sweep over the
   sandbox-adjacent crates found ext/guardian-reviewer/src/
   pool.rs (376 lines; requires_fresh_session/trunk/review_ephemeral
   absent by name across all of occx), review.rs (391;
   servicing_turn/start_shadow/record_evidence/
   run_with_pending_shadow absent), reporting.rs (207;
   for_thread/clear_turn/record_* absent), blocking.rs (149;
   start_turn/finish_turn absent) and circuit_breaker.rs (102;
   clear_turn/record_denial/record_non_denial/record_recent_review
   absent), with routing.rs decide/cached_approval and retry.rs
   run_with_retry/wait_before_guardian_retry named only by shallow
   summaries in Codex_guardian_review.  This module transcribes 52
   bodies semantic 1:1 under upstream names: circuit_breaker 5
   (policy From<ModelInfo>, clear_turn, record_denial,
   record_non_denial, record_recent_review); blocking 11
   (State::{start_turn,finish_turn}, Interval::{start_turn,
   finish_turn,enter,leave}, ReviewBlocking::{start_turn,
   finish_turn,enter}, Drop for ReviewBlockingTurn and
   BlockingGuard); reporting 8 (ReviewReport::{new,started_event,
   complete,track}, ReviewDenials::{for_thread,clear_turn,
   record_non_denial,record_denial}); pool 13 (ReviewerSession::
   {context,snapshot}, ReviewerRequest::{setup,context,
   requires_fresh_session,deadline,cancellation,run} as the host
   record plus its default, Trunk Drop, ReviewerPool::{new,trunk,
   prewarm,shutdown,review,review_ephemeral}); retry 2
   (run_with_retry, wait_before_guardian_retry; eligibility reuses
   Codex_guardian_review.should_retry_guardian_review); review 13
   (ReviewHost::{permissions,servicing_turn,validate_action,
   start_shadow,prepare,attempt,cached_approval_context,emit,
   record_evidence,interrupt} as the host record plus its default,
   run_with_pending_shadow, ReviewRequest::evaluate, the
   SynchronousApprovalReviewer::review body); routing 3
   (routes_approval_policy_to_guardian, ReviewRequest::{decide,
   cached_approval}).

   Host effects (agent spawn/run/snapshot, task tracker, semaphore,
   clocks, sleep/yield, telemetry/analytics sinks, event publish,
   interrupt, registry contributors, shadow cohort) enter as
   injected inputs at the upstream call boundary; selection,
   retirement, rollback/discard publication order, denial-window
   arithmetic, blocking-interval union accounting, report/event
   field mutation, retry accumulation and every wording/metric
   name execute for real.  No platform arms;
   platform_verified = false per convention.  Approximations
   registered: async futures resolve synchronously at the injected
   boundary (tokio select arms keep upstream declaration order
   deadline > work > cancel; the async-approval race and the
   pending-shadow race take the scheduler's ready-order as an
   input flag, and a cleanup review spawned under the task tracker
   is registered, not driven, so its attempt_count is the count
   started before the cached approval won); Drop is explicit
   (suffixed _drop) since OCaml has no destructors; Mutex poisoning is a
   flag that, like PoisonError::into_inner, never blocks access;
   ExtensionData is a one-slot store per type; PermissionContext /
   CachedApprovalContext / ModelInfo / GuardianReviewedAction /
   model-context projections are the strings/options the decisions
   consult (the registry input likewise omits the stores/metrics/
   synchronous-reviewer handles the host callback already holds); instants are host-clock milliseconds and durations
   saturate at zero exactly like saturating_duration_since.
   ococ overlap registered only: no ococ guardian reviewer pool,
   reporting or blocking code. *)

let platform_verified = false
let deepened_count = 52

module G = Codex_guardian_review
module A = Codex_approval
module M = Codex_guardian_reviewer_metrics_elicitation_semantics
module P = Codex_guardian_reviewer_prompt_shadow_semantics

(* ---- shared projections: cancellation, deadline, analytics ---- *)

type cancellation_token = {
  token_cancelled : bool ref;
  token_parent : cancellation_token option;
}

let cancellation_token_create () =
  { token_cancelled = ref false; token_parent = None }

let cancellation_token_child parent =
  { token_cancelled = ref false; token_parent = Some parent }

let rec cancellation_token_is_cancelled token =
  !(token.token_cancelled)
  ||
  match token.token_parent with
  | Some parent -> cancellation_token_is_cancelled parent
  | None -> false

let cancellation_token_cancel token = token.token_cancelled := true

type drop_guard = {
  guard_token : cancellation_token;
  mutable guard_disarmed : bool;
}

let drop_guard_of token = { guard_token = token; guard_disarmed = false }

let drop_guard_disarm guard = guard.guard_disarmed <- true

(* DropGuard drop: cancels unless disarmed; dropping twice is a
   no-op the second time because the token is already cancelled. *)
let drop_guard_drop guard =
  if not guard.guard_disarmed then
    cancellation_token_cancel guard.guard_token

type review_deadline = P.review_deadline =
  | Deadline_at_ms of int
  | Deadline_unlimited

let review_deadline_from_timeout ~now_ms = function
  | Some timeout_ms -> Deadline_at_ms (now_ms + timeout_ms)
  | None -> Deadline_unlimited

let review_deadline_is_elapsed ~now_ms = function
  | Deadline_at_ms deadline -> now_ms >= deadline
  | Deadline_unlimited -> false

let review_deadline_cap deadline local_deadline_ms =
  match deadline with
  | Deadline_at_ms at -> min at local_deadline_ms
  | Deadline_unlimited -> local_deadline_ms

(* with_root_evidence_limits / root_evidence_limits (deadline.rs):
   the task-local is a cell restored on exit, including on raise;
   a missing host deadline runs the work unscoped. *)
let root_evidence_limits_cell :
    (review_deadline * cancellation_token) option ref =
  ref None

let with_root_evidence_limits deadline cancel work =
  match deadline with
  | None -> work ()
  | Some deadline ->
      let previous = !root_evidence_limits_cell in
      root_evidence_limits_cell := Some (deadline, cancel);
      Fun.protect
        ~finally:(fun () -> root_evidence_limits_cell := previous)
        work

let root_evidence_limits () = !root_evidence_limits_cell

(* run_before_review_deadline: select order deadline, work, cancel.
   Work that completed before cancellation was observed wins over
   the cancel arm; a deadline already elapsed at the completing
   poll wins over the work.  Pre-cancelled work is never started,
   modelling the dropped future (spawn cleanup stays the host's
   obligation, as upstream documents). *)
let run_before_review_deadline deadline external_cancel ~now_ms work =
  if review_deadline_is_elapsed ~now_ms:(now_ms ()) deadline then
    Error G.Session_timed_out
  else if
    match external_cancel with
    | Some token -> cancellation_token_is_cancelled token
    | None -> false
  then Error G.Session_aborted
  else
    let result = work () in
    if review_deadline_is_elapsed ~now_ms:(now_ms ()) deadline then
      Error G.Session_timed_out
    else Ok result

(* GuardianReviewAnalyticsResult::without_session (analytics). *)
let analytics_without_session () : M.analytics_result =
  { guardian_context_mode = None;
    decision = M.Denied;
    terminal_status = M.Status_failed_closed;
    failure_reason = None;
    guardian_session_kind = None;
    had_prior_review_context = None;
    reviewed_action_truncated = false;
    risk_level = None;
    user_authorization = None;
    outcome = None;
    guardian_model = None;
    guardian_reasoning_effort = None;
    context_changed = false;
    attempt_count = 1;
    time_to_first_token_ms = None;
    token_usage = None }

let failure_reason_of_guardian = function
  | G.Failure_prompt_build_error -> M.Prompt_build_error
  | G.Failure_session_error -> M.Session_error
  | G.Failure_parse_error -> M.Parse_error
  | G.Failure_timeout -> M.Timeout
  | G.Failure_cancelled -> M.Cancelled
  | G.Failure_stale_authorization -> M.Stale_authorization

type guardian_review_reason =
  | Reason_policy
  | Reason_fresh_required
  | Reason_missing_score
  | Reason_stale_score
  | Reason_invalid_score
  | Reason_incompatible_compaction
  | Reason_elevated_risk
  | Reason_scoring_failure
  | Reason_authorization_changed
  | Reason_unknown

let guardian_review_reason_tag = function
  | Reason_policy -> "policy"
  | Reason_fresh_required -> "fresh_required"
  | Reason_missing_score -> "missing_score"
  | Reason_stale_score -> "stale_score"
  | Reason_invalid_score -> "invalid_score"
  | Reason_incompatible_compaction -> "incompatible_compaction"
  | Reason_elevated_risk -> "elevated_risk"
  | Reason_scoring_failure -> "scoring_failure"
  | Reason_authorization_changed -> "authorization_changed"
  | Reason_unknown -> "unknown"

(* ---- circuit_breaker.rs ---- *)

let max_consecutive_cyber_guardian_denials_per_turn = 1
let max_consecutive_guardian_denials_per_turn = 3
let max_recent_cyber_auto_review_denials_per_turn = 1
let max_recent_auto_review_denials_per_turn = 10
let auto_review_denial_window_size = 50
let model_specialty_cyber = "cyber"
let u32_max = 4_294_967_295

type guardian_rejection_circuit_breaker_policy =
  | Policy_standard
  | Policy_cyber_model

(* From<&ModelInfo>: only the exact cyber specialty selects the
   strict policy. *)
let circuit_breaker_policy_of_model_specialty = function
  | Some specialty when specialty = model_specialty_cyber ->
      Policy_cyber_model
  | _ -> Policy_standard

type circuit_breaker_turn = {
  mutable turn_consecutive_denials : int;
  mutable turn_recent_denials : bool list; (* oldest first *)
  mutable turn_interrupt_triggered : bool;
}

type guardian_rejection_circuit_breaker = {
  breaker_turns : (string, circuit_breaker_turn) Hashtbl.t;
}

let circuit_breaker_create () = { breaker_turns = Hashtbl.create 8 }

let circuit_breaker_clear_turn breaker turn_id =
  Hashtbl.remove breaker.breaker_turns turn_id

let circuit_breaker_entry breaker turn_id =
  match Hashtbl.find_opt breaker.breaker_turns turn_id with
  | Some turn -> turn
  | None ->
      let turn =
        { turn_consecutive_denials = 0;
          turn_recent_denials = [];
          turn_interrupt_triggered = false }
      in
      Hashtbl.replace breaker.breaker_turns turn_id turn;
      turn

let circuit_breaker_record_recent_review turn denied =
  let recent = turn.turn_recent_denials @ [ denied ] in
  let excess = List.length recent - auto_review_denial_window_size in
  turn.turn_recent_denials <-
    (if excess > 0 then
       let rec drop n = function
         | [] -> []
         | _ :: rest when n > 0 -> drop (n - 1) rest
         | xs -> xs
       in
       drop excess recent
     else recent)

type guardian_rejection_circuit_breaker_action =
  | Breaker_continue
  | Breaker_interrupt_turn of {
      action_consecutive_denials : int;
      action_recent_denials : int;
    }

let circuit_breaker_record_denial breaker ~turn_id ~policy =
  let turn = circuit_breaker_entry breaker turn_id in
  turn.turn_consecutive_denials <-
    min u32_max (turn.turn_consecutive_denials + 1);
  circuit_breaker_record_recent_review turn true;
  let recent_denials =
    List.length (List.filter Fun.id turn.turn_recent_denials)
  in
  let max_consecutive, max_recent =
    match policy with
    | Policy_standard ->
        ( max_consecutive_guardian_denials_per_turn,
          max_recent_auto_review_denials_per_turn )
    | Policy_cyber_model ->
        ( max_consecutive_cyber_guardian_denials_per_turn,
          max_recent_cyber_auto_review_denials_per_turn )
  in
  if (not turn.turn_interrupt_triggered)
     && (turn.turn_consecutive_denials >= max_consecutive
        || recent_denials >= max_recent)
  then (
    turn.turn_interrupt_triggered <- true;
    Breaker_interrupt_turn
      { action_consecutive_denials = turn.turn_consecutive_denials;
        action_recent_denials = recent_denials })
  else Breaker_continue

let circuit_breaker_record_non_denial breaker ~turn_id =
  let turn = circuit_breaker_entry breaker turn_id in
  turn.turn_consecutive_denials <- 0;
  circuit_breaker_record_recent_review turn false

(* ---- blocking.rs ---- *)

(* Interval: union of pending-approval waits inside one turn.
   Durations saturate at zero (saturating_duration_since). *)
type blocking_interval = {
  mutable interval_active : int;
  mutable interval_since_ms : int option;
  mutable interval_elapsed_ms : int;
}

let blocking_interval_create () =
  { interval_active = 0; interval_since_ms = None; interval_elapsed_ms = 0 }

let blocking_interval_start_turn interval ~now_ms =
  interval.interval_elapsed_ms <- 0;
  interval.interval_since_ms <-
    (if interval.interval_active > 0 then Some now_ms else None)

let blocking_interval_finish_turn interval ~now_ms =
  (match interval.interval_since_ms with
   | Some since ->
       interval.interval_elapsed_ms <-
         interval.interval_elapsed_ms + max 0 (now_ms - since);
       interval.interval_since_ms <- None
   | None -> ());
  let elapsed = interval.interval_elapsed_ms in
  interval.interval_elapsed_ms <- 0;
  elapsed

let blocking_interval_enter interval ~now_ms =
  if interval.interval_active = 0 then
    interval.interval_since_ms <- Some now_ms;
  interval.interval_active <- interval.interval_active + 1

let blocking_interval_leave interval ~now_ms =
  interval.interval_active <- max 0 (interval.interval_active - 1);
  if interval.interval_active = 0 then
    match interval.interval_since_ms with
    | Some since ->
        interval.interval_elapsed_ms <-
          interval.interval_elapsed_ms + max 0 (now_ms - since);
        interval.interval_since_ms <- None
    | None -> ()

type blocking_state = {
  state_interval : blocking_interval;
  mutable state_turn : string option;
  mutable state_completed : (string * int) list;
  state_poisoned : bool ref;
}

(* Locking recovers the inner state on poison, never fails. *)
let blocking_state_lock state =
  ignore !(state.state_poisoned);
  state

let blocking_state_start_turn state ~turn_id ~now_ms =
  (match state.state_turn with
   | Some previous ->
       let elapsed = blocking_interval_finish_turn state.state_interval ~now_ms in
       state.state_completed <-
         (previous, elapsed)
         :: List.remove_assoc previous state.state_completed
   | None -> ());
  state.state_turn <- Some turn_id;
  blocking_interval_start_turn state.state_interval ~now_ms

let blocking_state_finish_turn state ~turn_id ~now_ms =
  if state.state_turn = Some turn_id then (
    state.state_turn <- None;
    Some (blocking_interval_finish_turn state.state_interval ~now_ms))
  else
    match List.assoc_opt turn_id state.state_completed with
    | Some elapsed ->
        state.state_completed <-
          List.remove_assoc turn_id state.state_completed;
        Some elapsed
    | None -> None

type review_blocking = {
  blocking_state : blocking_state;
  blocking_clock_ms : unit -> int;
  blocking_alive : bool ref; (* Weak upgrade succeeds while true *)
}

let review_blocking_create ~clock_ms =
  { blocking_state =
      { state_interval = blocking_interval_create ();
        state_turn = None;
        state_completed = [];
        state_poisoned = ref false };
    blocking_clock_ms = clock_ms;
    blocking_alive = ref true }

type review_blocking_turn = {
  blocking_turn_id : string;
  blocking_turn_tracker : review_blocking option ref;
  blocking_turn_telemetry : M.telemetry_sink;
}

let review_blocking_start_turn blocking ~turn_id ~telemetry =
  let state = blocking_state_lock blocking.blocking_state in
  blocking_state_start_turn state ~turn_id
    ~now_ms:(blocking.blocking_clock_ms ());
  { blocking_turn_id = turn_id;
    blocking_turn_tracker = ref (Some blocking);
    blocking_turn_telemetry = telemetry }

let blocking_metric = "codex.guardian.turn.blocking_ms"

let review_blocking_finish_turn blocking turn ~outcome =
  let state = blocking_state_lock blocking.blocking_state in
  let elapsed =
    blocking_state_finish_turn state ~turn_id:turn.blocking_turn_id
      ~now_ms:(blocking.blocking_clock_ms ())
  in
  match elapsed with
  | Some elapsed_ms ->
      turn.blocking_turn_telemetry.record_duration_ms blocking_metric
        elapsed_ms [ ("outcome", outcome) ]
  | None -> ()

type blocking_guard = { guard_blocking : review_blocking }

let review_blocking_enter blocking =
  let state = blocking_state_lock blocking.blocking_state in
  blocking_interval_enter state.state_interval
    ~now_ms:(blocking.blocking_clock_ms ());
  { guard_blocking = blocking }

(* Drop for ReviewBlockingTurn: removes the sample silently; a
   dead tracker (Weak upgrade fails) does nothing. *)
let review_blocking_turn_drop turn =
  match !(turn.blocking_turn_tracker) with
  | Some blocking when !(blocking.blocking_alive) ->
      let state = blocking_state_lock blocking.blocking_state in
      ignore
        (blocking_state_finish_turn state ~turn_id:turn.blocking_turn_id
           ~now_ms:(blocking.blocking_clock_ms ()))
  | _ -> ()

let blocking_guard_drop guard =
  let blocking = guard.guard_blocking in
  let state = blocking_state_lock blocking.blocking_state in
  blocking_interval_leave state.state_interval
    ~now_ms:(blocking.blocking_clock_ms ())

(* ---- reporting.rs ---- *)

type guardian_assessment_event = {
  event_review_reason : guardian_review_reason option;
  event_model_context : string option;
  event_id : string;
  event_target_item_id : string option;
  event_plugin_id : string option;
  event_script_path : string option;
  event_turn_id : string;
  event_started_at_ms : int;
  event_completed_at_ms : int option;
  event_status : G.guardian_assessment_status;
  event_risk_level : G.guardian_risk_level option;
  event_user_authorization : G.guardian_user_authorization option;
  event_rationale : string option;
  event_decision_source : string option; (* "agent" once completed *)
  event_action : G.guardian_assessment_action;
}

type review_metadata = {
  metadata_thread_id : string;
  metadata_turn_id : string;
  metadata_root_turn_id : string option;
  metadata_turn_trigger : string option;
  metadata_review_id : string;
  metadata_target_item_id : string option;
  metadata_plugin_id : string option;
  metadata_script_path : string option;
  metadata_approval_request_source : M.approval_request_source;
  metadata_reviewed_action : M.reviewed_action;
  metadata_action : G.guardian_assessment_action option;
  metadata_review_reason : guardian_review_reason;
  metadata_model_context : string option;
  metadata_timeout_ms : int option;
}

type guardian_review_track_context = {
  tracking_thread_id : string;
  tracking_turn_id : string;
  tracking_root_turn_id : string option;
  tracking_review_id : string;
  tracking_target_item_id : string option;
  tracking_approval_request_source : M.approval_request_source;
  tracking_reviewed_action : M.reviewed_action;
  tracking_review_timeout_ms : int;
  tracking_started_at_ms : int;
}

type review_report = {
  report_started : guardian_assessment_event option;
  report_started_instant_ms : int;
  report_tracking : guardian_review_track_context;
  report_approval_request_source : M.approval_request_source;
  report_reviewed_action : M.reviewed_action;
  report_turn_origin : string;
}

(* Client-supplied trigger strings stay out of metric labels. *)
let review_turn_origin = function
  | Some
      ( "automation" | "mcp_event" | "automation_cron_scheduled"
      | "automation_cron_run_now" | "automation_heartbeat_scheduled"
      | "automation_heartbeat_run_now" ) ->
      "automation"
  | None | Some "" -> "unknown"
  | Some _ -> "other"

let review_report_new metadata ~now_ms ~started_at_ms =
  let turn_origin = review_turn_origin metadata.metadata_turn_trigger in
  let tracking =
    { tracking_thread_id = metadata.metadata_thread_id;
      tracking_turn_id = metadata.metadata_turn_id;
      tracking_root_turn_id = metadata.metadata_root_turn_id;
      tracking_review_id = metadata.metadata_review_id;
      tracking_target_item_id = metadata.metadata_target_item_id;
      tracking_approval_request_source =
        metadata.metadata_approval_request_source;
      tracking_reviewed_action = metadata.metadata_reviewed_action;
      tracking_review_timeout_ms =
        (match metadata.metadata_timeout_ms with
         | Some timeout_ms -> max 0 timeout_ms
         | None -> 0);
      tracking_started_at_ms = started_at_ms }
  in
  let started =
    Option.map
      (fun action ->
        { event_review_reason = Some metadata.metadata_review_reason;
          event_model_context = metadata.metadata_model_context;
          event_id = metadata.metadata_review_id;
          event_target_item_id = metadata.metadata_target_item_id;
          event_plugin_id = metadata.metadata_plugin_id;
          event_script_path = metadata.metadata_script_path;
          event_turn_id = metadata.metadata_turn_id;
          (* u64 -> i64 try_into().unwrap_or_default() *)
          event_started_at_ms =
            (if started_at_ms < 0 then 0 else started_at_ms);
          event_completed_at_ms = None;
          event_status = G.Status_in_progress;
          event_risk_level = None;
          event_user_authorization = None;
          event_rationale = None;
          event_decision_source = None;
          event_action = action })
      metadata.metadata_action
  in
  { report_started = started;
    report_started_instant_ms = now_ms;
    report_tracking = tracking;
    report_approval_request_source =
      metadata.metadata_approval_request_source;
    report_reviewed_action = metadata.metadata_reviewed_action;
    report_turn_origin = turn_origin }

let review_report_started_event report = report.report_started

type review_completion = {
  completion_decision : A.review_decision option;
  completion_event : guardian_assessment_event option;
  completion_warning : string option;
  completion_analytics : M.analytics_result;
  completion_assessment_outcome : G.guardian_assessment_outcome option;
}

let risk_level_of_guardian = function
  | G.Low -> M.Low
  | G.Medium -> M.Medium
  | G.High -> M.High
  | G.Critical -> M.Critical

let authorization_of_guardian = function
  | G.Auth_unknown -> M.Auth_unknown
  | G.Auth_low -> M.Auth_low
  | G.Auth_medium -> M.Auth_medium
  | G.Auth_high -> M.Auth_high

(* complete_review (completion.rs) over the round-4 decision
   conversion, restoring the analytics/event fields it projects
   away: cached approval clears decision_source, completed
   assessments stamp risk/authorization/outcome, failures stamp
   the failure reason. *)
let complete_review outcome ~require_guardian ~rejection_instructions
    event analytics =
  let base =
    G.complete_review outcome ~require_guardian
      ~has_event:(event <> None) ~rejection_instructions
  in
  let analytics =
    { analytics with
      M.decision =
        (match base.G.analytics_decision with
         | G.Analytics_approved -> M.Approved
         | G.Analytics_denied -> M.Denied
         | G.Analytics_aborted -> M.Aborted);
      terminal_status =
        (match base.G.terminal_status with
         | G.Terminal_approved -> M.Status_approved
         | G.Terminal_denied -> M.Status_denied
         | G.Terminal_timed_out -> M.Status_timed_out
         | G.Terminal_aborted -> M.Status_aborted
         | G.Terminal_failed_closed -> M.Status_failed_closed);
      failure_reason =
        Option.map failure_reason_of_guardian base.G.failure_reason }
  in
  let analytics =
    match outcome with
    | G.Outcome_completed assessment ->
        { analytics with
          M.risk_level = Some (risk_level_of_guardian assessment.G.risk_level);
          user_authorization =
            Some (authorization_of_guardian assessment.G.user_authorization);
          outcome =
            Some
              (match assessment.G.outcome with
               | G.Allow -> M.Allow
               | G.Deny -> M.Deny) }
    | G.Outcome_cached_approval | G.Outcome_error _ -> analytics
  in
  let event =
    Option.map
      (fun event ->
        { event with
          event_status =
            Option.value base.G.event_status ~default:event.event_status;
          event_rationale =
            (match outcome with
             | G.Outcome_error G.Review_cancelled -> event.event_rationale
             | _ -> base.G.event_rationale);
          event_risk_level =
            (match base.G.event_risk_level with
             | Some _ as risk -> risk
             | None -> event.event_risk_level);
          event_user_authorization =
            (match base.G.event_user_authorization with
             | Some _ as auth -> auth
             | None -> event.event_user_authorization);
          event_decision_source =
            (match outcome with
             | G.Outcome_cached_approval -> None
             | _ -> event.event_decision_source) })
      event
  in
  { completion_decision = base.G.decision;
    completion_event = event;
    completion_warning = base.G.warning;
    completion_analytics = analytics;
    completion_assessment_outcome = base.G.assessment_outcome }

(* ReviewReport::complete: one monotonic elapsed capture; the
   event keeps the wall-clock completion timestamp and is stamped
   decision_source=Agent before complete_review runs. *)
let review_report_complete report outcome ~require_guardian
    ~rejection_instructions ~now_ms ~completed_at_ms analytics =
  let elapsed_ms = max 0 (now_ms - report.report_started_instant_ms) in
  let event =
    Option.map
      (fun event ->
        { event with
          event_completed_at_ms = Some completed_at_ms;
          event_decision_source = Some "agent" })
      report.report_started
  in
  ( complete_review outcome ~require_guardian ~rejection_instructions event
      analytics,
    elapsed_ms )

let review_report_track report ~telemetry ~track_guardian_review result
    ~completed_at_ms ~elapsed_ms =
  M.emit_guardian_review_metrics telemetry result
    report.report_approval_request_source report.report_reviewed_action
    report.report_turn_origin elapsed_ms;
  track_guardian_review report.report_tracking result completed_at_ms
    elapsed_ms

(* ReviewDenials: thread-scoped accounting in the extension store. *)
type review_denials = { denials_breaker : guardian_rejection_circuit_breaker }

type 'a extension_slot = { slot_value : 'a option ref }

let extension_slot_create () = { slot_value = ref None }

let extension_get_or_init slot init =
  match !(slot.slot_value) with
  | Some value -> value
  | None ->
      let value = init () in
      slot.slot_value := Some value;
      value

let review_denials_for_thread store =
  extension_get_or_init store (fun () ->
      { denials_breaker = circuit_breaker_create () })

(* clear_turn never initializes the store entry. *)
let review_denials_clear_turn store ~turn_id =
  match !(store.slot_value) with
  | Some denials -> circuit_breaker_clear_turn denials.denials_breaker turn_id
  | None -> ()

let review_denials_record_non_denial denials ~turn_id =
  circuit_breaker_record_non_denial denials.denials_breaker ~turn_id

let review_denials_record_denial denials ~turn_id ~model_specialty =
  let policy = circuit_breaker_policy_of_model_specialty model_specialty in
  match
    circuit_breaker_record_denial denials.denials_breaker ~turn_id ~policy
  with
  | Breaker_continue -> None
  | Breaker_interrupt_turn
      { action_consecutive_denials; action_recent_denials } ->
      Some
        (Printf.sprintf
           "Automatic approval review rejected too many approval requests \
            for this turn (%d consecutive, %d in the last %d reviews); \
            interrupting the turn."
           action_consecutive_denials action_recent_denials
           auto_review_denial_window_size)

(* ---- retry.rs ---- *)

type guardian_review_session_limits = {
  limits_max_attempts : int;
  limits_deadline : review_deadline;
}

(* wait_before_guardian_retry: stale authorization yields only;
   otherwise exponential backoff 200ms * 2^(attempt-1) with jitter
   in [0.9, 1.1), never before retry_at, capped by the deadline;
   waking at/after the deadline is a timeout, cancellation during
   the wait is cancelled.  Sleep/yield/jitter/clock are injected. *)
let wait_before_guardian_retry ~attempt_count ~outcome ~retry_not_before_ms
    ~deadline ~external_cancel ~now_ms ~jitter ~yield_now ~sleep_until_ms =
  match outcome with
  | G.Outcome_error G.Review_stale_authorization ->
      yield_now ();
      if
        match external_cancel with
        | Some token -> cancellation_token_is_cancelled token
        | None -> false
      then Some G.Review_cancelled
      else if review_deadline_is_elapsed ~now_ms:(now_ms ()) deadline then
        Some G.Review_timeout
      else None
  | _ ->
      let exponential_delay =
        200.0 *. (2.0 ** float_of_int (max 0 (attempt_count - 1)))
      in
      let retry_delay_ms = int_of_float (exponential_delay *. jitter ()) in
      let now = now_ms () in
      let requested_retry_at =
        max (now + retry_delay_ms)
          (Option.value retry_not_before_ms ~default:now)
      in
      let retry_at = review_deadline_cap deadline requested_retry_at in
      sleep_until_ms retry_at;
      (* select order: the sleep arm wins ties over cancellation;
         an early wake before retry_at is the cancel arm. *)
      if now_ms () >= retry_at then
        if review_deadline_is_elapsed ~now_ms:(now_ms ()) deadline then
          Some G.Review_timeout
        else None
      else if
        match external_cancel with
        | Some token -> cancellation_token_is_cancelled token
        | None -> false
      then Some G.Review_cancelled
      else if review_deadline_is_elapsed ~now_ms:(now_ms ()) deadline then
        Some G.Review_timeout
      else None

let max_review_attempts = 3
let review_timeout_ms = 90_000

(* run_with_retry: attempts are independent, evidence never carries
   over, context_changed/reviewed_action_truncated accumulate (OR),
   attempt_count is stamped on the final analytics, and a wait
   failure replaces the outcome and drops evidence. *)
let run_with_retry limits external_cancel telemetry ~now_ms ~jitter
    ~yield_now ~sleep_until_ms run_attempt =
  if limits.limits_max_attempts <= 0 then
    failwith "guardian review must run at least once";
  let rec loop attempt_count context_changed truncated =
    let outcome, analytics, evidence = run_attempt limits.limits_deadline in
    let context_changed = context_changed || analytics.M.context_changed in
    let truncated = truncated || analytics.M.reviewed_action_truncated in
    let analytics =
      { analytics with
        M.attempt_count;
        context_changed;
        reviewed_action_truncated = truncated }
    in
    if attempt_count >= limits.limits_max_attempts
       || not (G.should_retry_guardian_review outcome)
    then (outcome, analytics, evidence)
    else
      let retry_not_before_ms =
        match outcome with
        | G.Outcome_error (G.Review_session { retry_at_ms; _ }) ->
            Option.map int_of_float retry_at_ms
        | _ -> None
      in
      let wait_started_ms = now_ms () in
      let wait_error =
        wait_before_guardian_retry ~attempt_count ~outcome
          ~retry_not_before_ms ~deadline:limits.limits_deadline
          ~external_cancel ~now_ms ~jitter ~yield_now ~sleep_until_ms
      in
      (match telemetry with
       | Some sink ->
           let reason =
             match outcome with
             | G.Outcome_error error ->
                 M.failure_reason_tag
                   (Some
                      (failure_reason_of_guardian
                         (G.guardian_review_failure_reason error)))
             | G.Outcome_cached_approval | G.Outcome_completed _ -> "none"
           in
           let wait_outcome =
             match wait_error with
             | None -> "retry"
             | Some G.Review_cancelled -> "cancelled"
             | Some _ -> "deadline"
           in
           let tags =
             [ ("failure_reason", reason); ("outcome", wait_outcome) ]
           in
           sink.M.record_duration_ms "codex.guardian.review.retry_wait_ms"
             (max 0 (now_ms () - wait_started_ms))
             tags;
           if wait_error = None then
             sink.M.counter "codex.guardian.review.retry" 1 tags
       | None -> ());
      match wait_error with
      | Some error -> (G.Outcome_error error, analytics, None)
      | None -> loop (attempt_count + 1) context_changed truncated
  in
  loop 1 false false

(* ---- pool.rs ---- *)

type reviewer_tasks = {
  tasks_cancellation : cancellation_token;
  tasks_close : unit -> unit;
  tasks_wait : unit -> unit;
  tasks_spawn : (unit -> unit) -> unit;
  tasks_token : unit -> (unit -> unit);
  (* token() guard drop *)
}

let reviewer_tasks_create ~close ~wait ~spawn ~token =
  { tasks_cancellation = cancellation_token_create ();
    tasks_close = close;
    tasks_wait = wait;
    tasks_spawn = spawn;
    tasks_token = token }

(* ReviewerSession host record: context/snapshot. *)
type ('session, 'context, 'snapshot) reviewer_session_ops = {
  session_context : 'session -> 'context;
  session_snapshot : 'session -> 'snapshot option;
}

type review_session_result = {
  result_outcome : G.guardian_review_session_outcome;
  result_disposition : G.session_disposition;
  result_analytics : M.analytics_result;
}

(* ReviewerRequest host record; requires_fresh_session defaults to
   false upstream. *)
type ('session, 'setup, 'context) reviewer_request = {
  request_setup : unit -> 'setup;
  request_context : 'session option -> 'context;
  request_requires_fresh_session : bool;
  request_deadline : review_deadline;
  request_cancellation : cancellation_token option;
  request_run : 'session -> M.session_kind -> review_session_result;
}

let reviewer_request_default_requires_fresh_session = false

type ('session, 'context) trunk = {
  trunk_id : int;
  trunk_session : 'session;
  trunk_review_lock_busy : bool ref; (* Semaphore(1) *)
  trunk_cancellation : cancellation_token;
  trunk_rollback : bool ref;
}

(* Drop for Trunk cancels its session token. *)
let trunk_drop trunk = cancellation_token_cancel trunk.trunk_cancellation

type ('session, 'setup, 'context, 'snapshot) reviewer_pool = {
  pool_trunk : ('session, 'context) trunk option ref;
  pool_runtime : reviewer_tasks;
  pool_spawn :
    'setup ->
    'context ->
    M.session_kind ->
    'snapshot option ->
    cancellation_token ->
    ('session, string) result;
  pool_ops : ('session, 'context, 'snapshot) reviewer_session_ops;
  pool_clock_ms : unit -> int;
  pool_next_trunk_id : int ref;
}

let reviewer_pool_new ~runtime ~spawn ~ops ~clock_ms =
  { pool_trunk = ref None;
    pool_runtime = runtime;
    pool_spawn = spawn;
    pool_ops = ops;
    pool_clock_ms = clock_ms;
    pool_next_trunk_id = ref 0 }

let reviewer_pool_make_trunk pool session cancellation =
  incr pool.pool_next_trunk_id;
  { trunk_id = !(pool.pool_next_trunk_id);
    trunk_session = session;
    trunk_review_lock_busy = ref false;
    trunk_cancellation = cancellation;
    trunk_rollback = ref false }

let reviewer_pool_trunk pool =
  Option.map (fun trunk -> trunk.trunk_session) !(pool.pool_trunk)

(* try_acquire_owned on the one-permit review semaphore. *)
let trunk_try_acquire trunk =
  if !(trunk.trunk_review_lock_busy) then None
  else (
    trunk.trunk_review_lock_busy := true;
    Some trunk)

let trunk_permit_drop trunk = trunk.trunk_review_lock_busy := false

(* prewarm: spawn outside the lock, install only if still
   uncancelled and no review won the startup race; a losing
   session's drop guard cancels its token. *)
let reviewer_pool_prewarm pool ~setup ~context =
  let cancellation =
    cancellation_token_child pool.pool_runtime.tasks_cancellation
  in
  let guard = drop_guard_of cancellation in
  match
    pool.pool_spawn setup context M.Trunk_new None cancellation
  with
  | Error _ as error ->
      drop_guard_drop guard;
      error
  | Ok session ->
      let installed =
        if
          (not (cancellation_token_is_cancelled cancellation))
          && !(pool.pool_trunk) = None
        then (
          drop_guard_disarm guard;
          pool.pool_trunk :=
            Some (reviewer_pool_make_trunk pool session cancellation);
          true)
        else false
      in
      if not installed then drop_guard_drop guard;
      Ok ()

let reviewer_pool_shutdown pool =
  cancellation_token_cancel pool.pool_runtime.tasks_cancellation;
  (match !(pool.pool_trunk) with
   | Some trunk ->
       pool.pool_trunk := None;
       trunk_drop trunk
   | None -> ());
  pool.pool_runtime.tasks_close ();
  pool.pool_runtime.tasks_wait ()

let reviewer_pool_review_ephemeral pool request context snapshot =
  let cancellation =
    cancellation_token_child pool.pool_runtime.tasks_cancellation
  in
  let lifetime = drop_guard_of cancellation in
  let finish result =
    drop_guard_drop lifetime;
    result
  in
  match
    run_before_review_deadline request.request_deadline
      request.request_cancellation ~now_ms:pool.pool_clock_ms (fun () ->
        pool.pool_spawn (request.request_setup ()) context
          M.Ephemeral_forked snapshot cancellation)
  with
  | Error outcome -> finish (outcome, analytics_without_session ())
  | Ok (Error message) ->
      finish
        (G.Session_prompt_build_failed message, analytics_without_session ())
  | Ok (Ok session) ->
      let result = request.request_run session M.Ephemeral_forked in
      finish (result.result_outcome, result.result_analytics)

(* review: selection and spawning stay serialized under the trunk
   lock; busy or incompatible trunks fork an ephemeral session. *)
let reviewer_pool_review pool request =
  let requires_fresh_session = request.request_requires_fresh_session in
  let spawned_trunk = ref false in
  let selection =
    run_before_review_deadline request.request_deadline
      request.request_cancellation ~now_ms:pool.pool_clock_ms (fun () ->
        let snapshot = ref None in
        let context =
          request.request_context
            (Option.map
               (fun trunk -> trunk.trunk_session)
               !(pool.pool_trunk))
        in
        (* Claim cached reviewers before validating them. *)
        let reserved_permit =
          match !(pool.pool_trunk) with
          | Some trunk -> trunk_try_acquire trunk
          | None -> None
        in
        let reserved_permit = ref reserved_permit in
        (match !(pool.pool_trunk) with
         | Some trunk
           when (requires_fresh_session
                || cancellation_token_is_cancelled trunk.trunk_cancellation
                || pool.pool_ops.session_context trunk.trunk_session
                   <> context
                || !(trunk.trunk_rollback))
                && !reserved_permit <> None ->
             if (not requires_fresh_session)
                && (not
                      (cancellation_token_is_cancelled
                         trunk.trunk_cancellation))
                && pool.pool_ops.session_context trunk.trunk_session
                   = context
                && !(trunk.trunk_rollback)
             then
               snapshot :=
                 pool.pool_ops.session_snapshot trunk.trunk_session;
             pool.pool_trunk := None;
             trunk_drop trunk;
             (match !reserved_permit with
              | Some permit ->
                  trunk_permit_drop permit;
                  reserved_permit := None
              | None -> ())
         | _ -> ());
        let spawn_result =
          if !(pool.pool_trunk) <> None then Ok ()
          else
            let cancellation =
              cancellation_token_child pool.pool_runtime.tasks_cancellation
            in
            let lifetime = drop_guard_of cancellation in
            match
              run_before_review_deadline request.request_deadline
                request.request_cancellation ~now_ms:pool.pool_clock_ms
                (fun () ->
                  pool.pool_spawn (request.request_setup ()) context
                    M.Trunk_new !snapshot cancellation)
            with
            | Error outcome ->
                drop_guard_drop lifetime;
                Error (outcome, analytics_without_session ())
            | Ok (Error message) ->
                drop_guard_drop lifetime;
                Error
                  ( G.Session_prompt_build_failed message,
                    analytics_without_session () )
            | Ok (Ok session) ->
                let trunk =
                  reviewer_pool_make_trunk pool session cancellation
                in
                (* Reserve the first review before others can see it. *)
                (match trunk_try_acquire trunk with
                 | Some permit ->
                     reserved_permit := Some permit;
                     drop_guard_disarm lifetime;
                     pool.pool_trunk := Some trunk;
                     spawned_trunk := true;
                     Ok ()
                 | None ->
                     drop_guard_drop lifetime;
                     Error
                       ( G.Session_prompt_build_failed
                           "semaphore acquire failed",
                         analytics_without_session () ))
        in
        match spawn_result with
        | Error _ as error -> error
        | Ok () -> Ok (!(pool.pool_trunk), context, !reserved_permit))
  in
  match selection with
  | Error outcome -> (outcome, analytics_without_session ())
  | Ok (Error pair) -> pair
  | Ok (Ok (None, _, _)) ->
      ( G.Session_completed
          (Error "guardian review session was not available after spawn"),
        analytics_without_session () )
  | Ok (Ok (Some trunk, context, reserved_permit)) ->
      if pool.pool_ops.session_context trunk.trunk_session <> context
         || (requires_fresh_session && not !spawned_trunk)
      then reviewer_pool_review_ephemeral pool request context None
      else
        match reserved_permit with
        | None ->
            reviewer_pool_review_ephemeral pool request context
              (pool.pool_ops.session_snapshot trunk.trunk_session)
        | Some permit ->
            let kind =
              if !spawned_trunk then M.Trunk_new else M.Trunk_reused
            in
            (* Dropping a review before it drains must not leave a
               reusable agent. *)
            let review_lifetime = drop_guard_of trunk.trunk_cancellation in
            let result = request.request_run trunk.trunk_session kind in
            if result.result_disposition = G.Disposition_rollback then
              (* Publish retirement before releasing the permit. *)
              trunk.trunk_rollback := true;
            if result.result_disposition <> G.Disposition_discard then
              drop_guard_disarm review_lifetime
            else drop_guard_drop review_lifetime;
            trunk_permit_drop permit;
            if result.result_disposition = G.Disposition_discard then begin
              match !(pool.pool_trunk) with
              | Some current when current.trunk_id = trunk.trunk_id ->
                  pool.pool_trunk := None;
                  trunk_drop current
              | _ -> ()
            end;
            (result.result_outcome, result.result_analytics)

(* ---- review.rs + routing.rs ---- *)

type event_msg =
  | Event_guardian_assessment of guardian_assessment_event
  | Event_guardian_warning of string

type error_event = {
  error_message : string;
  error_codex_error_info : G.codex_error_info option;
  error_misalignment : string option;
}

(* ReviewHost host record; start_shadow defaults to None. *)
type ('prepared, 'evidence) review_host = {
  host_permissions : unit -> string option;
  host_servicing_turn : unit -> (string * string option) option;
  (* turn_id, model specialty *)
  host_validate_action :
    unit -> (string * string option, A.review_decision) result;
  host_start_shadow :
    string ->
    guardian_review_reason ->
    (drop_guard * P.cohort_sample) option;
  host_prepare :
    string ->
    guardian_review_reason ->
    review_deadline ->
    cancellation_token ->
    ('prepared * review_report, A.review_decision) result;
  host_attempt :
    'prepared ->
    review_deadline ->
    cancellation_token ->
    G.guardian_review_outcome * M.analytics_result * 'evidence option;
  host_cached_approval_context : 'prepared -> string option;
  host_emit : event_msg -> unit;
  host_record_evidence :
    'prepared -> 'evidence -> guardian_assessment_event -> unit;
  host_interrupt : string -> event_msg -> error_event -> unit;
}

let review_host_default_start_shadow _approval_id _reason = None

(* run_with_pending_shadow: cancel the shadow if the live review
   is interrupted; once the live outcome is ready, let the shadow
   finish independently (disarm).  [cancelled_before_live_ready]
   is the scheduler's ready order. *)
let run_with_pending_shadow live cancellation guard
    ~cancelled_before_live_ready =
  match guard with
  | None -> live ()
  | Some guard ->
      if cancelled_before_live_ready
         || cancellation_token_is_cancelled cancellation
      then (
        drop_guard_drop guard;
        live ())
      else
        let result = live () in
        if cancellation_token_is_cancelled cancellation then
          drop_guard_drop guard
        else drop_guard_disarm guard;
        result

type approval_contributor_decision =
  | Contributor_reviewed of A.review_decision
  | Contributor_allow
  | Contributor_ask_user
  | Contributor_none

type approval_decision_input = {
  input_model_slug : string;
  input_serving_assessment : bool option;
  input_permissions : string option;
  input_approval_id : string;
  input_tool_call_id : string option;
  input_action : string;
  input_thread_id : string;
  input_category : string;
  input_approval_policy : A.ask_for_approval;
  input_approvals_reviewer : G.approvals_reviewer;
  input_require_guardian : bool;
  input_require_fresh_review : bool;
  input_full_access : bool;
}

type ('prepared, 'evidence) review_request = {
  req_model_slug : string;
  req_model_specialty : string option;
  req_turn_id : string;
  req_serving_assessment : bool option;
  req_host : ('prepared, 'evidence) review_host;
  req_approval_id : string;
  req_tool_call_id : string option;
  req_action : string option;
  req_thread_id : string;
  req_denials_store : review_denials extension_slot;
  req_blocking : review_blocking option;
  req_runtime : reviewer_tasks option;
  req_guardian_v2_enabled : bool;
  req_category : string;
  req_approval_policy : A.ask_for_approval;
  req_approvals_reviewer : G.approvals_reviewer;
  req_require_guardian : bool;
  req_require_synchronous_review : bool;
  req_model_requires_review : bool;
  req_async_enabled : bool;
  req_retried : bool;
  req_escalated_exec : bool;
  req_full_access : bool;
  mutable req_cancellation : cancellation_token;
  req_timeout_ms : int option;
  req_host_deadline : review_deadline option;
  req_telemetry : M.telemetry_sink;
  req_log_assessments : bool;
  req_rejection_instructions : string;
  req_clock_ms : unit -> int;
  req_wall_ms : unit -> int;
  req_jitter : unit -> float;
  req_yield_now : unit -> unit;
  req_sleep_until_ms : int -> unit;
  req_is_current_model : unit -> bool;
  req_registry_decide :
    approval_decision_input -> approval_contributor_decision;
  req_track_guardian_review :
    guardian_review_track_context ->
    M.analytics_result ->
    int ->
    int ->
    unit;
  req_track_guardian_v2_fast_decision :
    string -> string option -> unit;
  (* turn_id, item_id *)
  req_guardian_assessment_log :
    guardian_assessment_event -> G.guardian_assessment_outcome option -> unit;
  req_probe_log : (string * string) list -> unit;
  req_shadow_analytics :
    M.analytics_result -> P.shadow_analytics;
  req_start_decision_timer : unit -> unit -> unit;
}

let routes_approval_policy_to_guardian policy reviewer =
  (match policy with
   | A.On_request | A.Granular _ -> true
   | A.Unless_trusted | A.Never -> false)
  && reviewer = G.Reviewer_auto_review

type ('prepared, 'evidence) evaluated_review = {
  evaluated_prepared : 'prepared;
  evaluated_report : review_report;
  evaluated_outcome : G.guardian_review_outcome;
  evaluated_analytics : M.analytics_result;
  evaluated_evidence : 'evidence option;
}

type async_approval = {
  async_scored_context : string;
  async_ready_before_review : bool;
}

(* ReviewRequest::evaluate *)
let review_request_evaluate request reason async_approval deadline =
  let host_deadline = request.req_host_deadline in
  match
    request.req_host.host_prepare request.req_approval_id reason deadline
      request.req_cancellation
  with
  | Error _ as error -> error
  | Ok (prepared, report) ->
      (match review_report_started_event report with
       | Some event ->
           request.req_host.host_emit (Event_guardian_assessment event)
       | None -> ());
      let cancellation = cancellation_token_child request.req_cancellation in
      let attempts = ref 0 in
      let run_review () =
        run_with_retry
          { limits_max_attempts = max_review_attempts;
            limits_deadline = deadline }
          (Some cancellation) (Some request.req_telemetry)
          ~now_ms:request.req_clock_ms ~jitter:request.req_jitter
          ~yield_now:request.req_yield_now
          ~sleep_until_ms:request.req_sleep_until_ms
          (fun attempt_deadline ->
            incr attempts;
            with_root_evidence_limits host_deadline cancellation (fun () ->
                request.req_host.host_attempt prepared attempt_deadline
                  cancellation))
      in
      let validate scored =
        let current =
          request.req_host.host_cached_approval_context prepared
        in
        if current <> Some scored
           || cancellation_token_is_cancelled request.req_cancellation
        then Some (G.Outcome_error G.Review_cancelled)
        else if
          review_deadline_is_elapsed ~now_ms:(request.req_clock_ms ())
            deadline
        then Some (G.Outcome_error G.Review_timeout)
        else if request.req_is_current_model () then
          (* A model switch invalidates only the score. *)
          Some G.Outcome_cached_approval
        else None
      in
      let outcome, analytics, evidence =
        match async_approval with
        | Some async when async.async_ready_before_review -> (
            match validate async.async_scored_context with
            | None -> run_review ()
            | Some outcome ->
                cancellation_token_cancel cancellation;
                (match request.req_runtime with
                 | Some runtime ->
                     (* Keep driving the same attempt under the
                        tracker; final metadata is unavailable. *)
                     runtime.tasks_spawn (fun () -> ignore (run_review ()));
                     ( outcome,
                       { (analytics_without_session ()) with
                         M.attempt_count = !attempts },
                       None )
                 | None ->
                     (* Inline cleanup can invalidate the approval. *)
                     let _, analytics, _ = run_review () in
                     let outcome =
                       if outcome = G.Outcome_cached_approval then
                         Option.value
                           (validate async.async_scored_context)
                           ~default:(G.Outcome_error G.Review_cancelled)
                       else outcome
                     in
                     (outcome, analytics, None)))
        | _ -> run_review ()
      in
      (* A timed-out second sample can still return the first denial. *)
      let denied =
        match outcome with
        | G.Outcome_completed assessment -> assessment.G.outcome = G.Deny
        | _ -> false
      in
      let outcome =
        if host_deadline <> None
           && cancellation_token_is_cancelled request.req_cancellation
        then G.Outcome_error G.Review_cancelled
        else if (not denied)
                &&
                match host_deadline with
                | Some host_deadline ->
                    review_deadline_is_elapsed
                      ~now_ms:(request.req_clock_ms ()) host_deadline
                | None -> false
        then G.Outcome_error G.Review_timeout
        else outcome
      in
      Ok
        { evaluated_prepared = prepared;
          evaluated_report = report;
          evaluated_outcome = outcome;
          evaluated_analytics = analytics;
          evaluated_evidence = evidence }

(* ReviewRequest::cached_approval (routing.rs) *)
let review_request_cached_approval request =
  match request.req_host.host_validate_action () with
  | Error decision -> decision
  | Ok (turn_id, item_id) ->
      if cancellation_token_is_cancelled request.req_cancellation then
        A.Abort
      else if
        match request.req_host_deadline with
        | Some deadline ->
            review_deadline_is_elapsed ~now_ms:(request.req_clock_ms ())
              deadline
        | None -> false
      then A.Timed_out
      else (
        if request.req_guardian_v2_enabled then
          request.req_track_guardian_v2_fast_decision turn_id item_id;
        (match request.req_host.host_servicing_turn () with
         | Some (servicing_turn_id, _) ->
             review_denials_record_non_denial
               (review_denials_for_thread request.req_denials_store)
               ~turn_id:servicing_turn_id
         | None -> ());
        A.Approved)

let shadow_outcome_of_guardian = function
  | G.Outcome_completed assessment ->
      P.Outcome_completed
        (match assessment.G.outcome with G.Allow -> M.Allow | G.Deny -> M.Deny)
  | G.Outcome_cached_approval -> P.Outcome_cached_approval
  | G.Outcome_error G.Review_cancelled ->
      P.Outcome_error P.Review_error_cancelled
  | G.Outcome_error error ->
      P.Outcome_error
        (P.Review_error_other
           (failure_reason_of_guardian
              (G.guardian_review_failure_reason error)))

(* SynchronousApprovalReviewer::review *)
let review_request_review request reason async_approval
    ~cancelled_before_live_ready =
  if async_approval = None then
    request.req_telemetry.M.counter "codex.guardian.review.route" 1
      [ ("route", "required_sync");
        ("reason", guardian_review_reason_tag reason) ];
  let guard, baseline =
    if cancellation_token_is_cancelled request.req_cancellation then
      (None, None)
    else
      match
        request.req_host.host_start_shadow request.req_approval_id reason
      with
      | Some (guard, sample) -> (Some guard, Some sample)
      | None -> (None, None)
  in
  let deadline =
    match request.req_host_deadline with
    | Some deadline -> deadline
    | None ->
        review_deadline_from_timeout ~now_ms:(request.req_clock_ms ())
          request.req_timeout_ms
  in
  let live () =
    review_request_evaluate request reason async_approval deadline
  in
  match
    run_with_pending_shadow live request.req_cancellation guard
      ~cancelled_before_live_ready
  with
  | Error decision ->
      let decision =
        match request.req_host_deadline with
        | Some host_deadline
          when review_deadline_is_elapsed
                 ~now_ms:(request.req_clock_ms ()) host_deadline ->
            A.Timed_out
        | _ -> decision
      in
      (match baseline with
       | Some sample ->
           P.cohort_sample_preparation_failed sample
             (match decision with
              | A.Abort -> P.Decision_abort
              | A.Timed_out -> P.Decision_timed_out
              | _ -> P.Decision_other)
             (match deadline with
              | Deadline_at_ms at -> P.Deadline_at_ms at
              | Deadline_unlimited -> P.Deadline_unlimited)
             ~now_ms:(request.req_clock_ms ())
       | None -> ());
      Some decision
  | Ok evaluated ->
      let completed_at_ms = request.req_wall_ms () in
      let cached_approval =
        evaluated.evaluated_outcome = G.Outcome_cached_approval
      in
      (match baseline with
       | Some sample ->
           P.cohort_sample_finish sample
             (shadow_outcome_of_guardian evaluated.evaluated_outcome)
             (request.req_shadow_analytics evaluated.evaluated_analytics)
       | None -> ());
      let completed, elapsed_ms =
        review_report_complete evaluated.evaluated_report
          evaluated.evaluated_outcome
          ~require_guardian:request.req_require_guardian
          ~rejection_instructions:request.req_rejection_instructions
          ~now_ms:(request.req_clock_ms ())
          ~completed_at_ms:(max 0 completed_at_ms)
          evaluated.evaluated_analytics
      in
      request.req_probe_log
        [ ("stage", "sync_guardian");
          ("thread_id", request.req_thread_id);
          ("turn_id", request.req_turn_id);
          ("call_id", Option.value request.req_tool_call_id ~default:"");
          ("review_id", request.req_approval_id);
          ("model", request.req_model_slug);
          ( "guardian_context_mode",
            Option.value
              completed.completion_analytics.M.guardian_context_mode
              ~default:"not_reported" );
          ( "sync_outcome",
            if cached_approval then "async_approval"
            else if completed.completion_assessment_outcome <> None then
              "completed"
            else "failure" );
          ( "sync_decision",
            match completed.completion_assessment_outcome with
            | Some G.Allow -> "allow"
            | Some G.Deny -> "deny"
            | None -> "not_reported" );
          ( "failure_reason",
            M.failure_reason_tag
              completed.completion_analytics.M.failure_reason ) ];
      if request.req_log_assessments && not cached_approval then
        (match completed.completion_event with
         | Some event ->
             request.req_guardian_assessment_log event
               completed.completion_assessment_outcome
         | None -> ());
      review_report_track evaluated.evaluated_report
        ~telemetry:request.req_telemetry
        ~track_guardian_review:request.req_track_guardian_review
        completed.completion_analytics
        ~completed_at_ms:(max 0 completed_at_ms) ~elapsed_ms;
      (match completed.completion_warning with
       | Some message ->
           request.req_host.host_emit (Event_guardian_warning message)
       | None -> ());
      (match
         ( completed.completion_assessment_outcome,
           evaluated.evaluated_evidence,
           completed.completion_event )
       with
       | Some _, Some evidence, Some event ->
           request.req_host.host_record_evidence
             evaluated.evaluated_prepared evidence event
       | _ -> ());
      (match completed.completion_event with
       | Some event ->
           request.req_host.host_emit (Event_guardian_assessment event)
       | None -> ());
      if cached_approval then
        Some (review_request_cached_approval request)
      else (
        (match request.req_host.host_servicing_turn () with
         | Some (turn_id, model_specialty) ->
             let denials =
               review_denials_for_thread request.req_denials_store
             in
             if completed.completion_assessment_outcome = Some G.Deny then
               match
                 review_denials_record_denial denials ~turn_id
                   ~model_specialty
               with
               | Some message ->
                   request.req_telemetry.M.counter
                     "codex.guardian.denial_limit_reached" 1 [];
                   request.req_host.host_interrupt turn_id
                     (Event_guardian_warning message)
                     { error_message = message;
                       error_codex_error_info = Some G.Err_too_many_denials;
                       error_misalignment = None }
               | None -> ()
             else review_denials_record_non_denial denials ~turn_id
         | None -> ());
        completed.completion_decision)

(* ReviewRequest::decide (routing.rs) *)
let review_request_decide request =
  let timer_drop = request.req_start_decision_timer () in
  let blocking_guard =
    Option.map review_blocking_enter request.req_blocking
  in
  let runtime = request.req_runtime in
  let task_drop =
    Option.map (fun runtime -> runtime.tasks_token ()) runtime
  in
  Fun.protect
    ~finally:(fun () ->
      (match blocking_guard with
       | Some guard -> blocking_guard_drop guard
       | None -> ());
      (match task_drop with Some drop -> drop () | None -> ());
      timer_drop ())
    (fun () ->
      if
        match runtime with
        | Some runtime ->
            cancellation_token_is_cancelled runtime.tasks_cancellation
        | None -> false
      then Some A.Abort
      else
        let cancellation =
          cancellation_token_child request.req_cancellation
        in
        let cancel_on_drop = drop_guard_of cancellation in
        request.req_cancellation <- cancellation;
        Fun.protect
          ~finally:(fun () -> drop_guard_drop cancel_on_drop)
          (fun () ->
            let decision () =
              if request.req_full_access then
                Some
                  (match request.req_host.host_validate_action () with
                   | Ok _ -> A.Approved
                   | Error decision -> decision)
              else
                match request.req_action with
                | None ->
                    Some
                      (A.denied
                         "automatic approval review could not prepare the \
                          action")
                | Some action ->
                    let permissions = request.req_host.host_permissions () in
                    let require_fresh_review =
                      request.req_require_synchronous_review
                      || (request.req_model_requires_review
                          && not request.req_async_enabled)
                      || cancellation_token_is_cancelled cancellation
                      || request.req_retried || request.req_escalated_exec
                    in
                    let input =
                      { input_model_slug = request.req_model_slug;
                        input_serving_assessment =
                          request.req_serving_assessment;
                        input_permissions = permissions;
                        input_approval_id = request.req_approval_id;
                        input_tool_call_id = request.req_tool_call_id;
                        input_action = action;
                        input_thread_id = request.req_thread_id;
                        input_category = request.req_category;
                        input_approval_policy = request.req_approval_policy;
                        input_approvals_reviewer =
                          request.req_approvals_reviewer;
                        input_require_guardian = request.req_require_guardian;
                        input_require_fresh_review = require_fresh_review;
                        input_full_access = request.req_full_access }
                    in
                    (match request.req_registry_decide input with
                     | Contributor_reviewed decision -> Some decision
                     | Contributor_allow when not require_fresh_review ->
                         Some (review_request_cached_approval request)
                     | Contributor_allow ->
                         review_request_review request Reason_fresh_required
                           None ~cancelled_before_live_ready:false
                     | Contributor_ask_user
                       when not request.req_require_guardian ->
                         None
                     | Contributor_none
                       when (not request.req_require_guardian)
                            && not
                                 (routes_approval_policy_to_guardian
                                    request.req_approval_policy
                                    request.req_approvals_reviewer) ->
                         None
                     | Contributor_none | Contributor_ask_user ->
                         review_request_review request Reason_policy None
                           ~cancelled_before_live_ready:false)
            in
            let result =
              with_root_evidence_limits request.req_host_deadline
                cancellation decision
            in
            (* Parent stop cancels the child, then reporting and
               cleanup still finish before Abort is returned. *)
            let runtime_cancelled =
              match runtime with
              | Some runtime ->
                  cancellation_token_is_cancelled runtime.tasks_cancellation
              | None -> false
            in
            if runtime_cancelled then
              cancellation_token_cancel cancellation;
            if cancellation_token_is_cancelled cancellation
               || runtime_cancelled
            then Some A.Abort
            else result))
