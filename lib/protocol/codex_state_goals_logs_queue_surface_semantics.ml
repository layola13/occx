(* Shallow-pin deepening round 20 (2026-12-25), protocol line:
   executable semantic 1:1 pins for 51 Registered_semantics
   cases completing three state files: runtime/goals.rs 21,
   runtime/logs.rs 23 and runtime/queued_items_tests.rs 7.
   Each check is named by its upstream test fn and transcribes
   that test's assertion semantics against
   Codex_state_goals_logs_queue_runtime (the executable runtime
   over the real goals/logs/queue/state SQLite databases) and
   Codex_state_db init/migrations. Modelled deltas, as in prior
   rounds: async surfaces are their synchronous bodies --
   concurrent upstream calls run sequentially, each statement
   still atomic in SQLite, so the queue limit, FIFO order and
   accounting sums hold exactly; generated UUIDs/clocks are the
   production minters; the old-schema pins apply only the first
   embedded migration (with its _sqlx_migrations row) before
   opening through the runtime, mirroring upstream's truncated
   migrator. ococ overlap registered only: ococ has no codex
   state goals/logs/queue surface; nothing reused. *)

module Db = Codex_state_db
module Runtime = Codex_state_goals_logs_queue_runtime
module R = Codex_rollout

let counter = ref 0

let temp_home label =
  incr counter;
  let dir =
    Filename.concat (Filename.get_temp_dir_name ())
      (Printf.sprintf "occx-proto20-glq-%s-%d-%d" label (Unix.getpid ())
         !counter)
  in
  R.mkdir_p dir;
  dir

let now_secs () = Int64.of_float (Unix.time ())

let ok_value = function Ok v -> Some v | Error _ -> None
let is_ok = function Ok _ -> true | Error _ -> false

let test_thread_id = "00000000-0000-0000-0000-000000000123"

let upsert_test_thread home thread_id =
  match Db.init_db ~codex_home:home Db.Db_state with
  | Error _ -> false
  | Ok db_path ->
      let metadata =
        Db.builder_build
          ~rollout_path:(home ^ "/rollout.jsonl")
          ~created_at_ms:(Db.now_ms ()) ~source:"\"cli\"" None
          ~default_provider:"test-provider"
      in
      let metadata =
        { metadata with
          Db.id = thread_id;
          preview = Some "hello";
          first_user_message = Some "hello";
          cwd = home }
      in
      is_ok (Db.upsert_thread db_path metadata)

let goal_home label =
  let home = temp_home label in
  ignore (upsert_test_thread home test_thread_id);
  home

let replace_goal home objective status token_budget =
  ok_value
    (Runtime.replace_thread_goal ~codex_home:home test_thread_id
       ~objective ~status ~token_budget)

let get_goal home =
  match Runtime.get_thread_goal ~codex_home:home test_thread_id with
  | Ok goal -> goal
  | Error _ -> None

let update_goal home ?objective ?status ?token_budget ?expected_goal_id
    () =
  match
    Runtime.update_thread_goal ~codex_home:home test_thread_id
      { Runtime.objective;
        status;
        token_budget;
        expected_goal_id }
  with
  | Ok goal -> goal
  | Error _ -> None

let account home ~time ~tokens ~mode ?expected_goal_id () =
  ok_value
    (Runtime.account_thread_goal_usage ~codex_home:home test_thread_id
       ~time_delta_seconds:time ~token_delta:tokens ~mode
       ~expected_goal_id)

let updated_goal = function
  | Some (Runtime.Updated goal) -> Some goal
  | _ -> None

let unchanged_goal = function
  | Some (Runtime.Unchanged goal) -> goal
  | _ -> None

let is_unchanged = function
  | Some (Runtime.Unchanged _) -> true
  | _ -> false

(* ---- runtime/goals.rs ---- *)

let goals_checks =
  [
    ( "replace_update_and_get_thread_goal",
      let home = goal_home "goal-replace" in
      match
        replace_goal home "optimize the benchmark" Db.Goal_active
          (Some 100_000L)
      with
      | None -> false
      | Some goal ->
          let stored = get_goal home = Some goal in
          let preview =
            match Db.get_thread ~codex_home:home test_thread_id with
            | Ok (Some metadata) -> metadata.Db.preview = Some "hello"
            | _ -> false
          in
          let updated =
            update_goal home ~status:Db.Goal_paused
              ~token_budget:(Some 200_000L) ()
          in
          let updated_ok =
            match updated with
            | Some updated ->
                updated
                = { goal with
                    Db.goal_status = Db.Goal_paused;
                    token_budget = Some 200_000L;
                    goal_updated_at_ms = updated.goal_updated_at_ms }
            | None -> false
          in
          let replaced =
            replace_goal home "ship the new result" Db.Goal_active None
          in
          let replaced_ok =
            match replaced with
            | Some replaced ->
                replaced.Db.objective = "ship the new result"
                && replaced.goal_status = Db.Goal_active
                && replaced.token_budget = None
                && replaced.tokens_used = 0L
                && replaced.time_used_seconds = 0L
            | None -> false
          in
          let deleted =
            ok_value
              (Runtime.delete_thread_goal ~codex_home:home
                 test_thread_id)
          in
          stored && preview && updated_ok && replaced_ok
          && deleted = Some replaced
          && get_goal home = None
          && ok_value
               (Runtime.delete_thread_goal ~codex_home:home
                  test_thread_id)
             = Some None );
    ( "replace_thread_goal_applies_budget_limit_immediately",
      let home = goal_home "goal-replace-budget" in
      match
        replace_goal home "stay within budget" Db.Goal_active (Some 0L)
      with
      | Some goal ->
          goal.Db.goal_status = Db.Goal_budget_limited
          && goal.token_budget = Some 0L && goal.tokens_used = 0L
          && goal.time_used_seconds = 0L
      | None -> false );
    ( "insert_thread_goal_does_not_replace_existing_goal",
      let home = goal_home "goal-insert" in
      let inserted =
        ok_value
          (Runtime.insert_thread_goal ~codex_home:home test_thread_id
             ~objective:"optimize the benchmark" ~status:Db.Goal_active
             ~token_budget:(Some 100_000L))
      in
      let duplicate =
        ok_value
          (Runtime.insert_thread_goal ~codex_home:home test_thread_id
             ~objective:"replace the benchmark" ~status:Db.Goal_active
             ~token_budget:(Some 200_000L))
      in
      (match inserted with Some (Some _) -> true | _ -> false)
      && duplicate = Some None
      && get_goal home = Option.join inserted );
    ( "insert_thread_goal_applies_budget_limit_immediately",
      let home = goal_home "goal-insert-budget" in
      match
        ok_value
          (Runtime.insert_thread_goal ~codex_home:home test_thread_id
             ~objective:"stay within budget" ~status:Db.Goal_active
             ~token_budget:(Some 0L))
      with
      | Some (Some goal) ->
          goal.Db.goal_status = Db.Goal_budget_limited
          && goal.token_budget = Some 0L && goal.tokens_used = 0L
          && goal.time_used_seconds = 0L
      | _ -> false );
    ( "update_thread_goal_ignores_replaced_goal_version",
      let home = goal_home "goal-stale-update" in
      match
        ( replace_goal home "old objective" Db.Goal_active (Some 100L),
          replace_goal home "new objective" Db.Goal_active (Some 10L) )
      with
      | Some original, Some replacement ->
          let stale =
            update_goal home ~status:Db.Goal_complete
              ~expected_goal_id:original.Db.goal_id ()
          in
          let stored = get_goal home = Some replacement in
          let fresh =
            update_goal home ~status:Db.Goal_complete
              ~expected_goal_id:replacement.goal_id ()
          in
          stale = None && stored
          && (match fresh with
              | Some goal -> goal.Db.goal_status = Db.Goal_complete
              | None -> false)
      | _ -> false );
    ( "usage_accounting_ignores_replaced_goal_version",
      let home = goal_home "goal-stale-account" in
      match
        ( replace_goal home "old objective" Db.Goal_active (Some 100L),
          replace_goal home "new objective" Db.Goal_active (Some 10L) )
      with
      | Some original, Some replacement -> (
          let outcome =
            account home ~time:5L ~tokens:5L ~mode:Runtime.Active_only
              ~expected_goal_id:original.Db.goal_id ()
          in
          match unchanged_goal outcome with
          | Some goal ->
              replacement.goal_id <> original.goal_id
              && goal.Db.goal_created_at_ms
                 = replacement.goal_created_at_ms
              && goal.objective = "new objective"
              && goal.tokens_used = 0L && goal.time_used_seconds = 0L
          | None -> false)
      | _ -> false );
    ( "update_thread_goal_objective_preserves_usage_and_created_at",
      let home = goal_home "goal-objective" in
      ignore
        (replace_goal home "draft the report" Db.Goal_active
           (Some 100L));
      match
        updated_goal
          (account home ~time:12L ~tokens:30L ~mode:Runtime.Active_only
             ())
      with
      | None -> false
      | Some accounted -> (
          match
            update_goal home ~objective:"draft the report clearly"
              ~status:Db.Goal_paused ~token_budget:(Some 200L)
              ~expected_goal_id:accounted.Db.goal_id ()
          with
          | Some updated ->
              updated
              = { accounted with
                  Db.objective = "draft the report clearly";
                  goal_status = Db.Goal_paused;
                  token_budget = Some 200L;
                  goal_updated_at_ms = updated.goal_updated_at_ms }
          | None -> false) );
    ( "concurrent_partial_updates_preserve_independent_fields",
      let home = goal_home "goal-partial" in
      ignore
        (replace_goal home "optimize the benchmark" Db.Goal_active
           (Some 100_000L));
      let status_update =
        update_goal home ~status:Db.Goal_paused ()
      in
      let budget_update =
        update_goal home ~token_budget:(Some 200_000L) ()
      in
      status_update <> None && budget_update <> None
      &&
      match get_goal home with
      | Some goal ->
          goal.Db.goal_status = Db.Goal_paused
          && goal.token_budget = Some 200_000L
      | None -> false );
    ( "pause_active_thread_goal_does_not_clobber_terminal_status",
      let home = goal_home "goal-pause" in
      match
        replace_goal home "optimize the benchmark" Db.Goal_active
          (Some 100_000L)
      with
      | None -> false
      | Some goal -> (
          let paused =
            ok_value
              (Runtime.pause_active_thread_goal ~codex_home:home
                 test_thread_id)
          in
          let paused_ok =
            match paused with
            | Some (Some paused) ->
                paused
                = { goal with
                    Db.goal_status = Db.Goal_paused;
                    goal_updated_at_ms = paused.goal_updated_at_ms }
            | _ -> false
          in
          let complete =
            update_goal home ~status:Db.Goal_complete ()
          in
          let pause_result =
            ok_value
              (Runtime.pause_active_thread_goal ~codex_home:home
                 test_thread_id)
          in
          paused_ok && pause_result = Some None
          && get_goal home = complete) );
    ( "usage_limit_active_thread_goal_updates_active_or_budget_limited_goals",
      let home = goal_home "goal-usage-limit" in
      match replace_goal home "optimize the benchmark" Db.Goal_active None with
      | None -> false
      | Some goal ->
          let limited =
            ok_value
              (Runtime.usage_limit_active_thread_goal ~codex_home:home
                 test_thread_id)
          in
          let limited_ok =
            match limited with
            | Some (Some limited) ->
                limited
                = { goal with
                    Db.goal_status = Db.Goal_usage_limited;
                    goal_updated_at_ms = limited.goal_updated_at_ms }
            | _ -> false
          in
          let second =
            ok_value
              (Runtime.usage_limit_active_thread_goal ~codex_home:home
                 test_thread_id)
          in
          let budget_limited =
            replace_goal home "keep the usage failure visible"
              Db.Goal_budget_limited (Some 1L)
          in
          let relimited =
            ok_value
              (Runtime.usage_limit_active_thread_goal ~codex_home:home
                 test_thread_id)
          in
          let relimited_ok =
            match (budget_limited, relimited) with
            | Some budget_limited, Some (Some limited) ->
                limited
                = { budget_limited with
                    Db.goal_status = Db.Goal_usage_limited;
                    goal_updated_at_ms = limited.goal_updated_at_ms }
            | _ -> false
          in
          limited_ok && second = Some None && relimited_ok );
    ( "usage_accounting_updates_active_goals_and_accounts_budget_limited_in_flight_usage",
      let home = goal_home "goal-account" in
      ignore
        (replace_goal home "stay within budget" Db.Goal_active
           (Some 20L));
      let first =
        updated_goal
          (account home ~time:7L ~tokens:5L ~mode:Runtime.Active_only ())
      in
      let second =
        updated_goal
          (account home ~time:3L ~tokens:15L ~mode:Runtime.Active_only
             ())
      in
      let third =
        updated_goal
          (account home ~time:5L ~tokens:5L ~mode:Runtime.Active_only ())
      in
      (match first with
       | Some g ->
           g.Db.goal_status = Db.Goal_active && g.tokens_used = 5L
           && g.time_used_seconds = 7L
       | None -> false)
      && (match second with
          | Some g ->
              g.Db.goal_status = Db.Goal_budget_limited
              && g.tokens_used = 20L && g.time_used_seconds = 10L
          | None -> false)
      && match third with
         | Some g ->
             g.Db.goal_status = Db.Goal_budget_limited
             && g.tokens_used = 25L && g.time_used_seconds = 15L
         | None -> false );
    ( "active_status_only_usage_accounting_does_not_update_budget_limited_goals",
      let home = goal_home "goal-account-status-only" in
      ignore
        (replace_goal home "stay stopped" Db.Goal_budget_limited
           (Some 20L));
      match
        unchanged_goal
          (account home ~time:5L ~tokens:5L
             ~mode:Runtime.Active_status_only ())
      with
      | Some goal ->
          goal.Db.goal_status = Db.Goal_budget_limited
          && goal.tokens_used = 0L && goal.time_used_seconds = 0L
      | None -> false );
    ( "stopped_usage_accounting_promotes_paused_goal_over_budget",
      let home = goal_home "goal-account-stopped" in
      ignore
        (replace_goal home "stop before overrun" Db.Goal_active
           (Some 20L));
      ignore (update_goal home ~status:Db.Goal_paused ());
      match
        updated_goal
          (account home ~time:3L ~tokens:25L
             ~mode:Runtime.Active_or_stopped ())
      with
      | Some goal ->
          goal.Db.goal_status = Db.Goal_budget_limited
          && goal.tokens_used = 25L && goal.time_used_seconds = 3L
      | None -> false );
    ( "budget_updates_immediately_stop_active_goals_already_over_budget",
      let home = goal_home "goal-budget-lower" in
      ignore
        (replace_goal home "stay within budget" Db.Goal_active
           (Some 100L));
      ignore
        (account home ~time:1L ~tokens:50L ~mode:Runtime.Active_only ());
      match update_goal home ~token_budget:(Some 40L) () with
      | Some goal ->
          goal.Db.goal_status = Db.Goal_budget_limited
          && goal.token_budget = Some 40L && goal.tokens_used = 50L
      | None -> false );
    ( "activating_goal_already_over_budget_keeps_it_budget_limited",
      let home = goal_home "goal-reactivate" in
      ignore
        (replace_goal home "stay within budget" Db.Goal_active
           (Some 40L));
      ignore
        (account home ~time:1L ~tokens:50L ~mode:Runtime.Active_only ());
      match
        update_goal home
          ~objective:"stay within budget, with clearer wording"
          ~status:Db.Goal_active ()
      with
      | Some goal ->
          goal.Db.goal_status = Db.Goal_budget_limited
          && goal.objective = "stay within budget, with clearer wording"
          && goal.token_budget = Some 40L && goal.tokens_used = 50L
      | None -> false );
    ( "pausing_budget_limited_goal_preserves_terminal_status",
      let home = goal_home "goal-pause-budget" in
      ignore
        (replace_goal home "stay within budget" Db.Goal_active
           (Some 40L));
      ignore
        (account home ~time:1L ~tokens:50L ~mode:Runtime.Active_only ());
      match update_goal home ~status:Db.Goal_paused () with
      | Some goal ->
          goal.Db.goal_status = Db.Goal_budget_limited
          && goal.token_budget = Some 40L && goal.tokens_used = 50L
      | None -> false );
    ( "blocking_budget_limited_goal_preserves_terminal_status",
      let home = goal_home "goal-block-budget" in
      ignore
        (replace_goal home "stay within budget" Db.Goal_active
           (Some 40L));
      match
        updated_goal
          (account home ~time:1L ~tokens:50L ~mode:Runtime.Active_only
             ())
      with
      | None -> false
      | Some budget_limited -> (
          match update_goal home ~status:Db.Goal_blocked () with
          | Some blocked ->
              blocked
              = { budget_limited with
                  Db.goal_updated_at_ms = blocked.goal_updated_at_ms }
          | None -> false) );
    ( "usage_accounting_can_finalize_completed_goal_for_completing_turn",
      let home = goal_home "goal-finalize-complete" in
      ignore
        (replace_goal home "finish the report" Db.Goal_complete
           (Some 1_000L));
      let active_only =
        account home ~time:30L ~tokens:200L ~mode:Runtime.Active_only ()
      in
      let completing =
        account home ~time:30L ~tokens:200L
          ~mode:Runtime.Active_or_complete ()
      in
      (match unchanged_goal active_only with
       | Some goal ->
           goal.Db.goal_status = Db.Goal_complete
           && goal.tokens_used = 0L && goal.time_used_seconds = 0L
       | None -> false)
      && match updated_goal completing with
         | Some goal ->
             goal.Db.goal_status = Db.Goal_complete
             && goal.tokens_used = 200L && goal.time_used_seconds = 30L
         | None -> false );
    ( "usage_accounting_can_finalize_stopped_goal_for_in_flight_turn",
      let home = goal_home "goal-finalize-stopped" in
      ignore
        (replace_goal home "finish the report" Db.Goal_active
           (Some 1_000L));
      ignore (update_goal home ~status:Db.Goal_paused ());
      let active_only =
        account home ~time:30L ~tokens:200L ~mode:Runtime.Active_only ()
      in
      let in_flight =
        account home ~time:30L ~tokens:200L
          ~mode:Runtime.Active_or_stopped ()
      in
      (match unchanged_goal active_only with
       | Some goal ->
           goal.Db.goal_status = Db.Goal_paused
           && goal.tokens_used = 0L && goal.time_used_seconds = 0L
       | None -> false)
      && match updated_goal in_flight with
         | Some goal ->
             goal.Db.goal_status = Db.Goal_paused
             && goal.tokens_used = 200L && goal.time_used_seconds = 30L
         | None -> false );
    ( "usage_accounting_adds_concurrent_token_deltas",
      let home = goal_home "goal-account-concurrent" in
      ignore
        (replace_goal home "count every token" Db.Goal_active
           (Some 1_000L));
      let first =
        account home ~time:4L ~tokens:40L ~mode:Runtime.Active_only ()
      in
      let second =
        account home ~time:6L ~tokens:60L ~mode:Runtime.Active_only ()
      in
      first <> None && second <> None
      &&
      match get_goal home with
      | Some goal -> goal.Db.tokens_used = 100L && goal.time_used_seconds = 10L
      | None -> false );
    ( "deleting_thread_deletes_goal",
      let home = goal_home "goal-delete-thread" in
      ignore
        (replace_goal home "clean up with the thread" Db.Goal_active
           None);
      is_ok (Runtime.delete_thread ~codex_home:home test_thread_id)
      && get_goal home = None );
  ]

(* ---- runtime/logs.rs ---- *)

let log_entry ?(ts_nanos = 0L) ?message ?feedback_log_body ?thread_id
    ?process_uuid ?module_path ?file ?line ~ts ~level ~target () :
    Db.log_entry =
  { Db.log_ts = ts;
    log_ts_nanos = ts_nanos;
    log_level = level;
    log_target = target;
    log_message = message;
    log_feedback_log_body = feedback_log_body;
    log_thread_id = thread_id;
    log_process_uuid = process_uuid;
    log_module_path = module_path;
    log_file = file;
    log_line = line }

let insert_entries home entries =
  is_ok (Runtime.insert_logs ~codex_home:home entries)

let query_rows home query =
  match Runtime.query_logs ~codex_home:home query with
  | Ok rows -> rows
  | Error _ -> []

let feedback home thread_id =
  ok_value (Runtime.query_feedback_logs ~codex_home:home thread_id)

let repeat char count = String.make count char
let six_mib = 6 * 1024 * 1024
let eleven_mib = 11 * 1024 * 1024

let sorted_timestamps rows =
  List.sort Int64.compare (List.map (fun r -> r.Db.row_ts) rows)

let row_limit_entries now ~thread_id ~process_uuid ~prefix =
  List.init 1_001 (fun i ->
      let ts = Int64.of_int (i + 1) in
      log_entry ~ts:(Int64.add now ts) ~level:"INFO" ~target:"cli"
        ~message:(Printf.sprintf "%s-%Ld" prefix ts) ?thread_id
        ?process_uuid ~file:"main.rs" ~line:ts ~module_path:"mod" ())

let row_limit_ok rows now =
  let timestamps = List.map (fun r -> r.Db.row_ts) rows in
  List.length timestamps = 1_000
  && List.hd timestamps = Int64.add now 2L
  && List.nth timestamps 999 = Int64.add now 1_001L

(* Apply only the first embedded migration, with its
   _sqlx_migrations row, mirroring upstream's truncated migrator. *)
let apply_first_migration path migrations =
  match migrations with
  | [] -> false
  | (migration : Codex_state_migrations.migration) :: _ ->
      is_ok
        (Db.exec_sql path
           (Db.sqlx_migrations_ddl ^ "\n" ^ migration.sql
            ^ Printf.sprintf
                "\nINSERT INTO _sqlx_migrations (version, description, \
                 success, checksum, execution_time) VALUES (%d, %s, 1, \
                 x'%s', 0);"
                migration.version
                (Db.sql_text migration.description)
                migration.checksum_hex))

let logs_checks =
  [
    ( "insert_logs_use_dedicated_log_database",
      let home = temp_home "logs-dedicated" in
      let now = now_secs () in
      let inserted =
        insert_entries home
          [ log_entry ~ts:(Int64.add now 1L) ~level:"INFO"
              ~target:"cli" ~message:"dedicated-log-db"
              ~feedback_log_body:"dedicated-log-db"
              ~thread_id:"thread-1" ~process_uuid:"proc-1"
              ~module_path:"mod" ~file:"main.rs" ~line:7L () ]
      in
      let logs_path = Db.db_path ~codex_home:home Db.Db_logs in
      let count =
        match
          Db.query logs_path [ "COUNT(*)" ] "FROM logs"
        with
        | Ok ([ Some count ] :: _) -> count = "1"
        | _ -> false
      in
      inserted && count );
    ( "init_migrates_message_only_logs_db_to_feedback_log_body_schema",
      let home = temp_home "logs-migrate" in
      let logs_path = Db.db_path ~codex_home:home Db.Db_logs in
      let old_applied =
        apply_first_migration logs_path
          Codex_state_migrations.logs_migrations
      in
      let legacy_inserted =
        is_ok
          (Db.exec_sql logs_path
             (Printf.sprintf
                "INSERT INTO logs (ts, ts_nanos, level, target, \
                 message, module_path, file, line, thread_id, \
                 process_uuid, estimated_bytes) VALUES (%Ld, 0, \
                 'INFO', 'cli', 'legacy-body', 'mod', 'main.rs', 7, \
                 'thread-1', 'proc-1', 16);"
                (now_secs ())))
      in
      let rows = query_rows home Runtime.log_query_default in
      let columns =
        match
          Db.query logs_path [ "name" ]
            "FROM pragma_table_info('logs')"
        with
        | Ok rows ->
            List.filter_map (function [ name ] -> name | _ -> None) rows
        | Error _ -> []
      in
      let indexes =
        match
          Db.query logs_path [ "name" ]
            "FROM pragma_index_list('logs') ORDER BY name"
        with
        | Ok rows ->
            List.filter_map (function [ name ] -> name | _ -> None) rows
        | Error _ -> []
      in
      old_applied && legacy_inserted
      && List.length rows = 1
      && (List.hd rows).Db.row_message = Some "legacy-body"
      && columns
         = [ "id"; "ts"; "ts_nanos"; "level"; "target";
             "feedback_log_body"; "module_path"; "file"; "line";
             "thread_id"; "process_uuid"; "estimated_bytes" ]
      && indexes
         = [ "idx_logs_process_uuid_threadless_ts"; "idx_logs_thread_id";
             "idx_logs_thread_id_ts"; "idx_logs_ts" ] );
    ( "init_configures_logs_db_with_incremental_auto_vacuum",
      let home = temp_home "logs-auto-vacuum" in
      match Db.init_db ~codex_home:home Db.Db_logs with
      | Error _ -> false
      | Ok logs_path -> (
          match Db.exec_sql logs_path "PRAGMA auto_vacuum;" with
          | Ok out -> String.trim out = "2"
          | Error _ -> false) );
    ( "format_feedback_log_line_matches_feedback_formatter_shape",
      Runtime.format_feedback_log_line 1L 123_456_000L "INFO" "alpha"
      = "1970-01-01T00:00:01.123456Z  INFO alpha\n" );
    ( "format_feedback_log_line_preserves_existing_trailing_newline",
      Runtime.format_feedback_log_line 1L 123_456_000L "INFO" "alpha\n"
      = "1970-01-01T00:00:01.123456Z  INFO alpha\n" );
    ( "query_logs_with_search_matches_rendered_body_substring",
      let home = temp_home "logs-search" in
      let now = now_secs () in
      let inserted =
        insert_entries home
          [ log_entry ~ts:(Int64.add now 1L) ~level:"INFO"
              ~target:"cli" ~message:"alpha"
              ~feedback_log_body:"foo=1 alpha" ~thread_id:"thread-1"
              ~file:"main.rs" ~line:42L ();
            log_entry ~ts:(Int64.add now 2L) ~level:"INFO"
              ~target:"cli" ~message:"alphabet"
              ~feedback_log_body:"foo=2 alphabet" ~thread_id:"thread-1"
              ~file:"main.rs" ~line:43L () ]
      in
      let rows =
        query_rows home
          { Runtime.log_query_default with search = Some "foo=2" }
      in
      inserted && List.length rows = 1
      && (List.hd rows).Db.row_message = Some "foo=2 alphabet" );
    ( "query_logs_filters_level_set_without_rewriting_stored_level",
      let home = temp_home "logs-levels" in
      let now = now_secs () in
      let entry offset level message line =
        log_entry ~ts:(Int64.add now offset) ~level ~target:"cli"
          ~message ~feedback_log_body:message ~file:"main.rs" ~line ()
      in
      let inserted =
        insert_entries home
          [ entry 1L "TRACE" "trace-row" 1L;
            entry 2L "INFO" "info-row" 2L;
            entry 3L "warn" "warn-row" 3L;
            entry 4L "ERROR" "error-row" 4L ]
      in
      let rows =
        query_rows home
          { Runtime.log_query_default with
            levels_upper = [ "WARN"; "ERROR" ] }
      in
      inserted
      && List.map
           (fun r -> (r.Db.row_level, r.row_message))
           rows
         = [ ("warn", Some "warn-row"); ("ERROR", Some "error-row") ] );
    ( "insert_logs_prunes_old_rows_when_thread_exceeds_size_limit",
      let home = temp_home "logs-prune-thread-size" in
      let now = now_secs () in
      let body = repeat 'a' six_mib in
      let entry offset line =
        log_entry ~ts:(Int64.add now offset) ~level:"INFO" ~target:"cli"
          ~message:"small" ~feedback_log_body:body
          ~thread_id:"thread-1" ~process_uuid:"proc-1" ~file:"main.rs"
          ~line ~module_path:"mod" ()
      in
      let inserted = insert_entries home [ entry 1L 1L; entry 2L 2L ] in
      let rows =
        query_rows home
          { Runtime.log_query_default with
            query_thread_ids = [ "thread-1" ] }
      in
      inserted && List.length rows = 1
      && (List.hd rows).Db.row_ts = Int64.add now 2L );
    ( "insert_logs_prunes_single_thread_row_when_it_exceeds_size_limit",
      let home = temp_home "logs-prune-thread-single" in
      let now = now_secs () in
      let inserted =
        insert_entries home
          [ log_entry ~ts:(Int64.add now 1L) ~level:"INFO"
              ~target:"cli" ~message:"small"
              ~feedback_log_body:(repeat 'd' eleven_mib)
              ~thread_id:"thread-oversized" ~process_uuid:"proc-1"
              ~file:"main.rs" ~line:1L ~module_path:"mod" () ]
      in
      inserted
      && query_rows home
           { Runtime.log_query_default with
             query_thread_ids = [ "thread-oversized" ] }
         = [] );
    ( "insert_logs_prunes_threadless_rows_per_process_uuid_only",
      let home = temp_home "logs-prune-process" in
      let now = now_secs () in
      let body = repeat 'b' six_mib in
      let entry offset thread_id line =
        log_entry ~ts:(Int64.add now offset) ~level:"INFO" ~target:"cli"
          ~message:body ?thread_id ~process_uuid:"proc-1"
          ~file:"main.rs" ~line ~module_path:"mod" ()
      in
      let inserted =
        insert_entries home
          [ entry 1L None 1L; entry 2L None 2L;
            entry 3L (Some "thread-1") 3L ]
      in
      let rows =
        query_rows home
          { Runtime.log_query_default with
            query_thread_ids = [ "thread-1" ];
            include_threadless = true }
      in
      inserted
      && sorted_timestamps rows
         = [ Int64.add now 2L; Int64.add now 3L ] );
    ( "insert_logs_prunes_single_threadless_process_row_when_it_exceeds_size_limit",
      let home = temp_home "logs-prune-process-single" in
      let now = now_secs () in
      let inserted =
        insert_entries home
          [ log_entry ~ts:(Int64.add now 1L) ~level:"INFO"
              ~target:"cli" ~message:"small"
              ~feedback_log_body:(repeat 'e' eleven_mib)
              ~process_uuid:"proc-oversized" ~file:"main.rs" ~line:1L
              ~module_path:"mod" () ]
      in
      inserted
      && query_rows home
           { Runtime.log_query_default with include_threadless = true }
         = [] );
    ( "insert_logs_prunes_threadless_rows_with_null_process_uuid",
      let home = temp_home "logs-prune-null" in
      let now = now_secs () in
      let body = repeat 'c' six_mib in
      let inserted =
        insert_entries home
          [ log_entry ~ts:(Int64.add now 1L) ~level:"INFO"
              ~target:"cli" ~message:body ~file:"main.rs" ~line:1L
              ~module_path:"mod" ();
            log_entry ~ts:(Int64.add now 2L) ~level:"INFO"
              ~target:"cli" ~message:body ~file:"main.rs" ~line:2L
              ~module_path:"mod" ();
            log_entry ~ts:(Int64.add now 3L) ~level:"INFO"
              ~target:"cli" ~message:"small" ~process_uuid:"proc-1"
              ~file:"main.rs" ~line:3L ~module_path:"mod" () ]
      in
      let rows =
        query_rows home
          { Runtime.log_query_default with include_threadless = true }
      in
      inserted
      && sorted_timestamps rows
         = [ Int64.add now 2L; Int64.add now 3L ] );
    ( "insert_logs_prunes_single_threadless_null_process_row_when_it_exceeds_limit",
      let home = temp_home "logs-prune-null-single" in
      let now = now_secs () in
      let inserted =
        insert_entries home
          [ log_entry ~ts:(Int64.add now 1L) ~level:"INFO"
              ~target:"cli" ~message:"small"
              ~feedback_log_body:(repeat 'f' eleven_mib)
              ~file:"main.rs" ~line:1L ~module_path:"mod" () ]
      in
      inserted
      && query_rows home
           { Runtime.log_query_default with include_threadless = true }
         = [] );
    ( "insert_logs_prunes_old_rows_when_thread_exceeds_row_limit",
      let home = temp_home "logs-prune-thread-rows" in
      let now = now_secs () in
      let inserted =
        insert_entries home
          (row_limit_entries now ~thread_id:(Some "thread-row-limit")
             ~process_uuid:(Some "proc-1") ~prefix:"thread-row")
      in
      let rows =
        query_rows home
          { Runtime.log_query_default with
            query_thread_ids = [ "thread-row-limit" ] }
      in
      inserted && row_limit_ok rows now );
    ( "insert_logs_prunes_old_threadless_rows_when_process_exceeds_row_limit",
      let home = temp_home "logs-prune-process-rows" in
      let now = now_secs () in
      let inserted =
        insert_entries home
          (row_limit_entries now ~thread_id:None
             ~process_uuid:(Some "proc-row-limit")
             ~prefix:"process-row")
      in
      let rows =
        query_rows home
          { Runtime.log_query_default with include_threadless = true }
        |> List.filter (fun r ->
               r.Db.row_process_uuid = Some "proc-row-limit")
      in
      inserted && row_limit_ok rows now );
    ( "insert_logs_prunes_old_threadless_null_process_rows_when_row_limit_exceeded",
      let home = temp_home "logs-prune-null-rows" in
      let now = now_secs () in
      let inserted =
        insert_entries home
          (row_limit_entries now ~thread_id:None ~process_uuid:None
             ~prefix:"null-process-row")
      in
      let rows =
        query_rows home
          { Runtime.log_query_default with include_threadless = true }
        |> List.filter (fun r -> r.Db.row_process_uuid = None)
      in
      inserted && row_limit_ok rows now );
    ( "query_feedback_logs_returns_newest_lines_within_limit_in_order",
      let home = temp_home "logs-feedback-order" in
      let now = now_secs () in
      let entry offset message =
        log_entry ~ts:(Int64.add now offset) ~level:"INFO" ~target:"cli"
          ~message ~thread_id:"thread-1" ~process_uuid:"proc-1" ()
      in
      let inserted =
        insert_entries home
          [ entry 1L "alpha"; entry 2L "bravo"; entry 3L "charlie" ]
      in
      let expected =
        String.concat ""
          [ Runtime.format_feedback_log_line (Int64.add now 1L) 0L
              "INFO" "alpha";
            Runtime.format_feedback_log_line (Int64.add now 2L) 0L
              "INFO" "bravo";
            Runtime.format_feedback_log_line (Int64.add now 3L) 0L
              "INFO" "charlie" ]
      in
      inserted && feedback home "thread-1" = Some expected );
    ( "query_feedback_logs_excludes_oversized_newest_row",
      let home = temp_home "logs-feedback-oversized" in
      let now = now_secs () in
      let inserted =
        insert_entries home
          [ log_entry ~ts:(Int64.add now 1L) ~level:"INFO"
              ~target:"cli" ~message:"small"
              ~thread_id:"thread-oversized" ~process_uuid:"proc-1" ();
            log_entry ~ts:(Int64.add now 2L) ~level:"INFO"
              ~target:"cli" ~message:(repeat 'z' eleven_mib)
              ~thread_id:"thread-oversized" ~process_uuid:"proc-1" () ]
      in
      (* The oversized insert prunes the whole thread partition
         (newest row alone exceeds the cap), so feedback is empty
         either way upstream. *)
      inserted && feedback home "thread-oversized" = Some "" );
    ( "query_feedback_logs_includes_threadless_rows_from_same_process",
      let home = temp_home "logs-feedback-process" in
      let now = now_secs () in
      let entry offset message thread_id process_uuid =
        log_entry ~ts:(Int64.add now offset) ~level:"INFO" ~target:"cli"
          ~message ?thread_id ~process_uuid ()
      in
      let inserted =
        insert_entries home
          [ entry 1L "threadless-before" None "proc-1";
            entry 2L "thread-scoped" (Some "thread-1") "proc-1";
            entry 3L "threadless-after" None "proc-1";
            entry 4L "other-process-threadless" None "proc-2" ]
      in
      let expected =
        String.concat ""
          (List.map
             (fun (offset, message) ->
               Runtime.format_feedback_log_line (Int64.add now offset)
                 0L "INFO" message)
             [ (1L, "threadless-before"); (2L, "thread-scoped");
               (3L, "threadless-after") ])
      in
      inserted && feedback home "thread-1" = Some expected );
    ( "query_feedback_logs_excludes_threadless_rows_from_prior_processes",
      let home = temp_home "logs-feedback-prior" in
      let now = now_secs () in
      let entry offset message thread_id process_uuid =
        log_entry ~ts:(Int64.add now offset) ~level:"INFO" ~target:"cli"
          ~message ?thread_id ~process_uuid ()
      in
      let inserted =
        insert_entries home
          [ entry 1L "old-process-threadless" None "proc-old";
            entry 2L "old-process-thread" (Some "thread-1") "proc-old";
            entry 3L "new-process-thread" (Some "thread-1") "proc-new";
            entry 4L "new-process-threadless" None "proc-new" ]
      in
      let expected =
        String.concat ""
          (List.map
             (fun (offset, message) ->
               Runtime.format_feedback_log_line (Int64.add now offset)
                 0L "INFO" message)
             [ (2L, "old-process-thread"); (3L, "new-process-thread");
               (4L, "new-process-threadless") ])
      in
      inserted && feedback home "thread-1" = Some expected );
    ( "query_feedback_logs_keeps_newest_suffix_across_thread_and_threadless_logs",
      let home = temp_home "logs-feedback-suffix" in
      let now = now_secs () in
      let thread_marker = "thread-scoped-oldest" in
      let older_marker = "threadless-older" in
      let newer_marker = "threadless-newer" in
      let inserted =
        insert_entries home
          [ log_entry ~ts:(Int64.add now 1L) ~level:"INFO"
              ~target:"cli"
              ~message:(thread_marker ^ " " ^ repeat 'c' (1024 * 1024))
              ~thread_id:"thread-1" ~process_uuid:"proc-1" ();
            log_entry ~ts:(Int64.add now 2L) ~level:"INFO"
              ~target:"cli"
              ~message:(older_marker ^ " " ^ repeat 'a' (5 * 1024 * 1024))
              ~process_uuid:"proc-1" ();
            log_entry ~ts:(Int64.add now 3L) ~level:"INFO"
              ~target:"cli"
              ~message:
                (newer_marker ^ " " ^ repeat 'b' ((9 * 1024 * 1024) / 2))
              ~process_uuid:"proc-1" () ]
      in
      match feedback home "thread-1" with
      | None -> false
      | Some logs ->
          let contains needle =
            let n = String.length logs and k = String.length needle in
            let rec go i =
              i + k <= n && (String.sub logs i k = needle || go (i + 1))
            in
            go 0
          in
          let newlines =
            String.fold_left
              (fun count c -> if c = '\n' then count + 1 else count)
              0 logs
          in
          inserted && not (contains thread_marker)
          && contains older_marker && contains newer_marker
          && newlines = 2 );
    ( "query_feedback_logs_for_threads_merges_requested_threads_and_threadless_rows",
      let home = temp_home "logs-feedback-merge" in
      let now = now_secs () in
      let entry offset message thread_id process_uuid =
        log_entry ~ts:(Int64.add now offset) ~level:"INFO" ~target:"cli"
          ~message ?thread_id ~process_uuid ()
      in
      let inserted =
        insert_entries home
          [ entry 1L "thread-1" (Some "thread-1") "proc-1";
            entry 2L "thread-2" (Some "thread-2") "proc-2";
            entry 3L "threadless-proc-1" None "proc-1";
            entry 4L "threadless-proc-2" None "proc-2";
            entry 5L "thread-3" (Some "thread-3") "proc-3";
            entry 6L "threadless-proc-3" None "proc-3" ]
      in
      let expected =
        String.concat ""
          (List.map
             (fun (offset, message) ->
               Runtime.format_feedback_log_line (Int64.add now offset)
                 0L "INFO" message)
             [ (1L, "thread-1"); (2L, "thread-2");
               (3L, "threadless-proc-1"); (4L, "threadless-proc-2") ])
      in
      inserted
      && ok_value
           (Runtime.query_feedback_logs_for_threads ~codex_home:home
              [ "thread-1"; "thread-2" ])
         = Some expected );
    ( "query_feedback_logs_for_threads_returns_empty_for_empty_thread_list",
      let home = temp_home "logs-feedback-empty" in
      ignore (Db.init_db ~codex_home:home Db.Db_logs);
      ok_value
        (Runtime.query_feedback_logs_for_threads ~codex_home:home [])
      = Some "" );
  ]

(* ---- runtime/queued_items_tests.rs ---- *)

let queue_home label =
  let home = temp_home label in
  ignore (upsert_test_thread home test_thread_id);
  home

let enqueue home thread_id payload =
  ok_value (Runtime.queue_enqueue ~codex_home:home thread_id payload)

let queue_page home thread_id ~offset ~limit =
  match
    Runtime.queue_list_page ~codex_home:home thread_id ~offset ~limit
  with
  | Ok records -> records
  | Error _ -> []

let record_id (record : Runtime.queued_record) = record.queued_id
let record_payload (record : Runtime.queued_record) =
  record.queued_payload_json

let queued_checks =
  [
    ( "competing_runtimes_preserve_fifo_queue_order",
      let home = queue_home "queue-competing" in
      let first = enqueue home test_thread_id "{\"first\":true}" in
      let second = enqueue home test_thread_id "{\"second\":true}" in
      match (first, second) with
      | Some first, Some second ->
          let by_id records =
            List.sort
              (fun a b -> String.compare (record_id a) (record_id b))
              records
          in
          by_id [ first; second ]
          = by_id (queue_page home test_thread_id ~offset:0 ~limit:2)
      | _ -> false );
    ( "migrating_existing_queue_backfills_thread_revisions",
      let home = temp_home "queue-migrate" in
      let queue_path = Db.db_path ~codex_home:home Db.Db_queue in
      let old_applied =
        apply_first_migration queue_path
          Codex_state_migrations.queue_migrations
      in
      let queued_id = Codex_ids.new_uuid_v7 () in
      let inserted =
        is_ok
          (Db.exec_sql queue_path
             (Printf.sprintf
                "INSERT INTO queued_items (id, thread_id, \
                 payload_json, queue_order, created_at_ms, \
                 updated_at_ms) VALUES (%s, %s, %s, 0, 0, 0);"
                (Db.sql_text queued_id) (Db.sql_text test_thread_id)
                (Db.sql_text "{\"existing\":true}")))
      in
      let changes =
        ok_value
          (Runtime.queue_changes_since ~codex_home:home 0L
             [ test_thread_id ])
      in
      let page = queue_page home test_thread_id ~offset:0 ~limit:1 in
      old_applied && inserted
      && changes = Some [ (test_thread_id, 1L) ]
      && List.map
           (fun r -> (record_id r, r.Codex_state_runtime_record_stores.queued_thread_id,
                      record_payload r))
           page
         = [ (queued_id, test_thread_id, "{\"existing\":true}") ] );
    ( "queue_revisions_identify_changed_threads_after_updates_and_deletions",
      let home = queue_home "queue-revisions" in
      match enqueue home test_thread_id "{\"first\":true}" with
      | None -> false
      | Some first -> (
          let changes_since revision thread_ids =
            match
              Runtime.queue_changes_since ~codex_home:home revision
                thread_ids
            with
            | Ok changes -> changes
            | Error _ -> []
          in
          match changes_since 0L [ test_thread_id ] with
          | [ (_, first_revision) ] ->
              let updated =
                ok_value
                  (Runtime.queue_update ~codex_home:home test_thread_id
                     (record_id first) "{\"updated\":true}")
              in
              (match changes_since first_revision [ test_thread_id ] with
               | [ (_, updated_revision) ] ->
                   let other_thread_id = Codex_ids.new_uuid_v7 () in
                   let other =
                     enqueue home other_thread_id "{\"other\":true}"
                   in
                   let newly_loaded =
                     changes_since 0L [ other_thread_id ]
                   in
                   let combined =
                     changes_since first_revision
                       [ test_thread_id; other_thread_id ]
                   in
                   let deleted =
                     ok_value
                       (Runtime.queue_delete ~codex_home:home
                          test_thread_id (record_id first))
                   in
                   let after_delete =
                     changes_since updated_revision [ test_thread_id ]
                   in
                   updated <> None && other <> None
                   && List.length newly_loaded = 1
                   && combined
                      = [ (test_thread_id, updated_revision);
                          List.hd newly_loaded ]
                   && deleted = Some true
                   && List.exists
                        (fun (changed, _) -> changed = test_thread_id)
                        after_delete
               | _ -> false)
          | _ -> false) );
    ( "fifo_dispatch_preserves_edits_reordering_and_pagination",
      let home = queue_home "queue-fifo" in
      match
        ( enqueue home test_thread_id "{\"n\":1}",
          enqueue home test_thread_id "{\"n\":2}",
          enqueue home test_thread_id "{\"n\":3}" )
      with
      | Some first, Some second, Some third -> (
          let updated =
            ok_value
              (Runtime.queue_update ~codex_home:home test_thread_id
                 (record_id first) "{\"n\":\"edited\"}")
          in
          let updated_ok =
            match updated with
            | Some (Some updated) -> record_id updated = record_id first
            | _ -> false
          in
          let reorder_error =
            Runtime.queue_reorder ~codex_home:home test_thread_id
              [ record_id first ]
          in
          let reordered =
            is_ok
              (Runtime.queue_reorder ~codex_home:home test_thread_id
                 [ record_id third; record_id first; record_id second ])
          in
          let items = queue_page home test_thread_id ~offset:0 ~limit:3 in
          let page = queue_page home test_thread_id ~offset:1 ~limit:1 in
          let deleted_all =
            List.for_all
              (fun item ->
                ok_value
                  (Runtime.queue_delete ~codex_home:home test_thread_id
                     (record_id item))
                = Some true)
              items
          in
          updated_ok
          && reorder_error
             = Error
                 "queue reorder must include every queued submission \
                  exactly once"
          && reordered && List.length items = 3
          && page = [ List.nth items 1 ]
          && record_payload (List.nth items 1) = "{\"n\":\"edited\"}"
          && deleted_all
          && queue_page home test_thread_id ~offset:0 ~limit:1 = [])
      | _ -> false );
    ( "queue_operations_cannot_mutate_another_threads_messages",
      let home = queue_home "queue-isolation" in
      let other_thread_id = Codex_ids.new_uuid_v7 () in
      match
        ( enqueue home test_thread_id "{\"n\":1}",
          enqueue home other_thread_id "{\"n\":2}" )
      with
      | Some first, Some other ->
          let update_result =
            ok_value
              (Runtime.queue_update ~codex_home:home test_thread_id
                 (record_id other) "{\"n\":3}")
          in
          let delete_result =
            ok_value
              (Runtime.queue_delete ~codex_home:home test_thread_id
                 (record_id other))
          in
          let reorder_result =
            Runtime.queue_reorder ~codex_home:home test_thread_id
              [ record_id other ]
          in
          update_result = Some None && delete_result = Some false
          && (match reorder_result with Error _ -> true | Ok () -> false)
          && queue_page home test_thread_id ~offset:0 ~limit:1 = [ first ]
          && queue_page home other_thread_id ~offset:0 ~limit:1
             = [ other ]
      | _ -> false );
    ( "deleting_a_thread_removes_its_queue",
      let home = queue_home "queue-delete-thread" in
      let enqueued = enqueue home test_thread_id "{\"n\":1}" in
      let deleted =
        ok_value (Runtime.delete_thread ~codex_home:home test_thread_id)
      in
      enqueued <> None && deleted = Some 1
      && queue_page home test_thread_id ~offset:0 ~limit:1 = [] );
    ( "concurrent_inserts_enforce_the_queue_limit",
      let home = queue_home "queue-limit" in
      let filled =
        List.init (Db.max_queue_items - 1) (fun _ ->
            enqueue home test_thread_id "{\"n\":1}")
        |> List.for_all (fun record -> record <> None)
      in
      let first = enqueue home test_thread_id "{\"n\":2}" in
      let second = enqueue home test_thread_id "{\"n\":3}" in
      filled
      && (first <> None) <> (second <> None)
      && List.length
           (queue_page home test_thread_id ~offset:0
              ~limit:Db.max_queue_items)
         = Db.max_queue_items );
  ]

let checks = goals_checks @ logs_checks @ queued_checks
let check_count = List.length checks
