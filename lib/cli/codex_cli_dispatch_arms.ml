(* Cli round-14 root driver depth (2026-12-23, no-network/no-debug).
   Upstream baseline 52baeae.  Round-13 made main() executable
   with completion cli-owned and every other arm an integrator
   effect; this module executes the remaining cli-owned arm
   semantics from cli/src/main.rs dispatch_cli -- features
   list/enable/disable, the reject-remote gate each arm runs
   first, update/doctor/execpolicy/debug/sandbox arm sequencing
   over effect records -- and pins the integrator wiring
   manifest (per-arm owner, entry, required effects, gap against
   the current bin/main model) so the bin/main rewiring the
   integrator owns is a mechanical transcription.  bin/main
   itself is not modified by this track.

   Nothing was run live (12h hard rule to 2026-12-24 07:36 CST):
   minimum compile sanity only.  Reuse: Codex_cli_executable_backend
   (run_main, root_effects, anyhow rendering), Codex_cli_dispatch
   (subcommand inventory), Codex_cli_subcommand_logic (features wording +
   row formatting); ococ lib/cli.ml checked -- opencode command
   shapes, no codex dispatch wording, nothing carried verbatim
   per the lion criterion.  New-write share: 100%. *)

module D = Codex_cli_dispatch
module L = Codex_cli_subcommand_logic
module Exec_backend = Codex_cli_executable_backend
module Clap = Codex_clap

let ( let* ) x f = match x with Ok v -> f v | Error _ as e -> e

(* ================================================================ *)
(* 1. reject_remote_mode_for_subcommand: the gate almost every     *)
(*    non-TUI arm runs first, with the arm's display name.          *)
(* ================================================================ *)

let reject_remote_mode ~remote ~remote_auth_token_env ~subcommand =
  match remote with
  | Some endpoint ->
      Error
        (Exec_backend.anyhow
           (Printf.sprintf
              "`--remote %s` is only supported for interactive TUI \
               commands, not `codex %s`"
              endpoint subcommand))
  | None ->
      if remote_auth_token_env <> None then
        Error
          (Exec_backend.anyhow
             (Printf.sprintf
                "`--remote-auth-token-env` is only supported for \
                 interactive TUI commands, not `codex %s`"
                subcommand))
      else Ok ()

(* Display names dispatch_cli passes, per arm (nested arms use
   the two-word form). *)
let remote_gate_name = function
  | D.Completion -> Some "completion"
  | D.Update -> Some "update"
  | D.Doctor -> Some "doctor"
  | D.Sandbox -> Some "sandbox"
  | D.Execpolicy -> Some "execpolicy check"
  | D.Responses_api_proxy -> Some "responses-api-proxy"
  | D.Exec_server -> Some "exec-server"
  | D.Features -> Some "features list"
  | D.Login -> Some "login"
  | D.Logout -> Some "logout"
  | D.Agents | D.Tcp_tunnel | D.Exec | D.Review | D.Mcp | D.Plugin
  | D.App_server | D.Remote_control | D.App | D.Resume | D.Archive
  | D.Queue | D.Delete | D.Migrate_rollouts | D.Migrate_nfs_db
  | D.Unarchive | D.Fork | D.Git_credential | D.Debug ->
      None

let debug_remote_gate_name = function
  | "models" -> "debug models"
  | "app-server" -> "debug app-server"
  | "prompt-input" -> "debug prompt-input"
  | "trace-reduce" -> "debug trace-reduce"
  | "clear-memories" -> "debug clear-memories"
  | other -> "debug " ^ other

let features_remote_gate_name = function
  | "enable" -> "features enable"
  | "disable" -> "features disable"
  | _ -> "features list"

(* ================================================================ *)
(* 2. FeatureToggles::to_overrides: --enable entries first (argv    *)
(*    order), then --disable; validation interleaved per entry,    *)
(*    so an unknown disable is reported only after every enable    *)
(*    has been validated and pushed.                                *)
(* ================================================================ *)

let validate_feature ~known_feature feature =
  if known_feature feature then Ok ()
  else Error (Exec_backend.anyhow (L.unknown_feature_error feature))

let feature_toggles_to_overrides ~known_feature ~enable ~disable =
  let rec go acc = function
    | [] -> Ok (List.rev acc)
    | (feature, value) :: rest -> (
        match validate_feature ~known_feature feature with
        | Error _ as e -> e
        | Ok () ->
            go
              (Printf.sprintf "features.%s=%s" feature
                 (if value then "true" else "false")
               :: acc)
              rest)
  in
  go []
    (List.map (fun f -> (f, true)) enable
    @ List.map (fun f -> (f, false)) disable)

(* stage_str (main.rs): Experimental carries fields upstream but
   renders the bare word. *)
type feature_stage =
  | Stage_under_development
  | Stage_experimental
  | Stage_stable
  | Stage_deprecated
  | Stage_removed

let stage_str = function
  | Stage_under_development -> "under development"
  | Stage_experimental -> "experimental"
  | Stage_stable -> "stable"
  | Stage_deprecated -> "deprecated"
  | Stage_removed -> "removed"

(* ================================================================ *)
(* 3. Features arm drivers                                          *)
(* ================================================================ *)

type feature_def = {
  fd_key : string;
  fd_stage : feature_stage;
  fd_audience_allowed : bool;
  fd_enabled : bool;
}

type features_effects = {
  fe_print_out : string -> unit;
  fe_print_err : string -> unit;
  fe_known_feature : string -> bool;
  fe_policy_allows : string -> bool;
  fe_find_codex_home : unit -> (string, Exec_backend.anyhow_error) result;
  fe_set_feature_enabled :
    codex_home:string -> feature:string -> enabled:bool ->
    (unit, Exec_backend.anyhow_error) result;
  fe_load_feature_defs :
    raw_overrides:string list -> (feature_def list, Exec_backend.anyhow_error) result;
  fe_stage_of : string -> feature_stage option;
}

(* FeaturesSubcommand::List: remote gate, --search folds into a
   web_search="live" raw override appended before config load,
   audience-filtered rows sorted by key, padded columns. *)
let run_features_list effects ~remote ~remote_auth_token_env ~web_search
    ~raw_overrides =
  let* () =
    reject_remote_mode ~remote ~remote_auth_token_env
      ~subcommand:(features_remote_gate_name "list")
  in
  let raw_overrides =
    if web_search then raw_overrides @ [ "web_search=\"live\"" ]
    else raw_overrides
  in
  let* defs = effects.fe_load_feature_defs ~raw_overrides in
  let rows =
    List.filter_map
      (fun def ->
        if def.fd_audience_allowed then
          Some (def.fd_key, stage_str def.fd_stage, def.fd_enabled)
        else None)
      defs
  in
  List.iter
    (fun line -> effects.fe_print_out (line ^ "\n"))
    (L.format_features_list rows);
  Ok ()

(* enable_feature_in_config: validate, policy gate, find home,
   edit, print, under-development warning to stderr.  Disable
   skips the policy gate and the warning (upstream asymmetry). *)
let run_features_set effects ~remote ~remote_auth_token_env ~enabled feature =
  let* () =
    reject_remote_mode ~remote ~remote_auth_token_env
      ~subcommand:
        (features_remote_gate_name (if enabled then "enable" else "disable"))
  in
  let* () = validate_feature ~known_feature:effects.fe_known_feature feature in
  let* () =
    if enabled && not (effects.fe_policy_allows feature) then
      Error (Exec_backend.anyhow (L.feature_policy_error feature))
    else Ok ()
  in
  let* codex_home = effects.fe_find_codex_home () in
  let* () =
    effects.fe_set_feature_enabled ~codex_home ~feature ~enabled
  in
  effects.fe_print_out
    ((if enabled then L.feature_enabled_message feature
      else L.feature_disabled_message feature)
     ^ "\n");
  if enabled then begin
    match effects.fe_stage_of feature with
    | Some Stage_under_development ->
        effects.fe_print_err
          (L.under_development_feature_warning
             ~config_path:(codex_home ^ "/config.toml")
             feature
           ^ "\n")
    | _ -> ()
  end;
  Ok ()

(* ================================================================ *)
(* 4. Remaining cli-owned arm sequencing over effects               *)
(* ================================================================ *)

type arm_effects = {
  ae_print_out : string -> unit;
  ae_print_err : string -> unit;
  ae_run_update : unit -> (unit, Exec_backend.anyhow_error) result;
  ae_run_doctor : Clap.matches -> (unit, Exec_backend.anyhow_error) result;
  ae_run_execpolicy_check :
    Clap.matches -> (unit, Exec_backend.anyhow_error) result;
  ae_run_debug :
    string -> Clap.matches -> (unit, Exec_backend.anyhow_error) result;
  ae_run_sandbox :
    os:string -> Clap.matches -> (unit, Exec_backend.anyhow_error) result;
  ae_os : string;
}

let sandbox_unsupported_os_error =
  "`codex sandbox` is not supported on this operating system"

(* dispatch_cli arm order for the arms whose sequencing is
   cli-owned: remote gate first (exact display name), then the
   body; sandbox additionally short-circuits setup/uninstall
   before the platform runner and bails on unknown OSes. *)
let run_cli_owned_arm effects ~remote ~remote_auth_token_env subcommand
    (m : Clap.matches) =
  let gate name =
    reject_remote_mode ~remote ~remote_auth_token_env ~subcommand:name
  in
  match subcommand with
  | D.Update ->
      let* () = gate "update" in
      effects.ae_run_update ()
  | D.Doctor ->
      let* () = gate "doctor" in
      effects.ae_run_doctor m
  | D.Execpolicy ->
      let* () = gate "execpolicy check" in
      effects.ae_run_execpolicy_check m
  | D.Debug ->
      let sub =
        match m.Clap.command_path with
        | [ "codex"; "debug"; name ] -> name
        | _ -> ""
      in
      let* () = gate (debug_remote_gate_name sub) in
      effects.ae_run_debug sub m
  | D.Sandbox ->
      let* () = gate "sandbox" in
      if List.mem effects.ae_os [ "macos"; "linux"; "windows" ] then
        effects.ae_run_sandbox ~os:effects.ae_os m
      else Error (Exec_backend.anyhow sandbox_unsupported_os_error)
  | D.Completion -> Ok () (* executed by round-13 run_main *)
  | _ ->
      Error
        (Exec_backend.anyhow
           (Printf.sprintf "occx: `codex %s` is not a cli-owned arm"
              (D.subcommand_name subcommand)))

let cli_owned_arms =
  [ D.Completion; D.Update; D.Doctor; D.Execpolicy; D.Debug; D.Sandbox;
    D.Features ]

(* exec-server arm precision: root --strict-config ORs into the
   subcommand flag (never clears it), after the remote gate. *)
let exec_server_strict_config ~root_strict ~cmd_strict =
  root_strict || cmd_strict

(* prepend_config_flags: root overrides land before subcommand
   overrides, root order preserved. *)
let prepend_config_flags ~root ~subcommand = root @ subcommand

(* loader_overrides_for_profile: no profile = default loader
   overrides and find_codex_home is not consulted; a profile
   resolves under codex_home and keeps the profile name. *)
type loader_overrides = {
  lo_user_config_path : string option;
  lo_user_config_profile : string option;
}

let loader_overrides_for_profile ~find_codex_home ~resolve_profile_path
    profile =
  match profile with
  | None -> Ok { lo_user_config_path = None; lo_user_config_profile = None }
  | Some name -> (
      match find_codex_home () with
      | Error _ as e -> e
      | Ok home ->
          Ok
            {
              lo_user_config_path = Some (resolve_profile_path home name);
              lo_user_config_profile = Some name;
            })

(* ================================================================ *)
(* 5. Integrator wiring manifest: what bin/main must supply per     *)
(*    arm, and the gap against the round-12 bin/main model          *)
(*    (completion/app-server/exec/exec-resume wired, rest           *)
(*    vertical-slice exit 1).                                       *)
(* ================================================================ *)

type wiring_status =
  | Wired_cli_owned
  | Wired_in_bin_main_model
  | Needs_integrator_effect

type arm_manifest = {
  am_name : string;
  am_owner : string;
  am_status : wiring_status;
  am_entry : string;
  am_required_effects : string list;
}

let arm_manifest_of subcommand =
  let name = D.subcommand_name subcommand in
  let owner = Exec_backend.executor_owner subcommand in
  let status, entry, effects =
    match subcommand with
    | D.Completion ->
        ( Wired_cli_owned,
          "Codex_cli_parse.Executable_backend.run_main (completion arm)",
          [ "re_print_out" ] )
    | D.Features ->
        ( Wired_cli_owned,
          "Codex_cli_parse.Crypto_dispatch.run_features_list / run_features_set",
          [ "fe_load_feature_defs"; "fe_set_feature_enabled";
            "fe_find_codex_home" ] )
    | D.Update | D.Doctor | D.Execpolicy | D.Debug | D.Sandbox ->
        ( Wired_cli_owned,
          "Codex_cli_parse.Crypto_dispatch.run_cli_owned_arm",
          [ "ae_run_" ^ name ] )
    | D.Exec | D.App_server ->
        ( Wired_in_bin_main_model,
          "integrator effect via Executable_backend.root_effects.re_execute",
          [ "re_execute" ] )
    | D.Agents ->
        ( Needs_integrator_effect,
          "Executable_backend.root_effects.re_launch_tui + re_await_tui",
          [ "re_launch_tui"; "re_await_tui" ] )
    | _ ->
        ( Needs_integrator_effect,
          "integrator effect via Executable_backend.root_effects.re_execute",
          [ "re_execute" ] )
  in
  {
    am_name = name;
    am_owner = owner;
    am_status = status;
    am_entry = entry;
    am_required_effects = effects;
  }

let all_subcommands =
  [
    D.Agents; D.Tcp_tunnel; D.Exec; D.Review; D.Mcp; D.Plugin;
    D.App_server; D.Remote_control; D.App; D.Resume; D.Archive;
    D.Queue; D.Delete; D.Migrate_rollouts; D.Migrate_nfs_db;
    D.Unarchive; D.Fork; D.Git_credential; D.Login; D.Logout;
    D.Completion; D.Update; D.Doctor; D.Sandbox; D.Debug;
    D.Execpolicy; D.Responses_api_proxy; D.Exec_server; D.Features;
  ]

let wiring_manifest = List.map arm_manifest_of all_subcommands

let wiring_gap_summary =
  let count status =
    List.length
      (List.filter (fun arm -> arm.am_status = status) wiring_manifest)
  in
  [
    ("cli-owned", count Wired_cli_owned);
    ("wired-in-bin-main-model", count Wired_in_bin_main_model);
    ("needs-integrator-effect", count Needs_integrator_effect);
  ]

(* The exact bin/main body the integrator drops in, as data:
   one expression over the round-13 driver with cli-owned arms
   routed through this module; bin/main is integrator-owned. *)
let bin_main_plan ~os ~version_line =
  [
    Printf.sprintf
      "let () = Codex_cli_parse.Executable_backend.bin_main_replacement ~os:%S \
       ~version_line:%S ()"
      os version_line;
    "re_execute: route cli-owned arms to Crypto_dispatch.run_cli_owned_arm / \
     run_features_*; other arms to owning-track executors";
    "re_launch_tui/re_await_tui: tui track; re_run_sandbox_launcher: \
     sandbox track; re_helpers: arg0 helper mains";
  ]

(* ================================================================ *)
(* 6. Precision corners                                             *)
(* ================================================================ *)

(* print_completion writes straight to stdout with no trailing
   newline added by main (the generator owns line endings); a
   broken pipe therefore panics in the generator, not in main. *)
let completion_output_shape = "generate(shell, app, \"codex\", stdout)"

(* handle_app_exit order (main.rs): fatal ERROR line first, then
   archive warnings (daemon update) or exit messages, fatal
   flush+exit(1) before any update action runs. *)
type app_exit_plan = {
  aep_steps : string list;
  aep_exit_code : int option;
}

let handle_app_exit_plan ~fatal_message ~daemon_update ~has_update_action =
  let steps =
    (match fatal_message with
     | Some _ -> [ "eprintln ERROR: <message>" ]
     | None -> [])
    @ (if daemon_update then [ "eprintln archive warnings" ]
       else [ "print exit messages" ])
  in
  match fatal_message with
  | Some _ ->
      { aep_steps = steps @ [ "flush stdout"; "process::exit(1)" ];
        aep_exit_code = Some 1 }
  | None ->
      {
        aep_steps =
          steps
          @ (if has_update_action then [ "run update action" ] else []);
        aep_exit_code = None;
      }

(* run_update_action daemon branch: missing cli executable is
   the only pre-print failure; the handoff env is set on the
   child, success/failure wording is exact. *)
let daemon_update_missing_exe_error =
  "Cannot locate the launching Codex CLI"

let daemon_update_start_line = "Updating the local background server..."
let daemon_update_done_line = "Relaunch Codex to reconnect."
let daemon_update_handoff_env = "CODEX_DAEMON_TELEMETRY_HANDOFF"

let daemon_update_failure status =
  Printf.sprintf "Daemon update failed with status %s" status
