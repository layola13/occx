(* Cli integration-test bodies: the seven cli/tests files
   whose test names were inventoried by
   codex_cli_integration_tests but whose bodies had no
   executable transcription yet (2026-12-23, no-network /
   no-debug; hard rule to 2026-12-24 07:36 CST).

   Upstream sources (52baeae), transcribed 1:1 as data +
   decision functions; nothing here runs a process, a
   server or a database -- replay is differential-round
   work after the hard rule:
   - cli/tests/debug_models.rs (40 lines)
   - cli/tests/execpolicy.rs (119)
   - cli/tests/debug_clear_memories.rs (185)
   - cli/tests/exec_mcp_shutdown.rs (107, unix only)
   - cli/tests/rollout_trace.rs (352)
   - cli/tests/statsig_startup.rs (243)
   - cli/tests/app_server_daemon_windows.rs (126, windows)

   Reuse: ococ lib/cli.ml / lib/json.ml checked -- opencode
   has no codex integration-test harness shapes, nothing
   carried verbatim per lion criterion; copy-style reuse
   only, no link to ocaml_opencode_lib.  In-library reuse:
   Codex_cli_integration_tests inventory names.  Credential
   note: upstream fixtures use synthetic values only
   ("dummy", "fixture-token"); env *names* are transcribed,
   no real credential value exists upstream or here.  The
   Statsig client key is referenced by env name only --
   its value is a build-time input, never transcribed.
   New-write share: 100% (fixture bytes copied 1:1). *)

(* ---- shared harness shape ---- *)

type harness = {
  h_binary : string; (* cargo_bin name *)
  h_env : (string * string) list; (* set, in order *)
  h_env_remove : string list;
  h_args : string list;
  h_timeout_secs : int option;
}

let codex_home_harness args =
  {
    h_binary = "codex";
    h_env = [ ("CODEX_HOME", "<tempdir>") ];
    h_env_remove = [];
    h_args = args;
    h_timeout_secs = None;
  }

(* ---- debug_models.rs ---- *)

(* codex_command: cargo_bin("codex") + CODEX_HOME=tempdir.
   Both tests: status success, stdout parses as JSON,
   value["models"] is a non-empty array. *)
type debug_models_case = {
  dm_name : string;
  dm_args : string list;
  dm_bundled : bool;
  dm_requires_auth : bool;
}

let debug_models_cases =
  [
    {
      dm_name = "debug_models_bundled_prints_json";
      dm_args = [ "debug"; "models"; "--bundled" ];
      dm_bundled = true;
      dm_requires_auth = false;
    };
    {
      dm_name = "debug_models_default_prints_json_without_auth";
      dm_args = [ "debug"; "models" ];
      dm_bundled = false;
      dm_requires_auth = false;
    };
  ]

let debug_models_assertions =
  [
    "output.status.success()";
    "stdout is valid UTF-8";
    "stdout parses as serde_json::Value";
    "value[\"models\"].is_array()";
    "!value[\"models\"].as_array().is_empty()";
  ]

(* ---- execpolicy.rs ---- *)

(* Policy fixture written to <home>/rules/policy.rules;
   argv: execpolicy check --rules <path> git push origin
   main; expected stdout JSON below, byte shape pinned. *)
let execpolicy_policy_fixture justification =
  let base =
    "\nprefix_rule(\n    pattern = [\"git\", \"push\"],\n    \
     decision = \"forbidden\",\n"
  in
  match justification with
  | None -> base ^ ")\n"
  | Some text ->
      base ^ "    justification = \"" ^ text ^ "\",\n)\n"

let execpolicy_argv policy_path =
  [
    "execpolicy"; "check"; "--rules"; policy_path; "git"; "push";
    "origin"; "main";
  ]

let execpolicy_expected_json justification =
  let inner =
    "{\"prefixRuleMatch\":{\"matchedPrefix\":[\"git\",\"push\"],\
     \"decision\":\"forbidden\""
    ^ (match justification with
       | None -> ""
       | Some text -> ",\"justification\":\"" ^ text ^ "\"")
    ^ "}}"
  in
  "{\"decision\":\"forbidden\",\"matchedRules\":[" ^ inner ^ "]}"

let execpolicy_cases =
  [
    ("execpolicy_check_matches_expected_json", None);
    ( "execpolicy_check_includes_justification_when_present",
      Some "pushing is blocked in this repo" );
  ]

(* ---- debug_clear_memories.rs ---- *)

(* Fixture thread id and SQL seeds, verbatim shapes. *)
let clear_memories_thread_id = "00000000-0000-0000-0000-000000000123"

let clear_memories_stdout_marker = "Cleared memory state"

type clear_memories_case = {
  cm_name : string;
  cm_seed_state_db : bool;
  cm_seed_stage1 : bool;
  cm_seed_jobs : bool;
  cm_seed_memory_dir : bool;
  cm_delete_state_db : bool;
  cm_expect_state_db_absent : bool;
}

let clear_memories_cases =
  [
    {
      cm_name =
        "debug_clear_memories_resets_state_and_removes_memory_dir";
      cm_seed_state_db = true;
      cm_seed_stage1 = true;
      cm_seed_jobs = true;
      cm_seed_memory_dir = true;
      cm_delete_state_db = false;
      cm_expect_state_db_absent = false;
    };
    {
      cm_name =
        "debug_clear_memories_resets_memories_db_without_state_db";
      cm_seed_state_db = false;
      cm_seed_stage1 = true;
      cm_seed_jobs = false;
      cm_seed_memory_dir = false;
      cm_delete_state_db = true;
      cm_expect_state_db_absent = true;
    };
  ]

(* Seed rows: threads (source 'cli', sandbox 'read-only',
   approval 'on-request', memory_mode 'enabled'),
   stage1_outputs ('raw'/'summary'), jobs kinds below with
   retry_remaining 3; memories/memory_summary.md =
   "stale memory".  After `debug clear-memories`:
   stage1 count 0, memory job count 0, memory root exists
   and is empty (case 1), state db stays absent (case 2). *)
let clear_memories_job_kinds =
  [ "memory_stage1"; "memory_consolidate_global" ]

let clear_memories_postconditions =
  [
    "SELECT COUNT(*) FROM stage1_outputs = 0";
    "SELECT COUNT(*) FROM jobs WHERE kind = 'memory_stage1' OR \
     kind = 'memory_consolidate_global' = 0";
    "memory_root.exists() && read_dir(memory_root).count() = 0";
    "stdout contains \"Cleared memory state\"";
  ]

(* ---- exec_mcp_shutdown.rs (unix) ---- *)

(* Launcher: fork, parent exits at once; grandchild waits
   on a pipe for the group leader, connects back over TCP,
   then serves JSON-RPC on stdio.  Mode decides SIGTERM
   handling and the cleanup token sent before exit. *)
type mcp_shutdown_case = {
  ms_mode : string;
  ms_response : string; (* sse_completed | sse_failed *)
  ms_exit_code : int;
  ms_cleanup_token : string;
  ms_stderr_marker : string option;
  ms_mock_requests : string; (* empty | single *)
}

let mcp_shutdown_cases =
  [
    {
      ms_mode = "stubborn";
      ms_response = "sse_completed(resp_1)";
      ms_exit_code = 0;
      ms_cleanup_token = "";
      ms_stderr_marker = None;
      ms_mock_requests = "single";
    };
    {
      ms_mode = "stubborn";
      ms_response = "sse_failed(resp_1, invalid_prompt)";
      ms_exit_code = 1;
      ms_cleanup_token = "";
      ms_stderr_marker = None;
      ms_mock_requests = "single";
    };
    {
      ms_mode = "reject";
      ms_response = "sse_completed(resp_1)";
      ms_exit_code = 1;
      ms_cleanup_token = "drained";
      ms_stderr_marker =
        Some "required MCP servers failed to initialize: wrapped";
      ms_mock_requests = "empty";
    };
    {
      ms_mode = "disconnect";
      ms_response = "sse_completed(resp_1)";
      ms_exit_code = 0;
      ms_cleanup_token = "done";
      ms_stderr_marker = None;
      ms_mock_requests = "single";
    };
    {
      ms_mode = "graceful";
      ms_response = "sse_completed(resp_1)";
      ms_exit_code = 0;
      ms_cleanup_token = "done";
      ms_stderr_marker = None;
      ms_mock_requests = "single";
    };
  ]

let mcp_shutdown_harness mode port =
  {
    h_binary = "codex";
    h_env =
      [
        ("CODEX_HOME", "<tempdir>");
        ("CODEX_SQLITE_HOME", "<tempdir>");
        ("CODEX_API_KEY", "dummy");
        ("TOKIO_WORKER_THREADS", "2");
      ];
    h_env_remove = [ "CODEX_ACCESS_TOKEN" ];
    h_args = [ "exec"; "--ephemeral"; "--skip-git-repo-check"; "hello" ];
    h_timeout_secs = Some 30;
  }
  |> fun h ->
  ( h,
    Printf.sprintf
      "[mcp_servers.wrapped]\ncommand = \"python3\"\nargs = \
       [\"-c\", '''<LAUNCHER>''', \"%d\", \"%s\"]\nrequired = true"
      port mode )

(* Launcher protocol facts, in source order. *)
let mcp_launcher_facts =
  [
    "fork: parent _exit(0) immediately";
    "grandchild blocks reading pipe until group leader exits";
    "connects 127.0.0.1:<port> before serving";
    "mode != reject: SIGTERM ignored from the start";
    "initialize -> result protocolVersion echo, tools {}, \
     serverInfo test/1 (unless reject)";
    "tools/list -> result tools []";
    "other methods -> error -32601 method not found";
    "disconnect: closes stdout after tools/list reply";
    "reject: sleeps 0.05s, ignores SIGTERM, sends drained";
    "graceful|disconnect: sleeps 0.6s, sends done";
    "stubborn: blocks on socket recv (EOF ends it)";
    "accept timeout 5s; cleanup read timeout 5s";
    "feature McpConnectionSharing disabled in mock config";
  ]

(* ---- rollout_trace.rs ---- *)

type trace_case = {
  tc_name : string;
  tc_config : string;
  tc_expect : string list;
}

let rollout_trace_cases =
  [
    {
      tc_name = "enabled_recording_cannot_silently_fail_to_start";
      tc_config = "[rollout_trace]\nmax_payload_bytes = 64";
      tc_expect =
        [
          "trace root is a file -> thread/start error contains \
           \"failed to start rollout recording\"";
          "root replaced by dir -> same app-server starts, \
           exactly one bundle";
          "max_bytes = 1 -> error contains \"manifest exceeds \
           trace byte limit\"";
          "shutdown_gracefully success";
          "recording_status = ClosedWithPartialPayloads";
          "some payload capture = Truncated { retained_bytes: 64 }";
        ];
    };
    {
      tc_name = "accepted_output_survives_success_and_stream_failure";
      tc_config = "";
      tc_expect =
        [
          "4 arms: source_id Some(msg-original)|None x \
           response.completed|response.failed";
          "turn status Completed|Failed matches terminal event";
          "recording_status = Complete";
          "conversation_item_ids = request_item_ids + [output]";
          "execution status Completed|Failed on turn and call";
          "produced_by = [ProducerRef::Inference { call }]";
          "responses_item_id non-empty; equals source_id when set";
          "raw request payload bytes = received /responses body";
          "prepared prompt has base_instructions.text string \
           and a user-role input item";
          "x-codex-inference-call-id header = inference_call_id";
        ];
    };
    {
      tc_name = "accepted_output_survives_interruption_and_shutdown";
      tc_config = "";
      tc_expect =
        [
          "stream: created, accepted message, unfinished item, \
           delta; gate holds stream open";
          "delta item_id = unfinished proves first item processed";
          "turn/interrupt -> turn status Interrupted";
          "shutdown success before gate release";
          "recording_status = Complete, inference_calls = 1";
          "execution status Cancelled on call and turn";
          "response_item_ids length 1, id accepted";
          "exactly one assistant conversation item: the output";
        ];
    };
  ]

(* reduce_with_recording_binary: `codex debug trace-reduce
   <bundle>` with CODEX_HOME, success asserted with stderr
   in the message, then bundle/state.json parsed. *)
let trace_reduce_argv bundle = [ "debug"; "trace-reduce"; bundle ]

(* ---- statsig_startup.rs ---- *)

(* Skip gate: build-time env name only, value never read
   here.  Endpoint choice is the core decision. *)
let statsig_skip_env_name = "CODEX_BUNDLED_STATSIG_CLIENT_KEY"

let statsig_skip_message =
  "Skipping Statsig launch coverage. Set \
   CODEX_BUNDLED_STATSIG_CLIENT_KEY at build time."

let statsig_endpoint ~signed_in ~mode =
  if signed_in && mode <> "remote" then
    ("chatgpt.com", "/backend-api/wham/statsig/bootstrap")
  else ("ab.chatgpt.com", "/v1/initialize")

type statsig_mode = {
  sm_mode : string;
  sm_signed_in : bool;
  sm_unix_only : bool;
  sm_args : string list;
  sm_config_prefix : string;
  sm_enable_flag : bool;
}

let statsig_modes =
  let m mode signed_in unix_only args prefix =
    {
      sm_mode = mode;
      sm_signed_in = signed_in;
      sm_unix_only = unix_only;
      sm_args = args;
      sm_config_prefix = prefix;
      sm_enable_flag = mode <> "tui-daemon";
    }
  in
  [
    m "app-server" true false [ "app-server" ] "";
    m "app-server-runtime" true false [ "app-server" ]
      "features.runtime_agent_instances = { enabled = true, \
       mode = 'assertion_only' }\n";
    m "daemon" true true
      [ "app-server"; "--managed-daemon"; "--listen";
        "unix://<home>/app-server.sock" ]
      "";
    m "exec" true false
      [ "exec"; "--skip-git-repo-check"; "fixture prompt" ] "";
    m "tui" true false [ "--no-daemon"; "--no-alt-screen" ] "";
    m "tui-daemon" true true [ "--remote"; "unix://"; "--no-alt-screen" ]
      "features.statsig_gates = true\n";
    m "sandbox" true false
      [ "-c"; "default_permissions=':danger-full-access'";
        "sandbox"; "--"; "sleep"; "20" ]
      "";
    m "sandbox" false false
      [ "-c"; "default_permissions=':danger-full-access'";
        "sandbox"; "--"; "sleep"; "20" ]
      "";
    m "exec-server" true false
      [ "exec-server"; "--listen"; "ws://127.0.0.1:0" ] "";
    m "exec-server" false false
      [ "exec-server"; "--listen"; "ws://127.0.0.1:0" ] "";
    m "remote" true false
      [ "exec-server"; "--remote"; "<registry>";
        "--environment-id"; "fixture" ]
      "";
  ]

let statsig_env_remove =
  [
    "CODEX_ACCESS_TOKEN"; "CODEX_API_KEY"; "CODEX_EXEC_SERVER_URL";
    "CODEX_SQLITE_HOME"; "OPENAI_API_KEY";
    "OPENAI_FEDERATION_RULE_ID"; "OPENAI_IDENTITY_TOKEN_FILE";
    "OPENAI_WORKLOAD_IDENTITY_CONTEXT";
  ]

let statsig_facts =
  [
    "CODEX_INTERNAL_APP_SERVER_REMOTE_CONTROL_DISABLED=1";
    "config: cli_auth_credentials_store='file', \
     check_for_update_on_startup=false, analytics disabled, \
     project trusted";
    "signed-in fixture auth: file store, plan plus (synthetic)";
    "--enable statsig_gates prepended except tui-daemon";
    "tui-daemon: daemon spawned with --disable statsig_gates, \
     socket wait 30s/10ms, body window_type=tui";
    "app-server-runtime: authorization ^AgentAssertion on \
     bootstrap and /backend-api/codex/models, one shared \
     /agent/register expect(1)";
    "/v1/initialize body: user.statsigEnvironment.tier=\
     production";
    "statsig POST answered 400 to avoid retry, expect(1)";
    "wait 15s for POST; early exit panics with output";
    "exec mode closes stdin; tui modes use PTY + TERM";
    "windows sandbox arm: powershell.exe Start-Sleep 20";
  ]

(* ---- app_server_daemon_windows.rs (windows) ---- *)

let winget_facts =
  [
    "skip when elevated: \"requires a non-elevated Windows \
     runner\"";
    "layout: WinGet/Packages/OpenAI.Codex, dirs bin, \
     codex-path, codex-resources/voice";
    "entrypoint codex-<arch>-pc-windows-msvc.exe copied in";
    "helpers written as \"runtime fixture\": \
     codex-code-mode-host.exe, codex-path/rg.exe, \
     codex-resources/codex-command-runner.exe, \
     codex-resources/codex-windows-sandbox-setup.exe";
    "codex-package.json: layoutVersion 1, version, target, \
     entrypoint";
    "voice manifest sha256: entrypoint checksum (hex sha256 \
     of exe), codex-resources/voice/runtime = untouched";
    "sequence: daemon start, update --from-cli --yes, \
     update --from-cli --yes (reselect)";
    "selected current metadata entrypoint = bin/codex.exe";
    "selected voice sha256 key rewritten to bin/codex.exe, \
     runtime untouched";
    "current/bin/codex-code-mode-host.exe = runtime fixture";
    "helper removed -> update fails, current unchanged, \
     package manifests byte-identical";
    "daemon stop succeeds; StopDaemon drop guard runs stop \
     even on assertion failure";
  ]

let winget_daemon_argv args = [ "app-server"; "daemon" ] @ args

(* ---- inventory cross-check + self-check ---- *)

let body_file_inventory =
  [
    ("cli/tests/debug_models.rs", 40);
    ("cli/tests/execpolicy.rs", 119);
    ("cli/tests/debug_clear_memories.rs", 185);
    ("cli/tests/exec_mcp_shutdown.rs", 107);
    ("cli/tests/rollout_trace.rs", 352);
    ("cli/tests/statsig_startup.rs", 243);
    ("cli/tests/app_server_daemon_windows.rs", 126);
  ]

let integration_test_bodies_check () =
  [
    ("7 body files, 1172 upstream lines",
     List.fold_left (fun a (_, n) -> a + n) 0 body_file_inventory
     = 1172);
    ("debug models 2 cases", List.length debug_models_cases = 2);
    ("execpolicy json plain",
     execpolicy_expected_json None
     = "{\"decision\":\"forbidden\",\"matchedRules\":\
        [{\"prefixRuleMatch\":{\"matchedPrefix\":[\"git\",\"push\"],\
        \"decision\":\"forbidden\"}}]}");
    ("execpolicy justification carried",
     String.length
       (execpolicy_expected_json (Some "pushing is blocked in this repo"))
     > String.length (execpolicy_expected_json None));
    ("clear memories 2 cases", List.length clear_memories_cases = 2);
    ("mcp shutdown 5 arms", List.length mcp_shutdown_cases = 5);
    ("mcp reject arm",
     (List.nth mcp_shutdown_cases 2).ms_cleanup_token = "drained");
    ("rollout trace 3 cases", List.length rollout_trace_cases = 3);
    ("statsig 11 mode arms", List.length statsig_modes = 11);
    ("statsig signed-in endpoint",
     statsig_endpoint ~signed_in:true ~mode:"exec"
     = ("chatgpt.com", "/backend-api/wham/statsig/bootstrap"));
    ("statsig remote endpoint",
     statsig_endpoint ~signed_in:true ~mode:"remote"
     = ("ab.chatgpt.com", "/v1/initialize"));
    ("statsig signed-out endpoint",
     statsig_endpoint ~signed_in:false ~mode:"sandbox"
     = ("ab.chatgpt.com", "/v1/initialize"));
    ("winget facts pinned", List.length winget_facts = 12);
  ]
