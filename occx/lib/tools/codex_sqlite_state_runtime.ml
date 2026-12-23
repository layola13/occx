(* SQLite state-runtime body (tools side): the effect
   semantics beneath Codex_goals_sqlite_pool, transcribed
   1:1 from upstream state/src/sqlite.rs,
   state/src/sqlite/{connection,busy_retry,validation,
   nfs,private}.rs, state/src/migrations.rs and the
   embedded migration inventories under state/*_migrations.
   Registration/decision body only: no database is opened,
   no file is touched (hard rule to 2026-12-24 07:36 CST).
   Owner lines wire the real sqlx-equivalent driver against
   these ordered steps, wordings and bounds.

   ococ reuse (copy-style, no ocaml_opencode_lib link):
   Codex_goals_sqlite_pool runtime-db specs, journal
   policies, pool configs and busy-retry delays are reused
   unchanged; ococ lib/sqlite_store.ml carries opencode
   store semantics and is not reused.  All 1:1 copied
   first, masking later; no credential values anywhere. *)

module Pool = Codex_goals_sqlite_pool

(* ---- sqlite.rs: SqliteConfig identity ---- *)

(* Equality ignores operational state: directory locks,
   cached NFS probes and quick-check history are not part
   of configuration equality.  Only sqlite_home,
   enforce_delete_on_nfs and the local-logs path compare. *)
type sqlite_config = {
  sqlite_home : string;
  local_logs_dir : string option;
  enforce_delete_on_nfs : bool;
  is_nfs_probe : bool option ref;
  logs_is_nfs_probe : bool option ref;
  quick_checked_file_ids : string list ref;
}

let sqlite_config_new ~sqlite_home ~enforce_delete_on_nfs =
  {
    sqlite_home;
    local_logs_dir = None;
    enforce_delete_on_nfs;
    is_nfs_probe = ref None;
    logs_is_nfs_probe = ref None;
    quick_checked_file_ids = ref [];
  }

(* Deprecated from_sqlite_home and new_for_testing both
   resolve to enforcement off; new_for_testing_on_nfs
   pre-seeds the home probe to true. *)
let sqlite_config_from_home sqlite_home =
  sqlite_config_new ~sqlite_home ~enforce_delete_on_nfs:false

let sqlite_config_for_testing_on_nfs sqlite_home =
  let config = sqlite_config_from_home sqlite_home in
  config.is_nfs_probe := Some true;
  config

let sqlite_config_equal a b =
  a.sqlite_home = b.sqlite_home
  && a.enforce_delete_on_nfs = b.enforce_delete_on_nfs
  && a.local_logs_dir = b.local_logs_dir

let enable_delete_mode_on_nfs config enabled =
  { config with enforce_delete_on_nfs = enabled }

(* Selecting a logs directory touches nothing until its
   database opens; the logs NFS probe is reset. *)
let with_local_logs_home config home =
  {
    config with
    local_logs_dir = Some home;
    logs_is_nfs_probe = ref None;
  }

let logs_home config =
  match config.local_logs_dir with
  | Some home -> home
  | None -> config.sqlite_home

(* with_state_home_from: launch home/probes/quick-check
   history win; refreshed logs dir + enforcement win;
   logs probe resets; the combined log dir is validated. *)
let with_state_home_from refreshed launch =
  {
    launch with
    local_logs_dir = refreshed.local_logs_dir;
    logs_is_nfs_probe = ref None;
    enforce_delete_on_nfs = refreshed.enforce_delete_on_nfs;
  }

(* ---- validate_log_dir ---- *)

let sidecar_suffixes = [ ""; "-wal"; "-shm"; "-journal" ]

let basename path =
  match String.rindex_opt path '/' with
  | Some i -> String.sub path (i + 1) (String.length path - i - 1)
  | None -> path

let ancestors path =
  let rec go acc p =
    match String.rindex_opt p '/' with
    | Some 0 -> "/" :: p :: acc
    | Some i -> go (p :: acc) (String.sub p 0 i)
    | None -> p :: acc
  in
  go [] path

(* Reject a log_dir that is, or sits under, any runtime
   database file or sidecar: SQLite could not create the
   database or its -wal/-shm/-journal next to it.  The
   upstream check resolves only matching parents (the
   sqlite home may not exist yet) and compares physical
   parents; here physical_parent is injected. *)
let validate_log_dir config ~log_dir ~physical_parent =
  let conflicts db_path =
    List.exists
      (fun suffix ->
        let candidate = db_path ^ suffix in
        List.exists
          (fun ancestor ->
            basename ancestor = basename candidate
            && (ancestor = candidate
               || physical_parent ancestor
                  = physical_parent candidate))
          (ancestors log_dir))
      sidecar_suffixes
  in
  let db_paths =
    List.map
      (fun spec ->
        Pool.db_path spec ~sqlite_home:config.sqlite_home
          ~logs_home:(Some (logs_home config)))
      Pool.runtime_dbs
  in
  match List.find_opt conflicts db_paths with
  | Some path ->
      Error
        ( "InvalidInput",
          Printf.sprintf "log_dir conflicts with database file %s"
            path )
  | None -> Ok ()

(* ---- NFS probes and journal policy ---- *)

(* probe_nfs: OnceCell get_or_try_init over a blocking
   is_nfs(home); a failed probe is not cached. *)
let probe_nfs cell ~probe =
  match !cell with
  | Some value -> Ok value
  | None -> (
      match probe () with
      | Ok value ->
          cell := Some value;
          Ok value
      | Error _ as error -> error)

let journal_policy config ~is_nfs =
  Pool.journal_mode_policy ~is_nfs
    ~enforce_delete_on_nfs:config.enforce_delete_on_nfs

(* prefers_rollback_journal swallows probe errors to
   false (is_ok_and). *)
let prefers_rollback_journal config ~probe =
  match probe_nfs config.is_nfs_probe ~probe with
  | Ok is_nfs ->
      Pool.journal_prefers_rollback (journal_policy config ~is_nfs)
  | Error _ -> false

(* database_is_on_nfs routes by parent directory: logs
   home probe, sqlite home probe, else a fresh probe. *)
type nfs_probe_source = Logs_probe | Home_probe | Fresh_probe

let nfs_probe_source config ~db_parent =
  if config.local_logs_dir <> None && db_parent = logs_home config
  then Logs_probe
  else if db_parent = config.sqlite_home then Home_probe
  else Fresh_probe

(* ---- runtime db paths / reclamation ---- *)

let runtime_db_paths config =
  List.map
    (fun spec ->
      ( spec.Pool.label,
        Pool.db_path spec ~sqlite_home:config.sqlite_home
          ~logs_home:(Some (logs_home config)),
        spec.Pool.background_reclamation ))
    Pool.runtime_dbs

let legacy_logs_db_path config =
  let legacy = config.sqlite_home ^ "/logs_2.sqlite" in
  let current = logs_home config ^ "/logs_2.sqlite" in
  if legacy <> current then Some legacy else None

(* Reclamation covers background_reclamation specs (logs)
   plus the legacy logs path when it differs. *)
let reclamation_db_paths config =
  List.filter (fun (_, _, reclaim) -> reclaim)
    (runtime_db_paths config)
  @ (match legacy_logs_db_path config with
     | Some path -> [ ("legacy log DB", path, true) ]
     | None -> [])

(* ---- open_runtime_db ordering ---- *)

type open_step =
  | Prepare_logs_directory
  | Probe_database_nfs
  | Prepare_nfs_migration_lock
  | Connect_read_write_pool
  | Quick_check_once
  | Record_open_telemetry
  | Migrate_in_transaction
  | Record_migrate_telemetry
  | Close_pool_on_migrate_error

(* open phase telemetry wraps pool open; migrate phase
   wraps migrate; a migrate error closes the pool before
   RuntimeDbInitError(label, "migrate", path) surfaces.
   An open error surfaces as (label, "open", path). *)
let open_runtime_db_steps ~require_delete =
  [ Prepare_logs_directory; Probe_database_nfs ]
  @ (if require_delete then [ Prepare_nfs_migration_lock ] else [])
  @ [
      Connect_read_write_pool;
      Quick_check_once;
      Record_open_telemetry;
      Migrate_in_transaction;
      Record_migrate_telemetry;
    ]

let runtime_db_init_error ~label ~phase ~path =
  Printf.sprintf "%s %s failed for %s" label phase path

(* prepare_logs_directory only fires for the logs db path
   itself: login/logout load config without opening
   SQLite, and an unavailable log_dir must not block
   them. *)
let prepare_logs_directory_applies config ~path =
  config.local_logs_dir <> None
  && path = logs_home config ^ "/logs_2.sqlite"

(* ---- pool shapes beyond the runtime pool ---- *)

type pool_shape = {
  max_connections : int;
  max_lifetime_secs : int option;
  idle_timeout_secs : int option;
  test_before_acquire : bool;
  create_if_missing : bool;
  read_only : bool;
  in_memory : bool;
  busy_timeout_secs : int option;
  pragmas : (string * string) list;
  log_statements_off : bool;
}

(* open_in_memory_pool: sole connection kept alive,
   checkout ping disabled so a cancelled acquire cannot
   discard the connection and its database. *)
let in_memory_pool_shape =
  {
    max_connections = 1;
    max_lifetime_secs = None;
    idle_timeout_secs = None;
    test_before_acquire = false;
    create_if_missing = false;
    read_only = false;
    in_memory = true;
    busy_timeout_secs = None;
    pragmas = [ ("temp_store", "MEMORY") ];
    log_statements_off = true;
  }

(* open_read_only_pool: never creates or modifies;
   busy_timeout only when the caller supplies one. *)
let read_only_pool_shape ~busy_timeout_secs =
  {
    max_connections = 1;
    max_lifetime_secs = None;
    idle_timeout_secs = None;
    test_before_acquire = true;
    create_if_missing = false;
    read_only = true;
    in_memory = false;
    busy_timeout_secs;
    pragmas = [];
    log_statements_off = true;
  }

(* open_legacy_logs_for_cleanup: no create/migrate/
   rebuild, zero busy timeout, skipped entirely when
   DELETE enforcement is active on NFS. *)
type legacy_logs_cleanup =
  | Cleanup_no_legacy_path
  | Cleanup_missing_file
  | Cleanup_skipped_enforced_nfs
  | Cleanup_open of pool_shape

let legacy_logs_cleanup config ~legacy_exists ~is_nfs =
  match legacy_logs_db_path config with
  | None -> Cleanup_no_legacy_path
  | Some _ when not legacy_exists -> Cleanup_missing_file
  | Some _ when config.enforce_delete_on_nfs && is_nfs ->
      Cleanup_skipped_enforced_nfs
  | Some _ ->
      Cleanup_open
        {
          (read_only_pool_shape ~busy_timeout_secs:(Some 0)) with
          read_only = false;
        }

(* Runtime writable options: create_if_missing only for
   DatabaseKind::Runtime (private images pre-create the
   file), synchronous NORMAL baseline, statements off. *)
let read_write_options ~kind =
  ( (match kind with
     | Pool.Runtime_db -> true
     | Pool.Private_images_db -> false),
    Pool.Synchronous_normal,
    true )

(* ---- validation.rs: quick_check ---- *)

type quick_check_outcome =
  | Quick_complete
  | Quick_incomplete
  | Quick_corrupted_needs_fixed
  | Quick_skipped

let quick_check_budget_ms = 100
let quick_check_progress_ops = 1000
let quick_check_sql = "PRAGMA quick_check(1)"

(* Each file identity is attempted at most once per
   shared config; the attempt is recorded before
   validation, including failed/cancelled checks. *)
let quick_check_claim config ~file_id =
  if List.mem file_id !(config.quick_checked_file_ids) then
    Quick_skipped
  else begin
    config.quick_checked_file_ids :=
      file_id :: !(config.quick_checked_file_ids);
    Quick_incomplete (* placeholder until the check runs *)
  end

(* quick_check(1) returns "ok" or the first corruption
   finding; a progress handler every 1000 ops enforces
   the deadline; timeouts/other errors are Incomplete,
   a corruption-class error is CorruptedNeedsFixed. *)
let quick_check_classify ~result ~is_corruption_error =
  match result with
  | Ok "ok" -> Quick_complete
  | Ok _ -> Quick_corrupted_needs_fixed
  | Error _ when is_corruption_error -> Quick_corrupted_needs_fixed
  | Error _ -> Quick_incomplete

(* Corruption handling in connect_read_write_pool:
   error log + telemetry, then BackupAndRebuild closes
   the pool, backs up, warns per backup, and reconnects
   under retry_on_busy; Unavailable keeps the pool.
   A validation Err closes the pool and propagates. *)
type corruption_action =
  | Keep_pool
  | Close_backup_rebuild_reconnect
  | Close_and_propagate_validation_error

let corruption_action ~outcome ~recovery =
  match outcome with
  | Quick_corrupted_needs_fixed -> (
      match recovery with
      | Pool.Backup_and_rebuild -> Close_backup_rebuild_reconnect
      | Pool.Recovery_unavailable -> Keep_pool)
  | Quick_complete | Quick_incomplete | Quick_skipped -> Keep_pool

let corruption_detected_log = "SQLite quick check detected corruption"

let preserved_corrupt_warning =
  "Preserved corrupt SQLite database before rebuilding"

(* ---- nfs.rs: prepare_database ---- *)

let nfs_migration_lock_retry_ms = 100

(* Lock deadline is DEFAULT_BUSY_TIMEOUT (5s) of 100ms
   WouldBlock retries; other lock errors propagate. *)
let nfs_lock_decision ~would_block ~elapsed_ms =
  if would_block && elapsed_ms < Pool.default_busy_timeout_secs * 1000
  then `Retry_after_ms nfs_migration_lock_retry_ms
  else if would_block then `Give_up
  else `Propagate

(* Opening state first migrates every runtime db in the
   same home (lazy dbs included, resuming interrupted
   cutovers); any other path migrates only itself.  A
   separate logs directory is locked at its own open. *)
let nfs_migration_paths config ~path =
  let state_path = config.sqlite_home ^ "/state_5.sqlite" in
  if path = state_path then
    List.filter_map
      (fun (_, db_path, _) ->
        let parent =
          match String.rindex_opt db_path '/' with
          | Some i -> String.sub db_path 0 i
          | None -> ""
        in
        if parent = config.sqlite_home then Some db_path else None)
      (runtime_db_paths config)
  else [ path ]

(* Migration failure must not trigger backup-and-rebuild:
   the wording names the resume action, with a distinct
   action for a configured log directory. *)
let nfs_migration_failure config ~path ~error =
  let action =
    if config.local_logs_dir <> None
       && path = logs_home config ^ "/logs_2.sqlite"
    then
      "migrate the configured log directory separately. codex \
       migrate-nfs-db skips log_dir overrides"
    else "rerun codex migrate-nfs-db"
  in
  Printf.sprintf
    "required NFS database migration failed for %s: %s. Stop Codex \
     instances on all hosts and %s"
    path error action

let nfs_migrated_log = "Migrated NFS database to DELETE journaling"

let nfs_no_parent_error = "database path has no parent directory"

(* macOS group-access preservation: same gid, or group
   and other permission bits identical. *)
let group_access_preserved ~mode ~source_gid ~replacement_gid =
  source_gid = replacement_gid
  || (mode lsr 3) land 0o7 = mode land 0o7

let group_preservation_error =
  "automatic migration cannot preserve the database group permissions"

(* ---- private.rs: private databases ---- *)

type private_access = Access_read | Access_write | Access_create
  | Access_export

let private_directory_mode = 0o700
let private_file_mode = 0o600
let private_sidecar_suffixes = [ ""; "-journal"; "-wal"; "-shm" ]

type private_path_check =
  | Private_ok
  | Private_directory_not_private
  | Private_expected_regular_file
  | Private_file_not_private
  | Private_acl_grants_access
  | Private_acl_not_preservable

let private_check_wording = function
  | Private_ok -> ""
  | Private_directory_not_private -> "SQLite directory must be private"
  | Private_expected_regular_file -> "expected a regular SQLite file"
  | Private_file_not_private -> "SQLite file must be private"
  | Private_acl_grants_access ->
      "private SQLite paths must not grant access through an ACL"
  | Private_acl_not_preservable ->
      "automatic migration cannot preserve extended ACLs. Restrict \
       access to the database directory before explicit migration \
       and restore the ACLs before reopening access"

(* Unix: directory created 0700 (AlreadyExists tolerated),
   then symlink_metadata must show a dir with no group/
   other bits; existing permissions are never changed.
   Each existing file/sidecar must be regular, mode
   without group/other bits, nlink = 1.  Missing sidecars
   are skipped (another connection may remove a journal
   mid-check); a missing main file is an error unless
   create pre-created it via temp persist_noclobber. *)
let private_directory_decision ~is_dir ~mode =
  if is_dir && mode land 0o077 = 0 then Private_ok
  else Private_directory_not_private

let private_file_decision ~is_file ~mode ~nlink =
  if not is_file then Private_expected_regular_file
  else if mode land 0o077 <> 0 || nlink > 1 then
    Private_file_not_private
  else Private_ok

(* macOS ACL policy: DenyOnly for private paths (every
   extended entry must be ACL_EXTENDED_DENY = 2, type
   0x100; ENOENT means no ACL, first out-of-bounds index
   is EINVAL); NoEntries for automatic migration. *)
let acl_type_extended = 0x100
let acl_extended_deny = 2

type acl_policy = Acl_deny_only | Acl_no_entries

let acl_entry_decision policy ~tag =
  match policy with
  | Acl_no_entries -> Private_acl_not_preservable
  | Acl_deny_only ->
      if tag = acl_extended_deny then Private_ok
      else Private_acl_grants_access

(* Private open_pool policy: Export always RequireDelete
   (single-file replay); NFS non-empty needing migration
   bails verbatim (never auto-migrate: a backup would
   survive deletion); NFS otherwise RequireDelete; local
   InitializeWal.  Read goes read-only with the default
   5s busy timeout; writes use PrivateImages kind
   (FULL auto-vacuum, no recovery). *)
let private_pool_policy ~access ~is_nfs ~file_len
    ~needs_migration =
  match access with
  | Access_export -> Ok Pool.Require_delete
  | _ when is_nfs && file_len <> 0 && needs_migration ->
      Error
        "Private SQLite database %s requires DELETE journaling on \
         NFS. Close all clients and convert it to DELETE on a \
         local filesystem."
  | _ when is_nfs -> Ok Pool.Require_delete
  | _ -> Ok Pool.Initialize_wal

(* ---- busy_retry.rs precision ---- *)

(* Extended busy codes: SQLITE_BUSY 5, RECOVERY 5|1<<8,
   SNAPSHOT 5|2<<8, TIMEOUT 5|3<<8.  Only received BUSY
   errors retry; cancellation never retries (a commit
   whose result was not received may have succeeded). *)
let sqlite_busy = 5
let sqlite_busy_recovery = 5 lor (1 lsl 8)
let sqlite_busy_snapshot = 5 lor (2 lsl 8)
let sqlite_busy_timeout_code = 5 lor (3 lsl 8)

let is_busy_extended code =
  List.mem code
    [
      sqlite_busy;
      sqlite_busy_recovery;
      sqlite_busy_snapshot;
      sqlite_busy_timeout_code;
    ]

(* retry_when: attempts = 1 + delays [100ms; 200ms];
   the operation must drop/roll back its transaction
   before returning so BUSY_SNAPSHOT restarts fresh. *)
let busy_retry_max_attempts = 1 + List.length Pool.busy_retry_delays_ms

let busy_retry_next_delay ~attempt_index ~is_busy =
  if not is_busy then None
  else List.nth_opt Pool.busy_retry_delays_ms attempt_index

(* begin_immediate retries admission only, never an
   already-started transaction or external effects;
   writer slot is acquired before any read snapshot. *)
let begin_immediate_sql = "BEGIN IMMEDIATE"

(* Standalone write retry replays exactly the same bound
   inputs with the same persistence flag; RETURNING
   writes decode the row inside BEGIN IMMEDIATE and
   expose it only after commit. *)
type write_retry_shape =
  | Standalone_autocommit_replay
  | Returning_inside_immediate
  | Optional_returning_inside_immediate

(* ---- migrations.rs ---- *)

(* runtime_migrator: ignore_missing = true so an older
   binary opens a newer-migrated database; known versions
   still checksum-validate. *)
type migrator_shape = {
  ignore_missing : bool;
  locking : bool;
  no_tx : bool;
  table_name : string;
}

let runtime_migrator_shape base = { base with ignore_missing = true }

(* migrate(): version checks + changes share one
   transaction under retry_on_busy (sqlx SQLite lock is
   a no-op); rollback on run_migrations error, commit
   otherwise.  A current schema needs only a read lock. *)
type migrate_outcome =
  | Migrate_committed
  | Migrate_rolled_back
  | Migrate_retry_busy

(* run_migrations second pass only on VersionMismatch:
   applied checksums are re-adopted when they match
   under either line ending (CRLF vs LF embedded SQL);
   a true mismatch re-raises VersionMismatch(version). *)
let opposite_line_endings sql =
  let buf = Buffer.create (String.length sql + 16) in
  if String.contains sql '\r' then begin
    String.iter
      (fun c -> if c <> '\r' then Buffer.add_char buf c)
      sql;
    Buffer.contents buf
  end
  else begin
    String.iter
      (fun c ->
        if c = '\n' then Buffer.add_string buf "\r\n"
        else Buffer.add_char buf c)
      sql;
    Buffer.contents buf
  end

let checksum_matches ~embedded ~alternate ~applied =
  embedded = applied || alternate = applied

(* State-db recency repair: version 38 recorded with the
   version-39 checksum (and no 39 applied) is rewritten
   in place, keeping its checksum, before re-running. *)
let recency_repair_sql =
  "UPDATE _sqlx_migrations SET version = 39, description = ? WHERE \
   version = 38"

let recency_repair_applies ~is_state ~applied_versions
    ~checksum_38_matches_39 =
  is_state
  && not (List.mem 39 applied_versions)
  && List.mem 38 applied_versions
  && checksum_38_matches_39

(* Embedded migration inventories, verbatim filenames in
   version order (mechanically listed from upstream;
   regenerate + byte-compare registered, do not
   hand-edit). *)
let state_migrations =
  [
    "0001_threads.sql";
    "0002_logs.sql";
    "0003_logs_thread_id.sql";
    "0004_thread_dynamic_tools.sql";
    "0005_threads_cli_version.sql";
    "0006_memories.sql";
    "0007_threads_first_user_message.sql";
    "0008_backfill_state.sql";
    "0009_stage1_outputs_rollout_slug.sql";
    "0010_logs_process_id.sql";
    "0011_logs_partition_prune_indexes.sql";
    "0012_logs_estimated_bytes.sql";
    "0013_threads_agent_nickname.sql";
    "0014_agent_jobs.sql";
    "0015_agent_jobs_max_runtime_seconds.sql";
    "0016_memory_usage.sql";
    "0017_phase2_selection_flag.sql";
    "0018_phase2_selection_snapshot.sql";
    "0019_thread_dynamic_tools_defer_loading.sql";
    "0020_threads_model_reasoning_effort.sql";
    "0021_thread_spawn_edges.sql";
    "0022_threads_agent_path.sql";
    "0023_drop_logs.sql";
    "0024_remote_control_enrollments.sql";
    "0025_thread_timestamps_millis.sql";
    "0026_thread_dynamic_tools_namespace.sql";
    "0027_threads_cwd_sort_indexes.sql";
    "0028_device_key_bindings.sql";
    "0029_thread_goals.sql";
    "0030_threads_thread_source.sql";
    "0031_drop_device_key_bindings.sql";
    "0032_threads_preview.sql";
    "0033_thread_goal_stopped_statuses.sql";
    "0034_drop_thread_goals.sql";
    "0035_drop_memory_tables.sql";
    "0036_threads_visible_sort_indexes.sql";
    "0037_remote_control_enrollments_enabled.sql";
    "0038_external_agent_config_imports.sql";
    "0039_threads_recency_at.sql";
    "0040_threads_history_mode.sql";
    "0041_threads_name.sql";
    "0042_drop_agent_jobs.sql";
    "0043_threads_is_pinned.sql";
    "0044_external_agent_config_imports_provider_id.sql";
    "0045_threads_section.sql";
    "0046_threads_section_order.sql";
    "0047_rollout_migration_state.sql";
    "0048_thread_section_appearance.sql";
    "0049_projects.sql";
    "0050_threads_section_empty_preview_indexes.sql";
    "0051_thread_artifacts.sql";
    "0052_projects_recency.sql";
    "0053_threads_originator.sql";
    "0054_threads_daybreak_enabled.sql";
    "0055_thread_attachments.sql";
    "0056_threads_creator_identity.sql";
    "0057_cleanup_guardian_thread_metadata.sql";
    "0058_threads_archive_sort_indexes.sql";
    "0059_thread_attachment_reverse_lookup.sql";
    "0060_guardian_review_feedback.sql";
    "0061_thread_read_state.sql";
    "0062_threads_attached_parent.sql";
    "0063_session_model_ids.sql";
    "0064_thread_listing_indexes.sql";
  ]

let logs_migrations =
  [
    "0001_logs.sql";
    "0002_logs_feedback_log_body.sql";
  ]

let goals_migrations =
  [
    "0001_thread_goals.sql";
    "0002_thread_goal_continuation_deferrals.sql";
  ]

let memory_migrations =
  [
    "0001_memories.sql";
    "0002_consolidation_progress.sql";
  ]

let queue_migrations =
  [
    "0001_queued_items.sql";
    "0002_queued_thread_revisions.sql";
  ]

let rollout_images_migrations =
  [
    "0001_images.sql";
  ]

let thread_history_migrations =
  [
    "0001_thread_history.sql";
    "0002_thread_items_item_type.sql";
    "0003_turn_rollout_positions.sql";
    "0004_thread_items_updated_at_ordinal.sql";
    "0005_thread_realtime_items.sql";
    "0006_thread_turn_ends.sql";
    "0007_thread_item_lifecycle_timestamps.sql";
    "0008_thread_turn_root.sql";
    "0009_realtime_observation_indexes.sql";
    "0010_thread_turn_client_id.sql";
    "0011_thread_items_revision.sql";
  ]

let migration_inventory =
  [
    ("state", state_migrations);
    ("logs", logs_migrations);
    ("goals", goals_migrations);
    ("memories", memory_migrations);
    ("queue", queue_migrations);
    ("rollout_images", rollout_images_migrations);
    ("thread_history", thread_history_migrations);
  ]

let migration_total_count =
  List.fold_left (fun acc (_, names) -> acc + List.length names) 0
    migration_inventory

(* Version prefix parse: NNNN_name.sql, strictly
   increasing within each set. *)
let migration_version name =
  match String.index_opt name '_' with
  | Some i -> int_of_string_opt (String.sub name 0 i)
  | None -> None

let migrations_strictly_increasing names =
  let versions = List.filter_map migration_version names in
  List.length versions = List.length names
  &&
  let rec go = function
    | a :: (b :: _ as rest) -> a < b && go rest
    | _ -> true
  in
  go versions

let migration_inventory_well_formed =
  List.for_all
    (fun (_, names) -> migrations_strictly_increasing names)
    migration_inventory

(* ---- connection.rs precision ---- *)

(* after_connect: RequireDelete rejects any journal
   other than "delete" verbatim; delete journals get
   synchronous EXTRA on every connection.  The first
   init error during open surfaces directly (channel
   buffer 1, PoolClosed cancels sqlx retries); lazy
   connections after open keep normal sqlx handling. *)
let require_delete_error journal =
  Printf.sprintf "NFS database requires DELETE journaling, found %s"
    journal

let after_connect_sync ~policy ~journal =
  match (policy, journal) with
  | Pool.Require_delete, journal when journal <> "delete" ->
      Error (require_delete_error journal)
  | _, "delete" -> Ok (Some Pool.Synchronous_extra)
  | _ -> Ok None

let init_error_channel_buffer = 1

(* Empty-db initialization order: optional NORMAL sync
   for fresh WAL (page_count = 0), auto_vacuum when mode
   0 (INCREMENTAL runtime / FULL private images), journal
   mode pragma, then re-read journal and match sync
   (wal NORMAL / delete EXTRA); return_to_pool awaited
   so startup does not open a second connection. *)
let empty_schema_sql =
  "SELECT NOT EXISTS (SELECT 1 FROM sqlite_schema)"

let journal_mode_sql = "PRAGMA journal_mode"
let page_count_sql = "PRAGMA page_count"
let auto_vacuum_sql = "PRAGMA auto_vacuum"

let auto_vacuum_pragma = function
  | Pool.Runtime_db -> "PRAGMA auto_vacuum = INCREMENTAL"
  | Pool.Private_images_db -> "PRAGMA auto_vacuum = FULL"

let journal_pragma = function
  | Pool.Initialize_wal -> "PRAGMA journal_mode = WAL"
  | Pool.Initialize_delete | Pool.Require_delete ->
      "PRAGMA journal_mode = DELETE"

let synchronous_pragma = function
  | Pool.Synchronous_normal -> "PRAGMA synchronous = NORMAL"
  | Pool.Synchronous_extra -> "PRAGMA synchronous = EXTRA"

let final_sync_for_journal = function
  | "wal" -> Some Pool.Synchronous_normal
  | "delete" -> Some Pool.Synchronous_extra
  | _ -> None

(* Registered precision gaps: sqlx pool acquire/lifetime
   defaults beyond the shapes above, file_id identity
   encoding, and corruption-error classification
   (is_sqlite_corruption_error) are owner-line/driver
   surfaces; byte-verify entries registered in the scan
   registry. *)
let registered_precision_gaps =
  [
    "sqlx pool defaults beyond transcribed shapes";
    "file_id identity encoding for quick_check dedupe";
    "is_sqlite_corruption_error classification table";
    "backup_runtime_db_for_fresh_start file naming";
  ]
