(* Daemon / remote-control presentation, round 18.

   Upstream (52baeae): daemon_startup.rs (253),
   daemon_recovery.rs (215), daemon_telemetry.rs (76),
   app/daemon_menu.rs (219), app/remote_control.rs (383).
   Earlier rounds pinned daemon-present/remote banners;
   launch exclusion policy, compatibility check,
   recovery menu, telemetry outcome, daemon menu and
   remote-control menu/operation bodies are here.
   Daemon lifecycle + app-server session bodies are
   other tracks; tui presentation/decisions only.
   Pairing codes are runtime values, redacted in Debug
   upstream and never recorded here.

   ococ reuse (header-named, no dune dep per CONTRACT
   section 6): tui_dialog picker (selection views),
   mini/mini_live loop+footer, tui_notty paint,
   tui_input editor, permission.ml hybrid
   Once/Always/Reject confirmation shape (explicit-
   confirmation items).  ococ has no daemon/remote
   control; new-written codex surface.  0 lines moved. *)

(* ---- daemon_startup.rs ---- *)

let failure_hint =
  "To work without the background server, rerun the same command with --no-daemon (including resume or fork and its arguments)."
let config_override_exclusion =
  "a command-line configuration override (-c, --enable, or --disable)"
let wsl_drvfs_exclusion =
  "a Windows-mounted WSL CODEX_HOME (DrvFS/9p)"
let oss_endpoint_exclusion =
  "--oss with CODEX_OSS_BASE_URL or CODEX_OSS_PORT"
let custom_oss_provider_exclusion = "--oss with a custom provider"
let gateway_sign_in_exclusion =
  "custom provider or gateway sign-in"
let elevated_launch_warning =
  "Running as administrator: shared background server disabled. To enable it, restart Codex in a terminal without administrator permissions."

(* Builtin OSS provider ids are protocol-track constants;
   names pinned, values injected at wiring. *)
let builtin_oss_provider_names = [ "ollama"; "lmstudio" ]

(* uses_wsl_drvfs: Linux only; not WSL and no WSL_INTEROP
   -> false; nearest existing ancestor opened; fstatfs
   f_type == 0x01021997 (DrvFS/9p). *)
let drvfs_magic = 0x01021997
let uses_wsl_drvfs ~linux ~is_wsl ~wsl_interop ~f_type =
  linux && (is_wsl || wsl_interop) && f_type = Some drvfs_magic

type compatibility_error = {
  reason : string;
  restart_features : (string * bool) list option;
}

let compatibility_error_message e =
  "Cannot use the shared background server: " ^ e.reason
  ^ ".\n" ^ failure_hint

(* config_exclusion allowed overrides: suppress_unstable_
   features_warning / tui.fullscreen_transcript bool;
   tui table of exactly {fullscreen_transcript: bool};
   features non-empty all-bool table; features.<name>
   (no further dot) bool.  Anything else excludes.
   Then custom loader, strict-config, bypass-hook-trust,
   in that order. *)
type override_value =
  | Ov_bool of bool
  | Ov_table of (string * override_value) list
  | Ov_other

let override_allowed (key, value) =
  match (key, value) with
  | ("suppress_unstable_features_warning", Ov_bool _)
  | ("tui.fullscreen_transcript", Ov_bool _) -> true
  | ("tui", Ov_table [ ("fullscreen_transcript", Ov_bool _) ]) ->
      true
  | ("features", Ov_table entries) ->
      entries <> []
      && List.for_all
           (fun (_, v) -> match v with Ov_bool _ -> true
                                      | _ -> false)
           entries
  | _ ->
      let prefix = "features." in
      String.length key > String.length prefix
      && String.sub key 0 (String.length prefix) = prefix
      && (let name =
            String.sub key (String.length prefix)
              (String.length key - String.length prefix)
          in
          not (String.contains name '.'))
      && (match value with Ov_bool _ -> true | _ -> false)

let config_exclusion ~overrides ~loader_default ~strict_config
    ~bypass_hook_trust =
  if not (List.for_all override_allowed overrides) then
    Some config_override_exclusion
  else if not loader_default then
    Some "custom configuration loader"
  else if strict_config then Some "--strict-config"
  else if bypass_hook_trust then
    Some "--dangerously-bypass-hook-trust"
  else None

(* exclusion order: --no-daemon, oss endpoint env,
   workload identity, executor env, --profile, then
   config_exclusion. *)
let daemon_exclusion ~no_daemon ~oss ~oss_env_set
    ~workload_identity ~executor_env_set ~profile
    ~config =
  if no_daemon then Some "--no-daemon"
  else if oss && oss_env_set then Some oss_endpoint_exclusion
  else if workload_identity then Some "workload identity"
  else if executor_env_set then
    Some "executor selection (CODEX_EXEC_SERVER_URL)"
  else if profile then Some "--profile"
  else config

(* compatibility_warning: non-LocalDaemon -> Ok None.
   Requested features from CLI overrides: PreferSearchMcp
   dropped (per-thread), Removed dropped, unknown kept
   under its own name, non-bool dropped.  Connect even
   with no overrides (recovery from unreachable daemon).
   Legacy managed layers + requirements strip requested
   names; method-not-found on requirements tolerated.
   Remaining: feature absent -> keep iff enabled true;
   present Removed or already-equal -> drop.  First
   (BTree order) mismatch -> reason + restart_features.
   Embedded fallback + no restart_features -> warning
   string; else CompatibilityError. *)
let compatibility_reason name enabled =
  "This session requires " ^ name ^ " to be "
  ^ (if enabled then "enabled" else "disabled")

let compatibility_fallback_warning reason =
  "Running without the shared background server: " ^ reason ^ "."

let compatibility_errors =
  [ "could not connect to check daemon feature settings";
    "could not read daemon configuration";
    "could not check daemon configuration requirements";
    "daemon feature check was interrupted" ]

let requirements_request_id = "tui-daemon-requirements"
let features_request_id = "tui-daemon-features"

let requested_feature_keep ~stage ~daemon_enabled ~requested =
  match stage with
  | `Absent -> requested
  | `Removed -> false
  | `Present -> daemon_enabled <> requested

(* ---- daemon_telemetry.rs ---- *)

(* Launch: record once with mode; Drop unrecorded ->
   "unconfirmed". *)
type launch_record = { mutable recorded : string option }

let launch_record l mode =
  match l.recorded with
  | Some _ -> "default-tags"
  | None -> l.recorded <- Some mode; mode

let launch_drop l =
  match l.recorded with
  | None -> l.recorded <- Some "unconfirmed"; Some "unconfirmed"
  | Some _ -> None

type lifecycle_status =
  | Started | Already_running | Restarted
  | Stopped | Not_running | Running

let daemon_start_outcome = function
  | Ok Started -> "started"
  | Ok Already_running -> "already_running"
  | Ok Restarted -> "restarted"
  | Ok (Stopped | Not_running | Running) -> "unconfirmed"
  | Error _ -> "failed"

let daemon_start_counter = "codex.daemon.start"
let daemon_start_tags outcome =
  [ ("initiation_source", "tui_auto_start");
    ("outcome", outcome) ]
(* plus settings_tags(codex_home) before, failure_tags
   after on error; counter inc 1, result ignored.
   record_start: short-lived otel provider, panic-caught,
   same consent/identity; shutdown with interactive
   timeout. *)

(* ---- daemon_recovery.rs ---- *)

(* check: compatibility Ok -> warning passthrough.
   Non-tty stdin/stdout -> error.  Managed probe only
   when restart_features present and not already managed
   (Version backend present).  Key loop: Press/Repeat,
   Ctrl-C/D cancel, chord Pending/Cancelled redraw,
   Ignored skip, shortcut-guide dismissal first.
   Selection: 0 run-without, 1 restart (managed +
   features; restored terminal, raw mode off, restart,
   ONE recheck, never loop), else/None error. *)
type recovery_selection =
  | Recovery_run_without of string
  | Recovery_restart_then_recheck
  | Recovery_error

let recovery_decide ~selection ~has_restart_features
    ~managed ~reason =
  match selection with
  | Some 0 ->
      Recovery_run_without
        ("Running without the shared background server: "
         ^ reason ^ ".")
  | Some 1 when has_restart_features && managed ->
      Recovery_restart_then_recheck
  | _ -> Recovery_error

let recovery_header ~has_restart_features =
  if has_restart_features then
    "Background server has incompatible feature settings"
  else "Cannot use the background server"

let recovery_persist_note =
  "These settings persist and can disable functionality for other clients. Restart may interrupt active or queued work."
let recovery_settings_label =
  "Restart will use these shared feature settings:"

(* Feature list: first 3 "  name = bool" dim, then
   "  and N more".  Initial selection index 2 (Cancel).
   Restart item explicit-confirmation, disabled reasons
   in order: not managed, restart cannot resolve. *)
let recovery_feature_lines features =
  let shown, rest =
    let rec take n = function
      | [] -> ([], [])
      | x :: tl ->
          if n = 0 then ([], x :: tl)
          else
            let (a, b) = take (n - 1) tl in
            (x :: a, b)
    in
    take 3 features
  in
  List.map
    (fun (name, enabled) ->
      "  " ^ name ^ " = " ^ string_of_bool enabled)
    shown
  @ (if rest = [] then []
     else [ "  and " ^ string_of_int (List.length rest)
            ^ " more" ])

let recovery_items ~managed ~has_restart_features =
  let can_restart = managed && has_restart_features in
  [ ("Run without daemon this time", false, None);
    ((if can_restart then
        "Restart with these settings (recommended)"
      else "Restart with these settings"),
     not can_restart,
     (if not managed then
        Some "This server is not managed by Codex."
      else if not has_restart_features then
        Some "Restart cannot resolve this compatibility check."
      else None));
    ("Cancel", false, None) ]

let recovery_initial_selected = 2

(* ---- app/daemon_menu.rs ---- *)

(* verify_managed_daemon: probe Version only when user
   opens a restart-offering view, online, local daemon,
   not yet verified; never during startup. *)
let verify_managed_plan ~offline ~is_local ~is_managed =
  (not offline) && is_local && not is_managed

let daemon_menu_status ~is_local_daemon_target ~version =
  if is_local_daemon_target then
    "Running daemon: " ^ Option.value version ~default:"unknown"
  else "Not connected to the local background server."

let daemon_menu_unavailable ~remote_or_cloud ~has_cli_executable =
  if remote_or_cloud then
    Some
      "Manage this server on its host. Local daemon updates are unavailable for remote connections."
  else if not has_cli_executable then
    Some "Run the Codex CLI to manage the daemon from this menu."
  else None

(* Update items filtered out entirely when policy_error;
   disabled when unavailable; ThisCli disabled-reason
   only when available but no package.  Restart disabled
   when not managed / offline / restart already pending;
   reason only for local-unverified. *)
let daemon_menu_items ~policy_error ~unavailable ~has_package
    ~is_managed ~offline ~restart_pending ~local_unverified =
  let updates =
    if policy_error then []
    else
      [ ("Install latest public stable", unavailable, None);
        ("Use this CLI build", unavailable,
         if (not unavailable) && not has_package then
           Some "This CLI has no local package to copy"
         else None) ]
  in
  updates
  @ [ ("Restart background server",
       (not is_managed) || offline || restart_pending,
       if local_unverified then
         Some
           "Codex hasn't verified it manages this server. Restart it where it was started."
       else None) ]

let confirm_restart_header =
  [ "Restart background server?";
    "Active or queued work in other chats may be interrupted.";
    "Codex will reconnect automatically." ]

let confirm_update_explanation ~source ~version ~executable =
  let base =
    match source with
    | `Public_stable ->
        "Install the latest public stable release. Restore production updates; keep your automatic-update setting."
    | `This_cli ->
        "Use this CLI package v" ^ version ^ " from "
        ^ executable
        ^ ". Copy the complete package and pin it against automatic updates."
  in
  base
  ^ "\nThis may restart the daemon and interrupt active or queued work.\nCodex exits to update in this terminal. Relaunch it afterward."

let confirm_items action_name =
  [ ("Cancel", false); (action_name, true) ]
(* second item explicit-confirmation + dismiss *)

(* ---- app/remote_control.rs ---- *)

let remote_operation_timeout_s = 30
let admin_update_guidance =
  "Contact your administrator to update the background server for persistent remote control."
let remote_minimum_version = "0.163.0-alpha.2"
let remote_settings_relative = "app-server-daemon/settings.json"
let remote_settings_key = "remoteControlEnabled"

type remote_action = Menu | Enable | Disable | Add_device

type remote_status = Rc_disabled | Rc_enabled | Rc_other

(* Outcome Debug: Pairing/Info/Error redacted. *)
let remote_outcome_debug = function
  | `Menu (status, saved) ->
      "Menu(" ^ status ^ ", "
      ^ (match saved with
         | Some b -> "Some(" ^ string_of_bool b ^ ")"
         | None -> "None")
      ^ ")"
  | `Unavailable reason -> "Unavailable(" ^ reason ^ ")"
  | `Pairing -> "Pairing([redacted])"
  | `Info -> "Info([redacted])"
  | `Error -> "Error([redacted])"

let pairing_view code =
  ("Add device",
   "Enter this pairing code on your other device: " ^ code
   ^ ". If it expires, select Add device again.",
   [ "Done" ])

(* menu: enabled = status present and not Disabled;
   retry_disable = not enabled but saved <> Some false;
   first item Disable when enabled/retry, Enable
   (disabled) when no status, else Enable; subtitle by
   status/retry; Add device disabled-reason when not
   enabled; items truncated to 1 without status; all
   disabled without status; allow input disconnected. *)
let remote_menu ~status ~saved ~unavailable =
  let enabled =
    match status with
    | Some Rc_disabled | None -> false
    | Some _ -> true
  in
  let retry_disable =
    (not enabled) && status <> None && saved <> Some false
  in
  let first =
    if enabled || retry_disable then "Disable"
    else if status = None then "Enable (disabled)"
    else "Enable"
  in
  let subtitle =
    match status with
    | None -> unavailable
    | Some _ when retry_disable ->
        "Remote control is off now, but may return after restart. Choose Disable to save the preference."
    | Some _ ->
        "Applies to local sessions; cloud sessions are unaffected."
  in
  let items =
    [ (first, status = None, None);
      ("Add device", status = None,
       if enabled then None
       else Some "Enable remote control first") ]
  in
  let items =
    if status = None then [ List.hd items ] else items
  in
  ("Remote control", subtitle, items)

(* local_daemon: LocalDaemon target uses selected backend;
   Cloud searches settings for a LocalDaemon backend;
   other targets None; endpoint must be UnixSocket. *)
let remote_local_daemon_plan ~target_kind ~has_local_settings
    ~unix_socket =
  match target_kind with
  | "local_daemon" -> unix_socket
  | "cloud" -> has_local_settings && unix_socket
  | _ -> false

(* handle: Finished clears pending, applies only when
   backend still the daemon; Menu/Unavailable/Pairing
   views, Info/Error messages.  No daemon: Menu shows
   unavailable view, other actions error (note period).
   Pending: error, no spawn. *)
let remote_no_daemon_message action =
  match action with
  | Menu -> "Remote control requires the local background server"
  | _ -> "Remote control requires the local background server."

let remote_pending_message =
  "A remote control operation is already in progress. Try again when it finishes."

(* Saved-preference verification: expected true after
   Enable->Menu, false after Disable->Info; settings
   file read when expected or Menu; missing key/file ->
   Some false, other IO/parse -> None; Menu preference
   overwritten with saved; mismatch -> error below. *)
let remote_saved_mismatch_message =
  "Remote control changed for the running daemon, but the preference could not be saved. It may revert after restart."

let remote_expected_saved action outcome_kind =
  match (action, outcome_kind) with
  | Enable, `Menu -> Some true
  | Disable, `Info -> Some false
  | _ -> None

(* bounded: 30s timeout; Menu vs mutation wording. *)
let remote_timeout_message = function
  | Menu -> "Remote control status timed out. Try again."
  | Enable | Disable | Add_device ->
      "The remote control operation timed out. Its outcome is unknown; reopen /rc to check the state."

(* verified_daemon_session: Version probe, protected
   socket, backend present, endpoint matches socket or
   protected path, connect embedded-fallback off,
   version 0.0.0 or >= 0.163.0-alpha.2, settings home =
   socket grandparent.  Error wordings pinned. *)
let remote_verify_errors =
  [ "Codex could not verify that it manages the local background server.";
    "Update the background server with /daemon to use persistent remote control.";
    admin_update_guidance;
    "Could not locate background server settings." ]

let remote_version_supported ~is_zero ~at_least_minimum =
  is_zero || at_least_minimum

(* run: request kinds; AddDevice manual_code=true,
   missing code / error wordings; Menu/Enable -> Menu,
   Disable -> Info; managed-requirements Menu ->
   Unavailable; mutation errors mapped. *)
let remote_disable_info =
  "Remote control is disabled for local sessions. Cloud sessions are unaffected."
let remote_managed_disabled =
  "Remote control is disabled by managed requirements."
let remote_sign_in_message =
  "Sign in with ChatGPT to manage remote control."

let remote_mutation_error ~operation ~server_message =
  match server_message with
  | Some
      ("remote control requires ChatGPT authentication"
      | "remote control requires ChatGPT authentication; API key auth is not supported") ->
      remote_sign_in_message
  | Some "remote control is disabled by managed requirements" ->
      remote_managed_disabled
  | _ ->
      "Could not complete " ^ operation
      ^ " remote control. The running daemon may already have changed; reopen /rc to check its state."

let remote_request_kind = function
  | Menu -> "RemoteControlStatusRead"
  | Enable -> "RemoteControlEnable"
  | Disable -> "RemoteControlDisable"
  | Add_device -> "RemoteControlPairingStart(manual_code=true)"
