(* Agent-turn lifecycle state for ChatWidget.
   Upstream: codex-rs/tui/src/chatwidget/turn_lifecycle.rs
   at 52baeae, body (16 residual declarations; inline tests
   stay registered): SteerHint, QuestionTurn,
   TurnLifecycleState and its methods.  Instants/durations
   are milliseconds; SleepInhibitor is the pair
   (prevent_idle_sleep, turn_running) it exposes here;
   CompletionBoundary/PendingGeneratedImages are carried
   as the boundary tag / pending-image id list.
   ococ overlap: lib/mini.ml turn-running flag shape. *)

type steer_hint = Hidden | Pending | Acknowledged

type turn_status =
  | In_progress
  | Completed
  | Interrupted
  | Failed
  | Cancelled

type turn = {
  id : string;
  started_at : int option; (* epoch seconds, upstream i64 *)
  status : turn_status;
}

type question_turn = {
  q_id : string;
  q_started_at : int option;
  mutable q_status : turn_status;
}

type completion_boundary = Deferred | Rendered

type sleep_inhibitor = {
  prevent_idle_sleep : bool;
  mutable inhibitor_turn_running : bool;
}

type turn_lifecycle_state = {
  mutable sleep_inhibitor : sleep_inhibitor;
  (* Tracks whether codex-core currently considers an agent
     turn to be in progress. *)
  mutable agent_turn_running : bool;
  (* Pin the running turn's behavior even if the next turn's
     settings change. *)
  mutable persistent_turn : bool;
  mutable sleep_item_id : string option;
  mutable running_from_history : bool;
  mutable elapsed_at_idle : (string * int) option;
  mutable last_turn_id : string option;
  (* A delayed turn/completed can arrive after another turn
     has started. *)
  mutable completing_turn_id : string option;
  (* The owner of the local question draft is independent of
     the activity indicator. *)
  mutable question_turn : question_turn option;
  mutable steer_hint : steer_hint;
  (* A live or restored turn makes the parent available for
     side-chat creation. *)
  mutable has_turn_history : bool;
  (* Cloud confirmed admission to a turn whose live start we
     have yet to process. *)
  mutable admitted_turn_id : string option;
  mutable budget_limited_turn_ids : string list;
  (* Terminal boundaries, including those waiting for their
     history page. *)
  mutable rendered_completion_turn_ids :
    (string * completion_boundary) list;
  mutable generated_images : string list;
  mutable goal_status_active_turn_started_at_ms : int option;
}

let sleep_inhibitor_new prevent_idle_sleep =
  { prevent_idle_sleep; inhibitor_turn_running = false }

let sleep_inhibitor_set_turn_running inhibitor running =
  inhibitor.inhibitor_turn_running <- running

let turn_lifecycle_state_new prevent_idle_sleep =
  { sleep_inhibitor = sleep_inhibitor_new prevent_idle_sleep;
    agent_turn_running = false; persistent_turn = false;
    sleep_item_id = None; running_from_history = false;
    elapsed_at_idle = None; last_turn_id = None;
    completing_turn_id = None; question_turn = None;
    steer_hint = Hidden; has_turn_history = false;
    admitted_turn_id = None; budget_limited_turn_ids = [];
    rendered_completion_turn_ids = []; generated_images = [];
    goal_status_active_turn_started_at_ms = None }

let start state now_ms =
  state.steer_hint <- Hidden;
  state.agent_turn_running <- true;
  state.sleep_item_id <- None;
  state.running_from_history <- false;
  state.goal_status_active_turn_started_at_ms <- Some now_ms;
  sleep_inhibitor_set_turn_running state.sleep_inhibitor true

let finish state =
  state.steer_hint <- Hidden;
  state.agent_turn_running <- false;
  state.persistent_turn <- false;
  state.sleep_item_id <- None;
  state.running_from_history <- false;
  state.goal_status_active_turn_started_at_ms <- None;
  sleep_inhibitor_set_turn_running state.sleep_inhibitor false

let record_question_turn state (turn : turn) =
  let started_at =
    match turn.started_at with
    | Some _ as started -> started
    | None -> (
        match state.question_turn with
        | Some previous when previous.q_id = turn.id ->
            previous.q_started_at
        | _ -> None)
  in
  state.question_turn <-
    Some
      { q_id = turn.id; q_started_at = started_at;
        q_status = turn.status }

(* A delayed completion can belong to an older turn outside
   the history page.  Only a known later start supersedes
   another turn's draft, even after success. *)
let record_question_completion state (turn : turn) =
  let superseded =
    match state.question_turn with
    | Some owner when owner.q_id <> turn.id ->
        not
          (match (owner.q_started_at, turn.started_at) with
           | Some current, Some incoming -> incoming > current
           | _ -> false)
    | _ -> false
  in
  if not superseded then record_question_turn state turn

let fail_question_turn state id =
  match state.question_turn with
  | Some turn when turn.q_id = id && turn.q_status = In_progress ->
      turn.q_status <- Failed
  | _ -> ()

let question_status state id =
  match state.question_turn with
  | Some turn when turn.q_id = id -> Some turn.q_status
  | _ -> None

let defer_completion state (turn : turn) =
  if not (List.mem_assoc turn.id state.rendered_completion_turn_ids)
  then
    state.rendered_completion_turn_ids <-
      (turn.id, Deferred) :: state.rendered_completion_turn_ids

let is_settled state turn_id =
  List.mem_assoc turn_id state.rendered_completion_turn_ids

let is_persistent_turn state =
  state.agent_turn_running && state.persistent_turn

let is_running_or_admitted state =
  state.agent_turn_running || state.admitted_turn_id <> None

let restore_running state running now_ms =
  state.steer_hint <- Hidden;
  state.agent_turn_running <- running;
  state.goal_status_active_turn_started_at_ms <-
    (if running then Some now_ms else None);
  sleep_inhibitor_set_turn_running state.sleep_inhibitor running

let reset_thread state =
  finish state;
  state.last_turn_id <- None;
  state.question_turn <- None;
  state.elapsed_at_idle <- None;
  state.has_turn_history <- false;
  state.admitted_turn_id <- None;
  state.budget_limited_turn_ids <- [];
  state.rendered_completion_turn_ids <- [];
  state.generated_images <- []

let set_prevent_idle_sleep state enabled =
  state.sleep_inhibitor <- sleep_inhibitor_new enabled;
  sleep_inhibitor_set_turn_running state.sleep_inhibitor
    state.agent_turn_running

let mark_budget_limited state turn_id =
  if not (List.mem turn_id state.budget_limited_turn_ids) then
    state.budget_limited_turn_ids <-
      turn_id :: state.budget_limited_turn_ids

let take_budget_limited state turn_id =
  if List.mem turn_id state.budget_limited_turn_ids then (
    state.budget_limited_turn_ids <-
      List.filter
        (fun id -> id <> turn_id)
        state.budget_limited_turn_ids;
    true)
  else false
