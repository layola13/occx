(* Subcommand logic surface: wording, output formatting, pure
   validation for the cli/src modules.

   Upstream: codex-rs/cli/src/login.rs, mcp_cmd.rs, mcp_login.rs,
   plugin_cmd.rs, marketplace_cmd.rs, remote_control_cmd.rs,
   git_credential.rs, queue_cmd.rs, migrate_rollouts.rs,
   migrate_nfs_db.rs, daemon_install.rs, daemon_telemetry.rs,
   state_db_recovery.rs, wsl_paths.rs, exit_status.rs,
   sandbox_setup.rs, sandbox_uninstall.rs, shared_sandbox_launcher.rs,
   debug_sandbox.rs, app_cmd.rs, app_server_proxy.rs, cloud_config.rs,
   config_override_args.rs, lib.rs (LinuxSandboxCommand surface is in
   codex_cli_spec).

   Reuse note (ococ): ococ lib/auth_login.ml / completions carry
   opencode auth semantics; per lion's criterion not reused.  WSL path
   conversion and exit-status mapping have no ococ counterpart.

   STUB: the effectful bodies (OAuth flows, config edits, daemon
   lifecycle, marketplace fetch/install, sandbox provisioning) —
   integration wiring against config/provider/appserver tracks.
   Wording/validation/formatting transcribed here. *)

(* ---- exit_status.rs ---- *)

let exit_code_of_status ~code ~signal =
  match code with
  | Some c -> c
  | None -> ( match signal with Some s -> 128 + s | None -> 1)

(* ---- wsl_paths.rs ---- *)

let win_path_to_wsl path =
  let n = String.length path in
  if
    n < 3 || path.[1] <> ':'
    || not (path.[2] = '\\' || path.[2] = '/')
    || not
         ((path.[0] >= 'a' && path.[0] <= 'z')
         || (path.[0] >= 'A' && path.[0] <= 'Z'))
  then None
  else
    let drive = Char.lowercase_ascii path.[0] in
    let tail =
      String.map
        (fun c -> if c = '\\' then '/' else c)
        (String.sub path 3 (n - 3))
    in
    if tail = "" then Some (Printf.sprintf "/mnt/%c" drive)
    else Some (Printf.sprintf "/mnt/%c/%s" drive tail)

let normalize_for_wsl ~is_wsl path =
  if not is_wsl then path
  else match win_path_to_wsl path with Some p -> p | None -> path

(* ---- login.rs ---- *)

let chatgpt_login_disabled_message =
  "ChatGPT login is disabled. Use API key login instead."

let api_key_login_disabled_message =
  "API key login is disabled. Use ChatGPT login instead."

let access_token_login_disabled_message =
  "Access token login is disabled. Use API key login instead."

let login_success_message = "Successfully logged in"

let api_key_authentication_notice =
  "Authentication is checked when you send a request."

let default_login_log_filter =
  "codex_cli=info,codex_core=info,codex_login=info,codex_otel::auth_storage=warn"

let login_server_start_message ~port ~auth_url =
  Printf.sprintf
    "Starting local login server on http://localhost:%d.\n\
     If your browser did not open, navigate to this URL to authenticate:\n\n\
     %s\n\n\
     On a remote or headless machine? Use `codex login --device-auth` instead."
    port auth_url

let api_key_saved_message =
  "API key saved. " ^ api_key_authentication_notice

let device_code_fallback_message =
  "Device code login is not enabled; falling back to browser login."

(* login status lines (run_login_status). *)
let login_status_line = function
  | `Chatgpt -> "Logged in using ChatGPT"
  | `Access_token -> "Logged in using access token"
  | `Personal_access_token -> "Logged in using personal access token"
  | `Bedrock_api_key -> "Logged in using Amazon Bedrock API key"
  | `Bedrock_aws_keys -> "Logged in using Amazon Bedrock AWS access keys"
  | `Not_logged_in -> "Not logged in"

let logout_success_message = "Successfully logged out"
let error_logging_in e = "Error logging in: " ^ e

let error_logging_in_access_token e =
  "Error logging in with access token: " ^ e

let error_logging_in_device_code e =
  "Error logging in with device code: " ^ e

let error_checking_login_status e = "Error checking login status: " ^ e
let error_logging_out e = "Error logging out: " ^ e

(* ---- git_credential.rs ---- *)

type git_credential_operation = Get | Store | Erase | Capability

let git_credential_capability_output = "version 0\ncapability authtype"
let git_credential_quit_output = "quit=true\n"
let git_credential_max_request_bytes = 16 * 1024

let git_credential_output token =
  Printf.sprintf
    "capability[]=authtype\nauthtype=Bearer\ncredential=%s\nephemeral=1\n"
    token

let git_credential_request_too_large = "Git credential request is too large"

let git_credential_requires_file_login =
  "Codex Git authentication requires a file-backed ChatGPT login for this \
   origin"

let git_credential_unavailable = "Codex authentication is unavailable"

let git_credential_config_unavailable =
  "Codex authentication configuration is unavailable"

let git_credential_policy_denied =
  "Codex workspace policy does not permit this Git login"

let git_credential_changed =
  "Codex login changed or expired while checking Git access"

(* Request validation before any credential lookup: capability[]
   authtype + https + chatgpt(.staging).com host + sites/git path
   without control/backslash/?/# or dot segments. *)
let git_credential_request_eligible fields =
  let field name = List.assoc_opt name fields in
  List.mem ("capability[]", "authtype") fields
  && field "protocol" = Some "https"
  &&
  match (field "host", field "path") with
  | Some host, Some path ->
      (host = "chatgpt.com" || host = "chatgpt-staging.com")
      &&
      let prefix = "backend-api/codex/sites/git/" in
      String.length path >= String.length prefix
      && String.sub path 0 (String.length prefix) = prefix
      && (not
            (String.exists
               (fun c -> Char.code c < 0x20 || c = '\\' || c = '?' || c = '#')
               path))
      && not
           (List.exists
              (fun part -> part = "." || part = "..")
              (String.split_on_char '/' path))
  | _ -> false

let parse_git_credential_request input =
  String.split_on_char '\n' input
  |> List.filter_map (fun line ->
         let line =
           if line <> "" && line.[String.length line - 1] = '\r' then
             String.sub line 0 (String.length line - 1)
           else line
         in
         match String.index_opt line '=' with
         | Some i ->
             Some
               ( String.sub line 0 i,
                 String.sub line (i + 1) (String.length line - i - 1) )
         | None -> None)

(* ---- mcp_cmd.rs output ---- *)

let mcp_added_message name =
  Printf.sprintf "Added global MCP server '%s'." name

let mcp_removed_message name =
  Printf.sprintf "Removed global MCP server '%s'." name

let mcp_not_found_message name =
  Printf.sprintf "No MCP server named '%s' found." name

let mcp_login_success_message name =
  Printf.sprintf "Successfully logged in to MCP server '%s'." name

let mcp_logout_removed_message name =
  Printf.sprintf "Removed OAuth credentials for '%s'." name

let mcp_logout_none_message name =
  Printf.sprintf "No OAuth credentials stored for '%s'." name

let mcp_list_empty_message =
  "No MCP servers configured yet. Try `codex mcp add my-tool -- my-command`."

let mcp_detected_oauth_message =
  "Detected OAuth support. Starting OAuth flow…"

let mcp_oauth_callback_message url = "OAuth callback URL: " ^ url

(* parse_env_pair (mcp add --env KEY=VALUE). *)
let parse_env_pair s =
  match String.index_opt s '=' with
  | Some i ->
      let key = String.trim (String.sub s 0 i) in
      if key = "" then Error "environment entries must be in KEY=VALUE form"
      else
        Ok (key, String.sub s (i + 1) (String.length s - i - 1))
  | None -> Error "environment entries must be in KEY=VALUE form"

(* ---- plugin_cmd.rs / marketplace_cmd.rs ---- *)

let openai_bundled_alpha_marketplace_name = "openai-bundled-alpha"
let openai_primary_runtime_marketplace_name = "openai-primary-runtime"

(* parse_plugin_selection: PLUGIN@MARKETPLACE or PLUGIN + --marketplace. *)
let parse_plugin_selection selector marketplace_name =
  match String.rindex_opt selector '@' with
  | Some i when i > 0 && i < String.length selector - 1 ->
      let plugin = String.sub selector 0 i in
      let marketplace =
        String.sub selector (i + 1) (String.length selector - i - 1)
      in
      (match marketplace_name with
      | Some m when m <> marketplace ->
          Error
            (Printf.sprintf
               "plugin id `%s` belongs to marketplace `%s`, but --marketplace \
                specified `%s`"
               selector marketplace m)
      | _ -> Ok (plugin, marketplace))
  | _ -> (
      match marketplace_name with
      | Some m -> Ok (selector, m)
      | None ->
          Error
            "plugin requires --marketplace unless passed as \
             <plugin>@<marketplace>")

let plugin_added_message ~name ~marketplace_name ~installed_path =
  Printf.sprintf "Added plugin `%s` from marketplace `%s`.\nInstalled plugin \
                  root: %s"
    name marketplace_name installed_path

let marketplace_added_message ~name ~source ~already_added ~installed_root =
  (if already_added then
     Printf.sprintf "Marketplace `%s` is already added from %s." name source
   else Printf.sprintf "Added marketplace `%s` from %s." name source)
  ^ Printf.sprintf "\nInstalled marketplace root: %s" installed_root

let plugin_removed_message ~name ~marketplace_name =
  Printf.sprintf "Removed plugin `%s` from marketplace `%s`." name
    marketplace_name

let marketplace_list_empty_message = "No plugin marketplaces in scope."

(* ---- remote_control_cmd.rs ---- *)

let remote_control_no_daemon_conflict =
  "`--no-daemon` cannot be used with a remote-control subcommand"

let remote_control_starting_daemon =
  "Starting app-server daemon with remote control enabled..."

let remote_control_starting_foreground =
  "Starting app-server with remote control enabled..."

let remote_control_stopping = "Stopping remote control..."
let foreground_socket_connect_timeout_s = 10
let foreground_socket_connect_retry_delay_ms = 50
let foreground_app_server_abort_timeout_s = 1

let remote_control_subcommand_name = function
  | None -> "remote-control"
  | Some "start" -> "remote-control start"
  | Some "stop" -> "remote-control stop"
  | Some "pair" -> "remote-control pair"
  | Some other -> "remote-control " ^ other

(* ---- queue_cmd.rs ---- *)

(* restricted_options: inherited TUI options hidden from queue help,
   except these longs. *)
let queue_visible_inherited_longs =
  [
    "remote"; "remote-auth-token-env"; "config"; "enable"; "disable";
    "profile"; "strict-config";
  ]

let queue_config_help =
  "Deprecated. Override a legacy startup configuration key. Queued messages \
   use the thread's model."

(* ---- migrate_rollouts.rs ---- *)

let tty_progress_interval_ms = 250
let non_tty_progress_interval = 1000
let max_exception_details = 20

type migration_status =
  | Eligible
  | Migrated
  | Already_paginated
  | Skipped_empty
  | Skipped_busy
  | Failed

let migration_status_label = function
  | Eligible -> "eligible"
  | Migrated -> "migrated"
  | Already_paginated -> "already paginated"
  | Skipped_empty -> "skipped empty"
  | Skipped_busy -> "skipped busy"
  | Failed -> "failed"

let format_elapsed_s seconds =
  let minutes = seconds / 60 in
  if minutes = 0 then Printf.sprintf "%ds" seconds
  else
    let hours = minutes / 60 in
    if hours = 0 then Printf.sprintf "%dm%02ds" minutes (seconds mod 60)
    else
      Printf.sprintf "%dh%02dm%02ds" hours (minutes mod 60) (seconds mod 60)

let format_bytes bytes =
  let b = float_of_int bytes in
  let kib = 1024.0 in
  let mib = kib *. 1024.0 in
  let gib = mib *. 1024.0 in
  if b >= gib then Printf.sprintf "%.1f GB" (b /. gib)
  else if b >= mib then Printf.sprintf "%.1f MB" (b /. mib)
  else if b >= kib then Printf.sprintf "%.1f KB" (b /. kib)
  else Printf.sprintf "%d B" bytes

let migrate_rollouts_failed_error = "one or more rollout migrations failed"
let migrate_rollouts_scanning = "Scanning local rollouts..."

let migrate_rollouts_apply_hint =
  "Run `codex migrate-rollouts --apply` to migrate eligible sessions."

(* ---- daemon_install.rs / daemon_telemetry.rs ---- *)

let describe_daemon_install ~installed_version ~version ~source ~destination
    ~restart_required =
  let message =
    Printf.sprintf
      "Replace installed daemon version %s with CLI version %s from %s.\n\
       The daemon package will be installed in %s.\n\
       The selected package will be pinned. Run `codex app-server daemon \
       update` to return to production updates."
      (Option.value installed_version ~default:"unknown")
      version source destination
  in
  if restart_required then
    message
    ^ "\nThe running daemon will restart; active or queued work may be \
       interrupted."
  else message

let daemon_install_confirmation_required =
  "daemon installation requires confirmation; rerun with --yes to copy this \
   CLI package"

let daemon_install_cancelled = "Daemon installation cancelled."
let daemon_install_prompt = "Copy this package? [y/N]: "

(* daemon_telemetry outcome tags. *)
let daemon_update_outcome = function
  | `Updated -> "updated"
  | `No_update -> "no_update"
  | `Unsupported -> "unsupported"
  | `Cancelled -> "cancelled"
  | `Unconfirmed -> "unconfirmed"

(* ---- state_db_recovery.rs ---- *)

let state_db_damaged_guidance ~database_path ~detail =
  [
    "Codex couldn't start because its local database appears to be damaged.";
    "Run `codex doctor` to check your setup and get next-step guidance.";
    "If this keeps happening, share the technical details below when asking \
     for help.";
    "Technical details:";
    "  Location: " ^ database_path;
    "  Cause: " ^ detail;
  ]

let state_db_locked_guidance ~database_path ~detail =
  [
    "Codex couldn't start because another Codex process is using its local \
     data.";
    "Quit any other copies of Codex that may still be running, then try again.";
    "Technical details:";
    "  Location: " ^ database_path;
    "  Cause: " ^ detail;
  ]

(* ---- sandbox_setup.rs / sandbox_uninstall.rs ---- *)

let sandbox_setup_requires_elevated =
  "`codex sandbox setup` currently requires --elevated"

let sandbox_uninstall_windows_only =
  "`codex sandbox uninstall` is only supported on Windows"

(* parse_setup_command: only when first sandbox token is "setup". *)
let is_sandbox_setup_command = function "setup" :: _ -> true | _ -> false

(* ---- shared_sandbox_launcher.rs ---- *)

let shared_sandbox_max_message_bytes = 16 * 1024 * 1024
let shared_sandbox_output_window = 64
let shared_sandbox_launcher_arg = "--codex-run-as-sandbox-launcher"

let shared_sandbox_launcher_extra_args_error =
  "--codex-run-as-sandbox-launcher does not accept additional arguments"

(* ---- app_cmd.rs / app_server_proxy.rs ---- *)

let app_default_path = "."

let app_server_proxy_connect_error socket_path =
  "failed to connect to socket at " ^ socket_path

let app_server_proxy_stdin_error = "failed to copy data from stdin to socket"
let app_server_proxy_shutdown_error = "failed to shutdown socket writer"
let app_server_proxy_relay_error = "failed to relay data between stdio and socket"

(* ---- main.rs dispatch guards ---- *)

let cloud_unsupported_error =
  "--cloud supports interactive sessions, agents, resume, fork, and exec"

let delete_force_requires_uuid =
  "--force requires a session UUID; names must be confirmed interactively"

let update_debug_build_error =
  "`codex update` is not available in debug builds. Install a release build \
   of Codex to use this command."

let update_unknown_install_error =
  "Could not detect the Codex installation method. Please update manually: \
   https://developers.openai.com/codex/cli/"

let update_success_message =
  "\n🎉 Update ran successfully! Please restart Codex."

let feature_stage_label = function
  | `Under_development -> "under development"
  | `Experimental -> "experimental"
  | `Stable -> "stable"
  | `Deprecated -> "deprecated"
  | `Removed -> "removed"
