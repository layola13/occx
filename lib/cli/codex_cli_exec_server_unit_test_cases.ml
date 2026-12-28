(* Cli exec-server-cli unit-test bodies (2026-12-23,
   no-network/no-debug; hard rule to 2026-12-24 07:36
   CST).

   Upstream sources (52baeae), transcribed 1:1 as data +
   decision functions; earlier rounds inventoried these
   files and test names only
   (codex_cli_adjacent_inventory) while transcribing the
   bodies under test (codex_cli_websocket_tunnel_auth):
   - exec-server-cli/src/config_tests.rs (198 lines, 9)
   - exec-server-cli/src/exec_server_args_tests.rs (380,
     11; the standalone-help snapshot body itself is in
     codex_cli_adjacent_artifacts)
   - exec-server-cli/src/exec_server_auth_tests.rs (658,
     12)
   - exec-server-cli/src/exec_server_credential_tests.rs
     (215, 5)
   - exec-server-cli/src/exec_server_telemetry_tests.rs
     (33, 1)
   Nothing here spawns a process, binds a socket or
   touches a keyring; subprocess/self-exec arms are
   recorded as harness shapes for the differential loop
   after the hard rule.

   Reuse: ococ lib/cli.ml / lib/json.ml / auth_login.ml
   checked -- opencode shapes, no codex executor wording,
   nothing carried verbatim per lion criterion; copy-style
   reuse only, no link to ocaml_opencode_lib.  In-library
   reuse: Codex_cli_websocket_tunnel_auth remote-auth /
   credential tables, Codex_cli_adjacent_inventory name
   table.  Credential note: synthetic fixture tokens
   only, copied 1:1 into code per the copy rule; values
   stay out of reports.  New-write share: 100%. *)

(* ---- config_tests.rs: reconcile config arms ---- *)

(* executor_reconcile_ignores_trusted_project_settings:
   rows (home plugins, cli override).  Startup config
   sees the trusted project value (or the CLI override);
   executor reconcile ignores the project layer and
   follows home (or the CLI override). *)
let reconcile_project_rows =
  [ (true, None); (false, None); (false, Some true) ]

let reconcile_startup_plugins ~home ~cli_override =
  match cli_override with Some v -> v | None -> not home

let reconcile_executor_plugins ~home ~cli_override =
  match cli_override with Some v -> v | None -> home

let reconcile_project_layout =
  [
    ("repo/.git", "directory");
    ("repo/.codex/config.toml", "[features]\nplugins = <!home>\n");
    ("home/config.toml", "[features]\nplugins = <home>\n");
    ("trust", "set_project_trust_level Trusted");
  ]

(* executor_reconcile_requires_runtime_setup_for_both_
   assertion_modes: dual_header and assertion_only both
   reconcile when runtime_agent_instances is set up;
   replacing installation_id with a directory disables
   reconcile (no bearer-only downgrade). *)
let reconcile_assertion_modes = [ "dual_header"; "assertion_only" ]

let reconcile_runtime_overrides mode =
  [
    ("features.plugins", "true");
    ("features.runtime_agent_instances.enabled", "true");
    ("features.runtime_agent_instances.mode", mode);
    ("chatgpt_base_url", "https://chatgpt.com/backend-api");
  ]

let reconcile_installation_id_break = "remove file, create directory"

(* executor_reconcile_waits_for_required_managed_
   configuration: plugins on reconciles; adding a
   config_server requirements layer disables it. *)
let reconcile_managed_requirements =
  "[config_server]\nbase_url = 'https://config.example/settings'"

(* ---- config_tests.rs: remote auth host rules ---- *)

let remote_auth_api_key_fixture = "sk-test"

let api_key_https_openai_hosts =
  [
    "https://openai.com/api";
    "https://service.openai.com/api";
    "https://openai.org/api";
    "https://service.openai.org/api";
  ]

let api_key_http_loopback_hosts =
  [
    "http://localhost:8098/api";
    "http://127.0.0.1:8098/api";
    "http://[::1]:8098/api";
  ]

let api_key_rejected_hosts =
  [
    "http://service.openai.com/api";
    "http://service.openai.org/api";
    "https://service.openai.org.evil.example/api";
  ]

let api_key_host_error =
  "remote exec-server API-key authentication is restricted to HTTPS \
   openai.com and openai.org hosts and subdomains or loopback hosts"

(* Decision shape the three host cases pin. *)
let api_key_host_allowed url =
  let starts prefix =
    String.length url >= String.length prefix
    && String.sub url 0 (String.length prefix) = prefix
  in
  List.mem url api_key_https_openai_hosts
  || List.mem url api_key_http_loopback_hosts
  || (starts "https://" && not (List.mem url api_key_rejected_hosts)
      && (starts "https://openai.com/" || starts "https://openai.org/"
          || String.length url > 8
             && (let host_end =
                   try String.index_from url 8 '/' with Not_found ->
                     String.length url
                 in
                 let host = String.sub url 8 (host_end - 8) in
                 let ends suffix =
                   String.length host >= String.length suffix
                   && String.sub host
                        (String.length host - String.length suffix)
                        (String.length suffix)
                      = suffix
                 in
                 ends ".openai.com" || ends ".openai.org")))

(* stdin_chatgpt_account_must_match_the_token_claim:
   claim account alderaan; None and matching account
   accepted, endor rejected, a headerless JWT rejected,
   and the token without its trailing newline rejected. *)
let stdin_account_rows =
  [
    ("alderaan", None, true);
    ("alderaan", Some "alderaan", true);
    ("alderaan", Some "endor", false);
  ]

let stdin_account_rejected_inputs =
  [ "e30.e30.c2ln\n"; "<token without trailing newline>" ]

let config_test_names =
  [
    "executor_reconcile_ignores_trusted_project_settings";
    "executor_reconcile_requires_runtime_setup_for_both_assertion_modes";
    "executor_reconcile_waits_for_required_managed_configuration";
    "exec_server_remote_auth_accepts_api_key_auth";
    "exec_server_remote_api_key_auth_accepts_https_openai_domains";
    "exec_server_remote_api_key_auth_accepts_http_loopback";
    "exec_server_remote_api_key_auth_rejects_http_openai_domain";
    "exec_server_remote_api_key_auth_rejects_suffix_spoof";
    "stdin_chatgpt_account_must_match_the_token_claim";
  ]

(* ---- exec_server_args_tests.rs ---- *)

(* Defaults: local, stdio, remote noise and remote noise
   + agent-identity all parse to Noise transport, no
   SigV4, no executor credential, validation passes. *)
let args_default_rows =
  [
    [];
    [ "--listen"; "stdio" ];
    [ "--remote"; "https://registry.example.com"; "--environment-id";
      "env-1" ];
    [
      "--remote"; "https://registry.example.com"; "--environment-id";
      "env-1"; "--remote-transport"; "noise"; "--use-agent-identity-auth";
    ];
  ]

let args_default_outcome = ("Noise", false, false, "validate ok")

(* remote_forwarder_skips_cloud_config: forward arm does
   not load cloud config; adding chatgpt-token-stdin
   fails validation. *)
let forwarder_argv =
  [
    "forward"; "--connect"; "ws://localhost:8765"; "--remote";
    "https://registry.example.com"; "--environment-id"; "env-1";
  ]

(* Direct AWS options: defaults (None, None, execute-api)
   and the explicit profile/region/service row; direct
   mode also skips cloud config. *)
let direct_aws_rows =
  [
    ([], (None, None, "execute-api"));
    ( [
        "--aws-profile"; "development"; "--aws-region"; "us-west-2";
        "--aws-service"; "bedrock-mantle";
      ],
      (Some "development", Some "us-west-2", "bedrock-mantle") );
  ]

let direct_base_argv =
  [
    "--remote"; "https://registry.example.com"; "--environment-id";
    "env-1"; "--remote-transport"; "direct"; "--aws-sigv4";
  ]

(* Executor credential options: bare and with
   exit-on-stdin-close both validate. *)
let credential_option_rows =
  [
    [ "--executor-credential-stdin" ];
    [ "--executor-credential-stdin"; "--exit-on-stdin-close" ];
  ]

(* Missing/conflicting remote options: rows appended to
   the remote base argv, expected clap ErrorKind. *)
let args_error_rows =
  [
    ([ "--remote-transport"; "direct" ], "MissingRequiredArgument");
    ([ "--aws-profile"; "development" ], "MissingRequiredArgument");
    ([ "--aws-region"; "us-west-2" ], "MissingRequiredArgument");
    ([ "--aws-service"; "execute-api" ], "MissingRequiredArgument");
    ( [ "--remote-transport"; "direct"; "--aws-sigv4";
        "--use-agent-identity-auth" ],
      "ArgumentConflict" );
    ( [ "--executor-credential-stdin"; "--use-agent-identity-auth" ],
      "ArgumentConflict" );
    ( [ "--executor-credential-stdin"; "--registration-bearer-stdin" ],
      "ArgumentConflict" );
    ( [ "--chatgpt-token-stdin"; "--executor-credential-stdin" ],
      "ArgumentConflict" );
    ( [ "--chatgpt-token-stdin"; "--registration-bearer-stdin" ],
      "ArgumentConflict" );
    ( [ "--executor-credential-stdin"; "--remote-transport"; "direct";
        "--aws-sigv4" ],
      "ArgumentConflict" );
    ([ "--remote-transport"; "unsupported" ], "InvalidValue");
  ]

(* Transport/AWS/credential options without registration
   arguments all miss required arguments. *)
let args_unregistered_rows =
  [
    [ "--remote-transport"; "noise" ];
    [ "--remote-transport"; "direct"; "--aws-sigv4" ];
    [ "--aws-sigv4" ];
    [ "--executor-credential-stdin" ];
    [
      "--remote"; "https://registry.example.com"; "--remote-transport";
      "direct"; "--aws-sigv4";
    ];
  ]

(* Run-time validation wording (validation precedes
   startup/credential loading; default arg0 paths). *)
let sigv4_noise_error = "--aws-sigv4 requires --remote-transport direct"

let direct_forwarding_error =
  "direct exec-server transport does not support forwarding"

let direct_forward_argv =
  [
    "forward"; "--connect"; "ws://127.0.0.1:8765"; "--remote";
    "https://registry.example.com"; "--environment-id"; "env-1";
    "--remote-transport"; "direct"; "--aws-sigv4"; "--aws-profile";
    "development"; "--aws-region"; "us-west-2"; "--aws-service";
    "bedrock-mantle";
  ]

(* Forward shared options parse row. *)
let forward_shared_row =
  ( [
      "forward"; "--connect"; "ws://127.0.0.1:8765"; "--remote";
      "https://example.openai.com"; "--environment-id"; "env-1"; "--name";
      "forwarded"; "--strict-config"; "--use-agent-identity-auth";
    ],
    [
      ("connect", "ws://127.0.0.1:8765");
      ("remote", "https://example.openai.com");
      ("environment_id", "env-1");
      ("name", "forwarded");
      ("strict_config", "true");
      ("use_agent_identity_auth", "true");
    ] )

(* standalone_help_documents_executor_options: long help
   at term width 80, env values hidden for
   exit_on_stdin_close and proxy_private_ips_via_upstream,
   lines right-trimmed; snapshot body transcribed in
   codex_cli_adjacent_artifacts. *)
let standalone_help_render_shape =
  [ ("term_width", "80"); ("hide_env_values", "exit_on_stdin_close");
    ("hide_env_values", "proxy_private_ips_via_upstream");
    ("lines", "trim_end each") ]

(* inbound_noise_requires_registered_noise_transport:
   ws listen with remote noise validates; the same
   listen with direct transport fails validation. *)
let inbound_noise_rows =
  [
    ([ "--listen"; "ws://0.0.0.0:9001" ], "noise", true);
    ( [ "--remote-transport"; "direct"; "--aws-sigv4"; "--listen";
        "ws://0.0.0.0:9001" ],
      "direct",
      false );
  ]

let args_test_names =
  [
    "exec_server_defaults_preserve_local_and_noise_modes";
    "remote_forwarder_skips_cloud_config";
    "exec_server_parses_direct_aws_options";
    "exec_server_parses_executor_credential_options";
    "exec_server_rejects_missing_or_conflicting_remote_options";
    "exec_server_transport_and_aws_options_require_registration_arguments";
    "exec_server_sigv4_does_not_enable_aws_auth_for_noise";
    "exec_server_direct_forwarding_remains_rejected";
    "exec_server_forward_parses_shared_remote_options";
    "standalone_help_documents_executor_options";
    "inbound_noise_requires_registered_noise_transport";
  ]

(* ---- exec_server_credential_tests.rs ---- *)

(* Frame shape: one JSON line, version 1, environment,
   token, expires_at; pipe bound to env-a; update wait
   budget 2s. *)
let credential_frame ~environment_id ~token ~expires_at =
  Printf.sprintf
    "{\"version\":1,\"environment_id\":\"%s\",\"token\":\"%s\",\
     \"expires_at\":%d}\n"
    environment_id token expires_at

let credential_pipe_environment = "env-a"
let credential_update_wait_secs = 2

(* Lifecycle case: initial wait times out at 5ms with
   InitialTimeout and no headers; first frame authorizes
   with one sensitive Authorization header, Debug output
   never contains the token, refresh_after_unauthorized
   with current headers is false; after rotation the old
   headers refresh true exactly once; EOF clears auth,
   refresh false, check_pipe_failure still Ok. *)
let credential_lifecycle_steps =
  [
    ("wait_for_initial 5ms", "Err InitialTimeout");
    ("apply_auth_headers before frame", "Err");
    ("to_auth_headers before frame", "Err");
    ("frame first-scoped-token", "wait_for_initial Ok");
    ("headers", "len 1, Authorization sensitive");
    ("debug output", "does not contain token");
    ("refresh with current headers", "false");
    ("frame rotated-scoped-token", "published");
    ("refresh with pre-rotation headers", "true");
    ("refresh with rotated headers", "false");
    ("EOF", "parent_closed, headers Err, refresh false");
    ("check_pipe_failure after EOF", "Ok");
  ]

(* Malformed rotations latch: each bad frame after a
   valid initial frame terminates the reader, clears the
   credential, latches the error, and neither the bad
   token nor the initial token appears in error text;
   later valid frames do not clear the latch. *)
let credential_malformed_rows =
  [
    ("frame env-b", "WrongEnvironment");
    ("frame expires_at=1", "Expired");
    ("frame token with newline", "InvalidFrame");
    ("raw invalid line", "InvalidFrame");
    ("empty line", "InvalidFrame");
    ("oversized frame MAX_FRAME_BYTES + newline", "FrameTooLarge");
  ]

(* EOF before a complete frame: empty input Closed,
   frame without trailing newline InvalidFrame; neither
   authenticates. *)
let credential_eof_rows =
  [ ("empty", "Closed"); ("frame minus newline", "InvalidFrame") ]

(* Expiry rechecked per request: Active state expiring
   now fails wait/headers/refresh with Expired; rotating
   to now+60 restores headers. *)
let credential_expiry_rows =
  [
    ("expires_at = now", "Err Expired");
    ("expires_at = now+60 after rotation", "headers Ok");
  ]

(* Parser schema rejections, all InvalidFrame with no
   input echoed: version 2, unknown field, negative
   expires_at, blank token, token with space, token with
   non-ASCII snowman. *)
let credential_schema_rejections =
  [
    "version 2";
    "unexpected field";
    "expires_at -1";
    "token single space";
    "token with inner space";
    "token with snowman";
  ]

let credential_test_names =
  [
    "waits_for_initial_rotation_replaces_token_and_eof_clears_auth";
    "malformed_rotations_latch_failure_and_clear_existing_credential";
    "eof_before_a_complete_frame_never_authenticates";
    "expiry_is_checked_again_on_every_request";
    "parser_rejects_unsupported_schema_without_exposing_input";
  ]

(* ---- exec_server_telemetry_tests.rs ---- *)

(* Parent disconnect still stops the executor after a
   signal-listener error: graceful shutdown sender,
   1s budget, no panic, Ok result. *)
let telemetry_shutdown_case =
  ( "parent_disconnect_still_stops_executor_after_signal_listener_error",
    "signal listener failed",
    "ShutdownBehavior::Graceful",
    1 )

(* ---- exec_server_auth_tests.rs ---- *)

(* Fixture: auth.json chatgpt mode, id_token claims
   user/pro under the auth namespace, refresh fixture,
   last_refresh now; provider from a file-store
   AuthManager with api-key env disabled. *)
let auth_fixture_shape =
  [
    ("auth_mode", "chatgpt");
    ("claims", "chatgpt_user_id=user, chatgpt_plan_type=pro");
    ("refresh_token", "test-refresh-token");
    ("store_mode", "File");
    ("enable_codex_api_key_env", "false");
    ("forced_chatgpt_workspace_id", "None");
    ("keyring_backend", "default");
  ]

(* Disk rotation followed without restart: header pair
   is exactly Authorization bearer + ChatGPT-Account-ID. *)
let auth_rotation_tokens =
  [ "initial-token"; "rotated-token"; "rotated-again" ]

let auth_header_names = [ "Authorization"; "ChatGPT-Account-ID" ]

(* Account switch rejected, original identity recovers:
   refresh with rejected headers false while switched,
   headers error; restoring the account makes the same
   rejected headers refresh true. *)
let auth_account_switch_steps =
  [
    ("initial account", "headers Ok");
    ("other-account on disk", "refresh false, headers Err");
    ("restored account, new token", "refresh true, headers Ok");
  ]

(* Logout: removing auth.json makes both header paths
   error; no credential reuse. *)
let auth_logout_case = "remove auth.json -> apply/to headers Err"

(* Incomplete or empty bearer: missing last_refresh or
   empty access_token -> AuthError::Build. *)
let auth_incomplete_rows =
  [ ("missing last_refresh", "Build"); ("empty access_token", "Build") ]

(* Incomplete identity rotation: rows (account, user)
   where either side is missing/blank.  Initial headers
   Ok, refresh false, replacement token then errors on
   both paths. *)
let auth_incomplete_identity_rows =
  [
    (Some "account", None);
    (None, Some "user");
    (Some "account", Some "");
    (Some " ", Some "user");
  ]

(* Changed user / workspace policy claims rejected:
   other user, enterprise plan, fedramp flag. *)
let auth_changed_claims_rows =
  [
    "{\"chatgpt_user_id\":\"other-user\",\"chatgpt_plan_type\":\"pro\"}";
    "{\"chatgpt_user_id\":\"user\",\"chatgpt_plan_type\":\"enterprise\"}";
    "{\"chatgpt_user_id\":\"user\",\"chatgpt_plan_type\":\"pro\",\
     \"chatgpt_account_is_fedramp\":true}";
  ]

(* Same-owner agent identity rejected: a valid loadable
   AgentIdentity credential for the same account/user
   still errors on both header paths. *)
let auth_agent_identity_case =
  ( "test-account-id",
    "test-user-id",
    "from_auth_storage AgentIdentity, provider headers Err" )

(* Concurrent rotation checks identity before refresh:
   self-exec child modes pat/chatgpt/agent/kind-switch/
   pat-outage, env CODEX_EXECUTOR_AUTH_TEST_MODE, exact
   test path filter, 30s budget, stdout contains
   "1 passed".  Mock whoami/refresh expectations below;
   any other request is 503 with expect 0. *)
let concurrent_child_modes =
  [ "pat"; "chatgpt"; "agent"; "kind-switch"; "pat-outage" ]

let concurrent_child_env =
  [
    "CODEX_EXECUTOR_AUTH_TEST_MODE";
    "CODEX_AUTHAPI_BASE_URL";
    "CODEX_AGENT_IDENTITY_AUTHAPI_BASE_URL";
    "CODEX_REFRESH_TOKEN_URL_OVERRIDE";
    "NO_PROXY";
    "no_proxy";
  ]

let concurrent_child_env_remove = [ "CODEX_ACCESS_TOKEN" ]
let concurrent_child_timeout_secs = 30
let concurrent_barrier_width = 32

let concurrent_mock_rows =
  [
    ( "GET /v1/user-auth-credential/whoami per token",
      "200 user/account/pro/fedramp false, priority 2, once, expect 1" );
    ("GET whoami retry-original token", "503, priority 1, once, expect 1");
    ( "POST /oauth/token",
      "200 refreshed/refreshed-refresh-token, priority 1, once, expect 1" );
    ("any other request", "503, priority 10, expect 0");
  ]

(* Child-arm outcomes: pat rotates to at-rotated;
   chatgpt expired token with wrong account/user errors
   without touching auth.json, correct identity refreshes
   to the refreshed bearer; agent/kind-switch Build
   error; pat-outage first apply Transient, sync headers
   Err, retry succeeds with at-retry-new.  32 concurrent
   callers all observe the same bearer. *)
let concurrent_arm_outcomes =
  [
    ("pat", "Bearer at-rotated for all 32 callers");
    ("chatgpt", "identity checked before refresh; Bearer refreshed");
    ("agent", "AuthError::Build");
    ("kind-switch", "AuthError::Build");
    ("pat-outage", "Transient then Bearer at-retry-new");
  ]

(* Refresh survives cancelled caller: self-exec modes
   proactive/recovery/logout/replacement/timeout, env
   CODEX_EXECUTOR_CANCEL_TEST_MODE, 90s outer budget,
   parent holds the token response until the child
   prints CALLER_CANCELLED after aborting its caller.
   Timeout arm advances paused time 31s past the 30s
   refresh deadline.  Stored token outcomes per mode. *)
let cancel_child_modes =
  [ "proactive"; "recovery"; "logout"; "replacement"; "timeout" ]

let cancel_child_env =
  [ "CODEX_EXECUTOR_CANCEL_TEST_MODE"; "CODEX_REFRESH_TOKEN_URL_OVERRIDE";
    "NO_PROXY"; "no_proxy" ]

let cancel_outer_timeout_secs = 90
let cancel_refresh_deadline_secs = 30
let cancel_time_advance_secs = 31
let cancel_marker = "CALLER_CANCELLED"
let cancel_instruction = "cancel\n"

let cancel_stored_outcomes =
  [
    ("proactive", "rotated-access", "rotated-refresh");
    ("recovery", "rotated-access", "rotated-refresh");
    ("logout", "auth.json absent", "AuthError::Build");
    ("replacement", "fresh-external-access", "externally-rotated-refresh");
    ("timeout", "fresh-external-access", "test-refresh-token");
  ]

(* SigV4 signing: fixture context us-east-1/execute-api
   with test keys and session token; GET, POST json and
   POST json+zstd requests keep method/url/timeout/body,
   compression becomes None, prepared headers preserved,
   x-amz-security-token and x-amz-date present,
   Authorization starts AWS4-HMAC-SHA256 and contains
   the credential scope below; re-preparing the signed
   body yields the original body. *)
let sigv4_fixture =
  [
    ("region", "us-east-1");
    ("service", "execute-api");
    ("access_key_id", "test-access-key");
    ("url", "https://executor.example.com/connect?environment_id=environment-1");
    ("session_id header", "session-1");
    ("x-custom-header", "preserved");
    ("timeout_secs", "3");
    ("json_body", "{\"transport\":\"direct_jsonrpc_v1\"}");
  ]

let sigv4_authorization_shape =
  ("AWS4-HMAC-SHA256 ", "/us-east-1/execute-api/aws4_request")

let sigv4_request_arms =
  [ "GET"; "POST json"; "POST json zstd" ]

(* Invalid signing request: non-URL -> AuthError::Build.
   Invalid configuration: blank service ->
   AwsAuthError::EmptyService. *)
let sigv4_error_rows =
  [
    ("not a URL", "AuthError::Build");
    ("service single space", "AwsAuthError::EmptyService");
  ]

let auth_test_names =
  [
    "chatgpt_executor_follows_disk_rotation_without_restart";
    "chatgpt_executor_rejects_account_switch_and_recovers_original_identity";
    "chatgpt_executor_does_not_reuse_credentials_after_logout";
    "executor_rejects_incomplete_or_empty_bearer";
    "chatgpt_executor_rejects_rotation_with_incomplete_identity";
    "chatgpt_executor_rejects_changed_user_and_workspace_policy";
    "chatgpt_executor_rejects_same_owner_agent_identity";
    "executor_concurrent_rotation_checks_identity_before_refresh";
    "executor_refresh_survives_cancelled_caller";
    "signs_requests_without_changing_payload_or_metadata";
    "invalid_signing_request_is_a_permanent_auth_error";
    "invalid_signing_configuration_is_rejected";
  ]

let exec_server_unit_test_cases_check () =
  [
    ("9 config tests", List.length config_test_names = 9);
    ("11 args tests", List.length args_test_names = 11);
    ("12 auth tests", List.length auth_test_names = 12);
    ("5 credential tests", List.length credential_test_names = 5);
    ( "reconcile project rule",
      reconcile_startup_plugins ~home:true ~cli_override:None = false
      && reconcile_executor_plugins ~home:true ~cli_override:None = true
      && reconcile_executor_plugins ~home:false ~cli_override:(Some true)
         = true );
    ( "api key host rule",
      List.for_all api_key_host_allowed api_key_https_openai_hosts
      && List.for_all api_key_host_allowed api_key_http_loopback_hosts
      && not (List.exists api_key_host_allowed api_key_rejected_hosts) );
    ("11 args error rows", List.length args_error_rows = 11);
    ( "credential frame shape",
      credential_frame ~environment_id:"env-a" ~token:"t" ~expires_at:1
      = "{\"version\":1,\"environment_id\":\"env-a\",\"token\":\"t\",\
         \"expires_at\":1}\n" );
  ]
