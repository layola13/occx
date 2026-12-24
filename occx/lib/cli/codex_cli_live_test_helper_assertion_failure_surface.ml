(* Cli completeness deepening round 32: live-test
   helper-body assertion + failure-channel surface
   (2026-12-25; upstream 52baeae).

   Remaining untranscribed cli surface was 0; rounds
   2/4 transcribed the assert arms, outcome idioms
   and failure messages of the 424 live case bodies
   and rounds 20/22/24/26-31 the helper definitions,
   imports, attributes and helper-body async/time,
   filesystem, JSON, network, environment/
   configuration and process-launch surfaces, but no
   round extracted how the 141 helper fns themselves
   assert and fail -- the assert_* scenario helpers,
   the context chains that turn a helper Err into
   the printed diagnosis, and the wiremock
   call-count expectations planted inside fixture
   builders.  This module transcribes that surface
   1:1 per helper, in body order, over all 67
   live-test .rs files (string/comment/raw-string
   aware, nested fn bodies excluded from their
   parent and counted in their own row; the fn
   census reconciles exactly 565 = 424 cases + 141
   helpers, the (file, name, line) row set and order
   equal the round-20 Helper_fn set and the
   round-31 rows exactly with async agreement, and
   the same extractor over case bodies reproduces
   rounds 2/4 entry for entry, see the recheck
   below): 282 entries in 54 helpers, the other 87
   asserting and failing only through their return
   value.  Async-led, unlike the launch surface:
   34 of 55 async helpers carry entries against 20
   of 86 sync.  Domains: integration 224 entries in
   30 helpers, exec 47/17, support 7/5, doctor 4/2;
   39 files define helpers, 24 carry entries; max
   78 in worktree_start_and_fork, then
   packaged_daemon_launch 32 and daemon_startup 23
   -- the three scenario helpers hold 133 of the
   282.  The bool is literal/custom-message-bearing
   for the message kinds, named for Assert_snapshot,
   negated for Unwrap/Is_ok/Is_err and literal-
   argument for Unwrap_or; the string is the
   verbatim message (format: prefix where upstream
   spells format! inside .context/.with_context),
   dynamic:<arg> for a non-literal expectation,
   snapshot:<name|inline>, the receiver terminal
   for Unwrap/Is_ok/Is_err and the form for
   Unwrap_or; the int is the extra format-argument
   count after the message.  Per row, [?] / [.await?]
   / early [return] counts ride alongside, as in
   round 4.

   - Assert arms 135 in 29 helpers: Assert_holds
     68 in 21 (36 custom messages in 16 helpers, 18
     extra format args), Assert_eq 58 in 15 (6
     custom in 4, 4 extra), Assert_ne 6 in 4 (2
     custom -- no case body gives assert_ne! a
     message), Assert_snapshot 3 in 2 (2 named in
     daemon_startup, 1 inline in the mcp_login
     no-browser helper; no debug/json snapshot
     spelling).  44 arms carry a custom message.
   - Expect 29 in 12 helpers: 18 literal messages,
     11 non-literal wiremock call-count expectations
     (1 x6, 1../2/0 once each, expected_requests
     and expected_registry_requests - 1 -- 7 of the
     11 in assert_pat_registry_reload alone).
     Unwrap 1 (a chain receiver in
     extract_conversation_id), Unwrap_or 7 in 7
     (unwrap_or_default 6, unwrap_or 1, no
     unwrap_or_else, no literal argument), Is_ok
     5 in 3 and Is_err 7 in 5, none negated
     (receivers chain 5, result 4, renamed 2,
     credential_update 1).  Expect_err zero.
   - Context 79 in 25 helpers, every one literal
     (72 distinct; 1 format! template, the mcp_login
     start helper's stderr passthrough) and
     With_context 10 in 5 (9 format! literals, 5
     extra args, 1 dynamic in
     run_remote_queue_command).  Bail 7 in 5
     helpers (2 extra args), Unreachable 2, both
     argument-less; Panic and Anyhow zero -- helpers
     bail and contextualize, they never panic.
   - 157 literal messages in all (129 distinct,
     57 carrying an inline {capture}, 29 extra
     format arguments, none empty, non-ASCII or
     newline-bearing, longest 135 in the
     sandbox-cloud assertion).  16 helpers both
     assert an arm and contextualize, 7 both assert
     and expect/unwrap, 11 contextualize with no
     arm at all.
   - [?] propagation 580 (80 [.await?]) in 100
     helpers, max 132 in worktree_start_and_fork;
     integration 502, exec 31, support 29, doctor
     18.  58 helpers propagate with no assertion
     entry, 12 assert with no [?] at all.  Early
     [return] 23 in 18 helpers.
   - Outside the taxonomy, counted here: matches!
     23 in 6 helpers (never inside assert! -- the
     predicate arms are spelled as equality/bool
     arms instead), is_some 1, is_none 2, is_empty
     17 in 8, map_err 5 in 3, ok_or 1, .ok() 3,
     assert_cmd .assert() 1; zero census
     unwrap_err, debug_assert family,
     assert_matches!, todo!, unimplemented!,
     should_panic, .err(), pretty_assertions.

   Recheck of rounds 2/4 against this extractor
   (registered, rounds 2/4 not rewritten): zero
   differences.  Round 2's arm sequences reproduce
   per case and in aggregate (q 496, h 463, s 36,
   n 15) and its idiom sequences likewise (E 215,
   e 1, U 53, R 9, O 4, P 10); round 4's 522
   verbatim messages reproduce entry for entry in
   all 424 cases with channel and extra-arg count,
   its [?] 2,147 / [.await?] 412 / [return] 47
   per case, and its non-literal-expect 42 /
   dynamic-context 1 shares.  The only forms this
   taxonomy adds over rounds 2/4 are Unwrap_or
   (their prose census 9 in cases: unwrap_or 4,
   unwrap_or_default 5) and the Assert_snapshot
   named/inline detail.  No production deviation
   found this round.  Goldens cross-check the row
   set against the round-20 Helper_fn registry and
   the round-31 rows (exact set and order equality
   on file/name/line, async agreement), pin every
   aggregate and per-domain split, the message
   shapes, overlaps and detail shapes.  Nothing
   here runs a test; live replay of the 424 stays
   with the differential loop.

   Reuse: ococ has no codex live-test surface;
   nothing carried verbatim per lion criterion, no
   link to ocaml_opencode_lib.  New-write share:
   100% (helper assertion/failure data is upstream
   semantics copied 1:1; secret-shaped wording in
   messages is flag names only, no fixture
   values). *)

type helper_assertion_kind =
  | Assert_holds
  | Assert_eq
  | Assert_ne
  | Assert_snapshot
  | Panic
  | Bail
  | Anyhow
  | Unreachable
  | Expect
  | Expect_err
  | Unwrap
  | Unwrap_or
  | Is_ok
  | Is_err
  | Context
  | With_context

type helper_assertion_domain =
  | Doctor_helper
  | Integration_helper
  | Exec_helper
  | Support_helper

type live_helper_assertion_case = {
  ha_file : string;
  ha_name : string;
  ha_line : int;
  ha_async : bool;
  ha_question : int; (* [?] operators in body *)
  ha_await_question : int; (* [.await?] subset *)
  ha_returns : int; (* early [return] exits *)
  ha_entries :
    (helper_assertion_kind * bool * string * int) list;
      (* kind, literal/custom-message / named /
         negated / literal-argument flag, verbatim
         message or detail, extra format-arg count,
         in body order *)
}

let ha file name line async_ question await_question returns
    entries =
  {
    ha_file = file;
    ha_name = name;
    ha_line = line;
    ha_async = async_;
    ha_question = question;
    ha_await_question = await_question;
    ha_returns = returns;
    ha_entries = entries;
  }

let support_files =
  [
    "cli/tests/app_server_daemon/support.rs";
    "cli/tests/common/remote_exec.rs";
    "exec/tests/all.rs";
    "exec/tests/suite/mod.rs";
  ]

let domain_of_file file =
  if List.mem file support_files then Support_helper
  else if
    file = "cli/tests/doctor_enterprise_network.rs"
    || file = "cli/tests/doctor_path_safety.rs"
  then Doctor_helper
  else if String.length file >= 5 && String.sub file 0 5 = "exec/"
  then Exec_helper
  else Integration_helper

let live_helper_assertion_cases =
  [

    (* cli/tests/app_server.rs *)
    ha "cli/tests/app_server.rs" "codex_command" 14 false 1 0 0
      [];

    (* cli/tests/app_server_daemon/package.rs *)
    ha "cli/tests/app_server_daemon/package.rs" "packaged_daemon_launch" 21 false 45 0 0
      [(Context, true, "failed to launch packaged daemon fixture", 0); (Assert_eq, false, "", 0); (Assert_eq, false, "", 0); (Context, true, "managed path is not UTF-8", 0); (Assert_eq, false, "", 0); (Assert_eq, false, "", 0); (Assert_holds, false, "", 0); (Assert_holds, false, "", 0); (Assert_holds, false, "", 0); (Assert_holds, false, "", 0); (Assert_eq, false, "", 0); (Assert_eq, false, "", 0); (Assert_holds, false, "", 0); (Assert_holds, false, "", 0); (Assert_eq, false, "", 0); (Assert_eq, false, "", 0); (Assert_holds, false, "", 0); (Assert_eq, false, "", 0); (Assert_ne, false, "", 0); (Assert_holds, false, "", 0); (Assert_holds, false, "", 0); (Assert_eq, false, "", 0); (Context, true, "managed path is not UTF-8", 0); (Assert_ne, false, "", 0); (Assert_holds, false, "", 0); (Assert_eq, false, "", 0); (Assert_eq, false, "", 0); (Assert_eq, false, "", 0); (Assert_eq, false, "", 0); (Assert_eq, false, "", 0); (Assert_eq, false, "", 0); (Assert_eq, false, "", 0)];

    (* cli/tests/app_server_daemon/support.rs *)
    ha "cli/tests/app_server_daemon/support.rs" "new" 24 false 12 0 0
      [(Context, true, "managed bin parent", 0); (Is_err, false, "chain", 0)];
    ha "cli/tests/app_server_daemon/support.rs" "command" 75 false 0 0 0
      [];
    ha "cli/tests/app_server_daemon/support.rs" "lifecycle" 81 false 2 0 0
      [];
    ha "cli/tests/app_server_daemon/support.rs" "pid" 94 false 3 0 0
      [(With_context, true, "format:failed to read {name}", 0); (Context, true, "pid missing", 0)];
    ha "cli/tests/app_server_daemon/support.rs" "drop" 104 false 0 0 0
      [];
    ha "cli/tests/app_server_daemon/support.rs" "signal" 116 false 1 0 0
      [(Context, true, "pid out of range", 0)];
    ha "cli/tests/app_server_daemon/support.rs" "wait_for_exit" 126 false 1 0 1
      [(Context, true, "failed to invoke ps", 0)];

    (* cli/tests/app_server_daemon_windows.rs *)
    ha "cli/tests/app_server_daemon_windows.rs" "drop" 56 false 0 0 0
      [];

    (* cli/tests/cloud_config.rs *)
    ha "cli/tests/cloud_config.rs" "for_backend" 59 true 5 1 1
      [];
    ha "cli/tests/cloud_config.rs" "new" 105 true 1 1 1
      [(Expect, false, "dynamic:1", 0)];
    ha "cli/tests/cloud_config.rs" "command" 142 false 1 0 0
      [];
    ha "cli/tests/cloud_config.rs" "output" 160 true 2 1 0
      [];
    ha "cli/tests/cloud_config.rs" "assert_user_config_unchanged" 173 false 1 0 0
      [(Assert_eq, false, "", 0)];
    ha "cli/tests/cloud_config.rs" "mock_startup_bundle" 475 true 0 0 0
      [(Expect, false, "dynamic:1..", 0)];
    ha "cli/tests/cloud_config.rs" "successful_json" 535 true 2 1 0
      [];
    ha "cli/tests/cloud_config.rs" "check_registration" 764 true 7 2 0
      [(Context, true, "remote registration test requires isolated mock credentials", 0); (Assert_holds, true, "{stderr}", 0); (Context, true, "mock request log", 0); (Assert_eq, false, "", 0)];

    (* cli/tests/common/remote_exec.rs *)
    ha "cli/tests/common/remote_exec.rs" "start" 38 true 10 4 0
      [(Expect, false, "dynamic:expected_requests", 0)];
    ha "cli/tests/common/remote_exec.rs" "caller_command" 109 false 0 0 0
      [];

    (* cli/tests/daemon_startup.rs *)
    ha "cli/tests/daemon_startup.rs" "check_terminal_resume_procfs" 16 false 5 0 0
      [(Assert_eq, false, "", 0); (Assert_eq, false, "", 0)];
    ha "cli/tests/daemon_startup.rs" "daemon_startup" 241 true 68 9 2
      [(Unreachable, false, "", 0); (Is_ok, false, "chain", 0); (Context, true, "snapshot has no parent", 0); (Assert_snapshot, true, "snapshot:agents_overview_before_folder_consent", 0); (Context, true, "missing original daemon PID", 0); (Assert_eq, false, "", 0); (Is_ok, false, "chain", 0); (Context, true, "executable is not UTF-8", 0); (Context, true, "workspace path is not UTF-8", 0); (Context, true, "missing MAC", 0); (Context, true, "missing time", 0); (Context, true, "missing PID", 0); (Context, true, "missing action", 0); (Context, true, "missing restore report", 0); (Context, true, "missing original daemon PID", 0); (Context, true, "missing rendered fallback warning", 0); (Assert_snapshot, true, "snapshot:restrictive_launcher_warning", 0); (Bail, true, "TUI exited before {expected}: {}", 1); (With_context, true, "format:{command} timed out waiting for {}: {}", 2); (Bail, true, "expected one model request before and after restart, got {}", 1); (Assert_holds, false, "", 0); (Context, true, "request tools", 0); (Assert_eq, true, "{phase}", 0)];

    (* cli/tests/debug_clear_memories.rs *)
    ha "cli/tests/debug_clear_memories.rs" "codex_command" 9 false 1 0 0
      [];

    (* cli/tests/debug_models.rs *)
    ha "cli/tests/debug_models.rs" "codex_command" 6 false 1 0 0
      [];

    (* cli/tests/doctor_enterprise_network.rs *)
    ha "cli/tests/doctor_enterprise_network.rs" "local_provider" 24 true 2 0 0
      [];
    ha "cli/tests/doctor_enterprise_network.rs" "local_command" 46 false 1 0 0
      [];
    ha "cli/tests/doctor_enterprise_network.rs" "doctor_report" 454 false 2 0 0
      [(Context, true, "failed to run the doctor", 0); (Context, true, "doctor did not emit a valid json report", 0)];

    (* cli/tests/doctor_path_safety.rs *)
    ha "cli/tests/doctor_path_safety.rs" "new" 36 false 13 0 0
      [(Is_err, false, "chain", 0); (Unwrap_or, false, "unwrap_or_default", 0)];
    ha "cli/tests/doctor_path_safety.rs" "command" 118 false 0 0 0
      [];

    (* cli/tests/exec_server.rs *)
    ha "cli/tests/exec_server.rs" "codex_command" 64 false 1 0 0
      [];
    ha "cli/tests/exec_server.rs" "assert_pat_registry_reload" 219 true 10 0 0
      [(Expect, false, "dynamic:1", 0); (Expect, false, "dynamic:2", 0); (Expect, false, "dynamic:0", 0); (Unreachable, false, "", 0); (Expect, false, "dynamic:1", 0); (Expect, false, "dynamic:1", 0); (Expect, false, "dynamic:1", 0); (Expect, false, "dynamic:expected_registry_requests - 1", 0); (Assert_holds, true, "executor timed out (AuthAPI request count: {:?})", 1); (Is_ok, false, "result", 0); (Assert_holds, true, "registration did not update the credential fixture ({}): {}", 2); (Is_ok, false, "credential_update", 0); (Context, true, "update the stored PAT fixture", 0); (Assert_holds, false, "", 0); (Assert_eq, false, "", 0); (Context, true, "registry request recording is disabled", 0)];
    ha "cli/tests/exec_server.rs" "accept_parent_lifetime_websocket" 1041 true 3 0 0
      [(Context, true, "remote executor or harness did not reach rendezvous", 0); (Context, true, "fake rendezvous did not complete websocket handshake", 0)];
    ha "cli/tests/exec_server.rs" "registered_parent_lifetime_executor_public_key" 1054 true 3 0 0
      [(Context, true, "failed to read remote registry requests", 0); (Context, true, "remote executor did not register before connecting", 0)];
    ha "cli/tests/exec_server.rs" "proxy_parent_lifetime_relay" 1069 true 4 2 0
      [];
    ha "cli/tests/exec_server.rs" "send_json_line" 1241 true 3 2 0
      [];
    ha "cli/tests/exec_server.rs" "wait_for_response" 1300 true 2 1 1
      [(Bail, true, "exec-server stdout closed before response {expected_id}", 0)];
    ha "cli/tests/exec_server.rs" "assert_metric_point" 1320 false 1 0 0
      [(Unwrap_or, false, "unwrap_or_default", 0); (Assert_holds, true, "metric {name} with attributes {attributes:?} and value {value:?} missing", 0)];

    (* cli/tests/features.rs *)
    ha "cli/tests/features.rs" "codex_command" 22 false 1 0 0
      [];

    (* cli/tests/login.rs *)
    ha "cli/tests/login.rs" "codex_command" 33 false 1 0 0
      [];
    ha "cli/tests/login.rs" "workload_identity_command" 39 false 1 0 0
      [];
    ha "cli/tests/login.rs" "write_file_auth_config" 51 false 1 0 0
      [];
    ha "cli/tests/login.rs" "read_auth_json" 59 false 2 0 0
      [];

    (* cli/tests/marketplace_add.rs *)
    ha "cli/tests/marketplace_add.rs" "codex_command" 11 false 1 0 0
      [];
    ha "cli/tests/marketplace_add.rs" "write_marketplace_source" 17 false 5 0 0
      [];

    (* cli/tests/marketplace_remove.rs *)
    ha "cli/tests/marketplace_remove.rs" "codex_command" 12 false 1 0 0
      [];
    ha "cli/tests/marketplace_remove.rs" "configured_marketplace_update" 18 false 0 0 0
      [];
    ha "cli/tests/marketplace_remove.rs" "write_installed_marketplace" 27 false 3 0 0
      [];

    (* cli/tests/marketplace_upgrade.rs *)
    ha "cli/tests/marketplace_upgrade.rs" "codex_command" 10 false 1 0 0
      [];

    (* cli/tests/mcp_add_remove.rs *)
    ha "cli/tests/mcp_add_remove.rs" "codex_command" 17 false 1 0 0
      [];

    (* cli/tests/mcp_list.rs *)
    ha "cli/tests/mcp_list.rs" "codex_command" 32 false 1 0 0
      [];
    ha "cli/tests/mcp_list.rs" "configure_http_oauth_server" 38 true 3 1 0
      [];

    (* cli/tests/mcp_login.rs *)
    ha "cli/tests/mcp_login.rs" "new" 41 true 0 0 0
      [];
    ha "cli/tests/mcp_login.rs" "with_scopes" 45 true 2 0 0
      [(Unwrap_or, false, "unwrap_or_default", 0)];
    ha "cli/tests/mcp_login.rs" "mount_oauth" 75 true 0 0 0
      [];
    ha "cli/tests/mcp_login.rs" "mount_resource_metadata" 112 true 0 0 0
      [];
    ha "cli/tests/mcp_login.rs" "start" 136 true 3 0 1
      [(Context, true, "missing stdout", 0); (Context, true, "format:MCP login stderr: {stderr}", 0)];
    ha "cli/tests/mcp_login.rs" "read_authorization_url" 173 true 3 1 1
      [(Bail, true, "login exited before printing its authorization URL: {transcript}", 0); (Context, true, "authorization URL timeout", 0)];
    ha "cli/tests/mcp_login.rs" "callback" 201 false 1 0 0
      [];
    ha "cli/tests/mcp_login.rs" "finish" 212 true 2 0 0
      [(Context, true, "login completion timeout", 0)];
    ha "cli/tests/mcp_login.rs" "assert_no_browser_exchanges_pasted_callback_and_saves_credentials" 332 true 11 3 0
      [(Assert_eq, false, "", 0); (Context, true, "missing stdin", 0); (Assert_holds, true, "{}", 1); (Assert_holds, false, "", 0); (Assert_holds, false, "", 0); (Assert_snapshot, false, "snapshot:inline", 0); (Assert_holds, false, "", 0); (Context, true, "missing requests", 0); (Assert_eq, false, "", 0); (Context, true, "missing PKCE verifier", 0); (Assert_holds, false, "", 0); (Assert_eq, false, "", 0); (Assert_holds, false, "", 0); (Assert_eq, false, "", 0); (Assert_eq, false, "", 0)];

    (* cli/tests/plugin_cli.rs *)
    ha "cli/tests/plugin_cli.rs" "marketplace_list_row" 38 false 0 0 0
      [];
    ha "cli/tests/plugin_cli.rs" "codex_command" 46 false 1 0 0
      [];
    ha "cli/tests/plugin_cli.rs" "codex_command_in" 53 false 1 0 0
      [];
    ha "cli/tests/plugin_cli.rs" "configured_local_marketplace" 59 false 0 0 0
      [];
    ha "cli/tests/plugin_cli.rs" "write_plugins_enabled_config" 68 false 1 0 0
      [];
    ha "cli/tests/plugin_cli.rs" "write_marketplace_source_with_manifest" 78 false 4 0 0
      [];
    ha "cli/tests/plugin_cli.rs" "write_marketplace_source" 99 false 0 0 0
      [];
    ha "cli/tests/plugin_cli.rs" "write_marketplace_source_with_explicit_empty_products" 117 false 0 0 0
      [];
    ha "cli/tests/plugin_cli.rs" "setup_local_marketplace" 138 false 5 0 0
      [];
    ha "cli/tests/plugin_cli.rs" "setup_unconfigured_local_marketplace" 152 false 4 0 0
      [];
    ha "cli/tests/plugin_cli.rs" "setup_local_marketplace_with_explicit_empty_products" 160 false 5 0 0
      [];
    ha "cli/tests/plugin_cli.rs" "setup_configured_marketplace_without_manifest" 174 false 4 0 0
      [];
    ha "cli/tests/plugin_cli.rs" "setup_configured_marketplace_with_malformed_manifest" 187 false 6 0 0
      [];
    ha "cli/tests/plugin_cli.rs" "setup_local_marketplace_with_implicit_system_roots" 209 false 6 0 0
      [];
    ha "cli/tests/plugin_cli.rs" "setup_custom_marketplace_under_implicit_system_root" 244 false 4 0 0
      [];
    ha "cli/tests/plugin_cli.rs" "remove_installed_plugin_config" 264 false 2 0 0
      [];
    ha "cli/tests/plugin_cli.rs" "setup_configured_local_marketplace_with_missing_source" 288 false 2 0 0
      [];
    ha "cli/tests/plugin_cli.rs" "setup_configured_local_marketplace_with_invalid_name" 302 false 2 0 0
      [];
    ha "cli/tests/plugin_cli.rs" "assert_configured_marketplace_snapshot_failure" 317 false 0 0 0
      [];
    ha "cli/tests/plugin_cli.rs" "assert_marketplace_failure" 332 false 0 0 0
      [];
    ha "cli/tests/plugin_cli.rs" "assert_plugin_list_succeeds_when_stdout_closes_early" 654 true 9 2 0
      [(Assert_holds, false, "", 0); (Context, true, "piped stdout", 0); (Assert_holds, true, "plugin list {args:?} exited with {}: {}", 2); (Assert_holds, false, "", 0)];
    ha "cli/tests/plugin_cli.rs" "sample_remote_plugin_bundle" 1194 false 3 0 0
      [];
    ha "cli/tests/plugin_cli.rs" "new" 1222 true 3 0 0
      [];
    ha "cli/tests/plugin_cli.rs" "write_local_curated_marketplace" 1262 false 4 0 0
      [];
    ha "cli/tests/plugin_cli.rs" "run" 1295 true 2 1 0
      [];
    ha "cli/tests/plugin_cli.rs" "success" 1309 true 2 1 0
      [];
    ha "cli/tests/plugin_cli.rs" "expected_remote_installation" 1320 false 0 0 0
      [];

    (* cli/tests/queue.rs *)
    ha "cli/tests/queue.rs" "socket_test_home" 31 false 2 0 0
      [];
    ha "cli/tests/queue.rs" "respond_to_queue_request" 40 true 20 4 0
      [(Context, true, "missing initialize request", 0); (Assert_eq, false, "", 0); (Assert_eq, false, "", 0); (Context, true, "missing initialized notification", 0); (Assert_eq, false, "", 0); (Context, true, "missing queue request", 0); (Assert_eq, false, "", 0); (Assert_eq, false, "", 0); (Context, true, "missing resume request", 0); (Assert_eq, false, "", 0); (Assert_eq, false, "", 0)];
    ha "cli/tests/queue.rs" "run_remote_queue_command" 225 true 10 3 0
      [(With_context, false, "dynamic", 0)];
    ha "cli/tests/queue.rs" "wait_for_socket" 273 true 2 1 0
      [];
    ha "cli/tests/queue.rs" "assert_queue_rejects_daemon_bypass" 991 true 9 1 0
      [(Context, true, "missing socket parent", 0); (Assert_holds, false, "", 0); (Assert_holds, false, "", 0); (Assert_holds, false, "", 0)];

    (* cli/tests/rollout_trace.rs *)
    ha "cli/tests/rollout_trace.rs" "reduce_with_recording_binary" 333 true 3 1 0
      [(Assert_holds, true, "{}", 1)];

    (* cli/tests/sandbox_cloud_config.rs *)
    ha "cli/tests/sandbox_cloud_config.rs" "run_cloud_sandbox" 253 true 3 1 1
      [(Assert_holds, true, "expected the sandboxed Codex version command to run", 0)];
    ha "cli/tests/sandbox_cloud_config.rs" "run_cloud_sandbox_command" 271 true 7 1 1
      [(Expect, false, "dynamic:1", 0); (Context, true, "failed to read mock cloud configuration requests", 0); (Assert_holds, true, "cloud-managed sandbox profile was not enforced: status={:?}; stdout={}; stderr={}; cloud bundle requests={cloud_bundle_request_paths:?}", 3)];

    (* cli/tests/sandbox_network_proxy.rs *)
    ha "cli/tests/sandbox_network_proxy.rs" "sandbox_unavailable" 18 false 1 0 2
      [];

    (* cli/tests/sandbox_tty.rs *)
    ha "cli/tests/sandbox_tty.rs" "run_probe" 93 true 5 3 0
      [(Context, true, "terminal probe timed out", 0); (Assert_eq, true, "terminal probe failed: {output}", 0); (Assert_holds, true, "{output}", 0)];

    (* cli/tests/shared_sandbox_launcher.rs *)
    ha "cli/tests/shared_sandbox_launcher.rs" "sandbox_available" 29 false 1 0 1
      [];
    ha "cli/tests/shared_sandbox_launcher.rs" "sandbox_available" 46 false 4 0 1
      [];
    ha "cli/tests/shared_sandbox_launcher.rs" "spawn_launcher" 95 false 3 0 0
      [];
    ha "cli/tests/shared_sandbox_launcher.rs" "start_launcher" 111 true 4 1 0
      [(Context, true, "launcher stdin", 0); (Context, true, "launcher stdout", 0); (Assert_eq, false, "", 0)];
    ha "cli/tests/shared_sandbox_launcher.rs" "next_event" 120 true 4 1 0
      [(Context, true, "launcher disconnected", 0); (Assert_ne, true, "{event}", 0)];
    ha "cli/tests/shared_sandbox_launcher.rs" "stop_launcher" 160 true 2 1 0
      [(Assert_holds, false, "", 0)];

    (* cli/tests/update.rs *)
    ha "cli/tests/update.rs" "codex_command" 6 false 1 0 0
      [];

    (* cli/tests/worktree.rs *)
    ha "cli/tests/worktree.rs" "git" 20 false 2 0 0
      [];
    ha "cli/tests/worktree.rs" "feed" 44 false 0 0 0
      [];
    ha "cli/tests/worktree.rs" "rejected_start" 77 true 6 3 2
      [(Is_err, false, "result", 0); (Is_err, false, "result", 0); (Assert_ne, true, "{output}", 0); (With_context, true, "format:rejection timed out: {output}", 0)];
    ha "cli/tests/worktree.rs" "worktree_start_and_fork" 151 true 132 20 3
      [(Context, true, "new managed checkout", 0); (Context, true, "previous fork owner", 0); (Assert_holds, true, "{output}", 0); (Assert_holds, false, "", 0); (Context, true, "model request", 0); (Context, true, "TUI exited before model request", 0); (Bail, true, "observed required API login rejection", 0); (Assert_holds, true, "{output}", 0); (Is_err, false, "result", 0); (Assert_ne, false, "", 0); (Assert_holds, true, "{output}", 0); (Assert_holds, false, "", 0); (Assert_holds, true, "{output}", 0); (Context, true, "owner id", 0); (Context, true, "TUI exited before rename confirmation", 0); (Context, true, "rename timed out", 0); (Context, true, "TUI exited before daemon status", 0); (With_context, true, "format:daemon status timed out: {output}", 0); (Assert_eq, false, "", 0); (Context, true, "metric body", 0); (Context, true, "TUI exited before size observation", 0); (With_context, true, "format:waiting for {reason} observation", 0); (Assert_holds, false, "", 0); (Assert_holds, true, "{output}", 0); (Is_err, false, "renamed", 0); (Is_ok, false, "renamed", 0); (Context, true, "TUI exited before handoff", 0); (With_context, true, "format:waiting for {expected}: {output}", 0); (Context, true, "timed out waiting for the worktree TUI to exit", 0); (Assert_eq, true, "{output}", 0); (Assert_holds, true, "{output}", 0); (Context, true, "requests", 0); (Context, true, "handoff metric", 0); (Assert_eq, false, "", 0); (Context, true, "codex.tui.start data point", 0); (Assert_eq, false, "", 0); (Context, true, "codex.tui.start attributes", 0); (Context, true, "metric tag key", 0); (Context, true, "metric tag value", 0); (Assert_eq, false, "", 0); (Assert_eq, false, "", 0); (Assert_eq, false, "", 0); (Context, true, "observation attributes", 0); (Context, true, "observation key", 0); (Context, true, "observation value", 0); (Bail, true, "unexpected observation: {other}", 0); (Assert_eq, false, "", 0); (Assert_holds, true, "metrics exporter disabled", 0); (With_context, true, "format:startup timed out: {}", 1); (With_context, true, "format:startup output: {}", 1); (With_context, true, "format:rename output: {}", 1); (Context, true, "owner bound before request", 0); (Assert_ne, false, "", 0); (Assert_eq, false, "", 0); (Context, true, "message input", 0); (Assert_holds, true, "{context}", 0); (Assert_holds, true, "{context}", 0); (Assert_holds, true, "{context}", 0); (Assert_holds, true, "{context}", 0); (Assert_eq, false, "", 0); (Context, true, "request tools", 0); (Assert_eq, false, "", 0); (Assert_holds, true, "{context}", 0); (Context, true, "requests", 0); (Assert_holds, false, "", 0); (Context, true, "requests", 0); (Assert_eq, false, "", 0); (Context, true, "requests", 0); (Context, true, "requests", 0); (Assert_holds, false, "", 0); (Assert_holds, false, "", 0); (Context, true, "retained untrusted checkout", 0); (Assert_holds, true, "{output}", 0); (Assert_holds, false, "", 0); (Context, true, "retained failed checkout", 0); (Assert_holds, true, "{output}", 0); (Assert_holds, true, "{output}", 0); (Assert_holds, true, "{output}", 0)];
    ha "cli/tests/worktree.rs" "drop" 279 false 0 0 0
      [];

    (* exec/tests/event_processor_with_json_output.rs *)
    ha "exec/tests/event_processor_with_json_output.rs" "final_answer_events" 1596 false 0 0 0
      [];
    ha "exec/tests/event_processor_with_json_output.rs" "check_streamed_final_message" 1831 false 0 0 0
      [(Assert_eq, false, "", 0); (Assert_eq, false, "", 0)];

    (* exec/tests/suite/approval_policy.rs *)
    ha "exec/tests/suite/approval_policy.rs" "run_exec_with_config" 7 true 3 0 0
      [(Assert_holds, true, "exec run failed: {output:?}", 0)];
    ha "exec/tests/suite/approval_policy.rs" "run_exec_with_auto_review_config" 34 true 1 1 0
      [];

    (* exec/tests/suite/completion_backfill_tests.rs *)
    ha "exec/tests/suite/completion_backfill_tests.rs" "body_contains" 17 false 0 0 0
      [];

    (* exec/tests/suite/daybreak.rs *)
    ha "exec/tests/suite/daybreak.rs" "started_thread" 9 false 1 0 0
      [(Assert_holds, true, "{}", 1); (Context, true, "exec should report its thread ID", 0)];
    ha "exec/tests/suite/daybreak.rs" "configured_daybreak_exec" 225 true 5 0 0
      [];

    (* exec/tests/suite/ephemeral.rs *)
    ha "exec/tests/suite/ephemeral.rs" "exec_sse_response" 10 false 0 0 0
      [];
    ha "exec/tests/suite/ephemeral.rs" "session_rollout_count" 18 false 0 0 1
      [];

    (* exec/tests/suite/resume.rs *)
    ha "exec/tests/suite/resume.rs" "find_session_file_containing_marker" 20 false 0 0 1
      [(Unwrap_or, false, "unwrap_or_default", 0)];
    ha "exec/tests/suite/resume.rs" "extract_conversation_id" 68 false 0 0 0
      [(Unwrap, false, "chain", 0); (Expect, true, "missing meta line", 0); (Expect, true, "invalid meta json", 0); (Unwrap_or, false, "unwrap_or_default", 0)];
    ha "exec/tests/suite/resume.rs" "last_user_image_count" 80 false 0 0 0
      [(Unwrap_or, false, "unwrap_or_default", 0)];
    ha "exec/tests/suite/resume.rs" "exec_sse_response" 113 false 0 0 0
      [];
    ha "exec/tests/suite/resume.rs" "mount_exec_responses" 123 true 0 0 0
      [];

    (* exec/tests/suite/sandbox.rs *)
    ha "exec/tests/suite/sandbox.rs" "spawn_command_under_sandbox" 15 true 4 0 0
      [];
    ha "exec/tests/suite/sandbox.rs" "linux_sandbox_test_env" 101 true 1 0 1
      [];
    ha "exec/tests/suite/sandbox.rs" "can_apply_linux_sandbox_policy" 124 true 0 0 1
      [(Unwrap_or, false, "unwrap_or", 0)];
    ha "exec/tests/suite/sandbox.rs" "unix_sock_body" 419 false 0 0 0
      [(Assert_eq, true, "socketpair(AF_UNIX, SOCK_DGRAM) failed: {}", 1); (Assert_holds, true, "write() failed: {}", 1); (Assert_holds, true, "recvfrom() failed: {}", 1); (Assert_eq, true, "payload mismatch: sent {} bytes, got {} bytes", 2); (Assert_eq, true, "socketpair(AF_UNIX, SOCK_STREAM) failed: {}", 1); (Assert_holds, true, "write(stream) failed: {}", 1); (Assert_holds, true, "recv(stream) failed: {}", 1)];
    ha "exec/tests/suite/sandbox.rs" "run_code_under_sandbox" 505 true 3 2 0
      [(Is_err, false, "chain", 0); (Expect, true, "should be able to get current dir", 0)];

    (* exec/tests/suite/seatbelt.rs *)
    ha "exec/tests/suite/seatbelt.rs" "workspace_fixture" 122 false 0 0 0
      [(Expect, true, "create temporary directory", 0); (Expect, true, "create workspace", 0); (Expect, true, "canonicalize workspace", 0); (Expect, true, "workspace is absolute", 0)];
    ha "exec/tests/suite/seatbelt.rs" "permission_profile" 133 false 0 0 0
      [];
    ha "exec/tests/suite/seatbelt.rs" "denied_glob_profile" 154 false 0 0 0
      [];
    ha "exec/tests/suite/seatbelt.rs" "run_sandboxed_command" 164 true 0 0 0
      [(Expect, true, "spawn command under production Seatbelt policy", 0); (Expect, true, "wait for sandboxed command", 0)];
    ha "exec/tests/suite/seatbelt.rs" "run_path_command" 184 true 0 0 0
      [];
    ha "exec/tests/suite/seatbelt.rs" "assert_denied_read" 198 true 0 0 0
      [(Assert_holds, true, "Seatbelt allowed reading {}: {output:?}", 1); (Assert_holds, true, "protected contents leaked", 0)];
    ha "exec/tests/suite/seatbelt.rs" "assert_file_contents" 212 false 0 0 0
      [(Assert_eq, false, "", 0); (Expect, true, "read fixture", 0)];
    ha "exec/tests/suite/seatbelt.rs" "run_shell_command" 216 true 0 0 0
      [];
    ha "exec/tests/suite/seatbelt.rs" "run_after_policy_applied" 236 true 0 0 0
      [(Expect, true, "filename", 0); (Expect, true, "spawn command before creating protected fixture", 0); (Expect, true, "sandboxed command did not signal policy application", 0); (Expect, true, "release sandboxed command", 0); (Expect, true, "wait for sandboxed command", 0)];

    (* exec/tests/suite/server_error_exit.rs *)
    ha "exec/tests/suite/server_error_exit.rs" "command" 33 false 0 0 0
      [];
    ha "exec/tests/suite/server_error_exit.rs" "check_sigterm_cleanup" 102 true 10 3 0
      [(Assert_holds, false, "", 0); (Bail, true, "exec exited before the command started: {status:?}", 0); (Expect, true, "stdout is piped", 0); (Expect, true, "stderr is piped", 0); (Expect, true, "exec is running", 0); (Assert_holds, false, "", 0); (Assert_eq, false, "", 0); (Assert_eq, false, "", 0)];

    (* exec/tests/suite/worktree.rs *)
    ha "exec/tests/suite/worktree.rs" "git" 24 false 1 0 0
      [(Assert_holds, true, "{}", 1)];
    ha "exec/tests/suite/worktree.rs" "started_thread" 43 false 2 0 0
      [(Assert_holds, true, "{}", 1); (Context, true, "exec should report its thread id", 0)];
  ]

let live_helper_assertion_case_count =
  List.length live_helper_assertion_cases

let key file name line =
  file ^ "\t" ^ name ^ "\t" ^ string_of_int line

let row_keys =
  List.sort String.compare
    (List.map
       (fun c -> key c.ha_file c.ha_name c.ha_line)
       live_helper_assertion_cases)

let all_entries =
  List.concat_map (fun c -> c.ha_entries)
    live_helper_assertion_cases

let kind_count kind =
  List.length
    (List.filter (fun (k, _, _, _) -> k = kind) all_entries)

let kind_cases kind =
  List.length
    (List.filter
       (fun c ->
         List.exists (fun (k, _, _, _) -> k = kind)
           c.ha_entries)
       live_helper_assertion_cases)

let flagged_count kind =
  List.length
    (List.filter (fun (k, f, _, _) -> k = kind && f)
       all_entries)

let extra_sum kind =
  List.fold_left
    (fun acc (k, _, _, x) -> acc + if k = kind then x else 0)
    0 all_entries

let detail_count kind detail =
  List.length
    (List.filter
       (fun (k, _, d, _) -> k = kind && d = detail)
       all_entries)

let has_prefix prefix s =
  let n = String.length prefix in
  String.length s >= n && String.sub s 0 n = prefix

let prefix_count kind prefix =
  List.length
    (List.filter
       (fun (k, _, d, _) -> k = kind && has_prefix prefix d)
       all_entries)

let contains_char ch s =
  let rec go i =
    i < String.length s && (s.[i] = ch || go (i + 1))
  in
  go 0

let message_kinds =
  [
    Assert_holds;
    Assert_eq;
    Assert_ne;
    Bail;
    Expect;
    Context;
    With_context;
  ]

let message_details =
  List.filter_map
    (fun (k, f, d, _) ->
      if f && List.mem k message_kinds then Some d else None)
    all_entries

let distinct strings =
  List.length
    (List.sort_uniq String.compare strings)

let cases_with_any kinds =
  List.length
    (List.filter
       (fun c ->
         List.exists
           (fun (k, _, _, _) -> List.mem k kinds)
           c.ha_entries)
       live_helper_assertion_cases)

let cases_with_both kinds1 kinds2 =
  List.length
    (List.filter
       (fun c ->
         List.exists
           (fun (k, _, _, _) -> List.mem k kinds1)
           c.ha_entries
         && List.exists
              (fun (k, _, _, _) -> List.mem k kinds2)
              c.ha_entries)
       live_helper_assertion_cases)

let arm_kinds =
  [ Assert_holds; Assert_eq; Assert_ne; Assert_snapshot ]

let domain_entries domain =
  List.fold_left
    (fun acc c ->
      acc
      + if domain_of_file c.ha_file = domain then
          List.length c.ha_entries
        else 0)
    0 live_helper_assertion_cases

let domain_cases domain =
  List.length
    (List.filter
       (fun c ->
         domain_of_file c.ha_file = domain
         && c.ha_entries <> [])
       live_helper_assertion_cases)

let domain_rows domain =
  List.length
    (List.filter
       (fun c -> domain_of_file c.ha_file = domain)
       live_helper_assertion_cases)

let domain_question domain =
  List.fold_left
    (fun acc c ->
      acc
      + if domain_of_file c.ha_file = domain then
          c.ha_question
        else 0)
    0 live_helper_assertion_cases

let sum_field field =
  List.fold_left
    (fun acc c -> acc + field c)
    0 live_helper_assertion_cases

let live_helper_assertion_failure_goldens_check () =
  let registry_keys =
    List.sort String.compare
      (List.filter_map
         (fun i ->
           let open Codex_cli_live_test_fixture_surface in
           if i.lf_kind = Helper_fn then
             Some (key i.lf_file i.lf_name i.lf_line)
           else None)
         Codex_cli_live_test_fixture_surface
         .live_fixture_items)
  in
  let round31_keys =
    List.sort String.compare
      (List.map
         (fun c ->
           let open
             Codex_cli_live_test_helper_launch_surface
           in
           key c.hl_file c.hl_name c.hl_line)
         Codex_cli_live_test_helper_launch_surface
         .live_helper_launch_cases)
  in
  [
    ( "141 helper rows, set equals round-20 Helper_fn \
       registry and round-31 rows",
      live_helper_assertion_case_count = 141
      && row_keys = registry_keys
      && row_keys = round31_keys );
    ( "row order and async flags agree with round 31, \
       55 async",
      List.length
        (List.filter (fun c -> c.ha_async)
           live_helper_assertion_cases)
      = 55
      && List.for_all2
           (fun c d ->
             let open
               Codex_cli_live_test_helper_launch_surface
             in
             c.ha_file = d.hl_file && c.ha_name = d.hl_name
             && c.ha_line = d.hl_line
             && c.ha_async = d.hl_async)
           live_helper_assertion_cases
           Codex_cli_live_test_helper_launch_surface
           .live_helper_launch_cases );
    ( "282 entries in 54 helpers, 87 without",
      List.length all_entries = 282
      && List.length
           (List.filter
              (fun c -> c.ha_entries <> [])
              live_helper_assertion_cases)
         = 54
      && List.length
           (List.filter
              (fun c -> c.ha_entries = [])
              live_helper_assertion_cases)
         = 87 );
    ( "async-led: 34 of 55 async, 20 of 86 sync carry \
       entries",
      List.length
        (List.filter
           (fun c -> c.ha_async && c.ha_entries <> [])
           live_helper_assertion_cases)
      = 34
      && List.length
           (List.filter
              (fun c ->
                (not c.ha_async) && c.ha_entries <> [])
              live_helper_assertion_cases)
         = 20 );
    ( "224 integration, 47 exec, 7 support, 4 doctor \
       entries",
      domain_entries Integration_helper = 224
      && domain_entries Exec_helper = 47
      && domain_entries Support_helper = 7
      && domain_entries Doctor_helper = 4 );
    ( "95/32/9/5 rows, 30/17/5/2 helpers with entries \
       by domain",
      domain_rows Integration_helper = 95
      && domain_rows Exec_helper = 32
      && domain_rows Support_helper = 9
      && domain_rows Doctor_helper = 5
      && domain_cases Integration_helper = 30
      && domain_cases Exec_helper = 17
      && domain_cases Support_helper = 5
      && domain_cases Doctor_helper = 2 );
    ( "39 files define helpers, 24 carry entries",
      distinct
        (List.map
           (fun c -> c.ha_file)
           live_helper_assertion_cases)
      = 39
      && distinct
           (List.filter_map
              (fun c ->
                if c.ha_entries <> [] then Some c.ha_file
                else None)
              live_helper_assertion_cases)
         = 24 );
    ( "max 78 entries in one helper, three scenario \
       helpers hold 133",
      List.fold_left
        (fun acc c -> max acc (List.length c.ha_entries))
        0 live_helper_assertion_cases
      = 78
      && List.fold_left
           (fun acc c ->
             acc
             + if
                 c.ha_name = "worktree_start_and_fork"
                 || c.ha_name = "packaged_daemon_launch"
                 || c.ha_name = "daemon_startup"
               then List.length c.ha_entries
               else 0)
           0 live_helper_assertion_cases
         = 133 );
    ( "Assert_holds 68 in 21, 36 custom, 18 extra args",
      kind_count Assert_holds = 68
      && kind_cases Assert_holds = 21
      && flagged_count Assert_holds = 36
      && extra_sum Assert_holds = 18 );
    ( "Assert_eq 58 in 15, 6 custom; Assert_ne 6 in 4, \
       2 custom",
      kind_count Assert_eq = 58
      && kind_cases Assert_eq = 15
      && flagged_count Assert_eq = 6
      && extra_sum Assert_eq = 4
      && kind_count Assert_ne = 6
      && kind_cases Assert_ne = 4
      && flagged_count Assert_ne = 2 );
    ( "Assert_snapshot 3 in 2, 2 named, 1 inline",
      kind_count Assert_snapshot = 3
      && kind_cases Assert_snapshot = 2
      && flagged_count Assert_snapshot = 2
      && detail_count Assert_snapshot
           "snapshot:agents_overview_before_folder_consent"
         = 1
      && detail_count Assert_snapshot "snapshot:inline"
         = 1 );
    ( "135 assert arms in 29 helpers, 44 custom \
       messages",
      kind_count Assert_holds + kind_count Assert_eq
      + kind_count Assert_ne + kind_count Assert_snapshot
      = 135
      && cases_with_any arm_kinds = 29
      && flagged_count Assert_holds
         + flagged_count Assert_eq
         + flagged_count Assert_ne
         = 44 );
    ( "Expect 29 in 12, 18 literal, 11 non-literal",
      kind_count Expect = 29 && kind_cases Expect = 12
      && flagged_count Expect = 18
      && prefix_count Expect "dynamic:" = 11
      && detail_count Expect "dynamic:1" = 6
      && detail_count Expect "dynamic:1.." = 1 );
    ( "Context 79 in 25 all literal, 1 format; \
       With_context 10 in 5, 9 literal, 1 dynamic",
      kind_count Context = 79 && kind_cases Context = 25
      && flagged_count Context = 79
      && prefix_count Context "format:" = 1
      && kind_count With_context = 10
      && kind_cases With_context = 5
      && flagged_count With_context = 9
      && detail_count With_context "dynamic" = 1
      && extra_sum With_context = 5 );
    ( "Bail 7 in 5, Unreachable 2 argument-less, zero \
       Panic/Anyhow/Expect_err",
      kind_count Bail = 7 && kind_cases Bail = 5
      && flagged_count Bail = 7 && extra_sum Bail = 2
      && kind_count Unreachable = 2
      && flagged_count Unreachable = 0
      && kind_count Panic = 0 && kind_count Anyhow = 0
      && kind_count Expect_err = 0 );
    ( "Unwrap 1, Unwrap_or 7 (6 default), Is_ok 5, \
       Is_err 7, none negated",
      kind_count Unwrap = 1
      && detail_count Unwrap "chain" = 1
      && kind_count Unwrap_or = 7
      && kind_cases Unwrap_or = 7
      && detail_count Unwrap_or "unwrap_or_default" = 6
      && detail_count Unwrap_or "unwrap_or" = 1
      && kind_count Is_ok = 5 && kind_cases Is_ok = 3
      && kind_count Is_err = 7 && kind_cases Is_err = 5
      && flagged_count Unwrap = 0
      && flagged_count Is_ok = 0
      && flagged_count Is_err = 0 );
    ( "580 question operators, 80 await, 23 returns",
      sum_field (fun c -> c.ha_question) = 580
      && sum_field (fun c -> c.ha_await_question) = 80
      && sum_field (fun c -> c.ha_returns) = 23
      && List.length
           (List.filter
              (fun c -> c.ha_question > 0)
              live_helper_assertion_cases)
         = 100
      && List.length
           (List.filter
              (fun c -> c.ha_returns > 0)
              live_helper_assertion_cases)
         = 18 );
    ( "question split 502 integration, 31 exec, 29 \
       support, 18 doctor; max 132",
      domain_question Integration_helper = 502
      && domain_question Exec_helper = 31
      && domain_question Support_helper = 29
      && domain_question Doctor_helper = 18
      && List.fold_left
           (fun acc c -> max acc c.ha_question)
           0 live_helper_assertion_cases
         = 132 );
    ( "58 helpers propagate with no entry, 12 assert \
       with no question",
      List.length
        (List.filter
           (fun c ->
             c.ha_entries = [] && c.ha_question > 0)
           live_helper_assertion_cases)
      = 58
      && List.length
           (List.filter
              (fun c ->
                c.ha_entries <> [] && c.ha_question = 0)
              live_helper_assertion_cases)
         = 12 );
    ( "157 literal messages, 129 distinct, longest 135",
      List.length message_details = 157
      && distinct message_details = 129
      && List.fold_left
           (fun acc d -> max acc (String.length d))
           0 message_details
         = 135 );
    ( "message shapes: none empty, newline or \
       non-ASCII; 57 captures",
      List.for_all
        (fun d ->
          d <> ""
          && (not (contains_char '\n' d))
          && String.for_all (fun ch -> Char.code ch < 128) d)
        message_details
      && List.length
           (List.filter (contains_char '{') message_details)
         = 57 );
    ( "29 extra format arguments in all",
      List.fold_left
        (fun acc (_, _, _, x) -> acc + x)
        0 all_entries
      = 29 );
    ( "72 distinct context messages, 17 distinct \
       expect messages",
      distinct
        (List.filter_map
           (fun (k, f, d, _) ->
             if k = Context && f then Some d else None)
           all_entries)
      = 72
      && distinct
           (List.filter_map
              (fun (k, f, d, _) ->
                if k = Expect && f then Some d else None)
              all_entries)
         = 17 );
    ( "16 helpers assert and contextualize, 7 assert \
       and expect/unwrap, 11 contextualize only",
      cases_with_both arm_kinds [ Context; With_context ]
      = 16
      && cases_with_both arm_kinds
           [ Expect; Unwrap; Is_ok; Is_err ]
         = 7
      && cases_with_any [ Context; With_context ]
         - cases_with_both arm_kinds
             [ Context; With_context ]
         = 11 );
    ( "kind counts sum to 282",
      kind_count Assert_holds + kind_count Assert_eq
      + kind_count Assert_ne + kind_count Assert_snapshot
      + kind_count Panic + kind_count Bail
      + kind_count Anyhow + kind_count Unreachable
      + kind_count Expect + kind_count Expect_err
      + kind_count Unwrap + kind_count Unwrap_or
      + kind_count Is_ok + kind_count Is_err
      + kind_count Context + kind_count With_context
      = 282 );
  ]
