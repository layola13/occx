(* Live body wiring semantics, cli side (round 9).
   Upstream baseline 52baeae.  Round 8 (codex_cli_pipeline_drivers) wired
   the installer/update/bundle pipelines; this module is the layer
   underneath them: the daemon lifecycle bodies themselves
   (start/stop/restart/health/signal/lock order), the helper-main
   entry contracts behind the arg0 routing table, tar header
   checksum validation and sparse entries as the bundle unpacker
   observes them, and the cli-side orchestration order for store
   replace/cleanup, RSA archive verification, gzip, blake3 package
   identity and bundled-bwrap sealing.  Bodies that belong to
   owning tracks (HTTP transport, RSA primitive, DEFLATE codec,
   blake3 compression, sandbox policy, app-server protocol) enter
   as injected effects; order, guards, retry, cancellation, error
   precedence and wording live here.  Nothing was run live (12h
   hard rule to 2026-12-24 07:36 CST); this is 1:1 semantic
   transcription plus minimal compile sanity.

   Upstream sources, per section:
   1. Daemon lifecycle: app-server-daemon/src/lib.rs (run /
      bootstrap / ensure_remote_control_ready / set_remote_control
      / Daemon::from_environment / start / restart_with_settings /
      try_restart_if_running / stop / version / wait_until_ready /
      bootstrap_locked / ensure_managed_updater / is_bootstrapped /
      operation lock), launch.rs (start_with_features /
      restart_with_features / restart alias handling),
      settings.rs, client.rs (probe/initialize/shutdown),
      thread_recovery.rs, diagnostics.rs, background_command.rs.
   2. Pid backend: backend/mod.rs, backend/pid.rs (state machine,
      stop_with_grace, reservation lock, stderr tail, signals),
      backend/pid_start.rs (detached launch + PID publication),
      backend/stderr_log.rs, managed_install.rs (package root /
      stable release / blake3 identity / version probe).
   3. Helper mains: arg0/src/lib.rs routing (round 8) plus each
      helper's own entry: linux-sandbox/src/lib.rs run_main,
      apply-patch/src/standalone_executable.rs,
      exec-server/src/arg0_exec_helper.rs + fs_helper_main.rs,
      mxc-sandbox/src/lib.rs run_main,
      windows-sandbox-rs/src/wrapper.rs
      run_windows_sandbox_wrapper_main,
      cli/src/shared_sandbox_launcher.rs run,
      cli/src/sandbox_setup.rs / sandbox_uninstall.rs,
      cli/src/main.rs app-server daemon subcommand dispatch.
   4. Tar checksum/sparse: plugin-materialization/src/
      plugin_bundle_archive.rs over the tar crate (0.4.45,
      default-features off) entry stream; header layout, checksum
      and sparse-map shapes cross-checked against the protocol
      track's archive codec transcription (same crate).
   5. Store replace/cleanup: plugin-materialization/src/store.rs
      (replace_remote_plugin_root / replace_local_plugin_root /
      replace_plugin_root / detach / cleanup_backup /
      staging_dir_for / PluginStoreEntryState::read /
      remove_old_plugin_versions / copy_dir_recursive),
      remote_bundle.rs install/stage order.
   6. RSA verify: plugin-archive-verification/src/
      archive_verification.rs + archive_signing_keys.rs (aws-lc-rs
      RSA_PKCS1_2048_8192_SHA256 verify_digest_sig is the owning
      primitive; metadata/digest/key-cache order is here).
   7. gzip/blake3/bwrap order: plugin_bundle_archive.rs pack/
      unpack gzip framing, managed_install.rs + prepare_install.rs
      blake3 call sites, linux-sandbox/src/bundled_bwrap.rs
      prepare/seal/verify, arg0 register_self_helper call site.
   8. Release pruning: app-server-daemon/src/release_pruning.rs.

   Reuse (ococ): checked lib/cli.ml, lib/platform.ml
   (Process.spawn setsid shape, kill signal mapping -- opencode
   cross-spawn semantics), lib/fs_util.ml, sqrequest/ -- none
   carries codex daemon/helper/store wording or order; per the
   lion criterion nothing is carried verbatim.  In-library reuse:
   Codex_cli_pipeline_drivers helper-role resolution, tar path/size
   guards and unpack error taxonomy, Codex_arg0 marker spellings.
   New-write share: 100% of this module. *)

module Pipeline_drivers = Codex_cli_pipeline_drivers
module Arg0 = Codex_arg0

let starts_with s prefix =
  let n = String.length prefix in
  String.length s >= n && String.sub s 0 n = prefix

let ends_with s suffix =
  let n = String.length suffix in
  String.length s >= n && String.sub s (String.length s - n) n = suffix

let join_path a b = if a = "" then b else if ends_with a "/" then a ^ b else a ^ "/" ^ b

let parent_path path =
  match String.rindex_opt path '/' with
  | None -> None
  | Some 0 -> Some "/"
  | Some i -> Some (String.sub path 0 i)

let basename_path path =
  match String.rindex_opt path '/' with
  | None -> path
  | Some i -> String.sub path (i + 1) (String.length path - i - 1)

(* Path::with_extension: replaces the final extension (after the
   last dot in the file name, a leading dot does not count), or
   appends one.  Daemon pid/lock/log sibling names all derive
   this way: daemon.pid -> daemon.pid.lock / daemon.stderr.log /
   daemon.sock / daemon.shutdown / daemon.ready / daemon.pid.tmp. *)
let with_extension path ext =
  let dir, name =
    match parent_path path with
    | Some d -> (d, basename_path path)
    | None -> ("", path)
  in
  let stem =
    match String.rindex_opt name '.' with
    | Some 0 | None -> name
    | Some i -> String.sub name 0 i
  in
  let name = if ext = "" then stem else stem ^ "." ^ ext in
  if dir = "" then name else join_path dir name

let json_escape s =
  let b = Buffer.create (String.length s + 2) in
  String.iter
    (fun c ->
      match c with
      | '"' -> Buffer.add_string b "\\\""
      | '\\' -> Buffer.add_string b "\\\\"
      | '\n' -> Buffer.add_string b "\\n"
      | '\r' -> Buffer.add_string b "\\r"
      | '\t' -> Buffer.add_string b "\\t"
      | c when Char.code c < 0x20 ->
          Buffer.add_string b (Printf.sprintf "\\u%04x" (Char.code c))
      | c -> Buffer.add_char b c)
    s;
  Buffer.contents b

let json_string s = "\"" ^ json_escape s ^ "\""

(* ================================================================= *)
(* 1. Daemon lifecycle: constants, paths, settings, outputs          *)
(* ================================================================= *)

(* app-server-daemon/src/lib.rs constants.  START_TIMEOUT is 30s on
   macos/linux (cold rotational-disk start, older-updater handoff),
   10s elsewhere; START_POLL_INTERVAL 50ms everywhere.  The
   operation-lock timeout leaves room for the longest graceful
   stop (MAX_SHUTDOWN_GRACE_SECONDS = 300) plus forced-exit check
   and restart: 300 + 75 = 375s. *)
let daemon_start_poll_ms = 50
let daemon_start_timeout_secs ~os = if os = "macos" || os = "linux" then 30 else 10
let daemon_max_shutdown_grace_seconds = 5 * 60
let daemon_operation_lock_timeout_secs = daemon_max_shutdown_grace_seconds + 75
let daemon_legacy_pid_file_name = "app-server.pid"
let daemon_legacy_update_pid_file_name = "app-server-updater.pid"
let daemon_pid_file_name = "daemon.pid"
let daemon_update_pid_file_name = "daemon-updater.pid"
let daemon_operation_lock_file_name = "daemon.lock"
let daemon_settings_file_name = "settings.json"
let daemon_state_dir_name = "app-server-daemon"
let daemon_unmanaged_error =
  "app server is running but is not managed by codex app-server daemon"
let daemon_unsupported_platform_error =
  "codex app-server daemon lifecycle is only supported on Unix and Windows platforms"

type daemon_caller =
  | Caller_lifecycle_command (* diagnostics to stderr *)
  | Caller_feature_aware_command (* diagnostics to tracing::info *)
  | Caller_tui_auto_start (* tracing; output skips managed version probe *)

let diagnostic_sink = function
  | Caller_lifecycle_command -> `Stderr
  | Caller_feature_aware_command | Caller_tui_auto_start -> `Tracing_info

type daemon_paths = {
  caller : daemon_caller;
  socket_path : string;
  pid_file : string;
  update_pid_file : string;
  operation_lock_file : string;
  settings_file : string;
  managed_codex_bin : string;
}

(* Daemon::from_environment: CODEX_HOME resolution failure is
   "failed to resolve CODEX_HOME" (context over the resolver
   error); the control socket path comes from app-server-transport;
   state dir is $CODEX_HOME/app-server-daemon.  The pid namespace
   is chosen by whether the managed bin lives under
   packages/standalone (legacy names, so old CLIs do not mistake a
   daemon-owned install for their backend) or the dedicated
   packages/app-server-daemon root (daemon.* names). *)
let daemon_pid_names ~codex_home ~managed_codex_bin =
  if starts_with managed_codex_bin (join_path codex_home "packages/standalone")
  then (daemon_legacy_pid_file_name, daemon_legacy_update_pid_file_name)
  else (daemon_pid_file_name, daemon_update_pid_file_name)

let daemon_paths_of ~caller ~codex_home ~socket_path ~managed_codex_bin =
  let state_dir = join_path codex_home daemon_state_dir_name in
  let pid_name, update_name = daemon_pid_names ~codex_home ~managed_codex_bin in
  {
    caller;
    socket_path;
    pid_file = join_path state_dir pid_name;
    update_pid_file = join_path state_dir update_name;
    operation_lock_file = join_path state_dir daemon_operation_lock_file_name;
    settings_file = join_path state_dir daemon_settings_file_name;
    managed_codex_bin;
  }

(* current_installation: called ONLY after taking the operation
   lock -- an explicit update may have migrated the package and
   PID namespace while this command waited.  Re-derives the managed
   bin and pid names from the settings file's grandparent (the
   Codex home); a settings path without one is
   "daemon settings path has no Codex home".  Socket, lock and
   settings paths never move. *)
let daemon_home_of paths =
  match parent_path paths.settings_file with
  | Some state -> parent_path state
  | None -> None

let daemon_current_installation paths ~managed_codex_bin =
  match daemon_home_of paths with
  | None -> Error "daemon settings path has no Codex home"
  | Some home ->
      let pid_name, update_name = daemon_pid_names ~codex_home:home ~managed_codex_bin in
      Ok
        {
          paths with
          managed_codex_bin;
          pid_file = join_path (Option.get (parent_path paths.pid_file)) pid_name;
          update_pid_file =
            join_path (Option.get (parent_path paths.update_pid_file)) update_name;
        }

let daemon_manual_update_socket_path paths = with_extension paths.update_pid_file "sock"
let daemon_stderr_log_path pid_file = with_extension pid_file "stderr.log"

(* LifecycleStatus / BootstrapStatus / RemoteControlStatus serde
   camelCase wire names; BackendKind has exactly one variant. *)
type lifecycle_status =
  | Status_already_running
  | Status_started
  | Status_restarted
  | Status_stopped
  | Status_not_running
  | Status_running

let lifecycle_status_wire = function
  | Status_already_running -> "alreadyRunning"
  | Status_started -> "started"
  | Status_restarted -> "restarted"
  | Status_stopped -> "stopped"
  | Status_not_running -> "notRunning"
  | Status_running -> "running"

let backend_kind_wire = "pid"

type lifecycle_output = {
  out_status : lifecycle_status;
  out_backend : bool; (* Some(BackendKind::Pid) *)
  out_pid : int option;
  out_managed_codex_path : string;
  out_managed_codex_version : string option;
  out_socket_path : string;
  out_cli_version : string option;
  out_app_server_version : string option;
}

(* LifecycleOutput JSON field order is declaration order; backend,
   pid, cliVersion and appServerVersion are skip_serializing_if
   None, managedCodexVersion is always present (null allowed). *)
let lifecycle_output_json o =
  let fields =
    [ Printf.sprintf "\"status\":%s" (json_string (lifecycle_status_wire o.out_status)) ]
  in
  let fields =
    if o.out_backend then fields @ [ "\"backend\":\"pid\"" ] else fields
  in
  let fields =
    match o.out_pid with
    | Some pid -> fields @ [ Printf.sprintf "\"pid\":%d" pid ]
    | None -> fields
  in
  let fields =
    fields
    @ [
        Printf.sprintf "\"managedCodexPath\":%s" (json_string o.out_managed_codex_path);
        (match o.out_managed_codex_version with
         | Some v -> Printf.sprintf "\"managedCodexVersion\":%s" (json_string v)
         | None -> "\"managedCodexVersion\":null");
        Printf.sprintf "\"socketPath\":%s" (json_string o.out_socket_path);
      ]
  in
  let fields =
    match o.out_cli_version with
    | Some v -> fields @ [ Printf.sprintf "\"cliVersion\":%s" (json_string v) ]
    | None -> fields
  in
  let fields =
    match o.out_app_server_version with
    | Some v -> fields @ [ Printf.sprintf "\"appServerVersion\":%s" (json_string v) ]
    | None -> fields
  in
  "{" ^ String.concat "," fields ^ "}"

(* BootstrapOutput: no skipped fields, status always
   "bootstrapped", cliVersion a plain String (not Option). *)
let bootstrap_output_json ~auto_update_enabled ~remote_control_enabled
    ~managed_codex_path ~managed_codex_version ~socket_path ~cli_version
    ~app_server_version =
  Printf.sprintf
    "{\"status\":\"bootstrapped\",\"backend\":\"pid\",\"autoUpdateEnabled\":%b,\"remoteControlEnabled\":%b,\"managedCodexPath\":%s,\"managedCodexVersion\":%s,\"socketPath\":%s,\"cliVersion\":%s,\"appServerVersion\":%s}"
    auto_update_enabled remote_control_enabled (json_string managed_codex_path)
    (match managed_codex_version with
     | Some v -> json_string v
     | None -> "null")
    (json_string socket_path) (json_string cli_version)
    (json_string app_server_version)

type remote_control_mode = Rc_enabled | Rc_disabled

let remote_control_mode_is_enabled = function Rc_enabled -> true | Rc_disabled -> false

let remote_control_status_wire ~already mode =
  match (already, mode) with
  | false, Rc_enabled -> "enabled"
  | false, Rc_disabled -> "disabled"
  | true, Rc_enabled -> "alreadyEnabled"
  | true, Rc_disabled -> "alreadyDisabled"

(* RemoteControlOutput field order: status, backend?, 
   remoteControlEnabled, socketPath, cliVersion, appServerVersion?. *)
let remote_control_output_json ~already ~mode ~backend ~socket_path ~cli_version
    ~app_server_version =
  let fields =
    [
      Printf.sprintf "\"status\":%s"
        (json_string (remote_control_status_wire ~already mode));
    ]
  in
  let fields = if backend then fields @ [ "\"backend\":\"pid\"" ] else fields in
  let fields =
    fields
    @ [
        Printf.sprintf "\"remoteControlEnabled\":%b"
          (remote_control_mode_is_enabled mode);
        Printf.sprintf "\"socketPath\":%s" (json_string socket_path);
        Printf.sprintf "\"cliVersion\":%s" (json_string cli_version);
      ]
  in
  let fields =
    match app_server_version with
    | Some v -> fields @ [ Printf.sprintf "\"appServerVersion\":%s" (json_string v) ]
    | None -> fields
  in
  "{" ^ String.concat "," fields ^ "}"

(* ensure_supported_platform + windows elevation gate order for the
   public entry points: platform first everywhere; on Windows
   ensure_not_elevated runs for run(Start|Restart only -- Stop and
   Version may run elevated), bootstrap, ensure_remote_control_
   ready, set_remote_control, run_pid_update_loop and update, but
   NOT for enable_remote_control_on_socket / start_remote_control_
   pairing / probe / maintain_stderr_log / ensure_updates_allowed. *)
type daemon_entry =
  | Entry_run_start
  | Entry_run_restart
  | Entry_run_stop
  | Entry_run_version
  | Entry_bootstrap
  | Entry_ensure_remote_control_ready
  | Entry_enable_remote_control_on_socket
  | Entry_start_pairing
  | Entry_set_remote_control
  | Entry_pid_update_loop
  | Entry_update
  | Entry_probe_version
  | Entry_maintain_stderr_log
  | Entry_ensure_updates_allowed

let daemon_entry_elevation_gate ~os entry =
  os = "windows"
  &&
  match entry with
  | Entry_run_start | Entry_run_restart | Entry_bootstrap
  | Entry_ensure_remote_control_ready | Entry_set_remote_control
  | Entry_pid_update_loop | Entry_update ->
      true
  | Entry_run_stop | Entry_run_version | Entry_enable_remote_control_on_socket
  | Entry_start_pairing | Entry_probe_version | Entry_maintain_stderr_log
  | Entry_ensure_updates_allowed ->
      false

let daemon_entry_platform_gate = function
  | Entry_probe_version | Entry_maintain_stderr_log | Entry_ensure_updates_allowed ->
      false
  | _ -> true

(* ---- settings.rs ---- *)

let settings_default_update_interval_minutes = 60
let settings_default_shutdown_grace_seconds = 60

type daemon_settings = {
  set_remote_control_enabled : bool;
  set_feature_overrides : (string * bool) list; (* BTreeMap: sorted *)
  set_auto_update_enabled : bool;
  set_update_interval_minutes : int;
  set_shutdown_grace_seconds : int;
}

let daemon_settings_default =
  {
    set_remote_control_enabled = false;
    set_feature_overrides = [];
    set_auto_update_enabled = true;
    set_update_interval_minutes = settings_default_update_interval_minutes;
    set_shutdown_grace_seconds = settings_default_shutdown_grace_seconds;
  }

let settings_validate_shutdown_grace seconds =
  if seconds <= daemon_max_shutdown_grace_seconds then Ok ()
  else
    Error
      (Printf.sprintf "shutdown grace must be between 0 and %d seconds"
         daemon_max_shutdown_grace_seconds)

let settings_validate_update_interval minutes =
  if minutes > 0 then Ok () else Error "update interval must be positive"

(* Validation ORDER differs by loader: DaemonSettings::load
   validates updater (interval) BEFORE shutdown grace;
   UpdaterSettings::load validates grace before interval.  A file
   violating both therefore reports different errors per caller. *)
let settings_load_validation_order = [ "updater.update_interval"; "shutdown_grace" ]
let updater_settings_load_validation_order = [ "shutdown_grace"; "updater.update_interval" ]

(* read_settings: NotFound -> Default (missing file is not an
   error); other read errors "failed to read settings {path}";
   parse errors "failed to parse settings {path}".  Stored shape
   is camelCase with serde defaults per field: remoteControlEnabled
   false, featureOverrides {}, shutdownGraceSeconds 60, updater
   {autoUpdateEnabled true, updateIntervalMinutes 60}; unknown
   keys are ignored on load and PRESERVED on save (save re-reads
   the raw map). *)
let settings_read_error path source = Printf.sprintf "failed to read settings %s: %s" path source
let settings_parse_error path source =
  Printf.sprintf "failed to parse settings %s: %s" path source

(* load_for_stop never fails: unreadable/partial settings fall back
   to defaults, keeping only a shutdownGraceSeconds that parses
   and is within [0, 300]; every other field is the default (so a
   stop never honours feature overrides or remote-control state). *)
let settings_for_stop ~parsed_grace =
  let grace =
    match parsed_grace with
    | Some s when s <= daemon_max_shutdown_grace_seconds -> s
    | _ -> settings_default_shutdown_grace_seconds
  in
  { daemon_settings_default with set_shutdown_grace_seconds = grace }

(* save: create parent dirs ("failed to create daemon settings
   directory {parent}"), re-read raw map, set remoteControlEnabled,
   set or REMOVE featureOverrides (empty map removes the key --
   absence is the canonical empty), pretty JSON, write
   settings.tmp (with_extension "tmp": settings.json -> settings.tmp)
   "failed to write daemon settings {tmp}", rename over the file
   "failed to replace daemon settings {path}".  Note save does NOT
   write autoUpdate/interval/grace back: those are user-edited
   inputs preserved via the raw map. *)
let settings_tmp_path path = with_extension path "tmp"

let settings_save_steps =
  [
    "create_dir_all(parent)";
    "read raw settings map (missing = empty)";
    "insert remoteControlEnabled";
    "insert featureOverrides or remove key when empty";
    "serialize pretty JSON";
    "write settings.tmp";
    "rename settings.tmp over settings.json";
  ]

(* telemetry_tags: validates the same snapshot it presence-checks;
   tag order auto_update, auto_update_setting,
   update_interval_setting, shutdown_grace_setting; presence is
   about the raw keys, value about the parsed settings. *)
let settings_telemetry_tags ~auto_update_enabled ~updater_has_auto
    ~updater_has_interval ~has_grace =
  let presence b = if b then "configured" else "default" in
  [
    ("auto_update", if auto_update_enabled then "enabled" else "disabled");
    ("auto_update_setting", presence updater_has_auto);
    ("update_interval_setting", presence updater_has_interval);
    ("shutdown_grace_setting", presence has_grace);
  ]

(* ---- client.rs probe ---- *)

let client_name = "codex_app_server_daemon"
let client_title = "Codex App Server Daemon"
let client_initialize_request_id = 1
let client_control_socket_timeout_secs = 2

(* initialize params: clientInfo {name, title, version}; capabilities
   present ONLY when experimental_api (then {experimentalApi:true,
   ..default}); probe passes false.  Request id is Integer(1),
   method "initialize", trace None. *)
let client_initialize_params_json ~cli_version ~experimental_api =
  let caps =
    if experimental_api then ",\"capabilities\":{\"experimentalApi\":true}" else ""
  in
  Printf.sprintf
    "{\"clientInfo\":{\"name\":%s,\"title\":%s,\"version\":%s}%s}"
    (json_string client_name) (json_string client_title) (json_string cli_version)
    caps

(* probe order: whole probe under one 2s timeout
   ("timed out probing app-server control socket {path}" wraps any
   inner error as context, including a fast failure racing the
   deadline); connect unix socket ("failed to connect to {path}"),
   websocket upgrade ws://localhost/ ("failed to upgrade {path}"),
   initialize request ("failed to send initialize request"),
   response loop (each read also 2s: "timed out waiting for
   initialize response"; non-Response frames and Responses with a
   different id are skipped, non-Text frames skipped inside
   read_message, closed socket "app-server closed the control
   socket", bad JSON "failed to parse app-server JSON-RPC
   message"), parse InitializeResponse ("failed to parse initialize
   response"), send "initialized" notification with params None
   ("failed to send initialized notification"), close best-effort
   (errors ignored), THEN parse version from userAgent -- so a
   malformed userAgent fails after a clean close. *)
let client_probe_steps =
  [
    "timeout(2s) around whole probe";
    "unix connect";
    "websocket upgrade ws://localhost/";
    "send initialize id=1";
    "read until Response id=1 (skip other frames)";
    "parse InitializeResponse";
    "send initialized notification";
    "close (ignore error)";
    "parse version from userAgent";
  ]

(* parse_version_from_user_agent: split_once('/'), then first
   whitespace token of the rest, non-empty. *)
let parse_version_from_user_agent ua =
  match String.index_opt ua '/' with
  | None -> Error "app-server user-agent omitted version separator"
  | Some i ->
      let rest = String.sub ua (i + 1) (String.length ua - i - 1) in
      let version =
        match String.index_opt rest ' ' with
        | Some j -> String.sub rest 0 j
        | None -> (
            match String.index_opt rest '\t' with
            | Some j -> String.sub rest 0 j
            | None -> rest)
      in
      if version = "" then Error "app-server user-agent omitted version"
      else Ok version

(* Windows request_shutdown: ws://localhost/daemon/shutdown, send
   pid as decimal text, await a Text ack equal to the same decimal
   ("shutdown socket closed without acknowledgment" on EOF,
   "shutdown acknowledgment did not match the managed process
   {pid}" on mismatch), close, all under 2s ("timed out waiting
   for managed app-server shutdown acknowledgment"). *)
let client_shutdown_ack_ok ~pid ack = ack = string_of_int pid

(* ================================================================= *)
(* 2. Daemon lifecycle drivers (lib.rs + launch.rs)                  *)
(* ================================================================= *)

(* Operation lock: open_operation_lock_file creates the state dir
   first -- on unix the Codex home parent too (create_dir_all(home)
   so a fresh/missing home works), then
   prepare_private_socket_directory(state) with context "failed to
   create daemon state directory {parent}"; open create/truncate
   (false)/write "failed to open daemon operation lock {file}".
   acquire polls try_lock (flock LOCK_EX|LOCK_NB on unix;
   EWOULDBLOCK = contended, other errors "failed to lock daemon
   operation"; non-unix/windows try_lock always succeeds) every
   50ms until the 375s deadline, then "timed out waiting for
   daemon operation lock {file}".  The lock is an RAII file: held
   for the whole command, released by drop at scope exit -- every
   early return below releases it, including errors. *)
type lock_effects = {
  lock_prepare_dirs : unit -> (unit, string) result;
  lock_open : unit -> (unit, string) result;
  lock_try : unit -> (bool, string) result;
  lock_now_ms : unit -> int;
  lock_sleep_ms : int -> unit;
}

let acquire_operation_lock ~lock_file effects =
  match effects.lock_prepare_dirs () with
  | Error e -> Error e
  | Ok () -> (
      match effects.lock_open () with
      | Error e -> Error e
      | Ok () ->
          let deadline =
            effects.lock_now_ms () + (daemon_operation_lock_timeout_secs * 1000)
          in
          let rec poll () =
            match effects.lock_try () with
            | Error e -> Error e
            | Ok true -> Ok ()
            | Ok false ->
                if effects.lock_now_ms () >= deadline then
                  Error
                    (Printf.sprintf "timed out waiting for daemon operation lock %s"
                       lock_file)
                else begin
                  effects.lock_sleep_ms daemon_start_poll_ms;
                  poll ()
                end
          in
          poll ())

(* try_restart_if_running uses the NON-blocking form: open the lock
   file, one try_lock, Busy when contended -- the updater never
   queues behind a lifecycle command. *)

(* wait_until_ready: races probe against wait_for_process_exit(pid
   file) under START_TIMEOUT, polling probe every 50ms.  Probe
   success wins even at the deadline boundary check order (probe
   first, then deadline).  Failure context is built in order:
   "app server did not become ready on {socket}", then
   append_daemon_app_server_context ("\n\nDaemon used
   app-server:\n  path: {bin}\n  version: {version|unknown}" --
   best-effort version probe, failure reads "unknown"), then the
   stderr-log tail context (section 3).  The returned error is the
   LAST probe error with that context; classification is
   EarlyChildExit("readiness", child_failure, context) when the
   pid exited first, else ReadinessTimeout(context). *)
type readiness_outcome =
  | Ready of string (* app_server_version *)
  | Ready_early_exit of string * string (* child_failure, context *)
  | Ready_timeout of string (* context *)

let readiness_context ~socket_path ~managed_codex_bin ~managed_version =
  Printf.sprintf "app server did not become ready on %s\n\nDaemon used app-server:\n  path: %s\n  version: %s"
    socket_path managed_codex_bin
    (Option.value managed_version ~default:"unknown")

type readiness_effects = {
  ready_probe : unit -> (string, string) result;
  ready_exited : unit -> bool;
  ready_now_ms : unit -> int;
  ready_sleep_ms : int -> unit;
  ready_managed_version : unit -> string option;
  ready_stderr_context : string -> string * string;
      (* append tail to context, return (context, child_failure) *)
}

let wait_until_ready ~os ~socket_path ~managed_codex_bin effects =
  let deadline =
    effects.ready_now_ms () + (daemon_start_timeout_secs ~os * 1000)
  in
  let rec loop _last_err =
    match effects.ready_probe () with
    | Ok version -> Ready version
    | Error err ->
        if effects.ready_now_ms () < deadline then
          if effects.ready_exited () then finish err true
          else begin
            effects.ready_sleep_ms daemon_start_poll_ms;
            loop err
          end
        else finish err false
  and finish _err exited =
    let context =
      readiness_context ~socket_path ~managed_codex_bin
        ~managed_version:(effects.ready_managed_version ())
    in
    let context, child_failure = effects.ready_stderr_context context in
    if exited then Ready_early_exit (child_failure, context)
    else Ready_timeout context
  in
  loop ""

(* StartError stage tags (telemetry::StartError::at): start() maps
   load_settings, check_running (both arms), install (prepare,
   current bin re-derive, ensure bin), save_settings,
   backend_start; wait_until_ready carries its own classification.
   launch.rs adds preflight (platform/elevation), environment
   (from_environment), operation_lock, select_installation,
   load_settings before start's own tags. *)
let start_stage_tags =
  [
    "preflight"; "environment"; "operation_lock"; "select_installation";
    "load_settings"; "check_running"; "install"; "save_settings";
    "backend_start"; "readiness";
  ]

(* Daemon::start decision order (caller holds operation lock,
   installation already selected):
   1. load settings.
   2. probe socket: Ok -> AlreadyRunning, backend = running_backend
      (may be None for an unmanaged server -- start does NOT error
      on unmanaged, unlike restart/stop/bootstrap), pid None, info
      from the probe.
   3. else running_backend_instance Some -> AlreadyRunning,
      backend Pid, pid None, wait_until_ready (a starting daemon
      is waited on, never double-launched).
   4. else fresh: discard pending thread recovery (warning only,
      diagnostic sink), prepare_install, re-derive current bin,
      ensure bin exists, persist feature overrides ONLY if changed
      (fresh launch may replace them; restarts/updates keep saved
      settings), start backend, wait_until_ready -> Started with
      the spawned pid.
   5. if backend is Some, ensure_managed_updater; failure is a
      diagnostic warning "warning: failed to ensure managed
      updater after app-server start: {err:#}", never fatal.
   6. output: managed version probed best-effort EXCEPT
      TuiAutoStart+AlreadyRunning skips the probe (None). *)
type start_arm =
  | Start_already_probe_ok
  | Start_already_backend_running
  | Start_fresh

let start_arm_of ~probe_ok ~backend_running =
  if probe_ok then Start_already_probe_ok
  else if backend_running then Start_already_backend_running
  else Start_fresh

let start_updater_warning err =
  Printf.sprintf "warning: failed to ensure managed updater after app-server start: %s" err

let restart_updater_warning err =
  Printf.sprintf "warning: failed to ensure managed updater after app-server restart: %s" err

let remote_control_updater_warning err =
  Printf.sprintf "warning: failed to ensure managed updater after remote-control change: %s" err

let output_skips_managed_version ~caller ~status =
  caller = Caller_tui_auto_start && status = Status_already_running

(* restart_with_settings order: probe-ok + no managed backend ->
   unmanaged error BEFORE prepare (never adopt a foreign server);
   prepare_install; re-derive bin; if auto-update disabled stop
   the updater FIRST (before ensure bin / backend stop); ensure
   bin; if backend running: discard recovery (eprintln warning,
   always stderr here), stop_with_grace(shutdown_grace); persist
   settings only AFTER the old process stopped and only if they
   differ from a fresh load (a failed drain must not make an
   unapplied change look current); start backend; wait ready;
   ensure updater (warning only); Restarted/Pid/pid.
   Note restart starts a daemon even when none was running. *)
let restart_steps =
  [
    "probe + unmanaged guard";
    "prepare_install";
    "re-derive managed bin";
    "stop updater if auto-update disabled";
    "ensure managed bin";
    "discard recovery + stop_with_grace if running";
    "save settings if changed (after stop)";
    "start backend";
    "wait_until_ready";
    "ensure updater (warning only)";
  ]

(* launch.rs restart(): explicit feature overrides replace saved
   ALIASES too: saved keys whose canonical feature key is in the
   new map are dropped before extending.  restart_with_features
   (confirmed-change path): requires a running managed backend
   ("no running managed daemon; rerun the command to check the
   current server"), extends saved overrides, and when nothing
   actually changed degrades to start(previous) instead of
   restarting.  start_with_features merges saved <- new (new wins)
   and never restarts a running daemon. *)
let merge_feature_overrides ~saved ~new_overrides =
  let kept =
    List.filter (fun (k, _) -> not (List.mem_assoc k new_overrides)) saved
  in
  List.sort compare (kept @ new_overrides)

let restart_alias_filter ~canonical_of ~saved ~new_overrides =
  List.filter
    (fun (name, _) -> not (List.mem_assoc (canonical_of name) new_overrides))
    saved

let restart_with_features_no_daemon_error =
  "no running managed daemon; rerun the command to check the current server"

(* stop: load_for_stop (never fails); running backend ->
   stop_with_grace -> Stopped/Pid/no pid/no version; else probe ok
   -> unmanaged error; else NotRunning/no backend.  run(Stop)
   then discards pending thread recovery AFTER stop, warning
   "warning: failed to clear saved threads after daemon stop:
   {err}" on stderr, output unchanged.  Version: NO operation
   lock; load settings, probe (error propagates -- version of a
   stopped daemon is an error, not NotRunning), Running with
   running_backend (may be None) and probed version. *)
let stop_recovery_warning err =
  Printf.sprintf "warning: failed to clear saved threads after daemon stop: %s" err

let lifecycle_command_takes_lock = function
  | `Version -> false
  | `Start | `Restart | `Stop -> true

(* ensure_managed_codex_bin: is_file check (windows also
   ensure_detached_launch); missing ->
   "daemon executable not found at {path}; run `codex app-server
   daemon update --from-cli` from a complete CLI package to repair
   and pin the daemon". *)
let ensure_managed_bin_error path =
  Printf.sprintf
    "daemon executable not found at %s; run `codex app-server daemon update --from-cli` from a complete CLI package to repair and pin the daemon"
    path

(* ensure_managed_updater decision table (returns auto_update
   actually ensured):
   - settings.auto_update_enabled false OR policy disallows ->
     stop updater, false.  (Policy READ error propagates and
     leaves the worker alive: allowed() is `?`, the scheduled
     check retries policy before installing.)
   - not stable standalone release -> stop updater UNLESS the
     latest-selection marker exists (installer publication may be
     in flight), false.
   - resolved bin fails -> same marker rule, false.
   - bin does not support daemon update loop, or stability /
     selection changed underfoot -> marker rule, false.
   - else start updater backend with the RESOLVED bin, true. *)
type updater_decision =
  | Updater_stop_and_false
  | Updater_keep_and_false (* marker present: leave worker alive *)
  | Updater_start_and_true

let ensure_updater_decision ~auto_update_enabled ~policy_allowed ~stable
    ~has_marker ~resolved_ok ~supports_loop ~selection_still_current =
  if (not auto_update_enabled) || not policy_allowed then Updater_stop_and_false
  else if not stable then
    if has_marker then Updater_keep_and_false else Updater_stop_and_false
  else if not resolved_ok then
    if has_marker then Updater_keep_and_false else Updater_stop_and_false
  else if (not supports_loop) || not selection_still_current then
    if has_marker then Updater_keep_and_false else Updater_stop_and_false
  else Updater_start_and_true

(* is_bootstrapped: when auto-update off / policy denied (read
   error counts as denied here: unwrap_or(false)) / not stable /
   bin lacks update loop, bootstrapped = backend running; else
   bootstrapped = UPDATER starting-or-running (backend state not
   consulted). *)
let is_bootstrapped_decision ~auto_update_enabled ~policy_allowed ~stable
    ~supports_loop ~backend_running ~updater_running =
  if
    (not auto_update_enabled) || not policy_allowed || not stable
    || not supports_loop
  then backend_running
  else updater_running

(* bootstrap_locked order: load settings, stamp
   remote_control_enabled from options (in memory), unmanaged
   guard (probe ok + no backend), prepare, re-derive + ensure bin,
   SAVE settings (before stopping anything -- bootstrap persists
   first, unlike restart), stop updater unconditionally, unix:
   remove manual-update socket rendezvous if socket-or-symlink
   (stale socket must not fake readiness), stop running backend
   with grace (discard recovery first, warning), start backend
   directly (pid_backend.start, not start_managed_backend),
   wait ready, ensure updater (error PROPAGATES here, result is
   auto_update_enabled), unix: if auto-update on and bin supports
   daemon update --help, wait up to 30s for updater running AND
   manual socket present as a socket -- never connect (a probe
   could consume one-shot restore authority); updater exited or
   deadline -> "daemon updater {exited|timed out} before becoming
   ready on {sock}" + updater stderr tail context.  Output
   Bootstrapped/Pid with best-effort managed version. *)
let bootstrap_steps =
  [
    "load settings + stamp remote_control_enabled";
    "unmanaged guard";
    "prepare_install";
    "re-derive + ensure managed bin";
    "save settings";
    "stop updater";
    "unix: remove stale manual-update socket";
    "discard recovery + stop backend if running";
    "start backend";
    "wait_until_ready";
    "ensure updater (propagates)";
    "unix: wait updater + manual socket (30s, no connect)";
  ]

let bootstrap_updater_not_ready_error ~running ~socket_path =
  Printf.sprintf "daemon updater %s before becoming ready on %s"
    (if running then "timed out" else "exited")
    socket_path

(* set_remote_control_locked: load previous, backend instance,
   unmanaged guard (no backend + probe ok).  Same mode already:
   if backend, wait ready then still poke the live server
   (enable/disable_remote_control RPC) and report Already*;
   no backend -> Already* with no version, no save.
   Changed mode: ensure bin only if backend running; save new
   settings BEFORE restart; if backend: discard recovery
   (warning "warning: failed to clear stale recovery before
   remote-control restart: {err}"), stop grace, start, wait,
   ensure updater warning-only; report Enabled/Disabled with
   backend Pid iff a version came back. *)
let set_remote_control_steps ~changed ~backend_running =
  if not changed then
    if backend_running then
      [ "wait_until_ready"; "enable/disable RPC on live server"; "Already* output" ]
    else [ "Already* output (no save, no RPC)" ]
  else if backend_running then
    [
      "ensure managed bin"; "save settings"; "discard recovery";
      "stop_with_grace"; "start backend"; "wait_until_ready";
      "ensure updater (warning only)"; "Enabled/Disabled output";
    ]
  else [ "save settings"; "Enabled/Disabled output (no backend)" ]

(* ensure_remote_control_started: lock, select, load; bootstrapped
   -> set_remote_control_locked(Enabled) (result discarded) then
   start(empty overrides) -> Start output; else bootstrap_locked
   (remote_control_enabled=true) -> Bootstrap output.  The public
   ensure_remote_control_ready then enable_remote_control RPCs the
   socket AFTER releasing the operation lock (started returns
   first) and pairs daemon output with the ready status. *)

(* restart_decision (pure): IfBinaryOrVersionChanged is resolved
   before this point (unreachable here); IfVersionChanged + no
   probe info -> NotReady; IfVersionChanged + equal versions ->
   AlreadyCurrent; everything else (incl. Always, version differs,
   managed version unknown with info present) -> Restart. *)
type restart_mode = Restart_if_version_changed | Restart_if_binary_or_version | Restart_always
type restart_decision = Decision_not_ready | Decision_already_current | Decision_restart

let restart_decision ~mode ~info_version ~managed_version =
  match (mode, info_version, managed_version) with
  | Restart_if_binary_or_version, _, _ ->
      invalid_arg "binary comparison is resolved before restart decision"
  | Restart_if_version_changed, None, _ -> Decision_not_ready
  | Restart_if_version_changed, Some info, Some managed when info = managed ->
      Decision_already_current
  | _ -> Decision_restart

(* try_restart_if_running orchestration (updater side): try-lock
   (Busy), load settings; backend running? probe (ok-optional),
   managed version only if probe ok, selection still stable +
   resolved == expected bin else AlreadyCurrent (installer may
   have retargeted current while waiting); binary-or-version mode
   collapses via executable identity (same identity ->
   IfVersionChanged, else Always); decision NotReady (diagnostic
   daemon_not_ready) / AlreadyCurrent / Restart (windows detached
   launch check, discard recovery via stderr_writer warning,
   diagnostic restart_requested {shutdownGraceSeconds}, timed
   diagnostics shutdown -> replacement_launch -> readiness).
   No backend + probe ok -> unmanaged error; no backend + no
   probe -> NotRunning (diagnostic daemon_not_running).
   Post-outcome: selection rechecked (superseded -> AlreadyCurrent,
   skipping cleanup); pruning only when package root ends with
   app-server-daemon, install lock acquired, selection still
   current -- prune failure is debug-logged "skipped daemon
   release pruning", never fatal.  Busy/NotReady/superseded exits
   all precede cleanup. *)
type restart_if_running_outcome =
  | Rir_busy
  | Rir_not_running
  | Rir_not_ready
  | Rir_already_current
  | Rir_restarted

let rir_diagnostic_event = function
  | Rir_not_ready -> Some "daemon_not_ready"
  | Rir_not_running -> Some "daemon_not_running"
  | Rir_restarted -> Some "restart_requested"
  | Rir_busy | Rir_already_current -> None

let rir_pruning_gate ~package_root ~install_lock_ok ~selection_current =
  ends_with package_root "app-server-daemon" && install_lock_ok && selection_current

(* thread_recovery::discard_pending: remove recovery file;
   NotFound is Ok; other errors context "failed to clear daemon
   recovery file".  Recovery path derivation failure (settings
   path has no home) propagates as its own error. *)
let discard_pending_decision ~remove_result =
  match remove_result with
  | Ok () -> Ok ()
  | Error `Not_found -> Ok ()
  | Error (`Other source) ->
      Error (Printf.sprintf "failed to clear daemon recovery file: %s" source)

(* diagnostics.rs emit: record {timestampMs, processPid, event|
   stage/outcome/elapsedMs/failure{kind,osCode}}; failure kind is
   the io ErrorKind Debug name or "other" -- error MESSAGES are
   never recorded.  Sink: tracing subscriber set -> warn on
   failure / info otherwise, target codex_app_server_daemon;
   else stderr not a terminal -> stderr_writer line; else silent
   (a TUI may own the terminal).  Emit never fails the operation. *)
let diagnostics_sink ~tracing_set ~failed ~stderr_is_terminal =
  if tracing_set then if failed then `Tracing_warn else `Tracing_info
  else if not stderr_is_terminal then `Stderr_writer
  else `Silent

(* ================================================================= *)
(* 3. Pid backend (backend/pid.rs, pid_start.rs, stderr_log.rs)      *)
(* ================================================================= *)

let pid_stop_poll_ms = 50
let pid_stop_force_timeout_secs = 10
let pid_start_timeout_secs = 10
let pid_stderr_log_tail_bytes = 4096
let pid_stderr_diagnostic_bytes = 64 * 1024
let remote_control_disabled_env = "CODEX_INTERNAL_APP_SERVER_REMOTE_CONTROL_DISABLED"
let daemon_shutdown_socket_env = "CODEX_DAEMON_SHUTDOWN_SOCKET"
let daemon_shutdown_file_env = "CODEX_DAEMON_SHUTDOWN_FILE"
let telemetry_handoff_env = "CODEX_DAEMON_TELEMETRY_HANDOFF"

type pid_command_kind =
  | Pid_app_server of bool (* remote_control_enabled *)
  | Pid_update_loop of string option (* restore_release *)

(* PidRecord JSON: {pid, processStartTime, processIdentity?
   (alias linuxProcessIdentity on read), executableIdentity?
   {digest:[32 bytes], pathDigest?}}.  Optional fields are skipped
   when None; processStartTime is the legacy timestamp older
   CLI/updater versions read. *)
type pid_record = {
  rec_pid : int;
  rec_process_start_time : string;
  rec_has_process_identity : bool;
  rec_has_executable_identity : bool;
}

let pid_record_json r =
  Printf.sprintf "{\"pid\":%d,\"processStartTime\":%s%s%s}" r.rec_pid
    (json_string r.rec_process_start_time)
    (if r.rec_has_process_identity then ",\"processIdentity\":{...}" else "")
    (if r.rec_has_executable_identity then ",\"executableIdentity\":{...}" else "")

type pid_file_state =
  | Pid_missing
  | Pid_starting (* reservation held, record not yet published *)
  | Pid_running of pid_record

(* read_pid_file_state: read contents; NotFound -> reservation
   lock probe (active -> Starting; windows re-reads the pid file
   after the probe because publication may have landed, unix
   Missing); other read error "failed to read pid file {path}".
   Empty/whitespace contents -> inspect_empty_pid_reservation:
   lock contended -> Starting; lock taken -> re-read (NotFound ->
   Stale/Missing, still empty -> remove file best-effort + Stale,
   record -> Running), probe lock explicitly flock-UNLOCKed on
   drop so a concurrent fork cannot retain it.  Non-empty ->
   serde parse, error "invalid pid file contents in {path}".
   read_pid_file_state_with_lock_held (caller holds reservation):
   missing -> Missing, empty -> remove + Missing, else parse;
   Starting is unreachable for the lock holder. *)
let pid_state_of_contents ~contents ~reservation_active ~os ~reread =
  match contents with
  | None ->
      if reservation_active then Pid_starting
      else if os = "windows" then
        match reread with Some _ -> Pid_starting (* caller re-parses *) | None -> Pid_missing
      else Pid_missing
  | Some text when String.trim text = "" -> Pid_starting (* inspect-empty decides *)
  | Some _ -> Pid_starting (* caller parses record *)

(* Reservation lock: pid_file.with_extension("pid.lock") --
   daemon.pid -> daemon.pid.lock.  acquire: open create/write
   "failed to open pid lock file {path}", poll try_lock 50ms to
   the 10s START_TIMEOUT, "timed out waiting for pid lock {path}".
   Probe (reservation_lock_is_active): open write/create; NotFound
   (parent missing) -> false; other "failed to inspect pid lock
   file {path}"; try_lock contended -> true; taken -> explicit
   LOCK_UN ("failed to unlock pid reservation probe") then false. *)
let pid_lock_file pid_file = with_extension pid_file "pid.lock"

(* is_starting_or_running loop: Missing -> false, Starting ->
   true, Running active -> true, Running stale ->
   refresh_after_stale_record (take reservation lock, re-read
   under lock, remove only if record still equals the stale one)
   then Missing -> false / Starting|Running -> loop again. *)
type pid_liveness = Live_missing | Live_starting | Live_active | Live_stale

let is_starting_or_running_step = function
  | Live_missing -> `Return false
  | Live_starting -> `Return true
  | Live_active -> `Return true
  | Live_stale -> `Refresh_then_loop

(* process_matches_record (unix): kill(pid,0) -- ESRCH/other ->
   false, EPERM counts as exists.  linux/macos with a recorded
   processIdentity: identity match decides.  Else ps details:
   start-time mismatch + not zombie -> hard error "cannot verify
   pid-managed process {pid}: legacy start time changed; PID
   record retained. Retry with the locale and timezone used to
   start the daemon. If the system clock changed, stop the
   original process before restarting the daemon" (record kept,
   never signalled).  Zombie (state starts 'Z'): waitpid WNOHANG
   reap attempt when start time matches, then false.  Detail-read
   error + process now gone -> false; else error propagates.
   Windows: open process, running && start_time equal.
   Unsupported platform: always false. *)
let legacy_start_time_changed_error pid =
  Printf.sprintf
    "cannot verify pid-managed process %d: legacy start time changed; PID record retained. Retry with the locale and timezone used to start the daemon. If the system clock changed, stop the original process before restarting the daemon"
    pid

let process_exists_decision ~kill_result ~errno_is_eperm =
  kill_result = 0 || errno_is_eperm

(* read_process_details: ps -p {pid} -o stat= -o lstart=,
   kill_on_drop; spawn failure "failed to invoke ps for
   pid-managed app server"; non-zero "failed to read start time
   for pid-managed app server {pid}"; non-utf8 "pid-managed app
   server process details were not utf-8"; split first whitespace
   into (state, start_time), either missing/empty "pid-managed
   app server {pid} has no recorded start time". *)
let parse_ps_details ~pid output =
  let text = String.trim output in
  match String.index_opt text ' ' with
  | None ->
      Error (Printf.sprintf "pid-managed app server %d has no recorded start time" pid)
  | Some i ->
      let state = String.sub text 0 i in
      let start = String.trim (String.sub text i (String.length text - i)) in
      if start = "" then
        Error (Printf.sprintf "pid-managed app server %d has no recorded start time" pid)
      else Ok (state, start)

(* command_args: app-server [--remote-control] --listen unix://
   --analytics-default-enabled [-c features.{name}={bool}]... in
   BTreeMap (sorted) override order; update loop: app-server
   daemon pid-update-loop [--restore-release {release}] with NO
   analytics/feature args.  command_env: only app-server with
   remote control disabled sets the internal marker =1. *)
let pid_command_args ~kind ~feature_overrides =
  match kind with
  | Pid_app_server remote ->
      [ "app-server" ]
      @ (if remote then [ "--remote-control" ] else [])
      @ [ "--listen"; "unix://" ; "--analytics-default-enabled" ]
      @ List.concat_map
          (fun (name, enabled) ->
            [ "-c"; Printf.sprintf "features.%s=%b" name enabled ])
          (List.sort compare feature_overrides)
  | Pid_update_loop restore ->
      [ "app-server"; "daemon"; "pid-update-loop" ]
      @ (match restore with
         | Some release -> [ "--restore-release"; release ]
         | None -> [])

let pid_command_env = function
  | Pid_app_server false -> Some (remote_control_disabled_env, "1")
  | Pid_app_server true | Pid_update_loop _ -> None

(* Signal dispatch: app-server -> single process; update loop ->
   process GROUP on unix (kill(-pid)), single elsewhere.  Grace
   signal SIGTERM, force SIGKILL.  ESRCH is success (already
   gone); pid out of pid_t range "pid-managed app server pid
   {pid} is out of range" / updater variant; other errors
   "failed to terminate pid-managed app server {pid}" /
   "failed to force terminate ..." / "... updater group {pid}".
   Unsupported platform terminate bails "pid-managed app-server
   shutdown is unsupported on this platform" (updater force:
   "pid-managed updater shutdown is unsupported on this
   platform"); unsupported start bails "pid-managed app-server
   startup is unsupported on this platform". *)
type signal_target = Signal_process | Signal_group

let signal_target ~os ~kind =
  match kind with
  | Pid_update_loop _ when os <> "windows" -> Signal_group
  | _ -> Signal_process

let terminate_error ~kind ~force ~pid =
  match (kind, force) with
  | Pid_app_server _, false ->
      Printf.sprintf "failed to terminate pid-managed app server %d" pid
  | Pid_app_server _, true ->
      Printf.sprintf "failed to force terminate pid-managed app server %d" pid
  | Pid_update_loop _, false ->
      Printf.sprintf "failed to terminate pid-managed updater group %d" pid
  | Pid_update_loop _, true ->
      Printf.sprintf "failed to force terminate pid-managed updater group %d" pid

(* stop_with_grace loop: wait_for_pid_start (Missing -> done;
   Starting polls 50ms to 10s then "timed out waiting for pid
   reservation in {pid_file} to finish initializing"); stale
   record -> refresh, Missing done / else loop.  Active: diagnostic
   shutdown_requested {pid}; deadline = start + grace + 10s force
   window.  Unix: SIGTERM immediately.  Windows: open process
   (gone -> loop; start-time mismatch -> loop, never signal a
   recycled pid), app-server -> shutdown RPC (failure only
   warn-logged, wait continues), update loop -> write
   {pid}.shutdown file with decimal pid ("failed to request
   updater shutdown").  Poll 50ms: unix waitpid WNOHANG reap,
   inactive -> refresh (Missing done, else break to outer loop),
   at grace expiry diagnostic shutdown_forced + SIGKILL/Terminate
   ONCE, at deadline break.  Still active after loop ->
   "timed out waiting for pid-managed app server {pid} to stop".
   stop() = stop_with_grace(DEFAULT 60). *)
type stop_effects = {
  stop_wait_record : unit -> (pid_record option, string) result;
  stop_record_active : pid_record -> (bool, string) result;
  stop_refresh_stale : pid_record -> (pid_file_state, string) result;
  stop_terminate : int -> (unit, string) result;
  stop_force_terminate : int -> (unit, string) result;
  stop_now_ms : unit -> int;
  stop_sleep_ms : int -> unit;
  stop_diagnostic : string -> int -> unit;
}

let stop_with_grace ~grace_seconds effects =
  let rec outer () =
    match effects.stop_wait_record () with
    | Error e -> Error e
    | Ok None -> Ok ()
    | Ok (Some record) -> (
        match effects.stop_record_active record with
        | Error e -> Error e
        | Ok false -> (
            match effects.stop_refresh_stale record with
            | Error e -> Error e
            | Ok Pid_missing -> Ok ()
            | Ok (Pid_starting | Pid_running _) -> outer ())
        | Ok true -> (
            let pid = record.rec_pid in
            effects.stop_diagnostic "shutdown_requested" pid;
            let started = effects.stop_now_ms () in
            let force_after = grace_seconds * 1000 in
            let deadline = started + force_after + (pid_stop_force_timeout_secs * 1000) in
            match effects.stop_terminate pid with
            | Error e -> Error e
            | Ok () ->
                let forced = ref false in
                let rec poll () =
                  match effects.stop_record_active record with
                  | Error e -> `Failed e
                  | Ok false -> (
                      match effects.stop_refresh_stale record with
                      | Error e -> `Failed e
                      | Ok Pid_missing -> `Done
                      | Ok (Pid_starting | Pid_running _) -> `Outer)
                  | Ok true ->
                      if effects.stop_now_ms () >= deadline then `Check
                      else begin
                        (if
                           (not !forced)
                           && effects.stop_now_ms () - started >= force_after
                         then begin
                           effects.stop_diagnostic "shutdown_forced" pid;
                           forced := true;
                           ignore (effects.stop_force_terminate pid)
                         end);
                        effects.stop_sleep_ms pid_stop_poll_ms;
                        poll ()
                      end
                in
                (match poll () with
                 | `Failed e -> Error e
                 | `Done -> Ok ()
                 | `Outer -> outer ()
                 | `Check -> (
                     match effects.stop_record_active record with
                     | Ok true ->
                         Error
                           (Printf.sprintf
                              "timed out waiting for pid-managed app server %d to stop"
                              pid)
                     | Ok false -> outer ()
                     | Error e -> Error e))))
  in
  outer ()

(* wait_for_process_exit: poll 50ms forever; returns only when a
   parseable record exists AND process_matches_record is Ok(false).
   Missing/empty/unparseable record = launch still publishing,
   keep waiting (no timeout of its own; wait_until_ready's
   deadline bounds it). *)
let wait_for_exit_decision ~record_parsed ~matches =
  record_parsed && matches = Some false

(* Stderr log tail: path pid_file.with_extension("stderr.log");
   open NotFound -> None, other "failed to open stderr log
   {path}"; metadata "failed to inspect stderr log {path}";
   len 0 -> None; read last min(len, 64KiB) ("failed to seek/read
   stderr log {path}"); diagnostic window = complete lines of the
   64KiB (first partial line dropped when the window starts
   mid-file), display tail = complete lines of last 4KiB,
   trim_end; child_failure classified from the DIAGNOSTIC window
   (fatal header may precede a long cause chain outside the 4KiB
   tail).  append_to_context: empty contents appends nothing;
   else "\n\nManaged app-server stderr ({path}):" + each line
   prefixed "\n  ".  Read error in append_stderr_log_tail_context
   appends "\n\nFailed to read managed app-server stderr log:
   {err:#}" and child_failure stays "unknown". *)
let stderr_tail_complete_lines ~window_start ~bytes ~offset =
  let tail = String.sub bytes offset (String.length bytes - offset) in
  if window_start > 0 || offset > 0 then
    match String.index_opt tail '\n' with
    | Some i -> String.sub tail (i + 1) (String.length tail - i - 1)
    | None -> tail
  else tail

let stderr_tail_of_bytes ~file_len bytes =
  let start = max 0 (file_len - pid_stderr_diagnostic_bytes) in
  let diagnostic = stderr_tail_complete_lines ~window_start:start ~bytes ~offset:0 in
  let tail_offset = max 0 (String.length bytes - pid_stderr_log_tail_bytes) in
  let tail =
    stderr_tail_complete_lines ~window_start:start ~bytes ~offset:tail_offset
  in
  let trim_end s =
    let rec go i =
      if i > 0 && (s.[i - 1] = '\n' || s.[i - 1] = '\r' || s.[i - 1] = ' ' || s.[i - 1] = '\t')
      then go (i - 1)
      else i
    in
    String.sub s 0 (go (String.length s))
  in
  (trim_end tail, diagnostic)

let append_stderr_tail_context ~path ~contents context =
  if contents = "" then context
  else
    let lines = String.split_on_char '\n' contents in
    context
    ^ Printf.sprintf "\n\nManaged app-server stderr (%s):" path
    ^ String.concat "" (List.map (fun l -> "\n  " ^ l) lines)

(* stderr_log.rs worker: maintain_stderr_log starts the bounded
   queue once (OnceLock; later calls no-op) at
   pid_file.with_extension("stderr.log").  Queue 64 records lossy,
   records >16KiB dropped whole (write still reports full length),
   worker guard leaked for process lifetime (drop would wait on
   disk).  Before the worker exists stderr_writer writes real
   stderr.  LogFile: first write enables O_APPEND on stderr
   (windows ReOpenFile append-only + SetStdHandle), prune check
   per write under try_lock (contended/disabled = skip): file
   >1MiB -> preserve_tail (last 256KiB to .log.previous via
   .log.previous.tmp rename, tmp removed on error) then truncate
   in place holding the pruning lock.  preserve() (pre-launch) is
   spawn_blocking preserve_tail, failure only a diagnostics
   result "stderr_preservation". *)
let stderr_log_max_previous_bytes = 256 * 1024
let stderr_log_max_current_bytes = 1024 * 1024
let stderr_log_queued_records = 64
let stderr_log_max_record_bytes = 16 * 1024

let stderr_writer_decision ~worker_started ~record_bytes =
  if not worker_started then `Real_stderr
  else if record_bytes <= stderr_log_max_record_bytes then `Queued
  else `Dropped_report_full_length

(* background_command::set_working_directory: absolutize
   process-scoped env paths BEFORE any cwd change.  CODEX_HOME
   (non-empty): preserved alias when alias canonicalizes to the
   resolved home, else home if utf8, else the absolutized
   original.  CA/credential path vars (table below; windows adds
   CODEX_SQLITE_HOME first): trim for CODEX_SQLITE_HOME/npm_config
   cafile variants, skip empty and ~-expanding values (consumers
   expand ~ themselves), else set to absolute.  SSL_CERT_DIR:
   split paths, drop empties, absolutize each, rejoin.  cwd:
   unix only when current_dir is NotFound (deleted launching
   directory) -> state_dir, other cwd errors propagate; windows
   always state_dir.  Absolutize failure propagates. *)
let background_env_path_vars ~os =
  (if os = "windows" then [ "CODEX_SQLITE_HOME" ] else [])
  @ [
      "CODEX_CA_CERTIFICATE"; "SSL_CERT_FILE"; "REQUESTS_CA_BUNDLE";
      "CURL_CA_BUNDLE"; "NODE_EXTRA_CA_CERTS"; "GIT_SSL_CAINFO";
      "CARGO_HTTP_CAINFO"; "PIP_CERT"; "BUNDLE_SSL_CA_CERT";
      "npm_config_cafile"; "NPM_CONFIG_CAFILE"; "AWS_CONFIG_FILE";
      "AWS_SHARED_CREDENTIALS_FILE"; "AWS_WEB_IDENTITY_TOKEN_FILE";
      "AWS_CONTAINER_AUTHORIZATION_TOKEN_FILE";
    ]

let background_env_trimmed name =
  name = "CODEX_SQLITE_HOME" || name = "npm_config_cafile"
  || name = "NPM_CONFIG_CAFILE"

let background_env_expands_home ~name ~value =
  if name = "npm_config_cafile" || name = "NPM_CONFIG_CAFILE" then
    starts_with value "~/" || starts_with value "~\\"
  else
    (name = "CODEX_SQLITE_HOME" || name = "AWS_CONFIG_FILE"
    || name = "AWS_SHARED_CREDENTIALS_FILE")
    && (value = "~" || starts_with value "~/")

(* ---- pid_start.rs detached launch ---- *)

(* start_inner: windows elevation gate; parent dir required
   ("daemon pid path has no parent"); prepare_private_socket_
   directory "failed to create pid directory {parent}"; windows
   pins the validated directory (extended-length path + guard)
   and recomputes lock file from it.  start_in_pid_directory:
   windows creates parent/workdir ("failed to create daemon
   working directory {path}"); acquire reservation lock; reserve:
   unix create_new empty pid file (AlreadyExists -> inspect),
   windows lock-only when absent; inspect under lock: Missing ->
   retry reserve, Running == replacement record -> proceed
   unreserved, replacement Some + different active record ->
   "updater ownership changed before handoff", replacement Some
   + dead record -> proceed (failed rollback residue), no
   replacement + active -> return None (already running, no
   spawn), no replacement + stale -> remove and retry.
   Then: canonicalize bin (fallback original), executable
   identity for app-server only (best-effort .ok()), background
   command, open stderr log (preserve tail, truncate, reopen
   append; failure removes reserved empty file), env_remove
   HANDOFF, args, stdin/stdout null, stderr = log; managed-daemon
   probe (app-server only, 5s, `app-server --managed-daemon
   --help` all-null kill_on_drop): success appends
   --managed-daemon, failure clears daemon recovery file
   (NotFound ok, other warn) for legacy launch; command_env;
   set_working_directory; unix pre_exec setsid; windows workdir
   cwd + CREATE_NO_WINDOW|DETACHED|BREAKAWAY_FROM_JOB (never
   retry inside job), update-loop clears .ready, app-server sets
   DAEMON_SHUTDOWN_SOCKET=1, update-loop clears .shutdown and
   sets DAEMON_SHUTDOWN_FILE to the ORIGINAL pid path's sibling.
   Spawn (diagnostics process_spawn; failure removes reservation,
   context StartFailure::Spawn "failed to spawn detached
   app-server process using {bin}" + windows job hint); pid
   required ("spawned app-server process has no pid"); diagnostic
   process_spawned {pid}; record build (diagnostics
   process_identity): start time via ps/windows, linux/macos
   identity details best-effort, linux live /proc identity may
   substitute empty start time when ps fails; failure: terminate
   unless app-server child already exited, stderr context
   appended, reservation removed, EarlyChildExit vs Backend
   ("failed to record pid-managed app-server process {pid}
   startup").  Serialize record ("failed to serialize pid
   record"); write pid.tmp (diagnostics pid_write; failure
   terminate + remove reservation, Backend "failed to write pid
   temp file {path}"); publish rename -- windows fresh launch
   persist_noclobber instead (diagnostics pid_publish; failure
   terminate + remove tmp + reservation, Backend "failed to
   publish pid file {path}"); windows update-loop
   finish_updater_start acknowledgement; drop reservation lock;
   Some(pid). *)
let pid_start_steps =
  [
    "windows elevation gate";
    "prepare private pid directory";
    "acquire reservation lock";
    "reserve pid file / inspect existing record";
    "canonicalize bin; identity (app-server only)";
    "open stderr log (preserve, truncate, append)";
    "env_remove handoff; args; null stdio; stderr=log";
    "managed-daemon probe 5s or legacy recovery clear";
    "command env; working directory recovery";
    "setsid (unix) / detached job-breakaway (windows)";
    "spawn (diagnostics process_spawn)";
    "record identity (diagnostics process_identity)";
    "write pid.tmp (diagnostics pid_write)";
    "publish rename/noclobber (diagnostics pid_publish)";
    "windows updater acknowledgement";
    "drop reservation lock; Some(pid)";
  ]

type reserve_decision =
  | Reserve_proceed_reserved (* empty file created by us *)
  | Reserve_proceed_unreserved (* replacement/dead record in place *)
  | Reserve_already_running (* return None, no spawn *)
  | Reserve_retry (* stale removed / missing, loop *)
  | Reserve_ownership_changed

let reserve_decision ~os ~pid_file_exists ~state ~replacement_matches
    ~has_replacement ~record_active =
  if os = "windows" && not pid_file_exists then Reserve_proceed_unreserved
  else
    match state with
    | Pid_missing -> Reserve_retry
    | Pid_starting -> Reserve_retry (* unreachable under lock *)
    | Pid_running _ ->
        if replacement_matches then Reserve_proceed_unreserved
        else if has_replacement then
          if record_active then Reserve_ownership_changed
          else Reserve_proceed_unreserved
        else if record_active then Reserve_already_running
        else Reserve_retry

let spawn_failure_context ~os ~bin =
  Printf.sprintf "failed to spawn detached app-server process using %s%s" bin
    (if os = "windows" then " (the Windows host job must allow breakaway)" else "")

(* running_executable_identity: Running + active record's stored
   identity; update-loop backend whose record pid is OUR pid
   re-identifies current_exe instead (updaters exec a different
   release without changing pid).  Otherwise None. *)
let running_identity_source ~kind ~record_pid ~own_pid ~active =
  if not active then `None
  else
    match kind with
    | Pid_update_loop _ when record_pid = own_pid -> `Current_exe
    | _ -> `Stored_record

(* ---- managed_install.rs ---- *)

(* package_root: dedicated packages/app-server-daemon wins when
   its current OR daemon pid/updater pid exists (existence =
   symlink_metadata not NotFound, dangling counts); else legacy
   packages/standalone when legacy pid/updater exists, or
   standalone current exists with legacy stderr logs and no
   dedicated stderr logs; else dedicated. *)
let package_root_decision ~dedicated_current ~daemon_pid ~daemon_updater_pid
    ~legacy_pid ~legacy_updater_pid ~standalone_current ~daemon_stderr
    ~daemon_updater_stderr ~legacy_stderr ~legacy_updater_stderr =
  if dedicated_current || daemon_pid || daemon_updater_pid then `Dedicated
  else if
    legacy_pid || legacy_updater_pid
    || (standalone_current && not daemon_stderr && not daemon_updater_stderr
        && (legacy_stderr || legacy_updater_stderr))
  then `Standalone
  else `Dedicated

(* managed_codex_bin: current/bin/codex(.exe) packaged vs
   current/codex legacy; packaged when it is a file, or legacy is
   not a file and (windows or dedicated root); else legacy. *)
let managed_bin_decision ~packaged_is_file ~legacy_is_file ~os ~dedicated_root =
  if packaged_is_file || ((not legacy_is_file) && (os = "windows" || dedicated_root))
  then `Packaged
  else `Legacy

let managed_codex_file_name ~os = if os = "windows" then "codex.exe" else "codex"

(* is_stable_standalone_release: canonical releases/ and current/
   both resolve, current's parent is releases, release name is
   {x.y.z}-{target} for a known target (legacy standalone root
   rejects -gnu suffix names), auto-update-version file content
   equals the release name exactly, canonical bin inside release.
   Any failure is false, never an error. *)
let stable_release_targets =
  [
    "aarch64-apple-darwin"; "x86_64-apple-darwin";
    "aarch64-unknown-linux-gnu"; "x86_64-unknown-linux-gnu";
    "aarch64-unknown-linux-musl"; "x86_64-unknown-linux-musl";
    "aarch64-pc-windows-msvc"; "x86_64-pc-windows-msvc";
  ]

let stable_release_name_ok ~root_is_standalone ~name =
  if root_is_standalone && ends_with name "-gnu" then false
  else
    List.exists
      (fun target ->
        let suffix = "-" ^ target in
        if ends_with name suffix then
          let version = String.sub name 0 (String.length name - String.length suffix) in
          let parts = String.split_on_char '.' version in
          List.length parts = 3
          && List.for_all
               (fun p ->
                 p <> ""
                 && String.for_all (fun c -> c >= '0' && c <= '9') p)
               parts
        else false)
      stable_release_targets

(* supports_daemon_command: 5s timeout, `app-server daemon {args}`
   null stdio kill_on_drop, true iff exit success; timeout/spawn
   error/non-zero all false.  update-loop probe args
   [pid-update-loop --help], bootstrap socket-wait probe
   [update --help].  managed_codex_version: --version output,
   second whitespace token; spawn "failed to invoke managed Codex
   binary {path}", non-zero "managed Codex binary {path} exited
   with status {status}", non-utf8 "managed Codex version was not
   utf-8: {path}", malformed "managed Codex version output was
   malformed".  resolved bin: canonicalize, "failed to resolve
   managed Codex binary {path}". *)
let parse_managed_version output =
  let tokens =
    String.split_on_char ' ' (String.trim output)
    |> List.filter (fun t -> t <> "")
  in
  match tokens with
  | _ :: version :: _ -> Ok version
  | _ -> Error "managed Codex version output was malformed"

(* ================================================================= *)
(* 4. Helper mains: routing table + entry contracts                  *)
(* ================================================================= *)

(* Full helper routing table.  Resolution order is round 8's
   (arg0_dispatch pre-runtime, sandbox launcher inside the runtime
   closure); this table is what each target main does with argv
   and how it exits.  Every helper main is `-> !` upstream: it
   process-exits itself, the CLI parser never sees its argv, and
   dotenv/PATH-alias/runtime startup is skipped for pre-runtime
   roles (except the launcher, which pays full startup). *)
type helper_entry = {
  helper_name : string;
  helper_trigger : string;
  helper_cfg : string;
  helper_pre_runtime : bool;
  helper_exit_contract : string;
}

let helper_routing_table =
  [
    {
      helper_name = "linux-sandbox";
      helper_trigger = "argv0 basename codex-linux-sandbox, or /proc/self/fd inner-exe-fd marker";
      helper_cfg = "linux (non-linux build panics)";
      helper_pre_runtime = true;
      helper_exit_contract =
        "run_main never returns; bundled-bwrap digest failure exits 8; otherwise execs bwrap/command";
    };
    {
      helper_name = "apply_patch (arg0)";
      helper_trigger = "argv0 basename apply_patch | applypatch";
      helper_cfg = "all";
      helper_pre_runtime = true;
      helper_exit_contract = "standalone main: 0 applied, 1 error, 2 usage/extra args";
    };
    {
      helper_name = "windows-mxc";
      helper_trigger = "argv1 --__codex-windows-mxc";
      helper_cfg = "all (non-windows prints requires-Windows, exit 1)";
      helper_pre_runtime = true;
      helper_exit_contract =
        "prepare failure 1000001, launch failure 1, else child code; typed errors 1000002..1000005";
    };
    {
      helper_name = "arg0-exec-helper";
      helper_trigger = "argv1 --codex-run-as-arg0-exec-helper";
      helper_cfg = "unix only (arm cfg-removed on windows)";
      helper_pre_runtime = true;
      helper_exit_contract = "exec replaces process; missing arg0/program or exec failure exit 1";
    };
    {
      helper_name = "fs-helper";
      helper_trigger = "argv1 --codex-run-as-fs-helper";
      helper_cfg = "all";
      helper_pre_runtime = true;
      helper_exit_contract = "serve loop: EOF 0, serve error 1, runtime build error 1";
    };
    {
      helper_name = "windows-sandbox wrapper";
      helper_trigger = "argv1 --run-as-windows-sandbox";
      helper_cfg = "windows only (arm cfg-removed elsewhere)";
      helper_pre_runtime = true;
      helper_exit_contract = "args after argv1; runtime/run failure 1, else session exit code";
    };
    {
      helper_name = "apply-patch (argv1)";
      helper_trigger = "argv1 --codex-run-as-apply-patch PATCH";
      helper_cfg = "all";
      helper_pre_runtime = true;
      helper_exit_contract = "0 applied, 1 missing/non-utf8 PATCH, cwd, runtime or apply error; extra argv ignored";
    };
    {
      helper_name = "sandbox-launcher";
      helper_trigger = "argv1 --codex-run-as-sandbox-launcher (exactly one arg)";
      helper_cfg = "linux/macos, inside runtime closure";
      helper_pre_runtime = false;
      helper_exit_contract =
        "extra args anyhow error exit 1; stdio supervisor until controller disconnect, then Ok";
    };
  ]

(* arg0-exec-helper main (unix): argv = [prog, marker, arg0,
   program, args...]; missing arg0 "missing arg0 for exec helper"
   exit 1, missing program "missing program for exec helper" exit
   1 (checked in that order); Command::new(program).arg0(arg0)
   .args(rest).exec(); exec return is always failure: "failed to
   exec {program:?}: {error}" (Debug-quoted program) exit 1.
   Non-unix body (unreachable via arg0 cfg): "arg0 exec helper is
   only supported on Unix" exit 1. *)
let arg0_exec_helper_decision args =
  match args with
  | [] -> Error ("missing arg0 for exec helper", 1)
  | [ _arg0 ] -> Error ("missing program for exec helper", 1)
  | arg0 :: program :: rest -> Ok (arg0, program, rest)

(* apply_patch standalone main: one PATCH arg or stdin.  Non-utf8
   arg "Error: apply_patch requires a UTF-8 PATCH argument." exit
   1; no arg: read stdin to string, read error "Error: Failed to
   read PATCH from stdin.\n{err}" exit 1, empty stdin usage
   "Usage: apply_patch 'PATCH'\n       echo 'PATCH' | apply_patch"
   exit 2; extra arg after PATCH "Error: apply_patch accepts
   exactly one argument." exit 2 (checked BEFORE cwd/runtime --
   contrast argv1 form which ignores extras); cwd failure "Error:
   Failed to determine current directory.\n{err}" exit 1; runtime
   failure "Error: Failed to initialize runtime.\n{err}" exit 1;
   apply Ok 0 / Err 1. *)
type apply_patch_standalone_input =
  | Patch_arg of string
  | Patch_arg_non_utf8
  | Patch_stdin of string
  | Patch_stdin_empty
  | Patch_stdin_error of string

let apply_patch_standalone_decision ~input ~extra_args =
  match input with
  | Patch_arg_non_utf8 ->
      Error ("Error: apply_patch requires a UTF-8 PATCH argument.", 1)
  | Patch_stdin_error err ->
      Error (Printf.sprintf "Error: Failed to read PATCH from stdin.\n%s" err, 1)
  | Patch_stdin_empty ->
      Error ("Usage: apply_patch 'PATCH'\n       echo 'PATCH' | apply_patch", 2)
  | Patch_arg patch | Patch_stdin patch ->
      if extra_args then Error ("Error: apply_patch accepts exactly one argument.", 2)
      else Ok patch

(* fs-helper serve loop: current-thread runtime; build failure
   "failed to start fs sandbox helper runtime: {err}" exit 1;
   serve error "fs sandbox helper failed: {err}" exit 1; clean EOF
   exit 0.  Per line: EOF (0 bytes) return Ok; linux '!' prefix =
   mount-verification handshake (verify, reply "\n", flush,
   continue -- not a request); linux verified mounts rechecked
   before EVERY subsequent request; request JSON parse error
   aborts serve (exit 1, no response frame); reusable = line ends
   '\n' AND request read-only (older executors send one request
   terminated by EOF: answered once, then exit); Open request:
   resolve path, open regular file, unix transfer fd to parent
   BEFORE responding, windows response carries pid+raw handle and
   the handle is held until parent ack EOF after the response;
   other requests run_direct_request; response is one JSON line
   (Ok payload / Error mapped fs error), flushed; non-reusable
   returns Ok after exactly one response. *)
type fs_helper_line =
  | Fs_eof
  | Fs_mount_check (* linux '!' handshake *)
  | Fs_request of bool * bool (* newline_terminated, read_only *)

let fs_helper_reusable ~newline_terminated ~read_only =
  newline_terminated && read_only

let fs_helper_steps =
  [
    "read line; EOF -> exit 0";
    "linux: '!' mount verify -> reply newline, continue";
    "linux: recheck verified mounts";
    "parse request JSON (error aborts, exit 1)";
    "Open: open + fd transfer before response; else direct request";
    "write JSON response line + flush";
    "windows Open: hold handle until parent ack EOF";
    "reusable (newline + read-only) ? loop : exit 0";
  ]

(* windows-mxc run_main: windows prepare() failure exit 1000001,
   native launch failure exit 1 (waiting can fail after child
   started, kept separate), else child exit code; error line
   "MXC launcher: {error:#}" + launch log "launch failed:
   {error:#}".  Typed error codes: BackendUnavailable 1000002,
   PolicyValidation 1000003, MalformedRequest 1000004, other
   1000005.  Non-windows: "MXC sandbox execution requires Windows"
   exit 1. *)
let mxc_error_code = function
  | `Backend_unavailable -> 1_000_002
  | `Policy_validation -> 1_000_003
  | `Malformed_request -> 1_000_004
  | `Other -> 1_000_005

let mxc_prepare_failure_code = 1_000_001
let mxc_launch_failure_code = 1

(* windows-sandbox wrapper main: args = argv[2..] (skip prog +
   marker); current-thread runtime, build failure "windows
   sandbox failed to build runtime: {err}" exit 1; single arg ==
   launch-environment marker -> decode args JSON from env
   ("failed to parse Windows sandbox launch arguments"); parse
   request; empty command "missing sandboxed command in windows
   sandbox wrapper request"; run failure "windows sandbox failed:
   {err:#}" exit 1; else session exit code verbatim. *)
let windows_wrapper_steps =
  [
    "args = argv[2..]";
    "build current-thread runtime";
    "env-transport arg ? decode JSON args : literal args";
    "parse wrapper request";
    "empty command bail";
    "spawn session; exit code verbatim";
  ]

(* linux-sandbox run_main: linux -> linux_run_main (sandbox
   policy/exec owned by sandbox track); non-linux panic
   "codex-linux-sandbox is only supported on Linux" (panic exit,
   not a clean code).  Bundled-bwrap digest exit code 8. *)
let linux_sandbox_non_linux_panic = "codex-linux-sandbox is only supported on Linux"
let bundled_bwrap_digest_failure_exit_code = 8

(* shared_sandbox_launcher::run (cli side): private stdio
   supervisor, protocolVersion 4.  Controller stdin/stdout are
   duplicated fds (real stdio kept for disconnect detection);
   writer task drains a 32-deep channel, each frame JSON + '\n'
   flushed.  Ready frame first:
   {"method":"ready","params":{"protocolVersion":4,
   "outputWindow":64,"stdinWindow":1}}.  Requests are
   {method,params} lines capped 16MiB ("sandbox launcher message
   too large" aborts run), parse error "invalid sandbox launcher
   request" aborts.  start: id empty/>256/duplicate -> error
   frame "invalid or duplicate process id" (run continues);
   start_process failure -> error frame with message; write:
   base64 decode failure "invalid stdin data" ABORTS run (context
   error, not a frame), stdin window full/closed -> error frame
   "helper stdin window exceeded or closed", unknown id silently
   ignored; closeStdin/terminate/outputConsumed on unknown id
   ignored.  Controller EOF ends run Ok; process exit frames
   carry {type:exit,code} or {type:signal,signal,coreDumped}. *)
let sandbox_launcher_protocol_version = 4
let sandbox_launcher_output_window = 64
let sandbox_launcher_stdin_window = 1
let sandbox_launcher_max_message_bytes = 16 * 1024 * 1024
let sandbox_launcher_ready_frame =
  "{\"method\":\"ready\",\"params\":{\"protocolVersion\":4,\"outputWindow\":64,\"stdinWindow\":1}}"

let sandbox_launcher_id_ok ~id ~existing =
  id <> "" && String.length id <= 256 && not (List.mem id existing)

type sandbox_launcher_request =
  | Launcher_start of string
  | Launcher_write of string
  | Launcher_close_stdin of string
  | Launcher_terminate of string
  | Launcher_output_consumed of string

(* sandbox setup/uninstall cli arms: uninstall loads no config,
   removes no user data; windows clean_up_legacy_windows_sandbox,
   elsewhere bail "`codex sandbox uninstall` is only supported on
   Windows".  Setup --user requires --codex-home ("--codex-home is
   required with --user") and re-execs elevated with the
   authoritative home (sandbox track owns provisioning). *)
let sandbox_uninstall_unsupported =
  "`codex sandbox uninstall` is only supported on Windows"

(* app-server daemon subcommand dispatch (cli/src/main.rs):
   bootstrap -> bootstrap({remote_control}) print JSON line;
   start/restart -> feature overrides extracted from ROOT -c
   overrides only (features table; imagegenext skipped when
   image_generation present; table value reads its toggle field,
   missing field skips silently; unknown feature "daemon {action}
   requires a boolean feature toggle: {name}"; non-bool "daemon
   {action} requires a boolean enablement for features.{name}";
   canonical key stored), print lifecycle JSON;
   update --from-cli -> update_from_cli(confirm_install(yes)),
   telemetry record_command("this_cli") BEFORE `?`, print JSON
   only when Some; enable/disable-remote-control -> set_remote_
   control print JSON; stop/version print JSON;
   pid-update-loop --check-package-ownership -> return Ok(None)
   immediately (silent exit 0, no config load -- this is the
   supports_daemon_command probe target);
   update (no from-cli) and pid-update-loop share: parse root
   overrides, build config, updater_http_client_factory; update
   -> daemon update, telemetry "public_stable" before `?`, print
   JSON when Some; pid-update-loop -> run_pid_update_loop(factory,
   restore_release).  All anyhow errors exit 1 with the error
   chain; JSON print failure (serde) also `?`. *)
type daemon_subcommand =
  | Daemon_bootstrap of bool
  | Daemon_start
  | Daemon_restart
  | Daemon_update_from_cli of bool (* yes *)
  | Daemon_enable_remote_control
  | Daemon_disable_remote_control
  | Daemon_stop
  | Daemon_version
  | Daemon_pid_update_loop of bool * string option (* check, restore *)
  | Daemon_update

type daemon_dispatch =
  | Dispatch_bootstrap
  | Dispatch_lifecycle of string (* start|restart|stop|version *)
  | Dispatch_update_from_cli
  | Dispatch_remote_control of remote_control_mode
  | Dispatch_check_ownership_silent
  | Dispatch_update_public
  | Dispatch_pid_update_loop

let daemon_dispatch_of = function
  | Daemon_bootstrap _ -> Dispatch_bootstrap
  | Daemon_start -> Dispatch_lifecycle "start"
  | Daemon_restart -> Dispatch_lifecycle "restart"
  | Daemon_stop -> Dispatch_lifecycle "stop"
  | Daemon_version -> Dispatch_lifecycle "version"
  | Daemon_update_from_cli _ -> Dispatch_update_from_cli
  | Daemon_enable_remote_control -> Dispatch_remote_control Rc_enabled
  | Daemon_disable_remote_control -> Dispatch_remote_control Rc_disabled
  | Daemon_pid_update_loop (true, _) -> Dispatch_check_ownership_silent
  | Daemon_pid_update_loop (false, _) -> Dispatch_pid_update_loop
  | Daemon_update -> Dispatch_update_public

(* Feature-override extraction from the root -c layer, in BTreeMap
   name order; first error wins. *)
let extract_daemon_feature_overrides ~action ~canonical_key ~toggle_field entries =
  let names = List.map fst entries in
  let rec go acc = function
    | [] -> Ok (List.rev acc)
    | (name, value) :: rest ->
        if name = "imagegenext" && List.mem "image_generation" names then
          go acc rest
        else
          let value =
            match value with
            | `Table fields -> List.assoc_opt (toggle_field name) fields
            | `Bool _ as b -> Some b
            | `Other -> Some `Other
          in
          (match value with
           | None -> go acc rest (* toggle field absent: skip silently *)
           | Some v -> (
               match canonical_key name with
               | None ->
                   Error
                     (Printf.sprintf
                        "daemon %s requires a boolean feature toggle: %s" action name)
               | Some key -> (
                   match v with
                   | `Bool enabled -> go ((key, enabled) :: acc) rest
                   | _ ->
                       Error
                         (Printf.sprintf
                            "daemon %s requires a boolean enablement for features.%s"
                            action name))))
  in
  go [] (List.sort compare entries)

(* app-server direct-launch guard: managed-daemon flag with server
   startup flags bails "server startup flags require a direct
   `codex app-server` launch. For a managed daemon, set these
   options in config.toml."; maintain_stderr_log result ignored
   (`let _ =`) on the managed path. *)
let managed_daemon_startup_flags_error =
  "server startup flags require a direct `codex app-server` launch. For a managed daemon, set these options in config.toml."

(* ================================================================= *)
(* 5. Tar header checksum validation + sparse entries                *)
(* ================================================================= *)

(* The tar crate validates every header block before yielding an
   entry: magic classification (ustar "ustar\0"+"00", GNU
   "ustar "+" \0", else V7/no-magic) and the header checksum --
   the sum of all 512 bytes with the chksum field (148..156)
   counted as spaces, compared against the stored octal value.
   Both the unsigned sum and the old SunOS signed-byte sum are
   accepted.  A mismatch is an InvalidData io error, "invalid
   checksum for header", surfacing through the bundle unpacker's
   contexts: archive.entries() failure -> "failed to read plugin
   bundle tar", a later entry -> "failed to read plugin bundle
   tar entry" (entries already extracted stay extracted; the
   destination directory already exists).  The zero-block end
   marker is recognised before checksum validation (an all-zero
   block's stored checksum field is NULs, not a valid sum), and a
   truncated final header is UnexpectedEof, not a checksum error. *)
let tar_checksum_unsigned block =
  let sum = ref 0 in
  for i = 0 to 511 do
    sum := !sum + if i >= 148 && i < 156 then Char.code ' ' else Char.code block.[i]
  done;
  !sum

let tar_checksum_signed block =
  let sum = ref 0 in
  for i = 0 to 511 do
    let b =
      if i >= 148 && i < 156 then Char.code ' '
      else
        let c = Char.code block.[i] in
        if c >= 128 then c - 256 else c
    in
    sum := !sum + b
  done;
  !sum

(* Stored checksum field: octal, space/NUL padded, typically
   "%06o\0 " written by the crate; parse stops at NUL/space after
   leading spaces.  Unparseable stored value never matches. *)
let tar_stored_checksum block =
  let field = String.sub block 148 8 in
  let text = String.trim field in
  let text =
    match String.index_opt text '\x00' with
    | Some i -> String.sub text 0 i
    | None -> text
  in
  if text = "" then None
  else try Some (int_of_string ("0o" ^ text)) with Failure _ -> None

type tar_magic = Magic_ustar | Magic_gnu | Magic_v7

let tar_magic_of block =
  if String.length block < 265 then Magic_v7
  else
    let magic = String.sub block 257 6 in
    if magic = "ustar\x00" then Magic_ustar
    else if magic = "ustar " then Magic_gnu
    else Magic_v7

let tar_checksum_valid block =
  match tar_stored_checksum block with
  | None -> false
  | Some stored ->
      stored = tar_checksum_unsigned block || stored = tar_checksum_signed block

let tar_invalid_checksum_error = "invalid checksum for header"

(* Sparse entries, three encodings:
   (a) GNU oldgnu typeflag 'S' (GNUSparse): header carries
       sparse[4] {offset[12], numbytes[12]} at 386, isextended at
       482, realsize[12] at 483; when isextended is set, extra
       512-byte sparse header blocks follow (21 segments each,
       isextended byte at offset 504) BEFORE the data blocks --
       the entry stream must consume them or every following
       entry desynchronises.  Stored size = sum of segment sizes,
       logical size = realsize.
   (b) pax GNU.sparse.* on a regular entry: major/minor select
       the form -- 0.0: GNU.sparse.offset/numbytes repeated pairs
       + GNU.sparse.realsize (or size); 0.1: GNU.sparse.name +
       realsize with the map in the pax header; 1.0: the sparse
       map is embedded at the start of the entry data itself
       (offset,size lines terminated by a blank line) and
       GNU.sparse.realsize gives the logical size.
   (c) A plain regular entry with only GNU.sparse.realsize is
       still sparse-shaped: logical size from realsize.
   How the bundle unpacker observes them: entry_type.is_file()
   is Regular|Continuous only, so an oldgnu 'S' entry reaches the
   unsupported-type arm -- AFTER checked_tar_output_path, so an
   escaping sparse path reports escape, a contained one reports
   "plugin bundle tar entry `{path}` has unsupported type
   GNUSparse".  Pax-sparse regular entries ARE files: entry.size()
   is the logical (real) size, so the extracted-size cap charges
   the EXPANDED size, and unpack writes holes as zeros. *)
type sparse_segment = { sp_offset : int64; sp_size : int64 }

let tar_octal_field block offset length =
  if Char.code block.[offset] land 0x80 <> 0 then
    let acc = ref (Int64.of_int (Char.code block.[offset] land 0x7f)) in
    for i = offset + 1 to offset + length - 1 do
      acc :=
        Int64.add (Int64.shift_left !acc 8) (Int64.of_int (Char.code block.[i]))
    done;
    !acc
  else
    let raw = String.sub block offset length in
    let raw =
      match String.index_opt raw '\x00' with
      | Some i -> String.sub raw 0 i
      | None -> raw
    in
    let text = String.trim raw in
    if text = "" then 0L
    else try Int64.of_string ("0o" ^ text) with Failure _ -> 0L

(* Oldgnu header sparse map: 4 segments at 386 + i*24.  A segment
   with numbytes 0 terminates the used prefix (padding segments
   are zeroed). *)
let gnu_sparse_header_segments block =
  let rec go i acc =
    if i >= 4 then List.rev acc
    else
      let offset = tar_octal_field block (386 + (i * 24)) 12 in
      let size = tar_octal_field block (386 + (i * 24) + 12) 12 in
      if size = 0L then List.rev acc
      else go (i + 1) ({ sp_offset = offset; sp_size = size } :: acc)
  in
  go 0 []

let gnu_sparse_is_extended block = block.[482] <> '\x00'
let gnu_sparse_real_size block = tar_octal_field block 483 12

(* Extended sparse block: 21 segments at i*24, isextended at 504. *)
let gnu_sparse_extended_segments block =
  let rec go i acc =
    if i >= 21 then List.rev acc
    else
      let offset = tar_octal_field block (i * 24) 12 in
      let size = tar_octal_field block ((i * 24) + 12) 12 in
      if size = 0L then List.rev acc
      else go (i + 1) ({ sp_offset = offset; sp_size = size } :: acc)
  in
  go 0 []

let gnu_sparse_extended_more block = block.[504] <> '\x00'

(* Pax sparse keys.  Records are the round-8 pax stream; here all
   records are kept, in order, duplicates included (offset/numbytes
   pairs repeat). *)
let pax_records_all data =
  let n = String.length data in
  let rec go pos acc =
    if pos >= n then List.rev acc
    else
      match String.index_from_opt data pos ' ' with
      | None -> List.rev acc
      | Some space -> (
          match int_of_string_opt (String.sub data pos (space - pos)) with
          | Some length when length > 0 && pos + length <= n ->
              let record =
                String.sub data (space + 1) (length - (space - pos) - 1)
              in
              let record =
                if record <> "" && record.[String.length record - 1] = '\n' then
                  String.sub record 0 (String.length record - 1)
                else record
              in
              (match String.index_opt record '=' with
               | Some eq ->
                   go (pos + length)
                     (( String.sub record 0 eq,
                        String.sub record (eq + 1)
                          (String.length record - eq - 1) )
                     :: acc)
               | None -> go (pos + length) acc)
          | _ -> List.rev acc)
  in
  go 0 []

type pax_sparse = {
  ps_major : int option;
  ps_minor : int option;
  ps_name : string option;
  ps_real_size : int64 option;
  ps_segments : sparse_segment list;
}

let pax_sparse_of records =
  let get key = List.assoc_opt key records in
  let int64_of s = try Some (Int64.of_string s) with Failure _ -> None in
  let rec pairs acc = function
    | ("GNU.sparse.offset", off) :: ("GNU.sparse.numbytes", size) :: rest ->
        (match (int64_of off, int64_of size) with
         | Some o, Some s -> pairs ({ sp_offset = o; sp_size = s } :: acc) rest
         | _ -> pairs acc rest)
    | _ :: rest -> pairs acc rest
    | [] -> List.rev acc
  in
  {
    ps_major = Option.bind (get "GNU.sparse.major") int_of_string_opt;
    ps_minor = Option.bind (get "GNU.sparse.minor") int_of_string_opt;
    ps_name = get "GNU.sparse.name";
    ps_real_size =
      Option.bind
        (match get "GNU.sparse.realsize" with
         | Some _ as v -> v
         | None -> get "GNU.sparse.real_size")
        int64_of;
    ps_segments = pairs [] records;
  }

let pax_sparse_present ps =
  ps.ps_major <> None || ps.ps_real_size <> None || ps.ps_segments <> []

(* Sparse 1.0 embedded map: at the start of the stored data,
   "{offset},{size}\n" lines, terminated by a blank line; the
   remaining bytes are the segment payloads concatenated.  The
   header size includes the map bytes. *)
let parse_sparse_1_0_map data =
  let n = String.length data in
  let rec lines pos acc =
    match String.index_from_opt data pos '\n' with
    | None -> None
    | Some nl ->
        let line = String.sub data pos (nl - pos) in
        if line = "" then Some (List.rev acc, nl + 1)
        else
          (match String.index_opt line ',' with
           | Some comma -> (
               match
                 ( Int64.of_string_opt (String.sub line 0 comma),
                   Int64.of_string_opt
                     (String.sub line (comma + 1)
                        (String.length line - comma - 1)) )
               with
               | Some o, Some s ->
                   lines (nl + 1) ({ sp_offset = o; sp_size = s } :: acc)
               | _ -> None)
           | None -> None)
  in
  if n = 0 then None else lines 0 []

(* Segment map validation before expansion: offsets non-negative,
   strictly increasing and non-overlapping, each segment inside
   the logical size, stored payload at least the summed segment
   sizes.  A map violating these is corrupt archive data
   (InvalidData class), never a partial write. *)
let sparse_segments_valid ~real_size ~stored_len segments =
  let rec go prev_end stored_needed = function
    | [] -> stored_needed <= stored_len
    | seg :: rest ->
        seg.sp_offset >= prev_end && seg.sp_size >= 0L
        && Int64.add seg.sp_offset seg.sp_size <= real_size
        && go (Int64.add seg.sp_offset seg.sp_size)
             (Int64.add stored_needed seg.sp_size) rest
  in
  real_size >= 0L && go 0L 0L segments

(* Expand stored payload to logical bytes: zeros in the holes,
   segment payloads in map order. *)
let expand_sparse ~real_size segments stored =
  let out = Bytes.make (Int64.to_int real_size) '\x00' in
  let cursor = ref 0 in
  List.iter
    (fun seg ->
      let size = Int64.to_int seg.sp_size in
      Bytes.blit_string stored !cursor out (Int64.to_int seg.sp_offset) size;
      cursor := !cursor + size)
    segments;
  Bytes.to_string out

(* Entry classification as the bundle unpacker branches on it,
   with checksum/sparse resolved.  Logical size is what
   entry.size() reports and what the cap charges. *)
type tar_entry_class =
  | Class_dir
  | Class_file of int64 (* logical size *)
  | Class_sparse_file of int64 * sparse_segment list (* pax sparse *)
  | Class_link
  | Class_unsupported of string (* EntryType Debug spelling *)

let tar_classify ~type_char ~header_size ~pax =
  match type_char with
  | '5' -> Class_dir
  | '1' | '2' -> Class_link
  | '0' | '\x00' | '7' -> (
      match pax with
      | Some ps when pax_sparse_present ps ->
          let real = Option.value ps.ps_real_size ~default:header_size in
          Class_sparse_file (real, ps.ps_segments)
      | _ -> Class_file header_size)
  | 'S' -> Class_unsupported "GNUSparse"
  | c ->
      Class_unsupported
        (Pipeline_drivers.tar_entry_type_debug (Pipeline_drivers.tar_entry_type_of_char c))

(* Full validated unpack: round-8 unpack_tar_to_fs order, plus
   (1) checksum validation of every header block before its entry
   is dispatched -- first header failure takes the entries
   context, later ones the entry context; (2) oldgnu sparse
   extended blocks consumed from the stream (their own blocks are
   data, not headers, and carry no checksum); (3) pax sparse
   regular files charged at logical size and written expanded;
   (4) 'S' entries unsupported after the path check.  Pax size
   record, when present, overrides the header size for the stored
   stream length (tar crate applies it before yielding). *)
let unpack_tar_validated ~os ~destination ~max_total_bytes tar_bytes =
  let open Pipeline_drivers in
  match mkdir_all_fs destination with
  | Error source ->
      Error
        (Unpack_io
           ("failed to create plugin bundle extraction directory", source))
  | Ok () ->
      let total = String.length tar_bytes in
      let extracted = ref 0L in
      let pending_name = ref None in
      let pending_pax = ref None in
      let seen_entry = ref false in
      let rec loop pos =
        if pos + 512 > total then Ok ()
        else
          let block = String.sub tar_bytes pos 512 in
          if tar_block_is_zero block then Ok ()
          else if not (tar_checksum_valid block) then
            Error
              (Unpack_io
                 ( (if !seen_entry then "failed to read plugin bundle tar entry"
                    else "failed to read plugin bundle tar"),
                   tar_invalid_checksum_error ))
          else
            let header = parse_tar_header block in
            let pax_size =
              match !pending_pax with
              | Some records -> (
                  match List.assoc_opt "size" records with
                  | Some s -> Int64.of_string_opt s
                  | None -> None)
              | None -> None
            in
            let stored_size =
              match header.header_type_char with
              | 'x' | 'g' | 'L' | 'K' -> header.header_size
              | _ -> Option.value pax_size ~default:header.header_size
            in
            (* Consume oldgnu sparse extended blocks between an
               'S' header and its data. *)
            let data_start = ref (pos + 512) in
            (if
               header.header_type_char = 'S' && gnu_sparse_is_extended block
             then
               let rec consume p =
                 if p + 512 <= total then begin
                   let ext = String.sub tar_bytes p 512 in
                   data_start := p + 512;
                   if gnu_sparse_extended_more ext then consume (p + 512)
                 end
               in
               consume !data_start);
            let size = Int64.to_int stored_size in
            let padded = ((size + 511) / 512) * 512 in
            if !data_start + size > total then
              Error
                (Unpack_io
                   ("failed to read plugin bundle tar entry", "unexpected end of file"))
            else
              let data = String.sub tar_bytes !data_start size in
              let next = !data_start + padded in
              match header.header_type_char with
              | 'L' ->
                  seen_entry := true;
                  pending_name :=
                    Some
                      (match String.index_opt data '\x00' with
                       | Some i -> String.sub data 0 i
                       | None -> data);
                  loop next
              | 'K' | 'g' ->
                  seen_entry := true;
                  loop next
              | 'x' ->
                  seen_entry := true;
                  let records = pax_records_all data in
                  pending_pax := Some records;
                  (match List.assoc_opt "path" records with
                   | Some path -> pending_name := Some path
                   | None -> ());
                  loop next
              | _ -> (
                  seen_entry := true;
                  let entry_path =
                    match !pending_name with
                    | Some name ->
                        pending_name := None;
                        name
                    | None -> header.header_name
                  in
                  let pax =
                    match !pending_pax with
                    | Some records ->
                        pending_pax := None;
                        Some (pax_sparse_of records)
                    | None -> None
                  in
                  match checked_tar_output_path ~os ~destination entry_path with
                  | Error err -> Error err
                  | Ok output_path -> (
                      match
                        tar_classify ~type_char:header.header_type_char
                          ~header_size:stored_size ~pax
                      with
                      | Class_dir -> (
                          match mkdir_all_fs output_path with
                          | Error source ->
                              Error
                                (Unpack_io
                                   ("failed to create plugin bundle directory", source))
                          | Ok () -> loop next)
                      | Class_link ->
                          Error
                            (Unpack_invalid
                               (Printf.sprintf
                                  "plugin bundle tar entry `%s` is a link"
                                  entry_path))
                      | Class_unsupported debug ->
                          Error
                            (Unpack_invalid
                               (Printf.sprintf
                                  "plugin bundle tar entry `%s` has unsupported type %s"
                                  entry_path debug))
                      | (Class_file logical | Class_sparse_file (logical, _)) as cls ->
                          let payload =
                            match cls with
                            | Class_file _ -> Ok data
                            | Class_sparse_file (real, segments) ->
                                let segments, payload =
                                  match pax with
                                  | Some ps
                                    when ps.ps_major = Some 1
                                         && ps.ps_minor = Some 0 -> (
                                      match parse_sparse_1_0_map data with
                                      | Some (segs, used) ->
                                          ( segs,
                                            String.sub data used
                                              (String.length data - used) )
                                      | None -> (segments, data))
                                  | _ -> (segments, data)
                                in
                                if
                                  sparse_segments_valid ~real_size:real
                                    ~stored_len:(Int64.of_int (String.length payload))
                                    segments
                                then Ok (expand_sparse ~real_size:real segments payload)
                                else
                                  Error
                                    (Unpack_io
                                       ( "failed to read plugin bundle tar entry",
                                         "invalid sparse file map" ))
                            | _ -> Ok data
                          in
                          (match payload with
                           | Error err -> Error err
                           | Ok payload -> (
                               match
                                 enforce_extracted_size ~entry_size:logical
                                   ~extracted:!extracted ~max_bytes:max_total_bytes
                               with
                               | Error err -> Error err
                               | Ok next_total -> (
                                   extracted := next_total;
                                   match parent_of output_path with
                                   | None ->
                                       Error
                                         (Unpack_invalid
                                            (Printf.sprintf
                                               "plugin bundle output path has no parent: %s"
                                               output_path))
                                   | Some parent -> (
                                       match mkdir_all_fs parent with
                                       | Error source ->
                                           Error
                                             (Unpack_io
                                                ( "failed to create plugin bundle directory",
                                                  source ))
                                       | Ok () -> (
                                           match write_file_fs output_path payload with
                                           | Error source ->
                                               Error
                                                 (Unpack_io
                                                    ( "failed to unpack plugin bundle entry",
                                                      source ))
                                           | Ok () ->
                                               (try
                                                  Unix.chmod output_path
                                                    (header.header_mode land 0o777)
                                                with Unix.Unix_error _ -> ());
                                               (try
                                                  Unix.utimes output_path
                                                    (Int64.to_float header.header_mtime)
                                                    (Int64.to_float header.header_mtime)
                                                with Unix.Unix_error _ -> ());
                                               loop next)))))))
      in
      loop 0

(* ================================================================= *)
(* 6. Store replace/cleanup orchestration (store.rs)                 *)
(* ================================================================= *)

(* PluginStoreEntryState::read classification, in order: parent
   symlink-not-dir -> Invalid "invalid plugin marketplace link";
   root NotFound -> Absent; other stat error Io "failed to inspect
   plugin cache entry"; root symlink -> Symlink{target} ("failed
   to read plugin cache link"); root non-dir -> Invalid "plugin
   cache entry is not a directory"; else receipt + active version:
   valid remote id receipt -> Remote{id,version}, no receipt +
   version -> MissingReceipt{version}, receipt Io error (not
   PermissionDenied, receipt not a symlink) propagates, anything
   else Replaceable{version}. *)
type store_entry_state =
  | Entry_absent
  | Entry_symlink of string
  | Entry_remote of string * string option
  | Entry_missing_receipt of string
  | Entry_replaceable of string option

let store_state_equal a b = a = b

(* staging_dir_for(live): marketplace = parent(live) else Invalid
   "invalid plugin cache root"; staging = marketplace/<staging
   dir>; create_dir_all "failed to create plugin staging
   directory"; must be a real dir (symlink_metadata is_dir, a
   symlink to a dir FAILS) else Invalid "unsafe plugin staging
   directory".  Staging lives inside the marketplace so renames
   never cross mounts. *)
let staging_dir_steps =
  [
    "parent(live) or invalid plugin cache root";
    "create_dir_all(marketplace/staging)";
    "symlink_metadata is_dir or unsafe plugin staging directory";
  ]

(* detach(live, backup_parent): tempdir ".plugin-backup-" in
   backup_parent ("failed to create plugin backup"), rename live
   -> backup/entry ("failed to detach plugin cache entry").
   cleanup_backup: TempDir close; failure only warn "failed to
   clean up detached plugin files" -- cleanup NEVER fails the
   install. *)
let cleanup_backup_warning err =
  Printf.sprintf "failed to clean up detached plugin files: %s" err

(* replace_plugin_root(live, backup, change): remote change with
   a backup re-reads the DETACHED entry and compares to `before`
   (backup dir itself a symlink also counts changed) -> Invalid
   "detached plugin cache entry changed" without touching live.
   Staged Some -> rename staged -> live ("failed to activate
   plugin cache entry"); staged None (removal) -> Ok.  Success
   returns the backup for caller cleanup.  Failure with backup:
   rename backup/entry back to live; restore success ->
   cleanup_backup + original error; restore failure -> backup
   KEPT (TempDir.keep), warn "plugin backup preserved for
   recovery" with saved path, error "{error}. Could not restore
   previous entry (saved at {saved}): {restore}".  Failure
   without backup -> original error. *)
type store_effects = {
  store_read_state : string -> (store_entry_state, string) result;
  store_staging_dir : string -> (string, string) result;
  store_detach : string -> string -> (string, string) result;
      (* live, staging -> backup dir *)
  store_detached_changed : string -> store_entry_state -> bool;
  store_rename_staged : string -> string -> (unit, string) result;
      (* staged entry, live *)
  store_restore : string -> string -> (unit, string) result;
      (* backup dir, live *)
  store_cleanup_backup : string -> unit;
  store_keep_backup : string -> string; (* backup dir -> saved entry path *)
  store_warn : string -> unit;
}

type remote_replacement =
  | Replacement_applied of string option (* backup dir to clean *)
  | Replacement_same_release

let replace_plugin_root ~live ~backup ~staged ~before effects =
  let changed =
    match (before, backup) with
    | Some before_state, Some backup_dir ->
        effects.store_detached_changed backup_dir before_state
    | _ -> false
  in
  let result =
    if changed then Error "detached plugin cache entry changed"
    else
      match staged with
      | Some entry -> effects.store_rename_staged entry live
      | None -> Ok ()
  in
  match result with
  | Ok () -> Ok backup
  | Error error -> (
      match backup with
      | None -> Error error
      | Some backup_dir -> (
          match effects.store_restore backup_dir live with
          | Ok () ->
              effects.store_cleanup_backup backup_dir;
              Error error
          | Error restore ->
              let saved = effects.store_keep_backup backup_dir in
              effects.store_warn
                (Printf.sprintf "plugin backup preserved for recovery: %s (%s)"
                   saved restore);
              Error
                (Printf.sprintf
                   "%s. Could not restore previous entry (saved at %s): %s" error
                   saved restore)))

(* replace_remote_plugin_root(live, staged?, before): the replace
   closure guards FIRST: removal with before=Absent, or current
   state != before -> Invalid "plugin cache entry changed or is
   locally owned" (nothing detached).  Staging dir rechecked even
   on first install.  Backup detached only when before != Absent.
   On closure error with a staged bundle: re-read live; if it
   changed AND now matches the same remote release (id+version
   and manifest validates) -> SameReleaseInstalled (a concurrent
   install of the identical release is success, staged tempdir
   dropped); else original error.  Caller (install_remote_
   plugin_bundle) cleanup_backup ONLY on Applied(Some backup);
   Applied(None)/SameReleaseInstalled clean nothing. *)
let replace_remote_plugin_root ~live ~staged_entry ~before
    ~matches_same_release effects =
  let replace () =
    if staged_entry = None && before = Entry_absent then
      Error "plugin cache entry changed or is locally owned"
    else
      match effects.store_read_state live with
      | Error e -> Error e
      | Ok current when not (store_state_equal current before) ->
          Error "plugin cache entry changed or is locally owned"
      | Ok _ -> (
          match effects.store_staging_dir live with
          | Error e -> Error e
          | Ok staging -> (
              let backup =
                if before = Entry_absent then Ok None
                else
                  match effects.store_detach live staging with
                  | Ok dir -> Ok (Some dir)
                  | Error e -> Error e
              in
              match backup with
              | Error e -> Error e
              | Ok backup ->
                  replace_plugin_root ~live ~backup ~staged:staged_entry
                    ~before:(Some before) effects))
  in
  match replace () with
  | Ok backup -> Ok (Replacement_applied backup)
  | Error error -> (
      match staged_entry with
      | None -> Error error
      | Some _ -> (
          match effects.store_read_state live with
          | Ok current
            when (not (store_state_equal current before))
                 && matches_same_release current ->
              Ok Replacement_same_release
          | _ -> Error error))

(* install order around replace: stage (tempdir .plugin-install-
   in staging, extract to entry/{version}, find root, prepare,
   validated manifest, migrate commands, workspace-hooks check,
   write install metadata receipt, hook root absolutize "invalid
   staged hook root") -> replace -> cleanup backup iff Applied
   (Some) -> result {plugin_root(id,version), id, version}.
   Downloaded bundle install snapshots `before` BEFORE staging
   (store try_new, live root, EntryState::read, then install) so
   a change during download/stage is caught by the guard. *)
let remote_install_steps =
  [
    "store try_new; live root; snapshot before-state";
    "stage bundle (extract, manifest, migrate, receipt)";
    "replace_remote_plugin_root";
    "cleanup_backup iff Applied(Some)";
    "result installed_path/plugin_id/version";
  ]

(* replace_local_plugin_root: parent required ("plugin cache path
   has no parent"), create parent ("failed to create plugin cache
   directory"), dir name required ("plugin cache path has no
   directory name"), stage tempdir ".plugin-install-" in parent
   ("failed to create temporary plugin cache directory"), read
   source manifest (OnDisk: find or "missing plugin.json", must
   be inside source, read "failed to read plugin.json"; Fallback:
   .codex-plugin/plugin.json generated), copy_dir_recursive,
   inject fallback manifest, staged manifest must exist at the
   SAME relative path with SAME contents ("plugin manifest is
   missing after installation staging" / "changed during
   installation staging" / "contents changed..."), migrate
   commands.  Fast path: target exists, version dir absent,
   receipt not a symlink and reads as no remote id -> rename
   staged version into place ("failed to activate updated plugin
   cache version"), remove_old_plugin_versions, done (no backup).
   Else detach existing target into parent + replace_plugin_root
   (Local change: no detached-state recheck) + cleanup backup. *)
let local_install_fast_path ~target_exists ~version_exists ~receipt_is_symlink
    ~receipt_remote_id =
  target_exists && not version_exists && not receipt_is_symlink
  && receipt_remote_id = None

(* remove_old_plugin_versions: unreadable dir -> Ok; skip
   non-dirs, non-utf8 names, current version, invalid version
   segments; remove_dir_all each other version; removal failure
   is fatal ONLY when the old version would stay active (it is
   the default version or compares greater): "failed to activate
   updated plugin cache version `{new}` while `{old}` remains
   active"; other removal failures are ignored. *)
let old_version_would_stay_active ~old ~new_version ~default_version ~compare_gt =
  old = default_version || compare_gt old new_version

(* copy_dir_recursive: create target ("failed to create plugin
   target directory"), read source ("failed to read plugin source
   directory"), per entry file_type ("failed to inspect plugin
   source entry"): dir recurse, file copy ("failed to copy plugin
   file"), anything else (symlink/fifo/...) silently SKIPPED --
   local install drops links rather than following them. *)
let copy_entry_decision = function
  | `Dir -> `Recurse
  | `File -> `Copy
  | `Other -> `Skip_silently

(* migrate_staged_commands: agent-plugin manifest (plugin.json
   schema Supported) skips migration; else migrate commands to
   skills, failure warn-only "failed to migrate plugin commands
   into skills".  validated_install_manifest: load, validate name
   segment, name must equal marketplace plugin name ("plugin.json
   name `{name}` does not match marketplace plugin name
   `{expected}`"). *)

(* ================================================================= *)
(* 7. RSA archive verification orchestration                         *)
(* ================================================================= *)

(* Signing metadata classification at deserialize time: absent/
   null -> Absent (legacy, NotRequired); object with
   {sha256,signature,key_id,algorithm} strings -> Present;
   anything else (bool/number/string/array, object missing or
   mistyping a field) -> Malformed, DEFERRED until download so
   unchanged cached versions stay reusable.  bundle_size_bytes:
   u64 > 0 kept, else None.  bundle_download_error: snake_case
   enum, invalid -> None (diagnostic only).  release id: non-empty
   string kept.  Verification metadata is skip_serializing:
   never persisted in catalog cache. *)
type signing_metadata = {
  sm_sha256 : string;
  sm_signature : string;
  sm_key_id : string;
  sm_algorithm : string;
}

type archive_signing =
  | Signing_absent
  | Signing_present of signing_metadata
  | Signing_malformed

let archive_signing_algorithm = "RSA_PKCS1_SHA256"
let max_signature_base64_bytes = 2048
let max_key_id_bytes = 512
let max_signing_keys = 64
let max_signing_keys_response_bytes = 128 * 1024
let max_public_key_base64_bytes = 16 * 1024
let max_cached_signing_scopes = 8
let marketplace_archive_purpose = "PLUGIN_RELEASE_ARCHIVE_SIGNING"
let eval_archive_purpose = "EVAL_PLUGIN_RELEASE_ARCHIVE_SIGNING"

type verification_failure =
  | Fail_malformed_metadata
  | Fail_unsupported_archive_algorithm
  | Fail_digest_mismatch
  | Fail_digest_computation
  | Fail_authentication_required
  | Fail_signing_keys_unavailable
  | Fail_invalid_signing_keys_response
  | Fail_unknown_signing_key
  | Fail_unsupported_key_purpose
  | Fail_unsupported_key_algorithm
  | Fail_invalid_public_key
  | Fail_signature_mismatch

let verification_failure_message = function
  | Fail_malformed_metadata -> "archive signature metadata is malformed"
  | Fail_unsupported_archive_algorithm -> "archive signature algorithm is unsupported"
  | Fail_digest_mismatch -> "archive digest does not match its signed metadata"
  | Fail_digest_computation -> "archive digest computation failed"
  | Fail_authentication_required -> "authentication is required to fetch archive signing keys"
  | Fail_signing_keys_unavailable -> "archive signing keys are unavailable"
  | Fail_invalid_signing_keys_response -> "archive signing-key response is invalid"
  | Fail_unknown_signing_key -> "archive signing key is unknown"
  | Fail_unsupported_key_purpose -> "archive signing key has an unsupported purpose"
  | Fail_unsupported_key_algorithm -> "archive signing key has an unsupported algorithm"
  | Fail_invalid_public_key -> "archive signing public key is invalid"
  | Fail_signature_mismatch -> "archive signature does not verify"

let verification_failure_tag = function
  | Fail_malformed_metadata -> "malformed_metadata"
  | Fail_unsupported_archive_algorithm -> "unsupported_archive_algorithm"
  | Fail_digest_mismatch -> "digest_mismatch"
  | Fail_digest_computation -> "digest_computation_failed"
  | Fail_authentication_required -> "authentication_required"
  | Fail_signing_keys_unavailable -> "signing_keys_unavailable"
  | Fail_invalid_signing_keys_response -> "invalid_signing_keys_response"
  | Fail_unknown_signing_key -> "unknown_signing_key"
  | Fail_unsupported_key_purpose -> "unsupported_key_purpose"
  | Fail_unsupported_key_algorithm -> "unsupported_key_algorithm"
  | Fail_invalid_public_key -> "invalid_public_key"
  | Fail_signature_mismatch -> "signature_mismatch"

(* DetachedSignature::try_from validation ORDER: algorithm first
   (UnsupportedArchiveAlgorithm before any malformed check);
   sha256 hex-decodes to exactly 32 bytes; re-encoded hex must
   equal the input (lowercase only -- uppercase is malformed);
   signature base64 length <= 2048; key_id non-empty and <= 512
   bytes; signature base64 decodes (STANDARD, padded) and is
   non-empty.  All but the first are MalformedMetadata. *)
let detached_signature_validate ~algorithm ~sha256_hex ~signature_b64 ~key_id
    ~decode_b64 =
  if algorithm <> archive_signing_algorithm then
    Error Fail_unsupported_archive_algorithm
  else if
    String.length sha256_hex <> 64
    || not
         (String.for_all
            (fun c ->
              (c >= '0' && c <= '9') || (c >= 'a' && c <= 'f'))
            sha256_hex)
  then Error Fail_malformed_metadata
  else if String.length signature_b64 > max_signature_base64_bytes then
    Error Fail_malformed_metadata
  else if key_id = "" || String.length key_id > max_key_id_bytes then
    Error Fail_malformed_metadata
  else
    match decode_b64 signature_b64 with
    | Some bytes when bytes <> "" -> Ok bytes
    | _ -> Error Fail_malformed_metadata

(* verify() order: Absent -> NotRequired immediately (no digest,
   no key fetch); Malformed -> error; detached-signature
   validation; SHA-256 of archive bytes on spawn_blocking (join
   failure DigestComputationFailed); digest compare BEFORE any
   key fetch (DigestMismatch never touches the network); key
   lookup via cache (endpoint = base_url trimmed of trailing '/'
   + "/ps/plugins/signing-keys", request built by caller with
   auth headers); archive_kind from key purpose (release/eval/
   unknown -- set only after a key is in hand, telemetry starts
   "unknown"); key algorithm check; public key base64 decode;
   ParsedPublicKey RSA_PKCS1_2048_8192_SHA256 SPKI parse;
   verify_digest_sig(digest, signature) -- signature is over the
   DIGEST, not the bytes.  Telemetry always emitted: outcome
   verified/not_required/failure tag, archive_kind, plugin_scope
   (scope labels telemetry only, never selects keys), duration;
   failure warn log carries reason+scope only, no key material. *)
type verify_effects = {
  verify_sha256_hex : string -> (string, verification_failure) result;
  verify_fetch_key :
    string -> (string * string * string, verification_failure) result;
      (* key_id -> (purpose, algorithm, public_key_b64) *)
  verify_decode_b64 : string -> string option;
  verify_rsa : string -> string -> string -> bool;
      (* spki_der, digest_hex, signature_bytes *)
  verify_telemetry : string -> string -> unit; (* outcome, archive_kind *)
}

let archive_kind_of_purpose purpose =
  if purpose = marketplace_archive_purpose then "release"
  else if purpose = eval_archive_purpose then "eval"
  else "unknown"

let verify_archive ~signing ~archive_bytes ~plugin_scope:_ effects =
  let archive_kind = ref "unknown" in
  let result =
    match signing with
    | Signing_absent -> Ok `Not_required
    | Signing_malformed -> Error Fail_malformed_metadata
    | Signing_present meta -> (
        match
          detached_signature_validate ~algorithm:meta.sm_algorithm
            ~sha256_hex:meta.sm_sha256 ~signature_b64:meta.sm_signature
            ~key_id:meta.sm_key_id ~decode_b64:effects.verify_decode_b64
        with
        | Error e -> Error e
        | Ok signature_bytes -> (
            match effects.verify_sha256_hex archive_bytes with
            | Error e -> Error e
            | Ok digest_hex ->
                if digest_hex <> meta.sm_sha256 then Error Fail_digest_mismatch
                else
                  match effects.verify_fetch_key meta.sm_key_id with
                  | Error e -> Error e
                  | Ok (purpose, key_algorithm, public_key_b64) ->
                      archive_kind := archive_kind_of_purpose purpose;
                      if key_algorithm <> archive_signing_algorithm then
                        Error Fail_unsupported_key_algorithm
                      else
                        match effects.verify_decode_b64 public_key_b64 with
                        | None -> Error Fail_invalid_public_key
                        | Some spki ->
                            if
                              effects.verify_rsa spki digest_hex signature_bytes
                            then Ok `Verified
                            else Error Fail_signature_mismatch))
  in
  let outcome =
    match result with
    | Ok `Verified -> "verified"
    | Ok `Not_required -> "not_required"
    | Error failure -> verification_failure_tag failure
  in
  effects.verify_telemetry outcome !archive_kind;
  result

(* Signing-key cache: scope = (endpoint, SHA-256 fingerprint of
   sorted auth headers "name:value\n"); no/empty Authorization ->
   fresh uncached scope every lookup (custom-header providers
   always fetch).  LRU of 8 scopes, move-to-front on hit.
   Per-scope single-flight semaphore: fresh cached key returns
   without fetching (expiry checked); waiters sharing a completed
   refresh reuse its result even if expired/absent; a new refresh
   first CLEARS last_fetch (failed refresh may mean lost access);
   completed_fetches wrapping-increments.  Fetch: send error /
   non-success / final URL != key URL (redirect dropping creds)
   -> SigningKeysUnavailable; content-length or streamed body
   > 128KiB -> InvalidSigningKeysResponse; chunk read error ->
   Unavailable; JSON parse -> Invalid; total keys (keys+eval_keys)
   0 or >64 -> Invalid; per key: empty id, public key b64
   >16KiB, or duplicate id across BOTH lists -> Invalid (whole
   response rejected); purpose mismatch for its list is stored
   per-key as UnsupportedKeyPurpose (lookup of that id fails,
   others usable); unknown id -> UnknownSigningKey; expiry =
   now + cache_ttl_seconds (overflow -> now, i.e. already stale).
   Fetch telemetry outcome success/failure tag. *)
let signing_keys_url ~service_base_url =
  let base =
    let rec trim s =
      if ends_with s "/" then trim (String.sub s 0 (String.length s - 1)) else s
    in
    trim service_base_url
  in
  base ^ "/ps/plugins/signing-keys"

let signing_key_response_valid ~key_count ~ids =
  key_count > 0 && key_count <= max_signing_keys
  && List.length (List.sort_uniq compare ids) = List.length ids
  && List.for_all (fun id -> id <> "") ids

(* ================================================================= *)
(* 8. gzip / blake3 / bwrap-sealing call order                        *)
(* ================================================================= *)

(* Pack: GzEncoder(SizeLimitedBuffer(max), Compression::default)
   created FIRST, tar Builder over it, append tree (sorted DFS,
   dir before children), archive.into_inner() (tar finish: two
   zero blocks, flush into encoder), encoder.finish() (gzip
   trailer) -> bytes.  The size limit is enforced on COMPRESSED
   bytes as they are written, mid-stream: ArchiveTooLarge reports
   the would-be length (checked_add overflow usize::MAX); the
   inner io error display is "archive would be {bytes} bytes,
   exceeding maximum size of {max} bytes".  Unpack: destination
   created, GzDecoder lazy over cursor, Archive over decoder --
   gzip header/trailer corruption surfaces through entries/entry
   contexts at read time, never before extraction starts; a
   truncated gzip stream after complete tar entries can still
   fail the final entry read.  Download->verify->extract order
   means RSA/digest checks run on the compressed bytes exactly as
   downloaded; decompression only happens inside staging. *)
let gzip_pack_steps =
  [
    "validate plugin dir + manifest";
    "GzEncoder over size-limited buffer";
    "tar Builder over encoder; append sorted tree";
    "into_inner (tar zero blocks)";
    "encoder.finish (gzip trailer)";
  ]

let archive_size_limit_message ~bytes ~max_bytes =
  Printf.sprintf "archive would be %d bytes, exceeding maximum size of %d bytes"
    bytes max_bytes

(* blake3 identity call order (managed_install): executable_
   identity spawn_blocking (canonicalize best-effort, open,
   stream-hash; error "failed to read executable {path}", join
   "executable identity task failed"), THEN path_digest of the
   canonical path (unix raw OsStr bytes; windows UTF-16LE units)
   filled into path_digest.  same_contents compares digest only;
   full equality (restart collapse) includes path_digest, so
   identical bytes in a different release dir are a different
   identity.  macOS arm64 large-file arm: >=8MiB, up to 4 rayon
   workers, update_rayon per 8MiB buffer; pool build failure or
   small file falls back to serial update_reader.  prepare_
   install digests: staged exe + codex-package.json hashed for
   the release-dir decision, package_tree file digests streamed
   per file; local release name local-{blake3(name) hex}-{target}.
   Pruning accepts a local- name only when the middle parses as a
   blake3 hex digest. *)
let blake3_identity_steps =
  [
    "spawn_blocking";
    "canonicalize (fallback original)";
    "open + stream blake3 digest";
    "path_digest(canonical path) into identity";
  ]

let executable_identity_same_contents ~digest_a ~digest_b = digest_a = digest_b

let executable_identity_equal ~digest_a ~path_a ~digest_b ~path_b =
  digest_a = digest_b && path_a = path_b

(* Bundled bwrap sealing (linux-sandbox/bundled_bwrap.rs), cli
   call order: arg0_dispatch_or_else, linux only, current_exe
   known -> prepare_bundled_bwrap(exe) returns a LAZY closure;
   register_self_helper(exe, alias, closure) immediately after,
   before the main thread spawns.  prepare itself: find program
   (install-context bundled_resource("bwrap") executable-filtered,
   else legacy candidates exe_dir/codex-resources/bwrap,
   parent/codex-resources/bwrap, exe_dir/bwrap, bazel candidate;
   is_executable_file = metadata file + any 0o111 bit); open
   O_NONBLOCK read, must be file ("invalid bundled bubblewrap
   file"), move fd above stdio; the open file is RETAINED across
   upgrades.  No program -> closure returns Ok(None) forever;
   prepare error -> closure replays the same error kind/message
   on every call.  First enabled launch seals: expected SHA-256
   required (compile-time CODEX_BWRAP_SHA256; unset/null digest
   -> Unsupported, malformed hex panics at first read), size
   <= 8MiB ("bundled bwrap exceeds 8 MiB"), exec-access check on
   the same inode via /proc/self/fd, bounded take(size) reads;
   RLIMIT_FSIZE branch: if getrlimit fails or size > limit,
   verify digest FIRST (InvalidData on mismatch), require fully
   consumed, then Unsupported.  memfd "codex-bwrap" CLOEXEC|
   ALLOW_SEALING|EXEC, EINVAL retries without EXEC, NOSYS/ACCESS/
   PERM -> Unsupported; copy source->memfd; add seals WRITE|GROW|
   SHRINK|SEAL; rewind; verify digest of the SEALED copy
   (InvalidData); reopen read-only via /proc/self/fd (independent
   offset, writable handle released); move above stdio.
   verify_digest: no expected -> Ok; read error "failed to read
   bundled bubblewrap {path} for digest verification: {err}";
   mismatch "bundled bubblewrap digest mismatch for {path}:
   expected sha256:{hex}, got sha256:{hex}".  Launcher exec path
   (unsealed): open (panic on failure), verify, mismatch prints
   error + exit 8, execv via /proc/self/fd/{fd} (panic on return). *)
let bwrap_max_bytes = 8 * 1024 * 1024
let bwrap_memfd_name = "codex-bwrap"
let bwrap_seals = [ "WRITE"; "GROW"; "SHRINK"; "SEAL" ]

let bwrap_legacy_candidates ~exe_dir ~parent_dir ~bazel_candidate =
  [ join_path exe_dir "codex-resources/bwrap" ]
  @ (match parent_dir with
     | Some p -> [ join_path p "codex-resources/bwrap" ]
     | None -> [])
  @ [ join_path exe_dir "bwrap" ]
  @ (match bazel_candidate with Some c -> [ c ] | None -> [])

type bwrap_seal_effects = {
  seal_expected_digest : unit -> (string, string) result;
      (* Error "unsupported" when unset *)
  seal_size : unit -> int;
  seal_exec_access : unit -> (unit, string) result;
  seal_rlimit_ok : unit -> bool;
  seal_verify_source : unit -> (unit, string) result;
  seal_memfd_create : bool -> (unit, string) result; (* with EXEC flag *)
  seal_copy : unit -> (unit, string) result;
  seal_add_seals : unit -> (unit, string) result;
  seal_verify_copy : unit -> (unit, string) result;
  seal_reopen_readonly : unit -> (unit, string) result;
}

let seal_bundled_bwrap effects =
  match effects.seal_expected_digest () with
  | Error e -> Error e
  | Ok _ ->
      if effects.seal_size () > bwrap_max_bytes then
        Error "bundled bwrap exceeds 8 MiB"
      else
        match effects.seal_exec_access () with
        | Error e -> Error e
        | Ok () ->
            if not (effects.seal_rlimit_ok ()) then
              (* Authenticate before reporting unsupported. *)
              match effects.seal_verify_source () with
              | Error e -> Error e
              | Ok () -> Error "unsupported"
            else
              let memfd =
                match effects.seal_memfd_create true with
                | Ok () -> Ok ()
                | Error "EINVAL" -> effects.seal_memfd_create false
                | Error e -> Error e
              in
              (match memfd with
               | Error e -> Error e
               | Ok () -> (
                   match effects.seal_copy () with
                   | Error e -> Error e
                   | Ok () -> (
                       match effects.seal_add_seals () with
                       | Error e -> Error e
                       | Ok () -> (
                           match effects.seal_verify_copy () with
                           | Error e -> Error e
                           | Ok () -> effects.seal_reopen_readonly ()))))

let bwrap_digest_mismatch_message ~path ~expected_hex ~actual_hex =
  Printf.sprintf
    "bundled bubblewrap digest mismatch for %s: expected sha256:%s, got sha256:%s"
    path expected_hex actual_hex

let parse_sha256_hex raw =
  if String.length raw <> 64 then
    Error (Printf.sprintf "expected 64 hex characters, got %d" (String.length raw))
  else
    let rec go i =
      if i >= 64 then Ok raw
      else
        let c = raw.[i] in
        if
          (c >= '0' && c <= '9') || (c >= 'a' && c <= 'f')
          || (c >= 'A' && c <= 'F')
        then go (i + 1)
        else
          Error
            (Printf.sprintf "invalid hex byte at offset %d: invalid digit" (i / 2 * 2))
    in
    go 0

(* ================================================================= *)
(* 9. Release pruning + selection history                             *)
(* ================================================================= *)

(* record_selection (installer lock held, after selection change):
   canonicalize current, previous = previous path's file name or
   "", name = selected file name, identity = unix "dev ino
   ctime.ctime_nsec" of the current SYMLINK / windows USN journal
   "{file_id:x} {usn:x}"; write "{name}\n{previous}\n{identity}\n"
   via NamedTempFile in root + persist to selection-history. *)
let selection_history_contents ~name ~previous ~identity =
  Printf.sprintf "%s\n%s\n%s\n" name previous identity

(* prune (operation + install locks held): home from settings
   grandparent ("missing Codex home"); root must be exactly
   home/packages/app-server-daemon, root/releases/packages all on
   the same owned mount, no .migration-current -> else "invalid
   daemon package directory"; canonical releases + selected;
   history previous line required ("missing previous selection"),
   history must byte-equal current name/previous/identity and
   selected parent == releases -> "invalid or stale daemon
   selection"; unmanaged guard: server running OR probe fails,
   else "unmanaged daemon"; running server/updater executable
   path_digests collected (unknown -> "unknown running package");
   per release entry: skip selected, previous, caller-exe inside,
   foreign mount, unreadable/invalid codex-package.json manifest,
   non-utf8 name, name not {version}-{target} and not
   local-{blake3hex}-{target}, entrypoint not bin/codex(.exe),
   uncanonicalizable entrypoint, identity in use; walk the tree
   (unix codex -> bin/codex alias symlink exempt) requiring every
   child on the owned mount, else skip whole release; retire by
   rename into .retired. tempdir in releases, then remove_dir_all
   the kept path -- a failed rename is cleaned by tempdir drop,
   deletion is never retried after retirement.  Any error aborts
   pruning; the caller debug-logs and continues. *)
let prune_guards =
  [
    "dedicated root + same owned mount + no migration marker";
    "selection history byte-equal + selected under releases";
    "unmanaged daemon guard";
    "running identities known";
    "per-release manifest/name/entrypoint/mount checks";
    "retire-rename then remove (no retry)";
  ]

let prune_release_name_ok ~name ~version ~target ~blake3_hex_ok =
  name = version ^ "-" ^ target
  ||
  match String.split_on_char '-' name with
  | "local" :: _ ->
      let prefix = "local-" in
      let suffix = "-" ^ target in
      starts_with name prefix && ends_with name suffix
      &&
      let digest =
        String.sub name (String.length prefix)
          (String.length name - String.length prefix - String.length suffix)
      in
      blake3_hex_ok digest
  | _ -> false

(* owned_mount: symlink_metadata must be dir-or-file ("not an
   ordinary package entry"); windows reparse point rejected
   ("package entry is a reparse point"), mount id 0; linux opens
   O_NOFOLLOW|O_NONBLOCK and reads mnt_id from /proc/self/fdinfo
   ("unknown package mount" / "invalid package mount" -- missing
   procfs disables pruning); other unix dev id. *)

(* ================================================================= *)
(* 10. Error inventories (wording index)                              *)
(* ================================================================= *)

let daemon_lifecycle_errors =
  [
    "failed to resolve CODEX_HOME";
    daemon_unsupported_platform_error;
    daemon_unmanaged_error;
    "daemon settings path has no Codex home";
    "timed out waiting for daemon operation lock {file}";
    "failed to create daemon state directory {parent}";
    "failed to open daemon operation lock {file}";
    "failed to lock daemon operation";
    "app server is running but is not managed by codex app-server daemon";
    "no running managed daemon; rerun the command to check the current server";
    "daemon executable not found at {path}; run `codex app-server daemon update --from-cli` from a complete CLI package to repair and pin the daemon";
    "app server did not become ready on {socket}";
    "daemon updater {exited|timed out} before becoming ready on {sock}";
    "failed to clear daemon recovery file";
    "shutdown grace must be between 0 and 300 seconds";
    "update interval must be positive";
    "failed to read settings {path}";
    "failed to parse settings {path}";
    "failed to create daemon settings directory {parent}";
    "failed to write daemon settings {tmp}";
    "failed to replace daemon settings {path}";
    "failed to serialize settings";
  ]

let pid_backend_errors =
  [
    "pid-managed app-server startup is unsupported on this platform";
    "pid-managed app-server shutdown is unsupported on this platform";
    "pid-managed updater shutdown is unsupported on this platform";
    "timed out waiting for pid reservation in {pid_file} to finish initializing";
    "timed out waiting for pid lock {lock_file}";
    "timed out waiting for pid-managed app server {pid} to stop";
    "failed to read pid file {path}";
    "invalid pid file contents in {path}";
    "failed to open pid lock file {path}";
    "failed to inspect pid lock file {path}";
    "failed to lock pid reservation";
    "failed to unlock pid reservation probe";
    "failed to reread pid file {path}";
    "daemon pid path has no parent";
    "daemon pid path has no Codex home";
    "failed to create pid directory {parent}";
    "failed to create daemon working directory {path}";
    "failed to reserve pid file {path}";
    "updater ownership changed before handoff";
    "failed to open stderr log for pid-managed app server {path}";
    "failed to spawn detached app-server process using {bin}";
    "spawned app-server process has no pid";
    "failed to record pid-managed app-server process {pid} startup";
    "failed to serialize pid record";
    "failed to write pid temp file {path}";
    "failed to publish pid file {path}";
    "failed to clear updater readiness";
    "failed to clear updater shutdown request";
    "failed to request updater shutdown";
    "shutdown acknowledgment did not match the managed process {pid}";
    "shutdown socket closed without acknowledgment";
    "timed out waiting for managed app-server shutdown acknowledgment";
    "timed out probing app-server control socket {path}";
    "failed to connect to {path}";
    "failed to upgrade {path}";
    "failed to send initialize request";
    "timed out waiting for initialize response";
    "app-server closed the control socket";
    "failed to parse app-server JSON-RPC message";
    "failed to parse initialize response";
    "failed to send initialized notification";
    "app-server user-agent omitted version separator";
    "app-server user-agent omitted version";
  ]

let store_and_verify_errors =
  [
    "invalid plugin marketplace link";
    "failed to inspect plugin cache entry";
    "failed to read plugin cache link";
    "plugin cache entry is not a directory";
    "invalid plugin cache root";
    "failed to create plugin staging directory";
    "unsafe plugin staging directory";
    "failed to create plugin backup";
    "failed to detach plugin cache entry";
    "detached plugin cache entry changed";
    "failed to activate plugin cache entry";
    "plugin cache entry changed or is locally owned";
    "plugin cache path has no parent";
    "failed to create plugin cache directory";
    "plugin cache path has no directory name";
    "failed to create temporary plugin cache directory";
    "missing plugin.json";
    "plugin manifest is outside the plugin source";
    "failed to read plugin.json";
    "plugin manifest is missing after installation staging";
    "plugin manifest changed during installation staging";
    "plugin manifest contents changed during installation staging";
    "failed to activate updated plugin cache version";
    "invalid checksum for header";
    "plugin bundle tar entry `{path}` has unsupported type GNUSparse";
  ]
  @ List.map verification_failure_message
      [
        Fail_malformed_metadata; Fail_unsupported_archive_algorithm;
        Fail_digest_mismatch; Fail_digest_computation;
        Fail_authentication_required; Fail_signing_keys_unavailable;
        Fail_invalid_signing_keys_response; Fail_unknown_signing_key;
        Fail_unsupported_key_purpose; Fail_unsupported_key_algorithm;
        Fail_invalid_public_key; Fail_signature_mismatch;
      ]
