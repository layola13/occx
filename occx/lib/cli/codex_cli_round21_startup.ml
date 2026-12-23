(* Cli round-21 app-server startup_config body semantics
   (2026-12-23, no-network/no-debug; hard rule to
   2026-12-24 07:36 CST).

   Upstream sources (baseline 52baeae):
   codex-rs/app-server/src/startup_config.rs (313 lines)
   + startup_config/oauth.rs (261) +
   startup_config/oauth_tests.rs (98, inventory only).
   Through round 20 only the StartupConfigArgs flag
   surface was transcribed (codex_cli_spec.
   startup_config_args) plus the dispatch guard.  This
   module transcribes the bodies as decision/plan data:
   print_startup_config flow and output shape,
   read_startup_config sign-out/recovery decision tree,
   logout_cli_account routing, startup_manager identity
   steps, the three error constructors with their data
   payloads, and the oauth::serve pipe state machine
   (method dispatch, guard order, reply/notification
   shapes, cancel semantics).  Live bodies behind the
   decisions (ConfigManager, AuthManager, browser OAuth,
   cloud-config fetch) stay their owners' -- appserver /
   provider / config tracks; nothing here runs them.

   Reuse: ococ lib/auth_login.ml / lib/json.ml checked
   -- opencode auth/JSON shapes, nothing carried
   verbatim per lion criterion; no link to
   ocaml_opencode_lib (copy-style reuse only).
   In-library reuse: Codex_exec_events JSON escaping
   (obj/str/bool), Codex_cli_dispatch startup guard,
   Codex_cli_round20_utils_cli CliConfigOverrides
   entries.  New-write share: 100% (wording/constants
   are upstream data copied 1:1; values stay in code). *)

module E = Codex_exec_events

(* ---- StartupConfigArgs relations (startup_config.rs:35-58) ---- *)

(* Doc comments verbatim; relations are the clap attrs.
   startup_mode is a non-multiple ArgGroup holding
   startup_oauth | print_startup_config. *)
let startup_args_table =
  [
    ( "startup_sign_out",
      "--startup-sign-out",
      "Sign out using the managed auth path before loading fresh startup \
       requirements.",
      "requires = print_startup_config; conflicts_with = startup_oauth" );
    ( "startup_oauth",
      "--startup-oauth",
      "Serve startup requirements and configuration-server OAuth \
       requests over standard input and output.",
      "group = startup_mode; conflicts_with_all = [listen, stdio, \
       remote_control, managed_daemon]" );
    ( "print_startup_config",
      "--print-startup-config",
      "Validate configuration and print requirements as JSON without \
       starting the app server.",
      "group = startup_mode; conflicts_with_all = [listen, stdio, \
       remote_control, managed_daemon]" );
    ( "startup_client_info",
      "--startup-client-info",
      "ClientInfo JSON used for configuration/auth request identity.",
      "requires = startup_mode; value_parser = serde_json::from_str::<ClientInfo>" );
  ]

type startup_mode = Startup_none | Startup_oauth | Startup_print

let startup_mode_of ~startup_oauth ~print_startup_config =
  (* ArgGroup non-multiple: both set is a clap error
     before this point; oauth is checked first upstream. *)
  if startup_oauth then Startup_oauth
  else if print_startup_config then Startup_print
  else Startup_none

(* ---- error constructors (error_code.rs + startup_config.rs:269-313) ---- *)

let startup_invalid_request_code = -32600
let startup_method_not_found_code = -32601
let startup_invalid_params_code = -32602

type startup_rpc_error = {
  startup_err_code : int;
  startup_err_message : string;
  startup_err_data_json : string option; (* rendered JSON *)
}

let startup_rpc_error code message data =
  {
    startup_err_code = code;
    startup_err_message = message;
    startup_err_data_json = data;
  }

(* config_server_login_failed: invalid_request + data
   {reason: configServer, errorCode: LoginFailed}. *)
let startup_login_failed message =
  startup_rpc_error startup_invalid_request_code message
    (Some
       (E.obj
          [
            ("reason", E.str "configServer");
            ("errorCode", E.str "LoginFailed");
          ]))

(* config_server_error decision: only a cloud-config
   bundle load error with code Auth and requires_login
   becomes the sign-in-required error; Auth without
   requires_login degrades to login_failed(auth display);
   anything else is startup_error. *)
type startup_config_server_outcome =
  | Startup_sign_in_required
  | Startup_login_failed of string
  | Startup_plain_error

let startup_config_server_outcome ~is_auth_code ~requires_login ~auth_display =
  if not is_auth_code then Startup_plain_error
  else if not requires_login then Startup_login_failed auth_display
  else Startup_sign_in_required

let startup_sign_in_required_error =
  startup_rpc_error startup_invalid_request_code
    "Configuration server sign-in required"
    (Some
       (E.obj
          [
            ("reason", E.str "configServer");
            ("errorCode", E.str "Auth");
            ("action", E.str "configServerLogin");
          ]))

(* startup_error: config_load_error first; only when it
   carries no data does startup attach
   {reason: configLoad, filePath, line, column, detail}
   from config_warning_from_error("Invalid configuration").
   line/column are the warning range start, null when
   the warning has no range. *)
let startup_error_data ~file_path ~line ~column ~detail =
  let opt_int = function None -> "null" | Some n -> string_of_int n in
  E.obj
    [
      ("reason", E.str "configLoad");
      ("filePath", E.str file_path);
      ("line", opt_int line);
      ("column", opt_int column);
      ("detail", E.str detail);
    ]

let startup_error_plan =
  [
    "response = config_load_error(error)";
    "if response.data is none: warning = \
     config_warning_from_error(\"Invalid configuration\", error)";
    "attach data {reason: configLoad, filePath: warning.path, line: \
     warning.range.start.line or null, column: \
     warning.range.start.column or null, detail: error.to_string()}";
  ]

(* ---- StartupConfig output shape (startup_config.rs:60-65, 240-252) ---- *)

(* #[serde(rename_all = "camelCase")] over
   {app_server_version, config_requirements};
   app_server_version is env!(CARGO_PKG_VERSION).
   ConfigRequirementsReadResponse carries
   supports_independent_speed_modes = Some(true) and
   requirements = map_requirements_to_api(
     requirements_toml if non-empty, allowed_login_methods)
   where allowed_login_methods comes from
   managed_auth_policy.allowed_login_methods(
     forced_login_method, forced_chatgpt_workspace_id). *)
let startup_config_json ~app_server_version ~requirements_json =
  E.obj
    [
      ("appServerVersion", E.str app_server_version);
      ( "configRequirements",
        E.obj
          [
            ("supportsIndependentSpeedModes", E.bool true);
            ("requirements", requirements_json);
          ] );
    ]

(* print_startup_config output discipline: exactly one
   JSON value + "\n" on stdout, flushed, in both arms;
   failure prints {"error": <JSONRPCErrorError>} and
   still returns Err(other, "startup configuration
   unavailable") so the process exit is nonzero while
   stdout stays machine-readable. *)
let startup_error_envelope_json err =
  let data =
    match err.startup_err_data_json with
    | None -> []
    | Some d -> [ ("data", d) ]
  in
  E.obj
    [
      ( "error",
        E.obj
          ([
             ("code", string_of_int err.startup_err_code);
             ("message", E.str err.startup_err_message);
           ]
          @ data) );
    ]

let startup_unavailable_message = "startup configuration unavailable"

let startup_print_plan =
  [
    "manager = startup_manager(arg0_paths, overrides, loader_overrides, \
     strict_config, startup_client_info) or, when cli_config_overrides \
     is Err(message), Err(startup_error(InvalidInput(message)))";
    "if startup_oauth: return oauth::serve(manager, stdin, stdout) \
     (manager error is carried into the pipe, not printed)";
    "else result = read_startup_config(manager, startup_sign_out, \
     previous=None) or the manager error";
    "output = serde_json::to_vec(config) or to_vec({error: error})";
    "stdout lock: write output, write newline, flush";
    "return Ok(()) or Err(other, \"startup configuration unavailable\")";
  ]

(* Module doc invariant, verbatim: early policy discovery
   never initializes environments, thread storage, or
   plugins. *)
let startup_module_doc =
  "Early policy discovery and configuration-server sign-in. Never \
   initializes environments, thread storage, or plugins."

(* ---- read_startup_config decision tree (startup_config.rs:145-253) ---- *)

type startup_read_step =
  | Startup_external_auth_guard
  | Startup_load_managed
  | Startup_bootstrap_fallback
  | Startup_relogin_recovery_check
  | Startup_sign_out_sequence
  | Startup_validate_and_emit

(* Sign-out guard wording, verbatim.  Fires before any
   load when sign_out and (workload identity selected or
   CODEX_ACCESS_TOKEN present in env -- name only here). *)
let startup_external_auth_message =
  "Configured external authentication is owned by the app-server host \
   and cannot be changed during startup recovery."

let startup_read_decision ~sign_out ~workload_identity_selected
    ~access_token_env_present =
  if sign_out && (workload_identity_selected || access_token_env_present)
  then
    Error
      (startup_rpc_error startup_invalid_request_code
         startup_external_auth_message None)
  else Ok Startup_load_managed

(* Load-failure arm: with sign_out, recovery retains the
   local bootstrap config (credential settings) when
   cloud policy is unavailable; without sign_out the
   error is config_server_error when the resolved/loader
   config server has oauth, else startup_error. *)
type startup_load_failure =
  | Startup_use_bootstrap
  | Startup_config_server_error
  | Startup_startup_error

let startup_load_failure_decision ~sign_out ~server_has_oauth =
  if sign_out then Startup_use_bootstrap
  else if server_has_oauth then Startup_config_server_error
  else Startup_startup_error

(* Relogin recovery guard: a response whose data.action
   is "relogin" is only passed through when
   auth.safe_to_auto_logout() holds; otherwise it is
   replaced so a second user's grant is never cleared.
   A safe_to_auto_logout read failure itself becomes
   startup_error(other, wording below). *)
let startup_saved_account_recovery_error =
  startup_rpc_error startup_invalid_request_code
    "Confirm sign-out of all saved accounts"
    (Some (E.obj [ ("reason", E.str "savedAccountRecovery") ]))

let startup_credentials_read_message =
  "Could not read saved credentials. Please try again."

type startup_relogin_outcome =
  | Startup_pass_response
  | Startup_confirm_all_accounts
  | Startup_credentials_unreadable

let startup_relogin_decision ~action_is_relogin ~safe_to_auto_logout =
  if not action_is_relogin then Startup_pass_response
  else
    match safe_to_auto_logout with
    | Error () -> Startup_credentials_unreadable
    | Ok true -> Startup_pass_response
    | Ok false -> Startup_confirm_all_accounts

(* Sign-out sequence, upstream order.  Local credential
   authority is preserved (bootstrap auth_config) while
   the effective HTTP route + chatgpt_base_url come from
   the loaded config; api-key env auth is disabled for
   the shared AuthManager. *)
let startup_sign_out_plan =
  [
    "auth_config = loaded.bootstrap.auth_config(); \
     auth_config.auth_route_config = config.auth_route_config(); \
     auth_config.chatgpt_base_url = Some(config.chatgpt_base_url)";
    "auth = AuthManager::shared_from_auth_config(auth_config, \
     enable_codex_api_key_env=false), error mapped via \
     startup_error(other(error))";
    "set_default_client_residency_requirement(config.enforce_residency.value())";
    "(config, _) = logout_configured_account(manager, auth, config)";
    "clear_account_configuration(manager, config)";
    "manager.update_managed_config_loader(Arc::clone(auth), config)";
    "config = manager.load_latest_config(cwd) via startup_error";
  ]

(* Validation tail, both arms, upstream order. *)
let startup_validate_plan =
  [
    "config.config_layer_stack.ensure_config_server_applied() via \
     startup_error";
    "config.validate_windows_mxc_requirement() via startup_error";
    "config.auth_config().validate() via startup_error";
    "allowed_login_methods = managed_auth_policy.allowed_login_methods(\
     forced_login_method, forced_chatgpt_workspace_id)";
    "requirements = config_layer_stack.requirements_toml(); emit \
     StartupConfig { app_server_version, config_requirements }";
  ]

(* cwd for loads is env::current_dir().ok() -- failure
   is None, not an error. *)
let startup_cwd_rule = "std::env::current_dir().ok()"

(* ---- logout_cli_account routing (startup_config.rs:117-143) ---- *)

type startup_logout_route =
  | Startup_logout_single (* non-ChatGPT or no active auth *)
  | Startup_logout_configured (* saved ChatGPT login *)

let startup_logout_route ~active_is_chatgpt =
  if active_is_chatgpt then Startup_logout_configured
  else Startup_logout_single

let startup_logout_plan =
  [
    "auth = AuthManager::for_local_logout(config.auth_config())";
    "active = auth.auth_cached(); if not Some(Chatgpt(_)): \
     logout_single_account(config, active)";
    "else manager = startup_manager(Arg0DispatchPaths::default(), \
     overrides, LoaderOverrides::default(), strict_config=false, \
     client_info=None), error mapped to other(error.message)";
    "logout_configured_account(manager, auth, config) -> outcome, \
     error mapped to other(error.message)";
  ]

(* ---- startup_manager identity steps (startup_config.rs:255-292) ---- *)

(* ClientInfo handling: set_default_originator(name);
   AlreadyInitialized is accepted, InvalidHeaderValue is
   invalid_params "invalid client name".  The user-agent
   suffix is set under lock when the lock succeeds:
   format!("{}; {}", name, version); a poisoned lock is
   silently skipped (if let Ok). *)
let startup_invalid_client_name_error =
  startup_rpc_error startup_invalid_params_code "invalid client name" None

type startup_originator_outcome =
  | Startup_originator_set
  | Startup_originator_already_initialized
  | Startup_originator_invalid_header

let startup_originator_decision = function
  | Startup_originator_set | Startup_originator_already_initialized -> Ok ()
  | Startup_originator_invalid_header ->
      Error startup_invalid_client_name_error

let startup_user_agent_suffix ~name ~version = name ^ "; " ^ version

let startup_manager_plan =
  [
    "if client_info: set_default_originator(name) (AlreadyInitialized \
     ok, InvalidHeaderValue -> invalid_params \"invalid client name\"); \
     USER_AGENT_SUFFIX = \"{name}; {version}\" under lock if lockable";
    "loader_overrides = loader_overrides_with_test_user_config_file(\
     loader_overrides, test_user_config_file_from_env()) via startup_error";
    "overrides = cli_config_overrides.parse_overrides() via \
     startup_error(InvalidInput(error))";
    "ConfigManager::new(find_codex_home() via startup_error, overrides, \
     loader_overrides, strict_config, Default::default(), arg0_paths, \
     Arc::new(NoopThreadConfigLoader))";
  ]

(* ---- oauth::serve pipe (startup_config/oauth.rs) ---- *)

let startup_oauth_module_doc =
  "Browser OAuth before Desktop has loaded policy. Each pipe owns at \
   most one attempt."

(* The only methods the startup pipe serves; anything
   else is method_not_found before the manager check. *)
let startup_oauth_methods =
  [
    "configRequirements/read";
    "account/gatewayOAuth/login";
    "account/gatewayOAuth/cancel";
  ]

let startup_oauth_unknown_method_error =
  startup_rpc_error startup_method_not_found_code
    "Unknown startup OAuth method" None

let startup_oauth_invalid_params_error =
  startup_rpc_error startup_invalid_params_code
    "Invalid startup OAuth parameters" None

let startup_oauth_in_progress_error =
  startup_rpc_error startup_invalid_request_code "Sign-in already in progress"
    None

(* start_login guard order, verbatim wordings:
   target/model_provider, then device_auth, then
   already-active, then session discovery. *)
type startup_oauth_login_guard =
  | Startup_oauth_target_guard
  | Startup_oauth_device_auth_guard
  | Startup_oauth_active_guard
  | Startup_oauth_discover

let startup_oauth_login_decision ~target_is_config_server
    ~model_provider_present ~device_auth ~active =
  if (not target_is_config_server) || model_provider_present then
    Error
      (startup_rpc_error startup_invalid_params_code
         "Startup login requires the configServer target" None)
  else if device_auth then
    Error
      (startup_rpc_error startup_invalid_params_code
         "Startup supports browser authentication only" None)
  else if active then Error startup_oauth_in_progress_error
  else Ok Startup_oauth_discover

(* discover_session: bootstrap load (load_startup_config,
   startup_error), previous resolution taken, no
   config_server in requirements -> Ok(None) which
   start_login turns into login_failed(not configured);
   config_server_auth_manager failure is login_failed
   (could not initialize), discarding the inner error. *)
let startup_oauth_not_configured_error =
  startup_login_failed "Configuration server OAuth is not configured"

let startup_oauth_init_failed_error =
  startup_login_failed "Could not initialize configuration server sign-in"

let startup_oauth_discover_plan =
  [
    "bootstrap = manager.load_startup_config(current_dir().ok()).config \
     via startup_error; previous = resolution.take()";
    "no requirements.config_server -> Ok(None) -> login_failed \
     \"Configuration server OAuth is not configured\"";
    "config_server_auth_manager(server, auth.codex_home, \
     auth.auth_route_config, previous) else login_failed \"Could not \
     initialize configuration server sign-in\"";
    "resolution = Some(resolved); return session";
  ]

(* Attempt::start: login future races the auth-url
   oneshot; login finishing first (either way) or a
   dropped sender is login_failed(could not start).
   Success hands off the changed notification and keeps
   the attempt active; the login reply is deferred. *)
let startup_oauth_start_failed_error =
  startup_login_failed "Could not start browser sign-in"

let startup_oauth_changed_method = "account/gatewayOAuth/changed"

(* Notification shape: {"method": ..., "params": handoff}
   with handoff {target: {kind: configServer},
   status: started, authUrl} (serde camelCase; target
   kind tag from oauth_tests.rs). *)
let startup_oauth_handoff_json ~auth_url =
  E.obj
    [
      ("method", E.str startup_oauth_changed_method);
      ( "params",
        E.obj
          [
            ("target", E.obj [ ("kind", E.str "configServer") ]);
            ("status", E.str "started");
            ("authUrl", E.str auth_url);
          ] );
    ]

(* Attempt::reply: Ok -> GatewayOAuthLoginResponse
   {prompt: None} (prompt omitted/null per protocol
   serde; rendered here as the empty-prompt object the
   integrator must match); cancelled -> login_failed
   (cancelled); other Err -> login_failed (failed).
   The reply carries the original login request id. *)
let startup_oauth_cancelled_error =
  startup_login_failed "Configuration server sign-in was cancelled"

let startup_oauth_failed_error =
  startup_login_failed "Configuration server sign-in failed"

type startup_oauth_attempt_outcome =
  | Startup_oauth_attempt_ok
  | Startup_oauth_attempt_cancelled
  | Startup_oauth_attempt_failed

let startup_oauth_attempt_reply ~login_ok ~cancel_is_cancelled =
  if login_ok then Ok Startup_oauth_attempt_ok
  else if cancel_is_cancelled then Error startup_oauth_cancelled_error
  else Error startup_oauth_failed_error

(* handle_request dispatch order:
   1. parse JSONRPCRequest (serde error -> io other,
      pipe dies: no reply line);
   2. method allowlist -> method_not_found reply;
   3. manager Err -> that error replied verbatim;
   4. ClientRequest::try_from dispatch:
      configRequirements/read while active ->
        invalid_request in-progress;
      configRequirements/read -> startup_probe +
        read_startup_config(sign_out=false, resolution),
        resolution refreshed from probe loader even on
        failure, result = config_requirements object
        with appServerVersion injected;
      gatewayOAuth/login -> start_login; success writes
        the changed notification INSTEAD of a reply;
      gatewayOAuth/cancel -> if active: cancel token,
        await login, write attempt reply (login id)
        first; then Ok(GatewayOAuthCancelResponse {})
        replied under the cancel id; no active attempt
        is still Ok({});
      anything else (try_from Err / other variant) ->
        invalid_params "Invalid startup OAuth parameters".
   Every write is one JSON line + flush. *)
let startup_oauth_handle_plan =
  [
    "raw = serde_json::from_str::<JSONRPCRequest>(line) else io::Error::other (no reply)";
    "method not in allowlist -> reply method_not_found \"Unknown startup OAuth method\"";
    "manager Err(error) -> reply error.clone()";
    "configRequirements/read + active -> invalid_request \"Sign-in already in progress\"";
    "configRequirements/read -> probe read_startup_config(sign_out=false, resolution); resolution = probe loader resolution (kept even on failure); result configRequirements + appServerVersion";
    "account/gatewayOAuth/login -> start_login; Ok writes changed notification, Err replies error";
    "account/gatewayOAuth/cancel -> cancel + await + attempt reply first when active; then reply Ok({}) under cancel id";
    "other -> invalid_params \"Invalid startup OAuth parameters\"";
    "write = serde_json::to_vec + newline + write_all + flush";
  ]

(* serve loop: BufReader lines; while an attempt is
   active the select is biased toward login completion
   (attempt reply written, loop continues) over the
   next request line; EOF (None line) returns Ok(())
   even mid-attempt.  Request handling errors (io)
   propagate and end the pipe. *)
let startup_oauth_serve_plan =
  [
    "requests = BufReader::new(input).lines(); active = None; resolution = None";
    "loop: if active, biased select login completion (write attempt reply, continue) vs next_line; else next_line";
    "EOF -> return Ok(())";
    "handle_request(line, manager, resolution, active, output)?";
  ]

(* oauth_tests.rs inventory: one tokio test,
   startup_gateway_oauth_cancels_pending_browser_login,
   over an 8192-byte duplex pipe with managed
   requirements.toml config_server oauth block; asserts
   changed/started/configServer, authUrl host, cancel
   reply id=1 LoginFailed then id=2 result {}.  Values
   are upstream test fixtures, in code only. *)
let startup_oauth_tests =
  [
    ( "startup_config/oauth_tests.rs",
      "startup_gateway_oauth_cancels_pending_browser_login",
      "tokio" );
  ]

let startup21_goldens_check () =
  [
    ("4 startup args", List.length startup_args_table = 4);
    ( "oauth wins mode classification",
      startup_mode_of ~startup_oauth:true ~print_startup_config:true
      = Startup_oauth );
    ( "sign-out external auth guard",
      match
        startup_read_decision ~sign_out:true
          ~workload_identity_selected:true ~access_token_env_present:false
      with
      | Error e -> e.startup_err_code = -32600
      | Ok _ -> false );
    ( "no sign-out, no guard",
      startup_read_decision ~sign_out:false ~workload_identity_selected:true
        ~access_token_env_present:true
      = Ok Startup_load_managed );
    ( "bootstrap fallback only on sign-out",
      startup_load_failure_decision ~sign_out:true ~server_has_oauth:true
      = Startup_use_bootstrap
      && startup_load_failure_decision ~sign_out:false
           ~server_has_oauth:true
         = Startup_config_server_error );
    ( "relogin unsafe -> confirm all",
      startup_relogin_decision ~action_is_relogin:true
        ~safe_to_auto_logout:(Ok false)
      = Startup_confirm_all_accounts );
    ( "ua suffix format",
      startup_user_agent_suffix ~name:"desktop" ~version:"1.2"
      = "desktop; 1.2" );
    ( "login guard order target first",
      match
        startup_oauth_login_decision ~target_is_config_server:false
          ~model_provider_present:false ~device_auth:true ~active:true
      with
      | Error e -> e.startup_err_code = -32602
      | Ok _ -> false );
    ( "cancelled attempt wording class",
      match
        startup_oauth_attempt_reply ~login_ok:false ~cancel_is_cancelled:true
      with
      | Error e -> e = startup_oauth_cancelled_error
      | Ok _ -> false );
    ("3 oauth methods", List.length startup_oauth_methods = 3);
    ( "config json camelCase keys",
      startup_config_json ~app_server_version:"0.0.0" ~requirements_json:"null"
      = "{\"appServerVersion\":\"0.0.0\",\"configRequirements\":\
         {\"supportsIndependentSpeedModes\":true,\"requirements\":null}}" );
  ]
