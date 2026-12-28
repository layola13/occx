(* Completeness deepening round 59 (appserver line, dispatch
   round 58): executable decision core for the thread listener,
   lifecycle, review and attachment census entries:
   thread_listener_shutdown_tests.rs (subscription grace restart,
   cancelled approval recipient, canonical-id list-state sharing,
   listener shutdown release, recovery-turn resume, revert
   interrupt settlement), message_processor_thread_lifecycle_tests
   (disconnected v2 child lifecycle in four cases),
   turn_interrupt_tests.rs (interrupt reply waits for the
   requested turn, late delegate completion),
   bespoke_event_handling.rs (guardian command notifications,
   inline review reasoning replay, request-permissions grants,
   multi-turn error completion), thread_archive.rs (archive
   without turns in both history modes, spawned-descendant
   archive/unarchive with child restore failure),
   thread_fork_multi_agent_tests.rs (empty-cutoff fork preserves
   the model-selected multi-agent version in four cases),
   attached_thread_tests.rs (saved attached upgrade/restart/
   delete in three recovery cases, conflicting filter
   rejection), review.rs (review turn and code-review item in
   three delivery cases, approval item id), thread_shell_command
   .rs (history exclusion, active-turn join, timeout),
   thread_sections.rs (move notification, ordered updates and
   restart, delete unassigns), thread_attachments.rs (unloaded
   listing and idempotent add, idempotent removal and
   reattachment, response-before-broadcast) and thread_queue.rs
   (queue start without id starts the head, three daybreak
   cases) (openai/codex 52baeae).  Pure decisions, gates, counts
   and wire shapes are transcribed; live runtimes, model turns,
   sqlite/rollout persistence, websocket broadcast and shell
   execution stay behind these decisions.  Overlap registered
   only: ococ has no app-server thread listener registry,
   review delegate, thread section/attachment store or queue
   surface; no ococ code linked.  Production deviations fixed
   this round: thread/fork accepted attachToSource combined
   with ephemeral or deferGoalContinuation (and reported the
   paginated-parent error first on legacy parents) instead of
   rejecting with "attachToSource cannot be combined with
   ephemeral or deferGoalContinuation", and thread/list
   accepted attachedToThreadId combined with parentThreadId or
   ancestorThreadId instead of rejecting with
   "attachedToThreadId cannot be combined with parentThreadId
   or ancestorThreadId". *)

let transcribed_modules =
  [
    ("app-server/src/request_processors/thread_listener_shutdown_tests.rs", 950);
    ("app-server/src/message_processor_thread_lifecycle_tests.rs", 838);
    ("app-server/src/request_processors/turn_interrupt_tests.rs", 323);
    ("app-server/src/bespoke_event_handling.rs", 4139);
    ("app-server/tests/suite/v2/thread_archive.rs", 990);
    ("app-server/tests/suite/v2/thread_fork_multi_agent_tests.rs", 151);
    ("app-server/tests/suite/v2/attached_thread_tests.rs", 402);
    ("app-server/tests/suite/v2/review.rs", 380);
    ("app-server/tests/suite/v2/thread_shell_command.rs", 632);
    ("app-server/tests/suite/v2/thread_sections.rs", 471);
    ("app-server/tests/suite/v2/thread_attachments.rs", 606);
    ("app-server/tests/suite/v2/thread_queue.rs", 1327);
  ]

(* ---------- thread listener shutdown ---------- *)

(* Subscription grace: while any observer remains there is no
   unload target.  When the owner leaves but an observer stays,
   the target is now+delay under PreserveSessionState; when the
   last observer leaves the grace restarts from that moment, so
   at owner+delay nothing is due and only a full further delay
   makes the Standard policy due.  Re-subscribing clears the
   target again. *)
type eviction_policy = Preserve_session_state | Standard

let unload_target ~observers ~now ~delay =
  if observers > 0 then None
  else Some (now + delay, Preserve_session_state)

let grace_due_policy ~last_observer_left_at ~now ~delay =
  if now >= last_observer_left_at + delay then Some Standard else None

(* A cancelled command approval completes to the current
   subscriber: the original connection saw the approval request,
   but after it unsubscribes and a resumed connection subscribes,
   the item/completed for the pending command goes to the
   resumed connection only. *)
let approval_request_recipient ~subscribers =
  match subscribers with first :: _ -> Some first | [] -> None

let cancelled_completion_recipient ~subscribers =
  match List.rev subscribers with last :: _ -> Some last | [] -> None

(* Only canonical-id resumes share list state: a loaded canonical
   resume proceeds under a held shared permit, an alias (same id
   without dashes) waits for shared resumes to finish, and a
   path resume waits for the exclusive writer and only then
   reports the stale path. *)
type resume_form = Canonical_id | Alias_id | Rollout_path

let resume_waits_for_list_state ~shared_permit_held ~writer_held = function
  | Canonical_id -> writer_held
  | Alias_id -> shared_permit_held || writer_held
  | Rollout_path -> writer_held

let stale_path_error = "stale path"

(* Listener shutdown releases the runtime and preserves other
   subscribers: the resume of a terminated runtime is rejected
   as closing, unsubscribe then answers notLoaded, the remaining
   subscribers stay subscribed, and a server-request resolution
   reaches the remaining connection.  The outstanding network
   prompt is resolved exactly once, and only when the listener
   was attached before shutdown. *)
let closing_resume_error thread_id =
  Printf.sprintf
    "thread %s is closing; retry thread/resume after the thread \
     is closed"
    thread_id

let unsubscribe_status_after_shutdown = "notLoaded"
let status_after_listener_shutdown = "notLoaded"

let network_prompt_resolutions ~attach_before_shutdown =
  if attach_before_shutdown then 1 else 0

let subscribers_after_unsubscribe ~subscribers ~leaving =
  List.filter (fun id -> id <> leaving) subscribers

(* Resume preserves a recovery turn before status publication:
   the recovery turn has a fresh id, the published status stays
   idle while it runs, the reconnecting client attaches before
   the turn ends (resume does not shut it down), and its
   completion is delivered to that client as completed with the
   daemon_recovery internal context in the model request. *)
let recovery_turn_id_distinct ~original_id ~recovery_id =
  original_id <> recovery_id

let status_during_recovery_turn = "idle"
let resume_shuts_down_recovery_turn = false
let recovery_context_kind = "daemon_recovery.internal_context"
let recovery_turn_trigger = "daemon_recovery"

(* Revert settles interrupts before replacing a runtime: the
   pending interrupt fails with the shutdown wording, the retired
   runtime rejects further interrupts even after late
   finalization flips core status back, the replacement is a
   fresh runtime built from the refreshed allowlist (not the
   settings captured at revert start), and it accepts interrupts
   again. *)
let pending_interrupt_shutdown_error =
  (-32603, "thread shut down before turn interruption completed")

let retired_runtime_interrupt_error =
  (-32600, "thread runtime is no longer accepting interrupts")

let replacement_reviewer ~allowlist_at_revert ~allowlist_at_replace
    ~requested =
  ignore allowlist_at_revert;
  if List.mem requested allowlist_at_replace then requested
  else match allowlist_at_replace with first :: _ -> first | [] -> requested

(* ---------- disconnected v2 child lifecycle ---------- *)

(* A spawned v2 child whose owner disconnects stays loaded while
   its turn runs (no thread/closed before completion) at both
   zero and one-second unload delay, then parent and child both
   release their runtimes.  Attachment waits for the old
   runtime cleanup that still owns the id.  A grandchild that
   attaches before its parent unloads only after the root
   disconnects, and its completion reaches the observer.  An
   ephemeral child that passes the idle deadline still accepts
   the parent follow-up with its earlier reply in context. *)
let child_stays_loaded_while_running ~unload_delay_secs =
  ignore unload_delay_secs;
  true

let attach_waits_for_old_cleanup ~pending_unload = pending_unload

let grandchild_unloads_after ~root_disconnected ~parent_unloaded =
  root_disconnected && parent_unloaded

let ephemeral_followup_preserves_context ~idle_deadline_passed =
  ignore idle_deadline_passed;
  true

let runtimes_released_after_disconnect ~parent_done ~child_done =
  parent_done && child_done

(* ---------- turn interrupt ---------- *)

(* The interrupt reply waits for the requested turn: an unknown
   or already-finished turn is "no active turn to interrupt", a
   review delegate that core has not announced yet is likewise
   not interruptible under the review turn id, and each accepted
   interrupt reply is delivered immediately before that turn's
   turn/completed, in terminal order, leaving no pending
   interrupts.  Late child activity never revives a finished
   turn.  The same holds whether the first turn came from
   turn/start, thread/queue/start or inline review startup. *)
type interrupt_origin = Turn_start | Queue_start | Inline_review_startup

let no_active_turn_error = (-32600, "no active turn to interrupt")

let interrupt_accepted ~active_turn_id ~requested_turn_id
    ~delegate_announced =
  match active_turn_id with
  | Some active -> active = requested_turn_id && delegate_announced
  | None -> false

let interrupt_reply_before_completed = true
let pending_interrupts_after_terminal = 0

let late_activity_revives_turn = false

(* A finished review delegate stays ineligible: while the
   delegate runs, interrupting it resolves to the review turn;
   once both turns complete, the mapping is gone. *)
let interrupt_terminal_turn ~delegate_running ~review_turn_id =
  if delegate_running then Some review_turn_id else None

(* ---------- bespoke event handling ---------- *)

(* Guardian command execution notifications wrap the review
   lifecycle: item/started (inProgress, plugin and script path
   preserved) precedes item/guardianApprovalReview/started;
   approval completes the review with decisionSource agent and
   no item/completed, denial also completes the item as
   declined with its completion timestamp; a missing target
   emits only the review-started with a null target item. *)
type guardian_outcome = Guardian_approved | Guardian_denied | Guardian_missing_target

let guardian_notification_sequence = function
  | Guardian_approved ->
      [ "item/started"; "item/guardianApprovalReview/started";
        "item/guardianApprovalReview/completed" ]
  | Guardian_denied ->
      [ "item/started"; "item/guardianApprovalReview/started";
        "item/guardianApprovalReview/completed"; "item/completed" ]
  | Guardian_missing_target -> [ "item/guardianApprovalReview/started" ]

let guardian_review_id item_id = "review-" ^ item_id
let guardian_decision_source = "agent"

let guardian_item_status = function
  | Guardian_approved -> None
  | Guardian_denied -> Some "declined"
  | Guardian_missing_target -> None

(* Inline review replays forwarded reasoning: the snapshot
   belongs to the delegate turn, and the reasoning item carries
   the summary accumulated from live deltas under the review
   turn id. *)
let inline_review_snapshot_turn ~review_turn_id ~delegate_turn_id =
  ignore review_turn_id;
  delegate_turn_id

let replayed_reasoning_summary ~started_summary ~deltas =
  started_summary @ deltas

(* Request-permissions grants deserialize network and file
   system roots; unknown top-level sections (macos) are ignored,
   the default scope is turn with strict auto review off. *)
type permission_grant = {
  network_enabled : bool option;
  read_roots : string list option;
  write_roots : string list option;
  grant_scope : string;
  strict_auto_review : bool;
}

let permission_grant ~network_enabled ~read_roots ~write_roots =
  { network_enabled; read_roots; write_roots; grant_scope = "turn";
    strict_auto_review = false }

(* Multi-turn error completion: each turn keeps its own error,
   completions arrive in completion order as failed, and a turn
   without a recorded error completes cleanly with no extra
   messages. *)
let completed_turn_status ~recorded_error =
  match recorded_error with Some _ -> "failed" | None -> "completed"

(* ---------- thread archive ---------- *)

(* Archiving a thread without turns, in either history mode:
   the rollout materializes under archived_sessions keeping its
   filename, thread/archived carries the id, and the archived
   thread reads back with no turns and status notLoaded. *)
let archived_rollout_dir = "archived_sessions"
let archive_without_turns_status = "notLoaded"
let archive_notification_method = "thread/archived"
let unarchive_notification_method = "thread/unarchived"

(* Spawned descendants archive and unarchive with the root, one
   notification per thread; a child restore failure does not
   stop the rest of the subtree from restoring, and the failed
   child stays archived. *)
let subtree_archive_ids ~root ~descendants = root :: descendants

let unarchive_restored_ids ~root ~descendants ~failed_child =
  List.filter
    (fun id -> Some id <> failed_child)
    (root :: descendants)

let failed_child_stays_archived ~failed_child = failed_child <> None

(* ---------- fork multi-agent version ---------- *)

(* Forking before the first turn preserves the model-selected
   multi-agent version in the child session meta and in the
   tools of both requests, across legacy/paginated history and
   loaded/unloaded source, even when the fork overrides approval
   policy, reviewer and sandbox, and after a restart resume
   before the child's first turn.  The collaboration namespace
   is advertised, never multi_agent_v1. *)
type history_mode = Legacy | Paginated
type source_state = Loaded | Unloaded

let fork_multi_agent_version ~model_version ~history_mode ~source_state =
  ignore (history_mode, source_state);
  model_version

let multi_agent_namespace = function
  | Some "v2" -> [ "collaboration" ]
  | Some "v1" -> [ "multi_agent_v1" ]
  | _ -> []

let fork_overrides_drop_version = false

(* ---------- attached threads ---------- *)

(* A saved attached fork is not ephemeral, records forkedFromId
   and attachedToThreadId, stays out of ordinary list/search
   results unless includeAttachedThreads is set, and is found by
   attachedToThreadId paging one at a time.  Restart, a missing
   state database and a corrupt state database all recover the
   same listing.  Deleting the parent first is rejected until
   the attached threads are deleted, leaving the parent loaded;
   an independent fork of an attached thread is not itself
   attached. *)
type recovery = Restart | Missing_database | Corrupt_database

let attached_fork_ephemeral = false

let attached_visible_in_ordinary_list ~include_attached_threads =
  include_attached_threads

let attached_listing_after_recovery ~recovery =
  ignore recovery;
  true

let parent_delete_rejected_while_attached ~attached_count =
  attached_count > 0

let parent_delete_error = "delete the attached thread first"
let independent_fork_attached = false

(* Conflicting fork and discovery filters are rejected before
   anything is created: attachToSource with ephemeral or
   deferGoalContinuation, attachToSource on a legacy parent, and
   attachedToThreadId with parentThreadId or ancestorThreadId.
   Failed forks leave no discoverable attached thread. *)
let attach_conflict_error ~attach_to_source ~ephemeral
    ~defer_goal_continuation =
  if attach_to_source && (ephemeral || defer_goal_continuation) then
    Some
      "attachToSource cannot be combined with ephemeral or \
       deferGoalContinuation"
  else None

let attach_parent_error ~attach_to_source ~parent_paginated =
  if attach_to_source && not parent_paginated then
    Some "attachToSource requires a paginated parent"
  else None

let attached_list_conflict_error ~attached_to ~parent ~ancestor =
  if attached_to && (parent || ancestor) then
    Some
      "attachedToThreadId cannot be combined with parentThreadId \
       or ancestorThreadId"
  else None

let failed_fork_leaves_attached_thread = false

(* ---------- review ---------- *)

(* review/start runs inline for omitted, null and "inline"
   delivery alike: reviewThreadId is the supplied thread, the
   turn is inProgress with itemsView notLoaded and a single user
   message naming the commit, enteredReviewMode and
   exitedReviewMode markers ride the same turn, the exited
   review text carries the findings with file locations, and no
   deprecation notice is emitted.  An exec approval inside the
   review carries the command execution item id and the review
   turn id. *)
type review_delivery = Delivery_omitted | Delivery_null | Delivery_inline

let review_runs_inline = function
  | Delivery_omitted | Delivery_null | Delivery_inline -> true

let review_commit_label ~sha ~title =
  let short = if String.length sha > 7 then String.sub sha 0 7 else sha in
  Printf.sprintf "commit %s: %s" short title

let review_turn_status = "inProgress"
let review_items_view = "notLoaded"
let review_deprecation_notice = false

let review_approval_item_matches ~approval_item_id ~command_item_id =
  approval_item_id = command_item_id

(* ---------- thread shell command ---------- *)

(* A user shell command is a userShell command-execution item,
   but persisted history responses (thread/read, turns/list and
   fork) exclude command executions entirely.  In an active
   turn the shell joins that turn without turn/started or
   turn/completed of its own; a timeout fails the item with exit
   code -1 and Timeout output while preserving the active turn.
   Standalone, omitted/null/huge timeouts complete normally,
   while expiring timeouts (including zero) fail the same way
   and the synthetic turn still completes. *)
let shell_item_source = "userShell"
let history_excludes_command_executions = true
let shell_joins_active_turn = true
let shell_emits_own_turn_notifications_in_active_turn = false

let shell_outcome ~timed_out ~output =
  if timed_out then ("failed", Some (-1), "Timeout\n" ^ output)
  else ("completed", Some 0, output)

let shell_timeout_expires ~timeout_ms ~elapsed_ms =
  match timeout_ms with None -> false | Some limit -> elapsed_ms >= limit

let synthetic_shell_turn_status = "completed"

(* ---------- thread sections ---------- *)

(* Section moves notify other clients with thread/section/
   changed carrying threadId and sectionId (null when cleared);
   a failed move does not invalidate the observer's last known
   section.  Custom sections trim their name, get version-7
   ids, list after the pinned section in creation order across
   ordered updates and restart, and clearing appearance yields
   null.  Deleting a custom section unassigns active and
   archived members alike. *)
let section_changed_method = "thread/section/changed"
let pinned_section_id = "01984de2-8f74-7c91-a3b2-5c5e937cf318"
let pinned_section_name = "Pinned"
let section_id_uuid_version = 7

let section_name_normalized name = String.trim name

let section_list_order ~custom_names = pinned_section_name :: custom_names

let failed_move_invalidates_observer = false

let delete_section_unassigns ~member_archived =
  ignore member_archived;
  true

(* ---------- thread attachments ---------- *)

(* Attachments list for unloaded threads; adding is idempotent
   (created once, then existing, with one created notification),
   unrelated attachments are independent, and listing pages with
   cursors to exhaustion.  Removal is idempotent, emits deleted,
   and re-adding creates afresh.  Mutations respond to the
   caller before broadcasting the identical update to every
   client. *)
type attachment_add_outcome = Attachment_created | Attachment_existing

let attachment_add_outcome ~already_present =
  if already_present then Attachment_existing else Attachment_created

let attachment_notification_method = "thread/attachment/updated"

let attachment_notifications ~outcome =
  match outcome with Attachment_created -> [ "created" ] | Attachment_existing -> []

let attachment_remove_notifications ~was_present =
  if was_present then [ "deleted" ] else []

let attachment_readd_outcome = Attachment_created
let mutation_response_before_broadcast = true
let broadcast_identical_to_all_clients = true

(* ---------- thread queue ---------- *)

(* thread/queue/start without an id starts the head when idle:
   the edited head runs first as a root turn (rootTurnId is its
   own id), the second drains automatically, the queue empties,
   and each queued request carries turn_trigger queue.  The
   daybreak program follows the choice in force for that turn:
   manual blue then standard, automatic blue in reverse, and an
   unset choice stays implicit (no access_programs) until set. *)
let queue_start_head ~queued_ids =
  match queued_ids with head :: _ -> Some head | [] -> None

let queue_turn_trigger = "queue"
let queue_root_turn_is_self = true

let queue_access_program ~daybreak_enabled =
  match daybreak_enabled with
  | None -> None
  | Some true -> Some "daybreak_blue"
  | Some false -> Some "standard"

let queue_drains_after_head = true
