(* Subcommand stub drivers (differential fix round 1, T3 cli).

   The bin/main vertical slice answers most subcommands with
   "execution not yet implemented".  This module is the cli-side
   driver for the arms whose sequencing, wording, streams and
   exit codes are cli-owned; state owned by other tracks (auth
   store, feature registry/config, execpolicy engine, install
   detection) enters through the [effects] callbacks, exactly
   like Codex_cli_main_driver.root_effects.  The coordinator
   wires [run] into bin/main (via main_driver's re_execute);
   arms that are not cli-owned return [Not_cli_owned] so the
   integrator effect still runs.

   Upstream: cli/src/main.rs dispatch arms, cli/src/login.rs
   run_login_status/run_logout, cli/src/sandbox_uninstall.rs,
   cli/src/update.rs refusals, execpolicy check arm,
   exec/src/lib.rs startup sequencing.  Wording is reused from
   Codex_cli_subcommand_logic (transcribed there), not restated. *)

module Clap = Codex_clap
module Logic = Codex_cli_subcommand_logic
module Exec_logic = Codex_exec_run_logic

type outcome = {
  exit_code : int;
  stdout : string;
  stderr : string;
}

type driver_result = Ran of outcome | Not_cli_owned

let ran ?(stdout = "") ?(stderr = "") exit_code =
  Ran { exit_code; stdout; stderr }

(* anyhow main-Err shape: "Error: <msg>\n", exit 1, stderr. *)
let anyhow_error msg = ran ~stderr:("Error: " ^ msg ^ "\n") 1

(* anyhow with one cause: "Error: <msg>\n\nCaused by:\n    <cause>\n". *)
let anyhow_error_caused msg cause =
  ran ~stderr:("Error: " ^ msg ^ "\n\nCaused by:\n    " ^ cause ^ "\n") 1

type login_status =
  [ `Chatgpt
  | `Access_token
  | `Personal_access_token
  | `Bedrock_api_key
  | `Bedrock_aws_keys
  | `Not_logged_in ]

type update_plan =
  | Update_debug_build
  | Update_unknown_install
  | Update_run (* integrator performs the detected update *)

type effects = {
  (* provider track: current auth mode, or the load error
     wording for "Error checking login status: <err>". *)
  auth_status : unit -> (login_status, string) result;
  (* provider track: remove stored credentials; Ok true when
     something was removed, Ok false when not logged in. *)
  logout : unit -> (bool, string) result;
  (* config track: (name, stage label, enabled) rows for
     features list, already policy-filtered. *)
  feature_rows : unit -> (string * string * bool) list;
  (* config track: set features.<name> in config.toml.
     Error carries the full upstream message (unknown feature,
     policy refusal, IO error chain head). *)
  set_feature : string -> bool -> (unit, string) result;
  (* tools track: evaluate parsed rules text against the
     command; Ok is the JSON decision line (without newline),
     Error is the parse-error chain head.  Reading the rules
     file (and its error chain) is cli-owned, below. *)
  evaluate_execpolicy :
    rules:(string * string) list ->
    command:string list ->
    pretty:bool ->
    (string, string) result;
  (* cli bundle-update detection, supplied by the integrator
     from the executable path. *)
  update_plan : unit -> update_plan;
}

(* ---- exec startup sequencing (exec/src/lib.rs) ----

   Order upstream: stdin prompt resolution (with its stderr
   notice) first, then config load, then the trusted-directory
   (git repo) check, then login restrictions / auth.  The
   vertical slice checked auth first with occx wording; the
   integrator's exec arm should sequence through this plan:
   emit [notices], resolve the prompt, load config, apply
   [trust_error], and only then resolve provider auth. *)
type exec_startup = {
  notices : string list; (* stderr lines, in order *)
  prompt_error : string option; (* exit 1 after notices *)
  trust_error : string option; (* exit 1, after config load *)
}

let trusted_directory_error =
  "Not inside a trusted directory and --skip-git-repo-check was not \
   specified."

let exec_startup_plan ~prompt ~stdin_is_terminal ~stdin_content
    ~skip_git_repo_check ~dangerously_bypass ~in_git_repo =
  let behavior =
    match Exec_logic.prompt_source prompt with
    | Exec_logic.Arg_prompt _ -> Exec_logic.Optional_append
    | Exec_logic.Stdin b -> b
  in
  let notices, prompt_error =
    match Exec_logic.stdin_decision behavior ~stdin_is_terminal with
    | Exec_logic.Exit_no_prompt msg -> ([], Some msg)
    | Exec_logic.No_stdin -> ([], None)
    | Exec_logic.Read_stdin notice ->
        let notices = Option.to_list notice in
        (match
           Exec_logic.stdin_content_decision behavior stdin_content
         with
        | `Exit msg -> (notices, Some msg)
        | `Prompt _ | `None -> (notices, None))
  in
  let trust_error =
    if
      prompt_error = None && not skip_git_repo_check
      && not dangerously_bypass && not in_git_repo
    then Some trusted_directory_error
    else None
  in
  { notices; prompt_error; trust_error }

(* ---- cli-owned arms ---- *)

let run_login_status effects =
  match effects.auth_status () with
  | Error err ->
      ran ~stderr:(Logic.error_checking_login_status err ^ "\n") 1
  | Ok status ->
      (* login.rs: every status line is eprintln!; not-logged-in
         exits 1, logged-in exits 0. *)
      ran
        ~stderr:(Logic.login_status_line status ^ "\n")
        (if status = `Not_logged_in then 1 else 0)

let run_logout effects =
  match effects.logout () with
  | Error err -> ran ~stderr:(Logic.error_logging_out err ^ "\n") 1
  | Ok true -> ran ~stderr:(Logic.logout_success_message ^ "\n") 0
  | Ok false -> ran ~stderr:("Not logged in\n") 0

let run_features_list effects =
  let lines = Logic.format_features_list (effects.feature_rows ()) in
  ran ~stdout:(String.concat "\n" lines ^ "\n") 0

let run_features_set effects feature enabled =
  match effects.set_feature feature enabled with
  | Ok () ->
      let msg =
        if enabled then Logic.feature_enabled_message feature
        else Logic.feature_disabled_message feature
      in
      ran ~stdout:(msg ^ "\n") 0
  | Error msg -> anyhow_error msg

(* execpolicy check: read each --rules file in order; a missing
   file is the anyhow chain "failed to read policy at <path>"
   caused by the OS error.  Decision JSON is the engine's. *)
let run_execpolicy_check effects (m : Clap.matches) =
  let rules = Clap.get_all m "rules" in
  let command = Clap.get_positionals m "command" in
  let pretty = Clap.get_flag m "pretty" in
  let read_rules path =
    try
      let ic = open_in_bin path in
      let len = in_channel_length ic in
      let buf = Bytes.create len in
      really_input ic buf 0 len;
      close_in ic;
      Ok (path, Bytes.to_string buf)
    with Sys_error msg -> Error (path, msg)
  in
  let rec read_all acc = function
    | [] -> Ok (List.rev acc)
    | path :: rest -> (
        match read_rules path with
        | Ok pair -> read_all (pair :: acc) rest
        | Error e -> Error e)
  in
  match read_all [] rules with
  | Error (path, msg) ->
      (* Sys_error carries "<path>: No such file or directory";
         upstream cause is the bare OS error. *)
      let cause =
        match String.index_opt msg ':' with
        | Some i when String.sub msg 0 i = path ->
            let rest =
              String.trim
                (String.sub msg (i + 1) (String.length msg - i - 1))
            in
            if rest = "No such file or directory" then
              "No such file or directory (os error 2)"
            else rest
        | _ -> msg
      in
      anyhow_error_caused ("failed to read policy at " ^ path) cause
  | Ok rule_files -> (
      match
        effects.evaluate_execpolicy ~rules:rule_files ~command ~pretty
      with
      | Ok json -> ran ~stdout:(json ^ "\n") 0
      | Error msg -> anyhow_error msg)

let run effects ~os (m : Clap.matches) =
  match m.Clap.command_path with
  | [ "codex"; "sandbox"; "uninstall" ] ->
      if os = "windows" then Not_cli_owned
      else anyhow_error Logic.sandbox_uninstall_windows_only
  | [ "codex"; "update" ] -> (
      match effects.update_plan () with
      | Update_debug_build -> anyhow_error Logic.update_debug_build_error
      | Update_unknown_install ->
          anyhow_error Logic.update_unknown_install_error
      | Update_run -> Not_cli_owned)
  | [ "codex"; "login"; "status" ] -> run_login_status effects
  | [ "codex"; "logout" ] -> run_logout effects
  | [ "codex"; "features"; "list" ] -> run_features_list effects
  | [ "codex"; "features"; "enable" ] -> (
      match Clap.get_positional m "feature" with
      | Some feature -> run_features_set effects feature true
      | None -> Not_cli_owned)
  | [ "codex"; "features"; "disable" ] -> (
      match Clap.get_positional m "feature" with
      | Some feature -> run_features_set effects feature false
      | None -> Not_cli_owned)
  | [ "codex"; "execpolicy"; "check" ] ->
      run_execpolicy_check effects m
  | _ -> Not_cli_owned

(* Default effects for an integrator who has not wired the
   owning tracks yet: honest not-wired errors naming the owner,
   except update detection defaults to unknown-install (the
   refusal upstream prints when no method is detected). *)
let default_effects =
  {
    auth_status =
      (fun () -> Error "auth store not wired yet (owner: provider)");
    logout =
      (fun () -> Error "auth store not wired yet (owner: provider)");
    feature_rows = (fun () -> []);
    set_feature =
      (fun feature _ ->
        Error (Logic.unknown_feature_error feature));
    evaluate_execpolicy =
      (fun ~rules:_ ~command:_ ~pretty:_ ->
        Error "execpolicy engine not wired yet (owner: tools)");
    update_plan = (fun () -> Update_unknown_install);
  }
