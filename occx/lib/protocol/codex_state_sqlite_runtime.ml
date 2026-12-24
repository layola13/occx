(* Shallow-pin deepening round 26 (2026-12-25), protocol line:
   executable SqliteConfig / pool / validation / NFS migration /
   private image database / runtime init / logs maintenance /
   reclamation / log sink / queue-store bodies for the last 71
   Registered_semantics state cases (sqlite_tests 13,
   migrations_tests 12, sqlite/validation_tests 8,
   sqlite/rollout_images_tests 8, runtime/logs_maintenance_tests
   7, log_db 6, sqlite/retry_tests 4, log_write_telemetry_tests
   3, sqlite/private_tests 2, sqlite/nfs_tests 2,
   runtime/reclamation_tests 2, runtime.rs 2,
   log_db_filter_tests 1, log_db_failure_tests 1).

   Upstream: codex-rs/state/src/sqlite.rs + sqlite/{connection,
   busy_retry,nfs,private,validation,rollout_images}.rs +
   nfs_migration.rs + nfs_migration/replacement.rs +
   runtime.rs init + runtime/{logs_maintenance,reclamation}.rs +
   log_db.rs. Earlier rounds transcribed these as decision
   tables (Codex_protocol_error_state_decisions,
   Codex_state_sqlite_telemetry) and simplified bodies
   (Codex_state_db); this module is the executable owner that
   runs them against the real SQLite databases through the
   Codex_state_db sqlite3-CLI engine.

   Modelled deltas (engine, not semantics): async is its
   synchronous body -- concurrent openers/checks/writers run
   sequentially in the order listed, each statement still atomic
   in SQLite; a pool is its options plus an in-process registry
   entry (so an active pool blocks NFS migration exactly as an
   open sqlx pool does), connections are CLI children or held
   sqlite3 sessions; quick-check/integrity budgets are polled
   deadlines (the CLI child has no progress handler, so a
   finding already emitted is retained and a healthy scan past
   its deadline reports Incomplete/TimedOut); macOS extended
   ACLs are an in-process registry consulted by the same
   check_acl policies (Linux has no ACL entries to read);
   OCaml has no Drop, so config/pool/guard release is explicit
   (drop_config / pool_close / release), with refcounts
   modelling clone sharing. ococ overlap registered only: ococ
   has no codex state sqlite surface; the sqlite3-CLI child and
   hex-literal patterns are Codex_state_db's (ococ sqlite_store
   engine pattern), nothing else reused. *)

module Db = Codex_state_db
module M = Codex_state_migrations
module Telemetry = Codex_state_sqlite_telemetry
module Stores = Codex_state_runtime_record_stores
module Engine = Codex_state_goals_logs_queue_runtime
module Writer_lock = Codex_rollout_writer_lock

let ( let* ) result f =
  match result with Ok value -> f value | Error e -> Error e

let contains haystack needle =
  let n = String.length haystack and m = String.length needle in
  let rec go i =
    i + m <= n && (String.sub haystack i m = needle || go (i + 1))
  in
  m = 0 || go 0

let starts_with prefix value =
  String.length value >= String.length prefix
  && String.sub value 0 (String.length prefix) = prefix

let absolute_path path =
  if Filename.is_relative path then Filename.concat (Sys.getcwd ()) path
  else path

let mkdir_p_mode mode path =
  let rec go dir =
    if dir = "/" || dir = "." || dir = "" then Ok ()
    else
      match Unix.stat dir with
      | st ->
          if st.Unix.st_kind = Unix.S_DIR then Ok ()
          else Error ("NotADirectory: " ^ dir)
      | exception Unix.Unix_error (Unix.ENOENT, _, _) -> (
          match go (Filename.dirname dir) with
          | Error e -> Error e
          | Ok () -> (
              try
                Unix.mkdir dir mode;
                Ok ()
              with
              | Unix.Unix_error (Unix.EEXIST, _, _) -> Ok ()
              | Unix.Unix_error (e, _, _) ->
                  Error (Unix.error_message e ^ ": " ^ dir)))
      | exception Unix.Unix_error (e, _, _) ->
          Error (Unix.error_message e ^ ": " ^ dir)
  in
  go path

let sync_directory path =
  try
    let fd = Unix.openfile path [ Unix.O_RDONLY ] 0 in
    Unix.fsync fd;
    Unix.close fd;
    Ok ()
  with Unix.Unix_error (e, _, _) -> Error (Unix.error_message e)

let copy_file source destination =
  try
    let ic = open_in_bin source in
    let oc = open_out_bin destination in
    let buffer = Bytes.create (1024 * 1024) in
    let rec go () =
      let read = input ic buffer 0 (Bytes.length buffer) in
      if read > 0 then begin
        output oc buffer 0 read;
        go ()
      end
    in
    go ();
    close_in ic;
    flush oc;
    Unix.fsync (Unix.descr_of_out_channel oc);
    close_out oc;
    (* fs::copy semantics: destination keeps the source mode
       (private journal copies stay 0600). *)
    Unix.chmod destination ((Unix.stat source).Unix.st_perm land 0o7777);
    Ok ()
  with Sys_error msg -> Error msg

(* ---------- macOS extended ACL registry (modelled) ---------- *)

type acl_tag = Acl_allow | Acl_deny

(* Entries follow the file identity across renames (the backup
   keeps the source ACL); path-only entries model inheritance
   targets that do not exist yet. *)
let acl_registry :
    (string * (int * int) option * acl_tag list) list ref =
  ref []

let set_extended_acl path tags =
  acl_registry :=
    (absolute_path path, Db.file_identity path, tags)
    :: List.filter
         (fun (registered, _, _) -> registered <> absolute_path path)
         !acl_registry

let extended_acl path =
  let identity = Db.file_identity path in
  List.fold_left
    (fun acc (registered, registered_identity, tags) ->
      if
        registered = absolute_path path
        || (identity <> None && identity = registered_identity)
      then acc @ tags
      else acc)
    [] !acl_registry

(* private.rs check_acl: DenyOnly rejects any granting entry,
   including an inheritable grant on an ancestor directory;
   NoEntries rejects every entry (managed migration consent). *)
let check_acl_deny_only path =
  let rec ancestors candidate acc =
    let parent = Filename.dirname candidate in
    if parent = candidate then candidate :: acc
    else ancestors parent (candidate :: acc)
  in
  if
    List.exists
      (fun ancestor ->
        List.exists (fun tag -> tag = Acl_allow) (extended_acl ancestor))
      (ancestors (absolute_path path) [])
  then
    Error
      "PermissionDenied: private SQLite paths must not grant access \
       through an ACL"
  else Ok ()

let check_acl_no_entries path =
  if extended_acl path <> [] then
    Error
      "PermissionDenied: automatic migration cannot preserve extended \
       ACLs. Restrict access to the database directory before explicit \
       migration and restore the ACLs before reopening access"
  else Ok ()

let group_access_preserved ~mode ~source_gid ~replacement_gid =
  source_gid = replacement_gid || (mode lsr 3) land 0o7 = mode land 0o7

(* ---------- SqliteConfig ---------- *)

type local_logs_dir = {
  logs_dir_path : string;
  logs_dir_initialized : Unix.file_descr option ref;
  logs_dir_refcount : int ref;
}

type sqlite_config = {
  config_home : string;
  config_logs_dir : local_logs_dir option;
  config_enforce_delete_on_nfs : bool;
  config_is_nfs : bool option ref;
  config_logs_is_nfs : bool option ref;
  config_quick_check_attempted : (int * int, unit) Hashtbl.t;
}

let config_new ~sqlite_home ~enforce_delete_on_nfs =
  { config_home = sqlite_home;
    config_logs_dir = None;
    config_enforce_delete_on_nfs = enforce_delete_on_nfs;
    config_is_nfs = ref None;
    config_logs_is_nfs = ref None;
    config_quick_check_attempted = Hashtbl.create 16 }

let config_from_sqlite_home sqlite_home =
  config_new ~sqlite_home ~enforce_delete_on_nfs:false

let config_new_for_testing sqlite_home = config_from_sqlite_home sqlite_home

let config_new_for_testing_on_nfs sqlite_home =
  let config = config_new_for_testing sqlite_home in
  config.config_is_nfs := Some true;
  config

let config_clone config =
  (match config.config_logs_dir with
   | Some dir -> incr dir.logs_dir_refcount
   | None -> ());
  config

let config_drop config =
  match config.config_logs_dir with
  | None -> ()
  | Some dir ->
      decr dir.logs_dir_refcount;
      if !(dir.logs_dir_refcount) <= 0 then
        match !(dir.logs_dir_initialized) with
        | Some fd ->
            dir.logs_dir_initialized := None;
            Writer_lock.close_locked_file dir.logs_dir_path fd
        | None -> ()

let config_enable_delete_mode_on_nfs config enabled =
  { config with config_enforce_delete_on_nfs = enabled }

let config_with_local_logs_home config home =
  { config with
    config_logs_dir =
      Some
        { logs_dir_path = home;
          logs_dir_initialized = ref None;
          logs_dir_refcount = ref 1 };
    config_logs_is_nfs = ref None }

let config_home config = config.config_home

let config_logs_home config =
  match config.config_logs_dir with
  | Some dir -> dir.logs_dir_path
  | None -> config.config_home

let config_equal a b =
  a.config_home = b.config_home
  && a.config_enforce_delete_on_nfs = b.config_enforce_delete_on_nfs
  && Option.map (fun dir -> dir.logs_dir_path) a.config_logs_dir
     = Option.map (fun dir -> dir.logs_dir_path) b.config_logs_dir

let spec_path config (spec : Db.runtime_db_spec) =
  let home =
    if spec.Db.rds_kind = Db.Db_logs then config_logs_home config
    else config.config_home
  in
  Filename.concat home spec.Db.rds_filename

let config_db_path config kind =
  match
    List.find_opt
      (fun (spec : Db.runtime_db_spec) -> spec.Db.rds_kind = kind)
      Db.runtime_db_specs
  with
  | Some spec -> spec_path config spec
  | None -> Filename.concat config.config_home (Db.db_filename kind)

let config_state_db_path config = config_db_path config Db.Db_state
let config_logs_db_path config = config_db_path config Db.Db_logs
let config_goals_db_path config = config_db_path config Db.Db_goals
let config_memories_db_path config = config_db_path config Db.Db_memories

let config_memories_v2_db_path config =
  config_db_path config Db.Db_memories_v2

let config_queue_db_path config = config_db_path config Db.Db_queue

let config_thread_history_db_path config =
  config_db_path config Db.Db_thread_history

let config_legacy_logs_db_path config =
  let path = Filename.concat config.config_home Db.logs_db_filename in
  if path <> config_logs_db_path config then Some path else None

type runtime_db_path = {
  rdb_label : string;
  rdb_path : string;
  rdb_background_reclamation : bool;
}

let config_runtime_db_paths config =
  List.map
    (fun (spec : Db.runtime_db_spec) ->
      { rdb_label = spec.Db.rds_label;
        rdb_path = spec_path config spec;
        rdb_background_reclamation = spec.Db.rds_background_reclamation })
    Db.runtime_db_specs

let config_reclamation_db_paths config =
  List.filter
    (fun db -> db.rdb_background_reclamation)
    (config_runtime_db_paths config)
  @
  match config_legacy_logs_db_path config with
  | Some path ->
      [ { rdb_label = "legacy log DB";
          rdb_path = path;
          rdb_background_reclamation = true } ]
  | None -> []

let config_validate_log_dir config log_dir =
  let ancestors path =
    let rec go p acc =
      if p = "/" || p = "." then p :: acc
      else go (Filename.dirname p) (p :: acc)
    in
    go path []
  in
  let physical_parent path =
    let parent = Filename.dirname path in
    List.find_map
      (fun prefix ->
        try
          let canonical = Unix.realpath prefix in
          let rest =
            if prefix = parent then ""
            else
              String.sub parent (String.length prefix)
                (String.length parent - String.length prefix)
          in
          Some (canonical ^ rest)
        with _ -> None)
      (List.rev (ancestors parent))
  in
  let conflict =
    List.find_opt
      (fun db ->
        List.exists
          (fun suffix ->
            let path = db.rdb_path ^ suffix in
            List.exists
              (fun ancestor ->
                Filename.basename ancestor = Filename.basename path
                && (ancestor = path
                    || physical_parent ancestor = physical_parent path))
              (ancestors log_dir))
          [ ""; "-wal"; "-shm"; "-journal" ])
      (config_runtime_db_paths config)
  in
  match conflict with
  | Some db ->
      Error
        (Printf.sprintf "InvalidInput: log_dir conflicts with database file %s"
           db.rdb_path)
  | None -> Ok ()

let config_with_state_home_from refreshed launch =
  let combined =
    { launch with
      config_logs_dir = refreshed.config_logs_dir;
      config_logs_is_nfs = ref None;
      config_enforce_delete_on_nfs =
        refreshed.config_enforce_delete_on_nfs }
  in
  (match combined.config_logs_dir with
   | Some dir -> incr dir.logs_dir_refcount
   | None -> ());
  match combined.config_logs_dir with
  | Some dir -> (
      match config_validate_log_dir combined dir.logs_dir_path with
      | Ok () -> Ok combined
      | Error e ->
          config_drop combined;
          Error e)
  | None -> Ok combined

let probe_nfs cell dir =
  match !cell with
  | Some value -> Ok value
  | None -> (
      match Unix.stat dir with
      | _ ->
          let value = Db.is_nfs_path dir in
          cell := Some value;
          Ok value
      | exception Unix.Unix_error (Unix.ENOENT, _, _) ->
          Error ("NotFound: " ^ dir)
      | exception Unix.Unix_error (e, _, _) ->
          Error (Unix.error_message e ^ ": " ^ dir))

let config_is_nfs config = probe_nfs config.config_is_nfs config.config_home

let config_logs_are_on_nfs config =
  probe_nfs config.config_logs_is_nfs (config_logs_home config)

let config_set_is_nfs config value =
  match !(config.config_is_nfs) with
  | Some _ -> Error "is_nfs probe already set"
  | None ->
      config.config_is_nfs := Some value;
      Ok ()

let config_set_logs_is_nfs config value =
  match !(config.config_logs_is_nfs) with
  | Some _ -> Error "logs_is_nfs probe already set"
  | None ->
      config.config_logs_is_nfs := Some value;
      Ok ()

let journal_mode_policy config is_nfs =
  if not is_nfs then Db.Journal_initialize_wal
  else if config.config_enforce_delete_on_nfs then Db.Journal_require_delete
  else Db.Journal_initialize_delete

let config_prefers_rollback_journal config =
  match config_is_nfs config with
  | Ok is_nfs ->
      Db.journal_mode_policy_prefers_rollback
        (journal_mode_policy config is_nfs)
  | Error _ -> false

let database_is_on_nfs config path =
  let directory =
    let parent = Filename.dirname path in
    if parent = "" then "." else parent
  in
  if config.config_logs_dir <> None && directory = config_logs_home config
  then config_logs_are_on_nfs config
  else if directory = config.config_home then config_is_nfs config
  else probe_nfs (ref None) directory

(* LocalLogsDir::initialize: create (0700) and take the shared
   cleanup lock once; failed attempts remain retryable. *)
let local_logs_dir_initialize dir =
  match !(dir.logs_dir_initialized) with
  | Some _ -> Ok ()
  | None -> (
      match mkdir_p_mode 0o700 dir.logs_dir_path with
      | Error e -> Error e
      | Ok () -> (
          try
            let fd = Unix.openfile dir.logs_dir_path [ Unix.O_RDONLY ] 0 in
            match
              Writer_lock.try_lock_file dir.logs_dir_path fd
                Writer_lock.Shared
            with
            | Ok () ->
                let locked = Unix.fstat fd in
                let current = Unix.stat dir.logs_dir_path in
                if
                  locked.Unix.st_kind <> Unix.S_DIR
                  || locked.Unix.st_dev <> current.Unix.st_dev
                  || locked.Unix.st_ino <> current.Unix.st_ino
                then begin
                  Writer_lock.close_locked_file dir.logs_dir_path fd;
                  Error "NotFound: log directory changed during initialization"
                end
                else begin
                  dir.logs_dir_initialized := Some fd;
                  Ok ()
                end
            | Error error ->
                Unix.close fd;
                Error error.Writer_lock.message
          with Unix.Unix_error (e, _, _) ->
            Error (Unix.error_message e ^ ": " ^ dir.logs_dir_path)))

let prepare_logs_directory config path =
  match config.config_logs_dir with
  | Some dir when path = config_logs_db_path config ->
      local_logs_dir_initialize dir
  | _ -> Ok ()

(* ---------- pools ---------- *)

type pool = {
  pool_path : string;
  pool_max_connections : int;
  pool_busy_timeout_ms : int;
  pool_read_only : bool;
  pool_closed : bool ref;
  pool_id : int;
}

let pool_counter = ref 0
let open_pools : (int * string) list ref = ref []

let register_pool pool = open_pools := (pool.pool_id, pool.pool_path) :: !open_pools

let make_pool ~path ~max_connections ~busy_timeout_ms ~read_only =
  incr pool_counter;
  let pool =
    { pool_path = path;
      pool_max_connections = max_connections;
      pool_busy_timeout_ms = busy_timeout_ms;
      pool_read_only = read_only;
      pool_closed = ref false;
      pool_id = !pool_counter }
  in
  register_pool pool;
  pool

let pool_close pool =
  if not !(pool.pool_closed) then begin
    pool.pool_closed := true;
    open_pools := List.remove_assoc pool.pool_id !open_pools
  end

let pool_is_closed pool = !(pool.pool_closed)

let path_has_open_pool path =
  List.exists (fun (_, open_path) -> open_path = path) !open_pools

let pool_exec pool sql =
  if !(pool.pool_closed) then Error "pool is closed"
  else
    let target =
      if pool.pool_read_only then "file:" ^ pool.pool_path ^ "?mode=ro"
      else pool.pool_path
    in
    Db.exec_sql_raw target
      (Db.pragma_sql_for ~busy_timeout_ms:pool.pool_busy_timeout_ms
         ~synchronous:"NORMAL"
       ^ sql)

let pool_query_rows pool sql =
  match pool_exec pool (".mode quote\n" ^ sql) with
  | Ok out -> Ok (Engine.parse_quote_rows out)
  | Error e -> Error e

let pool_scalar pool sql =
  match pool_query_rows pool sql with
  | Ok ([ value ] :: _) -> Ok value
  | Ok _ -> Ok None
  | Error e -> Error e

(* One acquired connection: synchronous is matched to the journal
   mode at acquire time (connection.rs after_connect). *)
type connection = {
  connection_pool : pool;
  connection_synchronous : int;
  connection_journal : string;
}

let pool_acquire pool =
  if !(pool.pool_closed) then Error "pool is closed"
  else
    match pool_scalar pool "PRAGMA journal_mode;" with
    | Error e -> Error e
    | Ok journal ->
        let journal = Option.value journal ~default:"delete" in
        Ok
          { connection_pool = pool;
            connection_journal = journal;
            connection_synchronous = (if journal = "delete" then 3 else 1) }

let connection_settings connection =
  match
    pool_query_rows connection.connection_pool
      "SELECT journal_mode, auto_vacuum FROM pragma_journal_mode, \
       pragma_auto_vacuum;"
  with
  | Ok ([ Some journal; Some auto_vacuum ] :: _) ->
      Ok (journal, int_of_string auto_vacuum, connection.connection_synchronous)
  | Ok _ -> Error "settings query returned no row"
  | Error e -> Error e

let retry_on_busy operation =
  let rec go delays =
    match operation () with
    | Ok value -> Ok value
    | Error e -> (
        match delays with
        | delay :: rest when Db.sqlite_error_is_busy e ->
            Unix.sleepf (float_of_int delay /. 1000.0);
            go rest
        | _ -> Error e)
  in
  go Db.busy_retry_delays_ms

(* ---------- validation.rs quick check ---------- *)

type quick_check_outcome = Db.quick_check_outcome

let quick_check_budget_ms = 100

(* Budgeted check on a path: a corruption finding is retained
   even when the deadline has passed (it is emitted before the
   first progress callback upstream); a healthy scan past its
   deadline is Incomplete; lock waits share the remaining
   budget and are Incomplete, never corruption. *)
let quick_check_path ?busy_timeout_ms path ~deadline =
  let remaining_ms =
    max 0 (int_of_float ((deadline -. Unix.gettimeofday ()) *. 1000.0))
  in
  let busy =
    match busy_timeout_ms with
    | Some ms -> min ms remaining_ms
    | None -> remaining_ms
  in
  let target = "file:" ^ path ^ "?mode=ro" in
  match
    Db.exec_sql_raw target
      (Db.pragma_sql_for ~busy_timeout_ms:busy ~synchronous:"NORMAL"
       ^ "PRAGMA quick_check(1);")
  with
  | Ok out ->
      if String.trim out = "ok" then
        if Unix.gettimeofday () >= deadline then Ok Db.Quick_incomplete
        else Ok Db.Quick_complete
      else Ok Db.Quick_corrupted_needs_fixed
  | Error e ->
      if Db.is_sqlite_corruption_error e then
        Ok Db.Quick_corrupted_needs_fixed
      else Ok Db.Quick_incomplete

let quick_check_pool pool ~deadline =
  quick_check_path ~busy_timeout_ms:pool.pool_busy_timeout_ms pool.pool_path
    ~deadline

type quick_check_manager = { manager_attempted : (int * int, unit) Hashtbl.t }

let quick_check_manager_new () = { manager_attempted = Hashtbl.create 16 }

let manager_of_config config =
  { manager_attempted = config.config_quick_check_attempted }

(* Attempts are recorded before validation, including failed or
   cancelled checks; concurrent callers skip immediately. The
   begin/finish split models the in-flight attempt. *)
type quick_check_attempt = { attempt_path : string; attempt_pool : pool }

let quick_check_begin manager pool path =
  match Db.file_identity path with
  | None -> Error ("NotFound: " ^ path)
  | Some identity ->
      if Hashtbl.mem manager.manager_attempted identity then Ok None
      else begin
        Hashtbl.replace manager.manager_attempted identity ();
        Ok (Some { attempt_path = path; attempt_pool = pool })
      end

let quick_check_finish attempt ~budget_ms =
  quick_check_pool attempt.attempt_pool
    ~deadline:(Unix.gettimeofday () +. (float_of_int budget_ms /. 1000.0))

let quick_check_once manager pool path ~budget_ms =
  match quick_check_begin manager pool path with
  | Error e -> Error e
  | Ok None -> Ok Db.Quick_skipped
  | Ok (Some attempt) -> quick_check_finish attempt ~budget_ms

type integrity_check_result =
  | Integrity_complete of string list
  | Integrity_timed_out of string list

let sqlite_integrity_check config path ~deadline =
  let busy_timeout_ms =
    Option.map
      (fun limit ->
        max 0 (int_of_float ((limit -. Unix.gettimeofday ()) *. 1000.0)))
      deadline
  in
  let pool_result =
    let* () = prepare_logs_directory config path in
    if not (Sys.file_exists path) then
      Error ("unable to open database file: " ^ path)
    else
      Ok
        (make_pool ~path ~max_connections:1
           ~busy_timeout_ms:(Option.value busy_timeout_ms ~default:5000)
           ~read_only:true)
  in
  match pool_result with
  | Error e -> Error e
  | Ok pool ->
      let result = pool_query_rows pool "PRAGMA integrity_check;" in
      pool_close pool;
      (match result with
       | Ok rows ->
           let rows =
             List.filter_map (function [ value ] -> value | _ -> None) rows
           in
           (match deadline with
            | Some limit when Unix.gettimeofday () >= limit ->
                (* Rows emitted before interruption are retained;
                   the final "ok" is not. *)
                Ok
                  (Integrity_timed_out
                     (List.filter (fun row -> row <> "ok") rows))
            | _ -> Ok (Integrity_complete rows))
       | Error e -> (
           match deadline with
           | Some _
             when Db.sqlite_error_is_busy e || contains e "interrupted" ->
               Ok (Integrity_timed_out [])
           | _ -> Error e))

(* ---------- nfs_migration.rs ---------- *)

type nfs_migration_guard = {
  guard_home : string;
  guard_fd : Unix.file_descr;
  guard_released : bool ref;
}

let nfs_migration_lock home =
  let lock_path = Filename.concat home ".codex-nfs-migration.lock" in
  try
    let fd =
      Unix.openfile lock_path [ Unix.O_RDWR; Unix.O_CREAT ] 0o644
    in
    match Writer_lock.try_lock_file lock_path fd Writer_lock.Exclusive with
    | Ok () ->
        Ok { guard_home = home; guard_fd = fd; guard_released = ref false }
    | Error _ ->
        Unix.close fd;
        Error "WouldBlock: another database migration is running"
  with Unix.Unix_error (e, _, _) ->
    Error (Unix.error_message e ^ ": " ^ lock_path)

let nfs_migration_release guard =
  if not !(guard.guard_released) then begin
    guard.guard_released := true;
    Writer_lock.close_locked_file
      (Filename.concat guard.guard_home ".codex-nfs-migration.lock")
      guard.guard_fd
  end

let nfs_needs_migration = Db.nfs_db_needs_migration

let nfs_needs_permission_confirmation source =
  let paths =
    [ source; Db.nfs_backup_database source; Db.nfs_replacement_path source ]
  in
  let rec go = function
    | [] -> Ok false
    | path :: rest -> (
        match Db.regular_file_exists path with
        | Error e -> Error e
        | Ok false -> go rest
        | Ok true ->
            let mode = (Unix.stat path).Unix.st_perm land 0o777 in
            if mode <> 0o600 then Ok true else go rest)
  in
  go paths

type nfs_migration_outcome =
  | Nfs_missing
  | Nfs_already_delete
  | Nfs_migrated of string

let replacement_marker = "codex-nfs-migration-v1\n"

let sync_replacement_directories source =
  let* () = sync_directory (Db.nfs_backup_directory source) in
  sync_directory (Filename.dirname source)

let move_sidecars_to_backup source =
  let rec go = function
    | [] -> sync_replacement_directories source
    | suffix :: rest -> (
        let from = source ^ suffix in
        let destination = Db.nfs_backup_database source ^ suffix in
        match
          (Db.regular_file_exists from, Db.regular_file_exists destination)
        with
        | Ok true, Ok true ->
            Error ("backup sidecar already exists: " ^ destination)
        | Ok true, Ok false ->
            Sys.rename from destination;
            go rest
        | Ok false, _ -> go rest
        | Error e, _ | _, Error e -> Error e)
  in
  go [ "-wal"; "-shm"; "-journal" ]

let finish_installation source =
  let* () = sync_replacement_directories source in
  (try Sys.remove (Db.nfs_replacement_path source) with _ -> ());
  sync_replacement_directories source

let install_replacement source =
  let rec check = function
    | [] -> Ok ()
    | suffix :: rest -> (
        match Db.regular_file_exists (source ^ suffix) with
        | Ok true ->
            Error
              "database or sidecar already exists at the installation path"
        | Ok false -> check rest
        | Error e -> Error e)
  in
  let* () = check [ ""; "-wal"; "-shm"; "-journal" ] in
  try
    Unix.link (Db.nfs_replacement_path source) source;
    finish_installation source
  with Unix.Unix_error (e, _, _) -> Error (Unix.error_message e)

let validate_delete_database path =
  let session =
    Db.sqlite_session_open ~busy_timeout_ms:5000 ~read_only:true
      ~synchronous:"FULL" path
  in
  Fun.protect
    ~finally:(fun () -> Db.sqlite_session_close session)
    (fun () ->
      match Db.sqlite_session_exec session "PRAGMA journal_mode;" with
      | Error e -> Error e
      | Ok mode ->
          if String.trim mode <> "delete" then
            Error "database did not enter DELETE journal mode"
          else
            match
              Db.sqlite_session_exec session "PRAGMA integrity_check(1);"
            with
            | Ok out ->
                if String.trim out = "ok" then Ok ()
                else
                  Error
                    ("database failed integrity check: " ^ String.trim out)
            | Error e -> Error ("database failed integrity check: " ^ e))

type recovery_state = Recovery_inspect_source | Recovery_installed

let replacement_resume source check_access =
  let backup_directory = Db.nfs_backup_directory source in
  match Unix.lstat backup_directory with
  | exception Unix.Unix_error (Unix.ENOENT, _, _) ->
      Ok Recovery_inspect_source
  | exception Unix.Unix_error (e, _, _) -> Error (Unix.error_message e)
  | st ->
      if st.Unix.st_kind <> Unix.S_DIR then
        Error "backup path already exists and is not a directory"
      else
        let marker = Filename.concat backup_directory "migration-v1" in
        let marker_ok =
          match Db.regular_file_exists marker with
          | Ok true -> (
              try
                let ic = open_in_bin marker in
                let text = really_input_string ic (in_channel_length ic) in
                close_in ic;
                text = replacement_marker
              with _ -> false)
          | _ -> false
        in
        if not marker_ok then
          Error
            ("backup directory already exists without a valid migration \
              marker: " ^ backup_directory)
        else
          match
            ( Db.regular_file_exists (Db.nfs_backup_database source),
              Db.regular_file_exists (Db.nfs_replacement_path source),
              Db.regular_file_exists source )
          with
          | Ok backup_exists, Ok replacement_exists, Ok source_exists ->
              if not backup_exists then
                let sidecar_backup =
                  List.exists
                    (fun suffix ->
                      Db.regular_file_exists
                        (Db.nfs_backup_database source ^ suffix)
                      = Ok true)
                    [ "-wal"; "-shm"; "-journal" ]
                in
                if sidecar_backup then
                  Error
                    "backup has a SQLite sidecar without its original database"
                else if not source_exists then
                  Error
                    "original database is missing from both source and backup"
                else Ok Recovery_inspect_source
              else if not replacement_exists then
                if source_exists then Ok Recovery_inspect_source
                else
                  Error
                    "replacement is missing. Preserve the WAL backup and \
                     restore it before retrying"
              else
                let* () = check_access (Db.nfs_backup_database source) None in
                let* () =
                  check_access (Db.nfs_replacement_path source)
                    (Some (Unix.stat (Db.nfs_backup_database source)))
                in
                if source_exists then
                  let same_file =
                    Db.file_identity source
                    = Db.file_identity (Db.nfs_replacement_path source)
                  in
                  if not same_file then
                    Error
                      "another database already exists at the installation path"
                  else
                    let* () = finish_installation source in
                    Ok Recovery_installed
                else
                  let* () =
                    validate_delete_database (Db.nfs_replacement_path source)
                  in
                  let* () = move_sidecars_to_backup source in
                  let* () = install_replacement source in
                  Ok Recovery_installed
          | Error e, _, _ | _, Error e, _ | _, _, Error e -> Error e

let prepare_backup_directory source =
  let backup_directory = Db.nfs_backup_directory source in
  if Sys.file_exists backup_directory then
    match Db.regular_file_exists (Db.nfs_backup_database source) with
    | Ok true -> Error "WAL backup already exists"
    | Ok false ->
        (match Db.regular_file_exists (Db.nfs_replacement_path source) with
         | Ok true -> Sys.remove (Db.nfs_replacement_path source)
         | _ -> ());
        sync_replacement_directories source
    | Error e -> Error e
  else
    try
      Unix.mkdir backup_directory 0o700;
      let marker = Filename.concat backup_directory "migration-v1" in
      let oc = open_out_bin marker in
      output_string oc replacement_marker;
      flush oc;
      Unix.fsync (Unix.descr_of_out_channel oc);
      close_out oc;
      sync_replacement_directories source
    with
    | Unix.Unix_error (e, _, _) -> Error (Unix.error_message e)
    | Sys_error msg -> Error msg

let nfs_migrate_with_access_check _guard source staging_dir check_access =
  match replacement_resume source check_access with
  | Error e -> Error e
  | Ok Recovery_installed -> Ok (Nfs_migrated (Db.nfs_backup_directory source))
  | Ok Recovery_inspect_source -> (
      match Db.regular_file_exists source with
      | Error e -> Error e
      | Ok exists ->
          let sidecar_without_source =
            (not exists)
            && List.exists
                 (fun suffix ->
                   Db.regular_file_exists (source ^ suffix) = Ok true)
                 [ "-wal"; "-shm"; "-journal" ]
          in
          if sidecar_without_source then
            Error "database is missing but a SQLite sidecar exists"
          else if not exists then Ok Nfs_missing
          else if
            (match Db.nfs_db_needs_migration source with
             | Ok false -> true
             | _ -> false)
          then
            (* Already DELETE: no migration, so an active writer
               reservation does not block the open. *)
            Ok Nfs_already_delete
          else if path_has_open_pool source then
            Error
              "cannot access source database exclusively; close its SQLite \
               clients on all hosts"
          else
            let session =
              Db.sqlite_session_open ~busy_timeout_ms:5000
                ~synchronous:"FULL" source
            in
            let result =
              Fun.protect
                ~finally:(fun () -> Db.sqlite_session_close session)
                (fun () ->
                  ignore
                    (Db.sqlite_session_exec session
                       "PRAGMA locking_mode=EXCLUSIVE;");
                  match Db.sqlite_session_exec session "PRAGMA journal_mode;" with
                  | Error e ->
                      Error
                        ("cannot access source database exclusively; close \
                          its SQLite clients on all hosts: " ^ e)
                  | Ok mode -> (
                      let mode = String.trim mode in
                      if mode = "delete" then
                        match
                          Db.regular_file_exists
                            (Db.nfs_replacement_path source)
                        with
                        | Ok true -> Error "unfinished backup exists"
                        | _ -> Ok false
                      else if mode <> "wal" then
                        Error
                          (Printf.sprintf
                             "source database must be in WAL mode (found %s)"
                             mode)
                      else
                        match
                          Db.sqlite_session_exec session
                            "BEGIN EXCLUSIVE; ROLLBACK;"
                        with
                        | Error e ->
                            Error
                              ("cannot lock source database exclusively; \
                                close its SQLite clients on all hosts: " ^ e)
                        | Ok _ -> (
                            let* () = check_access source None in
                            let source_stat = Unix.stat source in
                            if source_stat.Unix.st_perm land 0o600 <> 0o600
                            then
                              Error
                                "database owner permissions must include \
                                 read and write so the replacement remains \
                                 accessible to its new owner"
                            else
                              let staging =
                                let rec make attempt =
                                  let dir =
                                    Filename.concat staging_dir
                                      (Printf.sprintf
                                         "codex-nfs-migration-%d-%d"
                                         (Unix.getpid ()) attempt)
                                  in
                                  try
                                    Unix.mkdir dir 0o700;
                                    dir
                                  with
                                  | Unix.Unix_error (Unix.EEXIST, _, _) ->
                                      make (attempt + 1)
                                in
                                make 0
                              in
                              Fun.protect
                                ~finally:(fun () ->
                                  Array.iter
                                    (fun name ->
                                      try
                                        Sys.remove
                                          (Filename.concat staging name)
                                      with _ -> ())
                                    (try Sys.readdir staging
                                     with _ -> [||]);
                                  try Unix.rmdir staging with _ -> ())
                                (fun () ->
                                  let staged =
                                    Filename.concat staging "database.sqlite"
                                  in
                                  let* () = copy_file source staged in
                                  let* () =
                                    if Sys.file_exists (source ^ "-wal") then
                                      copy_file (source ^ "-wal")
                                        (staged ^ "-wal")
                                    else Ok ()
                                  in
                                  let copy_session =
                                    Db.sqlite_session_open
                                      ~busy_timeout_ms:5000
                                      ~synchronous:"FULL" staged
                                  in
                                  let converted =
                                    Fun.protect
                                      ~finally:(fun () ->
                                        Db.sqlite_session_close copy_session)
                                      (fun () ->
                                        ignore
                                          (Db.sqlite_session_exec copy_session
                                             "PRAGMA locking_mode=EXCLUSIVE;");
                                        match
                                          Db.sqlite_session_exec copy_session
                                            "PRAGMA journal_mode=DELETE;"
                                        with
                                        | Error e -> Error e
                                        | Ok _ -> Ok ())
                                  in
                                  let* () = converted in
                                  let* () = validate_delete_database staged in
                                  let* () = prepare_backup_directory source in
                                  let temporary =
                                    Filename.concat
                                      (Db.nfs_backup_directory source)
                                      (Printf.sprintf ".replacement-%d.tmp"
                                         (Unix.getpid ()))
                                  in
                                  let* () = copy_file staged temporary in
                                  Unix.chmod temporary
                                    (source_stat.Unix.st_perm land 0o7777);
                                  let* () =
                                    check_access temporary (Some source_stat)
                                  in
                                  let* () =
                                    try
                                      Unix.link temporary
                                        (Db.nfs_replacement_path source);
                                      Ok ()
                                    with Unix.Unix_error (e, _, _) ->
                                      Error
                                        ("cannot save replacement copy: "
                                         ^ Unix.error_message e)
                                  in
                                  Sys.remove temporary;
                                  let* () =
                                    sync_replacement_directories source
                                  in
                                  (* Move the original main file first,
                                     then its sidecars. *)
                                  Sys.rename source
                                    (Db.nfs_backup_database source);
                                  let* () =
                                    sync_replacement_directories source
                                  in
                                  let* () = move_sidecars_to_backup source in
                                  Ok true))))
            in
            (match result with
             | Error e -> Error e
             | Ok false -> Ok Nfs_already_delete
             | Ok true -> (
                 match install_replacement source with
                 | Ok () -> Ok (Nfs_migrated (Db.nfs_backup_directory source))
                 | Error e -> Error e)))

let nfs_migrate guard source staging_dir =
  nfs_migrate_with_access_check guard source staging_dir (fun _ _ -> Ok ())

(* sqlite/nfs.rs prepare_database: hold the migration lock
   through pool initialization, migrate every same-home runtime
   database when opening state first. *)
let prepare_database ?(lock_wait_ms = 5000) config path =
  let path = absolute_path path in
  let home = Filename.dirname path in
  let deadline = Unix.gettimeofday () +. (float_of_int lock_wait_ms /. 1000.0) in
  let rec acquire () =
    match nfs_migration_lock home with
    | Ok guard -> Ok guard
    | Error e
      when starts_with "WouldBlock" e && Unix.gettimeofday () < deadline ->
        Unix.sleepf 0.1;
        acquire ()
    | Error e -> Error e
  in
  match acquire () with
  | Error e -> Error e
  | Ok guard ->
      let paths =
        if path = absolute_path (config_state_db_path config) then
          config_runtime_db_paths config
          |> List.map (fun db -> absolute_path db.rdb_path)
          |> List.filter (fun candidate -> Filename.dirname candidate = home)
        else [ path ]
      in
      let check_access candidate original =
        let* () = check_acl_no_entries candidate in
        match original with
        | None -> Ok ()
        | Some source_stat ->
            let replacement = Unix.stat candidate in
            if
              group_access_preserved ~mode:source_stat.Unix.st_perm
                ~source_gid:source_stat.Unix.st_gid
                ~replacement_gid:replacement.Unix.st_gid
            then Ok ()
            else
              Error
                "automatic migration cannot preserve the database group \
                 permissions"
      in
      let rec go = function
        | [] -> Ok guard
        | candidate :: rest -> (
            match
              nfs_migrate_with_access_check guard candidate
                (Filename.get_temp_dir_name ()) check_access
            with
            | Ok _ -> go rest
            | Error error ->
                nfs_migration_release guard;
                let action =
                  if
                    config.config_logs_dir <> None
                    && candidate = absolute_path (config_logs_db_path config)
                  then
                    "migrate the configured log directory separately. codex \
                     migrate-nfs-db skips log_dir overrides"
                  else "rerun codex migrate-nfs-db"
                in
                Error
                  (Printf.sprintf
                     "required NFS database migration failed for %s: %s. \
                      Stop Codex instances on all hosts and %s"
                     candidate error action))
      in
      go paths

(* ---------- open paths (sqlite.rs) ---------- *)

type migrator = { migrator_migrations : M.migration list; migrator_ignore_missing : bool }

let runtime_migrator kind =
  { migrator_migrations = Db.db_migrations kind; migrator_ignore_missing = true }

let strict_migrator kind =
  { migrator_migrations = Db.db_migrations kind; migrator_ignore_missing = false }

let migrator_through kind version =
  { migrator_migrations =
      List.filter
        (fun (m : M.migration) -> m.M.version <= version)
        (Db.db_migrations kind);
    migrator_ignore_missing = false }

let migrator_before kind version =
  { migrator_migrations =
      List.filter
        (fun (m : M.migration) -> m.M.version < version)
        (Db.db_migrations kind);
    migrator_ignore_missing = false }

let migrator_with_ignore_missing migrator ignore_missing =
  { migrator with migrator_ignore_missing = ignore_missing }

let migrator_opposite_line_endings migrator =
  { migrator with
      migrator_migrations =
        List.map Db.migration_with_opposite_line_endings
          migrator.migrator_migrations }

let migrate_pool pool migrator kind =
  retry_on_busy (fun () ->
      Db.run_migrations_list ~ignore_missing:migrator.migrator_ignore_missing
        ~renumber_recency:(kind = Db.Db_state) pool.pool_path
        migrator.migrator_migrations)

let telemetry_kind_of_db_kind = function
  | Db.Db_state -> Telemetry.Db_kind_state
  | Db.Db_logs -> Telemetry.Db_kind_logs
  | Db.Db_goals -> Telemetry.Db_kind_goals
  | Db.Db_memories | Db.Db_memories_v2 -> Telemetry.Db_kind_memories
  | Db.Db_queue -> Telemetry.Db_kind_queue
  | Db.Db_thread_history -> Telemetry.Db_kind_thread_history
  | Db.Db_rollout_images -> Telemetry.Db_kind_rollout_images

let classify_error_string error =
  (* CLI errors carry the extended SQLite code as a trailing
     "(NN)"; sqlx classification keys off that code. *)
  let length = String.length error in
  let code =
    if length > 2 && error.[length - 1] = ')' then
      match String.rindex_opt error '(' with
      | Some index ->
          String.sub error (index + 1) (length - index - 2)
      | None -> "none"
    else "none"
  in
  if code <> "none" && int_of_string_opt code <> None then
    Telemetry.classify_sqlite_code code
  else if Db.is_sqlite_corruption_error error then "corrupt"
  else if contains error "pool timed out" || contains error "PoolTimedOut"
  then "pool_timeout"
  else "unknown"

let record_init telemetry kind phase started result =
  let outcome =
    match result with
    | Ok _ -> Ok ()
    | Error error ->
        Error
          [ (if classify_error_string error = "pool_timeout" then
               Telemetry.Cause_sqlx_pool_timed_out
             else
               Telemetry.Cause_sqlx_database_code
                 (Some
                    (match classify_error_string error with
                     | "busy" -> "5"
                     | "locked" -> "6"
                     | "readonly" -> "8"
                     | "io" -> "10"
                     | "corrupt" -> "11"
                     | "full" -> "13"
                     | "cantopen" -> "14"
                     | "schema" -> "17"
                     | "constraint" -> "19"
                     | _ -> "0"))) ]
  in
  Telemetry.record_init_result telemetry (telemetry_kind_of_db_kind kind)
    phase
    (Unix.gettimeofday () -. started)
    outcome

let connect_once path policy database_kind =
  let rollback = Db.journal_mode_policy_prefers_rollback policy in
  match Db.initialize_connection path policy database_kind with
  | Error e -> Error e
  | Ok _journal ->
      Ok
        (make_pool ~path
           ~max_connections:(if rollback then 2 else 5)
           ~busy_timeout_ms:
             (if rollback then Db.rollback_journal_busy_timeout_secs * 1000
              else Db.default_busy_timeout_secs * 1000)
           ~read_only:false)

let connect_read_write_pool config path policy database_kind recover_spec
    telemetry =
  let connect () =
    retry_on_busy (fun () -> connect_once path policy database_kind)
  in
  match connect () with
  | Error e -> Error e
  | Ok pool -> (
      match
        quick_check_once (manager_of_config config) pool path
          ~budget_ms:quick_check_budget_ms
      with
      | Error e ->
          pool_close pool;
          Error e
      | Ok Db.Quick_corrupted_needs_fixed -> (
          Telemetry.record_corruption telemetry
            (Option.map
               (fun (spec : Db.runtime_db_spec) ->
                 telemetry_kind_of_db_kind spec.Db.rds_kind)
               recover_spec);
          match recover_spec with
          | Some spec
            when spec.Db.rds_recovery = Db.Recovery_backup_and_rebuild ->
              pool_close pool;
              (match Db.backup_runtime_db_for_fresh_start path with
               | Error e -> Error e
               | Ok _backups -> connect ())
          | _ -> Ok pool)
      | Ok _ -> Ok pool)

let open_read_write_pool_with_spec ?lock_wait_ms config path recover_spec
    telemetry =
  let* () = prepare_logs_directory config path in
  let* is_nfs = database_is_on_nfs config path in
  let policy = journal_mode_policy config is_nfs in
  if policy = Db.Journal_require_delete then
    match prepare_database ?lock_wait_ms config path with
    | Error e -> Error e
    | Ok guard ->
        let result =
          connect_read_write_pool config path policy Db.Database_runtime
            recover_spec telemetry
        in
        nfs_migration_release guard;
        result
  else
    connect_read_write_pool config path policy Db.Database_runtime
      recover_spec telemetry

let open_read_write_pool ?lock_wait_ms config path =
  open_read_write_pool_with_spec ?lock_wait_ms config path None None

let open_runtime_db config (spec : Db.runtime_db_spec) migrator telemetry =
  let path = spec_path config spec in
  let started = Unix.gettimeofday () in
  let pool_result =
    open_read_write_pool_with_spec config path (Some spec) telemetry
  in
  record_init telemetry spec.Db.rds_kind spec.Db.rds_open_phase started
    pool_result;
  match pool_result with
  | Error source ->
      Error
        (Printf.sprintf "failed to open %s at %s: %s" spec.Db.rds_label path
           source)
  | Ok pool ->
      let started = Unix.gettimeofday () in
      let migrate_result = migrate_pool pool migrator spec.Db.rds_kind in
      record_init telemetry spec.Db.rds_kind spec.Db.rds_migrate_phase
        started migrate_result;
      (match migrate_result with
       | Ok () -> Ok pool
       | Error source ->
           pool_close pool;
           Error
             (Printf.sprintf "failed to migrate %s at %s: %s"
                spec.Db.rds_label path source))

let spec_of_kind kind =
  List.find
    (fun (spec : Db.runtime_db_spec) -> spec.Db.rds_kind = kind)
    Db.runtime_db_specs

let open_db_kind config kind migrator telemetry =
  open_runtime_db config (spec_of_kind kind) migrator telemetry

let open_state_db config migrator telemetry =
  open_db_kind config Db.Db_state migrator telemetry

let open_logs_db config migrator telemetry =
  open_db_kind config Db.Db_logs migrator telemetry

let open_thread_history_db config migrator telemetry =
  open_db_kind config Db.Db_thread_history migrator telemetry

let open_memories_v2_db config =
  open_db_kind config Db.Db_memories_v2 (runtime_migrator Db.Db_memories)
    None

let open_read_only_pool config path busy_timeout_ms =
  let* () = prepare_logs_directory config path in
  if not (Sys.file_exists path) then
    Error ("unable to open database file: " ^ path)
  else
    Ok
      (make_pool ~path ~max_connections:1
         ~busy_timeout_ms:(Option.value busy_timeout_ms ~default:5000)
         ~read_only:true)

let open_legacy_logs_for_cleanup config =
  match config_legacy_logs_db_path config with
  | None -> Ok None
  | Some path ->
      if not (Sys.file_exists path) then Ok None
      else
        let* is_nfs = config_is_nfs config in
        if config.config_enforce_delete_on_nfs && is_nfs then Ok None
        else
          Ok
            (Some
               (make_pool ~path ~max_connections:1 ~busy_timeout_ms:0
                  ~read_only:false))

(* Held writer/reader session on a pool path (BEGIN IMMEDIATE /
   EXCLUSIVE holders in the upstream tests). *)
type held_connection = { held_session : Db.sqlite_session; held_path : string }

let held_open ?busy_timeout_ms pool =
  { held_session =
      Db.sqlite_session_open
        ~busy_timeout_ms:
          (Option.value busy_timeout_ms ~default:pool.pool_busy_timeout_ms)
        pool.pool_path;
    held_path = pool.pool_path }

let held_exec held sql = Db.sqlite_session_exec held.held_session sql

let held_begin_immediate held =
  held_exec held "BEGIN IMMEDIATE;" |> Result.map ignore

let held_begin_exclusive held =
  held_exec held "BEGIN EXCLUSIVE;" |> Result.map ignore

let held_rollback held = held_exec held "ROLLBACK;" |> Result.map ignore
let held_commit held = held_exec held "COMMIT;" |> Result.map ignore
let held_close held = Db.sqlite_session_close held.held_session

(* ---------- sqlite/private.rs + rollout_images.rs ---------- *)

type private_access = Private_read | Private_write | Private_create | Private_export

type private_db_path = { private_path : string }

let private_db_open path create =
  let directory = Filename.dirname path in
  let create_directory =
    if create then
      try
        Unix.mkdir directory 0o700;
        Ok ()
      with
      | Unix.Unix_error (Unix.EEXIST, _, _) -> Ok ()
      | Unix.Unix_error (e, _, _) -> Error (Unix.error_message e)
    else Ok ()
  in
  let* () = create_directory in
  let* () =
    match Unix.lstat directory with
    | st ->
        if st.Unix.st_kind <> Unix.S_DIR || st.Unix.st_perm land 0o077 <> 0
        then Error "SQLite directory must be private"
        else check_acl_deny_only directory
    | exception Unix.Unix_error (Unix.ENOENT, _, _) ->
        Error ("NotFound: " ^ directory)
    | exception Unix.Unix_error (e, _, _) -> Error (Unix.error_message e)
  in
  let* () =
    if create && not (Sys.file_exists path) then begin
      let temporary, oc =
        Filename.open_temp_file ~mode:[ Open_binary ] ~temp_dir:directory
          ".private-db-" ".tmp"
      in
      close_out oc;
      Unix.chmod temporary 0o600;
      (try Unix.link temporary path
       with Unix.Unix_error (Unix.EEXIST, _, _) -> ());
      (try Sys.remove temporary with _ -> ());
      Ok ()
    end
    else Ok ()
  in
  let rec check = function
    | [] ->
        (* The guard pins the resolved path: removing a junction /
           symlink alias afterwards cannot break the open. *)
        Ok
          { private_path =
              (try Unix.realpath path with _ -> path) }
    | suffix :: rest -> (
        let candidate = path ^ suffix in
        match Unix.lstat candidate with
        | exception Unix.Unix_error (Unix.ENOENT, _, _) when suffix <> "" ->
            check rest
        | exception Unix.Unix_error (Unix.ENOENT, _, _) ->
            Error ("NotFound: " ^ candidate)
        | exception Unix.Unix_error (e, _, _) ->
            Error (Unix.error_message e ^ ": " ^ candidate)
        | st ->
            if st.Unix.st_kind <> Unix.S_REG then
              Error "expected a regular SQLite file"
            else if st.Unix.st_perm land 0o077 <> 0 || st.Unix.st_nlink > 1
            then Error "SQLite file must be private"
            else
              let* () = check_acl_deny_only candidate in
              check rest)
  in
  check [ ""; "-journal"; "-wal"; "-shm" ]

let private_open_pool config guarded access =
  let path = guarded.private_path in
  let policy_result =
    if access = Private_export then Ok Db.Journal_require_delete
    else
      let* is_nfs = database_is_on_nfs config path in
      if is_nfs then
        let file_len =
          try (Unix.stat path).Unix.st_size with _ -> 0
        in
        if file_len <> 0 then
          match nfs_needs_migration path with
          | Ok true ->
              Error
                (Printf.sprintf
                   "Private SQLite database %s requires DELETE journaling \
                    on NFS. Close all clients and convert it to DELETE on \
                    a local filesystem."
                   path)
          | Ok false -> Ok Db.Journal_require_delete
          | Error e -> Error e
        else Ok Db.Journal_require_delete
      else Ok Db.Journal_initialize_wal
  in
  let* policy = policy_result in
  if access = Private_read then open_read_only_pool config path (Some 5000)
  else
    connect_read_write_pool config path policy Db.Database_private_images
      None None

let image_directory_name = "rollout-images"
let image_filename = "images_1.sqlite"

let image_db_path home =
  Filename.concat (Filename.concat home image_directory_name) image_filename

let standalone_config home =
  config_new ~sqlite_home:(absolute_path home) ~enforce_delete_on_nfs:true

type image_owner = { image_session_id : string; image_thread_id : string }

type image_db = { image_pool : pool; image_home : string }

let image_db_open home config access =
  let create = access = Private_create || access = Private_export in
  let* guarded = private_db_open (image_db_path home) create in
  let* pool = private_open_pool config guarded access in
  let schema_version =
    if create then Ok 1
    else
      match pool_scalar pool "PRAGMA schema_version;" with
      | Ok (Some value) -> Ok (int_of_string value)
      | Ok None -> Ok 0
      | Error e -> Error ("Other: " ^ e)
  in
  match schema_version with
  | Error e ->
      pool_close pool;
      Error e
  | Ok 0 when not create ->
      pool_close pool;
      Error "NotFound: image database is empty"
  | Ok _ ->
      if access = Private_read then Ok { image_pool = pool; image_home = home }
      else
        (match
           migrate_pool pool
             (runtime_migrator Db.Db_rollout_images)
             Db.Db_rollout_images
         with
         | Ok () -> Ok { image_pool = pool; image_home = home }
         | Error e ->
             pool_close pool;
             Error ("Other: " ^ e))

let image_db_create home config = image_db_open home config Private_create

let image_db_open_read_only home =
  let config = standalone_config home in
  match image_db_open home config Private_read with
  | Ok db -> Ok db
  | Error error ->
      let journal = image_db_path home ^ "-journal" in
      if starts_with "Other:" error && Sys.file_exists journal then
        (* First reader after a crash recovers a hot journal
           through a writer open, then reads. *)
        match image_db_open home config Private_write with
        | Ok writer ->
            pool_close writer.image_pool;
            image_db_open home config Private_read
        | Error e -> Error e
      else Error error

let image_db_close db = pool_close db.image_pool

type image_write = {
  write_session : Db.sqlite_session;
  write_owner : image_owner;
}

let image_start_write db owner =
  let session =
    Db.sqlite_session_open ~busy_timeout_ms:5000 ~synchronous:"EXTRA"
      db.image_pool.pool_path
  in
  match Db.sqlite_session_exec session "BEGIN IMMEDIATE;" with
  | Ok _ -> Ok { write_session = session; write_owner = owner }
  | Error e ->
      Db.sqlite_session_close session;
      Error e

let image_write_store write digest bytes =
  let sql =
    Printf.sprintf
      "INSERT INTO images (digest, bytes) VALUES (%s, x'%s') ON \
       CONFLICT(digest) DO UPDATE SET bytes = excluded.bytes WHERE \
       images.bytes <> excluded.bytes;\n\
       INSERT INTO image_owners (thread_id, session_id, digest) VALUES \
       (%s, %s, %s) ON CONFLICT DO NOTHING;"
      (Db.sql_text digest) (Db.hex_encode bytes)
      (Db.sql_text write.write_owner.image_thread_id)
      (Db.sql_text write.write_owner.image_session_id)
      (Db.sql_text digest)
  in
  Db.sqlite_session_exec write.write_session sql |> Result.map ignore

let image_write_commit write =
  let result =
    Db.sqlite_session_exec write.write_session "COMMIT;" |> Result.map ignore
  in
  Db.sqlite_session_close write.write_session;
  result

let image_load db owner digest limit =
  let sql =
    Printf.sprintf
      "SELECT CASE WHEN length(bytes) <= %Ld THEN hex(bytes) END FROM \
       image_owners JOIN images USING (digest) WHERE thread_id = %s AND \
       session_id = %s AND digest = %s;"
      (if limit > Int64.max_int then Int64.max_int else limit)
      (Db.sql_text owner.image_thread_id)
      (Db.sql_text owner.image_session_id) (Db.sql_text digest)
  in
  match pool_query_rows db.image_pool sql with
  | Error e -> Error ("Other: " ^ e)
  | Ok [] -> Error "NotFound: rollout does not own this image"
  | Ok ([ None ] :: _) ->
      Error "InvalidData: stored image exceeds the materialization limit"
  | Ok ([ Some hex ] :: _) ->
      let bytes = Db.hex_decode hex in
      if Db.Blake3.hash_hex bytes <> digest then
        Error "InvalidData: image digest mismatch"
      else Ok bytes
  | Ok _ -> Error "Other: image load row shape"

let has_thread_images home thread_ids =
  match image_db_open_read_only home with
  | Error error when starts_with "NotFound:" error -> Ok false
  | Error e -> Error e
  | Ok db ->
      let values =
        String.concat "," (List.map Db.sql_text thread_ids)
      in
      let result =
        pool_scalar db.image_pool
          (Printf.sprintf
             "SELECT EXISTS(SELECT 1 FROM image_owners WHERE thread_id IN \
              (%s));"
             (if values = "" then "NULL" else values))
      in
      pool_close db.image_pool;
      (match result with
       | Ok (Some "1") -> Ok true
       | Ok _ -> Ok false
       | Error e -> Error e)

let image_db_open_for_deletion home config thread_ids =
  match has_thread_images home thread_ids with
  | Error e -> Error e
  | Ok false -> Ok None
  | Ok true -> (
      match image_db_open home config Private_write with
      | Error e -> Error e
      | Ok db ->
          let values = String.concat "," (List.map Db.sql_text thread_ids) in
          let session =
            Db.sqlite_session_open ~busy_timeout_ms:5000
              ~synchronous:"EXTRA" db.image_pool.pool_path
          in
          let result =
            Db.sqlite_session_exec session
              (Printf.sprintf
                 "BEGIN IMMEDIATE;\n\
                  UPDATE image_owners SET session_id = session_id WHERE \
                  (thread_id, session_id, digest) = (SELECT thread_id, \
                  session_id, digest FROM image_owners WHERE thread_id IN \
                  (%s) LIMIT 1);\n\
                  ROLLBACK;"
                 values)
          in
          Db.sqlite_session_close session;
          (match result with
           | Ok _ -> Ok (Some db)
           | Error e ->
               pool_close db.image_pool;
               Error e))

let image_delete_thread_images db thread_ids =
  let values = String.concat "," (List.map Db.sql_text thread_ids) in
  let session =
    Db.sqlite_session_open ~busy_timeout_ms:5000 ~synchronous:"EXTRA"
      db.image_pool.pool_path
  in
  let result =
    Db.sqlite_session_exec session
      (Printf.sprintf
         "BEGIN IMMEDIATE;\n\
          DELETE FROM image_owners WHERE thread_id IN (%s);\n\
          SELECT changes();\n\
          COMMIT;"
         values)
  in
  Db.sqlite_session_close session;
  match result with
  | Ok out -> Ok (String.trim out <> "0" && String.trim out <> "")
  | Error e -> Error e

type feedback_images = {
  mutable feedback_bytes : (string * string) list;
  mutable feedback_owners : (image_owner * string list) list;
}

let feedback_images_new () = { feedback_bytes = []; feedback_owners = [] }

let feedback_images_include feedback source owner digest remaining =
  let limit =
    match List.assoc_opt digest feedback.feedback_bytes with
    | Some bytes -> String.length bytes
    | None -> !remaining
  in
  match image_load source owner digest (Int64.of_int limit) with
  | Error e -> Error e
  | Ok bytes ->
      if not (List.mem_assoc digest feedback.feedback_bytes) then begin
        remaining := !remaining - String.length bytes;
        feedback.feedback_bytes <-
          (digest, bytes) :: feedback.feedback_bytes
      end;
      let digests =
        Option.value (List.assoc_opt owner feedback.feedback_owners)
          ~default:[]
      in
      if not (List.mem digest digests) then
        feedback.feedback_owners <-
          (owner, digest :: digests)
          :: List.remove_assoc owner feedback.feedback_owners;
      Ok ()

let feedback_images_into_database feedback max_bytes =
  if feedback.feedback_bytes = [] then Ok None
  else
    let home =
      let rec make attempt =
        let dir =
          Filename.concat (Filename.get_temp_dir_name ())
            (Printf.sprintf "occx-feedback-images-%d-%d" (Unix.getpid ())
               attempt)
        in
        try
          Unix.mkdir dir 0o700;
          dir
        with Unix.Unix_error (Unix.EEXIST, _, _) -> make (attempt + 1)
      in
      make 0
    in
    match image_db_open home (standalone_config home) Private_export with
    | Error e -> Error e
    | Ok db ->
        let rec write_owners = function
          | [] -> Ok ()
          | (owner, digests) :: rest -> (
              match image_start_write db owner with
              | Error e -> Error e
              | Ok write ->
                  let rec store = function
                    | [] -> image_write_commit write
                    | digest :: rest -> (
                        match
                          image_write_store write digest
                            (List.assoc digest feedback.feedback_bytes)
                        with
                        | Ok () -> store rest
                        | Error e -> Error e)
                  in
                  (match store digests with
                   | Ok () -> write_owners rest
                   | Error e -> Error e))
        in
        let result = write_owners feedback.feedback_owners in
        pool_close db.image_pool;
        (match result with
         | Error e -> Error e
         | Ok () ->
             let path = image_db_path home in
             let size = (Unix.stat path).Unix.st_size in
             if size > max_bytes then
               Error "Other: image database exceeds the feedback size limit"
             else
               let ic = open_in_bin path in
               let bytes = really_input_string ic (in_channel_length ic) in
               close_in ic;
               Ok (Some bytes))
