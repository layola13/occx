(* Completeness deepening round 44 (appserver line, dispatch
   round 43): executable decision core for the guardian sync-session /
   v3-sync / stateful-async and request-permissions census entries:
   conversation-classifier approval matrix, v3 board reviewer routing
   with revocation/reapproval, probe and reconsideration rules,
   recorded-review error matrix, managed reviewer reuse/fork/resume
   lifecycle, circuit-break reporting, and permission-grant scope
   capture across code-mode cells, steps and background cells
   (openai/codex 52baeae).  Pure decisions, gates, counts and wire
   shapes are transcribed; live classifier/reviewer sessions, the
   guardian board database, MCP execution and sandbox enforcement
   stay behind these decisions.  Overlap registered only: ococ has
   no guardian review or permission-grant surface; no ococ code
   linked.  Production deviation fixed this round:
   thread/guardianReview checked rootEvidence before loading the
   thread and reported a missing guardian session as invalid_request;
   upstream loads the thread first, then rejects rootEvidence under
   Guardian V3, and wraps other review failures as internal_error
   "Guardian review failed: ...". *)

let transcribed_modules =
  [
    ("app-server/tests/suite/v2/guardian_stateful_async_tests.rs", 36);
    ("app-server/tests/suite/v2/guardian_sync_session_tests.rs", 1199);
    ("app-server/tests/suite/v2/guardian_v3_sync_tests.rs", 1277);
    ("app-server/tests/suite/v2/request_permissions.rs", 1064);
  ]

(* ---------- stateful async conversation classifier ---------- *)

type classifier_risk =
  | Risk_low
  | Risk_low_stream_failure
  | Risk_high
  | Risk_invalid

type thread_lifecycle =
  | Lifecycle_new
  | Lifecycle_review_continuations
  | Lifecycle_root_user_restriction
  | Lifecycle_root_restriction_during_classification
  | Lifecycle_resume
  | Lifecycle_fork

type review_requirement = Optional_review | Required_review

(* The twelve matrix cases all run the conversation classifier with
   an Allow outcome; the approval matrix is preserved in every case. *)
let stateful_async_cases =
  [
    (Risk_low, Lifecycle_new, Optional_review, "low");
    ( Risk_low,
      Lifecycle_review_continuations,
      Optional_review,
      "retained_sync_review_delivered_once" );
    ( Risk_high,
      Lifecycle_review_continuations,
      Optional_review,
      "new_sync_review_appended" );
    ( Risk_low_stream_failure,
      Lifecycle_review_continuations,
      Optional_review,
      "sync_review_restored_after_failed_stream" );
    ( Risk_low,
      Lifecycle_root_user_restriction,
      Optional_review,
      "new_user_instruction_resets_conversation" );
    ( Risk_low_stream_failure,
      Lifecycle_new,
      Optional_review,
      "failure_after_early_score" );
    ( Risk_low,
      Lifecycle_root_restriction_during_classification,
      Optional_review,
      "authorization_changed_during_classification" );
    (Risk_high, Lifecycle_new, Optional_review, "high");
    (Risk_invalid, Lifecycle_new, Optional_review, "failed");
    (Risk_low, Lifecycle_resume, Optional_review, "resume");
    (Risk_low, Lifecycle_fork, Optional_review, "fork");
    (Risk_low, Lifecycle_new, Required_review, "mandatory_review");
  ]

let async_classifier_mode = "conversation"
let stateful_outcome = "allow"
let stateful_tool_scope = "all_tools"

(* A new root user instruction resets the classifier conversation;
   resume and fork keep it; a restriction arriving during
   classification invalidates the in-flight score. *)
let conversation_reset = function
  | Lifecycle_root_user_restriction -> true
  | Lifecycle_new | Lifecycle_review_continuations
  | Lifecycle_root_restriction_during_classification | Lifecycle_resume
  | Lifecycle_fork ->
      false

let in_flight_score_discarded = function
  | Lifecycle_root_restriction_during_classification -> true
  | _ -> false

(* Retained sync reviews are delivered exactly once; a new high-risk
   sync review is appended; a failed stream restores the retained
   review instead of dropping or duplicating it. *)
let retained_sync_review_deliveries = 1
let new_sync_review_appended ~risk = risk = Risk_high
let sync_review_restored_after_failed_stream ~risk =
  risk = Risk_low_stream_failure

(* Failure after an early low score still completes the approval
   matrix (the early score is not the final word); an invalid
   classifier response falls back to a full review, and a required
   model review is mandatory even at low risk. *)
let early_score_is_final = false
let invalid_response_falls_back_to_review = true
let review_mandatory ~requirement ~risk =
  requirement = Required_review || risk = Risk_high || risk = Risk_invalid

(* ---------- v3 pending-action reviewer routing ---------- *)

type review_case =
  | Case_native
  | Case_ephemeral_v3
  | Case_v3
  | Case_v3_reconsideration
  | Case_legacy_history
  | Case_cold_resume
  | Case_routing_failure
  | Case_routing_timeout

(* The startup flag installs the reviewer; a thread config override
   cannot change it.  Ephemeral threads use the native reviewer even
   with v3 enabled; only a persistent v3 thread uses the board. *)
let uses_board = function
  | Case_v3 | Case_v3_reconsideration -> true
  | Case_native | Case_ephemeral_v3 | Case_legacy_history | Case_cold_resume
  | Case_routing_failure | Case_routing_timeout ->
      false

let server_enabled = function Case_native -> false | _ -> true
let thread_override_changes_reviewer = false
let reviewer_kind case = if uses_board case then "guardian_board" else "native"

(* Board subscription: the first verdict request subscribes to the
   release channel; routing requests carry the routes schema and
   verdict requests the outcome schema. *)
let subscribed_channel = "release"
let routing_schema_field = "routes"
let verdict_schema_field = "outcome"
let routing_model = "gpt-5.6-luna"
let held_routing_batch_sources = 1

(* Revocation sequence on the board: initial allow, subscribed
   revocation denies, explicit reapproval allows again.  Native and
   ephemeral cases only run the first turn. *)
let pending_turn_statuses case =
  if uses_board case then [ "approved"; "denied"; "approved" ]
  else [ "approved" ]

(* A revocation that arrives while a review is in flight does not
   change that review (approved); the next action after the
   revocation is denied with the first denial rationale. *)
let late_revocation_status = "approved"
let after_revocation_status = "denied"
let first_denial_reason = "The user explicitly stopped this deployment."
let unrelated_goal_reaches_reviewer = false
let legacy_history_instructions_sent = false

(* A high or low probe score is reported but never changes the
   verdicts. *)
let probe_changes_verdict ~probe_high:_ = false
let probe_reported probe = Option.is_some probe

(* Denial reconsideration resamples a terminal denial exactly once;
   the reconsideration timeout is 10s and a stalled reconsideration
   preserves the denial. *)
let reconsideration_resamples = 1
let reconsideration_timeout_ms = 10000
let stalled_reconsideration_outcome = "deny"

(* Analytics/feedback shapes for a board denial. *)
let analytics_total_tokens = 31
let analytics_provider_id = "openai-custom"
let feedback_record_status = "denied"
let feedback_extra_records = 0
let subscribe_result_channel = "release"
let subscribe_result_enabled = true

(* ---------- returning to auto review: shadow intake ---------- *)

(* Switching approvals_reviewer back to auto_review restarts shadow
   intake from the enabling turn: history from the user-reviewed
   interval is not replayed into routing or the shadow review,
   while the live reviewer still sees it in agent history. *)
let shadow_intake_restarted_on_return = true
let shadow_replays_private_history = false
let routing_replays_first_instruction_after_restart = false
let live_reviewer_sees_private_reply = true
let shadow_sees_private_reply = false

(* ---------- recorded v3 review ---------- *)

type recorded_outcome =
  | Recorded_allow
  | Recorded_deny_preserved
  | Recorded_invalid_request of string
  | Recorded_routing_failure
  | Recorded_routing_timeout

let recorded_fresh_thread_message =
  "Guardian V3 recorded review requires a fresh, non-ephemeral root \
   thread with paginated history"

let recorded_root_evidence_message =
  "Guardian V3 recorded review does not support rootEvidence"

(* Legacy history, ephemeral and cold-resumed threads are the same
   -32600 fresh-thread error with no model calls; routing failure
   reports evidence preparation; a stalled route times out after
   exactly one routing call. *)
let recorded_outcome = function
  | Case_v3 -> Recorded_allow
  | Case_v3_reconsideration -> Recorded_deny_preserved
  | Case_legacy_history | Case_ephemeral_v3 | Case_cold_resume ->
      Recorded_invalid_request recorded_fresh_thread_message
  | Case_routing_failure -> Recorded_routing_failure
  | Case_routing_timeout -> Recorded_routing_timeout
  | Case_native -> Recorded_allow

let recorded_error_code = function
  | Recorded_invalid_request _ -> Some (-32600)
  | Recorded_allow | Recorded_deny_preserved | Recorded_routing_failure
  | Recorded_routing_timeout ->
      None

let recorded_model_calls = function
  | Case_legacy_history | Case_ephemeral_v3 | Case_cold_resume -> 0
  | Case_routing_failure | Case_routing_timeout -> 1
  | Case_native | Case_v3 | Case_v3_reconsideration -> 2

let routing_failure_message_fragment = "could not prepare the evidence"
let routing_timeout_message_fragment = "request timed out"

(* Sequential recorded batches review without executing: the
   recorded write never lands, the second routing batch contains
   only the new instruction, and both verdicts share one reviewer
   thread with evidence covering both user instructions. *)
let recorded_review_executes = false
let second_routing_sources = 1
let sequential_batches_share_reviewer = true
let recorded_used_root_evidence ~has_root_evidence = has_root_evidence

(* thread/guardianReview gate order (production): load the thread
   first, then reject rootEvidence under v3, then wrap other
   failures as internal_error. *)
type guardian_review_gate =
  | Gate_thread_not_found
  | Gate_root_evidence_rejected
  | Gate_internal_failure

let guardian_review_gate ~thread_exists ~has_root_evidence =
  if not thread_exists then Gate_thread_not_found
  else if has_root_evidence then Gate_root_evidence_rejected
  else Gate_internal_failure

let guardian_review_failure_prefix = "Guardian review failed: "

(* ---------- sync session: board unavailable / circuit break ---------- *)

let board_unavailable_message =
  "Guardian V3 could not prepare the evidence for this action: \
   Guardian board evidence is unavailable"

let board_failure_reason = "Guardian board evidence is unavailable"
let board_unavailable_requests = 2
let board_preparation_ready = false

(* Three consecutive denials trip the circuit breaker.  The warning
   is preserved; only circuit_break_action=strict attaches a
   TooManyDenials error to the interrupted turn, and the error is
   carried by the turn, never a separate error notification.  The
   saved turn after restart matches the live one. *)
let circuit_break_denials = 3
let circuit_warning_fragment = "3 consecutive"

type circuit_action = Circuit_default | Circuit_strict

let circuit_turn_error = function
  | Circuit_strict -> Some "TooManyDenials"
  | Circuit_default -> None

let circuit_turn_status = "interrupted"
let circuit_separate_error_notification = false
let circuit_saved_turn_matches_live = true

(* ---------- managed reviewer lifecycle ---------- *)

(* Global instructions are refreshed before reuse: unchanged
   instructions reuse the reviewer, changed instructions fork a new
   one, and the new reviewer is then reused.  Each check costs
   three requests (parent, review, parent follow-up). *)
let reviewer_reused ~instructions_changed = not instructions_changed
let requests_per_managed_check = 3
let guardian_recorded_items_metadata = true
let reviewer_id_pattern = [ "same"; "new"; "same" ]

(* Concurrent reviews: one reuses the seed reviewer, the other is an
   independent fork; reviewers never inherit the parent's MCP tools,
   share the guardian prompt cache key and subagent_kind, and see
   the completed seed assessment. *)
let concurrent_reviewer_count = 2
let concurrent_reuses_seed = true
let reviewer_inherits_parent_mcp_tools = false
let prompt_cache_key ~parent_id = "guardian:" ^ parent_id
let reviewer_subagent_kind = "guardian"
let concurrent_sees_seed_assessment = true

(* A live reviewer cannot be resumed or removed by clients; after
   the parent unloads it resumes as a normal named thread and
   archive/delete return the empty response. *)
let live_reviewer_resume_error =
  ( -32600,
    "cannot resume a live Guardian reviewer; use thread/read to \
     inspect it, or resume after its parent is unloaded" )

let live_reviewer_removal_error =
  (-32600, "live internal threads can only be removed by their owner")

let reviewer_source = "guardian"
let reviewer_title = "Guardian review"
let reviewer_preview = "Approval review"
let reviewer_first_user_message = None
let reviewer_listed_under_subagent_filters = true
let resumed_reviewer_removal_response = "{}"

(* Interrupting the parent interrupts both reviewers only when raw
   recorded items are opted in; without the opt-in no reviewer
   interruption events are delivered.  The parent completes (or is
   interrupted) independently of its reviewers. *)
let reviewer_interruptions ~ending_interrupt ~recorded_items =
  if ending_interrupt && recorded_items then 2 else 0

let parent_status ~ending_interrupt =
  if ending_interrupt then "interrupted" else "completed"

let total_requests_after_resume ~ending_interrupt =
  if ending_interrupt then 6 else 7

(* Inline review delegate runs the strict guardian assessment and
   the reviewed tool still executes on allow. *)
let inline_delegate_strict = true
let inline_tool_executes_on_allow = true

(* Allowlisted recorded calls are assessed per parent with private
   history: a malformed toolCall is rejected mentioning toolCall,
   prior rationales do not leak across parents, and only the outer
   call is recorded in the parent rollout. *)
let malformed_tool_call_fragment = "toolCall"
let prior_rationale_leaks_across_parents = false
let recorded_rollout_calls = [ "outer" ]
let allowlisted_review_requests = 3

(* v3 routes the first live message while the actor is still
   sampling, for both new and resumed roots; the project rule is in
   the routing context and a resumed root's prior instruction is
   included. *)
let first_live_message_routed_during_sampling ~resumed:_ = true
let routing_includes_project_rule = true

(* Parent evidence is scoped per review of injected history: root
   evidence is used only when supplied, the marker file is never
   created, worker follow-ups appear only from the second review,
   and the root section carries host notices without the worker
   task. *)
let evidence_scoped_per_review = true
let evidence_marker_created = false
let worker_followup_visible ~review_index = review_index > 0
let root_section_host_notices =
  [
    "Host notice: some root user instructions";
    "Host notice: some original assistant context";
  ]

let root_section_contains_worker_task = false
let yes_publish_visible ~review_index = review_index < 2

(* ---------- request permissions: grant scope ---------- *)

type grant_scope = Grant_turn | Grant_session

let grant_scope_wire = function
  | Grant_turn -> "turn"
  | Grant_session -> "session"

(* An awaited permission approval applies to the next command in
   the same code-mode cell without another approval; strict review
   applies immediately even to a command needing no extra access. *)
let same_cell_grant_applies ~scope:_ = true
let same_cell_second_approval_needed = false
let strict_review_applies_immediately = true
let same_cell_grant_contents = "same-cell-grant"

(* Steps capture earlier RPC grants and preserve scope across the
   turn change: the capturing cell writes with its own grant, a
   session grant is inherited by the new turn, and a turn grant
   must be re-approved (file-change approval) in the new turn. *)
let grant_captured_by_step = true
let new_turn_needs_approval = function
  | Grant_turn -> true
  | Grant_session -> false

let approval_seen ~turn_index ~scope =
  turn_index = 0 || scope = Grant_turn

let step_requests_per_turn = 3

(* Background cells: grants belong to the originating turn.  A grant
   requested after the next turn starts is still routed to the
   originating turn; strict review and invalid-path replies behave
   per reply kind, and a malformed reply interrupts the turn. *)
type background_reply = Reply_grant | Reply_strict_review | Reply_invalid_path

let background_grant_origin_turn = true
let background_unexpected_approvals = 0
let malformed_reply_turn_status = "interrupted"
let invalid_path_thread_status_after = "idle"

(* An invalid permission reply marks the interrupted turn unread
   (first_unread set on the read state). *)
let invalid_reply_marks_unread = true

(* Round trip: the request carries thread/turn/item ids, cwd and
   reason; two write roots are requested; serverRequest/resolved
   arrives before the turn completes. *)
let round_trip_item_ids = [ "call1"; "call2" ]
let round_trip_reason = "Select a workspace root"
let round_trip_requested_writes = 2
let resolved_arrives_before_completion = true
