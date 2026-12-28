(* Shallow-pin deepening round 26 (2026-12-25), protocol line:
   executable semantic 1:1 pins for sqlite/validation_tests.rs
   (8), sqlite/rollout_images_tests.rs (8), sqlite/retry_tests.rs
   (4), sqlite/private_tests.rs (2) and sqlite/nfs_tests.rs (2),
   against Codex_state_sqlite_runtime /
   Codex_state_log_reclamation_runtime over real SQLite files.
   Modelled deltas: concurrent/cancelled quick checks are the
   begin/finish split (attempt recorded before validation),
   queue-retry competing writers release from the
   after-failed-attempt hook (upstream after_release), macOS
   ACLs are the in-process registry (entries follow file
   identity across the backup rename), and the Windows junction
   is a symlink alias whose removal the guarded resolved path
   survives. ococ overlap registered only; nothing reused. *)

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
      (Printf.sprintf "occx-proto26-vi-%s-%d-%d" label (Unix.getpid ())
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
let is_error = function Error _ -> true | Ok _ -> false
let contains = Sqlite.contains

let error_contains result needle =
  match result with Error e -> contains e needle | Ok _ -> false

let rows pool sql = must (Sqlite.pool_query_rows pool sql)
let exec pool sql = ignore (must (Sqlite.pool_exec pool sql))

let scalar pool sql =
  match Sqlite.pool_scalar pool sql with
  | Ok (Some value) -> value
  | Ok None -> failwith ("no row: " ^ sql)
  | Error e -> failwith e

let read_file path =
  let ic = open_in_bin path in
  let text = really_input_string ic (in_channel_length ic) in
  close_in ic;
  text

let write_file path text =
  let oc = open_out_bin path in
  output_string oc text;
  close_out oc

let corruption_telemetry () =
  let events = ref [] in
  let telemetry : Telemetry.db_telemetry =
    { Telemetry.counter =
        (fun name inc tags ->
          if name = Telemetry.db_corruption_metric then
            events := (inc, tags) :: !events);
      Telemetry.histogram = (fun _ _ _ -> ());
      Telemetry.record_duration = (fun _ _ _ -> ()) }
  in
  (telemetry, events)

let make_corrupt_fixture fixture =
  ignore
    (must
       (Db.exec_sql_raw fixture
          "CREATE TABLE sample (value INTEGER);\n\
           INSERT INTO sample VALUES (NULL);\n\
           .dbconfig defensive off\n           PRAGMA writable_schema=ON;\n\
           UPDATE sqlite_schema SET sql='CREATE TABLE sample(value \
           INTEGER NOT NULL)' WHERE name='sample';\n\
           PRAGMA writable_schema=OFF;\n"))

let backup_entries home =
  let dir = Filename.concat home "db-backups" in
  if Sys.file_exists dir then Array.to_list (Sys.readdir dir) else []

(* ---- sqlite/validation_tests.rs (8) ---- *)

let checks_validation =
  [
    pin "runtime_opens_recover_or_report_corruption_by_database_policy"
      (fun () ->
        let root = temp_home "corruption-policy" in
        List.for_all
          (fun (spec : Db.runtime_db_spec) ->
            let home =
              Filename.concat root
                (String.map
                   (fun c -> if c = ' ' then '-' else c)
                   spec.Db.rds_label)
            in
            ignore (Sqlite.mkdir_p_mode 0o755 home);
            let config = Sqlite.config_new_for_testing home in
            let path = Sqlite.spec_path config spec in
            let fixture = path ^ ".fixture" in
            make_corrupt_fixture fixture;
            Sys.rename fixture path;
            let telemetry, events = corruption_telemetry () in
            let opened_ok =
              if spec.Db.rds_kind = Db.Db_thread_history then
                List.for_all
                  (fun _ ->
                    let pool =
                      must
                        (Sqlite.open_thread_history_db config
                           (Sqlite.runtime_migrator Db.Db_thread_history)
                           (Some telemetry))
                    in
                    let count =
                      scalar pool "SELECT count(*) FROM thread_turns;"
                    in
                    let check =
                      must
                        (Sqlite.quick_check_pool pool
                           ~deadline:(Unix.gettimeofday () +. 5.0))
                    in
                    Sqlite.pool_close pool;
                    count = "0" && check = Db.Quick_complete)
                  [ 1; 2 ]
                && List.rev !events
                   = [ (1L, [ ("db", "thread_history") ]) ]
              else
                List.for_all
                  (fun _ ->
                    let runtime =
                      must
                        (LogRt.init_runtime (Sqlite.config_clone config)
                           "openai" None)
                    in
                    LogRt.runtime_close runtime;
                    true)
                  [ 1; 2 ]
            in
            let backups = backup_entries home in
            let backup_ok =
              match backups with
              | [ backup ] ->
                  let backup_path =
                    Filename.concat (Filename.concat home "db-backups")
                      (Filename.concat backup (Filename.basename path))
                  in
                  let pool =
                    must
                      (Sqlite.open_read_only_pool config backup_path None)
                  in
                  let quick = scalar pool "PRAGMA quick_check(1);" in
                  let tables =
                    rows pool
                      "SELECT name FROM sqlite_schema WHERE type = \
                       'table';"
                  in
                  Sqlite.pool_close pool;
                  quick = "NULL value in sample.value"
                  && tables = [ [ Some "sample" ] ]
              | _ -> false
            in
            opened_ok && backup_ok)
          Db.runtime_db_specs);
    pin "quick_check_failure_is_recovered_before_runtime_init_returns"
      (fun () ->
        let home = temp_home "quick-recovery" in
        let telemetry, events = corruption_telemetry () in
        let config = Sqlite.config_new_for_testing home in
        let runtime =
          must (LogRt.init_runtime config "openai" (Some telemetry))
        in
        LogRt.runtime_close runtime;
        let state_pool =
          must
            (Sqlite.open_read_write_pool config
               (Sqlite.config_state_db_path config))
        in
        exec state_pool
          "CREATE TABLE preserved (value); INSERT INTO preserved VALUES \
           ('keep me');";
        Sqlite.pool_close state_pool;
        let logs_path = Sqlite.config_logs_db_path config in
        let logs_pool =
          must
            (Sqlite.open_logs_db config
               (Sqlite.runtime_migrator Db.Db_logs) None)
        in
        Sqlite.pool_close logs_pool;
        let fixture = logs_path ^ ".fixture" in
        make_corrupt_fixture fixture;
        Sys.remove logs_path;
        Sys.rename fixture logs_path;
        List.iter
          (fun _ ->
            let runtime =
              must (LogRt.init_runtime config "openai" (Some telemetry))
            in
            LogRt.runtime_close runtime)
          [ 1; 2 ];
        let events_ok =
          List.rev !events = [ (1L, [ ("db", "logs") ]) ]
        in
        let backup_ok =
          match backup_entries home with
          | [ backup ] ->
              let backup_path =
                Filename.concat (Filename.concat home "db-backups")
                  (Filename.concat backup (Filename.basename logs_path))
              in
              let pool =
                must (Sqlite.open_read_only_pool config backup_path None)
              in
              let values = rows pool "SELECT value FROM sample;" in
              Sqlite.pool_close pool;
              values = [ [ None ] ]
          | _ -> false
        in
        let pool =
          must
            (Sqlite.open_read_write_pool config
               (Sqlite.config_state_db_path config))
        in
        let preserved = rows pool "SELECT value FROM preserved;" in
        Sqlite.pool_close pool;
        events_ok && backup_ok && preserved = [ [ Some "keep me" ] ]);
    pin "repeated_pool_opens_share_completed_and_incomplete_attempts"
      (fun () ->
        List.for_all
          (fun budget_ms ->
            let home = temp_home "repeated-attempts" in
            let config = Sqlite.config_new_for_testing home in
            let fixture = Filename.concat home "fixture.sqlite" in
            ignore
              (must
                 (Db.exec_sql_raw fixture
                    "CREATE TABLE sample (value INTEGER);\n\
                     WITH RECURSIVE rows(id) AS (SELECT 1 UNION ALL \
                     SELECT id + 1 FROM rows WHERE id < 2048) INSERT INTO \
                     sample SELECT id FROM rows;\n"));
            let path = Sqlite.config_logs_db_path config in
            Sys.rename fixture path;
            let pool =
              must (Sqlite.open_read_only_pool config path None)
            in
            ignore
              (must
                 (Sqlite.quick_check_once
                    (Sqlite.manager_of_config config) pool path ~budget_ms));
            Sqlite.pool_close pool;
            let migrator = Sqlite.runtime_migrator Db.Db_logs in
            let pool = must (Sqlite.open_logs_db config migrator None) in
            exec pool
              "UPDATE sample SET value=NULL WHERE value=1;\n\
               .dbconfig defensive off\n           PRAGMA writable_schema=ON;\n\
               UPDATE sqlite_schema SET sql='CREATE TABLE sample(value \
               INTEGER NOT NULL)' WHERE name='sample';\n\
               PRAGMA writable_schema=OFF;";
            Sqlite.pool_close pool;
            let first = must (Sqlite.open_logs_db config migrator None) in
            let second =
              must
                (Sqlite.open_logs_db (Sqlite.config_clone config) migrator
                   None)
            in
            let still_corrupt =
              must
                (Sqlite.quick_check_pool first
                   ~deadline:(Unix.gettimeofday () +. 5.0))
              = Db.Quick_corrupted_needs_fixed
            in
            Sqlite.pool_close first;
            Sqlite.pool_close second;
            let independent = Sqlite.config_new_for_testing home in
            let repaired =
              must (Sqlite.open_logs_db independent migrator None)
            in
            let complete =
              must
                (Sqlite.quick_check_pool repaired
                   ~deadline:(Unix.gettimeofday () +. 5.0))
              = Db.Quick_complete
            in
            let backups_exist =
              Sys.file_exists (Filename.concat home "db-backups")
            in
            Sqlite.pool_close repaired;
            still_corrupt && complete && backups_exist)
          [ 5000; 0 ]);
    pin "concurrent_first_checks_share_an_in_flight_attempt" (fun () ->
        let home = temp_home "in-flight" in
        let manager = Sqlite.quick_check_manager_new () in
        let config = Sqlite.config_new_for_testing home in
        let path = Sqlite.config_logs_db_path config in
        let pool = must (Sqlite.open_read_write_pool config path) in
        Sqlite.pool_close pool;
        let path = Unix.realpath path in
        let first = must (Sqlite.open_read_only_pool config path None) in
        let second = must (Sqlite.open_read_only_pool config path None) in
        Sqlite.pool_close second;
        let attempt =
          match must (Sqlite.quick_check_begin manager first path) with
          | Some attempt -> attempt
          | None -> failwith "first check must start"
        in
        let skipped =
          must (Sqlite.quick_check_once manager second path ~budget_ms:5000)
          = Db.Quick_skipped
        in
        let complete =
          must (Sqlite.quick_check_finish attempt ~budget_ms:5000)
          = Db.Quick_complete
        in
        Sqlite.pool_close first;
        skipped && complete);
    pin "cancelled_check_counts_as_an_attempt" (fun () ->
        let home = temp_home "cancelled-check" in
        let manager = Sqlite.quick_check_manager_new () in
        let config = Sqlite.config_new_for_testing home in
        let path = Sqlite.config_logs_db_path config in
        let pool = must (Sqlite.open_read_write_pool config path) in
        Sqlite.pool_close pool;
        let pool = must (Sqlite.open_read_only_pool config path None) in
        let started =
          match Sqlite.quick_check_begin manager pool path with
          | Ok (Some _) -> true
          | _ -> false
        in
        (* Cancelled: the attempt is abandoned without finishing. *)
        let skipped =
          must (Sqlite.quick_check_once manager pool path ~budget_ms:5000)
          = Db.Quick_skipped
        in
        Sqlite.pool_close pool;
        started && skipped);
    pin "corruption_attempts_are_cached_per_owner" (fun () ->
        let home = temp_home "corruption-owner" in
        let manager = Sqlite.quick_check_manager_new () in
        let config = Sqlite.config_new_for_testing home in
        let path = Sqlite.config_logs_db_path config in
        let pool = must (Sqlite.open_read_write_pool config path) in
        exec pool
          "CREATE TABLE sample (value INTEGER);\n\
           .dbconfig defensive off\n           PRAGMA writable_schema=ON;\n\
           UPDATE sqlite_schema SET rootpage=2147483647 WHERE name='sample';\n\
           PRAGMA writable_schema=OFF;\n\
           PRAGMA schema_version=99;";
        let first =
          must (Sqlite.quick_check_once manager pool path ~budget_ms:5000)
          = Db.Quick_corrupted_needs_fixed
        in
        let independent = Sqlite.quick_check_manager_new () in
        let second =
          must
            (Sqlite.quick_check_once independent pool path ~budget_ms:5000)
          = Db.Quick_corrupted_needs_fixed
        in
        Sqlite.pool_close pool;
        let skipped =
          must (Sqlite.quick_check_once manager pool path ~budget_ms:5000)
          = Db.Quick_skipped
        in
        first && second && skipped);
    pin "interrupted_check_leaves_connection_usable" (fun () ->
        let home = temp_home "interrupted-check" in
        let config = Sqlite.config_new_for_testing home in
        let path = Sqlite.config_logs_db_path config in
        let pool = must (Sqlite.open_read_write_pool config path) in
        exec pool
          "CREATE TABLE sample (value INTEGER);\n\
           WITH RECURSIVE rows(id) AS (SELECT 1 UNION ALL SELECT id + 1 \
           FROM rows WHERE id < 2048) INSERT INTO sample SELECT id FROM \
           rows;";
        Sqlite.pool_close pool;
        let pool =
          must (Sqlite.open_read_only_pool config path (Some 5000))
        in
        let incomplete =
          must
            (Sqlite.quick_check_pool pool ~deadline:(Unix.gettimeofday ()))
          = Db.Quick_incomplete
        in
        let sum = scalar pool "SELECT sum(value) FROM sample;" in
        let complete =
          must
            (Sqlite.quick_check_pool pool
               ~deadline:(Unix.gettimeofday () +. 5.0))
          = Db.Quick_complete
        in
        Sqlite.pool_close pool;
        let pool = must (Sqlite.open_read_write_pool config path) in
        exec pool
          "UPDATE sample SET value=NULL WHERE value=1;\n\
           .dbconfig defensive off\n           PRAGMA writable_schema=ON;\n\
           UPDATE sqlite_schema SET sql='CREATE TABLE sample(value \
           INTEGER NOT NULL)' WHERE name='sample';\n\
           PRAGMA writable_schema=OFF;";
        Sqlite.pool_close pool;
        let pool = must (Sqlite.open_read_only_pool config path None) in
        let corrupted =
          must
            (Sqlite.quick_check_pool pool ~deadline:(Unix.gettimeofday ()))
          = Db.Quick_corrupted_needs_fixed
        in
        Sqlite.pool_close pool;
        incomplete && sum = "2098176" && complete && corrupted);
    pin "locked_database_does_not_count_as_corruption" (fun () ->
        let home = temp_home "locked-check" in
        let config = Sqlite.config_new_for_testing home in
        let path = Sqlite.config_logs_db_path config in
        let writer_pool = must (Sqlite.open_read_write_pool config path) in
        let writer = Sqlite.held_open writer_pool in
        ignore (must (Sqlite.held_exec writer "PRAGMA journal_mode=DELETE;"));
        let reader_pool =
          must (Sqlite.open_read_only_pool config path (Some 50))
        in
        must (Sqlite.held_begin_exclusive writer);
        let started = Unix.gettimeofday () in
        let result =
          Sqlite.quick_check_pool reader_pool ~deadline:(started +. 0.05)
        in
        let elapsed = Unix.gettimeofday () -. started in
        must (Sqlite.held_rollback writer);
        Sqlite.held_close writer;
        Sqlite.pool_close writer_pool;
        let incomplete = must result = Db.Quick_incomplete in
        let complete =
          must
            (Sqlite.quick_check_pool reader_pool
               ~deadline:(Unix.gettimeofday () +. 5.0))
          = Db.Quick_complete
        in
        Sqlite.pool_close reader_pool;
        incomplete && elapsed < 1.0 && complete);
  ]

(* ---- sqlite/rollout_images_tests.rs (8) ---- *)

let owner session thread =
  { Sqlite.image_session_id = session; Sqlite.image_thread_id = thread }

let store_image db owner digest bytes =
  let write = must (Sqlite.image_start_write db owner) in
  must (Sqlite.image_write_store write digest bytes);
  must (Sqlite.image_write_commit write)

let checks_images =
  [
    pin "image_pool_keeps_the_guarded_path_after_junction_removal"
      (fun () ->
        let root = temp_home "junction" in
        let home = Filename.concat root "home" in
        ignore (Sqlite.mkdir_p_mode 0o755 home);
        let config = Sqlite.standalone_config home in
        let db = must (Sqlite.image_db_create home config) in
        Sqlite.image_db_close db;
        let alias = Filename.concat root "alias" in
        Unix.symlink home alias;
        let existing =
          must
            (Sqlite.private_db_open (Sqlite.image_db_path alias) false)
        in
        let writable =
          must (Sqlite.private_db_open (Sqlite.image_db_path alias) true)
        in
        Sys.remove alias;
        List.for_all
          (fun guarded ->
            let pool =
              must
                (Sqlite.private_open_pool config guarded
                   Sqlite.Private_read)
            in
            let count = scalar pool "SELECT COUNT(*) FROM images;" in
            Sqlite.pool_close pool;
            count = "0")
          [ existing; writable ]);
    pin "database_opens_reject_exposed_bytes_and_linked_journals" (fun () ->
        let home = temp_home "exposed-images" in
        let config = Sqlite.standalone_config home in
        let db = must (Sqlite.image_db_create home config) in
        Sqlite.image_db_close db;
        let path = Sqlite.image_db_path home in
        Unix.chmod path 0o644;
        let exposed_rejected = is_error (Sqlite.image_db_open_read_only home) in
        Unix.chmod path 0o600;
        let sentinel = Filename.concat home "sentinel" in
        write_file sentinel "private";
        Unix.symlink sentinel (path ^ "-journal");
        let linked_rejected =
          is_error (Sqlite.image_db_create home config)
        in
        exposed_rejected && linked_rejected
        && read_file sentinel = "private");
    pin "image_database_follows_the_rollout_home" (fun () ->
        let home = temp_home "rollout-home" in
        let sqlite_home = temp_home "sqlite-home" in
        let config = Sqlite.standalone_config sqlite_home in
        let deletion =
          must
            (Sqlite.image_db_open_for_deletion home config [ "thread-1" ])
        in
        let none_and_absent =
          deletion = None
          && not (Sys.file_exists (Sqlite.image_db_path home))
        in
        let db = must (Sqlite.image_db_create home config) in
        let auto_vacuum =
          scalar db.Sqlite.image_pool "PRAGMA auto_vacuum;"
        in
        Sqlite.image_db_close db;
        none_and_absent && auto_vacuum = "1"
        && not (Sys.file_exists (Sqlite.image_db_path sqlite_home)));
    pin "nfs_store_uses_delete_even_without_managed_migration" (fun () ->
        let home = temp_home "nfs-images" in
        let directory = Filename.concat home Sqlite.image_directory_name in
        let config =
          Sqlite.config_enable_delete_mode_on_nfs
            (Sqlite.standalone_config directory) false
        in
        must (Sqlite.config_set_is_nfs config true);
        let db = must (Sqlite.image_db_create home config) in
        let held = Sqlite.held_open db.Sqlite.image_pool in
        must (Sqlite.held_begin_immediate held);
        let journals =
          List.map
            (fun access ->
              let reopened =
                must (Sqlite.image_db_open home config access)
              in
              let journal =
                scalar reopened.Sqlite.image_pool "PRAGMA journal_mode;"
              in
              Sqlite.image_db_close reopened;
              journal)
            [ Sqlite.Private_read; Sqlite.Private_create ]
        in
        must (Sqlite.held_rollback held);
        Sqlite.held_close held;
        Sqlite.image_db_close db;
        journals = [ "delete"; "delete" ]);
    pin "nfs_store_rejects_existing_wal_without_retaining_a_backup"
      (fun () ->
        let home = temp_home "nfs-wal-images" in
        let directory = Filename.concat home Sqlite.image_directory_name in
        let local = Sqlite.standalone_config directory in
        must (Sqlite.config_set_is_nfs local false);
        let db = must (Sqlite.image_db_create home local) in
        Sqlite.image_db_close db;
        let rejected =
          List.for_all
            (fun enforced ->
              let config =
                Sqlite.config_enable_delete_mode_on_nfs
                  (Sqlite.standalone_config directory) enforced
              in
              must (Sqlite.config_set_is_nfs config true);
              List.for_all
                (fun access ->
                  error_contains
                    (Sqlite.image_db_open home config access)
                    "requires DELETE")
                [ Sqlite.Private_read; Sqlite.Private_write;
                  Sqlite.Private_create ])
            [ false; true ]
        in
        rejected
        && must (Sqlite.nfs_needs_migration (Sqlite.image_db_path home))
        && not
             (Sys.file_exists
                (Db.nfs_backup_directory (Sqlite.image_db_path home))));
    pin "cold_reader_recovers_a_hot_delete_journal" (fun () ->
        let home = temp_home "hot-journal" in
        let directory = Filename.concat home Sqlite.image_directory_name in
        let config = Sqlite.standalone_config directory in
        must (Sqlite.config_set_is_nfs config true);
        let db = must (Sqlite.image_db_create home config) in
        let owner = owner "thread-1" "thread-1" in
        let digest = Db.Blake3.hash_hex "image" in
        store_image db owner digest "image";
        let held = Sqlite.held_open db.Sqlite.image_pool in
        must (Sqlite.held_begin_immediate held);
        ignore
          (must
             (Sqlite.held_exec held
                "PRAGMA cache_size = 2;\n\
                 DELETE FROM image_owners;\n\
                 INSERT INTO images VALUES ('spill', zeroblob(1048576));"));
        let journal = Sqlite.image_db_path home ^ "-journal" in
        let saved = Filename.concat directory "saved-journal" in
        ignore (must (Sqlite.copy_file journal saved));
        must (Sqlite.held_rollback held);
        Sqlite.held_close held;
        Sqlite.image_db_close db;
        Sys.rename saved journal;
        let reader = must (Sqlite.image_db_open_read_only home) in
        let loaded = must (Sqlite.image_load reader owner digest 5L) in
        Sqlite.image_db_close reader;
        loaded = "image" && not (Sys.file_exists journal));
    pin "unrelated_threads_share_one_blob_until_its_last_owner_is_deleted"
      (fun () ->
        let home = temp_home "shared-blob" in
        let config = Sqlite.standalone_config home in
        let first = owner "thread-1" "thread-1" in
        let second = owner "thread-2" "thread-2" in
        let digest = Db.Blake3.hash_hex "shared" in
        let save owner =
          let db = must (Sqlite.image_db_create home config) in
          store_image db owner digest "shared";
          Sqlite.image_db_close db
        in
        save first;
        save second;
        save first;
        let db = must (Sqlite.image_db_open_read_only home) in
        let counts =
          rows db.Sqlite.image_pool
            "SELECT (SELECT count(*) FROM images), (SELECT count(*) FROM \
             image_owners);"
        in
        let limit_error =
          error_contains (Sqlite.image_load db first digest 5L)
            "InvalidData"
        in
        let writer = must (Sqlite.image_db_create home config) in
        exec writer.Sqlite.image_pool "UPDATE images SET bytes = X'00';";
        let digest_error =
          error_contains (Sqlite.image_load db first digest 6L)
            "InvalidData"
        in
        save first;
        let deleted_first =
          must (Sqlite.image_delete_thread_images writer [ "thread-1" ])
        in
        let first_gone =
          error_contains (Sqlite.image_load db first digest 6L) "NotFound"
        in
        let second_loads =
          must (Sqlite.image_load db second digest 6L) = "shared"
        in
        let deleted_second =
          must (Sqlite.image_delete_thread_images writer [ "thread-2" ])
        in
        let images_left =
          scalar db.Sqlite.image_pool "SELECT count(*) FROM images;"
        in
        Sqlite.image_db_close writer;
        Sqlite.image_db_close db;
        counts = [ [ Some "1"; Some "2" ] ] && limit_error && digest_error
        && deleted_first && first_gone && second_loads && deleted_second
        && images_left = "0");
    pin "feedback_database_replays_on_nfs_without_migration" (fun () ->
        let home = temp_home "feedback-images" in
        let owner = owner "session-1" "thread-1" in
        let digest = Db.Blake3.hash_hex "shared" in
        let feedback = Sqlite.feedback_images_new () in
        feedback.Sqlite.feedback_bytes <- [ (digest, "shared") ];
        feedback.Sqlite.feedback_owners <- [ (owner, [ digest ]) ];
        let attachment =
          match
            must
              (Sqlite.feedback_images_into_database feedback max_int)
          with
          | Some bytes -> bytes
          | None -> failwith "image attachment"
        in
        let path = Sqlite.image_db_path home in
        ignore (must (Sqlite.private_db_open path true));
        write_file path attachment;
        let config =
          Sqlite.standalone_config
            (Filename.concat home Sqlite.image_directory_name)
        in
        must (Sqlite.config_set_is_nfs config true);
        let db =
          must (Sqlite.image_db_open home config Sqlite.Private_read)
        in
        let loaded = must (Sqlite.image_load db owner digest 6L) in
        Sqlite.image_db_close db;
        loaded = "shared");
  ]

(* ---- sqlite/retry_tests.rs (4) ---- *)

let queue_fixture label =
  let home = temp_home label in
  let config = Sqlite.config_new_for_testing home in
  let pool =
    must
      (Sqlite.open_db_kind config Db.Db_queue
         (Sqlite.runtime_migrator Db.Db_queue) None)
  in
  (config, pool, Sqlite.config_queue_db_path config)

let competing_writer pool =
  let held = Sqlite.held_open pool in
  must (Sqlite.held_begin_immediate held);
  held

let writer_store path held =
  let store = LogRt.queue_store_new path 0 in
  store.LogRt.store_after_failed_attempt :=
    (fun () -> ignore (Sqlite.held_rollback held));
  store

let checks_retry =
  [
    pin "retries_after_a_competing_writer_releases_its_lock" (fun () ->
        let home = temp_home "retry-logs" in
        let config = Sqlite.config_new_for_testing home in
        let pool =
          must
            (Sqlite.open_logs_db config
               (Sqlite.runtime_migrator Db.Db_logs) None)
        in
        let competing = competing_writer pool in
        let released = ref false in
        let attempt () =
          let result =
            Db.exec_sql_raw (Sqlite.config_logs_db_path config)
              (Db.pragma_sql_for ~busy_timeout_ms:0 ~synchronous:"NORMAL"
               ^ "INSERT INTO logs (ts, ts_nanos, level, target, \
                  feedback_log_body) VALUES (1, 0, 'INFO', 'retry-test', \
                  'saved once');")
          in
          (match result with
           | Error _ when not !released ->
               released := true;
               ignore (Sqlite.held_rollback competing)
           | _ -> ());
          Result.map ignore result
        in
        must (Sqlite.retry_on_busy attempt);
        let bodies =
          rows pool "SELECT feedback_log_body FROM logs ORDER BY id;"
        in
        Sqlite.held_close competing;
        Sqlite.pool_close pool;
        bodies = [ [ Some "saved once" ] ]);
    pin "queue_enqueue_survives_received_busy_without_duplicating_the_message"
      (fun () ->
        let _config, pool, path = queue_fixture "queue-enqueue" in
        let observer = LogRt.queue_store_observer path in
        let competing = competing_writer pool in
        let store = writer_store path competing in
        let payload = "{\"text\":\"save this bound value\"}" in
        let id =
          must
            (LogRt.queue_enqueue store ~thread_id:"thread-1"
               ~payload_json:payload)
        in
        let listed =
          must
            (LogRt.queue_list_page observer ~thread_id:"thread-1"
               ~offset:0 ~limit:10)
        in
        Sqlite.held_close competing;
        Sqlite.pool_close pool;
        listed = [ [ Some id; Some "thread-1"; Some payload ] ]);
    pin "queue_update_survives_received_busy_and_commits_once" (fun () ->
        let _config, pool, path = queue_fixture "queue-update" in
        let observer = LogRt.queue_store_observer path in
        let id =
          must
            (LogRt.queue_enqueue observer ~thread_id:"thread-1"
               ~payload_json:"{\"text\":\"original\"}")
        in
        let revision_before =
          match
            must
              (LogRt.queue_changes_since observer ~revision:0L
                 ~thread_ids:[ "thread-1" ])
          with
          | [ [ Some _; Some revision ] ] -> Int64.of_string revision
          | _ -> failwith "revision"
        in
        let payload = "{\"text\":\"edited bound value\"}" in
        let competing = competing_writer pool in
        let store = writer_store path competing in
        let updated =
          must
            (LogRt.queue_update store ~thread_id:"thread-1" ~item_id:id
               ~payload_json:payload)
        in
        let listed =
          must
            (LogRt.queue_list_page observer ~thread_id:"thread-1"
               ~offset:0 ~limit:10)
        in
        let changes =
          must
            (LogRt.queue_changes_since observer
               ~revision:revision_before ~thread_ids:[ "thread-1" ])
        in
        Sqlite.held_close competing;
        Sqlite.pool_close pool;
        updated = [ [ Some id; Some "thread-1"; Some payload ] ]
        && listed = updated
        && changes
           = [ [ Some "thread-1";
                 Some (Int64.to_string (Int64.add revision_before 1L)) ] ]);
    pin "queue_delete_survives_received_busy_and_preserves_other_messages"
      (fun () ->
        let _config, pool, path = queue_fixture "queue-delete" in
        let observer = LogRt.queue_store_observer path in
        let target =
          must
            (LogRt.queue_enqueue observer ~thread_id:"thread-1"
               ~payload_json:"{\"text\":\"remove\"}")
        in
        let survivor =
          must
            (LogRt.queue_enqueue observer ~thread_id:"thread-1"
               ~payload_json:"{\"text\":\"keep\"}")
        in
        let revision_before =
          match
            must
              (LogRt.queue_changes_since observer ~revision:0L
                 ~thread_ids:[ "thread-1" ])
          with
          | [ [ Some _; Some revision ] ] -> Int64.of_string revision
          | _ -> failwith "revision"
        in
        let competing = competing_writer pool in
        let store = writer_store path competing in
        let deleted =
          must
            (LogRt.queue_delete store ~thread_id:"thread-1"
               ~item_id:target)
        in
        let listed =
          must
            (LogRt.queue_list_page observer ~thread_id:"thread-1"
               ~offset:0 ~limit:10)
        in
        let changes =
          must
            (LogRt.queue_changes_since observer
               ~revision:revision_before ~thread_ids:[ "thread-1" ])
        in
        Sqlite.held_close competing;
        Sqlite.pool_close pool;
        deleted
        && listed
           = [ [ Some survivor; Some "thread-1";
                 Some "{\"text\":\"keep\"}" ] ]
        && changes
           = [ [ Some "thread-1";
                 Some (Int64.to_string (Int64.add revision_before 1L)) ] ]);
  ]

(* ---- sqlite/private_tests.rs (2) + sqlite/nfs_tests.rs (2) ---- *)

let checks_private_nfs =
  [
    pin "concurrent_creators_publish_one_private_file" (fun () ->
        let home = temp_home "private-creators" in
        let directory = Filename.concat home "private" in
        let path = Filename.concat directory "db.sqlite" in
        let first = must (Sqlite.private_db_open path true) in
        let second = must (Sqlite.private_db_open path true) in
        let first_stat = Unix.stat first.Sqlite.private_path in
        let second_stat = Unix.stat second.Sqlite.private_path in
        first_stat.Unix.st_ino = second_stat.Unix.st_ino
        && first_stat.Unix.st_perm land 0o777 = 0o600
        && Array.length (Sys.readdir directory) = 1);
    pin "acl_grants_block_creation_and_reopening" (fun () ->
        List.for_all
          (fun create ->
            let home = temp_home "private-acl" in
            let path =
              Filename.concat (Filename.concat home "private") "db.sqlite"
            in
            let target =
              if create then home
              else begin
                ignore (must (Sqlite.private_db_open path true));
                path
              end
            in
            Sqlite.set_extended_acl target [ Sqlite.Acl_allow ];
            let result = Sqlite.private_db_open path create in
            error_contains result "PermissionDenied"
            && Sys.file_exists path = not create)
          [ true; false ]);
    pin "group_changes_require_equal_group_and_other_permissions"
      (fun () ->
        Sqlite.group_access_preserved ~mode:0o640 ~source_gid:1
          ~replacement_gid:1
        && Sqlite.group_access_preserved ~mode:0o644 ~source_gid:1
             ~replacement_gid:2
        && not
             (Sqlite.group_access_preserved ~mode:0o640 ~source_gid:1
                ~replacement_gid:2)
        && not
             (Sqlite.group_access_preserved ~mode:0o604 ~source_gid:1
                ~replacement_gid:2));
    pin "managed_migration_requires_consent_for_a_restrictive_acl"
      (fun () ->
        let home = temp_home "nfs-acl" in
        let config = Sqlite.config_new_for_testing home in
        let path = Sqlite.config_logs_db_path config in
        let pool = must (Sqlite.open_read_write_pool config path) in
        exec pool "CREATE TABLE entries (id INTEGER PRIMARY KEY);";
        Sqlite.pool_close pool;
        Sqlite.set_extended_acl path [ Sqlite.Acl_deny ];
        let require_consent () =
          match Sqlite.prepare_database config path with
          | Error e -> contains e "cannot preserve extended ACLs"
          | Ok guard ->
              Sqlite.nfs_migration_release guard;
              false
        in
        let first = require_consent () in
        let staging = temp_home "nfs-acl-staging" in
        let guard = must (Sqlite.nfs_migration_lock home) in
        let outcome = must (Sqlite.nfs_migrate guard path staging) in
        Sqlite.nfs_migration_release guard;
        let backup_directory =
          match outcome with
          | Sqlite.Nfs_migrated dir -> dir
          | _ -> failwith "expected an explicit migration"
        in
        Sys.rename path (Filename.concat backup_directory "delete.sqlite");
        let second = require_consent () in
        first && second && not (Sys.file_exists path));
  ]

let checks =
  checks_validation @ checks_images @ checks_retry @ checks_private_nfs

let check_count = List.length checks
