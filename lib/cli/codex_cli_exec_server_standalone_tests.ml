(* Cli exec-server standalone integration-test bodies
   (2026-12-23, no-network/no-debug; hard rule to
   2026-12-24 07:36 CST).

   Upstream sources (52baeae), transcribed 1:1 as data +
   decision functions; earlier rounds inventoried the
   files and test names only
   (codex_cli_adjacent_inventory):
   - exec-server-cli/tests/standalone.rs (261 lines, 3
     tokio tests): shipped executor through its public
     stdio interface, including child re-exec.
   - exec-server-cli/tests/plugin_reconcile.rs (192, 3
     tokio tests): which registered executors expose
     plugin/reconcile and which login they use.
   Nothing here spawns a process or a mock server; replay
   is differential-round work after the hard rule.  The
   executor/relay bodies are appserver-track; argv, env,
   wire frames, mock expectations and assertions are the
   cli partition's observable contract.

   Reuse: ococ lib/cli.ml / lib/json.ml / sqrequest
   checked -- opencode/Bun shapes, no codex executor
   wording, nothing carried verbatim per lion criterion;
   copy-style reuse only, no link to ocaml_opencode_lib.
   In-library reuse: Codex_cli_websocket_tunnel_auth
   standalone entry plan, Codex_cli_adjacent_inventory
   test-name table.  Credential note: upstream fixtures
   are synthetic placeholders only; env names transcribed,
   no real credential value exists upstream or here.
   New-write share: 100% (fixture bytes copied 1:1). *)

(* ---- shared harness shape ---- *)

type spawn_plan = {
  sp_binary : string; (* cargo_bin name *)
  sp_args : string list;
  sp_env : (string * string) list;
  sp_env_remove : string list;
  sp_stdin : string; (* piped | inherit | null *)
  sp_stdout : string;
  sp_stderr : string;
  sp_kill_on_drop : bool;
  sp_current_dir : string option;
}

let executor_spawn args =
  {
    sp_binary = "codex-exec-server";
    sp_args = args;
    sp_env = [ ("CODEX_HOME", "<tempdir>") ];
    sp_env_remove = [];
    sp_stdin = "piped";
    sp_stdout = "piped";
    sp_stderr = "piped";
    sp_kill_on_drop = true;
    sp_current_dir = None;
  }

(* background_command wraps every spawn in both files. *)
let spawn_wrapper = "codex_utils_process::background_command"

(* ---- standalone.rs: registration bearer arms ---- *)

let registration_stdin_placeholder = "registration-placeholder\n"

(* registration_bearer_rejects_plaintext_remote_registry:
   plaintext non-loopback registry + bearer on stdin ->
   nonzero exit, stderr contains the https wording. *)
let plaintext_registry_case =
  {
    (executor_spawn
       [
         "--remote";
         "http://registry.example.invalid";
         "--environment-id";
         "test";
         "--registration-bearer-stdin";
       ])
    with
    sp_stdout = "inherit"
  }

let plaintext_registry_stderr_substring =
  "requires https for non-loopback endpoints"

(* registration_uses_its_bearer_before_and_after_desktop_
   sign_in: two auth.json arms (no account / signed-in
   account); in both, registration carries the stdin
   bearer, not the desktop access token. *)
type desktop_sign_in_arm = {
  dsa_access_token : string;
  dsa_account_id : string option;
}

let desktop_sign_in_arms =
  [
    { dsa_access_token = "access_token_initial"; dsa_account_id = None };
    {
      dsa_access_token = "signed-in-token";
      dsa_account_id = Some "desktop-account";
    };
  ]

(* auth.json fixture shape written per arm.  The id_token
   is the upstream unsigned synthetic JWT fixture. *)
let desktop_auth_json arm =
  Printf.sprintf
    "{\"auth_mode\":\"chatgpt\",\"tokens\":{\"id_token\":\
     \"eyJhbGciOiJub25lIn0.e30.signature\",\"access_token\":\"%s\",\
     \"refresh_token\":\"refresh_token\",\"account_id\":%s}}"
    arm.dsa_access_token
    (match arm.dsa_account_id with
     | None -> "null"
     | Some id -> Printf.sprintf "\"%s\"" id)

(* Mock registry: POST register expects the registration
   bearer header; the returned relay URL is the registry
   URI with http:// replaced by ws:// plus /relay, and a
   scoped GET /relay mock answering 403 expect(1) proves
   the executor accepted registration by connecting. *)
type mock_expectation = {
  me_method : string;
  me_path : string;
  me_headers : (string * string) list;
  me_status : int;
  me_body_json : string option;
  me_expect : int option;
  me_priority : int option;
}

let register_mock relay_url =
  {
    me_method = "POST";
    me_path = "/cloud/environment/test/register";
    me_headers =
      [ ("Authorization", "Bearer registration-placeholder") ];
    me_status = 200;
    me_body_json =
      Some
        (Printf.sprintf
           "{\"environment_id\":\"test\",\"url\":\"%s\",\
            \"security_profile\":\"noise_hybrid_ik_v1\",\
            \"executor_registration_id\":\"registration-1\"}"
           relay_url);
    me_expect = None;
    me_priority = None;
  }

let relay_probe_mock =
  {
    me_method = "GET";
    me_path = "/relay";
    me_headers = [];
    me_status = 403;
    me_body_json = None;
    me_expect = Some 1;
    me_priority = None;
  }

let relay_url_of_registry registry_uri =
  (* replacen("http://", "ws://", 1) ^ "/relay" *)
  let prefix = "http://" in
  if
    String.length registry_uri >= String.length prefix
    && String.sub registry_uri 0 (String.length prefix) = prefix
  then
    "ws://"
    ^ String.sub registry_uri (String.length prefix)
        (String.length registry_uri - String.length prefix)
    ^ "/relay"
  else registry_uri ^ "/relay"

let registration_spawn registry_uri =
  executor_spawn
    [ "--remote"; registry_uri; "--environment-id"; "test";
      "--registration-bearer-stdin" ]

(* Relay wait budget 15s; on linux the executor's
   /proc/<pid>/environ must be PermissionDenied (the
   registration bearer must not leak via environ). *)
let relay_wait_timeout_secs = 15
let linux_environ_expectation = ("PermissionDenied", "/proc/<pid>/environ")

(* ---- standalone.rs: initialize / helpers ---- *)

(* --version: success, stdout exactly
   "codex-exec-server <CARGO_PKG_VERSION>\n". *)
let version_stdout package_version =
  Printf.sprintf "codex-exec-server %s\n" package_version

(* Sandbox arms: non-unix only the unsandboxed case; unix
   adds a read-only profile with a Deny entry for
   hidden.txt when system_bwrap_warning is None, else
   eprintln the unavailable line and skip the arm.  The
   restricted read forces fs/readFile through the
   filesystem helper re-exec. *)
let sandbox_unavailable_line =
  "sandbox case unavailable: system bubblewrap cannot run"

type sandbox_arm = Unsandboxed | Read_only_with_hidden_deny

let sandbox_arms ~unix ~bwrap_available =
  if not unix then [ Unsandboxed ]
  else if bwrap_available then [ Unsandboxed; Read_only_with_hidden_deny ]
  else [ Unsandboxed ]

let hidden_file_fixture = ("hidden.txt", "private")
let readable_file_fixture = ("readable.txt", "ok")
let readable_file_base64 = "b2s="

(* stdio session frames in order.  initialize id 1 with
   clientName standalone-test; response id 1, result.
   sessionId a string, environmentInfo without a
   pluginReconcile capability and executorVersion =
   CARGO_PKG_VERSION.  initialized + environment/info
   id 2 echoes the same environment object.  plugin/
   reconcile id 5 is -32601 on the standalone executor.
   fs/readFile id 3 returns dataBase64 of "ok".
   process/start id 4 runs the platform argv; exit code
   7 unsandboxed / 0 sandboxed on non-windows (touch
   forbidden succeeds only without the sandbox), 0 on
   windows.  EOF on stdin -> child exits success. *)
let stdio_request_frames cwd_uri file_uri sandbox_json =
  [
    "{\"id\":1,\"method\":\"initialize\",\"params\":{\"clientName\":\
     \"standalone-test\"}}";
    "{\"method\":\"initialized\",\"params\":{}}";
    "{\"id\":2,\"method\":\"environment/info\",\"params\":{}}";
    "{\"id\":5,\"method\":\"plugin/reconcile\",\"params\":{}}";
    Printf.sprintf
      "{\"id\":3,\"method\":\"fs/readFile\",\"params\":{\"path\":\"%s\",\
       \"sandbox\":%s}}"
      file_uri sandbox_json;
    Printf.sprintf
      "{\"id\":4,\"method\":\"process/start\",\"params\":{\
       \"processId\":\"standalone-process\",\"cwd\":\"%s\",\"sandbox\":%s,\
       \"env\":{\"PATH\":\"<PATH>\"},\"tty\":false,\"pipeStdin\":false,\
       \"arg0\":null}}"
      cwd_uri sandbox_json;
  ]

let reconcile_standalone_error_code = -32601

let process_argv ~windows =
  if windows then [ "cmd.exe"; "/C"; "exit 0" ]
  else
    [ "/bin/sh"; "-c"; "if touch forbidden 2>/dev/null; then exit 7; fi" ]

let process_expected_exit ~windows arm =
  if windows then 0
  else match arm with Unsandboxed -> 7 | Read_only_with_hidden_deny -> 0

(* The process loop reads lines until both the id-4
   response (no error member) and a process/exited
   notification with params.exitCode have been seen;
   every line is kept for the failure message. *)
let process_loop_condition ~started ~exit_code_seen =
  started && exit_code_seen

(* ---- plugin_reconcile.rs: login fixture ---- *)

(* write_login: id_token claims under the auth namespace
   (account/user/plan pro) or empty claims without an
   account; auth.json with last_refresh = now.  The JWT
   signing secret is an upstream test fixture; only its
   role is recorded here, the value stays out of reports
   per the copy rule (it is in the upstream source). *)
let login_claims account_id =
  match account_id with
  | Some id ->
      Printf.sprintf
        "{\"https://api.openai.com/auth\":{\"chatgpt_account_id\":\"%s\",\
         \"chatgpt_user_id\":\"user\",\"chatgpt_plan_type\":\"pro\"}}"
        id
  | None -> "{}"

let login_auth_json_shape =
  "{\"auth_mode\":\"chatgpt\",\"tokens\":{\"id_token\":\"<jwt>\",\
   \"access_token\":\"<token>\",\"refresh_token\":\"refresh_token\",\
   \"account_id\":<account-or-null>},\"last_refresh\":\"<now>\"}"

(* assert_inventory_auth: environment_info must report
   plugin_reconcile capability; reconcile issues exactly
   one GET installed-plugins request carrying the bearer,
   the product SKU header, and the account header iff an
   account id is present (absence asserted otherwise);
   response plugins [] with empty pagination. *)
let inventory_mock token account_id =
  {
    me_method = "GET";
    me_path = "/backend-api/ps/plugins/installed";
    me_headers =
      [ ("authorization", "Bearer " ^ token); ("oai-product-sku", "tpp") ]
      @ (match account_id with
         | Some id -> [ ("chatgpt-account-id", id) ]
         | None -> []);
    me_status = 200;
    me_body_json = Some "{\"plugins\":[],\"pagination\":{}}";
    me_expect = Some 1;
    me_priority = None;
  }

let inventory_account_header_absent_when_no_account = true

(* register(): config.toml fixture, registry mocks
   (register expect 1 + validate valid:true), executor
   spawn with token env removed, Noise rendezvous client
   through a relay proxy.  Executor exit before connect
   bails with the wording below. *)
let register_config_toml ~service_uri ~plugins =
  Printf.sprintf
    "chatgpt_base_url = \"%s/backend-api/\"\n\
     cli_auth_credentials_store = \"file\"\n\
     apps_mcp_product_sku = \"tpp\"\n\
     [features]\n\
     plugins = %s\n"
    service_uri
    (if plugins then "true" else "false")

let validate_mock =
  {
    me_method = "POST";
    me_path = "/cloud/environment/test/validate";
    me_headers = [];
    me_status = 200;
    me_body_json = Some "{\"valid\":true}";
    me_expect = None;
    me_priority = None;
  }

let register_spawn registry_uri =
  {
    (executor_spawn
       [ "--remote"; registry_uri; "--environment-id"; "test" ])
    with
    sp_env_remove = [ "CODEX_ACCESS_TOKEN"; "CODEX_API_KEY" ];
    sp_current_dir = Some "<home>";
    sp_stdout = "inherit";
    sp_stderr = "inherit";
  }

let executor_exited_before_connecting = "executor exited before connecting: "

(* NoiseRendezvousConnectArgs shape: empty http headers,
   ws listener URL, environment test, registration-1,
   executor public key from the registry, harness key
   authorization "test", generated harness identity,
   client name "test", TEST_TIMEOUT for connect and
   initialize, no resume session, ReqwestDefault proxy
   policy.  Relay frames proxied executor <-> harness. *)
let noise_connect_args_shape =
  [
    ("http_headers", "default");
    ("websocket_url", "ws://<listener-addr>");
    ("environment_id", "test");
    ("executor_registration_id", "registration-1");
    ("executor_public_key", "registered_executor_public_key(registry)");
    ("harness_key_authorization", "test");
    ("harness_identity", "NoiseChannelIdentity::generate()");
    ("client_name", "test");
    ("connect_timeout", "TEST_TIMEOUT");
    ("initialize_timeout", "TEST_TIMEOUT");
    ("resume_session_id", "None");
    ("http_client_factory", "OutboundProxyPolicy::ReqwestDefault");
  ]

(* ---- plugin_reconcile.rs: the three cases ---- *)

type reconcile_case = {
  rec_name : string;
  rec_login_token : string;
  rec_account_id : string option;
  rec_plugins_enabled : bool;
  rec_capability_expected : bool;
}

let reconcile_cases =
  [
    {
      rec_name = "managed_executor_uses_the_placeholder_without_an_account_id";
      rec_login_token = "access_token_placeholder";
      rec_account_id = None;
      rec_plugins_enabled = true;
      rec_capability_expected = true;
    };
    {
      rec_name = "executor_accepts_token_rotation_but_rejects_account_switches";
      rec_login_token = "original";
      rec_account_id = Some "account";
      rec_plugins_enabled = true;
      rec_capability_expected = true;
    };
    {
      rec_name = "registered_executor_hides_reconcile_when_plugins_are_disabled";
      rec_login_token = "login";
      rec_account_id = Some "account";
      rec_plugins_enabled = false;
      rec_capability_expected = false;
    };
  ]

(* Rotation arm sequence: original/account registers;
   rotated/account reconciles with the new bearer;
   other-token/other-account reconcile fails either as
   Disconnected (relay revoked first) or Server error
   with the wording below; the child stays alive and
   exactly one request reached the service in total. *)
let account_switch_error_message =
  "executor plugin account changed or is unavailable"

let account_switch_outcomes = [ "Disconnected"; "Server" ]
let account_switch_service_request_count = 1
let account_switch_child_still_running = true

let standalone_test_names =
  [
    "registration_bearer_rejects_plaintext_remote_registry";
    "registration_uses_its_bearer_before_and_after_desktop_sign_in";
    "standalone_initializes_reports_version_and_runs_helpers";
  ]

let plugin_reconcile_test_names =
  List.map (fun c -> c.rec_name) reconcile_cases

let exec_server_standalone_tests_check () =
  [
    ("3 standalone tests", List.length standalone_test_names = 3);
    ("3 reconcile tests", List.length plugin_reconcile_test_names = 3);
    ( "relay url rewrite",
      relay_url_of_registry "http://127.0.0.1:1234"
      = "ws://127.0.0.1:1234/relay" );
    ( "sandbox arms",
      sandbox_arms ~unix:true ~bwrap_available:true
      = [ Unsandboxed; Read_only_with_hidden_deny ]
      && sandbox_arms ~unix:false ~bwrap_available:true = [ Unsandboxed ] );
    ( "process exit arms",
      process_expected_exit ~windows:false Unsandboxed = 7
      && process_expected_exit ~windows:false Read_only_with_hidden_deny = 0
      && process_expected_exit ~windows:true Unsandboxed = 0 );
    ( "inventory account header",
      List.length (inventory_mock "t" (Some "a")).me_headers = 3
      && List.length (inventory_mock "t" None).me_headers = 2 );
    ( "stdio frames",
      List.length (stdio_request_frames "file:///tmp/" "file:///tmp/f" "null")
      = 6 );
  ]
