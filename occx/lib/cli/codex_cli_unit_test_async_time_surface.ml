(* Cli completeness deepening round 19: unit-test
   async / time / concurrency surface
   (2026-12-25; upstream 52baeae).

   Remaining untranscribed cli surface was 0; the
   447 unit cases (cli/src 357 + exec/src 76 +
   arg0/src 14, 49 files) were pinned by assertion
   arms, outcome ontology, failure channels,
   filesystem fixture, process lifecycle, JSON,
   environment/configuration (round 17) and
   network (round 18) surfaces, but not by how the
   cases themselves execute: which of them run on
   a runtime, where they await, what they spawn,
   signal through channels, or bound with clocks.
   This module transcribes that surface 1:1 per
   case, in body order (string/comment/raw-string
   aware; the extracted (file, name) set equals
   the assertion registry exactly, 447 cases, no
   duplicates): 247 entries in 92 cases (cli 213
   in 80, exec 30 in 11, arg0 4 in 1; max 16 in
   cloud_exec_only_replaces_output_after_
   recovering_the_completed_turn), the other 355
   cases purely synchronous with no in-body clock
   or concurrency peer.  88 cases are
   #[tokio::test] async fn (1 with start_paused =
   true, the MCP HEAD-timeout fallback case, also
   the sole Time_advance) and every one awaits;
   the 89th awaiting case is the sync arg0 guard
   case driving its future through the sole
   Block_on.  The bool is ?-propagation for
   Await_point, move capture for Async_block,
   tokio (vs std thread) for Spawn_task,
   fully-qualified spelling for Join_macro /
   Channel_create / Yield_now / Pending_future /
   Time_advance, chained-receiver form for
   Channel_send, and std::time / tokio::time /
   std::thread qualification for Duration_ctor /
   Timeout_call / Sleep_call; false for the rest.
   Awaited callee heads, channel receiver names
   and duration magnitudes are transcribed;
   awaited arguments and channel payloads never
   are.

   - Await_point 170 in 89 cases (72 cases carry
     awaits alone): 45 ?-propagated, the rest
     statement (70), .expect (26), .unwrap (9),
     argument (9), .expect_err (8) and 3 other
     continuations.  47 distinct callee heads:
     build 26 (config builders), insert_thread_
     row 12, new 11, load_debug_sandbox_config_
     with_codex_home 10, thread_inventory_check_
     for_roots 9, mcp_check_from_servers 8,
     timeout 8 (every Timeout_call is awaited),
     recv 5 (the exec command channel), and 3
     bare-variable awaits (var:head_received_rx,
     var:server, var:app_server_task).  Async_
     block 7 in 6 (plain 6, move 1; 3 of the
     cases pair a block with Join_macro).
   - Spawn_task 7 in 7: std::thread::spawn 3
     (the doctor probe servers, each closed by a
     Thread_join 3 on the spawn-bound server
     handle; Path::join spellings are not thread
     joins and are excluded), tokio::spawn 3
     (foreground remote-control waits, each on a
     Pending_future; 4 pending in 3 cases, all
     std::future::pending) and tokio::task::
     spawn_blocking 1 (the mpsc probe fixture).
     Join_macro 3, all tokio::join!.  Abort_task
     1 (app_server_task), Yield_now 1
     (tokio::task::yield_now, in the Block_on
     arg0 case), Mutex_create 1 (the exec stderr
     filter buffer; no RwLock, Barrier, Notify
     or Semaphore anywhere).  Zero census:
     select!, try_join!, JoinSet, spawn_local,
     AbortHandle, futures::, poll_fn, Waker.
   - Channels: Channel_create 5 in 4, every one
     fully qualified (tokio::sync::watch::channel
     3, tokio::sync::oneshot::channel 1,
     std::sync::mpsc::channel 1; no broadcast,
     no unbounded).  Channel_send 9 in 6
     (response oneshot field 4 in the exec cloud
     case, stop_tx watch 2, head_received_tx 1,
     chained client.get(..).send() 2 -- the
     application-network connect proofs, flagged)
     and Channel_recv 6 in 2 (commands 5, each
     awaited; probe_done_rx 1 blocking).  Only
     2 cases both send and receive in-body; the
     rest signal helpers across the boundary.
   - Clocks: Duration_ctor 16 in 14 (from_secs
     12, from_millis 4; magnitudes 5s x4, 1s x3,
     10ms x2, 3s / 2s / 10s / 30s / 6s / 11ms /
     150ms x1; 6 spelled std::time::Duration).
     Timeout_call 8 in 8 (tokio::time::timeout
     6, bare timeout 2; budgets 5s x3, 1s x3,
     2s / 10s x1 -- every budget is also a
     Duration_ctor entry in the same case).
     Sleep_call 2, both std::thread::sleep
     (10ms poll in the pid-tracker case, 30s in
     the ignored blocked-probe fixture; zero
     tokio::time::sleep, sleep_until, interval
     or deadline).  Instant_now 1 with its
     Elapsed_check 1 (started, the bounded
     filesystem probe asserting under 5s); zero
     SystemTime::now, Utc::now, Local::now or
     UNIX_EPOCH -- no unit case reads a wall
     clock, time enters only as budgets.
   - 3 cases carry entries without awaiting:
     pid-tracker sleep poll, blocked-probe
     fixture sleep, exec stderr Mutex buffer.

   Goldens cross-check the row set against the
   assertion registry (exact set equality), pin
   every aggregate and per-area split, the
   timeout/await, spawn/join and pending/spawn
   identities, cross-kind overlaps and detail
   shapes.  Nothing here spawns, sleeps or
   awaits; correctness replay of the 447 stays
   with the differential loop.

   Reuse: ococ has no codex unit-test surface;
   nothing carried verbatim per lion criterion,
   no link to ocaml_opencode_lib.  New-write
   share: 100% (async/time/concurrency data is
   upstream semantics copied 1:1; awaited
   arguments and channel payloads deliberately
   not copied). *)


type async_kind =
  | Await_point
  | Async_block
  | Spawn_task
  | Thread_join
  | Join_macro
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
  | Sleep_call
  | Time_advance
  | Instant_now
  | Elapsed_check


type unit_async_case = {
  at_file : string;
  at_name : string;
  at_entries : (async_kind * bool * string) list;
      (* kind, ?-propagated / move / tokio /
         qualified / chained flag, detail
         (awaited callee head / spawn form /
         channel receiver / duration budget),
         in body order *)
}

let at file name entries =
  { at_file = file; at_name = name; at_entries = entries }

let unit_async_cases =
  [


    (* cli/src/config_override_args_tests.rs *)
    at "cli/src/config_override_args_tests.rs" "retired_command_names_require_an_explicit_root_prompt" [];
    at "cli/src/config_override_args_tests.rs" "preserves_scoped_overrides_and_forwarded_arguments" [];
    at "cli/src/config_override_args_tests.rs" "fork_keeps_explicit_overrides_in_a_single_prefix_for_usage_counting" [];
    at "cli/src/config_override_args_tests.rs" "app_server_sets_the_allowed_login_method_at_startup"
      [(Await_point, true, "build")];
    at "cli/src/config_override_args_tests.rs" "legacy_daemon_can_replay_saved_toggles_on_the_control_socket" [];
    at "cli/src/config_override_args_tests.rs" "conflicting_approvals_reviewer_choices_across_scopes" [];

    (* cli/src/daemon_install_tests.rs *)
    at "cli/src/daemon_install_tests.rs" "running_daemon_replacement_prompt" [];

    (* cli/src/daemon_update_tests.rs *)
    at "cli/src/daemon_update_tests.rs" "package_update_runs_outside_the_project"
      [(Await_point, false, "update_cli_and_daemon")];
    at "cli/src/daemon_update_tests.rs" "daemon_handoff_uses_selected_executable_and_propagates_failure" [];

    (* cli/src/debug_sandbox.rs *)
    at "cli/src/debug_sandbox.rs" "debug_sandbox_honors_active_permission_profiles"
      [(Await_point, true, "build_debug_sandbox_config"); (Await_point, true, "build_debug_sandbox_config"); (Await_point, true, "load_debug_sandbox_config_with_codex_home")];
    at "cli/src/debug_sandbox.rs" "debug_sandbox_honors_config_profile_loader_overrides"
      [(Await_point, true, "build_debug_sandbox_config_with_loader_overrides"); (Await_point, true, "build_debug_sandbox_config"); (Await_point, true, "load_debug_sandbox_config_with_codex_home")];
    at "cli/src/debug_sandbox.rs" "debug_sandbox_honors_explicit_legacy_sandbox_mode"
      [(Await_point, true, "build_debug_sandbox_config"); (Await_point, true, "build_debug_sandbox_config"); (Await_point, true, "load_debug_sandbox_config_with_codex_home")];
    at "cli/src/debug_sandbox.rs" "debug_sandbox_defaults_legacy_configs_to_read_only"
      [(Await_point, true, "build_debug_sandbox_config"); (Await_point, true, "load_debug_sandbox_config_with_codex_home")];
    at "cli/src/debug_sandbox.rs" "debug_sandbox_honors_explicit_builtin_permission_profile"
      [(Await_point, true, "load_debug_sandbox_config_with_codex_home")];
    at "cli/src/debug_sandbox.rs" "debug_sandbox_honors_explicit_cloud_managed_permission_profile"
      [(Await_point, true, "load_debug_sandbox_config_with_codex_home")];
    at "cli/src/debug_sandbox.rs" "debug_sandbox_ignores_cloud_managed_permission_profiles_by_default"
      [(Await_point, true, "load_debug_sandbox_config_with_codex_home")];
    at "cli/src/debug_sandbox.rs" "debug_sandbox_honors_explicit_named_permission_profile"
      [(Await_point, true, "load_debug_sandbox_config_with_codex_home"); (Await_point, true, "build_debug_sandbox_config")];
    at "cli/src/debug_sandbox.rs" "debug_sandbox_uses_explicit_cwd"
      [(Await_point, true, "load_debug_sandbox_config_with_codex_home")];

    (* cli/src/doctor.rs *)
    at "cli/src/doctor.rs" "overall_status_prefers_fail" [];
    at "cli/src/doctor.rs" "websocket_probe_human_output" [];
    at "cli/src/doctor.rs" "websocket_error_detail_preserves_categories_without_wire_values" [];
    at "cli/src/doctor.rs" "run_sync_check_notifies_progress" [];
    at "cli/src/doctor.rs" "run_async_check_notifies_progress"
      [(Async_block, false, "plain"); (Await_point, false, "run_async_check")];
    at "cli/src/doctor.rs" "startup_warning_counts_group_known_sources" [];
    at "cli/src/doctor.rs" "config_overrides_from_interactive_preserves_global_options" [];
    at "cli/src/doctor.rs" "redacted_json_report_structures_and_sanitizes_details" [];
    at "cli/src/doctor.rs" "mcp_check_ignores_disabled_servers"
      [(Await_point, false, "mcp_check_from_servers")];
    at "cli/src/doctor.rs" "mcp_check_warns_for_optional_http_reachability"
      [(Await_point, false, "mcp_check_from_servers")];
    at "cli/src/doctor.rs" "mcp_check_reports_both_missing_token_and_unreachable_url"
      [(Await_point, false, "mcp_check_from_servers")];
    at "cli/src/doctor.rs" "mcp_check_fails_required_remote_stdio_env_var"
      [(Await_point, false, "mcp_check_from_servers")];
    at "cli/src/doctor.rs" "mcp_check_does_not_probe_environment_stdio_on_the_host"
      [(Await_point, false, "mcp_check_from_servers")];
    at "cli/src/doctor.rs" "provider_specific_auth_allows_non_openai_provider_without_env_key" [];
    at "cli/src/doctor.rs" "provider_specific_auth_fails_when_provider_env_key_is_missing" [];
    at "cli/src/doctor.rs" "stored_auth_validation_rejects_missing_api_key" [];
    at "cli/src/doctor.rs" "stored_auth_validation_rejects_missing_chatgpt_tokens" [];
    at "cli/src/doctor.rs" "stored_auth_validation_handles_personal_access_token" [];
    at "cli/src/doctor.rs" "provider_reachability_mode_uses_api_key_auth" [];
    at "cli/src/doctor.rs" "provider_reachability_uses_active_provider_endpoint" [];
    at "cli/src/doctor.rs" "provider_reachability_adds_models_route_probe_for_openai_compatible_base_urls" [];
    at "cli/src/doctor.rs" "provider_reachability_skips_route_probe_for_bedrock" [];
    at "cli/src/doctor.rs" "provider_reachability_api_key_does_not_require_chatgpt" [];
    at "cli/src/doctor.rs" "provider_reachability_chatgpt_uses_inference_endpoint" [];
    at "cli/src/doctor.rs" "provider_reachability_outcome_reports_required_failures" [];
    at "cli/src/doctor.rs" "provider_reachability_route_404_fails_bad_base_url_path"
      [(Spawn_task, false, "std::thread::spawn"); (Await_point, false, "provider_reachability_check"); (Thread_join, false, "server")];
    at "cli/src/doctor.rs" "provider_reachability_route_401_keeps_reachability_ok"
      [(Spawn_task, false, "std::thread::spawn"); (Await_point, false, "provider_reachability_check"); (Thread_join, false, "server")];
    at "cli/src/doctor.rs" "rollout_stats_details_count_plain_and_compressed_files" [];
    at "cli/src/doctor.rs" "http_probe_treats_http_status_as_reachable"
      [(Spawn_task, false, "std::thread::spawn"); (Duration_ctor, false, "from_secs:3"); (Await_point, false, "http_probe_url_with_timeout"); (Thread_join, false, "server")];
    at "cli/src/doctor.rs" "mcp_http_probe_falls_back_to_get_when_head_times_out"
      [(Channel_create, true, "tokio::sync::oneshot::channel"); (Channel_create, true, "std::sync::mpsc::channel"); (Spawn_task, true, "tokio::task::spawn_blocking"); (Channel_send, false, "head_received_tx"); (Channel_recv, false, "probe_done_rx"); (Duration_ctor, false, "from_millis:10"); (Async_block, false, "plain"); (Await_point, false, "var:head_received_rx"); (Time_advance, true, "tokio::time::advance"); (Duration_ctor, false, "from_millis:11"); (Await_point, false, "advance"); (Join_macro, true, "tokio::join!"); (Await_point, false, "var:server")];
    at "cli/src/doctor.rs" "mcp_check_fails_required_missing_stdio_command"
      [(Await_point, false, "mcp_check_from_servers")];
    at "cli/src/doctor.rs" "mcp_check_skips_host_path_checks_for_remote_stdio"
      [(Await_point, false, "mcp_check_from_servers")];
    at "cli/src/doctor.rs" "mcp_check_validates_remote_stdio_cwd"
      [(Await_point, false, "mcp_check_from_servers")];
    at "cli/src/doctor.rs" "read_probe_file_rejects_unreadable_file" [];
    at "cli/src/doctor.rs" "executable_path_exists_rejects_non_executable_file" [];
    at "cli/src/doctor.rs" "should_enable_color_respects_terminal_inputs" [];
    at "cli/src/doctor.rs" "terminal_check_dumb_requires_interactive_stream" [];
    at "cli/src/doctor.rs" "terminal_check_warns_for_narrow_terminal" [];
    at "cli/src/doctor.rs" "terminal_check_warns_for_declared_narrow_terminal" [];
    at "cli/src/doctor.rs" "terminal_check_warns_for_non_utf8_locale" [];
    at "cli/src/doctor.rs" "terminal_check_prioritizes_unreadable_terminfo_over_warnings" [];
    at "cli/src/doctor.rs" "terminal_check_reports_remote_indicators_as_present_only" [];
    at "cli/src/doctor.rs" "terminal_check_includes_windows_console_details" [];
    at "cli/src/doctor.rs" "terminal_check_allows_missing_tmux_details" [];
    at "cli/src/doctor.rs" "color_output_summary_reports_disabled_reasons" [];

    (* cli/src/exec_args_tests.rs *)
    at "cli/src/exec_args_tests.rs" "exec_help_documents_cyber_access_program" [];

    (* cli/src/exec_server_args_tests.rs *)
    at "cli/src/exec_server_args_tests.rs" "exec_server_help_documents_remote_options" [];

    (* cli/src/login.rs *)
    at "cli/src/login.rs" "config_server_device_code_prompt_shows_verification_url_and_code" [];
    at "cli/src/login.rs" "logout_config_server_rejects_an_in_progress_first_login"
      [(Await_point, true, "build"); (Await_point, false, "load"); (Await_point, true, "managed_config_auth_manager"); (Await_point, false, "logout_config_server")];
    at "cli/src/login.rs" "logout_config_server_respects_local_network_policy"
      [(Await_point, true, "build"); (Await_point, false, "logout_config_server")];
    at "cli/src/login.rs" "clears_existing_auth_before_login"
      [(Await_point, false, "clear_existing_auth_before_login")];
    at "cli/src/login.rs" "formats_long_key" [];
    at "cli/src/login.rs" "short_key_returns_stars" [];

    (* cli/src/login_status_tests.rs *)
    at "cli/src/login_status_tests.rs" "workload_identity_status_shows_chatgpt_principal_workspace_and_email" [];
    at "cli/src/login_status_tests.rs" "workload_identity_status_shows_chatgpt_identity_without_email" [];
    at "cli/src/login_status_tests.rs" "workload_identity_status_shows_api_service_account_and_project" [];

    (* cli/src/login_storage_tests.rs *)
    at "cli/src/login_storage_tests.rs" "login_default_filter_records_sanitized_storage_fallback" [];
    at "cli/src/login_storage_tests.rs" "login_storage_error_displays_context_and_cause" [];

    (* cli/src/main.rs *)
    at "cli/src/main.rs" "interactive_tui_future_stays_bounded" [];
    at "cli/src/main.rs" "windows_update_command_resolution_ignores_relative_path_entries" [];
    at "cli/src/main.rs" "updater_http_client_factory_honors_respect_system_proxy"
      [(Await_point, false, "build")];
    at "cli/src/main.rs" "updater_http_client_factory_propagates_config_errors" [];
    at "cli/src/main.rs" "updater_http_client_factory_enforces_application_requirements"
      [(Await_point, false, "build")];
    at "cli/src/main.rs" "profile_loader_overrides_use_explicit_codex_home" [];
    at "cli/src/main.rs" "profile_v2_is_rejected_for_config_management_subcommands" [];
    at "cli/src/main.rs" "profile_v2_is_allowed_for_runtime_subcommands" [];
    at "cli/src/main.rs" "import_remains_an_interactive_prompt" [];
    at "cli/src/main.rs" "profile_v2_rejects_non_plain_names_at_parse_time" [];
    at "cli/src/main.rs" "worktree_flag_supports_interactive_exec_and_explicit_fork_positions" [];
    at "cli/src/main.rs" "worktree_flag_rejects_unsupported_session_and_management_commands" [];
    at "cli/src/main.rs" "exec_resume_last_accepts_prompt_positional" [];
    at "cli/src/main.rs" "exec_resume_accepts_output_flags_after_subcommand" [];
    at "cli/src/main.rs" "dangerous_bypass_conflicts_with_approval_policy" [];
    at "cli/src/main.rs" "approve_for_me_configures_interactive_mode" [];
    at "cli/src/main.rs" "approve_for_me_help_explains_interactive_scope_and_hides_alias" [];
    at "cli/src/main.rs" "approve_for_me_defaults_propagate_from_root_to_exec" [];
    at "cli/src/main.rs" "later_exec_sandbox_partially_overrides_approve_for_me" [];
    at "cli/src/main.rs" "later_approve_for_me_overrides_root_exec_sandbox" [];
    at "cli/src/main.rs" "later_resume_approval_policy_partially_overrides_approve_for_me" [];
    at "cli/src/main.rs" "approve_for_me_preserves_root_permissions_for_later_sessions" [];
    at "cli/src/main.rs" "approve_for_me_conflicts_with_explicit_interactive_permissions" [];
    at "cli/src/main.rs" "debug_prompt_input_parses_prompt_and_images" [];
    at "cli/src/main.rs" "debug_models_parses_bundled_flag" [];
    at "cli/src/main.rs" "responses_subcommand_is_not_registered" [];
    at "cli/src/main.rs" "queue_help_lists_supported_options" [];
    at "cli/src/main.rs" "tcp_tunnel_is_hidden_and_accepts_an_ssh_proxy_route" [];
    at "cli/src/main.rs" "plugin_marketplace_help_uses_plugin_namespace" [];
    at "cli/src/main.rs" "plugin_marketplace_add_parses_under_plugin" [];
    at "cli/src/main.rs" "plugin_marketplace_upgrade_parses_under_plugin" [];
    at "cli/src/main.rs" "plugin_add_parses_under_plugin" [];
    at "cli/src/main.rs" "plugin_list_parses_under_plugin" [];
    at "cli/src/main.rs" "plugin_remove_parses_under_plugin" [];
    at "cli/src/main.rs" "update_parses_as_update_subcommand" [];
    at "cli/src/main.rs" "archive_merges_scoped_tui_flags" [];
    at "cli/src/main.rs" "delete_force_requires_uuid" [];
    at "cli/src/main.rs" "sandbox_runs_launcher_executable" [];
    at "cli/src/main.rs" "sandbox_uninstall_respects_command_separator" [];
    at "cli/src/main.rs" "sandbox_parses_permission_profile" [];
    at "cli/src/main.rs" "sandbox_parses_legacy_permissions_profile_alias" [];
    at "cli/src/main.rs" "sandbox_help_only_shows_singular_permission_profile" [];
    at "cli/src/main.rs" "sandbox_parses_permissions_profile_short_alias" [];
    at "cli/src/main.rs" "sandbox_parses_config_profile" [];
    at "cli/src/main.rs" "sandbox_rejects_explicit_profile_controls_without_profile" [];
    at "cli/src/main.rs" "plugin_marketplace_remove_parses_under_plugin" [];
    at "cli/src/main.rs" "marketplace_no_longer_parses_at_top_level" [];
    at "cli/src/main.rs" "format_exit_messages_skips_zero_usage" [];
    at "cli/src/main.rs" "format_exit_messages_preserves_auth_env_through_tui_runner" [];
    at "cli/src/main.rs" "format_exit_messages_includes_session_id_without_resume_hint" [];
    at "cli/src/main.rs" "format_exit_messages_includes_session_id_for_fatal_exit_without_resume_hint" [];
    at "cli/src/main.rs" "format_exit_messages_includes_resume_hint_for_fatal_exit" [];
    at "cli/src/main.rs" "format_exit_messages_includes_resume_hint_without_color" [];
    at "cli/src/main.rs" "format_exit_messages_applies_color_when_enabled" [];
    at "cli/src/main.rs" "format_exit_messages_names_picker_item_when_thread_has_name" [];
    at "cli/src/main.rs" "format_exit_messages_colors_commands_and_thread_name" [];
    at "cli/src/main.rs" "resume_model_flag_applies_when_no_root_flags" [];
    at "cli/src/main.rs" "resume_and_fork_preserve_no_daemon" [];
    at "cli/src/main.rs" "resume_and_fork_preserve_no_alt_screen" [];
    at "cli/src/main.rs" "resume_picker_logic_none_and_not_last" [];
    at "cli/src/main.rs" "resume_picker_logic_last" [];
    at "cli/src/main.rs" "resume_last_accepts_prompt_positional" [];
    at "cli/src/main.rs" "resume_last_rejects_explicit_session_and_prompt" [];
    at "cli/src/main.rs" "resume_picker_logic_with_session_id" [];
    at "cli/src/main.rs" "resume_with_session_id_accepts_prompt_positional" [];
    at "cli/src/main.rs" "resume_all_flag_sets_show_all" [];
    at "cli/src/main.rs" "resume_include_non_interactive_flag_sets_source_filter_override" [];
    at "cli/src/main.rs" "resume_merges_option_flags" [];
    at "cli/src/main.rs" "resume_merges_dangerously_bypass_flag" [];
    at "cli/src/main.rs" "resume_merges_bypass_hook_trust_flag" [];
    at "cli/src/main.rs" "fork_picker_logic_none_and_not_last" [];
    at "cli/src/main.rs" "fork_picker_logic_last" [];
    at "cli/src/main.rs" "fork_last_accepts_prompt_positional" [];
    at "cli/src/main.rs" "fork_last_rejects_explicit_session_and_prompt" [];
    at "cli/src/main.rs" "fork_picker_logic_with_session_id" [];
    at "cli/src/main.rs" "fork_with_session_id_accepts_prompt_positional" [];
    at "cli/src/main.rs" "fork_all_flag_sets_show_all" [];
    at "cli/src/main.rs" "app_server_analytics_default_disabled_without_flag" [];
    at "cli/src/main.rs" "app_server_remote_control_startup_flag_enables_remote_control" [];
    at "cli/src/main.rs" "app_server_analytics_default_enabled_with_flag" [];
    at "cli/src/main.rs" "strict_config_parses_for_supported_commands" [];
    at "cli/src/main.rs" "exec_server_forward_parses_shared_remote_options" [];
    at "cli/src/main.rs" "exec_server_forward_requires_registration_and_destination" [];
    at "cli/src/main.rs" "root_strict_config_is_supported_for_exec_server" [];
    at "cli/src/main.rs" "root_strict_config_is_rejected_for_unsupported_subcommands" [];
    at "cli/src/main.rs" "app_server_subcommands_reject_strict_config" [];
    at "cli/src/main.rs" "reject_remote_flag_for_remote_control" [];
    at "cli/src/main.rs" "remote_control_pair_parses" [];
    at "cli/src/main.rs" "remote_flag_parses_for_interactive_root" [];
    at "cli/src/main.rs" "remote_auth_token_env_flag_parses_for_interactive_root" [];
    at "cli/src/main.rs" "remote_flag_parses_for_resume_subcommand" [];
    at "cli/src/main.rs" "agents_subcommand_accepts_remote_session_options" [];
    at "cli/src/main.rs" "reject_remote_mode_for_non_interactive_subcommands" [];
    at "cli/src/main.rs" "reject_remote_auth_token_env_for_non_interactive_subcommands" [];
    at "cli/src/main.rs" "reject_remote_auth_token_env_for_app_server_generate_internal_json_schema" [];
    at "cli/src/main.rs" "app_server_grpc_code_mode_host_url_parses_independently_of_listen_transport" [];
    at "cli/src/main.rs" "app_server_rejects_invalid_code_mode_host_urls" [];
    at "cli/src/main.rs" "app_server_listen_websocket_url_parses" [];
    at "cli/src/main.rs" "app_server_listen_stdio_url_parses" [];
    at "cli/src/main.rs" "app_server_stdio_flag_parses" [];
    at "cli/src/main.rs" "app_server_stdio_flag_conflicts_with_listen" [];
    at "cli/src/main.rs" "app_server_listen_unix_socket_url_parses" [];
    at "cli/src/main.rs" "app_server_listen_unix_socket_path_parses" [];
    at "cli/src/main.rs" "app_server_listen_off_parses" [];
    at "cli/src/main.rs" "app_server_listen_invalid_url_fails_to_parse" [];
    at "cli/src/main.rs" "app_server_proxy_subcommand_parses" [];
    at "cli/src/main.rs" "app_server_daemon_subcommands_parse" [];
    at "cli/src/main.rs" "app_server_proxy_sock_path_parses" [];
    at "cli/src/main.rs" "reject_remote_auth_token_env_for_app_server_proxy" [];
    at "cli/src/main.rs" "reject_remote_auth_token_env_for_app_server_version" [];
    at "cli/src/main.rs" "app_server_capability_token_flags_parse" [];
    at "cli/src/main.rs" "app_server_signed_bearer_flags_parse" [];
    at "cli/src/main.rs" "app_server_rejects_removed_insecure_non_loopback_flag" [];
    at "cli/src/main.rs" "features_enable_parses_feature_name" [];
    at "cli/src/main.rs" "features_disable_parses_feature_name" [];
    at "cli/src/main.rs" "feature_toggles_known_features_generate_overrides" [];
    at "cli/src/main.rs" "feature_toggles_accept_legacy_linux_sandbox_flag" [];
    at "cli/src/main.rs" "feature_toggles_accept_removed_image_detail_original_flag" [];
    at "cli/src/main.rs" "feature_toggles_accept_removed_enable_fanout_flag" [];
    at "cli/src/main.rs" "feature_toggles_accept_removed_item_ids_flag" [];
    at "cli/src/main.rs" "feature_toggles_unknown_feature_errors" [];
    at "cli/src/main.rs" "strict_config_with_unknown_enable_errors" [];
    at "cli/src/main.rs" "strict_config_with_unknown_disable_errors" [];
    at "cli/src/main.rs" "strict_config_with_compound_enable_errors" [];

    (* cli/src/marketplace_cmd.rs *)
    at "cli/src/marketplace_cmd.rs" "sparse_paths_parse_before_or_after_source" [];
    at "cli/src/marketplace_cmd.rs" "upgrade_subcommand_parses_optional_marketplace_name" [];
    at "cli/src/marketplace_cmd.rs" "remove_subcommand_parses_marketplace_name" [];

    (* cli/src/mcp_cmd_tests.rs *)
    at "cli/src/mcp_cmd_tests.rs" "oauth_client_secret_is_redacted_in_parsed_command_debug" [];
    at "cli/src/mcp_cmd_tests.rs" "oauth_client_secret_requires_url_and_client_id_without_disclosure" [];
    at "cli/src/mcp_cmd_tests.rs" "unrelated_edits_leave_admin_helper_grants_in_system_config"
      [(Await_point, true, "isolated_test_home"); (Await_point, true, "run")];
    at "cli/src/mcp_cmd_tests.rs" "application_network_mcp_add_denies_initial_oauth_discovery_before_connect"
      [(Await_point, true, "isolated_test_home"); (Await_point, true, "config_with_application_network"); (Timeout_call, true, "from_secs:5"); (Duration_ctor, true, "from_secs:5"); (Await_point, true, "timeout")];
    at "cli/src/mcp_cmd_tests.rs" "application_network_mcp_add_discovers_when_policy_is_disabled"
      [(Await_point, true, "isolated_test_home"); (Await_point, false, "start"); (Await_point, false, "mount"); (Await_point, true, "config_with_application_network"); (Timeout_call, true, "from_secs:5"); (Duration_ctor, true, "from_secs:5"); (Await_point, true, "timeout"); (Await_point, false, "received_requests")];
    at "cli/src/mcp_cmd_tests.rs" "application_network_mcp_login_denies_even_an_allowed_mcp_server"
      [(Await_point, true, "isolated_test_home"); (Await_point, true, "config_with_application_network"); (Timeout_call, true, "from_secs:5"); (Duration_ctor, true, "from_secs:5"); (Await_point, true, "timeout")];
    at "cli/src/mcp_cmd_tests.rs" "application_network_loader_denies_unlisted_destination_before_connect"
      [(Await_point, true, "isolated_test_home"); (Await_point, true, "config_with_application_network"); (Timeout_call, false, "from_secs:2"); (Duration_ctor, false, "from_secs:2"); (Channel_send, true, "chained"); (Await_point, true, "timeout")];
    at "cli/src/mcp_cmd_tests.rs" "application_network_loader_allows_listed_https_destination_to_connect"
      [(Await_point, true, "isolated_test_home"); (Await_point, true, "bind"); (Await_point, true, "config_with_application_network"); (Timeout_call, false, "from_secs:10"); (Duration_ctor, false, "from_secs:10"); (Async_block, false, "plain"); (Join_macro, true, "tokio::join!"); (Channel_send, true, "chained"); (Async_block, false, "plain"); (Await_point, true, "accept"); (Await_point, true, "timeout")];
    at "cli/src/mcp_cmd_tests.rs" "application_network_loader_rejects_malformed_managed_policy"
      [(Await_point, true, "isolated_test_home"); (Await_point, false, "config_with_application_network")];

    (* cli/src/mcp_login_tests.rs *)
    at "cli/src/mcp_login_tests.rs" "callback_line_accepts_crlf_and_eof_after_input" [];
    at "cli/src/mcp_login_tests.rs" "callback_line_is_bounded_and_does_not_expose_input_in_errors" [];

    (* cli/src/plugin_cmd_tests.rs *)
    at "cli/src/plugin_cmd_tests.rs" "plugin_list_treats_broken_pipe_as_success" [];
    at "cli/src/plugin_cmd_tests.rs" "plugin_list_preserves_other_output_errors" [];

    (* cli/src/remote_control_cmd.rs *)
    at "cli/src/remote_control_cmd.rs" "remote_control_human_start_messages_use_server_name" [];
    at "cli/src/remote_control_cmd.rs" "remote_control_human_lines_include_foreground_stop_hint_only" [];
    at "cli/src/remote_control_cmd.rs" "daemon_app_server_human_lines_include_path_and_version" [];
    at "cli/src/remote_control_cmd.rs" "remote_control_json_output_marks_foreground_or_daemon" [];
    at "cli/src/remote_control_cmd.rs" "remote_control_daemon_json_rejects_unstartable_status" [];
    at "cli/src/remote_control_cmd.rs" "remote_control_pairing_human_output_labels_the_manual_code" [];
    at "cli/src/remote_control_cmd.rs" "remote_control_pairing_json_output_preserves_pairing_artifacts" [];
    at "cli/src/remote_control_cmd.rs" "remote_control_pairing_human_output_requires_manual_code" [];
    at "cli/src/remote_control_cmd.rs" "foreground_wait_aborts_app_server_on_stop_signal"
      [(Spawn_task, true, "tokio::spawn"); (Pending_future, true, "std::future::pending"); (Channel_create, true, "tokio::sync::watch::channel"); (Channel_send, false, "stop_tx"); (Timeout_call, true, "from_secs:1"); (Duration_ctor, true, "from_secs:1"); (Await_point, false, "timeout")];
    at "cli/src/remote_control_cmd.rs" "foreground_start_wait_stops_before_ready"
      [(Spawn_task, true, "tokio::spawn"); (Pending_future, true, "std::future::pending"); (Channel_create, true, "tokio::sync::watch::channel"); (Channel_send, false, "stop_tx"); (Timeout_call, true, "from_secs:1"); (Duration_ctor, true, "from_secs:1"); (Pending_future, true, "std::future::pending"); (Await_point, false, "timeout"); (Abort_task, false, "app_server_task"); (Await_point, false, "var:app_server_task")];
    at "cli/src/remote_control_cmd.rs" "foreground_start_wait_reports_app_server_exit_before_ready"
      [(Spawn_task, true, "tokio::spawn"); (Async_block, false, "plain"); (Channel_create, true, "tokio::sync::watch::channel"); (Timeout_call, true, "from_secs:1"); (Duration_ctor, true, "from_secs:1"); (Pending_future, true, "std::future::pending"); (Await_point, false, "timeout")];

    (* cli/src/sandbox_setup.rs *)
    at "cli/src/sandbox_setup.rs" "parses_managed_user_identity" [];
    at "cli/src/sandbox_setup.rs" "requires_explicit_user_identity" [];
    at "cli/src/sandbox_setup.rs" "requires_codex_home_for_managed_user" [];
    at "cli/src/sandbox_setup.rs" "parses_setup_from_sandbox_command_args" [];
    at "cli/src/sandbox_setup.rs" "ignores_non_setup_sandbox_command_args" [];

    (* cli/src/wsl_paths.rs *)
    at "cli/src/wsl_paths.rs" "win_to_wsl_basic" [];
    at "cli/src/wsl_paths.rs" "normalize_is_noop_on_unix_paths" [];

    (* cli/src/bin/logs_client.rs *)
    at "cli/src/bin/logs_client.rs" "log_level_threshold_includes_more_severe_levels" [];
    at "cli/src/bin/logs_client.rs" "log_level_rejects_aliases_and_unknown_values" [];
    at "cli/src/bin/logs_client.rs" "log_level_accepts_canonical_values_case_insensitively" [];
    at "cli/src/bin/logs_client.rs" "direct_db_skips_codex_home_config"
      [(Await_point, false, "resolve_sqlite_config")];
    at "cli/src/bin/logs_client.rs" "direct_db_preserves_non_utf8_path"
      [(Await_point, false, "resolve_sqlite_config")];

    (* cli/src/debug_sandbox/cloud_config_tests.rs *)
    at "cli/src/debug_sandbox/cloud_config_tests.rs" "sandbox_fetches_managed_profile_only_when_local_policy_allows_backend"
      [(Await_point, false, "start"); (Await_point, false, "mount"); (Await_point, false, "bootstrap_cloud_config_bundle"); (Await_point, true, "bootstrap"); (Await_point, false, "get"); (Await_point, false, "received_requests"); (Await_point, true, "bootstrap"); (Await_point, true, "load_debug_sandbox_config_with_codex_home"); (Await_point, false, "verify")];
    at "cli/src/debug_sandbox/cloud_config_tests.rs" "sandbox_state_skips_cloud_bootstrap"
      [(Await_point, true, "bootstrap_cloud_config_bundle")];

    (* cli/src/debug_sandbox/pid_tracker.rs *)
    at "cli/src/debug_sandbox/pid_tracker.rs" "pid_is_alive_detects_current_process" [];
    at "cli/src/debug_sandbox/pid_tracker.rs" "list_child_pids_includes_spawned_child"
      [(Sleep_call, true, "std::thread::sleep:from_millis:10"); (Duration_ctor, false, "from_millis:10")];
    at "cli/src/debug_sandbox/pid_tracker.rs" "pid_tracker_collects_spawned_children"
      [(Await_point, false, "stop")];
    at "cli/src/debug_sandbox/pid_tracker.rs" "pid_tracker_collects_bash_subshell_descendants"
      [(Await_point, false, "stop")];

    (* cli/src/desktop_app/mac.rs *)
    at "cli/src/desktop_app/mac.rs" "finds_chatgpt_app_with_codex_bundle_identifier" [];
    at "cli/src/desktop_app/mac.rs" "ignores_classic_chatgpt_app" [];
    at "cli/src/desktop_app/mac.rs" "rejects_unsigned_app_with_codex_bundle_identifier"
      [(Await_point, false, "verify_codex_app_bundle")];
    at "cli/src/desktop_app/mac.rs" "rejects_valid_signature_without_openai_signing_identity"
      [(Await_point, false, "verify_codex_app_bundle")];
    at "cli/src/desktop_app/mac.rs" "refuses_to_launch_unsigned_existing_codex_app"
      [(Await_point, false, "open_codex_app")];
    at "cli/src/desktop_app/mac.rs" "parses_mount_point_from_tab_separated_hdiutil_output" [];
    at "cli/src/desktop_app/mac.rs" "parses_mount_point_with_spaces" [];
    at "cli/src/desktop_app/mac.rs" "codex_new_thread_url_encodes_workspace_path" [];

    (* cli/src/desktop_app/windows.rs *)
    at "cli/src/desktop_app/windows.rs" "display_workspace_path_removes_windows_extended_prefix" [];
    at "cli/src/desktop_app/windows.rs" "display_workspace_path_preserves_unc_prefix" [];
    at "cli/src/desktop_app/windows.rs" "display_workspace_path_leaves_regular_paths_unchanged" [];
    at "cli/src/desktop_app/windows.rs" "codex_new_thread_url_encodes_windows_workspace_path" [];
    at "cli/src/desktop_app/windows.rs" "codex_new_thread_url_preserves_verbatim_workspace_path" [];

    (* cli/src/doctor/auth_tests.rs *)
    at "cli/src/doctor/auth_tests.rs" "auth_check_reports_authenticated_workload_identity_without_stored_credentials"
      [(Await_point, false, "build")];

    (* cli/src/doctor/background.rs *)
    at "cli/src/doctor/background.rs" "not_running_background_server_stays_ok_without_version"
      [(Await_point, false, "test_config"); (Await_point, false, "background_server_check")];
    at "cli/src/doctor/background.rs" "running_background_server_reports_app_server_version" [];
    at "cli/src/doctor/background.rs" "failed_version_probe_reports_unavailable"
      [(Await_point, false, "test_config"); (Await_point, false, "background_server_check")];
    at "cli/src/doctor/background.rs" "configured_updates_and_missing_updater_record_are_visible"
      [(Await_point, false, "test_config"); (Await_point, false, "background_server_check")];
    at "cli/src/doctor/background.rs" "invalid_settings_are_not_reported_as_effective" [];

    (* cli/src/doctor/desktop_tests.rs *)
    at "cli/src/doctor/desktop_tests.rs" "current_desktop_session_reports_the_latest_local_handshake" [];
    at "cli/src/doctor/desktop_tests.rs" "failed_handshake_does_not_expose_sensitive_log_fields" [];
    at "cli/src/doctor/desktop_tests.rs" "handshake_failure_in_the_middle_of_a_log_segment_is_detected" [];
    at "cli/src/doctor/desktop_tests.rs" "stopped_desktop_does_not_report_a_failure" [];

    (* cli/src/doctor/disk_tests.rs *)
    at "cli/src/doctor/disk_tests.rs" "disk_capacity_is_reported_without_loaded_configuration" [];
    at "cli/src/doctor/disk_tests.rs" "disk_capacity_thresholds_produce_complete_diagnostics" [];
    at "cli/src/doctor/disk_tests.rs" "disk_measurement_errors_produce_complete_warning_diagnostics" [];
    at "cli/src/doctor/disk_tests.rs" "nonexistent_relative_codex_home_uses_current_directory_capacity" [];

    (* cli/src/doctor/filesystem_paths_tests.rs *)
    at "cli/src/doctor/filesystem_paths_tests.rs" "deduplicates_literal_paths_without_expanding_globs_or_special_paths" [];
    at "cli/src/doctor/filesystem_paths_tests.rs" "attributes_paths_inherited_through_managed_profiles_to_their_config_layer"
      [(Await_point, false, "build"); (Await_point, false, "check")];
    at "cli/src/doctor/filesystem_paths_tests.rs" "returns_when_a_probe_process_does_not_exit"
      [(Instant_now, false, "Instant::now"); (Duration_ctor, false, "from_millis:150"); (Await_point, false, "probe"); (Elapsed_check, false, "started"); (Duration_ctor, false, "from_secs:5")];
    at "cli/src/doctor/filesystem_paths_tests.rs" "blocked_probe_fixture"
      [(Sleep_call, true, "std::thread::sleep:from_secs:30"); (Duration_ctor, false, "from_secs:30")];
    at "cli/src/doctor/filesystem_paths_tests.rs" "attributes_home_relative_subtree_paths_to_their_config_layer"
      [(Await_point, false, "build")];
    at "cli/src/doctor/filesystem_paths_tests.rs" "excludes_scoped_origins_replaced_by_a_scalar_grant"
      [(Await_point, false, "build")];

    (* cli/src/doctor/git.rs *)
    at "cli/src/doctor/git.rs" "warns_when_git_repo_has_no_git_executable" [];
    at "cli/src/doctor/git.rs" "reports_git_candidates_and_repo_metadata" [];

    (* cli/src/doctor/network_tests.rs *)
    at "cli/src/doctor/network_tests.rs" "provider_reachability_rejects_proxy_authentication_challenges"
      [(Await_point, false, "start"); (Await_point, false, "mount"); (Await_point, false, "provider_reachability_check")];

    (* cli/src/doctor/output.rs *)
    at "cli/src/doctor/output.rs" "render_human_report_includes_details_by_default_without_color" [];
    at "cli/src/doctor/output.rs" "render_human_report_snapshot_covers_environment_rows" [];
    at "cli/src/doctor/output.rs" "render_human_report_supports_summary_output_without_color" [];
    at "cli/src/doctor/output.rs" "render_human_report_includes_threads_row_in_environment" [];
    at "cli/src/doctor/output.rs" "render_human_report_includes_memories_db_in_state_health_summary" [];
    at "cli/src/doctor/output.rs" "render_human_report_supports_ascii_output" [];
    at "cli/src/doctor/output.rs" "render_human_report_includes_redacted_details" [];
    at "cli/src/doctor/output.rs" "render_human_report_explains_terminal_warning_issue" [];
    at "cli/src/doctor/output.rs" "render_human_report_promotes_notes_without_changing_statuses" [];
    at "cli/src/doctor/output.rs" "render_human_report_expands_feature_flags_with_all" [];
    at "cli/src/doctor/output.rs" "detail_value_colors_inline_statuses_and_low_signal_values" [];
    at "cli/src/doctor/output.rs" "update_note_emphasizes_available_version_and_dims_context" [];
    at "cli/src/doctor/output.rs" "redact_detail_distinguishes_database_paths_from_field_labels" [];
    at "cli/src/doctor/output.rs" "redact_detail_sanitizes_urls" [];
    at "cli/src/doctor/output.rs" "redact_detail_sanitizes_secret_url_path_segments" [];
    at "cli/src/doctor/output.rs" "redact_detail_preserves_env_var_names" [];
    at "cli/src/doctor/output.rs" "redact_detail_preserves_missing_env_diagnostics" [];
    at "cli/src/doctor/output.rs" "missing_env_diagnostics_in_json_and_text" [];
    at "cli/src/doctor/output.rs" "redact_detail_preserves_secret_presence_booleans" [];
    at "cli/src/doctor/output.rs" "render_human_report_can_emit_color" [];
    at "cli/src/doctor/output.rs" "copyable_items_use_check_status" [];

    (* cli/src/doctor/progress.rs *)
    at "cli/src/doctor/progress.rs" "progress_is_quiet_for_json" [];
    at "cli/src/doctor/progress.rs" "progress_is_quiet_for_non_tty" [];
    at "cli/src/doctor/progress.rs" "progress_is_quiet_for_dumb_terminal" [];
    at "cli/src/doctor/progress.rs" "progress_is_shown_for_human_tty_output" [];

    (* cli/src/doctor/sandbox_tests.rs *)
    at "cli/src/doctor/sandbox_tests.rs" "reports_missing_linux_sandbox_helper"
      [(Await_point, false, "build")];
    at "cli/src/doctor/sandbox_tests.rs" "reports_refresh_failure_after_setup_completed"
      [(Await_point, false, "build")];
    at "cli/src/doctor/sandbox_tests.rs" "rejects_oversized_setup_failure_reports"
      [(Await_point, false, "build")];
    at "cli/src/doctor/sandbox_tests.rs" "reports_malformed_setup_failure_reports"
      [(Await_point, false, "build")];

    (* cli/src/doctor/security_tests.rs *)
    at "cli/src/doctor/security_tests.rs" "no_endpoint_products_require_no_remediation" [];
    at "cli/src/doctor/security_tests.rs" "unavailable_endpoint_inspection_does_not_require_remediation" [];
    at "cli/src/doctor/security_tests.rs" "each_endpoint_product_requires_vendor_specific_app_exclusions" [];
    at "cli/src/doctor/security_tests.rs" "multiple_endpoint_products_each_get_distinct_guidance" [];
    at "cli/src/doctor/security_tests.rs" "endpoint_product_guidance_preserves_structured_json_contract" [];
    at "cli/src/doctor/security_tests.rs" "detected_products_preserve_partial_inspection_visibility" [];

    (* cli/src/doctor/system.rs *)
    at "cli/src/doctor/system.rs" "system_check_reports_os_language_locale_editor_and_pager_env" [];
    at "cli/src/doctor/system.rs" "system_check_handles_missing_os_language" [];

    (* cli/src/doctor/thread_inventory.rs *)
    at "cli/src/doctor/thread_inventory.rs" "thread_inventory_check_ok_when_rollouts_match_db"
      [(Await_point, false, "new"); (Await_point, false, "insert_thread_row"); (Await_point, false, "insert_thread_row"); (Await_point, false, "thread_inventory_check_for_roots")];
    at "cli/src/doctor/thread_inventory.rs" "thread_inventory_check_warns_for_missing_stale_and_mismatched_rows"
      [(Await_point, false, "new"); (Await_point, false, "insert_thread_row"); (Await_point, false, "insert_thread_row"); (Await_point, false, "thread_inventory_check_for_roots")];
    at "cli/src/doctor/thread_inventory.rs" "thread_inventory_check_uses_metadata_id_when_filename_and_db_disagree"
      [(Await_point, false, "new"); (Await_point, false, "insert_thread_row"); (Await_point, false, "thread_inventory_check_for_roots")];
    at "cli/src/doctor/thread_inventory.rs" "thread_inventory_check_ignores_invalid_utf8_after_session_metadata"
      [(Await_point, false, "new"); (Await_point, false, "insert_thread_row"); (Await_point, false, "thread_inventory_check_for_roots")];
    at "cli/src/doctor/thread_inventory.rs" "thread_inventory_check_matches_compressed_rollouts_to_canonical_db_paths"
      [(Await_point, false, "new"); (Await_point, false, "insert_thread_row"); (Await_point, false, "insert_thread_row"); (Await_point, false, "thread_inventory_check_for_roots")];
    at "cli/src/doctor/thread_inventory.rs" "thread_inventory_check_prefers_plain_rollout_over_compressed_sibling"
      [(Await_point, false, "new"); (Await_point, false, "insert_thread_row"); (Await_point, false, "thread_inventory_check_for_roots")];
    at "cli/src/doctor/thread_inventory.rs" "thread_inventory_check_uses_compressed_metadata_id_and_legacy_filename_fallback"
      [(Await_point, false, "new"); (Await_point, false, "insert_thread_row"); (Await_point, false, "insert_thread_row"); (Await_point, false, "thread_inventory_check_for_roots")];
    at "cli/src/doctor/thread_inventory.rs" "thread_inventory_check_reports_corrupt_compressed_rollout_without_stale_row"
      [(Await_point, false, "new"); (Await_point, false, "insert_thread_row"); (Await_point, false, "thread_inventory_check_for_roots")];
    at "cli/src/doctor/thread_inventory.rs" "thread_inventory_check_ignores_compression_temp_files"
      [(Await_point, false, "new"); (Await_point, false, "thread_inventory_check_for_roots")];
    at "cli/src/doctor/thread_inventory.rs" "thread_id_from_rollout_falls_back_for_legacy_non_meta_record"
      [(Await_point, false, "thread_id_from_rollout"); (Await_point, false, "thread_id_from_rollout")];
    at "cli/src/doctor/thread_inventory.rs" "thread_id_from_rollout_uses_metadata_after_pre_header_record"
      [(Await_point, false, "new"); (Await_point, false, "thread_id_from_rollout")];
    at "cli/src/doctor/thread_inventory.rs" "thread_id_from_rollout_uses_metadata_at_header_line_limit"
      [(Await_point, false, "new"); (Await_point, false, "thread_id_from_rollout")];
    at "cli/src/doctor/thread_inventory.rs" "thread_id_from_rollout_stops_after_legacy_header_line_limit"
      [(Await_point, false, "thread_id_from_rollout")];
    at "cli/src/doctor/thread_inventory.rs" "thread_id_from_rollout_rejects_unusable_headers"
      [(Await_point, false, "thread_id_from_rollout")];
    at "cli/src/doctor/thread_inventory.rs" "source_category_coarsens_structured_sources" [];
    at "cli/src/doctor/thread_inventory.rs" "count_summary_caps_distinct_values" [];

    (* cli/src/doctor/title.rs *)
    at "cli/src/doctor/title.rs" "terminal_title_reports_default_items_and_git_project_name" [];
    at "cli/src/doctor/title.rs" "terminal_title_reports_disabled_configuration" [];
    at "cli/src/doctor/title.rs" "terminal_title_reports_project_config_fallback" [];
    at "cli/src/doctor/title.rs" "terminal_title_accepts_configured_items" [];
    at "cli/src/doctor/title.rs" "terminal_title_omits_project_when_project_item_is_not_selected" [];
    at "cli/src/doctor/title.rs" "terminal_title_warns_for_invalid_configured_items" [];
    at "cli/src/doctor/title.rs" "terminal_title_warns_when_all_configured_items_are_invalid" [];
    at "cli/src/doctor/title.rs" "terminal_title_project_value_uses_tui_truncation_shape" [];

    (* cli/src/doctor/updates.rs *)
    at "cli/src/doctor/updates.rs" "version_http_probe_decodes_json_and_rejects_invalid_responses"
      [(Await_point, false, "start"); (Duration_ctor, false, "from_secs:6"); (Await_point, false, "mount"); (Await_point, false, "http_get_json")];
    at "cli/src/doctor/updates.rs" "macos_update_probe_uses_the_persisted_production_appcast_feed" [];
    at "cli/src/doctor/updates.rs" "macos_staged_updates_require_a_newer_matching_extracted_bundle"
      [(Await_point, false, "latest_macos_staged_build"); (Await_point, false, "latest_macos_staged_build")];
    at "cli/src/doctor/updates.rs" "windows_store_updates_compare_all_four_production_build_components" [];
    at "cli/src/doctor/updates.rs" "is_newer_compares_plain_semver" [];
    at "cli/src/doctor/updates.rs" "update_action_labels_install_contexts" [];

    (* cli/src/doctor/windows_dev_drive_tests.rs *)
    at "cli/src/doctor/windows_dev_drive_tests.rs" "the_windows_system_volume_is_not_a_dev_drive" [];

    (* cli/src/doctor/desktop/macos_security_tests.rs *)
    at "cli/src/doctor/desktop/macos_security_tests.rs" "only_matching_enforced_apple_security_events_are_failures" [];
    at "cli/src/doctor/desktop/macos_security_tests.rs" "gatekeeper_failures_require_actionable_security_evidence" [];
    at "cli/src/doctor/desktop/macos_security_tests.rs" "exhaustion_and_unavailable_history_have_actionable_warnings" [];

    (* cli/src/doctor/desktop/windows_security_tests.rs *)
    at "cli/src/doctor/desktop/windows_security_tests.rs" "an_unavailable_reader_is_not_reported_as_clean"
      [(Await_point, false, "collect")];
    at "cli/src/doctor/desktop/windows_security_tests.rs" "every_source_distinguishes_audits_from_blocks" [];
    at "cli/src/doctor/desktop/windows_security_tests.rs" "defender_distinguishes_detection_and_remediation" [];
    at "cli/src/doctor/desktop/windows_security_tests.rs" "only_trusted_codex_executables_are_reported" [];
    at "cli/src/doctor/desktop/windows_security_tests.rs" "evidence_is_bounded_redacted_and_correctly_classified" [];

    (* exec/src/cli_tests.rs *)
    at "exec/src/cli_tests.rs" "cloud_exec_rejects_unsupported_options_before_starting_a_thread" [];
    at "exec/src/cli_tests.rs" "cloud_exec_keeps_explicit_effort_out_of_config_overrides" [];
    at "exec/src/cli_tests.rs" "resume_parses_prompt_after_global_flags" [];
    at "exec/src/cli_tests.rs" "resume_accepts_output_flags_after_subcommand" [];
    at "exec/src/cli_tests.rs" "fork_parses_prompt_after_global_flags" [];
    at "exec/src/cli_tests.rs" "parses_config_isolation_flags" [];
    at "exec/src/cli_tests.rs" "approve_for_me_flag_applies_to_resume_when_passed_at_exec_root" [];
    at "exec/src/cli_tests.rs" "approve_for_me_flag_conflicts_with_other_sandbox_modes" [];
    at "exec/src/cli_tests.rs" "worktree_flag_is_accepted_after_fork_subcommand" [];
    at "exec/src/cli_tests.rs" "worktree_flag_is_accepted_before_fork_subcommand" [];
    at "exec/src/cli_tests.rs" "prompt_options_require_a_local_exec_prompt_resume_or_fork" [];
    at "exec/src/cli_tests.rs" "reviewer_option_rejects_the_auto_review_preset" [];
    at "exec/src/cli_tests.rs" "subagent_preference_follows_the_last_flag_on_local_prompts" [];
    at "exec/src/cli_tests.rs" "subagent_flags_require_a_fresh_local_exec_prompt" [];

    (* exec/src/event_processor_with_human_output_tests.rs *)
    at "exec/src/event_processor_with_human_output_tests.rs" "mcp_progress_prints_changed_messages_for_active_calls" [];
    at "exec/src/event_processor_with_human_output_tests.rs" "turn_diff_notifications_render_only_changes" [];
    at "exec/src/event_processor_with_human_output_tests.rs" "suppresses_final_stdout_message_when_both_streams_are_terminals" [];
    at "exec/src/event_processor_with_human_output_tests.rs" "prints_final_stdout_message_when_stdout_is_not_terminal" [];
    at "exec/src/event_processor_with_human_output_tests.rs" "prints_final_stdout_message_when_stderr_is_not_terminal" [];
    at "exec/src/event_processor_with_human_output_tests.rs" "suppresses_final_stdout_message_when_missing" [];
    at "exec/src/event_processor_with_human_output_tests.rs" "prints_final_tty_message_when_not_yet_rendered" [];
    at "exec/src/event_processor_with_human_output_tests.rs" "suppresses_final_tty_message_when_already_rendered" [];
    at "exec/src/event_processor_with_human_output_tests.rs" "reasoning_text_prefers_summary_when_raw_reasoning_is_hidden" [];
    at "exec/src/event_processor_with_human_output_tests.rs" "reasoning_text_uses_raw_content_when_enabled" [];
    at "exec/src/event_processor_with_human_output_tests.rs" "summarizes_disabled_permission_profile_as_danger_full_access" [];
    at "exec/src/event_processor_with_human_output_tests.rs" "summarizes_external_permission_profile" [];
    at "exec/src/event_processor_with_human_output_tests.rs" "summarizes_managed_workspace_write_permission_profile" [];
    at "exec/src/event_processor_with_human_output_tests.rs" "summarizes_managed_read_only_permission_profile" [];
    at "exec/src/event_processor_with_human_output_tests.rs" "config_summary_entries_include_only_writable_workspace_roots"
      [(Await_point, false, "build")];
    at "exec/src/event_processor_with_human_output_tests.rs" "final_message_from_turn_items_uses_latest_agent_message" [];
    at "exec/src/event_processor_with_human_output_tests.rs" "final_message_from_turn_items_falls_back_to_latest_plan" [];
    at "exec/src/event_processor_with_human_output_tests.rs" "turn_completed_recovers_final_message_from_turn_items" [];
    at "exec/src/event_processor_with_human_output_tests.rs" "turn_completed_overwrites_stale_final_message_from_turn_items" [];
    at "exec/src/event_processor_with_human_output_tests.rs" "turn_completed_preserves_streamed_final_message_when_turn_items_are_empty" [];
    at "exec/src/event_processor_with_human_output_tests.rs" "turn_failed_clears_stale_final_message" [];
    at "exec/src/event_processor_with_human_output_tests.rs" "turn_interrupted_clears_stale_final_message" [];

    (* exec/src/event_processor_with_jsonl_output_tests.rs *)
    at "exec/src/event_processor_with_jsonl_output_tests.rs" "failed_turn_does_not_overwrite_output_last_message_file" [];
    at "exec/src/event_processor_with_jsonl_output_tests.rs" "runtime_warning_emits_a_non_fatal_error_item" [];
    at "exec/src/event_processor_with_jsonl_output_tests.rs" "raw_events_fill_gaps_without_duplicating_typed_items" [];
    at "exec/src/event_processor_with_jsonl_output_tests.rs" "mcp_tool_call_result_preserves_meta_in_jsonl_event" [];

    (* exec/src/lib_tests.rs *)
    at "exec/src/lib_tests.rs" "exec_default_stderr_filter_suppresses_otel_self_diagnostics"
      [(Mutex_create, false, "Mutex::new")];
    at "exec/src/lib_tests.rs" "exec_root_span_can_be_parented_from_trace_context" [];
    at "exec/src/lib_tests.rs" "builds_uncommitted_review_request" [];
    at "exec/src/lib_tests.rs" "builds_commit_review_request_with_title" [];
    at "exec/src/lib_tests.rs" "builds_custom_review_request_trims_prompt" [];
    at "exec/src/lib_tests.rs" "decode_prompt_bytes_strips_utf8_bom" [];
    at "exec/src/lib_tests.rs" "decode_prompt_bytes_decodes_utf16le_bom" [];
    at "exec/src/lib_tests.rs" "decode_prompt_bytes_decodes_utf16be_bom" [];
    at "exec/src/lib_tests.rs" "decode_prompt_bytes_rejects_utf32le_bom" [];
    at "exec/src/lib_tests.rs" "decode_prompt_bytes_rejects_utf32be_bom" [];
    at "exec/src/lib_tests.rs" "decode_prompt_bytes_rejects_invalid_utf8" [];
    at "exec/src/lib_tests.rs" "prompt_with_stdin_context_wraps_stdin_block" [];
    at "exec/src/lib_tests.rs" "prompt_with_stdin_context_preserves_trailing_newline" [];
    at "exec/src/lib_tests.rs" "lagged_event_warning_message_is_explicit" [];
    at "exec/src/lib_tests.rs" "goal_updates_take_effect_in_turn_completion_order" [];
    at "exec/src/lib_tests.rs" "mcp_progress_is_filtered_to_the_primary_turn" [];
    at "exec/src/lib_tests.rs" "runtime_warnings_are_filtered_to_the_primary_thread" [];
    at "exec/src/lib_tests.rs" "cloud_exec_emits_only_the_first_start_for_the_admitted_turn" [];
    at "exec/src/lib_tests.rs" "resume_lookup_model_providers_filters_only_last_lookup"
      [(Await_point, false, "build")];
    at "exec/src/lib_tests.rs" "turn_items_for_thread_returns_matching_turn_items" [];
    at "exec/src/lib_tests.rs" "should_backfill_turn_completed_items_backfills_persisted_summaries_only" [];
    at "exec/src/lib_tests.rs" "canceled_mcp_server_elicitation_response_uses_cancel_action" [];
    at "exec/src/lib_tests.rs" "thread_start_params_include_review_policy_when_review_policy_is_manual_only"
      [(Await_point, false, "build")];
    at "exec/src/lib_tests.rs" "thread_start_params_include_review_policy_when_auto_review_is_enabled"
      [(Await_point, false, "build")];
    at "exec/src/lib_tests.rs" "thread_resume_params_only_include_explicit_approval_overrides"
      [(Await_point, false, "build")];
    at "exec/src/lib_tests.rs" "named_and_legacy_permissions_preserve_managed_fallbacks"
      [(Await_point, false, "build"); (Await_point, false, "build"); (Await_point, false, "build"); (Await_point, false, "build"); (Await_point, false, "build")];
    at "exec/src/lib_tests.rs" "thread_start_params_match_history_to_persistence"
      [(Await_point, false, "build")];
    at "exec/src/lib_tests.rs" "thread_lifecycle_params_preserve_hook_trust_bypass"
      [(Await_point, false, "build")];
    at "exec/src/lib_tests.rs" "active_profile_selection_uses_profile_id_only" [];
    at "exec/src/lib_tests.rs" "thread_lifecycle_params_include_legacy_sandbox_when_no_active_profile"
      [(Await_point, false, "build")];
    at "exec/src/lib_tests.rs" "session_configured_from_thread_response_uses_live_permissions_and_review_policy" [];
    at "exec/src/lib_tests.rs" "session_configured_from_thread_response_preserves_thread_source" [];
    at "exec/src/lib_tests.rs" "session_configured_from_thread_response_preserves_parent_thread_id" [];

    (* exec/src/main_tests.rs *)
    at "exec/src/main_tests.rs" "top_cli_parses_resume_prompt_after_config_flag" [];
    at "exec/src/main_tests.rs" "rejects_unknown_root_override_even_with_resume_overrides" [];

    (* exec/src/remote_tests.rs *)
    at "exec/src/remote_tests.rs" "cloud_exec_only_replaces_output_after_recovering_the_completed_turn"
      [(Async_block, false, "plain"); (Channel_recv, false, "commands"); (Await_point, false, "recv"); (Channel_send, false, "response"); (Channel_recv, false, "commands"); (Await_point, false, "recv"); (Channel_send, false, "response"); (Channel_recv, false, "commands"); (Await_point, false, "recv"); (Channel_send, false, "response"); (Channel_recv, false, "commands"); (Await_point, false, "recv"); (Channel_recv, false, "commands"); (Await_point, false, "recv"); (Channel_send, false, "response"); (Join_macro, true, "tokio::join!")];

    (* arg0/src/janitor_tests.rs *)
    at "arg0/src/janitor_tests.rs" "janitor_keeps_cleaning_after_a_lock_error" [];
    at "arg0/src/janitor_tests.rs" "janitor_keeps_cleaning_after_a_removal_error" [];
    at "arg0/src/janitor_tests.rs" "janitor_skips_dirs_with_open_lock_before_the_owner_locks_it" [];

    (* arg0/src/lib.rs *)
    at "arg0/src/lib.rs" "windows_batch_alias_preserves_unicode_executable_paths" [];
    at "arg0/src/lib.rs" "windows_batch_alias_preserves_cross_volume_executable_paths" [];
    at "arg0/src/lib.rs" "linux_sandbox_exe_path_prefers_codex_linux_sandbox_alias" [];
    at "arg0/src/lib.rs" "path_env_can_prepend_package_path_before_arg0_alias_dir" [];
    at "arg0/src/lib.rs" "temporary_codex_home_warning_explains_how_to_fix_path" [];
    at "arg0/src/lib.rs" "package_path_survives_arg0_alias_setup_failure" [];
    at "arg0/src/lib.rs" "run_main_with_arg0_guard_keeps_aliases_alive_until_main_returns"
      [(Block_on, false, "block_on"); (Async_block, true, "move"); (Yield_now, true, "tokio::task::yield_now"); (Await_point, false, "yield_now")];
    at "arg0/src/lib.rs" "helper_cleanup_is_isolated_from_other_platforms_and_legacy_clients" [];
    at "arg0/src/lib.rs" "janitor_skips_dirs_without_lock_file" [];
    at "arg0/src/lib.rs" "janitor_skips_dirs_with_held_lock" [];
    at "arg0/src/lib.rs" "janitor_removes_dirs_with_unlocked_lock" [];
  ]

let unit_async_case_count = List.length unit_async_cases

let key file name = file ^ "\t" ^ name

let row_keys =
  List.sort String.compare
    (List.map (fun c -> key c.at_file c.at_name)
       unit_async_cases)

let all_entries =
  List.concat_map (fun c -> c.at_entries) unit_async_cases

let kind_count kind =
  List.length
    (List.filter (fun (k, _, _) -> k = kind) all_entries)

let kind_cases kind =
  List.length
    (List.filter
       (fun c ->
         List.exists (fun (k, _, _) -> k = kind)
           c.at_entries)
       unit_async_cases)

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
               c.at_entries)
           kinds)
       unit_async_cases)

let area_of file =
  match String.split_on_char '/' file with
  | area :: _ -> area
  | [] -> ""

let area_entries area =
  List.fold_left
    (fun acc c ->
      acc
      + if area_of c.at_file = area then
          List.length c.at_entries
        else 0)
    0 unit_async_cases

let area_cases area =
  List.length
    (List.filter
       (fun c ->
         area_of c.at_file = area && c.at_entries <> [])
       unit_async_cases)

let unit_async_time_goldens_check () =
  let registry_keys =
    List.sort String.compare
      (List.map
         (fun c ->
           key
             c.Codex_cli_unit_assertion_surface.ua_file
             c.Codex_cli_unit_assertion_surface.ua_name)
         Codex_cli_unit_assertion_registry
         .all_assertion_cases)
  in
  [
    ( "447 unit async rows, set equals assertion \
       registry",
      unit_async_case_count = 447
      && row_keys = registry_keys );
    ( "247 entries in 92 cases, 355 without",
      List.length all_entries = 247
      && List.length
           (List.filter
              (fun c -> c.at_entries <> [])
              unit_async_cases)
         = 92
      && List.length
           (List.filter
              (fun c -> c.at_entries = [])
              unit_async_cases)
         = 355 );
    ( "213 cli, 30 exec, 4 arg0 entries",
      area_entries "cli" = 213
      && area_entries "exec" = 30
      && area_entries "arg0" = 4 );
    ( "80 cli, 11 exec, 1 arg0 cases with entries",
      area_cases "cli" = 80 && area_cases "exec" = 11
      && area_cases "arg0" = 1 );
    ( "max 16 entries in one case",
      List.fold_left
        (fun acc c -> max acc (List.length c.at_entries))
        0 unit_async_cases
      = 16 );
    ( "72 cases carry Await_point entries alone",
      List.length
        (List.filter
           (fun c ->
             c.at_entries <> []
             && List.for_all
                  (fun (k, _, _) -> k = Await_point)
                  c.at_entries)
           unit_async_cases)
      = 72 );
    ( "170 awaits in 89 cases, 45 ?-propagated",
      kind_count Await_point = 170
      && kind_cases Await_point = 89
      && flagged_count Await_point = 45
      && detail_count Await_point "build" = 26
      && detail_count Await_point "insert_thread_row"
         = 12
      && detail_count Await_point "timeout" = 8
      && detail_count Await_point "recv" = 5
      && detail_count Await_point "var:server" = 1 );
    ( "47 distinct awaited callee heads",
      List.length
        (List.sort_uniq String.compare
           (List.filter_map
              (fun (k, _, d) ->
                if k = Await_point then Some d else None)
              all_entries))
      = 47 );
    ( "7 async blocks in 6 cases, 1 move",
      kind_count Async_block = 7
      && kind_cases Async_block = 6
      && flagged_count Async_block = 1
      && cases_with [ Async_block; Join_macro ] = 3 );
    ( "7 spawns in 7 cases, 3 thread joins",
      kind_count Spawn_task = 7
      && kind_cases Spawn_task = 7
      && flagged_count Spawn_task = 4
      && detail_count Spawn_task "std::thread::spawn"
         = 3
      && detail_count Spawn_task "tokio::spawn" = 3
      && detail_count Spawn_task
           "tokio::task::spawn_blocking"
         = 1
      && kind_count Thread_join = 3
      && cases_with [ Spawn_task; Thread_join ] = 3 );
    ( "3 tokio joins, 4 pending futures in 3 cases",
      kind_count Join_macro = 3
      && flagged_count Join_macro = 3
      && kind_count Pending_future = 4
      && kind_cases Pending_future = 3
      && cases_with [ Pending_future; Spawn_task ] = 3 );
    ( "1 abort, 1 yield, 1 block_on, 1 mutex",
      kind_count Abort_task = 1
      && detail_count Abort_task "app_server_task" = 1
      && kind_count Yield_now = 1
      && kind_count Block_on = 1
      && cases_with [ Block_on; Yield_now ] = 1
      && kind_count Mutex_create = 1 );
    ( "5 channel creates in 4 cases, all qualified",
      kind_count Channel_create = 5
      && kind_cases Channel_create = 4
      && flagged_count Channel_create = 5
      && detail_count Channel_create
           "tokio::sync::watch::channel"
         = 3
      && detail_count Channel_create
           "std::sync::mpsc::channel"
         = 1 );
    ( "9 sends in 6 cases, 6 receives in 2",
      kind_count Channel_send = 9
      && kind_cases Channel_send = 6
      && flagged_count Channel_send = 2
      && detail_count Channel_send "response" = 4
      && detail_count Channel_send "chained" = 2
      && kind_count Channel_recv = 6
      && kind_cases Channel_recv = 2
      && detail_count Channel_recv "commands" = 5
      && cases_with [ Channel_send; Channel_recv ] = 2 );
    ( "16 durations in 14 cases, 6 std-qualified",
      kind_count Duration_ctor = 16
      && kind_cases Duration_ctor = 14
      && flagged_count Duration_ctor = 6
      && detail_count Duration_ctor "from_secs:5" = 4
      && detail_count Duration_ctor "from_secs:1" = 3
      && detail_count Duration_ctor "from_millis:10"
         = 2 );
    ( "8 timeouts in 8 cases, every one awaited",
      kind_count Timeout_call = 8
      && kind_cases Timeout_call = 8
      && flagged_count Timeout_call = 6
      && detail_count Timeout_call "from_secs:5" = 3
      && detail_count Timeout_call "from_secs:1" = 3
      && cases_with [ Timeout_call; Await_point ] = 8
      && cases_with [ Timeout_call; Duration_ctor ]
         = 8 );
    ( "2 thread sleeps, 1 advance, 1 instant pair",
      kind_count Sleep_call = 2
      && flagged_count Sleep_call = 2
      && cases_with [ Sleep_call; Duration_ctor ] = 2
      && kind_count Time_advance = 1
      && kind_count Instant_now = 1
      && kind_count Elapsed_check = 1
      && cases_with [ Instant_now; Elapsed_check ] = 1 );
    ( "3 entry cases never await",
      List.length
        (List.filter
           (fun c ->
             c.at_entries <> []
             && not
                  (List.exists
                     (fun (k, _, _) -> k = Await_point)
                     c.at_entries))
           unit_async_cases)
      = 3 );
    ( "detail shapes bounded",
      List.for_all
        (fun (_, _, d) ->
          d <> "" && String.length d <= 48
          && String.for_all
               (fun ch -> ch >= ' ' && ch <= '~')
               d)
        all_entries );
  ]
