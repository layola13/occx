(* Session orchestration event / trace semantics (tools side).
   Upstream: core/src/tools/events.rs (ToolEventCtx,
   ToolEventStage, ToolEmitter begin/finish, exec/patch event
   emission, turn-diff tracker updates, rejection truncation),
   core/src/tools/executed_tool_calls.rs (recorder state,
   retained result bodies, cell binding invalidation),
   core/src/tools/tool_dispatch_trace.rs (rollout-trace
   adapter), core/src/tools/orchestrator.rs (approval ->
   sandbox attempt -> denial retry coordination),
   core/src/tools/lifecycle.rs (source mapping, aborted
   notification).
   Session/rollout writers are host injection; event ordering,
   pairing and invalidation decisions are transcribed.
   ococ reuse: codex_truncation.ml (already transcribed) for
   token-budget truncation; ococ lib/session*.ml is
   opencode-shaped and not reused. *)

module Json = Codex_json
module Spec = Codex_tool_spec
module Registry = Codex_registry
module Parallel = Codex_parallel_call_scheduler

let rejection_message_max_tokens = 900

(* truncate_rejection_message: middle truncation at the token
   budget; short messages pass through verbatim. *)
let truncate_rejection_message message =
  fst
    (Codex_truncation.truncate_middle_with_token_budget message
       rejection_message_max_tokens)

(* ---- tool events ---- *)

type tool_event_ctx = {
  proposal_started_at_ms : int option;
  sandbox_type : string option;
  executor_environment_id : string option;
  call_id : string;
  turn_id : string;
  thread_id : string;
}

let make_event_ctx ~call_id ~turn_id ~thread_id =
  { proposal_started_at_ms = None; sandbox_type = None;
    executor_environment_id = None; call_id; turn_id; thread_id }

type patch_delta = { exact : bool; empty : bool; changed_files : string list }

type tool_event_failure =
  | Failure_output of string
  | Failure_message of string
  | Failure_rejected of { message : string; delta : patch_delta option }

type tool_event_stage =
  | Begin
  | Success of { output : string; delta : patch_delta option }
  | Failure of tool_event_failure

(* TurnDiffTrackerUpdate: exact+empty delta is a no-op, any
   other known delta is tracked, unknown/invalidated state
   emits an empty turn diff. *)
type tracker_update = Track of patch_delta | Invalidate | No_update

let tracker_update_for_known_delta delta =
  if delta.exact && delta.empty then No_update else Track delta

let tracker_update_for_stage = function
  | Success { delta = Some delta; _ } ->
      tracker_update_for_known_delta delta
  | Failure (Failure_rejected { delta = Some delta; _ }) ->
      (* denied/rejected patches still track committed delta *)
      tracker_update_for_known_delta delta
  | Success { delta = None; _ } -> Invalidate
  | Failure _ -> Invalidate
  | Begin -> No_update

(* ToolEmitter kinds and their begin/end event names. *)
type emitter_kind =
  | Unified_exec_emitter
  | Apply_patch_emitter
  | Mcp_emitter
  | Generic_emitter

let emitter_begin_event = function
  | Unified_exec_emitter -> "exec_command_begin"
  | Apply_patch_emitter -> "patch_apply_begin"
  | Mcp_emitter -> "mcp_tool_call_begin"
  | Generic_emitter -> "tool_call_begin"

let emitter_end_event = function
  | Unified_exec_emitter -> "exec_command_end"
  | Apply_patch_emitter -> "patch_apply_end"
  | Mcp_emitter -> "mcp_tool_call_end"
  | Generic_emitter -> "tool_call_end"

(* Begin/finish pairing: finish without begin and double
   finish are dropped; begin is idempotent per call. *)
type emitter_state = {
  mutable begun : string list;
  mutable finished : string list;
  mutable events : (string * string) list;
}

let create_emitter_state () = { begun = []; finished = []; events = [] }

let emit_begin state kind call_id =
  if List.mem call_id state.begun then false
  else begin
    state.begun <- call_id :: state.begun;
    state.events <- state.events @ [ (emitter_begin_event kind, call_id) ];
    true
  end

let emit_finish state kind call_id =
  if (not (List.mem call_id state.begun))
     || List.mem call_id state.finished
  then false
  else begin
    state.finished <- call_id :: state.finished;
    state.events <- state.events @ [ (emitter_end_event kind, call_id) ];
    true
  end

(* Exec end event fields: exit code, duration, aggregated
   output; rejection carries the truncated message. *)
type exec_end = {
  exit_code : int option;
  duration_ms : int;
  aggregated_output : string;
  rejection : string option;
}

let exec_end_of_stage ~duration_ms = function
  | Success { output; _ } ->
      Some { exit_code = Some 0; duration_ms;
             aggregated_output = output; rejection = None }
  | Failure (Failure_output output) ->
      Some { exit_code = None; duration_ms;
             aggregated_output = output; rejection = None }
  | Failure (Failure_message message)
  | Failure (Failure_rejected { message; _ }) ->
      Some { exit_code = None; duration_ms; aggregated_output = "";
             rejection = Some (truncate_rejection_message message) }
  | Begin -> None

(* ---- executed tool call recorder ---- *)

(* Retained result bodies are keyed by turn; a body is current
   only for its own turn, stale turns are discarded on access
   and late truncated metadata is cleared with them. *)
type recorded_call = {
  call_id : string;
  tool_name : Spec.tool_name;
  source : Parallel.call_source;
  mutable result_metadata : Json.t option;
  mutable output_attached : bool;
  mutable discarded : bool;
}

type recorder = {
  mutable current_turn : string option;
  mutable calls : recorded_call list;
  mutable cells : (string * string) list;
  mutable invalidated_origins : string list;
  mutable recording_strong : bool;
}

let create_recorder () =
  { current_turn = None; calls = []; cells = [];
    invalidated_origins = []; recording_strong = true }

let is_code_mode_wrapper ~tool_mode_is_code_mode (name : Spec.tool_name) source =
  tool_mode_is_code_mode
  && (name.Spec.name = "exec" || name.Spec.name = "wait")
  && not (Parallel.call_source_is_code_mode source)

(* prepare_direct_call: recording is skipped when no strong
   recorder reference remains; code-mode wrappers are recorded
   as cells, not direct calls. *)
let prepare_direct_call recorder ~turn_id ~call_id ~(tool_name : Spec.tool_name) ~source
    ~tool_mode_is_code_mode =
  if not recorder.recording_strong then None
  else if is_code_mode_wrapper ~tool_mode_is_code_mode tool_name source
  then None
  else begin
    recorder.current_turn <- Some turn_id;
    let call =
      { call_id; tool_name; source; result_metadata = None;
        output_attached = false; discarded = false }
    in
    recorder.calls <- recorder.calls @ [ call ];
    Some call
  end

let set_tool_result_metadata call metadata =
  call.result_metadata <- Some metadata

(* attach_direct_call_to_output: only current-turn, undiscarded
   calls attach; attachment is once. *)
let attach_direct_call_to_output recorder call =
  match recorder.current_turn with
  | None -> false
  | Some _ ->
      if call.discarded || call.output_attached then false
      else begin
        call.output_attached <- true;
        true
      end

let discard_call recorder call_id =
  List.iter
    (fun call -> if call.call_id = call_id then call.discarded <- true)
    recorder.calls

(* Cell binding: register_cell binds cell -> output call id;
   invalidate_cell / invalidate_origin drop bindings so late
   nested results cannot attach to a settled cell. *)
let register_cell recorder ~cell_id ~output_call_id =
  recorder.cells <-
    (cell_id, output_call_id)
    :: List.filter (fun (id, _) -> id <> cell_id) recorder.cells

let invalidate_cell recorder ~cell_id =
  recorder.cells <-
    List.filter (fun (id, _) -> id <> cell_id) recorder.cells

let invalidate_origin recorder ~origin =
  if not (List.mem origin recorder.invalidated_origins) then
    recorder.invalidated_origins <- origin :: recorder.invalidated_origins;
  recorder.cells <-
    List.filter (fun (_, output) -> output <> origin) recorder.cells

let observe_cell_origin recorder ~origin =
  not (List.mem origin recorder.invalidated_origins)

let cell_output_call recorder ~cell_id =
  List.assoc_opt cell_id recorder.cells

(* Turn rollover invalidates retained output of the old turn. *)
let rollover_turn recorder ~turn_id =
  (match recorder.current_turn with
   | Some old when old <> turn_id ->
       List.iter (fun call -> call.discarded <- true) recorder.calls;
       recorder.calls <- [];
       recorder.cells <- []
   | _ -> ());
  recorder.current_turn <- Some turn_id

(* ---- dispatch trace adapter ---- *)

type trace_requester =
  | Model_requester of { model_visible_call_id : string }
  | Code_cell_requester of {
      runtime_cell_id : string;
      runtime_tool_call_id : string;
    }

type trace_payload =
  | Trace_function of string
  | Trace_tool_search of string
  | Trace_custom of string

type trace_invocation = {
  thread_id : string;
  codex_turn_id : string;
  tool_call_id : string;
  tool_name : string;
  tool_namespace : string option;
  requester : trace_requester;
  payload : trace_payload;
}

let trace_requester_of_source ~call_id = function
  | Parallel.Direct | Parallel.Direct_plaintext_message ->
      Model_requester { model_visible_call_id = call_id }
  | Parallel.Code_mode { cell_id; runtime_tool_call_id } ->
      Code_cell_requester
        { runtime_cell_id = cell_id; runtime_tool_call_id }

(* tool_namespace is omitted for the default namespace. *)
let trace_invocation ~thread_id ~turn_id ~call_id
    ~(name : Spec.tool_name) ~source ~payload =
  {
    thread_id;
    codex_turn_id = turn_id;
    tool_call_id = call_id;
    tool_name = name.Spec.name;
    tool_namespace =
      (match name.Spec.namespace with
       | None | Some "" | Some "functions" -> None
       | Some ns -> Some ns);
    requester = trace_requester_of_source ~call_id source;
    payload;
  }

type trace_result =
  | Direct_response of Json.t
  | Code_mode_response of Json.t

let trace_result_of_source source value =
  match source with
  | Parallel.Direct | Parallel.Direct_plaintext_message ->
      Direct_response value
  | Parallel.Code_mode _ -> Code_mode_response value

(* Trace pairing: record_result is a no-op when disabled or
   when the result payload cannot be built; record_failed
   always pairs an abandoned dispatch with its end event. *)
type trace_context = { enabled : bool; mutable ended : bool }

let trace_record_result ctx =
  if not ctx.enabled || ctx.ended then false
  else begin
    ctx.ended <- true;
    true
  end

let trace_record_failed ctx =
  if ctx.ended then false
  else begin
    ctx.ended <- true;
    true
  end

(* ---- orchestrator ---- *)

(* ExecApprovalRequirement *)
type approval_requirement =
  | Skip_requirement
  | Needs_approval of { reason : string option }
  | Needs_human_approval of { reason : string option }
  | Forbidden of { reason : string }

type approval_source = Config_source | User_source | Guardian_source

(* Step 1 approval: Skip without strict auto-review approves
   from config with no prompt; Forbidden rejects immediately;
   Skip under strict auto-review still goes through review. *)
type approval_step =
  | Approved_from_config
  | Rejected_forbidden of string
  | Request_approval of { human_once : bool; reason : string option }

let approval_step ~strict_auto_review requirement =
  match requirement with
  | Skip_requirement when not strict_auto_review -> Approved_from_config
  | Forbidden { reason } -> Rejected_forbidden reason
  | Skip_requirement -> Request_approval { human_once = false; reason = None }
  | Needs_approval { reason } ->
      Request_approval { human_once = false; reason }
  | Needs_human_approval { reason } ->
      Request_approval { human_once = true; reason }

let approval_action_error err =
  Printf.sprintf "could not prepare approval action: %s" err

(* Sandbox override for the first attempt: already-approved or
   skip-requirement attempts may run escalated only when the
   tool asked for escalation and no denied-read restrictions
   would be dropped. *)
type sandbox_permissions =
  | Use_default
  | Require_escalated
  | With_additional_permissions

let sandbox_override_for_first_attempt ~permissions ~requirement
    ~has_denied_reads ~already_approved =
  match permissions with
  | Require_escalated ->
      already_approved
      && (match requirement with Skip_requirement -> true | _ -> already_approved)
      && not has_denied_reads
  | Use_default | With_additional_permissions -> false

(* Attempt outcome routing: sandbox denial with an escalatable
   action retries once after a fresh approval decision on the
   escalated action; other errors surface; network approval
   deferred on success, finalized (and its error wins) on
   failure. *)
type attempt_outcome =
  | Attempt_ok
  | Attempt_sandbox_denied
  | Attempt_network_denied
  | Attempt_rejected of string
  | Attempt_error of string

type orchestrator_next =
  | Done
  | Retry_escalated
  | Surface_error of string
  | Finalize_network_then_surface of string

let orchestrator_next ~already_retried ~escalation_approved outcome =
  match outcome with
  | Attempt_ok -> Done
  | Attempt_sandbox_denied when not already_retried ->
      if escalation_approved then Retry_escalated
      else Surface_error "sandbox denied and escalation not approved"
  | Attempt_sandbox_denied -> Surface_error "sandbox denied"
  | Attempt_network_denied -> Finalize_network_then_surface "network denied"
  | Attempt_rejected reason -> Surface_error reason
  | Attempt_error message -> Finalize_network_then_surface message

let sandbox_outcome_label = function
  | Attempt_sandbox_denied -> Some "sandbox_denied"
  | Attempt_network_denied -> Some "network_denied"
  | Attempt_ok | Attempt_rejected _ | Attempt_error _ -> None

(* Deferred network approval: present only when the attempt
   ran under network approval and succeeded. *)
let deferred_network_approval ~had_network_approval outcome =
  had_network_approval && outcome = Attempt_ok
