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

   Execution layer at the bottom of this module: features list/edit,
   mcp add transport validation, login-status/secret decisions,
   git-credential handling, plugin MCP launch settings, plugin/
   marketplace output, remote-control human output, daemon confirm,
   sandbox setup identity, shared sandbox launcher protocol,
   app-server proxy relay (real Unix-socket relay), logs_client
   surface.  OAuth/network/store bodies belong to provider/config/
   appserver tracks and enter as classified results/callbacks. *)

(* ---- exit_status.rs ---- *)

let exit_code_of_status ~code ~signal =
  match code with
  | Some c -> c
  | None -> ( match signal with Some s -> 128 + s | None -> 1)

(* Process exit-code classification across the cli surface
   (round-5 long tail).  Sources: clap 4 (parse error 2, help and
   version 0, on stderr/stdout respectively), cli/src/main.rs
   (anyhow::Result main: Err prints "Error: {err:?}" and exits 1;
   explicit process::exit(1) guards: login credential-source
   conflict, removed --api-key, fatal AppExitInfo, exec cloud
   guard; app-server Forced exit 0), cli/src/login.rs (status and
   login/logout outcomes exit 0/1 in-process), cli/src/doctor.rs
   (overall Fail -> 1, probe codes 0/2/3/4/5 in codex_doctor),
   cli/src/debug_sandbox.rs (child status via handle_exit_status;
   credential-rule diagnostic suppression exits 1 without the
   anyhow line; Windows session returns its code verbatim),
   exec/src/lib.rs (error_seen or truncated output -> 1 after
   final-output suppression), arg0/src/lib.rs (apply-patch arg1
   Ok 0 / Err or missing PATCH 1; helper mains never return).
   Reuse note (ococ): ococ exit paths are opencode-shaped (single
   main, no clap/doctor/sandbox-child classes); fresh table. *)
type exit_class =
  | Exit_ok (* 0: success, help, version, forced app-server exit *)
  | Exit_anyhow_error (* 1: main returned Err, "Error: ..." printed *)
  | Exit_silent_failure (* 1: process::exit(1), wording already printed *)
  | Exit_clap_error (* 2: clap parse/validation error on stderr *)
  | Exit_child_status of { code : int option; signal : int option }
      (* sandbox child: code, else 128+signal, else 1 *)
  | Exit_doctor_probe of int (* filesystem probe 0/2/3/4/5 verbatim *)
  | Exit_windows_session of int (* windows sandbox session code verbatim *)

let exit_code_of_class = function
  | Exit_ok -> 0
  | Exit_anyhow_error | Exit_silent_failure -> 1
  | Exit_clap_error -> 2
  | Exit_child_status { code; signal } -> exit_code_of_status ~code ~signal
  | Exit_doctor_probe n | Exit_windows_session n -> n

(* exec/src/lib.rs finish: final output is printed unless the
   output was truncated or an interrupt cut off a goal turn that
   had seen an error; the process then exits 1 iff error_seen or
   truncated. *)
let exec_finish_exit ~error_seen ~truncated ~goal_active =
  let print_final = not (truncated || (goal_active && error_seen)) in
  let cls =
    if error_seen || truncated then Exit_silent_failure else Exit_ok
  in
  (print_final, cls)

(* cli/src/main.rs handle_app_exit: fatal reason flushes stdout
   and exits 1 before any update action runs. *)
let app_exit_class ~is_fatal =
  if is_fatal then Exit_silent_failure else Exit_ok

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

(* mcp_login.rs read_callback_line: bounded pasted-callback
   read (MAX_CALLBACK_BYTES = 64 KiB).  Upstream reads at most
   MAX+3 bytes up to the first newline, strips LF then CR,
   then rejects over-bound, empty, and non-UTF-8 input with
   errors that never echo the input. *)
let max_callback_bytes = 64 * 1024

let valid_utf8 s =
  let n = String.length s in
  let cont i = i < n && Char.code s.[i] land 0xC0 = 0x80 in
  let rec go i =
    if i >= n then true
    else
      let c = Char.code s.[i] in
      if c < 0x80 then go (i + 1)
      else if c >= 0xC2 && c <= 0xDF then cont (i + 1) && go (i + 2)
      else if c = 0xE0 then
        i + 1 < n
        && Char.code s.[i + 1] >= 0xA0
        && Char.code s.[i + 1] <= 0xBF
        && cont (i + 2) && go (i + 3)
      else if (c >= 0xE1 && c <= 0xEC) || c = 0xEE || c = 0xEF then
        cont (i + 1) && cont (i + 2) && go (i + 3)
      else if c = 0xED then
        i + 1 < n
        && Char.code s.[i + 1] >= 0x80
        && Char.code s.[i + 1] <= 0x9F
        && cont (i + 2) && go (i + 3)
      else if c = 0xF0 then
        i + 1 < n
        && Char.code s.[i + 1] >= 0x90
        && Char.code s.[i + 1] <= 0xBF
        && cont (i + 2) && cont (i + 3) && go (i + 4)
      else if c >= 0xF1 && c <= 0xF3 then
        cont (i + 1) && cont (i + 2) && cont (i + 3) && go (i + 4)
      else if c = 0xF4 then
        i + 1 < n
        && Char.code s.[i + 1] >= 0x80
        && Char.code s.[i + 1] <= 0x8F
        && cont (i + 2) && cont (i + 3) && go (i + 4)
      else false
  in
  go 0

let read_callback_line input =
  let limit = max_callback_bytes + 3 in
  let taken =
    if String.length input > limit then String.sub input 0 limit else input
  in
  let line =
    match String.index_opt taken '\n' with
    | Some i -> String.sub taken 0 i
    | None -> taken
  in
  let line =
    let n = String.length line in
    if n > 0 && line.[n - 1] = '\r' then String.sub line 0 (n - 1) else line
  in
  if String.length line > max_callback_bytes then
    Error "OAuth callback URL exceeds 64 KiB"
  else if line = "" then
    Error "No OAuth callback URL received before input closed"
  else if not (valid_utf8 line) then
    Error "OAuth callback URL must be valid UTF-8"
  else Ok line

(* cloud-config bundle_loader config-server sign-in wording,
   surfaced by cli login.rs device-code prompt. *)
let config_server_sign_in_message url =
  "To sign in to the config server, open " ^ url

let config_server_device_code_message ~verification_uri ~user_code =
  config_server_sign_in_message verification_uri
  ^ " and enter code " ^ user_code ^ "."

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

(* ---- execution layer (vertical depth): pure logic the integrator
   wires to config/auth stores.  Wording transcribed from upstream;
   no network/OAuth flow is performed here. ---- *)

(* main.rs FeaturesSubcommand::List row formatting: rows sorted by
   name, name/stage columns padded to the widest row, enabled as
   Rust bool Display. *)
let format_features_list rows =
  let rows =
    List.sort (fun (a, _, _) (b, _, _) -> compare a b) rows
  in
  let width f =
    List.fold_left (fun acc row -> max acc (String.length (f row))) 0 rows
  in
  let name_width = width (fun (name, _, _) -> name) in
  let stage_width = width (fun (_, stage, _) -> stage) in
  let pad w s = s ^ String.make (max 0 (w - String.length s)) ' ' in
  List.map
    (fun (name, stage, enabled) ->
      Printf.sprintf "%s  %s  %s" (pad name_width name)
        (pad stage_width stage)
        (if enabled then "true" else "false"))
    rows

let unknown_feature_error feature = "Unknown feature flag: " ^ feature

let feature_policy_error feature =
  Printf.sprintf
    "Cannot enable `features.%s` under the current feature policy." feature

let feature_enabled_message feature =
  Printf.sprintf "Enabled feature `%s` in config.toml." feature

let feature_disabled_message feature =
  Printf.sprintf "Disabled feature `%s` in config.toml." feature

let under_development_feature_warning ~config_path feature =
  Printf.sprintf
    "Under-development features enabled: %s. Under-development features are \
     incomplete and may behave unpredictably. To suppress this warning, set \
     `suppress_unstable_features_warning = true` in %s."
    feature config_path

(* set_feature_enabled over config.toml text: replace or insert
   `key = true/false` inside the [features] table, appending the
   table when absent.  Other lines are preserved verbatim.  The
   config track's ConfigEditsBuilder owns the on-disk apply; this is
   the cli-side pure edit it can delegate to. *)
let set_feature_in_config_toml text ~feature ~enabled =
  let value = if enabled then "true" else "false" in
  let lines = String.split_on_char '\n' text in
  let is_table_header line =
    let t = String.trim line in
    String.length t >= 2 && t.[0] = '['
  in
  let is_features_header line = String.trim line = "[features]" in
  let key_of_line line =
    match String.index_opt line '=' with
    | Some i ->
        let key = String.trim (String.sub line 0 i) in
        if key = feature then Some () else None
    | None -> None
  in
  let rec go in_features done_ = function
    | [] ->
        if done_ then []
        else if in_features then [ feature ^ " = " ^ value ]
        else [ "[features]"; feature ^ " = " ^ value ]
    | line :: rest ->
        if is_features_header line then
          line :: go true done_ rest
        else if in_features && is_table_header line then
          (if done_ then [] else [ feature ^ " = " ^ value ])
          @ line :: go false true rest
        else if in_features && not done_ && key_of_line line <> None then
          (feature ^ " = " ^ value) :: go in_features true rest
        else line :: go in_features done_ rest
  in
  let out = go false false lines in
  let joined = String.concat "\n" out in
  if joined = "" || joined.[String.length joined - 1] = '\n' then joined
  else joined ^ "\n"

(* ---- mcp_cmd.rs add validation / transport construction ---- *)

type mcp_transport =
  | Mcp_stdio of {
      command : string;
      args : string list;
      env : (string * string) list;
    }
  | Mcp_streamable_http of {
      url : string;
      bearer_token_env_var : string option;
    }

(* validate_server_name (mcp_cmd.rs). *)
let validate_mcp_server_name name =
  let valid_char c =
    (c >= 'a' && c <= 'z')
    || (c >= 'A' && c <= 'Z')
    || (c >= '0' && c <= '9')
    || c = '-' || c = '_' || c = ':' || c = '@' || c = '/' || c = '.'
  in
  if name <> "" && String.for_all valid_char name then Ok ()
  else
    Error
      (Printf.sprintf
         "invalid server name '%s' (use letters, numbers, '-', '_', ':', '@', '/', '.')"
         name)

let build_mcp_transport ~command ~env ~url ~bearer_token_env_var
    ~oauth_client_id ~oauth_client_secret =
  let transport_result =
    match (command, url) with
    | Some (bin :: args), None ->
        let rec parse_env acc = function
          | [] -> Ok (List.rev acc)
          | pair :: rest -> (
              match parse_env_pair pair with
              | Ok kv -> parse_env (kv :: acc) rest
              | Error e -> Error e)
        in
        (match parse_env [] env with
        | Ok env -> Ok (Mcp_stdio { command = bin; args; env })
        | Error e -> Error e)
    | Some [], None -> Error "command is required"
    | None, Some url ->
        Ok (Mcp_streamable_http { url; bearer_token_env_var })
    | _ -> Error "exactly one of --command or --url must be provided"
  in
  match transport_result with
  | Error e -> Error e
  | Ok transport -> (
      match oauth_client_secret with
      | Some secret when String.trim secret = "" ->
          Error "--oauth-client-secret must not be empty"
      | Some _ -> (
          match oauth_client_id with
          | Some id when String.trim id <> "" -> (
              match transport with
              | Mcp_streamable_http _ -> Ok transport
              | Mcp_stdio _ ->
                  Error "OAuth client IDs require a streamable HTTP MCP server")
          | _ ->
              Error "--oauth-client-secret requires a nonempty --oauth-client-id")
      | None -> (
          match (oauth_client_id, transport) with
          | Some _, Mcp_stdio _ ->
              Error "OAuth client IDs require a streamable HTTP MCP server"
          | _ -> Ok transport))

(* Derived Debug of the parsed mcp add command (mcp_cmd.rs):
   oauth_client_secret is a RedactedString, whose Debug is
   always "<redacted>" -- the secret value never renders. *)
let mcp_add_debug ~name ~url ~oauth_client_id ~oauth_client_secret =
  let opt_string = function
    | Some value -> Printf.sprintf "Some(%S)" value
    | None -> "None"
  in
  Printf.sprintf
    "McpCli { subcommand: Add(AddArgs { name: %S, transport_args: \
     AddMcpTransportArgs { stdio: None, streamable_http: \
     Some(AddMcpStreamableHttpArgs { url: %s, bearer_token_env_var: \
     None, oauth_client_id: %s, oauth_client_secret: %s, \
     oauth_client_registration: None, oauth_resource: None }) } }) }"
    name (opt_string url) (opt_string oauth_client_id)
    (match oauth_client_secret with
    | Some _ -> "Some(<redacted>)"
    | None -> "None")

(* mcp get/list disabled rendering (mcp_cmd.rs). *)
let mcp_disabled_line ~name ~reason =
  match reason with
  | Some reason -> Printf.sprintf "%s (disabled: %s)" name reason
  | None -> Printf.sprintf "%s (disabled)" name

(* ---- login.rs status decision (no credential material handled) ---- *)

type auth_mode =
  | Auth_api_key
  | Auth_chatgpt
  | Auth_chatgpt_auth_tokens
  | Auth_agent_identity
  | Auth_personal_access_token
  | Auth_bedrock_api_key
  | Auth_bedrock_access_keys

(* safe_format_key (login.rs): first/last fragments only. *)
let safe_format_key key =
  let n = String.length key in
  let is_ascii = String.for_all (fun c -> Char.code c < 128) key in
  if n <= 13 || not is_ascii then "***"
  else String.sub key 0 8 ^ "***" ^ String.sub key (n - 5) 5

(* run_login_status outcome: (lines for stderr, exit code).  The API
   key itself is only ever passed through safe_format_key. *)
let login_status_outcome = function
  | None -> ([ login_status_line `Not_logged_in ], 1)
  | Some (Auth_api_key, Some key) ->
      ( [
          "API key configured - " ^ safe_format_key key;
          api_key_authentication_notice;
        ],
        0 )
  | Some (Auth_api_key, None) ->
      ([ "Unexpected error retrieving API key: no API key stored" ], 1)
  | Some (Auth_chatgpt, _) | Some (Auth_chatgpt_auth_tokens, _) ->
      ([ login_status_line `Chatgpt ], 0)
  | Some (Auth_agent_identity, _) -> ([ login_status_line `Access_token ], 0)
  | Some (Auth_personal_access_token, _) ->
      ([ login_status_line `Personal_access_token ], 0)
  | Some (Auth_bedrock_api_key, _) ->
      ([ login_status_line `Bedrock_api_key ], 0)
  | Some (Auth_bedrock_access_keys, _) ->
      ([ login_status_line `Bedrock_aws_keys ], 0)

(* ---- git_credential.rs request handling ---- *)

(* Decide the stdout for one git credential helper invocation.
   [token] is supplied by the auth store wiring; None renders the
   upstream quit/unavailable behaviour per operation. *)
let git_credential_handle ~operation ~fields ~token =
  match operation with
  | Capability -> Ok (git_credential_capability_output ^ "\n")
  | Store | Erase -> Ok ""
  | Get -> (
      (* Ineligible requests are silent (git falls through to
         other helpers); quit=true only when an eligible request
         has no usable login (git_token_for_origin Ok None). *)
      if not (git_credential_request_eligible fields) then Ok ""
      else
        match token with
        | Some token -> Ok (git_credential_output token)
        | None -> Ok git_credential_quit_output)

(* ---- execution layer (long tail): plugin MCP launch settings,
   login secret/outcome decisions, plugin/marketplace output,
   remote-control human output, daemon confirm, sandbox setup
   identity, shared sandbox launcher protocol, app-server proxy
   relay, logs_client surface, debug-sandbox plan.  Network/OAuth/
   store bodies belong to provider/config/appserver tracks and are
   supplied as classified results/callbacks; validation, ordering
   and wording are transcribed from the cli/src modules named. ---- *)

(* ---- app-server/src/plugin_mcp_launch.rs into_settings ---- *)

let validate_plugin_segment segment kind =
  let allow_dots = kind = "plugin name" in
  let contains_double_dot =
    let rec go i =
      i + 1 < String.length segment
      && ((segment.[i] = '.' && segment.[i + 1] = '.') || go (i + 1))
    in
    go 0
  in
  if segment = "" then Error (Printf.sprintf "invalid %s: must not be empty" kind)
  else if allow_dots && (segment = "." || segment = "..") then
    Error (Printf.sprintf "invalid %s: path traversal is not allowed" kind)
  else if
    allow_dots
    && (segment.[0] = '.'
       || segment.[String.length segment - 1] = '.'
       || contains_double_dot)
  then
    Error
      (Printf.sprintf "invalid %s: dots must separate non-empty name segments"
         kind)
  else if
    not
      (String.for_all
         (fun c ->
           (c >= 'a' && c <= 'z')
           || (c >= 'A' && c <= 'Z')
           || (c >= '0' && c <= '9')
           || c = '-' || c = '_' || (allow_dots && c = '.'))
         segment)
  then
    Error
      (Printf.sprintf "invalid %s: only %s are allowed" kind
         (if allow_dots then "ASCII letters, digits, `.`, `_`, and `-`"
          else "ASCII letters, digits, `_`, and `-`"))
  else Ok ()

(* PluginId::parse (core-plugin-common/src/plugin_id.rs) *)
let parse_plugin_id key =
  match String.rindex_opt key '@' with
  | None ->
      Error
        (Printf.sprintf "invalid plugin key `%s`; expected <plugin>@<marketplace>"
           key)
  | Some i ->
      let plugin = String.sub key 0 i in
      let marketplace =
        String.sub key (i + 1) (String.length key - i - 1)
      in
      if plugin = "" || marketplace = "" then
        Error
          (Printf.sprintf
             "invalid plugin key `%s`; expected <plugin>@<marketplace>" key)
      else
        (match validate_plugin_segment plugin "plugin name" with
        | Error e -> Error (Printf.sprintf "%s in `%s`" e key)
        | Ok () -> (
            match validate_plugin_segment marketplace "marketplace name" with
            | Error e -> Error (Printf.sprintf "%s in `%s`" e key)
            | Ok () -> Ok (plugin, marketplace)))

let absolute_path_checked path =
  let expanded =
    if path = "~" then Option.value (Sys.getenv_opt "HOME") ~default:path
    else if String.length path > 2 && String.sub path 0 2 = "~/" then
      Option.value (Sys.getenv_opt "HOME") ~default:""
      ^ String.sub path 1 (String.length path - 1)
    else path
  in
  if expanded <> "" && expanded.[0] = '/' then Ok expanded
  else Error ("path is not absolute: " ^ path)

type plugin_mcp_launch = {
  launch_cwd : string option;
  launch_executable : string option;
  launch_env : (string * string) list option;
}

let empty_plugin_mcp_launch =
  { launch_cwd = None; launch_executable = None; launch_env = None }

type mcp_launch_settings = {
  plugins : ((string * string) * plugin_mcp_launch) list;
  configured : (string * (string * string)) list;
}

let chunks3 values =
  let rec go acc = function
    | a :: b :: c :: rest -> go ((a, b, c) :: acc) rest
    | _ -> List.rev acc
  in
  go [] values

let parse_launch_env json =
  match Codex_exec_events.json_value_of_string json with
  | Ok (Codex_exec_events.Json_object fields) ->
      let pairs =
        List.map
          (fun (k, v) ->
            match v with
            | Codex_exec_events.Json_string s -> Some (k, s)
            | _ -> None)
          fields
      in
      if List.exists (fun p -> p = None) pairs then
        Error "invalid launch environment"
      else
        let pairs = List.filter_map (fun p -> p) pairs in
        if
          List.exists
            (fun (k, v) ->
              k = "" || String.contains k '=' || String.contains k '\000'
              || String.contains v '\000')
            pairs
        then Error "invalid launch environment"
        else Ok pairs
  | Ok _ -> Error "invalid launch environment"
  | Error e -> Error e

(* into_settings: cwds, then commands, then envs, then configured
   entries; duplicate command/env per (plugin, server) is an error,
   duplicate cwd/configured overwrite (upstream insert). *)
let plugin_mcp_launch_settings ~plugin_cwds ~plugin_commands ~plugin_envs
    ~configured_entries =
  let settings = ref { plugins = []; configured = [] } in
  let get_launch plugin_id server =
    match parse_plugin_id plugin_id with
    | Error e -> Error e
    | Ok _ ->
        if server = "" then Error "server name must be nonempty UTF-8"
        else
          Ok
            (match List.assoc_opt (plugin_id, server) !settings.plugins with
            | Some launch -> launch
            | None -> empty_plugin_mcp_launch)
  in
  let put_launch plugin_id server launch =
    settings :=
      {
        !settings with
        plugins =
          ((plugin_id, server), launch)
          :: List.remove_assoc (plugin_id, server) !settings.plugins;
      }
  in
  let rec apply_cwds = function
    | [] -> Ok ()
    | (plugin_id, server, directory) :: rest -> (
        match get_launch plugin_id server with
        | Error e -> Error e
        | Ok launch -> (
            match absolute_path_checked directory with
            | Error e -> Error e
            | Ok cwd ->
                put_launch plugin_id server { launch with launch_cwd = Some cwd };
                apply_cwds rest))
  in
  let rec apply_commands = function
    | [] -> Ok ()
    | (plugin_id, server, executable) :: rest -> (
        match get_launch plugin_id server with
        | Error e -> Error e
        | Ok launch ->
            if launch.launch_executable <> None then
              Error
                (Printf.sprintf
                   "duplicate --plugin-mcp-launch-command for %S and %S"
                   plugin_id server)
            else
              (match absolute_path_checked executable with
              | Error e -> Error e
              | Ok exe ->
                  put_launch plugin_id server
                    { launch with launch_executable = Some exe };
                  apply_commands rest))
  in
  let rec apply_envs = function
    | [] -> Ok ()
    | (plugin_id, server, env_json) :: rest -> (
        match get_launch plugin_id server with
        | Error e -> Error e
        | Ok launch ->
            if launch.launch_env <> None then
              Error
                (Printf.sprintf "duplicate --plugin-mcp-launch-env for %S and %S"
                   plugin_id server)
            else
              (match parse_launch_env env_json with
              | Error e -> Error e
              | Ok env ->
                  put_launch plugin_id server { launch with launch_env = Some env };
                  apply_envs rest))
  in
  let rec apply_configured = function
    | [] -> Ok ()
    | (server, executable, directory) :: rest ->
        if server = "" then Error "server name must be nonempty UTF-8"
        else
          (match
             (absolute_path_checked executable, absolute_path_checked directory)
           with
          | Ok exe, Ok cwd ->
              settings :=
                {
                  !settings with
                  configured =
                    (server, (exe, cwd))
                    :: List.remove_assoc server !settings.configured;
                };
              apply_configured rest
          | Error e, _ | _, Error e -> Error e)
  in
  match apply_cwds (chunks3 plugin_cwds) with
  | Error e -> Error e
  | Ok () -> (
      match apply_commands (chunks3 plugin_commands) with
      | Error e -> Error e
      | Ok () -> (
          match apply_envs (chunks3 plugin_envs) with
          | Error e -> Error e
          | Ok () -> (
              match apply_configured (chunks3 configured_entries) with
              | Error e -> Error e
              | Ok () -> Ok !settings)))

(* ---- login.rs secret reading + outcomes ---- *)

type stdin_secret_kind = Api_key_secret | Access_token_secret

let stdin_secret_messages = function
  | Api_key_secret ->
      ( "--with-api-key expects the API key on stdin. Try piping it, e.g. \
         `printenv OPENAI_API_KEY | codex login --with-api-key`.",
        "Reading API key from stdin...",
        "No API key provided via stdin." )
  | Access_token_secret ->
      ( "--with-access-token expects the access token on stdin. Try piping \
         it, e.g. `printenv CODEX_ACCESS_TOKEN | codex login \
         --with-access-token`.",
        "Reading access token from stdin...",
        "No access token provided via stdin." )

(* read_stdin_secret decision: (stderr lines, exit code / secret) *)
let stdin_secret_outcome kind ~stdin_is_terminal ~contents =
  let terminal_message, reading_message, empty_message =
    stdin_secret_messages kind
  in
  if stdin_is_terminal then Error ([ terminal_message ], 1)
  else
    match contents with
    | Error err ->
        Error ([ reading_message; "Failed to read stdin: " ^ err ], 1)
    | Ok buffer ->
        let secret = String.trim buffer in
        if secret = "" then Error ([ reading_message; empty_message ], 1)
        else Ok ([ reading_message ], secret)

let login_method_allowed_message = function
  | `Chatgpt -> chatgpt_login_disabled_message
  | `Api_key -> api_key_login_disabled_message
  | `Access_token -> access_token_login_disabled_message

(* device-code fallback: NotFound -> browser login, else error *)
let device_code_outcome = function
  | Ok () -> `Success
  | Error `Not_found -> `Fallback_to_browser
  | Error (`Other e) -> `Failed (error_logging_in_device_code e)

type workload_chatgpt_account = {
  principal_id : string;
  workspace_id : string;
  email : string option;
}

type workload_api_account = {
  service_account_id : string;
  project_id : string;
}

let workload_identity_status_lines = function
  | None -> [ "Logged in using workload identity" ]
  | Some (`Chatgpt ({ principal_id; workspace_id; email } : workload_chatgpt_account)) ->
      [ "Logged in using workload identity";
        "ChatGPT principal ID: " ^ principal_id;
        "Workspace ID: " ^ workspace_id ]
      @ (match email with
        | Some email -> [ "Account email: " ^ email ]
        | None -> [])
  | Some (`Api ({ service_account_id; project_id } : workload_api_account)) ->
      [ "Logged in using workload identity";
        "API service account ID: " ^ service_account_id;
        "API project ID: " ^ project_id ]

(* run_logout outcome lines (exit 0 in all non-error arms) *)
let logout_outcome ~logged_out ~config_server_logged_out
    ~cleared_bedrock_config ~enterprise_cleanup_failed =
  (if enterprise_cleanup_failed then
     [ "Warning: failed to remove enterprise authorization; continuing account logout" ]
   else [])
  @ [
      (if logged_out || config_server_logged_out || cleared_bedrock_config then
         logout_success_message
       else login_status_line `Not_logged_in);
    ]

let error_parsing_overrides e = "Error parsing -c overrides: " ^ e
let error_loading_configuration e = "Error loading configuration: " ^ e

let error_clearing_bedrock_config e =
  "Error clearing Amazon Bedrock configuration after logout: " ^ e

(* ---- plugin_cmd.rs / marketplace_cmd.rs output ---- *)

let install_policy_label = function
  | `Not_available -> "NOT_AVAILABLE"
  | `Available -> "AVAILABLE"
  | `Installed_by_default -> "INSTALLED_BY_DEFAULT"

let auth_policy_label = function
  | `On_install -> "ON_INSTALL"
  | `On_use -> "ON_USE"

let json_escape_cli s =
  let buf = Buffer.create (String.length s) in
  String.iter
    (fun c ->
      match c with
      | '"' -> Buffer.add_string buf "\\\""
      | '\\' -> Buffer.add_string buf "\\\\"
      | '\n' -> Buffer.add_string buf "\\n"
      | '\r' -> Buffer.add_string buf "\\r"
      | '\t' -> Buffer.add_string buf "\\t"
      | c when Char.code c < 0x20 ->
          Buffer.add_string buf (Printf.sprintf "\\u%04x" (Char.code c))
      | c -> Buffer.add_char buf c)
    s;
  Buffer.contents buf

let json_str_cli s = "\"" ^ json_escape_cli s ^ "\""

let plugin_add_json ~plugin_id ~marketplace_name ~installed_path =
  Printf.sprintf "{\"pluginId\":%s,\"marketplaceName\":%s,\"installedPath\":%s}"
    (json_str_cli plugin_id) (json_str_cli marketplace_name)
    (json_str_cli installed_path)

let plugin_remove_json ~plugin_id ~marketplace_name =
  Printf.sprintf "{\"pluginId\":%s,\"marketplaceName\":%s}"
    (json_str_cli plugin_id) (json_str_cli marketplace_name)

let marketplace_add_json ~name ~source ~already_added ~installed_root =
  Printf.sprintf
    "{\"name\":%s,\"source\":%s,\"alreadyAdded\":%b,\"installedRoot\":%s}"
    (json_str_cli name) (json_str_cli source) already_added
    (json_str_cli installed_root)

let marketplace_remove_json ~name =
  Printf.sprintf "{\"name\":%s}" (json_str_cli name)

(* print_upgrade_outcome: (stderr lines, stdout lines / error) *)
let marketplace_upgrade_outcome ~marketplace_name ~selected ~upgraded_roots
    ~errors =
  let stderr =
    List.map
      (fun (name, message) ->
        Printf.sprintf "Failed to upgrade marketplace `%s`: %s" name message)
      errors
  in
  if errors <> [] then
    Error
      ( stderr,
        Printf.sprintf "%d upgrade failure(s) occurred." (List.length errors) )
  else
    let selection_label =
      Option.value marketplace_name ~default:"all configured Git marketplaces"
    in
    let stdout =
      if selected = [] then [ "No configured Git marketplaces to upgrade." ]
      else if upgraded_roots = [] then
        [
          (if marketplace_name <> None then
             Printf.sprintf "Marketplace `%s` is already up to date."
               selection_label
           else "All configured Git marketplaces are already up to date.");
        ]
      else
        (if marketplace_name <> None then
           [
             Printf.sprintf
               "Upgraded marketplace `%s` to the latest configured revision."
               selection_label;
           ]
         else
           [
             Printf.sprintf "Upgraded %d marketplace(s)."
               (List.length upgraded_roots);
           ])
        @ List.map
            (fun root -> "Installed marketplace root: " ^ root)
            upgraded_roots
    in
    Ok (stderr, stdout)

let marketplace_upgrade_json ~selected ~upgraded_roots ~errors =
  Printf.sprintf
    "{\"selectedMarketplaces\":[%s],\"upgradedRoots\":[%s],\"errors\":[%s]}"
    (String.concat "," (List.map json_str_cli selected))
    (String.concat "," (List.map json_str_cli upgraded_roots))
    (String.concat ","
       (List.map
          (fun (name, message) ->
            Printf.sprintf "{\"marketplaceName\":%s,\"message\":%s}"
              (json_str_cli name) (json_str_cli message))
          errors))

(* ---- remote_control_cmd.rs human output ---- *)

type remote_control_status = Connected | Connecting | Errored | Disabled

let ensure_remote_control_startable ~status ~server_name =
  match status with
  | Connected | Connecting -> Ok ()
  | Errored ->
      Error
        (Printf.sprintf
           "Remote control is enabled on %s but the connection is errored."
           server_name)
  | Disabled ->
      Error (Printf.sprintf "Remote control is disabled on %s." server_name)

let remote_control_start_human_lines ~status ~server_name ~mode =
  match ensure_remote_control_startable ~status ~server_name with
  | Error e -> Error e
  | Ok () ->
      let first =
        match status with
        | Connected ->
            Printf.sprintf "This machine is available for remote control as %s."
              server_name
        | Connecting ->
            Printf.sprintf
              "Remote control is enabled on %s and still connecting."
              server_name
        | Errored | Disabled -> assert false
      in
      Ok
        (first
        :: (match mode with `Foreground -> [ "Press Ctrl-C to stop." ] | `Daemon -> []))

let daemon_app_server_human_lines ~managed_codex_path ~managed_codex_version =
  [
    "Daemon used app-server:";
    "  path: " ^ managed_codex_path;
    "  version: " ^ Option.value managed_codex_version ~default:"unknown";
  ]

let remote_control_pairing_output ~manual_pairing_code =
  match manual_pairing_code with
  | Some code -> Ok ("Pairing code: " ^ code)
  | None ->
      Error
        "remote-control pairing response did not include a manual pairing code"

let remote_control_stop_human_message = function
  | `Stopped -> "Remote control stopped."
  | `Not_running -> "Remote control is not running."
  | `Started -> "Remote control stop completed with status Started."
  | `Restarted -> "Remote control stop completed with status Restarted."
  | `Already_running ->
      "Remote control stop completed with status AlreadyRunning."
  | `Running -> "Remote control stop completed with status Running."

(* ---- daemon_install.rs confirm_install ---- *)

let daemon_confirm_install ~yes ~interactive ~answer =
  if yes then Ok true
  else if not interactive then Error daemon_install_confirmation_required
  else
    Ok
      (match String.lowercase_ascii (String.trim answer) with
      | "y" | "yes" -> true
      | _ -> false)

(* ---- sandbox_setup.rs identity / sandbox_uninstall.rs ---- *)

let sandbox_setup_level ~elevated =
  if elevated then Ok `Elevated else Error sandbox_setup_requires_elevated

let resolve_sandbox_setup_identity ~current_user ~user ~codex_home
    ~env_user ~find_codex_home =
  if current_user then
    match env_user with
    | Error e ->
        Error ("failed to determine current user from environment: " ^ e)
    | Ok real_user -> (
        match codex_home with
        | Some home -> Ok (real_user, home)
        | None -> (
            match find_codex_home () with
            | Ok home -> Ok (real_user, home)
            | Error e -> Error e))
  else
    match user with
    | None -> Error "--user or --current-user is required"
    | Some real_user -> (
        match codex_home with
        | None -> Error "--codex-home is required with --user"
        | Some home -> Ok (real_user, home))

let sandbox_setup_completed_message ~real_user ~codex_home =
  Printf.sprintf "Windows elevated sandbox setup completed for %s at %s."
    real_user codex_home

let sandbox_setup_persist_error e =
  "sandbox provisioning succeeded, but failed to persist elevated sandbox \
   config: "
  ^ e

let sandbox_setup_config_load_error e =
  "failed to load target user's Codex config for sandbox provisioning: " ^ e

let sandbox_uninstall_outcome ~os =
  if os = "windows" then Ok () else Error sandbox_uninstall_windows_only

(* ---- shared_sandbox_launcher.rs protocol (serde tag=method,
   content=params, camelCase; ready protocolVersion 4) ---- *)

let shared_sandbox_protocol_version = 4
let shared_sandbox_stdin_window = 1

let shared_sandbox_ready_json =
  Printf.sprintf
    "{\"method\":\"ready\",\"params\":{\"protocolVersion\":%d,\"outputWindow\":%d,\"stdinWindow\":%d}}"
    shared_sandbox_protocol_version shared_sandbox_output_window
    shared_sandbox_stdin_window

type shared_sandbox_request =
  | Launcher_start of {
      id : string;
      cwd : string;
      command : string list;
      config_overrides : string list;
      allow_unix_sockets : string list;
    }
  | Launcher_write of { id : string; data_base64 : string }
  | Launcher_close_stdin of { id : string }
  | Launcher_terminate of { id : string }
  | Launcher_output_consumed of { id : string }

let shared_sandbox_request_of_json line =
  if String.length line > shared_sandbox_max_message_bytes then
    Error "sandbox launcher message too large"
  else
    match Codex_exec_events.json_value_of_string line with
    | Error _ -> Error "invalid sandbox launcher request"
    | Ok (Codex_exec_events.Json_object fields) -> (
        let get name = List.assoc_opt name fields in
        let get_string name =
          match get name with
          | Some (Codex_exec_events.Json_string s) -> Some s
          | _ -> None
        in
        let params =
          match get "params" with
          | Some (Codex_exec_events.Json_object p) -> p
          | _ -> []
        in
        let p_string name =
          match List.assoc_opt name params with
          | Some (Codex_exec_events.Json_string s) -> Some s
          | _ -> None
        in
        let p_strings name =
          match List.assoc_opt name params with
          | Some (Codex_exec_events.Json_array xs) ->
              List.filter_map
                (function
                  | Codex_exec_events.Json_string s -> Some s | _ -> None)
                xs
          | _ -> []
        in
        match get_string "method" with
        | Some "start" -> (
            match (p_string "id", p_string "cwd") with
            | Some id, Some cwd ->
                Ok
                  (Launcher_start
                     {
                       id;
                       cwd;
                       command = p_strings "command";
                       config_overrides = p_strings "configOverrides";
                       allow_unix_sockets = p_strings "allowUnixSockets";
                     })
            | _ -> Error "invalid sandbox launcher request")
        | Some "write" -> (
            match (p_string "id", p_string "data") with
            | Some id, Some data ->
                Ok (Launcher_write { id; data_base64 = data })
            | _ -> Error "invalid sandbox launcher request")
        | Some "closeStdin" -> (
            match p_string "id" with
            | Some id -> Ok (Launcher_close_stdin { id })
            | None -> Error "invalid sandbox launcher request")
        | Some "terminate" -> (
            match p_string "id" with
            | Some id -> Ok (Launcher_terminate { id })
            | None -> Error "invalid sandbox launcher request")
        | Some "outputConsumed" -> (
            match p_string "id" with
            | Some id -> Ok (Launcher_output_consumed { id })
            | None -> Error "invalid sandbox launcher request")
        | _ -> Error "invalid sandbox launcher request")
    | Ok _ -> Error "invalid sandbox launcher request"

let shared_sandbox_validate_start ~id ~cwd ~existing_ids =
  if id = "" || String.length id > 256 || List.mem id existing_ids then
    Error "invalid or duplicate process id"
  else if cwd = "" || cwd.[0] <> '/' then Error "helper cwd must be absolute"
  else Ok ()

let shared_sandbox_error_json ~id ~message =
  Printf.sprintf "{\"method\":\"error\",\"params\":{\"id\":%s,\"message\":%s}}"
    (json_str_cli id) (json_str_cli message)

type shared_sandbox_exit_status =
  | Launcher_exit of int
  | Launcher_signal of { signal : int; core_dumped : bool }

let shared_sandbox_exited_json ~id status =
  let status_json =
    match status with
    | Launcher_exit code ->
        Printf.sprintf "{\"type\":\"exit\",\"code\":%d}" code
    | Launcher_signal { signal; core_dumped } ->
        Printf.sprintf "{\"type\":\"signal\",\"signal\":%d,\"coreDumped\":%b}"
          signal core_dumped
  in
  Printf.sprintf "{\"method\":\"exited\",\"params\":{\"id\":%s,\"status\":%s}}"
    (json_str_cli id) status_json

let shared_sandbox_stdin_kind_error ~stdout =
  if stdout then "sandbox launcher stdout must be a pipe or Unix socket"
  else "sandbox launcher stdin must be a pipe or Unix socket"

let shared_sandbox_invalid_stdin_data = "invalid stdin data"
let shared_sandbox_stdin_window_error = "helper stdin window exceeded or closed"

(* base64 decode for Launcher_write data (standard alphabet). *)
let base64_decode input =
  let value_of c =
    if c >= 'A' && c <= 'Z' then Char.code c - Char.code 'A'
    else if c >= 'a' && c <= 'z' then Char.code c - Char.code 'a' + 26
    else if c >= '0' && c <= '9' then Char.code c - Char.code '0' + 52
    else if c = '+' then 62
    else if c = '/' then 63
    else -1
  in
  let clean =
    String.concat "" (String.split_on_char '\n' input)
    |> String.split_on_char '\r' |> String.concat ""
  in
  let n = String.length clean in
  if n mod 4 <> 0 then Error shared_sandbox_invalid_stdin_data
  else
    let buf = Buffer.create (n / 4 * 3) in
    let rec go i =
      if i >= n then Ok (Buffer.contents buf)
      else
        let pad =
          if clean.[i + 3] = '=' then if clean.[i + 2] = '=' then 2 else 1
          else 0
        in
        let v j = if clean.[i + j] = '=' then 0 else value_of clean.[i + j] in
        let a, b, c, d = (v 0, v 1, v 2, v 3) in
        if a < 0 || b < 0 || c < 0 || d < 0 then
          Error shared_sandbox_invalid_stdin_data
        else (
          Buffer.add_char buf (Char.chr ((a lsl 2) lor (b lsr 4)));
          if pad < 2 then
            Buffer.add_char buf (Char.chr (((b land 15) lsl 4) lor (c lsr 2)));
          if pad < 1 then
            Buffer.add_char buf (Char.chr (((c land 3) lsl 6) lor d));
          go (i + 4))
    in
    go 0

(* ---- app_server_proxy.rs relay: stdio <-> Unix socket ---- *)

let app_server_proxy_relay ~socket_path =
  let sock = Unix.socket Unix.PF_UNIX Unix.SOCK_STREAM 0 in
  match Unix.connect sock (Unix.ADDR_UNIX socket_path) with
  | exception Unix.Unix_error _ ->
      Unix.close sock;
      Error (app_server_proxy_connect_error socket_path)
  | () ->
      let buf = Bytes.create 8192 in
      let stdin_open = ref true in
      let socket_open = ref true in
      let result = ref (Ok ()) in
      while !socket_open && !result = Ok () do
        let readers =
          (if !stdin_open then [ Unix.stdin ] else []) @ [ sock ]
        in
        match Unix.select readers [] [] (-1.0) with
        | exception Unix.Unix_error (Unix.EINTR, _, _) -> ()
        | ready, _, _ ->
            List.iter
              (fun fd ->
                if fd = Unix.stdin then (
                  match Unix.read Unix.stdin buf 0 (Bytes.length buf) with
                  | 0 ->
                      stdin_open := false;
                      (try Unix.shutdown sock Unix.SHUTDOWN_SEND
                       with Unix.Unix_error _ -> ())
                  | n ->
                      let rec write_all off =
                        if off < n then
                          write_all
                            (off + Unix.write sock buf off (n - off))
                      in
                      (try write_all 0
                       with Unix.Unix_error _ ->
                         result := Error app_server_proxy_stdin_error)
                  | exception Unix.Unix_error _ ->
                      result := Error app_server_proxy_stdin_error)
                else
                  match Unix.read sock buf 0 (Bytes.length buf) with
                  | 0 -> socket_open := false
                  | n ->
                      let rec write_all off =
                        if off < n then
                          write_all
                            (off + Unix.write Unix.stdout buf off (n - off))
                      in
                      (try write_all 0
                       with Unix.Unix_error _ ->
                         result := Error app_server_proxy_relay_error)
                  | exception Unix.Unix_error _ ->
                      result := Error app_server_proxy_relay_error)
              ready
      done;
      Unix.close sock;
      !result

(* ---- app_cmd.rs / desktop_app ---- *)

let app_workspace_path path =
  match Unix.realpath path with
  | resolved -> resolved
  | exception Unix.Unix_error _ -> path

type app_launch = {
  app_workspace : string;
  app_download_url_override : string option;
}

let app_launch_plan ~os ~workspace ~download_url_override =
  match os with
  | "macos" | "windows" ->
      Ok
        (`Open_or_install
           {
             app_workspace = workspace;
             app_download_url_override = download_url_override;
           })
  | _ -> Error "codex app is only supported on macOS and Windows"

(* ---- debug_sandbox.rs plan ---- *)

type debug_sandbox_type = Seatbelt | Linux_sandbox | Windows_sandbox

let debug_sandbox_type_of_os = function
  | "macos" -> Some Seatbelt
  | "linux" -> Some Linux_sandbox
  | "windows" -> Some Windows_sandbox
  | _ -> None

type managed_requirements_mode = Managed_requirements_on | Managed_requirements_off

let cli_overrides_use_legacy_sandbox_mode keys =
  (* upstream checks only the sandbox_mode override key *)
  List.exists (fun k -> k = "sandbox_mode") keys

(* ---- mcp_login.rs ---- *)

let mcp_login_decision ~has_oauth ~already_logged_in =
  if already_logged_in then `Already_logged_in
  else if has_oauth then `Start_oauth_flow
  else `No_oauth_support

let mcp_no_oauth_message name =
  Printf.sprintf "MCP server '%s' does not support OAuth login." name

(* ---- queue_cmd.rs / migrate_*.rs summaries ---- *)

let queue_message_queued_message ~thread_id =
  Printf.sprintf "Queued message for thread %s." thread_id

let migrate_rollouts_summary ~scanned ~eligible ~migrated ~failed =
  (* superseded by migrate_human_report in the precision layer *)
  ignore migrated;
  Printf.sprintf
    "Scanned %d rollouts: %d eligible, 0 already paginated, 0 skipped (0 \
     empty, 0 busy), %d failed."
    scanned eligible failed

let migrate_nfs_db_summary ~source ~destination =
  (* superseded by migrate_nfs_db_outcome_lines in the precision layer *)
  ignore destination;
  "Migrated database: " ^ source

(* ---- cli/src/bin/logs_client.rs (codex-state-logs) ---- *)

let logs_client_name = "codex-state-logs"

let logs_client_about =
  "Tail Codex logs from the dedicated logs SQLite DB with simple filters"

type log_level_threshold = Trace | Debug | Info | Warn | Error_level

let log_level_threshold_of_string s =
  match String.lowercase_ascii s with
  | "trace" -> Some Trace
  | "debug" -> Some Debug
  | "info" -> Some Info
  | "warn" -> Some Warn
  | "error" -> Some Error_level
  | _ -> None

let log_levels_upper = function
  | Trace -> [ "TRACE"; "DEBUG"; "INFO"; "WARN"; "ERROR" ]
  | Debug -> [ "DEBUG"; "INFO"; "WARN"; "ERROR" ]
  | Info -> [ "INFO"; "WARN"; "ERROR" ]
  | Warn -> [ "WARN"; "ERROR" ]
  | Error_level -> [ "ERROR" ]

let logs_default_backfill = 200
let logs_default_poll_ms = 500

(* parse_timestamp: unix seconds or RFC3339 (date part validated,
   time converted with a days-from-civil computation). *)
let parse_log_timestamp value =
  match int_of_string_opt (String.trim value) with
  | Some secs -> Ok secs
  | None -> (
      let n = String.length value in
      let digit i = i < n && value.[i] >= '0' && value.[i] <= '9' in
      let num i len =
        if i + len <= n then int_of_string_opt (String.sub value i len)
        else None
      in
      match
        ( num 0 4,
          num 5 2,
          num 8 2,
          num 11 2,
          num 14 2,
          num 17 2 )
      with
      | Some year, Some month, Some day, Some hour, Some minute, Some second
        when n >= 19 && value.[4] = '-' && value.[7] = '-'
             && (value.[10] = 'T' || value.[10] = ' ')
             && value.[13] = ':' && value.[16] = ':'
             && digit 0 ->
          let days_from_civil y m d =
            let y = if m <= 2 then y - 1 else y in
            let era = if y >= 0 then y else y - 399 in
            let era = era / 400 in
            let yoe = y - (era * 400) in
            let mp = if m > 2 then m - 3 else m + 9 in
            let doy = ((153 * mp) + 2) / 5 + d - 1 in
            let doe = (yoe * 365) + (yoe / 4) - (yoe / 100) + doy in
            (era * 146097) + doe - 719468
          in
          let offset =
            if n > 19 && value.[n - 1] = 'Z' then 0
            else if n >= 25 && (value.[19] = '+' || value.[19] = '-') then
              match (num 20 2, num 23 2) with
              | Some oh, Some om ->
                  let sign = if value.[19] = '+' then 1 else -1 in
                  sign * ((oh * 3600) + (om * 60))
              | _ -> 0
            else 0
          in
          Ok
            ((days_from_civil year month day * 86400)
            + (hour * 3600) + (minute * 60) + second - offset)
      | _ ->
          Error
            (Printf.sprintf "expected RFC3339 or unix seconds, got %s" value))

type log_row = {
  log_id : int;
  log_ts : int;
  log_ts_nanos : int;
  log_level : string;
  log_thread_id : string option;
  log_target : string;
  log_message : string;
}

(* format_row plain form: level padded to width 5 in original case,
   non-compact timestamp RFC3339 millis (coloured form below). *)
let format_log_row ~compact row =
  let timestamp =
    if row.log_ts < 0 then
      Printf.sprintf "%d.%09dZ" row.log_ts row.log_ts_nanos
    else
      let tm = Unix.gmtime (float_of_int row.log_ts) in
      if compact then
        Printf.sprintf "%02d:%02d:%02d" tm.Unix.tm_hour tm.Unix.tm_min
          tm.Unix.tm_sec
      else
        Printf.sprintf "%04d-%02d-%02dT%02d:%02d:%02d.%03dZ"
          (tm.Unix.tm_year + 1900) (tm.Unix.tm_mon + 1) tm.Unix.tm_mday
          tm.Unix.tm_hour tm.Unix.tm_min tm.Unix.tm_sec
          (row.log_ts_nanos / 1_000_000)
  in
  let level =
    row.log_level
    ^ String.make (max 0 (5 - String.length row.log_level)) ' '
  in
  if compact then
    Printf.sprintf "%s %s %s" timestamp level row.log_message
  else
    Printf.sprintf "%s %s [%s] %s - %s" timestamp level
      (Option.value row.log_thread_id ~default:"-")
      row.log_target row.log_message

let logs_fetch_backfill_error e = "failed to fetch backfill logs: " ^ e
let logs_fetch_new_error e = "failed to fetch new logs: " ^ e
let logs_fetch_max_id_error e = "failed to fetch max log id: " ^ e

(* ================================================================= *)
(* Precision layer: debug_sandbox / migrate / queue / logs / nfs /   *)
(* state_db_recovery decision logic after injection points.          *)
(* Upstream: codex-rs/cli/src/{debug_sandbox.rs,debug_sandbox/       *)
(* cloud_config.rs,migrate_rollouts.rs,migrate_nfs_db.rs,             *)
(* queue_cmd.rs,state_db_recovery.rs,bin/logs_client.rs} @ 52baeae.  *)
(* Bodies owned by other tracks (sandbox execution, rollout store,   *)
(* SQLite, cloud bootstrap, app-server transport) stay injected.     *)
(* ================================================================= *)

(* ---- debug_sandbox.rs ---- *)

let managed_requirements_mode ~has_permissions_profile
    ~include_managed_config =
  (* ManagedRequirementsMode::from_cli *)
  if has_permissions_profile && not include_managed_config then
    Managed_requirements_off
  else Managed_requirements_on

let sandbox_type_error ~os = function
  | Seatbelt ->
      if os = "macos" then Ok ()
      else Error "Seatbelt sandbox is only available on macOS"
  | Windows_sandbox ->
      if os = "windows" then Ok ()
      else Error "Windows sandbox is only available on Windows"
  | Linux_sandbox -> Ok ()

let sandbox_state_parse_error err =
  "invalid --sandbox-state-json value: " ^ err

let sandbox_state_cwd_error = "sandbox state cwd is not native to this host"

let debug_sandbox_includes_managed_requirements ~has_sandbox_state
    ~loader_ignores_managed_requirements ~managed_mode =
  (not has_sandbox_state)
  && (not loader_ignores_managed_requirements)
  && managed_mode = Managed_requirements_on

(* Permission profile kinds as classified by the protocol/config
   track: Disabled | External | Managed. *)
type debug_permission_profile_kind =
  | Profile_disabled
  | Profile_external
  | Profile_managed

let debug_sandbox_state_profile_kind = function
  (* external state profiles become locally enforceable read-only *)
  | Profile_external -> Profile_managed
  | kind -> kind

let debug_sandbox_apply_state_options ~profile_kind
    ~additional_readable_roots ~disable_network =
  if profile_kind = Profile_disabled && disable_network then
    Error
      "--sandbox-state-disable-network cannot be applied to a disabled \
       permission profile"
  else
    Ok
      ( profile_kind,
        additional_readable_roots,
        disable_network && profile_kind <> Profile_disabled )

type debug_sandbox_backend =
  | Backend_none
  | Backend_macos_seatbelt
  | Backend_linux_seccomp
  | Backend_windows_mxc
  | Backend_windows_session

let debug_sandbox_backend ~profile_kind ~enforcement_external ~os
    ~windows_mxc_selected ~transparent_tcp ~managed_network_proxy =
  if transparent_tcp && os <> "linux" then
    Error "--transparent-tcp requires a managed Linux sandbox"
  else if transparent_tcp && not managed_network_proxy then
    Error "--transparent-tcp requires a managed network proxy"
  else if profile_kind = Profile_disabled || enforcement_external then
    if transparent_tcp then
      Error "--transparent-tcp requires a managed Linux sandbox"
    else Ok Backend_none
  else
    match os with
    | "macos" -> Ok Backend_macos_seatbelt
    | "linux" -> Ok Backend_linux_seccomp
    | "windows" ->
        Ok (if windows_mxc_selected then Backend_windows_mxc else Backend_windows_session)
    | _ -> Ok Backend_none

(* Linux credential-file rules (debug_sandbox.rs): duplicate paths,
   managed-config requirement, bubblewrap + explicit managed proxy. *)
let debug_sandbox_credential_rules_check ~paths ~managed_mode
    ~has_permissions_profile ~bubblewrap_available ~managed_network_proxy =
  let rec dup = function
    | [] -> false
    | p :: rest -> List.mem p rest || dup rest
  in
  if paths = [] then Ok ()
  else if dup paths then
    Error "conflicting credential rules for the same file"
  else if has_permissions_profile && managed_mode = Managed_requirements_off
  then
    Error
      "use --include-managed-config with --permission-profile to check \
       credential file policy"
  else if not bubblewrap_available then
    Error
      "credential files require bubblewrap with an explicit managed \
       network proxy"
  else if not managed_network_proxy then
    Error "credential files require a managed network proxy"
  else Ok ()

let debug_sandbox_spawn_plan ~command ~network_disabled ~piped =
  if command = [] then Error "sandbox command must not be empty"
  else
    Ok
      ( command,
        (if network_disabled then [ ("CODEX_SANDBOX_NETWORK_DISABLED", "1") ]
         else []),
        piped (* stdin/stdout/stderr piped; kill-on-drop *) )

(* macOS seatbelt denial report (debug_sandbox.rs print_denials). *)
let sandbox_denials_report denials =
  "\n=== Sandbox denials ===\n"
  ^ (match denials with
    | [] -> "None found.\n"
    | _ ->
        String.concat ""
          (List.map
             (fun (name, capability) ->
               Printf.sprintf "(%s) %s\n" name capability)
             denials))

(* parse_message (debug_sandbox/seatbelt.rs):
   Sandbox: processname(1234) deny(1) capability-name args... *)
let parse_sandbox_denial_message msg =
  let prefix = "Sandbox:" in
  let n = String.length msg in
  if n < String.length prefix || String.sub msg 0 (String.length prefix) <> prefix
  then None
  else
    let rest = String.trim (String.sub msg (String.length prefix) (n - String.length prefix)) in
    match String.index_opt rest '(' with
    | None -> None
    | Some open_paren -> (
        match String.index_from_opt rest open_paren ')' with
        | None -> None
        | Some close_paren ->
            let name = String.trim (String.sub rest 0 open_paren) in
            let pid_s =
              String.sub rest (open_paren + 1) (close_paren - open_paren - 1)
            in
            let after =
              String.trim
                (String.sub rest (close_paren + 1)
                   (String.length rest - close_paren - 1))
            in
            if
              String.length after >= 5
              && String.sub after 0 5 = "deny("
            then
              match String.index_opt after ')' with
              | Some deny_close ->
                  let capability =
                    String.trim
                      (String.sub after (deny_close + 1)
                         (String.length after - deny_close - 1))
                  in
                  Option.map
                    (fun pid -> (pid, name, capability))
                    (int_of_string_opt (String.trim pid_s))
              | None -> None
            else None)

let sandbox_denial_log_predicate =
  "(((processID == 0) AND (senderImagePath CONTAINS \"/Sandbox\")) OR \
   (subsystem == \"com.apple.sandbox.reporting\"))"

(* Config loading decision (debug_sandbox.rs load_config): a
   permissions profile appends default_permissions; otherwise keep an
   effective default_permissions / explicit legacy sandbox_mode, else
   rebuild with legacy read-only (historical `codex sandbox` default). *)
type debug_sandbox_config_plan =
  | Config_with_permissions_profile of string
  | Config_keep_effective
  | Config_rebuild_legacy_read_only

let debug_sandbox_config_plan ~permissions_profile
    ~effective_default_permissions ~cli_override_keys =
  match permissions_profile with
  | Some profile -> Config_with_permissions_profile profile
  | None ->
      if
        effective_default_permissions
        || cli_overrides_use_legacy_sandbox_mode cli_override_keys
      then Config_keep_effective
      else Config_rebuild_legacy_read_only

(* cloud_config.rs bootstrap decision. *)
let debug_sandbox_cloud_bootstrap_needed ~has_sandbox_state_json
    ~managed_mode =
  (not has_sandbox_state_json) && managed_mode = Managed_requirements_on

(* ---- migrate_rollouts.rs ---- *)

type migrate_rollout_status =
  | Migrate_eligible
  | Migrate_migrated
  | Migrate_already_paginated
  | Migrate_skipped_empty
  | Migrate_skipped_busy
  | Migrate_failed

let migrate_rollout_status_label = function
  | Migrate_eligible -> "eligible"
  | Migrate_migrated -> "migrated"
  | Migrate_already_paginated -> "already-paginated"
  | Migrate_skipped_empty -> "skipped-empty"
  | Migrate_skipped_busy -> "skipped-busy"
  | Migrate_failed -> "failed"

type migrate_rollout_outcome = {
  migrate_thread_id : string option;
  migrate_status : migrate_rollout_status;
  migrate_message : string option;
}

type migrate_rollouts_counts = {
  migrate_total : int;
  migrate_eligible_count : int;
  migrate_migrated_count : int;
  migrate_already_count : int;
  migrate_skipped_empty_count : int;
  migrate_skipped_busy_count : int;
  migrate_failed_count : int;
}

let migrate_counts_of_outcomes outcomes =
  List.fold_left
    (fun acc o ->
      let acc = { acc with migrate_total = acc.migrate_total + 1 } in
      match o.migrate_status with
      | Migrate_eligible ->
          { acc with migrate_eligible_count = acc.migrate_eligible_count + 1 }
      | Migrate_migrated ->
          { acc with migrate_migrated_count = acc.migrate_migrated_count + 1 }
      | Migrate_already_paginated ->
          { acc with migrate_already_count = acc.migrate_already_count + 1 }
      | Migrate_skipped_empty ->
          {
            acc with
            migrate_skipped_empty_count = acc.migrate_skipped_empty_count + 1;
          }
      | Migrate_skipped_busy ->
          {
            acc with
            migrate_skipped_busy_count = acc.migrate_skipped_busy_count + 1;
          }
      | Migrate_failed ->
          { acc with migrate_failed_count = acc.migrate_failed_count + 1 })
    {
      migrate_total = 0;
      migrate_eligible_count = 0;
      migrate_migrated_count = 0;
      migrate_already_count = 0;
      migrate_skipped_empty_count = 0;
      migrate_skipped_busy_count = 0;
      migrate_failed_count = 0;
    }
    outcomes

type migrate_progress_mode = Migrate_quiet | Migrate_tty | Migrate_plain

let migrate_progress_mode ~json ~stderr_is_tty ~term =
  if json then Migrate_quiet
  else if stderr_is_tty && term <> Some "dumb" then Migrate_tty
  else Migrate_plain

let migrate_progress_should_render mode ~processed ~total
    ~ms_since_last_render =
  match mode with
  | Migrate_quiet -> false
  | Migrate_tty -> processed >= total || ms_since_last_render >= 250
  | Migrate_plain -> processed >= total || processed mod 1000 = 0

let format_migrate_elapsed seconds =
  if seconds < 60 then Printf.sprintf "%ds" seconds
  else Printf.sprintf "%dm%02ds" (seconds / 60) (seconds mod 60)

let format_migrate_bytes bytes =
  let b = Int64.to_float bytes in
  if b >= 1073741824.0 then Printf.sprintf "%.1f GiB" (b /. 1073741824.0)
  else if b >= 1048576.0 then Printf.sprintf "%.1f MiB" (b /. 1048576.0)
  else if b >= 1024.0 then Printf.sprintf "%.1f KiB" (b /. 1024.0)
  else Printf.sprintf "%Ld B" bytes

let migrate_progress_line ~apply ~processed ~total ~counts ~elapsed_s =
  let percent = if total = 0 then 100 else processed * 100 / total in
  let action = if apply then "Migrating" else "Checking" in
  let primary_label, primary =
    if apply then ("migrated", counts.migrate_migrated_count)
    else ("eligible", counts.migrate_eligible_count)
  in
  Printf.sprintf
    "%s %d/%d (%d%%) | %s %d | already paginated %d | skipped %d | failed \
     %d | %s"
    action processed total percent primary_label primary
    counts.migrate_already_count
    (counts.migrate_skipped_empty_count + counts.migrate_skipped_busy_count)
    counts.migrate_failed_count
    (format_migrate_elapsed elapsed_s)

let migrate_outcome_line outcome =
  migrate_rollout_status_label outcome.migrate_status
  ^ "\t"
  ^ Option.value outcome.migrate_thread_id ~default:"unknown"
  ^ (match outcome.migrate_message with
    | Some message -> "\t" ^ message
    | None -> "")

let migrate_exception_limit = 20

(* Human report (migrate_rollouts.rs print_human_report). *)
let migrate_human_report ~apply ~verbose ~elapsed_s ~counts ~outcomes
    ~storage_before ~storage_after =
  let lines = ref [] in
  let push line = lines := !lines @ [ line ] in
  push
    (Printf.sprintf "%s complete in %s."
       (if apply then "Migration" else "Scan")
       (format_migrate_elapsed elapsed_s));
  let primary_label, primary =
    if apply then ("migrated", counts.migrate_migrated_count)
    else ("eligible", counts.migrate_eligible_count)
  in
  push
    (Printf.sprintf
       "Scanned %d rollouts: %d %s, %d already paginated, %d skipped (%d \
        empty, %d busy), %d failed."
       counts.migrate_total primary primary_label counts.migrate_already_count
       (counts.migrate_skipped_empty_count + counts.migrate_skipped_busy_count)
       counts.migrate_skipped_empty_count counts.migrate_skipped_busy_count
       counts.migrate_failed_count);
  (match (storage_before, storage_after) with
  | Some before, Some after ->
      push
        (Printf.sprintf "Thread storage: %s -> %s."
           (format_migrate_bytes before) (format_migrate_bytes after))
  | _ -> ());
  if (not apply) && counts.migrate_eligible_count > 0 then
    push "Run `codex migrate-rollouts --apply` to migrate eligible rollouts.";
  if verbose then List.iter (fun o -> push (migrate_outcome_line o)) outcomes
  else (
    let exceptions =
      List.filter
        (fun o ->
          o.migrate_status = Migrate_skipped_busy
          || o.migrate_status = Migrate_failed)
        outcomes
    in
    if exceptions <> [] then (
      push "";
      List.iteri
        (fun i o ->
          if i < migrate_exception_limit then push (migrate_outcome_line o))
        exceptions;
      let overflow = List.length exceptions - migrate_exception_limit in
      if overflow > 0 then
        push
          (Printf.sprintf
             "... and %d more; rerun with --json for the complete report."
             overflow)));
  !lines

let migrate_rollouts_result ~counts =
  if counts.migrate_failed_count > 0 then
    Error "one or more rollout migrations failed"
  else Ok ()

let migrate_scan_begin_line = "Scanning local rollouts..."

(* Thread storage bytes: sessions + archived_sessions recursive file
   sizes plus thread-history DB (-wal/-shm), saturating. *)
let rec directory_file_bytes path =
  match Unix.stat path with
  | st when st.Unix.st_kind = Unix.S_REG -> Int64.of_int st.Unix.st_size
  | st when st.Unix.st_kind = Unix.S_DIR -> (
      match Sys.readdir path with
      | entries ->
          Array.fold_left
            (fun acc name ->
              Int64.add acc (directory_file_bytes (Filename.concat path name)))
            0L entries
      | exception Sys_error _ -> 0L)
  | _ -> 0L
  | exception Unix.Unix_error _ -> 0L

let thread_storage_bytes ~codex_home ~thread_history_db =
  let roots =
    [
      Filename.concat codex_home "sessions";
      Filename.concat codex_home "archived_sessions";
    ]
  in
  let base =
    List.fold_left
      (fun acc root -> Int64.add acc (directory_file_bytes root))
      0L roots
  in
  List.fold_left
    (fun acc suffix ->
      let path = thread_history_db ^ suffix in
      match Unix.stat path with
      | st -> Int64.add acc (Int64.of_int st.Unix.st_size)
      | exception Unix.Unix_error _ -> acc)
    base [ ""; "-wal"; "-shm" ]

let migrate_storage_measurement_plan ~apply ~json =
  (* before only for apply + non-JSON; after only if before succeeded *)
  if apply && not json then `Measure_before_then_after else `Skip

(* ---- migrate_nfs_db.rs ---- *)

let migrate_nfs_db_unix_error =
  "migrate-nfs-db currently requires Unix filesystem locking and directory \
   fsync"

let migrate_nfs_db_warning_lines =
  [
    "WARNING: This operation is unsafe under concurrency.";
    "Stop all Codex instances on every host that can access these \
     databases, and keep them stopped until migration finishes.";
  ]

let migrate_nfs_db_permission_warning_lines =
  [
    "Some database files have permissions other than 0600. Migration may \
     change file ownership, group, or ACLs.";
    "Back up the databases first and make sure you have write access to \
     every file.";
  ]

let migrate_nfs_db_prompt ~needs_permission_confirmation =
  if needs_permission_confirmation then
    "Migrate databases, including files with permissions other than 0600? \
     [y/N]:"
  else "Continue? [y/N]:"

let confirm_answer_accepted answer =
  let answer = String.lowercase_ascii (String.trim answer) in
  answer = "y" || answer = "yes"

let migrate_nfs_db_cancelled_error =
  "Migration cancelled. No databases were changed."

let migrate_nfs_db_no_databases_line = "No databases found."
let migrate_nfs_db_success_line =
  "Migration completed successfully. You can restart Codex."

let migrate_nfs_db_skip_logs_line =
  "Skipped logs database: log_dir is configured."

type migrate_nfs_db_outcome =
  | Nfs_db_skipped_logs
  | Nfs_db_missing
  | Nfs_db_already_delete of string
  | Nfs_db_migrated of { path : string; wal_backup : string }
  | Nfs_db_failed of { path : string; error : string }

let migrate_nfs_db_outcome_lines = function
  | Nfs_db_skipped_logs -> [ migrate_nfs_db_skip_logs_line ]
  | Nfs_db_missing -> []
  | Nfs_db_already_delete path -> [ "Already in DELETE mode: " ^ path ]
  | Nfs_db_migrated { path; wal_backup } ->
      [ "Migrated database: " ^ path; "WAL backup: " ^ wal_backup ]
  | Nfs_db_failed { path; error } ->
      [
        Printf.sprintf
          "migration failed for %s. Keep all Codex instances stopped. \
           Correct the error and rerun codex migrate-nfs-db: %s"
          path error;
      ]

let migrate_nfs_db_counted = function
  | Nfs_db_missing -> false
  | _ -> true

let migrate_nfs_db_skip_logs ~log_dir_configured = log_dir_configured

(* ---- queue_cmd.rs ---- *)

let queue_visible_inherited_longs_full =
  [
    "remote";
    "remote-auth-token-env";
    "config";
    "enable";
    "disable";
    "profile";
    "strict-config";
  ]

let queue_config_help_full =
  (* configure_help: long_help removed, help replaced *)
  "Deprecated. Override a legacy startup configuration key. Queued messages \
   use the thread's model."

let queue_cd_help_heading = "Local server options (without --remote)"

(* validate_queue_args: supplied longs in root+queue scopes. *)
let queue_validate_args ~supplied_longs ~has_remote ~has_positional_prompt
    ~config_override_keys =
  let rec go = function
    | [] -> Ok ()
    | "worktree" :: rest | "no-daemon" :: rest -> go rest
    | "cd" :: rest ->
        if has_remote then
          Error "`codex queue` does not support `--cd` with `--remote`"
        else go rest
    | "model" :: _ ->
        Error
          "`codex queue` does not support `--model`; queued messages use \
           the thread's model"
    | "image" :: _ ->
        Error "`codex queue` does not support image attachments"
    | name :: rest ->
        if List.mem name queue_visible_inherited_longs_full then go rest
        else Error (Printf.sprintf "`codex queue` does not support `--%s`" name)
  in
  match go supplied_longs with
  | Error e -> Error e
  | Ok () ->
      if has_positional_prompt then
        Error
          "`codex queue` does not accept a positional prompt; use \
           `--message`"
      else if
        List.exists
          (fun key -> String.trim key = "model")
          config_override_keys
      then
        Error
          "`codex queue` does not support a `model` config override; queued \
           messages use the thread's model"
      else Ok ()

(* ---- state_db_recovery.rs ---- *)

let sqlite_error_detail_is_lock detail =
  let lower = String.lowercase_ascii detail in
  let contains needle =
    let n = String.length needle and h = String.length lower in
    let rec go i = i + n <= h && (String.sub lower i n = needle || go (i + 1)) in
    go 0
  in
  contains "database is locked" || contains "database is busy"

type state_db_startup_error =
  | State_db_locked of string
  | State_db_damaged of string
  | State_db_other of string

let state_db_guidance_lines ~database_path = function
  | State_db_locked detail -> state_db_locked_guidance ~database_path ~detail
  | State_db_damaged detail ->
      state_db_damaged_guidance ~database_path ~detail
  | State_db_other _ -> []

(* ---- bin/logs_client.rs ---- *)

type logs_filter = {
  logs_level : log_level_threshold;
  logs_modules : string list;
  logs_files : string list;
  logs_thread_ids : string list;
  logs_search : string option;
  logs_threadless : bool;
  logs_from : int option;
  logs_to : int option;
}

let logs_filter_of_args ~level ~modules ~files ~thread_ids ~search ~threadless
    ~from_value ~to_value =
  let parse_bound name = function
    | None -> Ok None
    | Some value -> (
        match parse_log_timestamp value with
        | Ok ts -> Ok (Some ts)
        | Error e -> Error (Printf.sprintf "failed to parse %s: %s" name e))
  in
  match parse_bound "--from" from_value with
  | Error e -> Error e
  | Ok from_ts -> (
      match parse_bound "--to" to_value with
      | Error e -> Error e
      | Ok to_ts ->
          Ok
            {
              logs_level = level;
              logs_modules = List.filter (fun s -> s <> "") modules;
              logs_files = List.filter (fun s -> s <> "") files;
              logs_thread_ids = List.filter (fun s -> s <> "") thread_ids;
              logs_search = search;
              logs_threadless = threadless;
              logs_from = from_ts;
              logs_to = to_ts;
            })

(* Direct DB resolution: --db overrides codex home and skips config
   parsing; sqlite home is the DB parent or ".". *)
let logs_db_resolution ~db_override ~codex_home =
  match db_override with
  | Some db ->
      let parent = Filename.dirname db in
      (db, (if parent = "" then "." else parent), false)
  | None -> (Filename.concat codex_home "logs_2.sqlite", codex_home, false)

type logs_query = {
  logs_query_limit : int option;
  logs_query_after_id : int option;
  logs_query_descending : bool;
}

let logs_backfill_query backfill =
  {
    logs_query_limit = Some backfill;
    logs_query_after_id = None;
    logs_query_descending = true;
  }

let logs_new_rows_query last_id =
  {
    logs_query_limit = None;
    logs_query_after_id = Some last_id;
    logs_query_descending = false;
  }

let logs_max_id_query =
  {
    logs_query_limit = None;
    logs_query_after_id = None;
    logs_query_descending = false;
  }

(* Backfill after injection: rows arrive descending, print reversed;
   last_id is the max printed id (0 -> caller fetches max id). *)
let logs_backfill_plan ~backfill ~rows_descending =
  if backfill = 0 then ([], 0)
  else
    let rows = List.rev rows_descending in
    let last_id =
      List.fold_left (fun acc row -> max acc row.log_id) 0 rows
    in
    (rows, last_id)

let logs_tail_step ~last_id ~new_rows =
  ( List.fold_left (fun acc row -> max acc row.log_id) last_id new_rows,
    new_rows )

(* Row formatting (logs_client.rs format_row): level padded to width
   5 in its original case; non-compact timestamp RFC3339 millis;
   invalid ts fallback "<ts>.<nanos:09>Z". *)
let format_log_timestamp ~compact ~ts ~nanos =
  if ts < 0 then Printf.sprintf "%d.%09dZ" ts nanos
  else
    let tm = Unix.gmtime (float_of_int ts) in
    if compact then
      Printf.sprintf "%02d:%02d:%02d" tm.Unix.tm_hour tm.Unix.tm_min
        tm.Unix.tm_sec
    else
      Printf.sprintf "%04d-%02d-%02dT%02d:%02d:%02d.%03dZ"
        (tm.Unix.tm_year + 1900) (tm.Unix.tm_mon + 1) tm.Unix.tm_mday
        tm.Unix.tm_hour tm.Unix.tm_min tm.Unix.tm_sec (nanos / 1_000_000)

let format_log_level_padded level =
  level ^ String.make (max 0 (5 - String.length level)) ' '

let log_row_is_apply_patch row =
  let needle = "ToolCall: apply_patch" in
  let n = String.length needle and h = String.length row.log_message in
  let rec go i =
    i + n <= h && (String.sub row.log_message i n = needle || go (i + 1))
  in
  go 0

(* Coloured form: owo-colors ANSI by level; apply_patch diff lines
   green/red bold, other message lines bold. *)
let format_log_row_colored ~compact row =
  let level_color =
    match String.uppercase_ascii row.log_level with
    | "ERROR" -> "\027[31m"
    | "WARN" -> "\027[33m"
    | "INFO" -> "\027[32m"
    | "DEBUG" -> "\027[34m"
    | _ -> "\027[35m"
  in
  let timestamp =
    format_log_timestamp ~compact ~ts:row.log_ts ~nanos:row.log_ts_nanos
  in
  let message =
    if log_row_is_apply_patch row then
      row.log_message |> String.split_on_char '\n'
      |> List.map (fun line ->
             if String.length line > 0 && line.[0] = '+' then
               "\027[1;32m" ^ line ^ "\027[0m"
             else if String.length line > 0 && line.[0] = '-' then
               "\027[1;31m" ^ line ^ "\027[0m"
             else "\027[1m" ^ line ^ "\027[0m")
      |> String.concat "\n"
    else "\027[1m" ^ row.log_message ^ "\027[0m"
  in
  if compact then
    Printf.sprintf "%s %s%s\027[0m %s" timestamp level_color
      (format_log_level_padded row.log_level) message
  else
    Printf.sprintf "%s %s%s\027[0m [%s] %s - %s" timestamp level_color
      (format_log_level_padded row.log_level)
      (Option.value row.log_thread_id ~default:"-")
      row.log_target message
