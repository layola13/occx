(* Unit-test surface, tui support round 8 line A census
   (2026-12-27).  App startup-frame/transcript cluster on
   the round-7 integrated base (registered 5,439, residual
   1,968 of 7,407): fresh_sparkle 11 + startup_frame 7 +
   startup_prompts 5 + startup_warnings 5 + model_welcome
   7 + empty_state_animation 5 + conversation_width 7 +
   local_command_scroll 10 + resize_reflow 9 +
   transcript_export 7 + transcript_composer 7 +
   statusline_picker 6 = 86 gross, all net new, checked
   by name against every prior codex_unit_test_*census*.ml,
   checks modules, the verdicts registry and COVERAGE.md
   (chatwidget remainder is only the two status_state
   tests already counted in the expansion round, not
   re-claimed); blocked 0.  Lion four-way by primary
   assertion surface: Pure_semantic = A, Mock_io = B
   (app/frame/fs harness mocked, order and outcome
   pinned), Snapshot_golden = D (golden format frozen,
   state/wording pinned, never auto-accepted),
   Platform_blocked = C (0; no cfg(windows/macOS) arm in
   this cluster, nothing skip-counted, nothing
   fake-cleared).  Dual caliber, never mixed: A+B
   semantic pins versus D snapshot entries, counted in
   census_pin below.  Pin/live double count: pins are the
   executable checks in
   codex_unit_test_app_startup_frame_transcript_checks;
   live-wired count is registered separately in
   COVERAGE/verdicts and is not conflated with the pin
   count.  Census alone does not reduce the residual. *)

type classification =
  | Pure_semantic
  | Mock_io
  | Render_frame
  | Snapshot_golden
  | Platform_blocked

let files =
  [ "src/app/tests/fresh_sparkle_tests.rs";
    "src/app/tests/startup_frame_tests.rs";
    "src/app/startup_prompts.rs";
    "src/app/tests/startup_warnings_tests.rs";
    "src/app/model_welcome_tests.rs";
    "src/app/empty_state_animation_tests.rs";
    "src/app/tests/conversation_width_tests.rs";
    "src/app/tests/local_command_scroll_tests.rs";
    "src/app/resize_reflow_tests.rs";
    "src/app/transcript_export_tests.rs";
    "src/app/tests/transcript_composer.rs";
    "src/app/statusline_picker_tests.rs" ]

let entries =
  [
    ("fresh_sparkle_tests.rs", 88, "only_a_confirmed_empty_new_task_shows_the_sparkle", Mock_io);
    ("fresh_sparkle_tests.rs", 140, "disconnected_sparkle_input_routed_by_app_consumes_the_opportunity_without_drawing", Mock_io);
    ("fresh_sparkle_tests.rs", 188, "commands_can_precede_the_sparkle_but_inserted_or_typed_drafts_cannot", Mock_io);
    ("fresh_sparkle_tests.rs", 285, "overlays_shortcuts_and_key_chords_leave_the_main_sparkle_untouched", Mock_io);
    ("fresh_sparkle_tests.rs", 348, "a_command_pending_on_fresh_astra_start_can_finish_before_the_sparkle", Mock_io);
    ("fresh_sparkle_tests.rs", 376, "only_confirmed_picker_model_changes_can_arm_the_sparkle", Mock_io);
    ("fresh_sparkle_tests.rs", 483, "astra_picker_confirms_the_model_at_application_after_an_automatic_update", Snapshot_golden);
    ("fresh_sparkle_tests.rs", 582, "astra_picker_xhigh_applies_on_a_bounded_stack", Mock_io);
    ("fresh_sparkle_tests.rs", 655, "session_only_astra_picker_shows_stars_only_on_an_untouched_task", Snapshot_golden);
    ("fresh_sparkle_tests.rs", 745, "a_read_only_command_can_return_to_active_stars_but_mention_ends_them", Mock_io);
    ("fresh_sparkle_tests.rs", 775, "early_input_and_real_work_consume_the_sparkle", Mock_io);
    ("startup_frame_tests.rs", 20, "getting_started_disappears_on_first_submission", Mock_io);
    ("startup_frame_tests.rs", 67, "getting_started_survives_startup_notices_until_queued_command_runs", Mock_io);
    ("startup_frame_tests.rs", 125, "startup_draft_shortcut_guide_stays_inside_the_conversation", Snapshot_golden);
    ("startup_frame_tests.rs", 163, "owned_startup_hides_tip_in_transcript", Snapshot_golden);
    ("startup_frame_tests.rs", 239, "owned_startup_preserves_loading_until_resume_replay_is_applied", Mock_io);
    ("startup_frame_tests.rs", 316, "owned_startup_renders_visible_decisions_and_overview_before_pending_events", Snapshot_golden);
    ("startup_frame_tests.rs", 348, "inline_startup_still_renders_with_pending_history", Mock_io);
    ("startup_prompts.rs", 440, "normalize_harness_overrides_resolves_relative_add_dirs", Pure_semantic);
    ("startup_prompts.rs", 500, "skill_load_warning_state_reemits_after_error_clears", Pure_semantic);
    ("startup_prompts.rs", 516, "skill_load_warning_state_displays_new_message_for_active_path", Pure_semantic);
    ("startup_prompts.rs", 532, "skill_load_warnings_suppress_repeats_until_cleared", Pure_semantic);
    ("startup_prompts.rs", 554, "repeated_active_skill_load_warning_renders_once", Snapshot_golden);
    ("startup_warnings_tests.rs", 46, "deprecation_delivery_deduplicates_retained_transcript", Snapshot_golden);
    ("startup_warnings_tests.rs", 143, "startup_warnings_preserve_stream_repair_and_backtrack_selection", Mock_io);
    ("startup_warnings_tests.rs", 186, "mcp_startup_summary_counts_servers_and_sign_in_subset", Pure_semantic);
    ("startup_warnings_tests.rs", 237, "startup_warnings_wait_for_splash_and_coalesce_with_full_details", Mock_io);
    ("startup_warnings_tests.rs", 266, "startup_skill_load_order_preserves_runtime_error_recurrence", Mock_io);
    ("model_welcome_tests.rs", 21, "blossom_dots_arrive_before_the_star_stops", Snapshot_golden);
    ("model_welcome_tests.rs", 75, "settled_welcome_keeps_a_few_lights_moving_even_with_a_draft", Snapshot_golden);
    ("model_welcome_tests.rs", 117, "intro_retires_on_a_successor_or_at_midnight_pacific", Pure_semantic);
    ("model_welcome_tests.rs", 137, "offers_respect_version_family_and_supported_efforts", Pure_semantic);
    ("model_welcome_tests.rs", 162, "fresh_and_resumed_trials_only_accept_a_visible_action", Mock_io);
    ("model_welcome_tests.rs", 496, "new_threads_follow_access_and_preserve_deliberate_choices", Mock_io);
    ("model_welcome_tests.rs", 605, "restored_threads_preserve_effort_and_require_enterprise_opt_in", Mock_io);
    ("empty_state_animation_tests.rs", 40, "fresh_logo_returns_only_to_the_ordinary_composer", Mock_io);
    ("empty_state_animation_tests.rs", 91, "non_startup_history_dismisses_logo_until_a_new_thread", Mock_io);
    ("empty_state_animation_tests.rs", 179, "empty_state_animation_preserves_header_cursor_and_footer", Snapshot_golden);
    ("empty_state_animation_tests.rs", 250, "submitting_a_draft_dismisses_logo_even_after_clear", Mock_io);
    ("empty_state_animation_tests.rs", 291, "empty_state_animation_survives_plain_transcript_clicks", Mock_io);
    ("conversation_width_tests.rs", 7, "max_conversation_width_caps_the_owned_pane_without_moving_it", Pure_semantic);
    ("conversation_width_tests.rs", 32, "max_conversation_width_caps_the_inline_frame_without_resizing_the_terminal", Pure_semantic);
    ("conversation_width_tests.rs", 47, "max_conversation_width_keeps_fullscreen_shell_links_on_continuation_rows", Mock_io);
    ("conversation_width_tests.rs", 122, "split_status_lines_reflow_across_focus_switches", Snapshot_golden);
    ("conversation_width_tests.rs", 278, "max_conversation_width_reloads_on_resume_picker_exit", Mock_io);
    ("conversation_width_tests.rs", 317, "max_conversation_width_keeps_full_access_dialog_centered_over_capped_backdrop", Snapshot_golden);
    ("conversation_width_tests.rs", 342, "max_conversation_width_replays_inline_history_on_resume_picker_exit", Mock_io);
    ("local_command_scroll_tests.rs", 49, "disconnected_feedback_reveals_the_thread_id_from_older_history", Mock_io);
    ("local_command_scroll_tests.rs", 83, "composer_modals_preserve_the_reading_anchor_through_open_and_close", Mock_io);
    ("local_command_scroll_tests.rs", 151, "settings_picker_save_failures_reveal_their_errors", Mock_io);
    ("local_command_scroll_tests.rs", 250, "settings_confirmations_reveal_their_history_output", Mock_io);
    ("local_command_scroll_tests.rs", 318, "keymap_daemon_validates_before_saving_or_applying_bindings", Mock_io);
    ("local_command_scroll_tests.rs", 400, "local_command_and_inline_error_reveal_their_history_output", Mock_io);
    ("local_command_scroll_tests.rs", 453, "copy_shortcut_reveals_its_feedback_without_changing_the_draft", Snapshot_golden);
    ("local_command_scroll_tests.rs", 510, "dynamic_service_tier_command_returns_to_latest", Mock_io);
    ("local_command_scroll_tests.rs", 542, "usage_picker_opens_analytics_without_moving_the_background_transcript", Mock_io);
    ("local_command_scroll_tests.rs", 584, "background_history_insertion_keeps_the_visible_reading_rows", Mock_io);
    ("resize_reflow_tests.rs", 25, "resize_reflow_preserves_configured_scrollback_beyond_the_visible_viewport", Mock_io);
    ("resize_reflow_tests.rs", 53, "initial_resume_replay_retains_scrollback_beyond_the_visible_viewport", Mock_io);
    ("resize_reflow_tests.rs", 103, "resize_reflow_preserves_configured_scrollback_when_the_terminal_height_changes", Mock_io);
    ("resize_reflow_tests.rs", 134, "resize_reflow_preserves_explicitly_unlimited_history", Mock_io);
    ("resize_reflow_tests.rs", 155, "capped_resize_reflow_prepends_transcript_notice_without_changing_transcript", Snapshot_golden);
    ("resize_reflow_tests.rs", 185, "capped_resize_reflow_counts_wrapped_notice_rows", Pure_semantic);
    ("resize_reflow_tests.rs", 214, "one_row_history_cap_preserves_conversation_instead_of_notice", Pure_semantic);
    ("resize_reflow_tests.rs", 235, "paginated_resize_reflow_prepends_transcript_notice_for_unloaded_history", Snapshot_golden);
    ("resize_reflow_tests.rs", 260, "scrollback_refill_only_loads_older_pages_for_an_underfilled_row_cap", Pure_semantic);
    ("transcript_export_tests.rs", 21, "live_export_captures_streamed_markdown_once_without_ending_the_stream", Mock_io);
    ("transcript_export_tests.rs", 56, "markdown_transcript_preserves_messages_and_formats_activity", Snapshot_golden);
    ("transcript_export_tests.rs", 101, "transcript_export_excludes_hidden_review_prompts_and_nested_duplicates", Pure_semantic);
    ("transcript_export_tests.rs", 162, "persisted_transcript_includes_file_and_mcp_details", Mock_io);
    ("transcript_export_tests.rs", 217, "transcript_file_requires_explicit_replacement_of_the_resolved_path", Pure_semantic);
    ("transcript_export_tests.rs", 256, "replacement_rejects_a_redirected_directory_or_changed_file", Pure_semantic);
    ("transcript_export_tests.rs", 277, "persisted_web_and_image_activity_preserves_full_details", Mock_io);
    ("transcript_composer.rs", 45, "proposed_plan_preserves_interleaved_warnings_in_transcript_and_reflow", Snapshot_golden);
    ("transcript_composer.rs", 100, "interleaved_notices_preserve_the_answer_in_transcript_and_reflow", Snapshot_golden);
    ("transcript_composer.rs", 175, "analytics_preserves_the_draft_and_retains_the_view_on_reopen", Mock_io);
    ("transcript_composer.rs", 227, "analytics_menu_reopen_preserves_navigation_and_explicit_view_selects_summary", Mock_io);
    ("transcript_composer.rs", 323, "analytics_keeps_queued_and_late_startup_history_out_of_the_overlay", Mock_io);
    ("transcript_composer.rs", 358, "transcript_flag_off_preserves_viewer_and_backtracking", Mock_io);
    ("transcript_composer.rs", 489, "transcript_viewer_close_repaints_preserved_inline_draft", Mock_io);
    ("statusline_picker_tests.rs", 41, "quick_second_enter_opens_the_statusline_picker_without_selecting", Mock_io);
    ("statusline_picker_tests.rs", 86, "statusline_create_is_ignored_after_dismissing_setup", Mock_io);
    ("statusline_picker_tests.rs", 112, "statusline_picker_disconnect_leaves_the_item_editor_open", Mock_io);
    ("statusline_picker_tests.rs", 148, "discovery_batch_keeps_the_highlight", Pure_semantic);
    ("statusline_picker_tests.rs", 222, "discovery_only_starts_a_reader_on_explicit_selection", Mock_io);
    ("statusline_picker_tests.rs", 272, "discovery_shows_a_bounded_warning_without_rpc_details", Snapshot_golden);
  ]

let count cls =
  List.fold_left
    (fun acc (_, _, _, c) -> if c = cls then acc + 1 else acc)
    0 entries

let census_pin =
  List.length entries = 86
  && count Pure_semantic = 16
  && count Mock_io = 51
  && count Render_frame = 0
  && count Snapshot_golden = 19
  && count Platform_blocked = 0
