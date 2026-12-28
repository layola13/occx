(* Cli completeness deepening round 12: unit-test
   process / task lifecycle and timing surface
   (2026-12-24; upstream 52baeae).

   Remaining untranscribed cli surface was 0; the
   447 unit cases (cli/src 357 + exec/src 76 +
   arg0/src 14, 49 files) were pinned by assertion
   arms, outcome ontology, failure channels and
   (round 11) filesystem fixture, but not by how
   each case launches, awaits, times out, signals
   and tears down the processes, tasks, threads,
   channels and listeners it drives in-body -- the
   unit-test analogue of live-test round 10.  This
   module transcribes that surface 1:1 per case,
   in body order (string/comment/raw-string
   aware; the extracted (file, name) set is
   checked below against the assertion registry
   exactly, 447 cases, no duplicates): 395
   entries in 98 cases (cli 335 in 81, exec 49
   in 12, arg0 11 in 5; max 21 in
   cloud_exec_only_replaces_output_after_
   recovering_the_completed_turn); the other 349
   cases are synchronous and drive lifecycle
   wholly through helpers or not at all.  Detail
   is the syntactic receiver / path / shape as
   spelled, never a copied payload value.

   - Runtime entry: Async_test 88 in 88 cases
     (#[tokio::test] 87, the one start_paused =
     true being mcp_http_probe_falls_back_to_get_
     when_head_times_out, whose clock is driven
     by the sole Time_advance millis:11); every
     async case awaits in-body, and the one
     await case without the attribute is the
     arg0 sync case entering through Block_on 1
     (chain:super::build_runtime).  Await 170 in
     89 cases (cli 151/78, exec 18/10, arg0 1/1),
     49 distinct awaited heads: 167 await a call
     (chain:build 26, chain:insert_thread_row
     12, chain:Fixture::new 11, chain:load_
     debug_sandbox_config_with_codex_home 10,
     chain:thread_inventory_check_for_roots 9,
     chain:mcp_check_from_servers 8, chain:
     build_debug_sandbox_config 7, chain:
     isolated_test_home 7, chain:config_with_
     application_network 6, chain:tokio::time::
     timeout 6, chain:thread_id_from_rollout 6,
     chain:recv 5, chain:mount 4) and 3 await a
     bare binding (head_received_rx, server,
     app_server_task); no block await occurs.
     Every Timeout_future is awaited (chain:
     tokio::time::timeout 6 + chain:timeout 2
     = 8) and every Channel_recv but the one
     blocking probe_done_rx.recv() is awaited
     (chain:recv 5).
   - Launch: Command_new 10 in 9 cases by path
     (bare Command 4, std::process::Command 5,
     assert_cmd::Command 1) and program shape
     (current_exe re-exec 4 -- the daemon-update
     and arg0 child guards -- /bin/sleep 2,
     /usr/bin/codesign 2, /bin/bash 1, ident:
     command_shell 1; no cargo_bin( call occurs,
     the 5 cargo_bin substrings are the fixture
     write_executable/copy_executable helpers).
     Arg_config 14 in 9 (arg 7, args 7) plus
     Raw_arg 1 (the arg0 batch re-exec).
     Stdio_config 5 in 3 (stdin:null 3, stdout:
     piped 1, stderr:null 1; the 8 .stdout(/
     .stderr( assert_cmd contains-predicates are
     excluded by argument shape and counted
     here).  Spawn_process 3 in 3 (chain:stdin
     2, chain:stderr 1), Spawn_task 3 (tokio::
     spawn over future::pending 2 -- the
     foreground-wait abort fixtures -- and over
     an async block 1), Spawn_thread 3 (all
     std::thread::spawn, the in-body HTTP probe
     servers), Spawn_blocking 1 (tokio::task::
     spawn_blocking, the start_paused probe);
     the raw spawn( census 9 reconciles as
     3 + 3 + 3.
   - Run to completion: Assert_run 6, all in
     package_update_runs_outside_the_project
     (command 4, chain:env 2 -- the assert_cmd
     trigger; that case is also the one case
     both constructing a Command and assert-
     running it).  Run_output 3 in 3 (chain:env
     2, chain:raw_arg 1), Run_status 2 in 1
     (chain:arg, the codesign sign/verify pair).
     Wait_process 2 (both child), Wait_with_
     output 1 (child), Thread_join 3 in 3 (all
     server.join(), the probe threads); all 3
     Spawn_process cases wait in-body.
   - Teardown: Kill_process 1 (child, the pid-
     tracker sleep), Abort_task 1 (app_server_
     task, then awaited bare); no signal of any
     kind is sent in-body.  Drop_value 5 in 4
     (head_stream, probe_done_tx, stream,
     held_helper, lock_file -- the last two
     release the janitor lock).  Lock_probe 2
     in 2 (lock_file.try_lock, the janitor held-
     lock fixtures; the one buffer.lock() mutex
     is excluded).  Pid_probe 8 in 4 (std::
     process::id 5, child.id 2, pid_is_alive 1).
   - Timing: Timeout_future 8 in 8 (tokio::
     time::timeout 6 -- secs:5 3, secs:1 3 --
     bare timeout 2 -- secs:2, secs:10),
     Probe_timeout 2 (http_probe_url_with_
     timeout secs:3, mcp_http_probe_url_with_
     timeout millis:10, the *_with_timeout
     helper argument shape, distinct from the
     future combinator).  Sleep_thread 2, both
     blocking std::thread::sleep (millis:10
     the pid-tracker poll, secs:30 the re-exec
     child that must be killed); no tokio sleep
     occurs.  Instant_now 1 feeding the sole
     Elapsed_probe 1 (started, the probe-deadline
     case).  Yield_now 1 (tokio::task::yield_now,
     awaited).  Join_macro 3, all tokio::join!
     arity2; no select! anywhere.
   - Channels and listeners: Channel_new 5 in
     5 (tokio::sync::watch::channel 3, tokio::
     sync::oneshot::channel 1, CloudClient::
     channel 1; no mpsc/broadcast constructor),
     Channel_send 11 in 4 (response fields 7,
     stop_tx 2, head_received_tx 1, events 1;
     the 2 client.get(..).send() HTTP sends are
     excluded by receiver shape and counted
     here), Channel_recv 6 in 2 (commands 5,
     probe_done_rx 1).  Listener_bind 9 in 9,
     every one 127.0.0.1:0 (TcpListener 5,
     std::net::TcpListener 3, tokio::net::
     TcpListener 1), Set_nonblocking 4 in 4
     (listener:true, the must-not-connect
     fixtures), Stream_accept 8 in 7 split
     pos:listener 4 / neg:listener 4 (the
     expect_err/unwrap_err must-not-connect
     surface).
   - Zero census in the 447 bodies: select!,
     try_wait, kill_on_drop, ctrl_c, SIGTERM,
     SIGKILL, pre_exec, process_group, setsid,
     wait_timeout, interval/tick, .close(),
     write_stdin, cargo_bin(.

   Goldens cross-check the row set against the
   assertion registry (exact set equality), pin
   every aggregate and per-area split above, the
   async/await and timeout/recv identities and
   detail shapes, so the transcription cannot
   drift.  Nothing here spawns a process;
   correctness replay of the 447 stays with the
   differential loop.

   Reuse: ococ has no codex unit-test surface;
   nothing carried verbatim per lion criterion,
   no link to ocaml_opencode_lib.  New-write
   share: 100% (lifecycle data is upstream
   semantics copied 1:1).  Argument and payload
   values are deliberately not copied. *)


type lifecycle_kind =
  | Async_test
  | Block_on
  | Await
  | Command_new
  | Arg_config
  | Raw_arg
  | Stdio_config
  | Spawn_process
  | Spawn_task
  | Spawn_thread
  | Spawn_blocking
  | Assert_run
  | Run_output
  | Run_status
  | Wait_process
  | Wait_with_output
  | Kill_process
  | Abort_task
  | Thread_join
  | Timeout_future
  | Probe_timeout
  | Sleep_thread
  | Instant_now
  | Elapsed_probe
  | Time_advance
  | Yield_now
  | Join_macro
  | Channel_new
  | Channel_send
  | Channel_recv
  | Listener_bind
  | Stream_accept
  | Set_nonblocking
  | Drop_value
  | Pid_probe
  | Lock_probe

type unit_lifecycle_case = {
  ul_file : string;
  ul_name : string;
  ul_entries : (lifecycle_kind * string) list;
      (* kind, syntactic detail (receiver / path /
         shape), in body order *)
}

let ul file name entries =
  { ul_file = file; ul_name = name; ul_entries = entries }

let unit_lifecycle_cases =
  [
    ul "cli/src/config_override_args_tests.rs" "retired_command_names_require_an_explicit_root_prompt" [];
    ul "cli/src/config_override_args_tests.rs" "preserves_scoped_overrides_and_forwarded_arguments" [];
    ul "cli/src/config_override_args_tests.rs" "fork_keeps_explicit_overrides_in_a_single_prefix_for_usage_counting" [];
    ul "cli/src/config_override_args_tests.rs" "app_server_sets_the_allowed_login_method_at_startup" [(Async_test, "tokio::test"); (Await, "chain:build")];
    ul "cli/src/config_override_args_tests.rs" "legacy_daemon_can_replay_saved_toggles_on_the_control_socket" [];
    ul "cli/src/config_override_args_tests.rs" "conflicting_approvals_reviewer_choices_across_scopes" [];
    ul "cli/src/daemon_install_tests.rs" "running_daemon_replacement_prompt" [];
    ul "cli/src/daemon_update_tests.rs" "package_update_runs_outside_the_project" [(Async_test, "tokio::test"); (Await, "chain:update_cli_and_daemon"); (Command_new, "assert_cmd::Command:current_exe"); (Arg_config, "args"); (Arg_config, "arg"); (Assert_run, "command"); (Assert_run, "chain:env"); (Assert_run, "command"); (Assert_run, "command"); (Assert_run, "chain:env"); (Assert_run, "command")];
    ul "cli/src/daemon_update_tests.rs" "daemon_handoff_uses_selected_executable_and_propagates_failure" [];
    ul "cli/src/debug_sandbox.rs" "debug_sandbox_honors_active_permission_profiles" [(Async_test, "tokio::test"); (Await, "chain:build_debug_sandbox_config"); (Await, "chain:build_debug_sandbox_config"); (Await, "chain:load_debug_sandbox_config_with_codex_home")];
    ul "cli/src/debug_sandbox.rs" "debug_sandbox_honors_config_profile_loader_overrides" [(Async_test, "tokio::test"); (Await, "chain:build_debug_sandbox_config_with_loader_overrides"); (Await, "chain:build_debug_sandbox_config"); (Await, "chain:load_debug_sandbox_config_with_codex_home")];
    ul "cli/src/debug_sandbox.rs" "debug_sandbox_honors_explicit_legacy_sandbox_mode" [(Async_test, "tokio::test"); (Await, "chain:build_debug_sandbox_config"); (Await, "chain:build_debug_sandbox_config"); (Await, "chain:load_debug_sandbox_config_with_codex_home")];
    ul "cli/src/debug_sandbox.rs" "debug_sandbox_defaults_legacy_configs_to_read_only" [(Async_test, "tokio::test"); (Await, "chain:build_debug_sandbox_config"); (Await, "chain:load_debug_sandbox_config_with_codex_home")];
    ul "cli/src/debug_sandbox.rs" "debug_sandbox_honors_explicit_builtin_permission_profile" [(Async_test, "tokio::test"); (Await, "chain:load_debug_sandbox_config_with_codex_home")];
    ul "cli/src/debug_sandbox.rs" "debug_sandbox_honors_explicit_cloud_managed_permission_profile" [(Async_test, "tokio::test"); (Await, "chain:load_debug_sandbox_config_with_codex_home")];
    ul "cli/src/debug_sandbox.rs" "debug_sandbox_ignores_cloud_managed_permission_profiles_by_default" [(Async_test, "tokio::test"); (Await, "chain:load_debug_sandbox_config_with_codex_home")];
    ul "cli/src/debug_sandbox.rs" "debug_sandbox_honors_explicit_named_permission_profile" [(Async_test, "tokio::test"); (Await, "chain:load_debug_sandbox_config_with_codex_home"); (Await, "chain:build_debug_sandbox_config")];
    ul "cli/src/debug_sandbox.rs" "debug_sandbox_uses_explicit_cwd" [(Async_test, "tokio::test"); (Await, "chain:load_debug_sandbox_config_with_codex_home")];
    ul "cli/src/doctor.rs" "overall_status_prefers_fail" [];
    ul "cli/src/doctor.rs" "websocket_probe_human_output" [];
    ul "cli/src/doctor.rs" "websocket_error_detail_preserves_categories_without_wire_values" [];
    ul "cli/src/doctor.rs" "run_sync_check_notifies_progress" [];
    ul "cli/src/doctor.rs" "run_async_check_notifies_progress" [(Async_test, "tokio::test"); (Await, "chain:run_async_check")];
    ul "cli/src/doctor.rs" "startup_warning_counts_group_known_sources" [];
    ul "cli/src/doctor.rs" "config_overrides_from_interactive_preserves_global_options" [];
    ul "cli/src/doctor.rs" "redacted_json_report_structures_and_sanitizes_details" [];
    ul "cli/src/doctor.rs" "mcp_check_ignores_disabled_servers" [(Async_test, "tokio::test"); (Await, "chain:mcp_check_from_servers")];
    ul "cli/src/doctor.rs" "mcp_check_warns_for_optional_http_reachability" [(Async_test, "tokio::test"); (Await, "chain:mcp_check_from_servers")];
    ul "cli/src/doctor.rs" "mcp_check_reports_both_missing_token_and_unreachable_url" [(Async_test, "tokio::test"); (Await, "chain:mcp_check_from_servers")];
    ul "cli/src/doctor.rs" "mcp_check_fails_required_remote_stdio_env_var" [(Async_test, "tokio::test"); (Await, "chain:mcp_check_from_servers")];
    ul "cli/src/doctor.rs" "mcp_check_does_not_probe_environment_stdio_on_the_host" [(Async_test, "tokio::test"); (Await, "chain:mcp_check_from_servers")];
    ul "cli/src/doctor.rs" "provider_specific_auth_allows_non_openai_provider_without_env_key" [];
    ul "cli/src/doctor.rs" "provider_specific_auth_fails_when_provider_env_key_is_missing" [];
    ul "cli/src/doctor.rs" "stored_auth_validation_rejects_missing_api_key" [];
    ul "cli/src/doctor.rs" "stored_auth_validation_rejects_missing_chatgpt_tokens" [];
    ul "cli/src/doctor.rs" "stored_auth_validation_handles_personal_access_token" [];
    ul "cli/src/doctor.rs" "provider_reachability_mode_uses_api_key_auth" [];
    ul "cli/src/doctor.rs" "provider_reachability_uses_active_provider_endpoint" [];
    ul "cli/src/doctor.rs" "provider_reachability_adds_models_route_probe_for_openai_compatible_base_urls" [];
    ul "cli/src/doctor.rs" "provider_reachability_skips_route_probe_for_bedrock" [];
    ul "cli/src/doctor.rs" "provider_reachability_api_key_does_not_require_chatgpt" [];
    ul "cli/src/doctor.rs" "provider_reachability_chatgpt_uses_inference_endpoint" [];
    ul "cli/src/doctor.rs" "provider_reachability_outcome_reports_required_failures" [];
    ul "cli/src/doctor.rs" "provider_reachability_route_404_fails_bad_base_url_path" [(Async_test, "tokio::test"); (Listener_bind, "TcpListener:127.0.0.1:0"); (Spawn_thread, "std::thread::spawn"); (Await, "chain:provider_reachability_check"); (Thread_join, "server")];
    ul "cli/src/doctor.rs" "provider_reachability_route_401_keeps_reachability_ok" [(Async_test, "tokio::test"); (Listener_bind, "TcpListener:127.0.0.1:0"); (Spawn_thread, "std::thread::spawn"); (Await, "chain:provider_reachability_check"); (Thread_join, "server")];
    ul "cli/src/doctor.rs" "rollout_stats_details_count_plain_and_compressed_files" [];
    ul "cli/src/doctor.rs" "http_probe_treats_http_status_as_reachable" [(Async_test, "tokio::test"); (Listener_bind, "TcpListener:127.0.0.1:0"); (Spawn_thread, "std::thread::spawn"); (Stream_accept, "pos:listener"); (Probe_timeout, "http_probe_url_with_timeout:secs:3"); (Await, "chain:http_probe_url_with_timeout"); (Thread_join, "server")];
    ul "cli/src/doctor.rs" "mcp_http_probe_falls_back_to_get_when_head_times_out" [(Async_test, "tokio::test:start_paused"); (Listener_bind, "TcpListener:127.0.0.1:0"); (Channel_new, "tokio::sync::oneshot::channel"); (Spawn_blocking, "tokio::task::spawn_blocking"); (Stream_accept, "pos:listener"); (Channel_send, "head_received_tx"); (Stream_accept, "pos:listener"); (Channel_recv, "probe_done_rx"); (Drop_value, "head_stream"); (Probe_timeout, "mcp_http_probe_url_with_timeout:millis:10"); (Await, "bare:head_received_rx"); (Time_advance, "tokio::time::advance:millis:11"); (Await, "chain:tokio::time::advance"); (Join_macro, "tokio::join!:arity2"); (Drop_value, "probe_done_tx"); (Await, "bare:server")];
    ul "cli/src/doctor.rs" "mcp_check_fails_required_missing_stdio_command" [(Async_test, "tokio::test"); (Await, "chain:mcp_check_from_servers")];
    ul "cli/src/doctor.rs" "mcp_check_skips_host_path_checks_for_remote_stdio" [(Async_test, "tokio::test"); (Await, "chain:mcp_check_from_servers")];
    ul "cli/src/doctor.rs" "mcp_check_validates_remote_stdio_cwd" [(Async_test, "tokio::test"); (Await, "chain:mcp_check_from_servers")];
    ul "cli/src/doctor.rs" "read_probe_file_rejects_unreadable_file" [];
    ul "cli/src/doctor.rs" "executable_path_exists_rejects_non_executable_file" [];
    ul "cli/src/doctor.rs" "should_enable_color_respects_terminal_inputs" [];
    ul "cli/src/doctor.rs" "terminal_check_dumb_requires_interactive_stream" [];
    ul "cli/src/doctor.rs" "terminal_check_warns_for_narrow_terminal" [];
    ul "cli/src/doctor.rs" "terminal_check_warns_for_declared_narrow_terminal" [];
    ul "cli/src/doctor.rs" "terminal_check_warns_for_non_utf8_locale" [];
    ul "cli/src/doctor.rs" "terminal_check_prioritizes_unreadable_terminfo_over_warnings" [];
    ul "cli/src/doctor.rs" "terminal_check_reports_remote_indicators_as_present_only" [];
    ul "cli/src/doctor.rs" "terminal_check_includes_windows_console_details" [];
    ul "cli/src/doctor.rs" "terminal_check_allows_missing_tmux_details" [];
    ul "cli/src/doctor.rs" "color_output_summary_reports_disabled_reasons" [];
    ul "cli/src/exec_args_tests.rs" "exec_help_documents_cyber_access_program" [];
    ul "cli/src/exec_server_args_tests.rs" "exec_server_help_documents_remote_options" [];
    ul "cli/src/login.rs" "config_server_device_code_prompt_shows_verification_url_and_code" [];
    ul "cli/src/login.rs" "logout_config_server_rejects_an_in_progress_first_login" [(Async_test, "tokio::test"); (Await, "chain:build"); (Await, "chain:codex_app_server::in_process::EmbeddedNetworkPolicy::load"); (Await, "chain:codex_cloud_config::managed_config_auth_manager"); (Await, "chain:logout_config_server")];
    ul "cli/src/login.rs" "logout_config_server_respects_local_network_policy" [(Async_test, "tokio::test"); (Listener_bind, "TcpListener:127.0.0.1:0"); (Set_nonblocking, "listener:true"); (Await, "chain:build"); (Await, "chain:logout_config_server"); (Stream_accept, "neg:listener")];
    ul "cli/src/login.rs" "clears_existing_auth_before_login" [(Async_test, "tokio::test"); (Await, "chain:clear_existing_auth_before_login")];
    ul "cli/src/login.rs" "formats_long_key" [];
    ul "cli/src/login.rs" "short_key_returns_stars" [];
    ul "cli/src/login_status_tests.rs" "workload_identity_status_shows_chatgpt_principal_workspace_and_email" [];
    ul "cli/src/login_status_tests.rs" "workload_identity_status_shows_chatgpt_identity_without_email" [];
    ul "cli/src/login_status_tests.rs" "workload_identity_status_shows_api_service_account_and_project" [];
    ul "cli/src/login_storage_tests.rs" "login_default_filter_records_sanitized_storage_fallback" [];
    ul "cli/src/login_storage_tests.rs" "login_storage_error_displays_context_and_cause" [];
    ul "cli/src/main.rs" "interactive_tui_future_stays_bounded" [];
    ul "cli/src/main.rs" "windows_update_command_resolution_ignores_relative_path_entries" [];
    ul "cli/src/main.rs" "updater_http_client_factory_honors_respect_system_proxy" [(Async_test, "tokio::test"); (Await, "chain:build")];
    ul "cli/src/main.rs" "updater_http_client_factory_propagates_config_errors" [];
    ul "cli/src/main.rs" "updater_http_client_factory_enforces_application_requirements" [(Async_test, "tokio::test"); (Await, "chain:build")];
    ul "cli/src/main.rs" "profile_loader_overrides_use_explicit_codex_home" [];
    ul "cli/src/main.rs" "profile_v2_is_rejected_for_config_management_subcommands" [];
    ul "cli/src/main.rs" "profile_v2_is_allowed_for_runtime_subcommands" [];
    ul "cli/src/main.rs" "import_remains_an_interactive_prompt" [];
    ul "cli/src/main.rs" "profile_v2_rejects_non_plain_names_at_parse_time" [];
    ul "cli/src/main.rs" "worktree_flag_supports_interactive_exec_and_explicit_fork_positions" [];
    ul "cli/src/main.rs" "worktree_flag_rejects_unsupported_session_and_management_commands" [];
    ul "cli/src/main.rs" "exec_resume_last_accepts_prompt_positional" [];
    ul "cli/src/main.rs" "exec_resume_accepts_output_flags_after_subcommand" [];
    ul "cli/src/main.rs" "dangerous_bypass_conflicts_with_approval_policy" [];
    ul "cli/src/main.rs" "approve_for_me_configures_interactive_mode" [];
    ul "cli/src/main.rs" "approve_for_me_help_explains_interactive_scope_and_hides_alias" [];
    ul "cli/src/main.rs" "approve_for_me_defaults_propagate_from_root_to_exec" [];
    ul "cli/src/main.rs" "later_exec_sandbox_partially_overrides_approve_for_me" [];
    ul "cli/src/main.rs" "later_approve_for_me_overrides_root_exec_sandbox" [];
    ul "cli/src/main.rs" "later_resume_approval_policy_partially_overrides_approve_for_me" [];
    ul "cli/src/main.rs" "approve_for_me_preserves_root_permissions_for_later_sessions" [];
    ul "cli/src/main.rs" "approve_for_me_conflicts_with_explicit_interactive_permissions" [];
    ul "cli/src/main.rs" "debug_prompt_input_parses_prompt_and_images" [];
    ul "cli/src/main.rs" "debug_models_parses_bundled_flag" [];
    ul "cli/src/main.rs" "responses_subcommand_is_not_registered" [];
    ul "cli/src/main.rs" "queue_help_lists_supported_options" [];
    ul "cli/src/main.rs" "tcp_tunnel_is_hidden_and_accepts_an_ssh_proxy_route" [];
    ul "cli/src/main.rs" "plugin_marketplace_help_uses_plugin_namespace" [];
    ul "cli/src/main.rs" "plugin_marketplace_add_parses_under_plugin" [];
    ul "cli/src/main.rs" "plugin_marketplace_upgrade_parses_under_plugin" [];
    ul "cli/src/main.rs" "plugin_add_parses_under_plugin" [];
    ul "cli/src/main.rs" "plugin_list_parses_under_plugin" [];
    ul "cli/src/main.rs" "plugin_remove_parses_under_plugin" [];
    ul "cli/src/main.rs" "update_parses_as_update_subcommand" [];
    ul "cli/src/main.rs" "archive_merges_scoped_tui_flags" [];
    ul "cli/src/main.rs" "delete_force_requires_uuid" [];
    ul "cli/src/main.rs" "sandbox_runs_launcher_executable" [];
    ul "cli/src/main.rs" "sandbox_uninstall_respects_command_separator" [];
    ul "cli/src/main.rs" "sandbox_parses_permission_profile" [];
    ul "cli/src/main.rs" "sandbox_parses_legacy_permissions_profile_alias" [];
    ul "cli/src/main.rs" "sandbox_help_only_shows_singular_permission_profile" [];
    ul "cli/src/main.rs" "sandbox_parses_permissions_profile_short_alias" [];
    ul "cli/src/main.rs" "sandbox_parses_config_profile" [];
    ul "cli/src/main.rs" "sandbox_rejects_explicit_profile_controls_without_profile" [];
    ul "cli/src/main.rs" "plugin_marketplace_remove_parses_under_plugin" [];
    ul "cli/src/main.rs" "marketplace_no_longer_parses_at_top_level" [];
    ul "cli/src/main.rs" "format_exit_messages_skips_zero_usage" [];
    ul "cli/src/main.rs" "format_exit_messages_preserves_auth_env_through_tui_runner" [];
    ul "cli/src/main.rs" "format_exit_messages_includes_session_id_without_resume_hint" [];
    ul "cli/src/main.rs" "format_exit_messages_includes_session_id_for_fatal_exit_without_resume_hint" [];
    ul "cli/src/main.rs" "format_exit_messages_includes_resume_hint_for_fatal_exit" [];
    ul "cli/src/main.rs" "format_exit_messages_includes_resume_hint_without_color" [];
    ul "cli/src/main.rs" "format_exit_messages_applies_color_when_enabled" [];
    ul "cli/src/main.rs" "format_exit_messages_names_picker_item_when_thread_has_name" [];
    ul "cli/src/main.rs" "format_exit_messages_colors_commands_and_thread_name" [];
    ul "cli/src/main.rs" "resume_model_flag_applies_when_no_root_flags" [];
    ul "cli/src/main.rs" "resume_and_fork_preserve_no_daemon" [];
    ul "cli/src/main.rs" "resume_and_fork_preserve_no_alt_screen" [];
    ul "cli/src/main.rs" "resume_picker_logic_none_and_not_last" [];
    ul "cli/src/main.rs" "resume_picker_logic_last" [];
    ul "cli/src/main.rs" "resume_last_accepts_prompt_positional" [];
    ul "cli/src/main.rs" "resume_last_rejects_explicit_session_and_prompt" [];
    ul "cli/src/main.rs" "resume_picker_logic_with_session_id" [];
    ul "cli/src/main.rs" "resume_with_session_id_accepts_prompt_positional" [];
    ul "cli/src/main.rs" "resume_all_flag_sets_show_all" [];
    ul "cli/src/main.rs" "resume_include_non_interactive_flag_sets_source_filter_override" [];
    ul "cli/src/main.rs" "resume_merges_option_flags" [];
    ul "cli/src/main.rs" "resume_merges_dangerously_bypass_flag" [];
    ul "cli/src/main.rs" "resume_merges_bypass_hook_trust_flag" [];
    ul "cli/src/main.rs" "fork_picker_logic_none_and_not_last" [];
    ul "cli/src/main.rs" "fork_picker_logic_last" [];
    ul "cli/src/main.rs" "fork_last_accepts_prompt_positional" [];
    ul "cli/src/main.rs" "fork_last_rejects_explicit_session_and_prompt" [];
    ul "cli/src/main.rs" "fork_picker_logic_with_session_id" [];
    ul "cli/src/main.rs" "fork_with_session_id_accepts_prompt_positional" [];
    ul "cli/src/main.rs" "fork_all_flag_sets_show_all" [];
    ul "cli/src/main.rs" "app_server_analytics_default_disabled_without_flag" [];
    ul "cli/src/main.rs" "app_server_remote_control_startup_flag_enables_remote_control" [];
    ul "cli/src/main.rs" "app_server_analytics_default_enabled_with_flag" [];
    ul "cli/src/main.rs" "strict_config_parses_for_supported_commands" [];
    ul "cli/src/main.rs" "exec_server_forward_parses_shared_remote_options" [];
    ul "cli/src/main.rs" "exec_server_forward_requires_registration_and_destination" [];
    ul "cli/src/main.rs" "root_strict_config_is_supported_for_exec_server" [];
    ul "cli/src/main.rs" "root_strict_config_is_rejected_for_unsupported_subcommands" [];
    ul "cli/src/main.rs" "app_server_subcommands_reject_strict_config" [];
    ul "cli/src/main.rs" "reject_remote_flag_for_remote_control" [];
    ul "cli/src/main.rs" "remote_control_pair_parses" [];
    ul "cli/src/main.rs" "remote_flag_parses_for_interactive_root" [];
    ul "cli/src/main.rs" "remote_auth_token_env_flag_parses_for_interactive_root" [];
    ul "cli/src/main.rs" "remote_flag_parses_for_resume_subcommand" [];
    ul "cli/src/main.rs" "agents_subcommand_accepts_remote_session_options" [];
    ul "cli/src/main.rs" "reject_remote_mode_for_non_interactive_subcommands" [];
    ul "cli/src/main.rs" "reject_remote_auth_token_env_for_non_interactive_subcommands" [];
    ul "cli/src/main.rs" "reject_remote_auth_token_env_for_app_server_generate_internal_json_schema" [];
    ul "cli/src/main.rs" "app_server_grpc_code_mode_host_url_parses_independently_of_listen_transport" [];
    ul "cli/src/main.rs" "app_server_rejects_invalid_code_mode_host_urls" [];
    ul "cli/src/main.rs" "app_server_listen_websocket_url_parses" [];
    ul "cli/src/main.rs" "app_server_listen_stdio_url_parses" [];
    ul "cli/src/main.rs" "app_server_stdio_flag_parses" [];
    ul "cli/src/main.rs" "app_server_stdio_flag_conflicts_with_listen" [];
    ul "cli/src/main.rs" "app_server_listen_unix_socket_url_parses" [];
    ul "cli/src/main.rs" "app_server_listen_unix_socket_path_parses" [];
    ul "cli/src/main.rs" "app_server_listen_off_parses" [];
    ul "cli/src/main.rs" "app_server_listen_invalid_url_fails_to_parse" [];
    ul "cli/src/main.rs" "app_server_proxy_subcommand_parses" [];
    ul "cli/src/main.rs" "app_server_daemon_subcommands_parse" [];
    ul "cli/src/main.rs" "app_server_proxy_sock_path_parses" [];
    ul "cli/src/main.rs" "reject_remote_auth_token_env_for_app_server_proxy" [];
    ul "cli/src/main.rs" "reject_remote_auth_token_env_for_app_server_version" [];
    ul "cli/src/main.rs" "app_server_capability_token_flags_parse" [];
    ul "cli/src/main.rs" "app_server_signed_bearer_flags_parse" [];
    ul "cli/src/main.rs" "app_server_rejects_removed_insecure_non_loopback_flag" [];
    ul "cli/src/main.rs" "features_enable_parses_feature_name" [];
    ul "cli/src/main.rs" "features_disable_parses_feature_name" [];
    ul "cli/src/main.rs" "feature_toggles_known_features_generate_overrides" [];
    ul "cli/src/main.rs" "feature_toggles_accept_legacy_linux_sandbox_flag" [];
    ul "cli/src/main.rs" "feature_toggles_accept_removed_image_detail_original_flag" [];
    ul "cli/src/main.rs" "feature_toggles_accept_removed_enable_fanout_flag" [];
    ul "cli/src/main.rs" "feature_toggles_accept_removed_item_ids_flag" [];
    ul "cli/src/main.rs" "feature_toggles_unknown_feature_errors" [];
    ul "cli/src/main.rs" "strict_config_with_unknown_enable_errors" [];
    ul "cli/src/main.rs" "strict_config_with_unknown_disable_errors" [];
    ul "cli/src/main.rs" "strict_config_with_compound_enable_errors" [];
    ul "cli/src/marketplace_cmd.rs" "sparse_paths_parse_before_or_after_source" [];
    ul "cli/src/marketplace_cmd.rs" "upgrade_subcommand_parses_optional_marketplace_name" [];
    ul "cli/src/marketplace_cmd.rs" "remove_subcommand_parses_marketplace_name" [];
    ul "cli/src/mcp_cmd_tests.rs" "oauth_client_secret_is_redacted_in_parsed_command_debug" [];
    ul "cli/src/mcp_cmd_tests.rs" "oauth_client_secret_requires_url_and_client_id_without_disclosure" [];
    ul "cli/src/mcp_cmd_tests.rs" "unrelated_edits_leave_admin_helper_grants_in_system_config" [(Async_test, "tokio::test"); (Await, "chain:isolated_test_home"); (Await, "chain:run")];
    ul "cli/src/mcp_cmd_tests.rs" "application_network_mcp_add_denies_initial_oauth_discovery_before_connect" [(Async_test, "tokio::test"); (Await, "chain:isolated_test_home"); (Listener_bind, "std::net::TcpListener:127.0.0.1:0"); (Set_nonblocking, "listener:true"); (Await, "chain:config_with_application_network"); (Timeout_future, "tokio::time::timeout:secs:5"); (Await, "chain:tokio::time::timeout"); (Stream_accept, "neg:listener")];
    ul "cli/src/mcp_cmd_tests.rs" "application_network_mcp_add_discovers_when_policy_is_disabled" [(Async_test, "tokio::test"); (Await, "chain:isolated_test_home"); (Await, "chain:wiremock::MockServer::start"); (Await, "chain:mount"); (Await, "chain:config_with_application_network"); (Timeout_future, "tokio::time::timeout:secs:5"); (Await, "chain:tokio::time::timeout"); (Await, "chain:received_requests")];
    ul "cli/src/mcp_cmd_tests.rs" "application_network_mcp_login_denies_even_an_allowed_mcp_server" [(Async_test, "tokio::test"); (Await, "chain:isolated_test_home"); (Listener_bind, "std::net::TcpListener:127.0.0.1:0"); (Set_nonblocking, "listener:true"); (Await, "chain:config_with_application_network"); (Timeout_future, "tokio::time::timeout:secs:5"); (Await, "chain:tokio::time::timeout"); (Stream_accept, "neg:listener")];
    ul "cli/src/mcp_cmd_tests.rs" "application_network_loader_denies_unlisted_destination_before_connect" [(Async_test, "tokio::test"); (Await, "chain:isolated_test_home"); (Listener_bind, "std::net::TcpListener:127.0.0.1:0"); (Set_nonblocking, "listener:true"); (Await, "chain:config_with_application_network"); (Timeout_future, "timeout:secs:2"); (Await, "chain:timeout"); (Stream_accept, "neg:listener")];
    ul "cli/src/mcp_cmd_tests.rs" "application_network_loader_allows_listed_https_destination_to_connect" [(Async_test, "tokio::test"); (Await, "chain:isolated_test_home"); (Listener_bind, "tokio::net::TcpListener:127.0.0.1:0"); (Await, "chain:tokio::net::TcpListener::bind"); (Await, "chain:config_with_application_network"); (Timeout_future, "timeout:secs:10"); (Join_macro, "tokio::join!:arity2"); (Stream_accept, "pos:listener"); (Await, "chain:accept"); (Drop_value, "stream"); (Await, "chain:timeout")];
    ul "cli/src/mcp_cmd_tests.rs" "application_network_loader_rejects_malformed_managed_policy" [(Async_test, "tokio::test"); (Await, "chain:isolated_test_home"); (Await, "chain:config_with_application_network")];
    ul "cli/src/mcp_login_tests.rs" "callback_line_accepts_crlf_and_eof_after_input" [];
    ul "cli/src/mcp_login_tests.rs" "callback_line_is_bounded_and_does_not_expose_input_in_errors" [];
    ul "cli/src/plugin_cmd_tests.rs" "plugin_list_treats_broken_pipe_as_success" [];
    ul "cli/src/plugin_cmd_tests.rs" "plugin_list_preserves_other_output_errors" [];
    ul "cli/src/remote_control_cmd.rs" "remote_control_human_start_messages_use_server_name" [];
    ul "cli/src/remote_control_cmd.rs" "remote_control_human_lines_include_foreground_stop_hint_only" [];
    ul "cli/src/remote_control_cmd.rs" "daemon_app_server_human_lines_include_path_and_version" [];
    ul "cli/src/remote_control_cmd.rs" "remote_control_json_output_marks_foreground_or_daemon" [];
    ul "cli/src/remote_control_cmd.rs" "remote_control_daemon_json_rejects_unstartable_status" [];
    ul "cli/src/remote_control_cmd.rs" "remote_control_pairing_human_output_labels_the_manual_code" [];
    ul "cli/src/remote_control_cmd.rs" "remote_control_pairing_json_output_preserves_pairing_artifacts" [];
    ul "cli/src/remote_control_cmd.rs" "remote_control_pairing_human_output_requires_manual_code" [];
    ul "cli/src/remote_control_cmd.rs" "foreground_wait_aborts_app_server_on_stop_signal" [(Async_test, "tokio::test"); (Spawn_task, "tokio::spawn:pending"); (Channel_new, "tokio::sync::watch::channel"); (Channel_send, "stop_tx"); (Timeout_future, "tokio::time::timeout:secs:1"); (Await, "chain:tokio::time::timeout")];
    ul "cli/src/remote_control_cmd.rs" "foreground_start_wait_stops_before_ready" [(Async_test, "tokio::test"); (Spawn_task, "tokio::spawn:pending"); (Channel_new, "tokio::sync::watch::channel"); (Channel_send, "stop_tx"); (Timeout_future, "tokio::time::timeout:secs:1"); (Await, "chain:tokio::time::timeout"); (Abort_task, "app_server_task"); (Await, "bare:app_server_task")];
    ul "cli/src/remote_control_cmd.rs" "foreground_start_wait_reports_app_server_exit_before_ready" [(Async_test, "tokio::test"); (Spawn_task, "tokio::spawn:async"); (Channel_new, "tokio::sync::watch::channel"); (Timeout_future, "tokio::time::timeout:secs:1"); (Await, "chain:tokio::time::timeout")];
    ul "cli/src/sandbox_setup.rs" "parses_managed_user_identity" [];
    ul "cli/src/sandbox_setup.rs" "requires_explicit_user_identity" [];
    ul "cli/src/sandbox_setup.rs" "requires_codex_home_for_managed_user" [];
    ul "cli/src/sandbox_setup.rs" "parses_setup_from_sandbox_command_args" [];
    ul "cli/src/sandbox_setup.rs" "ignores_non_setup_sandbox_command_args" [];
    ul "cli/src/wsl_paths.rs" "win_to_wsl_basic" [];
    ul "cli/src/wsl_paths.rs" "normalize_is_noop_on_unix_paths" [];
    ul "cli/src/bin/logs_client.rs" "log_level_threshold_includes_more_severe_levels" [];
    ul "cli/src/bin/logs_client.rs" "log_level_rejects_aliases_and_unknown_values" [];
    ul "cli/src/bin/logs_client.rs" "log_level_accepts_canonical_values_case_insensitively" [];
    ul "cli/src/bin/logs_client.rs" "direct_db_skips_codex_home_config" [(Async_test, "tokio::test"); (Await, "chain:resolve_sqlite_config")];
    ul "cli/src/bin/logs_client.rs" "direct_db_preserves_non_utf8_path" [(Async_test, "tokio::test"); (Await, "chain:resolve_sqlite_config")];
    ul "cli/src/debug_sandbox/cloud_config_tests.rs" "sandbox_fetches_managed_profile_only_when_local_policy_allows_backend" [(Async_test, "tokio::test"); (Await, "chain:MockServer::start"); (Await, "chain:mount"); (Await, "chain:bootstrap_cloud_config_bundle"); (Await, "chain:bootstrap"); (Await, "chain:get"); (Await, "chain:received_requests"); (Await, "chain:bootstrap"); (Await, "chain:load_debug_sandbox_config_with_codex_home"); (Await, "chain:verify")];
    ul "cli/src/debug_sandbox/cloud_config_tests.rs" "sandbox_state_skips_cloud_bootstrap" [(Async_test, "tokio::test"); (Await, "chain:bootstrap_cloud_config_bundle")];
    ul "cli/src/debug_sandbox/pid_tracker.rs" "pid_is_alive_detects_current_process" [(Pid_probe, "std::process::id"); (Pid_probe, "pid_is_alive")];
    ul "cli/src/debug_sandbox/pid_tracker.rs" "list_child_pids_includes_spawned_child" [(Command_new, "Command:/bin/sleep"); (Arg_config, "arg"); (Stdio_config, "stdin:null"); (Spawn_process, "chain:stdin"); (Pid_probe, "child.id"); (Pid_probe, "std::process::id"); (Sleep_thread, "std::thread::sleep:millis:10"); (Kill_process, "child"); (Wait_process, "child")];
    ul "cli/src/debug_sandbox/pid_tracker.rs" "pid_tracker_collects_spawned_children" [(Async_test, "tokio::test"); (Pid_probe, "std::process::id"); (Command_new, "Command:/bin/sleep"); (Arg_config, "arg"); (Stdio_config, "stdin:null"); (Spawn_process, "chain:stdin"); (Pid_probe, "child.id"); (Pid_probe, "std::process::id"); (Wait_process, "child"); (Await, "chain:stop")];
    ul "cli/src/debug_sandbox/pid_tracker.rs" "pid_tracker_collects_bash_subshell_descendants" [(Async_test, "tokio::test"); (Pid_probe, "std::process::id"); (Command_new, "Command:/bin/bash"); (Arg_config, "arg"); (Arg_config, "arg"); (Stdio_config, "stdin:null"); (Stdio_config, "stdout:piped"); (Stdio_config, "stderr:null"); (Spawn_process, "chain:stderr"); (Wait_with_output, "child"); (Await, "chain:stop")];
    ul "cli/src/desktop_app/mac.rs" "finds_chatgpt_app_with_codex_bundle_identifier" [];
    ul "cli/src/desktop_app/mac.rs" "ignores_classic_chatgpt_app" [];
    ul "cli/src/desktop_app/mac.rs" "rejects_unsigned_app_with_codex_bundle_identifier" [(Async_test, "tokio::test"); (Await, "chain:verify_codex_app_bundle")];
    ul "cli/src/desktop_app/mac.rs" "rejects_valid_signature_without_openai_signing_identity" [(Async_test, "tokio::test"); (Command_new, "std::process::Command:/usr/bin/codesign"); (Arg_config, "args"); (Arg_config, "arg"); (Run_status, "chain:arg"); (Command_new, "std::process::Command:/usr/bin/codesign"); (Arg_config, "args"); (Arg_config, "arg"); (Run_status, "chain:arg"); (Await, "chain:verify_codex_app_bundle")];
    ul "cli/src/desktop_app/mac.rs" "refuses_to_launch_unsigned_existing_codex_app" [(Async_test, "tokio::test"); (Await, "chain:open_codex_app")];
    ul "cli/src/desktop_app/mac.rs" "parses_mount_point_from_tab_separated_hdiutil_output" [];
    ul "cli/src/desktop_app/mac.rs" "parses_mount_point_with_spaces" [];
    ul "cli/src/desktop_app/mac.rs" "codex_new_thread_url_encodes_workspace_path" [];
    ul "cli/src/desktop_app/windows.rs" "display_workspace_path_removes_windows_extended_prefix" [];
    ul "cli/src/desktop_app/windows.rs" "display_workspace_path_preserves_unc_prefix" [];
    ul "cli/src/desktop_app/windows.rs" "display_workspace_path_leaves_regular_paths_unchanged" [];
    ul "cli/src/desktop_app/windows.rs" "codex_new_thread_url_encodes_windows_workspace_path" [];
    ul "cli/src/desktop_app/windows.rs" "codex_new_thread_url_preserves_verbatim_workspace_path" [];
    ul "cli/src/doctor/auth_tests.rs" "auth_check_reports_authenticated_workload_identity_without_stored_credentials" [(Async_test, "tokio::test"); (Await, "chain:build")];
    ul "cli/src/doctor/background.rs" "not_running_background_server_stays_ok_without_version" [(Async_test, "tokio::test"); (Await, "chain:test_config"); (Await, "chain:background_server_check")];
    ul "cli/src/doctor/background.rs" "running_background_server_reports_app_server_version" [];
    ul "cli/src/doctor/background.rs" "failed_version_probe_reports_unavailable" [(Async_test, "tokio::test"); (Await, "chain:test_config"); (Await, "chain:background_server_check")];
    ul "cli/src/doctor/background.rs" "configured_updates_and_missing_updater_record_are_visible" [(Async_test, "tokio::test"); (Await, "chain:test_config"); (Await, "chain:background_server_check")];
    ul "cli/src/doctor/background.rs" "invalid_settings_are_not_reported_as_effective" [];
    ul "cli/src/doctor/desktop_tests.rs" "current_desktop_session_reports_the_latest_local_handshake" [];
    ul "cli/src/doctor/desktop_tests.rs" "failed_handshake_does_not_expose_sensitive_log_fields" [];
    ul "cli/src/doctor/desktop_tests.rs" "handshake_failure_in_the_middle_of_a_log_segment_is_detected" [];
    ul "cli/src/doctor/desktop_tests.rs" "stopped_desktop_does_not_report_a_failure" [];
    ul "cli/src/doctor/disk_tests.rs" "disk_capacity_is_reported_without_loaded_configuration" [];
    ul "cli/src/doctor/disk_tests.rs" "disk_capacity_thresholds_produce_complete_diagnostics" [];
    ul "cli/src/doctor/disk_tests.rs" "disk_measurement_errors_produce_complete_warning_diagnostics" [];
    ul "cli/src/doctor/disk_tests.rs" "nonexistent_relative_codex_home_uses_current_directory_capacity" [];
    ul "cli/src/doctor/filesystem_paths_tests.rs" "deduplicates_literal_paths_without_expanding_globs_or_special_paths" [];
    ul "cli/src/doctor/filesystem_paths_tests.rs" "attributes_paths_inherited_through_managed_profiles_to_their_config_layer" [(Async_test, "tokio::test"); (Await, "chain:build"); (Await, "chain:super::check")];
    ul "cli/src/doctor/filesystem_paths_tests.rs" "returns_when_a_probe_process_does_not_exit" [(Async_test, "tokio::test"); (Command_new, "Command:current_exe"); (Arg_config, "args"); (Instant_now, "Instant::now"); (Await, "chain:probe"); (Elapsed_probe, "started")];
    ul "cli/src/doctor/filesystem_paths_tests.rs" "blocked_probe_fixture" [(Sleep_thread, "std::thread::sleep:secs:30")];
    ul "cli/src/doctor/filesystem_paths_tests.rs" "attributes_home_relative_subtree_paths_to_their_config_layer" [(Async_test, "tokio::test"); (Await, "chain:build")];
    ul "cli/src/doctor/filesystem_paths_tests.rs" "excludes_scoped_origins_replaced_by_a_scalar_grant" [(Async_test, "tokio::test"); (Await, "chain:build")];
    ul "cli/src/doctor/git.rs" "warns_when_git_repo_has_no_git_executable" [];
    ul "cli/src/doctor/git.rs" "reports_git_candidates_and_repo_metadata" [];
    ul "cli/src/doctor/network_tests.rs" "provider_reachability_rejects_proxy_authentication_challenges" [(Async_test, "tokio::test"); (Await, "chain:MockServer::start"); (Await, "chain:mount"); (Await, "chain:provider_reachability_check")];
    ul "cli/src/doctor/output.rs" "render_human_report_includes_details_by_default_without_color" [];
    ul "cli/src/doctor/output.rs" "render_human_report_snapshot_covers_environment_rows" [];
    ul "cli/src/doctor/output.rs" "render_human_report_supports_summary_output_without_color" [];
    ul "cli/src/doctor/output.rs" "render_human_report_includes_threads_row_in_environment" [];
    ul "cli/src/doctor/output.rs" "render_human_report_includes_memories_db_in_state_health_summary" [];
    ul "cli/src/doctor/output.rs" "render_human_report_supports_ascii_output" [];
    ul "cli/src/doctor/output.rs" "render_human_report_includes_redacted_details" [];
    ul "cli/src/doctor/output.rs" "render_human_report_explains_terminal_warning_issue" [];
    ul "cli/src/doctor/output.rs" "render_human_report_promotes_notes_without_changing_statuses" [];
    ul "cli/src/doctor/output.rs" "render_human_report_expands_feature_flags_with_all" [];
    ul "cli/src/doctor/output.rs" "detail_value_colors_inline_statuses_and_low_signal_values" [];
    ul "cli/src/doctor/output.rs" "update_note_emphasizes_available_version_and_dims_context" [];
    ul "cli/src/doctor/output.rs" "redact_detail_distinguishes_database_paths_from_field_labels" [];
    ul "cli/src/doctor/output.rs" "redact_detail_sanitizes_urls" [];
    ul "cli/src/doctor/output.rs" "redact_detail_sanitizes_secret_url_path_segments" [];
    ul "cli/src/doctor/output.rs" "redact_detail_preserves_env_var_names" [];
    ul "cli/src/doctor/output.rs" "redact_detail_preserves_missing_env_diagnostics" [];
    ul "cli/src/doctor/output.rs" "missing_env_diagnostics_in_json_and_text" [];
    ul "cli/src/doctor/output.rs" "redact_detail_preserves_secret_presence_booleans" [];
    ul "cli/src/doctor/output.rs" "render_human_report_can_emit_color" [];
    ul "cli/src/doctor/output.rs" "copyable_items_use_check_status" [];
    ul "cli/src/doctor/progress.rs" "progress_is_quiet_for_json" [];
    ul "cli/src/doctor/progress.rs" "progress_is_quiet_for_non_tty" [];
    ul "cli/src/doctor/progress.rs" "progress_is_quiet_for_dumb_terminal" [];
    ul "cli/src/doctor/progress.rs" "progress_is_shown_for_human_tty_output" [];
    ul "cli/src/doctor/sandbox_tests.rs" "reports_missing_linux_sandbox_helper" [(Async_test, "tokio::test"); (Await, "chain:build")];
    ul "cli/src/doctor/sandbox_tests.rs" "reports_refresh_failure_after_setup_completed" [(Async_test, "tokio::test"); (Await, "chain:build")];
    ul "cli/src/doctor/sandbox_tests.rs" "rejects_oversized_setup_failure_reports" [(Async_test, "tokio::test"); (Await, "chain:build")];
    ul "cli/src/doctor/sandbox_tests.rs" "reports_malformed_setup_failure_reports" [(Async_test, "tokio::test"); (Await, "chain:build")];
    ul "cli/src/doctor/security_tests.rs" "no_endpoint_products_require_no_remediation" [];
    ul "cli/src/doctor/security_tests.rs" "unavailable_endpoint_inspection_does_not_require_remediation" [];
    ul "cli/src/doctor/security_tests.rs" "each_endpoint_product_requires_vendor_specific_app_exclusions" [];
    ul "cli/src/doctor/security_tests.rs" "multiple_endpoint_products_each_get_distinct_guidance" [];
    ul "cli/src/doctor/security_tests.rs" "endpoint_product_guidance_preserves_structured_json_contract" [];
    ul "cli/src/doctor/security_tests.rs" "detected_products_preserve_partial_inspection_visibility" [];
    ul "cli/src/doctor/system.rs" "system_check_reports_os_language_locale_editor_and_pager_env" [];
    ul "cli/src/doctor/system.rs" "system_check_handles_missing_os_language" [];
    ul "cli/src/doctor/thread_inventory.rs" "thread_inventory_check_ok_when_rollouts_match_db" [(Async_test, "tokio::test"); (Await, "chain:Fixture::new"); (Await, "chain:insert_thread_row"); (Await, "chain:insert_thread_row"); (Await, "chain:thread_inventory_check_for_roots")];
    ul "cli/src/doctor/thread_inventory.rs" "thread_inventory_check_warns_for_missing_stale_and_mismatched_rows" [(Async_test, "tokio::test"); (Await, "chain:Fixture::new"); (Await, "chain:insert_thread_row"); (Await, "chain:insert_thread_row"); (Await, "chain:thread_inventory_check_for_roots")];
    ul "cli/src/doctor/thread_inventory.rs" "thread_inventory_check_uses_metadata_id_when_filename_and_db_disagree" [(Async_test, "tokio::test"); (Await, "chain:Fixture::new"); (Await, "chain:insert_thread_row"); (Await, "chain:thread_inventory_check_for_roots")];
    ul "cli/src/doctor/thread_inventory.rs" "thread_inventory_check_ignores_invalid_utf8_after_session_metadata" [(Async_test, "tokio::test"); (Await, "chain:Fixture::new"); (Await, "chain:insert_thread_row"); (Await, "chain:thread_inventory_check_for_roots")];
    ul "cli/src/doctor/thread_inventory.rs" "thread_inventory_check_matches_compressed_rollouts_to_canonical_db_paths" [(Async_test, "tokio::test"); (Await, "chain:Fixture::new"); (Await, "chain:insert_thread_row"); (Await, "chain:insert_thread_row"); (Await, "chain:thread_inventory_check_for_roots")];
    ul "cli/src/doctor/thread_inventory.rs" "thread_inventory_check_prefers_plain_rollout_over_compressed_sibling" [(Async_test, "tokio::test"); (Await, "chain:Fixture::new"); (Await, "chain:insert_thread_row"); (Await, "chain:thread_inventory_check_for_roots")];
    ul "cli/src/doctor/thread_inventory.rs" "thread_inventory_check_uses_compressed_metadata_id_and_legacy_filename_fallback" [(Async_test, "tokio::test"); (Await, "chain:Fixture::new"); (Await, "chain:insert_thread_row"); (Await, "chain:insert_thread_row"); (Await, "chain:thread_inventory_check_for_roots")];
    ul "cli/src/doctor/thread_inventory.rs" "thread_inventory_check_reports_corrupt_compressed_rollout_without_stale_row" [(Async_test, "tokio::test"); (Await, "chain:Fixture::new"); (Await, "chain:insert_thread_row"); (Await, "chain:thread_inventory_check_for_roots")];
    ul "cli/src/doctor/thread_inventory.rs" "thread_inventory_check_ignores_compression_temp_files" [(Async_test, "tokio::test"); (Await, "chain:Fixture::new"); (Await, "chain:thread_inventory_check_for_roots")];
    ul "cli/src/doctor/thread_inventory.rs" "thread_id_from_rollout_falls_back_for_legacy_non_meta_record" [(Async_test, "tokio::test"); (Await, "chain:thread_id_from_rollout"); (Await, "chain:thread_id_from_rollout")];
    ul "cli/src/doctor/thread_inventory.rs" "thread_id_from_rollout_uses_metadata_after_pre_header_record" [(Async_test, "tokio::test"); (Await, "chain:Fixture::new"); (Await, "chain:thread_id_from_rollout")];
    ul "cli/src/doctor/thread_inventory.rs" "thread_id_from_rollout_uses_metadata_at_header_line_limit" [(Async_test, "tokio::test"); (Await, "chain:Fixture::new"); (Await, "chain:thread_id_from_rollout")];
    ul "cli/src/doctor/thread_inventory.rs" "thread_id_from_rollout_stops_after_legacy_header_line_limit" [(Async_test, "tokio::test"); (Await, "chain:thread_id_from_rollout")];
    ul "cli/src/doctor/thread_inventory.rs" "thread_id_from_rollout_rejects_unusable_headers" [(Async_test, "tokio::test"); (Await, "chain:thread_id_from_rollout")];
    ul "cli/src/doctor/thread_inventory.rs" "source_category_coarsens_structured_sources" [];
    ul "cli/src/doctor/thread_inventory.rs" "count_summary_caps_distinct_values" [];
    ul "cli/src/doctor/title.rs" "terminal_title_reports_default_items_and_git_project_name" [];
    ul "cli/src/doctor/title.rs" "terminal_title_reports_disabled_configuration" [];
    ul "cli/src/doctor/title.rs" "terminal_title_reports_project_config_fallback" [];
    ul "cli/src/doctor/title.rs" "terminal_title_accepts_configured_items" [];
    ul "cli/src/doctor/title.rs" "terminal_title_omits_project_when_project_item_is_not_selected" [];
    ul "cli/src/doctor/title.rs" "terminal_title_warns_for_invalid_configured_items" [];
    ul "cli/src/doctor/title.rs" "terminal_title_warns_when_all_configured_items_are_invalid" [];
    ul "cli/src/doctor/title.rs" "terminal_title_project_value_uses_tui_truncation_shape" [];
    ul "cli/src/doctor/updates.rs" "version_http_probe_decodes_json_and_rejects_invalid_responses" [(Async_test, "tokio::test"); (Await, "chain:MockServer::start"); (Await, "chain:mount"); (Await, "chain:?")];
    ul "cli/src/doctor/updates.rs" "macos_update_probe_uses_the_persisted_production_appcast_feed" [];
    ul "cli/src/doctor/updates.rs" "macos_staged_updates_require_a_newer_matching_extracted_bundle" [(Async_test, "tokio::test"); (Await, "chain:latest_macos_staged_build"); (Await, "chain:latest_macos_staged_build")];
    ul "cli/src/doctor/updates.rs" "windows_store_updates_compare_all_four_production_build_components" [];
    ul "cli/src/doctor/updates.rs" "is_newer_compares_plain_semver" [];
    ul "cli/src/doctor/updates.rs" "update_action_labels_install_contexts" [];
    ul "cli/src/doctor/windows_dev_drive_tests.rs" "the_windows_system_volume_is_not_a_dev_drive" [];
    ul "cli/src/doctor/desktop/macos_security_tests.rs" "only_matching_enforced_apple_security_events_are_failures" [];
    ul "cli/src/doctor/desktop/macos_security_tests.rs" "gatekeeper_failures_require_actionable_security_evidence" [];
    ul "cli/src/doctor/desktop/macos_security_tests.rs" "exhaustion_and_unavailable_history_have_actionable_warnings" [];
    ul "cli/src/doctor/desktop/windows_security_tests.rs" "an_unavailable_reader_is_not_reported_as_clean" [(Async_test, "tokio::test"); (Await, "chain:super::collect")];
    ul "cli/src/doctor/desktop/windows_security_tests.rs" "every_source_distinguishes_audits_from_blocks" [];
    ul "cli/src/doctor/desktop/windows_security_tests.rs" "defender_distinguishes_detection_and_remediation" [];
    ul "cli/src/doctor/desktop/windows_security_tests.rs" "only_trusted_codex_executables_are_reported" [];
    ul "cli/src/doctor/desktop/windows_security_tests.rs" "evidence_is_bounded_redacted_and_correctly_classified" [];
    ul "exec/src/cli_tests.rs" "cloud_exec_rejects_unsupported_options_before_starting_a_thread" [];
    ul "exec/src/cli_tests.rs" "cloud_exec_keeps_explicit_effort_out_of_config_overrides" [];
    ul "exec/src/cli_tests.rs" "resume_parses_prompt_after_global_flags" [];
    ul "exec/src/cli_tests.rs" "resume_accepts_output_flags_after_subcommand" [];
    ul "exec/src/cli_tests.rs" "fork_parses_prompt_after_global_flags" [];
    ul "exec/src/cli_tests.rs" "parses_config_isolation_flags" [];
    ul "exec/src/cli_tests.rs" "approve_for_me_flag_applies_to_resume_when_passed_at_exec_root" [];
    ul "exec/src/cli_tests.rs" "approve_for_me_flag_conflicts_with_other_sandbox_modes" [];
    ul "exec/src/cli_tests.rs" "worktree_flag_is_accepted_after_fork_subcommand" [];
    ul "exec/src/cli_tests.rs" "worktree_flag_is_accepted_before_fork_subcommand" [];
    ul "exec/src/cli_tests.rs" "prompt_options_require_a_local_exec_prompt_resume_or_fork" [];
    ul "exec/src/cli_tests.rs" "reviewer_option_rejects_the_auto_review_preset" [];
    ul "exec/src/cli_tests.rs" "subagent_preference_follows_the_last_flag_on_local_prompts" [];
    ul "exec/src/cli_tests.rs" "subagent_flags_require_a_fresh_local_exec_prompt" [];
    ul "exec/src/event_processor_with_human_output_tests.rs" "mcp_progress_prints_changed_messages_for_active_calls" [(Command_new, "std::process::Command:current_exe"); (Arg_config, "args"); (Run_output, "chain:env")];
    ul "exec/src/event_processor_with_human_output_tests.rs" "turn_diff_notifications_render_only_changes" [(Command_new, "std::process::Command:current_exe"); (Arg_config, "args"); (Run_output, "chain:env")];
    ul "exec/src/event_processor_with_human_output_tests.rs" "suppresses_final_stdout_message_when_both_streams_are_terminals" [];
    ul "exec/src/event_processor_with_human_output_tests.rs" "prints_final_stdout_message_when_stdout_is_not_terminal" [];
    ul "exec/src/event_processor_with_human_output_tests.rs" "prints_final_stdout_message_when_stderr_is_not_terminal" [];
    ul "exec/src/event_processor_with_human_output_tests.rs" "suppresses_final_stdout_message_when_missing" [];
    ul "exec/src/event_processor_with_human_output_tests.rs" "prints_final_tty_message_when_not_yet_rendered" [];
    ul "exec/src/event_processor_with_human_output_tests.rs" "suppresses_final_tty_message_when_already_rendered" [];
    ul "exec/src/event_processor_with_human_output_tests.rs" "reasoning_text_prefers_summary_when_raw_reasoning_is_hidden" [];
    ul "exec/src/event_processor_with_human_output_tests.rs" "reasoning_text_uses_raw_content_when_enabled" [];
    ul "exec/src/event_processor_with_human_output_tests.rs" "summarizes_disabled_permission_profile_as_danger_full_access" [];
    ul "exec/src/event_processor_with_human_output_tests.rs" "summarizes_external_permission_profile" [];
    ul "exec/src/event_processor_with_human_output_tests.rs" "summarizes_managed_workspace_write_permission_profile" [];
    ul "exec/src/event_processor_with_human_output_tests.rs" "summarizes_managed_read_only_permission_profile" [];
    ul "exec/src/event_processor_with_human_output_tests.rs" "config_summary_entries_include_only_writable_workspace_roots" [(Async_test, "tokio::test"); (Await, "chain:build")];
    ul "exec/src/event_processor_with_human_output_tests.rs" "final_message_from_turn_items_uses_latest_agent_message" [];
    ul "exec/src/event_processor_with_human_output_tests.rs" "final_message_from_turn_items_falls_back_to_latest_plan" [];
    ul "exec/src/event_processor_with_human_output_tests.rs" "turn_completed_recovers_final_message_from_turn_items" [];
    ul "exec/src/event_processor_with_human_output_tests.rs" "turn_completed_overwrites_stale_final_message_from_turn_items" [];
    ul "exec/src/event_processor_with_human_output_tests.rs" "turn_completed_preserves_streamed_final_message_when_turn_items_are_empty" [];
    ul "exec/src/event_processor_with_human_output_tests.rs" "turn_failed_clears_stale_final_message" [];
    ul "exec/src/event_processor_with_human_output_tests.rs" "turn_interrupted_clears_stale_final_message" [];
    ul "exec/src/event_processor_with_jsonl_output_tests.rs" "failed_turn_does_not_overwrite_output_last_message_file" [];
    ul "exec/src/event_processor_with_jsonl_output_tests.rs" "runtime_warning_emits_a_non_fatal_error_item" [];
    ul "exec/src/event_processor_with_jsonl_output_tests.rs" "raw_events_fill_gaps_without_duplicating_typed_items" [];
    ul "exec/src/event_processor_with_jsonl_output_tests.rs" "mcp_tool_call_result_preserves_meta_in_jsonl_event" [];
    ul "exec/src/lib_tests.rs" "exec_default_stderr_filter_suppresses_otel_self_diagnostics" [];
    ul "exec/src/lib_tests.rs" "exec_root_span_can_be_parented_from_trace_context" [];
    ul "exec/src/lib_tests.rs" "builds_uncommitted_review_request" [];
    ul "exec/src/lib_tests.rs" "builds_commit_review_request_with_title" [];
    ul "exec/src/lib_tests.rs" "builds_custom_review_request_trims_prompt" [];
    ul "exec/src/lib_tests.rs" "decode_prompt_bytes_strips_utf8_bom" [];
    ul "exec/src/lib_tests.rs" "decode_prompt_bytes_decodes_utf16le_bom" [];
    ul "exec/src/lib_tests.rs" "decode_prompt_bytes_decodes_utf16be_bom" [];
    ul "exec/src/lib_tests.rs" "decode_prompt_bytes_rejects_utf32le_bom" [];
    ul "exec/src/lib_tests.rs" "decode_prompt_bytes_rejects_utf32be_bom" [];
    ul "exec/src/lib_tests.rs" "decode_prompt_bytes_rejects_invalid_utf8" [];
    ul "exec/src/lib_tests.rs" "prompt_with_stdin_context_wraps_stdin_block" [];
    ul "exec/src/lib_tests.rs" "prompt_with_stdin_context_preserves_trailing_newline" [];
    ul "exec/src/lib_tests.rs" "lagged_event_warning_message_is_explicit" [];
    ul "exec/src/lib_tests.rs" "goal_updates_take_effect_in_turn_completion_order" [];
    ul "exec/src/lib_tests.rs" "mcp_progress_is_filtered_to_the_primary_turn" [];
    ul "exec/src/lib_tests.rs" "runtime_warnings_are_filtered_to_the_primary_thread" [];
    ul "exec/src/lib_tests.rs" "cloud_exec_emits_only_the_first_start_for_the_admitted_turn" [];
    ul "exec/src/lib_tests.rs" "resume_lookup_model_providers_filters_only_last_lookup" [(Async_test, "tokio::test"); (Await, "chain:build")];
    ul "exec/src/lib_tests.rs" "turn_items_for_thread_returns_matching_turn_items" [];
    ul "exec/src/lib_tests.rs" "should_backfill_turn_completed_items_backfills_persisted_summaries_only" [];
    ul "exec/src/lib_tests.rs" "canceled_mcp_server_elicitation_response_uses_cancel_action" [];
    ul "exec/src/lib_tests.rs" "thread_start_params_include_review_policy_when_review_policy_is_manual_only" [(Async_test, "tokio::test"); (Await, "chain:build")];
    ul "exec/src/lib_tests.rs" "thread_start_params_include_review_policy_when_auto_review_is_enabled" [(Async_test, "tokio::test"); (Await, "chain:build")];
    ul "exec/src/lib_tests.rs" "thread_resume_params_only_include_explicit_approval_overrides" [(Async_test, "tokio::test"); (Await, "chain:build")];
    ul "exec/src/lib_tests.rs" "named_and_legacy_permissions_preserve_managed_fallbacks" [(Async_test, "tokio::test"); (Await, "chain:build"); (Await, "chain:build"); (Await, "chain:build"); (Await, "chain:build"); (Await, "chain:build")];
    ul "exec/src/lib_tests.rs" "thread_start_params_match_history_to_persistence" [(Async_test, "tokio::test"); (Await, "chain:build")];
    ul "exec/src/lib_tests.rs" "thread_lifecycle_params_preserve_hook_trust_bypass" [(Async_test, "tokio::test"); (Await, "chain:build")];
    ul "exec/src/lib_tests.rs" "active_profile_selection_uses_profile_id_only" [];
    ul "exec/src/lib_tests.rs" "thread_lifecycle_params_include_legacy_sandbox_when_no_active_profile" [(Async_test, "tokio::test"); (Await, "chain:build")];
    ul "exec/src/lib_tests.rs" "session_configured_from_thread_response_uses_live_permissions_and_review_policy" [];
    ul "exec/src/lib_tests.rs" "session_configured_from_thread_response_preserves_thread_source" [];
    ul "exec/src/lib_tests.rs" "session_configured_from_thread_response_preserves_parent_thread_id" [];
    ul "exec/src/main_tests.rs" "top_cli_parses_resume_prompt_after_config_flag" [];
    ul "exec/src/main_tests.rs" "rejects_unknown_root_override_even_with_resume_overrides" [];
    ul "exec/src/remote_tests.rs" "cloud_exec_only_replaces_output_after_recovering_the_completed_turn" [(Async_test, "tokio::test"); (Channel_new, "CloudClient::channel"); (Channel_recv, "commands"); (Await, "chain:recv"); (Channel_send, "start.response"); (Channel_recv, "commands"); (Await, "chain:recv"); (Channel_send, "response"); (Channel_send, "command.response"); (Channel_send, "events"); (Channel_recv, "commands"); (Await, "chain:recv"); (Channel_send, "response"); (Channel_send, "history.response"); (Channel_recv, "commands"); (Await, "chain:recv"); (Channel_send, "response"); (Channel_recv, "commands"); (Await, "chain:recv"); (Channel_send, "shutdown.response"); (Join_macro, "tokio::join!:arity2")];
    ul "arg0/src/janitor_tests.rs" "janitor_keeps_cleaning_after_a_lock_error" [];
    ul "arg0/src/janitor_tests.rs" "janitor_keeps_cleaning_after_a_removal_error" [(Drop_value, "held_helper")];
    ul "arg0/src/janitor_tests.rs" "janitor_skips_dirs_with_open_lock_before_the_owner_locks_it" [(Lock_probe, "lock_file.try_lock"); (Drop_value, "lock_file")];
    ul "arg0/src/lib.rs" "windows_batch_alias_preserves_unicode_executable_paths" [(Command_new, "std::process::Command:ident:command_shell"); (Arg_config, "args"); (Raw_arg, "raw_arg"); (Run_output, "chain:raw_arg")];
    ul "arg0/src/lib.rs" "windows_batch_alias_preserves_cross_volume_executable_paths" [];
    ul "arg0/src/lib.rs" "linux_sandbox_exe_path_prefers_codex_linux_sandbox_alias" [];
    ul "arg0/src/lib.rs" "path_env_can_prepend_package_path_before_arg0_alias_dir" [];
    ul "arg0/src/lib.rs" "temporary_codex_home_warning_explains_how_to_fix_path" [];
    ul "arg0/src/lib.rs" "package_path_survives_arg0_alias_setup_failure" [];
    ul "arg0/src/lib.rs" "run_main_with_arg0_guard_keeps_aliases_alive_until_main_returns" [(Block_on, "chain:super::build_runtime"); (Yield_now, "tokio::task::yield_now"); (Await, "chain:tokio::task::yield_now")];
    ul "arg0/src/lib.rs" "helper_cleanup_is_isolated_from_other_platforms_and_legacy_clients" [];
    ul "arg0/src/lib.rs" "janitor_skips_dirs_without_lock_file" [];
    ul "arg0/src/lib.rs" "janitor_skips_dirs_with_held_lock" [(Lock_probe, "lock_file.try_lock")];
    ul "arg0/src/lib.rs" "janitor_removes_dirs_with_unlocked_lock" [];
  ]

let all_entries =
  List.concat_map (fun c -> c.ul_entries) unit_lifecycle_cases

let kind_count kind =
  List.length (List.filter (fun (k, _) -> k = kind) all_entries)

let kind_cases kind =
  List.length
    (List.filter
       (fun c -> List.exists (fun (k, _) -> k = kind) c.ul_entries)
       unit_lifecycle_cases)

let detail_count kind detail =
  List.length
    (List.filter (fun (k, d) -> k = kind && d = detail) all_entries)

let area_entries prefix =
  List.fold_left
    (fun acc c ->
      if String.starts_with ~prefix c.ul_file then
        acc + List.length c.ul_entries
      else acc)
    0 unit_lifecycle_cases

let area_cases_with prefix =
  List.length
    (List.filter
       (fun c ->
         String.starts_with ~prefix c.ul_file && c.ul_entries <> [])
       unit_lifecycle_cases)

let area_kind_count prefix kind =
  List.fold_left
    (fun acc c ->
      if String.starts_with ~prefix c.ul_file then
        acc
        + List.length
            (List.filter (fun (k, _) -> k = kind) c.ul_entries)
      else acc)
    0 unit_lifecycle_cases

let cases_with kinds =
  List.length
    (List.filter
       (fun c ->
         List.for_all
           (fun kind ->
             List.exists (fun (k, _) -> k = kind) c.ul_entries)
           kinds)
       unit_lifecycle_cases)

let has_prefix prefix s = String.starts_with ~prefix s

let unit_lifecycle_goldens_check () =
  let key file name = file ^ "\x00" ^ name in
  let row_keys =
    List.sort String.compare
      (List.map (fun c -> key c.ul_file c.ul_name) unit_lifecycle_cases)
  in
  let registry_keys =
    List.sort String.compare
      (List.map
         (fun c ->
           key
             c.Codex_cli_unit_assertion_surface.ua_file
             c.Codex_cli_unit_assertion_surface.ua_name)
         Codex_cli_unit_assertion_registry.all_assertion_cases)
  in
  [
    ("447 unit lifecycle rows, set equals assertion registry",
     List.length unit_lifecycle_cases = 447 && row_keys = registry_keys);
    ("395 lifecycle entries in 98 cases, max 21",
     List.length all_entries = 395
     && List.length
          (List.filter (fun c -> c.ul_entries <> []) unit_lifecycle_cases)
        = 98
     && List.fold_left
          (fun acc c -> max acc (List.length c.ul_entries))
          0 unit_lifecycle_cases
        = 21);
    ("per-area splits cli 335/81 exec 49/12 arg0 11/5",
     area_entries "cli/" = 335 && area_cases_with "cli/" = 81
     && area_entries "exec/" = 49 && area_cases_with "exec/" = 12
     && area_entries "arg0/" = 11 && area_cases_with "arg0/" = 5);
    ("88 async tests, 1 start_paused, all await; 1 block_on",
     kind_count Async_test = 88 && kind_cases Async_test = 88
     && detail_count Async_test "tokio::test" = 87
     && detail_count Async_test "tokio::test:start_paused" = 1
     && cases_with [ Async_test; Await ] = 88
     && kind_count Block_on = 1
     && detail_count Block_on "chain:super::build_runtime" = 1);
    ("170 awaits in 89 cases, per-area 151/18/1, 3 bare",
     kind_count Await = 170 && kind_cases Await = 89
     && area_kind_count "cli/" Await = 151
     && area_kind_count "exec/" Await = 18
     && area_kind_count "arg0/" Await = 1
     && detail_count Await "chain:build" = 26
     && detail_count Await "chain:insert_thread_row" = 12
     && detail_count Await "chain:Fixture::new" = 11
     && List.length
          (List.filter
             (fun (k, d) -> k = Await && has_prefix "bare:" d)
             all_entries)
        = 3);
    ("10 command-new by path and program, 14 arg-config",
     kind_count Command_new = 10 && kind_cases Command_new = 9
     && detail_count Command_new "Command:/bin/sleep" = 2
     && detail_count Command_new "std::process::Command:/usr/bin/codesign"
        = 2
     && detail_count Command_new "assert_cmd::Command:current_exe" = 1
     && List.length
          (List.filter
             (fun (k, d) ->
               k = Command_new
               && (has_prefix "Command:current_exe" d
                  || d = "std::process::Command:current_exe"
                  || d = "assert_cmd::Command:current_exe"))
             all_entries)
        = 4
     && kind_count Arg_config = 14 && detail_count Arg_config "arg" = 7
     && detail_count Arg_config "args" = 7 && kind_count Raw_arg = 1);
    ("5 stdio-config, spawn split 3/3/3/1",
     kind_count Stdio_config = 5 && kind_cases Stdio_config = 3
     && detail_count Stdio_config "stdin:null" = 3
     && detail_count Stdio_config "stdout:piped" = 1
     && detail_count Stdio_config "stderr:null" = 1
     && kind_count Spawn_process = 3 && kind_count Spawn_task = 3
     && detail_count Spawn_task "tokio::spawn:pending" = 2
     && kind_count Spawn_thread = 3 && kind_count Spawn_blocking = 1);
    ("6 assert-run in 1 case, 3 output, 2 status",
     kind_count Assert_run = 6 && kind_cases Assert_run = 1
     && detail_count Assert_run "command" = 4
     && detail_count Assert_run "chain:env" = 2
     && cases_with [ Command_new; Assert_run ] = 1
     && kind_count Run_output = 3 && kind_count Run_status = 2
     && detail_count Run_status "chain:arg" = 2);
    ("wait 2 + wait-with-output 1 + thread-join 3, spawn waits",
     kind_count Wait_process = 2
     && detail_count Wait_process "child" = 2
     && kind_count Wait_with_output = 1
     && kind_count Thread_join = 3
     && detail_count Thread_join "server" = 3
     && cases_with [ Spawn_process; Wait_process ] = 2
     && cases_with [ Spawn_process; Wait_with_output ] = 1);
    ("kill 1, abort 1, drop 5, lock 2, pid 8",
     kind_count Kill_process = 1 && detail_count Kill_process "child" = 1
     && kind_count Abort_task = 1
     && detail_count Abort_task "app_server_task" = 1
     && kind_count Drop_value = 5 && kind_cases Drop_value = 4
     && kind_count Lock_probe = 2
     && detail_count Lock_probe "lock_file.try_lock" = 2
     && kind_count Pid_probe = 8 && kind_cases Pid_probe = 4
     && detail_count Pid_probe "std::process::id" = 5
     && detail_count Pid_probe "child.id" = 2);
    ("8 timeout futures all awaited, 2 probe timeouts",
     kind_count Timeout_future = 8 && kind_cases Timeout_future = 8
     && detail_count Timeout_future "tokio::time::timeout:secs:5" = 3
     && detail_count Timeout_future "tokio::time::timeout:secs:1" = 3
     && detail_count Await "chain:tokio::time::timeout" = 6
     && detail_count Await "chain:timeout" = 2
     && kind_count Probe_timeout = 2
     && detail_count Probe_timeout
          "mcp_http_probe_url_with_timeout:millis:10"
        = 1);
    ("2 thread sleeps, instant/elapsed, advance, yield",
     kind_count Sleep_thread = 2
     && detail_count Sleep_thread "std::thread::sleep:millis:10" = 1
     && detail_count Sleep_thread "std::thread::sleep:secs:30" = 1
     && kind_count Instant_now = 1 && kind_count Elapsed_probe = 1
     && detail_count Elapsed_probe "started" = 1
     && kind_count Time_advance = 1
     && detail_count Time_advance "tokio::time::advance:millis:11" = 1
     && kind_count Yield_now = 1 && kind_count Join_macro = 3
     && detail_count Join_macro "tokio::join!:arity2" = 3);
    ("channels new 5 send 11 recv 6, recv awaited 5",
     kind_count Channel_new = 5 && kind_cases Channel_new = 5
     && detail_count Channel_new "tokio::sync::watch::channel" = 3
     && detail_count Channel_new "CloudClient::channel" = 1
     && kind_count Channel_send = 11 && kind_cases Channel_send = 4
     && detail_count Channel_send "stop_tx" = 2
     && kind_count Channel_recv = 6 && kind_cases Channel_recv = 2
     && detail_count Channel_recv "commands" = 5
     && detail_count Await "chain:recv" = 5);
    ("9 listener binds on 127.0.0.1:0, accept split 4/4",
     kind_count Listener_bind = 9 && kind_cases Listener_bind = 9
     && detail_count Listener_bind "TcpListener:127.0.0.1:0" = 5
     && detail_count Listener_bind "std::net::TcpListener:127.0.0.1:0" = 3
     && detail_count Listener_bind "tokio::net::TcpListener:127.0.0.1:0"
        = 1
     && kind_count Set_nonblocking = 4
     && detail_count Set_nonblocking "listener:true" = 4
     && kind_count Stream_accept = 8 && kind_cases Stream_accept = 7
     && detail_count Stream_accept "pos:listener" = 4
     && detail_count Stream_accept "neg:listener" = 4);
    ("detail shapes bounded per kind",
     List.for_all
       (fun (k, d) ->
         d <> "" && String.length d <= 64
         && String.for_all (fun ch -> ch >= ' ' && ch <> '\x7f') d
         &&
         match k with
         | Async_test ->
             d = "tokio::test" || d = "tokio::test:start_paused"
         | Await -> has_prefix "chain:" d || has_prefix "bare:" d
         | Arg_config -> d = "arg" || d = "args"
         | Stdio_config ->
             has_prefix "stdin:" d || has_prefix "stdout:" d
             || has_prefix "stderr:" d
         | Listener_bind ->
             String.length d > 11
             && String.sub d (String.length d - 11) 11 = "127.0.0.1:0"
         | Stream_accept -> has_prefix "pos:" d || has_prefix "neg:" d
         | _ -> true)
       all_entries);
  ]
