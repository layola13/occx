(* Unit-test surface, tui support round 9 line E census
   (2026-12-27).  Widgets/top-level misc remainder
   cluster (clipboard/theme/terminal/statusline/
   analytics/sidebar class) on the round-8 integrated
   base (registered 5,945, residual 1,462 of 7,407):
   analytics activity_chart 8 + chat_panel 7 + client
   17 + navigation 9 + clipboard routing 11 + worker
   12 + wsl 2 + paste text 2 + paste macos 2 + paste
   windows 1 + paste wsl_image 2 + sidebar linux 3 +
   macos 3 + windows 4 + terminal_stderr 2 = 85 gross,
   all net new (every name checked against all prior
   codex_unit_test_*census*.ml, checks modules, the
   verdicts registry and COVERAGE.md first: 0 already
   registered; two names appear only in occurrence
   harness-name pins, not unit registration).  Lion
   four-way: Pure_semantic = A 11, Mock_io = B 64
   (server/fs/process/pane/async harness),
   Snapshot_golden = D 9 (chart/panel/wording
   snapshots; format frozen, state/wording pinned,
   never auto-accepted), Platform_blocked = C 1
   (ignored X11 native-copy test, skip counted,
   never fake-green).  Dual caliber, never mixed:
   A+B semantic pins 75 versus D snapshot entries 9;
   75 + 9 = 84 executable pins, +1 blocked = 85 gross.
   Census alone does not reduce the residual;
   executable pins live in
   codex_unit_test_widgets_clipboard_analytics_sidebar_checks. *)

type classification =
  | Pure_semantic
  | Mock_io
  | Render_frame
  | Snapshot_golden
  | Platform_blocked

let files =
  [
    "src/analytics/activity_chart_tests.rs";
    "src/analytics/chat_panel_tests.rs";
    "src/analytics/client_tests.rs";
    "src/analytics/navigation_tests.rs";
    "src/clipboard_copy/routing_tests.rs";
    "src/clipboard_copy/worker_tests.rs";
    "src/clipboard_copy/wsl_tests.rs";
    "src/clipboard_paste/macos_tests.rs";
    "src/clipboard_paste/text_tests.rs";
    "src/clipboard_paste/windows_tests.rs";
    "src/clipboard_paste/wsl_image_tests.rs";
    "src/sidebar_file/linux_tests.rs";
    "src/sidebar_file/macos_tests.rs";
    "src/sidebar_file/windows_tests.rs";
    "src/tui/terminal_stderr.rs";
  ]

let entries =
  [
    ("src/analytics/activity_chart_tests.rs", 14, "duplicate_dates_sum_and_negative_values_clamp", Pure_semantic);
    ("src/analytics/activity_chart_tests.rs", 38, "bar_levels_fill_from_bottom", Pure_semantic);
    ("src/analytics/activity_chart_tests.rs", 46, "token_activity_view_aliases_parse", Pure_semantic);
    ("src/analytics/activity_chart_tests.rs", 64, "daily_graph_snapshot_uses_distinct_empty_and_active_cells", Snapshot_golden);
    ("src/analytics/activity_chart_tests.rs", 99, "daily_graph_snapshot_stays_left_aligned_in_wide_terminal", Snapshot_golden);
    ("src/analytics/activity_chart_tests.rs", 120, "weekly_graph_snapshot_renders_bar_chart_and_caption", Snapshot_golden);
    ("src/analytics/activity_chart_tests.rs", 164, "cumulative_graph_snapshot_renders_running_total_bar_chart_and_caption", Snapshot_golden);
    ("src/analytics/activity_chart_tests.rs", 208, "year_window_ignores_other_dates_and_saturates_extreme_totals", Pure_semantic);
    ("src/analytics/chat_panel_tests.rs", 6, "chats_range_controls_and_visible_rows", Mock_io);
    ("src/analytics/chat_panel_tests.rs", 54, "chats_breakdown_ranks_nonzero_groups_and_reflows", Snapshot_golden);
    ("src/analytics/chat_panel_tests.rs", 108, "chats_long_title_keeps_detail_indent_and_counts_missing_estimates", Snapshot_golden);
    ("src/analytics/chat_panel_tests.rs", 123, "unavailable_chats_do_not_open_invisible_details", Mock_io);
    ("src/analytics/chat_panel_tests.rs", 149, "unavailable_chat_titles_are_hidden_in_panel_and_overview", Snapshot_golden);
    ("src/analytics/chat_panel_tests.rs", 166, "moving_chat_selection_collapses_details_before_they_leave_the_viewport", Mock_io);
    ("src/analytics/chat_panel_tests.rs", 186, "chat_help_and_zero_credit_action_follow_account_and_detail_state", Mock_io);
    ("src/analytics/client_tests.rs", 36, "analytics_rejects_account_and_user_changes_before_requests", Mock_io);
    ("src/analytics/client_tests.rs", 53, "analytics_uses_current_server_credentials_and_retries_once_on_unauthorized", Mock_io);
    ("src/analytics/client_tests.rs", 85, "analytics_retries_session_initialization_after_sign_in", Mock_io);
    ("src/analytics/client_tests.rs", 103, "analytics_matches_app_account_routes_and_parameters", Mock_io);
    ("src/analytics/client_tests.rs", 296, "analytics_uses_api_response_for_usage_and_turns_availability", Mock_io);
    ("src/analytics/client_tests.rs", 323, "analytics_reuses_payload_for_grouping_and_rejects_account_changes", Mock_io);
    ("src/analytics/client_tests.rs", 371, "token_model_filter_reuses_the_account_scoped_response", Mock_io);
    ("src/analytics/client_tests.rs", 421, "legacy_usage_falls_back_to_surface_for_attribution_only_groupings", Mock_io);
    ("src/analytics/client_tests.rs", 449, "invalid_ranges_fail_without_requesting_reports", Mock_io);
    ("src/analytics/client_tests.rs", 464, "unknown_plan_exposes_no_credit_breakdowns", Mock_io);
    ("src/analytics/client_tests.rs", 478, "in_flight_account_switch_retains_refresh_guidance", Mock_io);
    ("src/analytics/client_tests.rs", 500, "missing_breakdowns_remain_unavailable", Mock_io);
    ("src/analytics/client_tests.rs", 522, "out_of_range_legacy_rows_do_not_disable_attribution", Mock_io);
    ("src/analytics/client_tests.rs", 557, "invalid_reports_can_retry_without_recreating_the_session", Mock_io);
    ("src/analytics/client_tests.rs", 591, "invalid_cached_breakdowns_are_evicted_before_retry", Mock_io);
    ("src/analytics/client_tests.rs", 650, "live_account_identity_is_visible_and_closing_aborts_pending_loads", Snapshot_golden);
    ("src/analytics/client_tests.rs", 681, "plan_history_rejects_account_change_during_response", Mock_io);
    ("src/analytics/navigation_tests.rs", 22, "vim_chart_navigation_matches_arrows_in_focused_and_dashboard_views", Mock_io);
    ("src/analytics/navigation_tests.rs", 63, "vim_plan_navigation_preserves_independent_windows_and_collapses_old_details", Mock_io);
    ("src/analytics/navigation_tests.rs", 121, "vim_summary_navigation_scrolls_like_arrows", Mock_io);
    ("src/analytics/navigation_tests.rs", 153, "vim_chat_navigation_expands_collapses_and_moves_like_arrows", Mock_io);
    ("src/analytics/navigation_tests.rs", 202, "configured_dashboard_accept_precedes_report_shortcuts", Mock_io);
    ("src/analytics/navigation_tests.rs", 235, "configured_question_mark_keeps_its_action_and_hides_help_hint", Mock_io);
    ("src/analytics/navigation_tests.rs", 259, "configured_vim_keys_win_over_horizontal_aliases", Mock_io);
    ("src/analytics/navigation_tests.rs", 275, "vim_aliases_respect_removed_and_remapped_arrows", Mock_io);
    ("src/analytics/navigation_tests.rs", 299, "horizontal_aliases_ignore_modifiers_and_release_but_accept_repeat", Mock_io);
    ("src/clipboard_copy/routing_tests.rs", 15, "local_tmux_preserves_native_html_when_terminal_silently_rejects_copy", Mock_io);
    ("src/clipboard_copy/routing_tests.rs", 46, "copy_uses_osc52_when_tmux_fails_even_if_native_copy_succeeds", Mock_io);
    ("src/clipboard_copy/routing_tests.rs", 84, "terminal_only_copy_reports_the_send_result", Mock_io);
    ("src/clipboard_copy/routing_tests.rs", 114, "oversized_dev_container_copy_can_keep_native_ownership_without_confirming_delivery", Mock_io);
    ("src/clipboard_copy/routing_tests.rs", 143, "rex_selects_osc52_without_ssh_or_tmux", Pure_semantic);
    ("src/clipboard_copy/routing_tests.rs", 151, "osc52_forwarding_runs_even_when_native_copy_succeeds", Mock_io);
    ("src/clipboard_copy/routing_tests.rs", 179, "oversized_tmux_copy_preserves_native_copy", Mock_io);
    ("src/clipboard_copy/routing_tests.rs", 212, "empty_copy_reports_failure_without_touching_clipboards", Snapshot_golden);
    ("src/clipboard_copy/routing_tests.rs", 226, "confirmed_copy_without_new_lease_preserves_native_ownership", Pure_semantic);
    ("src/clipboard_copy/routing_tests.rs", 238, "native_copy_keeps_text_and_html_available_after_the_write", Platform_blocked);
    ("src/clipboard_copy/routing_tests.rs", 258, "screen_forwards_one_complete_osc52_across_bounded_passthrough_strings", Pure_semantic);
    ("src/clipboard_copy/worker_tests.rs", 16, "test_tuis_paste_their_own_clipboard_and_primary_selections", Mock_io);
    ("src/clipboard_copy/worker_tests.rs", 50, "cloud_config_completion_does_not_wait_for_the_clipboard", Mock_io);
    ("src/clipboard_copy/worker_tests.rs", 95, "blocked_copy_allows_overlay_exit_rejects_backlog_and_wakes_completion", Mock_io);
    ("src/clipboard_copy/worker_tests.rs", 210, "dropping_worker_does_not_wait_for_blocked_backend", Mock_io);
    ("src/clipboard_copy/worker_tests.rs", 245, "expired_setup_discards_delivery_and_keeps_worker_busy_until_it_returns", Mock_io);
    ("src/clipboard_copy/worker_tests.rs", 319, "drop_waits_for_response_channel_disconnect", Mock_io);
    ("src/clipboard_copy/worker_tests.rs", 349, "delivery_claim_cannot_be_abandoned", Mock_io);
    ("src/clipboard_copy/worker_tests.rs", 368, "right_click_paste_uses_normal_input_and_discards_stale_reads", Mock_io);
    ("src/clipboard_copy/worker_tests.rs", 585, "expired_text_read_rejects_backlog_and_discards_late_completion", Mock_io);
    ("src/clipboard_copy/worker_tests.rs", 637, "cloud_handoff_keeps_an_owned_clipboard_read_until_completion_or_input", Mock_io);
    ("src/clipboard_copy/worker_tests.rs", 735, "latest_primary_is_published_before_read_but_does_not_preempt_explicit_copy", Mock_io);
    ("src/clipboard_copy/worker_tests.rs", 819, "cancelling_owners_after_poll_drops_deferred_work_without_releasing_worker_early", Mock_io);
    ("src/clipboard_copy/wsl_tests.rs", 8, "installed_adapter_receives_compatible_command_and_never_copies_expired_work", Mock_io);
    ("src/clipboard_copy/wsl_tests.rs", 78, "stalled_input_and_stalled_exit_are_reaped_before_returning", Mock_io);
    ("src/clipboard_paste/macos_tests.rs", 23, "tiff_item_precedes_later_png", Pure_semantic);
    ("src/clipboard_paste/macos_tests.rs", 34, "jpeg_item_precedes_later_png", Pure_semantic);
    ("src/clipboard_paste/text_tests.rs", 5, "text_preserves_whitespace_and_rejects_late_or_oversized_reads", Pure_semantic);
    ("src/clipboard_paste/text_tests.rs", 17, "command_drains_large_output_and_bounds_waiting", Mock_io);
    ("src/clipboard_paste/windows_tests.rs", 6, "dibv5_preserves_pixels_and_respects_allocation_limits", Pure_semantic);
    ("src/clipboard_paste/wsl_image_tests.rs", 7, "interrupted_reads_reap_the_provider", Mock_io);
    ("src/clipboard_paste/wsl_image_tests.rs", 40, "binary_output_is_complete_or_rejected_at_the_limit", Mock_io);
    ("src/sidebar_file/linux_tests.rs", 8, "portal_failure_requests_fallback_but_user_cancellation_does_not", Mock_io);
    ("src/sidebar_file/linux_tests.rs", 25, "file_descriptor_stays_bound_to_the_observed_file", Mock_io);
    ("src/sidebar_file/linux_tests.rs", 51, "moving_a_resolved_ancestor_invalidates_the_guard_but_sibling_edits_do_not", Mock_io);
    ("src/sidebar_file/macos_tests.rs", 7, "transcript_viewers_include_system_safari_but_exclude_project_apps", Mock_io);
    ("src/sidebar_file/macos_tests.rs", 16, "transcript_clicks_recheck_files_before_open_or_reveal", Mock_io);
    ("src/sidebar_file/macos_tests.rs", 62, "finder_reveals_the_previewed_file_without_opening_it", Mock_io);
    ("src/sidebar_file/windows_tests.rs", 8, "transcript_handoff_pins_documents_and_parents_until_canceled", Mock_io);
    ("src/sidebar_file/windows_tests.rs", 37, "desktop_handle_excludes_writes_and_replacement_during_dispatch", Mock_io);
    ("src/sidebar_file/windows_tests.rs", 51, "preview_holds_parents_and_file_until_the_server_read_finishes", Mock_io);
    ("src/sidebar_file/windows_tests.rs", 83, "preview_rejects_oversize_and_reveal_only_files", Mock_io);
    ("src/tui/terminal_stderr.rs", 254, "suppresses_stderr_only_while_terminal_is_owned", Mock_io);
    ("src/tui/terminal_stderr.rs", 284, "preserves_stderr_when_already_redirected", Mock_io);
  ]

let count cls =
  List.fold_left
    (fun acc (_, _, _, c) -> if c = cls then acc + 1 else acc)
    0 entries

let skipped_platform_blocked = count Platform_blocked

let census_pin =
  List.length entries = 85
  && count Pure_semantic = 11
  && count Mock_io = 64
  && count Render_frame = 0
  && count Snapshot_golden = 9
  && count Platform_blocked = 1
  && skipped_platform_blocked = 1
