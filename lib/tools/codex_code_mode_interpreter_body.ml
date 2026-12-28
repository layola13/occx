(* Live interpreter body semantics (tools side, round 12): the
   executable state machines inside the code-mode interpreter,
   beneath round 5's V8 surface, round 9's host process, round
   10's host wiring and round 11's effect execution. Every
   transition below is the upstream one transcribed 1:1 as a
   pure step over injected results; no JS engine, thread,
   socket or timer is run here (hard rule to 2026-12-24
   07:36 CST). The integrator drives these machines with a
   real isolate.

   Upstream, by section:
   1. code-mode-runtime/src/cell_actor/{types,mod,callbacks,
      conversions}.rs -- CellState linearization point, the
      biased select loop of run_cell, callback task policy.
   2. code-mode-runtime/src/session_runtime/{types,mod}.rs --
      SessionRuntime registry, cell-id allocation, delegate
      host, shutdown/drop.
   3. code-mode-runtime/src/service.rs -- InProcessCodeMode
      Session, catalog revision negotiation, yield grace,
      pending/runtime/missing response mapping.
   4. code-mode-runtime/src/output/{mod,output_collection,
      output_render}.rs + runtime/event_channel.rs -- bounded
      collector, omission gaps, diagnostic bound, backpressure.
   5. code-mode-runtime/src/runtime/{mod,module_loader,
      timers}.rs + v8_init.rs -- spawn/run order, module
      evaluate/completion, timer normalize/clear/invoke, JIT
      mode OnceLock.
   6. code-mode-runtime/src/ui/{mod,engine,workers,watchdog,
      transport,failures}.rs -- UI plugin sandbox isolate.
   7. code-mode/{disabled,tool_catalog}.rs + code-mode-host/
      src/{main,lib,grpc_stdio,grpc_transport}.rs +
      grpc/{validation,waits}.rs -- disabled provider, catalog
      admission, host entry/validation/wait-id rules.

   ococ reuse: none of ococ lib/codemode_exec.ml (Bun-shaped
   JS host, opencode semantics) is carried, per the reuse
   criterion; Codex_json is reused unchanged for stored-value
   and tool-input payloads. *)

module Json = Codex_json

(* ============================================================ *)
(* 1. cell_actor/types.rs: CellState linearization point        *)
(* ============================================================ *)

(* CellError: the only three actor-level failures. Busy = a
   second observer while one is attached; AlreadyTerminating =
   terminate raced a termination/completion claim; Closed =
   tombstoned or command channel gone. *)
type cell_error = Busy | Already_terminating | Closed

let cell_error_name = function
  | Busy -> "Busy"
  | Already_terminating -> "AlreadyTerminating"
  | Closed -> "Closed"

type tool_kind = Function | Freeform

(* conversions.rs: protocol kind maps 1:1, no third case. *)
let cell_tool_kind = function
  | `Function -> Function
  | `Freeform -> Freeform

type cell_tool_call = {
  id : string;
  name : string;
  namespace : string option;
  kind : tool_kind;
  input : Json.t option;
}

(* session_runtime/types.rs CellEvent. Content items are kept
   as rendered strings here; the collector of section 4 owns
   retention, this layer owns which event exists. *)
type cell_event =
  | Yielded of { content_items : string list }
  | Pending of {
      content_items : string list;
      pending_tool_call_ids : string list;
    }
  | Completed of {
      content_items : string list;
      error_text : string option;
      result_buffered_for_ms : int;
    }
  | Terminated of { content_items : string list }

let cell_event_name = function
  | Yielded _ -> "Yielded"
  | Pending _ -> "Pending"
  | Completed _ -> "Completed"
  | Terminated _ -> "Terminated"

(* CellPhase: Running | Terminating{response_tx} |
   Completed{event,completed_at} | CompletionClaimed(event) |
   Tombstone. The mutex is held only for synchronous phase
   transitions and terminal delivery; runtime execution,
   observation waits and callbacks never run under it. The
   cancellation token is a child of the session token and
   callback tokens are children of it: cancellation flows
   session -> cell -> callbacks, never upward. *)
type cell_phase =
  | Running
  | Terminating
  | Completed_phase of cell_event * int (* completed_at ms *)
  | Completion_claimed of cell_event
  | Tombstone

type cell_state = {
  mutable phase : cell_phase;
  mutable cancelled : bool;
}

let cell_state_new () = { phase = Running; cancelled = false }

(* buffered_completion: only Completed gets its
   result_buffered_for rewritten to completed_at.elapsed();
   every other event passes through untouched. *)
let buffered_completion event ~completed_at_ms ~now_ms =
  match event with
  | Completed c ->
      Completed
        { c with result_buffered_for_ms = max 0 (now_ms - completed_at_ms) }
  | other -> other

(* accepting_observations: phase Running|Completed AND token
   not cancelled. A poisoned mutex is recovered via
   PoisonError::into_inner, never propagated. *)
let accepting_observations st =
  (match st.phase with Running | Completed_phase _ -> true | _ -> false)
  && not st.cancelled

(* CellHandle::observe: closed_event immediately when not
   accepting, else oneshot + unbounded command send; a failed
   send is also Closed. response_event maps a dropped sender
   to Closed (unwrap_or). *)
type observe_admission = Observe_closed | Observe_queued

let observe_admission st ~send_ok =
  if not (accepting_observations st) then Observe_closed
  else if not send_ok then Observe_closed
  else Observe_queued

let response_event_of_dropped_sender = Closed

(* request_termination transition table, verbatim:
   Running -> Terminating, cancel token, caller waits on the
   oneshot. Terminating -> AlreadyTerminating (phase kept).
   Completed -> CompletionClaimed(buffered event), cancel,
   caller gets the event immediately. CompletionClaimed ->
   AlreadyTerminating. Tombstone -> Closed. *)
type terminate_outcome =
  | Terminate_waits
  | Terminate_event of cell_event
  | Terminate_error of cell_error

let request_termination st ~now_ms =
  match st.phase with
  | Running ->
      st.phase <- Terminating;
      st.cancelled <- true;
      Terminate_waits
  | Terminating -> Terminate_error Already_terminating
  | Completed_phase (event, completed_at) ->
      let event = buffered_completion event ~completed_at_ms:completed_at ~now_ms in
      st.phase <- Completion_claimed event;
      st.cancelled <- true;
      Terminate_event event
  | Completion_claimed _ -> Terminate_error Already_terminating
  | Tombstone -> Terminate_error Closed

(* commit_completion: only Running + uncancelled commits. The
   commit closure (stored-value writes) runs BEFORE the event
   closure constructs terminal output, so in bounded mode an
   error evicting user output is invisible to termination.
   Rejection constructs neither. *)
type completion_commit = Committed | Rejected

let commit_completion st ~now_ms ~commit ~make_event =
  match st.phase with
  | Running when not st.cancelled ->
      commit ();
      st.phase <- Completed_phase (make_event (), now_ms);
      Committed
  | _ -> Rejected

(* deliver_completion: non-Completed phase -> Rejected(tx)
   with phase restored. Completed + no observer -> Buffered
   (phase restored). Completed + observer: send ok ->
   Delivered + cancel token, phase stays Tombstone; send
   fails (observer dropped) -> Buffered, phase restored with
   the original completed_at. *)
type completion_delivery =
  | Delivered
  | Buffered
  | Delivery_rejected

let deliver_completion st ~has_observer ~send_ok =
  match st.phase with
  | Completed_phase (event, completed_at) ->
      if not has_observer then Buffered
      else if send_ok then begin
        st.phase <- Tombstone;
        st.cancelled <- true;
        ignore event;
        ignore completed_at;
        Delivered
      end
      else Buffered
  | _ -> Delivery_rejected

(* route_observation: Running -> Running(tx) for the actor to
   attach. Completed -> send buffered event: ok = Delivered +
   cancel; dropped = Buffered with phase restored.
   Terminating/CompletionClaimed/Tombstone -> observer gets
   Err(Closed), phase restored, Closed. *)
type observation_delivery =
  | Obs_running
  | Obs_delivered
  | Obs_buffered
  | Obs_closed

let route_observation st ~send_ok =
  match st.phase with
  | Running -> Obs_running
  | Completed_phase _ ->
      if send_ok then begin
        st.phase <- Tombstone;
        st.cancelled <- true;
        Obs_delivered
      end
      else Obs_buffered
  | Terminating | Completion_claimed _ | Tombstone -> Obs_closed

(* finish_termination: Running -> Some(event) for observer;
   Terminating -> event also sent to the terminate waiter,
   Some(event); Completed -> Some(buffered completion), the
   termination event is discarded; CompletionClaimed ->
   Some(claimed event); Tombstone -> None. Token cancelled
   unconditionally, phase Tombstone. *)
let finish_termination st event ~now_ms =
  let observer_event =
    match st.phase with
    | Running -> Some event
    | Terminating -> Some event
    | Completed_phase (completed, completed_at) ->
        Some (buffered_completion completed ~completed_at_ms:completed_at ~now_ms)
    | Completion_claimed claimed -> Some claimed
    | Tombstone -> None
  in
  st.phase <- Tombstone;
  st.cancelled <- true;
  observer_event

(* tombstone(): phase = Tombstone, cancel. Called after the
   actor loop breaks so requests arriving during async
   terminal cleanup are rejected. *)
let tombstone st =
  st.phase <- Tombstone;
  st.cancelled <- true

(* send_cell_event: Ok -> Ok; Err(Ok(event)) -> Err(event)
   (observer dropped, event handed back for restore);
   Err(Err(_)) is unreachable and panics with this wording. *)
let send_cell_event_panic error =
  Printf.sprintf "cell event delivery returned an actor error: %s"
    (cell_error_name error)

(* ============================================================ *)
(* 1b. cell_actor/mod.rs: prepare + run_cell select loop        *)
(* ============================================================ *)

(* prepare order: runtime_event_channel(output_truncation),
   OutputCollector::new, unbounded command channel, initial
   oneshot, spawn_runtime(PauseUntilResumed) -- failure is
   the prepare Err(String) -- then handle + run_cell task +
   initial response future (dropped sender = Closed). *)
let prepare_steps =
  [ "runtime_event_channel"; "output_collector_new";
    "unbounded_command_channel"; "initial_oneshot";
    "spawn_runtime_pause_until_resumed"; "cell_handle_new";
    "run_cell_task"; "initial_response_future" ]

(* run_cell locals: cancellation token from cell_state,
   callback token = child of it, pending_tool_call_ids = [],
   pending_frontier_ready = false, yield_signal from the
   initial observer, observer = initial, termination /
   runtime_closed / runtime_paused / runtime_failure_reported
   all false, yield_timer = None (armed on Started or on a
   later YieldAfter observation), two JoinSets, command_rx
   present. *)
type actor_state = {
  mutable termination : bool;
  mutable runtime_closed : bool;
  mutable runtime_paused : bool;
  mutable runtime_failure_reported : bool;
  mutable pending_frontier_ready : bool;
  mutable pending_tool_call_ids : string list;
  mutable observer_present : bool;
  mutable observer_mode : [ `Yield_after of int | `Pending_frontier ] option;
  mutable observer_closed : bool;
  mutable yield_timer_armed : bool;
  mutable yield_signal_present : bool;
  mutable command_rx_present : bool;
  mutable notification_tasks : int;
  mutable tool_tasks : int;
}

let actor_state_new ~initial_mode =
  {
    termination = false;
    runtime_closed = false;
    runtime_paused = false;
    runtime_failure_reported = false;
    pending_frontier_ready = false;
    pending_tool_call_ids = [];
    observer_present = true;
    observer_mode = Some initial_mode;
    observer_closed = false;
    yield_timer_armed = false;
    yield_signal_present = true;
    command_rx_present = true;
    notification_tasks = 0;
    tool_tasks = 0;
  }

(* The select is biased; arm order is the priority order:
   1 cancellation (if !termination), 2 command, 3 yield
   timer/signal, 4 runtime event (guarded by
   !yield_deadline_elapsed, so an elapsed deadline wins over
   a queued event), 5 notification join, 6 tool join. *)
let select_arm_order =
  [ "cancellation"; "command"; "yield_timer_or_signal";
    "runtime_event"; "notification_join"; "tool_join" ]

let runtime_event_arm_enabled ~yield_deadline_elapsed =
  not yield_deadline_elapsed

(* Cancellation arm: termination=true, clear timer+signal,
   drop command_rx, begin_termination; if runtime already
   closed, finish callbacks (Cancel) + finish_termination
   with Terminated{output.take()} and break, else keep
   looping to drain runtime events. *)
type cancel_arm_outcome = Cancel_break_terminated | Cancel_drain_runtime

let cancel_arm st =
  st.termination <- true;
  st.yield_timer_armed <- false;
  st.yield_signal_present <- false;
  st.command_rx_present <- false;
  if st.runtime_closed then Cancel_break_terminated else Cancel_drain_runtime

(* Command arm: command_rx closed (None) -> cancel own token
   and continue (the cancellation arm then fires). Observe
   with an already-closed response_tx is dropped silently.
   route_observation: Delivered -> break; Buffered|Closed ->
   continue; Running -> attach logic. A stale closed observer
   is cleared (timer+signal too) before the busy check.
   observer present or termination -> Err(Busy).
   PendingFrontier + pending_frontier_ready -> send_pending
   immediately, ready = not delivered. Otherwise attach:
   yield_signal = observation's, timer = observer_timer,
   and if runtime_paused && YieldAfter, the pending frontier
   is invalidated (ready=false, ids cleared) before
   resume_for_observation. *)
type observe_arm_outcome =
  | Observe_channel_closed_cancel
  | Observe_dropped_closed_tx
  | Observe_delivered_break
  | Observe_continue
  | Observe_busy
  | Observe_pending_sent
  | Observe_attached

let observe_arm st ~channel_closed ~tx_closed ~delivery ~mode =
  if channel_closed then Observe_channel_closed_cancel
  else if tx_closed then Observe_dropped_closed_tx
  else
    match delivery with
    | Obs_delivered -> Observe_delivered_break
    | Obs_buffered | Obs_closed -> Observe_continue
    | Obs_running ->
        if st.observer_present && st.observer_closed then begin
          st.observer_present <- false;
          st.observer_mode <- None;
          st.yield_timer_armed <- false;
          st.yield_signal_present <- false
        end;
        if st.observer_present || st.termination then Observe_busy
        else if mode = `Pending_frontier && st.pending_frontier_ready then
          Observe_pending_sent
        else begin
          st.observer_present <- true;
          st.observer_mode <- Some mode;
          st.observer_closed <- false;
          st.yield_signal_present <- true;
          st.yield_timer_armed <-
            (match mode with `Yield_after _ -> true | `Pending_frontier -> false);
          if st.runtime_paused then
            (match mode with
             | `Yield_after _ ->
                 st.pending_frontier_ready <- false;
                 st.pending_tool_call_ids <- []
             | `Pending_frontier -> ());
          Observe_attached
        end

(* Yield arm: timer OR signal, whichever first; both cleared;
   observer taken and sent Yielded via try_deliver (a dropped
   observer restores the collector, omissions included). *)
let yield_arm st =
  st.yield_timer_armed <- false;
  st.yield_signal_present <- false;
  if st.observer_present then begin
    st.observer_present <- false;
    st.observer_mode <- None;
    `Yield_sent
  end
  else `Yield_no_observer

(* observer_timer: YieldAfter(d) -> sleep(d); PendingFrontier
   -> None. *)
let observer_timer_ms = function
  | `Yield_after ms -> Some ms
  | `Pending_frontier -> None

(* resume_for_observation: paused -> control Continue for
   YieldAfter, Resume for PendingFrontier, paused=false;
   not paused + PendingFrontier -> ObservePendingFrontier
   runtime command; not paused + YieldAfter -> nothing. *)
type resume_action =
  | Resume_continue
  | Resume_resume
  | Resume_observe_frontier
  | Resume_nothing

let resume_for_observation st ~mode =
  if st.runtime_paused then begin
    st.runtime_paused <- false;
    match mode with
    | `Yield_after _ -> Resume_continue
    | `Pending_frontier -> Resume_resume
  end
  else if mode = `Pending_frontier then Resume_observe_frontier
  else Resume_nothing

(* begin_termination order: cancel token, RuntimeCommand::
   Terminate, RuntimeControlCommand::Terminate, isolate
   terminate_execution; every send error ignored. *)
let begin_termination_steps =
  [ "cancel_token"; "runtime_terminate"; "control_terminate";
    "isolate_terminate_execution" ]

(* Runtime event arm, per event. Started|Pending|YieldRequested
   during termination are swallowed (observer stays attached
   until termination drains output). *)
type runtime_event =
  | Ev_started
  | Ev_pending
  | Ev_content_item of string
  | Ev_yield_requested
  | Ev_notify of { call_id : string; text : string }
  | Ev_tool_call of cell_tool_call
  | Ev_result of {
      stored_value_writes : (string * Json.t) list;
      error_text : string option;
    }
  | Ev_thread_panicked
  | Ev_channel_closed

type runtime_event_outcome =
  | Ev_swallowed_terminating
  | Ev_timer_armed
  | Ev_pending_sent
  | Ev_pending_auto_continue
  | Ev_content_pushed
  | Ev_yield_sent
  | Ev_yield_ignored
  | Ev_notification_spawned
  | Ev_tool_spawned
  | Ev_completed_break
  | Ev_completed_buffered
  | Ev_terminated_break
  | Ev_failure_noted

let runtime_ended_unexpectedly = "exec runtime ended unexpectedly"
let runtime_thread_ended = "code-mode V8 runtime thread ended unexpectedly"
let runtime_thread_panicked = "code-mode V8 runtime thread panicked"

(* Pending: runtime_paused=true; a PendingFrontier observer is
   taken and sent Pending (ready = not delivered); otherwise
   pending ids cleared, control Continue sent, paused=false
   -- a YieldAfter observer never sees the frontier. *)
let pending_event st =
  st.runtime_paused <- true;
  match st.observer_mode with
  | Some `Pending_frontier when st.observer_present ->
      st.observer_present <- false;
      st.observer_mode <- None;
      st.yield_timer_armed <- false;
      st.yield_signal_present <- false;
      Ev_pending_sent
  | _ ->
      st.pending_tool_call_ids <- [];
      st.runtime_paused <- false;
      Ev_pending_auto_continue

(* YieldRequested (yield_control()): only a YieldAfter
   observer is taken and sent Yielded; a PendingFrontier
   observer or no observer ignores it. *)
let yield_requested_event st =
  match st.observer_mode with
  | Some (`Yield_after _) when st.observer_present ->
      st.observer_present <- false;
      st.observer_mode <- None;
      st.yield_timer_armed <- false;
      st.yield_signal_present <- false;
      Ev_yield_sent
  | _ -> Ev_yield_ignored

(* Result / channel-closed share the terminal path:
   runtime_closed=true, timer+signal cleared; terminating or
   cancelled -> finish callbacks Cancel + Terminated break;
   else finish callbacks DrainNotifications, commit_completion
   (stored writes, or empty map + "exec runtime ended
   unexpectedly" for a closed channel), then
   deliver_completion: Delivered -> break, Buffered -> keep
   looping for a later observer, Rejected -> Terminated
   break. Channel-closed additionally reports
   runtime_thread_ended once via the failure handler. *)
let terminal_path ~termination ~cancelled ~delivery =
  if termination || cancelled then Ev_terminated_break
  else
    match delivery with
    | Delivered -> Ev_completed_break
    | Buffered -> Ev_completed_buffered
    | Delivery_rejected -> Ev_terminated_break

(* take_completed_event: error_text passes through
   output.collect_error (server diagnostic bound) before the
   collector is taken; result_buffered_for starts ZERO and is
   rewritten only by buffered_completion at delivery. *)
let take_completed_event ~content_items ~error_text =
  Completed { content_items; error_text; result_buffered_for_ms = 0 }

(* After the loop: tombstone, drop command_rx,
   begin_termination again, finish callbacks Cancel,
   host.closed().await -- in that order. *)
let actor_cleanup_steps =
  [ "tombstone"; "drop_command_rx"; "begin_termination";
    "finish_callbacks_cancel"; "host_closed" ]

(* callbacks.rs: notification/tool tasks are catch_unwind'd.
   Notify Err -> warn only; notify panic -> failure handler
   "code mode notification task panicked". Tool Ok -> Tool
   Response, Err -> ToolError(error_text), panic -> ToolError
   + failure "code mode tool task panicked"; the runtime
   command send error is ignored, failure reported after. *)
let notification_panic = "code mode notification task panicked"
let tool_panic = "code mode tool task panicked"
let notify_failed_prefix = "failed to deliver code mode notification: "

type callback_completion = Drain_notifications | Cancel_callbacks

(* finish_callbacks: Cancel cancels the callback token first;
   drain notifications; cancel token unconditionally; drain
   tools. DrainNotifications therefore lets notifications
   finish but still cancels tools. report_task_result:
   join error that is not cancelled -> "code mode
   {description} task failed: {err}"; report_task_failure
   warns then calls the handler. *)
let finish_callbacks_steps = function
  | Cancel_callbacks ->
      [ "cancel_callback_token"; "drain_notifications";
        "cancel_callback_token"; "drain_tools" ]
  | Drain_notifications ->
      [ "drain_notifications"; "cancel_callback_token"; "drain_tools" ]

let task_failed_wording ~description ~err =
  Printf.sprintf "code mode %s task failed: %s" description err

(* ============================================================ *)
(* 2. session_runtime: registry, ids, delegate host, shutdown   *)
(* ============================================================ *)

(* Error wording, verbatim Display. *)
type session_error =
  | Shutting_down
  | Cell_id_space_exhausted
  | Duplicate_cell of string
  | Missing_cell of string
  | Busy_observer of string
  | Already_terminating_cell of string
  | Closed_cell of string
  | Runtime_error of string

let session_error_text = function
  | Shutting_down -> "code mode session is shutting down"
  | Cell_id_space_exhausted ->
      "code mode session exhausted its cell ID space"
  | Duplicate_cell id -> Printf.sprintf "exec cell %s already exists" id
  | Missing_cell id -> Printf.sprintf "exec cell %s not found" id
  | Busy_observer id ->
      Printf.sprintf "exec cell %s already has an active observer" id
  | Already_terminating_cell id ->
      Printf.sprintf "exec cell %s is already terminating" id
  | Closed_cell id -> Printf.sprintf "exec cell %s closed unexpectedly" id
  | Runtime_error text -> text

(* actor_error mapping. *)
let actor_error_to_session cell_id = function
  | Busy -> Busy_observer cell_id
  | Already_terminating -> Already_terminating_cell cell_id
  | Closed -> Closed_cell cell_id

(* allocate_cell_id: AtomicU64 from 1, try_update Relaxed/
   Relaxed with checked_add(1); the PREVIOUS value is the id,
   rendered decimal. Overflow -> CellIdSpaceExhausted, and
   the counter is left unchanged by the failed update. *)
type id_allocator = { mutable next_cell_id : int64 }

let id_allocator_new () = { next_cell_id = 1L }

let allocate_cell_id alloc =
  if alloc.next_cell_id = Int64.max_int then Error Cell_id_space_exhausted
  else begin
    let id = alloc.next_cell_id in
    alloc.next_cell_id <- Int64.add id 1L;
    Ok (Int64.to_string id)
  end

(* Inner: stored_values Mutex<HashMap> (cells snapshot keys,
   share immutable payloads), cells Mutex<HashMap<CellId,
   CellHandle>>, cell_tasks TaskTracker, shutdown_token,
   task_failure_handler, next_cell_id. *)
type session_runtime = {
  mutable stored_values : (string * Json.t) list;
  mutable cells : string list;
  mutable shutdown_cancelled : bool;
  mutable tracker_closed : bool;
  alloc : id_allocator;
}

let session_runtime_new () =
  {
    stored_values = [];
    cells = [];
    shutdown_cancelled = false;
    tracker_closed = false;
    alloc = id_allocator_new ();
  }

(* execute: shutdown check first (before allocating an id, so
   a rejected execute burns no id), allocate, start_cell. *)
let execute_admission rt =
  if rt.shutdown_cancelled then Error Shutting_down
  else allocate_cell_id rt.alloc

(* start_cell order: clone stored_values snapshot; build host
   (delegate, cell_id, inner, current OTEL context -- trace
   parent preserved without retaining the request span);
   lock cells; shutdown re-check under the lock; duplicate
   check; CellState with child of shutdown token;
   CellActor::prepare (Err(String) -> Error::Runtime);
   insert handle; spawn task on tracker; optional failure
   watcher spawn ("code-mode cell {id} task failed: {err}");
   unlock; map_actor_event. *)
let start_cell_steps =
  [ "snapshot_stored_values"; "build_host_with_otel_context";
    "lock_cells"; "shutdown_recheck"; "duplicate_check";
    "cell_state_child_token"; "cell_actor_prepare";
    "insert_handle"; "spawn_on_tracker"; "failure_watcher";
    "unlock"; "map_actor_event" ]

let start_cell_admission rt cell_id =
  if rt.shutdown_cancelled then Error Shutting_down
  else if List.mem cell_id rt.cells then Error (Duplicate_cell cell_id)
  else begin
    rt.cells <- cell_id :: rt.cells;
    Ok ()
  end

(* begin_observe / terminate: clone handle under the cells
   lock, MissingCell if absent; the lock is never held across
   the observation. *)
let lookup_cell rt cell_id =
  if List.mem cell_id rt.cells then Ok cell_id
  else Error (Missing_cell cell_id)

(* shutdown: begin_shutdown (cancel token + tracker close),
   then take the cells lock so every cell that passed the
   shutdown check has registered with the tracker, close
   tracker again, drop lock, wait. Drop = begin_shutdown
   only, no wait. *)
let shutdown_steps =
  [ "begin_shutdown"; "lock_cells"; "tracker_close"; "drop_lock";
    "tracker_wait" ]

let begin_shutdown rt =
  rt.shutdown_cancelled <- true;
  rt.tracker_closed <- true

(* RuntimeCellHost: invoke_tool wraps NestedToolCall{cell_id,
   runtime_tool_call_id, tool_name, tool_kind, input} and
   runs under the captured OTEL context; notify forwards
   (call_id, cell_id, text); closed removes the cell from the
   registry BEFORE delegate.cell_closed. *)
let host_closed_steps = [ "remove_from_cells"; "delegate_cell_closed" ]

(* commit_completion (host): biased select on the cell token
   vs stored_values lock -- cancellation wins ties and
   returns Rejected without locking; then
   cell_state.commit_completion with the extend+drop closure. *)
let host_commit_admission ~cancelled ~lock_ready =
  if cancelled then Rejected
  else if lock_ready then Committed
  else Rejected

let cell_task_failed_wording ~cell_id ~err =
  Printf.sprintf "code-mode cell %s task failed: %s" cell_id err

(* ============================================================ *)
(* 3. service.rs: InProcessCodeModeSession                      *)
(* ============================================================ *)

let yield_grace_period_ms = 1000
let min_yield_time_for_grace_ms = 10_000

(* with_options_and_tool_preloads forces max_heap_size_bytes
   to None regardless of caller options (in-process sessions
   never cap the heap); every other limit passes through.
   Output truncation mode is fixed at creation for all cells
   and observations of the session. *)
let in_process_max_heap_size_bytes = None

(* resolve_yield_timeout: yield >= 10s gets +1s grace
   (saturating add); below, exact. Then min with
   max_yield_time_ms when set. *)
let resolve_yield_timeout_ms ~yield_time_ms ~max_yield_time_ms =
  let timeout =
    if yield_time_ms >= min_yield_time_for_grace_ms then
      yield_time_ms + yield_grace_period_ms
    else yield_time_ms
  in
  match max_yield_time_ms with
  | Some limit -> min timeout limit
  | None -> timeout

(* runtime_request: namespace_instructions become Arc<str>
   map; each tool's global_name = normalize_code_mode_
   identifier(name), namespace_instructions attached by the
   tool's namespace lookup; shared_catalog only when a
   revision is present AND tools nonempty, else per-tool Arc.
   Catalog revision rules under the catalog mutex:
   revision 0 -> "invalid code-mode catalog revision";
   empty tools + revision != cached -> "unknown code-mode
   catalog revision", empty + equal -> reuse cached catalog;
   nonempty + revision > cached -> install (revision, tools);
   nonempty + revision == cached + tools differ ->
   "conflicting code-mode catalog revision"; nonempty +
   revision < cached -> late full request runs with its own
   tools, cache untouched. Poisoned mutex recovered. *)
let invalid_catalog_revision = "invalid code-mode catalog revision"
let unknown_catalog_revision = "unknown code-mode catalog revision"
let conflicting_catalog_revision = "conflicting code-mode catalog revision"

type catalog_cache = { mutable revision : int; mutable tools : string list }

type catalog_outcome =
  | Catalog_reuse_cached
  | Catalog_install
  | Catalog_own_tools
  | Catalog_error of string

let catalog_revision_step cache ~revision ~tools =
  if revision = 0 then Catalog_error invalid_catalog_revision
  else if tools = [] then
    if revision <> cache.revision then Catalog_error unknown_catalog_revision
    else Catalog_reuse_cached
  else if revision > cache.revision then begin
    cache.revision <- revision;
    cache.tools <- tools;
    Catalog_install
  end
  else if revision = cache.revision && tools <> cache.tools then
    Catalog_error conflicting_catalog_revision
  else Catalog_own_tools

let shared_catalog_used ~revision_present ~tools_nonempty =
  revision_present && tools_nonempty

(* execute: yield_time_ms defaults to DEFAULT_EXEC_YIELD_TIME_MS
   (protocol), preempt token defaults to a fresh never-
   cancelled token; the initial event is awaited on a spawned
   task feeding a oneshot, so execute returns StartedCell
   before the frontier. execute_to_pending awaits inline with
   PendingFrontier and no yield signal. *)
let execute_steps =
  [ "default_yield_time"; "runtime_request"; "runtime_execute";
    "spawn_initial_event_task"; "started_cell_from_receiver" ]

(* pending_outcome: Pending -> Pending{cell_id, rendered,
   pending_tool_call_ids}; any other event -> Completed(
   runtime_response). runtime_response: Yielded/Completed/
   Terminated map 1:1 with code_mode_host_duration=None
   in-process; Pending is the error "cell returned a pending
   frontier unexpectedly". *)
let pending_frontier_unexpected =
  "cell returned a pending frontier unexpectedly"

type runtime_response_kind =
  | Resp_yielded
  | Resp_result
  | Resp_terminated
  | Resp_error of string

let runtime_response_kind = function
  | Yielded _ -> Resp_yielded
  | Completed _ -> Resp_result
  | Terminated _ -> Resp_terminated
  | Pending _ -> Resp_error pending_frontier_unexpected

(* wait/terminate/wait_to_pending: MissingCell|ClosedCell at
   admission OR at event delivery both become MissingCell
   outcome with missing_cell_response -- a Completed event
   whose error_text is "exec cell {id} not found" run through
   a fresh collector (so server mode bounds it like any
   error). Other errors propagate as strings.
   wait_to_pending passes max_output_tokens=None. *)
let missing_cell_error_text cell_id =
  Printf.sprintf "exec cell %s not found" cell_id

type wait_outcome_kind = Wait_live | Wait_missing | Wait_error of string

let wait_outcome_of_error = function
  | Missing_cell _ | Closed_cell _ -> Wait_missing
  | other -> Wait_error (session_error_text other)

(* rendered_items: Client mode -> untruncated items verbatim;
   Server mode -> render_output(items, max_output_tokens).
   ProtocolDelegate tracing span: code_mode.runtime.invoke_tool
   with cell.id / runtime_tool_call_id / tool_name /
   tool_namespace fields; cell id conversions are string
   identity both ways. *)
let invoke_tool_span_name = "code_mode.runtime.invoke_tool"
let in_process_host_duration = None

(* ============================================================ *)
(* 4. output collector + event channel                          *)
(* ============================================================ *)

let max_server_diagnostic_bytes = 64 * 1024
let max_output_items = 32 * 1024
let event_capacity = 4
let text_block_bytes = 4096
let script_error_label = "Script error:\n"

(* OutputCollector: Client(Vec) unbounded; Server(Option<Box<
   BoundedOutput>>) allocates only on first push. take leaves
   an empty collector of the same mode. try_deliver restores
   the whole collector (omissions included) on a failed send
   and returns false. *)
type collector_mode = Client_mode | Server_mode

type collector = {
  mode : collector_mode;
  mutable items : string list;
  mutable allocated : bool;
}

let collector_new mode = { mode; items = []; allocated = false }

let collector_push c item =
  (match c.mode with
   | Client_mode -> ()
   | Server_mode -> c.allocated <- true);
  c.items <- c.items @ [ item ]

let collector_take c =
  let taken = c.items in
  c.items <- [];
  c.allocated <- false;
  taken

(* collect_error: Client returns error_text untouched. Server
   pushes the error into the bounded output (sharing the
   observation budget) and returns the original string when
   its capacity fits the 64KiB diagnostic bound, else a
   middle-truncation with "…" marker at 64KiB -- capacity,
   not length, decides reuse. *)
let collect_error_decision mode ~capacity =
  match mode with
  | Client_mode -> `Verbatim
  | Server_mode ->
      if capacity <= max_server_diagnostic_bytes then `Verbatim
      else `Truncate_middle

(* OutputOmission counters saturate (u64 saturating_add);
   push_gap merges into the last gap when the boundary is
   the same, else appends. A nonzero UTF-8 byte offset in
   the boundary marks loss inside one text item. *)
type omission = {
  text_bytes : int;
  text_items : int;
  image_items : int;
  audio_items : int;
}

let omission_zero =
  { text_bytes = 0; text_items = 0; image_items = 0; audio_items = 0 }

let saturating_add a b =
  let s = a + b in
  if s < a then max_int else s

let omission_combine a b =
  {
    text_bytes = saturating_add a.text_bytes b.text_bytes;
    text_items = saturating_add a.text_items b.text_items;
    image_items = saturating_add a.image_items b.image_items;
    audio_items = saturating_add a.audio_items b.audio_items;
  }

type output_gap = { boundary : string; omitted : omission }

let push_gap gaps boundary omitted =
  match List.rev gaps with
  | last :: rest when last.boundary = boundary ->
      List.rev ({ last with omitted = omission_combine last.omitted omitted } :: rest)
  | _ -> gaps @ [ { boundary; omitted } ]

(* event_channel: Client -> unbounded Legacy; Server ->
   bounded capacity 4. blocking_send on the bounded channel
   runs only on the dedicated V8 thread (panics in async
   context upstream) and preserves order without making JS
   output helpers return promises. *)
let event_channel_kind = function
  | Client_mode -> `Legacy_unbounded
  | Server_mode -> `Bounded event_capacity

(* ============================================================ *)
(* 5. runtime spawn/run, module loader, timers, v8_init         *)
(* ============================================================ *)

(* v8_init: OnceLock<Result<_,String>>. First call wins;
   same mode -> Ok, different mode -> "V8 was already
   initialized with JIT {enabled|disabled}", stored Err ->
   cloned Err. ensure_v8_initialized defaults Enabled and
   accepts either already-initialized mode. Init order: ICU
   78 common data ("failed to initialize ICU data: {code}"),
   sort-bug flags, --jitless when Disabled, default platform
   (0, false), initialize_platform, initialize. *)
type jit_mode = Jit_enabled | Jit_disabled

let jit_description = function
  | Jit_enabled -> "enabled"
  | Jit_disabled -> "disabled"

let v8_sort_bug_flags =
  "--no-maglev --no-turbolev --no-turbo-inline-array-builtins"

let v8_init_steps mode =
  [ "icu78_common_data"; "sort_bug_flags" ]
  @ (match mode with Jit_disabled -> [ "--jitless" ] | Jit_enabled -> [])
  @ [ "default_platform_0_false"; "initialize_platform"; "initialize" ]

type v8_init_state =
  | V8_uninitialized
  | V8_initialized of jit_mode
  | V8_failed of string

let initialize_v8 state mode =
  match state with
  | V8_uninitialized -> (V8_initialized mode, Ok ())
  | V8_initialized existing when existing = mode -> (state, Ok ())
  | V8_initialized existing ->
      ( state,
        Error
          (Printf.sprintf "V8 was already initialized with JIT %s"
             (jit_description existing)) )
  | V8_failed err -> (state, Error err)

let ensure_v8_initialized = function
  | V8_uninitialized -> (V8_initialized Jit_enabled, Ok ())
  | V8_initialized _ as state -> (state, Ok ())
  | V8_failed err as state -> (state, Error err)

(* spawn_runtime: ensure_v8_initialized first; unbounded
   command + control channels; sync_channel(1) for the isolate
   handle; supervised thread enters the tokio runtime guard;
   caller blocks on the handle recv -- a dead thread is
   "failed to initialize code mode runtime". Supervision:
   catch_unwind; panic -> failure handler
   "code-mode V8 runtime thread panicked" then ThreadPanicked
   event, both best-effort. *)
let spawn_runtime_steps =
  [ "ensure_v8_initialized"; "command_channel"; "control_channel";
    "isolate_handle_sync_channel_1"; "supervised_thread";
    "recv_isolate_handle" ]

let failed_to_initialize_runtime = "failed to initialize code mode runtime"

(* run_runtime: isolate with default CreateParams (no heap
   limits), handle sent BEFORE any JS; dynamic-import callback
   installed; context; RuntimeState slot (next_tool_call_id=1,
   next_timeout_id=1, exit_requested=false); install_globals
   failure -> Result with empty writes; Started event;
   evaluate_main_module failure -> scope result; completion
   check; command loop. *)
let run_runtime_steps =
  [ "isolate_default_params"; "send_isolate_handle";
    "dynamic_import_callback"; "context"; "runtime_state_slot";
    "install_globals"; "started_event"; "evaluate_main_module";
    "completion_state"; "command_loop" ]

(* Command loop: Terminate breaks silently (no Result event;
   the actor's termination path owns the outcome).
   ToolResponse/ToolError resolve; TimeoutFired invokes;
   ObservePendingFrontier is a no-op command whose only job
   is to re-enter the Pending handshake. After every command:
   microtask checkpoint, completion check, and a settled
   pending promise is dropped (pending_promise=None) so later
   iterations rely on exit_requested alone. *)
type runtime_command =
  | Cmd_tool_response of string
  | Cmd_tool_error of string * string
  | Cmd_timeout_fired of int
  | Cmd_observe_pending_frontier
  | Cmd_terminate

let command_loop_post_steps =
  [ "microtask_checkpoint"; "completion_state"; "drop_settled_promise" ]

(* next_runtime_command: try_recv first (queued command wins
   over Pending); Disconnected -> None (loop ends, no Result);
   Empty -> send Pending, then PauseUntilResumed blocks on
   control: Continue -> blocking command recv, Resume ->
   loop (re-check queue, re-send Pending), Terminate ->
   Terminate command. Control channel closed -> None. *)
type next_command_outcome =
  | Next_command
  | Next_disconnected
  | Next_pending_then_continue
  | Next_pending_then_resume_loop
  | Next_pending_then_terminate
  | Next_control_closed

let next_command_decision ~queue ~control =
  match queue with
  | `Queued -> Next_command
  | `Disconnected -> Next_disconnected
  | `Empty -> (
      match control with
      | `Continue -> Next_pending_then_continue
      | `Resume -> Next_pending_then_resume_loop
      | `Terminate -> Next_pending_then_terminate
      | `Closed -> Next_control_closed)

(* send_scope_result: stored_value_writes cloned from state
   (empty when slot missing); error_text suppressed entirely
   when exit_requested. *)
let scope_result_error ~exit_requested error_text =
  if exit_requested then None else error_text

(* module_loader: origin resource name and source-map URL are
   both "exec_main.mjs", line/col 0, shared-cross-origin true,
   script id 0, opaque false, wasm false. Compile ->
   instantiate(resolve_module_callback) -> evaluate ->
   microtask checkpoint; promise result kept as Global,
   non-promise -> None. Every failure is the exception text
   or "unknown code mode exception"; allocation failures have
   their own wording. resolve_module always throws
   "Unsupported import in exec: {specifier}" (undefined when
   the message itself cannot allocate) and returns None.
   Dynamic import: resolver created first; resolve_module
   throws, so the Some(module) instantiate/evaluate arm is
   unreachable at this baseline; the None arm rejects with
   "unsupported import in exec" (lowercase, no specifier). *)
let exec_main_resource = "exec_main.mjs"
let unknown_code_mode_exception = "unknown code mode exception"
let unsupported_import_prefix = "Unsupported import in exec: "
let unsupported_import_reject = "unsupported import in exec"
let failed_to_instantiate_module = "failed to instantiate module"
let failed_to_evaluate_module = "failed to evaluate module"

(* completion_state: exit_requested -> Completed(None) even
   if the module promise is still pending (termination during
   a microtask); no promise -> Completed(None); Fulfilled ->
   Completed(None); Rejected -> Completed(Some(error text));
   Pending -> Pending. *)
type promise_state = Promise_pending | Promise_fulfilled | Promise_rejected of string

let completion_state ~exit_requested promise =
  if exit_requested then `Completed None
  else
    match promise with
    | None -> `Completed None
    | Some Promise_pending -> `Pending
    | Some Promise_fulfilled -> `Completed None
    | Some (Promise_rejected text) -> `Completed (Some text)

(* resolve_tool_response: unknown id -> "unknown tool call
   `{id}`"; MCP results are marked after json_to_v8; error
   rejects with a plain string value (not an Error object);
   a caught exception after resolve/reject still fails the
   cell with the exception text. *)
let unknown_tool_call_wording id = Printf.sprintf "unknown tool call `%s`" id

(* timers: normalize_delay_ms -- non-finite or <=0 -> 0, else
   trunc toward zero capped at u64::MAX as f64. Ids from 1,
   saturating_add. Delay conversion can run JS (valueOf) that
   calls exit(): exit_requested after conversion -> Ok(None),
   no timer armed, no id consumed. clearTimeout: no arg /
   null / undefined -> Ok no-op; non-numeric ->
   "clearTimeout expects a numeric timeout id"; non-finite or
   <=0 -> no-op; else trunc capped. Clearing after exit is a
   no-op (pending map left for isolate drop). Invoke removes
   first, unknown id is Ok, receiver undefined, no args,
   caught exception fails the cell. ScheduledTimeout drop
   aborts the sleep task. *)
let normalize_delay_ms delay =
  if not (Float.is_finite delay) || delay <= 0.0 then 0.0
  else min (Float.trunc delay) 18446744073709551616.0

let clear_timeout_id value =
  match value with
  | None -> Ok None
  | Some delay ->
      if not (Float.is_finite delay) || delay <= 0.0 then Ok None
      else Ok (Some (min (Float.trunc delay) 18446744073709551616.0))

let set_timeout_expects_function = "setTimeout expects a function callback"
let clear_timeout_expects_numeric = "clearTimeout expects a numeric timeout id"
let runtime_state_unavailable = "runtime state unavailable"

(* ============================================================ *)
(* 6. ui sandbox (plugin isolate)                               *)
(* ============================================================ *)

(* ui::run hosts UI plugins in a sandbox-enabled V8 isolate;
   without it: "sandbox-enabled V8 required". Engine globals
   are restricted ("failed to restrict UI globals"), console
   is among the removed/restricted names, module imports
   reject with "module imports are unavailable", plugin
   source compiles as "plugin.mjs" with default export.
   Instance ids are u64; 0/invalid -> "invalid plugin
   instance ID". Wire packets are JSON lines:
   {"instance":N,"message":{"type":"initialized"|"reply"|
   "closed"|"error",...}}; error code "execution_failed"
   with scriptError possibly null. *)
let sandbox_enabled_v8_required = "sandbox-enabled V8 required"
let failed_to_restrict_ui_globals = "failed to restrict UI globals"
let invalid_plugin_instance_id = "invalid plugin instance ID"
let module_imports_unavailable = "module imports are unavailable"
let plugin_module_name = "plugin.mjs"
let plugin_execution_deadline = "plugin execution deadline exceeded"
let plugin_input_stopped = "plugin input stopped"
let plugin_instance_closed = "plugin instance closed"
let plugin_instance_output_full = "plugin instance output full"
let plugin_close_already_scheduled = "plugin close already scheduled"

(* workers: command queue = MAX_INSTANCES*(MAX_IN_FLIGHT_TURNS
   +1), output queue = MAX_INSTANCES*(OUTPUT_SLOTS_PER_INSTANCE
   +1)+1, OUTPUT_SLOTS_PER_INSTANCE = MAX_IN_FLIGHT_TURNS+1.
   Threads named ui-plugin-executor / ui-plugin-output /
   ui-plugin-watchdog. fatal() exits the helper; init failure
   prints "plugin isolate initialization failed: {error}",
   helper failure "plugin helper failed: {error}". *)
let ui_thread_names =
  [ "ui-plugin-executor"; "ui-plugin-output"; "ui-plugin-watchdog" ]

let command_queue_capacity ~max_instances ~max_in_flight_turns =
  max_instances * (max_in_flight_turns + 1)

let output_slots_per_instance ~max_in_flight_turns = max_in_flight_turns + 1

let output_queue_capacity ~max_instances ~max_in_flight_turns =
  (max_instances * (output_slots_per_instance ~max_in_flight_turns + 1)) + 1

(* watchdog: an armed execution past its deadline terminates
   the isolate ("plugin execution deadline exceeded");
   disarm on completion; Observer drop releases the slot.
   failures: at most 32 recorded promise rejections
   (MAX_REJECTIONS), checkpoint surfaces the first as a
   PluginScriptError; excess rejections are dropped, not
   queued. *)
let max_rejections = 32

let record_rejection ~recorded =
  if recorded >= max_rejections then `Dropped else `Recorded

(* ============================================================ *)
(* 7. disabled provider, catalog admission, host entry          *)
(* ============================================================ *)

(* disabled.rs: availability and create_session both Err
   "code-mode host is disabled"; create_session_with_limits
   ignores limits and delegates to create_session. *)
let code_mode_host_disabled = "code-mode host is disabled"

(* tool_catalog.rs CatalogAdmission::prepare: empty tools ->
   None (no admission, caller sends self-contained request);
   catalog mutex try_lock_owned failure -> None (concurrent
   admission never blocks); exact match (namespace
   instructions equal, same length, elementwise Arc eq) ->
   replacement None, revision unchanged; else revision
   checked_add(1) -- overflow -> None -- old tools cleared
   BEFORE acknowledgement (cancellation cannot reuse a stale
   revision), instructions cloned, replacement =
   shared_catalog(tools). accepted() installs the replacement;
   dropping without accepted leaves tools=None at the new
   revision. *)
type catalog_admission =
  | Admission_none
  | Admission_reuse of int
  | Admission_replace of int

let catalog_prepare ~tools_empty ~lock_available ~exact_match ~revision =
  if tools_empty then Admission_none
  else if not lock_available then Admission_none
  else if exact_match then Admission_reuse revision
  else if revision = max_int then Admission_none
  else Admission_replace (revision + 1)

(* host main/lib: binary codex-code-mode-host, current_thread
   tokio runtime; listen address printed as
   "http://{local_address}" on stdout (the parent handshake)
   and logged "codex-code-mode-host listening on
   http://{local_address}"; bind failure context "failed to
   bind code-mode gRPC host to {bind_address}", listener
   failure "code-mode gRPC TCP listener failed", stdio
   failure "code-mode gRPC stdio connection failed", address
   publish/read contexts, OTEL provider failure context,
   OTEL shutdown timeout 5s, telemetry environment
   "code-mode-host". --listen conflicts with otel flags. *)
let host_binary_name = "codex-code-mode-host"
let otel_shutdown_timeout_secs = 5
let host_listen_conflicts = [ "otel_trace_listen"; "otel_trace_exporter" ]

(* grpc/validation.rs: identifiers bounded per field --
   empty -> "code-mode {field} must not be empty", over ->
   "code-mode {field} exceeds {maximum} bytes", non-UUID ->
   "code-mode {field} must be a UUID"; tool subscription
   filters capped at 64 ("code-mode tool subscription
   exceeds 64 filters"); fields: wait ID, execution ID, tool
   name, tool namespace (MAX_IDENTIFIER_BYTES). *)
let max_tool_filters = 64

let validation_empty field =
  Printf.sprintf "code-mode %s must not be empty" field

let validation_exceeds field maximum =
  Printf.sprintf "code-mode %s exceeds %d bytes" field maximum

let validation_uuid field = Printf.sprintf "code-mode %s must be a UUID" field

let validation_filters =
  Printf.sprintf "code-mode tool subscription exceeds %d filters"
    max_tool_filters

let validate_identifier ~field ~maximum value =
  if value = "" then Error (validation_empty field)
  else if String.length value > maximum then
    Error (validation_exceeds field maximum)
  else Ok value

(* grpc/waits.rs: wait ids are single-use -- reuse is
   "code-mode wait ID `{id}` was reused"; a cancelled wait is
   Status::cancelled "code-mode wait was cancelled"; a closed
   session is Status::cancelled "code-mode session is
   closed". Host caps: MAX_ACTIVE_CELLS 2048, recent request
   id ring 4096, positioned notices 4, in-flight requests and
   outgoing channel each 2*MAX_PENDING_DELEGATE_CALLS. *)
let max_active_cells = 2048
let max_recent_request_ids = 4096
let max_positioned_notices = 4
let wait_cancelled = "code-mode wait was cancelled"
let session_closed = "code-mode session is closed"

let wait_id_reused id = Printf.sprintf "code-mode wait ID `%s` was reused" id

let max_in_flight_requests ~max_pending_delegate_calls =
  max_pending_delegate_calls * 2
