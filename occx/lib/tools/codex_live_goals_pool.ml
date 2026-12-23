(* Live goals SQLite pool semantics (tools side, round 9).
   Upstream: state/src/sqlite.rs (SqliteConfig, RuntimeDbSpec
   table incl. goals_1.sqlite, DEFAULT_BUSY_TIMEOUT, open/
   migrate phases, RecoveryMode::BackupAndRebuild),
   state/src/sqlite/connection.rs (JournalModePolicy
   InitializeWal/InitializeDelete/RequireDelete, pool sizes,
   busy/acquire timeouts, after_connect journal check,
   synchronous NORMAL vs EXTRA, auto_vacuum INCREMENTAL vs FULL,
   empty-database-only journal adoption, first-init-error
   surfacing), state/src/sqlite/busy_retry.rs (retry_on_busy
   delays, begin_immediate, write-query retry),
   state/src/runtime.rs (init order: create home, open state /
   logs / goals / memories / queue pools, close already-opened
   pools on failure, corruption recovery for logs),
   state/src/runtime/goals.rs (GoalStore over the goals pool;
   store semantics already in codex_goals.ml),
   state/src/migrations.rs (transactional migrate + rollback).
   No database is opened: pool configuration, connection-init
   order and retry/recovery semantics are transcribed.
   ococ reuse: ococ lib/sqlite_store.ml carries opencode store
   semantics and is not reused; codex pool policy has no ococ
   counterpart. *)

let default_busy_timeout_secs = 5
let rollback_journal_busy_timeout_secs = 60
let rollback_journal_acquire_timeout_secs = 120
let busy_retry_delays_ms = [ 100; 200 ]

type db_kind = Db_state | Db_logs | Db_goals | Db_memories | Db_queue
  | Db_thread_history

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

let state_db =
  {
    label = "state DB";
    filename = "state_5.sqlite";
    kind = Db_state;
    open_phase = "open_state";
    migrate_phase = "migrate_state";
    background_reclamation = false;
    recovery = Backup_and_rebuild;
  }

let logs_db =
  {
    label = "log DB";
    filename = "logs_2.sqlite";
    kind = Db_logs;
    open_phase = "open_logs";
    migrate_phase = "migrate_logs";
    background_reclamation = true;
    recovery = Backup_and_rebuild;
  }

let goals_db =
  {
    label = "goals DB";
    filename = "goals_1.sqlite";
    kind = Db_goals;
    open_phase = "open_goals";
    migrate_phase = "migrate_goals";
    background_reclamation = false;
    recovery = Backup_and_rebuild;
  }

let memories_db =
  {
    label = "memories DB";
    filename = "memories_1.sqlite";
    kind = Db_memories;
    open_phase = "open_memories";
    migrate_phase = "migrate_memories";
    background_reclamation = false;
    recovery = Backup_and_rebuild;
  }

let memories_v2_db = { memories_db with filename = "memories_v2_1.sqlite" }

let queue_db =
  {
    label = "queue DB";
    filename = "queue_1.sqlite";
    kind = Db_queue;
    open_phase = "open_queue";
    migrate_phase = "migrate_queue";
    background_reclamation = false;
    recovery = Backup_and_rebuild;
  }

let thread_history_db =
  {
    label = "thread history DB";
    filename = "thread_history_1.sqlite";
    kind = Db_thread_history;
    open_phase = "open_thread_history";
    migrate_phase = "migrate_thread_history";
    background_reclamation = false;
    recovery = Backup_and_rebuild;
  }

let runtime_dbs =
  [
    state_db;
    logs_db;
    goals_db;
    memories_db;
    memories_v2_db;
    queue_db;
    thread_history_db;
  ]

(* Logs live under the logs home when configured; every other
   runtime DB lives under the sqlite home. *)
let db_path spec ~sqlite_home ~logs_home =
  let home =
    match (spec.kind, logs_home) with
    | Db_logs, Some logs -> logs
    | _ -> sqlite_home
  in
  home ^ "/" ^ spec.filename

let goals_db_path ~sqlite_home = db_path goals_db ~sqlite_home ~logs_home:None

(* ---------- journal mode policy ---------- *)

type journal_mode_policy =
  | Initialize_wal
  | Initialize_delete
  | Require_delete

let journal_prefers_rollback = function
  | Initialize_delete | Require_delete -> true
  | Initialize_wal -> false

(* NFS homes with the managed unsafe-enforce requirement require
   DELETE journaling; plain NFS initializes DELETE; local disk
   initializes WAL. *)
let journal_mode_policy ~is_nfs ~enforce_delete_on_nfs =
  if is_nfs && enforce_delete_on_nfs then Require_delete
  else if is_nfs then Initialize_delete
  else Initialize_wal

type pool_config = {
  max_connections : int;
  busy_timeout_secs : int;
  acquire_timeout_secs : int option;
}

(* Rollback-journal pools are smaller and wait far longer:
   writers serialize, so busy/acquire budgets grow. WAL pools
   run 5 connections with the default busy timeout. *)
let pool_config_for policy =
  if journal_prefers_rollback policy then
    {
      max_connections = 2;
      busy_timeout_secs = rollback_journal_busy_timeout_secs;
      acquire_timeout_secs = Some rollback_journal_acquire_timeout_secs;
    }
  else
    {
      max_connections = 5;
      busy_timeout_secs = default_busy_timeout_secs;
      acquire_timeout_secs = None;
    }

type synchronous_mode = Synchronous_normal | Synchronous_extra

(* after_connect: RequireDelete rejects any other journal on
   every connection; a DELETE journal gets synchronous=EXTRA
   (directory sync after journal removal), WAL gets NORMAL. *)
let after_connect policy ~journal =
  if policy = Require_delete && journal <> "delete" then
    Error
      (Printf.sprintf "NFS database requires DELETE journaling, found %s"
         journal)
  else if journal = "delete" then Ok (Some Synchronous_extra)
  else if journal = "wal" then Ok (Some Synchronous_normal)
  else Ok None

type database_kind = Runtime_db | Private_images_db

(* Empty-database initialization order: only an empty database
   adopts the requested journal mode (existing settings persist);
   auto_vacuum is set before the journal pragma (INCREMENTAL for
   runtime DBs, FULL for private images), and a fresh WAL file
   starts at synchronous=NORMAL so header writes do not pay
   EXTRA rollback syncs. *)
type init_step =
  | Init_check_empty
  | Init_sync_normal_fresh_wal
  | Init_auto_vacuum of string
  | Init_journal_mode of string
  | Init_match_synchronous
  | Init_return_connection_to_pool

let empty_db_init_steps policy kind ~page_count ~auto_vacuum_mode =
  let fresh_wal =
    if policy = Initialize_wal && page_count = 0 then
      [ Init_sync_normal_fresh_wal ]
    else []
  in
  let auto_vacuum =
    if auto_vacuum_mode = 0 then
      [
        Init_auto_vacuum
          (match kind with
          | Runtime_db -> "PRAGMA auto_vacuum = INCREMENTAL"
          | Private_images_db -> "PRAGMA auto_vacuum = FULL");
      ]
    else []
  in
  let journal =
    Init_journal_mode
      (match policy with
      | Initialize_wal -> "PRAGMA journal_mode = WAL"
      | Initialize_delete | Require_delete -> "PRAGMA journal_mode = DELETE")
  in
  [ Init_check_empty ] @ fresh_wal @ auto_vacuum
  @ [ journal; Init_match_synchronous; Init_return_connection_to_pool ]

let existing_db_init_steps =
  [ Init_check_empty; Init_match_synchronous; Init_return_connection_to_pool ]

(* The first after_connect error during pool open is surfaced
   directly (SQLx would otherwise retry and mask it as
   PoolTimedOut); lazy connections after open keep normal error
   handling. *)
type init_error_surface = Surface_first_error | Normal_pool_error

let init_error_surface ~during_open =
  if during_open then Surface_first_error else Normal_pool_error

(* ---------- busy retry ---------- *)

(* SQLite busy/locked extended codes that retry_on_busy treats
   as transient (SQLITE_BUSY=5, SQLITE_LOCKED=6 and their
   extended variants share the low byte). *)
let is_busy_code code = code land 0xff = 5 || code land 0xff = 6

type busy_retry_decision =
  | Retry_after_ms of int
  | Give_up_busy
  | Not_busy

(* retry_when: at most the two fixed delays, then the original
   error surfaces. *)
let busy_retry_decision ~attempt ~code =
  if not (is_busy_code code) then Not_busy
  else
    match List.nth_opt busy_retry_delays_ms attempt with
    | Some delay -> Retry_after_ms delay
    | None -> Give_up_busy

(* Write queries retry the standalone autocommit write with
   exactly the same bound inputs; RETURNING rows are decoded
   before commit. begin_immediate takes the write lock up front
   for read-modify-write transactions. *)
type transaction_mode = Begin_deferred | Begin_immediate | Begin_exclusive

let goal_store_transaction_mode = Begin_immediate

(* ---------- runtime init order / recovery ---------- *)

(* runtime.rs init: create the sqlite home, then open+migrate
   state, logs, goals, memories, queue in order; a failure
   closes every already-opened pool before returning. A corrupt
   logs DB is recovered (backup+rebuild) instead of failing
   startup; other DBs follow their spec recovery mode. *)
let init_open_order = [ Db_state; Db_logs; Db_goals; Db_memories; Db_queue ]

let pools_to_close_on_failure failed_kind =
  let rec take acc = function
    | [] -> List.rev acc
    | kind :: _ when kind = failed_kind -> List.rev acc
    | kind :: rest -> take (kind :: acc) rest
  in
  take [] init_open_order

type open_failure_outcome =
  | Recover_backup_and_rebuild
  | Fail_startup of string

let open_failure_outcome spec ~is_corruption ~message =
  match (spec.recovery, is_corruption) with
  | Backup_and_rebuild, true -> Recover_backup_and_rebuild
  | _ -> Fail_startup message

(* Migration runs inside one transaction under retry_on_busy; a
   failed migration rolls back before the error surfaces. *)
type migrate_step =
  | Migrate_begin
  | Migrate_run
  | Migrate_commit
  | Migrate_rollback

let migrate_steps ~succeeded =
  if succeeded then [ Migrate_begin; Migrate_run; Migrate_commit ]
  else [ Migrate_begin; Migrate_run; Migrate_rollback ]

(* Pool close is idempotent and drains in-flight checkouts;
   goals writes after close fail rather than reopening. *)
type goals_pool = {
  mutable closed : bool;
  mutable checked_out : int;
  config : pool_config;
}

let create_goals_pool policy =
  { closed = false; checked_out = 0; config = pool_config_for policy }

let checkout_connection pool =
  if pool.closed then Error "goals pool is closed"
  else if pool.checked_out >= pool.config.max_connections then
    Error "goals pool exhausted"
  else (
    pool.checked_out <- pool.checked_out + 1;
    Ok ())

let return_connection pool =
  pool.checked_out <- max 0 (pool.checked_out - 1)

let close_pool pool = pool.closed <- true
