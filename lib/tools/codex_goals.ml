(* Goals persistence semantics (tools side, OCCX-032).
   Upstream: state/src/model/thread_goal.rs (ThreadGoal,
   ThreadGoalStatus), state/src/runtime/goals.rs (GoalStore:
   get/replace/insert/update/pause/usage-limit/delete,
   account_thread_goal_usage + GoalAccountingMode,
   status_after_budget_limit, continuation deferrals),
   ext/goal/src/{tool,runtime,accounting,steering}.rs
   (get/create/update tools, budget validation, completion
   budget report), tools/src/goal_spec.rs (specs, already in
   codex_plan_view_image_context_tools.ml).
   SQLite is host injection (CONTRACT: projections must error
   explicitly, never silently drop); the store semantics,
   schema and accounting rules are transcribed over an
   in-memory table with identical conflict/version rules.
   ococ reuse: ococ lib/goal.ml / goal_wire.ml carry opencode
   goal semantics and are not reused. *)

module Json = Codex_json

(* ThreadGoalStatus *)
type goal_status =
  | Active
  | Paused
  | Blocked
  | Usage_limited
  | Budget_limited
  | Complete

let goal_status_to_string = function
  | Active -> "active"
  | Paused -> "paused"
  | Blocked -> "blocked"
  | Usage_limited -> "usage_limited"
  | Budget_limited -> "budget_limited"
  | Complete -> "complete"

let goal_status_of_string = function
  | "active" -> Ok Active
  | "paused" -> Ok Paused
  | "blocked" -> Ok Blocked
  | "usage_limited" -> Ok Usage_limited
  | "budget_limited" -> Ok Budget_limited
  | "complete" -> Ok Complete
  | other ->
      Error (Printf.sprintf "unknown thread goal status `%s`" other)

let goal_status_is_active status = status = Active

let goal_status_is_terminal = function
  | Budget_limited | Complete -> true
  | Active | Paused | Blocked | Usage_limited -> false

(* ThreadGoal row *)
type thread_goal = {
  thread_id : string;
  goal_id : string;
  objective : string;
  status : goal_status;
  token_budget : int option;
  tokens_used : int;
  time_used_seconds : int;
  created_at_ms : int;
  updated_at_ms : int;
}

let thread_goals_schema =
  "CREATE TABLE thread_goals (\n\
  \    thread_id TEXT PRIMARY KEY,\n\
  \    goal_id TEXT NOT NULL,\n\
  \    objective TEXT NOT NULL,\n\
  \    status TEXT NOT NULL,\n\
  \    token_budget INTEGER,\n\
  \    tokens_used INTEGER NOT NULL DEFAULT 0,\n\
  \    time_used_seconds INTEGER NOT NULL DEFAULT 0,\n\
  \    created_at_ms INTEGER NOT NULL,\n\
  \    updated_at_ms INTEGER NOT NULL\n\
   )"

let continuation_deferrals_schema =
  "CREATE TABLE thread_goal_continuation_deferrals (\n\
  \    thread_id TEXT PRIMARY KEY\n\
   )"

(* protocol ThreadGoal serde (camelCase, no goal_id,
   created_at/updated_at in seconds, token_budget skipped
   when absent) *)
let goal_to_json goal =
  Json.Object
    ([ ("threadId", Json.String goal.thread_id);
       ("objective", Json.String goal.objective);
       ("status", Json.String (goal_status_to_string goal.status)) ]
     @ (match goal.token_budget with
        | Some budget -> [ ("tokenBudget", Json.Int budget) ]
        | None -> [])
     @ [ ("tokensUsed", Json.Int goal.tokens_used);
         ("timeUsedSeconds", Json.Int goal.time_used_seconds);
         ("createdAt", Json.Int (goal.created_at_ms / 1000));
         ("updatedAt", Json.Int (goal.updated_at_ms / 1000)) ])

(* status_after_budget_limit: only an active goal at/over
   budget flips to budget_limited. *)
let status_after_budget_limit status ~tokens_used ~token_budget =
  if status = Active
     && (match token_budget with
         | Some budget -> tokens_used >= budget
         | None -> false)
  then Budget_limited
  else status

(* ---- store ---- *)

type store = {
  mutable goals : (string * thread_goal) list;
  mutable deferrals : string list;
  mutable next_goal_id : int;
}

let create_store () = { goals = []; deferrals = []; next_goal_id = 0 }

let get_thread_goal store thread_id =
  List.assoc_opt thread_id store.goals

let put_goal store goal =
  store.goals <-
    (goal.thread_id, goal)
    :: List.filter (fun (id, _) -> id <> goal.thread_id) store.goals

(* replace_thread_goal_snapshot: upsert on thread_id conflict,
   and record a continuation deferral in the same transaction. *)
let replace_thread_goal_snapshot store goal =
  put_goal store goal;
  if not (List.mem goal.thread_id store.deferrals) then
    store.deferrals <- goal.thread_id :: store.deferrals

let has_continuation_deferral store thread_id =
  List.mem thread_id store.deferrals

let clear_continuation_deferral store thread_id =
  store.deferrals <-
    List.filter (fun id -> id <> thread_id) store.deferrals

(* replace_thread_goal: fresh goal_id, usage reset, budget
   limit applies immediately. *)
let replace_thread_goal store ~thread_id ~objective ~status ~token_budget
    ~now_ms =
  store.next_goal_id <- store.next_goal_id + 1;
  let goal =
    { thread_id;
      goal_id = Printf.sprintf "goal-%d" store.next_goal_id;
      objective;
      status =
        status_after_budget_limit status ~tokens_used:0 ~token_budget;
      token_budget; tokens_used = 0; time_used_seconds = 0;
      created_at_ms = now_ms; updated_at_ms = now_ms }
  in
  put_goal store goal;
  goal

(* insert_thread_goal: does not replace an existing goal. *)
let insert_thread_goal store ~thread_id ~objective ~status ~token_budget
    ~now_ms =
  match get_thread_goal store thread_id with
  | Some existing -> `Existing existing
  | None ->
      `Inserted
        (replace_thread_goal store ~thread_id ~objective ~status
           ~token_budget ~now_ms)

(* GoalUpdate: partial fields; token_budget is doubly optional
   (absent = keep, present-null = clear). expected_goal_id
   guards against updating a replaced goal version: mismatch
   is a no-op returning the current goal. Objective updates
   preserve usage and created_at. Terminal status is preserved
   against pause/block; activating an over-budget goal keeps
   it budget_limited; budget updates immediately stop active
   goals already over budget. *)
type goal_update = {
  objective : string option;
  status : goal_status option;
  token_budget : int option option;
  expected_goal_id : string option;
}

let empty_goal_update =
  { objective = None; status = None; token_budget = None;
    expected_goal_id = None }

let update_thread_goal store thread_id update ~now_ms =
  match get_thread_goal store thread_id with
  | None -> None
  | Some goal -> (
      match update.expected_goal_id with
      | Some expected when expected <> goal.goal_id -> Some goal
      | _ ->
          let token_budget =
            match update.token_budget with
            | None -> goal.token_budget
            | Some budget -> budget
          in
          let requested_status =
            match update.status with
            | Some status -> status
            | None -> goal.status
          in
          let status =
            (* state goals.rs: budget_limited is preserved
               only against pause/block; usage-limit and
               complete still land *)
            if
              goal.status = Budget_limited
              && (requested_status = Paused
                  || requested_status = Blocked)
            then Budget_limited
            else
              status_after_budget_limit requested_status
                ~tokens_used:goal.tokens_used ~token_budget
          in
          let updated =
            { goal with
              objective =
                (match update.objective with
                 | Some objective -> objective
                 | None -> goal.objective);
              status; token_budget; updated_at_ms = now_ms }
          in
          put_goal store updated;
          Some updated)

(* pause_active_thread_goal does not clobber terminal status;
   usage_limit applies to active or budget_limited goals. *)
let pause_active_thread_goal store thread_id ~now_ms =
  match get_thread_goal store thread_id with
  | Some goal when goal.status = Active ->
      let updated = { goal with status = Paused; updated_at_ms = now_ms } in
      put_goal store updated;
      Some updated
  | other -> other

let usage_limit_active_thread_goal store thread_id ~now_ms =
  match get_thread_goal store thread_id with
  | Some goal when goal.status = Active || goal.status = Budget_limited ->
      let updated =
        { goal with status = Usage_limited; updated_at_ms = now_ms }
      in
      put_goal store updated;
      Some updated
  | other -> other

let delete_thread_goal store thread_id =
  let existed = get_thread_goal store thread_id <> None in
  store.goals <-
    List.filter (fun (id, _) -> id <> thread_id) store.goals;
  clear_continuation_deferral store thread_id;
  existed

(* ---- usage accounting ---- *)

type accounting_mode =
  | Active_status_only
  | Active_only
  | Active_or_complete
  | Active_or_stopped

let accounting_status_filter = function
  | Active_status_only -> [ Active ]
  | Active_only -> [ Active; Budget_limited ]
  | Active_or_complete -> [ Active; Budget_limited; Complete ]
  | Active_or_stopped ->
      [ Active; Paused; Blocked; Usage_limited; Budget_limited ]

(* Budget-limit promotion filter per mode: ActiveStatusOnly /
   ActiveOrComplete promote only from active; ActiveOrStopped
   promotes stopped goals over budget too. *)
let budget_promotion_filter = function
  | Active_status_only | Active_only | Active_or_complete -> [ Active ]
  | Active_or_stopped ->
      [ Active; Paused; Blocked; Usage_limited; Budget_limited ]

type accounting_outcome =
  | Unchanged of thread_goal option
  | Updated of thread_goal

(* account_thread_goal_usage: zero deltas are unchanged;
   status filter gates which goals accrue; expected_goal_id
   mismatch is unchanged; crossing the budget flips status
   per the promotion filter. Concurrent deltas add. *)
let account_thread_goal_usage store thread_id ~mode ~token_delta
    ~time_delta_seconds ~expected_goal_id ~now_ms =
  match get_thread_goal store thread_id with
  | None -> Unchanged None
  | Some goal ->
      if time_delta_seconds = 0 && token_delta = 0 then
        Unchanged (Some goal)
      else if not (List.mem goal.status (accounting_status_filter mode))
      then Unchanged (Some goal)
      else
        match expected_goal_id with
        | Some expected when expected <> goal.goal_id ->
            Unchanged (Some goal)
        | _ ->
            let tokens_used = goal.tokens_used + token_delta in
            let status =
              if List.mem goal.status (budget_promotion_filter mode)
                 && (match goal.token_budget with
                     | Some budget -> tokens_used >= budget
                     | None -> false)
              then Budget_limited
              else goal.status
            in
            let updated =
              { goal with
                tokens_used;
                time_used_seconds =
                  goal.time_used_seconds + time_delta_seconds;
                status; updated_at_ms = now_ms }
            in
            put_goal store updated;
            Updated updated

(* ---- goal tools (ext/goal) ---- *)

(* validate_goal_budget (ext/goal/src/tool.rs): positive
   when present, and at most the configured maximum. *)
let validate_goal_budget ?max_goal_token_budget = function
  | None -> Ok ()
  | Some budget when budget <= 0 ->
      Error "goal budgets must be positive when provided"
  | Some budget -> (
      match max_goal_token_budget with
      | Some max_budget when budget > max_budget ->
          Error
            (Printf.sprintf
               "goal token budget %d exceeds the maximum allowed \
                goal token budget of %d"
               budget max_budget)
      | _ -> Ok ())

type goal_tool_kind = Get_goal | Create_goal | Update_goal

let goal_tool_name = function
  | Get_goal -> "get_goal"
  | Create_goal -> "create_goal"
  | Update_goal -> "update_goal"

(* Goal tools are direct-exposure and not parallel-safe:
   mutations serialize through the goal state permit. *)
let goal_tool_supports_parallel _ = false

(* Completion budget report: only for complete goals with a
   budget; reports used/budget and remaining. *)
let completion_budget_report (goal : thread_goal) =
  match (goal.status, goal.token_budget) with
  | Complete, Some budget ->
      Some
        (Printf.sprintf
           "Goal complete. Tokens used: %d of %d budget (%d remaining). \
            Time used: %d seconds."
           goal.tokens_used budget
           (max 0 (budget - goal.tokens_used))
           goal.time_used_seconds)
  | _ -> None

(* GoalToolResponse (ext/goal/tool.rs, camelCase):
   remainingTokens = max(budget - used, 0); the completion
   report is included only on update-to-complete, omitted
   for get/create (include_report flag). *)
let goal_response_json ?(include_report = false) (goal : thread_goal option) =
  Json.Object
    [ ( "goal",
        match goal with
        | Some goal -> goal_to_json goal
        | None -> Json.Null );
      ( "remainingTokens",
        match goal with
        | Some { token_budget = Some budget; tokens_used; _ } ->
            Json.Int (max 0 (budget - tokens_used))
        | _ -> Json.Null );
      ( "completionBudgetReport",
        match (include_report, goal) with
        | true, Some goal -> (
            match completion_budget_report goal with
            | Some report -> Json.String report
            | None -> Json.Null)
        | _ -> Json.Null ) ]

(* Steering: an active goal steers continuation turns; paused/
   blocked/terminal goals do not. Continuation is deferred
   while a deferral row exists. *)
let goal_steers_continuation store (goal : thread_goal) =
  goal.status = Active
  && not (has_continuation_deferral store goal.thread_id)

(* External mutation permit: one mutation at a time per
   thread; prepare fails while another mutation is in flight. *)
type mutation_permit = { mutable held_by : string option }

let create_mutation_permit () = { held_by = None }

let prepare_external_mutation permit owner =
  match permit.held_by with
  | Some holder when holder <> owner ->
      Error "goal mutation already in progress"
  | _ ->
      permit.held_by <- Some owner;
      Ok ()

let release_external_mutation permit owner =
  if permit.held_by = Some owner then permit.held_by <- None
