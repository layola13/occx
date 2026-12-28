(* Differential-loop scan registry expansion: sqlite
   state runtime + V8 isolate runtime + process spawn/
   socket effect surfaces (tools side).  Registration
   only: no comparison is executed here (hard rule to
   2026-12-24 07:36 CST).  Extends the effects/regex
   registry with the surfaces transcribed in
   Codex_sqlite_state_runtime,
   Codex_v8_isolate_runtime and
   Codex_process_spawn_socket_runtime.  Each entry is
   concrete: command or harness call, exact input,
   expected surface byte-for-byte post-hard-rule.
   Classification per CONTRACT section 7.

   ococ reuse (copy-style): Codex_differential_scan_body
   entry type, Codex_differential_scan_diagnostics
   _policy_body detailed_entry, and
   Codex_differential_scan_effects_regex_body combined
   count reused unchanged. *)

module Scan = Codex_differential_scan_body
module Scan_diagnostics_policy =
  Codex_differential_scan_diagnostics_policy_body
module Scan_effects_regex =
  Codex_differential_scan_effects_regex_body

let detailed = Scan_diagnostics_policy.detailed

let sqlite_v8_spawn_scan_entries =
  [
    detailed "sqlite config equality ignores operational state"
      "state/src/sqlite.rs PartialEq"
      "codex_sqlite_state_runtime" Scan.State_compare "none-known"
      "harness: eq configs differing only in probes/locks"
      "same home/enforce/logs, different probe state"
      "equal; differing enforce or logs path unequal";
    detailed "sqlite validate log dir sidecar conflict"
      "state/src/sqlite.rs validate_log_dir"
      "codex_sqlite_state_runtime" Scan.Error_wording "none-known"
      "harness: validate_log_dir under each sidecar"
      "log_dir = state_5.sqlite-wal child"
      "InvalidInput log_dir conflicts with database file verbatim";
    detailed "sqlite nfs probe caching and error swallow"
      "state/src/sqlite.rs probe_nfs/prefers_rollback"
      "codex_sqlite_state_runtime" Scan.State_compare "none-known"
      "harness: probe twice, probe error"
      "nfs true; probe io error"
      "cached once; error not cached; prefers false on error";
    detailed "sqlite runtime and reclamation paths"
      "state/src/sqlite.rs runtime_db_paths/reclamation"
      "codex_sqlite_state_runtime" Scan.State_compare "none-known"
      "harness: paths with and without logs override"
      "7 specs, logs override set"
      "labels/paths/reclaim flags identical incl legacy log DB";
    detailed "sqlite open runtime ordering and init error"
      "state/src/sqlite.rs open_runtime_db"
      "codex_sqlite_state_runtime" Scan.State_compare "none-known"
      "harness: fail open, fail migrate"
      "open error; migrate error"
      "phase telemetry order; pool closed on migrate; label phase path";
    detailed "sqlite in-memory pool shape"
      "state/src/sqlite.rs open_in_memory_pool"
      "codex_sqlite_state_runtime" Scan.State_compare "none-known"
      "harness: inspect pool options"
      "in-memory pool"
      "max 1, no lifetime/idle, no ping, temp_store MEMORY";
    detailed "sqlite read-only and legacy cleanup pools"
      "state/src/sqlite.rs open_read_only/legacy"
      "codex_sqlite_state_runtime" Scan.State_compare "none-known"
      "harness: legacy missing/enforced/present"
      "three legacy states"
      "skip decisions + zero busy timeout shape identical";
    detailed "sqlite quick check claim once and classify"
      "state/src/sqlite/validation.rs"
      "codex_sqlite_state_runtime" Scan.State_compare "table-verify"
      "harness: quick_check twice same file id"
      "ok, finding, corruption error, timeout"
      "skipped second; complete/corrupted/incomplete mapping";
    detailed "sqlite corruption backup rebuild gate"
      "state/src/sqlite.rs connect_read_write_pool"
      "codex_sqlite_state_runtime" Scan.State_compare "none-known"
      "harness: corrupted with each recovery mode"
      "BackupAndRebuild vs Unavailable"
      "close+backup+warn+reconnect vs keep pool; log verbatim";
    detailed "sqlite nfs migration lock retry deadline"
      "state/src/sqlite/nfs.rs prepare_database"
      "codex_sqlite_state_runtime" Scan.State_compare "none-known"
      "harness: WouldBlock past 5s"
      "lock held 5s+"
      "100ms retries then give up; other errors propagate";
    detailed "sqlite nfs migration path set and failure wording"
      "state/src/sqlite/nfs.rs"
      "codex_sqlite_state_runtime" Scan.Error_wording "none-known"
      "harness: open state vs logs override failure"
      "state path; configured log dir path"
      "same-home set vs single; rerun vs separate-dir wording";
    detailed "sqlite private directory and file checks"
      "state/src/sqlite/private.rs"
      "codex_sqlite_state_runtime" Scan.Error_wording "none-known"
      "harness: modes 0700/0755, nlink 2, symlink"
      "private path variants"
      "verbatim private/regular wordings; sidecar skip";
    detailed "sqlite private pool policy export nfs read"
      "state/src/sqlite/private.rs open_pool"
      "codex_sqlite_state_runtime" Scan.State_compare "none-known"
      "harness: export/read/write on nfs and local"
      "access x nfs x needs-migration"
      "RequireDelete/InitializeWal/bail wording identical";
    detailed "sqlite macos acl deny-only and no-entries"
      "state/src/sqlite/private.rs check_acl"
      "codex_sqlite_state_runtime" Scan.Error_wording "oracle-injected"
      "harness: acl entries deny/allow/none"
      "extended acl variants"
      "deny-only ok; allow rejected; no-entries wording";
    detailed "sqlite busy extended codes and retry delays"
      "state/src/sqlite/busy_retry.rs"
      "codex_sqlite_state_runtime" Scan.State_compare "none-known"
      "harness: busy codes 5/261/517/773 other"
      "extended code sweep"
      "only busy family retries, delays 100/200, 3 attempts";
    detailed "sqlite begin immediate and returning write"
      "state/src/sqlite/busy_retry.rs"
      "codex_sqlite_state_runtime" Scan.State_compare "none-known"
      "harness: returning write busy then ok"
      "BEGIN IMMEDIATE returning row"
      "row exposed only after commit; admission retry only";
    detailed "sqlite migrations ignore missing and checksum"
      "state/src/migrations.rs runtime_migrator"
      "codex_sqlite_state_runtime" Scan.State_compare "none-known"
      "harness: newer applied version, bad checksum"
      "applied 999; mismatched known"
      "ignore missing ok; VersionMismatch on known";
    detailed "sqlite migration line ending checksum"
      "state/src/migrations.rs matches_checksum"
      "codex_sqlite_state_runtime" Scan.Wire_bytes "none-known"
      "harness: crlf vs lf embedded sql"
      "same migration both endings"
      "checksum accepted under either ending";
    detailed "sqlite recency version repair"
      "state/src/migrations.rs run_migrations"
      "codex_sqlite_state_runtime" Scan.State_compare "none-known"
      "harness: applied 38 with 39 checksum"
      "state db recency state"
      "version rewritten 38 to 39 keeping checksum";
    detailed "sqlite migration inventory verbatim"
      "state/*_migrations filenames"
      "codex_sqlite_state_runtime" Scan.Golden_snapshot "table-verify"
      "ls each migrations dir, byte compare lists"
      "7 migration sets"
      "64+2+2+2+2+1+11 names in version order";
    detailed "sqlite connection pragmas and require delete"
      "state/src/sqlite/connection.rs"
      "codex_sqlite_state_runtime" Scan.Error_wording "none-known"
      "harness: after_connect journals wal/delete/other"
      "RequireDelete with wal"
      "verbatim NFS requires DELETE wording; EXTRA on delete";
    detailed "v8 init once jit mode conflict"
      "code-mode-runtime/src/v8_init.rs"
      "codex_v8_isolate_runtime" Scan.Error_wording "none-known"
      "harness: init enabled then disabled"
      "two initialize_v8 calls"
      "already initialized with JIT enabled verbatim";
    detailed "v8 init flags and icu order"
      "code-mode-runtime/src/v8_init.rs"
      "codex_v8_isolate_runtime" Scan.State_compare "none-known"
      "harness: capture flag strings both modes"
      "enabled and disabled init"
      "sort workaround flags verbatim; jitless only disabled";
    detailed "v8 ensure initialized accepts winner"
      "code-mode-runtime/src/v8_init.rs"
      "codex_v8_isolate_runtime" Scan.State_compare "none-known"
      "harness: explicit disabled then ensure"
      "disabled first"
      "ensure ok, mode stays disabled";
    detailed "v8 spawn runtime ordering and handle failure"
      "code-mode-runtime/src/runtime/mod.rs spawn_runtime"
      "codex_v8_isolate_runtime" Scan.State_compare "none-known"
      "harness: drop handle sender"
      "init failure path"
      "failed to initialize code mode runtime verbatim";
    detailed "v8 panic supervision handler and event"
      "code-mode-runtime/src/runtime/mod.rs"
      "codex_v8_isolate_runtime" Scan.State_compare "none-known"
      "harness: panic before init with/without handler"
      "runtime thread panic probe"
      "reason verbatim + ThreadPanicked both ways";
    detailed "v8 isolate lifecycle started before evaluate"
      "code-mode-runtime/src/runtime/mod.rs run_runtime"
      "codex_v8_isolate_runtime" Scan.State_compare "none-known"
      "harness: notify started then loop"
      "cell with notify"
      "Started precedes Notify; globals failure result empty writes";
    detailed "v8 command loop checkpoint and settled drop"
      "code-mode-runtime/src/runtime/mod.rs"
      "codex_v8_isolate_runtime" Scan.State_compare "none-known"
      "harness: tool response resolving promise"
      "pending then fulfilled"
      "microtask checkpoint then completion; promise dropped";
    detailed "v8 pending frontier pause resume terminate"
      "code-mode-runtime/src/runtime/mod.rs"
      "codex_v8_isolate_runtime" Scan.State_compare "none-known"
      "harness: timeout fired while paused"
      "60s timer cell paused"
      "no output until Resume; Pending re-sent; Terminate ends";
    detailed "v8 result capture exit suppression"
      "code-mode-runtime/src/runtime/mod.rs send_scope_result"
      "codex_v8_isolate_runtime" Scan.State_compare "none-known"
      "harness: getter calls exit during error render"
      "exit in getter"
      "writes captured after getters; error dropped";
    detailed "v8 termination through try catch fallback"
      "code-mode-runtime/src/runtime/mod.rs tests"
      "codex_v8_isolate_runtime" Scan.State_compare "none-known"
      "harness: terminate in getter fallback loop"
      "image getter infinite loop"
      "result error present, no continued output";
    detailed "v8 value serialize paths and number precision"
      "code-mode-runtime/src/runtime/value.rs"
      "codex_v8_isolate_runtime" Scan.Render_bytes "wording-verify"
      "harness: text() over value classes"
      "undefined/null/NaN/-0/bigint/object"
      "toString vs JSON fallback; JS number names";
    detailed "v8 utf16 lossy surrogate handling"
      "runtime/value.rs to_rust_string_lossy"
      "codex_v8_isolate_runtime" Scan.Render_bytes "none-known"
      "harness: unpaired and paired surrogates"
      "utf16 unit samples"
      "U+FFFD replacement; pair decodes";
    detailed "v8 image scheme gate and detail precedence"
      "code-mode-runtime/src/runtime/value.rs"
      "codex_v8_isolate_runtime" Scan.Error_wording "none-known"
      "harness: image urls and details"
      "http/data/empty/bad detail"
      "remote/invalid/expects wordings; explicit detail wins";
    detailed "spawn event log replay bounds"
      "exec-server/src/process.rs ExecProcessEventLog"
      "codex_process_spawn_socket_runtime" Scan.State_compare "none-known"
      "harness: publish large output exited closed"
      "capacity 8 events 3 bytes"
      "replay exited+closed only; retained bytes bounded";
    detailed "spawn event seq and retained length"
      "exec-server/src/process.rs ExecProcessEvent"
      "codex_process_spawn_socket_runtime" Scan.State_compare "none-known"
      "harness: seq/len per variant"
      "output/exited/closed/failed"
      "failed unsequenced; lifecycle len zero";
    detailed "spawn receiver replay before live lagged"
      "exec-server/src/process.rs receiver"
      "codex_process_spawn_socket_runtime" Scan.State_compare "none-known"
      "harness: subscribe then publish, lag receiver"
      "replay plus live events"
      "replay first; lagged recovers via read seq";
    detailed "spawn backend start gate ordering"
      "exec-server/src/process.rs ExecBackend"
      "codex_process_spawn_socket_runtime" Scan.Error_wording "none-known"
      "harness: decider plus cancelled token"
      "both options set"
      "network policy error first; cancelled no dispatch";
    detailed "spawn trait defaults graceful abandon prewarm"
      "exec-server/src/process.rs traits"
      "codex_process_spawn_socket_runtime" Scan.Error_wording "none-known"
      "harness: default backend operations"
      "prewarm remote; abandon start"
      "verbatim unsupported wordings; terminate spawned";
    detailed "socket private directory mode repair"
      "uds/src/lib.rs prepare_private_socket_directory"
      "codex_process_spawn_socket_runtime" Scan.State_compare "none-known"
      "harness: existing dir modes 0600/0755/file"
      "socket dir variants"
      "exact 0700 repaired; non-dir wording verbatim";
    detailed "socket stale path unix windows split"
      "uds/src/lib.rs is_stale_socket_path"
      "codex_process_spawn_socket_runtime" Scan.State_compare "none-known"
      "harness: socket/regular/missing paths"
      "three path kinds"
      "unix type check; windows existence only";
    detailed "socket connect canonicalize retry"
      "uds/src/lib.rs connect_stream"
      "codex_process_spawn_socket_runtime" Scan.State_compare "none-known"
      "harness: long symlink path connect"
      "path over sun_path"
      "InvalidInput canonicalize retry once; others propagate";
  ]

let sqlite_v8_spawn_scan_entry_count =
  List.length sqlite_v8_spawn_scan_entries

let sqlite_v8_spawn_scan_method_counts =
  let count method_ =
    List.length
      (List.filter
         (fun e ->
           e.Scan_diagnostics_policy.base.Scan.method_ = method_)
         sqlite_v8_spawn_scan_entries)
  in
  List.map
    (fun method_ -> (Scan.compare_method_name method_, count method_))
    [
      Scan.Tool_round_bytes; Scan.State_compare;
      Scan.Golden_snapshot; Scan.Wire_bytes; Scan.Render_bytes;
      Scan.Score_order; Scan.Error_wording;
    ]

let combined_scan_entry_count =
  Scan_effects_regex.combined_scan_entry_count
  + sqlite_v8_spawn_scan_entry_count

let sqlite_v8_spawn_scan_surfaces_unique =
  let surfaces =
    List.map
      (fun e -> e.Scan_diagnostics_policy.base.Scan.surface)
      sqlite_v8_spawn_scan_entries
  in
  List.length surfaces
  = List.length (List.sort_uniq compare surfaces)

let sqlite_v8_spawn_scan_all_detailed =
  List.for_all
    (fun e ->
      e.Scan_diagnostics_policy.command <> ""
      && e.Scan_diagnostics_policy.input <> ""
      && e.Scan_diagnostics_policy.expected <> "")
    sqlite_v8_spawn_scan_entries
