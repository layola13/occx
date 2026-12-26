(* Dispatch / session-command execution semantics: the pure decision
   and wording layer of cli/src/main.rs dispatch_cli and its helpers,
   plus the session target resolution wording the CLI commands share
   with tui/src/session_archive_commands.rs and the resume/fork
   startup lookup in tui/src/lib.rs (lookup_startup_session_target /
   lookup_session_target_with_app_server / resume_source_kinds).
   Effectful bodies (TUI launch, app-server RPC, config load, updater
   process spawn) stay with the integrator / owning tracks and enter
   here as classified inputs; every guard order and message below is
   transcribed verbatim from upstream 52baeae.

   Reuse note (ococ): checked ~/workspace/ococ/lib/cli.ml -- its
   session archive/resume handling carries opencode store semantics
   (time_archived, compaction resume hook) with no codex wording, so
   per lion's criterion nothing is carried verbatim; this is fresh
   transcription.  Oracle version skew (lion policy): spec/wording
   follow the 52baeae source, differences vs the older oracle binary
   are registered in COVERAGE.md, never rolled back. *)

(* ---- subcommand identity (cli/src/main.rs Subcommand) ---- *)

type subcommand =
  | Agents
  | Tcp_tunnel
  | Exec
  | Review
  | Mcp
  | Plugin
  | App_server
  | Remote_control
  | App
  | Resume
  | Archive
  | Queue
  | Delete
  | Migrate_rollouts
  | Migrate_nfs_db
  | Unarchive
  | Fork
  | Git_credential
  | Login
  | Logout
  | Completion
  | Update
  | Doctor
  | Sandbox
  | Debug
  | Execpolicy
  | Responses_api_proxy
  | Exec_server
  | Features

let subcommand_name = function
  | Agents -> "agents"
  | Tcp_tunnel -> "tcp-tunnel"
  | Exec -> "exec"
  | Review -> "review"
  | Mcp -> "mcp"
  | Plugin -> "plugin"
  | App_server -> "app-server"
  | Remote_control -> "remote-control"
  | App -> "app"
  | Resume -> "resume"
  | Archive -> "archive"
  | Queue -> "queue"
  | Delete -> "delete"
  | Migrate_rollouts -> "migrate-rollouts"
  | Migrate_nfs_db -> "migrate-nfs-db"
  | Unarchive -> "unarchive"
  | Fork -> "fork"
  | Git_credential -> "git-credential"
  | Login -> "login"
  | Logout -> "logout"
  | Completion -> "completion"
  | Update -> "update"
  | Doctor -> "doctor"
  | Sandbox -> "sandbox"
  | Debug -> "debug"
  | Execpolicy -> "execpolicy"
  | Responses_api_proxy -> "responses-api-proxy"
  | Exec_server -> "exec-server"
  | Features -> "features"

let all_subcommands =
  [
    Agents; Tcp_tunnel; Exec; Review; Mcp; Plugin; App_server;
    Remote_control; App; Resume; Archive; Queue; Delete;
    Migrate_rollouts; Migrate_nfs_db; Unarchive; Fork; Git_credential;
    Login; Logout; Completion; Update; Doctor; Sandbox; Debug;
    Execpolicy; Responses_api_proxy; Exec_server; Features;
  ]

(* Reverse of subcommand_name over a clap command_path head. *)
let subcommand_of_name name =
  List.find_opt (fun s -> subcommand_name s = name) all_subcommands

(* parse_socket_path: AbsolutePathBuf::relative_to_current_dir error
   wrapping (app-server proxy --sock value parser). *)
let parse_socket_path_error ~raw ~err =
  Printf.sprintf "failed to resolve socket path `%s`: %s" raw err

(* ---- dispatch_cli pre-dispatch guards, in upstream order ---- *)

(* --cloud is only honoured for the interactive surface. *)
let cloud_guard ~cloud_enabled ~cloud_environment subcommand =
  if
    (cloud_enabled || cloud_environment)
    &&
    match subcommand with
    | None | Some (Agents | Resume | Fork | Exec) -> false
    | Some _ -> true
  then
    Error "--cloud supports interactive sessions, agents, resume, fork, and exec"
  else Ok ()

(* Session remote endpoints: root vs agents/resume/fork command-level
   --remote must agree when both are present. *)
let session_remote_command = function
  | Some Agents -> Some "agents"
  | Some Resume -> Some "resume"
  | Some Fork -> Some "fork"
  | _ -> None

let conflicting_remote_guard ~command ~root_endpoint ~command_endpoint =
  match (root_endpoint, command_endpoint) with
  | Some root, Some cmd when root <> cmd ->
      Error
        (Printf.sprintf
           "`codex %s` received conflicting remote server endpoints" command)
  | _ -> Ok ()

(* root_remote / root_remote_auth_token_env: the agents command's own
   remote options win over the root ones. *)
let root_remote_of ~agents_remote ~root_remote =
  match agents_remote with Some _ as r -> r | None -> root_remote

(* AgentsCommand inheritance into the interactive CLI: cloud inherits
   root cloud, cwd prefers the agents --cd, no-alt-screen/no-daemon
   are OR-ed. *)
type agents_inherit = {
  cloud_inherits_root : bool;
  cwd : string option;
  no_alt_screen : bool;
  no_daemon : bool;
}

let agents_inherit ~agents_cwd ~root_cwd ~agents_no_alt_screen
    ~root_no_alt_screen ~agents_no_daemon ~root_no_daemon =
  {
    cloud_inherits_root = true;
    cwd = (match agents_cwd with Some _ as c -> c | None -> root_cwd);
    no_alt_screen = agents_no_alt_screen || root_no_alt_screen;
    no_daemon = agents_no_daemon || root_no_daemon;
  }

(* `codex agents` launch guards (None | Agents arm).  The writable
   roots check scans parsed -c overrides for
   sandbox_workspace_write.writable_roots or a sandbox_workspace_write
   table carrying writable_roots. *)
let override_sets_writable_roots (key, has_writable_roots_field) =
  key = "sandbox_workspace_write.writable_roots"
  || (key = "sandbox_workspace_write" && has_writable_roots_field)

let agents_launch_guard ~has_prompt ~has_images ~root_remote ~oss
    ~oss_provider ~add_dir_nonempty ~overrides =
  if has_prompt || has_images then
    Error "`codex agents` does not accept an initial prompt or images"
  else if
    root_remote
    && (oss || oss_provider || add_dir_nonempty
       || List.exists override_sets_writable_roots overrides)
  then
    Error
      "`codex agents` cannot apply local provider or additional-directory \
       overrides to a remote server"
  else Ok ()

(* Exec arm guards. *)
let exec_cloud_guard ~cloud_enabled ~approval_policy_set ~web_search =
  if cloud_enabled && (approval_policy_set || web_search) then
    Error "--cloud uses server-managed permissions and web search"
  else Ok ()

let exec_conflicting_remote_guard ~root_endpoint ~exec_endpoint =
  match (root_endpoint, exec_endpoint) with
  | Some root, Some exec when root <> exec ->
      Error "`codex exec` received conflicting remote server endpoints"
  | _ -> Ok ()

(* Exec failure: "Error: {err:?}" on stderr, exit 1 (dropping the
   runtime can wait forever, so upstream exits directly). *)
let exec_error_line err_debug = "Error: " ^ err_debug
let exec_error_exit_code = 1

(* TcpTunnel arm auth wording. *)
let tcp_tunnel_oauth_required = "ChatGPT OAuth login required for SSH"

(* AppServer arm guards. *)
let app_server_startup_flags_guard ~has_subcommand ~startup_is_default =
  if has_subcommand && not startup_is_default then
    Error
      "server startup flags require a direct `codex app-server` launch. For \
       a managed daemon, set these options in config.toml."
  else Ok ()

let app_server_startup_config_guard ~print_startup_config ~startup_oauth
    ~has_subcommand =
  if (print_startup_config || startup_oauth) && has_subcommand then
    Error "startup configuration modes cannot run a subcommand"
  else Ok ()

(* Sandbox arm: unsupported OS arm wording. *)
let sandbox_unsupported_os_error =
  "`codex sandbox` is not supported on this operating system"

(* Shared sandbox launcher arg0 arm (linux/macos): exactly one arg. *)
let sandbox_launcher_args_guard ~argc =
  if argc <> 2 then
    Error "--codex-run-as-sandbox-launcher does not accept additional arguments"
  else Ok ()

(* GitCredential arm: helper errors go to stderr and stdout gets the
   explicit quit line so git does not fall back to prompting. *)
let git_credential_error_output err = (err, "quit=true\n")

(* ---- reject_* helpers ---- *)

let reject_remote_mode ~remote ~remote_auth_token_env ~subcommand =
  match remote with
  | Some remote ->
      Error
        (Printf.sprintf
           "`--remote %s` is only supported for interactive TUI commands, \
            not `codex %s`"
           remote subcommand)
  | None ->
      if remote_auth_token_env then
        Error
          (Printf.sprintf
             "`--remote-auth-token-env` is only supported for interactive \
              TUI commands, not `codex %s`"
             subcommand)
      else Ok ()

type exec_subcommand_kind = Exec_plain | Exec_resume | Exec_review | Exec_fork

(* reject_unsupported_worktree_for_subcommand.  [subcommand_worktree]
   is read from exec/resume/fork/archive/unarchive/delete/queue
   shared options; every other subcommand contributes false. *)
let subcommand_contributes_worktree = function
  | Some (Exec | Resume | Fork | Archive | Unarchive | Delete | Queue) -> true
  | _ -> false

let reject_unsupported_worktree ~root_worktree ~subcommand_worktree ~subcommand
    ~fork_session_id ~fork_last ~exec_kind =
  if (not root_worktree) && not subcommand_worktree then Ok ()
  else
    match subcommand with
    | None -> Ok ()
    | Some Fork when fork_session_id && not fork_last -> Ok ()
    | Some Fork ->
        Error "`codex fork --worktree` requires an explicit session ID"
    | Some Exec -> (
        match exec_kind with
        | Exec_plain | Exec_fork -> Ok ()
        | Exec_resume ->
            Error
              "`--worktree` cannot resume an existing session; use `codex \
               exec fork --worktree`"
        | Exec_review -> Error "`--worktree` is not supported for code review")
    | Some _ ->
        Error
          "`--worktree` supports new interactive sessions, `codex fork`, \
           `codex exec`, and `codex exec fork`"

(* app_server_subcommand_name: user-facing fragment for strict-config
   and remote-mode rejections. *)
type app_server_subcommand =
  | As_none
  | As_daemon_bootstrap
  | As_daemon_start
  | As_daemon_restart
  | As_daemon_update
  | As_daemon_enable_remote_control
  | As_daemon_disable_remote_control
  | As_daemon_stop
  | As_daemon_version
  | As_daemon_pid_update_loop
  | As_proxy
  | As_generate_ts
  | As_generate_json_schema
  | As_generate_internal_json_schema

let app_server_subcommand_name = function
  | As_none -> "app-server"
  | As_daemon_bootstrap -> "app-server daemon bootstrap"
  | As_daemon_start -> "app-server daemon start"
  | As_daemon_restart -> "app-server daemon restart"
  | As_daemon_update -> "app-server daemon update"
  | As_daemon_enable_remote_control ->
      "app-server daemon enable-remote-control"
  | As_daemon_disable_remote_control ->
      "app-server daemon disable-remote-control"
  | As_daemon_stop -> "app-server daemon stop"
  | As_daemon_version -> "app-server daemon version"
  | As_daemon_pid_update_loop -> "app-server daemon pid-update-loop"
  | As_proxy -> "app-server proxy"
  | As_generate_ts -> "app-server generate-ts"
  | As_generate_json_schema -> "app-server generate-json-schema"
  | As_generate_internal_json_schema ->
      "app-server generate-internal-json-schema"

(* unsupported_subcommand_name_for_strict_config: None means the
   command may inherit root --strict-config.  RemoteControl delegates
   to its own subcommand_name (remote_control_cmd.rs). *)
let unsupported_name_for_strict_config ~app_server_sub ~remote_control_name =
  function
  | None
  | Some
      ( Agents | Exec | Review | Exec_server | Resume | Queue | Archive
      | Delete | Unarchive | Fork | Doctor ) ->
      None
  | Some App_server -> (
      match app_server_sub with
      | As_none -> None
      | sub -> Some (app_server_subcommand_name sub))
  | Some Remote_control -> Some remote_control_name
  | Some Mcp -> Some "mcp"
  | Some Plugin -> Some "plugin"
  | Some Migrate_rollouts -> Some "migrate-rollouts"
  | Some Migrate_nfs_db -> Some "migrate-nfs-db"
  | Some App -> Some "app"
  | Some Login -> Some "login"
  | Some Git_credential -> Some "git-credential"
  | Some Logout -> Some "logout"
  | Some Completion -> Some "completion"
  | Some Update -> Some "update"
  | Some Sandbox -> Some "sandbox"
  | Some Debug -> Some "debug"
  | Some Execpolicy -> Some "execpolicy"
  | Some Responses_api_proxy -> Some "responses-api-proxy"
  | Some Features -> Some "features"
  | Some Tcp_tunnel -> Some "tcp-tunnel"

let reject_strict_config_for_unsupported ~strict_config ~subcommand =
  if strict_config then
    Error
      (Printf.sprintf "`--strict-config` is not supported for `codex %s`"
         subcommand)
  else Ok ()

let reject_root_strict_config ~strict_config ~app_server_sub
    ~remote_control_name subcommand =
  if not strict_config then Ok ()
  else
    match
      unsupported_name_for_strict_config ~app_server_sub ~remote_control_name
        subcommand
    with
    | Some name -> reject_strict_config_for_unsupported ~strict_config ~subcommand:name
    | None -> Ok ()

let reject_strict_config_for_app_server_subcommand ~strict_config sub =
  match sub with
  | As_none -> Ok ()
  | sub ->
      reject_strict_config_for_unsupported ~strict_config
        ~subcommand:(app_server_subcommand_name sub)

let reject_remote_mode_for_app_server_subcommand ~remote
    ~remote_auth_token_env sub =
  reject_remote_mode ~remote ~remote_auth_token_env
    ~subcommand:(app_server_subcommand_name sub)

(* profile_v2_for_subcommand: --profile applies only to runtime
   commands, mcp, migrate-nfs-db and debug prompt-input. *)
let profile_v2_allowed ~debug_prompt_input = function
  | Agents | Exec | Review | Resume | Queue | Archive | Delete | Unarchive
  | Fork | Mcp | Migrate_nfs_db | Sandbox ->
      true
  | Debug -> debug_prompt_input
  | _ -> false

let profile_v2_guard ~has_profile ~debug_prompt_input subcommand =
  if not has_profile then Ok ()
  else if profile_v2_allowed ~debug_prompt_input subcommand then Ok ()
  else
    Error
      "--profile only applies to runtime commands, `codex mcp`, and `codex \
       migrate-nfs-db`: `codex`, `codex exec`, `codex review`, `codex \
       resume`, `codex queue`, `codex archive`, `codex delete`, `codex \
       unarchive`, `codex fork`, `codex mcp`, `codex migrate-nfs-db`, \
       `codex sandbox`, and `codex debug prompt-input`."

(* loader_overrides_for_profile_at_codex_home shape: profile name ->
   user_config_path = <codex_home>/<profile>.config.toml (config
   track owns resolve_profile_v2_config_path), user_config_profile =
   name; no profile -> defaults. *)
type loader_overrides = {
  user_config_path : string option;
  user_config_profile : string option;
}

let loader_overrides_for_profile ~codex_home = function
  | None -> { user_config_path = None; user_config_profile = None }
  | Some profile ->
      {
        user_config_path =
          Some (Filename.concat codex_home (profile ^ ".config.toml"));
        user_config_profile = Some profile;
      }

(* prepend_config_flags: root overrides have lower precedence than
   subcommand-scoped ones, so they are prepended. *)
let prepend_config_flags ~root_overrides ~subcommand_overrides =
  root_overrides @ subcommand_overrides

(* ---- finalize resume/fork/archive (session selection) ---- *)

(* Clap assigns the first positional to session_id.  With --last and
   no second positional prompt, it is reinterpreted as the prompt;
   this keeps `--last PROMPT` valid while SessionTuiCli's
   prompt-conflicts-with-last rejects `--last SESSION_ID PROMPT` at
   parse time. *)
type session_selection = {
  picker : bool;
  last : bool;
  session_id : string option;
  show_all : bool;
  prompt : string option;
}

let finalize_session_selection ~session_id ~last ~show_all ~prompt =
  let session_id, prompt =
    if last && prompt = None then (None, session_id) else (session_id, prompt)
  in
  {
    picker = session_id = None && not last;
    last;
    session_id;
    show_all;
    prompt;
  }

(* finalize_resume_interactive additionally records
   resume_include_non_interactive; finalize_fork_interactive has no
   such flag.  Both then prepend root config flags and merge the
   subcommand TuiCli over the root interactive CLI. *)
type resume_selection = {
  selection : session_selection;
  include_non_interactive : bool;
}

let finalize_resume_selection ~session_id ~last ~show_all
    ~include_non_interactive ~prompt =
  {
    selection = finalize_session_selection ~session_id ~last ~show_all ~prompt;
    include_non_interactive;
  }

(* merge_interactive_cli_flags precedence, field by field: cloud
   inherits root, shared applies subcommand overrides, approval
   policy replaced only when set, web_search/no_alt_screen/no_daemon/
   strict_config OR-ed, prompt replaced (CRLF/CR normalised to LF)
   only when set, -c overrides appended with highest precedence.
   Auto-review preset extraction: when either side has auto_review,
   the initial approval preset carries root config with root
   auto-review overrides taken, then subcommand raw overrides, then
   subcommand auto-review overrides; overrides_root_permissions is
   the subcommand's auto_review flag. *)
let normalize_prompt_newlines s =
  let buf = Buffer.create (String.length s) in
  let n = String.length s in
  let rec go i =
    if i < n then
      if s.[i] = '\r' then (
        Buffer.add_char buf '\n';
        go (if i + 1 < n && s.[i + 1] = '\n' then i + 2 else i + 1))
      else (
        Buffer.add_char buf s.[i];
        go (i + 1))
  in
  go 0;
  Buffer.contents buf

type merge_flags = {
  approval_policy : string option;
  web_search : bool;
  no_alt_screen : bool;
  no_daemon : bool;
  strict_config : bool;
  prompt : string option;
  raw_overrides : string list;
}

let merge_interactive_flags ~root ~sub =
  {
    approval_policy =
      (match sub.approval_policy with
      | Some _ as a -> a
      | None -> root.approval_policy);
    web_search = root.web_search || sub.web_search;
    no_alt_screen = root.no_alt_screen || sub.no_alt_screen;
    no_daemon = root.no_daemon || sub.no_daemon;
    strict_config = root.strict_config || sub.strict_config;
    prompt =
      (match sub.prompt with
      | Some p -> Some (normalize_prompt_newlines p)
      | None -> root.prompt);
    raw_overrides = root.raw_overrides @ sub.raw_overrides;
  }

let auto_review_preset ~root_auto_review ~sub_auto_review =
  if root_auto_review || sub_auto_review then
    Some sub_auto_review (* overrides_root_permissions *)
  else None

(* finalize_session_archive_interactive: shared subcommand overrides
   applied, strict_config OR-ed in, archive -c overrides extended
   onto interactive, then root flags prepended (lower precedence). *)
let finalize_archive_overrides ~interactive_overrides ~archive_overrides
    ~root_overrides =
  prepend_config_flags ~root_overrides
    ~subcommand_overrides:(interactive_overrides @ archive_overrides)

let finalize_archive_strict_config ~interactive ~archive =
  interactive || archive

(* ---- session archive/delete/unarchive execution semantics
   (tui/src/session_archive_commands.rs, driven by cli main.rs) ---- *)

type delete_confirmation = Prompt | Skip

type session_archive_action =
  | Archive_action
  | Delete_action of delete_confirmation
  | Unarchive_action

(* delete_action (cli/src/main.rs): --force requires a UUID target. *)
let delete_action ~target_is_uuid ~force =
  if force && not target_is_uuid then
    Error "--force requires a session UUID; names must be confirmed interactively"
  else Ok (Delete_action (if force then Skip else Prompt))

let success_message action ~session_id ~session_name =
  let verb =
    match action with
    | Archive_action -> "Archived"
    | Delete_action _ -> "Deleted"
    | Unarchive_action -> "Unarchived"
  in
  match session_name with
  | Some name -> Printf.sprintf "%s session %s (%s)." verb name session_id
  | None -> Printf.sprintf "%s session %s." verb session_id

(* resolve_session_target: UUIDs take precedence if the target
   parses.  Delete-with-prompt reads the thread first (for the
   confirmation name) and wraps any failure in the not-found
   message; other UUID actions skip the read.  Name lookup scope and
   collections depend on the action. *)
type session_collection = Active | Archived

let archive_search_scope = function
  | Archive_action -> ("active", [ Active ])
  | Delete_action _ -> ("active or archived", [ Active; Archived ])
  | Unarchive_action -> ("archived", [ Archived ])

let session_not_found_error action ~target =
  let scope, _ = archive_search_scope action in
  Printf.sprintf "No %s session found matching '%s'." scope target

type target_resolution =
  | By_uuid_read_first (* delete + prompt: thread/read for the name *)
  | By_uuid_direct
  | By_name of string * session_collection list

let resolve_target_plan action ~target_is_uuid =
  if target_is_uuid then
    match action with
    | Delete_action Prompt -> By_uuid_read_first
    | Archive_action | Delete_action Skip | Unarchive_action -> By_uuid_direct
  else
    let scope, collections = archive_search_scope action in
    By_name (scope, collections)

(* Name lookup source kinds: resume_source_kinds(false) = [Cli;
   VsCode]; local (non-remote-workspace) servers additionally get
   Exec appended because remote servers don't expose whether an exec
   name was explicitly assigned. *)
let resume_source_kinds ~include_non_interactive =
  [ "cli"; "vsCode" ]
  @ if include_non_interactive then [ "exec"; "appServer" ] else []

let archive_lookup_source_kinds ~uses_remote_workspace =
  resume_source_kinds ~include_non_interactive:false
  @ if uses_remote_workspace then [] else [ "exec" ]

let invalid_session_id_from_server_error id =
  Printf.sprintf "app server returned invalid session id `%s`" id

(* confirm_session_delete wording; non-terminal stdin/stderr is an
   error, a declined prompt yields "Delete cancelled." and no RPC. *)
let delete_confirm_unavailable_error =
  "cannot confirm session deletion without an interactive terminal; rerun \
   with --force and a session UUID"

let delete_confirm_lines ~session_id ~session_name =
  let first =
    match session_name with
    | Some name ->
        Printf.sprintf "Permanently delete session '%s' (%s)?" name session_id
    | None -> Printf.sprintf "Permanently delete session %s?" session_id
  in
  [
    first;
    "This cannot be undone. Subagent threads will also be deleted.";
    "Continue? [y/N]: ";
  ]

let delete_cancelled_message = "Delete cancelled."

(* confirm(): answer trimmed, case-insensitive y/yes. *)
let confirm_answer_is_yes answer =
  let a = String.lowercase_ascii (String.trim answer) in
  a = "y" || a = "yes"

(* run_session_archive_command / start_app_server_for_session_command
   classified error wording. *)
let session_command_no_daemon_remote_error =
  "--no-daemon cannot be used with --remote."

let failed_to_find_codex_home = "failed to find Codex home"
let failed_to_load_config_toml = "failed to load config.toml"
let failed_to_load_configuration = "failed to load configuration"
let failed_to_discover_environments = "failed to discover execution environments"
let failed_to_resolve_config_cwd = "failed to resolve config cwd"
let failed_to_resolve_local_runtime_paths = "failed to resolve local runtime paths"
let failed_to_initialize_environment_manager =
  "failed to initialize environment manager"

let failed_to_parse_overrides_error err =
  Printf.sprintf "failed to parse -c overrides: %s" err

(* -c override syntax errors surface per arm, not pre-dispatch:
   exec/login/logout/root interactive print the bare
   "Error parsing -c overrides: ..." line; config-loading arms
   (features list, mcp, plugin, debug, migrate, sandbox) return
   it as an anyhow error; session commands wrap it as
   "failed to parse -c overrides: ..."; arms that never load
   config (completion, update, remote-control, sandbox
   uninstall, debug models, execpolicy check, features
   enable/disable, responses-api-proxy, doctor, app-server)
   ignore the syntax at this layer -- doctor/app-server report
   it through their own surfaces.  Dispatch guards
   (remote/strict-config/profile) fire before the arm body
   parses overrides. *)
type overrides_error_style =
  | Overrides_bare
  | Overrides_anyhow
  | Overrides_failed_to_parse
  | Overrides_ignored

let overrides_error_style_of_path = function
  | [ "codex" ]
  | [ "codex"; "exec" ]
  | "codex" :: "exec" :: _
  | [ "codex"; "review" ]
  | [ "codex"; "resume" ]
  | [ "codex"; "fork" ]
  | [ "codex"; "app" ]
  | [ "codex"; "login" ]
  | [ "codex"; "login"; "status" ]
  | [ "codex"; "logout" ]
  | [ "codex"; "git-credential" ] ->
      Overrides_bare
  | [ "codex"; "archive" ]
  | [ "codex"; "delete" ]
  | [ "codex"; "unarchive" ]
  | [ "codex"; "queue" ] ->
      Overrides_failed_to_parse
  | [ "codex"; "completion" ]
  | [ "codex"; "update" ]
  | "codex" :: "remote-control" :: _
  | [ "codex"; "sandbox"; "uninstall" ]
  | [ "codex"; "debug"; "models" ]
  | "codex" :: "execpolicy" :: _
  | [ "codex"; "features"; "enable" ]
  | [ "codex"; "features"; "disable" ]
  | [ "codex"; "responses-api-proxy" ]
  | [ "codex"; "doctor" ]
  | "codex" :: "app-server" :: _
  | [ "codex"; "agents" ]
  | "codex" :: "exec-server" :: _
  | [ "codex"; "tcp-tunnel" ] ->
      Overrides_ignored
  | _ -> Overrides_anyhow

let overrides_error_line style err =
  match style with
  | Overrides_bare -> Some ("Error parsing -c overrides: " ^ err)
  | Overrides_anyhow -> Some ("Error: " ^ err)
  | Overrides_failed_to_parse ->
      Some ("Error: " ^ failed_to_parse_overrides_error err)
  | Overrides_ignored -> None

(* Unarchive success name: the unarchived thread's name wins over the
   resolved name. *)
let unarchive_session_name ~thread_name ~resolved_name =
  match thread_name with Some _ as n -> n | None -> resolved_name

(* ---- resume/fork startup target lookup (tui/src/lib.rs) ---- *)

(* Cloud mode: UUID targets resolve directly with no path/cwd/history
   mode; names go through the cloud inventory, active collection,
   interactive source kinds, no model-provider filter.  Local mode:
   UUID targets thread/read; a JSON-RPC invalid-request
   "thread not loaded: {id}" means not found (picker/error path
   upstream), other server errors have their data stripped before
   display; a mismatched returned id is an error.  Name lookup:
   resume passes an empty model-provider list, fork passes the
   history model provider when known. *)
let thread_not_loaded_message thread_id =
  Printf.sprintf "thread not loaded: %s" thread_id

let unexpected_session_id_error thread_id =
  Printf.sprintf "thread/read returned an unexpected session ID for %s"
    thread_id

type picker_action = Resume_action | Fork_action

let lookup_model_providers action ~history_provider =
  match action with
  | Resume_action -> Some []
  | Fork_action -> (
      match history_provider with
      | Some p -> Some [ p ]
      | None -> None)

(* Latest-session lookup (--last): StateDbOnly first, then
   ScanAndRepair; an error in the first mode falls through to the
   second, an error in the second propagates.  A candidate is
   accepted when the workspace is remote or its rollout path still
   exists locally. *)
type latest_lookup_mode = State_db_only | Scan_and_repair

let latest_lookup_modes = [ State_db_only; Scan_and_repair ]

let latest_candidate_accepted ~uses_remote_workspace ~path_exists =
  uses_remote_workspace || path_exists

(* ---- run_interactive_tui guards ---- *)

(* The state run_interactive_tui captures before launch
   (cli/src/main.rs: interactive TuiCli, remote,
   remote_auth_token_env, Arg0DispatchPaths).  Upstream keeps
   the large TUI future boxed out of the dispatcher's stack
   frame and pins size_of_val(future) < 64 * 1024; the OCaml
   counterpart is the reachable heap size of this captured
   launch state, bounded by the same constant. *)
type interactive_tui_launch_state = {
  interactive : Codex_cli_tui_options.tui_cli;
  remote : string option;
  remote_auth_token_env : string option;
  arg0_paths : Codex_arg0.dispatch_paths;
}

let interactive_tui_launch_state_bound_bytes = 64 * 1024

let make_interactive_tui_launch_state ~interactive ~remote
    ~remote_auth_token_env ~arg0_paths =
  { interactive; remote; remote_auth_token_env; arg0_paths }

let interactive_tui_launch_state_size_bytes state =
  Obj.reachable_words (Obj.repr state) * (Sys.word_size / 8)

let interactive_tui_launch_state_stays_bounded state =
  interactive_tui_launch_state_size_bytes state
  < interactive_tui_launch_state_bound_bytes

type tui_launch_decision =
  | Launch
  | Fatal of string
  | Warn_and_confirm of string

let tui_no_daemon_remote_fatal = "--no-daemon cannot be used with --remote."

let terminal_warning_fatal_no_tty reason =
  Printf.sprintf
    "%s. Refusing to start the interactive TUI because no terminal is \
     available for a confirmation prompt (stdin/stderr is not a TTY). Run in \
     a supported terminal or unset TERM."
    reason

let terminal_warning_line reason =
  Printf.sprintf
    "WARNING: %s. Codex's interactive TUI may not work in this terminal."
    reason

let terminal_warning_confirm_prompt = "Continue anyway? [y/N]: "

let terminal_warning_fatal_declined reason =
  Printf.sprintf
    "Refusing to start the interactive TUI because %s. Run in a supported \
     terminal or unset TERM."
    reason

let agents_overview_tty_guard ~stdin_is_terminal ~stdout_is_terminal =
  if not stdin_is_terminal then Fatal "stdin is not a terminal"
  else if not stdout_is_terminal then Fatal "stdout is not a terminal"
  else Launch

let is_remote_auth_usage_error message =
  let prefix = "`--remote-auth-token-env` requires" in
  String.length message >= String.length prefix
  && String.sub message 0 (String.length prefix) = prefix

(* finish_tui: disconnect command gains the remote-auth-token-env
   flag pair when one was supplied. *)
let finish_tui_disconnect_command ~command ~remote_auth_token_env =
  match remote_auth_token_env with
  | Some env -> command @ [ "--remote-auth-token-env"; env ]
  | None -> command

(* ---- handle_app_exit / update ---- *)

type exit_reason = User_requested | Turn_interrupted | Fatal_reason of string

type app_exit_plan = {
  fatal_line : string option;
  print_archive_warnings_only : bool;
  exit_code : int option;
  run_update : bool;
}

(* Daemon update actions print archive warnings instead of the full
   exit messages; fatal exits flush stdout and exit 1 before any
   update action runs. *)
let handle_app_exit_plan ~reason ~is_daemon_update ~has_update_action =
  let is_fatal, fatal_line =
    match reason with
    | Fatal_reason message -> (true, Some ("ERROR: " ^ message))
    | User_requested | Turn_interrupted -> (false, None)
  in
  {
    fatal_line;
    print_archive_warnings_only = is_daemon_update;
    exit_code = (if is_fatal then Some 1 else None);
    run_update = (not is_fatal) && has_update_action;
  }

(* ---- AppExitInfo::format_exit_messages (tui/src/app/
   exit_summary.rs + tui/src/token_usage.rs, consumed by cli
   main.rs handle_app_exit; tui-track overlap registered in
   COVERAGE round 8, no link) ---- *)

type token_usage = {
  input_tokens : int;
  cached_input_tokens : int;
  cache_write_input_tokens : int;
  output_tokens : int;
  reasoning_output_tokens : int;
  total_tokens : int;
}

let zero_token_usage =
  {
    input_tokens = 0;
    cached_input_tokens = 0;
    cache_write_input_tokens = 0;
    output_tokens = 0;
    reasoning_output_tokens = 0;
    total_tokens = 0;
  }

(* protocol num_format::format_with_separators *)
let format_with_separators n =
  let sign, digits =
    if n < 0 then ("-", string_of_int (-n)) else ("", string_of_int n)
  in
  let len = String.length digits in
  let buf = Buffer.create (len + (len / 3)) in
  Buffer.add_string buf sign;
  String.iteri
    (fun i c ->
      if i > 0 && (len - i) mod 3 = 0 then Buffer.add_char buf ',';
      Buffer.add_char buf c)
    digits;
  Buffer.contents buf

let token_usage_is_zero usage = usage.total_tokens = 0

let token_usage_display usage =
  let cached = max 0 usage.cached_input_tokens in
  let non_cached = max 0 (usage.input_tokens - cached) in
  let blended = max 0 (non_cached + max 0 usage.output_tokens) in
  Printf.sprintf "Token usage: total=%s input=%s%s output=%s%s"
    (format_with_separators blended)
    (format_with_separators non_cached)
    (if cached > 0 then
       Printf.sprintf " (+ %s cached)" (format_with_separators cached)
     else "")
    (format_with_separators usage.output_tokens)
    (if usage.reasoning_output_tokens > 0 then
       Printf.sprintf " (reasoning %s)"
         (format_with_separators usage.reasoning_output_tokens)
     else "")

(* tui exec_command::escape_command = shlex::try_join, falling
   back to a plain space join (NUL byte). *)
let shlex_quote word =
  let safe c =
    (c >= 'a' && c <= 'z')
    || (c >= 'A' && c <= 'Z')
    || (c >= '0' && c <= '9')
    || String.contains "_@%+=:,./-" c
  in
  if word <> "" && String.for_all safe word then word
  else
    "'"
    ^ String.concat "'\"'\"'" (String.split_on_char '\'' word)
    ^ "'"

let escape_command command =
  if List.exists (fun w -> String.contains w '\x00') command then
    String.concat " " command
  else String.concat " " (List.map shlex_quote command)

type resumable_thread = { thread_id : string; thread_name : string option }

type disconnect_info = {
  disconnect_command : string list;
  stop_hint : string option;
}

type app_exit_info = {
  exit_token_usage : token_usage;
  exit_thread_id : string option;
  resume_hint : resumable_thread option;
  disconnect_info : disconnect_info option;
  archive_warnings : string list;
  exit_reason : exit_reason;
}

let default_app_exit_info =
  {
    exit_token_usage = zero_token_usage;
    exit_thread_id = None;
    resume_hint = None;
    disconnect_info = None;
    archive_warnings = [];
    exit_reason = User_requested;
  }

let format_exit_messages ~color_enabled info =
  let color_command command =
    if color_enabled then "\x1b[36m" ^ command ^ "\x1b[39m" else command
  in
  match (info.disconnect_info, info.exit_thread_id) with
  | Some disconnect, Some thread_id ->
      let message =
        match info.exit_reason with
        | User_requested when disconnect.stop_hint = None ->
            "Disconnected. No turn is running."
        | User_requested ->
            "Disconnected from this task. Any running work continues."
        | Fatal_reason _ ->
            "Disconnected from this task. Work may still be running."
        | Turn_interrupted ->
            "Disconnected from this task. The current turn was stopped."
      in
      let resume_command =
        disconnect.disconnect_command @ [ "resume"; thread_id ]
      in
      info.archive_warnings
      @ [
          message;
          "To reconnect, run:";
          "  " ^ color_command (escape_command resume_command);
        ]
      @ (match disconnect.stop_hint with
        | Some stop_hint ->
            [
              Printf.sprintf
                "Stop the current turn: run %s, select this task, and %s."
                (color_command
                   (escape_command
                      (disconnect.disconnect_command @ [ "agents" ])))
                stop_hint;
            ]
        | None -> [])
      @
      if token_usage_is_zero info.exit_token_usage then []
      else
        let usage = token_usage_display info.exit_token_usage in
        [
          (if disconnect.stop_hint = None then usage
           else
             let prefix = "Token usage:" in
             "Token usage so far:"
             ^ String.sub usage (String.length prefix)
                 (String.length usage - String.length prefix));
        ]
  | _ ->
      info.archive_warnings
      @ (if token_usage_is_zero info.exit_token_usage then []
         else [ token_usage_display info.exit_token_usage ])
      @ (match info.resume_hint with
        | Some thread ->
            [
              "To continue this session, run:";
              "  "
              ^ color_command
                  (Printf.sprintf "codex resume %s" thread.thread_id);
            ]
            @ (match thread.thread_name with
              | Some name when name <> "" ->
                  [
                    Printf.sprintf "Or run %s and select %s."
                      (color_command "codex resume --all")
                      (color_command name);
                  ]
              | _ -> [])
        | None -> (
            match info.exit_thread_id with
            | Some thread_id -> [ "Session ID: " ^ thread_id ]
            | None -> []))

(* run_update_action wording. *)
let daemon_update_missing_executable_error =
  "Cannot locate the launching Codex CLI"

let daemon_update_begin_line = "Updating the local background server..."
let daemon_update_done_line = "Relaunch Codex to reconnect."

let daemon_update_failed_error status =
  Printf.sprintf "Daemon update failed with status %s" status

let update_begin_line cmd_str =
  Printf.sprintf "Updating Codex via `%s`..." cmd_str

let update_failed_error ~cmd_str ~status =
  Printf.sprintf "`%s` failed with status %s" cmd_str status

let update_success_line = "\n\xf0\x9f\x8e\x89 Update ran successfully! Please restart Codex."

let windows_path_not_set_error = "PATH is not set"

let windows_update_command_not_found_error command =
  Printf.sprintf "could not find update command `%s` on PATH" command

let windows_update_no_absolute_path_error command =
  Printf.sprintf
    "Could not find an absolute update command `%s` on PATH. Please update \
     manually: https://developers.openai.com/codex/cli/"
    command

(* Non-Windows update runs in "/" so package managers don't pick up
   project config/hooks; Windows runs in a temp dir and
   StandaloneWindows forces powershell.exe. *)
let update_cwd_non_windows = "/"

(* run_update_command guards. *)
let update_debug_build_error =
  "`codex update` is not available in debug builds. Install a release build \
   of Codex to use this command."

let update_unknown_install_error =
  "Could not detect the Codex installation method. Please update manually: \
   https://developers.openai.com/codex/cli/"

(* update_cli_and_daemon: background-server update skip reasons, in
   priority order workload identity > CODEX_ACCESS_TOKEN >
   CODEX_EXEC_SERVER_URL. *)
let daemon_update_skip_reason ~workload_identity ~access_token_env
    ~exec_server_url_env =
  if workload_identity then
    Some
      "Skipping the background server update because this shell uses \
       workload identity."
  else if access_token_env then
    Some "Skipping the background server update because CODEX_ACCESS_TOKEN is set."
  else if exec_server_url_env then
    Some
      "Skipping the background server update because CODEX_EXEC_SERVER_URL is \
       set."
  else None

let background_server_update_begin_line = "Updating the background server..."

let daemon_update_context_error =
  "CLI update succeeded, but the background server update failed. Run \
   `codex app-server daemon update` or use `/daemon` in Codex to retry. If \
   the server failed to restart, run `codex app-server daemon start`."

(* ---- features ---- *)

type feature_stage =
  | Under_development
  | Experimental
  | Stable
  | Deprecated
  | Removed

let stage_str = function
  | Under_development -> "under development"
  | Experimental -> "experimental"
  | Stable -> "stable"
  | Deprecated -> "deprecated"
  | Removed -> "removed"

(* FeatureToggles::to_overrides: enables first (in order), then
   disables; each validated against the known feature keys. *)
let feature_toggles_to_overrides ~is_known ~enable ~disable =
  let rec go acc = function
    | [] -> Ok (List.rev acc)
    | (feature, value) :: rest ->
        if is_known feature then
          go (Printf.sprintf "features.%s=%s" feature value :: acc) rest
        else Error ("Unknown feature flag: " ^ feature)
  in
  go []
    (List.map (fun f -> (f, "true")) enable
    @ List.map (fun f -> (f, "false")) disable)

(* features list rows: audience-filtered, sorted by name, column
   widths from the widest name/stage, "{name:<w}  {stage:<w}  {enabled}". *)
let features_list_lines rows =
  let rows =
    List.sort (fun (a, _, _) (b, _, _) -> String.compare a b) rows
  in
  let width f =
    List.fold_left (fun acc r -> max acc (String.length (f r))) 0 rows
  in
  let name_width = width (fun (n, _, _) -> n) in
  let stage_width = width (fun (_, s, _) -> s) in
  let pad w s = s ^ String.make (w - String.length s) ' ' in
  List.map
    (fun (name, stage, enabled) ->
      Printf.sprintf "%s  %s  %s" (pad name_width name) (pad stage_width stage)
        (if enabled then "true" else "false"))
    rows

(* --search on features list is honoured via web_search="live". *)
let features_list_search_override = "web_search=\"live\""

let feature_enable_policy_error feature =
  Printf.sprintf
    "Cannot enable `features.%s` under the current feature policy." feature

let feature_enabled_message feature =
  Printf.sprintf "Enabled feature `%s` in config.toml." feature

let feature_disabled_message feature =
  Printf.sprintf "Disabled feature `%s` in config.toml." feature

let under_development_feature_warning ~codex_home ~feature =
  Printf.sprintf
    "Under-development features enabled: %s. Under-development features are \
     incomplete and may behave unpredictably. To suppress this warning, set \
     `suppress_unstable_features_warning = true` in %s."
    feature
    (Filename.concat codex_home "config.toml")

(* ---- login dispatch decision (cli/src/main.rs Login arm) ---- *)

type login_decision =
  | Login_status
  | Login_device_code
  | Login_with_api_key_stdin
  | Login_with_access_token_stdin
  | Login_with_browser
  | Login_reject of string

let login_decision ~has_status_subcommand ~with_api_key ~with_access_token
    ~use_device_code ~api_key_flag =
  if has_status_subcommand then Login_status
  else if with_api_key && with_access_token then
    Login_reject
      "Choose one login credential source: --with-api-key or \
       --with-access-token."
  else if use_device_code then Login_device_code
  else if api_key_flag then
    Login_reject
      "The --api-key flag is no longer supported. Pipe the key instead, e.g. \
       `printenv OPENAI_API_KEY | codex login --with-api-key`."
  else if with_api_key then Login_with_api_key_stdin
  else if with_access_token then Login_with_access_token_stdin
  else Login_with_browser

(* Rejected login forms exit 1 after the stderr line. *)
let login_reject_exit_code = 1

(* ---- debug subcommands ---- *)

type debug_subcommand =
  | Debug_models
  | Debug_app_server
  | Debug_prompt_input
  | Debug_trace_reduce
  | Debug_clear_memories

(* Remote-mode rejection names per debug subcommand. *)
let debug_remote_reject_name = function
  | Debug_models -> "debug models"
  | Debug_app_server -> "debug app-server"
  | Debug_prompt_input -> "debug prompt-input"
  | Debug_trace_reduce -> "debug trace-reduce"
  | Debug_clear_memories -> "debug clear-memories"

(* trace-reduce: default output is TRACE_BUNDLE/state.json
   (REDUCED_STATE_FILE_NAME); the output path is printed. *)
let reduced_state_file_name = "state.json"

let debug_trace_reduce_output ~trace_bundle ~output =
  match output with
  | Some path -> path
  | None -> Filename.concat trace_bundle reduced_state_file_name

(* prompt-input: images from the interactive CLI chain before the
   command's own; prompt prefers the command positional over the
   interactive prompt, CRLF/CR normalised; --web-search appends
   web_search="live"; dangerously-bypass forces approval Never and
   sandbox DangerFullAccess; oss shows raw agent reasoning;
   ephemeral is always true. *)
type debug_prompt_input_item =
  | Local_image of string
  | Text_input of string

let debug_prompt_input_items ~interactive_images ~cmd_images ~cmd_prompt
    ~interactive_prompt =
  let images =
    List.map (fun p -> Local_image p) (interactive_images @ cmd_images)
  in
  let prompt =
    match cmd_prompt with Some _ as p -> p | None -> interactive_prompt
  in
  match prompt with
  | Some text -> images @ [ Text_input (normalize_prompt_newlines text) ]
  | None -> images

let debug_prompt_input_approval ~dangerously_bypass ~approval_policy =
  if dangerously_bypass then Some "never" else approval_policy

let debug_prompt_input_sandbox ~dangerously_bypass ~sandbox_mode =
  if dangerously_bypass then Some "danger-full-access" else sandbox_mode

(* models: --bundled dumps the bundled catalog with no config/auth;
   otherwise the runtime auth manager is built only when there is no
   configured model catalog and RuntimeAgentInstances is enabled.
   Output is compact JSON followed by a newline. *)
let debug_models_runtime_auth_needed ~has_model_catalog
    ~runtime_agent_instances =
  (not has_model_catalog) && runtime_agent_instances

(* clear-memories message composition. *)
let debug_clear_memories_message ~cleared_db ~memories_path ~codex_home =
  let first =
    if cleared_db then
      Printf.sprintf "Cleared memory state from %s." memories_path
    else Printf.sprintf "No memories db found at %s." memories_path
  in
  Printf.sprintf "%s Cleared memory directories under %s." first codex_home

(* ---- completion ---- *)

(* print_completion: generate for shell (default bash) under the
   fixed binary name "codex" to stdout.  Generator semantics live in
   codex_completion.ml; byte identity vs the older oracle remains
   the registered version-skew known diff. *)
let completion_binary_name = "codex"
let completion_default_shell = "bash"
