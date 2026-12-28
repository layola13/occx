(* Unit-test surface, tui support round 10 line B census
   (2026-12-28).  bottom_pane proper (composer/picker/
   popup/list) was verified census- and pin-complete by
   name in round 9 line B against every prior census,
   checks module, the verdicts registry and COVERAGE.md,
   so this line takes the adjacent unregistered overlay/
   menu/mention/question popup surfaces on the round-9
   integrated base (registered 6,454, residual 953 of
   7,407): pager overlay 32 + daemon menu 4 + chooser
   hover 1 + plugin catalog 1 + tui-mode picker 1 +
   IDE-context prompt 7 + connector/plugin mentions 4 +
   experimental features 3 + notifications 4 + async
   question replies 5 + assistant directives 6 + app
   command 2 + goal display 2 + motion 2 + permission
   shortcuts 2 + copy mode 1 + right-click paste 1 +
   marketplace upgrade 1 + security setup 2 + warnings
   overlay 4 = 85 gross, all net new, checked name by
   name against COVERAGE.md, DIFFERENTIAL_SCAN_VERDICTS.md
   and every prior census/checks module (names absent as
   quoted pins anywhere in occx/lib/tui).  Lion four-way:
   Pure_semantic = A 51, Mock_io = B 18, Snapshot_golden
   = D 16 (format frozen, state/wording pinned, never
   auto-accepted), Platform_blocked = C 0 (windows arms
   are data branches; nothing skip-counted).  Dual
   caliber, never mixed: A+B = 69 versus D = 16.  Census
   alone does not reduce the residual; executable pins
   live in codex_unit_test_overlay_menu_mention_popup_checks. *)

type classification =
  | Pure_semantic
  | Mock_io
  | Render_frame
  | Snapshot_golden
  | Platform_blocked

let files =
  [
    "src/pager_overlay/transcript_tests.rs";
    "src/pager_overlay.rs";
    "src/pager_overlay/scrolling_tests.rs";
    "src/app/daemon_menu_tests.rs";
    "src/app/tests/sidebar_chooser_hover_tests.rs";
    "src/app/tests/plugin_catalog.rs";
    "tests/suite/tui_mode_picker_tests.rs";
    "src/ide_context/prompt.rs";
    "src/app/connector_mentions_tests.rs";
    "src/app/plugin_mentions.rs";
    "src/app/experimental_features_tests.rs";
    "src/notifications/mod.rs";
    "src/tui/notification_preview_tests.rs";
    "src/async_question_reply_tests.rs";
    "src/assistant_directives_tests.rs";
    "src/app_command_tests.rs";
    "src/goal_display.rs";
    "src/motion.rs";
    "src/app/tests/permission_shortcuts_tests.rs";
    "src/app/tests/copy_mode_tests.rs";
    "src/app/right_click_paste_tests.rs";
    "src/app/tests/marketplace_upgrade_tests.rs";
    "src/app/tests/security_setup_tests.rs";
    "src/app/warnings_tests.rs";
  ]

let entries =
  [
    ("src/pager_overlay/transcript_tests.rs", 33, "empty_pending_select_mode_closes_instead_of_retaining_overlay_focus", Pure_semantic);
    ("src/pager_overlay/transcript_tests.rs", 46, "select_enter_closes_and_remapped_action_marks_in_the_inline_overlay", Pure_semantic);
    ("src/pager_overlay/transcript_tests.rs", 128, "copy_notice_completes_without_a_selection_and_ignores_stale_results", Snapshot_golden);
    ("src/pager_overlay/transcript_tests.rs", 154, "scrolling_prepend_and_resize_preserve_reading_content", Pure_semantic);
    ("src/pager_overlay/transcript_tests.rs", 186, "repeated_prepend_keeps_fork_lineage_first", Pure_semantic);
    ("src/pager_overlay/transcript_tests.rs", 209, "activity_hint_uses_the_configured_pager_jump_binding", Snapshot_golden);
    ("src/pager_overlay/transcript_tests.rs", 268, "pager_bindings_use_rendered_page_height_and_keep_control_f_navigation", Pure_semantic);
    ("src/pager_overlay/transcript_tests.rs", 301, "focus_loss_stops_edge_drag_and_preserves_selection_after_focus_returns", Snapshot_golden);
    ("src/pager_overlay/transcript_tests.rs", 407, "opening_find_retains_the_selected_mutable_revision", Pure_semantic);
    ("src/pager_overlay/transcript_tests.rs", 475, "jump_top_requests_older_history_from_the_bottom", Pure_semantic);
    ("src/pager_overlay/transcript_tests.rs", 491, "paged_yank_copies_once_unless_canceled_or_failed", Mock_io);
    ("src/pager_overlay/transcript_tests.rs", 552, "jump_top_holds_the_visible_page_until_all_history_arrives", Snapshot_golden);
    ("src/pager_overlay/transcript_tests.rs", 619, "highlighting_reveals_prompt_body_when_only_padding_is_visible", Pure_semantic);
    ("src/pager_overlay/transcript_tests.rs", 654, "transcript_overlay_snapshots_paginated_history_states", Snapshot_golden);
    ("src/pager_overlay/transcript_tests.rs", 679, "reaching_the_loaded_top_reveals_only_the_next_page_with_reduced_motion", Pure_semantic);
    ("src/pager_overlay/transcript_tests.rs", 749, "transcript_overlay_preserves_semantic_web_links", Pure_semantic);
    ("src/pager_overlay/transcript_tests.rs", 770, "transcript_overlay_preserves_live_tail_when_prepending_history", Pure_semantic);
    ("src/pager_overlay/transcript_tests.rs", 800, "transcript_overlay_absorbs_older_tail_into_live_without_duplicate_cells", Pure_semantic);
    ("src/pager_overlay/transcript_tests.rs", 843, "transcript_overlay_live_tail_preserves_semantic_web_links", Pure_semantic);
    ("src/pager_overlay/transcript_tests.rs", 873, "transcript_overlay_reuses_identical_live_keys_only_when_cacheable", Pure_semantic);
    ("src/pager_overlay/transcript_tests.rs", 916, "transcript_overlay_history_rebuild_preserves_only_the_live_tail", Snapshot_golden);
    ("src/pager_overlay/transcript_tests.rs", 970, "transcript_overlay_consolidation_remaps_highlight_inside_range", Pure_semantic);
    ("src/pager_overlay/transcript_tests.rs", 997, "transcript_overlay_consolidation_remaps_highlight_after_range", Pure_semantic);
    ("src/pager_overlay/transcript_tests.rs", 1039, "completing_agent_and_plan_streams_preserves_reading_in_later_fragments", Pure_semantic);
    ("src/pager_overlay/transcript_tests.rs", 1129, "navigation_supersedes_home_before_and_after_the_first_draw", Mock_io);
    ("src/pager_overlay/transcript_tests.rs", 1196, "thread_links_return_navigation_to_the_overlay_owner", Mock_io);
    ("src/pager_overlay.rs", 559, "footer_hints_display_chords_without_internal_dispatch_keys", Pure_semantic);
    ("src/pager_overlay.rs", 581, "static_overlay_snapshot_basic", Snapshot_golden);
    ("src/pager_overlay.rs", 594, "static_overlay_wraps_long_lines", Snapshot_golden);
    ("src/pager_overlay.rs", 606, "pager_view_content_height_counts_renderables", Pure_semantic);
    ("src/pager_overlay/scrolling_tests.rs", 18, "scrolled_static_renderables_match_clipped_buffer_slices", Pure_semantic);
    ("src/pager_overlay/scrolling_tests.rs", 72, "fallback_handles_offsets_near_maximum_height", Pure_semantic);
    ("src/app/daemon_menu_tests.rs", 10, "daemon_version_notice_preserves_manual_update_guidance", Snapshot_golden);
    ("src/app/daemon_menu_tests.rs", 66, "daemon_menu_is_read_only_and_confirmation_can_cancel_or_handoff", Snapshot_golden);
    ("src/app/daemon_menu_tests.rs", 297, "unavailable_daemon_menu_offers_guidance_without_update_actions", Mock_io);
    ("src/app/daemon_menu_tests.rs", 326, "managed_policy_removes_daemon_update_actions", Mock_io);
    ("src/app/tests/sidebar_chooser_hover_tests.rs", 7, "hovering_a_saved_chat_highlights_both_lines_without_moving_selection", Snapshot_golden);
    ("src/app/tests/plugin_catalog.rs", 8, "successful_plugin_uninstall_dispatches_plugin_list_refresh", Mock_io);
    ("tests/suite/tui_mode_picker_tests.rs", 7, "tui_mode_picker_applies_only_after_restart", Mock_io);
    ("src/ide_context/prompt.rs", 139, "async_question_reply_stays_recognizable_with_ide_context", Mock_io);
    ("src/ide_context/prompt.rs", 186, "render_prompt_context_matches_app_format", Pure_semantic);
    ("src/ide_context/prompt.rs", 219, "render_prompt_context_omits_empty_context", Pure_semantic);
    ("src/ide_context/prompt.rs", 229, "apply_ide_context_uses_desktop_prompt_request_delimiter", Mock_io);
    ("src/ide_context/prompt.rs", 293, "render_prompt_context_includes_selection_ranges_without_content", Pure_semantic);
    ("src/ide_context/prompt.rs", 334, "render_prompt_context_truncates_large_selection", Pure_semantic);
    ("src/ide_context/prompt.rs", 362, "render_prompt_context_omits_excess_open_tabs", Pure_semantic);
    ("src/app/connector_mentions_tests.rs", 138, "installed_connector_mentions_read_callable_apps_in_bounded_thread_scoped_batches", Mock_io);
    ("src/app/connector_mentions_tests.rs", 158, "installed_connector_mentions_fall_back_for_legacy_app_servers", Mock_io);
    ("src/app/plugin_mentions.rs", 137, "plugin_mentions_use_installed_summaries_and_gui_eligibility", Pure_semantic);
    ("src/app/plugin_mentions.rs", 178, "cloud_mentions_bind_remote_ids_and_normalize_dotted_names", Pure_semantic);
    ("src/app/experimental_features_tests.rs", 49, "experimental_features_use_selected_server_profile_and_preserve_task_settings", Mock_io);
    ("src/app/experimental_features_tests.rs", 165, "statusline_honors_server_requirements_over_conflicting_settings", Pure_semantic);
    ("src/app/experimental_features_tests.rs", 204, "statusline_distinguishes_managed_config_from_an_identical_user_setting", Pure_semantic);
    ("src/notifications/mod.rs", 77, "selects_explicit_notification_method", Pure_semantic);
    ("src/notifications/mod.rs", 88, "supports_osc9_for_supported_terminals", Pure_semantic);
    ("src/notifications/mod.rs", 102, "supports_osc9_for_unsupported_terminals", Pure_semantic);
    ("src/tui/notification_preview_tests.rs", 7, "notification_preview_preserves_disabled_backend_and_focus_policy", Mock_io);
    ("src/async_question_reply_tests.rs", 6, "desktop_question_reply_accepts_single_and_batched_envelopes", Pure_semantic);
    ("src/async_question_reply_tests.rs", 25, "tagged_replies_bound_model_fields_and_preserve_user_mentions", Pure_semantic);
    ("src/async_question_reply_tests.rs", 52, "replies_without_any_bounded_id_keep_plain_single_line_quotes", Pure_semantic);
    ("src/async_question_reply_tests.rs", 72, "editable_question_keeps_literal_commands_and_user_mentions", Pure_semantic);
    ("src/async_question_reply_tests.rs", 93, "malformed_or_embedded_question_envelopes_remain_ordinary_text", Pure_semantic);
    ("src/assistant_directives_tests.rs", 12, "parses_git_receipts_with_unquoted_attributes", Pure_semantic);
    ("src/assistant_directives_tests.rs", 31, "parses_triple_colon_comments_with_escaped_quotes_and_closing_braces", Pure_semantic);
    ("src/assistant_directives_tests.rs", 56, "preserves_artifact_metadata_and_single_quoted_values", Pure_semantic);
    ("src/assistant_directives_tests.rs", 76, "rejects_ambiguous_or_incomplete_directives", Pure_semantic);
    ("src/assistant_directives_tests.rs", 96, "malformed_retries_exhaust_the_shared_scan_budget", Pure_semantic);
    ("src/assistant_directives_tests.rs", 122, "scan_budget_counts_inspected_values_not_the_unread_suffix", Pure_semantic);
    ("src/app_command_tests.rs", 8, "realtime_offer_is_redacted_in_diagnostics_and_preserved_for_signaling", Pure_semantic);
    ("src/app_command_tests.rs", 33, "realtime_speech_is_redacted_in_diagnostics_and_preserved_for_signaling", Pure_semantic);
    ("src/goal_display.rs", 70, "format_goal_elapsed_seconds_is_compact", Pure_semantic);
    ("src/goal_display.rs", 102, "goal_usage_summary_formats_time_and_budgeted_tokens", Pure_semantic);
    ("src/motion.rs", 125, "reduced_motion_activity_indicator_uses_explicit_fallback", Pure_semantic);
    ("src/motion.rs", 145, "reduced_motion_shimmer_text_is_plain_text", Pure_semantic);
    ("src/app/tests/permission_shortcuts_tests.rs", 15, "permission_shortcut_rejections_leave_state_unchanged", Snapshot_golden);
    ("src/app/tests/permission_shortcuts_tests.rs", 72, "permission_shortcut_confirms_without_persisting", Snapshot_golden);
    ("src/app/tests/copy_mode_tests.rs", 6, "empty_owned_copy_reports_feedback", Snapshot_golden);
    ("src/app/right_click_paste_tests.rs", 6, "policy_preserves_explicit_modes_and_terminal_ownership", Pure_semantic);
    ("src/app/tests/marketplace_upgrade_tests.rs", 12, "automatic_marketplace_upgrade_failure_shows_warning", Snapshot_golden);
    ("src/app/tests/security_setup_tests.rs", 18, "security_setup_fetch_with_default_features_uses_authenticated_codex_endpoint", Mock_io);
    ("src/app/tests/security_setup_tests.rs", 199, "security_setup_skips_unavailable_or_mismatched_server_notice", Mock_io);
    ("src/app/warnings_tests.rs", 7, "warnings_hide_and_restore_draft_and_freeze_until_reopened", Snapshot_golden);
    ("src/app/warnings_tests.rs", 196, "warnings_badge_and_pages_work_with_terminal_scrollback", Mock_io);
    ("src/app/warnings_tests.rs", 233, "warnings_changed_details_reappear_and_clear_resets_dismissal", Mock_io);
    ("src/app/warnings_tests.rs", 309, "warnings_keep_remapped_copy_keys_out_of_composer_handlers", Mock_io);
  ]

let count cls =
  List.fold_left
    (fun acc (_, _, _, c) -> if c = cls then acc + 1 else acc)
    0 entries

let skipped_platform_blocked = count Platform_blocked

let census_pin =
  List.length entries = 85
  && count Pure_semantic = 51
  && count Mock_io = 18
  && count Render_frame = 0
  && count Snapshot_golden = 16
  && count Platform_blocked = 0
  && skipped_platform_blocked = 0
