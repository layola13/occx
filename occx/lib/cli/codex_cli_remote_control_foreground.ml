(* Remote-control foreground lifecycle (2026-12-23,
   no-network/no-debug; hard rule to 2026-12-24 07:36 CST).

   Census: cli/src/remote_control_cmd.rs bodies with no
   same-name counterpart in occx/lib/cli -- run dispatch,
   daemon_eligible, print_remote_control_progress,
   run_foreground_remote_control socket/runtime setup,
   foreground_stop_signal, wait_for_foreground_remote_
   control_start / wait_for_foreground_app_server /
   wait_for_stop_signal, foreground_app_server_exited_
   before_ready, abort_foreground_app_server and the
   start/stop/pair JSON output shapes.  Human start/stop/
   pairing wording is already transcribed in
   codex_cli_subcommand_logic.ml and
   codex_cli_effect_decisions.ml and is not repeated;
   this module transcribes the dispatch and lifecycle
   decisions around it 1:1, with daemon/app-server
   effects entering as classified inputs.

   Upstream: codex-rs/cli/src/remote_control_cmd.rs
   (52baeae).  Reuse: ococ lib/cli.ml checked -- opencode
   shapes, no codex remote-control wording, nothing
   carried verbatim per lion criterion; no link to
   ocaml_opencode_lib.  In-library reuse:
   Codex_cli_daemon_helper_bodies lifecycle vocabulary.
   New-write share: 100%. *)

(* ---- constants ---- *)

let foreground_socket_connect_timeout_secs = 10
let foreground_socket_connect_retry_delay_ms = 50
let foreground_app_server_abort_timeout_secs = 1

(* ---- command shape ---- *)

type remote_control_subcommand = Start | Stop | Pair

type remote_control_command = {
  json : bool;
  no_daemon : bool;
  subcommand : remote_control_subcommand option;
}

let subcommand_name command =
  match command.subcommand with
  | None -> "remote-control"
  | Some Start -> "remote-control start"
  | Some Stop -> "remote-control stop"
  | Some Pair -> "remote-control pair"

let no_daemon_with_subcommand_error =
  "`--no-daemon` cannot be used with a remote-control subcommand"

(* ---- daemon eligibility ---- *)

(* daemon_eligible: raw config overrides, workload
   identity, or an exec-server URL env var disqualify;
   on windows an elevated process disqualifies; a config
   build failure disqualifies; otherwise the daemon
   auto-start feature must be on and codex_home must not
   be on a WSL drvfs mount. *)
type daemon_eligibility_inputs = {
  has_raw_overrides : bool;
  workload_identity_selected : bool;
  exec_server_url_env_present : bool;
  on_windows : bool;
  is_elevated : (bool, string) result;
  config_builds : bool;
  daemon_auto_start_enabled : bool;
  codex_home_on_wsl_drvfs : bool;
}

let daemon_eligible inputs =
  if
    inputs.has_raw_overrides || inputs.workload_identity_selected
    || inputs.exec_server_url_env_present
  then Ok false
  else if inputs.on_windows then
    match inputs.is_elevated with
    | Error err -> Error err
    | Ok true -> Ok false
    | Ok false ->
        Ok
          (inputs.config_builds && inputs.daemon_auto_start_enabled
           && not inputs.codex_home_on_wsl_drvfs)
  else
    Ok
      (inputs.config_builds && inputs.daemon_auto_start_enabled
       && not inputs.codex_home_on_wsl_drvfs)

(* ---- run dispatch ---- *)

type remote_control_action =
  | Reject_no_daemon_with_subcommand
  | Run_foreground
  | Start_daemon_then_enable
  | Ensure_daemon_ready
  | Stop_daemon
  | Start_pairing

(* Bare remote-control: foreground when --no-daemon,
   --json, or daemon-ineligible; otherwise daemon start
   with the windows detached-launch-restricted and
   no-backend fallbacks to foreground (modelled in
   daemon_start_fallback below). *)
let run_dispatch command ~daemon_eligible =
  match command.subcommand with
  | Some _ when command.no_daemon ->
      Reject_no_daemon_with_subcommand
  | None ->
      if command.no_daemon || command.json || not daemon_eligible
      then Run_foreground
      else Start_daemon_then_enable
  | Some Start -> Ensure_daemon_ready
  | Some Stop -> Stop_daemon
  | Some Pair -> Start_pairing

type daemon_start_outcome =
  | Daemon_started of { has_backend : bool }
  | Daemon_detached_launch_restricted
  | Daemon_start_failed of string

(* Bare-arm daemon start fallbacks: a windows
   DetachedLaunchRestricted error or a backend-less
   daemon falls back to foreground; other errors
   propagate. *)
let daemon_start_fallback ~on_windows = function
  | Daemon_started { has_backend = true } -> `Enable_on_socket
  | Daemon_started { has_backend = false } -> `Foreground
  | Daemon_detached_launch_restricted when on_windows -> `Foreground
  | Daemon_detached_launch_restricted -> `Propagate
  | Daemon_start_failed _ -> `Propagate

(* Progress lines: suppressed entirely in JSON mode;
   otherwise printed and flushed (flush failure context
   below). *)
let progress_line ~json message =
  if json then None else Some message

let progress_flush_error_context =
  "failed to flush remote-control progress message"

let starting_daemon_progress =
  "Starting app-server daemon with remote control enabled..."

let starting_foreground_progress =
  "Starting app-server with remote control enabled..."

let stopping_progress = "Stopping remote control..."

(* Which actions print progress, and which line.  Pair
   prints none. *)
let action_progress = function
  | Start_daemon_then_enable | Ensure_daemon_ready ->
      Some starting_daemon_progress
  | Stop_daemon -> Some stopping_progress
  | Run_foreground -> Some starting_foreground_progress
  | Start_pairing | Reject_no_daemon_with_subcommand -> None

(* ---- foreground socket / runtime setup ---- *)

(* Non-windows: a private tempdir under /tmp with prefix
   codex-rc- (falling back to the default tempdir),
   socket rc.sock inside it.  Windows: %TEMP%/
   codex-remote-control/rc-<pid>.sock, letting the
   transport create the parent with a protected DACL. *)
type foreground_socket_plan = {
  socket_dir_prefix : string option;
  socket_dir_parent : string option;
  socket_file_name : string;
}

let foreground_socket_plan ~on_windows ~pid =
  if on_windows then
    {
      socket_dir_prefix = None;
      socket_dir_parent = Some "codex-remote-control";
      socket_file_name = Printf.sprintf "rc-%d.sock" pid;
    }
  else
    {
      socket_dir_prefix = Some "codex-rc-";
      socket_dir_parent = Some "/tmp";
      socket_file_name = "rc.sock";
    }

let socket_dir_create_error_context =
  "failed to create private app-server socket directory"

let socket_path_not_absolute_context =
  "private app-server socket path was not absolute"

(* AppServerRuntimeOptions for the foreground server:
   ephemeral remote-control startup, no shutdown signal
   handler (the CLI owns Ctrl-C), defaults elsewhere;
   transport is the unix socket; session source VSCode;
   strict_config and default analytics both false. *)
type foreground_runtime_options = {
  remote_control_startup_mode : string;
  install_shutdown_signal_handler : bool;
  strict_config : bool;
  default_analytics_enabled : bool;
  session_source : string;
  websocket_auth : string;
}

let foreground_runtime_options =
  {
    remote_control_startup_mode = "enabledEphemeral";
    install_shutdown_signal_handler = false;
    strict_config = false;
    default_analytics_enabled = false;
    session_source = "vscode";
    websocket_auth = "default";
  }

(* ---- stop signal ---- *)

(* foreground_stop_signal: a watch channel flipped by
   Ctrl-C; a listener failure is reported on stderr and
   the channel still flips. *)
let ctrl_c_listen_error_line err =
  Printf.sprintf "failed to listen for Ctrl-C: %s" err

(* wait_for_stop_signal: immediate when already stopped,
   else waits for the flip. *)
let wait_for_stop_signal ~already_stopped =
  if already_stopped then `Return_now else `Wait_for_flip

(* ---- startup race ---- *)

type foreground_startup_result =
  | Startup_ready
  | Startup_stopped
  | Startup_ready_failed of string
  | Startup_app_server_exited of string

(* foreground_app_server_exited_before_ready wording by
   join outcome. *)
type app_server_join_outcome =
  | Joined_ok
  | Joined_error of string
  | Join_failed of string

(* anyhow Display is the outermost context only; the cause
   stays in the error chain and is not appended (unit test
   foreground_start_wait_reports_app_server_exit_before_ready
   asserts the exact context for a failed task). *)
let foreground_app_server_exited_before_ready = function
  | Joined_ok | Joined_error _ ->
      "foreground app-server exited before remote control became \
       ready"
  | Join_failed _ ->
      "foreground app-server task failed before remote control \
       became ready"

(* wait_for_foreground_remote_control_start select arms,
   in declaration order: ready, app-server exit, stop. *)
type startup_race_event =
  | Race_ready of (unit, string) result
  | Race_app_server_exited of app_server_join_outcome
  | Race_stop_signal

let startup_race_outcome = function
  | Race_ready (Ok ()) -> Startup_ready
  | Race_ready (Error err) -> Startup_ready_failed err
  | Race_app_server_exited outcome ->
      Startup_app_server_exited
        (foreground_app_server_exited_before_ready outcome)
  | Race_stop_signal -> Startup_stopped

(* Post-race handling in run_foreground_remote_control:
   ready proceeds; stopped aborts and returns Ok;
   ready-failed aborts and propagates; app-server-exited
   propagates without abort.  The stop-signal task is
   aborted on every non-ready path. *)
type startup_followup =
  | Proceed_to_ready_output
  | Abort_and_return_ok
  | Abort_and_propagate of string
  | Propagate_without_abort of string

let startup_followup = function
  | Startup_ready -> Proceed_to_ready_output
  | Startup_stopped -> Abort_and_return_ok
  | Startup_ready_failed err -> Abort_and_propagate err
  | Startup_app_server_exited err -> Propagate_without_abort err

(* A stop that landed during startup, or a ready-output
   print failure, also aborts and (for print failure)
   propagates. *)
let post_ready_followup ~stop_requested ~print_result =
  if stop_requested then Abort_and_return_ok
  else
    match print_result with
    | Ok () -> Proceed_to_ready_output
    | Error err -> Abort_and_propagate err

(* abort_foreground_app_server: abort, then wait up to
   the abort timeout, ignoring the outcome. *)
type abort_plan = { abort_then_wait_secs : int; ignore_outcome : bool }

let abort_plan =
  {
    abort_then_wait_secs = foreground_app_server_abort_timeout_secs;
    ignore_outcome = true;
  }

(* wait_for_foreground_app_server: app-server exit joins
   with two context layers; stop aborts and returns Ok. *)
let foreground_wait_join_contexts =
  [
    "foreground app-server task failed to join";
    "foreground app-server exited with an error";
  ]

type foreground_wait_event =
  | Wait_app_server_exited of app_server_join_outcome
  | Wait_stop_signal

let foreground_wait_outcome = function
  | Wait_stop_signal -> Ok ()
  | Wait_app_server_exited Joined_ok -> Ok ()
  (* context-only Display, as above: .context(...) layers do
     not append the cause *)
  | Wait_app_server_exited (Joined_error _) ->
      Error "foreground app-server exited with an error"
  | Wait_app_server_exited (Join_failed _) ->
      Error "foreground app-server task failed to join"

(* wait_for_foreground_remote_control_ready: enable on
   the socket with the shared connect timeout/retry. *)
type enable_on_socket_plan = {
  connect_timeout_secs : int;
  connect_retry_delay_ms : int;
}

let enable_on_socket_plan =
  {
    connect_timeout_secs = foreground_socket_connect_timeout_secs;
    connect_retry_delay_ms =
      foreground_socket_connect_retry_delay_ms;
  }

(* ---- JSON output shapes ---- *)

(* RemoteControlStartJsonOutput (camelCase): mode,
   status, serverName, environmentId, timedOut, and
   daemon only in daemon mode (skip_serializing_if). *)
type remote_control_mode_json = Mode_foreground | Mode_daemon

let remote_control_mode_json_name = function
  | Mode_foreground -> "foreground"
  | Mode_daemon -> "daemon"

type start_json_output = {
  mode : remote_control_mode_json;
  status : string;
  server_name : string;
  environment_id : string option;
  timed_out : bool;
  daemon : string option;
}

let start_json_foreground ~status ~server_name ~environment_id
    ~timed_out =
  {
    mode = Mode_foreground;
    status;
    server_name;
    environment_id;
    timed_out;
    daemon = None;
  }

let start_json_daemon ~status ~server_name ~environment_id ~timed_out
    ~daemon =
  {
    mode = Mode_daemon;
    status;
    server_name;
    environment_id;
    timed_out;
    daemon = Some daemon;
  }

let start_json_field_names output =
  [ "mode"; "status"; "serverName"; "environmentId"; "timedOut" ]
  @ (match output.daemon with Some _ -> [ "daemon" ] | None -> [])

(* print_remote_control_start_output checks startability
   before either rendering; the foreground printer
   checks it only in JSON mode (human lines check via
   the message constructor). *)
type startable_check_point =
  | Check_before_render
  | Check_json_only
  | Check_in_message

let start_output_check_point = Check_before_render
let foreground_output_check_point ~json =
  if json then Check_json_only else Check_in_message

(* Stop/pair JSON modes serialize the daemon output
   verbatim; human modes use the already-transcribed
   wording.  Pairing human mode requires the manual
   code (context below). *)
let pairing_manual_code_context =
  "remote-control pairing response did not include a manual \
   pairing code"

type output_rendering = Render_json_verbatim | Render_human

let stop_output_rendering ~json =
  if json then Render_json_verbatim else Render_human

let pairing_output_rendering ~json =
  if json then Render_json_verbatim else Render_human

