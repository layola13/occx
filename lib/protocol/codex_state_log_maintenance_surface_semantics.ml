(* Shallow-pin deepening round 26 (2026-12-25), protocol line:
   executable semantic 1:1 pins for
   runtime/logs_maintenance_tests.rs (7), log_db.rs tests (6),
   log_write_telemetry_tests.rs (3), log_db_filter_tests.rs (1),
   log_db_failure_tests.rs (1), runtime/reclamation_tests.rs (2)
   and runtime.rs integrity/init-phase tests (2), against
   Codex_state_log_reclamation_runtime over real SQLite files.
   Modelled deltas: periodic maintenance / flush interval /
   reclamation visits are explicit tick/visit calls (the
   startup sweep still runs inside init), tracing events are
   log_event records through the same sink guards and feedback
   formatter shape, and the reclamation commit hook is the
   on_commit callback. Reclamation fixtures are the upstream
   4096 x 32KiB rows, deleted 3/4, checkpoint-truncated.
   ococ overlap registered only; nothing reused. *)

module Db = Codex_state_db
module Sqlite = Codex_state_sqlite_runtime
module LogRt = Codex_state_log_reclamation_runtime
module Telemetry = Codex_state_sqlite_telemetry

let counter = ref 0
let created_dirs = ref []

let temp_home label =
  incr counter;
  let dir =
    Filename.concat (Filename.get_temp_dir_name ())
      (Printf.sprintf "occx-proto26-lm-%s-%d-%d" label (Unix.getpid ())
         !counter)
  in
  ignore (Sqlite.mkdir_p_mode 0o755 dir);
  created_dirs := dir :: !created_dirs;
  dir

(* /tmp is a small tmpfs: every pin's temp homes are removed
   before the next pin runs (reclamation fixtures alone are
   ~140MB per database). *)
let remove_tree path =
  let rec go path =
    match Unix.lstat path with
    | st when st.Unix.st_kind = Unix.S_DIR ->
        Array.iter
          (fun name -> go (Filename.concat path name))
          (try Sys.readdir path with _ -> [||]);
        (try Unix.rmdir path with _ -> ())
    | _ -> (try Sys.remove path with _ -> ())
    | exception _ -> ()
  in
  go path

let pin name f =
  let result = try f () with _ -> false in
  List.iter remove_tree !created_dirs;
  created_dirs := [];
  (name, result)
let must = function Ok value -> value | Error e -> failwith e
let contains = Sqlite.contains

let rows pool sql = must (Sqlite.pool_query_rows pool sql)
let exec pool sql = ignore (must (Sqlite.pool_exec pool sql))

let scalar pool sql =
  match Sqlite.pool_scalar pool sql with
  | Ok (Some value) -> value
  | Ok None -> failwith ("no row: " ^ sql)
  | Error e -> failwith e

let runtime_of home =
  let config = Sqlite.config_new_for_testing home in
  (config, must (LogRt.init_runtime config "test-provider" None))

let query_messages runtime =
  List.map
    (fun (row : Db.log_row) -> row.Db.row_message)
    (must (LogRt.runtime_query_logs runtime Db.log_query_default))

let event level target message =
  { LogRt.log_event_default with
    LogRt.event_level = level;
    LogRt.event_target = target;
    LogRt.event_message = message;
    LogRt.event_module = "codex_state::log_db::tests";
    LogRt.event_file = "log_db.rs";
    LogRt.event_line = 1 }

let test_entry message : Db.log_entry =
  { Db.log_ts = 1L;
    Db.log_ts_nanos = 2L;
    Db.log_level = "INFO";
    Db.log_target = "test";
    Db.log_message = Some message;
    Db.log_feedback_log_body = Some message;
    Db.log_thread_id = Some "thread-1";
    Db.log_process_uuid = Some "process-1";
    Db.log_module_path = Some "module";
    Db.log_file = Some "file.rs";
    Db.log_line = Some 7L }

(* ---- runtime/logs_maintenance_tests.rs (7) ---- *)

let maintenance_now = 2_000_000_000L
let day = 24 * 60 * 60

let database_with_logs ages =
  let directory = temp_home "maintenance" in
  let config = Sqlite.config_new_for_testing directory in
  let path = Filename.concat directory "logs.sqlite" in
  let pool = must (Sqlite.open_read_write_pool config path) in
  must
    (Sqlite.migrate_pool pool (Sqlite.runtime_migrator Db.Db_logs)
       Db.Db_logs);
  List.iter
    (fun age ->
      exec pool
        (Printf.sprintf
           "INSERT INTO logs (ts, ts_nanos, level, target, \
            feedback_log_body) VALUES (%Ld, 0, 'INFO', 'retention-test', \
            %s);"
           (Int64.sub maintenance_now (Int64.of_int age))
           (Db.sql_text (String.make (128 * 1024) 'x'))))
    ages;
  (pool, path)

let retained_ages pool =
  rows pool
    (Printf.sprintf "SELECT %Ld - ts FROM logs ORDER BY ts DESC;"
       maintenance_now)

let checks_maintenance =
  [
    pin "keeps_ten_day_boundary_when_under_budget" (fun () ->
        let pool, path =
          database_with_logs
            [ 0; Db.log_retention_seconds; Db.log_retention_seconds + 1 ]
        in
        must
          (Db.prune_logs_by_age_and_size path ~now:maintenance_now
             ~budget_bytes:(1024 * 1024));
        let ages = retained_ages pool in
        Sqlite.pool_close pool;
        ages
        = [ [ Some "0" ];
            [ Some (string_of_int Db.log_retention_seconds) ] ]);
    pin "halves_again_when_first_halving_deletes_nothing" (fun () ->
        let pool, path = database_with_logs [ day; 2 * day; 4 * day ] in
        must
          (Db.prune_logs_by_age_and_size path ~now:maintenance_now
             ~budget_bytes:(350 * 1024));
        let ages = retained_ages pool in
        let allocated =
          int_of_string
            (scalar pool
               "SELECT page_count * page_size FROM pragma_page_count(), \
                pragma_page_size();")
        in
        must
          (Db.prune_logs_by_age_and_size path ~now:maintenance_now
             ~budget_bytes:(350 * 1024));
        let ages_after = retained_ages pool in
        Sqlite.pool_close pool;
        ages = [ [ Some (string_of_int day) ];
                 [ Some (string_of_int (2 * day)) ] ]
        && allocated > 350 * 1024 && ages_after = ages);
    pin "stops_at_one_second_when_recent_rows_exceed_budget" (fun () ->
        let pool, path = database_with_logs [ -1; 0; 1; 2; day ] in
        must
          (Db.prune_logs_by_age_and_size path ~now:maintenance_now
             ~budget_bytes:1);
        let ages = retained_ages pool in
        Sqlite.pool_close pool;
        ages = [ [ Some "-1" ]; [ Some "0" ]; [ Some "1" ] ]);
    pin "periodic_cleanup_prunes_without_new_log_writes_or_restart"
      (fun () ->
        List.for_all
          (fun current_available ->
            let directory = temp_home "periodic-cleanup" in
            let base = Sqlite.config_new_for_testing directory in
            let logs_home = Filename.concat directory "log" in
            if not current_available then begin
              let oc = open_out_bin logs_home in
              output_string oc "not a directory";
              close_out oc
            end;
            let config =
              Sqlite.config_with_local_logs_home base logs_home
            in
            let runtime =
              must (LogRt.init_runtime config "test-provider" None)
            in
            let available_ok =
              runtime.LogRt.runtime_logs_available = current_available
            in
            let legacy_pool =
              must
                (Sqlite.open_logs_db base
                   (Sqlite.runtime_migrator Db.Db_logs) None)
            in
            let current_pool =
              if current_available then
                Some
                  (must
                     (Sqlite.open_read_write_pool config
                        (Sqlite.config_logs_db_path config)))
              else None
            in
            let worker =
              LogRt.start_periodic_logs_maintenance runtime 10
            in
            let now = Db.now_secs () in
            let pools =
              (match current_pool with
               | Some pool -> [ pool ]
               | None -> [])
              @ [ legacy_pool ]
            in
            let rounds_ok =
              List.for_all
                (fun round ->
                  List.iter
                    (fun pool ->
                      List.iter
                        (fun ts ->
                          exec pool
                            (Printf.sprintf
                               "INSERT INTO logs (ts, ts_nanos, level, \
                                target) VALUES (%Ld, 0, 'INFO', 'test');"
                               ts))
                        [ Int64.sub now (Int64.of_int (11 * day)); now ])
                    pools;
                  must (LogRt.logs_maintenance_worker_tick worker);
                  List.for_all
                    (fun pool ->
                      rows pool "SELECT ts FROM logs ORDER BY ts;"
                      = List.init round (fun _ ->
                            [ Some (Int64.to_string now) ]))
                    pools)
                [ 1; 2 ]
            in
            (match current_pool with
             | Some pool -> Sqlite.pool_close pool
             | None -> ());
            Sqlite.pool_close legacy_pool;
            LogRt.runtime_close runtime;
            available_ok && rounds_ok)
          [ true; false ]);
    pin "legacy_cleanup_skips_missing_and_shared_databases" (fun () ->
        let directory = temp_home "legacy-skip" in
        let base = Sqlite.config_new_for_testing directory in
        let legacy_path = Sqlite.config_logs_db_path base in
        let skipped =
          List.for_all
            (fun logs_home ->
              let config =
                Sqlite.config_with_local_logs_home
                  (Sqlite.config_clone base) logs_home
              in
              (match Sqlite.open_legacy_logs_for_cleanup config with
               | Ok None -> true
               | Ok (Some pool) ->
                   Sqlite.pool_close pool;
                   false
               | Error _ -> false)
              && not (Sys.file_exists legacy_path))
            [ directory; Filename.concat directory "log" ]
        in
        let pool =
          must
            (Sqlite.open_logs_db base
               (Sqlite.runtime_migrator Db.Db_logs) None)
        in
        let shared_skips =
          match Sqlite.open_legacy_logs_for_cleanup base with
          | Ok None -> true
          | Ok (Some pool) ->
              Sqlite.pool_close pool;
              false
          | Error _ -> false
        in
        Sqlite.pool_close pool;
        skipped && shared_skips);
    pin "legacy_writer_does_not_block_current_cleanup_and_is_retried"
      (fun () ->
        let directory = temp_home "legacy-writer" in
        let base = Sqlite.config_new_for_testing directory in
        let legacy_pool =
          must
            (Sqlite.open_logs_db base
               (Sqlite.runtime_migrator Db.Db_logs) None)
        in
        exec legacy_pool
          "INSERT INTO logs (ts, ts_nanos, level, target) VALUES (0, 0, \
           'INFO', 'test');";
        let writer = Sqlite.held_open legacy_pool in
        must (Sqlite.held_begin_immediate writer);
        let config =
          Sqlite.config_with_local_logs_home base
            (Filename.concat directory "log")
        in
        let runtime = must (LogRt.init_runtime config "test-provider" None) in
        let current_pool =
          must
            (Sqlite.open_read_write_pool config
               (Sqlite.config_logs_db_path config))
        in
        exec current_pool
          "INSERT INTO logs (ts, ts_nanos, level, target) VALUES (0, 0, \
           'INFO', 'test');";
        let worker = LogRt.start_periodic_logs_maintenance runtime 10 in
        must (LogRt.logs_maintenance_worker_tick worker);
        let current_pruned =
          scalar current_pool "SELECT COUNT(*) FROM logs;" = "0"
        in
        let legacy_kept =
          scalar legacy_pool "SELECT COUNT(*) FROM logs;" = "1"
        in
        must (Sqlite.held_rollback writer);
        Sqlite.held_close writer;
        must (LogRt.logs_maintenance_worker_tick worker);
        let legacy_pruned =
          scalar legacy_pool "SELECT COUNT(*) FROM logs;" = "0"
        in
        Sqlite.pool_close current_pool;
        Sqlite.pool_close legacy_pool;
        LogRt.runtime_close runtime;
        current_pruned && legacy_kept && legacy_pruned);
    pin "startup_cleanup_runs_without_waiting_for_the_period" (fun () ->
        List.for_all
          (fun separate_logs ->
            let directory = temp_home "startup-cleanup" in
            let base = Sqlite.config_new_for_testing directory in
            let legacy_path = Sqlite.config_logs_db_path base in
            let legacy_pool =
              must
                (Sqlite.open_logs_db base
                   (Sqlite.runtime_migrator Db.Db_logs) None)
            in
            let config =
              if separate_logs then
                Sqlite.config_with_local_logs_home base
                  (Filename.concat directory "log")
              else base
            in
            let pool =
              must
                (Sqlite.open_logs_db config
                   (Sqlite.runtime_migrator Db.Db_logs) None)
            in
            List.iter
              (fun pool ->
                exec pool
                  "INSERT INTO logs (ts, ts_nanos, level, target) VALUES \
                   (0, 0, 'INFO', 'test');")
              [ pool; legacy_pool ];
            Sqlite.pool_close pool;
            Sqlite.pool_close legacy_pool;
            let runtime =
              must (LogRt.init_runtime config "test-provider" None)
            in
            let legacy_reader =
              must (Sqlite.open_read_only_pool config legacy_path None)
            in
            let current =
              List.length
                (must
                   (LogRt.runtime_query_logs runtime Db.log_query_default))
            in
            let legacy =
              scalar legacy_reader "SELECT COUNT(*) FROM logs;"
            in
            Sqlite.pool_close legacy_reader;
            LogRt.runtime_close runtime;
            current = 0 && legacy = "0")
          [ false; true ]);
  ]

(* ---- log_db.rs tests (6) ---- *)

let checks_log_db =
  [
    pin "sqlite_feedback_logs_match_feedback_formatter_shape" (fun () ->
        let home = temp_home "feedback-shape" in
        let _config, runtime = runtime_of home in
        let layer =
          LogRt.log_layer_new runtime LogRt.log_sink_config_default
        in
        LogRt.log_layer_on_event layer
          (event "TRACE" "codex_state::log_db::tests"
             "threadless-before");
        LogRt.log_layer_on_event layer
          { (event "INFO" "codex_state::log_db::tests" "thread-scoped")
            with
            LogRt.event_fields = [ ("foo", "2") ];
            LogRt.event_spans =
              [ ( "feedback-thread",
                  [ ("thread_id", "\"thread-1\""); ("turn", "1") ],
                  Some "thread-1" ) ] };
        LogRt.log_layer_on_event layer
          (event "DEBUG" "codex_state::log_db::tests"
             "threadless-after");
        ignore (LogRt.log_layer_flush layer);
        let sqlite_logs =
          must (LogRt.runtime_query_feedback_logs runtime "thread-1")
        in
        let without_timestamps =
          String.split_on_char '\n' sqlite_logs
          |> List.filter (fun line -> line <> "")
          |> List.map (fun line ->
                 match String.index_opt line ' ' with
                 | Some index ->
                     String.sub line (index + 1)
                       (String.length line - index - 1)
                 | None -> line)
        in
        LogRt.runtime_close runtime;
        without_timestamps
        = [ "TRACE threadless-before";
            " INFO feedback-thread{thread_id=\"thread-1\" turn=1}: \
             thread-scoped foo=2";
            "DEBUG threadless-after" ]);
    pin "flush_persists_logs_for_query" (fun () ->
        let home = temp_home "flush-persists" in
        let _config, runtime = runtime_of home in
        let layer =
          LogRt.log_layer_new runtime LogRt.log_sink_config_default
        in
        LogRt.log_layer_on_event layer
          (event "INFO" "codex_state::log_db::tests" "buffered-log");
        ignore (LogRt.log_layer_flush layer);
        let messages = query_messages runtime in
        LogRt.runtime_close runtime;
        messages = [ Some "buffered-log" ]);
    pin "configured_batch_size_flushes_without_explicit_flush" (fun () ->
        let home = temp_home "batch-flush" in
        let _config, runtime = runtime_of home in
        let layer =
          LogRt.log_layer_new runtime
            { LogRt.sink_queue_capacity = 8;
              LogRt.sink_batch_size = 2;
              LogRt.sink_flush_interval_ms = 60000 }
        in
        LogRt.log_layer_on_event layer
          (event "INFO" "codex_state::log_db::tests" "first-batch-log");
        let before = query_messages runtime in
        LogRt.log_layer_on_event layer
          (event "INFO" "codex_state::log_db::tests" "second-batch-log");
        let after = query_messages runtime in
        LogRt.runtime_close runtime;
        before = []
        && after = [ Some "first-batch-log"; Some "second-batch-log" ]);
    pin "configured_flush_interval_persists_buffered_logs" (fun () ->
        let home = temp_home "interval-flush" in
        let _config, runtime = runtime_of home in
        let layer =
          LogRt.log_layer_new runtime
            { LogRt.sink_queue_capacity = 8;
              LogRt.sink_batch_size = 128;
              LogRt.sink_flush_interval_ms = 10 }
        in
        Unix.sleepf 0.02;
        LogRt.log_layer_on_event layer
          (event "INFO" "codex_state::log_db::tests" "interval-log");
        LogRt.log_layer_tick layer;
        let messages = query_messages runtime in
        LogRt.runtime_close runtime;
        messages = [ Some "interval-log" ]);
    pin "event_queue_drops_new_entries_when_full" (fun () ->
        let home = temp_home "queue-full" in
        let _config, runtime = runtime_of home in
        let layer =
          LogRt.log_layer_raw runtime
            { LogRt.sink_queue_capacity = 1;
              LogRt.sink_batch_size = 512;
              LogRt.sink_flush_interval_ms = 10000 }
        in
        ignore (LogRt.try_send_entry layer (test_entry "first-queued-log"));
        ignore (LogRt.try_send_entry layer (test_entry "dropped-log"));
        let first =
          match LogRt.recv_command layer with
          | Some (LogRt.Command_entry entry) -> entry.Db.log_message
          | _ -> None
        in
        let empty = LogRt.recv_command layer = None in
        LogRt.runtime_close runtime;
        first = Some "first-queued-log" && empty);
    pin "flush_waits_for_queue_capacity_and_receiver_processing"
      (fun () ->
        let home = temp_home "flush-waits" in
        let _config, runtime = runtime_of home in
        let layer =
          LogRt.log_layer_raw runtime
            { LogRt.sink_queue_capacity = 1;
              LogRt.sink_batch_size = 512;
              LogRt.sink_flush_interval_ms = 10000 }
        in
        ignore
          (LogRt.try_send_entry layer (test_entry "queued-before-flush"));
        let flush_finished = LogRt.log_layer_flush layer in
        let first =
          match LogRt.recv_command layer with
          | Some (LogRt.Command_entry entry) -> entry.Db.log_message
          | _ -> None
        in
        let completed =
          match LogRt.recv_command layer with
          | Some (LogRt.Command_flush replied) ->
              let before = !replied in
              LogRt.complete_flush (LogRt.Command_flush replied);
              (not before) && !replied
          | _ -> false
        in
        LogRt.runtime_close runtime;
        (not flush_finished) && first = Some "queued-before-flush"
        && completed);
  ]

(* ---- log_write_telemetry_tests.rs (3) ---- *)

let telemetry_capture () =
  let events = ref [] in
  let record name value tags = events := (name, value, tags) :: !events in
  let telemetry : Telemetry.db_telemetry =
    { Telemetry.counter = record;
      Telemetry.histogram = record;
      Telemetry.record_duration =
        (fun name duration tags ->
          record name (Int64.of_float (duration *. 1000.0)) tags) }
  in
  (telemetry, events)

let telemetry_entry message feedback : Db.log_entry =
  { Db.log_ts = 1L;
    Db.log_ts_nanos = 2L;
    Db.log_level = "INFO";
    Db.log_target = "t";
    Db.log_message = Some message;
    Db.log_feedback_log_body = feedback;
    Db.log_thread_id = None;
    Db.log_process_uuid = None;
    Db.log_module_path = Some "m";
    Db.log_file = Some "f";
    Db.log_line = None }

let expected_events metrics tags =
  List.map (fun (name, value) -> (name, value, tags)) metrics

let checks_telemetry =
  [
    pin "records_successful_log_write_duration_batch_size_and_largest_entry"
      (fun () ->
        let telemetry, events = telemetry_capture () in
        let entries =
          [ telemetry_entry "abc" None;
            telemetry_entry "ignored" (Some "longer") ]
        in
        Telemetry.record_log_write (Some telemetry) 0.017
          (List.map Db.log_entry_estimated_bytes entries) (Ok ());
        List.rev !events
        = expected_events
            [ (Telemetry.log_write_metric, 1L);
              (Telemetry.log_write_duration_metric, 17L);
              (Telemetry.log_write_bytes_metric, 23L);
              (Telemetry.log_write_entries_metric, 2L);
              (Telemetry.log_write_max_entry_bytes_metric, 13L) ]
            [ ("status", "success"); ("error", "none") ]);
    pin "records_failed_log_write_with_bounded_sqlite_error" (fun () ->
        let telemetry, events = telemetry_capture () in
        let entries = [ telemetry_entry "abc" None ] in
        Telemetry.record_log_write (Some telemetry) 0.035
          (List.map Db.log_entry_estimated_bytes entries)
          (Error [ Telemetry.Cause_sqlx_pool_timed_out ]);
        List.rev !events
        = expected_events
            [ (Telemetry.log_write_metric, 1L);
              (Telemetry.log_write_duration_metric, 35L);
              (Telemetry.log_write_bytes_metric, 10L);
              (Telemetry.log_write_entries_metric, 1L);
              (Telemetry.log_write_max_entry_bytes_metric, 10L) ]
            [ ("status", "failed"); ("error", "pool_timeout") ]);
    pin "records_queue_drop_reason" (fun () ->
        let telemetry, events = telemetry_capture () in
        Telemetry.record_log_queue_drop ~reason:"full" (Some telemetry);
        List.rev !events
        = expected_events
            [ (Telemetry.log_queue_dropped_metric, 1L) ]
            [ ("reason", "full") ]);
  ]

(* ---- log_db_filter_tests.rs (1) + log_db_failure_tests.rs (1) ---- *)

let checks_filter_failure =
  [
    pin "sqlite_sink_filters_noisy_targets_without_dropping_useful_diagnostics"
      (fun () ->
        let home = temp_home "sink-filter" in
        let _config, runtime = runtime_of home in
        let layer =
          LogRt.log_layer_new runtime LogRt.log_sink_config_default
        in
        List.iter
          (fun (level, target, message) ->
            LogRt.log_layer_on_event layer (event level target message))
          [ ("TRACE", "opentelemetry_sdk", "dropped-trace");
            ("DEBUG", "opentelemetry_sdk", "dropped-debug");
            ("INFO", "opentelemetry_sdk", "retained-info");
            ("WARN", "sqlx::query", "dropped-slow-query-warning");
            ("WARN", "sqlx::pool::acquire", "dropped-slow-acquire-warning");
            ("WARN", "sqlx::other", "dropped-sqlx-warning");
            ("INFO", "sqlx_application", "retained-unrelated-target");
            ("DEBUG", "opentelemetry-otlp", "dropped-otlp-export");
            ("ERROR", "opentelemetry-http", "dropped-http-export");
            ("TRACE", "h2::proto::streams", "dropped-http2-trace");
            ("DEBUG", "tonic::transport::channel",
             "dropped-grpc-transport-debug");
            ("DEBUG", "tower::buffer::worker", "dropped-grpc-buffer-debug");
            ("WARN", "h2::proto::ping_pong",
             "recv PING ack that we never sent: \"synthetic-ack\"");
            ("WARN", "h2::proto::ping_pong",
             "retained-http2-ping-warning");
            ("WARN", "h2::proto::streams", "retained-http2-warning");
            ("DEBUG", "rmcp::transport", "dropped-rmcp-debug");
            ("INFO", "rmcp::transport", "retained-rmcp-info");
            ("TRACE", "tokio_graceful::guard", "dropped-guard-trace");
            ("DEBUG", "tokio_graceful::guard", "retained-guard-debug");
            ("TRACE", "tokio_graceful::trigger", "dropped-trigger-trace");
            ("DEBUG", "tokio_graceful::trigger",
             "retained-trigger-debug");
            ("TRACE", "tokio_graceful::shutdown",
             "retained-shutdown-trace");
            ("DEBUG", "codex_rmcp_client::oauth",
             "dropped-codex-rmcp-client-debug");
            ("INFO", "codex_rmcp_client::oauth",
             "retained-codex-rmcp-client-info");
            ("TRACE", "codex_http_client::transport",
             "dropped-request-body");
            ("DEBUG", "codex_http_client::transport",
             "retained-request-diagnostic");
            ("TRACE", "codex_api::sse", "dropped-sse-parent");
            ("TRACE", "codex_api::sse::responses", "dropped-sse-payload");
            ("DEBUG", "codex_api::sse::responses",
             "retained-sse-diagnostic");
            ("TRACE", "codex_state", "retained-trace");
            ("TRACE", "codex_tui::streaming::controller",
             "dropped-controller-trace");
            ("DEBUG", "codex_tui::streaming::controller",
             "retained-controller-debug");
            ("TRACE", "codex_tui::streaming::table_holdback",
             "dropped-table-holdback-trace");
            ("DEBUG", "codex_tui::streaming::table_holdback",
             "retained-table-holdback-debug");
            ("TRACE", "codex_tui::streaming::commit_tick",
             "retained-commit-tick-trace");
            ("TRACE", "codex_api::responses_websocket_timing",
             "dropped-websocket-timing") ];
        ignore (LogRt.log_layer_flush layer);
        let logs =
          List.map
            (fun (row : Db.log_row) ->
              (row.Db.row_level, row.Db.row_target, row.Db.row_message))
            (must (LogRt.runtime_query_logs runtime Db.log_query_default))
        in
        LogRt.runtime_close runtime;
        logs
        = [ ("INFO", "opentelemetry_sdk", Some "retained-info");
            ("INFO", "sqlx_application",
             Some "retained-unrelated-target");
            ("WARN", "h2::proto::ping_pong",
             Some "retained-http2-ping-warning");
            ("WARN", "h2::proto::streams", Some "retained-http2-warning");
            ("INFO", "rmcp::transport", Some "retained-rmcp-info");
            ("DEBUG", "tokio_graceful::guard",
             Some "retained-guard-debug");
            ("DEBUG", "tokio_graceful::trigger",
             Some "retained-trigger-debug");
            ("TRACE", "tokio_graceful::shutdown",
             Some "retained-shutdown-trace");
            ("INFO", "codex_rmcp_client::oauth",
             Some "retained-codex-rmcp-client-info");
            ("DEBUG", "codex_http_client::transport",
             Some "retained-request-diagnostic");
            ("DEBUG", "codex_api::sse::responses",
             Some "retained-sse-diagnostic");
            ("TRACE", "codex_state", Some "retained-trace");
            ("DEBUG", "codex_tui::streaming::controller",
             Some "retained-controller-debug");
            ("DEBUG", "codex_tui::streaming::table_holdback",
             Some "retained-table-holdback-debug");
            ("TRACE", "codex_tui::streaming::commit_tick",
             Some "retained-commit-tick-trace") ]);
    pin "failed_batch_is_reported_once_and_later_writes_recover" (fun () ->
        let home = temp_home "log-failure" in
        let config, runtime = runtime_of home in
        let pool =
          must
            (Sqlite.open_read_write_pool config
               (Sqlite.config_logs_db_path config))
        in
        exec pool
          "CREATE TRIGGER fail_log_insert BEFORE INSERT ON logs BEGIN \
           SELECT RAISE(ABORT, 'synthetic-secret'); END;";
        let diagnostics = ref "" in
        let layer =
          LogRt.log_layer_with_reporter
            (LogRt.log_layer_new runtime LogRt.log_sink_config_default)
            (fun text -> diagnostics := !diagnostics ^ text)
        in
        let initially_ok = not (LogRt.log_layer_has_write_failure layer) in
        LogRt.log_layer_on_event layer
          (event "INFO" "codex_state::log_db::tests"
             "sensitive log body");
        ignore (LogRt.log_layer_flush layer);
        let failed = LogRt.log_layer_has_write_failure layer in
        let diagnostic = !diagnostics in
        let diagnostic_ok =
          contains diagnostic
            " ERROR failed to flush logs to SQLite \
             error=\"constraint\" entries=1\n"
          && not (contains diagnostic "synthetic-secret")
          && not (contains diagnostic "sensitive log body")
        in
        ignore (LogRt.log_layer_flush layer);
        let reported_once = !diagnostics = diagnostic in
        exec pool "DROP TRIGGER fail_log_insert;";
        LogRt.log_layer_on_event layer
          (event "INFO" "codex_state::log_db::tests" "recovered log");
        ignore (LogRt.log_layer_flush layer);
        let still_reported_once = !diagnostics = diagnostic in
        let still_failed = LogRt.log_layer_has_write_failure layer in
        let messages = query_messages runtime in
        Sqlite.pool_close pool;
        LogRt.runtime_close runtime;
        initially_ok && failed && diagnostic_ok && reported_once
        && still_reported_once && still_failed
        && messages = [ Some "recovered log" ]);
  ]

(* ---- runtime/reclamation_tests.rs (2) ---- *)

let reclaim_fixture pool extra_columns =
  exec pool
    (Printf.sprintf
       "WITH RECURSIVE n(i) AS (VALUES(1) UNION ALL SELECT i+1 FROM n \
        WHERE i < 4096) INSERT INTO logs (ts, ts_nanos, level, target, \
        feedback_log_body%s) SELECT unixepoch(), 0, 'INFO', 'fixture', \
        printf('%%032768d', i)%s FROM n;"
       extra_columns
       (if extra_columns = "" then ""
        else ", 'thread-' || i, 'process-' || (i % 17)"));
  exec pool "DELETE FROM logs WHERE id % 4 != 0;";
  exec pool "PRAGMA wal_checkpoint(TRUNCATE);"

let rows_digest pool =
  rows pool
    "SELECT count(*), sum(id), sum(length(feedback_log_body)) FROM logs;"

let checks_reclamation =
  [
    pin "reclaims_current_and_legacy_logs_with_independent_directory_locks"
      (fun () ->
        let directory = temp_home "reclaim-locks" in
        let legacy = Sqlite.config_new_for_testing directory in
        let config =
          Sqlite.config_with_local_logs_home (Sqlite.config_clone legacy)
            (Filename.concat directory "log")
        in
        let fixtures =
          List.map
            (fun cfg ->
              let pool =
                must
                  (Sqlite.open_logs_db cfg
                     (Sqlite.runtime_migrator Db.Db_logs) None)
              in
              reclaim_fixture pool "";
              let size =
                (Unix.stat (Sqlite.config_logs_db_path cfg)).Unix.st_size
              in
              (cfg, pool, size))
            [ config; legacy ]
        in
        let expected = rows_digest (match fixtures with
          | (_, pool, _) :: _ -> pool
          | [] -> failwith "fixture")
        in
        let worker = LogRt.reclamation_worker_spawn config in
        let legacy_owner =
          match must (LogRt.try_ownership directory) with
          | Some fd -> fd
          | None -> failwith "legacy ownership"
        in
        let rec visit_until cfg size attempts =
          if
            must (Sqlite.config_logs_are_on_nfs cfg)
            || (Unix.stat (Sqlite.config_logs_db_path cfg)).Unix.st_size
               < size
          then true
          else if attempts = 0 then false
          else begin
            LogRt.reclamation_worker_make_all_due worker;
            ignore (LogRt.reclamation_worker_visit worker);
            visit_until cfg size (attempts - 1)
          end
        in
        let current_reclaimed =
          match fixtures with
          | (cfg, _, size) :: _ -> visit_until cfg size 100
          | [] -> false
        in
        let legacy_untouched =
          match fixtures with
          | _ :: (cfg, _, size) :: _ ->
              (Unix.stat (Sqlite.config_logs_db_path cfg)).Unix.st_size
              = size
          | _ -> false
        in
        LogRt.unlock_ownership directory legacy_owner;
        let legacy_reclaimed =
          match fixtures with
          | _ :: (cfg, _, size) :: _ -> visit_until cfg size 100
          | _ -> false
        in
        let rows_ok =
          List.for_all
            (fun (_, pool, _) -> rows_digest pool = expected)
            fixtures
        in
        List.iter (fun (_, pool, _) -> Sqlite.pool_close pool) fixtures;
        LogRt.reclamation_worker_close worker;
        current_reclaimed && legacy_untouched && legacy_reclaimed
        && rows_ok);
    pin "interrupted_reclamation_releases_writer_and_resumes_without_data_loss"
      (fun () ->
        let home = temp_home "reclaim-interrupted" in
        let config = Sqlite.config_new_for_testing home in
        let pool =
          must
            (Sqlite.open_logs_db config
               (Sqlite.runtime_migrator Db.Db_logs) None)
        in
        reclaim_fixture pool ", thread_id, process_uuid";
        let expected = rows_digest pool in
        let free_before =
          int_of_string (scalar pool "PRAGMA freelist_count;")
        in
        let shutdown = ref false in
        let interrupted =
          must
            (LogRt.reclaim_path config (Sqlite.config_logs_db_path config)
               ~budget_pages:Db.reclamation_pass_pages
               ~deadline:(Unix.gettimeofday () +. 30.0) ~shutdown
               ~on_commit:(fun () -> shutdown := true) ())
        in
        let free_after =
          int_of_string (scalar pool "PRAGMA freelist_count;")
        in
        let rows_after_interrupt = rows_digest pool in
        let writer = Sqlite.held_open ~busy_timeout_ms:0 pool in
        must (Sqlite.held_begin_immediate writer);
        let first_id =
          scalar pool "SELECT min(id) FROM logs;"
        in
        ignore
          (must
             (Sqlite.held_exec writer
                (Printf.sprintf
                   "UPDATE logs SET feedback_log_body = %s WHERE id = %s;"
                   (Db.sql_text "foreground write after interruption")
                   first_id)));
        must (Sqlite.held_commit writer);
        Sqlite.held_close writer;
        exec pool "PRAGMA wal_checkpoint(TRUNCATE);";
        let bytes_before =
          (Unix.stat (Sqlite.config_logs_db_path config)).Unix.st_size
        in
        let free_before_retry =
          int_of_string (scalar pool "PRAGMA freelist_count;")
        in
        let resumed =
          must
            (LogRt.reclaim_path config (Sqlite.config_logs_db_path config)
               ~budget_pages:Db.reclamation_batch_pages
               ~deadline:(Unix.gettimeofday () +. 30.0)
               ~shutdown:(ref false) ())
        in
        let free_after_retry =
          int_of_string (scalar pool "PRAGMA freelist_count;")
        in
        let bytes_after =
          (Unix.stat (Sqlite.config_logs_db_path config)).Unix.st_size
        in
        let is_nfs = must (Sqlite.config_is_nfs config) in
        let integrity = rows pool "PRAGMA integrity_check;" in
        let rows_final =
          rows pool
            "SELECT count(*), sum(id) FROM logs;"
        in
        Sqlite.pool_close pool;
        !shutdown
        && interrupted.Db.reclaim_pages <= Db.reclamation_batch_pages
        && free_before - free_after >= 0
        && free_before - free_after <= Db.reclamation_batch_pages
        && rows_after_interrupt = expected
        && free_before_retry - free_after_retry = resumed.Db.reclaim_pages
        && (if is_nfs then
              resumed.Db.reclaim_pages = 0 && bytes_after = bytes_before
            else resumed.Db.reclaim_pages > 0 && bytes_after < bytes_before)
        && integrity = [ [ Some "ok" ] ]
        && (match (expected, rows_final) with
            | [ [ count; sum; _ ] ], [ [ count'; sum' ] ] ->
                count = count' && sum = sum'
            | _ -> false));
  ]

(* ---- runtime.rs (2) ---- *)

let checks_runtime =
  [
    pin "sqlite_integrity_check_can_be_interrupted_and_retried" (fun () ->
        let home = temp_home "integrity" in
        let config = Sqlite.config_new_for_testing home in
        let path = Sqlite.config_state_db_path config in
        let pool = must (Sqlite.open_read_write_pool config path) in
        exec pool
          "CREATE TABLE sample (id INTEGER PRIMARY KEY, value INTEGER, \
           other INTEGER);";
        exec pool "CREATE UNIQUE INDEX sample_value ON sample(value);";
        exec pool
          "WITH RECURSIVE rows(id) AS (SELECT 1 UNION ALL SELECT id + 1 \
           FROM rows WHERE id < 2048) INSERT INTO sample SELECT id, id, \
           CASE WHEN id = 1 THEN 0 ELSE id END FROM rows;";
        Sqlite.pool_close pool;
        let timed_out =
          must
            (Sqlite.sqlite_integrity_check config path
               ~deadline:(Some (Unix.gettimeofday ())))
          = Sqlite.Integrity_timed_out []
        in
        let complete =
          must (Sqlite.sqlite_integrity_check config path ~deadline:None)
          = Sqlite.Integrity_complete [ "ok" ]
        in
        let pool = must (Sqlite.open_read_write_pool config path) in
        let held = Sqlite.held_open pool in
        ignore
          (must
             (Sqlite.held_exec held
                "PRAGMA journal_mode=DELETE; BEGIN EXCLUSIVE;"));
        let started = Unix.gettimeofday () in
        let lock_result =
          Sqlite.sqlite_integrity_check config path
            ~deadline:(Some (started +. 0.05))
        in
        let elapsed = Unix.gettimeofday () -. started in
        must (Sqlite.held_rollback held);
        let lock_timed_out =
          must lock_result = Sqlite.Integrity_timed_out []
          && elapsed < 1.0
        in
        ignore
          (must
             (Sqlite.held_exec held
                ".dbconfig defensive off\n           PRAGMA writable_schema=ON;\n\
                 UPDATE sqlite_schema SET sql='CREATE UNIQUE INDEX \
                 sample_value ON sample(other)' WHERE \
                 name='sample_value';\n\
                 PRAGMA writable_schema=OFF;"));
        Sqlite.held_close held;
        Sqlite.pool_close pool;
        let retained =
          must
            (Sqlite.sqlite_integrity_check config path
               ~deadline:(Some (Unix.gettimeofday ())))
          = Sqlite.Integrity_timed_out
              [ "row 1 missing from index sample_value" ]
        in
        timed_out && complete && lock_timed_out && retained);
    pin "init_records_successful_sqlite_init_phases_to_explicit_telemetry"
      (fun () ->
        let home = temp_home "init-phases" in
        let events = ref [] in
        let telemetry : Telemetry.db_telemetry =
          { Telemetry.counter =
              (fun name _ tags -> events := (name, tags) :: !events);
            Telemetry.histogram = (fun _ _ _ -> ());
            Telemetry.record_duration = (fun _ _ _ -> ()) }
        in
        let runtime =
          must
            (LogRt.init_runtime (Sqlite.config_new_for_testing home)
               "test-provider" (Some telemetry))
        in
        let phases =
          List.fold_left
            (fun acc (name, tags) ->
              if
                name = Telemetry.db_init_metric
                && List.assoc_opt "status" tags = Some "success"
              then
                match List.assoc_opt "phase" tags with
                | Some phase when not (List.mem phase acc) -> phase :: acc
                | _ -> acc
              else acc)
            [] !events
          |> List.sort String.compare
        in
        LogRt.runtime_close runtime;
        phases
        = List.sort String.compare
            [ "open_state"; "migrate_state"; "open_logs"; "migrate_logs";
              "open_goals"; "migrate_goals"; "open_memories";
              "migrate_memories"; "open_queue"; "migrate_queue";
              "ensure_backfill_state"; "post_init_query" ]);
  ]

let checks =
  checks_maintenance @ checks_log_db @ checks_telemetry
  @ checks_filter_failure @ checks_reclamation @ checks_runtime

let check_count = List.length checks
