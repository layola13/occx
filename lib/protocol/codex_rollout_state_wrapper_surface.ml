(* Completeness round 27 (2026-12-25), protocol line: attribute /
   impl / field layer audit, rollout + state + utils crates.
   Pub types/traits/statics whose names occurred nowhere in
   occx/lib/protocol (see Codex_attribute_impl_field_census).
   Most bodies already exist under prefixed names from earlier
   rounds (recorder_params, ordinal_state, quick_check_manager,
   nfs_migration_guard, log_sink_config, queue_store,
   reclamation_worker, model_id_generator_state); this module
   ontologizes the exact upstream names as aliases/wrappers over
   those bodies and adds the pieces that had no body at all:
   RolloutMaintenanceGuard (maintenance.rs lock), the
   compression metric-name constants + FailureMetric record
   shape, RolloutSearchCandidate, DirectionalThreadSpawnEdgeStatus,
   AclPolicy, ThreadGoalRow, BackfillStats, LogSinkQueueConfig,
   Stage1JobClaim, the six *_MIGRATOR statics, the LogWriter /
   LogWriteFailureReporter / SqlitePoolWriteExt /
   SqliteWriteQueryExt / PathBufExt trait surfaces as module
   types, ModelIdStoreFuture / DbTelemetryHandle aliases,
   RestoreError + ModelIdKind, and the store wrapper records
   (GoalStore / MemoryStore / SqliteQueueStore /
   SqliteReclamationWorker / SqliteQuickCheckManager /
   NfsDbMigration / ThreadHistoryDb / RolloutPersistenceTelemetry)
   delegating to the round-22..26 runtimes.  Async is its
   synchronous body, as in prior rounds.  ococ overlap
   registered only; nothing reused. *)

module J = Codex_json
module Db = Codex_state_db
module Sqlite = Codex_state_sqlite_runtime
module Log_rt = Codex_state_log_reclamation_runtime
module Recorder = Codex_rollout_recorder
module Rollout = Codex_rollout
module Filesystem = Codex_rollout_filesystem
module Writer_lock = Codex_rollout_writer_lock
module Stores = Codex_state_record_stores_runtime

let is_error = function Error _ -> true | Ok _ -> false

(* ---- rollout/src/maintenance.rs: RolloutMaintenanceGuard ----
   Process-scoped nonblocking file lock at
   <codex_home>/.tmp/rollout-maintenance.lock; WouldBlock is
   Ok None, other errors propagate.  Drop = explicit release. *)
type rollout_maintenance_guard = {
  maintenance_path : string;
  maintenance_fd : Unix.file_descr;
  maintenance_released : bool ref;
}

let rollout_maintenance_lock_name = "rollout-maintenance.lock"

let try_acquire_rollout_maintenance_lock codex_home =
  let directory = Filename.concat codex_home ".tmp" in
  let mkdir_p path =
    let rec go p =
      if p = "/" || p = "." || Sys.file_exists p then ()
      else begin
        go (Filename.dirname p);
        try Unix.mkdir p 0o755 with Unix.Unix_error (Unix.EEXIST, _, _) -> ()
      end
    in
    go path
  in
  try
    mkdir_p directory;
    let path = Filename.concat directory rollout_maintenance_lock_name in
    let fd = Unix.openfile path [ Unix.O_RDWR; Unix.O_CREAT ] 0o644 in
    match Writer_lock.try_lock_file path fd Writer_lock.Exclusive with
    | Ok () ->
        Ok
          (Some
             {
               maintenance_path = path;
               maintenance_fd = fd;
               maintenance_released = ref false;
             })
    | Error _ ->
        Unix.close fd;
        Ok None
  with Unix.Unix_error (e, _, _) -> Error (Unix.error_message e)

let rollout_maintenance_guard_drop guard =
  if not !(guard.maintenance_released) then begin
    guard.maintenance_released := true;
    Writer_lock.close_locked_file guard.maintenance_path guard.maintenance_fd
  end

(* ---- rollout/src/compression.rs trigger + metric names ---- *)
type rollout_compression_trigger = Filesystem.compression_trigger =
  | Trigger_startup
  | Trigger_rpc

let rollout_compression_trigger_tag = Filesystem.compression_trigger_tag

let file_counter = "codex.rollout_compression.file"
let materialize_counter = "codex.rollout_compression.materialize"
let run_counter = "codex.rollout_compression.run"
let run_duration_histogram = "codex.rollout_compression.run.duration_ms"
let temp_cleanup_counter = "codex.rollout_compression.temp_cleanup"
let scan_counter = "codex.rollout_compression.scan"

(* compression/error_metrics.rs FailureMetric (pub(super)):
   record() picks (metric name, outcome key, trigger tag);
   Materialize carries no trigger tag. *)
type failure_metric =
  | Failure_file of rollout_compression_trigger
  | Failure_materialize
  | Failure_run of rollout_compression_trigger
  | Failure_scan of rollout_compression_trigger
  | Failure_temp_cleanup of rollout_compression_trigger

let failure_metric_record_shape = function
  | Failure_file trigger ->
      (file_counter, "outcome", Some (rollout_compression_trigger_tag trigger))
  | Failure_materialize -> (materialize_counter, "outcome", None)
  | Failure_run trigger ->
      (run_counter, "status", Some (rollout_compression_trigger_tag trigger))
  | Failure_scan trigger ->
      (scan_counter, "outcome", Some (rollout_compression_trigger_tag trigger))
  | Failure_temp_cleanup trigger ->
      ( temp_cleanup_counter,
        "outcome",
        Some (rollout_compression_trigger_tag trigger) )

let failure_metric_tags metric ~stage ~error_kind =
  let _name, outcome_key, trigger = failure_metric_record_shape metric in
  let base =
    [ (outcome_key, "failed"); ("stage", stage); ("error_kind", error_kind) ]
  in
  match trigger with
  | Some tag -> base @ [ ("trigger", tag) ]
  | None -> base

(* ---- rollout/src/search.rs ---- *)
type rollout_search_candidate = { path : string }

(* HashSet<PathBuf>: sorted, deduped. *)
type rollout_search_matches = string list

let rollout_search_matches_of_paths paths = List.sort_uniq String.compare paths

(* ---- rollout/src/list.rs deprecated aliases ---- *)
type conversation_item = J.t
type conversations_page = J.t

(* ---- rollout/src/state_db.rs ---- *)
type state_db_handle = Log_rt.state_runtime

(* ---- rollout/src/ordinal.rs ---- *)
type rollout_ordinal_state = Rollout.ordinal_state =
  | Legacy
  | Paginated of int64 option

let rollout_ordinal_state_for_new_rollout =
  Rollout.ordinal_state_for_new_rollout

let rollout_ordinal_state_current = Rollout.ordinal_current
let rollout_ordinal_state_advance = Rollout.ordinal_advance

(* ---- rollout/src/recorder.rs ---- *)
type rollout_recorder_params = Recorder.recorder_params =
  | Params_create of Recorder.create_params
  | Params_resume of { path : string; image_mode : Recorder.rollout_image_mode }

(* ---- rollout/src/persistence_metrics.rs ----
   Wrapper over the sampled telemetry body in
   Codex_rollout_filesystem / recorder metrics; is_enabled is
   metrics-present && sampled. *)
type rollout_persistence_telemetry = {
  telemetry_metrics_present : bool;
  telemetry_sampled : bool;
  telemetry_turn_state_active : bool ref;
}

let rollout_persistence_telemetry_new ~metrics_present ~sampled =
  let sampled = metrics_present && sampled in
  {
    telemetry_metrics_present = metrics_present;
    telemetry_sampled = sampled;
    telemetry_turn_state_active = ref sampled;
  }

let rollout_persistence_telemetry_is_enabled t =
  t.telemetry_metrics_present && t.telemetry_sampled

(* ---- state/src/log_db.rs ---- *)
type log_sink_queue_config = Log_rt.log_sink_config = {
  sink_queue_capacity : int;
  sink_batch_size : int;
  sink_flush_interval_ms : int;
}

let log_sink_queue_config_default = Log_rt.log_sink_config_default
let log_sink_queue_config_normalized = Log_rt.log_sink_config_normalized

(* LogWriter / LogWriteFailureReporter trait surfaces. *)
module type Log_writer = sig
  type t

  val flush : t -> unit
end

module type Log_write_failure_reporter = sig
  type t

  val report_failure : t -> string -> unit
end

(* ---- state/src/sqlite/busy_retry.rs trait surfaces ----
   SqlitePoolWriteExt::begin_immediate retries only admission
   (busy), never a started transaction.  SqliteWriteQueryExt
   retries a standalone autocommit write with identical bound
   inputs; RETURNING rows are exposed only after commit. *)
module type Sqlite_pool_write_ext = sig
  type pool
  type transaction

  val begin_immediate : pool -> (transaction, string) result
end

module type Sqlite_write_query_ext = sig
  type query
  type output

  val decode_returning_row : string list -> (output, string) result
  val execute_with_busy_retry : query -> Sqlite.pool -> (int, string) result
  val fetch_one_write : query -> Sqlite.pool -> (output, string) result
  val fetch_optional_write :
    query -> Sqlite.pool -> (output option, string) result
end

let sqlite_error_is_busy = Db.sqlite_error_is_busy

(* ---- state/src/model/graph.rs ---- *)
type directional_thread_spawn_edge_status =
  | Edge_open
  | Edge_closed

let directional_thread_spawn_edge_status_to_string = function
  | Edge_open -> "open"
  | Edge_closed -> "closed"

let directional_thread_spawn_edge_status_display =
  directional_thread_spawn_edge_status_to_string

let directional_thread_spawn_edge_status_as_ref =
  directional_thread_spawn_edge_status_to_string

let directional_thread_spawn_edge_status_of_string = function
  | "open" -> Ok Edge_open
  | "closed" -> Ok Edge_closed
  | s -> Error ("unknown directional thread spawn edge status: " ^ s)

(* ---- state/src/sqlite/private.rs (macOS) ---- *)
type acl_policy = Acl_deny_only | Acl_no_entries

(* ---- state/src/model/thread_goal.rs: ThreadGoalRow ---- *)
type thread_goal_row = {
  row_thread_id : string;
  row_goal_id : string;
  row_objective : string;
  row_status : string;
  row_token_budget : int64 option;
  row_tokens_used : int64;
  row_time_used_seconds : int64;
  row_created_at_ms : int64;
  row_updated_at_ms : int64;
}

(* try_from_row over a name->cell row (None = SQL NULL). *)
let thread_goal_row_try_from_row cells =
  let req name =
    match List.assoc_opt name cells with
    | Some (Some value) -> Ok value
    | _ -> Error ("thread_goal_row: missing column `" ^ name ^ "`")
  in
  let req_i64 name =
    match req name with
    | Ok text -> (
        match Int64.of_string_opt text with
        | Some v -> Ok v
        | None -> Error ("thread_goal_row." ^ name ^ ": expected integer"))
    | Error e -> Error e
  in
  let ( let* ) = Result.bind in
  let* row_thread_id = req "thread_id" in
  let* row_goal_id = req "goal_id" in
  let* row_objective = req "objective" in
  let* row_status = req "status" in
  let row_token_budget =
    match List.assoc_opt "token_budget" cells with
    | Some (Some text) -> Int64.of_string_opt text
    | _ -> None
  in
  let* row_tokens_used = req_i64 "tokens_used" in
  let* row_time_used_seconds = req_i64 "time_used_seconds" in
  let* row_created_at_ms = req_i64 "created_at_ms" in
  let* row_updated_at_ms = req_i64 "updated_at_ms" in
  Ok
    {
      row_thread_id;
      row_goal_id;
      row_objective;
      row_status;
      row_token_budget;
      row_tokens_used;
      row_time_used_seconds;
      row_created_at_ms;
      row_updated_at_ms;
    }

(* ---- state/src/model/thread_metadata.rs: BackfillStats ---- *)
type backfill_stats = { scanned : int; upserted : int; failed : int }

let backfill_stats_of_counts (scanned, upserted, failed) =
  { scanned; upserted; failed }

(* ---- state/src/model/memories.rs: Stage1JobClaim ---- *)
type stage1_job_claim = {
  claim_thread : Db.thread_metadata;
  claim_ownership_token : string;
}

(* ---- state/src/migrations.rs migrator statics ----
   sqlx migrate! statics; the runtime forms ignore missing
   (newer-DB tolerance), strict forms do not. *)
let state_migrator = Sqlite.runtime_migrator Db.Db_state
let logs_migrator = Sqlite.runtime_migrator Db.Db_logs
let goals_migrator = Sqlite.runtime_migrator Db.Db_goals
let memories_migrator = Sqlite.runtime_migrator Db.Db_memories
let queue_migrator = Sqlite.runtime_migrator Db.Db_queue
let thread_history_migrator = Sqlite.runtime_migrator Db.Db_thread_history

(* ---- state store wrappers ----
   GoalStore / MemoryStore wrap an Arc<SqlitePool>; close closes
   the pool.  SqliteQueueStore / SqliteReclamationWorker /
   SqliteQuickCheckManager alias the round-25/26 bodies. *)
type goal_store = { goal_pool : Sqlite.pool }
type memory_store = { memory_pool : Sqlite.pool }

let goal_store_new pool = { goal_pool = pool }
let goal_store_close store = Sqlite.pool_close store.goal_pool
let memory_store_new pool = { memory_pool = pool }
let memory_store_close store = Sqlite.pool_close store.memory_pool

type sqlite_queue_store = Log_rt.queue_store
type sqlite_reclamation_worker = Log_rt.reclamation_worker
type sqlite_quick_check_manager = Sqlite.quick_check_manager

(* ---- state/src/nfs_migration.rs ---- *)
type nfs_db_migration = Sqlite.nfs_migration_guard

type nfs_db_migration_outcome =
  | Nfs_missing
  | Nfs_already_delete
  | Nfs_migrated of { backup_directory : string }

let nfs_db_migration_lock = Sqlite.nfs_migration_lock
let nfs_db_migration_needs_migration = Sqlite.nfs_needs_migration

let nfs_db_migration_needs_permission_confirmation =
  Sqlite.nfs_needs_permission_confirmation

(* ---- state/src/runtime.rs: ThreadHistoryDb ----
   Cached history pool + identity of the file it opened; a
   delayed corruption report must never move another client's
   healthy rebuild (recover only backs up when the file identity
   still matches). *)
type thread_history_db = {
  history_pool : Sqlite.pool;
  history_file_identity : (int * int) option;
}

let thread_history_db_of_pool pool =
  {
    history_pool = pool;
    history_file_identity = Db.file_identity pool.Sqlite.pool_path;
  }

let thread_history_db_recover_decision db current_identity =
  match (db.history_file_identity, current_identity) with
  | Some opened, Some current when opened = current -> `Backup_and_rebuild
  | _, Some _ -> `Already_rebuilt
  | _, None -> `Missing

(* ---- state/src/runtime/model_ids.rs / telemetry.rs ---- *)
type 'a model_id_store_future = unit -> ('a, string) result
type db_telemetry_handle = Db.db_telemetry_record -> unit

(* ---- utils/absolute-path: PathBufExt (test-only upstream) ---- *)
module type Path_buf_ext = sig
  val abs : string -> (string, string) result
end

let path_buf_abs path =
  if String.length path > 0 && path.[0] = '/' then Ok path
  else Error ("path is not absolute: " ^ path)

(* ---- utils/model-facing-id ---- *)
type model_facing_id_generator_state = Stores.model_id_generator_state = {
  generator_version : int;
  generator_seed : int64;
  generator_salt : string;
  generator_next_ordinal : int64;
}

type restore_error =
  | Restore_unsupported_version of int
  | Restore_invalid_salt

let restore_error_to_string = function
  | Restore_unsupported_version version ->
      Printf.sprintf "unsupported model-facing ID generator version %d" version
  | Restore_invalid_salt -> "a model ID salt must be nonempty"

let model_facing_id_generator_state_new ~version ~seed ~salt ~next_ordinal =
  {
    generator_version = version;
    generator_seed = seed;
    generator_salt = salt;
    generator_next_ordinal = next_ordinal;
  }

let model_facing_id_generator_state_salt state = state.generator_salt

let model_facing_id_generator_restore state =
  if state.generator_version <> 1 then
    Error (Restore_unsupported_version state.generator_version)
  else if state.generator_salt = "" then Error Restore_invalid_salt
  else Ok state

(* id_at: recover the ID at a stored binding's ordinal. *)
let model_facing_id_generator_state_id_at state ordinal =
  match
    model_facing_id_generator_restore
      { state with generator_next_ordinal = ordinal }
  with
  | Error e -> Error e
  | Ok restored -> (
      match Stores.model_id_at restored ordinal with
      | Ok id -> Ok id
      | Error _ -> Error Restore_invalid_salt)

(* ModelIdKind trait surface (bindings.rs): PREFIX uniquely
   identifies the kind; key encodings must remain stable. *)
module type Model_id_kind = sig
  type key
  type alias
  type t

  val prefix : string
  val from_parts : key -> alias -> t
end

(* ---- executable pins ---- *)

let checks =
  [
    ( "rollout_maintenance_guard_lock_and_release",
      let home =
        Filename.concat (Filename.get_temp_dir_name ())
          (Printf.sprintf "occx-r27-maint-%d" (Unix.getpid ()))
      in
      (try Unix.mkdir home 0o755 with Unix.Unix_error _ -> ());
      match try_acquire_rollout_maintenance_lock home with
      | Ok (Some guard) ->
          let second = try_acquire_rollout_maintenance_lock home in
          let blocked = second = Ok None in
          rollout_maintenance_guard_drop guard;
          let third =
            match try_acquire_rollout_maintenance_lock home with
            | Ok (Some guard) ->
                rollout_maintenance_guard_drop guard;
                true
            | _ -> false
          in
          blocked && third
      | _ -> false );
    ( "compression_trigger_and_failure_metric_shapes",
      rollout_compression_trigger_tag Trigger_startup = "startup"
      && rollout_compression_trigger_tag Trigger_rpc = "rpc"
      && file_counter = "codex.rollout_compression.file"
      && run_duration_histogram = "codex.rollout_compression.run.duration_ms"
      && failure_metric_record_shape (Failure_run Trigger_rpc)
         = (run_counter, "status", Some "rpc")
      && failure_metric_tags Failure_materialize ~stage:"copy"
           ~error_kind:"io"
         = [ ("outcome", "failed"); ("stage", "copy"); ("error_kind", "io") ]
      && List.length
           (failure_metric_tags (Failure_file Trigger_startup) ~stage:"scan"
              ~error_kind:"io")
         = 4 );
    ( "rollout_aliases_and_ordinal_state",
      rollout_search_matches_of_paths [ "/b"; "/a"; "/b" ] = [ "/a"; "/b" ]
      && rollout_ordinal_state_current Legacy = Ok None
      && rollout_ordinal_state_advance (Paginated (Some 41L))
         = Paginated (Some 42L)
      && (match
            rollout_ordinal_state_current (Paginated None)
          with
          | Error _ -> true
          | Ok _ -> false) );
    ( "persistence_telemetry_enabled_rule",
      rollout_persistence_telemetry_is_enabled
        (rollout_persistence_telemetry_new ~metrics_present:true ~sampled:true)
      && not
           (rollout_persistence_telemetry_is_enabled
              (rollout_persistence_telemetry_new ~metrics_present:true
                 ~sampled:false))
      && not
           (rollout_persistence_telemetry_is_enabled
              (rollout_persistence_telemetry_new ~metrics_present:false
                 ~sampled:true)) );
    ( "log_sink_queue_config_defaults_and_normalized",
      log_sink_queue_config_default.sink_queue_capacity = 2048
      && log_sink_queue_config_default.sink_batch_size = 512
      && log_sink_queue_config_normalized
           {
             sink_queue_capacity = 0;
             sink_batch_size = 0;
             sink_flush_interval_ms = 0;
           }
         = {
             sink_queue_capacity = 1;
             sink_batch_size = 1;
             sink_flush_interval_ms = 10000;
           } );
    ( "edge_status_and_acl_policy",
      directional_thread_spawn_edge_status_display Edge_open = "open"
      && directional_thread_spawn_edge_status_of_string "closed"
         = Ok Edge_closed
      && is_error (directional_thread_spawn_edge_status_of_string "pending")
      && Acl_deny_only <> Acl_no_entries );
    ( "thread_goal_row_try_from_row",
      let cells =
        [
          ("thread_id", Some "t");
          ("goal_id", Some "g");
          ("objective", Some "o");
          ("status", Some "active");
          ("token_budget", None);
          ("tokens_used", Some "10");
          ("time_used_seconds", Some "5");
          ("created_at_ms", Some "100");
          ("updated_at_ms", Some "200");
        ]
      in
      (match thread_goal_row_try_from_row cells with
       | Ok row ->
           row.row_token_budget = None && row.row_tokens_used = 10L
       | Error _ -> false)
      && is_error (thread_goal_row_try_from_row [ ("thread_id", Some "t") ])
      && backfill_stats_of_counts (3, 2, 1)
         = { scanned = 3; upserted = 2; failed = 1 } );
    ( "migrator_statics_cover_each_db",
      List.length state_migrator.Sqlite.migrator_migrations > 0
      && List.length logs_migrator.Sqlite.migrator_migrations > 0
      && List.length goals_migrator.Sqlite.migrator_migrations > 0
      && List.length memories_migrator.Sqlite.migrator_migrations > 0
      && List.length queue_migrator.Sqlite.migrator_migrations > 0
      && List.length thread_history_migrator.Sqlite.migrator_migrations > 0
      && state_migrator.Sqlite.migrator_ignore_missing );
    ( "thread_history_db_recover_decision",
      let db =
        {
          history_pool =
            Sqlite.make_pool ~path:"/tmp/occx-r27-nonexistent.db"
              ~max_connections:1 ~busy_timeout_ms:1000 ~read_only:true;
          history_file_identity = Some (1, 2);
        }
      in
      let decision =
        thread_history_db_recover_decision db (Some (1, 2))
        = `Backup_and_rebuild
        && thread_history_db_recover_decision db (Some (3, 4))
           = `Already_rebuilt
        && thread_history_db_recover_decision db None = `Missing
      in
      Sqlite.pool_close db.history_pool;
      decision );
    ( "model_facing_id_generator_state_restore_and_id_at",
      let state =
        model_facing_id_generator_state_new ~version:1 ~seed:42L
          ~salt:"environment" ~next_ordinal:0L
      in
      model_facing_id_generator_state_salt state = "environment"
      && model_facing_id_generator_restore
           { state with generator_version = 2 }
         = Error (Restore_unsupported_version 2)
      && model_facing_id_generator_restore { state with generator_salt = "" }
         = Error Restore_invalid_salt
      && restore_error_to_string (Restore_unsupported_version 2)
         = "unsupported model-facing ID generator version 2"
      && (match model_facing_id_generator_state_id_at state 0L with
          | Ok id -> id.Stores.facing_ordinal = 0L
          | Error _ -> false)
      && path_buf_abs "/tmp" = Ok "/tmp"
      && is_error (path_buf_abs "relative") );
  ]

let check_count = List.length checks
