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
module Utils = Codex_cli_utils_options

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

(* Rust io::Error Display: "<strerror> (os error <errno>)". *)
let os_error_display err =
  let errno =
    match err with
    | Unix.ENOENT -> 2
    | Unix.EACCES -> 13
    | Unix.ECONNREFUSED -> 111
    | Unix.ENOTDIR -> 20
    | Unix.EISDIR -> 21
    | Unix.EINVAL -> 22
    | Unix.ENAMETOOLONG -> 36
    | Unix.EPIPE -> 32
    | Unix.ENOTCONN -> 107
    | Unix.ELOOP -> 40
    | _ -> 0
  in
  let msg = Unix.error_message err in
  let msg =
    if msg = "" then msg
    else
      String.make 1 (Char.uppercase_ascii msg.[0])
      ^ String.sub msg 1 (String.length msg - 1)
  in
  if errno = 0 then msg
  else Printf.sprintf "%s (os error %d)" msg errno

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
  (* ---- round 14 root supply: plugin/marketplace writes,
     debug prompt-input, remote-control start.  Selection
     validation, empty states and output shapes are cli-owned
     below; these effects perform the state change owned by
     config/provider/appserver and return the full stdout
     (Ok) or the anyhow message without the "Error: " prefix
     (Error).  Root wiring: fill each field in bin make_effects
     (compiler-guided); until the owning track lands, root may
     supply the [default_*] bodies below, which are the exact
     empty-state behaviours. ---- *)
  (* plugin_cmd.rs run_plugin_add: find marketplace, install,
     render Added/Installed-root lines or JsonPluginAddOutput.
     Default (no marketplaces): the not-found bail. *)
  plugin_add :
    plugin_name:string ->
    marketplace_name:string ->
    json:bool ->
    (string, string) result;
  (* plugin_cmd.rs run_plugin_remove: config load, uninstall
     (store cache + clear_user_plugin), render Removed line or
     JsonPluginRemoveOutput.  Unknown plugin is a no-op
     success upstream, which is the default body. *)
  plugin_remove :
    plugin_name:string ->
    marketplace_name:string ->
    json:bool ->
    (string, string) result;
  (* marketplace_cmd.rs add: install a validated git/local
     source (guards already ran cli-side), persist config,
     render the add output.  Matches carry source/ref/sparse/
     json. *)
  marketplace_add : Clap.matches -> (string, string) result;
  (* marketplace_remove.rs: remove a configured marketplace
     (unknown name already bailed cli-side), render output. *)
  marketplace_remove :
    name:string -> json:bool -> (string, string) result;
  (* manager.rs upgrade: refresh configured Git marketplaces
     (unknown/empty arms already ran cli-side). *)
  marketplace_upgrade :
    name:string option -> json:bool -> (string, string) result;
  (* debug prompt-input: prompt construction (root/provider:
     session context + tools + optional user prompt/images),
     Ok is the pretty JSON stdout. *)
  debug_prompt_input :
    prompt:string option ->
    images:string list ->
    (string, string) result;
  (* remote_control_cmd.rs run: bare/start arms (daemon start
     + enable, or foreground when no_daemon/json/ineligible).
     Ok carries the full outcome because progress lines go to
     stdout before a possible daemon error on stderr; the
     --no-daemon-with-subcommand bail is cli-owned below. *)
  remote_control_start :
    json:bool ->
    no_daemon:bool ->
    subcommand:string option ->
    (outcome, string) result;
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
  (* Top-level `codex review` is rewritten to exec review by
     cli/src/main.rs before run_main; accept both paths so the
     integrator can route it through this startup directly. *)
  let is_review =
    path = [ "codex"; "exec"; "review" ] || path = [ "codex"; "review" ]
  in
  let is_resume = path = [ "codex"; "exec"; "resume" ] in
  (* Pre-conversion guard for top-level `codex review`
     (cli/src/main.rs Review arm, before the exec rewrite):
     root --remote/--remote-auth-token-env are rejected naming
     `review`, unlike `codex exec review` which accepts the
     exec remote endpoint.  The parse facade marks converted
     reviews with a [top_level_review] occurrence. *)
  if
    Clap.present m "top_level_review"
    && (Clap.get_one m "remote" <> None
       || Clap.get_one m "remote_auth_token_env" <> None)
  then
    match
      Dispatch.reject_remote_mode ~remote:(Clap.get_one m "remote")
        ~remote_auth_token_env:
          (Clap.get_one m "remote_auth_token_env" <> None)
        ~subcommand:"review"
    with
    | Error msg -> bail msg
    | Ok () -> assert false
  else
  (* Launch-flag guards (exec run_main head, upstream order:
     apply_launch_flags, apply_conversation_options,
     memory_preference, validate_cloud, trust/ignore, then
     output-schema/cyber, then worktree). *)
  let is_fork = path = [ "codex"; "exec"; "fork" ] in
  let has_subcommand = is_review || is_resume || is_fork in
  let prompt_present = Clap.get_positional m "prompt" <> None in
  let cloud = Clap.get_flag m "cloud" in
  let remote =
    Clap.get_one m "remote" <> None
    || Clap.get_one m "exec_remote" <> None in
  (* CloudOptions::validate parses the overrides itself
     (parse_overrides): malformed entries error out of
     validate and keys arrive canonicalised
     (use_legacy_landlock -> features.use_legacy_landlock),
     so the cloud arms below consume parsed keys, never a
     raw string scan that would skip malformed entries. *)
  let cloud_parsed_overrides =
    Utils.parse_overrides (Clap.get_all m "raw_overrides")
  in
  let cloud_override_keys =
    match cloud_parsed_overrides with
    | Ok pairs -> List.map fst pairs
    | Error _ -> []
  in
  let cloud_feature_keys =
    List.map
      (fun f -> "features." ^ f)
      (Clap.get_all m "enable" @ Clap.get_all m "disable")
  in
  let launch_guard =
    (* apply_prompt_options (launch_flags.rs) *)
    if
      (cloud || remote || is_review)
      && Clap.get_one m "web_search" <> None
    then
      Some "--web-search requires a local exec prompt, resume, or fork"
    else if
      (cloud || remote || is_review)
      && Clap.get_one m "approvals_reviewer" <> None
    then
      Some
        "--approvals-reviewer requires a local exec prompt, resume, or fork"
    else if
      Clap.get_one m "approvals_reviewer" <> None
      && Clap.get_flag m "auto_review"
    then
      Some "--approvals-reviewer cannot be combined with --approve-for-me"
    else if
      (* apply_local_value WEB_SEARCH: promptless fork *)
      is_fork && not prompt_present && Clap.get_one m "web_search" <> None
    then Some "--web-search <MODE> requires a prompt when forking"
    else if
      (* apply_launch_flags subagents *)
      (Clap.get_flag m "subagents" || Clap.get_flag m "no_subagents")
      && (has_subcommand || remote || cloud)
    then
      Some "--subagents and --no-subagents require a fresh local exec prompt"
    else if
      (* apply_conversation_options verbosity/reasoning-summary *)
      (cloud || remote) && Clap.get_one m "verbosity" <> None
    then Some "--verbosity <VALUE> requires local exec or review"
    else if
      is_fork && not prompt_present && Clap.get_one m "verbosity" <> None
    then Some "--verbosity <VALUE> requires a prompt when forking"
    else if
      (cloud || remote) && Clap.get_one m "reasoning_summary" <> None
    then Some "--reasoning-summary <VALUE> requires local exec or review"
    else if is_resume && Clap.get_one m "service_tier" <> None then
      Some "--service-tier requires a new local prompt, fork, or review"
    else if (cloud || remote) && Clap.get_one m "service_tier" <> None then
      Some "--service-tier <TIER> requires local exec or review"
    else if
      cloud
      && (match Clap.get_one m "effort" with
         | Some
             ( "none" | "minimal" | "low" | "medium" | "high" | "xhigh"
             | "max" | "ultra" | "persistent" | "disabled" )
           | None ->
             false
         | Some _ -> true)
    then
      Some
        "Unsupported --effort level for --cloud. Try low, medium, or high."
    else if
      (* memory_preference (conversation_options.rs) *)
      (is_resume || is_fork)
      && (Clap.get_flag m "read_memories"
         || Clap.get_flag m "no_read_memories")
    then
      Some
        "--read-memories and --no-read-memories require a fresh local \
         prompt or review"
    else if
      (cloud || remote)
      && (Clap.get_flag m "read_memories"
         || Clap.get_flag m "no_read_memories")
    then
      Some
        "--read-memories and --no-read-memories require local exec or review"
    else if
      (* CloudOptions::validate (utils/cli cloud_options.rs), called
         first by validate_cloud (exec remote.rs) *)
      (not cloud) && Clap.get_one m "cloud_env" <> None
    then Some "--env requires --cloud"
    else if
      cloud
      && (Clap.get_flag m "oss" || Clap.get_one m "oss_provider" <> None
         || Clap.get_one m "config_profile_v2" <> None
         || Clap.get_one m "sandbox_mode" <> None
         || Clap.get_flag m "auto_review"
         || Clap.get_flag m "dangerously_bypass_approvals_and_sandbox"
         || Clap.get_flag m "bypass_hook_trust"
         || Clap.get_flag m "worktree"
         || Clap.get_all m "add_dir" <> [])
    then
      Some
        "--cloud cannot apply local provider, profile, permission, or \
         worktree options"
    else if
      cloud
      && (match Clap.get_one m "cloud_env" with
         | Some id -> String.trim id = ""
         | None -> false)
    then Some "--env requires a saved environment ID"
    else if
      cloud
      && (match cloud_parsed_overrides with
          | Error _ -> true
          | Ok _ -> false)
    then
      Some
        (match cloud_parsed_overrides with
         | Error e -> e
         | Ok _ -> assert false)
    else if
      cloud && is_resume
      && (Clap.get_one m "cloud_env" <> None
         || Clap.get_one m "model" <> None
         || List.mem "model" cloud_override_keys)
    then
      Some "Cloud manages the environment and model when you resume or fork"
    else if
      cloud
      && List.exists
           (fun key ->
             not
               (List.mem key
                  [
                    "model"; "forced_login_method";
                    "forced_chatgpt_workspace_id";
                    "cli_auth_credentials_store";
                    "features.tui_multi_backend";
                  ]
               || String.length key >= 4
                  && String.sub key 0 4 = "tui."))
           (cloud_override_keys @ cloud_feature_keys)
    then
      Some
        (let key =
           List.find
             (fun key ->
               not
                 (List.mem key
                    [
                      "model"; "forced_login_method";
                      "forced_chatgpt_workspace_id";
                      "cli_auth_credentials_store";
                      "features.tui_multi_backend";
                    ]
                 || String.length key >= 4
                    && String.sub key 0 4 = "tui."))
             (cloud_override_keys @ cloud_feature_keys)
         in
         "--cloud cannot enforce the local config override " ^ key)
    else if
      (* validate_cloud (remote.rs) *)
      cloud
      && (remote || Clap.get_one m "remote_auth_token_env" <> None
         || Clap.get_one m "exec_remote_auth_token_env" <> None)
    then Some "--cloud cannot be combined with --remote"
    else if
      cloud
      && (Clap.get_flag m "trust" || Clap.get_flag m "ephemeral"
         || Clap.get_flag m "ignore_rules"
         || Clap.get_one m "thread_source" <> None
         || Clap.get_one m "cyber_access_program" <> None
         || Clap.get_one m "output_schema" <> None)
    then
      Some
        "--cloud does not support --trust, --ephemeral, --ignore-rules, \
         --thread-source, --cyber-access-program or --output-schema"
    else if cloud && (is_fork || is_review) then
      Some "Cloud does not support exec fork or review"
    else None
  in
  match launch_guard with
  | Some msg -> bail msg
  | None ->
  if
    Clap.get_flag m "trust" && Clap.get_flag m "ignore_user_config"
  then
    bail
      "--trust cannot be combined with --ignore-user-config: saved \
       project trust decisions must be checked"
  else if Clap.get_one m "output_schema" <> None && is_review then
    bail
      "--output-schema is not supported with `codex exec review`. Use \
       `codex exec --output-schema` with a review prompt instead."
  else if
    Clap.get_one m "cyber_access_program" <> None && is_review
  then
    bail "--cyber-access-program is not supported with `codex exec review`"
  else if
    Clap.get_one m "cyber_access_program" <> None && is_fork
    && not prompt_present
  then bail "Forking with --cyber-access-program requires a prompt"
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
    (* Root guard wording splits by entry: top-level review is
       not an exec subcommand at guard time, so it takes the
       generic supports line; exec review names code review. *)
    bail
      (if Clap.present m "top_level_review" then
         "`--worktree` supports new interactive sessions, `codex fork`, \
          `codex exec`, and `codex exec fork`"
       else "`--worktree` is not supported for code review")
  else
    (* -c overrides parse before config load and before the
       stdin notice; bare "Error parsing -c overrides: ...". *)
    match
      Codex_cli_utils_options.parse_overrides
        (Clap.get_all m "raw_overrides")
    with
    | Error err -> bare_exit (Logic.error_parsing_overrides err)
    | Ok _ -> (
        (* canonicalize cwd after -c parse, before config load;
           missing -C bails bare io error, a file canonicalises. *)
        match
          match Clap.get_one m "cwd" with
          | None -> Ok ()
          | Some dir -> (
              match Unix.stat dir with
              | _ -> Ok ()
              | exception Unix.Unix_error (err, _, _) ->
                  Error (os_error_display err))
        with
        | Error msg -> bail msg
        | Ok () -> (
        match fx.load_config m with
        | Error err -> bare_exit err
        | Ok warnings -> (
            List.iter (fun w -> fx.print_err (w ^ "\n")) warnings;
            match fx.login_restrictions () with
            | Error err -> bare_exit err
            | Ok () ->
                (* Prompt resolution (exec/src/lib.rs
                   initial_operation).  Review: build_review_request
                   -- flag targets never read stdin; a custom prompt
                   goes through resolve_prompt (a literal prompt
                   ignores piped stdin, "-" forces stdin) and must
                   be non-empty after trimming.  Fork with no
                   prompt is ForkOnly unless images / output
                   options / ephemeral require one.  Plain and
                   resume use resolve_prompt_with_stdin_context. *)
                let prompt_arg = Clap.get_positional m "prompt" in
                let is_fork = path = [ "codex"; "exec"; "fork" ] in
                let behavior =
                  match Exec_logic.prompt_source prompt_arg with
                  | Exec_logic.Arg_prompt _ -> Exec_logic.Optional_append
                  | Exec_logic.Stdin b -> b
                in
                let read_stdin_prompt behavior =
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
                            Exec_logic.stdin_content_decision behavior content
                          with
                          | `Exit msg -> Error (`Bare msg)
                          | `None -> Ok (Option.value prompt_arg ~default:"")
                          | `Prompt text ->
                              Ok
                                (match prompt_arg with
                                | Some p
                                  when p <> "-"
                                       && behavior
                                          = Exec_logic.Optional_append ->
                                    Exec_logic.prompt_with_stdin_context p
                                      text
                                | _ -> text)))
                in
                let prompt_result =
                  if is_review then
                    (* build_review_request precedence: --uncommitted,
                       --base and --commit win over a custom prompt
                       (which is then never read, not even "-"). *)
                    if
                      Clap.get_flag m "uncommitted"
                      || Clap.get_one m "base" <> None
                      || Clap.get_one m "commit" <> None
                    then
                      match
                        Exec_logic.build_review_target
                          ~uncommitted:(Clap.get_flag m "uncommitted")
                          ~base:(Clap.get_one m "base")
                          ~commit:(Clap.get_one m "commit")
                          ~title:(Clap.get_one m "commit_title") ~prompt:None
                      with
                      | Ok _ -> Ok ""
                      | Error msg -> Error (`Anyhow msg)
                    else
                      match prompt_arg with
                      | Some prompt when prompt <> "-" -> (
                          match
                            Exec_logic.build_review_target ~uncommitted:false
                              ~base:None ~commit:None ~title:None
                              ~prompt:(Some prompt)
                          with
                          | Ok (Exec_logic.Custom text) -> Ok text
                          | Ok _ -> Ok prompt
                          | Error msg -> Error (`Anyhow msg))
                      | Some _ -> (
                          (* "-" custom prompt: resolve_prompt forces
                             stdin, then the trimmed-empty check. *)
                          match read_stdin_prompt Exec_logic.Forced with
                          | Error _ as err -> err
                          | Ok text ->
                              if String.trim text = "" then
                                Error
                                  (`Anyhow "Review prompt cannot be empty")
                              else Ok (String.trim text))
                      | None -> (
                          match
                            Exec_logic.build_review_target ~uncommitted:false
                              ~base:None ~commit:None ~title:None ~prompt:None
                          with
                          | Ok _ -> Ok ""
                          | Error msg -> Error (`Anyhow msg))
                  else if is_fork && prompt_arg = None then
                    if Clap.get_all m "images" <> [] then
                      Error (`Anyhow "Forking with images requires a prompt")
                    else if
                      Clap.get_one m "output_schema" <> None
                      || Clap.get_one m "last_message_file" <> None
                    then
                      Error
                        (`Anyhow "Forking with output options requires a prompt")
                    else if Clap.get_flag m "ephemeral" then
                      Error (`Anyhow "Ephemeral forks require a prompt")
                    else Ok ""
                  else read_stdin_prompt behavior
                in
                (* load_output_schema runs in the plain, resume and
                   fork-with-prompt arms after prompt resolution
                   (bare eprintln + exit 1); review and promptless
                   fork never reach it here. *)
                let prompt_result =
                  match prompt_result with
                  | Ok _
                    when (not is_review)
                         && not (is_fork && prompt_arg = None) -> (
                      match
                        Exec_logic.load_output_schema
                          (Clap.get_one m "output_schema")
                      with
                      | Ok _ -> prompt_result
                      | Error msg -> Error (`Bare msg))
                  | _ -> prompt_result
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
                    else
                      (* BoundOutput::open binds the last-message
                         file before the client/auth check (created
                         if missing, truncated only when written);
                         a promptless fork then skips the auth check
                         entirely (ForkOnly arm upstream). *)
                      let bound_error =
                        match Clap.get_one m "last_message_file" with
                        | None -> None
                        | Some path ->
                            let leaf =
                              match String.rindex_opt path '/' with
                              | Some i ->
                                  String.sub path (i + 1)
                                    (String.length path - i - 1)
                              | None -> path
                            in
                            let inherited =
                              path = "/dev/stdout" || path = "/dev/stderr"
                              || (String.length path > 8
                                 && String.sub path 0 8 = "/dev/fd/")
                              || (String.length path > 14
                                 && String.sub path 0 14 = "/proc/self/fd/")
                            in
                            if leaf = "" || leaf = "." || leaf = ".." then
                              Some (path, "output must name a file")
                            else if inherited then None
                            else (
                              match
                                Unix.openfile path
                                  [ Unix.O_WRONLY; Unix.O_CREAT ] 0o666
                              with
                              | fd ->
                                  let links =
                                    try (Unix.fstat fd).Unix.st_nlink
                                    with Unix.Unix_error _ -> 1
                                  in
                                  Unix.close fd;
                                  if links > 1 then
                                    Some
                                      (path, "output has multiple hard links")
                                  else None
                              | exception Unix.Unix_error (err, _, _) ->
                                  let errno =
                                    match err with
                                    | Unix.ENOENT -> 2
                                    | Unix.EACCES -> 13
                                    | Unix.EISDIR -> 21
                                    | Unix.ENOTDIR -> 20
                                    | Unix.ELOOP -> 40
                                    | _ -> 1
                                  in
                                  Some
                                    ( path,
                                      Printf.sprintf "%s (os error %d)"
                                        (String.capitalize_ascii
                                           (Unix.error_message err))
                                        errno ))
                      in
                      match bound_error with
                      | Some (path, err) ->
                          bail
                            (Printf.sprintf
                               "Failed to open last message file %S: %s" path
                               err)
                      | None ->
                          if is_fork && prompt_arg = None then
                            Exec_proceed { prompt; cwd }
                          else (
                            match fx.auth_ready () with
                            | Error msg -> bail msg
                            | Ok () -> Exec_proceed { prompt; cwd }))))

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
   Interactive surfaces (root, agents, resume, fork) and the
   session commands (archive/delete/unarchive/queue, explicit
   remote app-server clients) accept it.  Nested arms name the
   full subcommand path (features list, debug models,
   execpolicy check). *)
let remote_reject_name path subcommand =
  match subcommand with
  | None
  | Some
      ( Dispatch.Agents | Dispatch.Resume | Dispatch.Fork | Dispatch.Archive
      | Dispatch.Delete | Dispatch.Unarchive | Dispatch.Queue ) ->
      None
  | Some Dispatch.App_server ->
      Some
        (Dispatch.app_server_subcommand_name (app_server_sub_of_path path))
  | Some Dispatch.Remote_control -> Some (remote_control_name_of_path path)
  | Some (Dispatch.Features | Dispatch.Debug | Dispatch.Execpolicy) ->
      Some (String.concat " " (List.tl path))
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
        (* Converted top-level review: pre-conversion remote
           rejection (see run_exec_startup). *)
        if Clap.present m "top_level_review" then
          guard
            (Dispatch.reject_remote_mode ~remote:(Clap.get_one m "remote")
               ~remote_auth_token_env:
                 (Clap.get_one m "remote_auth_token_env" <> None)
               ~subcommand:"review")
        else None);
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
        (* Converted top-level review was not an exec subcommand
           at upstream guard time: generic supports wording. *)
        let subcommand =
          if Clap.present m "top_level_review" then Some Dispatch.Review
          else subcommand
        in
        guard
          (Dispatch.reject_unsupported_worktree
             ~root_worktree:(Clap.get_flag m "worktree")
             ~subcommand_worktree:false ~subcommand
             ~fork_session_id:(Clap.get_positional m "session_id" <> None)
             ~fork_last:(Clap.get_flag m "last") ~exec_kind));
      (fun () ->
        (* expand_flags (config_override_args.rs): feature
           toggles validate for every subcommand, enables in
           order then disables, before dispatch. *)
        match
          Dispatch.feature_toggles_to_overrides
            ~is_known:Codex_cli_feature_toggle_keys.is_known_feature_key
            ~enable:(Clap.get_all m "enable")
            ~disable:(Clap.get_all m "disable")
        with
        | Ok _ -> None
        | Error msg ->
            Some
              { exit_code = 1; stdout = ""; stderr = "Error: " ^ msg ^ "\n" });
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
      (fun () ->
        (* -c syntax surfaces in the arm body, after the dispatch
           guards above, with per-arm wording (see Dispatch). *)
        match
          Codex_cli_utils_options.parse_overrides
            (Clap.get_all m "raw_overrides")
        with
        | Ok _ -> None
        | Error err -> (
            match
              Dispatch.overrides_error_line
                (Dispatch.overrides_error_style_of_path path)
                err
            with
            | None -> None
            | Some line ->
                Some { exit_code = 1; stdout = ""; stderr = line ^ "\n" }));
      (fun () ->
        (* Root interactive entry: stdin must be a terminal
           (tui run_main guard; agents/resume/fork carry their
           own in run_tui_entry_guard).  After -c parsing. *)
        if path = [ "codex" ] && not (Unix.isatty Unix.stdin) then
          Some
            {
              exit_code = 1;
              stdout = "";
              stderr = "Error: stdin is not a terminal\n";
            }
        else None);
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
    (* fs::read: directory read fails EISDIR, bare io cause. *)
    match Unix.openfile path [ Unix.O_RDONLY ] 0 with
    | exception Unix.Unix_error (err, _, _) ->
        Error (path, os_error_display err)
    | fd -> (
        let buf = Buffer.create 4096 in
        let chunk = Bytes.create 8192 in
        let rec loop () =
          match Unix.read fd chunk 0 (Bytes.length chunk) with
          | 0 -> Ok (path, Buffer.contents buf)
          | n ->
              Buffer.add_subbytes buf chunk 0 n;
              loop ()
        in
        match loop () with
        | result ->
            Unix.close fd;
            result
        | exception Unix.Unix_error (err, _, _) ->
            Unix.close fd;
            Error (path, os_error_display err))
  in
  let rec read_all acc = function
    | [] -> Ok (List.rev acc)
    | path :: rest -> (
        match read_rules path with
        | Ok pair -> read_all (pair :: acc) rest
        | Error e -> Error e)
  in
  match read_all [] rules with
  | Error (path, cause) ->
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
      (* run_add validates the name before transport/write
         (mcp_cmd.rs); the login-hint line only follows a
         streamable-HTTP add whose login support is unknown --
         a stdio add prints just the added line, and a bearer
         token env var makes support unsupported (no hint).
         Normalise the effect stdout to that shape. *)
      match Logic.validate_mcp_server_name name with
      | Error msg -> anyhow_error msg
      | Ok () -> (
          match effects.mcp_add m with
          | Ok out ->
              let added = Logic.mcp_added_message name ^ "\n" in
              let hint =
                Printf.sprintf
                  "MCP server may or may not require login. Run `codex \
                   mcp login %s` to login.\n"
                  name
              in
              let strip_suffix s suffix =
                let ls = String.length s and lf = String.length suffix in
                if ls >= lf && String.sub s (ls - lf) lf = suffix then
                  String.sub s 0 (ls - lf)
                else s
              in
              let stdout =
                if
                  String.length out >= String.length added
                  && String.sub out 0 (String.length added) = added
                then
                  if Clap.get_one m "url" = None then added
                  else if Clap.get_one m "bearer_token_env_var" <> None
                  then strip_suffix out hint
                  else out
                else out
              in
              ran ~stdout 0
          | Error msg ->
              (* The config write-back error for --env with
                 --url arrives already carrying the anyhow
                 "Error: " prefix; strip it so the shape stays
                 single-prefixed (oracle: "Error: command is
                 required"). *)
              let msg =
                if
                  String.length msg >= 7
                  && String.sub msg 0 7 = "Error: "
                then String.sub msg 7 (String.length msg - 7)
                else msg
              in
              anyhow_error msg))
  | [ "codex"; "mcp"; "remove" ] -> (
      (* run_remove validates the name before the lookup. *)
      match Logic.validate_mcp_server_name name with
      | Error msg -> anyhow_error msg
      | Ok () ->
      if not known then
        ran ~stdout:(Printf.sprintf "No MCP server named '%s' found.\n" name) 0
      else (
        match effects.mcp_remove ~name with
        | Ok _ -> ran ~stdout:(Logic.mcp_removed_message name ^ "\n") 0
        | Error msg -> anyhow_error msg))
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

(* JsonPluginListOutput {installed, available} pretty JSON and
   the marketplace list {"marketplaces": [...]} shape are
   cli-owned (plugin_cmd.rs / marketplace_cmd.rs); an effect
   returning a bare [] for the empty state is normalised. *)
let plugin_list_empty_json =
  "{\n  \"installed\": [],\n  \"available\": []\n}\n"

let marketplace_list_empty_json = "{\n  \"marketplaces\": []\n}\n"

(* Valid-selection write arms delegate to the round-14 supply
   effects; Ok is full stdout, Error the anyhow message. *)
let supply_stdout result =
  match result with
  | Ok out -> ran ~stdout:out 0
  | Error msg -> anyhow_error msg

let run_plugin (effects : effects) (m : Clap.matches) =
  match m.Clap.command_path with
  | [ "codex"; "plugin"; "list" ] -> (
      let json = Clap.get_flag m "json" in
      match
        effects.plugin_list_output
          ~available:(Clap.get_flag m "available")
          ~json
      with
      | Ok out ->
          (* Empty-state shapes are cli-owned (plugin_cmd.rs
             render: marketplace-filtered empty list names the
             marketplace); normalise a generic empty effect
             output, as with the bare [] JSON precedent. *)
          let stdout =
            if json && String.trim out = "[]" then plugin_list_empty_json
            else if
              (not json)
              && String.trim out = "No marketplace plugins found."
            then
              match Clap.get_one m "marketplace_name" with
              | Some name ->
                  Printf.sprintf "No plugins found in marketplace `%s`.\n"
                    name
              | None -> out
            else out
          in
          ran ~stdout 0
      | Error msg -> anyhow_error msg)
  | [ "codex"; "plugin"; "marketplace"; "add" ] -> (
      (* parse_marketplace_source + sparse/local validation
         (core-plugins marketplace_add/source.rs): source
         classification and its error arms are cli-owned; a
         valid git or local source delegates to the install
         effect (config track). *)
      let raw =
        Option.value (Clap.get_positional m "source") ~default:""
      in
      let source = String.trim raw in
      let starts prefix s =
        let lp = String.length prefix in
        String.length s >= lp && String.sub s 0 lp = prefix
      in
      let looks_local s =
        starts "/" s || starts "./" s || starts "../" s || starts "~/" s
        || s = "." || s = ".."
        || (String.length s >= 3
            && ((s.[0] >= 'a' && s.[0] <= 'z')
                || (s.[0] >= 'A' && s.[0] <= 'Z'))
            && s.[1] = ':' && (s.[2] = '\\' || s.[2] = '/'))
        || starts "\\\\" s
      in
      let is_ssh s =
        starts "ssh://" s
        || (starts "git@" s && String.contains s ':')
      in
      let split_ref s =
        match String.rindex_opt s '#' with
        | Some i ->
            ( String.sub s 0 i,
              let r =
                String.trim
                  (String.sub s (i + 1) (String.length s - i - 1))
              in
              if r = "" then None else Some r )
        | None ->
            if
              (not (looks_local s))
              && (let rec has_scheme i =
                    i + 2 < String.length s
                    && ((s.[i] = ':' && s.[i + 1] = '/' && s.[i + 2] = '/')
                        || has_scheme (i + 1))
                  in
                  not (has_scheme 0))
              && not (is_ssh s)
            then
              match String.rindex_opt s '@' with
              | Some i ->
                  ( String.sub s 0 i,
                    let r =
                      String.trim
                        (String.sub s (i + 1) (String.length s - i - 1))
                    in
                    if r = "" then None else Some r )
              | None -> (s, None)
            else (s, None)
      in
      if source = "" then
        anyhow_error "marketplace source must not be empty"
      else
        let base, parsed_ref = split_ref source in
        let ref_name =
          match Clap.get_one m "ref_name" with
          | Some _ as r -> r
          | None -> parsed_ref
        in
        let sparse = Clap.get_all m "sparse_paths" <> [] in
        if looks_local base then
          if ref_name <> None then
            anyhow_error
              "--ref is only supported for git marketplace sources"
          else
            let expanded =
              if starts "~/" base then
                match Sys.getenv_opt "HOME" with
                | Some home ->
                    home ^ String.sub base 1 (String.length base - 1)
                | None -> base
              else base
            in
            match Unix.realpath expanded with
            | exception Unix.Unix_error (err, _, _) ->
                anyhow_error
                  (Printf.sprintf
                     "failed to resolve local marketplace source path: %s"
                     (os_error_display err))
            | path -> (
                match (Unix.stat path).Unix.st_kind with
                | Unix.S_REG ->
                    anyhow_error
                      "local marketplace source must be a directory, not \
                       a file"
                | _ ->
                    if sparse then
                      anyhow_error
                        "--sparse is only supported for git marketplace \
                         sources"
                    else if
                      List.exists
                        (fun rel ->
                          Sys.file_exists (path ^ "/" ^ rel)
                          && not (Sys.is_directory (path ^ "/" ^ rel)))
                        [
                          ".agents/plugins/marketplace.json";
                          ".agents/plugins/api_marketplace.json";
                          ".claude-plugin/marketplace.json";
                          ".cursor-plugin/marketplace.json";
                        ]
                    then supply_stdout (effects.marketplace_add m)
                    else
                      anyhow_error
                        (Printf.sprintf
                           "invalid marketplace file `%s`: marketplace \
                            root does not contain a supported manifest"
                           path))
        else if
          is_ssh base || starts "http://" base || starts "https://" base
        then supply_stdout (effects.marketplace_add m)
        else
          let segment_ok seg =
            seg <> ""
            && String.for_all
                 (fun c ->
                   (c >= 'a' && c <= 'z')
                   || (c >= 'A' && c <= 'Z')
                   || (c >= '0' && c <= '9')
                   || c = '-' || c = '_' || c = '.')
                 seg
          in
          match String.split_on_char '/' base with
          | [ owner; repo ] when segment_ok owner && segment_ok repo ->
              supply_stdout (effects.marketplace_add m)
          | _ ->
              anyhow_error
                "invalid marketplace source format; expected owner/repo, \
                 a git URL, or a local marketplace path")
  | [ "codex"; "plugin"; "marketplace"; "list" ] ->
      if effects.marketplace_names () = [] then
        if Clap.get_flag m "json" then
          ran ~stdout:marketplace_list_empty_json 0
        else ran ~stdout:(Logic.marketplace_list_empty_message ^ "\n") 0
      else (
        match effects.marketplace_list_output ~json:(Clap.get_flag m "json") with
        | Ok out -> ran ~stdout:out 0
        | Error msg -> anyhow_error msg)
  | [ "codex"; "plugin"; "marketplace"; "remove" ] -> (
      (* marketplace_remove.rs: unconfigured bails, else delegate. *)
      let name =
        Option.value (Clap.get_positional m "marketplace_name") ~default:""
      in
      if List.mem name (effects.marketplace_names ()) then
        supply_stdout
          (effects.marketplace_remove ~name ~json:(Clap.get_flag m "json"))
      else
        anyhow_error
          (Printf.sprintf
             "marketplace `%s` is not configured or installed" name))
  | [ "codex"; "plugin"; "marketplace"; "upgrade" ] -> (
      (* manager.rs upgrade: unknown / empty-configured arms. *)
      match Clap.get_positional m "marketplace_name" with
      | Some name ->
          if List.mem name (effects.marketplace_names ()) then
            supply_stdout
              (effects.marketplace_upgrade ~name:(Some name)
                 ~json:(Clap.get_flag m "json"))
          else
            anyhow_error
              (Printf.sprintf
                 "marketplace `%s` is not configured as a Git marketplace"
                 name)
      | None ->
          if effects.marketplace_names () <> [] then
            supply_stdout
              (effects.marketplace_upgrade ~name:None
                 ~json:(Clap.get_flag m "json"))
          else if Clap.get_flag m "json" then
            ran
              ~stdout:
                "{\n  \"selectedMarketplaces\": [],\n  \
                 \"upgradedRoots\": [],\n  \"errors\": []\n}\n"
              0
          else
            ran ~stdout:"No configured Git marketplaces to upgrade.\n" 0)
  | [ "codex"; "plugin"; ("add" | "remove") ] -> (
      (* parse_plugin_selection (plugin_cmd.rs): the selector
         validation is cli-owned; a valid selection delegates
         to the plugin_add/plugin_remove supply effects
         (config track state).  PluginId::parse splits on the
         last '@' with both sides non-empty. *)
      let plugin =
        Option.value (Clap.get_positional m "plugin") ~default:""
      in
      let marketplace = Clap.get_one m "marketplace_name" in
      let supply plugin_name marketplace_name =
        let json = Clap.get_flag m "json" in
        supply_stdout
          (if List.nth m.Clap.command_path 2 = "add" then
             effects.plugin_add ~plugin_name ~marketplace_name ~json
           else effects.plugin_remove ~plugin_name ~marketplace_name ~json)
      in
      (* validate_plugin_segment (core-plugin-common/plugin_id.rs) *)
      let validate_segment segment kind =
        let allow_dots = kind = "plugin name" in
        let contains_dotdot =
          let rec go i =
            i + 1 < String.length segment
            && ((segment.[i] = '.' && segment.[i + 1] = '.') || go (i + 1))
          in
          go 0
        in
        if segment = "" then
          Error (Printf.sprintf "invalid %s: must not be empty" kind)
        else if allow_dots && (segment = "." || segment = "..") then
          Error
            (Printf.sprintf "invalid %s: path traversal is not allowed" kind)
        else if
          allow_dots
          && (segment.[0] = '.'
             || segment.[String.length segment - 1] = '.'
             || contains_dotdot)
        then
          Error
            (Printf.sprintf
               "invalid %s: dots must separate non-empty name segments" kind)
        else if
          not
            (String.for_all
               (fun ch ->
                 (ch >= 'a' && ch <= 'z')
                 || (ch >= 'A' && ch <= 'Z')
                 || (ch >= '0' && ch <= '9')
                 || ch = '-' || ch = '_' || (allow_dots && ch = '.'))
               segment)
        then
          Error
            (Printf.sprintf "invalid %s: only %s are allowed" kind
               (if allow_dots then
                  "ASCII letters, digits, `.`, `_`, and `-`"
                else "ASCII letters, digits, `_`, and `-`"))
        else Ok ()
      in
      let parsed_id =
        match String.rindex_opt plugin '@' with
        | Some i when i > 0 && i < String.length plugin - 1 ->
            let name = String.sub plugin 0 i in
            let mkt =
              String.sub plugin (i + 1) (String.length plugin - i - 1)
            in
            if
              validate_segment name "plugin name" = Ok ()
              && validate_segment mkt "marketplace name" = Ok ()
            then Some (name, mkt)
            else None
        | _ -> None
      in
      match (parsed_id, marketplace) with
      | None, Some specified -> (
          (* PluginId::new(plugin, marketplace) error surfaces. *)
          match validate_segment plugin "plugin name" with
          | Error msg -> anyhow_error msg
          | Ok () -> (
              match validate_segment specified "marketplace name" with
              | Error msg -> anyhow_error msg
              | Ok () -> supply plugin specified))
      | Some (_, id_marketplace), Some specified
        when id_marketplace <> specified ->
          anyhow_error
            (Printf.sprintf
               "plugin id `%s` belongs to marketplace `%s`, but \
                --marketplace specified `%s`"
               plugin id_marketplace specified)
      | None, None ->
          anyhow_error
            "plugin requires --marketplace unless passed as \
             <plugin>@<marketplace>"
      | Some (name, mkt), _ -> supply name mkt)
  | _ -> Not_cli_owned

(* Session target wording (session_archive_commands.rs /
   session_queue_commands.rs): a UUID target skips name lookup
   and the RPC failure surfaces as "failed to <action> session"
   (queue: the thread/queue/add chain); a name target that does
   not resolve is "No <scope> session found matching '<name>'." *)
let is_uuid_target target =
  match Clap.validate_value Clap.Thread_id_uuid target with
  | Ok _ -> true
  | Error _ -> false

let session_not_found ?(force = false) action target =
  if is_uuid_target target then
    match action with
    | Archive -> "failed to archive session"
    | Delete ->
        if force then "failed to delete session"
        else
          Printf.sprintf
            "No active or archived session found matching '%s'." target
    | Unarchive -> "failed to unarchive session"
    | Queue ->
        Printf.sprintf
          "failed to queue session message: thread/queue/add failed: \
           failed to read thread: invalid thread-store request: no \
           rollout found for thread id %s (code -32603)"
          target
  else
    match action with
    | Archive | Queue ->
        Printf.sprintf "No active session found matching '%s'." target
    | Unarchive ->
        Printf.sprintf "No archived session found matching '%s'." target
    | Delete ->
        Printf.sprintf "No active or archived session found matching '%s'."
          target

(* Explicit --remote session commands connect to the remote app
   server before resolving the target; a refused/unreachable
   endpoint is cli-owned wording (archive/delete/unarchive: the
   wrap context only; queue: the full chain).  A reachable
   endpoint delegates to the session effect (live remote
   execution is the appserver/tui tracks'). *)
let remote_connect_failure action endpoint =
  let parse_endpoint () =
    let strip_prefix prefix =
      if
        String.length endpoint >= String.length prefix
        && String.sub endpoint 0 (String.length prefix) = prefix
      then
        Some
          (String.sub endpoint (String.length prefix)
             (String.length endpoint - String.length prefix))
      else None
    in
    match strip_prefix "unix://" with
    | Some path -> `Unix path
    | None -> (
        let authority =
          match strip_prefix "ws://" with
          | Some rest -> Some rest
          | None -> strip_prefix "wss://"
        in
        match authority with
        | None -> `Unknown
        | Some rest ->
            let host_port =
              match String.index_opt rest '/' with
              | Some i -> String.sub rest 0 i
              | None -> rest
            in
            (match String.rindex_opt host_port ':' with
            | Some i ->
                let host = String.sub host_port 0 i in
                let port =
                  int_of_string_opt
                    (String.sub host_port (i + 1)
                       (String.length host_port - i - 1))
                in
                (match port with
                | Some port -> `Tcp (host, port)
                | None -> `Unknown)
            | None -> `Unknown))
  in
  let connect sockaddr =
    let sock =
      Unix.socket
        (match sockaddr with
        | Unix.ADDR_UNIX _ -> Unix.PF_UNIX
        | Unix.ADDR_INET _ -> Unix.PF_INET)
        Unix.SOCK_STREAM 0
    in
    Unix.set_nonblock sock;
    let result =
      try
        Unix.connect sock sockaddr;
        Ok ()
      with
      | Unix.Unix_error (Unix.EINPROGRESS, _, _) -> (
          match Unix.select [] [ sock ] [] 5.0 with
          | _, _ :: _, _ -> (
              match Unix.getsockopt_error sock with
              | None -> Ok ()
              | Some err -> Error err)
          | _ -> Error Unix.ETIMEDOUT)
      | Unix.Unix_error (err, _, _) -> Error err
    in
    (try Unix.close sock with _ -> ());
    result
  in
  let failure =
    match parse_endpoint () with
    | `Unknown -> None
    | `Unix "" -> None
    | `Unix path -> (
        match connect (Unix.ADDR_UNIX path) with
        | Ok () -> None
        | Error err -> Some err)
    | `Tcp (host, port) -> (
        let addr =
          try
            (Unix.gethostbyname host).Unix.h_addr_list.(0)
          with _ -> Unix.inet_addr_of_string "127.0.0.1"
        in
        match connect (Unix.ADDR_INET (addr, port)) with
        | Ok () -> None
        | Error err -> Some err)
  in
  match failure with
  | None -> None
  | Some err ->
      let io_error =
        Printf.sprintf "IO error: %s (os error %d)"
          (Unix.error_message err)
          (match err with
          | Unix.ECONNREFUSED -> 111
          | Unix.ENOENT -> 2
          | Unix.ETIMEDOUT -> 110
          | Unix.EHOSTUNREACH -> 113
          | Unix.ECONNRESET -> 104
          | Unix.EACCES -> 13
          | _ -> 1)
      in
      Some
        (match action with
        | Queue ->
            let url =
              if
                String.length endpoint > 0
                && endpoint.[String.length endpoint - 1] = '/'
              then endpoint
              else if
                (* ws://host:port with no path normalises to / *)
                match String.index_opt endpoint '/' with
                | Some i ->
                    String.index_from_opt endpoint (i + 2) '/' = None
                | None -> true
              then endpoint ^ "/"
              else endpoint
            in
            Printf.sprintf
              "failed to connect to remote app server: failed to \
               connect to remote app server at `%s`: %s"
              url io_error
        | Archive | Delete | Unarchive ->
            "failed to connect to remote app server")

(* queue_cmd.rs validate_options over supplied longs (root +
   queue scopes, argv order). *)
let queue_supplied_longs (m : Clap.matches) =
  let long_of_id = function
    | "raw_overrides" -> Some "config"
    | "images" -> Some "image"
    | "cwd" -> Some "cd"
    | "config_profile_v2" -> Some "profile"
    | "sandbox_mode" -> Some "sandbox"
    | "oss_provider" -> Some "local-provider"
    | "auto_review" -> Some "approve-for-me"
    | "dangerously_bypass_approvals_and_sandbox" ->
        Some "dangerously-bypass-approvals-and-sandbox"
    | "bypass_hook_trust" -> Some "dangerously-bypass-hook-trust"
    | "add_dir" -> Some "add-dir"
    | "approval_policy" -> Some "ask-for-approval"
    | "web_search" -> Some "search"
    | "thread" | "message" | "resume" -> None
    | id -> Some (String.map (fun c -> if c = '_' then '-' else c) id)
  in
  List.filter_map (fun o -> long_of_id o.Clap.arg_id) m.Clap.occurrences

let run_session_action (effects : effects) action (m : Clap.matches) =
  let target =
    match action with
    | Queue -> Option.value (Clap.get_one m "thread") ~default:""
    | _ -> Option.value (Clap.get_positional m "target") ~default:""
  in
  (* delete_action: --force requires a UUID, before connecting. *)
  if
    action = Delete && Clap.get_flag m "force"
    && not (is_uuid_target target)
  then
    anyhow_error
      "--force requires a session UUID; names must be confirmed \
       interactively"
  else
    let queue_validation =
      if action <> Queue then Ok ()
      else
        Logic.queue_validate_args
          ~supplied_longs:(queue_supplied_longs m)
          ~has_remote:(Clap.get_one m "remote" <> None)
          ~has_positional_prompt:(Clap.get_positional m "prompt" <> None)
          ~config_override_keys:
            (List.filter_map
               (fun raw ->
                 match String.index_opt raw '=' with
                 | Some i -> Some (String.sub raw 0 i)
                 | None -> None)
               (Clap.get_all m "raw_overrides"))
    in
    match queue_validation with
    | Error msg -> anyhow_error msg
    | Ok () -> (
        match Clap.get_one m "remote" with
        | Some endpoint -> (
            match remote_connect_failure action endpoint with
            | Some msg -> anyhow_error msg
            | None -> (
                match
                  effects.session_action action ~target
                    ~message:(Clap.get_one m "message")
                with
                | Ok out -> ran ~stdout:out 0
                | Error `Not_found ->
                    anyhow_error
                      (session_not_found ~force:(Clap.get_flag m "force")
                         action target)
                | Error (`Error msg) -> anyhow_error msg))
        | None -> (
            match
              effects.session_action action ~target
                ~message:(Clap.get_one m "message")
            with
            | Ok out -> ran ~stdout:out 0
            | Error `Not_found ->
                anyhow_error
                      (session_not_found ~force:(Clap.get_flag m "force")
                         action target)
            | Error (`Error msg) -> anyhow_error msg))

(* Daemon control socket: <codex_home>/app-server-control/
   app-server-control.sock; connect failure is the anyhow chain
   below (remote_control_cmd.rs / daemon client). *)
let daemon_socket_path codex_home =
  Filename.concat codex_home "app-server-control/app-server-control.sock"

let daemon_connect_error (effects : effects) =
  anyhow_error_caused
    ("failed to connect to " ^ daemon_socket_path (effects.codex_home ()))
    "No such file or directory (os error 2)"

(* LifecycleOutput JSON shape is cli-owned: status, backend?,
   pid?, managedCodexPath, managedCodexVersion, socketPath,
   cliVersion?, appServerVersion?.  An effect returning only
   status/cliVersion for the not-running state is completed
   from CODEX_HOME (managed install + control socket paths). *)
let remote_control_stop_json (effects : effects) out =
  let contains needle =
    let n = String.length needle and h = String.length out in
    let rec go i = i + n <= h && (String.sub out i n = needle || go (i + 1)) in
    go 0
  in
  if contains "\"managedCodexPath\"" then out
  else
    let cli_version =
      let marker = "\"cliVersion\":\"" in
      let n = String.length marker and h = String.length out in
      let rec find i =
        if i + n > h then None
        else if String.sub out i n = marker then
          match String.index_from_opt out (i + n) '"' with
          | Some j -> Some (String.sub out (i + n) (j - i - n))
          | None -> None
        else find (i + 1)
      in
      find 0
    in
    let home = effects.codex_home () in
    Printf.sprintf
      "{\"status\":\"notRunning\",\"managedCodexPath\":\"%s\",\
       \"managedCodexVersion\":null,\"socketPath\":\"%s\"%s}\n"
      (Filename.concat home "packages/app-server-daemon/current/bin/codex")
      (daemon_socket_path home)
      (match cli_version with
      | Some v -> Printf.sprintf ",\"cliVersion\":\"%s\"" v
      | None -> "")

let run_remote_control (effects : effects) (m : Clap.matches) =
  (* remote_control_cmd.rs run: --no-daemon with any
     subcommand bails before config/daemon work. *)
  let subcommand =
    match m.Clap.command_path with
    | [ "codex"; "remote-control"; name ] -> Some name
    | _ -> None
  in
  if Clap.get_flag m "no_daemon" && subcommand <> None then
    anyhow_error
      "`--no-daemon` cannot be used with a remote-control subcommand"
  else
    match m.Clap.command_path with
    | [ "codex"; "remote-control" ] | [ "codex"; "remote-control"; "start" ]
      -> (
        match
          effects.remote_control_start ~json:(Clap.get_flag m "json")
            ~no_daemon:(Clap.get_flag m "no_daemon") ~subcommand
        with
        | Ok outcome -> Ran outcome
        | Error msg -> anyhow_error msg)
    | [ "codex"; "remote-control"; "stop" ] -> (
      let json = Clap.get_flag m "json" in
      match effects.remote_control_stop ~json with
      | Ok out ->
          ran
            ~stdout:(if json then remote_control_stop_json effects out else out)
            0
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


(* app-server proxy (cli/src/app_server_proxy.rs): connect to the
   control socket (default <codex_home>/app-server-control/
   app-server-control.sock) and relay bytes stdio <-> socket.
   Connect failure is the anyhow chain; the relay itself streams
   (outcome stdout stays empty, bytes go straight to stdout). *)
let run_app_server_proxy (effects : effects) (m : Clap.matches) =
  let socket_path =
    match Clap.get_one m "socket_path" with
    | Some path -> path
    | None -> daemon_socket_path (effects.codex_home ())
  in
  let fd = Unix.socket Unix.PF_UNIX Unix.SOCK_STREAM 0 in
  match Unix.connect fd (Unix.ADDR_UNIX socket_path) with
  | exception Unix.Unix_error (err, _, _) ->
      Unix.close fd;
      anyhow_error_caused
        ("failed to connect to socket at " ^ socket_path)
        (os_error_display err)
  | () ->
      let buf = Bytes.create 16384 in
      let stdin_open = ref true in
      let result = ref (ran 0) in
      let relay_error context err =
        result :=
          ran
            ~stderr:
              (Printf.sprintf
                 "Error: failed to relay data between stdio and socket\n\n\
                  Caused by:\n    %s\n\nCaused by:\n    %s\n"
                 context (os_error_display err))
            1
      in
      let write_all target bytes off len =
        let rec go off len =
          if len > 0 then
            let n = Unix.write target bytes off len in
            go (off + n) (len - n)
        in
        go off len
      in
      let rec loop () =
        let readers =
          (if !stdin_open then [ Unix.stdin ] else []) @ [ fd ]
        in
        match Unix.select readers [] [] (-1.0) with
        | exception Unix.Unix_error (Unix.EINTR, _, _) -> loop ()
        | ready, _, _ ->
            let socket_done = ref false in
            List.iter
              (fun ready_fd ->
                if ready_fd = fd then (
                  match Unix.read fd buf 0 (Bytes.length buf) with
                  | 0 -> socket_done := true
                  | n -> (
                      match write_all Unix.stdout buf 0 n with
                      | () -> ()
                      | exception Unix.Unix_error (err, _, _) ->
                          relay_error
                            "failed to copy data from socket to stdout" err;
                          socket_done := true)
                  | exception Unix.Unix_error (err, _, _) ->
                      relay_error
                        "failed to copy data from socket to stdout" err;
                      socket_done := true)
                else
                  match Unix.read Unix.stdin buf 0 (Bytes.length buf) with
                  | 0 ->
                      stdin_open := false;
                      (match Unix.shutdown fd Unix.SHUTDOWN_SEND with
                       | () -> ()
                       | exception Unix.Unix_error (Unix.ENOTCONN, _, _) ->
                           ()
                       | exception Unix.Unix_error (err, _, _) ->
                           relay_error "failed to shutdown socket writer"
                             err;
                           socket_done := true)
                  | n -> (
                      match write_all fd buf 0 n with
                      | () -> ()
                      | exception Unix.Unix_error (err, _, _) ->
                          relay_error
                            "failed to copy data from stdin to socket" err;
                          socket_done := true)
                  | exception Unix.Unix_error (err, _, _) ->
                      relay_error "failed to copy data from stdin to socket"
                        err;
                      socket_done := true)
              ready;
            if not !socket_done then loop ()
      in
      loop ();
      Unix.close fd;
      !result

(* migrate-rollouts / migrate-nfs-db (cli/src/migrate_*.rs).
   The rollout store itself is protocol-owned; the empty scan
   (no rollout files under sessions/ or archived_sessions/) is
   cli-computable and byte-exact, including --json and the
   --apply disk-usage line at zero.  A non-empty scan hands off.
   migrate-nfs-db's stdin-terminal guard is cli-owned. *)
let rollout_file_count home =
  let rec walk path count =
    match Unix.opendir path with
    | handle ->
        let rec loop count =
          match Unix.readdir handle with
          | "." | ".." -> loop count
          | name ->
              let child = Filename.concat path name in
              let count =
                match Unix.stat child with
                | st when st.Unix.st_kind = Unix.S_DIR -> walk child count
                | st when st.Unix.st_kind = Unix.S_REG ->
                    if
                      String.length name >= 8
                      && String.sub name 0 8 = "rollout-"
                    then count + 1
                    else count
                | _ -> count
                | exception Unix.Unix_error _ -> count
              in
              loop count
          | exception End_of_file ->
              Unix.closedir handle;
              count
        in
        loop count
    | exception Unix.Unix_error _ -> count
  in
  walk (Filename.concat home "sessions") 0
  + walk (Filename.concat home "archived_sessions") 0

let run_migrate (effects : effects) (m : Clap.matches) =
  match m.Clap.command_path with
  | [ "codex"; "migrate-nfs-db" ] ->
      if not (effects.stdin_is_terminal ()) then
        anyhow_error "stdin is not a terminal"
      else Not_cli_owned
  | [ "codex"; "migrate-rollouts" ] ->
      if rollout_file_count (effects.codex_home ()) > 0 then Not_cli_owned
      else if Clap.get_flag m "json" then
        ran ~stdout:"{\n  \"outcomes\": []\n}\n" 0
      else
        let apply = Clap.get_flag m "apply" in
        let stdout =
          Printf.sprintf
            "%s complete in 0s.\n\
             Scanned 0 rollout(s): 0 %s, 0 already paginated, 0 skipped \
             (0 empty, 0 busy), 0 failed.\n%s"
            (if apply then "Migration" else "Scan")
            (if apply then "migrated" else "eligible")
            (if apply then "Disk used for thread storage: 0 B -> 0 B\n"
             else "")
        in
        ran ~stdout ~stderr:"Scanning local rollouts...\n" 0
  | _ -> Not_cli_owned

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
  | [ "codex"; "app-server"; "proxy" ] -> run_app_server_proxy effects m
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
  if Clap.get_flag m "with_api_key" && Clap.get_flag m "with_access_token"
  then
    ran
      ~stderr:
        "Choose one login credential source: --with-api-key or \
         --with-access-token.\n"
      1
  else if Clap.get_flag m "use_device_code" then Not_cli_owned
  else if Clap.present m "api_key" then
    ran
      ~stderr:
        "The --api-key flag is no longer supported. Pipe the key instead, \
         e.g. `printenv OPENAI_API_KEY | codex login --with-api-key`.\n"
      1
  else if Clap.get_flag m "with_api_key" then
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

(* git-credential (git_credential.rs): capability prints without
   reading stdin; store/erase read the request and stay silent;
   get answers only eligible requests, fetching the token from
   the provider effect only then. *)
let run_git_credential (effects : effects) (m : Clap.matches) =
  let operation =
    match Clap.get_positional m "operation" with
    | Some "store" -> Logic.Store
    | Some "erase" -> Logic.Erase
    | Some "capability" -> Logic.Capability
    | _ -> Logic.Get
  in
  if operation = Logic.Capability then
    ran ~stdout:(Logic.git_credential_capability_output ^ "\n") 0
  else
    match effects.read_stdin () with
    | Error err -> anyhow_error err
    | Ok input ->
        if String.length input > Logic.git_credential_max_request_bytes then
          anyhow_error Logic.git_credential_request_too_large
        else
          let fields = Logic.parse_git_credential_request input in
          let token =
            if
              operation = Logic.Get
              && Logic.git_credential_request_eligible fields
            then effects.git_credential_token ()
            else None
          in
          (match Logic.git_credential_handle ~operation ~fields ~token with
          | Ok out -> ran ~stdout:out 0
          | Error msg -> anyhow_error msg)

(* exec-server --listen parse (transport.rs parse_listen_url):
   stdio/stdio:///stdio-mux and ws://IP:PORT serve; else bail.
   Oracle predates stdio-mux (unsupported wording drift). *)
let exec_server_listen_guard (m : Clap.matches) =
  let valid_socket_addr addr =
    let host, port =
      if String.length addr > 0 && addr.[0] = '[' then
        match String.index_opt addr ']' with
        | Some i
          when i + 1 < String.length addr && addr.[i + 1] = ':' ->
            ( String.sub addr 1 (i - 1),
              String.sub addr (i + 2) (String.length addr - i - 2) )
        | _ -> ("", "")
      else
        match String.rindex_opt addr ':' with
        | Some i ->
            ( String.sub addr 0 i,
              String.sub addr (i + 1) (String.length addr - i - 1) )
        | None -> ("", "")
    in
    let port_ok =
      port <> "" && String.for_all (fun c -> c >= '0' && c <= '9') port
      && (match int_of_string_opt port with Some p -> p <= 65535 | None -> false)
    in
    let host_ok =
      match Unix.inet_addr_of_string host with _ -> true | exception _ -> false
    in
    host_ok && port_ok
  in
  match Clap.get_one m "listen" with
  | None | Some ("stdio" | "stdio://" | "stdio-mux") -> Not_cli_owned
  | Some url
    when String.length url >= 5 && String.sub url 0 5 = "ws://" ->
      if valid_socket_addr (String.sub url 5 (String.length url - 5))
      then Not_cli_owned
      else
        anyhow_error
          (Printf.sprintf
             "invalid websocket --listen URL `%s`; expected \
              `ws://IP:PORT`"
             url)
  | Some url ->
      anyhow_error
        (Printf.sprintf
           "unsupported --listen URL `%s`; expected `ws://IP:PORT`, \
            `stdio`, or `stdio-mux`"
           url)

(* debug models: serde_json::to_writer compact + newline;
   minify a pretty catalog, string contents untouched. *)
let compact_json text =
  let buf = Buffer.create (String.length text) in
  let n = String.length text in
  let rec go i in_string escaped =
    if i < n then
      let c = text.[i] in
      if in_string then (
        Buffer.add_char buf c;
        go (i + 1) (not (c = '"' && not escaped)) (c = '\\' && not escaped))
      else if c = '"' then (
        Buffer.add_char buf c;
        go (i + 1) true false)
      else if c = ' ' || c = '\t' || c = '\n' || c = '\r' then
        go (i + 1) false false
      else (
        Buffer.add_char buf c;
        go (i + 1) false false)
  in
  go 0 false false;
  Buffer.contents buf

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
  | [ "codex"; "remote-control" ] -> run_remote_control effects m
  | "codex" :: "remote-control" :: _ -> run_remote_control effects m
  | "codex" :: "app-server" :: _ -> run_app_server effects m
  | [ "codex"; "exec-server" ] -> exec_server_listen_guard m
  | [ "codex"; "debug"; "clear-memories" ] -> (
      match effects.clear_memories () with
      | Ok out -> ran ~stdout:out 0
      | Error msg -> anyhow_error msg)
  | [ "codex"; "debug"; "models" ] -> (
      match effects.debug_models ~bundled:(Clap.get_flag m "bundled") with
      | Ok out -> ran ~stdout:(compact_json out ^ "\n") 0
      | Error msg -> anyhow_error msg)
  | [ "codex"; "debug"; "prompt-input" ] ->
      supply_stdout
        (effects.debug_prompt_input
           ~prompt:(Clap.get_positional m "prompt")
           ~images:(Clap.get_all m "images"))
  | [ "codex"; "doctor" ] -> (
      (* run_doctor: --probe-filesystem-path exits silently
         before config load/report (filesystem_paths::
         probe_exit_code: canonicalize ok 0, not-found 2,
         permission-denied 3, other 4; windows 5). *)
      match Clap.get_one m "probe_filesystem_path" with
      | Some path ->
          let code =
            if os = "windows" then 5
            else
              match Unix.realpath path with
              | _ -> 0
              | exception Unix.Unix_error (Unix.ENOENT, _, _) -> 2
              | exception Unix.Unix_error (Unix.EACCES, _, _) -> 3
              | exception Unix.Unix_error _ -> 4
          in
          ran code
      | None -> (
          match effects.doctor m with
          | Ok outcome -> Ran outcome
          | Error msg -> anyhow_error msg))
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
  | [ "codex"; "migrate-rollouts" ] | [ "codex"; "migrate-nfs-db" ] ->
      run_migrate effects m
  | [ "codex"; "git-credential" ] -> run_git_credential effects m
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

(* Round-14 supply defaults: exact empty-state behaviours, so
   root can fill the new effect fields with these bodies until
   the owning track's state effect lands (plugin_remove of an
   unknown plugin and plugin_add against no marketplaces are
   upstream no-op/not-found; the write arms name their owner). *)
let default_plugin_add ~plugin_name ~marketplace_name ~json:_ =
  Error
    (Printf.sprintf "plugin `%s` was not found in marketplace `%s`"
       plugin_name marketplace_name)

let default_plugin_remove ~plugin_name ~marketplace_name ~json =
  (* Names passed validate_plugin_segment, so no JSON escaping
     is needed (charset [A-Za-z0-9._-]). *)
  Ok
    (if json then
       Printf.sprintf
         "{\n\
         \  \"pluginId\": \"%s@%s\",\n\
         \  \"name\": \"%s\",\n\
         \  \"marketplaceName\": \"%s\"\n\
          }\n"
         plugin_name marketplace_name plugin_name marketplace_name
     else
       Printf.sprintf "Removed plugin `%s` from marketplace `%s`.\n"
         plugin_name marketplace_name)

let default_marketplace_add _ =
  Error "marketplace install not wired yet (owner: config)"

let default_marketplace_remove ~name:_ ~json:_ =
  Error "marketplace config write not wired yet (owner: config)"

let default_marketplace_upgrade ~name:_ ~json:_ =
  Error "marketplace upgrade not wired yet (owner: config)"

let default_debug_prompt_input ~prompt:_ ~images:_ =
  Error "prompt construction not wired yet (owner: root/provider)"

let default_remote_control_start ~json:_ ~no_daemon:_ ~subcommand:_ =
  Error "remote-control daemon not wired yet (owner: appserver)"

(* Doctor root supply (round 14): one record of plain values
   the integrator already holds after config load, mapped
   cli-side onto the full assembly.  Root wiring replaces the
   bin doctor_outcome subset body with:
     doctor = (fun m ->
       match load_config_result m with
       | Error err -> (* config-load failure report, as today *)
       | Ok loaded ->
           Ok (Driver.doctor_outcome_of_supply
                 { Driver.empty_doctor_supply with
                   version = Codex_version.occx_version;
                   codex_home = loaded.home;
                   cwd = cwd_of m;
                   model = config.model;
                   model_provider = config.model_provider;
                   mcp_server_count = List.length config.mcp_servers;
                   auth_mode = <label from auth_status>;
                   enabled_feature_flags = <config feature rows>;
                   approval_policy = <config label>;
                   linux_sandbox_helper =
                     Some (arg0_alias_dir ^ "/codex-linux-sandbox") }
                 m))
   Every field left at [empty_doctor_supply] takes the
   empty-config default; flags (--json/--summary/--all/
   --ascii/--network-only) are read from the matches here.
   This flips doctor-human-report / doctor-json-report /
   env-proxy-both-cases once adopted (21-check report). *)
type doctor_supply = {
  version : string;
  codex_home : string;
  cwd : string;
  model : string option;
  model_provider : string option;
  model_provider_name : string option;
  mcp_server_count : int;
  auth_mode : string option;
  auth_storage_mode : string option;
  enabled_feature_flags : string list;
  feature_flag_overrides : string list;
  startup_warnings : string list;
  config_load_ms : int;
  approval_policy : string option;
  linux_sandbox_helper : string option;
}

let empty_doctor_supply =
  {
    version = "0.0.0";
    codex_home = "";
    cwd = ".";
    model = None;
    model_provider = None;
    model_provider_name = None;
    mcp_server_count = 0;
    auth_mode = None;
    auth_storage_mode = None;
    enabled_feature_flags = [];
    feature_flag_overrides = [];
    startup_warnings = [];
    config_load_ms = 0;
    approval_policy = None;
    linux_sandbox_helper = None;
  }

let doctor_outcome_of_supply (supply : doctor_supply) (m : Clap.matches) =
  let exit_code, stdout, stderr =
    Codex_cli_doctor_assembly.outcome_of_matches_supplied
      ~version:supply.version ~codex_home:supply.codex_home ~cwd:supply.cwd
      ?model:supply.model ?model_provider:supply.model_provider
      ?model_provider_name:supply.model_provider_name
      ~mcp_server_count:supply.mcp_server_count
      ~enabled_feature_flags:supply.enabled_feature_flags
      ~feature_flag_overrides:supply.feature_flag_overrides
      ~startup_warnings:supply.startup_warnings
      ~config_load_ms:supply.config_load_ms
      ?approval_policy:supply.approval_policy
      ?linux_sandbox_helper:supply.linux_sandbox_helper
      ?auth_mode:supply.auth_mode
      ?auth_storage_mode:supply.auth_storage_mode m
  in
  { exit_code; stdout; stderr }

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
        if json then Ok plugin_list_empty_json
        else Ok "No marketplace plugins found.\n");
    marketplace_names = (fun () -> []);
    marketplace_list_output =
      (fun ~json:_ ->
        Error "marketplace config not wired yet (owner: config)");
    plugin_add = default_plugin_add;
    plugin_remove = default_plugin_remove;
    marketplace_add = default_marketplace_add;
    marketplace_remove = default_marketplace_remove;
    marketplace_upgrade = default_marketplace_upgrade;
    debug_prompt_input = default_debug_prompt_input;
    remote_control_start = default_remote_control_start;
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
    doctor =
      (fun m ->
        (* Full cli assembly with empty-config defaults; the
           integrator effect supplies config/auth/mcp state and
           the real version string. *)
        let inputs =
          {
            (Codex_cli_doctor_assembly.default_inputs
               ~codex_home:(default_codex_home ())
               ~cwd:(try Sys.getcwd () with Sys_error _ -> ".")
               ~version:"0.0.0")
            with
            Codex_cli_doctor_assembly.network_only =
              Clap.get_flag m "network_only";
          }
        in
        let exit_code, stdout =
          Codex_cli_doctor_assembly.outcome inputs
            ~json:(Clap.get_flag m "json")
            ~summary:(Clap.get_flag m "summary")
            ~all:(Clap.get_flag m "all") ~ascii:(Clap.get_flag m "ascii")
        in
        Ok { exit_code; stdout; stderr = "" });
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
