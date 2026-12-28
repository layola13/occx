(* Daemon presentation semantics, round 13.

   Upstream: codex-rs/tui at 52baeae, src/app/daemon_menu.rs
   (verify_managed_daemon, open_daemon_menu,
   confirm_daemon_restart, confirm_daemon_update),
   src/daemon_recovery.rs (recovery_view + check selection
   mapping), src/daemon_startup.rs (exclusion /
   config_exclusion, compatibility_warning outcome mapping,
   exclusion wording constants, WSL DrvFS predicate),
   src/daemon_telemetry.rs (Launch record-once, outcome
   tags).  Presentation only: views are values (header lines
   with style, selection items with disabled state/reason/
   action), lifecycle commands are named effects; nothing
   spawns, connects, or probes, per the hard rule.  The
   daemon lifecycle itself is the app-server track's surface;
   this module pins what the TUI shows and when.

   ococ reuse (header-named, no dune dep per CONTRACT
   section 6): ococ has no daemon (single-process opencode
   replica); lib/tui_dialog.ml picker and lib/permission.ml
   Once/Always/Reject popup are the selection/confirmation
   engines at wiring.  New-written: menu/recovery/startup
   presentation state machines.  Estimate: 0 lines moved. *)

(* ---- shared presentation shapes ---- *)

type styled_line = { text : string; bold : bool; dim : bool }

let line text = { text; bold = false; dim = false }
let bold_line text = { text; bold = true; dim = false }
let dim_line text = { text; bold = false; dim = true }

type selection_item = {
  name : string;
  is_disabled : bool;
  disabled_reason : string option;
  dismiss_on_select : bool;
  require_explicit_confirmation : bool;
  action : string option; (* AppEvent name sent on select *)
}

let item ?(disabled = false) ?reason ?(confirm = false) ?action name =
  { name;
    is_disabled = disabled;
    disabled_reason = reason;
    dismiss_on_select = true;
    require_explicit_confirmation = confirm;
    action }

type selection_view = {
  header : styled_line list;
  items : selection_item list;
  kind : [ `Picker | `Confirmation ];
  initial_selected_idx : int option;
}

(* DaemonMenuHeader: Paragraph over word_wrap_lines(header,
   width); desired_height is the wrapped line count at that
   width (u16).  Wrapping is the shared wrapping engine; the
   header itself never truncates. *)
let header_desired_height ~wrap header width =
  List.length (wrap header width)

(* ---- connection / target vocabulary ---- *)

type app_server_target =
  | Embedded
  | Local_daemon of { allow_embedded_fallback : bool }
  | Remote
  | Cloud

type remote_connection = {
  version : string option;
  is_local_daemon : bool;
  is_managed_daemon : bool;
}

(* ---- verify_managed_daemon ---- *)

(* A discovered socket alone does not prove a managed daemon.
   Probe (LifecycleCommand::Version) only when the user opens
   a view offering restart -- never during startup -- and
   only when online, connected, local, and not yet verified.
   Managed := probe succeeds AND reports a backend.  A failed
   probe leaves is_managed_daemon false (not an error). *)
type verify_decision =
  | Skip_probe
  | Probe_version

let verify_decision ~offline connection =
  match connection with
  | Some c
    when (not offline) && c.is_local_daemon && not c.is_managed_daemon ->
      Probe_version
  | _ -> Skip_probe

let verify_result ~probe_ok ~backend_reported = probe_ok && backend_reported

(* ---- open_daemon_menu ---- *)

type daemon_update_source = Public_stable | This_cli

let update_source_name = function
  | Public_stable -> "Install latest public stable"
  | This_cli -> "Use this CLI build"

type menu_inputs = {
  target : app_server_target;
  connection : remote_connection option;
  policy_error : string option;
  daemon_cli_executable : string option;
  has_package : bool; (* InstallContext package_layout present *)
  offline : bool;
  restart_in_progress : bool;
}

(* Status line: only a LocalDaemon target with a connection
   reports "Running daemon: <version|unknown>"; every other
   combination (remote, cloud, embedded, disconnected) reads
   "Not connected to the local background server." -- even if
   a remote connection object exists. *)
let menu_status inputs =
  match (inputs.target, inputs.connection) with
  | Local_daemon _, Some c ->
      "Running daemon: " ^ Option.value c.version ~default:"unknown"
  | _ -> "Not connected to the local background server."

(* Unavailable guidance precedence: remote/cloud target beats
   missing CLI executable. *)
let menu_unavailable inputs =
  match inputs.target with
  | Remote | Cloud ->
      Some
        "Manage this server on its host. Local daemon updates are \
         unavailable for remote connections."
  | _ ->
      if inputs.daemon_cli_executable = None then
        Some "Run the Codex CLI to manage the daemon from this menu."
      else None

(* Menu construction, exact upstream order:
   header = [bold "Daemon"; dim status; dim policy_error?;
             dim unavailable-guidance?]
   items  = update items (only when policy allows updates;
             disabled wholesale when unavailable; ThisCli
             additionally carries a disabled_reason when there
             is no local package -- note the reason is set
             while is_disabled stays false in that branch,
             upstream quirk preserved)
            + restart item (disabled unless managed daemon
             connected, online, and no restart in flight;
             unverified local daemon gets the explanatory
             reason). *)
let open_daemon_menu inputs =
  let unavailable = menu_unavailable inputs in
  let updates_allowed = inputs.policy_error = None in
  let header =
    [ bold_line "Daemon"; dim_line (menu_status inputs) ]
    @ (match inputs.policy_error with
       | Some e -> [ dim_line e ]
       | None -> [])
    @ (match unavailable with Some g -> [ dim_line g ] | None -> [])
  in
  let update_items =
    if not updates_allowed then []
    else
      List.map
        (fun source ->
          item
            ~disabled:(unavailable <> None)
            ?reason:
              (if
                 unavailable = None && source = This_cli
                 && not inputs.has_package
               then Some "This CLI has no local package to copy"
               else None)
            ~action:
              ("ConfirmDaemonUpdate("
               ^ (match source with
                  | Public_stable -> "PublicStable"
                  | This_cli -> "ThisCli")
               ^ ")")
            (update_source_name source))
        [ Public_stable; This_cli ]
  in
  let restart_disabled =
    (not
       (match inputs.connection with
        | Some c -> c.is_managed_daemon
        | None -> false))
    || inputs.offline || inputs.restart_in_progress
  in
  let restart_reason =
    match inputs.connection with
    | Some c when c.is_local_daemon && not c.is_managed_daemon ->
        Some
          "Codex hasn't verified it manages this server. Restart it \
           where it was started."
    | _ -> None
  in
  { header;
    items =
      update_items
      @ [ item ~disabled:restart_disabled ?reason:restart_reason
            ~action:"ConfirmDaemonRestart" "Restart background server" ];
    kind = `Picker;
    initial_selected_idx = None }

(* ---- confirm_daemon_restart ---- *)

(* Guard: no view at all unless managed daemon connected and
   no restart already in flight (offline is NOT rechecked
   here -- the menu item was the offline gate).  Cancel is
   first (default focus), Restart requires explicit
   confirmation. *)
let confirm_daemon_restart ~connection ~restart_in_progress =
  let managed =
    match connection with Some c -> c.is_managed_daemon | None -> false
  in
  if (not managed) || restart_in_progress then None
  else
    Some
      { header =
          [ bold_line "Restart background server?";
            line "Active or queued work in other chats may be interrupted.";
            line "Codex will reconnect automatically." ];
        items =
          [ item "Cancel";
            item ~confirm:true ~action:"RunDaemonRestart" "Restart" ];
        kind = `Confirmation;
        initial_selected_idx = None }

(* ---- confirm_daemon_update ---- *)

(* Guards: no CLI executable -> no view; remote/cloud target
   -> no view.  Explanation per source, then the shared
   three-line consequence suffix; header is bold title plus
   explanation split on '\n' (lines(), so no trailing empty
   line).  ThisCli version prefers the package manifest
   version over the compiled-in CLI version. *)
let confirm_daemon_update ~target ~executable ~source ~manifest_version
    ~cli_version =
  match executable with
  | None -> None
  | Some exe -> (
      match target with
      | Remote | Cloud -> None
      | _ ->
          let explanation =
            match source with
            | Public_stable ->
                "Install the latest public stable release. Restore \
                 production updates; keep your automatic-update setting."
            | This_cli ->
                let version =
                  Option.value manifest_version ~default:cli_version
                in
                Printf.sprintf
                  "Use this CLI package v%s from %s. Copy the complete \
                   package and pin it against automatic updates."
                  version exe
          in
          let explanation =
            explanation
            ^ "\nThis may restart the daemon and interrupt active or \
               queued work.\nCodex exits to update in this terminal. \
               Relaunch it afterward."
          in
          Some
            { header =
                bold_line "Update daemon and exit Codex?"
                :: List.map line (String.split_on_char '\n' explanation);
              items =
                [ item "Cancel";
                  item ~confirm:true
                    ~action:
                      ("RunDaemonUpdate("
                       ^ (match source with
                          | Public_stable -> "PublicStable"
                          | This_cli -> "ThisCli")
                       ^ ")")
                    "Update and exit" ];
              kind = `Confirmation;
              initial_selected_idx = None })

(* Restarts use normal TUI reconnection; updates run after
   restoring the terminal (the TUI exits to update in this
   terminal).  That ordering is the module doc contract. *)
type maintenance_execution =
  | Restart_then_reconnect
  | Restore_terminal_then_update_then_exit

let execution_of = function
  | `Restart -> Restart_then_reconnect
  | `Update _ -> Restore_terminal_then_update_then_exit

(* ---- daemon_startup exclusion presentation ---- *)

let failure_hint =
  "To work without the background server, rerun the same command with \
   --no-daemon (including resume or fork and its arguments)."

let config_override_exclusion =
  "a command-line configuration override (-c, --enable, or --disable)"

let wsl_drvfs_exclusion = "a Windows-mounted WSL CODEX_HOME (DrvFS/9p)"
let oss_endpoint_exclusion = "--oss with CODEX_OSS_BASE_URL or CODEX_OSS_PORT"
let custom_oss_provider_exclusion = "--oss with a custom provider"
let gateway_sign_in_exclusion = "custom provider or gateway sign-in"

let elevated_launch_warning =
  "Running as administrator: shared background server disabled. To \
   enable it, restart Codex in a terminal without administrator \
   permissions."

(* Builtin OSS providers (ids from codex-model-provider-info;
   names pinned here, values are that crate's constants). *)
let builtin_oss_provider_ids = [ "ollama"; "lmstudio" ]
let is_builtin_oss_provider p = List.mem p builtin_oss_provider_ids

(* config_exclusion: every -c override must be one of the
   daemon-compatible shapes -- suppress_unstable_features_
   warning / tui.fullscreen_transcript booleans, a tui table
   with exactly that one boolean, a non-empty features table
   of booleans, or features.<name> (single segment) boolean.
   Anything else excludes.  Then loader overrides, strict
   config, bypass-hook-trust, in that order. *)
type override_value =
  | Bool of bool
  | Table of (string * override_value) list
  | Other

let override_compatible (key, value) =
  match key with
  | "suppress_unstable_features_warning" | "tui.fullscreen_transcript" ->
      (match value with Bool _ -> true | _ -> false)
  | "tui" -> (
      match value with
      | Table [ ("fullscreen_transcript", Bool _) ] -> true
      | _ -> false)
  | "features" -> (
      match value with
      | Table entries ->
          entries <> []
          && List.for_all (fun (_, v) -> match v with Bool _ -> true | _ -> false)
               entries
      | _ -> false)
  | _ -> (
      match String.split_on_char '.' key with
      | [ "features"; name ] when name <> "" -> (
          match value with Bool _ -> true | _ -> false)
      | _ -> false)

let config_exclusion ~overrides ~loader_overrides_default ~strict_config
    ~bypass_hook_trust =
  if not (List.for_all override_compatible overrides) then
    Some config_override_exclusion
  else if not loader_overrides_default then Some "custom configuration loader"
  else if strict_config then Some "--strict-config"
  else if bypass_hook_trust then Some "--dangerously-bypass-hook-trust"
  else None

(* exclusion precedence: --no-daemon, --oss endpoint env,
   workload identity, executor selection env, --profile, then
   config_exclusion.  First match wins; the string is the
   user-facing reason fragment. *)
type exclusion_inputs = {
  no_daemon : bool;
  oss : bool;
  oss_base_url_set : bool;
  oss_port_set : bool;
  workload_identity_selected : bool;
  exec_server_url_set : bool;
  config_profile_v2 : bool;
  overrides : (string * override_value) list;
  loader_overrides_default : bool;
  strict_config : bool;
  bypass_hook_trust : bool;
}

let exclusion inputs =
  if inputs.no_daemon then Some "--no-daemon"
  else if inputs.oss && (inputs.oss_base_url_set || inputs.oss_port_set)
  then Some oss_endpoint_exclusion
  else if inputs.workload_identity_selected then Some "workload identity"
  else if inputs.exec_server_url_set then
    Some "executor selection (CODEX_EXEC_SERVER_URL)"
  else if inputs.config_profile_v2 then Some "--profile"
  else
    config_exclusion ~overrides:inputs.overrides
      ~loader_overrides_default:inputs.loader_overrides_default
      ~strict_config:inputs.strict_config
      ~bypass_hook_trust:inputs.bypass_hook_trust

(* uses_wsl_drvfs: Linux only; requires WSL detection or
   WSL_INTEROP set, opens the nearest existing ancestor of
   CODEX_HOME, fstatfs type == 0x01021997 (DrvFS/9p).  Any
   failure along the way reads as false. *)
let drvfs_f_type = 0x0102_1997

let uses_wsl_drvfs ~linux ~is_wsl ~wsl_interop_set ~ancestor_f_type =
  linux && (is_wsl || wsl_interop_set)
  && ancestor_f_type = Some drvfs_f_type

(* ---- compatibility_warning outcome mapping ---- *)

type compatibility_error = {
  reason : string;
  restart_features : (string * bool) list option; (* BTreeMap order *)
}

let compatibility_error_display e =
  Printf.sprintf "Cannot use the shared background server: %s.\n%s" e.reason
    failure_hint

(* Requested feature overrides: explicit CLI flags only (file
   settings belong to the daemon until restart).
   PreferSearchMcp is dropped (sent per-thread), removed-stage
   features are inert, unknown names pass through as-is,
   non-boolean values drop. *)
type feature_stage = Removed_stage | Live_stage | Unknown_feature

let requested_features overrides =
  List.filter_map
    (fun (name, value, stage, is_prefer_search_mcp) ->
      if is_prefer_search_mcp then None
      else
        match stage with
        | Removed_stage -> None
        | Live_stage | Unknown_feature -> (
            match value with Bool b -> Some (name, b) | _ -> None))
    overrides

(* Managed layers (legacy managed config with no
   disabledReason, and config requirements) override CLI
   flags: requested features they mention are removed from
   the restart set.  Method-not-found on requirements read is
   tolerated (old daemon); other errors fail the check. *)
let retain_unmanaged requested ~legacy_managed_names ~required_names =
  List.filter
    (fun (name, _) ->
      (not (List.mem name legacy_managed_names))
      && not (List.mem name required_names))
    requested

(* Final retain against the daemon's reported features:
   reported-and-different (and not removed-stage) stays;
   unreported features are assumed disabled, so only a
   requested-enable stays. *)
let retain_mismatched requested reported =
  List.filter
    (fun (name, enabled) ->
      match List.find_opt (fun (n, _, _) -> n = name) reported with
      | Some (_, stage, daemon_enabled) ->
          stage <> Removed_stage && daemon_enabled <> enabled
      | None -> enabled)
    requested

(* Reason names the first (BTreeMap-ordered) mismatched
   feature; the whole mismatched map becomes restart_features. *)
let mismatch_error requested =
  match requested with
  | [] -> None
  | (name, enabled) :: _ ->
      Some
        { reason =
            Printf.sprintf "This session requires %s to be %s" name
              (if enabled then "enabled" else "disabled");
          restart_features = Some requested }

type compatibility_outcome =
  | Compatible (* Ok(None) *)
  | Warning of string (* embedded fallback, no restart features *)
  | Incompatible of compatibility_error

(* Non-LocalDaemon targets are trivially compatible.
   allow_embedded_fallback downgrades a failure to a warning
   ONLY when restart_features is None -- a feature mismatch
   always surfaces for recovery, fallback or not. *)
let compatibility_outcome ~target result =
  match target with
  | Local_daemon { allow_embedded_fallback } -> (
      match result with
      | Ok () -> Compatible
      | Error e when allow_embedded_fallback && e.restart_features = None ->
          Warning
            (Printf.sprintf "Running without the shared background server: %s."
               e.reason)
      | Error e -> Incompatible e)
  | _ -> Compatible

(* Check-step failure wordings, in pipeline order: connect
   (even with no overrides, so startup can recover from an
   unreachable daemon), read config, requirements, feature
   fetch.  Empty requested set short-circuits after connect /
   after managed-layer retain, shutting the probe client
   down either way. *)
let check_failure_wordings =
  [ "could not connect to check daemon feature settings";
    "could not read daemon configuration";
    "could not check daemon configuration requirements";
    "daemon feature check was interrupted" ]

(* ---- daemon_recovery presentation ---- *)

(* recovery_view: title depends on restart_features presence;
   reason paragraph wraps with trim:false; feature list shows
   at most 3 entries ("  name = bool", dim) plus "  and N
   more".  Items: run-without (0), restart (1, explicit
   confirmation, "(recommended)" suffix only when restartable,
   disabled with reason otherwise), Cancel (2) -- and the
   initial selection is Cancel (index 2), never the
   destructive or fallback choice. *)
let recovery_view issue ~managed_daemon =
  let can_restart = managed_daemon && issue.restart_features <> None in
  let header =
    [ bold_line
        (if issue.restart_features <> None then
           "Background server has incompatible feature settings"
         else "Cannot use the background server");
      line issue.reason ]
    @ (match issue.restart_features with
       | None -> []
       | Some features ->
           let shown, rest =
             let rec take n = function
               | [] -> ([], [])
               | l when n <= 0 -> ([], l)
               | h :: t ->
                   let a, b = take (n - 1) t in
                   (h :: a, b)
             in
             take 3 features
           in
           [ line
               "These settings persist and can disable functionality for \
                other clients. Restart may interrupt active or queued \
                work.";
             line "Restart will use these shared feature settings:" ]
           @ List.map
               (fun (name, enabled) ->
                 dim_line (Printf.sprintf "  %s = %b" name enabled))
               shown
           @ (if rest <> [] then
                [ dim_line (Printf.sprintf "  and %d more" (List.length rest)) ]
              else []))
  in
  { header;
    items =
      [ item "Run without daemon this time";
        item ~confirm:true ~disabled:(not can_restart)
          ?reason:
            (if not managed_daemon then
               Some "This server is not managed by Codex."
             else if issue.restart_features = None then
               Some "Restart cannot resolve this compatibility check."
             else None)
          (if can_restart then "Restart with these settings (recommended)"
           else "Restart with these settings");
        item "Cancel" ];
    kind = `Picker;
    initial_selected_idx = Some 2 }

(* check() selection mapping: 0 = run without (warning with
   reason), 1+managed+features = restore terminal, disable
   raw mode, restart_with_features, then exactly ONE more
   compatibility check (never a loop); anything else
   (Cancel, Ctrl-C/D, stream end, unrestartable 1) = the
   original CompatibilityError.  Non-terminal stdin/stdout
   skips the view entirely with the same error.  Managed
   probe is re-run before the view only when unmanaged and
   restart_features present. *)
type recovery_action =
  | Run_without_daemon of string
  | Restart_then_recheck
  | Fail_with_issue
  | Fail_non_terminal

let recovery_action ~stdin_tty ~stdout_tty ~selection ~managed_daemon issue =
  if not (stdin_tty && stdout_tty) then Fail_non_terminal
  else
    match selection with
    | Some 0 ->
        Run_without_daemon
          (Printf.sprintf "Running without the shared background server: %s."
             issue.reason)
    | Some 1 when managed_daemon && issue.restart_features <> None ->
        Restart_then_recheck
    | _ -> Fail_with_issue

let recovery_probe_needed ~managed_daemon issue =
  (not managed_daemon) && issue.restart_features <> None

(* Restart failure wording: "{err:#}\n{FAILURE_HINT}". *)
let restart_failure_display err = err ^ "\n" ^ failure_hint

(* ---- daemon_telemetry presentation ---- *)

(* Launch<F>: record exactly once; dropping unrecorded
   records "unconfirmed" so launch observations survive setup
   failures. *)
type launch_recorder = { mutable pending : bool; mutable recorded : string option }

let make_launch_recorder () = { pending = true; recorded = None }

let launch_record r mode =
  if r.pending then begin
    r.pending <- false;
    r.recorded <- Some mode
  end;
  Option.value r.recorded ~default:"unconfirmed"

let launch_drop r =
  if r.pending then begin
    r.pending <- false;
    r.recorded <- Some "unconfirmed"
  end

type lifecycle_status =
  | Started
  | Already_running
  | Restarted
  | Stopped
  | Not_running
  | Running

(* record_attempt outcome tag: only the three start outcomes
   are confirmed; stop/status outcomes and any error read
   "unconfirmed"/"failed".  Counter codex.daemon.start += 1
   with settings tags + initiation_source=tui_auto_start +
   outcome (+ failure tags on error). *)
let attempt_outcome = function
  | Ok Started -> "started"
  | Ok Already_running -> "already_running"
  | Ok Restarted -> "restarted"
  | Ok (Stopped | Not_running | Running) -> "unconfirmed"
  | Error _ -> "failed"

let attempt_tags ~settings_tags ~failure_tags result =
  settings_tags
  @ [ ("initiation_source", "tui_auto_start");
      ("outcome", attempt_outcome result) ]
  @ (match result with Error _ -> failure_tags | Ok _ -> [])

let daemon_start_counter = "codex.daemon.start"
