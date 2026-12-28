(* State SQLite config + DB telemetry bodies (T2 protocol;
   transcription only, hard rule until 2026-12-24 07:36 CST:
   no network/login/dialogue testing, no debugging, no
   comparison execution; compile sanity only).

   Upstream (codex 52baeae): codex-rs/state/src/sqlite.rs
   (SqliteConfig constructors, RuntimeDbSpec table,
   runtime/reclamation paths, pool-open plans),
   state/src/telemetry.rs (DbTelemetry sink, process install,
   record_* bodies, error classification), state/src/lib.rs
   metric constants, state/src/sqlite/rollout_images.rs
   (standalone/read-only/write/deletion entry plans).
   Earlier rounds transcribed filenames, journal policy,
   busy codes and the sqlite3-CLI engine in Codex_state_db;
   the constructor/path/telemetry surface above was still
   unnamed in this track (round-21 census remainder).

   Reuse (iron rule): filenames and busy classification from
   Codex_state_db, JSON value shape from Codex_json (ococ
   lib/json.ml). ococ has no codex state telemetry; no dune
   dependency on the ococ library. Metric names, phase
   labels and wording verbatim (copy-first). *)

module Db = Codex_state_db

(* ============================================================
   1. Metric constants (state/src/lib.rs) *)

let db_error_metric = "codex.db.error"
let db_metric_backfill = "codex.db.backfill"
let db_metric_backfill_duration_ms = "codex.db.backfill.duration_ms"
let db_corruption_metric = "codex.sqlite.corruption.count"
let db_init_metric = "codex.sqlite.init.count"
let db_init_duration_metric = "codex.sqlite.init.duration_ms"
let db_fallback_metric = "codex.sqlite.fallback.count"
let log_write_metric = "codex.sqlite.logs.write.count"
let log_write_duration_metric = "codex.sqlite.logs.write.duration_ms"
let log_write_bytes_metric = "codex.sqlite.logs.write.bytes"
let log_write_entries_metric = "codex.sqlite.logs.write.entries"
let log_write_max_entry_bytes_metric =
  "codex.sqlite.logs.write.max_entry_bytes"

let log_queue_dropped_metric = "codex.sqlite.logs.queue.dropped"
let reclamation_count_metric = "codex.sqlite.reclamation.count"
let reclamation_duration_metric = "codex.sqlite.reclamation.duration_ms"
let reclamation_pages_metric = "codex.sqlite.reclamation.pages"

(* ============================================================
   2. DbKind + DbTelemetry sink (telemetry.rs) *)

type db_kind =
  | Db_kind_state
  | Db_kind_logs
  | Db_kind_goals
  | Db_kind_memories
  | Db_kind_queue
  | Db_kind_thread_history
  | Db_kind_rollout_images

let db_kind_as_str = function
  | Db_kind_state -> "state"
  | Db_kind_logs -> "logs"
  | Db_kind_goals -> "goals"
  | Db_kind_memories -> "memories"
  | Db_kind_queue -> "queue"
  | Db_kind_thread_history -> "thread_history"
  | Db_kind_rollout_images -> "rollout_images"

(* DbTelemetry trait as a record of sinks; implementations
   absorb delivery failures locally, database behaviour must
   not depend on telemetry export succeeding. *)
type db_telemetry = {
  counter : string -> int64 -> (string * string) list -> unit;
  histogram : string -> int64 -> (string * string) list -> unit;
  record_duration : string -> float -> (string * string) list -> unit;
}

let noop_db_telemetry =
  { counter = (fun _ _ _ -> ());
    histogram = (fun _ _ _ -> ());
    record_duration = (fun _ _ _ -> ()) }

(* PROCESS_DB_TELEMETRY OnceLock: first install wins,
   subsequent installs are ignored and return false. *)
let process_db_telemetry : db_telemetry option ref = ref None

let install_process_db_telemetry telemetry =
  match !process_db_telemetry with
  | Some _ ->
      (* debug!: "process SQLite telemetry sink already
         installed; ignoring duplicate install" *)
      false
  | None ->
      process_db_telemetry := Some telemetry;
      true

let resolve_telemetry telemetry =
  match telemetry with
  | Some _ as t -> t
  | None -> !process_db_telemetry

(* Error classification: chain walk order sqlx, migrate,
   serde_json, io; then corruption probe; else unknown. *)
type error_cause =
  | Cause_sqlx_database_code of string option
  | Cause_sqlx_pool_timed_out
  | Cause_sqlx_io
  | Cause_sqlx_column_decode_serde
  | Cause_sqlx_decode_serde
  | Cause_sqlx_other
  | Cause_migrate
  | Cause_serde_json
  | Cause_io
  | Cause_other

let classify_sqlite_code code =
  (* Extended codes preserve the primary code in the low byte. *)
  match int_of_string_opt code with
  | None -> "unknown"
  | Some n -> (
      match n land 0xff with
      | 5 -> "busy"
      | 6 -> "locked"
      | 8 -> "readonly"
      | 10 -> "io"
      | 11 -> "corrupt"
      | 13 -> "full"
      | 14 -> "cantopen"
      | 17 -> "schema"
      | 19 -> "constraint"
      | _ -> "unknown")

let classify_sqlx_error = function
  | Cause_sqlx_database_code code ->
      classify_sqlite_code (Option.value code ~default:"none")
  | Cause_sqlx_pool_timed_out -> "pool_timeout"
  | Cause_sqlx_io -> "io"
  | Cause_sqlx_column_decode_serde | Cause_sqlx_decode_serde -> "serde"
  | _ -> "unknown"

let classify_error ~is_sqlite_corruption_error causes =
  let rec walk = function
    | [] ->
        if is_sqlite_corruption_error then "corrupt" else "unknown"
    | ( Cause_sqlx_database_code _ | Cause_sqlx_pool_timed_out
      | Cause_sqlx_io | Cause_sqlx_column_decode_serde
      | Cause_sqlx_decode_serde | Cause_sqlx_other ) as c :: _ ->
        classify_sqlx_error c
    | Cause_migrate :: _ -> "migration"
    | Cause_serde_json :: _ -> "serde"
    | Cause_io :: _ -> "io"
    | Cause_other :: rest -> walk rest
  in
  walk causes

type db_outcome_tags = { status : string; error : string }

let db_outcome_tags_of_result ~is_sqlite_corruption_error = function
  | Ok () -> { status = "success"; error = "none" }
  | Error causes ->
      { status = "failed";
        error = classify_error ~is_sqlite_corruption_error causes }

let record_counter telemetry name tags =
  match resolve_telemetry telemetry with
  | Some t -> t.counter name 1L tags
  | None -> ()

let record_duration telemetry name duration tags =
  match resolve_telemetry telemetry with
  | Some t -> t.record_duration name duration tags
  | None -> ()

let record_corruption telemetry db =
  record_counter telemetry db_corruption_metric
    [ ("db", Option.fold ~none:"other" ~some:db_kind_as_str db) ]

let record_init_result telemetry db phase duration result =
  let outcome =
    db_outcome_tags_of_result ~is_sqlite_corruption_error:false result
  in
  let tags =
    [ ("status", outcome.status);
      ("phase", phase);
      ("db", db_kind_as_str db);
      ("error", outcome.error) ]
  in
  record_counter telemetry db_init_metric tags;
  record_duration telemetry db_init_duration_metric duration tags

let record_backfill_gate telemetry duration result =
  record_init_result telemetry Db_kind_state "backfill_gate" duration
    result

let record_fallback ~caller ~reason telemetry_override =
  record_counter telemetry_override db_fallback_metric
    [ ("caller", caller); ("reason", reason) ]

let saturating_add_i64 a b =
  if a > Int64.sub Int64.max_int b then Int64.max_int else Int64.add a b

(* entries are LogEntry estimated_bytes values. *)
let record_log_write telemetry duration entry_bytes_list result =
  match resolve_telemetry telemetry with
  | None -> ()
  | Some t ->
      let outcome =
        db_outcome_tags_of_result ~is_sqlite_corruption_error:false result
      in
      let tags = [ ("status", outcome.status); ("error", outcome.error) ] in
      let batch_bytes =
        List.fold_left saturating_add_i64 0L entry_bytes_list
      in
      let max_entry_bytes =
        List.fold_left max 0L entry_bytes_list
      in
      let entry_count = Int64.of_int (List.length entry_bytes_list) in
      t.counter log_write_metric 1L tags;
      t.record_duration log_write_duration_metric duration tags;
      t.histogram log_write_bytes_metric batch_bytes tags;
      t.histogram log_write_entries_metric entry_count tags;
      t.histogram log_write_max_entry_bytes_metric max_entry_bytes tags

let record_log_queue_drop ~reason telemetry =
  record_counter telemetry log_queue_dropped_metric [ ("reason", reason) ]

(* ReclamationPass pages field; process sink only upstream. *)
let record_reclamation ~db duration result =
  match resolve_telemetry None with
  | None -> ()
  | Some t ->
      let outcome_result =
        match result with Ok _ -> Ok () | Error causes -> Error causes
      in
      let outcome =
        db_outcome_tags_of_result ~is_sqlite_corruption_error:false
          outcome_result
      in
      let tags =
        [ ("db", db); ("status", outcome.status); ("error", outcome.error) ]
      in
      t.counter reclamation_count_metric 1L tags;
      t.record_duration reclamation_duration_metric duration tags;
      (match result with
       | Ok pages -> t.histogram reclamation_pages_metric (Int64.of_int pages) tags
       | Error _ -> ())

(* ============================================================
   3. RuntimeDbSpec table (sqlite.rs) *)

type recovery_mode = Backup_and_rebuild | Recovery_unavailable

type runtime_db_spec = {
  label : string;
  filename : string;
  kind : db_kind;
  open_phase : string;
  migrate_phase : string;
  background_reclamation : bool;
  recovery : recovery_mode;
}

let state_db_spec =
  { label = "state DB"; filename = Db.state_db_filename;
    kind = Db_kind_state; open_phase = "open_state";
    migrate_phase = "migrate_state"; background_reclamation = false;
    recovery = Backup_and_rebuild }

let logs_db_spec =
  { label = "log DB"; filename = Db.logs_db_filename;
    kind = Db_kind_logs; open_phase = "open_logs";
    migrate_phase = "migrate_logs";
    (* Log transactions write before reading, so they already
       hold the writer lock. *)
    background_reclamation = true; recovery = Backup_and_rebuild }

let goals_db_spec =
  { label = "goals DB"; filename = Db.goals_db_filename;
    kind = Db_kind_goals; open_phase = "open_goals";
    migrate_phase = "migrate_goals"; background_reclamation = false;
    recovery = Backup_and_rebuild }

let memories_db_spec =
  { label = "memories DB"; filename = Db.memories_db_filename;
    kind = Db_kind_memories; open_phase = "open_memories";
    migrate_phase = "migrate_memories"; background_reclamation = false;
    recovery = Backup_and_rebuild }

(* MEMORIES_V2_DB spreads MEMORIES_DB: same kind/phases. *)
let memories_v2_db_spec =
  { memories_db_spec with
    label = "memories v2 DB"; filename = Db.memories_v2_db_filename }

let queue_db_spec =
  { label = "queue DB"; filename = Db.queue_db_filename;
    kind = Db_kind_queue; open_phase = "open_queue";
    migrate_phase = "migrate_queue"; background_reclamation = false;
    recovery = Backup_and_rebuild }

let thread_history_db_spec =
  { label = "thread history DB"; filename = Db.thread_history_db_filename;
    kind = Db_kind_thread_history; open_phase = "open_thread_history";
    migrate_phase = "migrate_thread_history";
    background_reclamation = false; recovery = Backup_and_rebuild }

let runtime_dbs =
  [ state_db_spec; logs_db_spec; goals_db_spec; memories_db_spec;
    memories_v2_db_spec; queue_db_spec; thread_history_db_spec ]

type runtime_db_path = {
  rdp_label : string;
  rdp_path : string;
  rdp_background_reclamation : bool;
}

(* ============================================================
   4. SqliteConfig constructors and paths *)

type sqlite_config = {
  sqlite_home : string;
  local_logs_home : string option;
  (* OnceCell probes, pre-seeded for testing-on-NFS. *)
  is_nfs_probe : bool option ref;
  logs_is_nfs_probe : bool option ref;
  enforce_delete_on_nfs : bool;
}

let from_sqlite_home_with_nfs_enforcement sqlite_home
    enforce_delete_on_nfs =
  { sqlite_home; local_logs_home = None; is_nfs_probe = ref None;
    logs_is_nfs_probe = ref None; enforce_delete_on_nfs }

(* Deprecated upstream in favour of the enforcement-aware
   constructor or new_for_testing. *)
let from_sqlite_home sqlite_home =
  from_sqlite_home_with_nfs_enforcement sqlite_home false

let enable_delete_mode_on_nfs config enabled =
  { config with enforce_delete_on_nfs = enabled }

let new_for_testing sqlite_home =
  from_sqlite_home_with_nfs_enforcement sqlite_home false

(* Exercise NFS journal/metadata policies against a temporary
   local database: is_nfs probe pre-seeded true. *)
let new_for_testing_on_nfs sqlite_home =
  { (new_for_testing sqlite_home) with is_nfs_probe = ref (Some true) }

let home config = config.sqlite_home

let logs_home config =
  Option.value config.local_logs_home ~default:(home config)

(* Equality ignores directory locks, cached filesystem info
   and validation history. *)
let sqlite_config_equal a b =
  a.sqlite_home = b.sqlite_home
  && a.enforce_delete_on_nfs = b.enforce_delete_on_nfs
  && a.local_logs_home = b.local_logs_home

let runtime_db_spec_path config spec =
  let dir =
    if spec.kind = Db_kind_logs then logs_home config else home config
  in
  Filename.concat dir spec.filename

let state_db_path config = runtime_db_spec_path config state_db_spec
let logs_db_path config = runtime_db_spec_path config logs_db_spec
let goals_db_path config = runtime_db_spec_path config goals_db_spec
let memories_db_path config = runtime_db_spec_path config memories_db_spec

let memories_v2_db_path config =
  runtime_db_spec_path config memories_v2_db_spec

let queue_db_path config = runtime_db_spec_path config queue_db_spec

let thread_history_db_path config =
  runtime_db_spec_path config thread_history_db_spec

let legacy_logs_db_path config =
  let path = Filename.concat (home config) Db.logs_db_filename in
  if path <> logs_db_path config then Some path else None

let runtime_db_paths config =
  List.map
    (fun spec ->
      { rdp_label = spec.label;
        rdp_path = runtime_db_spec_path config spec;
        rdp_background_reclamation = spec.background_reclamation })
    runtime_dbs

let reclamation_db_paths config =
  let managed =
    List.filter (fun db -> db.rdp_background_reclamation)
      (runtime_db_paths config)
  in
  match legacy_logs_db_path config with
  | None -> managed
  | Some path ->
      managed
      @ [ { rdp_label = "legacy log DB"; rdp_path = path;
            rdp_background_reclamation = true } ]

(* validate_log_dir: reject a log_dir that is, or contains as
   an ancestor, any runtime DB file or its -wal/-shm/-journal
   sidecars (physical-parent comparison injected). *)
let validate_log_dir ~physical_parent config log_dir =
  let ancestors path =
    let rec go acc p =
      let parent = Filename.dirname p in
      if parent = p then p :: acc else go (p :: acc) parent
    in
    go [] path
  in
  let log_ancestors = ancestors log_dir in
  let conflicts db =
    List.exists
      (fun suffix ->
        let path = db.rdp_path ^ suffix in
        List.exists
          (fun ancestor ->
            Filename.basename ancestor = Filename.basename path
            && (ancestor = path
                || physical_parent ancestor = physical_parent path))
          log_ancestors)
      [ ""; "-wal"; "-shm"; "-journal" ]
  in
  match List.find_opt conflicts (runtime_db_paths config) with
  | None -> Ok ()
  | Some db ->
      Error
        (Printf.sprintf "log_dir conflicts with database file %s"
           db.rdp_path)

(* Keep the launch state location when reloading settings in
   a picked workspace; refreshed config still determines
   journal policy and any separate log directory. *)
let with_state_home_from ~physical_parent refreshed launch =
  let combined =
    { launch with
      local_logs_home = refreshed.local_logs_home;
      logs_is_nfs_probe = ref None;
      enforce_delete_on_nfs = refreshed.enforce_delete_on_nfs }
  in
  match combined.local_logs_home with
  | None -> Ok combined
  | Some logs -> (
      match validate_log_dir ~physical_parent combined logs with
      | Ok () -> Ok combined
      | Error e -> Error e)

(* Select the logs directory without accessing it until its
   database is opened. *)
let with_local_logs_home config logs =
  { config with local_logs_home = Some logs; logs_is_nfs_probe = ref None }

(* JournalModePolicy selection (connection.rs shapes live in
   Codex_state_db): WAL off NFS, DELETE-initialise on NFS,
   DELETE-required when enforcement is on. *)
type journal_mode_policy =
  | Initialize_wal
  | Initialize_delete
  | Require_delete

let journal_mode_policy config is_nfs =
  if not is_nfs then Initialize_wal
  else if config.enforce_delete_on_nfs then Require_delete
  else Initialize_delete

let journal_policy_prefers_rollback = function
  | Initialize_wal -> false
  | Initialize_delete | Require_delete -> true

(* probe_nfs: OnceCell get_or_try_init over is_nfs(home). *)
let probe_nfs ~is_nfs probe dir =
  match !probe with
  | Some v -> Ok v
  | None -> (
      match is_nfs dir with
      | Ok v ->
          probe := Some v;
          Ok v
      | Error e -> Error e)

let is_nfs ~probe_is_nfs config =
  probe_nfs ~is_nfs:probe_is_nfs config.is_nfs_probe (home config)

let logs_are_on_nfs ~probe_is_nfs config =
  probe_nfs ~is_nfs:probe_is_nfs config.logs_is_nfs_probe (logs_home config)

let prefers_rollback_journal ~probe_is_nfs config =
  match is_nfs ~probe_is_nfs config with
  | Ok nfs ->
      journal_policy_prefers_rollback (journal_mode_policy config nfs)
  | Error _ -> false

(* database_is_on_nfs routing: logs dir probe for the logs
   directory, home probe for home, fresh probe otherwise. *)
let database_is_on_nfs ~probe_is_nfs config path =
  let directory =
    let parent = Filename.dirname path in
    if parent = "" then "." else parent
  in
  if config.local_logs_home <> None && directory = logs_home config then
    logs_are_on_nfs ~probe_is_nfs config
  else if directory = home config then is_nfs ~probe_is_nfs config
  else probe_is_nfs directory

(* ============================================================
   5. Pool-open plans (sqlite.rs open_* bodies as data; the
   sqlite3-CLI engine in Codex_state_db executes them) *)

let default_busy_timeout_secs = 5
let quick_check_budget_ms = 100

type pool_open_plan = {
  pop_filename : string option; (* None = in-memory *)
  pop_create_if_missing : bool;
  pop_read_only : bool;
  pop_max_connections : int option;
  pop_max_lifetime_none : bool;
  pop_idle_timeout_none : bool;
  pop_test_before_acquire : bool option;
  pop_busy_timeout_secs : float option;
  pop_pragmas : (string * string) list;
  pop_synchronous_normal : bool;
  pop_log_statements_off : bool;
}

let base_pool_plan =
  { pop_filename = None; pop_create_if_missing = false;
    pop_read_only = false; pop_max_connections = None;
    pop_max_lifetime_none = false; pop_idle_timeout_none = false;
    pop_test_before_acquire = None; pop_busy_timeout_secs = None;
    pop_pragmas = []; pop_synchronous_normal = false;
    pop_log_statements_off = true }

(* Private database lasting the pool lifetime: sole connection
   kept alive, checkout ping disabled so a cancelled acquire
   cannot discard the connection and its database. *)
let open_in_memory_pool_plan =
  { base_pool_plan with
    pop_max_connections = Some 1; pop_max_lifetime_none = true;
    pop_idle_timeout_none = true; pop_test_before_acquire = Some false;
    pop_pragmas = [ ("temp_store", "MEMORY") ] }

(* Runtime pools create if missing; standalone/private kinds
   do not. Synchronous NORMAL, statements unlogged. *)
let open_read_write_pool_plan ~is_runtime_kind path =
  { base_pool_plan with
    pop_filename = Some path; pop_create_if_missing = is_runtime_kind;
    pop_synchronous_normal = true }

let open_read_only_pool_plan path busy_timeout_secs =
  { base_pool_plan with
    pop_filename = Some path; pop_create_if_missing = false;
    pop_read_only = true; pop_max_connections = Some 1;
    pop_busy_timeout_secs = busy_timeout_secs }

(* Legacy logs cleanup: no create/migrate/rebuild, zero busy
   timeout, skipped entirely when the path is absent or when
   managed DELETE enforcement meets NFS. *)
type legacy_logs_cleanup_decision =
  | Legacy_logs_absent
  | Legacy_logs_skip_nfs_enforced
  | Legacy_logs_open of pool_open_plan

let open_legacy_logs_for_cleanup_plan config ~exists ~home_is_nfs =
  match legacy_logs_db_path config with
  | None -> Legacy_logs_absent
  | Some path ->
      if not exists then Legacy_logs_absent
      else if config.enforce_delete_on_nfs && home_is_nfs then
        Legacy_logs_skip_nfs_enforced
      else
        Legacy_logs_open
          { base_pool_plan with
            pop_filename = Some path; pop_create_if_missing = false;
            pop_busy_timeout_secs = Some 0.0; pop_max_connections = Some 1 }

(* prepare_logs_directory: create+lock the logs directory
   only when opening its database, so login/status/logout
   config loads never touch SQLite directories. *)
let prepare_logs_directory_needed config path =
  config.local_logs_home <> None && path = logs_db_path config

(* open_runtime_db phase accounting: open then migrate, each
   timed and recorded; failures wrap in RuntimeDbInitError
   with label/phase/path. *)
type runtime_db_open_step =
  | Runtime_open of runtime_db_spec
  | Runtime_migrate of runtime_db_spec

let runtime_db_init_error_message spec phase path =
  Printf.sprintf "%s %s failed for %s" spec.label phase path

let open_memories_v2_db_plan config =
  (memories_v2_db_spec, memories_v2_db_path config)

(* connect_read_write_pool corruption branch: quick-check
   outcome decides record + backup-and-rebuild vs proceed. *)
type quick_check_outcome = Quick_check_ok | Corrupted_needs_fixed

type corruption_action =
  | Proceed_with_pool
  | Backup_and_rebuild_pool
  | Proceed_despite_corruption

let corruption_action recovery outcome =
  match outcome with
  | Quick_check_ok -> Proceed_with_pool
  | Corrupted_needs_fixed -> (
      match recovery with
      | Backup_and_rebuild -> Backup_and_rebuild_pool
      | Recovery_unavailable -> Proceed_despite_corruption)

(* ============================================================
   6. rollout_images entry plans (sqlite/rollout_images.rs) *)

type rollout_image_owner = { rio_thread_id : string }

type rollout_image_db_plan = {
  ridb_path : string;
  ridb_read_only : bool;
  ridb_create_if_missing : bool;
  ridb_for_deletion : bool;
}

let rollout_images_standalone_config sqlite_home =
  from_sqlite_home_with_nfs_enforcement sqlite_home false

let rollout_images_db_path config =
  Filename.concat (home config) Db.rollout_images_db_filename

let rollout_images_open_read_only_plan config =
  { ridb_path = rollout_images_db_path config; ridb_read_only = true;
    ridb_create_if_missing = false; ridb_for_deletion = false }

let rollout_images_open_for_deletion_plan config =
  { ridb_path = rollout_images_db_path config; ridb_read_only = false;
    ridb_create_if_missing = false; ridb_for_deletion = true }

(* ImageWrite transaction shape: stage owners/images, commit
   into the database handle (into_database), or roll back. *)
type image_write_stage =
  | Image_write_staging of string list (* staged image ids *)
  | Image_write_committed
  | Image_write_rolled_back

let image_write_start = Image_write_staging []

let image_write_stage_image stage image_id =
  match stage with
  | Image_write_staging ids -> Image_write_staging (ids @ [ image_id ])
  | other -> other

let image_write_into_database = function
  | Image_write_staging _ -> Image_write_committed
  | other -> other

(* delete_thread_images: owners of the thread lose their
   image rows; feedback images follow the same owner key. *)
let delete_thread_images owners thread_id =
  List.filter (fun o -> o.rio_thread_id <> thread_id) owners

type feedback_images = { fi_thread_id : string; fi_image_ids : string list }
