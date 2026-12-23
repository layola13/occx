(* Daemon lifecycle / settings bodies (T8 appserver): the
   app-server-daemon crate root that earlier rounds only sampled
   through its install/update machinery -- LifecycleCommand
   dispatch, start/restart/stop/version, restart-if-running,
   bootstrap and remote-control set/ready, updater eligibility,
   the operation lock, the control-socket probe client, daemon
   settings load/save, feature-aware launch, update policy,
   thread-recovery discard, and the bounded telemetry /
   diagnostics classification.  Transcribed as executable pure
   folds / decision functions / ordered plans: nothing spawns a
   daemon or updater, opens a socket, takes a lock, writes a
   settings file, or runs a login/dialogue flow (12h hard rule
   to 2026-12-24 07:36 CST); live execution and differential
   execution stay deferred past the hard rule.  All 1:1 first,
   masking later (user rule): upstream constants and wordings in
   scope are copied verbatim into code; no credential value
   exists in this surface, so none is registered.

   Upstream (openai/codex 52baeae):
   - Daemon_surface     app-server-daemon/src/lib.rs module tree,
                        re-exports, constants, output shapes
   - Lifecycle_operations lib.rs public entry points, Daemon
                        construction, run dispatch
   - Start_restart      lib.rs start, restart_with_settings,
                        stop, version, wait_until_ready
   - Restart_if_running lib.rs try_restart_if_running,
                        restart_decision
   - Bootstrap_remote_control lib.rs bootstrap_locked,
                        ensure_remote_control_*, set_remote_control
   - Updater_eligibility lib.rs ensure_managed_updater,
                        is_bootstrapped, managed bin checks
   - Operation_lock     lib.rs acquire/open lock, try_lock_file
   - Probe_client       app-server-daemon/src/client.rs
   - Daemon_settings    app-server-daemon/src/settings.rs
   - Feature_launch     app-server-daemon/src/launch.rs
   - Update_policy_recovery update_policy.rs, thread_recovery.rs,
                        backend/mod.rs
   - Telemetry_diagnostics telemetry.rs, diagnostics.rs
   - Differential_scan / Precision / Filename_scan

   Reuse (iron rule, CONTRACT section 6, copy-style only, no dune
   dependency on ocaml_opencode_lib): Codex_json/Codex_rpc (ococ
   lib/json.ml accessor shape, lib/mcp.ml + lib/acp.ml framing
   ancestry); Codex_appserver_thread_daemon_remote string and
   path helpers (starts_with/ends_with/contains_sub/join_path).
   ococ has no app-server daemon, so those bodies are new writes
   over the reused shapes. *)

module J = Codex_json
module R = Codex_rpc
module H = Codex_appserver_thread_daemon_remote

let starts_with = H.starts_with
let ends_with = H.ends_with
let contains_sub = H.contains_sub
let join_path = H.join_path

(* ---------------------------------------------------------------- *)
(* Daemon_surface: modules, constants, serialized shapes.             *)
(* ---------------------------------------------------------------- *)

module Daemon_surface = struct
  let private_modules =
    [ "backend"; "background_command"; "client"; "diagnostics";
      "install_lock"; "launch"; "managed_install"; "prepare_install";
      "release_pruning"; "remote_control_client"; "settings";
      "thread_recovery"; "update_loop"; "update_policy" ]

  let public_modules = [ "telemetry" ]

  (* Windows-only re-exports from backend::windows. *)
  let windows_reexports = [ "DetachedLaunchRestricted"; "is_elevated" ]

  let launch_reexports =
    [ "restart_with_features"; "start_with_features";
      "start_with_features_classified" ]

  let prepare_install_reexports = [ "InstallRequest"; "update_from_cli" ]
  let update_loop_reexports = [ "CliUpdate"; "request_background_update_check" ]
  let backend_reexports = [ "BackendKind" ]
  let stderr_reexports = [ "stderr_writer" ]

  (* Poll cadence for readiness and the operation lock. *)
  let start_poll_interval_ms = 50

  (* Readiness allowance: 30s on macOS (older updater may pass
     background policy to a replacement) and Linux (cold start
     from a rotational disk), 10s elsewhere. *)
  let start_timeout_secs ~os =
    if os = "macos" || os = "linux" then 30 else 10

  (* Operation lock waits the longest graceful stop plus 75s of
     forced-exit check and restart room; the grace cap itself
     lives in settings (300s), so the bound is 375s. *)
  let max_shutdown_grace_seconds = 300
  let operation_lock_timeout_secs = max_shutdown_grace_seconds + 75

  let legacy_pid_file_name = "app-server.pid"
  let legacy_update_pid_file_name = "app-server-updater.pid"
  let daemon_pid_file_name = "daemon.pid"
  let daemon_update_pid_file_name = "daemon-updater.pid"
  let operation_lock_file_name = "daemon.lock"
  let settings_file_name = "settings.json"
  let state_dir_name = "app-server-daemon"

  (* LifecycleCommand: Start/Restart carry feature overrides,
     Stop and Version carry nothing. *)
  let lifecycle_commands =
    [ ("Start", [ "feature_overrides" ]);
      ("Restart", [ "feature_overrides" ]); ("Stop", []); ("Version", []) ]

  (* LifecycleStatus serializes camelCase in declaration order. *)
  let lifecycle_statuses =
    [ ("AlreadyRunning", "alreadyRunning"); ("Started", "started");
      ("Restarted", "restarted"); ("Stopped", "stopped");
      ("NotRunning", "notRunning"); ("Running", "running") ]

  (* LifecycleOutput fields; backend/pid/cli_version/
     app_server_version skip serialization when None, while
     managed_codex_version is always present (possibly null). *)
  let lifecycle_output_fields =
    [ "status"; "backend"; "pid"; "managedCodexPath";
      "managedCodexVersion"; "socketPath"; "cliVersion";
      "appServerVersion" ]

  let lifecycle_output_skips_none =
    [ "backend"; "pid"; "cliVersion"; "appServerVersion" ]

  let bootstrap_options_fields = [ "remote_control_enabled" ]
  let bootstrap_statuses = [ ("Bootstrapped", "bootstrapped") ]

  (* BootstrapOutput has no optional fields except the managed
     version; cli and app-server versions are plain strings. *)
  let bootstrap_output_fields =
    [ "status"; "backend"; "autoUpdateEnabled"; "remoteControlEnabled";
      "managedCodexPath"; "managedCodexVersion"; "socketPath";
      "cliVersion"; "appServerVersion" ]

  (* UpdateStatus/UpdateOutput round-trip (Serialize+Deserialize)
     for the manual-update socket reply. *)
  let update_statuses =
    [ ("Updated", "updated"); ("NoUpdate", "noUpdate");
      ("Unsupported", "unsupported") ]

  let update_output_fields =
    [ "status"; "managedCodexPath"; "installedVersion"; "runningVersion";
      "message" ]

  (* RemoteControlStartOutput is untagged: Bootstrap and Start
     serialize as their inner output with no discriminator. *)
  let remote_control_start_variants = [ "Bootstrap"; "Start" ]
  let remote_control_start_untagged = true

  let remote_control_ready_status_fields =
    [ "status"; "server_name"; "environment_id"; "timed_out" ]

  let remote_control_ready_output_fields = [ "daemon"; "remote_control" ]
  let remote_control_modes = [ "Enabled"; "Disabled" ]

  let remote_control_statuses =
    [ ("Enabled", "enabled"); ("Disabled", "disabled");
      ("AlreadyEnabled", "alreadyEnabled");
      ("AlreadyDisabled", "alreadyDisabled") ]

  (* RemoteControlOutput: backend and app_server_version skip
     when None; cli_version is a plain string here. *)
  let remote_control_output_fields =
    [ "status"; "backend"; "remoteControlEnabled"; "socketPath";
      "cliVersion"; "appServerVersion" ]

  let remote_control_output_skips_none = [ "backend"; "appServerVersion" ]

  (* Restart machinery enums (unix/windows only). *)
  let restart_if_running_outcomes =
    [ "Busy"; "NotRunning"; "NotReady"; "AlreadyCurrent"; "Restarted" ]

  let restart_modes = [ "IfVersionChanged"; "IfBinaryOrVersionChanged"; "Always" ]
  let restart_decisions = [ "NotReady"; "AlreadyCurrent"; "Restart" ]

  (* Caller decides diagnostic routing and version-metadata
     eagerness: LifecycleCommand prints, the other two trace. *)
  let callers = [ "LifecycleCommand"; "FeatureAwareCommand"; "TuiAutoStart" ]

  let diagnostic_route caller =
    if caller = "LifecycleCommand" then `Eprintln else `Tracing_info

  (* Daemon struct fields, declaration order. *)
  let daemon_fields =
    [ "caller"; "socket_path"; "pid_file"; "update_pid_file";
      "operation_lock_file"; "settings_file"; "managed_codex_bin" ]
end

(* ---------------------------------------------------------------- *)
(* Lifecycle_operations: entry points and Daemon construction.        *)
(* ---------------------------------------------------------------- *)

module Lifecycle_operations = struct
  (* Platform gate wording; unix/windows pass unconditionally. *)
  let unsupported_platform_message =
    "codex app-server daemon lifecycle is only supported on Unix \
     and Windows platforms"

  let platform_ok ~unix ~windows = unix || windows

  (* Public entry points and their preflight order.  Windows
     elevation is checked after the platform gate; run checks it
     only for Start/Restart, bootstrap/ensure-ready/set-remote/
     pid-update-loop/update always, enable-on-socket and pairing
     never.  Daemon-touching bodies are boxed off the caller
     async stack. *)
  let entry_points =
    [ ("run", "platform, windows elevation for start/restart, boxed");
      ("bootstrap", "platform, windows elevation, boxed");
      ("ensure_remote_control_ready", "platform, windows elevation, boxed");
      ("enable_remote_control_on_socket", "platform only, direct client call");
      ("start_remote_control_pairing", "platform, daemon from environment");
      ("set_remote_control", "platform, windows elevation, boxed");
      ("run_pid_update_loop", "platform, windows elevation, update loop");
      ("maintain_stderr_log", "no gate, stderr log beside pid file");
      ("ensure_updates_allowed", "no gate, policy check only");
      ("update", "platform, elevation, policy, manual update request") ]

  let windows_elevation_gate ~entry ~command =
    match entry with
    | "run" -> command = "Start" || command = "Restart"
    | "bootstrap" | "ensure_remote_control_ready" | "set_remote_control"
    | "run_pid_update_loop" | "update" -> true
    | _ -> false

  (* probe_app_server_version is a passive socket probe returning
     only the version string; it takes no lock and starts
     nothing. *)
  let probe_version_rule = "client::probe(socket).app_server_version"

  (* maintain_stderr_log derives the log path from the pid file
     by replacing its extension with stderr.log. *)
  let stderr_log_extension = "stderr.log"

  let replace_extension path extension =
    let rec last_dot i =
      if i < 0 then None
      else if path.[i] = '.' then Some i
      else if path.[i] = '/' then None
      else last_dot (i - 1)
    in
    match last_dot (String.length path - 1) with
    | Some i -> String.sub path 0 i ^ "." ^ extension
    | None -> path ^ "." ^ extension

  (* from_environment: CODEX_HOME resolution context, control
     socket path, state dir join, managed bin; the pid-file
     namespace is legacy exactly when the managed bin lives
     under packages/standalone, so old CLIs do not mistake a
     daemon-owned installation for their backend. *)
  let codex_home_context = "failed to resolve CODEX_HOME"
  let standalone_prefix = "packages/standalone"

  let pid_namespace ~managed_bin ~codex_home =
    if starts_with (join_path codex_home standalone_prefix) managed_bin
    then
      (Daemon_surface.legacy_pid_file_name,
       Daemon_surface.legacy_update_pid_file_name)
    else
      (Daemon_surface.daemon_pid_file_name,
       Daemon_surface.daemon_update_pid_file_name)

  let from_environment_plan =
    [ "find_codex_home or context wording";
      "app_server_control_socket_path(home)";
      "state_dir = home/app-server-daemon";
      "managed_codex_bin(home)";
      "pid namespace by packages/standalone prefix";
      "caller = LifecycleCommand" ]

  (* recovery_file walks settings_file's grandparent for the
     home; a settings path without one is this context error.
     current_installation uses the same walk and must be called
     only after the operation lock: an explicit update may have
     migrated the package and pid namespace while waiting. *)
  let no_codex_home_context = "daemon settings path has no Codex home"

  let home_of_settings settings_file =
    match H.dirname settings_file with
    | Some state_dir -> H.dirname state_dir
    | None -> None

  let current_installation_plan =
    [ "current_managed_codex_bin (recomputed, may have moved)";
      "home from settings grandparent or context wording";
      "pid namespace re-derived from the new bin";
      "pid files renamed in place, other fields cloned" ]

  (* run dispatch: Version short-circuits BEFORE the operation
     lock and never re-selects the installation; every other
     command locks, re-selects, then dispatches.  Start errors
     unwrap StartError to its inner error; Stop discards pending
     thread recovery after stopping and only warns on failure,
     still returning the stop output. *)
  let run_plan command =
    if command = "Version" then [ "version() without lock" ]
    else
      [ "acquire_operation_lock"; "current_installation";
        (match command with
         | "Start" -> "start(overrides), map_err to inner error"
         | "Restart" -> "restart(overrides)"
         | _ -> "stop(), then discard pending recovery, warn only") ]

  let stop_recovery_warn_prefix =
    "warning: failed to clear saved threads after daemon stop: "

  (* output(): managed version is skipped only for a TUI
     auto-start that found the daemon already running (the TUI
     uses the connected server version; do not launch the
     installed binary for unused metadata on warm starts).
     cli_version is always Some(package version). *)
  let output_managed_version ~caller ~status =
    not (caller = "TuiAutoStart" && status = "AlreadyRunning")

  (* remote_control_output always carries the package cli
     version as a plain string. *)
  let remote_control_output_rule = "cli_version = package version, not optional"
end

(* ---------------------------------------------------------------- *)
(* Start_restart: start, restart, stop, version, readiness.           *)
(* ---------------------------------------------------------------- *)

module Start_restart = struct
  (* StartError stage labels used by start, in encounter order. *)
  let start_stages =
    [ "load_settings"; "check_running"; "install"; "save_settings";
      "backend_start" ]

  (* start three-way branch:
     1. socket probe succeeds -> AlreadyRunning, backend from
        running_backend, pid None, probe info kept;
     2. probe fails but a backend instance is starting/running
        -> AlreadyRunning with Pid backend, wait_until_ready;
     3. neither -> fresh start (below), Started with the new
        pid, wait_until_ready.
     A probe failure alone never proves absence. *)
  let start_branch ~probe_ok ~backend_instance_present =
    if probe_ok then `Already_running_probed
    else if backend_instance_present then `Already_running_waiting
    else `Fresh_start

  (* Fresh start order: discard stale recovery (warn via
     diagnostic routing), prepare install, recompute and verify
     the managed bin, persist feature overrides only when they
     differ (only a fresh launch may replace them; user config
     and a running daemon are untouched), start the backend,
     wait for readiness. *)
  let fresh_start_plan =
    [ "discard_pending recovery, diagnostic warn";
      "prepare_install::prepare(settings) [install]";
      "managed bin recomputed and verified [install]";
      "save settings only if feature_overrides differ [save_settings]";
      "start_managed_backend [backend_start]";
      "wait_until_ready" ]

  let stale_recovery_warn_prefix =
    "warning: failed to clear stale daemon recovery before start: "

  (* After any branch, a present backend triggers
     ensure_managed_updater; its failure is a diagnostic warning,
     never a start failure.  No backend, no updater attempt. *)
  let updater_after_start ~backend_present ~updater_ok =
    if not backend_present then `Skipped
    else if updater_ok then `Ensured
    else `Warned

  let updater_warn_prefix =
    "warning: failed to ensure managed updater after app-server start: "

  (* restart_with_settings guards: a probeable server with no
     managed backend is the unmanaged error, checked before
     prepare.  Then prepare, recompute bin, stop the updater
     when auto-update is disabled, verify bin, discard recovery
     and stop the old backend with grace, persist settings only
     AFTER the old process stopped (a failed drain must not make
     an unapplied change look current) and only when they differ
     from a fresh load, start, wait, ensure updater (warn only),
     report Restarted/Pid. *)
  let unmanaged_message =
    "app server is running but is not managed by codex app-server daemon"

  let restart_plan =
    [ "probe ok and no managed backend -> unmanaged error";
      "prepare_install::prepare";
      "managed bin recomputed";
      "auto-update disabled -> stop updater backend";
      "ensure managed bin";
      "discard recovery (warn), stop backend with grace";
      "save settings after stop, only if changed";
      "start backend, wait_until_ready";
      "ensure updater, warn only";
      "output Restarted/Pid" ]

  let restart_recovery_warn_prefix =
    "warning: failed to clear stale daemon recovery before restart: "

  let restart_updater_warn_prefix =
    "warning: failed to ensure managed updater after app-server restart: "

  (* stop: settings load for stop never fails (defaults with a
     salvaged grace); a running backend stops with grace and
     reports Stopped/Pid with no pid/version; else a probeable
     socket is the unmanaged error; else NotRunning with no
     backend. *)
  let stop_branch ~backend_present ~probe_ok =
    if backend_present then `Stopped
    else if probe_ok then `Unmanaged_error
    else `Not_running

  (* version: settings load, probe (failure propagates), output
     Running with the managed backend kind if any and the probed
     app-server version; pid always None. *)
  let version_plan =
    [ "load_settings"; "probe or propagate";
      "output Running, backend kind, pid None, probed version" ]

  (* wait_until_ready: process-exit watch is armed before the
     first probe; deadline is start timeout from entry.  Each
     failed probe before the deadline races exit vs the 50ms
     poll sleep; exit wins into EarlyChildExit, deadline expiry
     into ReadinessTimeout.  Context always names the socket,
     appends daemon path/version (unknown when unreadable) and
     the stderr tail classification. *)
  let readiness_context_prefix = "app server did not become ready on "

  let readiness_outcome ~probe_ok ~before_deadline ~child_exited =
    if probe_ok then `Ready
    else if before_deadline && child_exited then `Early_child_exit
    else if before_deadline then `Poll_again
    else `Readiness_timeout

  let daemon_context ~path ~version =
    "\n\nDaemon used app-server:\n  path: " ^ path ^ "\n  version: "
    ^ (match version with Some v -> v | None -> "unknown")

  (* running_backend is the kind projection of
     running_backend_instance; the instance exists only when the
     pid backend reports starting-or-running. *)
  let running_backend_rule = "pid backend is_starting_or_running -> Some(Pid)"
end

(* ---------------------------------------------------------------- *)
(* Restart_if_running: updater-driven conditional restart.            *)
(* ---------------------------------------------------------------- *)

module Restart_if_running = struct
  (* Entry takes the operation lock NON-blockingly: a held lock
     is Busy, not a wait.  Settings load after the lock. *)
  let entry_plan =
    [ "open operation lock file";
      "try_lock or return Busy";
      "load_settings" ]

  (* Selection freshness is checked twice (before the decision
     and again after the outcome, before pruning): the release
     must still be the stable standalone selection and the
     resolved current bin must still equal the caller's bin, or
     the outcome collapses to AlreadyCurrent -- including
     overriding a completed restart's report. *)
  let selection_fresh ~stable_standalone ~resolved_matches =
    stable_standalone && resolved_matches

  (* Managed version is probed only when the running server
     answered the probe; no probe, no version lookup. *)
  let managed_version_lookup ~probe_ok = probe_ok

  (* IfBinaryOrVersionChanged resolves before restart_decision:
     identical executable identity downgrades to
     IfVersionChanged, any difference (including a missing
     running identity) upgrades to Always. *)
  let resolve_mode ~mode ~identity_equal =
    if mode <> "IfBinaryOrVersionChanged" then mode
    else if identity_equal then "IfVersionChanged"
    else "Always"

  (* restart_decision: the binary mode is unreachable here;
     IfVersionChanged with no probe info is NotReady; equal
     versions are AlreadyCurrent; everything else restarts --
     including IfVersionChanged with probe info but no managed
     version, and Always regardless of versions. *)
  let restart_decision ~mode ~probe_version ~managed_version =
    match (mode, probe_version, managed_version) with
    | "IfBinaryOrVersionChanged", _, _ -> `Unreachable
    | "IfVersionChanged", None, _ -> `Not_ready
    | "IfVersionChanged", Some running, Some managed
      when running = managed -> `Already_current
    | _ -> `Restart

  (* Restart arm order: windows detached-launch check, discard
     recovery (stderr writer, warn), diagnostics event with the
     grace seconds, then shutdown / replacement_launch /
     readiness each timed as a diagnostics result; any failure
     propagates and later stages never run. *)
  let restart_arm_plan =
    [ "windows ensure_detached_launch";
      "discard_pending recovery, stderr warn";
      "diagnostics event restart_requested {shutdownGraceSeconds}";
      "diagnostics result shutdown: stop_with_grace";
      "diagnostics result replacement_launch: start with caller bin";
      "diagnostics result readiness: wait_until_ready";
      "outcome Restarted" ]

  let update_recovery_warn_prefix =
    "warning: failed to clear stale daemon recovery before update: "

  (* No backend but a probeable socket is the unmanaged error;
     neither is NotRunning with its diagnostics event; NotReady
     also emits daemon_not_ready before returning. *)
  let absent_branch ~backend_present ~probe_ok =
    if backend_present then `Decide
    else if probe_ok then `Unmanaged_error
    else `Not_running

  let diagnostic_events =
    [ "daemon_not_ready"; "restart_requested"; "daemon_not_running" ]

  (* Pruning gate, all conjuncts required and failures silent:
     package root ends with app-server-daemon, install lock
     acquired, current bin still resolves to the caller bin;
     a prune error is a debug log, never the outcome.  Busy,
     not-ready and superseded exits all precede cleanup. *)
  let pruning_allowed ~root_is_daemon_dir ~install_lock_ok
      ~resolved_matches =
    root_is_daemon_dir && install_lock_ok && resolved_matches

  let pruning_failure_rule = "debug log skipped daemon release pruning"
end

(* ---------------------------------------------------------------- *)
(* Bootstrap_remote_control: bootstrap and remote-control set.        *)
(* ---------------------------------------------------------------- *)

module Bootstrap_remote_control = struct
  (* bootstrap locks, re-selects, then bootstrap_locked;
     ensure_remote_control_started does the same and branches on
     is_bootstrapped: bootstrapped daemons get remote control
     enabled in place and a plain start with EMPTY overrides
     (Start output), others get a full bootstrap with remote
     control on (Bootstrap output). *)
  let ensure_started_branch ~bootstrapped =
    if bootstrapped then `Enable_then_start_empty_overrides
    else `Bootstrap_with_remote_control

  (* ensure_remote_control_ready enables remote control on the
     socket only after the daemon start/bootstrap completes, so
     a start failure never touches the socket. *)
  let ensure_ready_plan =
    [ "ensure_remote_control_started";
      "enable_remote_control(socket)";
      "pair daemon output with ready status" ]

  (* set_remote_control locks and re-selects; the locked body
     loads previous settings, clones them, and finds the
     backend under the PREVIOUS settings.  No backend plus a
     probeable socket is the unmanaged error. *)
  let set_plan_prefix =
    [ "load previous settings"; "clone settings";
      "backend under previous settings";
      "no backend and probe ok -> unmanaged error" ]

  (* Already-in-mode: wait for readiness only when a backend
     exists, then still call enable/disable on the socket (the
     running server may not have applied it), and report the
     Already* status with backend kind from presence.  No
     backend: no wait, no socket call, version None. *)
  let already_mode_plan ~backend_present ~mode =
    if backend_present then
      [ "wait_until_ready";
        (if mode = "Enabled" then "enable_remote_control(socket)"
         else "disable_remote_control(socket)");
        "Already status, Pid backend, probed version" ]
    else [ "Already status, no backend, version None" ]

  (* Mode change: verify the managed bin BEFORE saving when a
     backend exists, save settings before stopping anything
     (settings saved before backend stop), then discard
     recovery (warn), stop with the NEW settings grace, start,
     wait, ensure updater (warn only).  Without a backend the
     save is the whole operation and the version is None; the
     reported backend kind follows version presence. *)
  let change_plan ~backend_present =
    (if backend_present then [ "ensure_managed_codex_bin" ] else [])
    @ [ "settings.remote_control_enabled = mode"; "save settings" ]
    @ if backend_present then
        [ "discard recovery, warn"; "stop_with_grace(new grace)";
          "start_managed_backend"; "wait_until_ready";
          "ensure updater, warn only"; "status, Pid, probed version" ]
      else [ "status, no backend, version None" ]

  let remote_restart_recovery_warn_prefix =
    "warning: failed to clear stale recovery before remote-control restart: "

  let remote_updater_warn_prefix =
    "warning: failed to ensure managed updater after remote-control change: "

  (* Status mapping helpers are total over the two modes. *)
  let status_of_mode mode =
    if mode = "Enabled" then "Enabled" else "Disabled"

  let already_status_of_mode mode =
    if mode = "Enabled" then "AlreadyEnabled" else "AlreadyDisabled"

  (* bootstrap_locked order: load settings and stamp the
     requested remote-control flag onto them in memory, unmanaged
     guard, prepare install, recompute+verify bin, SAVE settings,
     stop the updater backend unconditionally, remove a stale
     manual-update socket/symlink (unix only, rendezvous entry
     only), discard recovery and stop a running backend, start
     the pid backend directly, wait ready, ensure updater
     (propagating here, unlike start/restart), then the
     manual-socket readiness wait below. *)
  let bootstrap_plan =
    [ "load settings, stamp remote_control_enabled";
      "probe ok and no managed backend -> unmanaged error";
      "prepare_install::prepare";
      "managed bin recomputed and verified";
      "save settings";
      "stop updater backend unconditionally";
      "unix: remove stale manual socket/symlink";
      "discard recovery (warn), stop backend with grace";
      "pid backend start directly";
      "wait_until_ready";
      "ensure_managed_updater, error propagates";
      "manual update socket readiness wait";
      "BootstrapOutput with package cli version" ]

  let bootstrap_recovery_warn_prefix =
    "warning: failed to clear stale daemon recovery before bootstrap: "

  (* Manual-socket wait (unix, auto-update on, bin supports the
     update command): poll every 50ms for up to 30s WITHOUT
     connecting (an empty probe can consume a one-shot updater's
     restore authority); ready is updater running AND socket
     file present; updater exit or deadline errors with the
     reason word and the updater stderr tail. *)
  let manual_socket_wait_secs = 30

  let manual_socket_decision ~updater_running ~socket_present
      ~deadline_reached =
    if updater_running && socket_present then `Ready
    else if not updater_running then `Error_exited
    else if deadline_reached then `Error_timed_out
    else `Poll

  let manual_socket_error ~reason ~path =
    "daemon updater " ^ reason ^ " before becoming ready on " ^ path

  (* The manual update socket path is the update pid file with
     its extension replaced by sock. *)
  let manual_socket_extension = "sock"
end

(* ---------------------------------------------------------------- *)
(* Updater_eligibility: ensure_managed_updater and friends.           *)
(* ---------------------------------------------------------------- *)

module Updater_eligibility = struct
  (* ensure_managed_updater returns whether an updater is (now)
     running.  Gate order:
     1. auto-update off or policy disallows -> stop, false.  A
        policy READ error propagates, leaving the worker alive
        (its scheduled check retries policy before installing).
     2. not a stable standalone release -> stop only when no
        latest-selection marker (an installer may be mid-
        publish), false.
     3. bin resolution failure -> same marker rule, false.
     4. bin lacks update-loop support, or stability/selection
        changed during checks -> same marker rule, false.
     5. start the updater backend on the resolved bin, true. *)
  let updater_decision ~auto_update_enabled ~policy_allowed
      ~stable_release ~has_marker ~resolved_ok ~supports_loop
      ~selection_still_matches =
    if (not auto_update_enabled) || not policy_allowed then
      `Stop_false
    else if not stable_release then
      if has_marker then `Keep_false else `Stop_false
    else if not resolved_ok then
      if has_marker then `Keep_false else `Stop_false
    else if
      (not supports_loop) || not selection_still_matches
    then if has_marker then `Keep_false else `Stop_false
    else `Start_true

  (* The latest-selection marker is auto-update-version inside
     the package root; existence as a file is the whole test. *)
  let latest_marker_name = "auto-update-version"

  (* is_bootstrapped: when any updater precondition fails
     (auto-update off, policy error-or-disallow folded to
     false, unstable release, no loop support) bootstrapped
     means merely a running backend; otherwise it means the
     updater itself is starting-or-running.  Note the policy
     error fold here differs from ensure_managed_updater. *)
  let bootstrapped_basis ~auto_update_enabled ~policy_allowed
      ~stable_release ~supports_loop =
    if
      auto_update_enabled && policy_allowed && stable_release
      && supports_loop
    then `Updater_running
    else `Backend_running

  (* ensure_managed_codex_bin: file presence plus the windows
     detached-launch check; absence is the repair wording naming
     the expected path. *)
  let missing_bin_message path =
    "daemon executable not found at " ^ path
    ^ "; run `codex app-server daemon update --from-cli` from a \
       complete CLI package to repair and pin the daemon"

  (* managed version best-effort: unix/windows probe the bin and
     fold errors to None; other platforms always None. *)
  let version_best_effort ~unix_or_windows ~probe =
    if unix_or_windows then probe else None

  (* backend_paths carries bin, both pid files, the settings
     remote-control flag and a clone of feature overrides; the
     with-bin variant swaps only the bin. *)
  let backend_paths_fields =
    [ "codex_bin"; "pid_file"; "update_pid_file";
      "remote_control_enabled"; "feature_overrides" ]

  (* load_settings is DaemonSettings::load on the settings file;
     stop uses the separate never-failing loader. *)
  let load_settings_rule = "DaemonSettings::load(settings_file)"
end

(* ---------------------------------------------------------------- *)
(* Operation_lock: acquire, open, try_lock.                           *)
(* ---------------------------------------------------------------- *)

module Operation_lock = struct
  (* acquire polls try_lock every 50ms until the 375s deadline;
     expiry names the lock file.  The returned file handle IS
     the lock (dropping releases it). *)
  let acquire_plan =
    [ "open_operation_lock_file";
      "try_lock loop, sleep 50ms";
      "deadline -> timed out wording with lock path" ]

  let lock_timeout_message path =
    "timed out waiting for daemon operation lock " ^ path

  (* open: parent state dir is prepared as a private socket
     directory (unix first creates the home parent), then the
     lock file opens create+write WITHOUT truncation; both
     failures carry path contexts. *)
  let open_plan =
    [ "unix: create home parent dirs";
      "prepare_private_socket_directory(state dir)";
      "open create, truncate false, write" ]

  let create_dir_context path =
    "failed to create daemon state directory " ^ path

  let open_context path = "failed to open daemon operation lock " ^ path

  (* try_lock unix: flock LOCK_EX|LOCK_NB; success true,
     EWOULDBLOCK false (not an error), anything else propagates
     with this context.  Windows has its own backend lock;
     other platforms report true unconditionally. *)
  let try_lock_outcome ~platform ~flock_result ~would_block =
    match platform with
    | "unix" ->
        if flock_result = 0 then `Locked
        else if would_block then `Busy
        else `Error "failed to lock daemon operation"
    | "windows" -> `Backend_lock
    | _ -> `Locked
end

(* ---------------------------------------------------------------- *)
(* Probe_client: control-socket probe and initialize.                 *)
(* ---------------------------------------------------------------- *)

module Probe_client = struct
  let response_timeout_secs = 2
  let client_name = "codex_app_server_daemon"
  let client_title = "Codex App Server Daemon"
  let initialize_request_id = 1
  let connect_url = "ws://localhost/"
  let shutdown_url = "ws://localhost/daemon/shutdown"

  (* probe wraps the whole inner exchange in the 2s timeout;
     expiry context names the socket, inner errors pass through
     the same context layer. *)
  let probe_timeout_context path =
    "timed out probing app-server control socket " ^ path

  (* probe_inner: connect, initialize without experimental api,
     send initialized notification (params None), close ignoring
     close errors, parse the version from the user agent. *)
  let probe_plan =
    [ "connect ws://localhost/ over unix socket";
      "initialize experimental_api false";
      "send initialized notification, params none";
      "close, ignore error";
      "parse version from user_agent" ]

  let initialized_method = "initialized"

  let send_initialized_context = "failed to send initialized notification"

  (* connect errors distinguish transport connect from the
     websocket upgrade, both naming the socket path. *)
  let connect_context path = "failed to connect to " ^ path
  let upgrade_context path = "failed to upgrade " ^ path

  (* Windows shutdown request: pid as a text frame on the
     shutdown URL, ack must be the same pid text; a closed
     socket and a mismatched ack are distinct errors; the whole
     exchange shares the 2s timeout. *)
  let shutdown_closed_message = "shutdown socket closed without acknowledgment"

  let shutdown_mismatch_message pid =
    "shutdown acknowledgment did not match the managed process " ^ pid

  let shutdown_timeout_context =
    "timed out waiting for managed app-server shutdown acknowledgment"

  let shutdown_ack_ok ~pid ~reply = reply = pid

  (* initialize request shape: id 1, method initialize, params
     with client_info (daemon name, title, package version) and
     capabilities Some(experimental only, rest default) or None;
     trace None. *)
  let initialize_capabilities ~experimental_api =
    if experimental_api then `Some_experimental_only else `None

  (* Response wait: each read gets its own 2s timeout; only a
     Response with id 1 breaks the loop -- notifications and
     other ids are skipped indefinitely within per-read bounds.
     The result then parses as InitializeResponse. *)
  let initialize_wait_decision ~is_response ~id_matches =
    if is_response && id_matches then `Accept else `Keep_reading

  let initialize_timeout_context = "timed out waiting for initialize response"
  let initialize_parse_context = "failed to parse initialize response"
  let send_initialize_context = "failed to send initialize request"

  (* read_message skips non-text frames, parses text as
     JSONRPCMessage; stream end is the closed wording. *)
  let closed_message = "app-server closed the control socket"
  let parse_message_context = "failed to parse app-server JSON-RPC message"

  let read_frame_decision ~is_text ~stream_ended =
    if stream_ended then `Closed_error
    else if is_text then `Parse
    else `Skip_frame

  (* Version parse: split at the FIRST slash, take the first
     whitespace-separated token of the remainder; missing slash
     and missing/empty token are distinct wordings. *)
  let version_separator_message =
    "app-server user-agent omitted version separator"

  let version_missing_message = "app-server user-agent omitted version"

  let parse_version user_agent =
    match H.find_sub user_agent "/" with
    | None -> Error version_separator_message
    | Some i ->
        let rest =
          String.sub user_agent (i + 1)
            (String.length user_agent - i - 1)
        in
        let token =
          let rec stop j =
            if j >= String.length rest then j
            else
              match rest.[j] with
              | ' ' | '\t' | '\n' | '\r' -> j
              | _ -> stop (j + 1)
          in
          String.sub rest 0 (stop 0)
        in
        if token = "" then Error version_missing_message else Ok token
end

(* ---------------------------------------------------------------- *)
(* Daemon_settings: stored shape, load/save, telemetry tags.          *)
(* ---------------------------------------------------------------- *)

module Daemon_settings = struct
  let default_update_interval_minutes = 60
  let default_shutdown_grace_seconds = 60
  let max_shutdown_grace_seconds = 300

  (* In-memory settings fields and defaults: remote control off,
     no overrides, auto-update on, hourly checks, 60s grace. *)
  let fields =
    [ "remote_control_enabled"; "feature_overrides";
      "auto_update_enabled"; "update_interval_minutes";
      "shutdown_grace_seconds" ]

  let defaults =
    [ ("remote_control_enabled", "false"); ("feature_overrides", "{}");
      ("auto_update_enabled", "true");
      ("update_interval_minutes", "60");
      ("shutdown_grace_seconds", "60") ]

  (* Stored JSON is camelCase with every field defaulted:
     remoteControlEnabled, featureOverrides,
     shutdownGraceSeconds (60), updater{autoUpdateEnabled (true),
     updateIntervalMinutes (60)}.  Unknown stored keys survive a
     save (below) but are ignored on load. *)
  let stored_fields =
    [ "remoteControlEnabled"; "featureOverrides"; "shutdownGraceSeconds";
      "updater" ]

  let updater_stored_fields = [ "autoUpdateEnabled"; "updateIntervalMinutes" ]

  (* Validation: grace above the cap and a zero update interval
     are the only value errors; both wordings are exact, and
     grace is validated even by the updater-only loader. *)
  let grace_error =
    "shutdown grace must be between 0 and 300 seconds"

  let interval_error = "update interval must be positive"

  let validate ~grace_seconds ~interval_minutes =
    if grace_seconds > max_shutdown_grace_seconds then Error grace_error
    else if interval_minutes <= 0 then Error interval_error
    else Ok ()

  (* Load order differs by entry: DaemonSettings::load validates
     the updater before the grace; UpdaterSettings::load
     validates grace before the updater.  Both read the same
     stored snapshot. *)
  let load_validation_order entry =
    if entry = "updater" then [ "grace"; "updater" ]
    else [ "updater"; "grace" ]

  (* update_interval multiplies the caller-supplied minute unit,
     so tests can shrink time without touching settings. *)
  let update_interval_secs ~minute_secs ~interval_minutes =
    minute_secs * interval_minutes

  (* load_for_stop never fails: unreadable or partially edited
     settings fall back to defaults, salvaging only a present
     in-cap shutdownGraceSeconds; an over-cap value also falls
     back to 60 rather than clamping to 300. *)
  let stop_grace ~stored =
    match stored with
    | Some seconds when seconds <= max_shutdown_grace_seconds -> seconds
    | _ -> default_shutdown_grace_seconds

  (* save merges into the existing JSON object: it rewrites
     remoteControlEnabled, inserts featureOverrides or REMOVES
     the key when empty, and leaves updater/grace/unknown keys
     exactly as stored.  Pretty JSON goes to the .tmp sibling
     then renames over the settings file; the parent directory
     is created first. *)
  let save_plan =
    [ "create parent dirs";
      "read existing object (missing -> empty)";
      "insert remoteControlEnabled";
      "featureOverrides inserted, or key removed when empty";
      "pretty serialize";
      "write settings.tmp sibling";
      "rename over settings file" ]

  let save_contexts =
    [ "failed to create daemon settings directory ";
      "failed to serialize settings";
      "failed to write daemon settings ";
      "failed to replace daemon settings " ]

  let temporary_extension = "tmp"

  (* read_settings: NotFound is the default value, other read
     errors and parse errors carry path contexts. *)
  let read_outcome ~not_found ~read_ok ~parse_ok =
    if not_found then `Default
    else if not read_ok then `Read_error
    else if not parse_ok then `Parse_error
    else `Value

  let read_context path = "failed to read settings " ^ path
  let parse_context path = "failed to parse settings " ^ path

  (* telemetry_tags validates the same snapshot it inspects and
     reports presence, never values: auto_update enabled/
     disabled plus configured/default for the three settings,
     where presence means the key exists in the raw object
     (updater subkeys checked inside the updater object). *)
  let telemetry_tag_keys =
    [ "auto_update"; "auto_update_setting"; "update_interval_setting";
      "shutdown_grace_setting" ]

  let presence configured = if configured then "configured" else "default"

  let telemetry_tags ~auto_update_enabled ~auto_update_present
      ~interval_present ~grace_present =
    [ ("auto_update", if auto_update_enabled then "enabled" else "disabled");
      ("auto_update_setting", presence auto_update_present);
      ("update_interval_setting", presence interval_present);
      ("shutdown_grace_setting", presence grace_present) ]
end

(* ---------------------------------------------------------------- *)
(* Feature_launch: feature-aware start/restart.                       *)
(* ---------------------------------------------------------------- *)

module Feature_launch = struct
  (* start_with_features reports to tracing (FeatureAwareCommand)
     so a live TUI keeps rendering; the classified variant is
     TuiAutoStart and keeps the StartError for the startup
     counter.  Both merge caller features OVER saved overrides
     and start; a running daemon is left unchanged by start
     itself, so callers must check its configuration first. *)
  let start_variants =
    [ ("start_with_features", "FeatureAwareCommand, inner error");
      ("start_with_features_classified", "TuiAutoStart, StartError kept") ]

  (* Stage labels for the saved-features start path. *)
  let start_stages =
    [ "preflight"; "environment"; "operation_lock";
      "select_installation"; "load_settings" ]

  let merge_overrides saved caller =
    List.fold_left
      (fun acc (name, value) -> (name, value) :: List.remove_assoc name acc)
      saved caller

  (* restart (lifecycle command): explicit requests replace
     saved aliases as well as canonical keys -- a saved override
     is dropped when its canonical feature key is in the caller
     map (unknown names canonicalize to themselves), then the
     caller map extends over the survivors. *)
  let restart_merge ~canonical_of saved caller =
    let survivors =
      List.filter
        (fun (name, _) ->
          not (List.mem_assoc (canonical_of name) caller))
        saved
    in
    merge_overrides survivors caller

  (* restart_with_features requires a running managed daemon
     (consent for interrupted work is the caller's job); when
     the merged overrides equal the previous ones it degrades
     to a plain start with the previous overrides instead of
     restarting. *)
  let no_running_message =
    "no running managed daemon; rerun the command to check the current server"

  let restart_with_features_decision ~backend_present ~changed =
    if not backend_present then `Error_no_running
    else if changed then `Restart_with_settings
    else `Start_previous
end

(* ---------------------------------------------------------------- *)
(* Update_policy_recovery: policy gate, recovery, backend shapes.      *)
(* ---------------------------------------------------------------- *)

module Update_policy_recovery = struct
  (* Policy is independent of daemon preferences: managed
     requirements are refreshed, then loaded for the home; the
     daemon_updates feature requirement defaults to allowed when
     absent.  Load failure context is fixed. *)
  let policy_load_context = "failed to load managed daemon update policy"
  let policy_feature_key = "daemon_updates"

  let updates_allowed ~requirement =
    match requirement with Some allowed -> allowed | None -> true

  let policy_plan =
    [ "home from settings grandparent or context wording";
      "refresh_managed_preferences(default overrides)";
      "load_managed_requirements_state(local fs, home)";
      "feature requirement or default true" ]

  let updates_disabled_message =
    "Daemon updates are disabled by managed policy \
     (features.daemon_updates = false)."

  (* ensure_allowed is the anyhow-ensure form of allowed; the
     public update() runs it before requesting a manual update,
     and ensure_managed_updater folds it into its gate. *)
  let ensure_allowed allowed =
    if allowed then Ok () else Error updates_disabled_message

  (* discard_pending removes the recovery file; NotFound is
     success, other errors carry the context.  Callers warn and
     continue, so a stale snapshot never blocks a replacement. *)
  let discard_outcome ~removed ~not_found =
    if removed || not_found then `Ok else `Context_error

  let discard_context = "failed to clear daemon recovery file"

  (* BackendKind has exactly one variant, Pid, serialized
     camelCase as pid. *)
  let backend_kinds = [ ("Pid", "pid") ]

  (* pid_backend wires codex_bin/pid_file/remote flag and then
     assigns feature overrides; the update-loop backend uses
     the update pid file with no restore release and carries no
     remote flag or overrides. *)
  let pid_backend_plan =
    [ "PidBackend::new(codex_bin, pid_file, remote_control_enabled)";
      "feature_overrides assigned after construction" ]

  let update_loop_backend_plan =
    [ "PidBackend::new_update_loop(codex_bin, update_pid_file, None)" ]

  (* Stderr tail context: a present tail appends itself and
     yields its child-failure label; absence yields unknown
     silently; a read error appends the failure line and also
     yields unknown. *)
  let tail_outcome ~tail_present ~read_ok =
    if tail_present then `Append_and_label
    else if read_ok then `Unknown_silent
    else `Append_error_unknown

  let tail_read_error_prefix =
    "\n\nFailed to read managed app-server stderr log: "
end

(* ---------------------------------------------------------------- *)
(* Telemetry_diagnostics: bounded labels and local records.           *)
(* ---------------------------------------------------------------- *)

module Telemetry_diagnostics = struct
  let windows_detach_restricted = "windows_detach_restricted"
  let handoff_env = "CODEX_DAEMON_TELEMETRY_HANDOFF"

  (* child_failure scans stderr lines in REVERSE: the last
     Error: line classifies, but a crash line anywhere after it
     (in reverse order, before it) wins first.  Only fixed
     labels leave the launcher. *)
  let child_failure_labels =
    [ "socket_already_exists"; "socket_setup"; "sqlite";
      "configuration"; "already_exists"; "crash"; "unknown" ]

  let socket_exists_prefixes =
    [ "app-server control socket path exists and is not a socket: ";
      "app-server control socket is already in use at " ]

  let socket_setup_prefixes =
    [ "app-server socket directory "; "socket parent must be ";
      "socket directory " ]

  let socket_setup_exact = [ "untrusted socket directory" ]
  let sqlite_prefix = "failed to initialize sqlite state runtime "

  let configuration_exact =
    [ "remote control is disabled by managed requirements";
      "windows.require_mxc = true requires MXC to be selected on \
       this Windows host";
      "authentication requirements do not permit any usable login method" ]

  let configuration_prefixes =
    [ "error parsing -c overrides: ";
      "error loading default config after config error: ";
      "error loading otel config: ";
      "exec-server protocol error: failed to read environment config `";
      "exec-server protocol error: failed to parse environment config `" ]

  (* Exec-server environment wordings need both ends pinned. *)
  let configuration_paired =
    [ ("exec-server protocol error: environment `",
       "` must set exactly one of url or program");
      ("exec-server protocol error: environment id `", "` is duplicated");
      ("exec-server protocol error: default environment `",
       "` is not configured") ]

  let classify_error_message message =
    let any_prefix prefixes =
      List.exists (fun prefix -> starts_with prefix message) prefixes
    in
    if any_prefix socket_exists_prefixes then "socket_already_exists"
    else if any_prefix socket_setup_prefixes
            || List.mem message socket_setup_exact
    then "socket_setup"
    else if starts_with sqlite_prefix message then "sqlite"
    else if List.mem message configuration_exact
            || any_prefix configuration_prefixes
            || List.exists
                 (fun (prefix, suffix) ->
                   starts_with prefix message && ends_with suffix message)
                 configuration_paired
    then "configuration"
    else if message = "File exists" then "already_exists"
    else "unknown"

  (* ConfigLoadError shape: <path>:<line>:<column>: <message>
     where the basename is config.toml or requirements.toml and
     both numbers parse; checked after the exact/prefix
     configuration wordings, before OS-error suffix parsing. *)
  let is_config_location message =
    match H.find_sub message ": " with
    | None -> false
    | Some i ->
        let location = String.sub message 0 i in
        let parts = String.split_on_char ':' location in
        (match List.rev parts with
         | column :: row :: rest ->
             let numeric s =
               s <> ""
               && String.for_all (fun c -> c >= '0' && c <= '9') s
             in
             let path = String.concat ":" (List.rev rest) in
             let base =
               match H.rfind_sub path "/" with
               | Some j ->
                   String.sub path (j + 1) (String.length path - j - 1)
               | None -> path
             in
             numeric row && numeric column
             && (base = "config.toml" || base = "requirements.toml")
         | _ -> false)

  (* OS-error suffix: " (os error N)" at the very end; AddrInUse
     means the socket collision label, AlreadyExists the
     generic one.  The caller supplies the kind mapping because
     raw codes are platform values. *)
  let os_error_suffix_kind message =
    if ends_with ")" message && contains_sub message " (os error " then
      `Has_suffix
    else `No_suffix

  let classify_with_os_kind ~message ~os_kind =
    let base = classify_error_message message in
    if base <> "unknown" then base
    else if is_config_location message then "configuration"
    else
      match os_kind with
      | Some "AddrInUse" -> "socket_already_exists"
      | Some "AlreadyExists" -> "already_exists"
      | _ -> "unknown"

  (* Crash lines: fatal runtime error prefix, or a main-thread
     panic line for either thread name. *)
  let is_crash_line line =
    starts_with "fatal runtime error: " line
    || ((starts_with "thread 'codex-main' " line
         || starts_with "thread 'main' " line)
        && contains_sub line " panicked at ")

  (* Full scan: reverse lines; an Error: line returns its
     classification immediately (even unknown), a crash line
     returns crash; exhausting the input is unknown. *)
  let child_failure ~os_kind_of lines =
    let rec go = function
      | [] -> "unknown"
      | line :: rest ->
          if starts_with "Error: " line then
            let message =
              String.sub line 7 (String.length line - 7)
            in
            classify_with_os_kind ~message
              ~os_kind:(os_kind_of message)
          else if is_crash_line line then "crash"
          else go rest
    in
    go (List.rev lines)

  (* StartError classification: windows detach restriction wins
     first; then the typed StartFailure arms; install stage is
     its own reason; everything else is other with its stage.
     A bare anyhow error converts with stage unknown. *)
  let classification ~detach_restricted ~failure ~stage =
    if detach_restricted then (windows_detach_restricted, "process_spawn")
    else
      match failure with
      | Some "Spawn" -> ("spawn", "process_spawn")
      | Some "EarlyChildExit" -> ("early_child_exit", stage)
      | Some "ReadinessTimeout" -> ("readiness_timeout", "readiness")
      | Some "Backend" -> ("other", stage)
      | _ -> if stage = "install" then ("install", stage) else ("other", stage)

  (* failure_tags: reason, stage, os_error_kind always; the
     child_failure tag only for EarlyChildExit.  The OS kind is
     the first io error in the chain, mapped through a fixed
     label table; unlisted kinds are other, absence is none.
     Diagnostic text and OS codes never leave. *)
  let os_kind_labels =
    [ ("PermissionDenied", "permission_denied");
      ("NotFound", "not_found"); ("AlreadyExists", "already_exists");
      ("WouldBlock", "would_block"); ("TimedOut", "timed_out");
      ("ConnectionRefused", "connection_refused");
      ("InvalidInput", "invalid_input"); ("InvalidData", "invalid_data");
      ("StorageFull", "storage_full");
      ("ReadOnlyFilesystem", "read_only_filesystem");
      ("ResourceBusy", "resource_busy") ]

  let os_kind_label kind =
    match kind with
    | None -> "none"
    | Some k -> (
        match List.assoc_opt k os_kind_labels with
        | Some label -> label
        | None -> "other")

  let failure_tags ~reason ~stage ~os_kind ~child_failure_label =
    [ ("failure_reason", reason); ("failure_stage", stage);
      ("os_error_kind", os_kind_label os_kind) ]
    @ (match child_failure_label with
       | Some label -> [ ("child_failure", label) ]
       | None -> [])

  (* StartFailure Display is the carried message for every arm;
     the stage/label fields exist only for classification. *)
  let start_failure_variants =
    [ "Spawn"; "EarlyChildExit"; "Backend"; "ReadinessTimeout" ]

  (* settings_tags falls back to all-unknown on any settings
     error; missing files mean defaults, not unknown. *)
  let unknown_settings_tags =
    List.map
      (fun key -> (key, "unknown"))
      Daemon_settings.telemetry_tag_keys

  (* Diagnostics records: timestampMs and processPid flatten
     beside either {event, details} or {stage, outcome,
     elapsedMs, failure}; outcome is lowercase; failure carries
     only the io kind Debug name and raw OS code, or other/null.
     Error messages and chains are never printed. *)
  let record_fields = [ "timestampMs"; "processPid" ]
  let event_payload_fields = [ "event"; "details" ]

  let result_payload_fields =
    [ "stage"; "outcome"; "elapsedMs"; "failure" ]

  let outcomes = [ ("Succeeded", "succeeded"); ("Failed", "failed") ]
  let failure_fields = [ "kind"; "os_code" ]

  (* emit routing: a set tracing dispatcher wins (warn on
     failure, info otherwise, daemon target); else a non-
     terminal stderr gets the JSON line through the bounded
     stderr writer; a live terminal with no subscriber gets
     nothing.  Serialization failure and write failure are both
     silent. *)
  let emit_route ~tracing_set ~failed ~stderr_is_terminal =
    if tracing_set then if failed then `Tracing_warn else `Tracing_info
    else if not stderr_is_terminal then `Stderr_writer_line
    else `Silent

  let diagnostics_target = "codex_app_server_daemon"
end

module Filename_scan = struct
  (* Standing item: no serial/index/vague filenames in
     occx/lib/appserver (roundNN, _rNN, tail, longtail, deep,
     misc, extra, partN, v2 and kin).  This file is named for
     its semantic class: daemon lifecycle + settings. *)
  let forbidden_fragments =
    [ "round"; "_r"; "tail"; "longtail"; "deep"; "misc"; "extra";
      "part"; "v2" ]

  let filename_ok name =
    not (List.exists (fun fragment -> contains_sub name fragment)
           forbidden_fragments)
end

module Differential_scan = struct
  let entries =
    [ "daemon surface shapes|app-server-daemon/src/lib.rs|codex_appserver_daemon_lifecycle_settings Daemon_surface|state-compare|camel case statuses skip none untagged start output";
      "daemon timing constants|app-server-daemon/src/lib.rs|codex_appserver_daemon_lifecycle_settings Daemon_surface|state-compare|fifty ms poll thirty ten timeout lock grace plus seventy five";
      "daemon entry preflight|app-server-daemon/src/lib.rs|codex_appserver_daemon_lifecycle_settings Lifecycle_operations|state-compare|platform elevation matrix boxed bodies";
      "daemon environment layout|app-server-daemon/src/lib.rs|codex_appserver_daemon_lifecycle_settings Lifecycle_operations|state-compare|standalone legacy pid namespace state dir joins";
      "daemon current installation|app-server-daemon/src/lib.rs|codex_appserver_daemon_lifecycle_settings Lifecycle_operations|state-compare|after lock bin and namespace recomputed";
      "daemon run dispatch|app-server-daemon/src/lib.rs|codex_appserver_daemon_lifecycle_settings Lifecycle_operations|state-compare|version lockless stop recovery warn only";
      "daemon output version skip|app-server-daemon/src/lib.rs|codex_appserver_daemon_lifecycle_settings Lifecycle_operations|state-compare|tui already running managed version omitted";
      "daemon start branches|app-server-daemon/src/lib.rs|codex_appserver_daemon_lifecycle_settings Start_restart|state-compare|probe backend fresh three way stage labels";
      "daemon fresh start order|app-server-daemon/src/lib.rs|codex_appserver_daemon_lifecycle_settings Start_restart|state-compare|recovery prepare overrides differ only backend wait";
      "daemon restart settings order|app-server-daemon/src/lib.rs|codex_appserver_daemon_lifecycle_settings Start_restart|state-compare|unmanaged guard save after stop updater warn";
      "daemon stop version branches|app-server-daemon/src/lib.rs|codex_appserver_daemon_lifecycle_settings Start_restart|state-compare|stopped unmanaged not running running probe";
      "daemon readiness loop|app-server-daemon/src/lib.rs|codex_appserver_daemon_lifecycle_settings Start_restart|state-compare|exit watch first early exit timeout context tail";
      "daemon restart if running lock|app-server-daemon/src/lib.rs|codex_appserver_daemon_lifecycle_settings Restart_if_running|state-compare|nonblocking busy selection checked twice";
      "daemon restart mode resolution|app-server-daemon/src/lib.rs|codex_appserver_daemon_lifecycle_settings Restart_if_running|state-compare|identity equal downgrades missing upgrades always";
      "daemon restart decision table|app-server-daemon/src/lib.rs|codex_appserver_daemon_lifecycle_settings Restart_if_running|state-compare|not ready equal current else restart unreachable binary";
      "daemon restart arm stages|app-server-daemon/src/lib.rs|codex_appserver_daemon_lifecycle_settings Restart_if_running|notification-order|shutdown replacement readiness diagnostics timed";
      "daemon pruning gate|app-server-daemon/src/lib.rs|codex_appserver_daemon_lifecycle_settings Restart_if_running|state-compare|root suffix install lock selection silent failure";
      "daemon bootstrap branch|app-server-daemon/src/lib.rs|codex_appserver_daemon_lifecycle_settings Bootstrap_remote_control|state-compare|bootstrapped enable empty start else bootstrap output";
      "daemon remote set already|app-server-daemon/src/lib.rs|codex_appserver_daemon_lifecycle_settings Bootstrap_remote_control|state-compare|wait and socket call only with backend already status";
      "daemon remote set change|app-server-daemon/src/lib.rs|codex_appserver_daemon_lifecycle_settings Bootstrap_remote_control|state-compare|bin verify save before stop new grace restart";
      "daemon bootstrap locked order|app-server-daemon/src/lib.rs|codex_appserver_daemon_lifecycle_settings Bootstrap_remote_control|state-compare|stamp guard prepare save updater stop socket stale";
      "daemon manual socket wait|app-server-daemon/src/lib.rs|codex_appserver_daemon_lifecycle_settings Bootstrap_remote_control|state-compare|thirty seconds no connect exited timed out reasons";
      "daemon updater eligibility|app-server-daemon/src/lib.rs|codex_appserver_daemon_lifecycle_settings Updater_eligibility|state-compare|policy error alive marker keeps updater gate order";
      "daemon bootstrapped basis|app-server-daemon/src/lib.rs|codex_appserver_daemon_lifecycle_settings Updater_eligibility|state-compare|precondition failure backend else updater running";
      "daemon missing bin wording|app-server-daemon/src/lib.rs|codex_appserver_daemon_lifecycle_settings Updater_eligibility|state-compare|repair pin daemon path named windows detach check";
      "daemon operation lock|app-server-daemon/src/lib.rs|codex_appserver_daemon_lifecycle_settings Operation_lock|state-compare|poll deadline private dir no truncate wouldblock false";
      "daemon probe exchange|app-server-daemon/src/client.rs|codex_appserver_daemon_lifecycle_settings Probe_client|jsonrpc-bytes|two seconds initialize initialized close version parse";
      "daemon probe initialize wait|app-server-daemon/src/client.rs|codex_appserver_daemon_lifecycle_settings Probe_client|jsonrpc-bytes|id one only skipped frames per read timeout";
      "daemon shutdown ack|app-server-daemon/src/client.rs|codex_appserver_daemon_lifecycle_settings Probe_client|state-compare|pid text ack match closed mismatch distinct";
      "daemon settings defaults validation|app-server-daemon/src/settings.rs|codex_appserver_daemon_lifecycle_settings Daemon_settings|state-compare|camel defaults grace cap interval positive order";
      "daemon settings stop salvage|app-server-daemon/src/settings.rs|codex_appserver_daemon_lifecycle_settings Daemon_settings|state-compare|never fails over cap defaults not clamp";
      "daemon settings save merge|app-server-daemon/src/settings.rs|codex_appserver_daemon_lifecycle_settings Daemon_settings|file-compare|unknown keys survive overrides removal tmp rename";
      "daemon settings telemetry tags|app-server-daemon/src/settings.rs|codex_appserver_daemon_lifecycle_settings Daemon_settings|state-compare|presence only configured default same snapshot";
      "daemon feature launch merge|app-server-daemon/src/launch.rs|codex_appserver_daemon_lifecycle_settings Feature_launch|state-compare|caller over saved alias canonical restart degrade start";
      "daemon update policy recovery|app-server-daemon/src/update_policy.rs|codex_appserver_daemon_lifecycle_settings Update_policy_recovery|state-compare|requirement default allowed discard notfound ok";
      "daemon telemetry diagnostics|app-server-daemon/src/telemetry.rs|codex_appserver_daemon_lifecycle_settings Telemetry_diagnostics|state-compare|reverse child labels tags record routing silent";
      "filename norm scan daemon lifecycle|occx/lib/appserver|codex_appserver_daemon_lifecycle_settings Filename_scan|file-compare|standing item zero residue" ]

  let entry_count = List.length entries
  let first_index = 404
  let last_index = first_index + entry_count - 1
  let verdict = "not-run"
end

module Precision = struct
  let constants =
    [ ("start_poll_interval_ms", "50");
      ("start_timeout_macos_linux_secs", "30");
      ("start_timeout_other_secs", "10");
      ("operation_lock_timeout_secs", "375");
      ("manual_socket_wait_secs", "30");
      ("probe_response_timeout_secs", "2");
      ("initialize_request_id", "1");
      ("default_update_interval_minutes", "60");
      ("default_shutdown_grace_seconds", "60");
      ("max_shutdown_grace_seconds", "300") ]

  let ordering_corners =
    [ "version command never takes the operation lock";
      "current installation re-selected only after locking";
      "feature overrides persist only on fresh start or after restart stop";
      "settings saved before backend stop on remote-control change";
      "updater failure warns on start/restart but propagates on bootstrap";
      "selection freshness rechecked after the restart outcome";
      "manual socket readiness never connects to the updater socket";
      "policy read error leaves the updater alive in ensure, folds false in bootstrapped";
      "latest marker keeps a possibly mid-publish updater running";
      "stop settings salvage never clamps an over-cap grace";
      "child failure scan is reverse; crash after the error line wins";
      "diagnostics emit prefers tracing, then non-terminal stderr, else silent" ]

  (* Wire anchors over the reused ococ-shaped json/rpc modules. *)
  let wire_anchors =
    (J.obj [ ("jsonrpc", J.str R.jsonrpc_version) ], R.jsonrpc_version)

  let self_check_values =
    [ Daemon_surface.start_poll_interval_ms;
      Daemon_surface.operation_lock_timeout_secs;
      Bootstrap_remote_control.manual_socket_wait_secs;
      Probe_client.response_timeout_secs;
      Daemon_settings.max_shutdown_grace_seconds;
      Differential_scan.entry_count;
      List.length Daemon_surface.lifecycle_statuses ]
end
