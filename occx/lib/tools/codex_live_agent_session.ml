(* Live AgentControl thread/session object semantics (tools
   side, round 9).
   Upstream: core/src/agent/control.rs (LocalAgentControl:
   session_id = root thread id, send_input /
   send_input_to_thread start-or-steer outcomes,
   send_inter_agent_communication capacity gate,
   emit_sub_agent_activity), core/src/agent/control/runtime.rs
   (LocalAgentRuntime fields, AgentTreeShutdownState,
   AgentTreeMembership/teardown guard, admit_session,
   wait_for_children, AgentControlInit Local/Provided),
   control/{spawn,spawn_guard,resume,interrupt,completion,
   delivery,mailbox,residency,budget,execution,watch,target,
   inspection,root_handoff,sender_context,service_tier}.rs,
   core/src/agent/registry.rs + types.rs (already in
   codex_agent_control.ml), core/src/agent/status.rs.
   Thread/session objects are transcribed as explicit records
   over injected effects: no thread is spawned and no turn runs
   here. Registry/residency/mailbox decision semantics stay in
   codex_agent_control.ml; this module is the live object layer
   above them.
   ococ reuse: none applicable — ococ lib/agent.ml and
   claude_agent*.ml carry opencode agent semantics; the codex
   agent-tree runtime has no ococ counterpart. *)

module Control = Codex_agent_control

(* ---------- LocalAgentRuntime object ---------- *)

type agent_runtime = {
  mutable manager_alive : bool;
  mutable max_threads : int;
  mutable execution_limiter_initialized : bool;
  mutable rollout_budget_configured : bool;
  mutable root_service_tier : string option;
  mutable shared_instructions_provider_set : bool;
  mutable unconfirmed_results : int;
  mutable shutdown_cancelled : bool;
  tree_id : string;
  registry : Control.registry;
  residency : Control.residency;
  mailbox : Control.mailbox;
}

let create_runtime ~tree_id ~rollout_budget_configured =
  {
    manager_alive = true;
    max_threads = 0;
    execution_limiter_initialized = false;
    rollout_budget_configured;
    root_service_tier = None;
    shared_instructions_provider_set = false;
    unconfirmed_results = 0;
    shutdown_cancelled = false;
    tree_id;
    registry = Control.create_registry ();
    residency = Control.create_residency ();
    mailbox = Control.create_mailbox ();
  }

(* LocalAgentControl: handles retain a session identity and share
   the tree runtime; session_id equals the root thread's id.
   with_session_id initializes the execution limiter exactly
   once with the configured max_threads. *)
type agent_control = { session_id : string; runtime : agent_runtime }

let control_with_session_id runtime ~session_id ~max_threads =
  runtime.max_threads <- max_threads;
  runtime.execution_limiter_initialized <- true;
  { session_id; runtime }

(* runtime.upgrade(): a dropped ThreadManagerState makes every
   control operation fail instead of resurrecting the tree. *)
let upgrade_runtime control =
  if control.runtime.manager_alive then Ok control.runtime
  else Error "agent runtime manager has been dropped"

(* AgentControlInit: Local carries its own control; Provided
   carries an external control plus the local runtime (the
   runtime is still the tree's bookkeeping owner). *)
type agent_control_init =
  | Init_local of agent_control
  | Init_provided of { runtime : agent_runtime }

let init_runtime = function
  | Init_local control -> control.runtime
  | Init_provided { runtime } -> runtime

(* ---------- tree membership / shutdown ---------- *)

(* AgentTreeShutdownState: children trackers per parent; empty
   trackers are pruned on admit; wait_for_children closes the
   tracker then waits, so late children cannot join a closing
   tree. *)
type child_tracker = { mutable tokens : int; mutable closed : bool }

type tree_shutdown_state = {
  mutable children : (string * child_tracker) list;
  mutable report_tree_id : string;
}

let create_tree_shutdown_state ~tree_id =
  { children = []; report_tree_id = tree_id }

type tree_membership = {
  parent : string option;
  mutable released : bool;
}

let admit_session state runtime ~parent =
  if runtime.shutdown_cancelled then
    Error "agent tree is shutting down"
  else (
    state.children <-
      List.filter (fun (_, tracker) -> tracker.tokens > 0) state.children;
    (match parent with
    | Some parent_id ->
        let tracker =
          match List.assoc_opt parent_id state.children with
          | Some tracker -> tracker
          | None ->
              let tracker = { tokens = 0; closed = false } in
              state.children <- (parent_id, tracker) :: state.children;
              tracker
        in
        if tracker.closed then ()
        else tracker.tokens <- tracker.tokens + 1
    | None -> ());
    Ok { parent; released = false })

let release_membership state membership =
  if not membership.released then (
    membership.released <- true;
    match membership.parent with
    | Some parent_id -> (
        match List.assoc_opt parent_id state.children with
        | Some tracker -> tracker.tokens <- max 0 (tracker.tokens - 1)
        | None -> ())
    | None -> ())

type wait_for_children_outcome =
  | Wait_no_children
  | Wait_closed_and_drained
  | Wait_still_running of int

let wait_for_children state ~parent =
  match List.assoc_opt parent state.children with
  | None -> Wait_no_children
  | Some tracker ->
      tracker.closed <- true;
      if tracker.tokens = 0 then Wait_closed_and_drained
      else Wait_still_running tracker.tokens

(* Shutdown cancels the tree token; admission after shutdown is
   rejected, existing memberships still release normally. *)
let shutdown_tree runtime = runtime.shutdown_cancelled <- true

(* ---------- thread object + turn submission ---------- *)

type thread_object = {
  thread_id : string;
  session_id : string;
  mutable status : Control.agent_status;
  mutable active_turn_id : string option;
  mutable resident : bool;
  mutable unloaded : bool;
}

let create_thread ~thread_id ~session_id =
  {
    thread_id;
    session_id;
    status = Control.Pending_init;
    active_turn_id = None;
    resident = true;
    unloaded = false;
  }

(* start_or_steer_resolved_turn outcomes as consumed by
   send_input_to_thread: Started returns the turn id; Steered
   returns a fresh opaque submission id (MAv1 surface), never the
   active turn id; NotSubmitted is an InvalidRequest; Accepted
   is unreachable for user input. *)
type turn_submission =
  | Submission_started of string
  | Submission_accepted
  | Submission_steered of string
  | Submission_not_submitted of string

let send_input_result ~fresh_submission_id = function
  | Submission_started turn_id -> Ok turn_id
  | Submission_accepted ->
      Error "user input returns a turn outcome"
  | Submission_steered _ -> Ok (fresh_submission_id ())
  | Submission_not_submitted reason ->
      Error (Printf.sprintf "turn input was not submitted: %s" reason)

(* send_inter_agent_communication: a trigger_turn communication
   checks execution capacity before delivery; a non-triggering
   one is mailbox-only and never starts a turn. *)
type inter_agent_communication = {
  trigger_turn : bool;
  message : string;
  sender_path : string option;
}

type delivery_plan =
  | Deliver_mailbox_only
  | Deliver_with_capacity_check
  | Deliver_rejected_shutdown

let delivery_plan runtime communication =
  if runtime.shutdown_cancelled then Deliver_rejected_shutdown
  else if communication.trigger_turn then Deliver_with_capacity_check
  else Deliver_mailbox_only

(* Execution limiter: initialize once with max_threads; capacity
   is per running turn, released on turn end. *)
type execution_limiter = {
  mutable limit : int option;
  mutable running : int;
}

let create_execution_limiter () = { limit = None; running = 0 }

let initialize_execution_limiter limiter max_threads =
  if limiter.limit = None then limiter.limit <- Some max_threads

let ensure_execution_capacity limiter =
  match limiter.limit with
  | None -> Ok ()
  | Some limit ->
      if limiter.running < limit then (
        limiter.running <- limiter.running + 1;
        Ok ())
      else Error "agent execution capacity reached"

let release_execution_capacity limiter =
  limiter.running <- max 0 (limiter.running - 1)

(* ---------- spawn / resume / interrupt object flow ---------- *)

(* Spawn order (control/spawn.rs + spawn_guard.rs): reserve the
   spawn slot, admit tree membership, create the thread object,
   register metadata, publish; any failure before publication
   releases the reservation and membership in reverse order. *)
type spawn_step =
  | Spawn_reserve_slot
  | Spawn_admit_membership
  | Spawn_create_thread
  | Spawn_register_metadata
  | Spawn_publish
  | Spawn_start_turn

let spawn_step_order =
  [
    Spawn_reserve_slot;
    Spawn_admit_membership;
    Spawn_create_thread;
    Spawn_register_metadata;
    Spawn_publish;
    Spawn_start_turn;
  ]

let spawn_rollback_steps failed_at =
  let rec take acc = function
    | [] -> acc
    | step :: _ when step = failed_at -> acc
    | step :: rest -> take (step :: acc) rest
  in
  take [] spawn_step_order

(* Resume order: parents before children (resume_order in
   codex_agent_control.ml), residency slot re-acquired before
   the thread object is reloaded, mailbox drained after reload. *)
type resume_step =
  | Resume_acquire_residency
  | Resume_reload_thread
  | Resume_drain_mailbox
  | Resume_mark_running

let resume_step_order =
  [
    Resume_acquire_residency;
    Resume_reload_thread;
    Resume_drain_mailbox;
    Resume_mark_running;
  ]

(* Interrupt: only a running turn can be interrupted; the thread
   lands in Interrupted, capacity is released, and a completion
   notification fires for the parent exactly once. *)
type interrupt_outcome =
  | Interrupt_applied
  | Interrupt_no_active_turn
  | Interrupt_already_final

let interrupt_thread thread =
  if Control.agent_status_is_final thread.status then
    Interrupt_already_final
  else
    match thread.active_turn_id with
    | None -> Interrupt_no_active_turn
    | Some _ ->
        thread.active_turn_id <- None;
        thread.status <- Control.Interrupted;
        Interrupt_applied

(* Completion: terminal status is sticky; a second terminal
   report for the same turn is dropped. *)
let complete_thread thread status =
  if Control.agent_status_is_final thread.status then `Already_final
  else (
    thread.status <- status;
    thread.active_turn_id <- None;
    `Completed)

(* Unload/evict: a resident thread with no active turn and no
   pending mailbox mail is unloadable; pinned or running threads
   are not. *)
let thread_is_unloadable runtime thread ~pinned =
  thread.resident && (not pinned) && thread.active_turn_id = None
  && not (Control.mailbox_has_pending runtime.mailbox thread.thread_id)

let unload_thread thread =
  thread.resident <- false;
  thread.unloaded <- true

(* Unconfirmed results counter: spawn results awaiting parent
   confirmation; confirming decrements, never below zero. *)
let note_unconfirmed_result runtime =
  runtime.unconfirmed_results <- runtime.unconfirmed_results + 1

let confirm_result runtime =
  runtime.unconfirmed_results <- max 0 (runtime.unconfirmed_results - 1)

(* Root handoff / service tier: the root's service tier is
   shared with children through the runtime slot; a child never
   overrides it locally. *)
let set_root_service_tier runtime tier = runtime.root_service_tier <- tier
let child_service_tier runtime = runtime.root_service_tier

(* Watch/inspection surface: status snapshots are read-only
   projections of the thread object. *)
type thread_snapshot = {
  snapshot_thread_id : string;
  snapshot_status : string;
  snapshot_has_active_turn : bool;
  snapshot_resident : bool;
}

let snapshot_thread thread =
  {
    snapshot_thread_id = thread.thread_id;
    snapshot_status = Control.agent_status_to_string thread.status;
    snapshot_has_active_turn = thread.active_turn_id <> None;
    snapshot_resident = thread.resident;
  }
