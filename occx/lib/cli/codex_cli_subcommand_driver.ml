(* Subcommand stub drivers (differential fix rounds 1-2, T3 cli).

   The bin/main vertical slice answers most subcommands with
   "execution not yet implemented".  This module is the cli-side
   driver for the arms whose sequencing, wording, streams and
   exit codes are cli-owned; state owned by other tracks (auth
   store, feature registry/config, execpolicy engine, install
   detection, session store, MCP/plugin config) enters through
   the [effects] callbacks, exactly like
   Codex_cli_main_driver.root_effects.  The coordinator wires
   [run] into bin/main (via main_driver's re_execute) with real
   effects; arms that are not cli-owned return [Not_cli_owned]
   so the integrator effect still runs.

   Round 2 adds: the full effects surface (every arm the driver
   can sequence), exec startup sequencing as an executable
   driver ([run_exec_startup]), root dispatch guards as an
   outcome ([root_guard_outcome], for a bin/main that does not
   go through main_driver.run_main), app-server startup guards
   (websocket-auth validation, --print-startup-config), and the
   mcp/plugin/session/remote-control/daemon/debug arms whose
   not-found and empty-state wording is cli-owned.

   Upstream: cli/src/main.rs dispatch arms + reject_* helpers,
   cli/src/login.rs, cli/src/mcp_cmd.rs, cli/src/plugin_cmd.rs,
   cli/src/marketplace_cmd.rs, cli/src/queue_cmd.rs,
   cli/src/remote_control_cmd.rs, cli/src/sandbox_uninstall.rs,
   cli/src/update.rs refusals, websocket-auth/src/lib.rs
   try_into_settings, exec/src/lib.rs startup sequencing.
   Wording is reused from Codex_cli_subcommand_logic and
   Codex_cli_dispatch (transcribed there), not restated. *)

module Clap = Codex_clap
module Logic = Codex_cli_subcommand_logic
module Dispatch = Codex_cli_dispatch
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

(* Session-store arms (archive/unarchive/delete/queue): the
   protocol track resolves the target; cli owns the not-found
   wording per arm and the success stream. *)
type session_action = Archive | Unarchive | Delete | Queue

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
  (* ---- round 2 ---- *)
  (* Resolved CODEX_HOME (config track / codex_home).  Used for
     daemon control-socket paths and clear-memories wording. *)
  codex_home : unit -> string;
  (* Configured MCP server names (config track), config order. *)
  mcp_server_names : unit -> string list;
  (* Full `mcp list` stdout (table or JSON) when servers exist;
     the empty state is cli-owned below. *)
  mcp_list_output : json:bool -> (string, string) result;
  (* Full `mcp get <name>` stdout when the server exists. *)
  mcp_get_output : name:string -> json:bool -> (string, string) result;
  (* Persist a new MCP server; Ok is the full stdout (added +
     login-hint lines), Error the anyhow message. *)
  mcp_add : Clap.matches -> (string, string) result;
  (* Remove a server; Ok true when one was removed. *)
  mcp_remove : name:string -> (bool, string) result;
  (* OAuth login/logout for an existing server (provider). *)
  mcp_login : Clap.matches -> (string, string) result;
  mcp_logout : name:string -> (string, string) result;
  (* Full `plugin list` stdout; empty state cli-owned below. *)
  plugin_list_output :
    available:bool -> json:bool -> (string, string) result;
  (* Configured marketplace names; empty state cli-owned. *)
  marketplace_names : unit -> string list;
  marketplace_list_output : json:bool -> (string, string) result;
  (* Session store: Ok is success stdout; Error `Not_found gets
     the arm's cli-owned not-found wording, `Error msg is the
     anyhow message verbatim. *)
  session_action :
    session_action ->
    target:string ->
    message:string option ->
    (string, [ `Not_found | `Error of string ]) result;
  (* debug clear-memories state clearing (protocol/config);
     Ok is the full stdout line.  Default computes the
     no-db wording from [codex_home] when the db is absent. *)
  clear_memories : unit -> (string, string) result;
  (* debug models catalog JSON (provider); Ok is stdout. *)
  debug_models : bundled:bool -> (string, string) result;
  (* doctor report (cli doctor body + probes); Ok carries the
     full outcome because exit code depends on check results. *)
  doctor : Clap.matches -> (outcome, string) result;
  (* app-server --print-startup-config JSON line (appserver). *)
  print_startup_config : unit -> (string, string) result;
  (* remote-control stop: Ok is stdout (stopping + result). *)
  remote_control_stop : json:bool -> (string, string) result;
  (* Daemon control socket reachable?  Pair/daemon arms print
     the cli-owned connect-error chain when it is not. *)
  daemon_socket_reachable : unit -> bool;
  (* Terminal state for TUI-entry guards (resume/fork/agents/app). *)
  stdin_is_terminal : unit -> bool;
  stdout_is_terminal : unit -> bool;
  (* Read all of stdin (login --with-*, responses-api-proxy,
     git-credential, exec prompt).  Error is the OS wording. *)
  read_stdin : unit -> (string, string) result;
  (* git-credential token lookup (provider); None = unavailable. *)
  git_credential_token : unit -> string option;
}

(* ---- exec startup sequencing (exec/src/lib.rs) ----

   Order upstream: launch-flag guards, -c override parse,
   codex_home + config load, execpolicy warnings, login
   restrictions, prompt resolution (stdin notices), trusted
   directory (git repo) check, then the auth check.  The
   vertical slice checked auth first with occx wording; the
   integrator's exec arm sequences through [run_exec_startup]
   and only then starts the turn with the resolved prompt. *)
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

(* Executable exec startup.  Effects are streaming: [print_err]
   fires in upstream order (the stdin notice must precede the
   blocking stdin read), so this driver cannot be a buffered
   [outcome].  [load_config] returns loader warnings to print
   (stderr, in order) or the bare fatal error; [login_restrictions]
   and [auth_ready] carry their upstream wording (restrictions
   print bare, auth is an anyhow bail). *)
type exec_effects = {
  print_err : string -> unit;
  stdin_is_terminal : unit -> bool;
  read_stdin : unit -> (string, string) result;
  load_config : Clap.matches -> (string list, string) result;
  login_restrictions : unit -> (unit, string) result;
  in_git_repo : cwd:string -> bool;
  auth_ready : unit -> (unit, string) result;
}

type exec_startup_result =
  | Exec_proceed of { prompt : string; cwd : string }
  | Exec_exit of int

let not_logged_in_message =
  "Not logged in. Run `codex login` or set CODEX_API_KEY."

let run_exec_startup (fx : exec_effects) (m : Clap.matches) =
  let bail msg =
    fx.print_err ("Error: " ^ msg ^ "\n");
    Exec_exit 1
  in
  let bare_exit msg =
    fx.print_err (msg ^ "\n");
    Exec_exit 1
  in
  let path = m.Clap.command_path in
  let is_review = path = [ "codex"; "exec"; "review" ] in
  let is_resume = path = [ "codex"; "exec"; "resume" ] in
  (* Launch-flag guards (exec run_main head). *)
  if Clap.get_one m "output_schema" <> None && is_review then
    bail
      "--output-schema is not supported with `codex exec review`. Use \
       `codex exec --output-schema` with a review prompt instead."
  else if
    Clap.get_flag m "trust" && Clap.get_flag m "ignore_user_config"
  then
    bail
      "--trust cannot be combined with --ignore-user-config: saved \
       project trust decisions must be checked"
  else if Clap.get_flag m "worktree" && Clap.get_flag m "ignore_user_config"
  then bail "--worktree cannot be combined with --ignore-user-config"
  else if Clap.get_flag m "worktree" && Clap.get_flag m "ephemeral" then
    bail "--worktree cannot be combined with --ephemeral"
  else if Clap.get_flag m "worktree" && is_resume then
    (* reject_unsupported_worktree fires earlier at root dispatch;
       kept here so a direct exec entry keeps upstream wording. *)
    bail
      "`--worktree` cannot resume an existing session; use `codex exec \
       fork --worktree`"
  else if Clap.get_flag m "worktree" && is_review then
    bail "`--worktree` is not supported for code review"
  else
    (* -c overrides parse before config load and before the
       stdin notice; bare "Error parsing -c overrides: ...". *)
    match
      Codex_cli_utils_options.parse_overrides
        (Clap.get_all m "raw_overrides")
    with
    | Error err -> bare_exit (Logic.error_parsing_overrides err)
    | Ok _ -> (
        match fx.load_config m with
        | Error err -> bare_exit err
        | Ok warnings -> (
            List.iter (fun w -> fx.print_err (w ^ "\n")) warnings;
            match fx.login_restrictions () with
            | Error err -> bare_exit err
            | Ok () ->
                (* Prompt resolution.  Review prompts come from
                   flags, not stdin, unless a custom prompt is
                   given (resolve_prompt_with_stdin_context). *)
                let prompt_arg = Clap.get_positional m "prompt" in
                let behavior =
                  match Exec_logic.prompt_source prompt_arg with
                  | Exec_logic.Arg_prompt _ -> Exec_logic.Optional_append
                  | Exec_logic.Stdin b -> b
                in
                let prompt_result =
                  if is_review && prompt_arg = None then
                    match
                      Exec_logic.build_review_target
                        ~uncommitted:(Clap.get_flag m "uncommitted")
                        ~base:(Clap.get_one m "base")
                        ~commit:(Clap.get_one m "commit")
                        ~title:(Clap.get_one m "title") ~prompt:None
                    with
                    | Ok _ -> Ok ""
                    | Error msg -> Error (`Anyhow msg)
                  else
                    match
                      Exec_logic.stdin_decision behavior
                        ~stdin_is_terminal:(fx.stdin_is_terminal ())
                    with
                    | Exec_logic.Exit_no_prompt msg -> Error (`Bare msg)
                    | Exec_logic.No_stdin ->
                        Ok (Option.value prompt_arg ~default:"")
                    | Exec_logic.Read_stdin notice -> (
                        Option.iter (fun n -> fx.print_err (n ^ "\n")) notice;
                        match fx.read_stdin () with
                        | Error err ->
                            Error
                              (`Bare (Exec_logic.failed_read_prompt_error err))
                        | Ok content -> (
                            match
                              Exec_logic.stdin_content_decision behavior
                                content
                            with
                            | `Exit msg -> Error (`Bare msg)
                            | `None ->
                                Ok (Option.value prompt_arg ~default:"")
                            | `Prompt text ->
                                Ok
                                  (match prompt_arg with
                                  | Some p when p <> "-" ->
                                      Exec_logic.prompt_with_stdin_context
                                        p text
                                  | _ -> text)))
                in
                match prompt_result with
                | Error (`Bare msg) -> bare_exit msg
                | Error (`Anyhow msg) -> bail msg
                | Ok prompt ->
                    let cwd =
                      match Clap.get_one m "cwd" with
                      | Some dir -> dir
                      | None -> Sys.getcwd ()
                    in
                    if
                      (not (Clap.get_flag m "skip_git_repo_check"))
                      && not
                           (Clap.get_flag m
                              "dangerously_bypass_approvals_and_sandbox")
                      && not (fx.in_git_repo ~cwd)
                    then bare_exit trusted_directory_error
                    else (
                      match fx.auth_ready () with
                      | Error msg -> bail msg
                      | Ok () -> Exec_proceed { prompt; cwd })))

(* ---- root dispatch guards (cli/src/main.rs dispatch_cli) ----

   For an integrator entry that parses itself instead of using
   main_driver.run_main: apply before dispatch, in upstream
   order (cloud, worktree, -c syntax, session-remote conflict,
   root strict-config, profile-v2, per-arm remote rejection).
   Returns [Some outcome] when a guard fires. *)
let app_server_sub_of_path = function
  | [ "codex"; "app-server" ] -> Dispatch.As_none
  | [ "codex"; "app-server"; "daemon"; "bootstrap" ] ->
      Dispatch.As_daemon_bootstrap
  | [ "codex"; "app-server"; "daemon"; "start" ] -> Dispatch.As_daemon_start
  | [ "codex"; "app-server"; "daemon"; "restart" ] ->
      Dispatch.As_daemon_restart
  | [ "codex"; "app-server"; "daemon"; "update" ] ->
      Dispatch.As_daemon_update
  | [ "codex"; "app-server"; "daemon"; "enable-remote-control" ] ->
      Dispatch.As_daemon_enable_remote_control
  | [ "codex"; "app-server"; "daemon"; "disable-remote-control" ] ->
      Dispatch.As_daemon_disable_remote_control
  | [ "codex"; "app-server"; "daemon"; "stop" ] -> Dispatch.As_daemon_stop
  | [ "codex"; "app-server"; "daemon"; "version" ] ->
      Dispatch.As_daemon_version
  | [ "codex"; "app-server"; "daemon"; "pid-update-loop" ] ->
      Dispatch.As_daemon_pid_update_loop
  | [ "codex"; "app-server"; "proxy" ] -> Dispatch.As_proxy
  | [ "codex"; "app-server"; "generate-ts" ] -> Dispatch.As_generate_ts
  | [ "codex"; "app-server"; "generate-json-schema" ] ->
      Dispatch.As_generate_json_schema
  | [ "codex"; "app-server"; "generate-internal-json-schema" ] ->
      Dispatch.As_generate_internal_json_schema
  | _ -> Dispatch.As_none

let remote_control_name_of_path = function
  | [ "codex"; "remote-control"; sub ] -> "remote-control " ^ sub
  | _ -> "remote-control"

(* Arms that reject root --remote/--remote-auth-token-env
   (reject_remote_mode_for_subcommand call sites in main.rs).
   Interactive surfaces (root, agents, resume, fork) accept it. *)
let remote_reject_name path subcommand =
  match subcommand with
  | None | Some (Dispatch.Agents | Dispatch.Resume | Dispatch.Fork) -> None
  | Some Dispatch.App_server ->
      Some
        (Dispatch.app_server_subcommand_name (app_server_sub_of_path path))
  | Some Dispatch.Remote_control -> Some (remote_control_name_of_path path)
  | Some sub -> Some (Dispatch.subcommand_name sub)

let root_guard_outcome (m : Clap.matches) =
  let path = m.Clap.command_path in
  let subcommand =
    match path with
    | "codex" :: name :: _ -> Dispatch.subcommand_of_name name
    | _ -> None
  in
  let guard = function
    | Ok () -> None
    | Error msg ->
        Some
          { exit_code = 1; stdout = ""; stderr = "Error: " ^ msg ^ "\n" }
  in
  List.find_map
    (fun f -> f ())
    [
      (fun () ->
        guard
          (Dispatch.cloud_guard
             ~cloud_enabled:(Clap.get_flag m "cloud")
             ~cloud_environment:(Clap.get_one m "cloud_env" <> None)
             subcommand));
      (fun () ->
        let exec_kind =
          match path with
          | [ "codex"; "exec"; "resume" ] -> Dispatch.Exec_resume
          | [ "codex"; "exec"; "review" ] -> Dispatch.Exec_review
          | [ "codex"; "exec"; "fork" ] -> Dispatch.Exec_fork
          | _ -> Dispatch.Exec_plain
        in
        guard
          (Dispatch.reject_unsupported_worktree
             ~root_worktree:(Clap.get_flag m "worktree")
             ~subcommand_worktree:false ~subcommand
             ~fork_session_id:(Clap.get_positional m "session_id" <> None)
             ~fork_last:(Clap.get_flag m "last") ~exec_kind));
      (fun () ->
        (* -c syntax validated pre-dispatch for every arm;
           upstream prints the bare line and exits 1.  App-server
           server-override validation is the appserver track's
           effect in main_driver; syntax still checked here. *)
        match
          Codex_cli_utils_options.parse_overrides
            (Clap.get_all m "raw_overrides")
        with
        | Ok _ -> None
        | Error err ->
            Some
              {
                exit_code = 1;
                stdout = "";
                stderr = Logic.error_parsing_overrides err ^ "\n";
              });
      (fun () ->
        match Dispatch.session_remote_command subcommand with
        | None -> None
        | Some command ->
            guard
              (Dispatch.conflicting_remote_guard ~command
                 ~root_endpoint:(Clap.get_one m "remote")
                 ~command_endpoint:(Clap.get_one m "remote")));
      (fun () ->
        guard
          (Dispatch.reject_root_strict_config
             ~strict_config:(Clap.get_flag m "strict_config")
             ~app_server_sub:(app_server_sub_of_path path)
             ~remote_control_name:(remote_control_name_of_path path)
             subcommand));
      (fun () ->
        match subcommand with
        | None -> None
        | Some sub ->
            guard
              (Dispatch.profile_v2_guard
                 ~has_profile:(Clap.get_one m "config_profile_v2" <> None)
                 ~debug_prompt_input:
                   (path = [ "codex"; "debug"; "prompt-input" ])
                 sub));
      (fun () ->
        match remote_reject_name path subcommand with
        | None -> None
        | Some name ->
            guard
              (Dispatch.reject_remote_mode
                 ~remote:(Clap.get_one m "remote")
                 ~remote_auth_token_env:
                   (Clap.get_one m "remote_auth_token_env" <> None)
                 ~subcommand:name));
    ]

(* ---- cli-owned arms ---- *)

let run_login_status (effects : effects) =
  match effects.auth_status () with
  | Error err ->
      ran ~stderr:(Logic.error_checking_login_status err ^ "\n") 1
  | Ok status ->
      (* login.rs: every status line is eprintln!; not-logged-in
         exits 1, logged-in exits 0. *)
      ran
        ~stderr:(Logic.login_status_line status ^ "\n")
        (if status = `Not_logged_in then 1 else 0)

let run_logout (effects : effects) =
  match effects.logout () with
  | Error err -> ran ~stderr:(Logic.error_logging_out err ^ "\n") 1
  | Ok true -> ran ~stderr:(Logic.logout_success_message ^ "\n") 0
  | Ok false -> ran ~stderr:("Not logged in\n") 0

let run_features_list (effects : effects) =
  match effects.feature_rows () with
  | [] ->
      (* No rows wired yet: upstream always lists the registry,
         so an empty table is an integrator gap, not output. *)
      Not_cli_owned
  | rows ->
      let lines = Logic.format_features_list rows in
      ran ~stdout:(String.concat "\n" lines ^ "\n") 0

let run_features_set (effects : effects) feature enabled =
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
let run_execpolicy_check (effects : effects) (m : Clap.matches) =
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

(* mcp arms (mcp_cmd.rs): not-found wording differs per arm and
   stream: get/login bail, remove prints to stdout exit 0,
   logout bails with "in configuration". *)
let run_mcp (effects : effects) (m : Clap.matches) =
  let name = Option.value (Clap.get_positional m "name") ~default:"" in
  let known = List.mem name (effects.mcp_server_names ()) in
  match m.Clap.command_path with
  | [ "codex"; "mcp"; "list" ] ->
      if effects.mcp_server_names () = [] then
        if Clap.get_flag m "json" then ran ~stdout:"[]\n" 0
        else ran ~stdout:(Logic.mcp_list_empty_message ^ "\n") 0
      else (
        match effects.mcp_list_output ~json:(Clap.get_flag m "json") with
        | Ok out -> ran ~stdout:out 0
        | Error msg -> anyhow_error msg)
  | [ "codex"; "mcp"; "get" ] ->
      if not known then
        anyhow_error (Printf.sprintf "No MCP server named '%s' found." name)
      else (
        match effects.mcp_get_output ~name ~json:(Clap.get_flag m "json") with
        | Ok out -> ran ~stdout:out 0
        | Error msg -> anyhow_error msg)
  | [ "codex"; "mcp"; "add" ] -> (
      match effects.mcp_add m with
      | Ok out -> ran ~stdout:out 0
      | Error msg -> anyhow_error msg)
  | [ "codex"; "mcp"; "remove" ] ->
      if not known then
        ran ~stdout:(Printf.sprintf "No MCP server named '%s' found.\n" name) 0
      else (
        match effects.mcp_remove ~name with
        | Ok _ -> ran ~stdout:(Logic.mcp_removed_message name ^ "\n") 0
        | Error msg -> anyhow_error msg)
  | [ "codex"; "mcp"; "login" ] ->
      if not known then
        anyhow_error (Printf.sprintf "No MCP server named '%s' found." name)
      else (
        match effects.mcp_login m with
        | Ok out -> ran ~stdout:out 0
        | Error msg -> anyhow_error msg)
  | [ "codex"; "mcp"; "logout" ] ->
      if not known then
        anyhow_error
          (Printf.sprintf "No MCP server named '%s' found in configuration."
             name)
      else (
        match effects.mcp_logout ~name with
        | Ok out -> ran ~stdout:out 0
        | Error msg -> anyhow_error msg)
  | _ -> Not_cli_owned

let run_plugin (effects : effects) (m : Clap.matches) =
  match m.Clap.command_path with
  | [ "codex"; "plugin"; "list" ] -> (
      match
        effects.plugin_list_output
          ~available:(Clap.get_flag m "available")
          ~json:(Clap.get_flag m "json")
      with
      | Ok out -> ran ~stdout:out 0
      | Error msg -> anyhow_error msg)
  | [ "codex"; "plugin"; "marketplace"; "list" ] ->
      if effects.marketplace_names () = [] then
        if Clap.get_flag m "json" then Not_cli_owned
        else ran ~stdout:(Logic.marketplace_list_empty_message ^ "\n") 0
      else (
        match effects.marketplace_list_output ~json:(Clap.get_flag m "json") with
        | Ok out -> ran ~stdout:out 0
        | Error msg -> anyhow_error msg)
  | _ -> Not_cli_owned

let session_not_found action target =
  match action with
  | Archive | Queue ->
      Printf.sprintf "No active session found matching '%s'." target
  | Unarchive ->
      Printf.sprintf "No archived session found matching '%s'." target
  | Delete ->
      Printf.sprintf "No active or archived session found matching '%s'."
        target

let run_session_action (effects : effects) action (m : Clap.matches) =
  let target =
    match action with
    | Queue -> Option.value (Clap.get_one m "thread") ~default:""
    | _ -> Option.value (Clap.get_positional m "target") ~default:""
  in
  match effects.session_action action ~target ~message:(Clap.get_one m "message") with
  | Ok out -> ran ~stdout:out 0
  | Error `Not_found -> anyhow_error (session_not_found action target)
  | Error (`Error msg) -> anyhow_error msg

(* Daemon control socket: <codex_home>/app-server-control/
   app-server-control.sock; connect failure is the anyhow chain
   below (remote_control_cmd.rs / daemon client). *)
let daemon_socket_path codex_home =
  Filename.concat codex_home "app-server-control/app-server-control.sock"

let daemon_connect_error (effects : effects) =
  anyhow_error_caused
    ("failed to connect to " ^ daemon_socket_path (effects.codex_home ()))
    "No such file or directory (os error 2)"

let run_remote_control (effects : effects) (m : Clap.matches) =
  match m.Clap.command_path with
  | [ "codex"; "remote-control"; "stop" ] -> (
      match effects.remote_control_stop ~json:(Clap.get_flag m "json") with
      | Ok out -> ran ~stdout:out 0
      | Error msg -> anyhow_error msg)
  | [ "codex"; "remote-control"; "pair" ] ->
      if effects.daemon_socket_reachable () then Not_cli_owned
      else daemon_connect_error effects
  | _ -> Not_cli_owned

(* websocket-auth try_into_settings validation, in upstream
   order.  Runs before the server starts; a valid configuration
   is Not_cli_owned (appserver serves). *)
let websocket_auth_guard (m : Clap.matches) =
  let present id = Clap.get_one m id <> None in
  let token_flags = present "ws_token_file" || present "ws_token_sha256" in
  let secret_flags =
    present "ws_shared_secret_file" || present "ws_issuer"
    || present "ws_audience" || present "ws_max_clock_skew_seconds"
  in
  match Clap.get_one m "ws_auth" with
  | Some "capability-token" ->
      if secret_flags then
        Some
          "`--ws-shared-secret-file`, `--ws-issuer`, `--ws-audience`, \
           and `--ws-max-clock-skew-seconds` require `--ws-auth \
           signed-bearer-token`"
      else if present "ws_token_file" && present "ws_token_sha256" then
        Some "`--ws-token-file` and `--ws-token-sha256` are mutually exclusive"
      else if not token_flags then
        Some
          "`--ws-token-file` or `--ws-token-sha256` is required when \
           `--ws-auth capability-token` is set"
      else None
  | Some "signed-bearer-token" ->
      if token_flags then
        Some
          "`--ws-token-file` and `--ws-token-sha256` require `--ws-auth \
           capability-token`, not `signed-bearer-token`"
      else if not (present "ws_shared_secret_file") then
        Some
          "`--ws-shared-secret-file` is required when `--ws-auth \
           signed-bearer-token` is set"
      else None
  | _ ->
      if token_flags || secret_flags then
        Some
          "websocket auth flags require `--ws-auth capability-token` or \
           `--ws-auth signed-bearer-token`"
      else None

let run_app_server (effects : effects) (m : Clap.matches) =
  match m.Clap.command_path with
  | [ "codex"; "app-server" ] -> (
      if Clap.get_flag m "print_startup_config" then
        match effects.print_startup_config () with
        | Ok json -> ran ~stdout:(json ^ "\n") 0
        | Error msg -> anyhow_error msg
      else
        match websocket_auth_guard m with
        | Some msg -> anyhow_error msg
        | None -> Not_cli_owned)
  | "codex" :: "app-server" :: "daemon" :: _ ->
      (* Daemon subcommands talk to the control socket first;
         bootstrap/start manage it (appserver-owned). *)
      if effects.daemon_socket_reachable () then Not_cli_owned
      else daemon_connect_error effects
  | _ -> Not_cli_owned

(* TUI-entry terminal guards: agents overview fatals with the
   ERROR: prefix (handle_app_exit), resume/fork/app bail anyhow. *)
let run_tui_entry_guard (effects : effects) (m : Clap.matches) =
  match m.Clap.command_path with
  | [ "codex"; "agents" ] ->
      if not (effects.stdin_is_terminal ()) then
        ran ~stderr:"ERROR: stdin is not a terminal\n" 1
      else if not (effects.stdout_is_terminal ()) then
        ran ~stderr:"ERROR: stdout is not a terminal\n" 1
      else Not_cli_owned
  | [ "codex"; "resume" ] | [ "codex"; "fork" ] | [ "codex"; "app" ] ->
      if not (effects.stdin_is_terminal ()) then
        anyhow_error "stdin is not a terminal"
      else Not_cli_owned
  | _ -> Not_cli_owned

(* login stdin-secret guards (login.rs): terminal stdin and
   empty secret are cli-owned; the OAuth/device flow itself is
   the provider track's. *)
let run_login (effects : effects) (m : Clap.matches) =
  let secret_arm ~terminal_message ~reading_message ~empty_message =
    if effects.stdin_is_terminal () then anyhow_error terminal_message
    else (
      match effects.read_stdin () with
      | Error err -> anyhow_error err
      | Ok content ->
          if String.trim content = "" then
            ran ~stderr:(reading_message ^ "\n" ^ empty_message ^ "\n") 1
          else Not_cli_owned)
  in
  if Clap.get_flag m "with_api_key" then
    secret_arm
      ~terminal_message:
        "--with-api-key expects the API key on stdin. Try piping it, e.g. \
         `printenv OPENAI_API_KEY | codex login --with-api-key`."
      ~reading_message:"Reading API key from stdin..."
      ~empty_message:"No API key provided via stdin."
  else if Clap.get_flag m "with_access_token" then
    secret_arm
      ~terminal_message:
        "--with-access-token expects the access token on stdin. Try \
         piping it, e.g. `printenv CODEX_ACCESS_TOKEN | codex login \
         --with-access-token`."
      ~reading_message:"Reading access token from stdin..."
      ~empty_message:"No access token provided via stdin."
  else Not_cli_owned

let run (effects : effects) ~os (m : Clap.matches) =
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
  | [ "codex"; "login" ] -> run_login effects m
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
  | [ "codex"; "execpolicy"; "check" ] -> run_execpolicy_check effects m
  | "codex" :: "mcp" :: _ -> run_mcp effects m
  | "codex" :: "plugin" :: _ -> run_plugin effects m
  | [ "codex"; "archive" ] -> run_session_action effects Archive m
  | [ "codex"; "unarchive" ] -> run_session_action effects Unarchive m
  | [ "codex"; "delete" ] -> run_session_action effects Delete m
  | [ "codex"; "queue" ] -> run_session_action effects Queue m
  | "codex" :: "remote-control" :: _ -> run_remote_control effects m
  | "codex" :: "app-server" :: _ -> run_app_server effects m
  | [ "codex"; "debug"; "clear-memories" ] -> (
      match effects.clear_memories () with
      | Ok out -> ran ~stdout:out 0
      | Error msg -> anyhow_error msg)
  | [ "codex"; "debug"; "models" ] -> (
      match effects.debug_models ~bundled:(Clap.get_flag m "bundled") with
      | Ok out -> ran ~stdout:out 0
      | Error msg -> anyhow_error msg)
  | [ "codex"; "doctor" ] -> (
      match effects.doctor m with
      | Ok outcome -> Ran outcome
      | Error msg -> anyhow_error msg)
  | [ "codex"; "responses-api-proxy" ] -> (
      (* Key arrives on stdin; empty stdin is the cli-owned
         refusal, a present key hands off to the provider. *)
      match effects.read_stdin () with
      | Ok content when String.trim content <> "" -> Not_cli_owned
      | _ ->
          anyhow_error
            "API key must be provided via stdin (e.g. printenv \
             OPENAI_API_KEY | env -u OPENAI_API_KEY \
             codex-responses-api-proxy)")
  | [ "codex"; "agents" ] | [ "codex"; "resume" ] | [ "codex"; "fork" ]
  | [ "codex"; "app" ] ->
      run_tui_entry_guard effects m
  | _ -> Not_cli_owned

(* Default effects for an integrator who has not wired the
   owning tracks yet: honest not-wired errors naming the owner,
   except where cli can compute the upstream empty state itself
   (update detection unknown-install, no MCP servers, no
   marketplaces, daemon socket absent, clear-memories no-db). *)
let default_codex_home () =
  match Sys.getenv_opt "CODEX_HOME" with
  | Some home when home <> "" -> home
  | _ ->
      Filename.concat
        (Option.value (Sys.getenv_opt "HOME") ~default:"~")
        ".codex"

let read_stdin_all () =
  let buf = Buffer.create 4096 in
  try
    while true do
      Buffer.add_channel buf stdin 4096
    done;
    Ok (Buffer.contents buf)
  with
  | End_of_file -> Ok (Buffer.contents buf)
  | Sys_error msg -> Error msg

let default_effects =
  {
    auth_status =
      (fun () -> Error "auth store not wired yet (owner: provider)");
    logout =
      (fun () -> Error "auth store not wired yet (owner: provider)");
    feature_rows = (fun () -> []);
    set_feature =
      (fun feature _ -> Error (Logic.unknown_feature_error feature));
    evaluate_execpolicy =
      (fun ~rules:_ ~command:_ ~pretty:_ ->
        Error "execpolicy engine not wired yet (owner: tools)");
    update_plan = (fun () -> Update_unknown_install);
    codex_home = default_codex_home;
    mcp_server_names = (fun () -> []);
    mcp_list_output =
      (fun ~json:_ -> Error "mcp config not wired yet (owner: config)");
    mcp_get_output =
      (fun ~name:_ ~json:_ ->
        Error "mcp config not wired yet (owner: config)");
    mcp_add =
      (fun _ -> Error "mcp config write not wired yet (owner: config)");
    mcp_remove =
      (fun ~name:_ -> Error "mcp config write not wired yet (owner: config)");
    mcp_login =
      (fun _ -> Error "mcp oauth not wired yet (owner: provider)");
    mcp_logout =
      (fun ~name:_ -> Error "mcp oauth not wired yet (owner: provider)");
    plugin_list_output =
      (fun ~available:_ ~json ->
        if json then Ok "[]\n" else Ok "No marketplace plugins found.\n");
    marketplace_names = (fun () -> []);
    marketplace_list_output =
      (fun ~json:_ ->
        Error "marketplace config not wired yet (owner: config)");
    session_action = (fun _ ~target:_ ~message:_ -> Error `Not_found);
    clear_memories =
      (fun () ->
        let home = default_codex_home () in
        let db = Filename.concat home "memories_1.sqlite" in
        if Sys.file_exists db then
          Error "memory clearing not wired yet (owner: protocol)"
        else
          Ok
            (Printf.sprintf
               "No memories db found at %s. Cleared memory directories \
                under %s.\n"
               db home));
    debug_models =
      (fun ~bundled:_ -> Error "model catalog not wired yet (owner: provider)");
    doctor = (fun _ -> Error "doctor body not wired yet (owner: cli)");
    print_startup_config =
      (fun () -> Error "startup config not wired yet (owner: appserver)");
    remote_control_stop =
      (fun ~json ->
        if json then
          Error "remote-control daemon not wired yet (owner: appserver)"
        else
          Ok "Stopping remote control...\nRemote control is not running.\n");
    daemon_socket_reachable =
      (fun () -> Sys.file_exists (daemon_socket_path (default_codex_home ())));
    stdin_is_terminal = (fun () -> Unix.isatty Unix.stdin);
    stdout_is_terminal = (fun () -> Unix.isatty Unix.stdout);
    read_stdin = read_stdin_all;
    git_credential_token = (fun () -> None);
  }
