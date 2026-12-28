(* State goals/logs/queue runtime bodies (completeness round 20,
   2026-12-25). Upstream: codex-rs/state/src/runtime/{goals,logs,
   queued_items}.rs plus the delete_threads_strict ordering in
   runtime/threads.rs that the goals/queue deletion cases exercise.

   Earlier rounds transcribed these surfaces as exact SQL plans
   (Codex_state_runtime_workers goals/logs, Codex_state_runtime_
   record_stores queued_items) and as simplified bodies in
   Codex_state_db. This module is the executable runtime: it runs
   those plans verbatim against the real goals/logs/queue/state
   SQLite databases through the Codex_state_db sqlite3-CLI engine
   (hex CAST literals, busy retry), so rows-affected, RETURNING
   rows, partition pruning, revision triggers and cross-database
   deletion order are the database's own semantics, not a model.

   Modelled deltas (engine, not semantics): async is its
   synchronous body -- concurrent upstream calls are sequential
   here, each statement still atomic in SQLite (enqueue's
   count-guard, accounting's UPDATE..RETURNING and the queue
   limit therefore hold exactly; only interleaving is not
   observed). A plan's transaction is one CLI script
   (BEGIN IMMEDIATE .. COMMIT, .bail on rolls back on failure).
   prune_logs_after_insert runs the window-function prunes for
   every affected partition without the over-limit precheck
   queries: the precheck is a pure optimization upstream, the
   prune deletes nothing at or under the caps. change_version's
   stable connection is a fresh CLI connection per call, so
   PRAGMA data_version is read but cross-call commit observation
   is not modelled. UUID/clock minting matches upstream call
   sites (goal_id Uuid::new_v4, queue id Uuid::now_v7, now_ms).

   ococ overlap registered only: ococ has no codex state
   goals/logs/queue surface; the sqlite3-CLI child and hex-literal
   patterns are Codex_state_db's (ococ sqlite_store engine
   pattern), nothing else reused. *)

module Db = Codex_state_db
module Workers = Codex_state_runtime_workers
module Stores = Codex_state_runtime_record_stores

(* ---------- plan execution over the CLI engine ---------- *)

(* .mode quote output: one row per record, comma-separated SQL
   literals; strings single-quoted with '' escapes and may contain
   literal newlines/commas, NULL is bare. Parse the whole output
   with a scanner so embedded separators survive. *)
let parse_quote_rows out =
  let n = String.length out in
  let rows = ref [] in
  let row = ref [] in
  let i = ref 0 in
  let push_value v =
    row := v :: !row
  in
  let push_row () =
    if !row <> [] then begin
      rows := List.rev !row :: !rows;
      row := []
    end
  in
  while !i < n do
    let c = out.[!i] in
    if c = '\n' then begin
      push_row ();
      incr i
    end
    else if c = ',' then incr i
    else if c = '\'' then begin
      incr i;
      let buf = Buffer.create 64 in
      let closed = ref false in
      while not !closed && !i < n do
        if out.[!i] = '\'' then begin
          if !i + 1 < n && out.[!i + 1] = '\'' then begin
            Buffer.add_char buf '\'';
            i := !i + 2
          end
          else begin
            closed := true;
            incr i
          end
        end
        else begin
          Buffer.add_char buf out.[!i];
          incr i
        end
      done;
      push_value (Some (Buffer.contents buf))
    end
    else begin
      let start = !i in
      while !i < n && out.[!i] <> ',' && out.[!i] <> '\n' do
        incr i
      done;
      let token = String.sub out start (!i - start) in
      push_value (if token = "NULL" then None else Some token)
    end
  done;
  push_row ();
  List.rev !rows

let run_script_rows db_path script =
  match Db.exec_sql db_path (".mode quote\n" ^ script) with
  | Ok out -> Ok (parse_quote_rows out)
  | Error e -> Error e

let run_statement_rows db_path statement =
  run_script_rows db_path (Stores.render_statement statement ^ ";\n")

let run_plan_rows db_path (plan : Stores.plan) =
  match plan.transaction with
  | Stores.Immediate ->
      run_script_rows db_path
        ("BEGIN IMMEDIATE;\n"
         ^ String.concat ""
             (List.map
                (fun s -> Stores.render_statement s ^ ";\n")
                plan.statements)
         ^ "COMMIT;\n")
  | Stores.Read_only | Stores.Pool_write ->
      let rec go acc = function
        | [] -> Ok (List.concat (List.rev acc))
        | statement :: rest -> (
            match run_statement_rows db_path statement with
            | Ok rows -> go (rows :: acc) rest
            | Error e -> Error e)
      in
      go [] plan.statements

(* rows_affected of one statement, read via changes() in the same
   invocation (the statement itself returns no rows upstream). *)
let run_statement_changes db_path statement =
  match
    run_script_rows db_path
      (Stores.render_statement statement ^ ";\nSELECT changes();\n")
  with
  | Ok rows -> (
      match List.rev rows with
      | [ Some count ] :: _ -> (
          match int_of_string_opt count with
          | Some n -> Ok n
          | None -> Error ("changes(): unparseable output: " ^ count))
      | _ -> Error "changes(): empty output")
  | Error e -> Error e

let with_kind_db ~codex_home kind f =
  match Db.init_db ~codex_home kind with
  | Error e -> Error e
  | Ok db_path -> f db_path

let cell_string = Db.cell_string
let cell_int64 = Db.cell_int64
let cell_int64_opt = Db.cell_int64_opt

(* ---------- goals (runtime/goals.rs) ---------- *)

type thread_goal = Db.thread_goal
type thread_goal_status = Db.thread_goal_status

let goal_of_row row = Db.goal_of_row row

let get_thread_goal ~codex_home thread_id =
  with_kind_db ~codex_home Db.Db_goals (fun db_path ->
      match
        run_plan_rows db_path (Workers.get_thread_goal_plan thread_id)
      with
      | Ok (row :: _) -> Ok (Some (goal_of_row row))
      | Ok [] -> Ok None
      | Error e -> Error e)

let replace_thread_goal_snapshot ~codex_home (goal : thread_goal) =
  with_kind_db ~codex_home Db.Db_goals (fun db_path ->
      match
        run_plan_rows db_path
          (Workers.replace_thread_goal_snapshot_plan
             ~thread_id:goal.goal_thread_id ~goal_id:goal.goal_id
             ~objective:goal.objective
             ~status:(Db.thread_goal_status_db_string goal.goal_status)
             ~token_budget:goal.token_budget
             ~tokens_used:goal.tokens_used
             ~time_used_seconds:goal.time_used_seconds
             ~created_at_ms:goal.goal_created_at_ms
             ~updated_at_ms:goal.goal_updated_at_ms)
      with
      | Ok _ -> Ok ()
      | Error e -> Error e)

let has_thread_goal_continuation_deferral ~codex_home thread_id =
  with_kind_db ~codex_home Db.Db_goals (fun db_path ->
      match
        run_plan_rows db_path
          (Workers.has_thread_goal_continuation_deferral_plan thread_id)
      with
      | Ok ([ Some v ] :: _) -> Ok (v <> "0")
      | Ok _ -> Ok false
      | Error e -> Error e)

let clear_thread_goal_continuation_deferral ~codex_home thread_id =
  with_kind_db ~codex_home Db.Db_goals (fun db_path ->
      match
        run_plan_rows db_path
          (Workers.clear_thread_goal_continuation_deferral_plan thread_id)
      with
      | Ok _ -> Ok ()
      | Error e -> Error e)

(* replace: unconditional, fresh goal_id, usage reset, budget
   limit applied at zero usage; fetch_one upstream. *)
let replace_thread_goal ~codex_home thread_id ~objective ~status
    ~token_budget =
  with_kind_db ~codex_home Db.Db_goals (fun db_path ->
      match
        run_plan_rows db_path
          (Workers.replace_thread_goal_plan ~goal_id:(Db.uuid_v4 ())
             ~now_ms:(Db.now_ms ()) thread_id objective
             (Db.thread_goal_status_db_string status) token_budget)
      with
      | Ok (row :: _) -> Ok (goal_of_row row)
      | Ok [] ->
          Error
            "no rows returned by a query that expected to return at \
             least one row"
      | Error e -> Error e)

(* insert: only over a complete goal (or no goal); an existing
   non-complete goal yields None and is left untouched. *)
let insert_thread_goal ~codex_home thread_id ~objective ~status
    ~token_budget =
  with_kind_db ~codex_home Db.Db_goals (fun db_path ->
      match
        run_plan_rows db_path
          (Workers.insert_thread_goal_plan ~goal_id:(Db.uuid_v4 ())
             ~now_ms:(Db.now_ms ()) thread_id objective
             (Db.thread_goal_status_db_string status) token_budget)
      with
      | Ok (row :: _) -> Ok (Some (goal_of_row row))
      | Ok [] -> Ok None
      | Error e -> Error e)

type goal_update = {
  objective : string option;
  status : thread_goal_status option;
  token_budget : int64 option option;
  expected_goal_id : string option;
}

let update_thread_goal ~codex_home thread_id (update : goal_update) =
  let plan_update : Workers.goal_update =
    { objective = update.objective;
      status =
        Option.map Db.thread_goal_status_db_string update.status;
      token_budget = update.token_budget;
      expected_goal_id = update.expected_goal_id }
  in
  match
    Workers.update_thread_goal_plan ~now_ms:(Db.now_ms ()) thread_id
      plan_update
  with
  | Workers.Goal_update_read expected -> (
      match get_thread_goal ~codex_home thread_id with
      | Ok (Some goal) -> (
          match expected with
          | Some expected_id when goal.goal_id <> expected_id ->
              Ok None
          | _ -> Ok (Some goal))
      | other -> other)
  | Workers.Goal_update_write plan -> (
      with_kind_db ~codex_home Db.Db_goals (fun db_path ->
          match plan.statements with
          | [ statement ] -> (
              match run_statement_changes db_path statement with
              | Ok 0 -> Ok None
              | Ok _ -> get_thread_goal ~codex_home thread_id
              | Error e -> Error e)
          | _ -> Error "update_thread_goal plan shape"))

let update_active_thread_goal_status ~codex_home thread_id status =
  with_kind_db ~codex_home Db.Db_goals (fun db_path ->
      let plan =
        Workers.update_active_thread_goal_status_plan
          ~now_ms:(Db.now_ms ()) thread_id
          (Db.thread_goal_status_db_string status)
      in
      match plan.statements with
      | [ statement ] -> (
          match run_statement_changes db_path statement with
          | Ok 0 -> Ok None
          | Ok _ -> get_thread_goal ~codex_home thread_id
          | Error e -> Error e)
      | _ -> Error "update_active_thread_goal_status plan shape")

let pause_active_thread_goal ~codex_home thread_id =
  update_active_thread_goal_status ~codex_home thread_id Db.Goal_paused

let usage_limit_active_thread_goal ~codex_home thread_id =
  update_active_thread_goal_status ~codex_home thread_id
    Db.Goal_usage_limited

let delete_thread_goal ~codex_home thread_id =
  with_kind_db ~codex_home Db.Db_goals (fun db_path ->
      match
        run_plan_rows db_path (Workers.delete_thread_goal_plan thread_id)
      with
      | Ok (row :: _) -> Ok (Some (goal_of_row row))
      | Ok [] -> Ok None
      | Error e -> Error e)

type goal_accounting_mode = Workers.goal_accounting_mode =
  | Active_status_only
  | Active_only
  | Active_or_complete
  | Active_or_stopped

type goal_accounting_outcome =
  | Unchanged of thread_goal option
  | Updated of thread_goal

let account_thread_goal_usage ~codex_home thread_id ~time_delta_seconds
    ~token_delta ~mode ~expected_goal_id =
  match
    Workers.account_thread_goal_usage_plan ~now_ms:(Db.now_ms ())
      thread_id ~time_delta_seconds ~token_delta mode expected_goal_id
  with
  | Workers.Goal_accounting_unchanged -> (
      match get_thread_goal ~codex_home thread_id with
      | Ok goal -> Ok (Unchanged goal)
      | Error e -> Error e)
  | Workers.Goal_accounting_write plan -> (
      with_kind_db ~codex_home Db.Db_goals (fun db_path ->
          match run_plan_rows db_path plan with
          | Ok (row :: _) -> Ok (Updated (goal_of_row row))
          | Ok [] -> (
              match get_thread_goal ~codex_home thread_id with
              | Ok goal -> Ok (Unchanged goal)
              | Error e -> Error e)
          | Error e -> Error e))

(* ---------- logs (runtime/logs.rs + model/log.rs) ---------- *)

type log_entry = Db.log_entry
type log_query = Db.log_query
type log_row = Db.log_row

let log_query_default = Db.log_query_default

let worker_log_entry (entry : log_entry) : Workers.log_entry =
  { ts = entry.log_ts;
    ts_nanos = entry.log_ts_nanos;
    level = entry.log_level;
    target = entry.log_target;
    feedback_log_body = entry.log_feedback_log_body;
    message = entry.log_message;
    thread_id = entry.log_thread_id;
    process_uuid = entry.log_process_uuid;
    module_path = entry.log_module_path;
    file = entry.log_file;
    line = entry.log_line;
    estimated_bytes = Db.log_entry_estimated_bytes entry }

(* insert_logs: empty batch is a no-op; otherwise the multi-row
   insert and the three partition prunes share one transaction. *)
let insert_logs ~codex_home entries =
  if entries = [] then Ok ()
  else
    with_kind_db ~codex_home Db.Db_logs (fun db_path ->
        let worker_entries = List.map worker_log_entry entries in
        let thread_ids, process_uuids, has_null_process =
          Workers.prune_partitions worker_entries
        in
        let prunes =
          (if thread_ids = [] then []
           else [ Workers.prune_threads_statement thread_ids ])
          @ (if process_uuids = [] then []
             else
               [ Workers.prune_threadless_process_statement
                   process_uuids ])
          @ (if has_null_process then
               [ Workers.prune_threadless_null_process_statement ]
             else [])
        in
        let script =
          "BEGIN IMMEDIATE;\n"
          ^ Stores.render_statement
              (Workers.insert_logs_statement worker_entries)
          ^ ";\n"
          ^ String.concat ""
              (List.map
                 (fun s -> Stores.render_statement s ^ ";\n")
                 prunes)
          ^ "COMMIT;\n"
        in
        match run_script_rows db_path script with
        | Ok _ -> Ok ()
        | Error e -> Error e)

let insert_log ~codex_home entry = insert_logs ~codex_home [ entry ]

let worker_log_query (query : log_query) : Workers.log_query =
  { levels_upper = query.levels_upper;
    from_ts = query.from_ts;
    to_ts = query.to_ts;
    module_like = query.module_like;
    file_like = query.file_like;
    thread_ids = query.query_thread_ids;
    include_threadless = query.include_threadless;
    after_id = query.after_id;
    search = query.search;
    descending = query.descending;
    limit = Option.map Int64.of_int query.query_limit }

let log_row_of_row = function
  | [ id; ts; nanos; level; target; message; thread_id; process_uuid;
      file; line ] ->
      Some
        { Db.row_id = cell_int64 id;
          row_ts = cell_int64 ts;
          row_ts_nanos = cell_int64 nanos;
          row_level = cell_string level;
          row_target = cell_string target;
          row_message = message;
          row_thread_id = thread_id;
          row_process_uuid = process_uuid;
          row_file = file;
          row_line = cell_int64_opt line }
  | _ -> None

let query_logs ~codex_home query =
  with_kind_db ~codex_home Db.Db_logs (fun db_path ->
      match
        run_plan_rows db_path
          (Workers.query_logs_plan (worker_log_query query))
      with
      | Ok rows -> Ok (List.filter_map log_row_of_row rows)
      | Error e -> Error e)

let max_log_id ~codex_home query =
  with_kind_db ~codex_home Db.Db_logs (fun db_path ->
      match
        run_plan_rows db_path
          (Workers.max_log_id_plan (worker_log_query query))
      with
      | Ok ([ v ] :: _) -> Ok (Workers.max_log_id_value (cell_int64_opt v))
      | Ok _ -> Ok 0L
      | Error e -> Error e)

let render_timestamp_rfc3339_micros =
  Db.render_timestamp_rfc3339_micros

let format_feedback_log_line = Db.format_feedback_log_line

let query_feedback_logs_for_threads ~codex_home thread_ids =
  match Workers.query_feedback_logs_plan thread_ids with
  | None -> Ok ""
  | Some plan ->
      with_kind_db ~codex_home Db.Db_logs (fun db_path ->
          match run_plan_rows db_path plan with
          | Error e -> Error e
          | Ok rows ->
              let lines_newest_first =
                List.filter_map
                  (function
                    | [ ts; nanos; level; Some body ] ->
                        Some
                          (format_feedback_log_line (cell_int64 ts)
                             (cell_int64 nanos) (cell_string level) body)
                    | _ -> None)
                  rows
              in
              Ok (Workers.assemble_feedback_logs lines_newest_first))

let query_feedback_logs ~codex_home thread_id =
  query_feedback_logs_for_threads ~codex_home [ thread_id ]

(* ---------- queued items (runtime/queued_items.rs) ---------- *)

type queued_record = Stores.queued_user_submission_record

let queued_record_of_row = function
  | [ Some id; Some thread_id; Some payload ] ->
      Some
        { Stores.queued_id = id;
          queued_thread_id = thread_id;
          queued_payload_json = payload }
  | _ -> None

let queue_change_version ~codex_home =
  with_kind_db ~codex_home Db.Db_queue (fun db_path ->
      match run_plan_rows db_path Stores.change_version_plan with
      | Ok ([ v ] :: _) -> Ok (cell_int64 v)
      | Ok _ -> Ok 0L
      | Error e -> Error e)

let queue_changes_since ~codex_home revision thread_ids =
  match Stores.changes_since_plan revision thread_ids with
  | None -> Ok []
  | Some plan ->
      with_kind_db ~codex_home Db.Db_queue (fun db_path ->
          match run_plan_rows db_path plan with
          | Ok rows ->
              Ok
                (List.filter_map
                   (function
                     | [ Some thread_id; revision ] ->
                         Some (thread_id, cell_int64 revision)
                     | _ -> None)
                   rows)
          | Error e -> Error e)

(* enqueue: fetch_one upstream -- at the queue limit the guarded
   insert returns no row and the call errors. *)
let queue_enqueue ~codex_home thread_id payload_json =
  with_kind_db ~codex_home Db.Db_queue (fun db_path ->
      match
        run_plan_rows db_path
          (Stores.enqueue_plan ~id:(Codex_ids.new_uuid_v7 ())
             ~thread_id ~payload_json ~now_ms:(Db.now_ms ()))
      with
      | Ok (row :: _) -> (
          match queued_record_of_row row with
          | Some record -> Ok record
          | None -> Error "queued_items row shape")
      | Ok [] ->
          Error
            "no rows returned by a query that expected to return at \
             least one row"
      | Error e -> Error e)

let queue_list_page ~codex_home thread_id ~offset ~limit =
  with_kind_db ~codex_home Db.Db_queue (fun db_path ->
      match
        run_plan_rows db_path
          (Stores.queued_list_page_plan thread_id offset limit)
      with
      | Ok rows -> Ok (List.filter_map queued_record_of_row rows)
      | Error e -> Error e)

let queue_update ~codex_home thread_id item_id payload_json =
  with_kind_db ~codex_home Db.Db_queue (fun db_path ->
      match
        run_plan_rows db_path
          (Stores.queued_update_plan thread_id item_id payload_json
             (Db.now_ms ()))
      with
      | Ok (row :: _) -> Ok (queued_record_of_row row)
      | Ok [] -> Ok None
      | Error e -> Error e)

let queue_delete ~codex_home thread_id item_id =
  with_kind_db ~codex_home Db.Db_queue (fun db_path ->
      let plan = Stores.queued_delete_plan thread_id item_id in
      match plan.statements with
      | [ statement ] -> (
          match run_statement_changes db_path statement with
          | Ok n -> Ok (n > 0)
          | Error e -> Error e)
      | _ -> Error "queued_delete plan shape")

let queue_delete_thread_queue ~codex_home thread_id =
  with_kind_db ~codex_home Db.Db_queue (fun db_path ->
      let plan = Stores.delete_thread_queue_plan thread_id in
      match plan.statements with
      | [ statement ] -> (
          match run_statement_changes db_path statement with
          | Ok n -> Ok (n > 0)
          | Error e -> Error e)
      | _ -> Error "delete_thread_queue plan shape")

(* reorder: read the queued set, validate it is exactly the
   requested set (upstream InvalidInput wording), then apply the
   above-maximum order assignments in one immediate transaction. *)
let queue_reorder ~codex_home thread_id ordered_ids =
  with_kind_db ~codex_home Db.Db_queue (fun db_path ->
      let read_statement =
        Stores.stmt
          "SELECT id, queue_order FROM queued_items WHERE thread_id = \
           ? ORDER BY queue_order"
          [ Stores.Bind_text thread_id ]
      in
      match run_statement_rows db_path read_statement with
      | Error e -> Error e
      | Ok rows -> (
          let queued =
            List.filter_map
              (function
                | [ Some id; order ] -> Some (id, cell_int64 order)
                | _ -> None)
              rows
          in
          match Stores.queued_reorder_decision queued ordered_ids with
          | Error e -> Error e
          | Ok assignments ->
              run_plan_rows db_path
                (Stores.queued_reorder_plan thread_id assignments
                   (Db.now_ms ()))
              |> Result.map (fun _ -> ())))

(* ---------- delete_threads_strict (runtime/threads.rs) ---------- *)

(* Per thread, in order: logs, queue, versioned memory, goal
   (separate pools); then one immediate state transaction:
   dynamic tools, spawn edges, then per thread model-id session,
   read receipts and the thread row last. Returns thread rows
   deleted. Empty set deletes nothing. *)
let delete_threads_strict ~codex_home thread_ids =
  if thread_ids = [] then Ok 0
  else begin
    let rec per_thread = function
      | [] -> Ok ()
      | thread_id :: rest -> (
          let steps =
            [ (fun () ->
                with_kind_db ~codex_home Db.Db_logs (fun db_path ->
                    match
                      Workers.delete_thread_step_statement
                        (Workers.Delete_thread_logs thread_id)
                    with
                    | Some statement ->
                        run_statement_changes db_path statement
                        |> Result.map (fun _ -> ())
                    | None -> Ok ()));
              (fun () ->
                queue_delete_thread_queue ~codex_home thread_id
                |> Result.map (fun _ -> ()));
              (fun () ->
                Db.delete_versioned_thread_memory ~codex_home thread_id);
              (fun () ->
                delete_thread_goal ~codex_home thread_id
                |> Result.map (fun _ -> ())) ]
          in
          let rec run = function
            | [] -> per_thread rest
            | step :: more -> (
                match step () with
                | Ok () -> run more
                | Error e -> Error e)
          in
          run steps)
    in
    match per_thread thread_ids with
    | Error e -> Error e
    | Ok () ->
        with_kind_db ~codex_home Db.Db_state (fun db_path ->
            let statement_of step =
              match Workers.delete_thread_step_statement step with
              | Some statement ->
                  Stores.render_statement statement ^ ";\n"
              | None -> ""
            in
            let script =
              "BEGIN IMMEDIATE;\n"
              ^ String.concat ""
                  (List.map
                     (fun id ->
                       statement_of
                         (Workers.Delete_thread_dynamic_tools id))
                     thread_ids)
              ^ String.concat ""
                  (List.map
                     (fun id ->
                       statement_of
                         (Workers.Delete_thread_spawn_edges id))
                     thread_ids)
              ^ String.concat ""
                  (List.map
                     (fun id ->
                       statement_of
                         (Workers.Delete_thread_model_session id)
                       ^ statement_of
                           (Workers.Delete_thread_read_receipts id)
                       ^ statement_of (Workers.Delete_thread_row id)
                       ^ "SELECT changes();\n")
                     thread_ids)
              ^ "COMMIT;\n"
            in
            match run_script_rows db_path script with
            | Error e -> Error e
            | Ok rows ->
                Ok
                  (List.fold_left
                     (fun total row ->
                       match row with
                       | [ Some count ] ->
                           total
                           + Option.value (int_of_string_opt count)
                               ~default:0
                       | _ -> total)
                     0 rows))
  end

let delete_thread ~codex_home thread_id =
  delete_threads_strict ~codex_home [ thread_id ]
