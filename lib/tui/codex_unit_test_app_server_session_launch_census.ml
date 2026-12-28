(* Unit-test surface, twenty-first expansion census
   (tui line, 2026-12-27).  App-server session +
   launch cluster after onboarding trust/config:
   app_server_session 47 + lib_tests 42 = 89 of the
   7,407 denominator.  Lion four-way: Pure_semantic
   = A, Mock_io = B (app-server/cloud channel,
   tempdir, socket and rollout harness mocked,
   assertions pinned), Snapshot_golden = D (frame/
   golden format frozen, state/wording pinned),
   Platform_blocked = C (1: the windows elevated-
   listener arm of the daemon socket probe, frozen
   and skip-counted, not fake-cleared; the windows
   path data branches elsewhere run on this Linux
   host).  Census alone does not reduce the
   residual; executable pins live in
   codex_unit_test_app_server_session_launch_checks.
   Dual caliber: A+B semantic pins and D snapshot
   entries are reported separately, never mixed. *)

type classification =
  | Pure_semantic
  | Mock_io
  | Render_frame
  | Snapshot_golden
  | Platform_blocked

let files =
  [ "src/app_server_session.rs"; "src/lib_tests.rs" ]

let entries =
  [
    ("app_server_session.rs", 4119, "picker_views_use_distinct_request_id_namespaces", Mock_io);
    ("app_server_session.rs", 4136, "picker_view_shutdown_preserves_live_event_stream", Mock_io);
    ("app_server_session.rs", 4162, "session_discards_ui_patches_and_keeps_text_before_routing", Mock_io);
    ("app_server_session.rs", 4208, "bootstrap_reuses_prefetched_account_without_another_account_read", Mock_io);
    ("app_server_session.rs", 4338, "bootstrap_reads_account_when_no_prefetched_account_is_available", Mock_io);
    ("app_server_session.rs", 4352, "cloud_bootstrap_waits_for_the_thread_to_supply_its_model", Mock_io);
    ("app_server_session.rs", 4405, "bootstrap_empty_catalog_reports_configuration_error", Snapshot_golden);
    ("app_server_session.rs", 4473, "model_preset_from_api_model_preserves_upgrade_retirement_at", Pure_semantic);
    ("app_server_session.rs", 4510, "app_server_rate_limit_snapshots_deduplicates_top_level_limit_from_map", Pure_semantic);
    ("app_server_session.rs", 4535, "thread_settings_update_compat_detects_unsupported_errors", Pure_semantic);
    ("app_server_session.rs", 4566, "history_pagination_compat_detects_unsupported_server_fields", Pure_semantic);
    ("app_server_session.rs", 4618, "ephemeral_thread_start_does_not_request_paginated_history", Mock_io);
    ("app_server_session.rs", 4636, "cloud_start_resume_and_turn_leave_settings_server_owned", Mock_io);
    ("app_server_session.rs", 4845, "shared_thread_start_preserves_explicit_session_overrides", Mock_io);
    ("app_server_session.rs", 4945, "thread_start_params_include_cwd_for_embedded_sessions", Mock_io);
    ("app_server_session.rs", 4984, "thread_start_params_can_mark_clear_source", Mock_io);
    ("app_server_session.rs", 5000, "embedded_turn_permissions_use_active_profile_selection", Pure_semantic);
    ("app_server_session.rs", 5018, "embedded_turn_permissions_select_profile_id_only", Pure_semantic);
    ("app_server_session.rs", 5037, "turn_permissions_preserve_thread_permissions_without_override", Pure_semantic);
    ("app_server_session.rs", 5049, "legacy_turn_permissions_project_to_sandbox_when_explicitly_overridden", Pure_semantic);
    ("app_server_session.rs", 5068, "legacy_turn_permissions_preserve_workspace_write", Pure_semantic);
    ("app_server_session.rs", 5090, "legacy_turn_permissions_reject_non_cwd_write_roots", Pure_semantic);
    ("app_server_session.rs", 5129, "legacy_turn_permissions_reject_restrictions_lost_by_projection", Pure_semantic);
    ("app_server_session.rs", 5186, "remote_turn_permissions_preserve_active_profile_selection", Pure_semantic);
    ("app_server_session.rs", 5203, "thread_lifecycle_params_omit_local_paths_for_remote_sessions", Mock_io);
    ("app_server_session.rs", 5261, "remote_resume_params_keep_cwd_without_overriding_saved_permissions", Mock_io);
    ("app_server_session.rs", 5285, "sandbox_mode_preserves_workspace_metadata_at_the_destination", Mock_io);
    ("app_server_session.rs", 5311, "sandbox_mode_does_not_project_non_cwd_write_roots_for_remote_sessions", Pure_semantic);
    ("app_server_session.rs", 5346, "sandbox_mode_projects_cwd_write_for_remote_sessions", Pure_semantic);
    ("app_server_session.rs", 5378, "thread_lifecycle_params_forward_explicit_remote_cwd_override_for_remote_sessions", Mock_io);
    ("app_server_session.rs", 5435, "thread_lifecycle_params_forward_config_overrides_and_service_tier", Mock_io);
    ("app_server_session.rs", 5491, "config_overrides_forward_explicit_summary_verbosity_and_web_search", Mock_io);
    ("app_server_session.rs", 5600, "thread_resume_params_can_restore_persisted_model_settings", Mock_io);
    ("app_server_session.rs", 5643, "thread_resume_params_can_rejoin_without_overriding_existing_settings", Mock_io);
    ("app_server_session.rs", 5668, "connected_thread_start_preserves_flex_without_catalog_support", Mock_io);
    ("app_server_session.rs", 5706, "persisted_resume_does_not_forward_implicit_service_tier", Mock_io);
    ("app_server_session.rs", 5801, "side_fork_skips_parent_title_lookup_but_normal_ephemeral_fork_keeps_it", Mock_io);
    ("app_server_session.rs", 5856, "ephemeral_paginated_fork_skips_unsupported_history_hydration", Mock_io);
    ("app_server_session.rs", 5891, "side_fork_uses_one_request_for_long_paginated_history", Mock_io);
    ("app_server_session.rs", 5990, "thread_fork_params_forward_instruction_overrides", Mock_io);
    ("app_server_session.rs", 6027, "cloud_fork_opens_only_the_child_and_reports_its_id_on_failure", Snapshot_golden);
    ("app_server_session.rs", 6088, "side_fork_excludes_turns_without_clearing_regular_ephemeral_fork", Mock_io);
    ("app_server_session.rs", 6135, "terminal_visualization_instructions_are_gated_for_all_tui_thread_flows", Mock_io);
    ("app_server_session.rs", 6224, "resume_response_restores_turns_from_thread_items", Snapshot_golden);
    ("app_server_session.rs", 6551, "session_configured_populates_history_metadata", Mock_io);
    ("app_server_session.rs", 6598, "session_configured_preserves_fork_source_thread_id", Mock_io);
    ("app_server_session.rs", 6636, "status_account_display_from_auth_mode_uses_remapped_plan_labels", Pure_semantic);
    ("lib_tests.rs", 20, "tui_startup_future_stays_bounded", Snapshot_golden);
    ("lib_tests.rs", 41, "cloud_startup_by_id_selects_the_unattached_thread", Mock_io);
    ("lib_tests.rs", 79, "startup_account_errors_preserve_typed_diagnostics", Snapshot_golden);
    ("lib_tests.rs", 116, "server_account_requirement_controls_login_screen", Mock_io);
    ("lib_tests.rs", 156, "provider_setup_wizards_require_eligible_onboarding", Mock_io);
    ("lib_tests.rs", 400, "startup_removes_legacy_tui_log_file", Mock_io);
    ("lib_tests.rs", 414, "startup_services_use_final_cloud_managed_http_policy", Mock_io);
    ("lib_tests.rs", 503, "startup_resume_rejects_guardian_thread", Snapshot_golden);
    ("lib_tests.rs", 546, "startup_resume_and_fork_use_configured_or_explicit_cwd", Mock_io);
    ("lib_tests.rs", 677, "startup_remote_current_cwd_without_override_is_rejected", Mock_io);
    ("lib_tests.rs", 740, "startup_session_cwd_without_metadata_is_rejected", Mock_io);
    ("lib_tests.rs", 782, "alternate_screen_respects_terminal_compatibility_and_overrides", Pure_semantic);
    ("lib_tests.rs", 803, "session_target_display_label_falls_back_to_thread_id", Pure_semantic);
    ("lib_tests.rs", 817, "default_daemon_auto_connect_skips_missing_socket", Mock_io);
    ("lib_tests.rs", 828, "default_daemon_auto_connect_probes_socket_only", Platform_blocked);
    ("lib_tests.rs", 873, "app_server_target_for_launch_uses_local_daemon_for_default_socket", Pure_semantic);
    ("lib_tests.rs", 901, "app_server_target_for_launch_preserves_executor_selection", Pure_semantic);
    ("lib_tests.rs", 920, "explicit_cloud_launch_skips_the_available_local_daemon", Pure_semantic);
    ("lib_tests.rs", 935, "app_server_target_for_launch_prefers_explicit_remote_endpoint", Pure_semantic);
    ("lib_tests.rs", 960, "app_server_target_for_launch_skips_local_daemon_when_launch_config_is_not_replayable", Pure_semantic);
    ("lib_tests.rs", 977, "workload_identity_requires_an_embedded_app_server", Pure_semantic);
    ("lib_tests.rs", 1011, "should_load_configured_environments_for_local_daemon", Pure_semantic);
    ("lib_tests.rs", 1027, "latest_session_lookup_params_keep_local_filters_for_embedded_sessions", Pure_semantic);
    ("lib_tests.rs", 1057, "latest_session_lookup_params_honor_explicit_provider", Pure_semantic);
    ("lib_tests.rs", 1079, "latest_session_lookup_params_omit_local_filters_for_remote_sessions", Pure_semantic);
    ("lib_tests.rs", 1094, "latest_session_lookup_params_can_include_non_interactive_sources", Pure_semantic);
    ("lib_tests.rs", 1115, "latest_session_lookup_params_keep_explicit_cwd_filter_for_remote_sessions", Pure_semantic);
    ("lib_tests.rs", 1135, "latest_session_cwd_filter_respects_scope_options", Pure_semantic);
    ("lib_tests.rs", 1162, "fork_last_filters_latest_session_by_cwd_unless_show_all", Mock_io);
    ("lib_tests.rs", 1278, "latest_session_lookup_falls_back_for_rollout_missing_from_state_db", Mock_io);
    ("lib_tests.rs", 1325, "config_cwd_for_app_server_target_omits_cwd_for_remote_sessions", Mock_io);
    ("lib_tests.rs", 1351, "config_cwd_for_app_server_target_canonicalizes_embedded_cli_cwd", Mock_io);
    ("lib_tests.rs", 1374, "config_cwd_for_app_server_target_canonicalizes_local_daemon_cli_cwd", Mock_io);
    ("lib_tests.rs", 1403, "config_cwd_for_app_server_target_errors_for_missing_embedded_cli_cwd", Mock_io);
    ("lib_tests.rs", 1424, "config_cwd_for_app_server_target_omits_cwd_for_remote_exec_server", Mock_io);
    ("lib_tests.rs", 1487, "embedded_app_server_supports_thread_start_rpc", Mock_io);
    ("lib_tests.rs", 1508, "resume_picker_loads_complete_paginated_and_legacy_transcripts", Mock_io);
    ("lib_tests.rs", 1626, "embedded_app_server_start_failure_is_returned", Mock_io);
    ("lib_tests.rs", 1656, "embedded_state_db_failure_is_typed_for_cli_recovery", Mock_io);
    ("lib_tests.rs", 1687, "embedded_start_rebuilds_a_corrupt_logs_database", Mock_io);
    ("lib_tests.rs", 1710, "config_rebuild_changes_trust_defaults_with_cwd", Mock_io);
    ("lib_tests.rs", 1776, "theme_warning_uses_final_config", Mock_io);
  ]

let count cls =
  List.fold_left
    (fun acc (_, _, _, c) -> if c = cls then acc + 1 else acc)
    0 entries

let skipped_platform_blocked = count Platform_blocked

let census_pin =
  List.length entries = 89
  && count Pure_semantic = 30
  && count Mock_io = 52
  && count Render_frame = 0
  && count Snapshot_golden = 6
  && count Platform_blocked = 1
  && skipped_platform_blocked = 1
