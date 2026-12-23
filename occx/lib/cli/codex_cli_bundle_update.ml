(* Bundle download / update CLI surface semantics (round 7, T3 cli).
   Pure trigger / ordering / presentation / exit-code layer
   transcribed 1:1 from upstream 52baeae; the live bodies (HTTP
   download, installer-script execution, package-manager spawn,
   catalog fetch, git snapshot refresh, RSA verify, daemon process
   management) enter as classified inputs owned by the integrator /
   owning tracks.  Nothing here is run live (hard rule to
   2026-12-24 07:36 CST: no network testing, no login/dialogue
   testing, no debugging; minimum compile sanity only).

   Upstream modules transcribed:
   - cli/src/main.rs (Subcommand::Update / Doctor / Debug /
     Plugin dispatch order, reject_remote_mode_for_subcommand,
     handle_app_exit, run_update_action, run_update_command,
     update_cli_and_daemon, updater_http_client_factory,
     app-server daemon update / pid-update-loop dispatch,
     confirm, run_debug_*_command output order)
   - cli/src/daemon_install.rs (confirm_install /
     describe_install presentation)
   - cli/src/daemon_telemetry.rs (record_command outcome mapping,
     handoff-env suppression, consent-config timeout)
   - cli/src/doctor.rs (run_doctor render-then-exit order,
     build_report check order around updates) and
     cli/src/doctor/updates.rs (updates_check probe-only
     semantics, append_desktop_update ordering/deadline)
   - cli/src/plugin_cmd.rs (run_plugin_add/list/remove trigger
     and output order) and cli/src/marketplace_cmd.rs
     (MarketplaceCli::run, run_add/list/upgrade/remove,
     print_upgrade_outcome[_json] error-before-output order)
   - app-server-daemon/src/lib.rs (UpdateStatus / UpdateOutput
     wire shape, update() gate order, ensure_supported_platform)
   - app-server-daemon/src/update_loop.rs (CliUpdate::pending /
     allowed / run, request_manual_update,
     request_background_update_check, scheduled run loop timing,
     update_once guard/fetch/install/restart order,
     fetch_installer_script, run_installer_script env + stderr
     tail presentation, cancel_installer)
   - app-server-daemon/src/manual_update.rs (request socket
     protocol + replacement-deadline retry, supported /
     is_managed_release, unsupported output, handle_request
     disposition, run restart-outcome messages)
   - app-server-daemon/src/migration.rs (legacy-to-dedicated
     package cutover presentation)
   - app-server-daemon/src/prepare_install.rs (update_from_cli,
     InstallRequest, prepare_from_package guard order,
     package_tree / validate_package / platform_target wording)
   - app-server-daemon/src/update_policy.rs (managed-policy
     gate), managed_install.rs (package root / stable-release /
     version-probe wording, executable identity)
   - plugin-archive-verification/src/archive_verification.rs and
     plugin-materialization/src/remote_bundle.rs: verification /
     download taxonomy already in codex_cli_feedback_bundle.ml;
     this module transcribes only how their results PRESENT on
     the CLI (silence on success, anyhow chain on failure).

   Reuse (iron rule, ococ first): checked ococ lib/cli.ml
   (opencode update/flag semantics), lib/json.ml (opencode JSON
   shapes), sqrequest/ (Bun-shaped gateway transport) and
   lib/blob_store.ml -- none carries codex update/daemon/plugin
   wording or presentation order, so per lion's criterion nothing
   is carried verbatim from ococ.  In-library reuse instead:
   update-action tables + spawn plan from Codex_cli_effect_decisions,
   archive-verification / bundle-error taxonomy from
   Codex_cli_feedback_bundle, doctor updates check from
   Codex_doctor, exit classes from Codex_cli_subcommand_logic, JSON escaping
   from Codex_cli_effect_decisions.json_escape.  New-write share: 100% of
   this file. *)

(* ============================================================ *)
(* 1. Presentation model: streams, anyhow chain, exit codes     *)
(* ============================================================ *)

(* Every command below is dispatched from cli/src/main.rs main()
   -> anyhow::Result<()>: an Err returned to main is printed by
   the Rust runtime Termination impl as "Error: {err:?}" on
   stderr and the process exits 1; Ok exits 0.  clap parse errors
   never reach dispatch (error.exit(), exit 2, stderr; help and
   version exit 0, stdout).  Lines a command prints itself keep
   their own stream: progress/warning/confirmation text is
   eprintln! (stderr), result payloads (JSON, human success
   lines, doctor report) are println!/print! (stdout).  The
   ordering guarantee that matters for scripts: result payloads
   are printed only after the effectful body succeeds, except
   where a section below says otherwise (marketplace upgrade
   per-marketplace errors, plugin list remote warning, doctor
   report before its exit-1). *)
type stream = Stdout | Stderr

type presentation = {
  lines : (stream * string) list; (* in print order *)
  exit_code : int;
}

let presentation_ok lines = { lines; exit_code = 0 }
let stdout_line s = (Stdout, s)
let stderr_line s = (Stderr, s)

(* anyhow Debug rendering of an error chain (main Err):
     Error: <outermost context>

     Caused by:
         <single source>
   or, with more than one source:
     Error: <outermost context>

     Caused by:
         0: <next>
         1: <root>
   A chain of one renders as just "Error: <message>".
   anyhow::Context::context prepends; format!("{err:#}") (used
   for the daemon manual-update socket response and several
   warning lines) renders the same chain on one line joined by
   ": ", outermost first. *)
let anyhow_error_lines chain =
  match chain with
  | [] -> [ "Error: " ]
  | [ only ] -> [ "Error: " ^ only ]
  | outermost :: [ source ] ->
      [ "Error: " ^ outermost; ""; "Caused by:"; "    " ^ source ]
  | outermost :: sources ->
      ("Error: " ^ outermost) :: "" :: "Caused by:"
      :: List.mapi
           (fun i source -> Printf.sprintf "    %d: %s" i source)
           sources

let anyhow_alternate chain = String.concat ": " chain

(* A runtime failure after [prior] lines were already printed:
   the anyhow chain goes to stderr last, exit 1. *)
let presentation_anyhow_error ~prior chain =
  {
    lines = prior @ List.map stderr_line (anyhow_error_lines chain);
    exit_code =
      Codex_cli_subcommand_logic.exit_code_of_class Codex_cli_subcommand_logic.Exit_anyhow_error;
  }

let clap_error_exit = 2
let help_version_exit = 0

(* reject_remote_mode_for_subcommand runs before every body in
   this module (update, doctor, debug *, plugin): a root
   --remote / --remote-auth-token-env is an anyhow error, exit 1,
   and NO download/probe/confirmation is triggered.  Wording and
   the exact subcommand names are in codex_cli_dispatch.ml; the
   names this surface passes are: *)
let remote_reject_names =
  [
    "update"; "doctor"; "debug models"; "debug app-server";
    "debug prompt-input"; "debug trace-reduce"; "debug clear-memories";
    "plugin";
  ]

(* ============================================================ *)
(* 2. Download-trigger inventory for this surface               *)
(* ============================================================ *)

(* What each command can cause to be fetched, and under which
   condition.  "Probe" never installs anything; "spawn" hands
   the download to an external package manager / installer
   script whose own output inherits the terminal. *)
type download_trigger =
  | Trigger_none
      (* no network fetch at all on this path *)
  | Trigger_version_probe
      (* bounded latest-version metadata GET; installs nothing *)
  | Trigger_package_manager_spawn
      (* npm/bun/vp/pnpm/brew/standalone installer child process *)
  | Trigger_installer_script_fetch
      (* GET install.sh/install.ps1, then run it guarded *)
  | Trigger_catalog_fetch
      (* remote plugin catalog / curated collection fetch *)
  | Trigger_bundle_download
      (* remote plugin bundle download + archive verification *)
  | Trigger_git_snapshot_refresh
      (* configured Git marketplace clone/fetch via manager *)
  | Trigger_model_catalog_refresh
      (* models manager OnlineIfUncached refresh *)

type trigger_row = {
  command : string;
  trigger : download_trigger;
  condition : string;
}

let download_trigger_inventory =
  [
    {
      command = "codex update";
      trigger = Trigger_package_manager_spawn;
      condition =
        "release build and a detected install method; the daemon \
         half additionally fetches the installer script when a \
         managed stable daemon is pending and no skip applies";
    };
    {
      command = "codex app-server daemon update";
      trigger = Trigger_installer_script_fetch;
      condition =
        "without --from-cli; manual request to the updater, which \
         downloads and runs the standalone installer guarded to \
         the latest channel";
    };
    {
      command = "codex app-server daemon update --from-cli";
      trigger = Trigger_none;
      condition =
        "copies and pins the invoking CLI package locally after \
         confirmation; no fetch";
    };
    {
      command = "codex app-server daemon pid-update-loop";
      trigger = Trigger_installer_script_fetch;
      condition =
        "detached scheduled updater: first check after the \
         initial delay (or 15s when a handoff/restore is \
         pending), then per settings interval";
    };
    {
      command = "codex doctor";
      trigger = Trigger_version_probe;
      condition =
        "always in the full report (not --network-only): one \
         bounded latest-version GET chosen by install method; \
         macOS/Windows also probe the desktop update manifest. \
         Never executes PATH helpers, never installs";
    };
    {
      command = "codex debug models";
      trigger = Trigger_model_catalog_refresh;
      condition =
        "without --bundled: OnlineIfUncached catalog refresh; \
         with --bundled: no config load, no auth, no fetch";
    };
    {
      command = "codex debug prompt-input";
      trigger = Trigger_none;
      condition =
        "builds prompt input locally (disk model catalog); no \
         model request is sent";
    };
    {
      command = "codex debug trace-reduce";
      trigger = Trigger_none;
      condition = "replays a local trace bundle directory only";
    };
    {
      command = "codex debug clear-memories";
      trigger = Trigger_none;
      condition = "local SQLite/filesystem reset only";
    };
    {
      command = "codex debug app-server send-message-v2";
      trigger = Trigger_none;
      condition = "talks to a local app server; no bundle fetch";
    };
    {
      command = "codex plugin add <p>@openai-curated-remote";
      trigger = Trigger_bundle_download;
      condition =
        "catalog fetch (fresh-cache, force-refetch when the \
         plugin is missing from a cached catalog), then bundle \
         download + archive verification inside install";
    };
    {
      command = "codex plugin add <p>@<configured>";
      trigger = Trigger_none;
      condition =
        "installs from the configured marketplace root; any \
         git/npm source materialisation is manager-owned";
    };
    {
      command = "codex plugin list";
      trigger = Trigger_catalog_fetch;
      condition =
        "unqualified or remote-global listing with plugins \
         enabled and ChatGPT-backend auth; a named configured \
         marketplace never fetches";
    };
    {
      command = "codex plugin remove";
      trigger = Trigger_none;
      condition =
        "remote arm rebuilds the installed-plugin marketplace \
         view locally, then uninstalls; no bundle download";
    };
    {
      command = "codex plugin marketplace add";
      trigger = Trigger_git_snapshot_refresh;
      condition =
        "Git sources (owner/repo, HTTPS/SSH URL) are cloned into \
         the install root; local paths are registered in place";
    };
    {
      command = "codex plugin marketplace upgrade";
      trigger = Trigger_git_snapshot_refresh;
      condition =
        "refreshes configured Git marketplace snapshots to the \
         latest configured revision";
    };
    {
      command = "codex plugin marketplace list/remove";
      trigger = Trigger_none;
      condition = "local config/snapshot inspection and removal only";
    };
  ]

(* ============================================================ *)
(* 3. `codex update` sequence and presentation                  *)
(* ============================================================ *)

(* Dispatch order (main.rs): reject_remote "update" first; then
   run_update_command.  Debug builds bail before any detection:
   "`codex update` is not available in debug builds. Install a
   release build of Codex to use this command." (anyhow, exit
   1, nothing on stdout).  Release builds detect the install
   method (tui get_update_action); undetected bails with
   "Could not detect the Codex installation method. Please
   update manually: https://developers.openai.com/codex/cli/".
   Both wordings live in Codex_cli_effect_decisions
   (update_command_debug_message /
   update_command_unknown_install_message). *)
type update_command_outcome =
  | Update_debug_build
  | Update_unknown_install
  | Update_cli_failed of string list
      (* run_update_action error chain *)
  | Update_cli_ok_daemon_skipped of Codex_cli_effect_decisions.daemon_update_skip
  | Update_cli_ok_no_pending_daemon
  | Update_cli_ok_daemon_failed of string list
      (* daemon-half error chain, before the retry context *)
  | Update_cli_ok_daemon_done of string option
      (* UpdateOutput.message when the daemon half produced one *)

(* update_cli_and_daemon ordering, the subtle part:
   1. The daemon-skip decision is made FIRST and its
      "Skipping the background server update because ..."
      line prints to stderr BEFORE the CLI update banner.
      Priority: workload identity > CODEX_ACCESS_TOKEN >
      CODEX_EXEC_SERVER_URL (Codex_cli_effect_decisions.daemon_update_skip).
   2. With no skip, CliUpdate::pending() is awaited BEFORE the
      CLI update runs (a standalone CLI update can replace a
      legacy daemon's pin marker, so eligibility is captured
      first) -- but its error is only propagated AFTER the CLI
      update, inside the daemon-half context.  A CLI-update
      failure therefore masks a pending() failure entirely.
   3. run_update_action prints a blank line then
      "Updating Codex via `<cmd>`..." (stdout), spawns the
      package manager / standalone installer inheriting the
      terminal from cwd "/" (Unix) or a fresh tempdir with
      absolute-PATH resolution (Windows), and on success prints
      "\n🎉 Update ran successfully! Please restart Codex.".
      Spawn failure is the raw io error; non-zero status bails
      "`<cmd>` failed with status {status}" -- in both cases
      the banner is already on stdout and no success line or
      daemon half follows.  Exit 1 via anyhow.
   4. Only then the daemon half: pending error, config load
      (without project context, root -c overrides), updater
      factory (embedded network policy activation), and
      update.run() -- preceded by "Updating the background
      server..." on stderr, which prints even when the config
      load then fails.  A produced UpdateOutput.message prints
      to stdout; a skipped-at-run daemon (CliUpdateSkipped)
      prints nothing and is success.  Any daemon-half error is
      wrapped in the retry context (effects
      daemon_update_failure_context) as the outermost chain
      element, exit 1 -- after the CLI success line. *)
let update_presentation ~skip ~cmd_str = function
  | Update_debug_build ->
      presentation_anyhow_error ~prior:[]
        [ Codex_cli_effect_decisions.update_command_debug_message ]
  | Update_unknown_install ->
      presentation_anyhow_error ~prior:[]
        [ Codex_cli_effect_decisions.update_command_unknown_install_message ]
  | Update_cli_failed chain ->
      let prior =
        (match Codex_cli_effect_decisions.daemon_update_skip_message skip with
        | Some message -> [ stderr_line message ]
        | None -> [])
        @ [
            stdout_line "";
            stdout_line (Printf.sprintf "Updating Codex via `%s`..." cmd_str);
          ]
      in
      presentation_anyhow_error ~prior chain
  | Update_cli_ok_daemon_skipped skip ->
      presentation_ok
        ((match Codex_cli_effect_decisions.daemon_update_skip_message skip with
         | Some message -> [ stderr_line message ]
         | None -> [])
        @ [
            stdout_line "";
            stdout_line (Printf.sprintf "Updating Codex via `%s`..." cmd_str);
            stdout_line "";
            stdout_line "🎉 Update ran successfully! Please restart Codex.";
          ])
  | Update_cli_ok_no_pending_daemon ->
      presentation_ok
        [
          stdout_line "";
          stdout_line (Printf.sprintf "Updating Codex via `%s`..." cmd_str);
          stdout_line "";
          stdout_line "🎉 Update ran successfully! Please restart Codex.";
        ]
  | Update_cli_ok_daemon_failed chain ->
      presentation_anyhow_error
        ~prior:
          [
            stdout_line "";
            stdout_line (Printf.sprintf "Updating Codex via `%s`..." cmd_str);
            stdout_line "";
            stdout_line "🎉 Update ran successfully! Please restart Codex.";
            stderr_line Codex_cli_effect_decisions.daemon_update_progress_message;
          ]
        (Codex_cli_effect_decisions.daemon_update_failure_context :: chain)
  | Update_cli_ok_daemon_done message ->
      presentation_ok
        ([
           stdout_line "";
           stdout_line (Printf.sprintf "Updating Codex via `%s`..." cmd_str);
           stdout_line "";
           stdout_line "🎉 Update ran successfully! Please restart Codex.";
           stderr_line Codex_cli_effect_decisions.daemon_update_progress_message;
         ]
        @ match message with
          | Some message -> [ stdout_line message ]
          | None -> [])

(* The TUI-exit variant (handle_app_exit): a fatal exit prints
   "ERROR: {message}" (stderr), then archive warnings (daemon
   update pending) or the usual exit messages, flushes stdout
   and exits 1 WITHOUT running the update.  Non-fatal: exit
   messages (or archive warnings for a daemon action), then
   run_update_action.  The daemon action prints "Updating the
   local background server..." (stdout), re-invokes the
   launching CLI with the handoff env, bails "Daemon update
   failed with status {status}" on non-zero (anyhow exit 1,
   no relaunch line), else "Relaunch Codex to reconnect.".
   A missing launching executable bails "Cannot locate the
   launching Codex CLI" before any banner.  Plan tables:
   Codex_cli_effect_decisions.handle_app_exit_plan / updater_spawn_plan. *)
let daemon_action_failure_message status =
  Printf.sprintf "Daemon update failed with status %s" status

let daemon_action_missing_executable_message =
  "Cannot locate the launching Codex CLI"

(* ============================================================ *)
(* 4. Daemon update output, confirmation, telemetry             *)
(* ============================================================ *)

(* UpdateStatus / UpdateOutput (app-server-daemon lib.rs):
   serde camelCase, field order status, managedCodexPath,
   installedVersion, runningVersion, message; versions are
   Option and serialise as null (no skip).  Status wire names:
   updated / noUpdate / unsupported.  Printed by the daemon
   update dispatch as one compact JSON line on stdout
   (serde_json::to_string + println!).  Unsupported is a
   successful output (exit 0), not an error. *)
type daemon_update_status = Updated | No_update | Unsupported

let daemon_update_status_wire = function
  | Updated -> "updated"
  | No_update -> "noUpdate"
  | Unsupported -> "unsupported"

type daemon_update_output = {
  status : daemon_update_status;
  managed_codex_path : string;
  installed_version : string option;
  running_version : string option;
  message : string;
}

let daemon_update_output_json output =
  let opt = function
    | Some value -> "\"" ^ Codex_cli_effect_decisions.json_escape value ^ "\""
    | None -> "null"
  in
  Printf.sprintf
    "{\"status\":\"%s\",\"managedCodexPath\":\"%s\",\"installedVersion\":%s,\"runningVersion\":%s,\"message\":\"%s\"}"
    (daemon_update_status_wire output.status)
    (Codex_cli_effect_decisions.json_escape output.managed_codex_path)
    (opt output.installed_version) (opt output.running_version)
    (Codex_cli_effect_decisions.json_escape output.message)

(* The three restart-outcome messages (manual_update::run) and
   the unsupported / pinned / migrated messages.  Status is
   Updated iff the selected release changed or the managed
   executable contents changed, else NoUpdate; the message
   depends only on the restart outcome. *)
let daemon_message_restarted =
  "The managed installation is ready and the running daemon was \
   restarted. Active or queued work may have been interrupted."

let daemon_message_already_current =
  "The managed installation and running daemon are already current; \
   the daemon was left running."

let daemon_message_not_running =
  "The managed installation is ready; no daemon was running when the \
   updater checked."

let daemon_message_unsupported =
  "This command requires a daemon package selected from its managed \
   releases directory."

let daemon_message_pinned_from_cli =
  "The CLI package is selected and pinned. Run `codex app-server \
   daemon update` to return to production updates."

let daemon_message_migrated =
  "The daemon was updated and moved to its dedicated package. The \
   legacy CLI package was left unchanged."

type restart_outcome =
  | Restart_restarted
  | Restart_already_current
  | Restart_not_running
  | Restart_busy
  | Restart_not_ready

let daemon_message_of_restart = function
  | Restart_restarted -> Some daemon_message_restarted
  | Restart_already_current -> Some daemon_message_already_current
  | Restart_not_running -> Some daemon_message_not_running
  | Restart_busy | Restart_not_ready -> None
(* Busy retries every 50ms; NotReady is an error or a scheduled
   no-op (section 5), never a manual-update message: upstream
   unreachable!()s on a successful manual update without one
   of the three outcomes above. *)

(* daemon_install::confirm_install (--from-cli): the describe
   text prints to stderr ALWAYS, including with --yes.  With
   --yes it returns true immediately.  Otherwise stdin AND
   stderr must both be terminals, else anyhow error
   "daemon installation requires confirmation; rerun with
   --yes to copy this CLI package" (exit 1, describe text
   already on stderr).  The prompt "Copy this package? [y/N]: "
   prints via eprintln! (stderr, own line), one line is read
   from stdin, trimmed, and only y/yes (case-insensitive)
   confirm.  Declining prints "Daemon installation cancelled."
   (stderr) and the command exits 0 with NO stdout output
   (update_from_cli returns None). *)
type install_request = {
  source : string;
  version : string;
  destination : string;
  installed_version : string option;
  restart_required : bool;
}

let describe_install request =
  Printf.sprintf
    "Replace installed daemon version %s with CLI version %s from %s.\n\
     The daemon package will be installed in %s.\n\
     The selected package will be pinned. Run `codex app-server daemon \
     update` to return to production updates.%s"
    (Option.value request.installed_version ~default:"unknown")
    request.version request.source request.destination
    (if request.restart_required then
       "\nThe running daemon will restart; active or queued work may \
        be interrupted."
     else "")

let confirm_install_presentation ~yes ~stdin_is_terminal
    ~stderr_is_terminal ~answer request =
  let describe = stderr_line (describe_install request) in
  if yes then (presentation_ok [ describe ], true)
  else if not (stdin_is_terminal && stderr_is_terminal) then
    ( presentation_anyhow_error ~prior:[ describe ]
        [
          "daemon installation requires confirmation; rerun with --yes \
           to copy this CLI package";
        ],
      false )
  else
    let confirmed =
      let answer = String.trim answer in
      String.lowercase_ascii answer = "y"
      || String.lowercase_ascii answer = "yes"
    in
    ( presentation_ok
        ([ describe; stderr_line "Copy this package? [y/N]: " ]
        @ if confirmed then []
          else [ stderr_line "Daemon installation cancelled." ]),
      confirmed )

(* daemon_telemetry::record_command runs after the daemon
   update body and BEFORE its output/error is presented
   (dispatch: result computed, record_command awaited, then
   result? and the JSON line).  It is suppressed entirely when
   CODEX_DAEMON_TELEMETRY_HANDOFF is set (the TUI-exit daemon
   action), when consent-aware config cannot load within 2s,
   or when provider construction fails/panics; shutdown waits
   at most 2s.  Outcome tag: updated / no_update /
   unsupported / cancelled (Ok None, the declined --from-cli)
   / unconfirmed (Err).  Target tag: "this_cli" for --from-cli,
   "public_stable" for the plain update.  Counter:
   codex.daemon.update with initiation_source=cli. *)
let daemon_telemetry_outcome = function
  | Ok (Some output) -> (
      match output.status with
      | Updated -> "updated"
      | No_update -> "no_update"
      | Unsupported -> "unsupported")
  | Ok None -> "cancelled"
  | Error _ -> "unconfirmed"

let daemon_telemetry_counter = "codex.daemon.update"
let daemon_telemetry_config_timeout_secs = 2
let daemon_telemetry_shutdown_timeout_secs = 2

(* Dispatch shapes:
   - update --from-cli [--yes]: update_from_cli(confirm) ->
     telemetry(this_cli) -> Some output: JSON line, exit 0;
     None (cancelled): no stdout, exit 0; Err: anyhow exit 1.
     --yes requires --from-cli at clap level (exit 2).
   - update (plain): root -c overrides parsed, config built
     (project context included, unlike `codex update`'s daemon
     half), updater factory, update() -> telemetry
     (public_stable) -> JSON line.  Config/factory errors bail
     before telemetry and before any output.
   - pid-update-loop --check-package-ownership: returns Ok
     immediately, no output, exit 0 (a capability probe other
     binaries run against a candidate package).
   - pid-update-loop [--restore-release R]: config + factory,
     then the detached loop; errors are anyhow exit 1, normal
     termination is silent exit 0. *)
let daemon_update_dispatch_steps ~from_cli =
  if from_cli then
    [
      "update_from_cli(confirm_install)";
      "daemon_telemetry::record_command(this_cli)";
      "print UpdateOutput JSON if Some";
    ]
  else
    [
      "parse root -c overrides";
      "ConfigBuilder build";
      "updater_http_client_factory";
      "codex_app_server_daemon::update";
      "daemon_telemetry::record_command(public_stable)";
      "print UpdateOutput JSON";
    ]

(* ============================================================ *)
(* 5. Daemon bundle download: triggers, guards, installer       *)
(* ============================================================ *)

(* update() gate order (lib.rs): supported platform (Unix/
   Windows, else "codex app-server daemon lifecycle is only
   supported on Unix and Windows platforms"), Windows
   non-elevated, Daemon::from_environment (CODEX_HOME
   resolution, context "failed to resolve CODEX_HOME"),
   update_policy::ensure_allowed, then
   request_manual_update.  The policy gate is independent of
   the auto-update preference: managed requirements
   features.daemon_updates=false bails "Daemon updates are
   disabled by managed policy (features.daemon_updates =
   false)."; a policy load failure contexts "failed to load
   managed daemon update policy".  All anyhow exit 1, no
   stdout. *)
let daemon_unsupported_platform_message =
  "codex app-server daemon lifecycle is only supported on Unix and \
   Windows platforms"

let daemon_policy_disabled_message =
  "Daemon updates are disabled by managed policy \
   (features.daemon_updates = false)."

let daemon_policy_load_context = "failed to load managed daemon update policy"
let daemon_codex_home_context = "failed to resolve CODEX_HOME"

(* Update triggers (update_loop::UpdateTrigger).  Restart mode:
   Cli/Manual/RestoreProduction restart when binary OR version
   changed; Scheduled restarts on version change only, unless
   the managed binary differs from the running updater (then
   binary-or-version). *)
type update_trigger =
  | Trigger_scheduled
  | Trigger_cli
  | Trigger_manual
  | Trigger_restore_production of string (* expected release *)

let update_trigger_diagnostic_name = function
  | Trigger_scheduled -> "scheduled"
  | Trigger_cli | Trigger_manual | Trigger_restore_production _ -> "manual"

(* CliUpdate::pending (the `codex update` daemon half):
   from_environment NotFound -> None silently; other errors
   propagate (deferred, section 3).  allowed(): not a stable
   standalone release and not a managed release -> None
   silently; pinned/outside-stable, auto-updates disabled, or
   managed policy disables -> diagnostic "Skipping the
   background server update because {reason}." (stderr for
   the lifecycle caller) and None.  Windows elevated prints
   "Skipping the background server update. Run it from a
   non-elevated terminal." and None. *)
let cli_update_skip_reasons =
  [
    "the installed version is pinned or outside the stable channel";
    "automatic updates are disabled";
    "managed policy disables updates";
  ]

let cli_update_skip_message reason =
  Printf.sprintf "Skipping the background server update because %s." reason

let cli_update_elevated_skip_message =
  "Skipping the background server update. Run it from a non-elevated \
   terminal."

let cli_update_skipped_display = "daemon update skipped"
(* CliUpdateSkipped is an internal sentinel: run() maps it to
   Ok(None) so a re-check race never masks the CLI update. *)

(* Manual request protocol (manual_update::request): connect
   to the manual-update socket; on failure take the operation
   lock, re-check, and either return the unsupported output
   (unsupported install, or an unmanaged server already owns
   the socket), or stop the old updater and start a one-shot
   pid-update-loop from the current executable (with a
   restore-release authority when the selection is not stable
   standalone), waiting up to 30s for it to accept.  The
   request is the 7 bytes "update\n"; the response is a JSON
   Result<UpdateOutput, String> capped at 16 KiB.  An empty
   response (one-shot updater exited mid-request) retries
   against a successor for up to 30s, then bails "daemon
   updater disconnected before responding"; a replacement
   that never appears bails "timed out waiting for the
   replacement daemon updater" / "...for the daemon updater
   to accept a manual request".  PermissionDenied is not
   retried.  A malformed response contexts "invalid response
   from daemon updater"; an Err payload becomes the anyhow
   error verbatim (the updater sent format!("{err:#}"), one
   line, chain flattened).  An Unsupported answer from a
   supported install replaces the updater under the lock and
   retries once through the loop. *)
let manual_update_request_bytes = "update\n"
let manual_update_check_bytes = "check?\n"
(* Same 7-byte frame; older workers discard unknown requests.
   "check?\n" only advances the first scheduled check. *)

let manual_update_max_response_bytes = 16 * 1024
let manual_update_wait_secs = 30
let manual_update_poll_ms = 50
let manual_update_handle_read_timeout_secs = 5

let manual_update_timeout_messages =
  [
    "timed out waiting for the replacement daemon updater";
    "timed out waiting for the daemon updater to accept a manual request";
    "daemon updater disconnected before responding";
    "invalid response from daemon updater";
  ]

(* handle_request dispositions: non-"update\n"/"check?\n" or a
   short/timed-out read (5s) or (Windows) an elevated peer ->
   Unchanged (no reply, loop continues); "check?\n" -> Check;
   an interrupted run -> Stop after replying; Unsupported ->
   Unchanged; otherwise Continue (the loop then hands off to
   the managed updater).  The restore authority is single-use:
   the first update request consumes it and becomes
   RestoreProduction(release), later ones are Manual. *)
type request_disposition = Disposition_check | Disposition_continue
  | Disposition_unchanged | Disposition_stop

(* manual_update::run gate: unless (stable standalone, or
   RestoreProduction on a supported install) and no unmanaged
   server owns the socket, the answer is the unsupported
   output (installed/running versions probed best-effort,
   null on failure) -- exit 0 JSON, no download.  Otherwise
   update_once, then installed version is re-probed (a probe
   failure here IS an error, unlike unsupported), updated is
   release-change or content-change, running version is
   best-effort. *)
let manual_update_supported ~stable_standalone ~managed_release =
  stable_standalone || managed_release

(* update_once guard order (the download trigger proper):
   1. ensure_allowed: Cli re-checks CliUpdate::allowed
      (skip sentinel), others the managed policy.
   2. Scheduled + auto-update now disabled -> Stop, no fetch.
   3. Unstable release selection (installer mid-publication):
      Scheduled -> Continue (retry after interval), others
      bail "standalone install selection changed during the
      update".  RestoreProduction on a supported install is
      exempt.
   4. selected_release; RestoreProduction must still match
      the expected release, else "daemon selection changed;
      retry the update".
   5. fetch_installer_script (cancellation -> Stop): GET the
      install URL; transport error contexts "failed to fetch
      standalone Codex updater", body read "failed to read
      standalone Codex updater", non-success bails "standalone
      Codex updater request failed with status {status}"
      without buffering the body.  No size cap is applied to
      the script body upstream.
   6. Guard-substring checks on the fetched script: it must
      contain CODEX_INSTALL_IF_LATEST (or
      CODEX_INSTALL_IF_CURRENT for restore), else "standalone
      installer does not support {guard} guarded updates";
      a daemon-owned package root additionally requires
      CODEX_INSTALL_DAEMON_ONLY, else "installer does not
      support daemon-owned packages".  Nothing has run yet.
   7. Re-check allowed / scheduled-enabled / selection
      stability / package root unchanged ("daemon package
      root changed during the update; retry the command").
   8. run_installer_script (below).
   9. Non-scheduled: selection must now be stable standalone,
      else "installer did not select a stable latest release;
      retry the update"; unstable selection again -> Continue.
  10. Restart-if-running loop: Busy retries every 50ms;
      AlreadyCurrent (binary-or-version mode) verifies the
      selection did not change under it ("managed daemon
      changed during the update; retry"); NotReady is a
      scheduled no-op only in binary-or-version mode, else
      non-scheduled bails "managed daemon could not restart;
      retry when it is ready" and scheduled stops/continues
      by stability. *)
let installer_url_unix = "https://chatgpt.com/codex/install.sh"
let installer_url_windows = "https://chatgpt.com/codex/install.ps1"

let installer_guard_of_trigger = function
  | Trigger_restore_production _ -> "CODEX_INSTALL_IF_CURRENT"
  | Trigger_scheduled | Trigger_cli | Trigger_manual ->
      "CODEX_INSTALL_IF_LATEST"

let installer_guard_missing_message guard =
  Printf.sprintf "standalone installer does not support %s guarded updates"
    guard

let installer_daemon_only_guard = "CODEX_INSTALL_DAEMON_ONLY"
let installer_daemon_only_missing_message =
  "installer does not support daemon-owned packages"

let update_once_error_messages =
  [
    "standalone install selection changed during the update";
    "daemon selection changed; retry the update";
    "daemon package root has no Codex home";
    "daemon package root changed during the update; retry the command";
    "installer did not select a stable latest release; retry the update";
    "managed daemon changed during the update; retry";
    "managed daemon could not restart; retry when it is ready";
    "daemon settings path has no Codex home";
    "managed release has no name";
  ]

(* run_installer_script presentation: the script is fed on
   stdin to /bin/sh -s (Unix, own process group) or Windows
   PowerShell -NoLogo -NoProfile -NonInteractive
   -ExecutionPolicy Bypass reading stdin (SystemRoot must be
   set and absolute: "SystemRoot is not set" / "SystemRoot
   must be absolute").  stdout is /dev/null -- installer
   progress is NEVER shown; stderr is captured into a 2 KiB
   tail and surfaced ONLY on non-zero exit, trimmed, as
   "standalone Codex updater exited with status {status}:\n
   {tail}" (or without the tail when empty), after a 1s drain
   wait.  Spawn/stdin/wait failures context "failed to invoke
   standalone Codex updater" / "failed to pass standalone
   Codex updater to shell" / "failed to wait for standalone
   Codex updater".  Environment: CODEX_HOME, CODEX_RELEASE=
   latest, CODEX_NON_INTERACTIVE=1, CODEX_INSTALL_IF_LATEST /
   CODEX_INSTALL_IF_CURRENT (1/0 by mode),
   CODEX_UPDATE_FROM_RELEASE=<previous release>,
   CODEX_INSTALL_DEFER_SELECTION (1 only for migration),
   CODEX_INSTALL_DAEMON_ONLY (1 iff daemon-owned root).  The
   Cli trigger runs from a fresh tempdir (cwd "/" on Unix
   with TMPDIR pointed at it) so project config cannot
   influence the installer.  Cancellation (Unix) SIGTERMs the
   process group, waits 2s, SIGKILLs, and removes
   install.lock.d only when its recorded owner is the
   still-unreaped shell pid. *)
let installer_stderr_tail_bytes = 2 * 1024
let installer_stderr_drain_timeout_secs = 1
let installer_cancel_grace_secs = 2

type installer_mode = Installer_update | Installer_restore | Installer_migration

let installer_env ~mode ~previous_release ~daemon_owned_root ~codex_home =
  let latest_guard, current_guard, previous, defer =
    match mode with
    | Installer_update -> ("1", "0", previous_release, "0")
    | Installer_restore -> ("0", "1", previous_release, "0")
    | Installer_migration -> ("0", "0", "", "1")
  in
  [
    ("CODEX_HOME", codex_home);
    ("CODEX_INSTALL_DEFER_SELECTION", defer);
    ("CODEX_INSTALL_DAEMON_ONLY", if daemon_owned_root then "1" else "0");
    ("CODEX_RELEASE", "latest");
    ("CODEX_NON_INTERACTIVE", "1");
    ("CODEX_INSTALL_IF_LATEST", latest_guard);
    ("CODEX_INSTALL_IF_CURRENT", current_guard);
    ("CODEX_UPDATE_FROM_RELEASE", previous);
  ]

let installer_exit_message ~status ~stderr_tail =
  let detail = String.trim stderr_tail in
  if detail = "" then
    Printf.sprintf "standalone Codex updater exited with status %s" status
  else
    Printf.sprintf "standalone Codex updater exited with status %s:\n%s"
      status detail

let installer_fetch_status_message status =
  Printf.sprintf "standalone Codex updater request failed with status %d"
    status

(* Scheduled loop timing (run_with_http): initial delay 5min
   when no restore is pending, no managed handoff is needed
   and auto-update is enabled; else 15s.  A "check?\n" during
   the initial delay advances the first check to now.  Policy
   unavailable -> diagnostic "warning: daemon update policy
   is unavailable; retrying", retry in 60s; policy forbids or
   auto-update disabled -> loop exits silently.  Settings
   load failure -> retry in 60s.  After a manual update with
   auto-update disabled, queued requests drain for 100ms then
   the loop exits.  Handoff to the managed updater: identity
   match -> continue on the settings interval (60s floor
   argument); unsupported managed binary -> stop; adoption
   failure warns "warning: failed to refresh managed
   updater: {err:#}" (stderr log) and retries in 30s.
   Scheduled update failures are diagnostics only -- the loop
   never prints them to a user terminal and keeps its
   interval.  request_background_update_check (TUI startup):
   no-op unless auto-update enabled, stable standalone and a
   managed backend is running; launches the updater at most
   once, sends "check?\n", 30s deadline, connection-refused
   backoff doubling to 1s, shutdown cancels silently. *)
let scheduled_initial_delay_secs = 5 * 60
let scheduled_handoff_delay_secs = 15
let scheduled_policy_retry_secs = 60
let scheduled_settings_retry_secs = 60
let scheduled_handoff_retry_secs = 30
let manual_drain_ms = 100
let background_check_deadline_secs = 30

let scheduled_policy_unavailable_diagnostic =
  "warning: daemon update policy is unavailable; retrying"

(* Migration (legacy standalone -> dedicated package, explicit
   update only): fetch, require CODEX_INSTALL_DEFER_SELECTION
   in the script else "the published installer does not
   support daemon migration yet; the legacy installation was
   left unchanged" (nothing mutated), print "Preparing the
   daemon update in {root}..." (stderr), run installer in
   migration mode, then verify the prepared release
   (".migration-current", auto-update-version marker, version
   prefix, pid-update-loop --check-package-ownership support:
   "the latest production release does not support daemon
   migration yet; the legacy daemon was left running"),
   cut over by renaming pending -> current (context "failed
   to select the new daemon package; retry the update"),
   restart if it was running ("daemon migrated but could not
   start; retry with `codex app-server daemon start`" /
   "...is not ready; ..."), updater-start failure is only a
   stderr warning.  Success message: daemon_message_migrated,
   status always Updated. *)
let migration_prepare_line root =
  Printf.sprintf "Preparing the daemon update in %s..." root

let migration_error_messages =
  [
    "the published installer does not support daemon migration yet; the \
     legacy installation was left unchanged";
    "installer did not prepare a daemon package";
    "prepared release has no name";
    "installer did not prepare a latest-channel daemon package";
    "prepared daemon version does not match its release";
    "the latest production release does not support daemon migration \
     yet; the legacy daemon was left running";
    "failed to select the new daemon package; retry the update";
    "daemon migrated but could not start; retry with `codex app-server \
     daemon start`";
    "daemon migrated but is not ready; retry with `codex app-server \
     daemon start`";
  ]

(* prepare_install (--from-cli body): guard order is platform/
   elevation, policy, settings, then prepare_from_package:
   package-location stability, unmanaged-server refusal ("app
   server is running but is not managed by codex app-server
   daemon"), repair guards ("stop the daemon with `codex
   app-server daemon stop` before repairing its package",
   "cannot replace {current}; move the incomplete selection
   aside before retrying"), complete-package requirement
   ("this CLI has no complete local package; install a
   packaged Codex CLI or use the standalone installer"),
   CODEX_HOME outside the source package, manifest target/
   entrypoint match ("the CLI package does not match this
   platform or executable"), validate_package (required files
   codex-package.json, entrypoint, codex-code-mode-host,
   codex-path/rg, Linux codex-resources/bwrap, Windows
   command-runner + sandbox-setup; missing -> "local Codex
   package is missing {name}; reinstall the CLI or use the
   standalone installer", non-executable -> "local Codex
   package file {name} is not executable; ..."), confirmation
   (section 4; installed-version probe capped at 5s,
   best-effort), then under both locks: selection/running
   state re-checks ("daemon selection changed while awaiting
   confirmation; retry the command" / "daemon running state
   changed while awaiting confirmation; retry the command"),
   staged copy + digest equality ("the CLI package changed
   while preparing the daemon or differs from the running
   executable"), stable version/binary match ("the CLI
   package version does not match its executable"), existing
   release digest refusal ("an existing daemon release has
   different contents; refusing to overwrite it"), publish,
   restart if running ("daemon package selected but could
   not start; retry with `codex app-server daemon start`").
   Missing-mode (initial start) instead prints diagnostic
   "Installing daemon from CLI version {version} into
   {root}..." and never confirms.  Release naming: stable +
   missing -> "{version}-{target}", otherwise
   "local-{digest}-{target}" (digest = blake3 tree hash;
   package_tree rejects escaping links "package link escapes
   its root", directory links "package contains a directory
   link", other types "package contains an unsupported
   file").  platform_target wording: "unsupported packaged
   daemon platform {os}/{arch}". *)
let prepare_install_error_messages =
  [
    "daemon package location changed; retry the command";
    "app server is running but is not managed by codex app-server daemon";
    "stop the daemon with `codex app-server daemon stop` before \
     repairing its package";
    "daemon selection changed; retry the command";
    "this CLI has no complete local package; install a packaged Codex \
     CLI or use the standalone installer";
    "CODEX_HOME must be outside the source CLI package";
    "the CLI package does not match this platform or executable";
    "daemon selection changed while awaiting confirmation; retry the \
     command";
    "daemon running state changed while awaiting confirmation; retry \
     the command";
    "the CLI package changed while preparing the daemon or differs \
     from the running executable";
    "invalid WinGet voice manifest checksums";
    "WinGet voice manifest is missing the CLI checksum";
    "the CLI package version does not match its executable";
    "the daemon or updater is starting or running; both must be \
     stopped before repairing the package";
    "daemon selection or socket ownership changed while preparing its \
     package; retry the command";
    "an existing daemon release has different contents; refusing to \
     overwrite it";
    "daemon package location or socket ownership changed while \
     preparing its package; retry the command";
    "daemon package selected but could not start; retry with `codex \
     app-server daemon start`";
    "package link escapes its root";
    "package contains a directory link";
    "package contains an unsupported file";
  ]

let validate_package_missing_message name =
  Printf.sprintf
    "local Codex package is missing %s; reinstall the CLI or use the \
     standalone installer"
    name

let validate_package_not_executable_message name =
  Printf.sprintf
    "local Codex package file %s is not executable; reinstall the CLI \
     or use the standalone installer"
    name

let unsupported_packaged_platform_message ~os ~arch =
  Printf.sprintf "unsupported packaged daemon platform %s/%s" os arch

(* managed_install: package_root is packages/app-server-daemon
   when it has a current selection or auto-update marker, else
   legacy packages/standalone.  managed_codex_version runs
   "{bin} --version" and parses "codex-cli {version}";
   malformed output -> "managed Codex version output was
   malformed", spawn failure contexts "failed to invoke
   managed Codex binary {bin}", non-zero exit "managed Codex
   binary {bin} exited with status {status}", non-UTF8
   "managed Codex version was not utf-8: {bin}".  Capability
   probes (supports_daemon_command) run "app-server daemon
   {args}" with null stdio and a 5s timeout, success only.
   Executable identity is a blake3 digest (+ path
   digest); same_contents compares digests only. *)
let managed_version_malformed_message =
  "managed Codex version output was malformed"

(* ============================================================ *)
(* 6. Doctor update probe presentation                          *)
(* ============================================================ *)

(* run_doctor order: hidden --probe-filesystem-path exits with
   the probe code before config load or any output.  Otherwise
   the report is built (progress on stderr when interactive
   and not --json), rendered to stdout (pretty redacted JSON
   with --json, else the human report via print! with no
   extra newline), and only then, when overall status is
   Fail, process::exit(1) -- silently, the report already
   printed.  Warning overall still exits 0.  A JSON
   serialisation error is anyhow exit 1 with no report. *)
type doctor_outcome =
  | Doctor_probe_exit of int
  | Doctor_report of { overall_fail : bool; rendered : string }

let doctor_presentation = function
  | Doctor_probe_exit code -> { lines = []; exit_code = code }
  | Doctor_report { overall_fail; rendered } ->
      {
        lines = [ stdout_line rendered ];
        exit_code = (if overall_fail then 1 else 0);
      }

(* updates_check runs inside the config-ok join! arm (label
   "updates"), after config/auth in report order:
   system, endpoint protection, installation, runtime, search,
   disk, [dev drive], config, auth, updates, network,
   websocket, MCP, sandbox, terminal, git, terminal title,
   state, thread inventory, app-server, filesystem paths
   (awaited before the join, inserted after sandbox),
   provider reachability, then desktop checks appended last.
   The config-error arm has NO updates check at all.
   --network-only runs only the network set (no updates). *)
let doctor_full_check_order =
  [
    "system"; "endpoint protection"; "installation"; "runtime"; "search";
    "disk"; "config"; "auth"; "updates"; "network"; "websocket"; "MCP";
    "sandbox"; "filesystem paths"; "terminal"; "git"; "terminal title";
    "state"; "thread inventory"; "app-server"; "provider reachability";
    "desktop";
  ]

(* Probe semantics (doctor/updates.rs; check construction in
   Codex_doctor.updates_check_from_inputs): details order is
   check-on-startup, update action label, version-cache block
   (path, cached latest / last checked / dismissed, or
   missing/parse/read line), npm-not-inspected line when
   npm-managed, then the live probe result.  The probe is a
   single GET with User-Agent codex-doctor/{version}, 5s
   timeout, 1 MiB body cap: Homebrew installs read the cask
   API version field, everything else the GitHub latest
   release tag (must strip "rust-v", else "failed to parse
   latest tag {tag}").  Non-success is "HTTP {status}"
   (407 included, no special case here), oversize is
   "version response exceeds size limit", timeout is
   "version request timed out".  Success appends "latest
   version: {v}" and the newer/not-older status line (strict
   three-component compare; unparseable either side counts as
   not older).  Failure appends "latest version probe: {err}"
   and raises the row to Warning at most -- it never fails
   doctor by itself, and the summary stays "update
   configuration is locally consistent" either way.  No
   package manager or PATH helper is ever executed and
   nothing is downloaded beyond the metadata body. *)
let doctor_version_probe_timeout_secs = 5
let doctor_version_probe_max_bytes = 1024 * 1024
let doctor_github_latest_url =
  "https://api.github.com/repos/openai/codex/releases/latest"

let doctor_homebrew_cask_url = "https://formulae.brew.sh/api/cask/codex.json"
let doctor_version_file_name = "version.json"
let doctor_updates_summary = "update configuration is locally consistent"

let doctor_probe_error_messages =
  [
    "version response exceeds size limit";
    "version request timed out";
  ]

let doctor_probe_http_error status = Printf.sprintf "HTTP %s" status
(* status renders as e.g. "407 Proxy Authentication Required". *)

(* append_desktop_update (macOS/Windows only, after the main
   checks, before desktop checks are appended; 2s deadline
   shared): a staged Sparkle bundle newer than installed
   appends ready-to-install lines to updates.status; the
   manifest GET appends its reachable line to
   network.provider_reachability (not updates), Windows 404
   over HTTPS is reachable/no-update, a non-HTTPS redirect
   errors "update manifest redirected to a non-HTTPS URL",
   407 errors "proxy authentication required (HTTP 407)".
   A Windows Store manifest with a newer build appends
   available lines to updates.status; manifest errors raise
   updates.status to Warning with "desktop update manifest:
   {err}".  A probe failure appends "{url} {err} (optional)"
   to reachability, raises it Ok->Warning with summary
   "desktop update and runtime CDN is unreachable" and a
   warning issue (remedy host depends on the URL host).  The
   display URL strips the query string.  On Linux none of
   this runs. *)
let doctor_desktop_probe_deadline_secs = 2
let doctor_desktop_unreachable_summary =
  "desktop update and runtime CDN is unreachable"

(* ============================================================ *)
(* 7. Debug command download triggers and output order          *)
(* ============================================================ *)

(* All debug subcommands reject root --remote first (names in
   section 1), before config load or any fetch.  Runtime
   errors are anyhow exit 1; success output is stdout only.
   - models --bundled: bundled catalog JSON, compact
     (serde_json::to_writer) + newline; NO config load, auth
     or network, root -c overrides are not even parsed.
   - models: parse root -c, build config, auth manager with
     api-key env enabled, runtime-auth manager only when no
     model_catalog override and RuntimeAgentInstances is on,
     raw catalog with RefreshStrategy::OnlineIfUncached
     (fetch only when uncached), compact JSON + newline.
     A refresh failure inside the manager degrades to the
     cached/bundled catalog per manager semantics (effects
     section); config/auth errors bail before any output.
   - prompt-input: loader overrides, root -c (+ web_search
     live appended last), config, images (shared then
     command) before the prompt text (CRLF normalised),
     extension registry, build_prompt_input, pretty JSON +
     newline.  No model request, no catalog download (disk
     catalog settings).
   - trace-reduce (hidden): replay_bundle first, pretty JSON
     serialised, written to --output or TRACE_BUNDLE/
     state.json, then the output path printed on stdout.
     A replay error writes nothing and prints nothing.
   - clear-memories (hidden): config, clear SQLite memory
     data, clear memory roots, then one stdout line
     "Cleared memory state from {db}. Cleared memory
     directories under {home}." or "No memories db found at
     {db}. Cleared memory directories under {home}.".
   - app-server send-message-v2: local app-server round trip;
     presentation owned by the appserver track. *)
type debug_command =
  | Debug_models_bundled
  | Debug_models_online
  | Debug_prompt_input
  | Debug_trace_reduce
  | Debug_clear_memories
  | Debug_app_server_send_message

let debug_trigger = function
  | Debug_models_online -> Trigger_model_catalog_refresh
  | Debug_models_bundled | Debug_prompt_input | Debug_trace_reduce
  | Debug_clear_memories | Debug_app_server_send_message ->
      Trigger_none

let debug_clear_memories_line ~cleared_db ~memories_path ~codex_home =
  (if cleared_db then
     Printf.sprintf "Cleared memory state from %s." memories_path
   else Printf.sprintf "No memories db found at %s." memories_path)
  ^ Printf.sprintf " Cleared memory directories under %s." codex_home

let debug_trace_reduce_default_output trace_bundle =
  trace_bundle ^ "/state.json"

(* ============================================================ *)
(* 8. Plugin / marketplace download + verification presentation *)
(* ============================================================ *)

(* Signature-verification presentation rule: success and
   not-required are SILENT on the CLI -- no "verified" line in
   human or JSON output, in any command.  The outcome exists
   only in telemetry (archive_verification event, warn log
   "plugin archive verification failed" via tracing, not
   stdout/stderr) and in failure: install_remote_plugin
   returns the bundle error, whose Display is
   "plugin `{id}` version `{version}` failed archive
   verification: {failure display}" (feedback_bundle
   Archive_verification variant), presented as the anyhow
   chain "Error: ..." on stderr, exit 1, with no partial
   success output and no JSON.  Download failures present
   the same way with their bundle_install_error_display
   wording (host-only URLs; the credential-bearing download
   URL never prints).  Verification order (digest before key
   fetch) and the 12-failure taxonomy are in
   codex_cli_feedback_bundle.ml section 10. *)
let verification_success_is_silent = true

let archive_verification_error_line ~plugin_id ~version failure =
  Printf.sprintf "plugin `%s` version `%s` failed archive verification: %s"
    plugin_id version
    (Codex_cli_feedback_bundle.archive_verification_failure_display failure)

(* plugin add sequence: parse selection (clap/anyhow errors
   before config), load context (config context "failed to
   load configuration", auth, manager; remote-catalog manager
   only when plugins enabled + backend auth + marketplace
   unqualified-or-global), then:
   - remote global: catalog fetch PreferFreshCache; if the
     catalog came from cache AND the plugin is absent,
     ForceRefetch once; resolve exactly one (not-found /
     multiple bails); install_remote_plugin (bundle download
     + verification + stage/install) wrapped in archive-
     verification telemetry; output only after success.
   - configured: find exactly one marketplace root containing
     the plugin (snapshot issues bail first), install_plugin,
     output only after success.
   Human output: "Added plugin `{name}` from marketplace
   `{mkt}`." then "Installed plugin root: {path}" (stdout).
   JSON: pretty JsonPluginAddOutput (pluginId, name,
   marketplaceName, version, installedPath, authPolicy) +
   newline, no human lines.  Any failure: anyhow exit 1,
   stdout empty (the catalog-fetch warning below is the one
   stderr exception, and only for unqualified list). *)
let plugin_add_steps ~remote =
  if remote then
    [
      "parse_plugin_selection";
      "load_plugin_command_context";
      "fetch_remote_marketplaces(PreferFreshCache)";
      "fetch_remote_marketplaces(ForceRefetch) if cache used and plugin absent";
      "resolve_remote_plugin";
      "install_remote_plugin (download, verify, stage, install) under \
       archive-verification telemetry";
      "print add output";
    ]
  else
    [
      "parse_plugin_selection";
      "load_plugin_command_context";
      "find_marketplace_for_plugin";
      "install_plugin";
      "print add output";
    ]

(* plugin list sequence: context, curated-fallback decision,
   remote fetch (GlobalInventory for --json, Global for
   human; PreferFreshCache), configured listing (context
   "failed to list marketplace plugins"), snapshot-issue bail
   ("failed to load configured marketplace snapshot(s):\n
   - `{name}` at {path}: {message}" lines), merge configured
   then remote, filter by --marketplace, render.  Fetch
   failure presentation depends on qualification: unqualified
   prints "Warning: failed to list remote marketplace
   plugins: {err}" to stderr and continues with the local
   listing (exit still 0); a named remote-global marketplace
   propagates with context "failed to list remote marketplace
   plugins" (anyhow chain, exit 1, no table).  Disabled
   plugins / non-backend auth are likewise silent-empty
   unqualified and errors when named ("remote plugins are
   not enabled" / "chatgpt authentication required for
   remote plugin catalog").  Rendering: JSON pretty
   {installed, available} (available only with --available,
   which clap requires --json for); human tables per
   marketplace ("Marketplace `{name}`", root path or "Remote
   catalog", blank line, PLUGIN/STATUS/VERSION/SOURCE), or
   "No plugins found in marketplace `{name}`." / "No
   marketplace plugins found.".  BrokenPipe during render or
   flush is success exit 0.  Table/JSON renderers:
   Codex_cli_effect_decisions.render_plugin_list_human / plugin_list_json. *)
let plugin_list_fetch_warning err =
  Printf.sprintf "Warning: failed to list remote marketplace plugins: %s" err

let plugin_list_fetch_error_context = "failed to list remote marketplace plugins"
let plugin_remote_not_enabled_message = "remote plugins are not enabled"

let plugin_remote_auth_required_message =
  "chatgpt authentication required for remote plugin catalog"

(* plugin remove sequence: parse selection, parse overrides,
   load config DIRECTLY (Config::load_with_cli_overrides, not
   the cloud-config builder add/list use; same "failed to
   load configuration" context), context, then remote arm:
   plugins-enabled ensure, rebuild installed marketplaces,
   resolve, uninstall_remote_plugin, and a cache_removal_error
   is returned as the command error AFTER the uninstall
   succeeded -- no success line, exit 1.  Local arm:
   uninstall_plugin.  Success human: "Removed plugin `{name}`
   from marketplace `{mkt}`."; JSON pretty {pluginId, name,
   marketplaceName}. *)
let plugin_remove_cache_error_is_command_error = true

(* MarketplaceCli::run: cloud-config builder, build config
   ONCE before dispatch (a config error bails before any
   subcommand body or fetch), then add/list/upgrade/remove.
   - add: add_marketplace (git clone/fetch for Git sources)
     then JSON pretty {marketplaceName, installedRoot,
     alreadyAdded} or human "Added marketplace `{name}` from
     {source}." / "Marketplace `{name}` is already added
     from {source}." + "Installed marketplace root: {root}".
   - list: discover (context "failed to list plugin
     marketplaces"), merge snapshot issues + load errors
     (deduped by path, snapshot issues first), any issue
     bails "failed to load marketplace(s):\n- ..." BEFORE
     JSON/table output; empty human "No plugin marketplaces
     in scope."; table MARKETPLACE/ROOT deduped by root.
   - upgrade: manager upgrade on a blocking thread (config
     reload closure for post-upgrade layers); presentation
     below.  A join error or manager error string bails
     before any per-marketplace line.
   - remove: remove_marketplace then JSON {marketplaceName,
     installedRoot|null} or "Removed marketplace `{name}`."
     plus "Removed installed marketplace root: {root}" only
     when a root was removed. *)
let marketplace_config_built_before_dispatch = true

(* Upgrade presentation, both modes: every per-marketplace
   error prints "Failed to upgrade marketplace `{name}`:
   {message}" to stderr FIRST, in outcome order; if any
   failed, bail "{n} upgrade failure(s) occurred." (anyhow
   exit 1) and the success payload -- human summary AND the
   JSON object (whose errors array is therefore never seen
   non-empty on stdout) -- is NOT printed, even for the
   marketplaces that upgraded.  All-success human: selected
   empty -> "No configured Git marketplaces to upgrade.";
   none upgraded -> "Marketplace `{name}` is already up to
   date." / "All configured Git marketplaces are already up
   to date."; upgraded named -> "Upgraded marketplace
   `{name}` to the latest configured revision." + one
   "Installed marketplace root: {root}" per root; upgraded
   all -> "Upgraded {n} marketplace(s)." + root lines.
   All-success JSON: pretty {selectedMarketplaces,
   upgradedRoots, errors: []}. *)
type marketplace_upgrade_outcome = {
  selected : string list;
  upgraded_roots : string list;
  errors : (string * string) list; (* marketplace, message *)
}

let marketplace_upgrade_presentation ~json ~marketplace_name outcome =
  let error_lines =
    List.map
      (fun (name, message) ->
        stderr_line
          (Printf.sprintf "Failed to upgrade marketplace `%s`: %s" name
             message))
      outcome.errors
  in
  if outcome.errors <> [] then
    presentation_anyhow_error ~prior:error_lines
      [
        Printf.sprintf "%d upgrade failure(s) occurred."
          (List.length outcome.errors);
      ]
  else if json then
    let quoted values =
      "["
      ^ String.concat ","
          (List.map
             (fun v -> "\"" ^ Codex_cli_effect_decisions.json_escape v ^ "\"")
             values)
      ^ "]"
    in
    presentation_ok
      [
        stdout_line
          (Printf.sprintf
             "{\"selectedMarketplaces\":%s,\"upgradedRoots\":%s,\"errors\":[]}"
             (quoted outcome.selected) (quoted outcome.upgraded_roots));
      ]
  else
    let root_lines =
      List.map
        (fun root ->
          stdout_line (Printf.sprintf "Installed marketplace root: %s" root))
        outcome.upgraded_roots
    in
    let headline =
      if outcome.selected = [] then
        "No configured Git marketplaces to upgrade."
      else if outcome.upgraded_roots = [] then
        match marketplace_name with
        | Some name ->
            Printf.sprintf "Marketplace `%s` is already up to date." name
        | None -> "All configured Git marketplaces are already up to date."
      else
        match marketplace_name with
        | Some name ->
            Printf.sprintf
              "Upgraded marketplace `%s` to the latest configured revision."
              name
        | None ->
            Printf.sprintf "Upgraded %d marketplace(s)."
              (List.length outcome.upgraded_roots)
    in
    presentation_ok (stdout_line headline :: root_lines)
(* JSON above is the compact shape; upstream prints pretty
   JSON (serde_json::to_string_pretty) -- field order and
   content are as shown, whitespace is the pretty renderer's. *)

(* Exit-code summary for this whole surface: clap 2 (parse,
   including --yes without --from-cli, --available without
   --json, unknown subcommand/flag, invalid value); anyhow 1
   (every runtime Err above, chain on stderr); silent 1
   (doctor Fail report, fatal TUI exit); 0 success including
   doctor Warning, daemon Unsupported JSON, declined
   --from-cli confirmation, plugin list BrokenPipe and
   unqualified remote-fetch warning, pid-update-loop
   ownership probe. *)
let surface_exit_codes =
  [
    ("clap parse/validation error", 2);
    ("anyhow runtime error", 1);
    ("doctor overall Fail (report printed)", 1);
    ("fatal TUI exit (update not run)", 1);
    ("success / warning / unsupported / cancelled", 0);
  ]
