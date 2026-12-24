(* Cli completeness deepening round 26: live-test
   helper-body async / time / concurrency surface
   (2026-12-25; upstream 52baeae).

   Remaining untranscribed cli surface was 0; round
   10 transcribed the async/time/concurrency surface
   of the 424 live case bodies (Await 930 in 235
   cases, Timeout_future 52, Sleep 18, Spawn_task
   11) and rounds 20/22/24 transcribed the helper
   definitions, imports and attributes, but no round
   extracted the bodies of the 141 helper fns the
   cases drive -- the scenario helpers where the
   daemon/worktree/queue polling loops, select!
   relays and timeout budgets actually live.  This
   module transcribes that surface 1:1 per helper,
   in body order, over all 67 live-test .rs files
   (string/comment/raw-string aware, nested fn
   bodies excluded from their parent; the fn census
   reconciles exactly 565 = 424 cases + 141 helpers
   and the (file, name, line) row set equals the
   round-20 Helper_fn set exactly, while the same
   extractor over case bodies reproduces round 10
   exactly -- Await 930/235, spawn 11/8, timeout 52,
   sleep 18, Instant::now 12, select! 3, channel
   create 2 / recv 6, abort 3): 331 entries in 57
   helpers, the other 84 purely synchronous with no
   in-body clock or concurrency peer.  All 55 async
   helpers carry entries and await (integration 39,
   exec 14, doctor 1, support 1, matching round 20);
   exactly 2 sync helpers carry entries, both clock-
   only (support wait_for_exit polling with
   std::thread::sleep, doctor command building an
   assert_cmd .timeout).  Domains: integration 272
   entries in 39 helpers, exec 38/14, support 17/2,
   doctor 4/2; 39 files define helpers, 22 carry
   entries; max 96 in worktree_start_and_fork, then
   daemon_startup 30 and assert_pat_registry_
   reload 22.  The bool is ?-propagation for
   Await_point, move capture for Async_block, tokio
   (vs std thread) for Spawn_task, qualified
   spelling for Join_macro / Select_macro /
   Channel_create / Timeout_call / Wall_clock_now,
   chained-receiver form for Channel_send,
   try_recv form for Channel_recv, std::time
   qualification for Duration_ctor, tokio::time
   qualification for Instant_now, and thread-
   blocking form for Sleep_call; false for the rest.
   Awaited callee heads, channel receiver names and
   duration budgets are transcribed; awaited
   arguments and channel payloads never are.

   - Await_point 191 in 55 helpers (35 helpers carry
     awaits alone): 80 ?-propagated, 59 distinct
     callee heads -- timeout 25 (every Timeout_call
     is awaited), mount 24, send 20, received_
     requests 11, start 10, output 7, recv 5,
     rejected_start 5; 2 bare-variable awaits
     (var:exit_rx, var:exit, both ?-propagated) and
     1 block await.  Async_block 17 in 11 (plain 15,
     move 2 -- both move blocks are the tokio::spawn
     bodies in queue.rs; 10 helpers pair a block
     with a Timeout_call, the timeout-bounded
     scenario-loop shape).
   - Spawn_task 2, both tokio::spawn (the queue
     websocket servers; zero std::thread::spawn and
     zero spawn_blocking in helper bodies, unlike
     the case bodies), 1 closed by Abort_task
     (server, in assert_queue_rejects_daemon_bypass),
     the other awaited through its timeout.  Zero
     census: Thread_join (every .join( in helper
     bodies is Path::join with an argument; the
     sole empty .join() in the live suite is the
     proxy thread in a case body), Mutex_create
     (no Mutex/RwLock/Barrier/Semaphore/Notify),
     Yield_now, Block_on, Pending_future,
     Time_advance, JoinSet, spawn_local,
     AbortHandle, futures::, sleep_until, interval
     and tick -- helpers never drive a runtime,
     they only run on the case's.
   - Join_macro 1 (tokio::try_join!, mcp_login
     finish) and Select_macro 7 in 5, every one
     tokio::select! (worktree_start_and_fork 3,
     daemon_startup / proxy_parent_lifetime_relay /
     rejected_start / check_sigterm_cleanup 1 each;
     the case bodies carry only 3, so the relay
     loops live in helpers).
   - Channels: Channel_create 3 in 2, every one
     tokio::sync::mpsc::unbounded_channel (no
     oneshot/watch/broadcast, no bounded mpsc).
     Channel_send 23 in 7: only 3 are mpsc sends
     (credential_change_tx, metric_tx, tx -- exactly
     the 3 sends never awaited), the other 20 are
     awaited writer/websocket/relay sends
     (chained:writer_sender 11, writer 4,
     websocket 3, harness / environment 1 each).
     Channel_recv 13 in 5 (stdout 9, stdout_rx /
     rx / metric_rx 1 each, 1 try_recv on
     credential_change_rx): 5 awaited, 7 in select!
     arms, 1 try_recv.  5 helpers both send and
     receive in-body.
   - Clocks: Duration_ctor 33 in 16 (from_secs:30
     9, from_secs:10 6, from_secs:45 4, from_millis:
     10 3, from_secs:5 3, from_secs:1 2, and 1
     conditional from_secs:if:90/45 in daemon_
     startup; 2 spelled std::time::Duration).
     Timeout_call 25 in 16 (tokio::time::timeout
     17, bare timeout 8; budgets from_secs:30 6,
     from_secs:10 5, var:timeout 3, from_secs:5/45
     3 each, const:TEST_TIMEOUT 2, var:wait 1 --
     every budget Duration is also a Duration_ctor
     entry in the same helper) plus Timeout_at_call
     2, both bare timeout_at(var:deadline) in
     check_sigterm_cleanup, a form no case body
     uses, and Timeout_config 1, the assert_cmd
     .timeout(from_secs:45) builder in the doctor
     command helper.  Sleep_call 6 in 6: tokio::time
     ::sleep 5, all millis (10 x3, 250, 25; 3
     awaited poll loops, 2 select! arms) vs the
     sole std::thread::sleep(50) in support
     wait_for_exit.  Instant_now 4 in 3 (bare
     Instant::now 3 -- the wait_for_exit deadline
     pair and worktree started -- plus the sole
     tokio::time::Instant::now deadline in
     check_sigterm_cleanup) with Elapsed_check 1
     (started, asserting at least from_secs:15 in
     worktree_start_and_fork).  Wall_clock_now 1
     (chrono::Utc::now in daemon_startup, the
     timestamp freshness check; zero SystemTime::
     now / UNIX_EPOCH in helper bodies, those sit
     in case bodies).

   Goldens cross-check the row set against the
   round-20 Helper_fn registry (exact set equality
   on file/name/line), pin every aggregate and
   per-domain split, the timeout/await, send/await
   and recv/select identities, cross-kind overlaps
   and detail shapes.  No production deviation
   found this round: the case-body census of the
   same extractor reproduces round 10 exactly and
   the helper async/domain split reproduces round
   20 exactly.  Nothing here spawns, sleeps or
   awaits; live replay of the 424 stays with the
   differential loop.

   Reuse: ococ has no codex live-test surface;
   nothing carried verbatim per lion criterion, no
   link to ocaml_opencode_lib.  New-write share:
   100% (helper async/time/concurrency data is
   upstream semantics copied 1:1; awaited arguments
   and channel payloads deliberately not copied). *)

type helper_async_kind =
  | Await_point
  | Async_block
  | Spawn_task
  | Thread_join
  | Join_macro
  | Select_macro
  | Channel_create
  | Channel_send
  | Channel_recv
  | Mutex_create
  | Abort_task
  | Yield_now
  | Block_on
  | Pending_future
  | Duration_ctor
  | Timeout_call
  | Timeout_at_call
  | Timeout_config
  | Sleep_call
  | Time_advance
  | Instant_now
  | Elapsed_check
  | Wall_clock_now

type helper_async_domain =
  | Doctor_helper
  | Integration_helper
  | Exec_helper
  | Support_helper

type live_helper_async_case = {
  ha_file : string;
  ha_name : string;
  ha_line : int;
  ha_async : bool;
  ha_entries : (helper_async_kind * bool * string) list;
      (* kind, ?-propagated / move / tokio /
         qualified / chained / try / blocking flag,
         detail (awaited callee head / spawn form /
         channel receiver / duration budget),
         in body order *)
}

let ha file name line async_ entries =
  {
    ha_file = file;
    ha_name = name;
    ha_line = line;
    ha_async = async_;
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

let live_helper_async_cases =
  [


    (* cli/tests/app_server.rs *)
    ha "cli/tests/app_server.rs" "codex_command" 14 false [];

    (* cli/tests/app_server_daemon/package.rs *)
    ha "cli/tests/app_server_daemon/package.rs" "packaged_daemon_launch" 21 false [];

    (* cli/tests/app_server_daemon/support.rs *)
    ha "cli/tests/app_server_daemon/support.rs" "new" 24 false [];
    ha "cli/tests/app_server_daemon/support.rs" "command" 75 false [];
    ha "cli/tests/app_server_daemon/support.rs" "lifecycle" 81 false [];
    ha "cli/tests/app_server_daemon/support.rs" "pid" 94 false [];
    ha "cli/tests/app_server_daemon/support.rs" "drop" 104 false [];
    ha "cli/tests/app_server_daemon/support.rs" "signal" 116 false [];
    ha "cli/tests/app_server_daemon/support.rs" "wait_for_exit" 126 false
      [(Instant_now, false, "Instant::now"); (Duration_ctor, false, "from_secs:30"); (Instant_now, false, "Instant::now");
       (Sleep_call, true, "std::thread::sleep:from_millis:50"); (Duration_ctor, false, "from_millis:50")];

    (* cli/tests/app_server_daemon_windows.rs *)
    ha "cli/tests/app_server_daemon_windows.rs" "drop" 56 false [];

    (* cli/tests/cloud_config.rs *)
    ha "cli/tests/cloud_config.rs" "for_backend" 59 true
      [(Await_point, false, "start"); (Await_point, true, "load_config_toml_with_layer_stack")];
    ha "cli/tests/cloud_config.rs" "new" 105 true
      [(Await_point, true, "for_backend"); (Await_point, false, "mount")];
    ha "cli/tests/cloud_config.rs" "command" 142 false [];
    ha "cli/tests/cloud_config.rs" "output" 160 true
      [(Await_point, true, "output")];
    ha "cli/tests/cloud_config.rs" "assert_user_config_unchanged" 173 false [];
    ha "cli/tests/cloud_config.rs" "mock_startup_bundle" 475 true
      [(Await_point, false, "reset"); (Await_point, false, "mount")];
    ha "cli/tests/cloud_config.rs" "successful_json" 535 true
      [(Await_point, true, "output")];
    ha "cli/tests/cloud_config.rs" "check_registration" 764 true
      [(Await_point, true, "for_backend"); (Await_point, false, "mock_startup_bundle"); (Await_point, false, "mount");
       (Timeout_call, false, "from_secs:30"); (Duration_ctor, false, "from_secs:30"); (Await_point, true, "timeout");
       (Await_point, false, "received_requests")];

    (* cli/tests/common/remote_exec.rs *)
    ha "cli/tests/common/remote_exec.rs" "start" 38 true
      [(Await_point, false, "start_mock_server"); (Await_point, false, "mount_as_scoped"); (Await_point, true, "build");
       (Timeout_call, false, "from_secs:30"); (Duration_ctor, false, "from_secs:30"); (Async_block, false, "plain");
       (Sleep_call, false, "tokio::time::sleep:from_millis:10"); (Duration_ctor, false, "from_millis:10"); (Await_point, false, "sleep");
       (Await_point, true, "timeout"); (Await_point, true, "connect"); (Await_point, true, "request_typed")];
    ha "cli/tests/common/remote_exec.rs" "caller_command" 109 false [];

    (* cli/tests/daemon_startup.rs *)
    ha "cli/tests/daemon_startup.rs" "check_terminal_resume_procfs" 16 false [];
    ha "cli/tests/daemon_startup.rs" "daemon_startup" 241 true
      [(Await_point, false, "create_mock_responses_server_sequence_unchecked"); (Await_point, true, "prepare_private_socket_directory"); (Async_block, false, "plain");
       (Await_point, true, "spawn_pty_process"); (Duration_ctor, false, "from_secs:if:90/45"); (Timeout_call, true, "var:timeout");
       (Async_block, false, "plain"); (Select_macro, true, "tokio::select!"); (Channel_recv, false, "stdout");
       (Sleep_call, false, "tokio::time::sleep:from_millis:250"); (Duration_ctor, false, "from_millis:250"); (Channel_send, false, "writer");
       (Await_point, true, "send"); (Channel_send, false, "writer"); (Await_point, true, "send");
       (Await_point, true, "output"); (Channel_send, false, "writer"); (Await_point, true, "send");
       (Channel_send, false, "writer"); (Await_point, true, "send"); (Wall_clock_now, true, "chrono::Utc::now");
       (Channel_recv, false, "stdout"); (Await_point, false, "recv"); (Await_point, false, "timeout");
       (Timeout_call, true, "from_secs:5"); (Duration_ctor, false, "from_secs:5"); (Await_point, true, "timeout");
       (Await_point, false, "block"); (Await_point, false, "received_responses_requests"); (Await_point, true, "build")];

    (* cli/tests/debug_clear_memories.rs *)
    ha "cli/tests/debug_clear_memories.rs" "codex_command" 9 false [];

    (* cli/tests/debug_models.rs *)
    ha "cli/tests/debug_models.rs" "codex_command" 6 false [];

    (* cli/tests/doctor_enterprise_network.rs *)
    ha "cli/tests/doctor_enterprise_network.rs" "local_provider" 24 true
      [(Await_point, false, "start"); (Await_point, false, "mount")];
    ha "cli/tests/doctor_enterprise_network.rs" "local_command" 46 false [];
    ha "cli/tests/doctor_enterprise_network.rs" "doctor_report" 454 false [];

    (* cli/tests/doctor_path_safety.rs *)
    ha "cli/tests/doctor_path_safety.rs" "new" 36 false [];
    ha "cli/tests/doctor_path_safety.rs" "command" 118 false
      [(Timeout_config, false, "from_secs:45"); (Duration_ctor, false, "from_secs:45")];

    (* cli/tests/exec_server.rs *)
    ha "cli/tests/exec_server.rs" "codex_command" 64 false [];
    ha "cli/tests/exec_server.rs" "assert_pat_registry_reload" 219 true
      [(Await_point, false, "start"); (Await_point, false, "mount"); (Await_point, false, "start");
       (Await_point, false, "mount"); (Await_point, false, "mount"); (Await_point, false, "mount");
       (Duration_ctor, false, "from_secs:11"); (Await_point, false, "mount"); (Await_point, false, "start");
       (Channel_create, true, "tokio::sync::mpsc::unbounded_channel"); (Channel_send, false, "credential_change_tx"); (Await_point, false, "mount");
       (Await_point, false, "mount"); (Timeout_call, true, "from_secs:30"); (Duration_ctor, false, "from_secs:30");
       (Await_point, false, "timeout"); (Await_point, false, "received_requests"); (Channel_recv, true, "try_recv:credential_change_rx");
       (Await_point, false, "verify"); (Await_point, false, "verify"); (Await_point, false, "verify");
       (Await_point, false, "received_requests")];
    ha "cli/tests/exec_server.rs" "accept_parent_lifetime_websocket" 1041 true
      [(Timeout_call, true, "var:timeout"); (Await_point, false, "timeout"); (Timeout_call, true, "var:timeout");
       (Await_point, false, "timeout")];
    ha "cli/tests/exec_server.rs" "registered_parent_lifetime_executor_public_key" 1054 true
      [(Await_point, false, "received_requests")];
    ha "cli/tests/exec_server.rs" "proxy_parent_lifetime_relay" 1069 true
      [(Select_macro, true, "tokio::select!"); (Channel_send, false, "harness"); (Await_point, true, "send");
       (Channel_send, false, "environment"); (Await_point, true, "send")];
    ha "cli/tests/exec_server.rs" "send_json_line" 1241 true
      [(Await_point, true, "write_all"); (Await_point, true, "flush")];
    ha "cli/tests/exec_server.rs" "wait_for_response" 1300 true
      [(Await_point, true, "read_line")];
    ha "cli/tests/exec_server.rs" "assert_metric_point" 1320 false [];

    (* cli/tests/features.rs *)
    ha "cli/tests/features.rs" "codex_command" 22 false [];

    (* cli/tests/login.rs *)
    ha "cli/tests/login.rs" "codex_command" 33 false [];
    ha "cli/tests/login.rs" "workload_identity_command" 39 false [];
    ha "cli/tests/login.rs" "write_file_auth_config" 51 false [];
    ha "cli/tests/login.rs" "read_auth_json" 59 false [];

    (* cli/tests/marketplace_add.rs *)
    ha "cli/tests/marketplace_add.rs" "codex_command" 11 false [];
    ha "cli/tests/marketplace_add.rs" "write_marketplace_source" 17 false [];

    (* cli/tests/marketplace_remove.rs *)
    ha "cli/tests/marketplace_remove.rs" "codex_command" 12 false [];
    ha "cli/tests/marketplace_remove.rs" "configured_marketplace_update" 18 false [];
    ha "cli/tests/marketplace_remove.rs" "write_installed_marketplace" 27 false [];

    (* cli/tests/marketplace_upgrade.rs *)
    ha "cli/tests/marketplace_upgrade.rs" "codex_command" 10 false [];

    (* cli/tests/mcp_add_remove.rs *)
    ha "cli/tests/mcp_add_remove.rs" "codex_command" 17 false [];

    (* cli/tests/mcp_list.rs *)
    ha "cli/tests/mcp_list.rs" "codex_command" 32 false [];
    ha "cli/tests/mcp_list.rs" "configure_http_oauth_server" 38 true
      [(Await_point, true, "load_global_mcp_servers")];

    (* cli/tests/mcp_login.rs *)
    ha "cli/tests/mcp_login.rs" "new" 41 true
      [(Await_point, false, "with_scopes")];
    ha "cli/tests/mcp_login.rs" "with_scopes" 45 true
      [(Await_point, false, "start"); (Await_point, false, "mount_oauth")];
    ha "cli/tests/mcp_login.rs" "mount_oauth" 75 true
      [(Await_point, false, "mount"); (Await_point, false, "mount")];
    ha "cli/tests/mcp_login.rs" "mount_resource_metadata" 112 true
      [(Await_point, false, "mount"); (Await_point, false, "mount")];
    ha "cli/tests/mcp_login.rs" "start" 136 true
      [(Await_point, false, "read_authorization_url"); (Timeout_call, false, "from_secs:1"); (Duration_ctor, false, "from_secs:1");
       (Await_point, false, "timeout")];
    ha "cli/tests/mcp_login.rs" "read_authorization_url" 173 true
      [(Timeout_call, false, "const:TEST_TIMEOUT"); (Async_block, false, "plain"); (Await_point, true, "read_line");
       (Await_point, false, "timeout")];
    ha "cli/tests/mcp_login.rs" "callback" 201 false [];
    ha "cli/tests/mcp_login.rs" "finish" 212 true
      [(Timeout_call, false, "const:TEST_TIMEOUT"); (Async_block, false, "plain"); (Join_macro, true, "tokio::try_join!");
       (Await_point, false, "timeout")];
    ha "cli/tests/mcp_login.rs" "assert_no_browser_exchanges_pasted_callback_and_saves_credentials" 332 true
      [(Await_point, true, "start"); (Await_point, true, "write_all"); (Await_point, true, "finish");
       (Await_point, false, "received_requests")];

    (* cli/tests/plugin_cli.rs *)
    ha "cli/tests/plugin_cli.rs" "marketplace_list_row" 38 false [];
    ha "cli/tests/plugin_cli.rs" "codex_command" 46 false [];
    ha "cli/tests/plugin_cli.rs" "codex_command_in" 53 false [];
    ha "cli/tests/plugin_cli.rs" "configured_local_marketplace" 59 false [];
    ha "cli/tests/plugin_cli.rs" "write_plugins_enabled_config" 68 false [];
    ha "cli/tests/plugin_cli.rs" "write_marketplace_source_with_manifest" 78 false [];
    ha "cli/tests/plugin_cli.rs" "write_marketplace_source" 99 false [];
    ha "cli/tests/plugin_cli.rs" "write_marketplace_source_with_explicit_empty_products" 117 false [];
    ha "cli/tests/plugin_cli.rs" "setup_local_marketplace" 138 false [];
    ha "cli/tests/plugin_cli.rs" "setup_unconfigured_local_marketplace" 152 false [];
    ha "cli/tests/plugin_cli.rs" "setup_local_marketplace_with_explicit_empty_products" 160 false [];
    ha "cli/tests/plugin_cli.rs" "setup_configured_marketplace_without_manifest" 174 false [];
    ha "cli/tests/plugin_cli.rs" "setup_configured_marketplace_with_malformed_manifest" 187 false [];
    ha "cli/tests/plugin_cli.rs" "setup_local_marketplace_with_implicit_system_roots" 209 false [];
    ha "cli/tests/plugin_cli.rs" "setup_custom_marketplace_under_implicit_system_root" 244 false [];
    ha "cli/tests/plugin_cli.rs" "remove_installed_plugin_config" 264 false [];
    ha "cli/tests/plugin_cli.rs" "setup_configured_local_marketplace_with_missing_source" 288 false [];
    ha "cli/tests/plugin_cli.rs" "setup_configured_local_marketplace_with_invalid_name" 302 false [];
    ha "cli/tests/plugin_cli.rs" "assert_configured_marketplace_snapshot_failure" 317 false [];
    ha "cli/tests/plugin_cli.rs" "assert_marketplace_failure" 332 false [];
    ha "cli/tests/plugin_cli.rs" "assert_plugin_list_succeeds_when_stdout_closes_early" 654 true
      [(Await_point, true, "read_exact"); (Await_point, true, "wait_with_output")];
    ha "cli/tests/plugin_cli.rs" "sample_remote_plugin_bundle" 1194 false [];
    ha "cli/tests/plugin_cli.rs" "new" 1222 true
      [(Await_point, false, "start"); (Await_point, false, "mount")];
    ha "cli/tests/plugin_cli.rs" "write_local_curated_marketplace" 1262 false [];
    ha "cli/tests/plugin_cli.rs" "run" 1295 true
      [(Await_point, true, "output")];
    ha "cli/tests/plugin_cli.rs" "success" 1309 true
      [(Await_point, true, "run")];
    ha "cli/tests/plugin_cli.rs" "expected_remote_installation" 1320 false [];

    (* cli/tests/queue.rs *)
    ha "cli/tests/queue.rs" "socket_test_home" 31 false [];
    ha "cli/tests/queue.rs" "respond_to_queue_request" 40 true
      [(Await_point, true, "accept_async"); (Await_point, false, "next"); (Channel_send, false, "websocket");
       (Await_point, true, "send"); (Await_point, false, "next"); (Await_point, false, "next");
       (Channel_send, false, "websocket"); (Await_point, true, "send"); (Await_point, false, "next");
       (Channel_send, false, "websocket"); (Await_point, true, "send")];
    ha "cli/tests/queue.rs" "run_remote_queue_command" 225 true
      [(Await_point, true, "bind"); (Spawn_task, true, "tokio::spawn"); (Async_block, true, "move");
       (Await_point, true, "accept"); (Await_point, false, "respond_to_queue_request"); (Await_point, true, "output");
       (Timeout_call, true, "from_secs:5"); (Duration_ctor, true, "from_secs:5"); (Await_point, false, "timeout")];
    ha "cli/tests/queue.rs" "wait_for_socket" 273 true
      [(Timeout_call, false, "from_secs:30"); (Duration_ctor, false, "from_secs:30"); (Async_block, false, "plain");
       (Sleep_call, false, "tokio::time::sleep:from_millis:10"); (Duration_ctor, false, "from_millis:10"); (Await_point, false, "sleep");
       (Await_point, true, "timeout")];
    ha "cli/tests/queue.rs" "assert_queue_rejects_daemon_bypass" 991 true
      [(Spawn_task, true, "tokio::spawn"); (Async_block, true, "move"); (Await_point, false, "accept");
       (Await_point, true, "output"); (Abort_task, false, "server")];

    (* cli/tests/rollout_trace.rs *)
    ha "cli/tests/rollout_trace.rs" "reduce_with_recording_binary" 333 true
      [(Await_point, true, "output")];

    (* cli/tests/sandbox_cloud_config.rs *)
    ha "cli/tests/sandbox_cloud_config.rs" "run_cloud_sandbox" 253 true
      [(Await_point, true, "run_cloud_sandbox_command")];
    ha "cli/tests/sandbox_cloud_config.rs" "run_cloud_sandbox_command" 271 true
      [(Await_point, false, "start"); (Await_point, true, "load_config_toml_with_layer_stack"); (Await_point, false, "mount");
       (Await_point, false, "received_requests"); (Await_point, false, "verify")];

    (* cli/tests/sandbox_network_proxy.rs *)
    ha "cli/tests/sandbox_network_proxy.rs" "sandbox_unavailable" 18 false [];

    (* cli/tests/sandbox_tty.rs *)
    ha "cli/tests/sandbox_tty.rs" "run_probe" 93 true
      [(Await_point, true, "spawn_pty_process"); (Timeout_call, true, "from_secs:30"); (Duration_ctor, false, "from_secs:30");
       (Async_block, false, "plain"); (Channel_recv, false, "stdout_rx"); (Await_point, false, "recv");
       (Channel_send, true, "chained:writer_sender"); (Await_point, true, "send"); (Await_point, true, "var:exit_rx");
       (Await_point, false, "timeout")];

    (* cli/tests/shared_sandbox_launcher.rs *)
    ha "cli/tests/shared_sandbox_launcher.rs" "sandbox_available" 29 false [];
    ha "cli/tests/shared_sandbox_launcher.rs" "sandbox_available" 46 false [];
    ha "cli/tests/shared_sandbox_launcher.rs" "spawn_launcher" 95 false [];
    ha "cli/tests/shared_sandbox_launcher.rs" "start_launcher" 111 true
      [(Await_point, true, "next_event")];
    ha "cli/tests/shared_sandbox_launcher.rs" "next_event" 120 true
      [(Timeout_call, false, "from_secs:45"); (Duration_ctor, false, "from_secs:45"); (Await_point, true, "timeout")];
    ha "cli/tests/shared_sandbox_launcher.rs" "stop_launcher" 160 true
      [(Timeout_call, false, "from_secs:10"); (Duration_ctor, false, "from_secs:10"); (Await_point, true, "timeout")];

    (* cli/tests/update.rs *)
    ha "cli/tests/update.rs" "codex_command" 6 false [];

    (* cli/tests/worktree.rs *)
    ha "cli/tests/worktree.rs" "git" 20 false [];
    ha "cli/tests/worktree.rs" "feed" 44 false [];
    ha "cli/tests/worktree.rs" "rejected_start" 77 true
      [(Await_point, true, "spawn_pty_process"); (Timeout_call, true, "from_secs:45"); (Duration_ctor, false, "from_secs:45");
       (Async_block, false, "plain"); (Select_macro, true, "tokio::select!"); (Channel_recv, false, "stdout");
       (Await_point, true, "var:exit"); (Channel_send, true, "chained:writer_sender"); (Await_point, true, "send");
       (Await_point, false, "timeout")];
    ha "cli/tests/worktree.rs" "worktree_start_and_fork" 151 true
      [(Await_point, false, "start"); (Await_point, true, "build"); (Channel_create, true, "tokio::sync::mpsc::unbounded_channel");
       (Channel_send, false, "metric_tx"); (Await_point, false, "mount"); (Await_point, false, "mount");
       (Channel_create, true, "tokio::sync::mpsc::unbounded_channel"); (Channel_send, false, "tx"); (Await_point, false, "mount");
       (Await_point, true, "rejected_start"); (Await_point, true, "rejected_start"); (Await_point, true, "spawn_pty_process");
       (Timeout_call, true, "from_secs:45"); (Duration_ctor, false, "from_secs:45"); (Async_block, false, "plain");
       (Select_macro, true, "tokio::select!"); (Channel_recv, false, "rx"); (Channel_recv, false, "stdout");
       (Channel_send, true, "chained:writer_sender"); (Await_point, true, "send"); (Await_point, false, "timeout");
       (Timeout_call, true, "from_secs:10"); (Duration_ctor, false, "from_secs:10"); (Await_point, true, "timeout");
       (Timeout_call, true, "from_secs:10"); (Duration_ctor, false, "from_secs:10"); (Async_block, false, "plain");
       (Channel_send, true, "chained:writer_sender"); (Await_point, true, "send"); (Await_point, true, "find_thread_name_by_id");
       (Select_macro, true, "tokio::select!"); (Channel_recv, false, "stdout"); (Channel_send, true, "chained:writer_sender");
       (Await_point, true, "send"); (Sleep_call, false, "tokio::time::sleep:from_millis:25"); (Duration_ctor, false, "from_millis:25");
       (Await_point, false, "timeout"); (Channel_send, true, "chained:writer_sender"); (Await_point, true, "send");
       (Timeout_call, true, "from_secs:10"); (Duration_ctor, false, "from_secs:10"); (Async_block, false, "plain");
       (Channel_recv, false, "stdout"); (Await_point, false, "recv"); (Channel_send, true, "chained:writer_sender");
       (Await_point, true, "send"); (Await_point, false, "timeout"); (Channel_send, true, "chained:writer_sender");
       (Await_point, true, "send"); (Instant_now, false, "Instant::now"); (Duration_ctor, false, "from_secs:30");
       (Duration_ctor, false, "from_secs:10"); (Timeout_call, true, "var:wait"); (Async_block, false, "plain");
       (Select_macro, true, "tokio::select!"); (Channel_recv, false, "metric_rx"); (Channel_recv, false, "stdout");
       (Channel_send, true, "chained:writer_sender"); (Await_point, true, "send"); (Await_point, false, "timeout");
       (Elapsed_check, false, "started"); (Duration_ctor, false, "from_secs:15"); (Channel_send, true, "chained:writer_sender");
       (Await_point, true, "send"); (Timeout_call, true, "from_secs:10"); (Duration_ctor, false, "from_secs:10");
       (Async_block, false, "plain"); (Channel_recv, false, "stdout"); (Await_point, false, "recv");
       (Await_point, false, "timeout"); (Channel_send, true, "chained:writer_sender"); (Await_point, true, "send");
       (Timeout_call, true, "from_secs:30"); (Duration_ctor, false, "from_secs:30"); (Await_point, false, "timeout");
       (Timeout_call, true, "from_secs:1"); (Duration_ctor, false, "from_secs:1"); (Async_block, false, "plain");
       (Channel_recv, false, "stdout"); (Await_point, false, "recv"); (Await_point, false, "timeout");
       (Await_point, false, "received_requests"); (Await_point, true, "open_read_write_pool"); (Await_point, true, "execute");
       (Await_point, false, "close"); (Await_point, false, "received_requests"); (Await_point, false, "mount");
       (Await_point, true, "rejected_start"); (Await_point, false, "received_requests"); (Await_point, false, "reset");
       (Await_point, false, "received_requests"); (Await_point, false, "mount"); (Await_point, true, "rejected_start");
       (Await_point, false, "received_requests"); (Await_point, false, "reset"); (Await_point, true, "rejected_start")];
    ha "cli/tests/worktree.rs" "drop" 279 false [];

    (* exec/tests/event_processor_with_json_output.rs *)
    ha "exec/tests/event_processor_with_json_output.rs" "final_answer_events" 1596 false [];
    ha "exec/tests/event_processor_with_json_output.rs" "check_streamed_final_message" 1831 false [];

    (* exec/tests/suite/approval_policy.rs *)
    ha "exec/tests/suite/approval_policy.rs" "run_exec_with_config" 7 true
      [(Await_point, false, "start_mock_server"); (Await_point, false, "mount_sse_once")];
    ha "exec/tests/suite/approval_policy.rs" "run_exec_with_auto_review_config" 34 true
      [(Await_point, true, "run_exec_with_config")];

    (* exec/tests/suite/completion_backfill_tests.rs *)
    ha "exec/tests/suite/completion_backfill_tests.rs" "body_contains" 17 false [];

    (* exec/tests/suite/daybreak.rs *)
    ha "exec/tests/suite/daybreak.rs" "started_thread" 9 false [];
    ha "exec/tests/suite/daybreak.rs" "configured_daybreak_exec" 225 true
      [(Await_point, false, "start_mock_server"); (Await_point, false, "mount"); (Await_point, false, "mount")];

    (* exec/tests/suite/ephemeral.rs *)
    ha "exec/tests/suite/ephemeral.rs" "exec_sse_response" 10 false [];
    ha "exec/tests/suite/ephemeral.rs" "session_rollout_count" 18 false [];

    (* exec/tests/suite/resume.rs *)
    ha "exec/tests/suite/resume.rs" "find_session_file_containing_marker" 20 false [];
    ha "exec/tests/suite/resume.rs" "extract_conversation_id" 68 false [];
    ha "exec/tests/suite/resume.rs" "last_user_image_count" 80 false [];
    ha "exec/tests/suite/resume.rs" "exec_sse_response" 113 false [];
    ha "exec/tests/suite/resume.rs" "mount_exec_responses" 123 true
      [(Await_point, false, "mount_sse_sequence")];

    (* exec/tests/suite/sandbox.rs *)
    ha "exec/tests/suite/sandbox.rs" "spawn_command_under_sandbox" 15 true
      [(Await_point, false, "build_exec_request")];
    ha "exec/tests/suite/sandbox.rs" "linux_sandbox_test_env" 101 true
      [(Await_point, false, "can_apply_linux_sandbox_policy")];
    ha "exec/tests/suite/sandbox.rs" "can_apply_linux_sandbox_policy" 124 true
      [(Await_point, false, "spawn_command_under_sandbox"); (Await_point, false, "wait")];
    ha "exec/tests/suite/sandbox.rs" "unix_sock_body" 419 false [];
    ha "exec/tests/suite/sandbox.rs" "run_code_under_sandbox" 505 true
      [(Await_point, true, "spawn_command_under_sandbox"); (Await_point, true, "wait"); (Await_point, false, "child_body")];

    (* exec/tests/suite/seatbelt.rs *)
    ha "exec/tests/suite/seatbelt.rs" "workspace_fixture" 122 false [];
    ha "exec/tests/suite/seatbelt.rs" "permission_profile" 133 false [];
    ha "exec/tests/suite/seatbelt.rs" "denied_glob_profile" 154 false [];
    ha "exec/tests/suite/seatbelt.rs" "run_sandboxed_command" 164 true
      [(Await_point, false, "spawn_command_under_sandbox"); (Await_point, false, "wait_with_output")];
    ha "exec/tests/suite/seatbelt.rs" "run_path_command" 184 true
      [(Await_point, false, "run_sandboxed_command")];
    ha "exec/tests/suite/seatbelt.rs" "assert_denied_read" 198 true
      [(Await_point, false, "run_path_command")];
    ha "exec/tests/suite/seatbelt.rs" "assert_file_contents" 212 false [];
    ha "exec/tests/suite/seatbelt.rs" "run_shell_command" 216 true
      [(Await_point, false, "run_sandboxed_command")];
    ha "exec/tests/suite/seatbelt.rs" "run_after_policy_applied" 236 true
      [(Await_point, false, "spawn_command_under_sandbox"); (Timeout_call, true, "from_secs:5"); (Duration_ctor, false, "from_secs:5");
       (Async_block, false, "plain"); (Sleep_call, false, "tokio::time::sleep:from_millis:10"); (Duration_ctor, false, "from_millis:10");
       (Await_point, false, "sleep"); (Await_point, false, "timeout"); (Await_point, false, "wait_with_output")];

    (* exec/tests/suite/server_error_exit.rs *)
    ha "exec/tests/suite/server_error_exit.rs" "command" 33 false [];
    ha "exec/tests/suite/server_error_exit.rs" "check_sigterm_cleanup" 102 true
      [(Await_point, false, "start_mock_server"); (Await_point, false, "mount_sse_once"); (Select_macro, true, "tokio::select!");
       (Await_point, true, "read_exact"); (Instant_now, true, "tokio::time::Instant::now"); (Duration_ctor, true, "from_secs:30");
       (Timeout_at_call, false, "var:deadline"); (Await_point, true, "timeout_at"); (Timeout_at_call, false, "var:deadline");
       (Await_point, true, "timeout_at")];

    (* exec/tests/suite/worktree.rs *)
    ha "exec/tests/suite/worktree.rs" "git" 24 false [];
    ha "exec/tests/suite/worktree.rs" "started_thread" 43 false [];
  ]

let live_helper_async_case_count =
  List.length live_helper_async_cases

let key file name line =
  file ^ "\t" ^ name ^ "\t" ^ string_of_int line

let row_keys =
  List.sort String.compare
    (List.map
       (fun c -> key c.ha_file c.ha_name c.ha_line)
       live_helper_async_cases)

let all_entries =
  List.concat_map (fun c -> c.ha_entries)
    live_helper_async_cases

let kind_count kind =
  List.length
    (List.filter (fun (k, _, _) -> k = kind) all_entries)

let kind_cases kind =
  List.length
    (List.filter
       (fun c ->
         List.exists (fun (k, _, _) -> k = kind)
           c.ha_entries)
       live_helper_async_cases)

let detail_count kind detail =
  List.length
    (List.filter
       (fun (k, _, d) -> k = kind && d = detail)
       all_entries)

let flagged_count kind =
  List.length
    (List.filter (fun (k, q, _) -> k = kind && q)
       all_entries)

let cases_with kinds =
  List.length
    (List.filter
       (fun c ->
         List.for_all
           (fun kind ->
             List.exists (fun (k, _, _) -> k = kind)
               c.ha_entries)
           kinds)
       live_helper_async_cases)

let domain_entries domain =
  List.fold_left
    (fun acc c ->
      acc
      + if domain_of_file c.ha_file = domain then
          List.length c.ha_entries
        else 0)
    0 live_helper_async_cases

let domain_cases domain =
  List.length
    (List.filter
       (fun c ->
         domain_of_file c.ha_file = domain
         && c.ha_entries <> [])
       live_helper_async_cases)

let domain_rows domain =
  List.length
    (List.filter
       (fun c -> domain_of_file c.ha_file = domain)
       live_helper_async_cases)

let live_helper_async_goldens_check () =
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
  [
    ( "141 helper rows, set equals round-20 Helper_fn \
       registry",
      live_helper_async_case_count = 141
      && row_keys = registry_keys );
    ( "331 entries in 57 helpers, 84 without",
      List.length all_entries = 331
      && List.length
           (List.filter
              (fun c -> c.ha_entries <> [])
              live_helper_async_cases)
         = 57
      && List.length
           (List.filter
              (fun c -> c.ha_entries = [])
              live_helper_async_cases)
         = 84 );
    ( "55 async helpers, every one with entries and \
       awaiting",
      List.length
        (List.filter (fun c -> c.ha_async)
           live_helper_async_cases)
      = 55
      && List.for_all
           (fun c ->
             (not c.ha_async)
             || List.exists
                  (fun (k, _, _) -> k = Await_point)
                  c.ha_entries)
           live_helper_async_cases );
    ( "exactly 2 sync helpers carry entries",
      List.length
        (List.filter
           (fun c ->
             (not c.ha_async) && c.ha_entries <> [])
           live_helper_async_cases)
      = 2 );
    ( "272 integration, 38 exec, 17 support, 4 doctor \
       entries",
      domain_entries Integration_helper = 272
      && domain_entries Exec_helper = 38
      && domain_entries Support_helper = 17
      && domain_entries Doctor_helper = 4 );
    ( "95 integration, 32 exec, 9 support, 5 doctor rows",
      domain_rows Integration_helper = 95
      && domain_rows Exec_helper = 32
      && domain_rows Support_helper = 9
      && domain_rows Doctor_helper = 5 );
    ( "39 integration, 14 exec, 2 support, 2 doctor \
       helpers with entries",
      domain_cases Integration_helper = 39
      && domain_cases Exec_helper = 14
      && domain_cases Support_helper = 2
      && domain_cases Doctor_helper = 2 );
    ( "max 96 entries in one helper",
      List.fold_left
        (fun acc c -> max acc (List.length c.ha_entries))
        0 live_helper_async_cases
      = 96 );
    ( "35 helpers carry Await_point entries alone",
      List.length
        (List.filter
           (fun c ->
             c.ha_entries <> []
             && List.for_all
                  (fun (k, _, _) -> k = Await_point)
                  c.ha_entries)
           live_helper_async_cases)
      = 35 );
    ( "191 awaits in 55 helpers, 80 ?-propagated",
      kind_count Await_point = 191
      && kind_cases Await_point = 55
      && flagged_count Await_point = 80
      && detail_count Await_point "timeout" = 25
      && detail_count Await_point "mount" = 24
      && detail_count Await_point "send" = 20
      && detail_count Await_point "recv" = 5
      && detail_count Await_point "var:exit_rx" = 1
      && detail_count Await_point "block" = 1 );
    ( "59 distinct awaited callee heads",
      List.length
        (List.sort_uniq String.compare
           (List.filter_map
              (fun (k, _, d) ->
                if k = Await_point then Some d else None)
              all_entries))
      = 59 );
    ( "17 async blocks in 11 helpers, 2 move",
      kind_count Async_block = 17
      && kind_cases Async_block = 11
      && flagged_count Async_block = 2
      && cases_with [ Async_block; Spawn_task ] = 2
      && cases_with [ Async_block; Timeout_call ] = 10 );
    ( "2 tokio spawns in 2 helpers, 1 abort",
      kind_count Spawn_task = 2
      && kind_cases Spawn_task = 2
      && flagged_count Spawn_task = 2
      && detail_count Spawn_task "tokio::spawn" = 2
      && kind_count Abort_task = 1
      && detail_count Abort_task "server" = 1
      && cases_with [ Spawn_task; Abort_task ] = 1 );
    ( "zero thread join, mutex, yield, block_on, \
       pending, advance",
      kind_count Thread_join = 0
      && kind_count Mutex_create = 0
      && kind_count Yield_now = 0
      && kind_count Block_on = 0
      && kind_count Pending_future = 0
      && kind_count Time_advance = 0 );
    ( "1 try_join, 7 select! in 5 helpers",
      kind_count Join_macro = 1
      && detail_count Join_macro "tokio::try_join!" = 1
      && kind_count Select_macro = 7
      && kind_cases Select_macro = 5
      && flagged_count Select_macro = 7
      && cases_with [ Select_macro; Channel_recv ] = 3 );
    ( "3 unbounded mpsc creates in 2 helpers",
      kind_count Channel_create = 3
      && kind_cases Channel_create = 2
      && flagged_count Channel_create = 3
      && detail_count Channel_create
           "tokio::sync::mpsc::unbounded_channel"
         = 3 );
    ( "23 sends in 7 helpers, 11 chained writer_sender",
      kind_count Channel_send = 23
      && kind_cases Channel_send = 7
      && flagged_count Channel_send = 11
      && detail_count Channel_send
           "chained:writer_sender"
         = 11
      && detail_count Channel_send "writer" = 4
      && detail_count Channel_send "websocket" = 3 );
    ( "13 receives in 5 helpers, 1 try_recv",
      kind_count Channel_recv = 13
      && kind_cases Channel_recv = 5
      && flagged_count Channel_recv = 1
      && detail_count Channel_recv "stdout" = 9
      && detail_count Channel_recv
           "try_recv:credential_change_rx"
         = 1
      && cases_with [ Channel_send; Channel_recv ] = 5
      && cases_with [ Channel_create; Channel_send ] = 2
      && cases_with [ Channel_create; Channel_recv ] = 2 );
    ( "send/await and recv/await identities",
      detail_count Await_point "send"
      = kind_count Channel_send - 3
      && detail_count Await_point "recv" = 5 );
    ( "33 durations in 16 helpers, 2 std-qualified",
      kind_count Duration_ctor = 33
      && kind_cases Duration_ctor = 16
      && flagged_count Duration_ctor = 2
      && detail_count Duration_ctor "from_secs:30" = 9
      && detail_count Duration_ctor "from_secs:10" = 6
      && detail_count Duration_ctor "from_secs:45" = 4
      && detail_count Duration_ctor "from_secs:if:90/45"
         = 1 );
    ( "25 timeouts in 16 helpers, every one awaited",
      kind_count Timeout_call = 25
      && kind_cases Timeout_call = 16
      && flagged_count Timeout_call = 17
      && detail_count Timeout_call "from_secs:30" = 6
      && detail_count Timeout_call "from_secs:10" = 5
      && detail_count Timeout_call "var:timeout" = 3
      && detail_count Timeout_call "const:TEST_TIMEOUT"
         = 2
      && detail_count Await_point "timeout"
         = kind_count Timeout_call
      && cases_with [ Timeout_call; Await_point ] = 16 );
    ( "2 timeout_at on var:deadline, 1 timeout config",
      kind_count Timeout_at_call = 2
      && kind_cases Timeout_at_call = 1
      && detail_count Timeout_at_call "var:deadline" = 2
      && detail_count Await_point "timeout_at" = 2
      && kind_count Timeout_config = 1
      && detail_count Timeout_config "from_secs:45" = 1 );
    ( "6 sleeps in 6 helpers, 1 thread-blocking",
      kind_count Sleep_call = 6
      && kind_cases Sleep_call = 6
      && flagged_count Sleep_call = 1
      && detail_count Sleep_call
           "tokio::time::sleep:from_millis:10"
         = 3
      && detail_count Sleep_call
           "std::thread::sleep:from_millis:50"
         = 1
      && detail_count Await_point "sleep" = 3
      && cases_with [ Sleep_call; Duration_ctor ] = 6 );
    ( "4 instant-now in 3 helpers, 1 elapsed, 1 wall \
       clock",
      kind_count Instant_now = 4
      && kind_cases Instant_now = 3
      && flagged_count Instant_now = 1
      && detail_count Instant_now "Instant::now" = 3
      && detail_count Instant_now
           "tokio::time::Instant::now"
         = 1
      && kind_count Elapsed_check = 1
      && detail_count Elapsed_check "started" = 1
      && cases_with [ Instant_now; Elapsed_check ] = 1
      && kind_count Wall_clock_now = 1
      && detail_count Wall_clock_now "chrono::Utc::now"
         = 1 );
    ( "detail shapes bounded",
      List.for_all
        (fun (_, _, d) ->
          d <> "" && String.length d <= 48
          && String.for_all
               (fun ch -> ch >= ' ' && ch <= '~')
               d)
        all_entries );
  ]

