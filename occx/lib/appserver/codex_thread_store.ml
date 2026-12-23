(* Thread/turn state machine + in-memory store (T8 second pass).
   Upstream: app-server/src/thread_state.rs, thread_status.rs,
   request_processors/thread_processor.rs, thread_lifecycle.rs,
   turn_processor.rs, thread_goal_processor.rs,
   thread_queue_processor.rs, thread_attachments.rs,
   thread_sections.rs, thread_list_state.rs, thread_read_state.rs,
   thread_memory.rs, turn_admission.rs; wire shapes from
   app-server-protocol/src/protocol/v2/{thread,turn,thread_data,
   thread_list}.rs (field names verbatim via codex_protocol.ml).
   Reuse note: ococ lib/session*.ml carries opencode session
   semantics (lion criterion: rewrite surface); only the generic
   hashtable-store shape is shared.  Core execution is a hook:
   the integrator wires codex_turn (provider+tools) through
   [core_hook]; default hook leaves the turn inProgress.
   STUB: rollout persistence/resume-from-disk (protocol track
   codex_rollout), SQLite projection (OCCX-009), guardian/realtime
   turns, multi-agent thread tree. *)

module J = Codex_json
module P = Codex_protocol

type turn_status = In_progress | Completed | Interrupted | Failed

let turn_status_string = function
  | In_progress -> "inProgress"
  | Completed -> "completed"
  | Interrupted -> "interrupted"
  | Failed -> "failed"

type turn = {
  id : string;
  mutable status : turn_status;
  started_at : int option;
  mutable completed_at : int option;
  mutable duration_ms : int option;
  mutable items : J.t list; (* ThreadItem JSON, insertion order *)
  mutable error : J.t option;
  input : J.t; (* raw UserInput array *)
}

type goal = {
  objective : string;
  status : string; (* active|paused|blocked|usageLimited|budgetLimited|complete *)
  token_budget : int option;
  tokens_used : int;
  time_used_seconds : int;
  created_at : int;
  updated_at : int;
}

type queued = { queue_id : string; input : J.t; mutable position : int }

type thread = {
  id : string;
  session_id : string;
  mutable name : string option;
  model : string option;
  model_provider : string;
  mutable cwd : string;
  ephemeral : bool;
  created_at : int;
  mutable updated_at : int;
  mutable archived : bool;
  mutable preview : string;
  mutable turns : turn list;
  mutable active_turn_id : string option;
  mutable goal : goal option;
  mutable queue : queued list;
  mutable attachments : J.t list;
  mutable section_id : string option;
  mutable metadata : (string * J.t) list;
  mutable settings : J.t option;
  mutable memory_mode : string;
  mutable elicitation_count : int;
  mutable subscribed : bool;
  forked_from_id : string option;
  parent_thread_id : string option;
}

type section = { section_id : string; mutable section_name : string }

type project = {
  project_id : string;
  mutable project_name : string;
  mutable root : string option;
  created_at : int;
  mutable updated_at : int;
}

(* Core execution hook (depth pass): given thread+turn (raw input
   on [turn.input]), run one real core turn -- provider round(s) +
   tool execution, wired by the integrator to codex_turn /
   codex_tools_runtime -- and report everything app-server must
   surface, in upstream order:
   - [notifications]: extra server notifications (wire, params)
     emitted after the turn/start response, before item events
     (e.g. thread/tokenUsage/updated, warning).
   - [items]: completed ThreadItem JSON objects produced by the
     turn (commandExecution, fileChange, mcpToolCall, reasoning,
     ...); each is emitted as item/started + item/completed and
     appended to [turn.items] in order.
   - [final_text]: agent message text; [Some] completes the turn
     (item/started -> item/agentMessage/delta -> item/completed ->
     turn/completed).  Streaming deltas during the round are the
     integrator's to emit via [notifications] only in this
     synchronous shape; a streaming hook is a contract change.
   - [error]: [Some message] fails the turn: "error" notification
     (ErrorNotification { error: TurnError, willRetry: false,
     threadId, turnId }) then turn/completed with status failed.
   All-empty result keeps the turn inProgress (no core wired);
   turn/interrupt then finishes it. *)
type core_turn_result = {
  notifications : (string * J.t) list;
  items : J.t list;
  final_text : string option;
  error : string option;
}

let core_pending =
  { notifications = []; items = []; final_text = None; error = None }

let core_text ?(notifications = []) ?(items = []) text =
  { notifications; items; final_text = Some text; error = None }

let core_error ?(notifications = []) ?(items = []) message =
  { notifications; items; final_text = None; error = Some message }

type core_hook = { run_turn : thread -> turn -> core_turn_result }

let no_core_hook = { run_turn = (fun _ _ -> core_pending) }

type store = {
  threads : (string, thread) Hashtbl.t;
  mutable order : string list; (* creation order, newest last *)
  sections : (string, section) Hashtbl.t;
  projects : (string, project) Hashtbl.t;
  mutable next_id : int;
  mutable core : core_hook;
}

let create () =
  {
    threads = Hashtbl.create 16;
    order = [];
    sections = Hashtbl.create 4;
    projects = Hashtbl.create 4;
    next_id = 0;
    core = no_core_hook;
  }

let now_seconds () = int_of_float (Unix.time ())

(* STUB: upstream ids are UUIDv7; sequential until core id gen lands
   (protocol track codex_ids). *)
let fresh_id store prefix =
  store.next_id <- store.next_id + 1;
  Printf.sprintf "%s-%d" prefix store.next_id

let add_thread store thread =
  Hashtbl.replace store.threads thread.id thread;
  if not (List.mem thread.id store.order) then
    store.order <- store.order @ [ thread.id ];
  thread

let create_thread store ~model ~model_provider ~cwd ~ephemeral
    ?forked_from_id ?parent_thread_id () =
  let id = fresh_id store "thread" in
  let now = now_seconds () in
  add_thread store
    {
      id;
      session_id = id;
      name = None;
      model;
      model_provider;
      cwd;
      ephemeral;
      created_at = now;
      updated_at = now;
      archived = false;
      preview = "";
      turns = [];
      active_turn_id = None;
      goal = None;
      queue = [];
      attachments = [];
      section_id = None;
      metadata = [];
      settings = None;
      memory_mode = "enabled";
      elicitation_count = 0;
      subscribed = true;
      forked_from_id;
      parent_thread_id;
    }

let find store id = Hashtbl.find_opt store.threads id

let remove store id =
  let existed = Hashtbl.mem store.threads id in
  Hashtbl.remove store.threads id;
  store.order <- List.filter (fun x -> x <> id) store.order;
  existed

let list_threads store ~archived =
  store.order
  |> List.filter_map (find store)
  |> List.filter (fun t -> t.archived = archived)
  |> List.rev (* newest first, upstream thread/list default sort *)

let thread_status_json thread =
  if thread.active_turn_id <> None then
    J.Object
      [ ("type", J.String "active"); ("activeFlags", J.Array []) ]
  else P.thread_status_idle

let thread_json ~cli_version thread =
  let base =
    P.thread_to_json ~id:thread.id ~session_id:thread.session_id
      ~model_provider:thread.model_provider ~model:thread.model
      ~cwd:thread.cwd ~cli_version ~created_at:thread.created_at
      ~updated_at:thread.updated_at ~status:(thread_status_json thread)
      ~ephemeral:thread.ephemeral ~preview:thread.preview
  in
  match base with
  | J.Object fields ->
      let set key value fields =
        (key, value) :: List.remove_assoc key fields
      in
      let fields =
        fields
        |> set "name" (J.opt_string thread.name)
        |> set "forkedFromId" (J.opt_string thread.forked_from_id)
        |> set "parentThreadId" (J.opt_string thread.parent_thread_id)
        |> set "turns"
             (J.Array
                (List.map
                   (fun (turn : turn) ->
                     P.turn_to_json ~id:turn.id
                       ~status:
                         (match turn.status with
                         | In_progress -> `In_progress
                         | Completed -> `Completed
                         | Interrupted -> `Interrupted
                         | Failed -> `Failed)
                       ~started_at:turn.started_at)
                   thread.turns))
      in
      J.Object fields
  | other -> other

let turn_json (turn : turn) =
  let base =
    P.turn_to_json ~id:turn.id
      ~status:
        (match turn.status with
        | In_progress -> `In_progress
        | Completed -> `Completed
        | Interrupted -> `Interrupted
        | Failed -> `Failed)
      ~started_at:turn.started_at
  in
  match base with
  | J.Object fields ->
      let set key value fields =
        (key, value) :: List.remove_assoc key fields
      in
      J.Object
        (fields
        |> set "items" (J.Array turn.items)
        |> set "error" (Option.value turn.error ~default:J.Null)
        |> set "completedAt"
             (match turn.completed_at with
             | Some n -> J.int n
             | None -> J.Null)
        |> set "durationMs"
             (match turn.duration_ms with
             | Some n -> J.int n
             | None -> J.Null))
  | other -> other

let start_turn store thread input =
  let turn =
    {
      id = fresh_id store "turn";
      status = In_progress;
      started_at = Some (now_seconds ());
      completed_at = None;
      duration_ms = None;
      items = [];
      error = None;
      input;
    }
  in
  thread.turns <- thread.turns @ [ turn ];
  thread.active_turn_id <- Some turn.id;
  thread.updated_at <- now_seconds ();
  turn

let finish_turn thread (turn : turn) status =
  turn.status <- status;
  turn.completed_at <- Some (now_seconds ());
  (match turn.started_at with
  | Some started ->
      turn.duration_ms <- Some ((now_seconds () - started) * 1000)
  | None -> ());
  if thread.active_turn_id = Some turn.id then
    thread.active_turn_id <- None;
  thread.updated_at <- now_seconds ()

let find_turn thread turn_id =
  List.find_opt (fun (t : turn) -> t.id = turn_id) thread.turns

let active_turn thread =
  match thread.active_turn_id with
  | Some id -> find_turn thread id
  | None -> None

let goal_json thread_id (goal : goal) =
  J.Object
    [
      ("threadId", J.String thread_id);
      ("objective", J.String goal.objective);
      ("status", J.String goal.status);
      ( "tokenBudget",
        match goal.token_budget with Some n -> J.int n | None -> J.Null );
      ("tokensUsed", J.int goal.tokens_used);
      ("timeUsedSeconds", J.int goal.time_used_seconds);
      ("createdAt", J.int goal.created_at);
      ("updatedAt", J.int goal.updated_at);
    ]

(* Preview = first user text input, truncated like upstream
   thread preview derivation (thread_summary.rs). *)
let preview_of_input input =
  match input with
  | J.Array items ->
      List.find_map
        (fun item ->
          match J.string_field "type" item with
          | Some "text" -> J.string_field "text" item
          | _ -> None)
        items
      |> Option.value ~default:""
  | _ -> ""
