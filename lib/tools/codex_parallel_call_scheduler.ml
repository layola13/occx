(* Parallel-call scheduling semantics (tools side).
   Upstream: core/src/tools/parallel.rs (ToolCallRuntime,
   handle_tool_call / handle_tool_call_with_source, the
   parallel_execution RwLock admission, ToolAbort /
   ToolDispatchError, stopped_response / failure_response,
   tool_path_incomplete_reason, ToolCallTimingGuard),
   core/src/tools/context.rs (AbortedToolOutput wording),
   core/src/tools/lifecycle.rs (notify_tool_aborted),
   core/src/function_tool.rs (OrCancelToolExt).
   The async runtime itself is host injection: this module is
   the scheduling state machine the host drives — admission
   lock mode, cancellation points, abort classification and
   result shaping, in upstream order.
   ococ reuse: ococ lib/ai_loop.ml / background_jobs.ml carry
   opencode loop semantics and are not reused; the lock is the
   plain reader/writer discipline transcribed below. New code:
   codex admission/abort semantics have no ococ counterpart. *)

module Spec = Codex_tool_spec
module Registry = Codex_registry

let public_tool_name = "exec"
let wait_tool_name = "wait"

(* ToolCallSource (router.rs) *)
type call_source =
  | Direct
  | Direct_plaintext_message
  | Code_mode of { cell_id : string; runtime_tool_call_id : string }

let call_source_is_code_mode = function Code_mode _ -> true | _ -> false

(* IncompleteReason (analytics) subset used by parallel.rs *)
type incomplete_reason = Unclassified | Unsupported_operation

(* tool_path_incomplete_reason: follow-up agent operations lack
   runtime capture even from code mode; untrusted tools that
   collide with built-in exec/wait names keep conservative
   invalidation. Trusted exec/wait and ordinary tools: None. *)
let tool_path_incomplete_reason (name : Spec.tool_name) ~is_trusted
    ~registered =
  let trusted = registered && is_trusted in
  let is_default_namespace =
    match name.Spec.namespace with
    | None | Some "" | Some "functions" -> true
    | Some _ -> false
  in
  match name.Spec.name with
  | n when (n = public_tool_name || n = wait_tool_name)
           && is_default_namespace && not trusted ->
      Some Unclassified
  | "send_input" | "close_agent" | "resume_agent" | "list_agents"
  | "followup_task" | "interrupt_agent" | "stop_agent" | "send_message" ->
      Some (if trusted then Unsupported_operation else Unclassified)
  | _ -> None

(* Admission lock: supports_parallel takes the read side,
   everything else the exclusive write side
   (tool_dispatch.parallel_lock / exclusive_lock spans). *)
type lock_mode = Parallel_read | Exclusive_write

let lock_mode_of ~supports_parallel =
  if supports_parallel then Parallel_read else Exclusive_write

let lock_span_name = function
  | Parallel_read -> "tool_dispatch.parallel_lock"
  | Exclusive_write -> "tool_dispatch.exclusive_lock"

(* Reader/writer admission state machine. Writers are exclusive
   and block new readers once queued (tokio RwLock fairness:
   write-preferring queue), readers batch. *)
type admission = {
  mutable active_readers : int;
  mutable active_writer : bool;
  mutable queued : (string * lock_mode) list;
  mutable admitted_order : string list;
}

let create_admission () =
  { active_readers = 0; active_writer = false; queued = [];
    admitted_order = [] }

let can_admit state mode =
  match mode with
  | Parallel_read ->
      (not state.active_writer)
      && not
           (List.exists
              (fun (_, m) -> m = Exclusive_write)
              state.queued)
  | Exclusive_write ->
      (not state.active_writer) && state.active_readers = 0

type admission_outcome = Admitted | Queued

let request_admission state call_id mode =
  if state.queued = [] && can_admit state mode then begin
    (match mode with
     | Parallel_read -> state.active_readers <- state.active_readers + 1
     | Exclusive_write -> state.active_writer <- true);
    state.admitted_order <- state.admitted_order @ [ call_id ];
    Admitted
  end
  else begin
    state.queued <- state.queued @ [ (call_id, mode) ];
    Queued
  end

(* Release, then admit from the head of the queue while the
   head can run; consecutive readers batch, a writer stops the
   batch. Returns newly admitted call ids in order. *)
let release_admission state mode =
  (match mode with
   | Parallel_read ->
       state.active_readers <- max 0 (state.active_readers - 1)
   | Exclusive_write -> state.active_writer <- false);
  let admitted = ref [] in
  let rec drain () =
    match state.queued with
    | (call_id, head_mode) :: rest when can_admit state head_mode ->
        state.queued <- rest;
        (match head_mode with
         | Parallel_read ->
             state.active_readers <- state.active_readers + 1
         | Exclusive_write -> state.active_writer <- true);
        state.admitted_order <- state.admitted_order @ [ call_id ];
        admitted := !admitted @ [ call_id ];
        if head_mode = Parallel_read then drain ()
    | _ -> ()
  in
  drain ();
  !admitted

let cancel_queued state call_id =
  let before = List.length state.queued in
  state.queued <-
    List.filter (fun (id, _) -> id <> call_id) state.queued;
  List.length state.queued <> before

(* ---- dispatch lifecycle ---- *)

(* ToolAbort / ToolDispatchError *)
type tool_abort = Before_dispatch | User of float

type dispatch_error =
  | Call_error of Registry.function_call_error
  | Aborted of tool_abort

(* Phases of handle_tool_call_with_source, in order. Readiness
   and admission stay cancellable even when the handler must
   finish (finishes_on_cancellation); the handler phase is
   cancellable only for tools that do not finish. *)
type dispatch_phase =
  | Validate_call_state
  | Message_admission
  | Budget_check
  | Wait_until_ready
  | Admission_lock
  | Handler
  | Result_ready
  | Collect

let dispatch_phase_order =
  [ Validate_call_state; Message_admission; Budget_check;
    Wait_until_ready; Admission_lock; Handler; Result_ready; Collect ]

let phase_cancellable ~finishes_on_cancellation = function
  | Validate_call_state | Message_admission | Budget_check
  | Wait_until_ready | Admission_lock ->
      true
  | Handler -> not finishes_on_cancellation
  | Result_ready | Collect -> false

(* Work-budget exhaustion and a tool-start denial abort before
   dispatch (result_ready recorded, stopped_response shape).
   Admission/readiness cancellation is different: or_cancel_tool
   maps it to RespondToModel("tool call cancelled"), a plain
   call error with no readiness event. *)
let pre_dispatch_abort ~budget_exhausted ~tool_start_denied =
  if budget_exhausted || tool_start_denied then Some Before_dispatch
  else None

let admission_cancelled_error =
  Registry.Respond_to_model "tool call cancelled"

(* Cancellation while the handler runs: finishes_on_cancellation
   tools run to completion and their real result wins; others
   are aborted and reported as User(secs) with the elapsed
   floor of 0.1s. A result that lands before the abort is
   observed is kept unless cancellation already fired, in
   which case a non-abort result is replaced by User abort. *)
let user_abort_secs elapsed = max elapsed 0.1

type handler_outcome =
  | Completed of string
  | Failed of Registry.function_call_error
  | Cancelled

(* Full completion rule (parallel.rs): on cancellation the
   dispatch is awaited to its real result when the tool
   finishes on cancellation, a terminal outcome is already
   published, or the dispatch already finished; otherwise it
   is aborted as User.  Afterwards, a cancelled call whose
   result is not already an abort and which published no
   terminal outcome is still replaced by a User abort. *)
let resolve_cancellation_full ~finishes_on_cancellation ~cancelled
    ~terminal_outcome_set ~dispatch_finished ~elapsed outcome =
  let awaited_real_result =
    finishes_on_cancellation || terminal_outcome_set || dispatch_finished
  in
  match outcome with
  | Cancelled -> Error (Aborted (User (user_abort_secs elapsed)))
  | Completed _ | Failed _
    when cancelled && (not awaited_real_result || not terminal_outcome_set)
    ->
      Error (Aborted (User (user_abort_secs elapsed)))
  | Completed text -> Ok text
  | Failed err -> Error (Call_error err)

let resolve_cancellation ~finishes_on_cancellation ~cancelled ~elapsed
    outcome =
  resolve_cancellation_full ~finishes_on_cancellation ~cancelled
    ~terminal_outcome_set:finishes_on_cancellation
    ~dispatch_finished:false ~elapsed outcome

(* AbortedToolOutput wording (context.rs): by_user selects the
   wall-time shape only for default-namespace exec_command. *)
let aborted_message = function
  | Before_dispatch -> "aborted before dispatch"
  | User secs -> Printf.sprintf "aborted by user after %.1fs" secs

let aborted_wall_time_message secs =
  Printf.sprintf "Wall time: %.1f seconds\naborted by user" secs

let aborted_message_for_tool (name : Spec.tool_name) abort =
  match abort with
  | User secs
    when name.Spec.name = "exec_command"
         && (match name.Spec.namespace with
             | None | Some "" | Some "functions" -> true
             | Some _ -> false) ->
      aborted_wall_time_message secs
  | _ -> aborted_message abort

(* stopped_response: abort becomes a successful-shaped tool
   output carrying the aborted message, never an error item.
   notify_tool_aborted fires exactly once, gated by the
   terminal-outcome set-once. *)
type terminal_outcome = Outcome_completed | Outcome_aborted
  | Outcome_failed

type call_state = {
  mutable terminal : terminal_outcome option;
  mutable delivered_assistant_message : string option;
  mutable handler_started_at : float option;
}

let create_call_state () =
  { terminal = None; delivered_assistant_message = None;
    handler_started_at = None }

let set_terminal_once state outcome =
  match state.terminal with
  | Some _ -> false
  | None ->
      state.terminal <- Some outcome;
      true

let should_notify_aborted state = set_terminal_once state Outcome_aborted

(* failure_response: Fatal escapes as a turn error; every other
   FunctionCallError becomes a function/custom call output item
   carrying the error wording. Payload kind selects the item
   shape. *)
type payload_kind = Function_payload | Custom_payload | Tool_search_payload

(* failure_response item shapes: function/custom carry the
   message with success=false; tool-search carries no message
   at all -- status "completed", execution "client", no tools. *)
type failure_item =
  | Function_call_output of
      { call_id : string; output : string; success : bool }
  | Custom_tool_call_output of
      { call_id : string; output : string; success : bool }
  | Tool_search_output of
      { call_id : string; status : string; execution : string }

let failure_response ~call_id ~payload err =
  match err with
  | Registry.Fatal message -> Error (`Fatal message)
  | other ->
      let output = Registry.function_call_error_to_string other in
      Ok
        (match payload with
         | Function_payload ->
             Function_call_output { call_id; output; success = false }
         | Custom_payload ->
             Custom_tool_call_output { call_id; output; success = false }
         | Tool_search_payload ->
             Tool_search_output
               { call_id; status = "completed"; execution = "client" })

(* tool_task_join_error *)
let tool_task_join_error detail =
  Registry.Fatal
    (Printf.sprintf "tool task failed to receive: %s" detail)

(* Result-ready recording: every non-Fatal completion records
   readiness before encoding/collection; Fatal has no readiness
   event. Finished calls release their ids even before
   collection. *)
let records_result_ready = function
  | Ok _ -> true
  | Error (Call_error (Registry.Fatal _)) -> false
  | Error _ -> true

(* ---- timing guard ---- *)

(* ToolCallTimingGuard::capture: direct calls only; nested
   code-mode calls never create overlapping timing events.
   finish is consumed exactly once and excludes dispatch
   waiting (handler start, not call start, is the epoch when
   set). *)
type timing_guard = {
  started_at : float;
  state : call_state;
  mutable finished : bool;
}

let capture_timing ~started_at ~source state =
  match source with
  | Code_mode _ -> None
  | Direct | Direct_plaintext_message ->
      Some { started_at; state; finished = false }

let finish_timing guard ~now =
  if guard.finished then None
  else begin
    guard.finished <- true;
    let epoch =
      match guard.state.handler_started_at with
      | Some started -> started
      | None -> guard.started_at
    in
    Some (int_of_float ((now -. epoch) *. 1000.))
  end

(* Batch/gate timing exists only under CriticalPathTiming. *)
let timing_enabled ~critical_path_timing = critical_path_timing

(* ---- batch scheduling over a model step ---- *)

type scheduled_call = {
  call_id : string;
  name : Spec.tool_name;
  supports_parallel : bool;
  source : call_source;
}

(* A batch is partitioned into waves by the admission rules:
   consecutive parallel calls share a wave, an exclusive call
   is a wave of one and fences both sides. Result order is
   always call order regardless of completion order. *)
let schedule_waves calls =
  let rec go waves current = function
    | [] -> List.rev (if current = [] then waves else List.rev current :: waves)
    | call :: rest ->
        if call.supports_parallel then go waves (call :: current) rest
        else
          let waves =
            if current = [] then waves else List.rev current :: waves
          in
          go ([ call ] :: waves) [] rest
  in
  go [] [] calls

let result_order calls = List.map (fun c -> c.call_id) calls

(* supports_parallel resolution: Hidden exposure forces false
   (registry), unknown tools are exclusive. *)
let supports_parallel_of registry name =
  match Registry.supports_parallel_tool_calls registry name with
  | Some supports -> supports
  | None -> false
