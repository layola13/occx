(* Shallow-pin deepening round 26 (2026-12-25), protocol line:
   executable semantic 1:1 pins for the 13 sqlite_tests.rs and
   12 migrations_tests.rs Registered_semantics cases, against
   Codex_state_sqlite_runtime / Codex_state_log_reclamation_runtime
   over real SQLite files. Modelled deltas (see the runtime
   modules): async is its synchronous body, concurrent openers
   run sequentially, pool connections are acquire records over
   CLI children, the migration-lock wait is bounded by an
   explicit lock_wait_ms, and macOS/Windows surfaces are the
   ACL registry / symlink alias. Direct SQL mirrors the
   upstream tests' own sqlx setup/assertion queries. ococ
   overlap registered only: ococ has no codex state sqlite /
   migration surface; nothing reused. *)

module Db = Codex_state_db
module Sqlite = Codex_state_sqlite_runtime
module LogRt = Codex_state_log_reclamation_runtime
module M = Codex_state_migrations
module Writer_lock = Codex_rollout_writer_lock

let counter = ref 0
let created_dirs = ref []

let temp_home label =
  incr counter;
  let dir =
    Filename.concat (Filename.get_temp_dir_name ())
      (Printf.sprintf "occx-proto26-sm-%s-%d-%d" label (Unix.getpid ())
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

let contains haystack needle = Sqlite.contains haystack needle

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

let mode_of path = (Unix.stat path).Unix.st_perm land 0o777

let pinned_section_id = "01984de2-8f74-7c91-a3b2-5c5e937cf318"
let pinned_section_name = "Pinned"
let custom_section_id = "01984de2-8f74-7c91-a3b2-5c5e937cf317"

let open_pool config path = must (Sqlite.open_read_write_pool config path)

let migrate pool migrator kind = must (Sqlite.migrate_pool pool migrator kind)

let state_pool_through home version =
  let config = Sqlite.config_new_for_testing home in
  let pool = open_pool config (Sqlite.config_state_db_path config) in
  migrate pool (Sqlite.migrator_through Db.Db_state version) Db.Db_state;
  (config, pool)

let insert_thread pool id =
  exec pool
    (Printf.sprintf
       "INSERT INTO threads (id, rollout_path, created_at, updated_at, \
        created_at_ms, updated_at_ms, source, model_provider, cwd, title, \
        sandbox_policy, approval_mode) VALUES (%s, '/tmp/legacy.jsonl', \
        1700000000, 1700000000, 1700000000000, 1700000000000, 'cli', \
        'openai', '/tmp', '', 'read-only', 'on-request');"
       (Db.sql_text id))

(* ---- sqlite_tests.rs (13) ---- *)

let checks_sqlite =
  [
    pin "current_schema_opens_while_another_connection_has_writer_reservation"
      (fun () ->
        let home = temp_home "writer-reservation" in
        let config = Sqlite.config_new_for_testing home in
        must (Sqlite.config_set_is_nfs config true);
        let migrator = Sqlite.runtime_migrator Db.Db_thread_history in
        let pool =
          must (Sqlite.open_thread_history_db config migrator None)
        in
        let held = Sqlite.held_open pool in
        must (Sqlite.held_begin_immediate held);
        let reopened =
          must (Sqlite.open_thread_history_db config migrator None)
        in
        let ok = scalar reopened "PRAGMA integrity_check;" = "ok" in
        must (Sqlite.held_rollback held);
        Sqlite.held_close held;
        Sqlite.pool_close reopened;
        Sqlite.pool_close pool;
        ok);
    pin "concurrent_openers_apply_schema_migrations_once" (fun () ->
        let home = temp_home "concurrent-openers" in
        let config = Sqlite.config_new_for_testing home in
        must (Sqlite.config_set_is_nfs config true);
        let migrator = Sqlite.runtime_migrator Db.Db_thread_history in
        let expected =
          List.map
            (fun (m : M.migration) -> [ Some (string_of_int m.M.version) ])
            migrator.Sqlite.migrator_migrations
        in
        let rec go = function
          | 0 -> true
          | n ->
              let clone = Sqlite.config_clone config in
              let pool =
                must (Sqlite.open_thread_history_db clone migrator None)
              in
              let versions =
                rows pool "SELECT version FROM _sqlx_migrations ORDER BY version;"
              in
              Sqlite.pool_close pool;
              versions = expected && go (n - 1)
        in
        go 8);
    pin "configured_log_directory_is_initialized_on_use_and_retries_after_failure"
      (fun () ->
        let home = temp_home "configured-logs" in
        let logs_home = Filename.concat home "logs" in
        write_file logs_home "not a directory";
        let launch = Sqlite.config_new_for_testing home in
        must (Sqlite.config_set_is_nfs launch true);
        let fallback_logs_path = Sqlite.config_logs_db_path launch in
        let reloaded =
          Sqlite.config_with_local_logs_home
            (Sqlite.config_new_for_testing
               (Filename.concat home "other-workspace"))
            logs_home
        in
        let journal = Sqlite.config_state_db_path launch ^ "-journal" in
        let collision = Sqlite.config_with_local_logs_home reloaded journal in
        let collision_rejected =
          error_contains
            (Sqlite.config_with_state_home_from collision launch)
            "InvalidInput"
        in
        let config =
          must (Sqlite.config_with_state_home_from reloaded launch)
        in
        let home_ok = Sqlite.config_home config = home in
        must (Sqlite.config_set_logs_is_nfs config false);
        let pool = open_pool config (Sqlite.config_state_db_path config) in
        Sqlite.pool_close pool;
        let runtime = must (LogRt.init_runtime config "openai" None) in
        let backfill_ok =
          match LogRt.runtime_get_backfill_state runtime with
          | Ok _ -> true
          | Error _ -> false
        in
        let max_log_errors =
          is_error (LogRt.runtime_max_log_id runtime Db.log_query_default)
        in
        let others_exist =
          Sys.file_exists (Sqlite.config_goals_db_path config)
          && Sys.file_exists (Sqlite.config_memories_db_path config)
          && Sys.file_exists (Sqlite.config_queue_db_path config)
        in
        LogRt.runtime_close runtime;
        let fallback_absent = not (Sys.file_exists fallback_logs_path) in
        Sys.remove logs_home;
        let runtime = must (LogRt.init_runtime config "openai" None) in
        let logs_created =
          Sys.file_exists (Sqlite.config_logs_db_path config)
        in
        LogRt.runtime_close runtime;
        let fallback_still_absent =
          not (Sys.file_exists fallback_logs_path)
        in
        let modes =
          List.map
            (fun path ->
              let pool =
                must (Sqlite.open_read_only_pool config path None)
              in
              let mode = scalar pool "PRAGMA journal_mode;" in
              Sqlite.pool_close pool;
              mode)
            [ Sqlite.config_state_db_path config;
              Sqlite.config_logs_db_path config ]
        in
        collision_rejected && home_ok && backfill_ok && max_log_errors
        && others_exist && fallback_absent && logs_created
        && fallback_still_absent && modes = [ "delete"; "wal" ]);
    pin "configured_log_directory_lock_is_shared_by_reader_and_writer_config_clones"
      (fun () ->
        let home = temp_home "logs-lock" in
        let logs_home = Filename.concat home "logs" in
        ignore (Sqlite.mkdir_p_mode 0o755 logs_home);
        let initial = Sqlite.config_new_for_testing logs_home in
        let logs_path = Sqlite.config_logs_db_path initial in
        let pool = open_pool initial logs_path in
        Sqlite.pool_close pool;
        List.for_all
          (fun read_only ->
            let config =
              Sqlite.config_with_local_logs_home
                (Sqlite.config_new_for_testing home) logs_home
            in
            let clone = Sqlite.config_clone config in
            let cleanup_fd =
              Unix.openfile logs_home [ Unix.O_RDONLY ] 0
            in
            let try_exclusive () =
              Writer_lock.try_lock_file logs_home cleanup_fd
                Writer_lock.Exclusive
            in
            let initially_free =
              match try_exclusive () with
              | Ok () ->
                  Writer_lock.unlock_file logs_home cleanup_fd;
                  true
              | Error _ -> false
            in
            let pool =
              if read_only then
                must (Sqlite.open_read_only_pool config logs_path None)
              else open_pool config logs_path
            in
            let blocked_while_open = is_error (try_exclusive ()) in
            Sqlite.config_drop config;
            let blocked_after_drop = is_error (try_exclusive ()) in
            Sqlite.pool_close pool;
            Sqlite.config_drop clone;
            let freed =
              match try_exclusive () with
              | Ok () ->
                  Writer_lock.unlock_file logs_home cleanup_fd;
                  true
              | Error _ -> false
            in
            Unix.close cleanup_fd;
            initially_free && blocked_while_open && blocked_after_drop
            && freed)
          [ false; true ]);
    pin "sqlite_home_filesystem_probe_is_shared_by_clones_until_config_replacement"
      (fun () ->
        let home = temp_home "probe-shared" in
        let config = Sqlite.config_new_for_testing home in
        let clone = Sqlite.config_clone config in
        let is_nfs = must (Sqlite.config_is_nfs config) in
        Unix.rmdir home;
        let clone_reuses = must (Sqlite.config_is_nfs clone) = is_nfs in
        let fresh = Sqlite.config_new_for_testing home in
        clone_reuses
        && error_contains (Sqlite.config_is_nfs fresh) "NotFound");
    pin "failed_sqlite_home_filesystem_probe_recovers_after_home_creation"
      (fun () ->
        let home =
          Filename.concat (temp_home "probe-recover") "absent-home"
        in
        let config = Sqlite.config_new_for_testing home in
        let failed =
          error_contains (Sqlite.config_is_nfs config) "NotFound"
        in
        ignore (Sqlite.mkdir_p_mode 0o755 home);
        failed
        && (match Sqlite.config_is_nfs config with
            | Ok _ -> true
            | Error _ -> false));
    pin "open_read_write_pool_initializes_fresh_database_settings"
      (fun () ->
        let cases =
          [ (false, false, None); (false, false, Some "delete");
            (false, true, None); (false, true, Some "delete");
            (false, true, Some "wal"); (true, false, None);
            (true, false, Some "delete"); (true, true, None);
            (true, true, Some "delete") ]
        in
        List.for_all
          (fun (enforced, nfs, partial) ->
            let home = temp_home "fresh-settings" in
            let config =
              Sqlite.config_new ~sqlite_home:home
                ~enforce_delete_on_nfs:enforced
            in
            must (Sqlite.config_set_is_nfs config nfs);
            let path = Sqlite.config_logs_db_path config in
            (match partial with
             | Some journal ->
                 ignore
                   (must
                      (Db.exec_sql_raw path
                         (Printf.sprintf
                            "PRAGMA auto_vacuum=INCREMENTAL;\n\
                             PRAGMA journal_mode=%s;\n\
                             CREATE TABLE partial_init (x);\n\
                             DROP TABLE partial_init;\n"
                            (String.uppercase_ascii journal))));
                 if (Unix.stat path).Unix.st_size <= 0 then
                   failwith "partial database must be non-empty"
             | None -> ());
            let pool = open_pool config path in
            let expected =
              ( (if nfs then "delete" else "wal"),
                2,
                if nfs then 3 else 1 )
            in
            let settings =
              List.init pool.Sqlite.pool_max_connections (fun _ ->
                  must
                    (Sqlite.connection_settings
                       (must (Sqlite.pool_acquire pool))))
            in
            Sqlite.pool_close pool;
            List.for_all (fun setting -> setting = expected) settings)
          cases);
    pin "open_read_write_pool_uses_database_directory_for_filesystem_probe"
      (fun () ->
        let directory = temp_home "db-dir-probe" in
        let nfs = Db.is_nfs_path directory in
        let missing_home = Filename.concat directory "absent" in
        List.for_all
          (fun (index, cached) ->
            let config = Sqlite.config_new_for_testing missing_home in
            (match cached with
             | Some value -> must (Sqlite.config_set_is_nfs config value)
             | None -> ());
            let path =
              Filename.concat directory
                (Printf.sprintf "database-%d.sqlite" index)
            in
            let pool = open_pool config path in
            let connection = must (Sqlite.pool_acquire pool) in
            let journal, _auto_vacuum, synchronous =
              must (Sqlite.connection_settings connection)
            in
            Sqlite.pool_close pool;
            journal = (if nfs then "delete" else "wal")
            && synchronous = (if nfs then 3 else 1))
          [ (0, None); (1, Some (not nfs)) ]);
    pin "open_read_write_pool_preserves_existing_settings_under_write_lock"
      (fun () ->
        let home = temp_home "preserve-settings" in
        let config = Sqlite.config_new_for_testing home in
        must (Sqlite.config_set_is_nfs config true);
        let path = Sqlite.config_logs_db_path config in
        ignore
          (must
             (Db.exec_sql_raw path
                "PRAGMA auto_vacuum=FULL;\nPRAGMA journal_mode=WAL;\n\
                 CREATE TABLE existing (id INTEGER PRIMARY KEY);\n"));
        let existing =
          Sqlite.make_pool ~path ~max_connections:1 ~busy_timeout_ms:5000
            ~read_only:false
        in
        let held = Sqlite.held_open existing in
        must (Sqlite.held_begin_immediate held);
        let pool = open_pool config path in
        let settings =
          must
            (Sqlite.connection_settings (must (Sqlite.pool_acquire pool)))
        in
        must (Sqlite.held_rollback held);
        Sqlite.held_close held;
        Sqlite.pool_close pool;
        Sqlite.pool_close existing;
        settings = ("wal", 1, 1));
    pin "open_read_write_pool_preserves_delete_under_write_lock" (fun () ->
        let home = temp_home "preserve-delete" in
        let config =
          Sqlite.config_enable_delete_mode_on_nfs
            (Sqlite.config_new_for_testing home) true
        in
        must (Sqlite.config_set_is_nfs config true);
        let path = Sqlite.config_logs_db_path config in
        ignore
          (must
             (Db.exec_sql_raw path
                "PRAGMA journal_mode=DELETE;\n\
                 CREATE TABLE existing (id INTEGER PRIMARY KEY);\n"));
        let existing =
          Sqlite.make_pool ~path ~max_connections:1 ~busy_timeout_ms:5000
            ~read_only:false
        in
        let held = Sqlite.held_open existing in
        must (Sqlite.held_begin_immediate held);
        let pool = open_pool config path in
        let settings =
          List.init pool.Sqlite.pool_max_connections (fun _ ->
              let connection = must (Sqlite.pool_acquire pool) in
              ( connection.Sqlite.connection_journal,
                connection.Sqlite.connection_synchronous ))
        in
        must (Sqlite.held_rollback held);
        Sqlite.held_close held;
        Sqlite.pool_close existing;
        exec pool "INSERT INTO existing VALUES (42);";
        Sqlite.pool_close pool;
        let reopened = open_pool config path in
        let journal = scalar reopened "PRAGMA journal_mode;" in
        let values = rows reopened "SELECT id FROM existing;" in
        Sqlite.pool_close reopened;
        List.for_all (fun setting -> setting = ("delete", 3)) settings
        && journal = "delete" && values = [ [ Some "42" ] ]);
    pin "open_read_write_pool_preserves_empty_database_lock_error" (fun () ->
        let home = temp_home "empty-lock-error" in
        let config = Sqlite.config_new_for_testing home in
        let path = Sqlite.config_logs_db_path config in
        ignore
          (must
             (Db.exec_sql_raw path
                "PRAGMA auto_vacuum=INCREMENTAL;\n\
                 PRAGMA journal_mode=DELETE;\n\
                 CREATE TABLE partial_init (x);\n\
                 DROP TABLE partial_init;\n"));
        let existing =
          Sqlite.make_pool ~path ~max_connections:1 ~busy_timeout_ms:5000
            ~read_only:false
        in
        let held = Sqlite.held_open existing in
        must (Sqlite.held_begin_immediate held);
        let result = Sqlite.open_read_write_pool config path in
        let lock_error =
          match result with
          | Error e -> Db.sqlite_error_detail_is_lock e
          | Ok pool ->
              Sqlite.pool_close pool;
              false
        in
        must (Sqlite.held_rollback held);
        must (Sqlite.held_begin_exclusive held);
        must (Sqlite.held_rollback held);
        Sqlite.held_close held;
        Sqlite.pool_close existing;
        let pool = open_pool config path in
        exec pool "CREATE TABLE initialized (id INTEGER PRIMARY KEY);";
        let journal = scalar pool "PRAGMA journal_mode;" in
        Sqlite.pool_close pool;
        lock_error && journal = "wal");
    pin "required_nfs_migration_preserves_runtime_data_and_backups_after_restart"
      (fun () ->
        let home = temp_home "nfs-migration" in
        let original = Sqlite.config_new_for_testing home in
        let runtime = must (LogRt.init_runtime original "test-provider" None) in
        must (LogRt.runtime_checkpoint_backfill runtime "before-migration");
        let before = must (LogRt.runtime_get_backfill_state runtime) in
        LogRt.runtime_close runtime;
        let pool = must (Sqlite.open_memories_v2_db original) in
        Sqlite.pool_close pool;
        let pool =
          must
            (Sqlite.open_thread_history_db original
               (Sqlite.runtime_migrator Db.Db_thread_history) None)
        in
        Sqlite.pool_close pool;
        let state_path = Sqlite.config_state_db_path original in
        let needs = must (Sqlite.nfs_needs_migration state_path) in
        let bytes = read_file state_path in
        Unix.chmod state_path 0o060;
        let staging = temp_home "nfs-staging" in
        let guard = must (Sqlite.nfs_migration_lock home) in
        let refused = Sqlite.nfs_migrate guard state_path staging in
        Sqlite.nfs_migration_release guard;
        Unix.chmod state_path 0o600;
        let refused_unchanged =
          is_error refused && read_file state_path = bytes
        in
        let backups =
          List.filter_map
            (fun db ->
              if Sys.file_exists db.Sqlite.rdb_path then begin
                Unix.chmod db.Sqlite.rdb_path 0o644;
                Some
                  ( Db.nfs_backup_database db.Sqlite.rdb_path,
                    read_file db.Sqlite.rdb_path )
              end
              else None)
            (Sqlite.config_runtime_db_paths original)
        in
        let config =
          Sqlite.config_new ~sqlite_home:home ~enforce_delete_on_nfs:true
        in
        must (Sqlite.config_set_is_nfs config true);
        let needs_confirmation =
          must
            (Sqlite.nfs_needs_permission_confirmation
               (Sqlite.config_state_db_path config))
        in
        let migrated = must (LogRt.init_runtime config "test-provider" None) in
        let preserved =
          must (LogRt.runtime_get_backfill_state migrated) = before
        in
        must (LogRt.runtime_checkpoint_backfill migrated "after-migration");
        let after = must (LogRt.runtime_get_backfill_state migrated) in
        LogRt.runtime_close migrated;
        let migrated_done =
          not (must (Sqlite.nfs_needs_migration state_path))
        in
        let lazy_path = Sqlite.config_memories_v2_db_path config in
        Sys.rename lazy_path (Db.nfs_replacement_path lazy_path);
        let crash_needs_confirmation =
          must (Sqlite.nfs_needs_permission_confirmation lazy_path)
        in
        let crash_needs_migration =
          must (Sqlite.nfs_needs_migration lazy_path)
        in
        let restarted =
          must (LogRt.init_runtime config "test-provider" None)
        in
        let restarted_preserved =
          must (LogRt.runtime_get_backfill_state restarted) = after
        in
        LogRt.runtime_close restarted;
        let settings_ok =
          List.for_all
            (fun db ->
              let pool = open_pool config db.Sqlite.rdb_path in
              let connection = must (Sqlite.pool_acquire pool) in
              let journal, _auto_vacuum, synchronous =
                must (Sqlite.connection_settings connection)
              in
              Sqlite.pool_close pool;
              journal = "delete" && synchronous = 3
              && (if
                    List.exists
                      (fun (backup, _) ->
                        Filename.basename backup
                        = Filename.basename db.Sqlite.rdb_path)
                      backups
                  then mode_of db.Sqlite.rdb_path = 0o644
                  else true))
            (Sqlite.config_runtime_db_paths config)
        in
        let backups_ok =
          List.for_all
            (fun (path, expected) -> read_file path = expected)
            backups
        in
        needs && refused_unchanged && needs_confirmation && preserved
        && migrated_done && crash_needs_confirmation
        && crash_needs_migration && restarted_preserved && settings_ok
        && backups_ok);
    pin "required_nfs_migration_refuses_active_wal_and_retries_after_close"
      (fun () ->
        let home = temp_home "nfs-active" in
        let logs_home = Filename.concat home "local-logs" in
        let sqlite =
          Sqlite.config_with_local_logs_home
            (Sqlite.config_new_for_testing home) logs_home
        in
        let logs = open_pool sqlite (Sqlite.config_logs_db_path sqlite) in
        exec logs "CREATE TABLE existing_logs (id INTEGER PRIMARY KEY);";
        let path = Sqlite.config_state_db_path sqlite in
        let pool = open_pool sqlite path in
        exec pool "CREATE TABLE entries (id); INSERT INTO entries VALUES (42);";
        Unix.chmod path 0o600;
        let required =
          Sqlite.config_enable_delete_mode_on_nfs
            (Sqlite.config_with_local_logs_home
               (Sqlite.config_new_for_testing home) logs_home)
            true
        in
        must (Sqlite.config_set_is_nfs required true);
        must (Sqlite.config_set_logs_is_nfs required false);
        let needs = must (Sqlite.nfs_needs_migration path) in
        let refused = Sqlite.open_read_write_pool required path in
        let refused_ok =
          error_contains refused "required NFS database migration failed"
          && (match refused with
              | Error e -> not (Db.is_sqlite_corruption_error e)
              | Ok _ -> false)
        in
        Sqlite.pool_close pool;
        let guard = must (Sqlite.nfs_migration_lock home) in
        let pending =
          Sqlite.open_read_write_pool ~lock_wait_ms:200 required path
        in
        let pending_ok = error_contains pending "WouldBlock" in
        Sqlite.nfs_migration_release guard;
        let migrated = open_pool required path in
        let values = rows migrated "SELECT id FROM entries;" in
        Sqlite.pool_close migrated;
        let logs_journal = scalar logs "PRAGMA journal_mode;" in
        Sqlite.pool_close logs;
        let legacy_path =
          match Sqlite.config_legacy_logs_db_path sqlite with
          | Some path -> path
          | None -> failwith "legacy logs path"
        in
        let legacy = open_pool sqlite legacy_path in
        let cleanup_skips =
          match Sqlite.open_legacy_logs_for_cleanup required with
          | Ok None -> true
          | Ok (Some pool) ->
              Sqlite.pool_close pool;
              false
          | Error _ -> false
        in
        let legacy_journal = scalar legacy "PRAGMA journal_mode;" in
        Sqlite.pool_close legacy;
        needs && refused_ok && pending_ok && values = [ [ Some "42" ] ]
        && logs_journal = "wal" && cleanup_skips && legacy_journal = "wal");
  ]

(* ---- migrations_tests.rs (12) ---- *)

let checks_migrations =
  [
    pin "guardian_metadata_cleanup_preserves_custom_names_and_titles"
      (fun () ->
        let home = temp_home "guardian-cleanup" in
        let _config, pool = state_pool_through home 56 in
        exec pool
          "INSERT INTO threads (id, rollout_path, created_at, updated_at, \
           source, model_provider, cwd, title, name, preview, \
           sandbox_policy, approval_mode, first_user_message) VALUES \
           ('derived', '/tmp/guardian.jsonl', 1700000000, 1700000100, \
           '{\"subagent\":{\"other\":\"guardian\"}}', 'openai', '/tmp', \
           ' large guardian prompt ', NULL, 'large guardian prompt', \
           'read-only', 'on-request', 'large guardian prompt'), \
           ('empty', '/tmp/empty-guardian.jsonl', 1700000000, 1700000100, \
           '{\"subagent\":{\"other\":\"guardian\"}}', 'openai', '/tmp', \
           ' ', ' ', 'large guardian prompt', 'read-only', 'on-request', \
           'large guardian prompt'), \
           ('worker', '/tmp/worker.jsonl', 1700000000, 1700000100, \
           '{\"subagent\":{\"other\":\"worker\"}}', 'openai', '/tmp', \
           'worker title', 'worker name', 'worker preview', 'read-only', \
           'on-request', 'worker first message'), \
           ('custom-title', '/tmp/named-guardian.jsonl', 1700000000, \
           1700000100, '{\"subagent\":{\"other\":\"guardian\"}}', 'openai', \
           '/tmp', 'Named Guardian review', NULL, 'large guardian prompt', \
           'read-only', 'on-request', 'large guardian prompt'), \
           ('custom-name', '/tmp/explicitly-named-guardian.jsonl', \
           1700000000, 1700000100, \
           '{\"subagent\":{\"other\":\"guardian\"}}', 'openai', '/tmp', \
           'large guardian prompt', 'Explicit Guardian name', \
           'large guardian prompt', 'read-only', 'on-request', \
           'large guardian prompt');";
        migrate pool (Sqlite.runtime_migrator Db.Db_state) Db.Db_state;
        let actual =
          rows pool
            "SELECT id, title, name, preview, first_user_message FROM \
             threads ORDER BY id;"
        in
        Sqlite.pool_close pool;
        actual
        = [ [ Some "custom-name"; Some "Guardian review";
              Some "Explicit Guardian name"; Some "Approval review";
              Some "" ];
            [ Some "custom-title"; Some "Named Guardian review";
              Some "Named Guardian review"; Some "Approval review";
              Some "" ];
            [ Some "derived"; Some "Guardian review";
              Some "Guardian review"; Some "Approval review"; Some "" ];
            [ Some "empty"; Some "Guardian review";
              Some "Guardian review"; Some "Approval review"; Some "" ];
            [ Some "worker"; Some "worker title"; Some "worker name";
              Some "worker preview"; Some "worker first message" ] ]);
    pin "thread_section_migration_preserves_legacy_pin_compatibility"
      (fun () ->
        let home = temp_home "section-legacy-pin" in
        let _config, pool = state_pool_through home 44 in
        let first = "00000000-0000-0000-0000-000000000043" in
        let second = "00000000-0000-0000-0000-000000000044" in
        insert_thread pool first;
        exec pool
          (Printf.sprintf "UPDATE threads SET is_pinned = 1 WHERE id = %s;"
             (Db.sql_text first));
        migrate pool (Sqlite.runtime_migrator Db.Db_state) Db.Db_state;
        insert_thread pool second;
        let sections =
          rows pool
            "SELECT id, name, appearance FROM thread_sections ORDER BY id;"
        in
        let threads =
          rows pool
            "SELECT is_pinned, thread_section_id FROM threads ORDER BY id;"
        in
        exec pool
          (Printf.sprintf
             "INSERT INTO thread_sections (id, name) VALUES (%s, 'Custom \
              section');"
             (Db.sql_text custom_section_id));
        exec pool
          (Printf.sprintf
             "UPDATE threads SET thread_section_id = %s WHERE id = %s;"
             (Db.sql_text custom_section_id) (Db.sql_text first));
        exec pool
          (Printf.sprintf
             "UPDATE threads SET is_pinned = 0 WHERE id = %s;"
             (Db.sql_text first));
        let thread =
          rows pool
            (Printf.sprintf
               "SELECT is_pinned, thread_section_id FROM threads WHERE id \
                = %s;"
               (Db.sql_text first))
        in
        exec pool
          (Printf.sprintf
             "UPDATE threads SET thread_section_id = NULL WHERE id = %s;"
             (Db.sql_text first));
        let sections_after =
          rows pool "SELECT id, name FROM thread_sections ORDER BY id;"
        in
        let released =
          Sqlite.migrator_with_ignore_missing
            (Sqlite.migrator_through Db.Db_state 44) true
        in
        let released_ok =
          match Sqlite.migrate_pool pool released Db.Db_state with
          | Ok () -> true
          | Error _ -> false
        in
        Sqlite.pool_close pool;
        sections
        = [ [ Some pinned_section_id; Some pinned_section_name; None ] ]
        && threads = [ [ Some "1"; None ]; [ Some "0"; None ] ]
        && thread = [ [ Some "0"; Some custom_section_id ] ]
        && sections_after
           = [ [ Some custom_section_id; Some "Custom section" ];
               [ Some pinned_section_id; Some pinned_section_name ] ]
        && released_ok);
    pin "thread_attachment_migration_preserves_existing_data" (fun () ->
        let home = temp_home "attachment-migration" in
        let _config, pool = state_pool_through home 51 in
        exec pool
          (Printf.sprintf
             "UPDATE thread_sections SET appearance = %s WHERE id = %s;"
             (Db.sql_text "{\"icon\":\"pin\"}")
             (Db.sql_text pinned_section_id));
        let thread_id = "00000000-0000-0000-0000-000000000051" in
        exec pool
          (Printf.sprintf
             "INSERT INTO threads (id, rollout_path, created_at, \
              updated_at, source, model_provider, cwd, title, \
              sandbox_policy, approval_mode) VALUES (%s, 'rollout.jsonl', \
              1, 1, 'cli', 'openai', '/tmp', '', 'read-only', \
              'on-request');"
             (Db.sql_text thread_id));
        exec pool
          (Printf.sprintf
             "INSERT INTO thread_artifacts (id, thread_id, artifact_type, \
              identity_key, payload, created_at) VALUES ('attachment-1', \
              %s, 'pull_request', 'pr-123', '{}', 1);"
             (Db.sql_text thread_id));
        migrate pool (Sqlite.runtime_migrator Db.Db_state) Db.Db_state;
        let section =
          rows pool
            (Printf.sprintf
               "SELECT id, name, appearance FROM thread_sections WHERE id \
                = %s;"
               (Db.sql_text pinned_section_id))
        in
        let attachment =
          rows pool
            "SELECT id, thread_id, attachment_type, identity_key, \
             payload, created_at FROM thread_attachments;"
        in
        let released =
          Sqlite.migrator_with_ignore_missing
            (Sqlite.migrator_through Db.Db_state 50) true
        in
        let released_ok =
          match Sqlite.migrate_pool pool released Db.Db_state with
          | Ok () -> true
          | Error _ -> false
        in
        Sqlite.pool_close pool;
        section
        = [ [ Some pinned_section_id; Some pinned_section_name;
              Some "{\"icon\":\"pin\"}" ] ]
        && attachment
           = [ [ Some "attachment-1"; Some thread_id;
                 Some "pull_request"; Some "pr-123"; Some "{}"; Some "1" ] ]
        && released_ok);
    pin "thread_section_order_migration_backfills_stably" (fun () ->
        let home = temp_home "section-order" in
        let _config, pool = state_pool_through home 45 in
        exec pool
          (Printf.sprintf
             "INSERT INTO thread_sections (id, name) VALUES (%s, 'Custom \
              section');"
             (Db.sql_text custom_section_id));
        let older = "00000000-0000-0000-0000-000000000071" in
        let newer = "00000000-0000-0000-0000-000000000072" in
        let pinned = "00000000-0000-0000-0000-000000000073" in
        let unsectioned = "00000000-0000-0000-0000-000000000074" in
        List.iter
          (fun (id, recency, section) ->
            exec pool
              (Printf.sprintf
                 "INSERT INTO threads (id, rollout_path, created_at, \
                  updated_at, recency_at, created_at_ms, updated_at_ms, \
                  recency_at_ms, source, model_provider, cwd, title, \
                  preview, sandbox_policy, approval_mode, \
                  thread_section_id) VALUES (%s, '/tmp/legacy.jsonl', \
                  %Ld, %Ld, %Ld, %Ld, %Ld, %Ld, 'cli', 'openai', \
                  '/tmp', '', 'preview', 'read-only', 'on-request', %s);"
                 (Db.sql_text id)
                 (Int64.div recency 1000L) (Int64.div recency 1000L)
                 (Int64.div recency 1000L) recency recency recency
                 (Db.sql_text_opt section)))
          [ (older, 1_700_000_001_000L, Some custom_section_id);
            (newer, 1_700_000_002_000L, Some custom_section_id);
            (pinned, 1_700_000_003_000L, Some pinned_section_id);
            (unsectioned, 1_700_000_004_000L, None) ];
        migrate pool (Sqlite.runtime_migrator Db.Db_state) Db.Db_state;
        let custom_order =
          rows pool
            (Printf.sprintf
               "SELECT id FROM threads WHERE thread_section_id = %s ORDER \
                BY section_position, id;"
               (Db.sql_text custom_section_id))
        in
        let positions =
          rows pool "SELECT section_position FROM threads ORDER BY id;"
        in
        let entered =
          rows pool
            "SELECT section_entered_at_ms FROM threads ORDER BY id;"
        in
        let index =
          rows pool
            "SELECT name FROM sqlite_master WHERE type = 'index' AND name \
             = 'idx_threads_section_position';"
        in
        Sqlite.pool_close pool;
        custom_order = [ [ Some newer ]; [ Some older ] ]
        && positions
           = [ [ Some "2000000" ]; [ Some "1000000" ];
               [ Some "1000000" ]; [ None ] ]
        && entered
           = [ [ Some "1700000001000" ]; [ Some "1700000002000" ];
               [ Some "1700000003000" ]; [ None ] ]
        && index = [ [ Some "idx_threads_section_position" ] ]);
    pin "thread_item_update_ordinals_allow_older_writers" (fun () ->
        let home = temp_home "item-ordinals" in
        let config = Sqlite.config_new_for_testing home in
        let pool =
          must
            (Sqlite.open_thread_history_db config
               (Sqlite.migrator_before Db.Db_thread_history 4) None)
        in
        exec pool
          "INSERT INTO thread_items (thread_id, turn_id, item_id, \
           rollout_ordinal, created_at_ms, item_type, item_json) VALUES \
           ('thread-1', 'turn-1', 'existing-item-1', 11, 1100, \
           'userMessage', '{}'), ('thread-1', 'turn-1', \
           'existing-item-2', 12, 1200, 'userMessage', '{}');";
        migrate pool
          (Sqlite.runtime_migrator Db.Db_thread_history)
          Db.Db_thread_history;
        exec pool
          "INSERT INTO thread_items (thread_id, turn_id, item_id, \
           rollout_ordinal, created_at_ms, item_type, item_json) VALUES \
           ('thread-1', 'turn-1', 'old-writer-item-1', 13, 1300, \
           'userMessage', '{}'), ('thread-1', 'turn-1', \
           'old-writer-item-2', 14, 1400, 'userMessage', '{}');";
        let ordinals =
          rows pool
            "SELECT rollout_ordinal, updated_at_ordinal FROM thread_items \
             WHERE thread_id = 'thread-1' ORDER BY rollout_ordinal;"
        in
        Sqlite.pool_close pool;
        ordinals
        = [ [ Some "11"; Some "11" ]; [ Some "12"; Some "12" ];
            [ Some "13"; Some "0" ]; [ Some "14"; Some "0" ] ]);
    pin "realtime_items_preserve_older_thread_history_writers" (fun () ->
        let home = temp_home "realtime-items" in
        let config = Sqlite.config_new_for_testing home in
        let older =
          Sqlite.migrator_with_ignore_missing
            (Sqlite.migrator_before Db.Db_thread_history 5) true
        in
        let pool =
          must (Sqlite.open_thread_history_db config older None)
        in
        exec pool
          "INSERT INTO thread_items (thread_id, turn_id, item_id, \
           rollout_ordinal, created_at_ms, item_json) VALUES ('thread-1', \
           'turn-1', 'existing-item', 1, 100, '{}');";
        exec pool
          "INSERT INTO thread_turns (thread_id, turn_id, rollout_ordinal, \
           status) VALUES ('thread-1', 'turn-1', 0, 'completed');";
        exec pool
          "INSERT INTO thread_history_projection_state (thread_id, \
           next_rollout_byte_offset, next_rollout_ordinal) VALUES \
           ('thread-1', 42, 3);";
        migrate pool
          (Sqlite.runtime_migrator Db.Db_thread_history)
          Db.Db_thread_history;
        let not_null =
          scalar pool
            "SELECT \"notnull\" FROM pragma_table_info('thread_items') \
             WHERE name = 'turn_id';"
        in
        exec pool
          "INSERT INTO thread_realtime_items (thread_id, item_id, \
           rollout_ordinal, created_at_ms, item_type, item_json) VALUES \
           ('thread-1', 'realtime-item', 2, 200, \
           'realtime_session_started', '{}');";
        let checkpoint =
          rows pool
            "SELECT next_rollout_byte_offset, next_rollout_ordinal FROM \
             thread_history_projection_state WHERE thread_id = 'thread-1';"
        in
        let older_pool =
          must (Sqlite.open_thread_history_db config older None)
        in
        exec older_pool
          "INSERT INTO thread_items (thread_id, turn_id, item_id, \
           rollout_ordinal, created_at_ms, item_json) VALUES ('thread-1', \
           'turn-1', 'older-writer-item', 3, 300, '{}');";
        exec older_pool
          "INSERT INTO thread_turns (thread_id, turn_id, rollout_ordinal, \
           status) VALUES ('thread-1', 'turn-2', 4, 'completed');";
        let roots =
          rows older_pool
            "SELECT root_turn_id FROM thread_turns ORDER BY \
             rollout_ordinal;"
        in
        let ordinary =
          rows older_pool
            "SELECT item_id, turn_id FROM thread_items WHERE thread_id = \
             'thread-1' ORDER BY rollout_ordinal;"
        in
        let lifecycle =
          rows older_pool
            "SELECT started_at_ms, completed_at_ms FROM thread_items \
             ORDER BY rollout_ordinal;"
        in
        exec older_pool
          "DELETE FROM thread_history_projection_state WHERE thread_id = \
           'thread-1';";
        let remaining =
          scalar pool
            "SELECT COUNT(*) FROM thread_realtime_items WHERE thread_id = \
             'thread-1';"
        in
        Sqlite.pool_close older_pool;
        Sqlite.pool_close pool;
        not_null = "1"
        && checkpoint = [ [ Some "42"; Some "3" ] ]
        && roots = [ [ None ]; [ None ] ]
        && ordinary
           = [ [ Some "existing-item"; Some "turn-1" ];
               [ Some "older-writer-item"; Some "turn-1" ] ]
        && lifecycle = [ [ None; None ]; [ None; None ] ]
        && remaining = "0");
    pin "agent_job_tables_are_dropped_when_upgrading" (fun () ->
        let home = temp_home "agent-jobs" in
        let _config, pool = state_pool_through home 15 in
        exec pool
          "INSERT INTO agent_jobs (id, name, status, instruction, \
           input_headers_json, input_csv_path, output_csv_path, \
           created_at, updated_at) VALUES ('job-1', 'legacy job', \
           'running', 'process rows', '[\"path\"]', '/tmp/input.csv', \
           '/tmp/output.csv', 1700000000, 1700000000);";
        exec pool
          "INSERT INTO agent_job_items (job_id, item_id, row_index, \
           row_json, status, result_json, created_at, updated_at) VALUES \
           ('job-1', 'item-1', 0, '{\"path\":\"secret.csv\"}', \
           'completed', '{\"result\":\"legacy\"}', 1700000000, \
           1700000000);";
        migrate pool (Sqlite.runtime_migrator Db.Db_state) Db.Db_state;
        let tables =
          rows pool
            "SELECT name FROM sqlite_master WHERE type = 'table' AND name \
             IN ('agent_jobs', 'agent_job_items') ORDER BY name;"
        in
        Sqlite.pool_close pool;
        tables = []);
    pin "recency_migration_backfills_and_seeds_old_binary_inserts"
      (fun () ->
        let home = temp_home "recency" in
        let _config, pool = state_pool_through home 37 in
        let insert id path created updated =
          exec pool
            (Printf.sprintf
               "INSERT INTO threads (id, rollout_path, created_at, \
                updated_at, created_at_ms, updated_at_ms, source, \
                model_provider, cwd, title, sandbox_policy, \
                approval_mode) VALUES (%s, %s, %d, %d, %d, %d, 'cli', \
                'openai', '/tmp', '', 'read-only', 'on-request');"
               (Db.sql_text id) (Db.sql_text path) created updated
               (created * 1000 + 123) (updated * 1000 + 456))
        in
        insert "00000000-0000-0000-0000-000000000001" "/tmp/first.jsonl"
          1_700_000_000 1_700_000_100;
        migrate pool (Sqlite.runtime_migrator Db.Db_state) Db.Db_state;
        let backfilled =
          rows pool
            "SELECT recency_at, recency_at_ms FROM threads WHERE id = \
             '00000000-0000-0000-0000-000000000001';"
        in
        insert "00000000-0000-0000-0000-000000000002" "/tmp/second.jsonl"
          1_700_000_200 1_700_000_300;
        let seeded =
          rows pool
            "SELECT recency_at, recency_at_ms FROM threads WHERE id = \
             '00000000-0000-0000-0000-000000000002';"
        in
        Sqlite.pool_close pool;
        backfilled = [ [ Some "1700000100"; Some "1700000100456" ] ]
        && seeded = [ [ Some "1700000300"; Some "1700000300456" ] ]);
    pin "repairs_recency_migration_that_was_applied_as_version_38"
      (fun () ->
        let recency =
          List.find
            (fun (m : M.migration) -> m.M.version = 39)
            M.state_migrations
        in
        List.for_all
          (fun legacy ->
            let home = temp_home "recency-repair" in
            let config = Sqlite.config_new_for_testing home in
            let through37 =
              (Sqlite.migrator_through Db.Db_state 37)
                .Sqlite.migrator_migrations
            in
            let legacy38 = { legacy with M.version = 38 } in
            let pool =
              open_pool config (Sqlite.config_state_db_path config)
            in
            migrate pool
              { Sqlite.migrator_migrations = through37 @ [ legacy38 ];
                Sqlite.migrator_ignore_missing = false }
              Db.Db_state;
            Sqlite.pool_close pool;
            let pool =
              must
                (Sqlite.open_state_db config
                   (Sqlite.runtime_migrator Db.Db_state) None)
            in
            let applied =
              rows pool
                "SELECT version, lower(hex(checksum)) FROM \
                 _sqlx_migrations WHERE version >= 38 ORDER BY version;"
            in
            Sqlite.pool_close pool;
            let expected =
              List.filter_map
                (fun (m : M.migration) ->
                  if m.M.version >= 38 then
                    Some
                      [ Some (string_of_int m.M.version);
                        Some
                          (if m.M.version = 39 then legacy.M.checksum_hex
                           else m.M.checksum_hex) ]
                  else None)
                M.state_migrations
            in
            applied = expected)
          [ recency; Db.migration_with_opposite_line_endings recency ]);
    pin "opposite_line_endings_survive_upgrade_and_reopen_with_an_active_writer"
      (fun () ->
        let home = temp_home "opposite-endings" in
        let config = Sqlite.config_new_for_testing home in
        let old =
          Sqlite.migrator_opposite_line_endings
            (Sqlite.migrator_through Db.Db_state 2)
        in
        let current = Sqlite.runtime_migrator Db.Db_state in
        let checksums_differ =
          (List.hd old.Sqlite.migrator_migrations).M.checksum_hex
          <> (List.hd current.Sqlite.migrator_migrations).M.checksum_hex
        in
        let pool = open_pool config (Sqlite.config_state_db_path config) in
        migrate pool old Db.Db_state;
        Sqlite.pool_close pool;
        let pool = must (Sqlite.open_state_db config current None) in
        let held = Sqlite.held_open pool in
        must (Sqlite.held_begin_immediate held);
        let reopened = must (Sqlite.open_state_db config current None) in
        let applied =
          rows reopened
            "SELECT version, lower(hex(checksum)) FROM _sqlx_migrations \
             ORDER BY version;"
        in
        let expected =
          List.map
            (fun (m : M.migration) ->
              [ Some (string_of_int m.M.version); Some m.M.checksum_hex ])
            (old.Sqlite.migrator_migrations
             @ List.filter
                 (fun (m : M.migration) -> m.M.version > 2)
                 current.Sqlite.migrator_migrations)
        in
        must (Sqlite.held_rollback held);
        Sqlite.held_close held;
        Sqlite.pool_close reopened;
        Sqlite.pool_close pool;
        checksums_differ && applied = expected);
    pin "opposite_line_endings_do_not_hide_other_migration_errors" (fun () ->
        let home = temp_home "opposite-errors" in
        let config = Sqlite.config_new_for_testing home in
        let pool = open_pool config (Sqlite.config_state_db_path config) in
        let through2 = Sqlite.migrator_through Db.Db_state 2 in
        let first = List.hd through2.Sqlite.migrator_migrations in
        let second = List.nth through2.Sqlite.migrator_migrations 1 in
        let old =
          { Sqlite.migrator_migrations =
              [ Db.migration_with_opposite_line_endings first; second ];
            Sqlite.migrator_ignore_missing = false }
        in
        migrate pool old Db.Db_state;
        let first_checksum =
          (List.hd old.Sqlite.migrator_migrations).M.checksum_hex
        in
        exec pool
          (Printf.sprintf
             "UPDATE _sqlx_migrations SET checksum = x'%s' WHERE version \
              = 2;"
             first_checksum);
        let current = Sqlite.runtime_migrator Db.Db_state in
        let mismatch = Sqlite.open_state_db config current None in
        let mismatch_ok =
          error_contains mismatch "migration 2"
          && error_contains mismatch "has been modified"
        in
        (match mismatch with
         | Ok pool -> Sqlite.pool_close pool
         | Error _ -> ());
        exec pool
          (Printf.sprintf
             "UPDATE _sqlx_migrations SET checksum = x'%s', success = 0 \
              WHERE version = 2;"
             second.M.checksum_hex);
        let dirty = Sqlite.open_state_db config current None in
        let dirty_ok =
          error_contains dirty "migration 2"
          && error_contains dirty "has not finished"
        in
        (match dirty with
         | Ok pool -> Sqlite.pool_close pool
         | Error _ -> ());
        Sqlite.pool_close pool;
        mismatch_ok && dirty_ok);
    pin "writable_pool_reads_do_not_wait_for_an_existing_writer" (fun () ->
        let home = temp_home "writable-reads" in
        let config = Sqlite.config_new_for_testing home in
        List.for_all
          (fun (index, setup, expected_mode) ->
            let path =
              Filename.concat home
                (Printf.sprintf "pool-%d.sqlite" index)
            in
            let pool = open_pool config path in
            let fresh_mode =
              scalar pool "PRAGMA auto_vacuum;" = "2"
            in
            exec pool setup;
            exec pool
              "CREATE TABLE sample (value INTEGER); INSERT INTO sample \
               VALUES (7);";
            Sqlite.pool_close pool;
            let pool = open_pool config path in
            let held = Sqlite.held_open pool in
            must (Sqlite.held_begin_immediate held);
            let readers = open_pool config path in
            let mode = scalar readers "PRAGMA auto_vacuum;" in
            let values =
              List.init 5 (fun _ ->
                  let _connection = must (Sqlite.pool_acquire readers) in
                  scalar readers "SELECT value FROM sample;")
            in
            Sqlite.pool_close readers;
            must (Sqlite.held_rollback held);
            Sqlite.held_close held;
            Sqlite.pool_close pool;
            fresh_mode && mode = string_of_int expected_mode
            && values = [ "7"; "7"; "7"; "7"; "7" ])
          [ (0, "PRAGMA auto_vacuum = INCREMENTAL;", 2);
            (1, "PRAGMA auto_vacuum = FULL;", 1);
            (2, "PRAGMA auto_vacuum = NONE; VACUUM;", 0) ]);
  ]

let checks = checks_sqlite @ checks_migrations
let check_count = List.length checks
