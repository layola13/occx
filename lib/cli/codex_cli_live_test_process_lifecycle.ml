(* Cli completeness deepening round 10: doctor /
   integration / exec live-test process-lifecycle
   and timing surface (2026-12-24; upstream 52baeae).

   Remaining untranscribed cli surface was 0; rounds
   5-9 pinned what the 424 live cases (doctor 18 +
   integration 270 + exec 136) feed the binary, the
   literal output they expect, the exit status they
   demand, the on-disk state they seed and the JSON
   they navigate, but not how each case launches,
   awaits, times out, signals and tears down the
   processes and tasks it drives.  This module
   transcribes that surface 1:1 per case, in body
   order, re-extracted independently from the
   upstream bodies anchored by the round-2 registry
   spans (string/comment/raw-string aware; the
   extracted (file, name) set equals the round-2
   registry exactly, 424 cases, no duplicates):
   1,805 entries in 386 cases (doctor 64 in 17,
   integration 1,290 in 264, exec 451 in 105; max
   44 in remote_exec_server_scoped_credentials_
   authenticate_only_register_and_validate); the
   other 38 cases (doctor 1, integration 6, exec
   31) drive lifecycle wholly through helpers.
   Detail is the syntactic receiver / path / shape
   as spelled, never a copied payload value.

   - Await 930 in 235 cases (doctor 28, integration
     630, exec 272), 157 distinct awaited heads:
     927 await a call (chain:<callee path>, mount
     78, responses::mount_sse_once 38,
     responses::start_mock_server 36, write_all
     31, received_requests 31) and 3 await a bare
     binding; no block await occurs.  Every
     Timeout_future is awaited (chain:timeout 30 +
     chain:tokio::time::timeout 22 = 52) and every
     tokio sleep is awaited (chain:tokio::time::
     sleep 8), while thread sleep never is.
   - Launch: Command_new 70 in 57 cases by path
     (bare Command 24, tokio::process::Command 17,
     std::process::Command 16, assert_cmd::Command
     13) and program shape (cargo_bin 32, &codex
     14, literal git 8, /bin/sh 2, ps//bin/ps/
     /usr/bin/sandbox-exec/kill/python3 1 each,
     rest bindings); Cargo_bin 60 in 54 (qualified
     codex_utils_cargo_bin:: 55, bare 5; "codex"
     57, "codex-exec" 2, 1 dynamic name);
     Background_command 1 (codex_utils_process::
     background_command over cargo_bin).
     Spawn_process 18 in 18 (receiver command 7,
     chain:kill_on_drop 7, chain:stderr/stdout/
     arg and child_command 1 each); Spawn_task 11
     in 8 (tokio::spawn 6, tokio::task::
     spawn_blocking 4, std::thread::spawn 1; the
     5 bare spawn( in exec bodies are a JSON item
     constructor, excluded and counted here).
   - Run to completion: Run_output 118 in 88
     (chain:args 67, chain:arg 10, command 9,
     fixture:args 9, chain:env 6, chain:try 3,
     field:0 2 -- the tuple-field daemon handle);
     Assert_run 249 in 192, the assert_cmd trigger
     (chain:args 152, chain:arg 62,
     chain:write_stdin 23, chain:current_dir 6);
     174 cases assert-run with no .output( at all,
     31 both construct a Command and take output.
     Wait_process 15 in 13 (child 14, cli 1),
     Wait_with_output 7 (all child), Try_wait 2
     in 1 case (the polling arm); 8 cases both
     spawn and wait.  Wait_for_helper 11 in 9
     (wait_for_exit 5, wait_for_response 5,
     wait_for_socket 1).
   - Teardown: Kill_on_drop 20 in 19, always
     (true), never (false); 14 of those cases also
     spawn in-body.  Kill_process 2 (child,
     executor), Abort_task 3 (proxy_task,
     relay_task, relay), Signal_send 4 in 4
     (helper signal(pid, libc::SIGTERM) 2,
     signal(pid, 0) liveness probe 1, method
     session.signal(ProcessSignal::Interrupt) 1;
     no SIGKILL/SIGHUP/ctrl_c/killpg/start_kill).
     Drop_value 23 in 20 (stdin 8 -- closing the
     pipe is the EOF stimulus -- listener 3, rest
     singletons incl. 1 tuple drop); Close_value
     12 in 6 (close:pool 5, close:runtime/
     memories_pool/websocket 2 each,
     shutdown:server 1).  Pid_probe 35 in 11,
     always daemon.pid( with a masked argument.
   - Timing: Timeout_future 52 in 27 (bare
     timeout 30, tokio::time::timeout 22; secs:30
     19, secs:10 10, const:TIMEOUT 5, secs:45/
     secs:5 3 each, secs:15 3, const:TEST_TIMEOUT
     4, secs:20/60/90 1 each -- the /*secs*/
     comment spellings reconcile to the same
     values); Timeout_config 3, the assert_cmd
     .timeout( builder (chain:args:secs:30 2,
     chain:cmd_with_server:secs:60 1), distinct
     from the future combinator.  Sleep 18 in 13:
     blocking std::thread::sleep 9 + thread::sleep
     1 vs async tokio::time::sleep 8, all
     millis:N (50 x5, 10 x5, 300 x3, 250 x2,
     1100 x2, 750 x1).  Instant_now 12 in 6 (the
     deadline-loop cases; 6 also sleep), no
     .elapsed( anywhere; Timer_interval 1 +
     Timer_tick 1 (doctor tmux quit-retry,
     millis:250).  Select_macro 3 (all tokio::
     select!), Join_macro 1 (tokio::try_join!);
     Channel_new 2 (mpsc::unbounded_channel,
     oneshot::channel; no broadcast/watch),
     Channel_recv 6 in 3 (recv:output_rx 2,
     registration_rx recv+try_recv, stdout_rx,
     stderr_rx).
   - Process setup: Stdio_config 48 in 23
     (stdin:piped 11, stdout:piped 8,
     stderr:piped 8, stdin:null 6,
     stderr:inherit 4, stdout:null 2, handle
     pass-through 3, file 1, from 1; the 160
     .stdout(/.stderr( assert_cmd predicates --
     contains/predicates::str::/empty-string --
     are excluded by argument shape and counted
     here, reconciling the raw 75 + 113 census);
     Stdio_take 13 in 11 (stdin 8, stdout 5, no
     stderr take); Current_dir 54 in 41
     (home.path 14, codex_home.path 13, run_dir
     5, &project 3, test.cwd_path 3; 1 if-expr).
     Zero census in the 424 bodies: env_clear,
     pre_exec, process_group, setsid, wait_timeout,
     Command::cargo_bin.

   Goldens cross-check the row set against the
   round-2 live registry (exact set equality), pin
   every aggregate and per-domain split above, the
   awaited-timeout/sleep identities and detail
   shapes, so the transcription cannot drift.
   Nothing here spawns a process; live replay of
   the 424 stays with the differential loop.

   Reuse: ococ has no codex live-test surface;
   nothing carried verbatim per lion criterion, no
   link to ocaml_opencode_lib.  New-write share:
   100% (lifecycle data is upstream semantics
   copied 1:1).  Program literals are binary names
   only; no fixture credential wording is carried. *)

type lifecycle_kind =
  | Await
  | Command_new
  | Cargo_bin
  | Background_command
  | Spawn_process
  | Spawn_task
  | Run_output
  | Assert_run
  | Wait_process
  | Wait_with_output
  | Try_wait
  | Kill_process
  | Kill_on_drop
  | Abort_task
  | Signal_send
  | Timeout_future
  | Timeout_config
  | Sleep
  | Instant_now
  | Timer_interval
  | Timer_tick
  | Select_macro
  | Join_macro
  | Channel_new
  | Channel_recv
  | Stdio_config
  | Stdio_take
  | Current_dir
  | Drop_value
  | Wait_for_helper
  | Pid_probe
  | Close_value

type live_lifecycle_case = {
  ll_file : string;
  ll_name : string;
  ll_entries : (lifecycle_kind * string) list;
      (* kind, syntactic detail (receiver / path /
         duration / shape), in body order *)
}

let ll file name entries =
  { ll_file = file; ll_name = name; ll_entries = entries }

let live_lifecycle_cases =
  [
    ll "cli/tests/app_server.rs" "strict_config_rejects_unknown_config_fields_for_app_server" [(Assert_run, "chain:args")];
    ll "cli/tests/app_server.rs" "startup_helpers_report_unknown_overrides_as_json" [(Assert_run, "chain:arg"); (Assert_run, "chain:write_stdin")];
    ll "cli/tests/app_server.rs" "app_server_preserves_config_overrides_across_subcommand" [(Assert_run, "chain:args")];
    ll "cli/tests/app_server.rs" "agents_accept_interactive_configuration_overrides" [(Assert_run, "cmd")];
    ll "cli/tests/app_server.rs" "agents_reject_inputs_that_cannot_be_applied" [(Assert_run, "chain:args")];
    ll "cli/tests/app_server.rs" "app_server_respects_nonempty_log_filters_for_migration_warnings" [(Current_dir, "home.path"); (Assert_run, "chain:write_stdin")];
    ll "cli/tests/app_server.rs" "app_server_emits_json_info_events" [];
    ll "cli/tests/app_server.rs" "managed_daemon_rejects_the_server_login_method" [(Assert_run, "chain:args")];
    ll "cli/tests/app_server.rs" "app_server_loads_the_catalog_relative_to_the_launch_directory" [(Current_dir, "launch_dir.path"); (Assert_run, "chain:args")];
    ll "cli/tests/app_server.rs" "app_server_selects_a_configured_model_provider" [(Assert_run, "chain:args")];
    ll "cli/tests/app_server.rs" "app_server_uses_the_selected_credential_store_in_startup_config" [(Cargo_bin, "qualified:codex"); (Await, "chain:build_initialized"); (Await, "chain:request")];
    ll "cli/tests/app_server.rs" "app_server_log_dir_is_relative_to_the_launch_directory" [(Current_dir, "launch_dir.path"); (Assert_run, "chain:write_stdin")];
    ll "cli/tests/app_server.rs" "app_server_warns_when_explicit_log_dir_is_a_file" [(Assert_run, "chain:write_stdin")];
    ll "cli/tests/app_server.rs" "tui_without_daemon_explains_log_dir_paths_without_a_restart" [(Current_dir, "home.path"); (Assert_run, "chain:current_dir")];
    ll "cli/tests/app_server.rs" "tui_groups_model_and_file_guidance_into_one_warning" [(Current_dir, "home.path"); (Run_output, "chain:current_dir")];
    ll "cli/tests/app_server.rs" "exec_explains_how_to_keep_the_same_paths" [(Current_dir, "home.path"); (Assert_run, "chain:current_dir")];
    ll "cli/tests/app_server.rs" "app_server_keeps_sqlite_logs_in_overridden_sqlite_home" [(Assert_run, "chain:write_stdin")];
    ll "cli/tests/app_server.rs" "app_server_preserves_the_existing_sqlite_logs_symlink" [(Assert_run, "chain:write_stdin")];
    ll "cli/tests/app_server.rs" "print_startup_config_preserves_project_login_restrictions" [(Current_dir, "project.path"); (Assert_run, "command")];
    ll "cli/tests/app_server.rs" "print_startup_config_rejects_sign_out_with_environment_access_token" [(Assert_run, "chain:args")];
    ll "cli/tests/app_server.rs" "print_startup_config_validates_configuration" [(Assert_run, "chain:args")];
    ll "cli/tests/app_server.rs" "print_startup_config_is_independent_of_a_locked_history_database" [(Cargo_bin, "qualified:codex"); (Command_new, "Command:&binary"); (Kill_on_drop, "true"); (Timeout_future, "timeout:secs:10"); (Run_output, "command"); (Await, "chain:timeout"); (Await, "chain:open_read_write_pool"); (Await, "chain:acquire"); (Await, "chain:execute"); (Await, "chain:execute"); (Await, "chain:open_read_only_pool"); (Await, "chain:acquire"); (Await, "chain:execute"); (Await, "chain:execute"); (Timeout_future, "timeout:secs:10"); (Run_output, "command"); (Await, "chain:timeout"); (Await, "chain:execute")];
    ll "cli/tests/app_server_daemon.rs" "managed_daemon_restarts_from_deleted_working_directory" [(Current_dir, "&project"); (Run_output, "chain:args"); (Pid_probe, "daemon"); (Pid_probe, "daemon"); (Signal_send, "helper:libc::SIGTERM"); (Wait_for_helper, "wait_for_exit"); (Command_new, "Command:/bin/sh"); (Current_dir, "&project"); (Run_output, "chain:env"); (Pid_probe, "daemon"); (Pid_probe, "daemon"); (Instant_now, "Instant::now"); (Instant_now, "Instant::now"); (Sleep, "std::thread::sleep:millis:50")];
    ll "cli/tests/app_server_daemon.rs" "bootstrap_updater_is_ready_in_deep_codex_home" [(Signal_send, "helper:0"); (Pid_probe, "daemon")];
    ll "cli/tests/app_server_daemon.rs" "bootstrap_reports_updater_bind_failure" [(Run_output, "chain:args")];
    ll "cli/tests/app_server_daemon.rs" "start_applies_feature_overrides_only_when_launching" [(Run_output, "chain:arg"); (Pid_probe, "daemon")];
    ll "cli/tests/app_server_daemon.rs" "explicit_restart_applies_feature_overrides_and_preserves_saved_settings" [(Run_output, "chain:args"); (Run_output, "chain:args"); (Pid_probe, "daemon")];
    ll "cli/tests/app_server_daemon.rs" "managed_identity_survives_locale_and_timezone_changes" [(Run_output, "chain:env"); (Pid_probe, "daemon"); (Command_new, "Command:ps"); (Pid_probe, "daemon"); (Run_output, "chain:env"); (Pid_probe, "daemon"); (Instant_now, "Instant::now"); (Instant_now, "Instant::now"); (Sleep, "std::thread::sleep:millis:50"); (Run_output, "chain:env"); (Pid_probe, "daemon")];
    ll "cli/tests/app_server_daemon.rs" "package_ownership_check_does_not_start_an_updater" [(Run_output, "chain:args")];
    ll "cli/tests/app_server_daemon.rs" "managed_starts_ensure_one_updater_and_recover_a_missing_one" [(Pid_probe, "daemon"); (Pid_probe, "daemon"); (Pid_probe, "daemon"); (Pid_probe, "daemon"); (Signal_send, "helper:libc::SIGTERM"); (Wait_for_helper, "wait_for_exit"); (Pid_probe, "daemon"); (Pid_probe, "daemon"); (Instant_now, "Instant::now"); (Instant_now, "Instant::now"); (Sleep, "std::thread::sleep:millis:50"); (Pid_probe, "daemon"); (Pid_probe, "daemon")];
    ll "cli/tests/app_server_daemon.rs" "managed_start_succeeds_when_updater_record_is_invalid" [(Pid_probe, "daemon"); (Pid_probe, "daemon")];
    ll "cli/tests/app_server_daemon.rs" "wall_clock_shift_keeps_server_and_updater_managed" [(Pid_probe, "daemon"); (Pid_probe, "daemon"); (Pid_probe, "daemon"); (Pid_probe, "daemon"); (Wait_for_helper, "wait_for_exit"); (Pid_probe, "daemon"); (Pid_probe, "daemon")];
    ll "cli/tests/app_server_daemon.rs" "managed_daemon_and_updater_start_with_busybox_ps" [(Run_output, "chain:args")];
    ll "cli/tests/app_server_daemon.rs" "managed_start_keeps_updater_on_marker_mismatch_but_stops_it_for_pin" [(Pid_probe, "daemon"); (Pid_probe, "daemon"); (Sleep, "std::thread::sleep:millis:250"); (Command_new, "Command:/bin/ps"); (Run_output, "chain:args"); (Wait_for_helper, "wait_for_exit")];
    ll "cli/tests/app_server_daemon.rs" "restart_applies_saved_updater_preference" [(Pid_probe, "daemon"); (Wait_for_helper, "wait_for_exit"); (Pid_probe, "daemon"); (Pid_probe, "daemon"); (Pid_probe, "daemon")];
    ll "cli/tests/app_server_daemon.rs" "unmanaged_app_server_does_not_launch_updater" [(Stdio_config, "stdin:null"); (Stdio_config, "stdout:null"); (Stdio_config, "stderr:null"); (Spawn_process, "chain:stderr"); (Instant_now, "Instant::now"); (Run_output, "chain:args"); (Instant_now, "Instant::now"); (Sleep, "std::thread::sleep:millis:50")];
    ll "cli/tests/app_server_daemon.rs" "manual_update_rejects_an_unowned_installation" [(Pid_probe, "daemon"); (Pid_probe, "daemon")];
    ll "cli/tests/app_server_daemon/package.rs" "packaged_daemon_start_and_explicit_replacement" [];
    ll "cli/tests/app_server_daemon/package.rs" "packaged_daemon_restart_seeds_local_package" [];
    ll "cli/tests/app_server_daemon/package.rs" "packaged_daemon_bootstrap_seeds_local_package" [];
    ll "cli/tests/app_server_daemon/package.rs" "packaged_daemon_explicit_replacement_migrates_running_legacy" [];
    ll "cli/tests/app_server_daemon_windows.rs" "winget_package_starts_and_reselects_daemon" [(Cargo_bin, "qualified:codex"); (Drop_value, "self"); (Run_output, "field:0"); (Command_new, "Command:&codex"); (Command_new, "Command:&codex"); (Run_output, "chain:args"); (Command_new, "Command:&codex"); (Run_output, "chain:args"); (Run_output, "field:0")];
    ll "cli/tests/app_server_proxy.rs" "pipes_stdin_and_stdout_through_socket" [(Await, "chain:UnixListener::bind"); (Await, "chain:accept"); (Await, "chain:read_exact"); (Await, "chain:write_all"); (Background_command, "codex_utils_process::background_command:cargo_bin"); (Cargo_bin, "qualified:codex"); (Stdio_config, "stdin:handle:stdin"); (Kill_on_drop, "true"); (Run_output, "chain:kill_on_drop"); (Await, "chain:output"); (Join_macro, "tokio::try_join!")];
    ll "cli/tests/arg0_dispatch.rs" "fd_launch_dispatches_to_linux_sandbox" [(Command_new, "assert_cmd::Command:/bin/sh"); (Cargo_bin, "qualified:codex"); (Assert_run, "chain:arg")];
    ll "cli/tests/cloud_config.rs" "list_and_get_resolve_cloud_managed_mcp_without_writing_user_config" [(Await, "chain:CloudManagedConfigFixture::new"); (Run_output, "fixture:args"); (Await, "chain:output"); (Run_output, "fixture:args"); (Await, "chain:output"); (Await, "chain:verify")];
    ll "cli/tests/cloud_config.rs" "login_and_logout_persist_only_cloud_managed_mcp_oauth_credentials" [(Await, "chain:CloudManagedConfigFixture::new"); (Await, "chain:mount"); (Await, "chain:mount"); (Await, "chain:mount"); (Await, "chain:mount"); (Stdio_config, "stdin:piped"); (Stdio_config, "stdout:piped"); (Stdio_config, "stderr:inherit"); (Spawn_process, "command"); (Timeout_future, "timeout:secs:30"); (Await, "chain:next_line"); (Await, "chain:timeout"); (Timeout_future, "timeout:secs:30"); (Await, "chain:TcpStream::connect"); (Await, "chain:write_all"); (Await, "chain:next_line"); (Await, "chain:timeout"); (Timeout_future, "timeout:secs:30"); (Wait_process, "child"); (Await, "chain:timeout"); (Timeout_future, "timeout:secs:30"); (Await, "chain:next_line"); (Await, "chain:timeout"); (Run_output, "fixture:args"); (Await, "chain:output"); (Run_output, "fixture:args"); (Await, "chain:output"); (Await, "chain:verify")];
    ll "cli/tests/cloud_config.rs" "add_and_remove_preserve_cloud_managed_resources" [(Await, "chain:CloudManagedConfigFixture::new"); (Run_output, "chain:try"); (Await, "chain:output"); (Run_output, "fixture:args"); (Await, "chain:output"); (Run_output, "fixture:args"); (Await, "chain:output"); (Await, "chain:load_global_mcp_servers"); (Run_output, "fixture:args"); (Await, "chain:output"); (Await, "chain:load_global_mcp_servers"); (Run_output, "fixture:args"); (Await, "chain:output"); (Await, "chain:load_global_mcp_servers"); (Run_output, "fixture:args"); (Await, "chain:output"); (Await, "chain:verify")];
    ll "cli/tests/cloud_config.rs" "tcp_tunnel_ssh_enforces_cloud_requirements_before_gateway_connection" [(Await, "chain:CloudManagedConfigFixture::for_backend"); (Await, "chain:mock_startup_bundle"); (Run_output, "chain:try"); (Await, "chain:output"); (Await, "chain:verify")];
    ll "cli/tests/cloud_config.rs" "startup_config_loads_managed_policy_or_reports_cloud_failure" [(Await, "chain:CloudManagedConfigFixture::new"); (Await, "chain:mock_startup_bundle"); (Run_output, "chain:env"); (Await, "chain:output"); (Await, "chain:verify")];
    ll "cli/tests/cloud_config.rs" "startup_config_sign_out_reloads_policy_without_starting_runtime" [(Await, "chain:CloudManagedConfigFixture::new"); (Await, "chain:mock_startup_bundle"); (Await, "chain:mount"); (Await, "chain:successful_json"); (Await, "chain:successful_json"); (Run_output, "chain:try"); (Await, "chain:output"); (Await, "chain:verify")];
    ll "cli/tests/cloud_config.rs" "supplied_tokens_fetch_managed_policy_for_consumption_workspaces" [(Await, "chain:build"); (Await, "chain:managed_config_bundle_loader_for_auth"); (Await, "chain:get"); (Await, "chain:MockServer::start"); (Await, "chain:mount"); (Await, "chain:run_harness_through_proxy")];
    ll "cli/tests/cloud_config.rs" "remote_exec_server_loads_cloud_provider_with_chatgpt_auth" [(Await, "chain:check_registration")];
    ll "cli/tests/cloud_config.rs" "remote_exec_server_api_key_skips_chatgpt_cloud_config" [(Await, "chain:check_registration")];
    ll "cli/tests/cloud_config.rs" "remote_exec_server_cloud_policy_denies_registration" [(Await, "chain:check_registration")];
    ll "cli/tests/daemon_startup.rs" "auto_daemon_start_attaches_to_shared_server" [(Await, "chain:daemon_startup")];
    ll "cli/tests/daemon_startup.rs" "terminal_resume_reports_the_native_executable_and_clears_on_quit" [(Await, "chain:daemon_startup")];
    ll "cli/tests/daemon_startup.rs" "agents_can_offer_restart_for_managed_daemon" [(Await, "chain:daemon_startup")];
    ll "cli/tests/daemon_startup.rs" "agents_no_daemon_uses_embedded_even_with_a_running_daemon" [(Await, "chain:daemon_startup")];
    ll "cli/tests/daemon_startup.rs" "signed_out_custom_oss_provider_skips_a_running_daemon" [(Await, "chain:daemon_startup")];
    ll "cli/tests/daemon_startup.rs" "signed_out_configured_oss_provider_skips_daemon_auto_start" [(Await, "chain:daemon_startup")];
    ll "cli/tests/daemon_startup.rs" "agents_defers_launch_directory_trust_until_starting_a_task" [(Await, "chain:daemon_startup")];
    ll "cli/tests/daemon_startup.rs" "agents_cancels_folder_consent_when_daemon_restarts" [(Await, "chain:daemon_startup")];
    ll "cli/tests/daemon_startup.rs" "startup_folder_consent_explains_connection_loss" [(Await, "chain:daemon_startup")];
    ll "cli/tests/daemon_startup.rs" "discovered_managed_daemon_can_restart_with_auto_start_disabled" [(Await, "chain:daemon_startup")];
    ll "cli/tests/daemon_startup.rs" "incompatible_daemon_can_cancel" [(Await, "chain:daemon_startup")];
    ll "cli/tests/daemon_startup.rs" "incompatible_daemon_can_run_embedded" [(Await, "chain:daemon_startup")];
    ll "cli/tests/daemon_startup.rs" "incompatible_daemon_can_restart_with_confirmed_settings" [(Await, "chain:daemon_startup")];
    ll "cli/tests/daemon_startup.rs" "fresh_daemon_requires_confirmation_to_disable_shared_features" [(Await, "chain:daemon_startup")];
    ll "cli/tests/daemon_startup.rs" "stopped_daemon_requires_confirmation_to_disable_persisted_features" [(Await, "chain:daemon_startup")];
    ll "cli/tests/daemon_startup.rs" "daemon_exclusion_survives_resume_picker" [(Await, "chain:daemon_startup")];
    ll "cli/tests/daemon_startup.rs" "missing_resume_prints_the_migration_hint_once_before_the_error" [(Await, "chain:daemon_startup")];
    ll "cli/tests/daemon_startup.rs" "database_recovery_prints_the_migration_hint_once_before_the_error" [(Await, "chain:daemon_startup")];
    ll "cli/tests/daemon_startup.rs" "add_dir_failure_prints_the_migration_hint_once_before_exiting" [(Await, "chain:daemon_startup")];
    ll "cli/tests/daemon_startup.rs" "resume_picker_escape_preserves_approve_for_me" [(Await, "chain:daemon_startup")];
    ll "cli/tests/daemon_startup.rs" "daemon_exclusion_survives_fork_picker" [(Await, "chain:daemon_startup")];
    ll "cli/tests/daemon_startup.rs" "daemon_auto_start_preserves_bedrock_onboarding" [(Await, "chain:daemon_startup")];
    ll "cli/tests/daemon_startup.rs" "elevated_local_tui_uses_embedded_without_starting_daemon" [(Await, "chain:daemon_startup"); (Cargo_bin, "qualified:codex"); (Command_new, "Command:&codex"); (Run_output, "chain:args")];
    ll "cli/tests/daemon_startup.rs" "restrictive_launcher_uses_embedded_if_daemon_cannot_start" [(Cargo_bin, "qualified:codex"); (Command_new, "tokio::process::Command:codex"); (Stdio_config, "stdin:inherit"); (Stdio_config, "stdout:inherit"); (Stdio_config, "stderr:inherit"); (Kill_on_drop, "true"); (Spawn_process, "command"); (Wait_process, "child"); (Await, "chain:wait"); (Await, "chain:daemon_startup")];
    ll "cli/tests/daemon_startup.rs" "bedrock_onboarding_starts_runtime_thread_with_running_daemon_credentials" [(Await, "chain:daemon_startup")];
    ll "cli/tests/daemon_telemetry.rs" "foreground_update_honors_metrics_exporter_and_reports_unconfirmed" [(Cargo_bin, "qualified:codex"); (Await, "chain:MockServer::start"); (Await, "chain:mount"); (Command_new, "tokio::process::Command:&codex"); (Current_dir, "home.path"); (Run_output, "chain:args"); (Await, "chain:output"); (Await, "chain:received_requests")];
    ll "cli/tests/debug_clear_memories.rs" "debug_clear_memories_resets_state_and_removes_memory_dir" [(Await, "chain:StateRuntime::init"); (Close_value, "close:runtime"); (Await, "chain:close"); (Await, "chain:open_read_write_pool"); (Await, "chain:open_read_write_pool"); (Await, "chain:execute"); (Await, "chain:execute"); (Await, "chain:execute"); (Close_value, "close:pool"); (Await, "chain:close"); (Close_value, "close:memories_pool"); (Await, "chain:close"); (Assert_run, "chain:args"); (Await, "chain:open_read_write_pool"); (Await, "chain:fetch_one"); (Await, "chain:fetch_one"); (Close_value, "close:pool"); (Await, "chain:close")];
    ll "cli/tests/debug_clear_memories.rs" "debug_clear_memories_resets_memories_db_without_state_db" [(Await, "chain:StateRuntime::init"); (Close_value, "close:runtime"); (Await, "chain:close"); (Await, "chain:open_read_write_pool"); (Await, "chain:execute"); (Close_value, "close:memories_pool"); (Await, "chain:close"); (Assert_run, "chain:args"); (Await, "chain:open_read_write_pool"); (Await, "chain:fetch_one"); (Close_value, "close:pool"); (Await, "chain:close")];
    ll "cli/tests/debug_models.rs" "debug_models_bundled_prints_json" [(Run_output, "chain:args")];
    ll "cli/tests/debug_models.rs" "debug_models_default_prints_json_without_auth" [(Run_output, "chain:args")];
    ll "cli/tests/delete.rs" "missing_session_fails_before_delete_confirmation" [(Command_new, "assert_cmd::Command:cargo_bin"); (Cargo_bin, "qualified:codex"); (Assert_run, "cmd")];
    ll "cli/tests/doctor_enterprise_network.rs" "network_only_selects_checks_without_database_or_mcp_scans" [(Await, "chain:local_provider"); (Await, "chain:mount"); (Run_output, "chain:arg"); (Await, "chain:verify")];
    ll "cli/tests/doctor_enterprise_network.rs" "network_only_reports_recoverable_config_warnings_and_effective_config" [(Await, "chain:local_provider"); (Run_output, "chain:args"); (Run_output, "chain:args")];
    ll "cli/tests/doctor_enterprise_network.rs" "network_only_config_failure_does_not_guess_probe_targets" [(Await, "chain:MockServer::start"); (Run_output, "chain:env"); (Await, "chain:received_requests")];
    ll "cli/tests/doctor_enterprise_network.rs" "network_only_human_output" [(Await, "chain:local_provider"); (Run_output, "chain:args")];
    ll "cli/tests/doctor_enterprise_network.rs" "network_only_config_failure_human_output" [(Run_output, "chain:args")];
    ll "cli/tests/doctor_enterprise_network.rs" "doctor_reports_cloud_filesystem_policy_and_rejects_invalid_requirements" [(Await, "chain:MockServer::start"); (Await, "chain:mount"); (Command_new, "Command:cargo_bin"); (Cargo_bin, "qualified:codex"); (Current_dir, "codex_home.path"); (Stdio_config, "stdin:null"); (Run_output, "chain:stdin"); (Await, "chain:verify")];
    ll "cli/tests/doctor_enterprise_network.rs" "invalid_custom_ca_falls_back_to_system_roots" [(Await, "chain:MockServer::start"); (Await, "chain:mount"); (Command_new, "Command:cargo_bin"); (Cargo_bin, "qualified:codex"); (Stdio_config, "stdin:null"); (Run_output, "command"); (Await, "chain:verify")];
    ll "cli/tests/doctor_enterprise_network.rs" "doctor_reports_macos_system_proxy_configuration_and_policy" [];
    ll "cli/tests/doctor_path_safety.rs" "startup_and_doctor_do_not_execute_path_helpers" [(Assert_run, "chain:try"); (Run_output, "command")];
    ll "cli/tests/doctor_path_safety.rs" "non_interactive_dumb_terminal_preserves_other_doctor_failures" [(Run_output, "chain:env_remove")];
    ll "cli/tests/doctor_path_safety.rs" "doctor_reports_failed_database_paths" [(Run_output, "chain:args"); (Run_output, "command")];
    ll "cli/tests/doctor_path_safety.rs" "doctor_redacts_failed_database_paths_in_json" [(Run_output, "chain:args")];
    ll "cli/tests/doctor_path_safety.rs" "doctor_reports_only_safe_config_error_metadata" [(Run_output, "chain:args")];
    ll "cli/tests/doctor_path_safety.rs" "doctor_reports_configured_tui_mode" [(Run_output, "chain:args")];
    ll "cli/tests/doctor_path_safety.rs" "doctor_reports_configured_filesystem_paths" [(Run_output, "chain:args")];
    ll "cli/tests/doctor_path_safety.rs" "filesystem_probe_does_not_load_configuration" [(Run_output, "chain:arg")];
    ll "cli/tests/doctor_path_safety.rs" "interactive_tmux_startup_does_not_execute_workspace_helpers" [(Await, "chain:codex_utils_pty::spawn_pty_process"); (Timeout_future, "timeout:secs:45"); (Channel_recv, "recv:output_rx"); (Await, "chain:recv"); (Await, "chain:send"); (Await, "chain:send"); (Await, "chain:timeout"); (Timer_interval, "tokio::time::interval:millis:250"); (Timeout_future, "timeout:secs:10"); (Select_macro, "tokio::select!"); (Timer_tick, "quit_retry"); (Await, "chain:send"); (Channel_recv, "recv:output_rx"); (Await, "chain:timeout")];
    ll "cli/tests/doctor_path_safety.rs" "feedback_with_logs_does_not_execute_path_helpers" [(Await, "chain:TcpListener::bind"); (Spawn_task, "tokio::spawn"); (Await, "chain:accept"); (Await, "chain:read_line"); (Await, "chain:write_all"); (Await, "chain:build_initialized_with_timeout"); (Await, "chain:send_raw_request"); (Timeout_future, "timeout:secs:45"); (Await, "chain:timeout"); (Timeout_future, "timeout:secs:10"); (Await, "chain:timeout"); (Abort_task, "proxy_task")];
    ll "cli/tests/exec_mcp_shutdown.rs" "exec_cleans_up_stdio_mcp_grandchildren" [(Cargo_bin, "qualified:codex"); (Await, "chain:responses::start_mock_server"); (Await, "chain:responses::mount_sse_once"); (Await, "chain:TcpListener::bind"); (Command_new, "assert_cmd::Command:&codex"); (Current_dir, "home.path"); (Timeout_config, "chain:args:secs:30"); (Assert_run, "chain:timeout"); (Timeout_future, "timeout:secs:5"); (Await, "chain:timeout"); (Timeout_future, "timeout:secs:5"); (Await, "chain:timeout")];
    ll "cli/tests/exec_server.rs" "strict_config_rejects_unknown_config_fields_for_exec_server" [(Assert_run, "chain:args")];
    ll "cli/tests/exec_server.rs" "local_exec_server_ignores_invalid_config_without_strict_config" [(Assert_run, "chain:args")];
    ll "cli/tests/exec_server.rs" "local_exec_server_projects_global_mxc_preference" [(Command_new, "tokio::process::Command:cargo_bin"); (Cargo_bin, "qualified:codex"); (Stdio_config, "stdin:piped"); (Stdio_config, "stdout:piped"); (Kill_on_drop, "true"); (Spawn_process, "chain:kill_on_drop"); (Stdio_take, "stdin"); (Stdio_take, "stdout"); (Timeout_future, "tokio::time::timeout:secs:30"); (Await, "chain:send_json_line"); (Wait_for_helper, "wait_for_response"); (Await, "chain:wait_for_response"); (Await, "chain:send_json_line"); (Await, "chain:send_json_line"); (Wait_for_helper, "wait_for_response"); (Await, "chain:wait_for_response"); (Await, "chain:tokio::time::timeout"); (Drop_value, "stdin"); (Timeout_future, "tokio::time::timeout:secs:30"); (Wait_process, "child"); (Await, "chain:tokio::time::timeout")];
    ll "cli/tests/exec_server.rs" "local_exec_server_accepts_concurrent_requests_flag" [(Assert_run, "chain:args")];
    ll "cli/tests/exec_server.rs" "local_exec_server_allows_disabled_parent_lifetime_environment_variable" [(Assert_run, "chain:args")];
    ll "cli/tests/exec_server.rs" "remote_exec_server_pat_follows_stored_rotation" [(Await, "chain:assert_pat_registry_reload")];
    ll "cli/tests/exec_server.rs" "remote_exec_server_pat_rejects_account_switch" [(Await, "chain:assert_pat_registry_reload")];
    ll "cli/tests/exec_server.rs" "remote_exec_server_pat_stops_using_removed_credentials" [(Await, "chain:assert_pat_registry_reload")];
    ll "cli/tests/exec_server.rs" "remote_exec_server_pat_reuses_metadata_during_authapi_outage" [(Await, "chain:assert_pat_registry_reload")];
    ll "cli/tests/exec_server.rs" "remote_exec_server_pat_recovers_after_replacement_metadata_outage" [(Await, "chain:assert_pat_registry_reload")];
    ll "cli/tests/exec_server.rs" "remote_exec_server_pat_recovers_after_replacement_metadata_timeout" [(Await, "chain:assert_pat_registry_reload")];
    ll "cli/tests/exec_server.rs" "remote_exec_server_gracefully_stops_when_parent_stdin_closes" [(Await, "chain:MockServer::start"); (Await, "chain:mount"); (Await, "chain:TcpListener::bind"); (Await, "chain:MockServer::start"); (Await, "chain:mount"); (Await, "chain:mount"); (Cargo_bin, "qualified:codex"); (Command_new, "tokio::process::Command:executable"); (Current_dir, "codex_home.path"); (Stdio_config, "stdin:piped"); (Stdio_config, "stderr:from"); (Kill_on_drop, "true"); (Spawn_process, "command"); (Select_macro, "tokio::select!"); (Wait_process, "child"); (Await, "chain:received_requests"); (Try_wait, "child"); (Await, "chain:registered_parent_lifetime_executor_public_key"); (Spawn_task, "tokio::spawn"); (Await, "chain:ExecServerClient::connect_noise_rendezvous"); (Await, "chain:accept_parent_lifetime_websocket"); (Spawn_task, "tokio::spawn"); (Timeout_future, "tokio::time::timeout:const:TEST_TIMEOUT"); (Await, "chain:tokio::time::timeout"); (Await, "chain:environment_info"); (Await, "chain:force_environment_info"); (Await, "chain:exec"); (Try_wait, "child"); (Drop_value, "stdin"); (Timeout_future, "tokio::time::timeout:const:TEST_TIMEOUT"); (Wait_process, "child"); (Await, "chain:tokio::time::timeout"); (Abort_task, "relay_task"); (Await, "relay_task"); (Await, "chain:received_requests")];
    ll "cli/tests/exec_server.rs" "forward_rejects_stdin_credentials_on_opposite_sides_of_subcommand" [(Cargo_bin, "qualified:codex"); (Command_new, "tokio::process::Command:&codex"); (Stdio_config, "stdin:piped"); (Stdio_config, "stderr:piped"); (Kill_on_drop, "true"); (Spawn_process, "chain:kill_on_drop"); (Stdio_take, "stdin"); (Timeout_future, "tokio::time::timeout:secs:30"); (Wait_with_output, "child"); (Await, "chain:tokio::time::timeout")];
    ll "cli/tests/exec_server.rs" "remote_exec_server_scoped_credentials_authenticate_only_register_and_validate" [(Await, "chain:TcpListener::bind"); (Await, "chain:MockServer::start"); (Channel_new, "mpsc::unbounded_channel"); (Await, "chain:mount"); (Await, "chain:mount"); (Await, "chain:mount"); (Await, "chain:MockServer::start"); (Command_new, "tokio::process::Command:cargo_bin"); (Cargo_bin, "qualified:codex"); (Stdio_config, "stdin:piped"); (Stdio_config, "stderr:piped"); (Kill_on_drop, "true"); (Spawn_process, "command"); (Await, "chain:send_json_line"); (Timeout_future, "tokio::time::timeout:const:TIMEOUT"); (Await, "chain:tokio::time::timeout"); (Timeout_future, "tokio::time::timeout:const:TIMEOUT"); (Await, "chain:tokio::time::timeout"); (Await, "chain:registered_parent_lifetime_executor_public_key"); (Spawn_task, "tokio::spawn"); (Await, "chain:ExecServerClient::connect_noise_rendezvous"); (Await, "chain:accept_parent_lifetime_websocket"); (Spawn_task, "tokio::spawn"); (Timeout_future, "tokio::time::timeout:const:TIMEOUT"); (Await, "chain:tokio::time::timeout"); (Await, "chain:environment_info"); (Await, "chain:send_json_line"); (Await, "chain:force_environment_info"); (Await, "chain:received_requests"); (Channel_recv, "try_recv:registration_rx"); (Drop_value, "client"); (Abort_task, "relay"); (Await, "relay"); (Timeout_future, "tokio::time::timeout:const:TIMEOUT"); (Await, "chain:accept"); (Await, "chain:accept_hdr_async"); (Channel_recv, "recv:registration_rx"); (Await, "chain:recv"); (Await, "chain:tokio::time::timeout"); (Drop_value, "stdin"); (Timeout_future, "tokio::time::timeout:const:TIMEOUT"); (Wait_with_output, "child"); (Await, "chain:tokio::time::timeout"); (Await, "chain:received_requests")];
    ll "cli/tests/exec_server.rs" "remote_exec_server_scoped_credentials_never_fall_back_for_another_environment" [(Await, "chain:MockServer::start"); (Command_new, "tokio::process::Command:cargo_bin"); (Cargo_bin, "qualified:codex"); (Stdio_config, "stdin:piped"); (Stdio_config, "stderr:piped"); (Kill_on_drop, "true"); (Spawn_process, "chain:kill_on_drop"); (Await, "chain:send_json_line"); (Timeout_future, "tokio::time::timeout:secs:30"); (Wait_with_output, "child"); (Await, "chain:tokio::time::timeout"); (Await, "chain:received_requests"); (Drop_value, "stdin")];
    ll "cli/tests/exec_server.rs" "local_exec_server_flushes_telemetry_on_stdio_disconnect" [(Await, "chain:MockServer::start"); (Await, "chain:mount"); (Cargo_bin, "qualified:codex"); (Command_new, "tokio::process::Command:codex_bin"); (Stdio_config, "stdin:piped"); (Stdio_config, "stdout:piped"); (Kill_on_drop, "true"); (Spawn_process, "command"); (Await, "chain:send_json_line"); (Wait_for_helper, "wait_for_response"); (Await, "chain:wait_for_response"); (Await, "chain:send_json_line"); (Await, "chain:send_json_line"); (Wait_for_helper, "wait_for_response"); (Await, "chain:wait_for_response"); (Drop_value, "stdin"); (Await, "chain:read_to_string"); (Wait_process, "child"); (Await, "chain:wait"); (Timeout_future, "tokio::time::timeout:secs:30"); (Await, "chain:tokio::time::timeout"); (Await, "chain:received_requests")];
    ll "cli/tests/exec_server.rs" "local_exec_server_exits_successfully_on_sigterm" [(Command_new, "std::process::Command:cargo_bin"); (Cargo_bin, "qualified:codex"); (Stdio_config, "stdout:piped"); (Spawn_process, "chain:stdout"); (Stdio_take, "stdout"); (Instant_now, "Instant::now"); (Instant_now, "Instant::now"); (Sleep, "thread::sleep:millis:10"); (Wait_process, "child")];
    ll "cli/tests/exec_server/auth_refresh_tests.rs" "executor_startup_rejects_agent_identity_before_cloud_config" [(Await, "chain:MockServer::start"); (Await, "chain:mount"); (Await, "chain:codex_login::test_support::auth_manager_with_agent_identity"); (Command_new, "tokio::process::Command:cargo_bin"); (Cargo_bin, "qualified:codex"); (Current_dir, "home.path"); (Kill_on_drop, "true"); (Timeout_future, "tokio::time::timeout:secs:20"); (Run_output, "command"); (Await, "chain:tokio::time::timeout"); (Await, "chain:verify")];
    ll "cli/tests/exec_server/auth_refresh_tests.rs" "noise_executor_refreshes_on_401_and_reloads_rotated_credentials" [(Await, "chain:MockServer::start"); (Await, "chain:TcpListener::bind"); (Await, "chain:mount"); (Await, "chain:mount"); (Await, "chain:mount"); (Await, "chain:mount"); (Command_new, "tokio::process::Command:cargo_bin"); (Cargo_bin, "qualified:codex"); (Current_dir, "home.path"); (Stdio_config, "stdin:piped"); (Stdio_config, "stderr:piped"); (Kill_on_drop, "true"); (Spawn_process, "chain:kill_on_drop"); (Stdio_take, "stdin"); (Await, "chain:accept"); (Await, "chain:accept_async"); (Close_value, "close:websocket"); (Await, "chain:close"); (Drop_value, "websocket"); (Await, "chain:accept"); (Await, "chain:accept_hdr_async"); (Await, "chain:accept"); (Await, "chain:accept_async"); (Drop_value, "stdin"); (Wait_with_output, "child"); (Await, "chain:wait_with_output")];
    ll "cli/tests/exec_server/pid_namespace_tests.rs" "pid_inheritance_is_startup_only_for_process_and_filesystem_helpers" [(Command_new, "tokio::process::Command:&bwrap"); (Run_output, "chain:args"); (Await, "chain:output"); (Timeout_future, "tokio::time::timeout:secs:30"); (Command_new, "tokio::process::Command:cargo_bin"); (Cargo_bin, "qualified:codex"); (Stdio_config, "stdin:piped"); (Stdio_config, "stdout:piped"); (Stdio_config, "stderr:piped"); (Kill_on_drop, "true"); (Spawn_process, "command"); (Stdio_take, "stdin"); (Stdio_take, "stdout"); (Await, "chain:send_json_line"); (Wait_for_helper, "wait_for_response"); (Await, "chain:wait_for_response"); (Await, "chain:send_json_line"); (Await, "chain:send_json_line"); (Await, "chain:read_line"); (Await, "chain:send_json_line"); (Await, "chain:read_line"); (Drop_value, "stdin"); (Await, "chain:read_to_string"); (Wait_with_output, "child"); (Await, "chain:wait_with_output"); (Await, "chain:tokio::time::timeout")];
    ll "cli/tests/exec_server_websocket_auth.rs" "exec_server_websocket_auth_gates_rpc_connections" [(Timeout_future, "tokio::time::timeout:secs:60"); (Cargo_bin, "qualified:codex"); (Command_new, "Command:&codex"); (Stdio_config, "stdin:null"); (Stdio_config, "stdout:piped"); (Stdio_config, "stderr:inherit"); (Kill_on_drop, "true"); (Spawn_process, "command"); (Stdio_take, "stdout"); (Await, "chain:next_line"); (Await, "chain:connect_async"); (Await, "chain:connect_async"); (Await, "chain:send"); (Await, "chain:next"); (Close_value, "close:websocket"); (Await, "chain:close"); (Kill_process, "child"); (Await, "chain:kill"); (Await, "chain:tokio::time::timeout")];
    ll "cli/tests/exec_server_websocket_auth.rs" "exec_server_websocket_auth_rejects_inapplicable_transports" [(Cargo_bin, "qualified:codex"); (Command_new, "assert_cmd::Command:&codex"); (Assert_run, "chain:args")];
    ll "cli/tests/exec_server_websocket_auth.rs" "exec_server_websocket_auth_rejects_invalid_configuration" [(Cargo_bin, "qualified:codex"); (Command_new, "assert_cmd::Command:&codex"); (Assert_run, "chain:args")];
    ll "cli/tests/exec_server_websocket_auth.rs" "app_server_executor_auth_supports_tokens_and_legacy_configuration" [(Timeout_future, "tokio::time::timeout:secs:90"); (Cargo_bin, "qualified:codex"); (Command_new, "Command:&codex"); (Stdio_config, "stdin:null"); (Stdio_config, "stdout:piped"); (Stdio_config, "stderr:inherit"); (Kill_on_drop, "true"); (Spawn_process, "chain:kill_on_drop"); (Stdio_take, "stdout"); (Await, "chain:next_line"); (Await, "chain:build"); (Await, "chain:initialize"); (Await, "chain:send_raw_request"); (Await, "chain:read_stream_until_error_message"); (Await, "chain:send_raw_request"); (Await, "chain:read_stream_until_response_message"); (Await, "chain:send_raw_request"); (Await, "chain:read_stream_until_error_message"); (Await, "chain:read_stream_until_response_message"); (Await, "chain:send_raw_request"); (Await, "chain:read_stream_until_response_message"); (Kill_process, "executor"); (Await, "chain:kill"); (Await, "chain:tokio::time::timeout")];
    ll "cli/tests/execpolicy.rs" "execpolicy_check_matches_expected_json" [(Command_new, "Command:cargo_bin"); (Cargo_bin, "qualified:codex"); (Run_output, "chain:args")];
    ll "cli/tests/execpolicy.rs" "execpolicy_check_includes_justification_when_present" [(Command_new, "Command:cargo_bin"); (Cargo_bin, "qualified:codex"); (Run_output, "chain:args")];
    ll "cli/tests/features.rs" "reviewer_migration_accounts_for_the_approval_preset_on_either_side_of_exec" [(Assert_run, "chain:args")];
    ll "cli/tests/features.rs" "config_overrides_reject_new_fields_even_without_strict_config" [(Assert_run, "chain:args")];
    ll "cli/tests/features.rs" "mcp_list_reports_invalid_keybinding_reason" [(Current_dir, "codex_home.path"); (Assert_run, "chain:args")];
    ll "cli/tests/features.rs" "interactive_validates_config_before_requiring_terminal" [(Current_dir, "codex_home.path"); (Assert_run, "chain:args")];
    ll "cli/tests/features.rs" "interactive_remote_default_preserves_remote_working_directory_before_requiring_terminal" [(Current_dir, "codex_home.path"); (Assert_run, "chain:arg")];
    ll "cli/tests/features.rs" "features_enable_writes_feature_flag_to_config" [(Assert_run, "chain:args")];
    ll "cli/tests/features.rs" "features_disable_writes_feature_flag_to_config" [(Assert_run, "chain:args")];
    ll "cli/tests/features.rs" "features_enable_under_development_feature_prints_warning" [(Assert_run, "chain:args")];
    ll "cli/tests/features.rs" "features_list_is_sorted_alphabetically_by_feature_name" [(Assert_run, "chain:args")];
    ll "cli/tests/features.rs" "features_list_honors_cloud_managed_feature_requirements" [(Await, "chain:MockServer::start"); (Await, "chain:load_config_toml_with_layer_stack"); (Await, "chain:mount"); (Current_dir, "codex_home.path"); (Assert_run, "chain:args"); (Await, "chain:verify")];
    ll "cli/tests/features.rs" "cloud_exec_preserves_chatgpt_login_when_an_api_key_is_exported" [(Current_dir, "home.path"); (Assert_run, "chain:args")];
    ll "cli/tests/features.rs" "cloud_launch_uses_the_interactive_terminal_with_or_without_a_prompt" [(Assert_run, "chain:args")];
    ll "cli/tests/features.rs" "cloud_launch_rejects_overrides_that_cannot_apply_to_a_saved_thread" [(Assert_run, "chain:args")];
    ll "cli/tests/features.rs" "cloud_resume_rejects_include_non_interactive_before_connecting" [(Assert_run, "chain:args")];
    ll "cli/tests/features.rs" "cloud_launch_rejects_unsupported_execution_settings_before_connecting" [(Assert_run, "chain:args")];
    ll "cli/tests/features.rs" "remote_start_rejects_add_dir_before_connecting" [(Assert_run, "chain:args")];
    ll "cli/tests/features.rs" "remote_start_rejects_writable_root_overrides_before_connecting" [(Assert_run, "chain:args")];
    ll "cli/tests/features.rs" "remote_start_allows_network_access_overrides_before_requiring_terminal" [(Assert_run, "chain:args")];
    ll "cli/tests/features.rs" "no_daemon_rejects_queue_and_explicit_remote_targets" [(Assert_run, "chain:args")];
    ll "cli/tests/login.rs" "git_credential_advertises_authtype_before_login" [(Assert_run, "chain:args")];
    ll "cli/tests/login.rs" "git_credential_reads_only_the_first_record" [(Assert_run, "chain:write_stdin")];
    ll "cli/tests/login.rs" "git_credential_declines_personal_access_tokens_without_a_lookup" [(Await, "chain:MockServer::start"); (Assert_run, "chain:write_stdin"); (Await, "chain:received_requests")];
    ll "cli/tests/login.rs" "login_with_api_key_reads_stdin_and_writes_auth_json" [(Assert_run, "chain:write_stdin"); (Assert_run, "chain:args"); (Assert_run, "chain:args")];
    ll "cli/tests/login.rs" "api_key_auth_commands_work_when_log_dir_is_unavailable" [(Assert_run, "chain:write_stdin"); (Assert_run, "chain:args"); (Assert_run, "chain:arg")];
    ll "cli/tests/login.rs" "login_status_reports_auth_storage_errors" [(Assert_run, "chain:args")];
    ll "cli/tests/login.rs" "login_status_validates_configured_workload_identity" [(Assert_run, "chain:args")];
    ll "cli/tests/login.rs" "login_status_explains_unsupported_workload_identity_routing" [(Assert_run, "chain:args")];
    ll "cli/tests/login.rs" "logout_clears_only_the_selected_bedrock_provider" [(Assert_run, "chain:args")];
    ll "cli/tests/login.rs" "logout_attempts_enterprise_cleanup_for_personal_tokens_and_agent_identities" [(Await, "chain:MockServer::start"); (Await, "chain:mount"); (Await, "chain:codex_login::test_support::auth_manager_with_agent_identity"); (Current_dir, "home.path"); (Assert_run, "chain:arg")];
    ll "cli/tests/login.rs" "logout_survives_enterprise_cleanup_failure_with_xaa_disabled" [(Await, "chain:MockServer::start"); (Await, "chain:mount"); (Await, "chain:mount"); (Current_dir, "home.path"); (Assert_run, "chain:args"); (Current_dir, "home.path"); (Assert_run, "chain:args")];
    ll "cli/tests/login.rs" "login_with_access_token_rejects_invalid_jwt" [(Assert_run, "chain:write_stdin")];
    ll "cli/tests/login.rs" "debug_prompt_input_follows_authenticated_attribution_setting" [(Await, "chain:MockServer::start"); (Await, "chain:mount"); (Run_output, "chain:args"); (Await, "chain:verify")];
    ll "cli/tests/login.rs" "device_login_revokes_existing_auth_before_requesting_new_tokens" [(Await, "chain:MockServer::start"); (Await, "chain:mount"); (Await, "chain:mount"); (Await, "chain:mount"); (Await, "chain:mount"); (Assert_run, "chain:args"); (Await, "chain:received_requests")];
    ll "cli/tests/marketplace_add.rs" "marketplace_add_git_source_cleans_staging_after_failures" [(Command_new, "std::process::Command:git"); (Current_dir, "source.path"); (Run_output, "chain:args"); (Current_dir, "codex_home.path"); (Assert_run, "chain:args"); (Current_dir, "codex_home.path"); (Assert_run, "chain:args"); (Current_dir, "codex_home.path"); (Assert_run, "chain:args")];
    ll "cli/tests/marketplace_add.rs" "marketplace_add_local_directory_source" [(Current_dir, "source_parent"); (Assert_run, "chain:args")];
    ll "cli/tests/marketplace_add.rs" "marketplace_add_json_prints_add_outcome" [(Current_dir, "source_parent"); (Assert_run, "chain:args")];
    ll "cli/tests/marketplace_add.rs" "marketplace_add_rejects_local_manifest_file_source" [(Assert_run, "chain:args")];
    ll "cli/tests/marketplace_add.rs" "marketplace_add_rejects_sparse_for_local_directory_source" [(Assert_run, "chain:args")];
    ll "cli/tests/marketplace_remove.rs" "marketplace_remove_deletes_config_and_installed_root" [(Assert_run, "chain:args")];
    ll "cli/tests/marketplace_remove.rs" "marketplace_remove_json_prints_remove_outcome" [(Assert_run, "chain:args")];
    ll "cli/tests/marketplace_remove.rs" "marketplace_remove_rejects_unknown_marketplace" [(Assert_run, "chain:args")];
    ll "cli/tests/marketplace_remove.rs" "marketplace_remove_preserves_marketplace_referenced_by_session_config" [(Assert_run, "chain:args")];
    ll "cli/tests/marketplace_upgrade.rs" "marketplace_upgrade_runs_under_plugin" [(Assert_run, "chain:args")];
    ll "cli/tests/marketplace_upgrade.rs" "marketplace_upgrade_json_prints_upgrade_outcome" [(Command_new, "std::process::Command:git"); (Current_dir, "source.path"); (Run_output, "chain:args"); (Current_dir, "codex_home.path"); (Assert_run, "chain:args")];
    ll "cli/tests/marketplace_upgrade.rs" "marketplace_upgrade_no_longer_runs_at_top_level" [(Assert_run, "chain:args")];
    ll "cli/tests/mcp_add_remove.rs" "add_and_remove_server_updates_global_config" [(Assert_run, "chain:args"); (Await, "chain:load_global_mcp_servers"); (Assert_run, "chain:args"); (Await, "chain:load_global_mcp_servers"); (Assert_run, "chain:args"); (Await, "chain:load_global_mcp_servers")];
    ll "cli/tests/mcp_add_remove.rs" "npm_server_names_round_trip_through_cli" [(Assert_run, "chain:args"); (Await, "chain:load_global_mcp_servers"); (Assert_run, "chain:args"); (Assert_run, "chain:args"); (Assert_run, "chain:args"); (Await, "chain:load_global_mcp_servers")];
    ll "cli/tests/mcp_add_remove.rs" "disabled_oauth_store_skips_local_login_and_reports_skipped_logout" [(Await, "chain:MockServer::start"); (Await, "chain:mount"); (Assert_run, "chain:args"); (Await, "chain:load_global_mcp_servers"); (Assert_run, "chain:args"); (Assert_run, "chain:args"); (Await, "chain:received_requests"); (Spawn_task, "tokio::task::spawn_blocking"); (Run_output, "add"); (Await, "chain:tokio::task::spawn_blocking"); (Await, "chain:load_global_mcp_servers")];
    ll "cli/tests/mcp_add_remove.rs" "add_and_login_discover_oauth_through_configured_http_proxy" [(Await, "chain:MockServer::start"); (Await, "chain:mount"); (Await, "chain:mount"); (Await, "chain:mount"); (Await, "chain:mount"); (Spawn_task, "tokio::task::spawn_blocking"); (Run_output, "add"); (Await, "chain:tokio::task::spawn_blocking"); (Await, "chain:load_global_mcp_servers"); (Spawn_task, "tokio::task::spawn_blocking"); (Run_output, "login"); (Await, "chain:tokio::task::spawn_blocking"); (Await, "chain:received_requests")];
    ll "cli/tests/mcp_add_remove.rs" "profile_mcp_reports_legacy_profile_migration" [(Assert_run, "chain:args")];
    ll "cli/tests/mcp_add_remove.rs" "add_with_env_preserves_key_order_and_values" [(Assert_run, "chain:args"); (Await, "chain:load_global_mcp_servers")];
    ll "cli/tests/mcp_add_remove.rs" "add_streamable_http_without_manual_token" [(Assert_run, "chain:args"); (Await, "chain:load_global_mcp_servers")];
    ll "cli/tests/mcp_add_remove.rs" "add_rejects_blank_client_credentials_before_saving" [(Assert_run, "chain:args"); (Await, "chain:load_global_mcp_servers")];
    ll "cli/tests/mcp_add_remove.rs" "add_streamable_http_with_custom_env_var" [(Assert_run, "chain:args"); (Await, "chain:load_global_mcp_servers")];
    ll "cli/tests/mcp_add_remove.rs" "add_streamable_http_with_oauth_options" [(Assert_run, "chain:args"); (Await, "chain:load_global_mcp_servers")];
    ll "cli/tests/mcp_add_remove.rs" "add_persists_issuer_bound_callback_before_starting_oauth" [(Await, "chain:MockServer::start"); (Await, "chain:mount"); (Spawn_task, "tokio::task::spawn_blocking"); (Run_output, "add_cmd"); (Await, "chain:tokio::task::spawn_blocking"); (Await, "chain:load_global_mcp_servers")];
    ll "cli/tests/mcp_add_remove.rs" "add_streamable_http_rejects_removed_flag" [(Assert_run, "chain:args"); (Await, "chain:load_global_mcp_servers")];
    ll "cli/tests/mcp_add_remove.rs" "add_cant_add_command_and_url" [(Assert_run, "chain:args"); (Await, "chain:load_global_mcp_servers")];
    ll "cli/tests/mcp_list.rs" "list_shows_empty_state" [(Run_output, "chain:args")];
    ll "cli/tests/mcp_list.rs" "api_key_auth_exposes_api_curated_plugin_mcp_servers" [(Assert_run, "chain:args"); (Assert_run, "chain:args")];
    ll "cli/tests/mcp_list.rs" "list_discovers_local_oauth_server_through_environment_proxy" [(Await, "chain:configure_http_oauth_server"); (Spawn_task, "std::thread::spawn"); (Instant_now, "Instant::now"); (Instant_now, "Instant::now"); (Sleep, "std::thread::sleep:millis:10"); (Run_output, "command")];
    ll "cli/tests/mcp_list.rs" "list_reports_unknown_auth_status_when_oauth_discovery_is_rate_limited" [(Await, "chain:wiremock::MockServer::start"); (Await, "chain:mount"); (Await, "chain:configure_http_oauth_server"); (Assert_run, "chain:args"); (Await, "chain:verify")];
    ll "cli/tests/mcp_list.rs" "list_with_macos_proxy_resolution_does_not_panic" [(Await, "chain:MockServer::start"); (Await, "chain:mount"); (Await, "chain:configure_http_oauth_server"); (Run_output, "command")];
    ll "cli/tests/mcp_list.rs" "list_and_get_render_expected_output" [(Assert_run, "chain:args"); (Await, "chain:load_global_mcp_servers"); (Run_output, "chain:args"); (Run_output, "chain:args"); (Run_output, "chain:args"); (Assert_run, "chain:args")];
    ll "cli/tests/mcp_list.rs" "get_reports_removal_scope_for_profile_servers" [(Current_dir, "codex_home.path"); (Assert_run, "chain:args"); (Current_dir, "codex_home.path"); (Assert_run, "chain:args")];
    ll "cli/tests/mcp_list.rs" "list_and_get_redact_http_headers_helper" [(Run_output, "chain:args"); (Run_output, "chain:args")];
    ll "cli/tests/mcp_list.rs" "get_disabled_server_shows_single_line" [(Assert_run, "chain:args"); (Await, "chain:load_global_mcp_servers"); (Run_output, "chain:args")];
    ll "cli/tests/mcp_login.rs" "no_browser_exchanges_pasted_callback_and_saves_credentials" [(Await, "chain:Fixture::new"); (Await, "chain:assert_no_browser_exchanges_pasted_callback_and_saves_credentials")];
    ll "cli/tests/mcp_login.rs" "no_browser_prefers_challenge_scopes_for_preregistered_client" [(Await, "chain:Fixture::with_scopes"); (Await, "chain:mount_resource_metadata"); (Await, "chain:mount"); (Await, "chain:assert_no_browser_exchanges_pasted_callback_and_saves_credentials")];
    ll "cli/tests/mcp_login.rs" "no_browser_exchanges_pasted_callback_with_client_secret" [(Await, "chain:Fixture::new"); (Await, "chain:assert_no_browser_exchanges_pasted_callback_and_saves_credentials")];
    ll "cli/tests/mcp_login.rs" "add_persists_client_secret_for_subsequent_login_without_disclosure" [(Await, "chain:Fixture::new"); (Await, "chain:mount"); (Timeout_future, "timeout:const:TEST_TIMEOUT"); (Command_new, "Command:cargo_bin"); (Cargo_bin, "qualified:codex"); (Kill_on_drop, "true"); (Current_dir, "fixture.home.path"); (Run_output, "chain:args"); (Await, "chain:timeout"); (Await, "chain:load_global_mcp_servers"); (Await, "chain:reset"); (Await, "chain:mount_oauth"); (Await, "chain:mount_resource_metadata"); (Await, "chain:assert_no_browser_exchanges_pasted_callback_and_saves_credentials")];
    ll "cli/tests/mcp_login.rs" "no_browser_rejects_invalid_callbacks_without_exchanging_tokens" [(Await, "chain:Fixture::new"); (Await, "chain:start"); (Drop_value, "login.child.stdin.take"); (Stdio_take, "stdin"); (Await, "chain:write_all"); (Await, "chain:finish"); (Await, "chain:received_requests")];
    ll "cli/tests/mcp_login.rs" "no_browser_accepts_http_callback_while_terminal_input_remains_open" [(Await, "chain:Fixture::new"); (Await, "chain:start"); (Stdio_take, "stdin"); (Await, "chain:TcpStream::connect"); (Await, "chain:write_all"); (Await, "chain:finish"); (Drop_value, "stdin")];
    ll "cli/tests/mcp_login.rs" "no_browser_retries_rejected_discovered_scopes_with_pasteback" [(Await, "chain:Fixture::with_scopes"); (Await, "chain:mount_resource_metadata"); (Await, "chain:start"); (Await, "chain:write_all"); (Await, "chain:read_authorization_url"); (Await, "chain:write_all"); (Await, "chain:finish"); (Await, "chain:received_requests")];
    ll "cli/tests/mcp_login.rs" "no_browser_sigint_cancels_token_exchange_after_pasted_or_http_callback" [(Await, "chain:Fixture::new"); (Await, "chain:mount"); (Await, "chain:start"); (Stdio_take, "stdin"); (Await, "chain:TcpStream::connect"); (Await, "chain:write_all"); (Await, "chain:write_all"); (Timeout_future, "timeout:const:TEST_TIMEOUT"); (Await, "chain:timeout"); (Timeout_future, "timeout:secs:5"); (Await, "chain:timeout"); (Drop_value, "tuple")];
    ll "cli/tests/migrate_nfs_db.rs" "migration_requires_consent_and_preserves_shared_database_mode" [(Command_new, "assert_cmd::Command:cargo_bin"); (Cargo_bin, "qualified:codex"); (Assert_run, "chain:write_stdin"); (Await, "chain:open_read_write_pool"); (Await, "chain:execute"); (Close_value, "close:pool"); (Await, "chain:close"); (Command_new, "assert_cmd::Command:cargo_bin"); (Cargo_bin, "qualified:codex"); (Assert_run, "chain:write_stdin"); (Command_new, "assert_cmd::Command:cargo_bin"); (Cargo_bin, "qualified:codex"); (Assert_run, "chain:write_stdin"); (Command_new, "assert_cmd::Command:cargo_bin"); (Cargo_bin, "qualified:codex"); (Assert_run, "chain:write_stdin"); (Command_new, "assert_cmd::Command:cargo_bin"); (Cargo_bin, "qualified:codex"); (Assert_run, "chain:write_stdin"); (Await, "chain:open_read_only_pool"); (Await, "chain:fetch_one"); (Await, "chain:fetch_all"); (Close_value, "close:pool"); (Await, "chain:close")];
    ll "cli/tests/plugin_cli.rs" "marketplace_list_shows_configured_marketplace_names" [(Assert_run, "chain:args")];
    ll "cli/tests/plugin_cli.rs" "marketplace_list_json_prints_configured_marketplaces" [(Assert_run, "chain:args")];
    ll "cli/tests/plugin_cli.rs" "marketplace_list_json_includes_configured_git_marketplace_source" [(Assert_run, "chain:args")];
    ll "cli/tests/plugin_cli.rs" "marketplace_list_json_keys_configured_source_by_root" [(Assert_run, "chain:args")];
    ll "cli/tests/plugin_cli.rs" "marketplace_list_includes_home_marketplace_when_present" [(Assert_run, "chain:args")];
    ll "cli/tests/plugin_cli.rs" "marketplace_list_includes_root_when_plugins_are_filtered_out" [(Assert_run, "chain:args")];
    ll "cli/tests/plugin_cli.rs" "marketplace_list_fails_when_configured_marketplace_snapshot_is_missing" [(Assert_run, "chain:args")];
    ll "cli/tests/plugin_cli.rs" "marketplace_list_fails_when_configured_marketplace_name_is_invalid" [(Assert_run, "chain:args")];
    ll "cli/tests/plugin_cli.rs" "marketplace_list_fails_when_configured_local_marketplace_source_is_missing" [(Assert_run, "chain:args")];
    ll "cli/tests/plugin_cli.rs" "marketplace_list_fails_when_home_marketplace_is_malformed" [(Assert_run, "chain:args")];
    ll "cli/tests/plugin_cli.rs" "marketplace_list_fails_when_configured_marketplace_snapshot_is_malformed" [(Assert_run, "chain:args")];
    ll "cli/tests/plugin_cli.rs" "plugin_list_prints_plugins_in_a_table" [(Assert_run, "chain:args")];
    ll "cli/tests/plugin_cli.rs" "plugin_list_succeeds_when_stdout_closes_early" [(Await, "chain:assert_plugin_list_succeeds_when_stdout_closes_early")];
    ll "cli/tests/plugin_cli.rs" "plugin_list_json_succeeds_when_stdout_closes_early" [(Await, "chain:assert_plugin_list_succeeds_when_stdout_closes_early")];
    ll "cli/tests/plugin_cli.rs" "plugin_list_json_prints_available_plugins_when_requested" [(Assert_run, "chain:args")];
    ll "cli/tests/plugin_cli.rs" "plugin_list_json_includes_configured_git_marketplace_source" [(Assert_run, "chain:args")];
    ll "cli/tests/plugin_cli.rs" "plugin_list_json_prints_installed_plugins" [(Assert_run, "chain:args"); (Assert_run, "chain:args")];
    ll "cli/tests/plugin_cli.rs" "plugin_list_available_requires_json" [(Assert_run, "chain:args")];
    ll "cli/tests/plugin_cli.rs" "plugin_list_shows_installed_version_when_plugin_is_installed" [(Assert_run, "chain:args"); (Assert_run, "chain:args")];
    ll "cli/tests/plugin_cli.rs" "plugin_list_excludes_unconfigured_repo_local_marketplaces" [(Assert_run, "chain:args")];
    ll "cli/tests/plugin_cli.rs" "plugin_list_fails_when_configured_marketplace_snapshot_is_missing" [(Assert_run, "chain:args")];
    ll "cli/tests/plugin_cli.rs" "plugin_list_ignores_implicit_system_marketplace_roots_without_manifests" [(Assert_run, "chain:args")];
    ll "cli/tests/plugin_cli.rs" "plugin_list_fails_for_custom_marketplace_under_system_root" [(Assert_run, "chain:args")];
    ll "cli/tests/plugin_cli.rs" "plugin_list_hides_version_for_cached_but_unconfigured_plugin" [(Assert_run, "chain:args"); (Assert_run, "chain:args")];
    ll "cli/tests/plugin_cli.rs" "plugin_add_and_remove_updates_installed_plugin_config" [(Assert_run, "chain:args"); (Assert_run, "chain:args")];
    ll "cli/tests/plugin_cli.rs" "plugin_add_json_prints_install_outcome" [(Assert_run, "chain:args")];
    ll "cli/tests/plugin_cli.rs" "plugin_remove_json_prints_remove_outcome" [(Assert_run, "chain:args"); (Assert_run, "chain:args")];
    ll "cli/tests/plugin_cli.rs" "plugin_add_rejects_unconfigured_repo_local_marketplaces" [(Assert_run, "chain:args")];
    ll "cli/tests/plugin_cli.rs" "plugin_add_fails_when_configured_marketplace_snapshot_is_malformed" [(Assert_run, "chain:args")];
    ll "cli/tests/plugin_cli.rs" "plugin_add_reinstalls_from_configured_marketplace_snapshot" [(Assert_run, "chain:args"); (Assert_run, "chain:args")];
    ll "cli/tests/plugin_cli.rs" "plugin_remove_works_after_marketplace_is_removed" [(Assert_run, "chain:args"); (Assert_run, "chain:args"); (Assert_run, "chain:args")];
    ll "cli/tests/plugin_cli.rs" "plugin_add_rejects_cached_plugins_without_authorizing_marketplace_snapshot" [(Assert_run, "chain:args"); (Assert_run, "chain:args"); (Assert_run, "chain:args")];
    ll "cli/tests/plugin_cli.rs" "remote_plugin_list_json_reads_only_the_installed_inventory" [(Await, "chain:RemoteMarketplaceFixture::new"); (Await, "chain:reset"); (Await, "chain:mount"); (Await, "chain:mount"); (Await, "chain:success"); (Await, "chain:success")];
    ll "cli/tests/plugin_cli.rs" "remote_plugin_list_json_falls_back_to_catalog_for_missing_version" [(Await, "chain:RemoteMarketplaceFixture::new"); (Await, "chain:mount"); (Await, "chain:success")];
    ll "cli/tests/plugin_cli.rs" "remote_plugin_listing_replaces_local_curated_catalog" [(Await, "chain:RemoteMarketplaceFixture::new"); (Await, "chain:success"); (Await, "chain:mount"); (Await, "chain:success"); (Await, "chain:success"); (Await, "chain:success"); (Await, "chain:success"); (Await, "chain:reset"); (Await, "chain:success"); (Await, "chain:received_requests")];
    ll "cli/tests/plugin_cli.rs" "remote_plugin_listing_preserves_local_curated_only_when_fetch_fails" [(Await, "chain:RemoteMarketplaceFixture::new"); (Await, "chain:reset"); (Await, "chain:mount_as_scoped"); (Await, "chain:mount"); (Await, "chain:success"); (Await, "chain:success"); (Await, "chain:success")];
    ll "cli/tests/plugin_cli.rs" "remote_plugin_add_list_and_remove" [(Await, "chain:RemoteMarketplaceFixture::new"); (Await, "chain:mount"); (Await, "chain:mount"); (Await, "chain:mount"); (Await, "chain:mount"); (Await, "chain:mount"); (Await, "chain:success"); (Await, "chain:success"); (Await, "chain:success"); (Await, "chain:received_requests"); (Await, "chain:success"); (Await, "chain:mount_as_scoped"); (Await, "chain:success"); (Await, "chain:success")];
    ll "cli/tests/plugin_cli.rs" "remote_plugin_add_refreshes_cached_catalog_on_name_miss" [(Await, "chain:RemoteMarketplaceFixture::new"); (Await, "chain:reset"); (Await, "chain:mount"); (Await, "chain:mount"); (Await, "chain:mount"); (Await, "chain:mount"); (Await, "chain:mount"); (Await, "chain:success"); (Await, "chain:success"); (Await, "chain:received_requests")];
    ll "cli/tests/plugin_cli.rs" "remote_plugin_add_limits_catalog_refresh_without_mutation" [(Await, "chain:RemoteMarketplaceFixture::new"); (Await, "chain:reset"); (Await, "chain:mount"); (Await, "chain:mount"); (Await, "chain:success"); (Await, "chain:run"); (Await, "chain:received_requests")];
    ll "cli/tests/plugin_cli.rs" "remote_plugin_install_checks_policy_and_bundle_before_mutation" [(Await, "chain:RemoteMarketplaceFixture::new"); (Await, "chain:mount"); (Await, "chain:mount_as_scoped"); (Await, "chain:mount_as_scoped"); (Await, "chain:run"); (Await, "chain:received_requests")];
    ll "cli/tests/plugin_cli.rs" "remote_plugin_listing_uses_collection_when_remote_catalog_is_disabled" [(Await, "chain:RemoteMarketplaceFixture::new"); (Await, "chain:mount"); (Await, "chain:success"); (Await, "chain:received_requests"); (Await, "chain:reset"); (Await, "chain:success"); (Await, "chain:success"); (Await, "chain:received_requests"); (Await, "chain:run"); (Await, "chain:success")];
    ll "cli/tests/queue.rs" "queue_submits_message_to_remote_app_server" [(Await, "chain:run_remote_queue_command")];
    ll "cli/tests/queue.rs" "queue_succeeds_when_another_server_owns_the_thread" [(Await, "chain:run_remote_queue_command")];
    ll "cli/tests/queue.rs" "queue_does_not_fallback_from_unsupported_explicit_remote" [(Await, "chain:run_remote_queue_command")];
    ll "cli/tests/queue.rs" "queue_rejects_empty_message" [(Command_new, "std::process::Command:cargo_bin"); (Cargo_bin, "qualified:codex"); (Run_output, "chain:args")];
    ll "cli/tests/queue.rs" "queue_rejects_unsupported_options" [(Command_new, "std::process::Command:cargo_bin"); (Cargo_bin, "qualified:codex"); (Run_output, "chain:args")];
    ll "cli/tests/queue.rs" "exec_keeps_saved_approval_settings_for_local_and_remote" [(Cargo_bin, "qualified:codex"); (Await, "chain:responses::start_mock_server"); (Await, "chain:core_test_support::load_default_config_for_test"); (Await, "chain:app_test_support::write_models_cache_with_models"); (Await, "chain:build_initialized"); (Await, "chain:start_thread"); (Await, "chain:responses::mount_sse_once"); (Await, "chain:start_turn_and_wait_for_completion"); (Await, "chain:seed_thread"); (Await, "chain:seed_thread"); (Drop_value, "seed"); (Await, "chain:responses::mount_sse_sequence"); (Command_new, "Command:&codex"); (Current_dir, "home.path"); (Run_output, "chain:args"); (Await, "chain:output"); (Await, "chain:run"); (Await, "chain:run"); (Await, "chain:run"); (Await, "chain:run"); (Await, "chain:run"); (Await, "chain:run"); (Await, "chain:run"); (Await, "chain:run"); (Await, "chain:run"); (Await, "chain:run"); (Await, "chain:run"); (Await, "chain:build"); (Wait_for_helper, "wait_for_socket"); (Await, "chain:wait_for_socket"); (Await, "chain:run"); (Await, "chain:run"); (Await, "chain:run"); (Await, "chain:run"); (Await, "chain:run"); (Await, "chain:run"); (Drop_value, "remote"); (Await, "chain:build_initialized"); (Await, "chain:send_thread_resume_request"); (Await, "chain:read_response")];
    ll "cli/tests/queue.rs" "remote_session_commands_with_workload_identity_use_server_auth" [(Cargo_bin, "qualified:codex"); (Await, "chain:remote_exec_support::RemoteExecFixture::start"); (Timeout_future, "timeout:secs:30"); (Command_new, "Command:&codex"); (Kill_on_drop, "true"); (Run_output, "chain:args"); (Await, "chain:timeout"); (Timeout_future, "timeout:secs:30"); (Await, "chain:next_event"); (Await, "chain:timeout"); (Await, "chain:request_typed"); (Await, "chain:received_requests"); (Run_output, "chain:args"); (Await, "chain:output"); (Await, "chain:request_typed"); (Await, "chain:request_typed"); (Command_new, "Command:&codex"); (Current_dir, "caller_home.path"); (Kill_on_drop, "true"); (Timeout_future, "timeout:secs:30"); (Run_output, "chain:args"); (Await, "chain:timeout"); (Timeout_future, "timeout:secs:30"); (Run_output, "chain:args"); (Await, "chain:timeout"); (Await, "chain:request_typed"); (Run_output, "chain:args"); (Await, "chain:output"); (Timeout_future, "timeout:secs:30"); (Await, "chain:timeout"); (Await, "chain:received_requests"); (Timeout_future, "timeout:secs:30"); (Await, "chain:request_typed"); (Sleep, "tokio::time::sleep:millis:50"); (Await, "chain:tokio::time::sleep"); (Await, "chain:timeout")];
    ll "cli/tests/queue.rs" "remote_exec_rejects_conflicting_endpoints" [(Command_new, "std::process::Command:cargo_bin"); (Cargo_bin, "qualified:codex"); (Run_output, "chain:args")];
    ll "cli/tests/queue.rs" "tui_session_commands_reject_conflicting_remotes_before_token_lookup" [(Command_new, "std::process::Command:cargo_bin"); (Cargo_bin, "qualified:codex"); (Run_output, "chain:args")];
    ll "cli/tests/queue.rs" "remote_session_commands_validate_config" [(Command_new, "std::process::Command:cargo_bin"); (Cargo_bin, "qualified:codex"); (Current_dir, "codex_home.path"); (Run_output, "chain:args")];
    ll "cli/tests/queue.rs" "queue_rejects_local_daemon_that_does_not_support_queueing" [(Spawn_task, "tokio::spawn"); (Await, "chain:accept"); (Drop_value, "probe"); (Await, "chain:accept"); (Await, "chain:respond_to_queue_request"); (Command_new, "tokio::process::Command:cargo_bin"); (Cargo_bin, "qualified:codex"); (Run_output, "chain:args"); (Await, "chain:output"); (Timeout_future, "tokio::time::timeout:secs:5"); (Await, "chain:tokio::time::timeout")];
    ll "cli/tests/queue.rs" "queue_rejects_overrides_that_bypass_local_daemon" [(Await, "chain:assert_queue_rejects_daemon_bypass")];
    ll "cli/tests/queue.rs" "queue_rejects_fallback_when_daemon_refuses_handshake" [(Await, "chain:assert_queue_rejects_daemon_bypass")];
    ll "cli/tests/remote_exec.rs" "remote_exec_forwards_model_and_effort_and_preserves_omitted_settings" [(Cargo_bin, "qualified:codex"); (Await, "chain:RemoteExecFixture::start"); (Await, "chain:request_typed"); (Timeout_future, "timeout:secs:30"); (Await, "chain:next_event"); (Await, "chain:timeout"); (Timeout_future, "timeout:secs:30"); (Run_output, "chain:arg"); (Await, "chain:timeout"); (Await, "chain:request_typed"); (Await, "chain:received_requests"); (Await, "chain:request_typed")];
    ll "cli/tests/remote_exec.rs" "remote_exec_rejects_invalid_or_unrelated_overrides_before_connecting" [(Command_new, "std::process::Command:cargo_bin"); (Cargo_bin, "qualified:codex"); (Run_output, "chain:args")];
    ll "cli/tests/rollout_trace.rs" "enabled_recording_cannot_silently_fail_to_start" [(Cargo_bin, "qualified:codex"); (Await, "chain:create_mock_responses_server_sequence"); (Await, "chain:build_initialized"); (Await, "chain:send_thread_start_request_with_auto_env"); (Await, "chain:read_stream_until_error_message"); (Await, "chain:start_thread"); (Await, "chain:send_thread_start_request_with_auto_env"); (Await, "chain:read_stream_until_error_message"); (Await, "chain:shutdown_gracefully"); (Await, "chain:reduce_with_recording_binary")];
    ll "cli/tests/rollout_trace.rs" "accepted_output_survives_success_and_stream_failure" [(Cargo_bin, "qualified:codex"); (Await, "chain:create_mock_responses_server_sequence"); (Await, "chain:build_initialized"); (Await, "chain:start_thread"); (Await, "chain:request"); (Await, "chain:read_notification"); (Await, "chain:shutdown_gracefully"); (Await, "chain:reduce_with_recording_binary"); (Await, "chain:received_requests")];
    ll "cli/tests/rollout_trace.rs" "accepted_output_survives_interruption_and_shutdown" [(Cargo_bin, "qualified:codex"); (Channel_new, "oneshot::channel"); (Await, "chain:start_streaming_sse_server"); (Await, "chain:build_initialized"); (Await, "chain:start_thread"); (Await, "chain:request"); (Await, "chain:read_notification"); (Await, "chain:request"); (Await, "chain:read_notification"); (Await, "chain:shutdown_gracefully"); (Drop_value, "release_response"); (Close_value, "shutdown:server"); (Await, "chain:shutdown"); (Await, "chain:reduce_with_recording_binary")];
    ll "cli/tests/sandbox_cloud_config.rs" "sandbox_fetches_and_enforces_cloud_managed_permission_profile" [(Await, "chain:run_cloud_sandbox")];
    ll "cli/tests/sandbox_cloud_config.rs" "sandbox_loads_cloud_provider_for_cua_style_invocation" [(Await, "chain:run_cloud_sandbox")];
    ll "cli/tests/sandbox_cloud_config.rs" "credential_masking_keeps_files_unchanged_without_file_opt_in" [(Cargo_bin, "bare:codex"); (Await, "chain:run_cloud_sandbox_command")];
    ll "cli/tests/sandbox_cloud_config.rs" "sandbox_masks_a_credential_file_read_by_path_and_redirected_stdin" [(Cargo_bin, "bare:dynamic:name"); (Cargo_bin, "bare:codex"); (Stdio_config, "stdin:handle:stdin"); (Stdio_config, "stdout:handle:stdout"); (Await, "chain:run_cloud_sandbox_command")];
    ll "cli/tests/sandbox_cloud_config.rs" "conflicting_file_rules_do_not_append_a_diagnostic_to_the_credential" [(Command_new, "Command:cargo_bin"); (Cargo_bin, "bare:codex"); (Current_dir, "home.path"); (Run_output, "cli"); (Stdio_config, "stderr:handle:stderr"); (Run_output, "chain:stderr")];
    ll "cli/tests/sandbox_network_proxy.rs" "sandbox_with_network_proxy_blocks_direct_loopback_access" [(Command_new, "std::process::Command:cargo_bin"); (Cargo_bin, "qualified:codex"); (Run_output, "chain:args")];
    ll "cli/tests/sandbox_network_proxy.rs" "sandbox_with_network_proxy_allows_explicit_loopback_access" [(Await, "chain:start"); (Await, "chain:mount"); (Command_new, "tokio::process::Command:cargo_bin"); (Cargo_bin, "qualified:codex"); (Run_output, "chain:args"); (Await, "chain:output"); (Await, "chain:received_requests")];
    ll "cli/tests/sandbox_tty.rs" "sandbox_blocks_terminal_input_injection" [(Command_new, "Command:/usr/bin/sandbox-exec"); (Run_output, "chain:args"); (Await, "chain:run_probe"); (Cargo_bin, "qualified:codex"); (Await, "chain:run_probe")];
    ll "cli/tests/sandbox_uninstall.rs" "uninstall_help_and_invalid_arguments_preserve_user_data" [(Command_new, "assert_cmd::Command:cargo_bin"); (Cargo_bin, "qualified:codex"); (Assert_run, "chain:args"); (Command_new, "assert_cmd::Command:cargo_bin"); (Cargo_bin, "qualified:codex"); (Assert_run, "chain:args")];
    ll "cli/tests/shared_sandbox_launcher.rs" "terminal_resume_credentials_stay_out_of_sandbox_children" [(Command_new, "assert_cmd::Command:cargo_bin"); (Cargo_bin, "qualified:codex"); (Assert_run, "chain:args")];
    ll "cli/tests/shared_sandbox_launcher.rs" "launcher_accepts_socket_backed_controller_stdio" [(Await, "chain:next_event"); (Await, "chain:write_all"); (Timeout_future, "timeout:secs:10"); (Await, "chain:timeout"); (Await, "chain:stop_launcher")];
    ll "cli/tests/shared_sandbox_launcher.rs" "helper_cwd_symlinks_do_not_skip_project_config" [(Command_new, "std::process::Command:git"); (Current_dir, "&project"); (Await, "chain:start_launcher"); (Await, "chain:write_all"); (Timeout_future, "timeout:secs:45"); (Await, "chain:timeout"); (Await, "chain:stop_launcher")];
    ll "cli/tests/shared_sandbox_launcher.rs" "helpers_cannot_write_to_each_others_roots" [(Await, "chain:start_launcher"); (Await, "chain:write_all"); (Await, "chain:flush"); (Await, "chain:next_event"); (Await, "chain:stop_launcher")];
    ll "cli/tests/shared_sandbox_launcher.rs" "stdin_backpressure_preserves_input" [(Await, "chain:start_launcher"); (Await, "chain:write_all"); (Await, "chain:next_event"); (Await, "chain:write_all"); (Await, "chain:next_event"); (Await, "chain:write_all"); (Await, "chain:next_event"); (Await, "chain:next_event"); (Await, "chain:write_all"); (Await, "chain:next_event"); (Await, "chain:next_event"); (Await, "chain:write_all"); (Await, "chain:next_event"); (Await, "chain:write_all"); (Await, "chain:next_event"); (Await, "chain:stop_launcher")];
    ll "cli/tests/shared_sandbox_launcher.rs" "exited_ids_can_be_reused_immediately" [(Await, "chain:start_launcher"); (Await, "chain:write_all"); (Await, "chain:flush"); (Await, "chain:next_event"); (Await, "chain:stop_launcher")];
    ll "cli/tests/shared_sandbox_launcher.rs" "exited_helper_preserves_output_without_waiting_for_its_descendant" [(Await, "chain:start_launcher"); (Await, "chain:write_all"); (Await, "chain:next_event"); (Sleep, "tokio::time::sleep:millis:300"); (Await, "chain:tokio::time::sleep"); (Await, "chain:write_all"); (Timeout_future, "timeout:secs:10"); (Sleep, "tokio::time::sleep:millis:10"); (Await, "chain:tokio::time::sleep"); (Await, "chain:timeout"); (Sleep, "tokio::time::sleep:millis:250"); (Await, "chain:tokio::time::sleep"); (Timeout_future, "timeout:secs:10"); (Await, "chain:next_event"); (Await, "chain:write_all"); (Await, "chain:timeout"); (Await, "chain:stop_launcher")];
    ll "cli/tests/shared_sandbox_launcher.rs" "invalid_request_exits_while_controller_stdin_is_open" [(Await, "chain:start_launcher"); (Await, "chain:write_all"); (Await, "chain:flush"); (Timeout_future, "timeout:secs:10"); (Wait_process, "child"); (Await, "chain:timeout"); (Drop_value, "input")];
    ll "cli/tests/shared_sandbox_launcher.rs" "controller_eof_stops_a_launcher_with_blocked_output" [(Await, "chain:start_launcher"); (Await, "chain:write_all"); (Await, "chain:flush"); (Await, "chain:next_event"); (Sleep, "tokio::time::sleep:millis:300"); (Await, "chain:tokio::time::sleep"); (Await, "chain:write_all"); (Await, "chain:flush"); (Timeout_future, "timeout:secs:10"); (Sleep, "tokio::time::sleep:millis:10"); (Await, "chain:tokio::time::sleep"); (Await, "chain:timeout"); (Await, "chain:write_all"); (Await, "chain:write_all"); (Timeout_future, "timeout:secs:10"); (Await, "chain:next_line"); (Await, "chain:write_all"); (Await, "chain:timeout"); (Sleep, "tokio::time::sleep:millis:300"); (Await, "chain:tokio::time::sleep"); (Await, "chain:write_all"); (Await, "chain:write_all"); (Await, "chain:stop_launcher"); (Drop_value, "output")];
    ll "cli/tests/statsig_startup.rs" "harness_startup_requests_statsig_evaluations" [(Cargo_bin, "bare:codex"); (Await, "chain:MockServer::start"); (Await, "chain:mount_workspace_routing"); (Await, "chain:mount"); (Await, "chain:mount_as_scoped"); (Await, "chain:mount_as_scoped"); (Await, "chain:mount_as_scoped"); (Await, "chain:spawn_pipe_process"); (Timeout_future, "tokio::time::timeout:secs:30"); (Sleep, "tokio::time::sleep:millis:10"); (Await, "chain:tokio::time::sleep"); (Await, "chain:tokio::time::timeout"); (Await, "chain:spawn_pty_process"); (Await, "chain:spawn_pipe_process"); (Select_macro, "tokio::select!"); (Channel_recv, "recv:stdout_rx"); (Channel_recv, "recv:stderr_rx"); (Timeout_future, "tokio::time::timeout:secs:15"); (Await, "chain:tokio::time::timeout"); (Timeout_future, "tokio::time::timeout:secs:15"); (Await, "chain:tokio::time::timeout"); (Drop_value, "child.session"); (Await, "exit_rx"); (Signal_send, "method:codex_utils_pty::ProcessSignal::Interrupt"); (Timeout_future, "tokio::time::timeout:secs:15"); (Await, "chain:tokio::time::timeout"); (Await, "chain:with_harness_proxy")];
    ll "cli/tests/update.rs" "update_does_not_start_interactive_prompt" [(Assert_run, "chain:arg")];
    ll "cli/tests/worktree.rs" "terminal_queries_reply_once_across_every_split" [];
    ll "cli/tests/worktree.rs" "interactive_worktree_start_and_fork_bind_owner_before_turn" [(Await, "chain:worktree_start_and_fork")];
    ll "cli/tests/worktree.rs" "daemon_worktree_start_and_fork_bind_owner_before_turn" [(Await, "chain:worktree_start_and_fork")];
    ll "exec/tests/event_processor_with_json_output.rs" "json_reports_tool_attempts_without_thread_items" [(Await, "chain:responses::start_mock_server"); (Await, "chain:responses::mount_sse_sequence"); (Assert_run, "chain:args")];
    ll "exec/tests/event_processor_with_json_output.rs" "map_todo_items_preserves_text_and_completion_state" [];
    ll "exec/tests/event_processor_with_json_output.rs" "session_configured_produces_thread_started_event" [];
    ll "exec/tests/event_processor_with_json_output.rs" "turn_started_emits_turn_started_event" [];
    ll "exec/tests/event_processor_with_json_output.rs" "command_execution_started_and_completed_translate_to_thread_events" [];
    ll "exec/tests/event_processor_with_json_output.rs" "empty_reasoning_items_are_ignored" [];
    ll "exec/tests/event_processor_with_json_output.rs" "unsupported_items_do_not_consume_synthetic_ids" [];
    ll "exec/tests/event_processor_with_json_output.rs" "reasoning_items_emit_summary_not_raw_content" [];
    ll "exec/tests/event_processor_with_json_output.rs" "web_search_completion_preserves_query_and_action" [];
    ll "exec/tests/event_processor_with_json_output.rs" "web_search_page_actions_and_results_survive_json_output" [];
    ll "exec/tests/event_processor_with_json_output.rs" "web_search_start_and_completion_reuse_item_id" [];
    ll "exec/tests/event_processor_with_json_output.rs" "mcp_tool_call_begin_and_end_emit_item_events" [];
    ll "exec/tests/event_processor_with_json_output.rs" "mcp_tool_call_failure_sets_failed_status" [];
    ll "exec/tests/event_processor_with_json_output.rs" "mcp_tool_call_defaults_arguments_and_preserves_structured_content" [];
    ll "exec/tests/event_processor_with_json_output.rs" "collab_spawn_begin_and_end_emit_item_events" [];
    ll "exec/tests/event_processor_with_json_output.rs" "file_change_completion_maps_change_kinds" [];
    ll "exec/tests/event_processor_with_json_output.rs" "file_change_declined_maps_to_failed_status" [];
    ll "exec/tests/event_processor_with_json_output.rs" "agent_message_item_preserves_phase_and_updates_final_message" [];
    ll "exec/tests/event_processor_with_json_output.rs" "agent_message_item_started_is_ignored" [];
    ll "exec/tests/event_processor_with_json_output.rs" "reasoning_item_completed_uses_synthetic_id" [];
    ll "exec/tests/event_processor_with_json_output.rs" "warning_event_produces_error_item" [];
    ll "exec/tests/event_processor_with_json_output.rs" "plan_update_emits_started_then_updated_then_completed" [];
    ll "exec/tests/event_processor_with_json_output.rs" "plan_update_after_completion_starts_new_todo_list_with_new_id" [];
    ll "exec/tests/event_processor_with_json_output.rs" "token_usage_update_is_emitted_on_turn_completion" [];
    ll "exec/tests/event_processor_with_json_output.rs" "turn_completion_recovers_final_message_from_turn_items" [];
    ll "exec/tests/event_processor_with_json_output.rs" "turn_completion_reconciles_started_items_from_turn_items" [];
    ll "exec/tests/event_processor_with_json_output.rs" "turn_completion_overwrites_stale_final_message_from_turn_items" [];
    ll "exec/tests/event_processor_with_json_output.rs" "turn_completion_preserves_streamed_final_message_without_repeating_it" [];
    ll "exec/tests/event_processor_with_json_output.rs" "failed_turn_clears_stale_final_message" [];
    ll "exec/tests/event_processor_with_json_output.rs" "turn_completion_falls_back_to_final_plan_text" [];
    ll "exec/tests/event_processor_with_json_output.rs" "turn_failure_prefers_structured_error_message" [];
    ll "exec/tests/event_processor_with_json_output.rs" "model_reroute_surfaces_as_error_item" [];
    ll "exec/tests/suite/add_dir.rs" "accepts_add_dir_flag" [(Await, "chain:responses::start_mock_server"); (Await, "chain:responses::mount_sse_once"); (Assert_run, "chain:arg")];
    ll "exec/tests/suite/add_dir.rs" "accepts_multiple_add_dir_flags" [(Await, "chain:responses::start_mock_server"); (Await, "chain:responses::mount_sse_once"); (Assert_run, "chain:arg")];
    ll "exec/tests/suite/agents_md.rs" "exec_includes_workspace_agents_md_in_request" [(Await, "chain:responses::start_sse_server"); (Await, "chain:responses::mount_sse_once"); (Assert_run, "chain:arg")];
    ll "exec/tests/suite/agents_md.rs" "exec_prefers_workspace_agents_override_md" [(Await, "chain:responses::start_sse_server"); (Await, "chain:responses::mount_sse_once"); (Assert_run, "chain:arg")];
    ll "exec/tests/suite/apply_patch.rs" "test_standalone_exec_cli_can_use_apply_patch" [(Command_new, "Command:cargo_bin"); (Cargo_bin, "qualified:codex-exec"); (Current_dir, "tmp.path"); (Assert_run, "chain:current_dir")];
    ll "exec/tests/suite/apply_patch.rs" "test_apply_patch_tool" [(Await, "chain:start_mock_server"); (Await, "chain:mount_sse_sequence"); (Assert_run, "chain:arg")];
    ll "exec/tests/suite/apply_patch.rs" "human_output_prints_unchanged_turn_diff_once" [(Command_new, "Command:git"); (Current_dir, "run_dir"); (Assert_run, "chain:current_dir"); (Command_new, "Command:git"); (Current_dir, "run_dir"); (Assert_run, "chain:current_dir"); (Command_new, "Command:git"); (Current_dir, "run_dir"); (Assert_run, "chain:current_dir"); (Await, "chain:start_mock_server"); (Await, "chain:mount_sse_sequence"); (Assert_run, "chain:args")];
    ll "exec/tests/suite/apply_patch.rs" "nested_apply_patch_alias_works_with_restricted_reads" [(Await, "chain:super::sandbox::linux_sandbox_test_env"); (Cargo_bin, "qualified:codex-exec"); (Await, "chain:start_mock_server"); (Await, "chain:mount_sse_sequence"); (Assert_run, "chain:arg")];
    ll "exec/tests/suite/apply_patch.rs" "test_apply_patch_freeform_tool" [(Await, "chain:start_mock_server"); (Await, "chain:mount_sse_sequence"); (Assert_run, "chain:arg")];
    ll "exec/tests/suite/apply_patch.rs" "shutdown_flushes_completed_turn_and_file_diff" [(Command_new, "std::process::Command:git"); (Current_dir, "run_dir"); (Command_new, "std::process::Command:git"); (Current_dir, "run_dir"); (Await, "chain:start_mock_server"); (Sleep, "std::thread::sleep:millis:750"); (Await, "chain:mount"); (Await, "chain:mount_sse_sequence"); (Assert_run, "chain:arg"); (Await, "chain:received_requests")];
    ll "exec/tests/suite/approval_policy.rs" "exec_resume_last_without_a_thread_uses_fresh_exec_policy" [(Await, "chain:run_exec_with_config")];
    ll "exec/tests/suite/approval_policy.rs" "exec_warns_about_human_approval_for_granular_policy" [(Await, "chain:run_exec_with_config")];
    ll "exec/tests/suite/approval_policy.rs" "exec_preserves_on_request_for_auto_review_config" [(Await, "chain:run_exec_with_auto_review_config")];
    ll "exec/tests/suite/approval_policy.rs" "exec_approve_for_me_flag_sets_approval_mode_and_sandbox" [(Await, "chain:run_exec_with_config")];
    ll "exec/tests/suite/approval_policy.rs" "exec_bypass_preserves_never_for_auto_review_config" [(Await, "chain:run_exec_with_auto_review_config")];
    ll "exec/tests/suite/approval_policy.rs" "exec_review_keeps_parent_approval_policy_and_disables_delegate_approvals" [(Await, "chain:run_exec_with_config")];
    ll "exec/tests/suite/auth_env.rs" "exec_requires_a_login_for_inference_but_not_for_a_promptless_fork" [(Assert_run, "chain:args")];
    ll "exec/tests/suite/auth_env.rs" "exec_uses_codex_api_key_env_var" [(Await, "chain:start_sse_server"); (Await, "chain:mount_sse_once_match"); (Assert_run, "chain:arg")];
    ll "exec/tests/suite/auth_env.rs" "exec_api_key_cannot_discard_stored_workspace_network_policy" [(Await, "chain:start_mock_server"); (Await, "chain:start_sse_server"); (Await, "chain:mount"); (Await, "chain:mount_sse_once"); (Assert_run, "chain:arg"); (Await, "chain:verify")];
    ll "exec/tests/suite/auth_env.rs" "exec_bootstrap_rejects_redirected_oauth_and_cloud_policy" [(Await, "chain:start_mock_server"); (Await, "chain:start_mock_server"); (Await, "chain:start_sse_server"); (Await, "chain:mount"); (Await, "chain:mount"); (Await, "chain:mount"); (Await, "chain:mount"); (Await, "chain:mount"); (Await, "chain:mount_sse_once_match"); (Run_output, "chain:arg"); (Await, "chain:verify"); (Await, "chain:received_requests")];
    ll "exec/tests/suite/completion_backfill_tests.rs" "ignores_unrelated_turn_completion_before_backfilling_primary_turn" [(Await, "chain:responses::start_mock_server"); (Await, "chain:responses::mount_sse_once_match"); (Await, "chain:responses::mount_sse_once_match"); (Await, "chain:responses::mount_sse_once_match"); (Await, "chain:responses::mount_sse_once_match"); (Run_output, "chain:arg")];
    ll "exec/tests/suite/completion_backfill_tests.rs" "failed_review_target_ends_turn_with_git_error" [(Timeout_config, "chain:args:secs:30"); (Assert_run, "chain:timeout")];
    ll "exec/tests/suite/completion_backfill_tests.rs" "failed_fork_recovers_only_its_own_turn" [(Await, "chain:responses::start_mock_server"); (Await, "chain:responses::mount_sse_once"); (Assert_run, "chain:arg"); (Await, "chain:responses::mount_response_once"); (Assert_run, "chain:args")];
    ll "exec/tests/suite/completion_backfill_tests.rs" "follows_active_goal_until_final_answer" [(Await, "chain:responses::start_mock_server"); (Await, "chain:responses::mount_sse_sequence"); (Timeout_config, "chain:cmd_with_server:secs:60"); (Assert_run, "chain:arg")];
    ll "exec/tests/suite/cyber_access_program_tests.rs" "cyber_access_program_is_selected_per_turn" [(Await, "chain:responses::start_mock_server"); (Await, "chain:responses::mount_sse_sequence"); (Assert_run, "chain:args"); (Assert_run, "chain:arg")];
    ll "exec/tests/suite/cyber_access_program_tests.rs" "cyber_access_program_requires_a_supported_turn" [(Assert_run, "chain:args")];
    ll "exec/tests/suite/daybreak.rs" "exec_resolves_daybreak_for_api_keys_and_allows_an_off_override" [(Await, "chain:configured_daybreak_exec"); (Await, "chain:responses::mount_sse_once"); (Assert_run, "chain:arg"); (Await, "chain:responses::mount_sse_once"); (Assert_run, "chain:args")];
    ll "exec/tests/suite/daybreak.rs" "exec_rejects_daybreak_for_non_openai_provider" [(Await, "chain:responses::start_mock_server"); (Await, "chain:responses::mount_sse_once"); (Assert_run, "chain:args")];
    ll "exec/tests/suite/daybreak.rs" "exec_custom_provider_daybreak_uses_capability" [(Await, "chain:configured_daybreak_exec"); (Await, "chain:responses::received_responses_requests"); (Await, "chain:responses::mount_sse_once"); (Assert_run, "chain:args"); (Await, "chain:responses::received_responses_requests")];
    ll "exec/tests/suite/daybreak.rs" "exec_command_auth_selects_daybreak_without_openai_sign_in" [(Await, "chain:configured_daybreak_exec"); (Await, "chain:responses::mount_sse_once"); (Run_output, "chain:args"); (Await, "chain:responses::mount_sse_once"); (Current_dir, "caller.path"); (Assert_run, "chain:args")];
    ll "exec/tests/suite/daybreak.rs" "exec_resumes_and_forks_the_saved_daybreak_choice" [(Await, "chain:configured_daybreak_exec"); (Await, "chain:responses::mount_sse_once"); (Run_output, "chain:args"); (Await, "chain:responses::mount_sse_once"); (Assert_run, "chain:args")];
    ll "exec/tests/suite/daybreak.rs" "exec_explicit_cyber_program_overrides_daybreak_for_one_turn" [(Await, "chain:configured_daybreak_exec"); (Await, "chain:responses::mount_sse_once"); (Run_output, "chain:args"); (Await, "chain:responses::mount_sse_once"); (Assert_run, "chain:args")];
    ll "exec/tests/suite/daybreak.rs" "exec_resume_override_does_not_change_a_standard_thread" [(Await, "chain:configured_daybreak_exec"); (Await, "chain:responses::mount_sse_once"); (Run_output, "chain:args"); (Await, "chain:responses::mount_sse_once"); (Assert_run, "chain:args")];
    ll "exec/tests/suite/ephemeral.rs" "persists_rollout_file_by_default" [(Await, "chain:MockServer::start"); (Await, "chain:responses::mount_sse_once"); (Assert_run, "chain:arg")];
    ll "exec/tests/suite/ephemeral.rs" "does_not_persist_rollout_file_in_ephemeral_mode" [(Await, "chain:MockServer::start"); (Await, "chain:responses::mount_sse_once"); (Assert_run, "chain:arg")];
    ll "exec/tests/suite/hooks.rs" "exec_hook_trust_bypass_runs_session_start_and_end_hooks" [(Await, "chain:responses::start_mock_server"); (Await, "chain:responses::mount_sse_once"); (Assert_run, "chain:arg")];
    ll "exec/tests/suite/mcp_required_exit.rs" "optional_http_mcp_failure_is_reported_once_without_endpoint_credentials" [(Drop_value, "listener"); (Await, "chain:responses::start_mock_server"); (Await, "chain:mount"); (Await, "chain:mount"); (Await, "chain:mount"); (Await, "chain:responses::start_mock_server"); (Await, "chain:responses::mount_sse_once"); (Assert_run, "chain:args")];
    ll "exec/tests/suite/mcp_required_exit.rs" "failed_discovery_reports_the_initialize_status_once" [(Await, "chain:responses::start_mock_server"); (Await, "chain:mount"); (Await, "chain:mount"); (Await, "chain:responses::start_mock_server"); (Await, "chain:responses::mount_sse_once"); (Assert_run, "chain:args"); (Await, "chain:received_requests")];
    ll "exec/tests/suite/mcp_required_exit.rs" "optional_http_mcp_pending_at_grace_is_reported" [(Drop_value, "listener"); (Await, "chain:responses::start_mock_server"); (Await, "chain:responses::mount_sse_once"); (Assert_run, "chain:args")];
    ll "exec/tests/suite/mcp_required_exit.rs" "explicit_rust_log_preserves_http_mcp_worker_diagnostics" [(Drop_value, "listener"); (Await, "chain:responses::start_mock_server"); (Await, "chain:responses::mount_sse_once"); (Assert_run, "chain:args")];
    ll "exec/tests/suite/mcp_required_exit.rs" "exits_non_zero_when_required_mcp_server_fails_to_initialize" [(Await, "chain:responses::start_mock_server"); (Await, "chain:responses::mount_sse_once"); (Assert_run, "chain:arg")];
    ll "exec/tests/suite/memories.rs" "memory_preference_overrides_the_profile_for_one_prompt" [(Await, "chain:responses::start_sse_server"); (Await, "chain:responses::mount_response_handler"); (Assert_run, "chain:arg")];
    ll "exec/tests/suite/originator.rs" "send_codex_exec_originator" [(Await, "chain:responses::start_mock_server"); (Await, "chain:responses::mount_sse_once_match"); (Assert_run, "chain:arg")];
    ll "exec/tests/suite/originator.rs" "supports_originator_override" [(Await, "chain:responses::start_mock_server"); (Await, "chain:responses::mount_sse_once_match"); (Assert_run, "chain:arg")];
    ll "exec/tests/suite/output_last_message.rs" "human_output_to_redirected_stdout_prints_one_answer" [(Await, "chain:responses::start_mock_server"); (Await, "chain:responses::mount_sse_once"); (Command_new, "std::process::Command:command"); (Current_dir, "test.cwd_path"); (Stdio_config, "stdout:file"); (Run_output, "chain:stdout")];
    ll "exec/tests/suite/output_last_message.rs" "sandbox_link_cannot_redirect_this_or_the_next_invocation" [(Await, "chain:super::sandbox::linux_sandbox_test_env"); (Await, "chain:responses::start_mock_server"); (Await, "chain:responses::mount_function_call_agent_response"); (Assert_run, "chain:arg"); (Assert_run, "chain:arg")];
    ll "exec/tests/suite/output_last_message.rs" "sigterm_interrupts_a_blocked_last_message_pipe" [(Await, "chain:responses::start_mock_server"); (Await, "chain:responses::mount_sse_once"); (Command_new, "tokio::process::Command:cmd"); (Current_dir, "test.cwd_path"); (Stdio_config, "stdin:null"); (Stdio_config, "stdout:null"); (Stdio_config, "stderr:piped"); (Kill_on_drop, "true"); (Spawn_process, "chain:kill_on_drop"); (Await, "chain:read_exact"); (Command_new, "std::process::Command:kill"); (Timeout_future, "tokio::time::timeout:secs:10"); (Wait_process, "cli"); (Await, "chain:tokio::time::timeout")];
    ll "exec/tests/suite/output_schema.rs" "exec_review_rejects_output_schema" [(Assert_run, "chain:args"); (Assert_run, "chain:args")];
    ll "exec/tests/suite/output_schema.rs" "exec_includes_output_schema_in_request" [(Await, "chain:responses::start_mock_server"); (Await, "chain:responses::mount_sse_once"); (Assert_run, "chain:arg")];
    ll "exec/tests/suite/prompt_stdin.rs" "exec_appends_piped_stdin_to_prompt_argument" [(Await, "chain:responses::start_mock_server"); (Await, "chain:responses::mount_sse_once"); (Assert_run, "chain:write_stdin")];
    ll "exec/tests/suite/prompt_stdin.rs" "exec_ignores_empty_piped_stdin_when_prompt_argument_is_present" [(Await, "chain:responses::start_mock_server"); (Await, "chain:responses::mount_sse_once"); (Assert_run, "chain:write_stdin")];
    ll "exec/tests/suite/prompt_stdin.rs" "exec_dash_prompt_reads_stdin_as_the_prompt" [(Await, "chain:responses::start_mock_server"); (Await, "chain:responses::mount_sse_once"); (Assert_run, "chain:write_stdin")];
    ll "exec/tests/suite/prompt_stdin.rs" "exec_without_prompt_argument_reads_piped_stdin_as_the_prompt" [(Await, "chain:responses::start_mock_server"); (Await, "chain:responses::mount_sse_once"); (Assert_run, "chain:write_stdin")];
    ll "exec/tests/suite/prompt_stdin.rs" "exec_without_prompt_argument_rejects_empty_piped_stdin" [(Assert_run, "chain:write_stdin")];
    ll "exec/tests/suite/prompt_stdin.rs" "exec_dash_prompt_rejects_empty_piped_stdin" [(Assert_run, "chain:write_stdin")];
    ll "exec/tests/suite/resume.rs" "exec_falls_back_to_legacy_history_when_thread_store_cannot_paginate" [(Await, "chain:responses::start_sse_server"); (Await, "chain:mount_exec_responses"); (Assert_run, "chain:arg")];
    ll "exec/tests/suite/resume.rs" "exec_resume_last_appends_to_existing_file" [(Await, "chain:responses::start_sse_server"); (Await, "chain:responses::mount_sse_sequence"); (Assert_run, "chain:arg"); (Run_output, "chain:arg")];
    ll "exec/tests/suite/resume.rs" "exec_resume_last_repairs_rollout_missing_from_state_db" [(Await, "chain:responses::start_sse_server"); (Await, "chain:mount_exec_responses"); (Assert_run, "chain:arg"); (Await, "chain:build"); (Await, "chain:init_state_db"); (Await, "chain:delete_thread"); (Await, "chain:mark_backfill_complete"); (Assert_run, "chain:arg"); (Await, "chain:get_thread")];
    ll "exec/tests/suite/resume.rs" "exec_resume_last_trusts_usable_state_db_candidate" [(Await, "chain:responses::start_sse_server"); (Await, "chain:mount_exec_responses"); (Assert_run, "chain:arg"); (Assert_run, "chain:arg"); (Await, "chain:build"); (Await, "chain:init_state_db"); (Await, "chain:delete_thread"); (Await, "chain:mark_backfill_complete"); (Assert_run, "chain:arg"); (Await, "chain:get_thread")];
    ll "exec/tests/suite/resume.rs" "exec_resume_last_skips_mismatched_state_db_candidate" [(Await, "chain:responses::start_sse_server"); (Await, "chain:mount_exec_responses"); (Assert_run, "chain:arg"); (Assert_run, "chain:arg"); (Await, "chain:build"); (Await, "chain:init_state_db"); (Await, "chain:get_thread"); (Await, "chain:upsert_thread"); (Assert_run, "chain:arg")];
    ll "exec/tests/suite/resume.rs" "exec_resume_last_accepts_prompt_after_flag_in_json_mode" [(Await, "chain:responses::start_sse_server"); (Await, "chain:mount_exec_responses"); (Assert_run, "chain:arg"); (Assert_run, "chain:arg")];
    ll "exec/tests/suite/resume.rs" "exec_resume_last_respects_cwd_filter_and_all_flag" [(Await, "chain:responses::start_sse_server"); (Await, "chain:mount_exec_responses"); (Assert_run, "chain:arg"); (Assert_run, "chain:arg"); (Sleep, "std::thread::sleep:millis:1100"); (Assert_run, "chain:arg"); (Sleep, "std::thread::sleep:millis:1100"); (Assert_run, "chain:arg"); (Assert_run, "chain:arg")];
    ll "exec/tests/suite/resume.rs" "exec_resume_accepts_global_flags_after_subcommand" [(Await, "chain:responses::start_sse_server"); (Await, "chain:mount_exec_responses"); (Assert_run, "chain:arg"); (Assert_run, "chain:arg")];
    ll "exec/tests/suite/resume.rs" "exec_resume_includes_output_schema_in_request" [(Await, "chain:responses::start_sse_server"); (Await, "chain:mount_exec_responses"); (Assert_run, "chain:arg"); (Assert_run, "chain:arg")];
    ll "exec/tests/suite/resume.rs" "exec_resume_and_fork_append_piped_stdin_to_prompt" [(Await, "chain:responses::start_sse_server"); (Await, "chain:mount_exec_responses"); (Assert_run, "chain:args"); (Assert_run, "chain:write_stdin")];
    ll "exec/tests/suite/resume.rs" "exec_resume_by_id_appends_to_existing_file" [(Await, "chain:responses::start_sse_server"); (Await, "chain:mount_exec_responses"); (Assert_run, "chain:arg"); (Run_output, "chain:arg")];
    ll "exec/tests/suite/resume.rs" "exec_oss_uses_the_provider_default_unless_a_model_is_requested" [(Await, "chain:responses::start_sse_server"); (Await, "chain:mount_exec_responses"); (Await, "chain:mount"); (Await, "chain:mount"); (Assert_run, "chain:args")];
    ll "exec/tests/suite/resume.rs" "exec_resume_enforces_read_only_on_first_shell_call" [(Await, "chain:super::sandbox::linux_sandbox_test_env"); (Await, "chain:responses::start_sse_server"); (Await, "chain:responses::mount_sse_sequence"); (Assert_run, "chain:arg"); (Assert_run, "chain:args")];
    ll "exec/tests/suite/resume.rs" "exec_resume_adds_only_requested_roots_to_saved_workspace" [(Await, "chain:responses::start_sse_server"); (Await, "chain:mount_exec_responses"); (Assert_run, "chain:arg"); (Run_output, "chain:args")];
    ll "exec/tests/suite/resume.rs" "exec_resume_restores_unnamed_read_only_from_legacy_history" [(Await, "chain:responses::start_sse_server"); (Await, "chain:mount_exec_responses"); (Assert_run, "chain:arg"); (Run_output, "chain:args")];
    ll "exec/tests/suite/resume.rs" "exec_resume_preserves_explicit_legacy_workspace_settings" [(Await, "chain:responses::start_sse_server"); (Await, "chain:mount_exec_responses"); (Assert_run, "chain:arg"); (Run_output, "chain:args"); (Assert_run, "chain:args")];
    ll "exec/tests/suite/resume.rs" "exec_resume_preserves_cli_configuration_overrides" [(Await, "chain:responses::start_sse_server"); (Await, "chain:mount_exec_responses"); (Assert_run, "chain:arg"); (Run_output, "chain:arg")];
    ll "exec/tests/suite/resume.rs" "exec_resume_accepts_images_after_subcommand" [(Await, "chain:responses::start_sse_server"); (Await, "chain:mount_exec_responses"); (Assert_run, "chain:arg"); (Assert_run, "chain:arg")];
    ll "exec/tests/suite/resume.rs" "exec_fork_rejects_turn_options_without_a_prompt" [(Await, "chain:responses::start_sse_server"); (Run_output, "chain:args")];
    ll "exec/tests/suite/resume.rs" "exec_fork_creates_distinct_threads_with_and_without_a_prompt" [(Await, "chain:responses::start_sse_server"); (Await, "chain:mount_exec_responses"); (Assert_run, "chain:arg"); (Command_new, "tokio::process::Command:promptless_command"); (Current_dir, "test.cwd_path"); (Stdio_config, "stdin:piped"); (Stdio_config, "stdout:piped"); (Stdio_config, "stderr:piped"); (Kill_on_drop, "true"); (Spawn_process, "child_command"); (Stdio_take, "stdin"); (Wait_with_output, "child"); (Await, "chain:wait_with_output"); (Await, "chain:build"); (Await, "chain:init_state_db"); (Await, "chain:update_thread_title"); (Run_output, "chain:write_stdin")];
    ll "exec/tests/suite/sandbox.rs" "python_multiprocessing_lock_works_under_sandbox" [(Await, "chain:linux_sandbox_test_env"); (Await, "chain:spawn_command_under_sandbox"); (Wait_process, "child"); (Await, "chain:wait")];
    ll "exec/tests/suite/sandbox.rs" "python_getpwuid_works_under_sandbox" [(Await, "chain:linux_sandbox_test_env"); (Command_new, "std::process::Command:python3"); (Await, "chain:spawn_command_under_sandbox"); (Wait_process, "child"); (Await, "chain:wait")];
    ll "exec/tests/suite/sandbox.rs" "sandbox_distinguishes_command_and_policy_cwds" [(Await, "chain:linux_sandbox_test_env"); (Await, "chain:create_dir_all"); (Await, "chain:create_dir_all"); (Await, "chain:tokio::fs::canonicalize"); (Await, "chain:spawn_command_under_sandbox"); (Wait_process, "child"); (Await, "chain:wait"); (Await, "chain:tokio::fs::try_exists"); (Await, "chain:spawn_command_under_sandbox"); (Wait_process, "child"); (Await, "chain:wait"); (Await, "chain:tokio::fs::try_exists")];
    ll "exec/tests/suite/sandbox.rs" "sandbox_blocks_first_time_dot_codex_creation" [(Await, "chain:linux_sandbox_test_env"); (Await, "chain:create_dir_all"); (Await, "chain:spawn_command_under_sandbox"); (Wait_process, "child"); (Await, "chain:wait"); (Await, "chain:tokio::fs::symlink_metadata"); (Await, "chain:tokio::fs::try_exists")];
    ll "exec/tests/suite/sandbox.rs" "allow_unix_socketpair_recvfrom" [(Await, "chain:run_code_under_sandbox")];
    ll "exec/tests/suite/seatbelt.rs" "codex_home_symlink_opt_out_uses_loaded_user_config" [(Await, "chain:responses::start_mock_server"); (Await, "chain:responses::mount_sse_sequence"); (Run_output, "command")];
    ll "exec/tests/suite/seatbelt.rs" "seatbelt_enforces_brace_alternation_and_escaped_deny_globs" [(Await, "chain:core_test_support::load_default_config_for_test"); (Await, "chain:assert_denied_read"); (Await, "chain:run_path_command")];
    ll "exec/tests/suite/seatbelt.rs" "seatbelt_blocks_renaming_ancestors_of_explicit_protected_files" [(Await, "chain:run_sandboxed_command"); (Await, "chain:run_sandboxed_command")];
    ll "exec/tests/suite/seatbelt.rs" "seatbelt_blocks_renaming_dynamic_glob_ancestors" [(Await, "chain:run_sandboxed_command"); (Await, "chain:run_sandboxed_command")];
    ll "exec/tests/suite/seatbelt.rs" "seatbelt_blocks_renaming_protected_workspace_into_another_writable_root" [(Await, "chain:run_sandboxed_command")];
    ll "exec/tests/suite/seatbelt.rs" "seatbelt_ancestor_protection_does_not_block_unlinking_regular_files" [(Await, "chain:run_path_command")];
    ll "exec/tests/suite/seatbelt.rs" "seatbelt_deny_globs_block_writes_to_existing_and_new_files" [(Await, "chain:run_shell_command"); (Await, "chain:run_path_command"); (Await, "chain:run_after_policy_applied"); (Await, "chain:run_shell_command")];
    ll "exec/tests/suite/seatbelt.rs" "seatbelt_standard_profiles_preserve_expected_filesystem_access" [(Await, "chain:run_shell_command"); (Await, "chain:run_shell_command"); (Await, "chain:run_path_command"); (Await, "chain:run_shell_command")];
    ll "exec/tests/suite/seatbelt.rs" "seatbelt_blocks_protected_reads_and_writes_through_symlink_aliases" [(Await, "chain:assert_denied_read"); (Await, "chain:run_shell_command"); (Await, "chain:run_path_command"); (Await, "chain:run_path_command"); (Await, "chain:assert_denied_read"); (Await, "chain:assert_denied_read"); (Await, "chain:run_after_policy_applied")];
    ll "exec/tests/suite/seatbelt.rs" "seatbelt_globstar_protects_files_and_ancestors_at_every_depth" [(Await, "chain:assert_denied_read"); (Await, "chain:run_sandboxed_command")];
    ll "exec/tests/suite/seatbelt.rs" "seatbelt_brace_alternatives_with_slashes_protect_each_branch" [(Await, "chain:assert_denied_read"); (Await, "chain:run_sandboxed_command"); (Await, "chain:run_path_command")];
    ll "exec/tests/suite/seatbelt.rs" "seatbelt_protects_directory_trees_created_after_policy_application" [(Await, "chain:run_after_policy_applied")];
    ll "exec/tests/suite/seatbelt.rs" "seatbelt_blocks_atomic_rename_exchange_and_destination_replacement" [(Await, "chain:run_sandboxed_command"); (Await, "chain:run_sandboxed_command")];
    ll "exec/tests/suite/seatbelt.rs" "seatbelt_blocks_protected_ancestor_moves_across_writable_roots" [(Await, "chain:run_sandboxed_command")];
    ll "exec/tests/suite/seatbelt.rs" "seatbelt_blocks_creating_files_matched_by_denied_globs" [(Await, "chain:run_shell_command"); (Await, "chain:run_path_command")];
    ll "exec/tests/suite/server_error_exit.rs" "sigterm_stops_the_command_and_child_with_blocked_json_stdout" [(Await, "chain:check_sigterm_cleanup")];
    ll "exec/tests/suite/server_error_exit.rs" "sigterm_stops_the_command_and_child_with_blocked_human_stderr" [(Await, "chain:check_sigterm_cleanup")];
    ll "exec/tests/suite/server_error_exit.rs" "nonblocking_output_delivers_the_whole_message_once" [(Await, "chain:responses::start_mock_server"); (Await, "chain:responses::mount_sse_once"); (Spawn_process, "chain:arg"); (Await, "chain:read_to_string"); (Wait_process, "child"); (Await, "chain:wait")];
    ll "exec/tests/suite/server_error_exit.rs" "exits_non_zero_when_server_reports_error" [(Await, "chain:responses::start_mock_server"); (Await, "chain:responses::mount_sse_once"); (Assert_run, "chain:arg")];
    ll "exec/tests/suite/server_error_exit.rs" "gateway_spend_limit_sanitizes_only_human_output" [(Await, "chain:responses::start_mock_server"); (Await, "chain:responses::mount_response_sequence"); (Assert_run, "chain:arg")];
    ll "exec/tests/suite/worktree.rs" "worktree_start_and_fork_use_host_pool_and_preserve_legacy_resume" [(Assert_run, "chain:args"); (Await, "chain:responses::start_mock_server"); (Await, "chain:responses::mount_sse_once"); (Current_dir, "legacy.cwd.join"); (Run_output, "chain:args"); (Await, "chain:responses::start_mock_server"); (Await, "chain:responses::mount_sse_once_match"); (Current_dir, "launcher.path"); (Run_output, "chain:arg"); (Await, "chain:responses::start_mock_server"); (Await, "chain:responses::mount_sse_once"); (Current_dir, "legacy.cwd.join"); (Run_output, "chain:args"); (Run_output, "chain:args"); (Await, "chain:mount"); (Await, "chain:received_requests"); (Current_dir, "if"); (Run_output, "chain:args"); (Await, "chain:received_requests")];
    ll "exec/tests/suite/worktree.rs" "rejected_thread_start_reports_the_unbound_checkout" [(Await, "chain:responses::start_mock_server"); (Command_new, "tokio::process::Command:cmd"); (Current_dir, "source"); (Stdio_config, "stdin:piped"); (Stdio_config, "stderr:piped"); (Kill_on_drop, "true"); (Spawn_process, "chain:kill_on_drop"); (Await, "chain:next_line"); (Await, "chain:write_all"); (Wait_with_output, "child"); (Await, "chain:wait_with_output")];
    ll "exec/tests/suite/worktree.rs" "worktree_rejects_remote_defaults_before_allocation" [(Run_output, "chain:args")];
    ll "exec/tests/suite/worktree.rs" "worktree_rejects_ignored_config_before_allocation" [(Run_output, "chain:args")];
  ]

let live_lifecycle_case_count = List.length live_lifecycle_cases

let key file name = file ^ "\000" ^ name

let live_lifecycle_keys =
  List.sort String.compare
    (List.map (fun c -> key c.ll_file c.ll_name) live_lifecycle_cases)

module Outcomes = Codex_cli_doctor_integration_exec_outcomes

let domain_of c =
  List.assoc_opt (key c.ll_file c.ll_name)
    (List.map
       (fun o ->
         (key o.Outcomes.lc_file o.Outcomes.lc_name, o.Outcomes.lc_domain))
       Outcomes.live_cases)

let domain_entries domain =
  List.fold_left
    (fun acc c ->
      acc
      + if domain_of c = Some domain then List.length c.ll_entries else 0)
    0 live_lifecycle_cases

let domain_cases domain =
  List.length
    (List.filter
       (fun c -> domain_of c = Some domain && c.ll_entries <> [])
       live_lifecycle_cases)

let all_entries =
  List.concat_map (fun c -> c.ll_entries) live_lifecycle_cases

let kind_count kind =
  List.length (List.filter (fun (k, _) -> k = kind) all_entries)

let kind_cases kind =
  List.length
    (List.filter
       (fun c -> List.exists (fun (k, _) -> k = kind) c.ll_entries)
       live_lifecycle_cases)

let detail_count kind detail =
  List.length
    (List.filter (fun (k, d) -> k = kind && d = detail) all_entries)

let cases_with kinds =
  List.length
    (List.filter
       (fun c ->
         List.for_all
           (fun kind -> List.exists (fun (k, _) -> k = kind) c.ll_entries)
           kinds)
       live_lifecycle_cases)

let has_prefix prefix s =
  String.length s >= String.length prefix
  && String.sub s 0 (String.length prefix) = prefix

let has_suffix suffix s =
  String.length s >= String.length suffix
  && String.sub s (String.length s - String.length suffix)
       (String.length suffix)
     = suffix

let live_lifecycle_goldens_check () =
  [
    ("424 live lifecycle cases", live_lifecycle_case_count = 424);
    ( "lifecycle set equals round-2 live registry exactly",
      live_lifecycle_keys
      = List.sort String.compare
          (Outcomes.cli_keys @ Outcomes.exec_keys) );
    ( "1805 entries in 386 cases, 38 without",
      List.length all_entries = 1805
      && List.length
           (List.filter (fun c -> c.ll_entries <> []) live_lifecycle_cases)
         = 386
      && List.length
           (List.filter (fun c -> c.ll_entries = []) live_lifecycle_cases)
         = 38 );
    ( "64 doctor, 1290 integration, 451 exec entries",
      domain_entries Outcomes.Doctor_case = 64
      && domain_entries Outcomes.Integration_case = 1290
      && domain_entries Outcomes.Exec_case = 451 );
    ( "17 doctor, 264 integration, 105 exec cases with entries",
      domain_cases Outcomes.Doctor_case = 17
      && domain_cases Outcomes.Integration_case = 264
      && domain_cases Outcomes.Exec_case = 105 );
    ( "max 44 entries in one case",
      List.fold_left
        (fun acc c -> max acc (List.length c.ll_entries))
        0 live_lifecycle_cases
      = 44 );
    ( "930 awaits in 235 cases, heads pinned",
      kind_count Await = 930 && kind_cases Await = 235
      && detail_count Await "chain:mount" = 78
      && detail_count Await "chain:responses::mount_sse_once" = 38
      && detail_count Await "chain:write_all" = 31 );
    ( "70 command constructions in 57 cases",
      kind_count Command_new = 70 && kind_cases Command_new = 57
      && kind_count Cargo_bin = 60 && kind_cases Cargo_bin = 54
      && kind_count Background_command = 1 && kind_cases Background_command = 1
      && detail_count Command_new "Command:&codex" = 9
      && detail_count Command_new "assert_cmd::Command:cargo_bin" = 9
      && detail_count Cargo_bin "qualified:codex" = 53
      && detail_count Cargo_bin "bare:codex" = 4
      && detail_count Cargo_bin "qualified:codex-exec" = 2 );
    ( "18 process spawns, 11 task spawns",
      kind_count Spawn_process = 18 && kind_cases Spawn_process = 18
      && kind_count Spawn_task = 11 && kind_cases Spawn_task = 8
      && detail_count Spawn_process "command" = 7
      && detail_count Spawn_process "chain:kill_on_drop" = 7
      && detail_count Spawn_task "tokio::spawn" = 6
      && detail_count Spawn_task "tokio::task::spawn_blocking" = 4
      && detail_count Spawn_task "std::thread::spawn" = 1 );
    ( "118 output runs, 249 assert runs",
      kind_count Run_output = 118 && kind_cases Run_output = 88
      && kind_count Assert_run = 249 && kind_cases Assert_run = 192
      && detail_count Run_output "chain:args" = 67
      && detail_count Run_output "fixture:args" = 9
      && detail_count Run_output "field:0" = 2
      && detail_count Assert_run "chain:args" = 152
      && detail_count Assert_run "chain:arg" = 62
      && detail_count Assert_run "chain:write_stdin" = 23 );
    ( "15 waits, 7 wait-with-output, 2 try-wait",
      kind_count Wait_process = 15 && kind_cases Wait_process = 13
      && kind_count Wait_with_output = 7 && kind_cases Wait_with_output = 7
      && kind_count Try_wait = 2 && kind_cases Try_wait = 1
      && detail_count Wait_process "child" = 14
      && detail_count Wait_with_output "child" = 7
      && detail_count Try_wait "child" = 2 );
    ( "20 kill-on-drop, 2 kills, 3 aborts, 4 signals",
      kind_count Kill_on_drop = 20 && kind_cases Kill_on_drop = 19
      && kind_count Kill_process = 2 && kind_cases Kill_process = 2
      && kind_count Abort_task = 3 && kind_cases Abort_task = 3
      && kind_count Signal_send = 4 && kind_cases Signal_send = 4
      && detail_count Kill_on_drop "true" = 20
      && detail_count Kill_on_drop "false" = 0
      && detail_count Signal_send "helper:libc::SIGTERM" = 2
      && detail_count Signal_send "helper:0" = 1 );
    ( "52 timeout futures, 3 timeout configs",
      kind_count Timeout_future = 52 && kind_cases Timeout_future = 27
      && kind_count Timeout_config = 3 && kind_cases Timeout_config = 3
      && detail_count Timeout_future "timeout:secs:30" = 12
      && detail_count Timeout_future "timeout:secs:10" = 10
      && detail_count Timeout_future "tokio::time::timeout:const:TIMEOUT" = 5
      && detail_count Timeout_config "chain:args:secs:30" = 2 );
    ( "18 sleeps, 12 instant-now, interval/tick singletons",
      kind_count Sleep = 18 && kind_cases Sleep = 13
      && kind_count Instant_now = 12 && kind_cases Instant_now = 6
      && kind_count Timer_interval = 1 && kind_cases Timer_interval = 1
      && kind_count Timer_tick = 1 && kind_cases Timer_tick = 1
      && detail_count Sleep "std::thread::sleep:millis:50" = 4
      && detail_count Sleep "tokio::time::sleep:millis:300" = 3
      && detail_count Timer_interval "tokio::time::interval:millis:250" = 1
      && detail_count Timer_tick "quit_retry" = 1 );
    ( "3 select, 1 try-join, 2 channels, 6 recvs",
      kind_count Select_macro = 3 && kind_cases Select_macro = 3
      && kind_count Join_macro = 1 && kind_cases Join_macro = 1
      && kind_count Channel_new = 2 && kind_cases Channel_new = 2
      && kind_count Channel_recv = 6 && kind_cases Channel_recv = 3
      && detail_count Select_macro "tokio::select!" = 3
      && detail_count Join_macro "tokio::try_join!" = 1
      && detail_count Channel_new "mpsc::unbounded_channel" = 1
      && detail_count Channel_recv "recv:output_rx" = 2 );
    ( "48 stdio configs, 13 stdio takes, 54 current-dir",
      kind_count Stdio_config = 48 && kind_cases Stdio_config = 23
      && kind_count Stdio_take = 13 && kind_cases Stdio_take = 11
      && kind_count Current_dir = 54 && kind_cases Current_dir = 41
      && detail_count Stdio_config "stdin:piped" = 11
      && detail_count Stdio_config "stdout:piped" = 8
      && detail_count Stdio_config "stderr:piped" = 8
      && detail_count Stdio_config "stdin:null" = 6
      && detail_count Stdio_take "stdin" = 8
      && detail_count Stdio_take "stdout" = 5
      && detail_count Stdio_take "stderr" = 0
      && detail_count Current_dir "home.path" = 14
      && detail_count Current_dir "codex_home.path" = 13 );
    ( "23 drops, 12 closes, 35 pid probes, 11 wait-for",
      kind_count Drop_value = 23 && kind_cases Drop_value = 20
      && kind_count Close_value = 12 && kind_cases Close_value = 6
      && kind_count Pid_probe = 35 && kind_cases Pid_probe = 11
      && kind_count Wait_for_helper = 11 && kind_cases Wait_for_helper = 9
      && detail_count Drop_value "stdin" = 8
      && detail_count Drop_value "listener" = 3
      && detail_count Close_value "close:pool" = 5
      && detail_count Pid_probe "daemon" = 35
      && detail_count Wait_for_helper "wait_for_exit" = 5
      && detail_count Wait_for_helper "wait_for_response" = 5 );
    ( "every timeout and tokio sleep is awaited",
      detail_count Await "chain:timeout"
      + detail_count Await "chain:tokio::time::timeout"
      = kind_count Timeout_future
      && detail_count Await "chain:tokio::time::sleep" = 8
      && detail_count Await "chain:wait" = 8
      && detail_count Await "chain:output" = 21 );
    ( "cross-kind case overlaps pinned",
      cases_with [ Await; Timeout_future ] = 27
      && cases_with [ Command_new; Run_output ] = 31
      && cases_with [ Spawn_process; Wait_process ] = 8
      && cases_with [ Kill_on_drop; Spawn_process ] = 14
      && cases_with [ Sleep; Instant_now ] = 6
      && List.length
           (List.filter
              (fun c ->
                List.exists (fun (k, _) -> k = Assert_run) c.ll_entries
                && not
                     (List.exists
                        (fun (k, _) -> k = Run_output)
                        c.ll_entries))
              live_lifecycle_cases)
         = 174 );
    ( "detail shapes bounded per kind",
      List.for_all
        (fun (k, d) ->
          d <> "" && String.length d <= 71
          && String.for_all (fun ch -> ch >= ' ' && ch <= '~') d
          &&
          match k with
          | Kill_on_drop -> d = "true"
          | Instant_now -> d = "Instant::now"
          | Pid_probe -> d = "daemon"
          | Stdio_take -> d = "stdin" || d = "stdout"
          | Sleep ->
              has_prefix "std::thread::sleep:millis:" d
              || has_prefix "thread::sleep:millis:" d
              || has_prefix "tokio::time::sleep:millis:" d
          | Timeout_future ->
              has_prefix "timeout:" d
              || has_prefix "tokio::time::timeout:" d
          | Signal_send ->
              has_prefix "helper:" d || has_prefix "method:" d
          | _ -> true)
        all_entries );
  ]
