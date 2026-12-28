(* Effectful-body semantics for the CLI partition: the decision,
   classification and wording layer of the bodies that dispatch
   (codex_cli_dispatch.ml) and logic (codex_cli_subcommand_logic.ml) enter as
   classified inputs.  Live execution backends (TUI rendering,
   app-server transport, HTTP fetch, process spawn, Sentry upload)
   stay with the integrator / owning tracks; every guard order,
   parameter shape, retry rule and message below is transcribed
   from upstream 52baeae:

   - TUI launch / picker: tui/src/lib.rs (AppServerTarget,
     start_app_server, connect_or_fallback, app_server_target_for_
     launch, run_main, determine_alt_screen_mode, login/onboarding
     gates, resolve_startup_resume_or_fork_cwd helpers).
   - App-server RPC + named-session lookup: tui/src/lib.rs
     (lookup_startup_session_target, lookup_session_target_with_
     app_server, lookup_latest_session_target_with_app_server,
     latest_session_lookup_params) and tui/src/named_session_
     lookup.rs (lookup, display_label, AmbiguousSessionName).
   - Updater spawn: cli/src/main.rs (handle_app_exit,
     run_update_action, resolve_windows_update_command_from_path,
     run_update_command, update_cli_and_daemon) and
     tui/src/update_action.rs (UpdateAction, DaemonUpdateSource).
   - Debug prompt construction: cli/src/main.rs
     run_debug_prompt_input_command + core/src/prompt_debug.rs
     build_prompt_input / build_prompt_input_from_session.
   - Model catalog fetch: cli/src/main.rs run_debug_models_command
     + models-manager/src/manager.rs (RefreshStrategy,
     build_available_models, raw_model_catalog projection).
   - Trace replay: cli/src/main.rs run_debug_trace_reduce_command
     + rollout-trace/src/{bundle.rs,reducer/mod.rs} replay_bundle.
   - Feedback / upload: feedback/src/upload.rs (send_envelope,
     sentry_rate_limit_delay, parse_retry_after, encode_envelope)
     and feedback/src/report_upload.rs (FeedbackDelivery,
     FeedbackTransport::send, prepare_report_event tag rule).
     The Sentry DSN value is a credential-shaped constant and is
     deliberately not transcribed into this file.
   - Remote control: cli/src/remote_control_cmd.rs (run,
     daemon_eligible, run_foreground_remote_control and its
     startup race, JSON/human output shapes).
   - Plugin catalog / marketplace: cli/src/plugin_cmd.rs
     (run_plugin_add/list/remove, fetch_remote_marketplaces,
     resolve_remote_plugin, find_marketplace_for_plugin,
     configured_marketplace_snapshot_issues, render_plugin_list)
     and cli/src/marketplace_cmd.rs (run_add/list/upgrade/remove).

   Reuse note (ococ, lion criterion): checked lib/catalog_fetch.ml
   (models.dev fetch/cache: opencode catalog names, KV keys and
   populate precedence -- surface semantics, not carried),
   lib/cli.ml (opencode session/update surface, not carried),
   lib/json.ml and auth_login.ml (opencode shapes, not carried),
   sqrequest/ (Bun-shaped transport for the opencode gateway;
   codex catalog/feedback fetches are plain classified HTTP
   outcomes here, no transport is wired in this partition),
   mini/permission/platform and the C stubs (no counterpart for
   these codex decisions).  Engine-layer technique only: the
   table renderer pads columns the way ococ lib/cli.ml list
   output does, reimplemented to plugin_cmd.rs widths.  All code
   below is fresh transcription; nothing carried verbatim. *)

(* ---- small shared helpers (serde_json shapes) ---- *)

(* Minimal JSON value for the serde_json::to_string /
   to_string_pretty outputs transcribed below.  Object order is
   declaration order, as in the upstream Serialize structs. *)
type json =
  | JNull
  | JBool of bool
  | JInt of int
  | JStr of string
  | JArr of json list
  | JObj of (string * json) list

let json_escape s =
  let b = Buffer.create (String.length s + 2) in
  Buffer.add_char b '"';
  String.iter
    (fun c ->
      match c with
      | '"' -> Buffer.add_string b "\\\""
      | '\\' -> Buffer.add_string b "\\\\"
      | '\n' -> Buffer.add_string b "\\n"
      | '\r' -> Buffer.add_string b "\\r"
      | '\t' -> Buffer.add_string b "\\t"
      | '\008' -> Buffer.add_string b "\\b"
      | '\012' -> Buffer.add_string b "\\f"
      | c when Char.code c < 0x20 ->
          Buffer.add_string b (Printf.sprintf "\\u%04x" (Char.code c))
      | c -> Buffer.add_char b c)
    s;
  Buffer.add_char b '"';
  Buffer.contents b

let rec json_to_string = function
  | JNull -> "null"
  | JBool b -> if b then "true" else "false"
  | JInt n -> string_of_int n
  | JStr s -> json_escape s
  | JArr xs -> "[" ^ String.concat "," (List.map json_to_string xs) ^ "]"
  | JObj kvs ->
      "{"
      ^ String.concat ","
          (List.map (fun (k, v) -> json_escape k ^ ":" ^ json_to_string v) kvs)
      ^ "}"

(* serde_json::to_string_pretty: two-space indent, empty array /
   object stay on one line. *)
let json_to_string_pretty root =
  let rec go indent = function
    | JArr [] -> "[]"
    | JObj [] -> "{}"
    | JArr xs ->
        let inner = indent ^ "  " in
        "[\n"
        ^ String.concat ",\n" (List.map (fun x -> inner ^ go inner x) xs)
        ^ "\n" ^ indent ^ "]"
    | JObj kvs ->
        let inner = indent ^ "  " in
        "{\n"
        ^ String.concat ",\n"
            (List.map
               (fun (k, v) -> inner ^ json_escape k ^ ": " ^ go inner v)
               kvs)
        ^ "\n" ^ indent ^ "}"
    | scalar -> json_to_string scalar
  in
  go "" root

let opt_json = function None -> JNull | Some s -> JStr s

let trim = String.trim

let starts_with ~prefix s =
  let n = String.length prefix in
  String.length s >= n && String.sub s 0 n = prefix

let ends_with ~suffix s =
  let n = String.length suffix and m = String.length s in
  m >= n && String.sub s (m - n) n = suffix

let contains ~needle s =
  let n = String.length needle and m = String.length s in
  let rec go i = i + n <= m && (String.sub s i n = needle || go (i + 1)) in
  n = 0 || go 0

(* Path prefix test mirroring Path::starts_with component-wise for
   the absolute POSIX paths these commands compare. *)
let path_starts_with ~root path =
  path = root || starts_with ~prefix:(root ^ "/") path

let pad_right width s =
  if String.length s >= width then s
  else s ^ String.make (width - String.length s) ' '

(* ============================================================ *)
(* TUI launch / picker decisions (tui/src/lib.rs)               *)
(* ============================================================ *)

type remote_endpoint =
  | Unix_socket of string (* socket_path *)
  | Websocket of string (* url *)

type app_server_target =
  | Embedded
  | Cloud
  | Local_daemon of {
      endpoint : remote_endpoint;
      allow_embedded_fallback : bool;
    }
  | Remote of { endpoint : remote_endpoint }

type picker_selection = Sel_resume | Sel_fork | Sel_other

(* preserve_selected_backend: a resume/fork picker selection pins
   the local daemon (no embedded fallback afterwards). *)
let preserve_selected_backend selection = function
  | Local_daemon d when selection = Sel_resume || selection = Sel_fork ->
      Local_daemon { d with allow_embedded_fallback = false }
  | target -> target

let uses_remote_workspace = function
  | Remote _ | Cloud -> true
  | Embedded | Local_daemon _ -> false

let uses_embedded_network_policy = function
  | Embedded -> true
  | Local_daemon { allow_embedded_fallback = true; _ } -> true
  | Local_daemon _ | Remote _ | Cloud -> false

type auth_config = {
  forced_login_method : string option;
  forced_chatgpt_workspace_id : string option;
  managed_auth_policy_is_default : bool;
}

(* auth_config_for_cloud_loader: remote workspaces drop local auth
   restrictions; the remote server enforces its own policy. *)
let auth_config_for_cloud_loader target cfg =
  match target with
  | Remote _ ->
      {
        forced_login_method = None;
        forced_chatgpt_workspace_id = None;
        managed_auth_policy_is_default = true;
      }
  | Embedded | Cloud | Local_daemon _ -> cfg

type thread_params_mode = Params_embedded | Params_remote | Params_cloud

let thread_params_mode = function
  | Embedded | Local_daemon _ -> Params_embedded
  | Remote _ -> Params_remote
  | Cloud -> Params_cloud

(* connect_session: after connecting, a local daemon that supports
   search MCP gets prefer_search_mcp when the settings ask for it. *)
type connect_plan =
  | Connect_plain
  | Connect_prefer_search_mcp

let connect_plan ~prefer_search_mcp ~daemon_supports_search_mcp = function
  | Local_daemon _
    when prefer_search_mcp && daemon_supports_search_mcp ->
      Connect_prefer_search_mcp
  | _ -> Connect_plain

(* connect_remote_app_server connect args (RemoteAppServerConnectArgs). *)
type remote_connect_args = {
  required_human_approval : bool;
  client_name : string;
  experimental_api : bool;
  mcp_server_openai_form_elicitation : bool;
  opt_out_notification_methods : string list;
}

let remote_connect_args =
  {
    required_human_approval = true;
    client_name = "codex-tui";
    experimental_api = true;
    mcp_server_openai_form_elicitation = false;
    opt_out_notification_methods = [];
  }

let remote_connect_error_context = "failed to connect to remote app server"

(* maybe_probe_default_daemon_socket: 50ms connect probe of the
   default daemon control socket; any failure (including the
   Windows private-path validation and non-elevated peer check)
   means "no implicit daemon", never an error. *)
let auto_connect_daemon_connect_timeout_ms = 50

type daemon_probe_outcome =
  | Probe_connected
  | Probe_connect_error of string
  | Probe_timed_out
  | Probe_socket_path_unavailable
  | Probe_peer_rejected (* windows ensure_non_elevated_peer *)

let daemon_probe_socket ~socket_path = function
  | Probe_connected -> Some socket_path
  | Probe_connect_error _ | Probe_timed_out
  | Probe_socket_path_unavailable | Probe_peer_rejected ->
      None

(* start_app_server: cloud goes to the cloud backend; otherwise
   connect_or_fallback, then embedded. *)
type start_app_server_plan =
  | Start_cloud_backend
  | Start_connect_or_fallback_then_embedded

let start_app_server_plan = function
  | Cloud -> Start_cloud_backend
  | Embedded | Local_daemon _ | Remote _ ->
      Start_connect_or_fallback_then_embedded

let daemon_failure_hint =
  "To work without the background server, rerun the same command with \
   --no-daemon (including resume or fork and its arguments)."

(* connect_or_fallback outcome classification.  Embedded never
   connects; a fallback-allowed local daemon demotes the target to
   Embedded on error; a pinned local daemon appends the failure
   hint; remote/cloud errors propagate verbatim. *)
type connect_or_fallback_outcome =
  | Fallback_not_attempted (* target was Embedded *)
  | Fallback_connected
  | Fallback_demoted_to_embedded
  | Fallback_error of string

let connect_or_fallback target connect_result =
  match target with
  | Embedded -> (Embedded, Fallback_not_attempted)
  | Cloud | Remote _ | Local_daemon _ -> (
      match connect_result with
      | Ok () -> (target, Fallback_connected)
      | Error err -> (
          match target with
          | Local_daemon { allow_embedded_fallback = true; _ } ->
              (Embedded, Fallback_demoted_to_embedded)
          | Local_daemon _ ->
              (target, Fallback_error (err ^ "\n" ^ daemon_failure_hint))
          | _ -> (target, Fallback_error err)))

(* app_server_target_for_launch, guard order verbatim. *)
let app_server_target_for_launch ~cloud ~explicit_remote_endpoint
    ~default_daemon_socket ~can_reuse_implicit_local_daemon
    ~workload_identity_selected ~exec_server_url_set =
  if cloud then
    if explicit_remote_endpoint <> None || workload_identity_selected then
      Error
        "--cloud cannot use a remote app-server endpoint or workload \
         identity"
    else Ok Cloud
  else if workload_identity_selected then
    if explicit_remote_endpoint <> None then
      Error
        "workload identity must be configured on the remote app-server host"
    else Ok Embedded
  else
    Ok
      (match explicit_remote_endpoint with
      | Some (Unix_socket socket_path)
        when default_daemon_socket = Some socket_path ->
          Local_daemon
            {
              endpoint = Unix_socket socket_path;
              allow_embedded_fallback = false;
            }
      | Some endpoint -> Remote { endpoint }
      | None when can_reuse_implicit_local_daemon && not exec_server_url_set
        -> (
          (* A shared daemon cannot adopt this invocation's executor
             selection, hence the exec_server_url guard above. *)
          match default_daemon_socket with
          | None -> Embedded
          | Some socket_path ->
              Local_daemon
                {
                  endpoint = Unix_socket socket_path;
                  allow_embedded_fallback = true;
                })
      | None -> Embedded)

(* config_cwd_for_app_server_target: remote targets (or a remote
   default environment outside cloud) have no local config cwd. *)
type config_cwd_plan =
  | Config_cwd_none
  | Config_cwd_canonicalize of string
  | Config_cwd_current_dir

let config_cwd_plan ~cwd ~target ~default_environment_is_remote =
  match target with
  | Remote _ -> Config_cwd_none
  | _ when default_environment_is_remote && target <> Cloud ->
      Config_cwd_none
  | _ -> (
      match cwd with
      | Some path -> Config_cwd_canonicalize path
      | None -> Config_cwd_current_dir)

let uses_remote_workspace_or_environment ~target
    ~default_environment_is_remote =
  uses_remote_workspace target || default_environment_is_remote

(* backend_preference_local_cwd *)
type backend_preference_cwd =
  | Preference_current_dir_if_available
  | Preference_config_cwd of string

let backend_preference_local_cwd ~config_cwd ~target
    ~default_environment_is_remote =
  if
    target <> Cloud
    && uses_remote_workspace_or_environment ~target
         ~default_environment_is_remote
  then Preference_current_dir_if_available
  else Preference_config_cwd config_cwd

let should_load_configured_environments ~ignore_user_config ~target =
  (not ignore_user_config) && not (uses_remote_workspace target)

(* latest_session_cwd_filter *)
let latest_session_cwd_filter ~uses_remote_workspace
    ~remote_cwd_override ~config_cwd ~show_all =
  if show_all then None
  else if uses_remote_workspace then remote_cwd_override
  else Some config_cwd

(* resolve_startup_resume_or_fork_cwd decision layer. *)
type resume_cwd_mode = Resume_cwd_current | Resume_cwd_session

type resolve_cwd_plan =
  | Resolve_continue_none (* not a resume/fork selection *)
  | Resolve_continue_current of string (* remote workspace *)
  | Resolve_prompt of {
      action : picker_selection;
      history_cwd : string option;
      allow_remember_current : bool;
      mode : resume_cwd_mode option;
    }
  | Resolve_error of string

let resolve_startup_resume_or_fork_cwd ~selection ~target_cwd
    ~read_session_cwd ~current_cwd ~cwd_override ~uses_remote_workspace
    ~requires_remote_cwd_override ~resume_cwd_mode =
  match selection with
  | Sel_other -> Resolve_continue_none
  | Sel_resume | Sel_fork ->
      if
        requires_remote_cwd_override && cwd_override = None
        && resume_cwd_mode = Some Resume_cwd_current
      then
        Resolve_error
          "`tui.resume_cwd = \"current\"` requires `--cd` when using a \
           remote workspace"
      else if uses_remote_workspace then Resolve_continue_current current_cwd
      else
        let history_cwd =
          if resume_cwd_mode = Some Resume_cwd_current then None
          else
            match target_cwd with
            | Some _ as c -> c
            | None -> read_session_cwd
        in
        Resolve_prompt
          {
            action = selection;
            history_cwd;
            allow_remember_current =
              (not requires_remote_cwd_override) || cwd_override <> None;
            mode = resume_cwd_mode;
          }

(* effective_resume_cwd_mode is config-track; the --cd override
   wins over tui.resume_cwd where both are present is modelled by
   the caller passing the effective mode in. *)

(* loader_overrides_are_default *)
type loader_overrides = {
  user_config_path : string option;
  user_config_profile : string option;
  managed_config_path : string option;
  system_config_path : string option;
  system_requirements_path : string option;
  ignore_managed_requirements : bool;
  ignore_user_config : bool;
  ignore_user_and_project_exec_policy_rules : bool;
  macos_managed_config_requirements_base64 : string option;
  managed_preferences_base64 : string option; (* macOS arm *)
}

let loader_overrides_are_default ~is_macos o =
  o.user_config_path = None
  && o.user_config_profile = None
  && o.managed_config_path = None
  && o.system_config_path = None
  && o.system_requirements_path = None
  && (not o.ignore_managed_requirements)
  && (not o.ignore_user_config)
  && (not o.ignore_user_and_project_exec_policy_rules)
  && o.macos_managed_config_requirements_base64 = None
  && ((not is_macos) || o.managed_preferences_base64 = None)

(* determine_alt_screen_mode *)
type alt_screen_mode = Alt_always | Alt_never | Alt_auto

let determine_alt_screen_mode ~no_alt_screen ~tui_alternate_screen
    ~prefer_inline_screen =
  if no_alt_screen then false
  else
    match tui_alternate_screen with
    | Alt_always -> true
    | Alt_never -> false
    | Alt_auto -> not prefer_inline_screen

(* get_login_status / onboarding gates *)
type account_kind =
  | Account_api_key
  | Account_chatgpt
  | Account_amazon_bedrock
  | Account_gcp
  | Account_none

type login_status = Auth_mode_api_key | Auth_mode_chatgpt | Not_authenticated

let login_status_of_account = function
  | Account_api_key -> Auth_mode_api_key
  | Account_chatgpt -> Auth_mode_chatgpt
  | Account_amazon_bedrock | Account_gcp | Account_none ->
      Not_authenticated

let should_show_login_screen ~login_status ~requires_openai_auth =
  (* Only providers that require OpenAI auth show the login screen;
     OSS/other providers skip login entirely. *)
  requires_openai_auth && login_status = Not_authenticated

let should_show_onboarding ~login_status ~requires_openai_auth
    ~show_trust_screen =
  show_trust_screen
  || should_show_login_screen ~login_status ~requires_openai_auth

type setup_wizard_feature = Bedrock_setup_wizard | Gateway_setup_wizard

(* should_show_provider_setup_wizard *)
let should_show_provider_setup_wizard ~login_status ~requires_openai_auth
    ~target ~feature ~feature_enabled ~required_model_provider
    ~model_provider_id ~api_login_allowed =
  let supported_target =
    match target with
    | Embedded -> true
    | Local_daemon _ -> feature = Bedrock_setup_wizard
    | Remote _ | Cloud -> false
  in
  supported_target
  && should_show_login_screen ~login_status ~requires_openai_auth
  && feature_enabled
  && (feature <> Gateway_setup_wizard || required_model_provider = None)
  && model_provider_id = "openai"
  && api_login_allowed

(* run_main outcome classification: StartupCancelled becomes a
   default exit; other errors and Fatal exits restore the terminal
   first; the migration hint prints on every path. *)
type run_main_outcome =
  | Run_ok
  | Run_fatal of string
  | Run_startup_cancelled
  | Run_error of string

type run_main_plan = {
  restore_terminal_before_fatal_exit : bool;
  print_migration_hint : bool;
  becomes_default_exit : bool;
  propagates_error : bool;
}

let run_main_plan = function
  | Run_ok ->
      {
        restore_terminal_before_fatal_exit = false;
        print_migration_hint = true;
        becomes_default_exit = false;
        propagates_error = false;
      }
  | Run_fatal _ ->
      {
        restore_terminal_before_fatal_exit = true;
        print_migration_hint = true;
        becomes_default_exit = false;
        propagates_error = false;
      }
  | Run_startup_cancelled ->
      {
        restore_terminal_before_fatal_exit = false;
        print_migration_hint = true;
        becomes_default_exit = true;
        propagates_error = false;
      }
  | Run_error _ ->
      {
        restore_terminal_before_fatal_exit = true;
        print_migration_hint = true;
        becomes_default_exit = false;
        propagates_error = true;
      }

(* restore_terminal_before_fatal_exit: restore only when raw mode
   is on; migration hint + unsent draft always print. *)
let restore_terminal_plan ~raw_mode_enabled =
  (raw_mode_enabled, (* print_migration_hint *) true, (* print_unsent_draft *) true)

(* Picker loading affordances. *)
let draw_loading_sessions_height = 1

let clear_inline_loading ~resume_picker ~alt_screen_active =
  resume_picker && not alt_screen_active

(* shutdown_startup_session order: app server first, then silent
   terminal restore; shutdown failure only warns. *)
let shutdown_startup_order =
  [ "shutdown_app_server_if_present"; "terminal_restore_guard.restore_silently" ]

let shutdown_app_server_warning err =
  Printf.sprintf "Failed to shut down temporary embedded app server: %s" err

(* remove_legacy_tui_log_file (TODO delete after 22/11/2026):
   best-effort removal of $CODEX_HOME/log/codex-tui.log. *)
let tui_log_file_name = "codex-tui.log"

let legacy_tui_log_path codex_home =
  Filename.concat (Filename.concat codex_home "log") tui_log_file_name

let interactive_otel_shutdown_timeout_ms = 500

(* load_config_or_exit / load_bootstrap_config_or_exit wording. *)
let config_load_exit_message err =
  Printf.sprintf "Error loading configuration: %s" err

let bootstrap_config_load_exit_message ~formatted_config_error err =
  match formatted_config_error with
  | Some formatted -> "Error loading config.toml:\n" ^ formatted
  | None -> Printf.sprintf "Error loading config.toml: %s" err

(* ============================================================ *)
(* App-server RPC + named-session lookup                        *)
(* (tui/src/lib.rs, tui/src/named_session_lookup.rs)            *)
(* ============================================================ *)

(* Wire method names for the RPCs this layer issues. *)
let rpc_thread_read = "thread/read"
let rpc_thread_list = "thread/list"

let jsonrpc_invalid_request = -32600

type thread_source_kind = Src_cli | Src_vscode | Src_exec | Src_app_server

let thread_source_kind_wire = function
  | Src_cli -> "cli"
  | Src_vscode -> "vsCode"
  | Src_exec -> "exec"
  | Src_app_server -> "appServer"

(* resume_source_kinds: thread/list treats omitted/empty
   sourceKinds as interactive-only, so include-non-interactive
   names the user-resumable non-interactive sources explicitly. *)
let resume_source_kinds ~include_non_interactive =
  [ Src_cli; Src_vscode ]
  @ if include_non_interactive then [ Src_exec; Src_app_server ] else []

(* ThreadListParams shape (app-server protocol); None fields are
   omitted/defaulted on the wire exactly as upstream sets them. *)
type thread_list_params = {
  include_attached_threads : bool;
  current_account_only : bool;
  included_thread_ids : string list option;
  excluded_thread_ids : string list option;
  attached_to_thread_id : string option;
  originators : string list option;
  cursor : string option;
  limit : int option;
  sort_key : string option; (* "updated_at" | "created_at" *)
  sort_direction : string option;
  model_providers : string list option;
  source_kinds : thread_source_kind list option;
  archived : bool option;
  section_id : string option;
  project_id : string option;
  parent_thread_id : string option;
  ancestor_thread_id : string option;
  cwd_filter : string option; (* ThreadListCwdFilter::One *)
  use_state_db_only : bool;
  search_term : string option;
}

let thread_list_params_json p =
  let opt_strs = function
    | None -> JNull
    | Some xs -> JArr (List.map (fun s -> JStr s) xs)
  in
  JObj
    [
      ("includeAttachedThreads", JBool p.include_attached_threads);
      ("currentAccountOnly", JBool p.current_account_only);
      ("includedThreadIds", opt_strs p.included_thread_ids);
      ("excludedThreadIds", opt_strs p.excluded_thread_ids);
      ("attachedToThreadId", opt_json p.attached_to_thread_id);
      ("originators", opt_strs p.originators);
      ("cursor", opt_json p.cursor);
      ("limit", match p.limit with None -> JNull | Some n -> JInt n);
      ("sortKey", opt_json p.sort_key);
      ("sortDirection", opt_json p.sort_direction);
      ("modelProviders", opt_strs p.model_providers);
      ( "sourceKinds",
        match p.source_kinds with
        | None -> JNull
        | Some ks ->
            JArr (List.map (fun k -> JStr (thread_source_kind_wire k)) ks) );
      ( "archived",
        match p.archived with None -> JNull | Some b -> JBool b );
      ("sectionId", opt_json p.section_id);
      ("projectId", opt_json p.project_id);
      ("parentThreadId", opt_json p.parent_thread_id);
      ("ancestorThreadId", opt_json p.ancestor_thread_id);
      ("cwd", opt_json p.cwd_filter);
      ("useStateDbOnly", JBool p.use_state_db_only);
      ("searchTerm", opt_json p.search_term);
    ]

type latest_lookup_mode = State_db_only | Scan_and_repair

(* latest_session_lookup_params *)
let latest_session_lookup_params ~model_providers ~cwd_filter
    ~include_non_interactive ~lookup_mode =
  {
    include_attached_threads = false;
    current_account_only = true;
    included_thread_ids = None;
    excluded_thread_ids = None;
    attached_to_thread_id = None;
    originators = None;
    cursor = None;
    limit = Some 1;
    sort_key = Some "updated_at";
    sort_direction = None;
    model_providers;
    source_kinds = Some (resume_source_kinds ~include_non_interactive);
    archived = Some false;
    section_id = None;
    project_id = None;
    parent_thread_id = None;
    ancestor_thread_id = None;
    cwd_filter;
    use_state_db_only = lookup_mode = State_db_only;
    search_term = None;
  }

(* model_providers for resume/fork lookup: resume passes an empty
   list (unfiltered), fork passes the history provider if known. *)
let lookup_model_providers ~action ~history_model_provider =
  match action with
  | Sel_resume -> Some []
  | Sel_fork -> Option.map (fun p -> [ p ]) history_model_provider
  | Sel_other -> Some []

(* session_target_from_app_server_thread: an unparseable thread id
   is warned about and skipped, never fatal. *)
type app_server_thread = {
  id : string;
  name : string option;
  preview : string;
  path : string option;
  cwd : string;
  history_mode : history_mode;
  source : thread_source_kind;
}

and history_mode = History_legacy | History_paginated

type session_target = {
  backend_id : string;
  path : string option;
  thread_id : string;
  cwd : string option;
  target_history_mode : history_mode option;
}

let session_target_from_thread ~backend_id ~parse_thread_id thread =
  match parse_thread_id thread.id with
  | Ok thread_id ->
      Ok
        (Some
           {
             backend_id;
             path = thread.path;
             thread_id;
             cwd = Some thread.cwd;
             target_history_mode = Some thread.history_mode;
           })
  | Error err ->
      Error
        (Printf.sprintf
           "Ignoring app-server thread with invalid thread id during TUI \
            session lookup (thread_id=%s): %s"
           thread.id err)

(* lookup_startup_session_target: cloud has no thread/read
   attachment -- UUIDs resolve directly, names go through the
   cloud inventory.  Everything else uses the app-server lookup. *)
type startup_lookup_plan =
  | Startup_cloud_uuid of session_target
  | Startup_cloud_named
  | Startup_app_server_lookup

let startup_lookup_plan ~params_mode ~backend_id ~id_or_name
    ~parse_thread_id =
  match params_mode with
  | Params_cloud -> (
      match parse_thread_id id_or_name with
      | Ok thread_id ->
          Startup_cloud_uuid
            {
              backend_id;
              path = None;
              thread_id;
              cwd = None;
              target_history_mode = None;
            }
      | Error _ -> Startup_cloud_named)
  | Params_embedded | Params_remote -> Startup_app_server_lookup

(* lookup_session_target_with_app_server, UUID arm: thread/read
   with include_turns=false; a -32600 "thread not loaded: {id}"
   means not found; other server errors have their data stripped
   before surfacing; a mismatched returned id is an error. *)
type thread_read_outcome =
  | Read_ok of app_server_thread
  | Read_server_error of { code : int; message : string }
  | Read_other_error of string

type uuid_lookup_result =
  | Uuid_found of session_target
  | Uuid_not_found
  | Uuid_error of string

let uuid_lookup_result ~backend_id ~thread_id ~parse_thread_id = function
  | Read_ok thread -> (
      match session_target_from_thread ~backend_id ~parse_thread_id thread with
      | Ok (Some target) when target.thread_id = thread_id ->
          Uuid_found target
      | _ ->
          Uuid_error
            (Printf.sprintf
               "thread/read returned an unexpected session ID for %s"
               thread_id))
  | Read_server_error { code; message }
    when code = jsonrpc_invalid_request
         && message = Printf.sprintf "thread not loaded: %s" thread_id ->
      Uuid_not_found
  | Read_server_error { message; _ } -> Uuid_error message
  | Read_other_error message -> Uuid_error message

(* lookup_latest_session_target_with_app_server: try StateDbOnly,
   fall through to ScanAndRepair on error or on a candidate whose
   rollout file no longer exists (local workspaces only). *)
type latest_lookup_step =
  | Latest_accept of session_target
  | Latest_try_next_mode
  | Latest_none
  | Latest_error of string

let latest_lookup_step ~lookup_mode ~uses_remote_workspace
    ~candidate ~rollout_exists = function
  | Error message ->
      if lookup_mode = State_db_only then Latest_try_next_mode
      else Latest_error message
  | Ok () -> (
      match candidate with
      | Some target
        when uses_remote_workspace
             || (match target.path with
                 | Some path -> rollout_exists path
                 | None -> false) ->
          Latest_accept target
      | _ ->
          if lookup_mode = State_db_only then Latest_try_next_mode
          else Latest_none)

(* ---- named_session_lookup.rs ---- *)

type session_collection = Collection_active | Collection_archived

type label_verification =
  | Verify_read_thread
  | Verify_read_thread_with_named_exec
  | Verify_cloud_startup_inventory

let ambiguous_multiple_message ~name ~first_id ~second_id =
  Printf.sprintf
    "Multiple sessions match '%s' (including %s and %s); use a session UUID \
     to disambiguate."
    name first_id second_id

let ambiguous_paginated_message id =
  Printf.sprintf
    "Cannot verify a unique session label across server pages; matching \
     session UUID: %s. Use it only if this is the session you want."
    id

(* display_label: trimmed non-empty name, else trimmed preview. *)
let display_label thread =
  match thread.name with
  | Some name when trim name <> "" -> trim name
  | _ -> trim thread.preview

(* Named lookup thread/list params: page size 100, created_at sort
   (activity must not move an unread thread ahead of the cursor),
   state-db only, archived per collection. *)
let named_lookup_params ~collection ~source_kinds ~model_providers ~cursor =
  {
    include_attached_threads = false;
    current_account_only = false;
    included_thread_ids = None;
    excluded_thread_ids = None;
    attached_to_thread_id = None;
    originators = None;
    cursor;
    limit = Some 100;
    sort_key = Some "created_at";
    sort_direction = None;
    model_providers;
    source_kinds = Some source_kinds;
    archived = Some (collection = Collection_archived);
    section_id = None;
    project_id = None;
    parent_thread_id = None;
    ancestor_thread_id = None;
    cwd_filter = None;
    use_state_db_only = true;
    search_term = None;
  }

let named_lookup_list_error_context =
  "failed to list sessions while resolving session label"

let named_lookup_exec_names_error_context = "failed to verify exec session names"
let named_lookup_exec_name_error_context = "failed to verify exec session name"

(* Empty (after trim) names resolve to None without any RPC. *)
let named_lookup_short_circuits name = trim name = ""

(* needs_index: named-exec verification, local workspace, exec
   source -- the rename index is consulted for those threads. *)
let named_lookup_needs_index ~verification ~remote thread =
  verification = Verify_read_thread_with_named_exec
  && (not remote) && thread.source = Src_exec

(* stored_matches: paginated history with the stored name equal
   (after trim) to the sought name. *)
let named_lookup_stored_matches ~name (thread : app_server_thread) =
  thread.history_mode = History_paginated
  && Option.map trim thread.name = Some name

(* Which listed threads get their ids checked against the rename
   index: needs-index threads that carry a name, or legacy threads
   whose preview already equals the name. *)
let named_lookup_index_candidate ~verification ~remote ~name (thread : app_server_thread) =
  named_lookup_needs_index ~verification ~remote thread
  && (thread.name <> None
      || (thread.history_mode = History_legacy && trim thread.preview = name))

(* unverified_pagination: a next cursor that is not a parseable
   local cursor (no '|' separator or parse failure) can skip
   equal timestamps at a page boundary. *)
let named_lookup_cursor_unverified ~parse_cursor = function
  | None -> false
  | Some cursor -> (not (contains ~needle:"|" cursor)) || parse_cursor cursor = None

(* Local path guard: listed threads must live under the
   collection's sessions root, and legacy rollouts must exist. *)
let sessions_subdir = "sessions"
let archived_sessions_subdir = "archived_sessions"

let named_lookup_path_accepted ~remote ~codex_home ~collection
    ~rollout_exists (thread : app_server_thread) =
  if remote then true
  else
    match thread.path with
    | None -> true
    | Some path ->
        let root =
          Filename.concat codex_home
            (match collection with
            | Collection_active -> sessions_subdir
            | Collection_archived -> archived_sessions_subdir)
        in
        path_starts_with ~root path
        && (thread.history_mode <> History_legacy || rollout_exists path)

(* Candidate pre-filter before verification RPC. *)
type named_candidate_decision =
  | Candidate_skip
  | Candidate_verify
  | Candidate_invalid_id of string

let named_candidate_decision ~verification ~remote ~name ~exec_names
    ~parse_thread_id thread =
  let needs_index = named_lookup_needs_index ~verification ~remote thread in
  if (not needs_index) && display_label thread <> name then Candidate_skip
  else
    match parse_thread_id thread.id with
    | Error _ ->
        Candidate_invalid_id
          (Printf.sprintf "app server returned invalid session id `%s`"
             thread.id)
    | Ok thread_id ->
        if
          needs_index
          && (not (named_lookup_stored_matches ~name thread))
          && List.assoc_opt thread_id exec_names <> Some name
        then Candidate_skip
        else Candidate_verify

(* Verification RPC choice per LabelVerification. *)
type named_verify_plan = Verify_use_listed | Verify_thread_read

let named_verify_plan = function
  | Verify_cloud_startup_inventory -> Verify_use_listed
  | Verify_read_thread | Verify_read_thread_with_named_exec ->
      Verify_thread_read

(* A verification thread/read failure is skippable (continue) for
   exactly these server messages; anything else propagates. *)
let named_verify_error_skippable ~thread_id ~path message =
  message = Printf.sprintf "thread not loaded: %s" thread_id
  || (starts_with
        ~prefix:
          "failed to read thread: thread-store internal error: session \
           metadata "
        message
      && contains ~needle:" belongs to thread " message
      && ends_with ~suffix:(Printf.sprintf ", expected %s" thread_id) message)
  ||
  match path with
  | Some path ->
      starts_with
        ~prefix:
          (Printf.sprintf
             "failed to read thread: thread-store internal error: failed to \
              read session metadata %s: "
             path)
        message
  | None -> false

(* Post-verification acceptance: same id, same needs-index class,
   then either the rename-index recheck (named exec) or the
   display label must still equal the name. *)
type named_accept_decision =
  | Accept_match of app_server_thread
  | Accept_skip
  | Accept_error of string

let named_accept_decision ~verification ~remote ~name ~listed ~current
    ~indexed_name =
  let current : app_server_thread = current in
  let needs_index t =
    named_lookup_needs_index ~verification ~remote t
  in
  if current.id <> listed.id || needs_index current <> needs_index listed
  then Accept_skip
  else if needs_index current then
    let indexed_matches = Option.map trim indexed_name = Some name in
    if
      current.history_mode = History_paginated
      && indexed_matches <> named_lookup_stored_matches ~name current
    then
      Accept_error
        (Printf.sprintf
           "Cannot verify the name of exec session %s. Use a session UUID."
           current.id)
    else if not indexed_matches then Accept_skip
    else Accept_match { current with name = indexed_name }
  else if display_label current <> name then Accept_skip
  else Accept_match current

(* Folding an accepted match into the running result: a second
   distinct id is the ambiguity error. *)
let named_fold_match ~name ~matched current =
  match matched with
  | Some previous when previous.id <> current.id ->
      Error
        (ambiguous_multiple_message ~name ~first_id:previous.id
           ~second_id:current.id)
  | _ -> Ok (Some current)

(* Final pagination guard: cloud cursors are opaque and exempt. *)
let named_lookup_finish ~verification ~unverified_pagination matched =
  match matched with
  | Some thread
    when verification <> Verify_cloud_startup_inventory
         && unverified_pagination ->
      Error (ambiguous_paginated_message thread.id)
  | _ -> Ok matched

(* ============================================================ *)
(* Updater spawn decisions                                      *)
(* (cli/src/main.rs, tui/src/update_action.rs)                  *)
(* ============================================================ *)

type daemon_update_source = Daemon_public_stable | Daemon_this_cli

let daemon_update_source_args = function
  | Daemon_public_stable -> [ "app-server"; "daemon"; "update" ]
  | Daemon_this_cli ->
      [ "app-server"; "daemon"; "update"; "--from-cli"; "--yes" ]

type update_action =
  | Update_daemon of daemon_update_source
  | Update_npm_global_latest
  | Update_bun_global_latest
  | Update_vite_plus_global_latest
  | Update_pnpm_global_latest
  | Update_brew_upgrade
  | Update_standalone_unix
  | Update_standalone_windows

type install_method =
  | Install_npm
  | Install_bun
  | Install_vite_plus
  | Install_pnpm
  | Install_brew
  | Install_standalone_unix
  | Install_standalone_windows
  | Install_other

let update_action_of_install_method = function
  | Install_npm -> Some Update_npm_global_latest
  | Install_bun -> Some Update_bun_global_latest
  | Install_vite_plus -> Some Update_vite_plus_global_latest
  | Install_pnpm -> Some Update_pnpm_global_latest
  | Install_brew -> Some Update_brew_upgrade
  | Install_standalone_unix -> Some Update_standalone_unix
  | Install_standalone_windows -> Some Update_standalone_windows
  | Install_other -> None

let update_command_args = function
  | Update_daemon source -> ("codex", daemon_update_source_args source)
  | Update_npm_global_latest -> ("npm", [ "install"; "-g"; "@openai/codex" ])
  | Update_bun_global_latest -> ("bun", [ "install"; "-g"; "@openai/codex" ])
  | Update_vite_plus_global_latest ->
      ("vp", [ "install"; "-g"; "@openai/codex" ])
  | Update_pnpm_global_latest -> ("pnpm", [ "add"; "-g"; "@openai/codex" ])
  | Update_brew_upgrade -> ("brew", [ "upgrade"; "--cask"; "codex" ])
  | Update_standalone_unix ->
      ( "sh",
        [
          "-c";
          "s=$(curl -fsSL https://chatgpt.com/codex/install.sh) && \
           CODEX_NON_INTERACTIVE=1 eval \"$s\"";
        ] )
  | Update_standalone_windows ->
      ( "powershell",
        [
          "-ExecutionPolicy";
          "Bypass";
          "-c";
          "$env:CODEX_NON_INTERACTIVE=1; irm \
           https://chatgpt.com/codex/install.ps1 | iex";
        ] )

(* shlex::try_join with the plain-join fallback: quote words that
   are empty or contain shell metacharacters/whitespace. *)
let shlex_quote word =
  let safe c =
    (c >= 'a' && c <= 'z')
    || (c >= 'A' && c <= 'Z')
    || (c >= '0' && c <= '9')
    || List.mem c [ '_'; '-'; '.'; '/'; ':'; '@'; '+'; '='; ',' ]
  in
  if word <> "" && String.for_all safe word then word
  else "'" ^ String.concat "'\\''" (String.split_on_char '\'' word) ^ "'"

let update_command_str action =
  let cmd, args = update_command_args action in
  String.concat " " (List.map shlex_quote (cmd :: args))

(* handle_app_exit plan: fatal prints ERROR and exits 1 after
   flushing; daemon updates print archive warnings instead of the
   usual exit messages; the update runs only on non-fatal exit. *)
type app_exit_plan = {
  print_error_line : string option;
  print_archive_warnings : bool;
  print_exit_messages : bool;
  exit_code : int option;
  run_update : update_action option;
}

let handle_app_exit_plan ~exit_reason ~update_action =
  let is_fatal, error_line =
    match exit_reason with
    | `Fatal message -> (true, Some ("ERROR: " ^ message))
    | `User_requested | `Turn_interrupted -> (false, None)
  in
  let daemon_update =
    match update_action with Some (Update_daemon _) -> true | _ -> false
  in
  {
    print_error_line = error_line;
    print_archive_warnings = daemon_update;
    print_exit_messages = not daemon_update;
    exit_code = (if is_fatal then Some 1 else None);
    run_update = (if is_fatal then None else update_action);
  }

(* run_update_action spawn plan.  Daemon: re-invoke the launching
   CLI with the telemetry handoff env.  Package-manager/standalone:
   cwd is "/" on Unix (package managers search parents for project
   config/hooks) and a fresh tempdir on Windows, where the command
   is resolved through absolute PATH entries only and the
   standalone action forces powershell.exe so PATHEXT cannot pick
   a batch shim for the PowerShell-metacharacter args. *)
type updater_spawn_plan = {
  program : string;
  args : string list;
  cwd : string option; (* None = fresh tempdir (windows) *)
  env : (string * string) list;
  resolve_via_absolute_path : bool;
  before_lines : string list;
  success_lines : string list;
  failure_message : string -> string;
}

let updater_handoff_env = "CODEX_DAEMON_TELEMETRY_HANDOFF"

let updater_spawn_plan ~is_windows ~cli_executable action =
  match action with
  | Update_daemon source -> (
      match cli_executable with
      | None -> Error "Cannot locate the launching Codex CLI"
      | Some executable ->
          Ok
            {
              program = executable;
              args = daemon_update_source_args source;
              cwd = Some ".";
              env = [ (updater_handoff_env, "1") ];
              resolve_via_absolute_path = false;
              before_lines = [ "Updating the local background server..." ];
              success_lines = [ "Relaunch Codex to reconnect." ];
              failure_message =
                (fun status ->
                  Printf.sprintf "Daemon update failed with status %s" status);
            })
  | _ ->
      let cmd, args = update_command_args action in
      let cmd_str = update_command_str action in
      let program =
        if is_windows && action = Update_standalone_windows then
          "powershell.exe"
        else cmd
      in
      Ok
        {
          program;
          args;
          cwd = (if is_windows then None else Some "/");
          env = [];
          resolve_via_absolute_path = is_windows;
          before_lines =
            [ ""; Printf.sprintf "Updating Codex via `%s`..." cmd_str ];
          success_lines = [ ""; "🎉 Update ran successfully! Please restart Codex." ];
          failure_message =
            (fun status ->
              Printf.sprintf "`%s` failed with status %s" cmd_str status);
        }

(* main.rs run_update_action, Daemon arm executed for real:
   re-invoke the selected launching executable with the source
   args and the telemetry handoff env; a nonzero/signal status
   is the anyhow error "Daemon update failed with status
   <ExitStatus Display>".  Lines go through [emit] (println!
   upstream). *)
let exit_status_display = function
  | Unix.WEXITED code -> Printf.sprintf "exit status: %d" code
  | Unix.WSIGNALED signal ->
      Printf.sprintf "signal: %d (%s)" signal
        (match signal with
        | 9 -> "SIGKILL"
        | 15 -> "SIGTERM"
        | 2 -> "SIGINT"
        | _ -> "unknown")
  | Unix.WSTOPPED signal -> Printf.sprintf "stopped: %d" signal

let run_daemon_update_action ~emit ~cli_executable source =
  match
    updater_spawn_plan ~is_windows:false ~cli_executable
      (Update_daemon source)
  with
  | Error message -> Error message
  | Ok plan -> (
      List.iter emit plan.before_lines;
      let env =
        let overrides = plan.env in
        let inherited =
          Array.to_list (Unix.environment ())
          |> List.filter (fun entry ->
                 not
                   (List.exists
                      (fun (key, _) ->
                        let prefix = key ^ "=" in
                        String.length entry >= String.length prefix
                        && String.sub entry 0 (String.length prefix) = prefix)
                      overrides))
        in
        Array.of_list
          (inherited @ List.map (fun (k, v) -> k ^ "=" ^ v) overrides)
      in
      try
        let pid =
          Unix.create_process_env plan.program
            (Array.of_list (plan.program :: plan.args))
            env Unix.stdin Unix.stdout Unix.stderr
        in
        let _, status = Unix.waitpid [] pid in
        match status with
        | Unix.WEXITED 0 ->
            List.iter emit plan.success_lines;
            Ok ()
        | _ -> Error (plan.failure_message (exit_status_display status))
      with Unix.Unix_error (err, _, _) ->
        Error (Unix.error_message err))

(* resolve_windows_update_command_from_path: only absolute PATH
   entries are consulted, so a project-local decoy reached
   through a relative entry (or the cwd) can never be selected
   for the updater.  Absolute means a drive-rooted path (X:\ or
   X:/), a UNC path (\\server\share), or a rooted path (\foo);
   drive-relative (X:foo) and plain relative entries are
   rejected even when they contain a later colon-backslash segment.  A
   leading "/" entry is the POSIX-shaped absolute form the
   integrator passes on unix hosts. *)
let windows_path_is_absolute path =
  let len = String.length path in
  let is_sep c = c = '\\' || c = '/' in
  if len >= 2 && is_sep path.[0] && is_sep path.[1] then true
  else if
    len >= 3
    && ((path.[0] >= 'A' && path.[0] <= 'Z')
       || (path.[0] >= 'a' && path.[0] <= 'z'))
    && path.[1] = ':' && is_sep path.[2]
  then true
  else len >= 1 && is_sep path.[0]

let windows_update_path_entries path_env =
  List.filter windows_path_is_absolute (String.split_on_char ';' path_env)

let windows_update_no_absolute_path_message command =
  Printf.sprintf
    "Could not find an absolute update command `%s` on PATH. Please update \
     manually: https://developers.openai.com/codex/cli/"
    command

let windows_update_not_found_message command =
  Printf.sprintf "could not find update command `%s` on PATH" command

let windows_update_path_not_set_message = "PATH is not set"

(* which_in_global over the absolute entries only: first entry
   containing the command wins; a command without an extension
   is tried with each PATHEXT extension in order.  No absolute
   entries at all is the manual-update error; absolute entries
   without the command is the not-found error. *)
let windows_default_pathext = [ ".COM"; ".EXE"; ".BAT"; ".CMD" ]

let resolve_windows_update_command_from_path ?(pathext = windows_default_pathext)
    ~command ~path_env () =
  let entries = windows_update_path_entries path_env in
  if entries = [] then Error (windows_update_no_absolute_path_message command)
  else
    let has_extension =
      match String.rindex_opt command '.' with
      | Some i -> i > 0
      | None -> false
    in
    let candidates =
      if has_extension then [ command ]
      else List.map (fun ext -> command ^ ext) pathext
    in
    let join entry name =
      let sep =
        if contains ~needle:"\\" entry then "\\" else "/"
      in
      if entry = "" then name
      else if entry.[String.length entry - 1] = '\\'
              || entry.[String.length entry - 1] = '/'
      then entry ^ name
      else entry ^ sep ^ name
    in
    let rec search = function
      | [] -> Error (windows_update_not_found_message command)
      | entry :: rest -> (
          match
            List.find_opt
              (fun name -> Sys.file_exists (join entry name))
              candidates
          with
          | Some name -> Ok (join entry name)
          | None -> search rest)
    in
    search entries

(* run_update_command *)
type update_command_plan =
  | Update_command_debug_build
  | Update_command_unknown_install
  | Update_command_run of update_action

let update_command_plan ~debug_build ~detected_action =
  if debug_build then Update_command_debug_build
  else
    match detected_action with
    | None -> Update_command_unknown_install
    | Some action -> Update_command_run action

let update_command_debug_message =
  "`codex update` is not available in debug builds. Install a release \
   build of Codex to use this command."

let update_command_unknown_install_message =
  "Could not detect the Codex installation method. Please update manually: \
   https://developers.openai.com/codex/cli/"

(* update_cli_and_daemon: the background-server half is skipped,
   in this priority order, when a replacement server would inherit
   this invocation's executor or credentials.  The CLI update
   itself always runs; a daemon-half failure is wrapped in the
   retry context. *)
type daemon_update_skip =
  | Skip_workload_identity
  | Skip_access_token_env
  | Skip_exec_server_url
  | Skip_none_pending_check

let daemon_update_skip ~workload_identity_selected ~access_token_env_set
    ~exec_server_url_set =
  if workload_identity_selected then Skip_workload_identity
  else if access_token_env_set then Skip_access_token_env
  else if exec_server_url_set then Skip_exec_server_url
  else Skip_none_pending_check

let daemon_update_skip_message = function
  | Skip_workload_identity ->
      Some
        "Skipping the background server update because this shell uses \
         workload identity."
  | Skip_access_token_env ->
      Some
        "Skipping the background server update because CODEX_ACCESS_TOKEN \
         is set."
  | Skip_exec_server_url ->
      Some
        "Skipping the background server update because \
         CODEX_EXEC_SERVER_URL is set."
  | Skip_none_pending_check -> None

let daemon_update_progress_message = "Updating the background server..."

let daemon_update_failure_context =
  "CLI update succeeded, but the background server update failed. Run \
   `codex app-server daemon update` or use `/daemon` in Codex to retry. If \
   the server failed to restart, run `codex app-server daemon start`."

(* updater_http_client_factory: embedded network policy activates
   on the config before the factory is taken. *)
let updater_factory_steps =
  [ "EmbeddedNetworkPolicy::default().activate(config)"; "config.http_client_factory()" ]

(* ============================================================ *)
(* Debug prompt construction                                    *)
(* (cli/src/main.rs run_debug_prompt_input_command,             *)
(*  core/src/prompt_debug.rs build_prompt_input)                *)
(* ============================================================ *)

(* Extension registry assembly: debug prompt construction
   bypasses app-server and builds its own registry.  Multi-env
   copy-file installs only behind its feature; git attribution
   always installs (auth manager + chatgpt base url + http
   factory); skills always installs with config-derived options. *)
type debug_prompt_extensions = {
  install_multi_env_copy_file : bool;
  install_git_attribution : bool;
  skills_include_instructions : bool;
  skills_catalog_deltas_enabled : bool;
  skills_omit_descriptions : bool;
  skills_bundled_enabled : bool;
  skills_cloud_enabled : bool;
}

let debug_prompt_extensions ~multi_env_copy_file_feature
    ~include_skill_instructions ~skill_catalog_deltas_feature
    ~omit_skill_descriptions_feature ~bundled_skills_enabled
    ~cloud_skill_enabled =
  {
    install_multi_env_copy_file = multi_env_copy_file_feature;
    install_git_attribution = true;
    skills_include_instructions = include_skill_instructions;
    skills_catalog_deltas_enabled = skill_catalog_deltas_feature;
    skills_omit_descriptions = omit_skill_descriptions_feature;
    skills_bundled_enabled = bundled_skills_enabled;
    skills_cloud_enabled = cloud_skill_enabled;
  }

(* ConfigOverrides assembled for the debug turn: ephemeral is
   forced, raw reasoning follows --oss, hook-trust bypass and
   additional writable roots pass through.  Approval/sandbox
   mapping itself lives in codex_cli_dispatch. *)
type debug_prompt_overrides = {
  ephemeral : bool;
  show_raw_agent_reasoning : bool option;
  bypass_hook_trust : bool option;
  enable_codex_api_key_env : bool;
}

let debug_prompt_overrides ~oss ~bypass_hook_trust =
  {
    ephemeral = true;
    show_raw_agent_reasoning = (if oss then Some true else None);
    bypass_hook_trust = (if bypass_hook_trust then Some true else None);
    (* AuthManager::shared_from_config(enable_codex_api_key_env=false)
       in both the CLI command and build_prompt_input. *)
    enable_codex_api_key_env = false;
  }

(* web_search override appended after root -c overrides. *)
let debug_prompt_web_search_override ~web_search =
  if web_search then Some ("web_search", "live") else None

(* build_prompt_input step order.  The thread is started through
   a ThreadManager with SessionSource::Exec, no analytics client,
   no attestation/external-time providers; shutdown errors
   propagate before the built input is returned. *)
let build_prompt_input_steps =
  [
    "resolve_client_inputs(input)";
    "config.ephemeral = true";
    "AuthManager::shared_from_config(enable_codex_api_key_env=false)";
    "ExecServerRuntimeOptions::from_optional_paths(codex_self_exe, \
     codex_linux_sandbox_exe)";
    "ThreadStoreBuilder::from_config(config, state_db).build()";
    "resolve_installation_id(codex_home)";
    "build_startup_models(ModelCatalogSettings::disk(codex_home))";
    "ThreadManager::new(SessionSource::Exec, CompositePluginProvider::\
     local_and_remote())";
    "thread_manager.start_thread(StartThreadOptions::new(config))";
    "build_prompt_input_from_session(session, input)";
    "thread.shutdown_and_wait()";
    "thread_manager.remove_thread(thread_id)";
  ]

(* build_prompt_input_from_session: a standalone request without
   entering run_turn -- mark turn started, capture + record step
   context (without input), record the user input item when
   non-empty, record world state if changed, then project
   history for the model's input modalities. *)
let build_prompt_input_session_steps ~input_non_empty =
  [
    "session.new_default_turn()";
    "turn_timing_state.mark_turn_started(now)";
    "session.capture_step_context(turn_context, CancellationToken::new())";
    "session.record_step_context(step_context, with_input=false)";
  ]
  @ (if input_non_empty then
       [
         "session.response_item_from_user_input(input)";
         "session.record_conversation_items(turn_context, model_info, \
          [response_item])";
       ]
     else [])
  @ [
      "session.record_step_world_state_if_changed(step_context)";
      "session.clone_history().for_prompt(model_info.input_modalities, \
       image_store)";
    ]

(* Auth-manager / environment-manager construction failures inside
   build_prompt_input become CodexErr::Fatal with the message. *)
let debug_prompt_fatal_message err = err

(* Output: serde_json::to_string_pretty of the ResponseItem list,
   printed with a trailing newline. *)
let debug_prompt_output items_json = json_to_string_pretty items_json

(* ============================================================ *)
(* Model catalog fetch semantics                                *)
(* (cli/src/main.rs run_debug_models_command,                   *)
(*  models-manager/src/manager.rs)                              *)
(* ============================================================ *)

type refresh_strategy =
  | Refresh_in_memory
  | Refresh_online
  | Refresh_offline
  | Refresh_online_if_uncached

let refresh_strategy_wire = function
  | Refresh_in_memory -> "in_memory"
  | Refresh_online -> "online"
  | Refresh_offline -> "offline"
  | Refresh_online_if_uncached -> "online_if_uncached"

(* Fetch decision per strategy, from the upstream doc comments:
   InMemory never loads cache or network; Online always fetches;
   Offline never fetches; OnlineIfUncached fetches only when the
   cache is missing or stale. *)
type catalog_fetch_decision =
  | Catalog_use_in_memory
  | Catalog_use_cache
  | Catalog_fetch_network
  | Catalog_fetch_if_uncached

let catalog_fetch_decision strategy ~cache_fresh =
  match strategy with
  | Refresh_in_memory -> Catalog_use_in_memory
  | Refresh_online -> Catalog_fetch_network
  | Refresh_offline -> Catalog_use_cache
  | Refresh_online_if_uncached ->
      if cache_fresh then Catalog_use_cache else Catalog_fetch_if_uncached

(* run_debug_models_command plan: --bundled dumps the bundled
   catalog with no config/auth at all; otherwise config + auth
   (api-key env enabled here, unlike prompt-input), optional
   runtime auth, then raw_model_catalog(OnlineIfUncached).
   Output is compact JSON to stdout plus a newline. *)
type debug_models_plan =
  | Debug_models_bundled
  | Debug_models_fetch of {
      strategy : refresh_strategy;
      enable_codex_api_key_env : bool;
      runtime_auth : bool;
    }

let debug_models_plan ~bundled ~has_model_catalog
    ~runtime_agent_instances_feature =
  if bundled then Debug_models_bundled
  else
    Debug_models_fetch
      {
        strategy = Refresh_online_if_uncached;
        enable_codex_api_key_env = true;
        runtime_auth =
          (not has_model_catalog) && runtime_agent_instances_feature;
      }

(* ModelsEndpointResponse invariant: a successful response must
   always identify provider + authentication scope in [identity];
   etag is optional. *)
type models_endpoint_response = {
  model_count : int;
  etag : string option;
  identity : string;
}

let models_endpoint_response_valid r = r.identity <> ""

(* build_available_models: sort by priority, project to presets,
   filter by auth mode, mark the default by picker visibility.
   The auth filter and default marking are provider-track
   predicates injected here. *)
type catalog_model = {
  slug : string;
  priority : int;
  visible_in_picker : bool;
}

let build_available_models ~uses_codex_backend ~filter_by_auth
    ~mark_default models =
  let sorted =
    List.stable_sort (fun a b -> compare a.priority b.priority) models
  in
  let filtered = filter_by_auth sorted uses_codex_backend in
  mark_default filtered

(* raw_model_catalog is the origin-stripping projection of
   model_catalog_with_origins: same refresh/fallback policy, only
   the model metadata survives. *)
let raw_model_catalog_projection entries = List.map fst entries

(* Manager trait defaults worth pinning at the CLI boundary:
   static catalogs need no initialization, observe no updates,
   confirm no access programs, and ignore api-key discovery. *)
type catalog_manager_defaults = {
  needs_initialization : bool;
  observes_updates : bool;
  confirms_access_programs : bool;
  fresh_provider_models : bool;
}

let static_catalog_manager_defaults =
  {
    needs_initialization = true (* trait default; static impls override *);
    observes_updates = false;
    confirms_access_programs = false;
    fresh_provider_models = false;
  }

(* ============================================================ *)
(* Trace replay (debug trace-reduce)                            *)
(* (cli/src/main.rs, rollout-trace/src/{bundle,reducer})        *)
(* ============================================================ *)

let trace_manifest_file_name = "manifest.json"
let trace_raw_event_log_file_name = "trace.jsonl"
let trace_payloads_dir_name = "payloads"
let trace_reduced_state_file_name = "state.json"
let trace_manifest_schema_version = 3
let trace_reduced_schema_version = 4

(* run_debug_trace_reduce_command: default output is
   TRACE_BUNDLE/state.json; replay, pretty-print, write, then
   print the output path. *)
let trace_reduce_output_path ~trace_bundle ~output =
  match output with
  | Some path -> path
  | None -> Filename.concat trace_bundle trace_reduced_state_file_name

let trace_reduce_steps =
  [
    "replay_bundle(trace_bundle)";
    "serde_json::to_vec_pretty(trace)";
    "tokio::fs::write(output, reduced_json)";
    "println(output.display())";
  ]

(* replay_bundle manifest gate: only the recording executable's
   schema replays. *)
let trace_manifest_schema_check schema_version =
  if schema_version = trace_manifest_schema_version then Ok ()
  else
    Error
      (Printf.sprintf
         "unsupported manifest schema %d (expected %d). Run the exact Codex \
          executable that recorded this bundle"
         schema_version trace_manifest_schema_version)

let trace_manifest_read_context bundle_dir =
  Printf.sprintf "read %s"
    (Filename.concat bundle_dir trace_manifest_file_name)

let trace_event_log_open_context bundle_dir =
  Printf.sprintf "open trace event log %s"
    (Filename.concat bundle_dir trace_raw_event_log_file_name)

let trace_event_line_read_context line_number =
  Printf.sprintf "read trace event line %d" line_number

(* Event-log line classification: blank lines skip; a valid
   prefix replays with RecordingStatus::Unclosed; malformed
   events or missing/invalid referenced payloads are errors. *)
type trace_line_class = Trace_line_blank | Trace_line_event

let trace_line_class line =
  if trim line = "" then Trace_line_blank else Trace_line_event

type recording_status = Recording_unclosed | Recording_closed

(* Reducer ordinal counters start at 1. *)
let trace_reducer_initial_ordinals = (1, 1)

(* ============================================================ *)
(* Feedback / upload semantics                                  *)
(* (feedback/src/upload.rs, feedback/src/report_upload.rs)      *)
(* Live upload is never performed here; classification only.    *)
(* ============================================================ *)

let feedback_max_decoded_upload_bytes = 200 * 1024 * 1024
let feedback_max_event_bytes = 1024 * 1024
let feedback_default_rate_limit_secs = 60
let feedback_report_part_upload_timeout_secs = 300
let feedback_retry_delays_ms = [ 250; 500 ]

type envelope_kind = Envelope_event | Envelope_attachment

(* envelope_request: POST to the DSN envelope URL with
   X-Sentry-Auth; gzip magic bytes (1f 8b) add Content-Encoding:
   gzip because persisted parts retain their encoding and an
   uncompressed envelope starts with a JSON header. *)
let envelope_is_gzip body =
  String.length body >= 2 && body.[0] = '\x1f' && body.[1] = '\x8b'

let envelope_request_headers ~sentry_auth ~body =
  [ ("X-Sentry-Auth", sentry_auth) ]
  @ if envelope_is_gzip body then [ ("Content-Encoding", "gzip") ] else []

(* parse_retry_after: delta-seconds, else HTTP-date relative to
   now (past dates clamp to zero).  The HTTP-date parse itself is
   injected; an unparseable value is None. *)
let parse_retry_after ~parse_http_date_delta_secs value =
  let is_digits =
    value <> ""
    && String.for_all (fun c -> c >= '0' && c <= '9') value
  in
  if is_digits then
    match int_of_string_opt value with
    | Some secs -> Some secs
    | None -> None
  else
    match parse_http_date_delta_secs value with
    | Some delta -> Some (max 0 delta)
    | None -> None

(* sentry_rate_limit_delay: X-Sentry-Rate-Limits quotas are
   "seconds:categories:scope:reason:..." comma-separated; quotas
   for categories other than error/attachment (when categories
   are named) are ignored; unparseable seconds fall back to the
   60s default; fractional seconds ceil. *)
let sentry_rate_limit_delay header_values =
  let parse_quota quota =
    match String.split_on_char ':' (trim quota) with
    | [] -> None
    | seconds :: rest ->
        let categories = match rest with c :: _ -> c | [] -> "" in
        if
          categories <> ""
          && not
               (List.exists
                  (fun c -> c = "error" || c = "attachment")
                  (String.split_on_char ';' categories))
        then None
        else
          let delay =
            match float_of_string_opt seconds with
            | Some secs when secs >= 0.0 -> int_of_float (ceil secs)
            | _ -> feedback_default_rate_limit_secs
          in
          Some delay
  in
  List.fold_left
    (fun acc value ->
      List.fold_left
        (fun acc quota ->
          match (acc, parse_quota quota) with
          | None, d -> d
          | Some a, Some d -> Some (max a d)
          | some, None -> some)
        acc
        (String.split_on_char ',' value))
    None header_values

(* send_envelope retry classification.  The core event is never
   replayed; attachments retry at most twice (250ms, 500ms) on
   retryable outcomes, honouring Retry-After; rate-limit signals
   (even on success) stop later parts. *)
type upload_outcome =
  | Upload_response of {
      status : int;
      retry_after_header : string option;
      sentry_rate_limit_secs : int option;
    }
  | Upload_error of {
      is_timeout : bool;
      is_connect : bool;
      is_request : bool;
      is_body : bool;
      has_failure_class : bool;
    }

type upload_decision =
  | Upload_accept (* break loop with this response *)
  | Upload_accept_rate_limited
  | Upload_retry_after_ms of int
  | Upload_deadline_exceeded

let upload_is_success status = status >= 200 && status < 300

let upload_retryable = function
  | Upload_response { status; _ } ->
      status = 408 || status = 429 || (status >= 500 && status <= 599)
  | Upload_error e ->
      e.is_timeout
      || ((not e.has_failure_class) && (e.is_connect || e.is_request || e.is_body))

let upload_decision ~kind ~retries_used ~deadline_remaining_ms
    ~parse_http_date_delta_secs outcome =
  if deadline_remaining_ms <= 0 then Upload_deadline_exceeded
  else
    let rate_limit_signal =
      match outcome with
      | Upload_response { status; retry_after_header; sentry_rate_limit_secs } ->
          (match sentry_rate_limit_secs with
          | Some delay -> delay <> 0
          | None -> false)
          || (upload_is_success status
              &&
              match retry_after_header with
              | None -> false
              | Some value -> (
                  match
                    parse_retry_after ~parse_http_date_delta_secs value
                  with
                  | None -> true
                  | Some delay -> delay <> 0))
      | Upload_error _ -> false
    in
    if rate_limit_signal then Upload_accept_rate_limited
    else if kind = Envelope_event || not (upload_retryable outcome) then
      Upload_accept
    else
      let retry_delay_ms =
        List.nth_opt feedback_retry_delays_ms retries_used
      in
      let is_429 =
        match outcome with
        | Upload_response { status = 429; _ } -> true
        | _ -> false
      in
      let has_retry_after =
        match outcome with
        | Upload_response { retry_after_header = Some _; _ } -> true
        | _ -> false
      in
      if is_429 && (retry_delay_ms = None || not has_retry_after) then
        (* Never let later files bypass an exhausted rate limit. *)
        Upload_accept_rate_limited
      else
        match retry_delay_ms with
        | None -> Upload_accept
        | Some base_ms ->
            let retry_after_ms =
              match outcome with
              | Upload_response { retry_after_header = Some value; _ } -> (
                  (* An invalid cooldown is not permission to send
                     immediately: wait out the deadline. *)
                  match
                    parse_retry_after ~parse_http_date_delta_secs value
                  with
                  | Some secs -> secs * 1000
                  | None -> deadline_remaining_ms)
              | _ -> 0
            in
            let delay_ms = max base_ms retry_after_ms in
            if delay_ms >= deadline_remaining_ms then
              (* Leave long cooldowns for a later submission. *)
              Upload_accept_rate_limited
            else Upload_retry_after_ms delay_ms

let feedback_upload_deadline_message = "feedback upload deadline exceeded"
let feedback_upload_failure_context = "failed to upload feedback to Sentry"

(* encode_envelope: gzip (fast) unless that grows the body, in
   which case the raw envelope is sent. *)
type envelope_encoding = Envelope_gzip | Envelope_raw

let envelope_encoding_choice ~gzipped_len ~decoded_len =
  if gzipped_len >= decoded_len then Envelope_raw else Envelope_gzip

(* encode_attachment_envelope size gates. *)
let feedback_attachment_size_check ~buffer_len ~decoded_len =
  if buffer_len > feedback_max_decoded_upload_bytes then
    Error "feedback attachment exceeds the size limit"
  else if decoded_len > feedback_max_decoded_upload_bytes then
    Error "feedback attachment envelope exceeds the size limit"
  else Ok ()

(* FeedbackDelivery classification (report_upload.rs): one
   attempt, no retries; Retry-After headers take the max, invalid
   values default to 60s, Sentry quotas merge in, and a bare 429
   defaults to 60s.  No response is Unconfirmed -- the upstream
   may still have accepted the envelope. *)
type feedback_delivery =
  | Delivery_accepted of int option (* retry_after secs *)
  | Delivery_rejected of { status : int; retry_after : int option }
  | Delivery_unconfirmed

let feedback_delivery_of_response ~status ~retry_after_headers
    ~sentry_rate_limit_secs ~parse_http_date_delta_secs =
  let header_delay =
    List.fold_left
      (fun acc value ->
        let delay =
          match parse_retry_after ~parse_http_date_delta_secs value with
          | Some secs -> secs
          | None -> feedback_default_rate_limit_secs
        in
        match acc with None -> Some delay | Some a -> Some (max a delay))
      None retry_after_headers
  in
  let retry_after =
    match (header_delay, sentry_rate_limit_secs) with
    | Some a, Some b -> Some (max a b)
    | (Some _ as d), None -> d
    | None, d -> d
  in
  let retry_after =
    if status = 429 && retry_after = None then
      Some feedback_default_rate_limit_secs
    else retry_after
  in
  if upload_is_success status then Delivery_accepted retry_after
  else Delivery_rejected { status; retry_after }

let feedback_delivery_no_response = Delivery_unconfirmed

let feedback_invalid_dsn_message = "invalid feedback DSN"

(* prepare_report_event tag rule: auth tags come from this
   report's caller, not retained metadata -- account_id /
   chatgpt_user_id survive only when the caller supplied them. *)
let feedback_retain_tag ~caller_tags key =
  if key = "account_id" || key = "chatgpt_user_id" then
    List.mem key caller_tags
  else true

(* ============================================================ *)
(* Remote-control command semantics                             *)
(* (cli/src/remote_control_cmd.rs)                              *)
(* ============================================================ *)

let rc_foreground_socket_connect_timeout_secs = 10
let rc_foreground_socket_connect_retry_delay_ms = 50
let rc_foreground_app_server_abort_timeout_secs = 1

type rc_subcommand = Rc_none | Rc_start | Rc_stop | Rc_pair

let rc_subcommand_name = function
  | Rc_none -> "remote-control"
  | Rc_start -> "remote-control start"
  | Rc_stop -> "remote-control stop"
  | Rc_pair -> "remote-control pair"

let rc_no_daemon_conflict_message =
  "`--no-daemon` cannot be used with a remote-control subcommand"

(* run dispatch: bare remote-control goes foreground when
   --no-daemon, --json, or the daemon is ineligible; otherwise it
   starts the daemon and enables remote control on its socket,
   falling back to foreground when the daemon has no backend (or,
   on Windows, detached launch is restricted). *)
type rc_run_plan =
  | Rc_error_no_daemon_conflict
  | Rc_foreground
  | Rc_daemon_start_then_enable
  | Rc_ensure_ready
  | Rc_stop_daemon
  | Rc_start_pairing

let rc_run_plan ~no_daemon ~json ~daemon_eligible subcommand =
  if no_daemon && subcommand <> Rc_none then Rc_error_no_daemon_conflict
  else
    match subcommand with
    | Rc_none ->
        if no_daemon || json || not daemon_eligible then Rc_foreground
        else Rc_daemon_start_then_enable
    | Rc_start -> Rc_ensure_ready
    | Rc_stop -> Rc_stop_daemon
    | Rc_pair -> Rc_start_pairing

type rc_daemon_start_outcome =
  | Rc_daemon_started_with_backend
  | Rc_daemon_started_no_backend
  | Rc_daemon_detached_launch_restricted (* windows *)
  | Rc_daemon_start_error of string

let rc_after_daemon_start ~is_windows = function
  | Rc_daemon_started_with_backend -> `Enable_on_socket
  | Rc_daemon_started_no_backend -> `Foreground
  | Rc_daemon_detached_launch_restricted ->
      if is_windows then `Foreground else `Propagate_error
  | Rc_daemon_start_error _ -> `Propagate_error

(* daemon_eligible: root overrides, workload identity, exec-server
   URL, Windows elevation, unloadable config, the DaemonAutoStart
   feature, and WSL drvfs homes all disqualify the daemon. *)
let rc_daemon_eligible ~has_root_overrides ~workload_identity_selected
    ~exec_server_url_set ~is_windows ~is_elevated ~config_loads
    ~daemon_auto_start_enabled ~uses_wsl_drvfs =
  (not has_root_overrides)
  && (not workload_identity_selected)
  && (not exec_server_url_set)
  && ((not is_windows) || not is_elevated)
  && config_loads && daemon_auto_start_enabled && not uses_wsl_drvfs

(* Progress lines print only in human mode, flushed. *)
let rc_progress_line ~json message = if json then None else Some message

let rc_progress_flush_error_context =
  "failed to flush remote-control progress message"

let rc_daemon_start_progress =
  "Starting app-server daemon with remote control enabled..."

let rc_foreground_start_progress =
  "Starting app-server with remote control enabled..."

let rc_stop_progress = "Stopping remote control..."

(* Foreground socket layout: private tempdir under /tmp (prefix
   codex-rc-) with rc.sock on Unix; %TEMP%\codex-remote-control\
   rc-{pid}.sock on Windows so the transport creates the parent
   with a protected DACL. *)
let rc_foreground_socket_unix ~tempdir =
  Filename.concat tempdir "rc.sock"

let rc_foreground_tempdir_prefix = "codex-rc-"

let rc_foreground_socket_windows ~temp_dir ~pid =
  Printf.sprintf "%s\\codex-remote-control\\rc-%d.sock" temp_dir pid

let rc_foreground_socket_dir_error_context =
  "failed to create private app-server socket directory"

let rc_foreground_socket_not_absolute_context =
  "private app-server socket path was not absolute"

(* Foreground runtime options: EnabledEphemeral remote control,
   no shutdown-signal handler (the CLI owns Ctrl-C), VSCode
   session source, default websocket auth. *)
type rc_foreground_runtime = {
  startup_mode : string;
  install_shutdown_signal_handler : bool;
  session_source : string;
  strict_config : bool;
  default_analytics_enabled : bool;
}

let rc_foreground_runtime =
  {
    startup_mode = "EnabledEphemeral";
    install_shutdown_signal_handler = false;
    session_source = "VSCode";
    strict_config = false;
    default_analytics_enabled = false;
  }

(* Foreground startup race: ready vs app-server exit vs stop
   signal.  Stopped/ready-failed abort the app server (1s grace);
   an early exit propagates with its context. *)
type rc_foreground_startup =
  | Rc_ready
  | Rc_stopped
  | Rc_ready_failed of string
  | Rc_app_server_exited of string

type rc_foreground_startup_plan = {
  abort_app_server : bool;
  abort_stop_signal_task : bool;
  propagate_error : string option;
  print_ready_output : bool;
}

let rc_foreground_startup_plan = function
  | Rc_ready ->
      {
        abort_app_server = false;
        abort_stop_signal_task = false;
        propagate_error = None;
        print_ready_output = true;
      }
  | Rc_stopped ->
      {
        abort_app_server = true;
        abort_stop_signal_task = true;
        propagate_error = None;
        print_ready_output = false;
      }
  | Rc_ready_failed err ->
      {
        abort_app_server = true;
        abort_stop_signal_task = true;
        propagate_error = Some err;
        print_ready_output = false;
      }
  | Rc_app_server_exited err ->
      {
        abort_app_server = false;
        abort_stop_signal_task = true;
        propagate_error = Some err;
        print_ready_output = false;
      }

(* Even after Ready, a stop signal that landed first wins; a
   ready-output print failure also aborts before propagating. *)
let rc_foreground_after_ready ~stop_signalled ~print_error =
  if stop_signalled then `Abort_and_return_ok
  else
    match print_error with
    | Some err -> `Abort_and_propagate err
    | None -> `Wait_for_app_server_or_stop

let rc_foreground_exited_before_ready_message =
  "foreground app-server exited before remote control became ready"

let rc_foreground_task_failed_before_ready_message =
  "foreground app-server task failed before remote control became ready"

let rc_foreground_join_error_context = "foreground app-server task failed to join"

let rc_foreground_exited_error_context =
  "foreground app-server exited with an error"

let rc_ctrl_c_listen_error_message err =
  Printf.sprintf "failed to listen for Ctrl-C: %s" err

(* Start output JSON (RemoteControlStartJsonOutput, camelCase;
   daemon omitted in foreground mode). *)
type rc_connection_status =
  | Rc_connected
  | Rc_connecting
  | Rc_errored
  | Rc_disabled

let rc_connection_status_wire = function
  | Rc_connected -> "connected"
  | Rc_connecting -> "connecting"
  | Rc_errored -> "errored"
  | Rc_disabled -> "disabled"

type rc_ready_status = {
  status : rc_connection_status;
  server_name : string;
  environment_id : string option;
  timed_out : bool;
}

let rc_start_json ~mode ~daemon_json summary =
  JObj
    ([
       ("mode", JStr mode);
       ("status", JStr (rc_connection_status_wire summary.status));
       ("serverName", JStr summary.server_name);
       ("environmentId", opt_json summary.environment_id);
       ("timedOut", JBool summary.timed_out);
     ]
    @ match daemon_json with None -> [] | Some d -> [ ("daemon", d) ])

let rc_start_json_foreground summary =
  rc_start_json ~mode:"foreground" ~daemon_json:None summary

let rc_start_json_daemon ~daemon_json summary =
  rc_start_json ~mode:"daemon" ~daemon_json:(Some daemon_json) summary

(* Daemon lifecycle object nested in daemon-mode start JSON
   (app-server-daemon LifecycleOutput Serialize): declaration
   order, backend/pid/cliVersion/appServerVersion skipped
   when None, managedCodexVersion always present (null
   allowed). *)
type rc_daemon_lifecycle = {
  daemon_status : string;
  daemon_backend : string option;
  daemon_pid : int option;
  daemon_managed_codex_path : string;
  daemon_managed_codex_version : string option;
  daemon_socket_path : string;
  daemon_cli_version : string option;
  daemon_app_server_version : string option;
}

let rc_daemon_lifecycle_json d =
  JObj
    ([ ("status", JStr d.daemon_status) ]
    @ (match d.daemon_backend with
       | Some backend -> [ ("backend", JStr backend) ]
       | None -> [])
    @ (match d.daemon_pid with
       | Some pid -> [ ("pid", JInt pid) ]
       | None -> [])
    @ [
        ("managedCodexPath", JStr d.daemon_managed_codex_path);
        ("managedCodexVersion", opt_json d.daemon_managed_codex_version);
        ("socketPath", JStr d.daemon_socket_path);
      ]
    @ (match d.daemon_cli_version with
       | Some v -> [ ("cliVersion", JStr v) ]
       | None -> [])
    @
    match d.daemon_app_server_version with
    | Some v -> [ ("appServerVersion", JStr v) ]
    | None -> [])

(* ensure_remote_control_startable gates both human and JSON
   start output (foreground JSON checks after the mode branch;
   daemon output checks before either rendering). *)
let rc_ensure_startable summary =
  match summary.status with
  | Rc_connected | Rc_connecting -> Ok ()
  | Rc_errored ->
      Error
        (Printf.sprintf
           "Remote control is enabled on %s but the connection is errored."
           summary.server_name)
  | Rc_disabled ->
      Error
        (Printf.sprintf "Remote control is disabled on %s."
           summary.server_name)

let rc_start_human_lines ~mode summary =
  match rc_ensure_startable summary with
  | Error _ as e -> e
  | Ok () ->
      let message =
        match summary.status with
        | Rc_connected ->
            Printf.sprintf "This machine is available for remote control as %s."
              summary.server_name
        | Rc_connecting ->
            Printf.sprintf
              "Remote control is enabled on %s and still connecting."
              summary.server_name
        | Rc_errored | Rc_disabled ->
            (* unreachable: rejected by ensure_startable *)
            ""
      in
      Ok
        (message
        :: (if mode = `Foreground then [ "Press Ctrl-C to stop." ] else []))

(* Daemon identity lines appended in daemon human mode. *)
let rc_daemon_human_lines ~managed_codex_path ~managed_codex_version =
  [
    "Daemon used app-server:";
    Printf.sprintf "  path: %s" managed_codex_path;
    Printf.sprintf "  version: %s"
      (Option.value managed_codex_version ~default:"unknown");
  ]

(* Stop output: JSON is the lifecycle output verbatim; human
   wording per lifecycle status (Debug spelling for the rest). *)
type rc_lifecycle_status =
  | Lifecycle_started
  | Lifecycle_restarted
  | Lifecycle_already_running
  | Lifecycle_running
  | Lifecycle_stopped
  | Lifecycle_not_running

let rc_lifecycle_status_debug = function
  | Lifecycle_started -> "Started"
  | Lifecycle_restarted -> "Restarted"
  | Lifecycle_already_running -> "AlreadyRunning"
  | Lifecycle_running -> "Running"
  | Lifecycle_stopped -> "Stopped"
  | Lifecycle_not_running -> "NotRunning"

let rc_stop_human_message = function
  | Lifecycle_stopped -> "Remote control stopped."
  | Lifecycle_not_running -> "Remote control is not running."
  | status ->
      Printf.sprintf "Remote control stop completed with status %s."
        (rc_lifecycle_status_debug status)

(* Pairing output: JSON preserves all artifacts; human requires
   the manual code. *)
type rc_pairing_response = {
  pairing_code : string;
  manual_pairing_code : string option;
  environment_id : string;
  expires_at : int;
}

let rc_pairing_json r =
  JObj
    [
      ("pairingCode", JStr r.pairing_code);
      ("manualPairingCode", opt_json r.manual_pairing_code);
      ("environmentId", JStr r.environment_id);
      ("expiresAt", JInt r.expires_at);
    ]

let rc_pairing_human r =
  match r.manual_pairing_code with
  | Some code -> Ok (Printf.sprintf "Pairing code: %s" code)
  | None ->
      Error
        "remote-control pairing response did not include a manual pairing \
         code"

(* ============================================================ *)
(* Plugin catalog / marketplace command semantics               *)
(* (cli/src/plugin_cmd.rs, cli/src/marketplace_cmd.rs)          *)
(* Fetch/install backends are classified inputs; no network.    *)
(* ============================================================ *)

let remote_global_marketplace_name = "openai-curated-remote"

(* plugin_command_context_from_config: the remote catalog manager
   is used only when plugins are enabled, auth uses the Codex
   backend, and the marketplace is unqualified or the remote
   global one.  CLI auth loads with the api-key env enabled. *)
let plugin_uses_remote_catalog ~plugins_enabled ~auth_uses_codex_backend
    ~marketplace_name =
  plugins_enabled && auth_uses_codex_backend
  && (marketplace_name = None
      || marketplace_name = Some remote_global_marketplace_name)

let plugin_cli_auth_enable_api_key_env = true
let plugin_config_load_error_context = "failed to load configuration"

type remote_marketplace_source =
  | Remote_source_global
  | Remote_source_global_inventory of { include_directory : bool }

type remote_catalog_cache_mode = Cache_prefer_fresh | Cache_force_refetch

(* fetch_remote_marketplaces gate order.  A named non-global
   marketplace never fetches; disabled plugins / non-backend auth
   are errors only when a marketplace was explicitly named, and
   silent empty listings otherwise. *)
type fetch_remote_plan =
  | Fetch_skip_empty
  | Fetch_error of string
  | Fetch_global_catalog (* remote_plugin_enabled *)
  | Fetch_curated_collection

let fetch_remote_plan ~marketplace_name ~plugins_enabled
    ~auth_uses_codex_backend ~remote_plugin_enabled =
  if
    match marketplace_name with
    | Some name -> name <> remote_global_marketplace_name
    | None -> false
  then Fetch_skip_empty
  else if not plugins_enabled then
    if marketplace_name = None then Fetch_skip_empty
    else Fetch_error "remote plugins are not enabled"
  else if not auth_uses_codex_backend then
    if marketplace_name = None then Fetch_skip_empty
    else
      Fetch_error "chatgpt authentication required for remote plugin catalog"
  else if remote_plugin_enabled then Fetch_global_catalog
  else Fetch_curated_collection

(* Fetch failure handling: unqualified lists warn and continue
   with an empty listing; qualified lists propagate with context.
   A successful global catalog replaces the local curated catalog
   even when empty (uses_global_catalog). *)
type fetch_remote_outcome =
  | Fetch_ok of { uses_global_catalog : bool; catalog_cache_used : bool }
  | Fetch_failed of string

type fetch_remote_resolution =
  | Fetch_listing of { uses_global_catalog : bool; catalog_cache_used : bool }
  | Fetch_warning_empty of string
  | Fetch_propagate of string

let fetch_remote_resolution ~marketplace_name = function
  | Fetch_ok ok ->
      Fetch_listing
        {
          uses_global_catalog = ok.uses_global_catalog;
          catalog_cache_used = ok.catalog_cache_used;
        }
  | Fetch_failed err ->
      if marketplace_name = None then
        Fetch_warning_empty
          (Printf.sprintf
             "Warning: failed to list remote marketplace plugins: %s" err)
      else
        Fetch_propagate
          (Printf.sprintf "failed to list remote marketplace plugins: %s" err)

(* run_plugin_add remote arm: a fresh-cache listing that lacks
   the plugin is refetched once with ForceRefetch (a newly
   published plugin may be missing from the cache). *)
let plugin_add_needs_refetch ~catalog_cache_used ~plugin_names ~plugin_name =
  catalog_cache_used && not (List.mem plugin_name plugin_names)

type plugin_add_plan =
  | Plugin_add_remote
  | Plugin_add_local

let plugin_add_plan ~marketplace_name =
  if marketplace_name = remote_global_marketplace_name then Plugin_add_remote
  else Plugin_add_local

(* resolve_remote_plugin: exactly one name match. *)
let resolve_remote_plugin ~plugin_name ~marketplace_name ~plugin_key
    matches =
  match matches with
  | [ plugin ] -> Ok plugin
  | [] ->
      Error
        (Printf.sprintf "plugin `%s` was not found in remote marketplace `%s`"
           plugin_name marketplace_name)
  | _ ->
      Error
        (Printf.sprintf "plugin `%s` matched multiple remote plugins"
           plugin_key)

(* find_marketplace_for_plugin: exactly one marketplace root of
   that name containing the plugin. *)
let find_marketplace_for_plugin ~plugin_name ~marketplace_name matches =
  match matches with
  | [] ->
      Error
        (Printf.sprintf "plugin `%s` was not found in marketplace `%s`"
           plugin_name marketplace_name)
  | [ marketplace ] -> Ok marketplace
  | _ ->
      Error
        (Printf.sprintf
           "plugin `%s` in marketplace `%s` matched multiple marketplace \
            roots"
           plugin_name marketplace_name)

let plugin_list_marketplaces_error_context = "failed to list marketplace plugins"

(* run_plugin_list source selection: JSON lists use the global
   inventory (directory included when --available or when local
   curated installs need the fallback); human lists use Global.
   Curated fallback need = unqualified list with any configured
   plugin from an OpenAI curated marketplace. *)
let plugin_list_needs_curated_fallback ~marketplace_name
    ~configured_marketplace_names ~is_openai_curated =
  marketplace_name = None
  && List.exists is_openai_curated configured_marketplace_names

let plugin_list_source ~json ~available ~needs_curated_fallback =
  if json then
    Remote_source_global_inventory
      { include_directory = available || needs_curated_fallback }
  else Remote_source_global

(* Local listing includes the OpenAI curated catalog only when
   the remote listing did not supply the global catalog. *)
let plugin_list_include_openai_curated ~uses_global_catalog =
  not uses_global_catalog

(* run_plugin_remove remote arm gates. *)
let plugin_remove_remote_gate ~plugins_enabled =
  if plugins_enabled then Ok () else Error "remote plugins are not enabled"

(* A cache-removal error after remote uninstall propagates. *)
let plugin_remove_remote_outcome ~cache_removal_error =
  match cache_removal_error with
  | Some err -> Error err
  | None -> Ok ()

(* Policy labels (install/auth), shared by local and remote
   entries. *)
type plugin_install_policy =
  | Policy_not_available
  | Policy_available
  | Policy_installed_by_default

let plugin_install_policy_label = function
  | Policy_not_available -> "NOT_AVAILABLE"
  | Policy_available -> "AVAILABLE"
  | Policy_installed_by_default -> "INSTALLED_BY_DEFAULT"

type plugin_auth_policy = Auth_on_install | Auth_on_use

let plugin_auth_policy_label = function
  | Auth_on_install -> "ON_INSTALL"
  | Auth_on_use -> "ON_USE"

(* JsonPluginSource (serde tag "source", kebab-case). *)
type plugin_source =
  | Source_remote of string (* id *)
  | Source_local of string (* path *)
  | Source_git of {
      url : string;
      ref_name : string option;
      sha : string option;
    }
  | Source_git_subdir of {
      url : string;
      path : string;
      ref_name : string option;
      sha : string option;
    }
  | Source_npm of {
      package : string;
      version : string option;
      registry : string option;
    }

(* MarketplacePluginSource::Git with a path becomes git-subdir. *)
let plugin_source_of_marketplace_git ~url ~path ~ref_name ~sha =
  match path with
  | Some path -> Source_git_subdir { url; path; ref_name; sha }
  | None -> Source_git { url; ref_name; sha }

let plugin_source_json = function
  | Source_remote id -> JObj [ ("source", JStr "remote"); ("id", JStr id) ]
  | Source_local path ->
      JObj [ ("source", JStr "local"); ("path", JStr path) ]
  | Source_git { url; ref_name; sha } ->
      JObj
        ([
           ("source", JStr "git");
           ("url", JStr url);
         ]
        @ (match ref_name with None -> [] | Some r -> [ ("ref", JStr r) ])
        @ match sha with None -> [] | Some s -> [ ("sha", JStr s) ])
  | Source_git_subdir { url; path; ref_name; sha } ->
      JObj
        ([
           ("source", JStr "git-subdir");
           ("url", JStr url);
           ("path", JStr path);
         ]
        @ (match ref_name with None -> [] | Some r -> [ ("ref", JStr r) ])
        @ match sha with None -> [] | Some s -> [ ("sha", JStr s) ])
  | Source_npm { package; version; registry } ->
      JObj
        ([
           ("source", JStr "npm");
           ("package", JStr package);
         ]
        @ (match version with
           | None -> []
           | Some v -> [ ("version", JStr v) ])
        @ match registry with
          | None -> []
          | Some r -> [ ("registry", JStr r) ])

(* Human SOURCE column rendering per source kind. *)
let plugin_source_display = function
  | Source_remote id -> id
  | Source_local path -> path
  | Source_git { url; ref_name; sha } ->
      String.concat ", "
        ([ url ]
        @ (match ref_name with
           | None -> []
           | Some r -> [ Printf.sprintf "ref `%s`" r ])
        @ match sha with None -> [] | Some s -> [ Printf.sprintf "sha `%s`" s ])
  | Source_git_subdir { url; path; ref_name; sha } ->
      String.concat ", "
        ([ url; Printf.sprintf "path `%s`" path ]
        @ (match ref_name with
           | None -> []
           | Some r -> [ Printf.sprintf "ref `%s`" r ])
        @ match sha with None -> [] | Some s -> [ Printf.sprintf "sha `%s`" s ])
  | Source_npm { package; version; registry } ->
      String.concat ", "
        ([ package ]
        @ (match version with
           | None -> []
           | Some v -> [ Printf.sprintf "version `%s`" v ])
        @ match registry with
          | None -> []
          | Some r -> [ Printf.sprintf "registry `%s`" r ])

type plugin_list_entry = {
  plugin_id : string;
  name : string;
  marketplace_name : string;
  version : string option;
  display_version : string option; (* human table only, not serialized *)
  installed : bool;
  enabled : bool;
  source : plugin_source;
  marketplace_source : (string * string) option; (* source_type, source *)
  install_policy : plugin_install_policy;
  auth_policy : plugin_auth_policy;
}

(* from_configured_plugin: version falls back installed -> local;
   display version is the installed one. *)
let plugin_entry_version ~installed_version ~local_version =
  match installed_version with
  | Some _ as v -> v
  | None -> local_version

(* from_remote: version falls back local -> remote; enabled is
   additionally gated by the plugin policy. *)
let plugin_entry_remote_version ~local_version ~version =
  match local_version with Some _ as v -> v | None -> version

let plugin_entry_remote_enabled ~enabled ~policy_allows =
  enabled && policy_allows

let plugin_entry_json e =
  JObj
    ([
       ("pluginId", JStr e.plugin_id);
       ("name", JStr e.name);
       ("marketplaceName", JStr e.marketplace_name);
       ("version", opt_json e.version);
       ("installed", JBool e.installed);
       ("enabled", JBool e.enabled);
       ("source", plugin_source_json e.source);
     ]
    @ (match e.marketplace_source with
       | None -> []
       | Some (source_type, source) ->
           [
             ( "marketplaceSource",
               JObj
                 [
                   ("sourceType", JStr source_type); ("source", JStr source);
                 ] );
           ])
    @ [
        ("installPolicy", JStr (plugin_install_policy_label e.install_policy));
        ("authPolicy", JStr (plugin_auth_policy_label e.auth_policy));
      ])

type plugin_list_marketplace = {
  marketplace_name : string;
  path : string option; (* None = remote catalog *)
  plugins : plugin_list_entry list;
}

(* JsonPluginListOutput::from_marketplaces *)
let plugin_list_json ~include_available marketplaces =
  let installed = ref [] and available = ref [] in
  List.iter
    (fun m ->
      List.iter
        (fun e ->
          if e.installed then installed := e :: !installed
          else if include_available then available := e :: !available)
        m.plugins)
    marketplaces;
  JObj
    [
      ("installed", JArr (List.map plugin_entry_json (List.rev !installed)));
      ("available", JArr (List.map plugin_entry_json (List.rev !available)));
    ]

(* render_plugin_list human table. *)
let plugin_list_state e =
  if e.installed && e.enabled then "installed, enabled"
  else if e.installed then "installed, disabled"
  else "not installed"

let render_plugin_list_human ~marketplace_name marketplaces =
  match marketplaces with
  | [] ->
      [
        (match marketplace_name with
        | Some name ->
            Printf.sprintf "No plugins found in marketplace `%s`." name
        | None -> "No marketplace plugins found.");
      ]
  | _ ->
      let render_marketplace index m =
        let rows =
          List.map
            (fun e ->
              ( e.plugin_id,
                plugin_list_state e,
                Option.value e.display_version ~default:"",
                plugin_source_display e.source ))
            m.plugins
        in
        let width header idx =
          List.fold_left
            (fun acc row -> max acc (String.length (idx row)))
            (String.length header) rows
        in
        let plugin_width = width "PLUGIN" (fun (a, _, _, _) -> a) in
        let status_width = width "STATUS" (fun (_, b, _, _) -> b) in
        let version_width = width "VERSION" (fun (_, _, c, _) -> c) in
        (if index > 0 then [ "" ] else [])
        @ [
            Printf.sprintf "Marketplace `%s`" m.marketplace_name;
            (match m.path with Some p -> p | None -> "Remote catalog");
            "";
            Printf.sprintf "%s  %s  %s  SOURCE"
              (pad_right plugin_width "PLUGIN")
              (pad_right status_width "STATUS")
              (pad_right version_width "VERSION");
          ]
        @ List.map
            (fun (plugin, status, version, path) ->
              Printf.sprintf "%s  %s  %s  %s" (pad_right plugin_width plugin)
                (pad_right status_width status)
                (pad_right version_width version) path)
            rows
      in
      List.concat (List.mapi render_marketplace marketplaces)

(* write_plugin_list: BrokenPipe (e.g. piping into head) is
   success. *)
let plugin_list_write_outcome = function
  | Ok () -> Ok ()
  | Error `Broken_pipe -> Ok ()
  | Error (`Other message) -> Error message

(* plugin_cmd.rs write_plugin_list / render_plugin_list over a
   writer seam: render (pretty JSON + newline, or human lines
   each writeln!) then flush; a BrokenPipe io error from either
   stage is success, any other io error propagates with its
   kind and message. *)
type plugin_list_io_error = { io_kind : string; io_message : string }

type plugin_list_writer = {
  write : string -> (unit, plugin_list_io_error) result;
  flush : unit -> (unit, plugin_list_io_error) result;
}

let write_plugin_list ~writer ~marketplaces ~marketplace_name ~json
    ~available =
  let write_line line = writer.write (line ^ "\n") in
  let rec write_lines = function
    | [] -> Ok ()
    | line :: rest -> (
        match write_line line with
        | Ok () -> write_lines rest
        | Error e -> Error e)
  in
  let rendered =
    if json then
      write_line
        (json_to_string_pretty
           (plugin_list_json ~include_available:available marketplaces))
    else write_lines (render_plugin_list_human ~marketplace_name marketplaces)
  in
  let result =
    match rendered with Ok () -> writer.flush () | Error e -> Error e
  in
  match result with
  | Ok () -> Ok ()
  | Error e when e.io_kind = "BrokenPipe" -> Ok ()
  | Error e -> Error e

(* Plugin add/remove JSON outputs (pretty-printed). *)
let plugin_add_json ~plugin_id ~name ~marketplace_name ~version
    ~installed_path ~auth_policy =
  JObj
    [
      ("pluginId", JStr plugin_id);
      ("name", JStr name);
      ("marketplaceName", JStr marketplace_name);
      ("version", JStr version);
      ("installedPath", JStr installed_path);
      ("authPolicy", JStr (plugin_auth_policy_label auth_policy));
    ]

let plugin_add_human_lines ~name ~marketplace_name ~installed_path =
  [
    Printf.sprintf "Added plugin `%s` from marketplace `%s`." name
      marketplace_name;
    Printf.sprintf "Installed plugin root: %s" installed_path;
  ]

let plugin_remove_json ~plugin_id ~name ~marketplace_name =
  JObj
    [
      ("pluginId", JStr plugin_id);
      ("name", JStr name);
      ("marketplaceName", JStr marketplace_name);
    ]

let plugin_remove_human_line ~name ~marketplace_name =
  Printf.sprintf "Removed plugin `%s` from marketplace `%s`." name
    marketplace_name

(* configured_marketplace_sources: only allowed marketplaces with
   string source_type + source survive. *)
let configured_marketplace_source_entry ~allowed ~source_type ~source =
  if not allowed then None
  else
    match (source_type, source) with
    | Some source_type, Some source -> Some (source_type, source)
    | _ -> None

(* configured_marketplace_snapshot_issues classification per
   configured entry, in upstream order. *)
type marketplace_config_entry =
  | Entry_not_table
  | Entry_invalid_name of string (* validate_plugin_segment message *)
  | Entry_local_missing_source
  | Entry_no_root (* resolve_configured_marketplace_root = None: skip *)
  | Entry_manifest of string (* manifest path *)
  | Entry_no_manifest of { root : string; implicit_system : bool }

type snapshot_issue = {
  issue_marketplace_name : string;
  issue_path : string;
  issue_message : string;
}

let snapshot_issue_of_entry ~marketplace_name = function
  | Entry_not_table ->
      Some
        {
          issue_marketplace_name = marketplace_name;
          issue_path = "<invalid config>";
          issue_message = "configured marketplace entry must be a table";
        }
  | Entry_invalid_name message ->
      Some
        {
          issue_marketplace_name = marketplace_name;
          issue_path = "<invalid config>";
          issue_message = message;
        }
  | Entry_local_missing_source ->
      Some
        {
          issue_marketplace_name = marketplace_name;
          issue_path = "<invalid source>";
          issue_message =
            "configured local marketplace source is missing or empty";
        }
  | Entry_no_root | Entry_manifest _ -> None
  | Entry_no_manifest { root; implicit_system } ->
      if implicit_system then None
      else
        Some
          {
            issue_marketplace_name = marketplace_name;
            issue_path = root;
            issue_message =
              "marketplace root does not contain a supported manifest";
          }

(* Load errors attach only to configured manifest paths. *)
let snapshot_issues_of_load_errors ~manifest_paths ~load_errors =
  List.filter_map
    (fun (path, message) ->
      match
        List.find_opt (fun (_, manifest_path) -> manifest_path = path)
          manifest_paths
      with
      | Some (configured_name, _) ->
          Some
            {
              issue_marketplace_name = configured_name;
              issue_path = path;
              issue_message = message;
            }
      | None -> None)
    load_errors

let snapshot_issue_lines issues =
  String.concat "\n"
    (List.map
       (fun i ->
         Printf.sprintf "- `%s` at %s: %s" i.issue_marketplace_name
           i.issue_path i.issue_message)
       issues)

(* ensure_configured_marketplace_snapshots_loaded *)
let ensure_marketplace_snapshots_loaded issues =
  match issues with
  | [] -> Ok ()
  | _ ->
      Error
        (Printf.sprintf "failed to load configured marketplace snapshot(s):\n%s"
           (snapshot_issue_lines issues))

(* is_implicit_system_marketplace_root *)
let path_ends_with_components path suffix =
  let components =
    List.filter (fun c -> c <> "") (String.split_on_char '/' path)
  in
  let rec drop n xs =
    if n <= 0 then xs else match xs with [] -> [] | _ :: tl -> drop (n - 1) tl
  in
  let suffix =
    List.map
      (fun c -> c)
      suffix
  in
  drop (List.length components - List.length suffix) components = suffix

let openai_bundled_marketplace_name = "openai-bundled"
let openai_bundled_alpha_marketplace_name = "openai-bundled-alpha"
let openai_primary_runtime_marketplace_name = "openai-primary-runtime"

let is_implicit_system_marketplace_root ~marketplace_name ~root =
  ((marketplace_name = openai_bundled_marketplace_name
    || marketplace_name = openai_bundled_alpha_marketplace_name)
   && path_ends_with_components root
        [ ".tmp"; "bundled-marketplaces"; marketplace_name ])
  || (marketplace_name = openai_primary_runtime_marketplace_name
      && path_ends_with_components root
           [
             "codex-runtimes";
             "codex-primary-runtime";
             "plugins";
             marketplace_name;
           ])

(* ---- marketplace_cmd.rs ---- *)

(* MarketplaceCli::run builds config once (cloud config builder)
   before dispatching add/list/upgrade/remove. *)
type marketplace_subcommand =
  | Marketplace_add
  | Marketplace_list
  | Marketplace_upgrade
  | Marketplace_remove

let marketplace_add_human_lines ~name ~source_display ~already_added
    ~installed_root =
  [
    (if already_added then
       Printf.sprintf "Marketplace `%s` is already added from %s." name
         source_display
     else
       Printf.sprintf "Added marketplace `%s` from %s." name source_display);
    Printf.sprintf "Installed marketplace root: %s" installed_root;
  ]

let marketplace_add_json ~name ~installed_root ~already_added =
  JObj
    [
      ("marketplaceName", JStr name);
      ("installedRoot", JStr installed_root);
      ("alreadyAdded", JBool already_added);
    ]

(* run_list: snapshot issues plus any remaining load errors
   (deduped by path, named by their path) fail the list. *)
let marketplace_list_issues ~snapshot_issues ~load_errors =
  let seen = ref (List.map (fun i -> i.issue_path) snapshot_issues) in
  let extra =
    List.filter_map
      (fun (path, message) ->
        if List.mem path !seen then None
        else (
          seen := path :: !seen;
          Some
            {
              issue_marketplace_name = path;
              issue_path = path;
              issue_message = message;
            }))
      load_errors
  in
  snapshot_issues @ extra

let marketplace_list_failure issues =
  match issues with
  | [] -> Ok ()
  | _ ->
      Error
        (Printf.sprintf "failed to load marketplace(s):\n%s"
           (snapshot_issue_lines issues))

let marketplace_list_error_context = "failed to list plugin marketplaces"
let marketplace_list_empty_line = "No plugin marketplaces in scope."

(* Human/JSON list rows dedupe by marketplace root, skipping
   marketplaces whose root cannot be derived. *)
let marketplace_list_rows entries =
  let seen = ref [] in
  List.filter_map
    (fun (name, root_opt) ->
      match root_opt with
      | None -> None
      | Some root ->
          if List.mem root !seen then None
          else (
            seen := root :: !seen;
            Some (name, root)))
    entries

let render_marketplace_list_human rows =
  match rows with
  | [] -> [ marketplace_list_empty_line ]
  | _ ->
      let width =
        List.fold_left
          (fun acc (name, _) -> max acc (String.length name))
          (String.length "MARKETPLACE") rows
      in
      Printf.sprintf "%s  ROOT" (pad_right width "MARKETPLACE")
      :: List.map
           (fun (name, root) ->
             Printf.sprintf "%s  %s" (pad_right width name) root)
           rows

let marketplace_list_json ~sources rows =
  JObj
    [
      ( "marketplaces",
        JArr
          (List.map
             (fun (name, root) ->
               JObj
                 ([
                    ("name", JStr name);
                    ("root", JStr root);
                  ]
                 @
                 match List.assoc_opt root sources with
                 | None -> []
                 | Some (source_type, source) ->
                     [
                       ( "marketplaceSource",
                         JObj
                           [
                             ("sourceType", JStr source_type);
                             ("source", JStr source);
                           ] );
                     ]))
             rows) );
    ]

(* run_upgrade runs the upgrade on a blocking thread with a
   config-layer reload closure; outcome rendering itself lives in
   codex_cli_subcommand_logic. *)
let marketplace_upgrade_steps =
  [
    "plugins_manager_for_config";
    "spawn_blocking(upgrade_configured_marketplaces_for_config)";
    "print_upgrade_outcome[_json]";
  ]

let marketplace_remove_human_lines ~name ~removed_installed_root =
  Printf.sprintf "Removed marketplace `%s`." name
  ::
  (match removed_installed_root with
  | Some root -> [ Printf.sprintf "Removed installed marketplace root: %s" root ]
  | None -> [])

let marketplace_remove_json ~name ~installed_root =
  JObj
    [
      ("marketplaceName", JStr name);
      ("installedRoot", opt_json installed_root);
    ]
