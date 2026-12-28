(* Cli completeness deepening round 31: live-test
   helper-body process-launch surface (2026-12-25;
   upstream 52baeae).

   Remaining untranscribed cli surface was 0; rounds
   5/10 transcribed the stimulus argv and the
   process-lifecycle surface of the 424 live case
   bodies and rounds 20/22/24/26-30 the helper
   definitions, imports, attributes and helper-body
   async/time, filesystem, JSON, network and
   environment/configuration surfaces, but no round
   extracted how the 141 helper fns themselves launch
   processes -- the codex_command builders, the
   packaged-daemon/worktree scenario launchers and
   the sandbox spawn helpers where most Command
   construction actually lives.  This module
   transcribes that launch surface 1:1 per helper,
   in body order, over all 67 live-test .rs files
   (string/comment/raw-string aware, nested fn
   bodies excluded from their parent; the fn census
   reconciles exactly 565 = 424 cases + 141
   helpers, the (file, name, line) row set equals
   the round-20 Helper_fn set and the round-30 rows
   exactly with async agreement, and the same
   extractor over case bodies reproduces rounds
   5/10 entry for entry except the recheck below):
   287 entries in 59 helpers, the other 82 launching
   nothing in-body.  Sync-led: 35 of 86 sync helpers
   carry entries against 24 of 55 async.  Domains:
   integration 206 entries in 40 helpers, exec
   45/9, support 20/6, doctor 16/4; 39 files define
   helpers, 33 carry entries; max 27 in
   packaged_daemon_launch, then daemon_startup 22
   and assert_plugin_list_succeeds_when_stdout_
   closes_early 18 -- the three launchers hold 67
   of the 287.  The bool is the assert_cmd path for
   Command_new, qualified for Cargo_bin, flag-like
   for Arg/Arg_format, &-reference for Current_dir,
   Stdio::-form for Stdio_config, context/expect-
   chained for Stdio_take, chain receiver for
   Spawn/Run/Assert/Wait/Kill, the true argument
   for Kill_on_drop, helper (vs method) for
   Signal_send, tuple for Drop_value, shutdown (vs
   close) for Close_value and literal pid-file
   argument for Pid_probe; it is always false for
   Background_command and Wait_for_helper.  Argv
   literals are transcribed verbatim (they are
   subcommand/flag words, never credential values);
   dynamic argv is counted, not guessed.

   - Arg 100 in 25 helpers (50 distinct, 41
     flag-like, longest 42, none empty/newline/
     non-ASCII; app-server and daemon 9 each, -c 6,
     --version 5), the direct literal elements of
     .arg("..") and .args([..]) alike; Arg_format
     zero -- helpers never format an argv element.
     Dynamic argv counted: 3 non-literal .arg( and
     12 .args( calls with no literal element.
   - Command_new 46 in 41 helpers by path (bare
     Command 21, assert_cmd::Command 14,
     tokio::process::Command 7, std::process::
     Command 4) and program shape (cargo_bin 24,
     &codex 4, &program 3, git and
     /usr/bin/sandbox-exec 2 each, mkfifo/kill/
     /bin/ps 1 each, rest bindings); Cargo_bin 29
     in 29 helpers, every one "codex" (28 qualified
     codex_utils_cargo_bin::, 1 bare), no dynamic
     name.  Background_command zero.
   - Run to completion: Run_output 31 in 25
     (chain:args 15, chain:arg 6, command 3,
     field:0 2 -- the tuple-field daemon handle),
     Assert_run 1 (chain:args; helpers return the
     command instead of asserting on it),
     Run_status 2 in 1 helper (check_sigterm_
     cleanup's mkfifo and kill probes, chain:arg /
     chain:args) -- a kind round 10 never had, see
     the recheck.  Spawn_process 5 in 5, every one
     chain-receiver (chain:stderr 2,
     chain:kill_on_drop 2, chain:arg 1).
     Wait_process 6 in 5 (child 4, cli 2),
     Wait_with_output 4 in 4, Try_wait zero,
     Wait_for_helper 2 (both wait_for_exit in
     packaged_daemon_launch).  21 helpers both
     construct a Command and pass literal argv, 22
     both construct and run/spawn, 2 both spawn
     and wait.
   - Teardown: Kill_on_drop 8 in 8, always (true);
     Kill_process 1 (child); Signal_send 1, the
     helper signal(pid, libc::SIGTERM) in the
     daemon support fixture (its twin inside a
     nested Drop impl is outside the row, counted
     below); Drop_value 3 (stdout, stream, input --
     closing the pipe is the EOF stimulus);
     Close_value 1 (close:db); Pid_probe 6 in 2
     helpers (daemon 5, self 1; 3 literal pid-file
     arguments, 3 dynamic).
   - Process setup: Stdio_config 20 in 7 helpers
     (stdin:null 4, stdout:piped 3, stderr:piped
     3, stderr:inherit 2, handle pass-through 4
     incl. writer 2, no file/from form; the 8
     .stderr( assert_cmd predicates in the
     marketplace assertion helpers are excluded by
     argument shape and counted here); Stdio_take
     5 in 3 (stdout 3, stderr 1 -- a take no case
     body makes -- stdin 1; 4 context/expect-
     chained); Current_dir 16 in 15 (3 &-reference,
     home.path / self.home.path / codex_home.path
     / cwd 2 each, no if-expr).
   - Outside the taxonomy, counted here: 1 nested-
     fn Run_output (field:0 in worktree_start_and_
     fork's StopDaemon Drop impl, excluded from
     the parent row like rounds 26-30); .arg0( 1,
     get_program/get_args/get_envs 1 each (the
     command-forwarding helper), .terminate() 4
     (session teardown, not a process kill),
     write_all 2, Stdio:: values passed as helper
     arguments 3, cli.id() pid probe 1; zero
     census write_stdin, creation_flags, pre_exec,
     process_group, setsid, start_kill,
     wait_timeout.

   Recheck of rounds 5/10 against this extractor
   (registered, rounds 5/10 not rewritten): round
   5's Arg 1,352 + Arg_format 24 reproduce as
   1,351 + 24 with dynamic counts exact (73
   non-literal .arg(, 55 literal-free .args(, 2
   nested .expect messages) -- the one difference
   is a nested daemon.pid("app-server.pid")
   literal inside .args([..]) in managed_identity_
   survives_locale_and_timezone_changes, counted
   as argv there, a pid-file argument here; the
   other 5 nested literals (cargo_bin("codex"),
   a join("executor-only") path and 3 format!
   argument templates) are excluded by both.
   Round 10's launch kinds reproduce exactly
   (Command_new 70, Cargo_bin 60, Assert_run 249,
   Run_output 118 incl. fixture:args 9 and
   chain:try 3, Stdio_config 48 with the 160
   predicate spellings excluded, every other kind
   exact) except Drop_value 22 here against 23
   there -- the extra is the fn drop(&mut self)
   signature of winget's nested StopDaemon impl
   counted as a drop -- and 5 Run_status forms
   outside its taxonomy, spelled but never
   registered: helper_cwd_symlinks (chain:
   current_dir), shutdown_flushes (chain:
   current_dir x2), sigterm_interrupts (chain:
   args) and python_getpwuid (chain:arg); the 1
   http response.status() is excluded by receiver.
   No production deviation found this round.
   Goldens cross-check the row set against the
   round-20 Helper_fn registry and the round-30
   rows (exact set equality on file/name/line,
   async agreement), pin every aggregate and
   per-domain split, the launch overlaps and
   detail shapes.  Nothing here spawns a process;
   live replay of the 424 stays with the
   differential loop.

   Reuse: ococ has no codex live-test surface;
   nothing carried verbatim per lion criterion, no
   link to ocaml_opencode_lib.  New-write share:
   100% (helper process-launch data is upstream
   semantics copied 1:1). *)

type helper_launch_kind =
  | Command_new
  | Cargo_bin
  | Background_command
  | Arg
  | Arg_format
  | Current_dir
  | Stdio_config
  | Stdio_take
  | Spawn_process
  | Run_output
  | Assert_run
  | Run_status
  | Wait_process
  | Wait_with_output
  | Try_wait
  | Wait_for_helper
  | Kill_process
  | Kill_on_drop
  | Signal_send
  | Drop_value
  | Close_value
  | Pid_probe

type helper_launch_domain =
  | Doctor_helper
  | Integration_helper
  | Exec_helper
  | Support_helper

type live_helper_launch_case = {
  hl_file : string;
  hl_name : string;
  hl_line : int;
  hl_async : bool;
  hl_entries : (helper_launch_kind * bool * string) list;
      (* kind, assert_cmd / qualified / flag-like /
         &-reference / Stdio::-form / context-chained /
         chain-receiver / true-argument / helper-signal /
         tuple / shutdown / literal-pid-file flag,
         detail (path:program / argv literal / receiver
         / stream:mode), in body order *)
}

let hl file name line async_ entries =
  {
    hl_file = file;
    hl_name = name;
    hl_line = line;
    hl_async = async_;
    hl_entries = entries;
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

let live_helper_launch_cases =
  [


    (* cli/tests/app_server.rs *)
    hl "cli/tests/app_server.rs" "codex_command" 14 false
      [(Command_new, true, "assert_cmd::Command:cargo_bin"); (Cargo_bin, true, "qualified:codex")];

    (* cli/tests/app_server_daemon/package.rs *)
    hl "cli/tests/app_server_daemon/package.rs" "packaged_daemon_launch" 21 false
      [(Arg, false, "app-server"); (Arg, false, "daemon"); (Run_output, true, "chain:args"); (Pid_probe, true, "daemon"); (Pid_probe, false, "daemon"); (Arg, false, "app-server"); (Arg, false, "daemon"); (Arg, false, "update"); (Arg, true, "--from-cli"); (Run_output, true, "chain:args"); (Pid_probe, false, "daemon"); (Arg, false, "app-server"); (Arg, false, "daemon"); (Arg, false, "update"); (Arg, true, "--from-cli"); (Arg, true, "--yes"); (Run_output, true, "chain:args"); (Pid_probe, false, "daemon"); (Arg, false, "app-server"); (Arg, false, "daemon"); (Arg, false, "update"); (Arg, true, "--from-cli"); (Arg, true, "--yes"); (Run_output, true, "chain:args"); (Pid_probe, true, "daemon"); (Wait_for_helper, false, "wait_for_exit"); (Wait_for_helper, false, "wait_for_exit")];

    (* cli/tests/app_server_daemon/support.rs *)
    hl "cli/tests/app_server_daemon/support.rs" "new" 24 false
      [(Cargo_bin, true, "qualified:codex"); (Command_new, false, "Command:&managed"); (Arg, true, "--version"); (Run_output, true, "chain:arg")];
    hl "cli/tests/app_server_daemon/support.rs" "command" 75 false
      [(Command_new, false, "Command:&self.codex")];
    hl "cli/tests/app_server_daemon/support.rs" "lifecycle" 81 false
      [(Arg, false, "app-server"); (Arg, false, "daemon"); (Run_output, true, "chain:args")];
    hl "cli/tests/app_server_daemon/support.rs" "pid" 94 false
      [];
    hl "cli/tests/app_server_daemon/support.rs" "drop" 104 false
      [(Kill_process, false, "child"); (Wait_process, false, "child"); (Pid_probe, true, "self"); (Signal_send, true, "helper:libc::SIGTERM")];
    hl "cli/tests/app_server_daemon/support.rs" "signal" 116 false
      [];
    hl "cli/tests/app_server_daemon/support.rs" "wait_for_exit" 126 false
      [(Command_new, false, "Command:/bin/ps"); (Arg, true, "-p"); (Arg, true, "-o"); (Arg, false, "stat="); (Run_output, true, "chain:args")];

    (* cli/tests/app_server_daemon_windows.rs *)
    hl "cli/tests/app_server_daemon_windows.rs" "drop" 56 false
      [(Run_output, false, "field:0")];

    (* cli/tests/cloud_config.rs *)
    hl "cli/tests/cloud_config.rs" "for_backend" 59 true
      [];
    hl "cli/tests/cloud_config.rs" "new" 105 true
      [];
    hl "cli/tests/cloud_config.rs" "command" 142 false
      [(Command_new, false, "Command:cargo_bin"); (Cargo_bin, true, "qualified:codex"); (Kill_on_drop, true, "command"); (Current_dir, false, "self.codex_home.path")];
    hl "cli/tests/cloud_config.rs" "output" 160 true
      [(Run_output, true, "chain:try")];
    hl "cli/tests/cloud_config.rs" "assert_user_config_unchanged" 173 false
      [];
    hl "cli/tests/cloud_config.rs" "mock_startup_bundle" 475 true
      [];
    hl "cli/tests/cloud_config.rs" "successful_json" 535 true
      [(Run_output, false, "command")];
    hl "cli/tests/cloud_config.rs" "check_registration" 764 true
      [(Run_output, false, "command")];

    (* cli/tests/common/remote_exec.rs *)
    hl "cli/tests/common/remote_exec.rs" "start" 38 true
      [];
    hl "cli/tests/common/remote_exec.rs" "caller_command" 109 false
      [(Command_new, false, "Command:&self.codex"); (Current_dir, false, "self.caller_home.path"); (Kill_on_drop, true, "chain:current_dir")];

    (* cli/tests/daemon_startup.rs *)
    hl "cli/tests/daemon_startup.rs" "check_terminal_resume_procfs" 16 false
      [];
    hl "cli/tests/daemon_startup.rs" "daemon_startup" 241 true
      [(Cargo_bin, true, "qualified:codex"); (Command_new, false, "Command:&codex"); (Arg, true, "--version"); (Run_output, true, "chain:arg"); (Command_new, false, "Command:&codex"); (Current_dir, true, "&workspace_path"); (Arg, false, "app-server"); (Arg, false, "daemon"); (Arg, false, "start"); (Run_output, true, "chain:args"); (Command_new, false, "tokio::process::Command:&codex"); (Current_dir, true, "&workspace_path"); (Arg, false, "app-server"); (Arg, false, "daemon"); (Arg, false, "restart"); (Kill_on_drop, true, "chain:args"); (Run_output, true, "chain:kill_on_drop"); (Command_new, false, "Command:&codex"); (Arg, false, "app-server"); (Arg, false, "daemon"); (Arg, false, "stop"); (Run_output, true, "chain:args")];

    (* cli/tests/debug_clear_memories.rs *)
    hl "cli/tests/debug_clear_memories.rs" "codex_command" 9 false
      [(Command_new, true, "assert_cmd::Command:cargo_bin"); (Cargo_bin, true, "qualified:codex")];

    (* cli/tests/debug_models.rs *)
    hl "cli/tests/debug_models.rs" "codex_command" 6 false
      [(Command_new, true, "assert_cmd::Command:cargo_bin"); (Cargo_bin, true, "qualified:codex")];

    (* cli/tests/doctor_enterprise_network.rs *)
    hl "cli/tests/doctor_enterprise_network.rs" "local_provider" 24 true
      [];
    hl "cli/tests/doctor_enterprise_network.rs" "local_command" 46 false
      [(Command_new, false, "Command:cargo_bin"); (Cargo_bin, true, "qualified:codex"); (Current_dir, false, "home.path"); (Stdio_config, true, "stdin:null")];
    hl "cli/tests/doctor_enterprise_network.rs" "doctor_report" 454 false
      [(Command_new, false, "Command:cargo_bin"); (Cargo_bin, true, "qualified:codex"); (Arg, false, "doctor"); (Arg, true, "--json"); (Stdio_config, true, "stdin:null"); (Run_output, true, "chain:stdin")];

    (* cli/tests/doctor_path_safety.rs *)
    hl "cli/tests/doctor_path_safety.rs" "new" 36 false
      [(Cargo_bin, true, "qualified:codex"); (Command_new, false, "std::process::Command:&program"); (Arg, true, "--version"); (Run_output, true, "chain:arg")];
    hl "cli/tests/doctor_path_safety.rs" "command" 118 false
      [(Command_new, true, "assert_cmd::Command:&self.program"); (Current_dir, true, "&self.workspace")];

    (* cli/tests/exec_server.rs *)
    hl "cli/tests/exec_server.rs" "codex_command" 64 false
      [(Command_new, true, "assert_cmd::Command:cargo_bin"); (Cargo_bin, true, "qualified:codex")];
    hl "cli/tests/exec_server.rs" "assert_pat_registry_reload" 219 true
      [(Command_new, false, "tokio::process::Command:cargo_bin"); (Cargo_bin, true, "qualified:codex"); (Current_dir, false, "home.path"); (Arg, false, "exec-server"); (Arg, true, "--remote"); (Arg, true, "--environment-id"); (Arg, false, "environment-pat-test"); (Kill_on_drop, true, "chain:args"); (Run_output, false, "command")];
    hl "cli/tests/exec_server.rs" "accept_parent_lifetime_websocket" 1041 true
      [];
    hl "cli/tests/exec_server.rs" "registered_parent_lifetime_executor_public_key" 1054 true
      [];
    hl "cli/tests/exec_server.rs" "proxy_parent_lifetime_relay" 1069 true
      [];
    hl "cli/tests/exec_server.rs" "send_json_line" 1241 true
      [];
    hl "cli/tests/exec_server.rs" "wait_for_response" 1300 true
      [];
    hl "cli/tests/exec_server.rs" "assert_metric_point" 1320 false
      [];

    (* cli/tests/features.rs *)
    hl "cli/tests/features.rs" "codex_command" 22 false
      [(Command_new, true, "assert_cmd::Command:cargo_bin"); (Cargo_bin, true, "qualified:codex")];

    (* cli/tests/login.rs *)
    hl "cli/tests/login.rs" "codex_command" 33 false
      [(Command_new, true, "assert_cmd::Command:cargo_bin"); (Cargo_bin, true, "qualified:codex")];
    hl "cli/tests/login.rs" "workload_identity_command" 39 false
      [];
    hl "cli/tests/login.rs" "write_file_auth_config" 51 false
      [];
    hl "cli/tests/login.rs" "read_auth_json" 59 false
      [];

    (* cli/tests/marketplace_add.rs *)
    hl "cli/tests/marketplace_add.rs" "codex_command" 11 false
      [(Command_new, true, "assert_cmd::Command:cargo_bin"); (Cargo_bin, true, "qualified:codex")];
    hl "cli/tests/marketplace_add.rs" "write_marketplace_source" 17 false
      [];

    (* cli/tests/marketplace_remove.rs *)
    hl "cli/tests/marketplace_remove.rs" "codex_command" 12 false
      [(Command_new, true, "assert_cmd::Command:cargo_bin"); (Cargo_bin, true, "qualified:codex")];
    hl "cli/tests/marketplace_remove.rs" "configured_marketplace_update" 18 false
      [];
    hl "cli/tests/marketplace_remove.rs" "write_installed_marketplace" 27 false
      [];

    (* cli/tests/marketplace_upgrade.rs *)
    hl "cli/tests/marketplace_upgrade.rs" "codex_command" 10 false
      [(Command_new, true, "assert_cmd::Command:cargo_bin"); (Cargo_bin, true, "qualified:codex")];

    (* cli/tests/mcp_add_remove.rs *)
    hl "cli/tests/mcp_add_remove.rs" "codex_command" 17 false
      [(Command_new, true, "assert_cmd::Command:cargo_bin"); (Cargo_bin, true, "qualified:codex")];

    (* cli/tests/mcp_list.rs *)
    hl "cli/tests/mcp_list.rs" "codex_command" 32 false
      [(Command_new, true, "assert_cmd::Command:cargo_bin"); (Cargo_bin, true, "qualified:codex")];
    hl "cli/tests/mcp_list.rs" "configure_http_oauth_server" 38 true
      [];

    (* cli/tests/mcp_login.rs *)
    hl "cli/tests/mcp_login.rs" "new" 41 true
      [];
    hl "cli/tests/mcp_login.rs" "with_scopes" 45 true
      [];
    hl "cli/tests/mcp_login.rs" "mount_oauth" 75 true
      [];
    hl "cli/tests/mcp_login.rs" "mount_resource_metadata" 112 true
      [];
    hl "cli/tests/mcp_login.rs" "start" 136 true
      [(Command_new, false, "Command:cargo_bin"); (Cargo_bin, true, "qualified:codex"); (Kill_on_drop, true, "chain:new"); (Current_dir, false, "self.home.path"); (Arg, false, "mcp"); (Arg, false, "login"); (Arg, false, "manual"); (Arg, true, "--no-browser"); (Stdio_config, true, "stdin:piped"); (Stdio_config, true, "stdout:piped"); (Stdio_config, true, "stderr:piped"); (Spawn_process, true, "chain:stderr"); (Stdio_take, true, "stdout"); (Stdio_take, false, "stderr")];
    hl "cli/tests/mcp_login.rs" "read_authorization_url" 173 true
      [];
    hl "cli/tests/mcp_login.rs" "callback" 201 false
      [];
    hl "cli/tests/mcp_login.rs" "finish" 212 true
      [(Wait_with_output, false, "child")];
    hl "cli/tests/mcp_login.rs" "assert_no_browser_exchanges_pasted_callback_and_saves_credentials" 332 true
      [];

    (* cli/tests/plugin_cli.rs *)
    hl "cli/tests/plugin_cli.rs" "marketplace_list_row" 38 false
      [];
    hl "cli/tests/plugin_cli.rs" "codex_command" 46 false
      [(Command_new, true, "assert_cmd::Command:cargo_bin"); (Cargo_bin, true, "qualified:codex")];
    hl "cli/tests/plugin_cli.rs" "codex_command_in" 53 false
      [(Current_dir, false, "current_dir")];
    hl "cli/tests/plugin_cli.rs" "configured_local_marketplace" 59 false
      [];
    hl "cli/tests/plugin_cli.rs" "write_plugins_enabled_config" 68 false
      [];
    hl "cli/tests/plugin_cli.rs" "write_marketplace_source_with_manifest" 78 false
      [];
    hl "cli/tests/plugin_cli.rs" "write_marketplace_source" 99 false
      [];
    hl "cli/tests/plugin_cli.rs" "write_marketplace_source_with_explicit_empty_products" 117 false
      [];
    hl "cli/tests/plugin_cli.rs" "setup_local_marketplace" 138 false
      [];
    hl "cli/tests/plugin_cli.rs" "setup_unconfigured_local_marketplace" 152 false
      [];
    hl "cli/tests/plugin_cli.rs" "setup_local_marketplace_with_explicit_empty_products" 160 false
      [];
    hl "cli/tests/plugin_cli.rs" "setup_configured_marketplace_without_manifest" 174 false
      [];
    hl "cli/tests/plugin_cli.rs" "setup_configured_marketplace_with_malformed_manifest" 187 false
      [];
    hl "cli/tests/plugin_cli.rs" "setup_local_marketplace_with_implicit_system_roots" 209 false
      [];
    hl "cli/tests/plugin_cli.rs" "setup_custom_marketplace_under_implicit_system_root" 244 false
      [];
    hl "cli/tests/plugin_cli.rs" "remove_installed_plugin_config" 264 false
      [];
    hl "cli/tests/plugin_cli.rs" "setup_configured_local_marketplace_with_missing_source" 288 false
      [];
    hl "cli/tests/plugin_cli.rs" "setup_configured_local_marketplace_with_invalid_name" 302 false
      [];
    hl "cli/tests/plugin_cli.rs" "assert_configured_marketplace_snapshot_failure" 317 false
      [];
    hl "cli/tests/plugin_cli.rs" "assert_marketplace_failure" 332 false
      [];
    hl "cli/tests/plugin_cli.rs" "assert_plugin_list_succeeds_when_stdout_closes_early" 654 true
      [(Arg, false, "plugin"); (Arg, false, "list"); (Arg, true, "--marketplace"); (Arg, false, "debug"); (Assert_run, true, "chain:args"); (Command_new, false, "Command:cargo_bin"); (Cargo_bin, true, "qualified:codex"); (Current_dir, false, "codex_home.path"); (Arg, false, "plugin"); (Arg, false, "list"); (Arg, true, "--marketplace"); (Arg, false, "debug"); (Stdio_config, true, "stdout:piped"); (Stdio_config, true, "stderr:piped"); (Spawn_process, true, "chain:stderr"); (Stdio_take, true, "stdout"); (Drop_value, false, "stdout"); (Wait_with_output, false, "child")];
    hl "cli/tests/plugin_cli.rs" "sample_remote_plugin_bundle" 1194 false
      [];
    hl "cli/tests/plugin_cli.rs" "new" 1222 true
      [];
    hl "cli/tests/plugin_cli.rs" "write_local_curated_marketplace" 1262 false
      [];
    hl "cli/tests/plugin_cli.rs" "run" 1295 true
      [(Command_new, false, "Command:cargo_bin"); (Cargo_bin, true, "qualified:codex"); (Current_dir, false, "self.home.path"); (Run_output, true, "chain:args")];
    hl "cli/tests/plugin_cli.rs" "success" 1309 true
      [];
    hl "cli/tests/plugin_cli.rs" "expected_remote_installation" 1320 false
      [];

    (* cli/tests/queue.rs *)
    hl "cli/tests/queue.rs" "socket_test_home" 31 false
      [];
    hl "cli/tests/queue.rs" "respond_to_queue_request" 40 true
      [];
    hl "cli/tests/queue.rs" "run_remote_queue_command" 225 true
      [(Command_new, false, "tokio::process::Command:cargo_bin"); (Cargo_bin, true, "qualified:codex"); (Arg, true, "--resume"); (Arg, true, "--thread"); (Arg, true, "--message"); (Arg, false, "do the thing"); (Run_output, true, "chain:args")];
    hl "cli/tests/queue.rs" "wait_for_socket" 273 true
      [];
    hl "cli/tests/queue.rs" "assert_queue_rejects_daemon_bypass" 991 true
      [(Drop_value, false, "stream"); (Command_new, false, "tokio::process::Command:cargo_bin"); (Cargo_bin, true, "qualified:codex"); (Arg, false, "queue"); (Arg, true, "-C"); (Arg, false, "."); (Arg, true, "--thread"); (Arg, true, "--message"); (Arg, false, "do the thing"); (Run_output, true, "chain:args")];

    (* cli/tests/rollout_trace.rs *)
    hl "cli/tests/rollout_trace.rs" "reduce_with_recording_binary" 333 true
      [(Command_new, false, "tokio::process::Command:codex"); (Arg, false, "debug"); (Arg, false, "trace-reduce"); (Run_output, true, "chain:arg")];

    (* cli/tests/sandbox_cloud_config.rs *)
    hl "cli/tests/sandbox_cloud_config.rs" "run_cloud_sandbox" 253 true
      [(Cargo_bin, false, "bare:codex"); (Arg, true, "--version")];
    hl "cli/tests/sandbox_cloud_config.rs" "run_cloud_sandbox_command" 271 true
      [(Command_new, false, "Command:codex"); (Current_dir, false, "codex_home.path"); (Arg, true, "-c"); (Arg, false, "cli_auth_credentials_store=\"file\""); (Arg, true, "-c"); (Arg, false, "sandbox"); (Arg, true, "--"); (Run_output, false, "cli")];

    (* cli/tests/sandbox_network_proxy.rs *)
    hl "cli/tests/sandbox_network_proxy.rs" "sandbox_unavailable" 18 false
      [(Command_new, false, "std::process::Command:/usr/bin/sandbox-exec"); (Arg, true, "-p"); (Arg, false, "(version 1)(allow default)"); (Arg, false, "/usr/bin/true"); (Run_output, true, "chain:args")];

    (* cli/tests/sandbox_tty.rs *)
    hl "cli/tests/sandbox_tty.rs" "run_probe" 93 true
      [];

    (* cli/tests/shared_sandbox_launcher.rs *)
    hl "cli/tests/shared_sandbox_launcher.rs" "sandbox_available" 29 false
      [(Command_new, false, "std::process::Command:/usr/bin/sandbox-exec"); (Arg, true, "-p"); (Arg, false, "(version 1)(allow default)"); (Arg, false, "/usr/bin/true"); (Run_output, true, "chain:args")];
    hl "cli/tests/shared_sandbox_launcher.rs" "sandbox_available" 46 false
      [(Command_new, false, "std::process::Command:cargo_bin"); (Cargo_bin, true, "qualified:codex"); (Arg, false, "sandbox"); (Arg, true, "--"); (Arg, false, "/usr/bin/true"); (Run_output, true, "chain:env")];
    hl "cli/tests/shared_sandbox_launcher.rs" "spawn_launcher" 95 false
      [(Command_new, false, "Command:cargo_bin"); (Cargo_bin, true, "qualified:codex"); (Arg, true, "--codex-run-as-sandbox-launcher"); (Stdio_config, false, "stdin:handle:stdin"); (Stdio_config, false, "stdout:handle:stdout"); (Stdio_config, true, "stderr:inherit"); (Kill_on_drop, true, "chain:stderr"); (Spawn_process, true, "chain:kill_on_drop")];
    hl "cli/tests/shared_sandbox_launcher.rs" "start_launcher" 111 true
      [(Stdio_take, true, "stdin"); (Stdio_take, true, "stdout")];
    hl "cli/tests/shared_sandbox_launcher.rs" "next_event" 120 true
      [];
    hl "cli/tests/shared_sandbox_launcher.rs" "stop_launcher" 160 true
      [(Drop_value, false, "input"); (Wait_process, false, "child")];

    (* cli/tests/update.rs *)
    hl "cli/tests/update.rs" "codex_command" 6 false
      [(Command_new, true, "assert_cmd::Command:cargo_bin"); (Cargo_bin, true, "qualified:codex")];

    (* cli/tests/worktree.rs *)
    hl "cli/tests/worktree.rs" "git" 20 false
      [(Command_new, false, "Command:git"); (Current_dir, false, "cwd"); (Arg, true, "-c"); (Arg, false, "user.name=Worktree Test"); (Arg, true, "-c"); (Arg, false, "user.email=test@example.invalid"); (Run_output, true, "chain:args")];
    hl "cli/tests/worktree.rs" "feed" 44 false
      [];
    hl "cli/tests/worktree.rs" "rejected_start" 77 true
      [];
    hl "cli/tests/worktree.rs" "worktree_start_and_fork" 151 true
      [(Cargo_bin, true, "qualified:codex"); (Command_new, false, "Command:&program"); (Arg, true, "--version"); (Run_output, true, "chain:arg"); (Command_new, false, "Command:&program"); (Arg, false, "app-server"); (Arg, false, "daemon"); (Arg, false, "stop"); (Close_value, false, "close:db")];
    hl "cli/tests/worktree.rs" "drop" 279 false
      [(Run_output, false, "field:0")];

    (* exec/tests/event_processor_with_json_output.rs *)
    hl "exec/tests/event_processor_with_json_output.rs" "final_answer_events" 1596 false
      [];
    hl "exec/tests/event_processor_with_json_output.rs" "check_streamed_final_message" 1831 false
      [];

    (* exec/tests/suite/approval_policy.rs *)
    hl "exec/tests/suite/approval_policy.rs" "run_exec_with_config" 7 true
      [(Arg, true, "--skip-git-repo-check"); (Arg, false, "check approval mode"); (Run_output, true, "chain:arg")];
    hl "exec/tests/suite/approval_policy.rs" "run_exec_with_auto_review_config" 34 true
      [];

    (* exec/tests/suite/completion_backfill_tests.rs *)
    hl "exec/tests/suite/completion_backfill_tests.rs" "body_contains" 17 false
      [];

    (* exec/tests/suite/daybreak.rs *)
    hl "exec/tests/suite/daybreak.rs" "started_thread" 9 false
      [];
    hl "exec/tests/suite/daybreak.rs" "configured_daybreak_exec" 225 true
      [];

    (* exec/tests/suite/ephemeral.rs *)
    hl "exec/tests/suite/ephemeral.rs" "exec_sse_response" 10 false
      [];
    hl "exec/tests/suite/ephemeral.rs" "session_rollout_count" 18 false
      [];

    (* exec/tests/suite/resume.rs *)
    hl "exec/tests/suite/resume.rs" "find_session_file_containing_marker" 20 false
      [];
    hl "exec/tests/suite/resume.rs" "extract_conversation_id" 68 false
      [];
    hl "exec/tests/suite/resume.rs" "last_user_image_count" 80 false
      [];
    hl "exec/tests/suite/resume.rs" "exec_sse_response" 113 false
      [];
    hl "exec/tests/suite/resume.rs" "mount_exec_responses" 123 true
      [];

    (* exec/tests/suite/sandbox.rs *)
    hl "exec/tests/suite/sandbox.rs" "spawn_command_under_sandbox" 15 true
      [(Command_new, false, "tokio::process::Command:command.program"); (Current_dir, false, "native_cwd"); (Stdio_config, true, "stdin:null"); (Stdio_config, true, "stdout:piped"); (Stdio_config, true, "stderr:piped"); (Stdio_config, true, "stdin:inherit"); (Stdio_config, true, "stdout:inherit"); (Stdio_config, true, "stderr:inherit"); (Kill_on_drop, true, "child"); (Spawn_process, true, "chain:kill_on_drop")];
    hl "exec/tests/suite/sandbox.rs" "linux_sandbox_test_env" 101 true
      [];
    hl "exec/tests/suite/sandbox.rs" "can_apply_linux_sandbox_policy" 124 true
      [(Wait_process, false, "child")];
    hl "exec/tests/suite/sandbox.rs" "unix_sock_body" 419 false
      [];
    hl "exec/tests/suite/sandbox.rs" "run_code_under_sandbox" 505 true
      [(Wait_process, false, "child")];

    (* exec/tests/suite/seatbelt.rs *)
    hl "exec/tests/suite/seatbelt.rs" "workspace_fixture" 122 false
      [];
    hl "exec/tests/suite/seatbelt.rs" "permission_profile" 133 false
      [];
    hl "exec/tests/suite/seatbelt.rs" "denied_glob_profile" 154 false
      [];
    hl "exec/tests/suite/seatbelt.rs" "run_sandboxed_command" 164 true
      [(Wait_with_output, true, "chain:expect")];
    hl "exec/tests/suite/seatbelt.rs" "run_path_command" 184 true
      [];
    hl "exec/tests/suite/seatbelt.rs" "assert_denied_read" 198 true
      [];
    hl "exec/tests/suite/seatbelt.rs" "assert_file_contents" 212 false
      [];
    hl "exec/tests/suite/seatbelt.rs" "run_shell_command" 216 true
      [];
    hl "exec/tests/suite/seatbelt.rs" "run_after_policy_applied" 236 true
      [(Wait_with_output, false, "child")];

    (* exec/tests/suite/server_error_exit.rs *)
    hl "exec/tests/suite/server_error_exit.rs" "command" 33 false
      [(Command_new, false, "tokio::process::Command:cmd"); (Current_dir, false, "test.cwd_path"); (Arg, true, "--skip-git-repo-check"); (Stdio_config, true, "stdin:null"); (Kill_on_drop, true, "chain:stdin"); (Arg, true, "--json"); (Stdio_config, false, "stdout:handle:writer"); (Stdio_config, false, "stderr:handle:writer"); (Stdio_config, true, "stdout:null")];
    hl "exec/tests/suite/server_error_exit.rs" "check_sigterm_cleanup" 102 true
      [(Command_new, false, "Command:mkfifo"); (Run_status, true, "chain:arg"); (Arg, true, "--sandbox"); (Arg, false, "workspace-write"); (Arg, true, "--dangerously-bypass-approvals-and-sandbox"); (Arg, false, "wait"); (Spawn_process, true, "chain:arg"); (Wait_process, false, "cli"); (Command_new, false, "Command:kill"); (Arg, true, "-TERM"); (Run_status, true, "chain:args"); (Wait_process, false, "cli")];

    (* exec/tests/suite/worktree.rs *)
    hl "exec/tests/suite/worktree.rs" "git" 24 false
      [(Command_new, false, "Command:git"); (Current_dir, false, "cwd"); (Arg, true, "-c"); (Arg, false, "user.name=Worktree Test"); (Arg, true, "-c"); (Arg, false, "user.email=test@example.invalid"); (Run_output, true, "chain:args")];
    hl "exec/tests/suite/worktree.rs" "started_thread" 43 false
      [];
  ]

let live_helper_launch_case_count =
  List.length live_helper_launch_cases

let key file name line =
  file ^ "\t" ^ name ^ "\t" ^ string_of_int line

let row_keys =
  List.sort String.compare
    (List.map
       (fun c -> key c.hl_file c.hl_name c.hl_line)
       live_helper_launch_cases)

let all_entries =
  List.concat_map (fun c -> c.hl_entries)
    live_helper_launch_cases

let kind_count kind =
  List.length
    (List.filter (fun (k, _, _) -> k = kind) all_entries)

let kind_cases kind =
  List.length
    (List.filter
       (fun c ->
         List.exists (fun (k, _, _) -> k = kind)
           c.hl_entries)
       live_helper_launch_cases)

let detail_count kind detail =
  List.length
    (List.filter
       (fun (k, _, d) -> k = kind && d = detail)
       all_entries)

let flagged_count kind =
  List.length
    (List.filter (fun (k, f, _) -> k = kind && f)
       all_entries)

let has_prefix prefix s =
  let n = String.length prefix in
  String.length s >= n && String.sub s 0 n = prefix

let prefix_count kind prefix =
  List.length
    (List.filter
       (fun (k, _, d) -> k = kind && has_prefix prefix d)
       all_entries)

let cases_with_any kinds =
  List.length
    (List.filter
       (fun c ->
         List.exists
           (fun (k, _, _) -> List.mem k kinds)
           c.hl_entries)
       live_helper_launch_cases)

let cases_with_both kinds1 kinds2 =
  List.length
    (List.filter
       (fun c ->
         List.exists
           (fun (k, _, _) -> List.mem k kinds1)
           c.hl_entries
         && List.exists
              (fun (k, _, _) -> List.mem k kinds2)
              c.hl_entries)
       live_helper_launch_cases)

let domain_entries domain =
  List.fold_left
    (fun acc c ->
      acc
      + if domain_of_file c.hl_file = domain then
          List.length c.hl_entries
        else 0)
    0 live_helper_launch_cases

let domain_cases domain =
  List.length
    (List.filter
       (fun c ->
         domain_of_file c.hl_file = domain
         && c.hl_entries <> [])
       live_helper_launch_cases)

let domain_rows domain =
  List.length
    (List.filter
       (fun c -> domain_of_file c.hl_file = domain)
       live_helper_launch_cases)

let live_helper_launch_goldens_check () =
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
  let round30_keys =
    List.sort String.compare
      (List.map
         (fun c ->
           let open
             Codex_cli_live_test_helper_environment_configuration_surface
           in
           key c.hec_file c.hec_name c.hec_line)
         Codex_cli_live_test_helper_environment_configuration_surface
         .live_helper_env_config_cases)
  in
  [
    ( "141 helper rows, set equals round-20 Helper_fn \
       registry and round-30 rows",
      live_helper_launch_case_count = 141
      && row_keys = registry_keys
      && row_keys = round30_keys );
    ( "async flags agree with round 30, 55 async",
      List.length
        (List.filter (fun c -> c.hl_async)
           live_helper_launch_cases)
      = 55
      && List.for_all2
           (fun c d ->
             let open
               Codex_cli_live_test_helper_environment_configuration_surface
             in
             c.hl_file = d.hec_file && c.hl_name = d.hec_name
             && c.hl_line = d.hec_line
             && c.hl_async = d.hec_async)
           live_helper_launch_cases
           Codex_cli_live_test_helper_environment_configuration_surface
           .live_helper_env_config_cases );
    ( "287 entries in 59 helpers, 82 without",
      List.length all_entries = 287
      && List.length
           (List.filter
              (fun c -> c.hl_entries <> [])
              live_helper_launch_cases)
         = 59
      && List.length
           (List.filter
              (fun c -> c.hl_entries = [])
              live_helper_launch_cases)
         = 82 );
    ( "sync-led: 35 of 86 sync, 24 of 55 async carry \
       entries",
      List.length
        (List.filter
           (fun c -> c.hl_async && c.hl_entries <> [])
           live_helper_launch_cases)
      = 24
      && List.length
           (List.filter
              (fun c ->
                (not c.hl_async) && c.hl_entries <> [])
              live_helper_launch_cases)
         = 35 );
    ( "206 integration, 45 exec, 20 support, 16 doctor \
       entries",
      domain_entries Integration_helper = 206
      && domain_entries Exec_helper = 45
      && domain_entries Support_helper = 20
      && domain_entries Doctor_helper = 16 );
    ( "95 integration, 32 exec, 9 support, 5 doctor rows",
      domain_rows Integration_helper = 95
      && domain_rows Exec_helper = 32
      && domain_rows Support_helper = 9
      && domain_rows Doctor_helper = 5 );
    ( "40 integration, 9 exec, 6 support, 4 doctor \
       helpers with entries",
      domain_cases Integration_helper = 40
      && domain_cases Exec_helper = 9
      && domain_cases Support_helper = 6
      && domain_cases Doctor_helper = 4 );
    ( "max 27 entries in one helper, three launchers \
       hold 67",
      List.fold_left
        (fun acc c -> max acc (List.length c.hl_entries))
        0 live_helper_launch_cases
      = 27
      && List.fold_left
           (fun acc c ->
             acc
             + if
                 c.hl_name = "packaged_daemon_launch"
                 || c.hl_name = "daemon_startup"
                 || c.hl_name
                    = "assert_plugin_list_succeeds_when_stdout_closes_early"
               then List.length c.hl_entries
               else 0)
           0 live_helper_launch_cases
         = 67 );
    ( "Arg 100 in 25 helpers, 41 flag-like, app-server \
       and daemon 9 each",
      kind_count Arg = 100 && kind_cases Arg = 25
      && flagged_count Arg = 41
      && detail_count Arg "app-server" = 9
      && detail_count Arg "daemon" = 9
      && detail_count Arg "-c" = 6
      && detail_count Arg "--version" = 5 );
    ( "Arg shapes: none empty, longest 42",
      List.for_all
        (fun (k, _, d) ->
          k <> Arg || (d <> "" && String.length d <= 42))
        all_entries );
    ( "Command_new 46 in 41 helpers, 14 assert_cmd, \
       24 cargo_bin programs",
      kind_count Command_new = 46
      && kind_cases Command_new = 41
      && flagged_count Command_new = 14
      && prefix_count Command_new "Command:" = 21
      && prefix_count Command_new "tokio::process::Command:"
         = 7
      && prefix_count Command_new "std::process::Command:"
         = 4
      && detail_count Command_new
           "assert_cmd::Command:cargo_bin"
         = 13 );
    ( "Cargo_bin 29 in 29 helpers, all codex, 28 \
       qualified",
      kind_count Cargo_bin = 29 && kind_cases Cargo_bin = 29
      && flagged_count Cargo_bin = 28
      && detail_count Cargo_bin "qualified:codex" = 28
      && detail_count Cargo_bin "bare:codex" = 1 );
    ( "Run_output 31 in 25, chain:args 15, field:0 2",
      kind_count Run_output = 31
      && kind_cases Run_output = 25
      && flagged_count Run_output = 25
      && detail_count Run_output "chain:args" = 15
      && detail_count Run_output "chain:arg" = 6
      && detail_count Run_output "field:0" = 2 );
    ( "Assert_run 1 and Run_status 2, both chain \
       receivers",
      kind_count Assert_run = 1
      && detail_count Assert_run "chain:args" = 1
      && kind_count Run_status = 2
      && kind_cases Run_status = 1
      && flagged_count Run_status = 2 );
    ( "Spawn_process 5 in 5, every one chain-receiver",
      kind_count Spawn_process = 5
      && kind_cases Spawn_process = 5
      && flagged_count Spawn_process = 5
      && detail_count Spawn_process "chain:stderr" = 2
      && detail_count Spawn_process "chain:kill_on_drop" = 2 );
    ( "Wait_process 6, Wait_with_output 4, \
       Wait_for_helper 2",
      kind_count Wait_process = 6
      && detail_count Wait_process "child" = 4
      && kind_count Wait_with_output = 4
      && kind_count Wait_for_helper = 2
      && detail_count Wait_for_helper "wait_for_exit" = 2 );
    ( "Kill_on_drop 8 always true, Kill_process 1, \
       Signal_send 1 helper SIGTERM",
      kind_count Kill_on_drop = 8
      && flagged_count Kill_on_drop = 8
      && kind_count Kill_process = 1
      && kind_count Signal_send = 1
      && detail_count Signal_send "helper:libc::SIGTERM" = 1 );
    ( "Drop_value 3, Close_value 1, Pid_probe 6 in 2",
      kind_count Drop_value = 3
      && kind_count Close_value = 1
      && detail_count Close_value "close:db" = 1
      && kind_count Pid_probe = 6
      && kind_cases Pid_probe = 2
      && flagged_count Pid_probe = 3
      && detail_count Pid_probe "daemon" = 5 );
    ( "Stdio_config 20 in 7, 16 Stdio::-form, \
       stdin:null 4",
      kind_count Stdio_config = 20
      && kind_cases Stdio_config = 7
      && flagged_count Stdio_config = 16
      && detail_count Stdio_config "stdin:null" = 4
      && detail_count Stdio_config "stdout:piped" = 3
      && detail_count Stdio_config "stderr:piped" = 3 );
    ( "Stdio_take 5 in 3, stdout 3, stderr 1, 4 \
       context-chained",
      kind_count Stdio_take = 5 && kind_cases Stdio_take = 3
      && flagged_count Stdio_take = 4
      && detail_count Stdio_take "stdout" = 3
      && detail_count Stdio_take "stderr" = 1
      && detail_count Stdio_take "stdin" = 1 );
    ( "Current_dir 16 in 15, 3 &-reference",
      kind_count Current_dir = 16
      && kind_cases Current_dir = 15
      && flagged_count Current_dir = 3
      && detail_count Current_dir "home.path" = 2
      && detail_count Current_dir "&workspace_path" = 2 );
    ( "zero census: Arg_format, Background_command, \
       Try_wait",
      kind_count Arg_format = 0
      && kind_count Background_command = 0
      && kind_count Try_wait = 0 );
    ( "21 helpers construct and pass argv, 22 construct \
       and run",
      cases_with_both [ Command_new ] [ Arg ] = 21
      && cases_with_both [ Command_new ]
           [ Run_output; Run_status; Assert_run;
             Spawn_process ]
         = 22 );
    ( "2 helpers spawn and wait, 5 kill-on-drop and \
       spawn or run",
      cases_with_both [ Spawn_process ]
        [ Wait_process; Wait_with_output ]
      = 2
      && cases_with_both [ Kill_on_drop ]
           [ Spawn_process; Run_output ]
         = 5 );
    ( "kind counts sum to 287",
      kind_count Command_new + kind_count Cargo_bin
      + kind_count Background_command + kind_count Arg
      + kind_count Arg_format + kind_count Current_dir
      + kind_count Stdio_config + kind_count Stdio_take
      + kind_count Spawn_process + kind_count Run_output
      + kind_count Assert_run + kind_count Run_status
      + kind_count Wait_process
      + kind_count Wait_with_output + kind_count Try_wait
      + kind_count Wait_for_helper + kind_count Kill_process
      + kind_count Kill_on_drop + kind_count Signal_send
      + kind_count Drop_value + kind_count Close_value
      + kind_count Pid_probe
      = 287 );
  ]
