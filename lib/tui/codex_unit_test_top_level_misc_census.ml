(* Unit-test surface, tui support round 2 E census
   (sandbox line supporting tui, 2026-12-27).
   Top-level misc cluster, top-level files only (no
   app/ overlap): clipboard_copy 18 + clipboard_html
   5 + clipboard_paste 11 + clipboard_paste_tests 2
   + config_update 5 + cwd_prompt 11 +
   dynamic_tools_response 2 + dynamic_tools 15 +
   experimental_features 2 + daemon_recovery 1 +
   daemon_startup 8 + device_login 6 +
   backend_banners 2 = 88 of the 7,407 denominator.
   Every name checked against all prior
   codex_unit_test_*census*.ml and verdicts first:
   0 already mapped, gross = net new 88; top_level_
   text, analytics_sidebar_dots and onboarding_config
   clusters avoided.  Lion four-way: Pure_semantic
   = A (35), Mock_io = B (39, backend/channel/RPC
   harness mocked, assertions pinned),
   Snapshot_golden = D (12, frame/golden format
   frozen, state/wording pinned), Platform_blocked
   = C (2: cfg(windows) WSL image helper and
   cfg(windows) unprotected-socket arm, skip-counted,
   never fake-cleared).  Census alone does not reduce
   the residual; executable pins live in
   codex_unit_test_top_level_misc_checks (86 pins;
   the 2 blocked arms have no pin).  Dual caliber:
   A+B semantic pins 74 and D snapshot entries 12
   reported separately, never mixed. *)

type classification =
  | Pure_semantic
  | Mock_io
  | Render_frame
  | Snapshot_golden
  | Platform_blocked

let files =
  [
    "src/clipboard_copy.rs";
    "src/clipboard_html_tests.rs";
    "src/clipboard_paste.rs";
    "src/clipboard_paste_tests.rs";
    "src/config_update_tests.rs";
    "src/cwd_prompt.rs";
    "src/dynamic_tools_response_tests.rs";
    "src/dynamic_tools_tests.rs";
    "src/experimental_features_tests.rs";
    "src/daemon_recovery_tests.rs";
    "src/daemon_startup_tests.rs";
    "src/device_login_tests.rs";
    "src/backend_banners_tests.rs";
  ]

let entries =
  [
    ("clipboard_copy.rs", 406, "osc52_encoding_roundtrips", Pure_semantic);
    ("clipboard_copy.rs", 420, "osc52_rejects_payload_larger_than_limit", Pure_semantic);
    ("clipboard_copy.rs", 432, "osc52_wraps_tmux_passthrough", Pure_semantic);
    ("clipboard_copy.rs", 440, "write_osc52_to_writer_emits_sequence_verbatim", Mock_io);
    ("clipboard_copy.rs", 448, "ssh_on_wsl_with_forwarded_x11_uses_native_clipboard", Mock_io);
    ("clipboard_copy.rs", 466, "ssh_on_wsl_attempts_windows_and_osc52", Mock_io);
    ("clipboard_copy.rs", 502, "ssh_reports_failure_when_all_backends_fail", Mock_io);
    ("clipboard_copy.rs", 543, "ssh_on_wsl_inside_tmux_attempts_windows_and_tmux", Mock_io);
    ("clipboard_copy.rs", 578, "ssh_inside_tmux_falls_back_to_osc52_when_tmux_copy_fails", Mock_io);
    ("clipboard_copy.rs", 613, "ssh_inside_tmux_reports_tmux_and_osc52_errors_when_both_fail", Snapshot_golden);
    ("clipboard_copy.rs", 631, "local_uses_native_clipboard_first", Mock_io);
    ("clipboard_copy.rs", 661, "local_copy_offers_html_only_for_markdown", Mock_io);
    ("clipboard_copy.rs", 694, "local_non_wsl_falls_back_to_osc52_when_native_fails", Mock_io);
    ("clipboard_copy.rs", 725, "local_tmux_fallback_prefers_tmux_when_native_fails", Mock_io);
    ("clipboard_copy.rs", 763, "local_wsl_uses_windows_and_skips_osc52_on_success", Mock_io);
    ("clipboard_copy.rs", 793, "local_wsl_falls_back_to_osc52_when_powershell_fails", Mock_io);
    ("clipboard_copy.rs", 823, "local_reports_both_errors_when_native_and_osc52_fail", Mock_io);
    ("clipboard_copy.rs", 859, "local_wsl_reports_windows_and_osc52_errors_when_all_fail", Mock_io);
    ("clipboard_html_tests.rs", 5, "markdown_clipboard_preserves_rich_formatting", Snapshot_golden);
    ("clipboard_html_tests.rs", 15, "markdown_clipboard_preserves_local_link_destinations", Snapshot_golden);
    ("clipboard_html_tests.rs", 36, "markdown_clipboard_images_are_inert", Pure_semantic);
    ("clipboard_html_tests.rs", 48, "markdown_clipboard_escapes_raw_html_and_rejects_unsafe_destinations", Pure_semantic);
    ("clipboard_html_tests.rs", 71, "markdown_clipboard_unwraps_table_fences_independent_of_tui_preferences", Pure_semantic);
    ("clipboard_paste.rs", 549, "collapses_whitespace", Pure_semantic);
    ("clipboard_paste.rs", 564, "normalize_file_url", Pure_semantic);
    ("clipboard_paste.rs", 571, "normalize_shell_escaped_single_path", Pure_semantic);
    ("clipboard_paste.rs", 578, "normalize_simple_quoted_path_fallback", Pure_semantic);
    ("clipboard_paste.rs", 585, "normalize_single_quoted_unix_path", Pure_semantic);
    ("clipboard_paste.rs", 592, "normalize_multiple_tokens_returns_none", Pure_semantic);
    ("clipboard_paste.rs", 600, "pasted_image_format_png_jpeg_unknown", Pure_semantic);
    ("clipboard_paste.rs", 624, "normalize_windows_paths_with_spaces", Pure_semantic);
    ("clipboard_paste.rs", 658, "windows_path_fallback_requires_missing_wslpath_and_default_mount", Mock_io);
    ("clipboard_paste.rs", 685, "normalize_unc_windows_path", Pure_semantic);
    ("clipboard_paste.rs", 695, "pasted_image_format_with_windows_style_paths", Pure_semantic);
    ("clipboard_paste_tests.rs", 8, "clipboard_images_prefer_all_decodable_files_in_clipboard_order", Mock_io);
    ("clipboard_paste_tests.rs", 32, "wsl_helper_handles_bitmap_and_raw_png_without_accessing_the_clipboard", Platform_blocked);
    ("config_update_tests.rs", 13, "app_scoped_key_path_quotes_dotted_app_ids", Pure_semantic);
    ("config_update_tests.rs", 21, "trusted_project_edit_targets_project_trust_level", Pure_semantic);
    ("config_update_tests.rs", 33, "remote_project_trust_guards_thread_start_and_preserves_repository_decisions", Mock_io);
    ("config_update_tests.rs", 318, "format_config_error_preserves_server_validation_message", Pure_semantic);
    ("config_update_tests.rs", 334, "effective_defaults_accept_foreign_layer_paths", Pure_semantic);
    ("cwd_prompt.rs", 376, "cwd_prompt_snapshot", Snapshot_golden);
    ("cwd_prompt.rs", 387, "cwd_prompt_fork_snapshot", Snapshot_golden);
    ("cwd_prompt.rs", 405, "cwd_prompt_remote_exec_snapshot", Snapshot_golden);
    ("cwd_prompt.rs", 429, "cwd_prompt_remembered_current_snapshot", Snapshot_golden);
    ("cwd_prompt.rs", 453, "cwd_prompt_selects_session_by_default", Pure_semantic);
    ("cwd_prompt.rs", 460, "cwd_prompt_can_select_current", Pure_semantic);
    ("cwd_prompt.rs", 468, "narrow_picker_keeps_selected_choice_and_escape_uses_session", Snapshot_golden);
    ("cwd_prompt.rs", 488, "cwd_prompt_omits_unusable_remembered_current_choice", Pure_semantic);
    ("cwd_prompt.rs", 505, "cwd_prompt_ctrl_c_exits_instead_of_selecting", Pure_semantic);
    ("cwd_prompt.rs", 513, "cwd_prompt_remembered_choices_select_and_persist_matching_directory", Mock_io);
    ("cwd_prompt.rs", 564, "cwd_prompt_persistence_failure_snapshot", Snapshot_golden);
    ("dynamic_tools_response_tests.rs", 5, "oversized_wait_preserves_every_target_and_marks_shortened_answers", Pure_semantic);
    ("dynamic_tools_response_tests.rs", 41, "oversized_list_preserves_entries_and_pagination", Pure_semantic);
    ("dynamic_tools_tests.rs", 154, "cancelling_discovery_releases_new_and_unclaimed_resumed_threads", Mock_io);
    ("dynamic_tools_tests.rs", 216, "cancelled_registration_waits_for_the_ui_before_releasing_ownership", Mock_io);
    ("dynamic_tools_tests.rs", 267, "stalled_background_discovery_does_not_block_validation", Mock_io);
    ("dynamic_tools_tests.rs", 310, "stalled_resume_config_leaves_automatic_daybreak_with_the_host", Mock_io);
    ("dynamic_tools_tests.rs", 367, "failed_background_validation_releases_only_the_requested_subscription", Mock_io);
    ("dynamic_tools_tests.rs", 526, "read_thread_returns_the_newest_twenty_items_in_order", Mock_io);
    ("dynamic_tools_tests.rs", 559, "oversized_read_preserves_answer_in_next_model_request", Mock_io);
    ("dynamic_tools_tests.rs", 701, "delegated_prompts_match_desktop_xml_contract", Pure_semantic);
    ("dynamic_tools_tests.rs", 736, "activity_metadata_is_retained_without_including_outputs", Pure_semantic);
    ("dynamic_tools_tests.rs", 863, "reading_another_chats_remote_history_does_not_export_its_selectors", Pure_semantic);
    ("dynamic_tools_tests.rs", 912, "file_backed_image_generation_is_retained_as_a_reference", Pure_semantic);
    ("dynamic_tools_tests.rs", 949, "task_management_tools_use_existing_app_server_operations", Mock_io);
    ("dynamic_tools_tests.rs", 1128, "wait_threads_preserves_snapshots_and_rejects_self_wait", Mock_io);
    ("dynamic_tools_tests.rs", 1221, "task_creation_and_followup_start_background_turns", Mock_io);
    ("dynamic_tools_tests.rs", 1354, "non_openai_background_turn_skips_discovery", Mock_io);
    ("experimental_features_tests.rs", 13, "experimental_features_rpc_paginates_thread_config_and_bounds_bad_servers", Mock_io);
    ("experimental_features_tests.rs", 156, "experimental_feature_writes_use_server_defaults_and_refresh_configured_values", Mock_io);
    ("daemon_recovery_tests.rs", 11, "daemon_recovery_requires_explicit_restart_and_defaults_to_cancel", Snapshot_golden);
    ("daemon_startup_tests.rs", 9, "feature_overrides_allow_daemon_without_allowing_arbitrary_config", Pure_semantic);
    ("daemon_startup_tests.rs", 51, "daemon_launch_telemetry_counts_one_failure_without_exposing_unknown_os_codes", Mock_io);
    ("daemon_startup_tests.rs", 88, "daemon_launch_telemetry_records_once_on_connection_update_or_early_return", Pure_semantic);
    ("daemon_startup_tests.rs", 108, "daemon_feature_compatibility_respects_required_and_optional_attachment", Mock_io);
    ("daemon_startup_tests.rs", 289, "daemon_connection_rejects_unprotected_socket_before_handshake", Platform_blocked);
    ("daemon_startup_tests.rs", 307, "daemon_startup_falls_back_only_for_implicit_endpoints", Mock_io);
    ("daemon_startup_tests.rs", 391, "daemon_eligibility_preserves_launch_options_and_explains_exclusions", Pure_semantic);
    ("daemon_startup_tests.rs", 485, "daemon_exclusion_warning_snapshot", Snapshot_golden);
    ("device_login_tests.rs", 18, "device_prompt_shows_where_to_enter_the_code_and_how_to_cancel", Snapshot_golden);
    ("device_login_tests.rs", 39, "login_success_is_not_lost_while_waiting_for_the_device_code", Mock_io);
    ("device_login_tests.rs", 78, "losing_the_connection_during_device_login_explains_how_to_recover", Mock_io);
    ("device_login_tests.rs", 99, "selecting_openai_skips_gateway_sign_in", Mock_io);
    ("device_login_tests.rs", 129, "legacy_servers_skip_device_login_but_current_servers_report_read_errors", Mock_io);
    ("device_login_tests.rs", 158, "resuming_a_running_thread_signs_in_to_its_saved_gateway", Mock_io);
    ("backend_banners_tests.rs", 6, "parse_rejects_more_actions_than_the_inline_banner_can_display", Pure_semantic);
    ("backend_banners_tests.rs", 33, "parse_rejects_unsupported_or_unrenderable_content", Pure_semantic);
  ]

let count cls =
  List.fold_left
    (fun acc (_, _, _, c) -> if c = cls then acc + 1 else acc)
    0 entries

let skipped_platform_blocked = count Platform_blocked

let census_pin =
  List.length entries = 88
  && count Pure_semantic = 35
  && count Mock_io = 39
  && count Render_frame = 0
  && count Snapshot_golden = 12
  && count Platform_blocked = 2
  && skipped_platform_blocked = 2
