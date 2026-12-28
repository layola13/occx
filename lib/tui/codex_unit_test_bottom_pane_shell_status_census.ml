(* Unit-test surface, tui support round eight line B
   census (2026-12-27).  Bottom_pane shell/status/slash
   cluster: bottom_pane/mod.rs 44 +
   chat_composer/status_surface_tests.rs 29 +
   slash_commands.rs 16 = 89 gross, all net new,
   checked name by name against COVERAGE.md, every
   prior codex_unit_test_*census*.ml, checks modules
   and the verdicts registry (names occur only in the
   bottom_pane census/tail classification, never
   pinned).  Lion four-way: A pure semantic 40, B mock
   IO 25 (channel/timer/paste/view harness), D snapshot
   golden 24 (format frozen, state/wording pinned,
   never auto-accepted), C platform blocked 0.  Dual
   caliber, never mixed: A+B semantic pins 65 versus D
   snapshot frozen 24; 65 + 24 = 89.  Pin/live dual
   count: executable pins 89, live-loop delegation 0
   (registered unwired gap).  Census alone does not
   reduce the residual; pins live in
   codex_unit_test_bottom_pane_shell_status_checks. *)

type classification =
  | Pure_semantic
  | Mock_io
  | Snapshot_golden
  | Platform_blocked

let files =
  [ "src/bottom_pane/mod.rs";
    "src/bottom_pane/chat_composer/status_surface_tests.rs";
    "src/bottom_pane/slash_commands.rs" ]

let entries =
  [
    ("mod.rs", 3104, "clipboard_image_undo_preserves_buffered_typing", Mock_io);
    ("mod.rs", 3152, "flush_buffered_typing_in_background_and_covering_editors", Mock_io);
    ("mod.rs", 3193, "inline_banner_snapshot", Snapshot_golden);
    ("mod.rs", 3229, "escape_closes_shortcut_help_before_inline_banner", Pure_semantic);
    ("mod.rs", 3258, "backend_banner_snapshots_and_numbered_actions", Snapshot_golden);
    ("mod.rs", 3348, "view_transition_key_guard_survives_an_intervening_modal", Pure_semantic);
    ("mod.rs", 3376, "transition_events_reach_a_view_covered_by_a_modal", Mock_io);
    ("mod.rs", 3462, "ctrl_c_on_modal_consumes_without_showing_quit_hint", Mock_io);
    ("mod.rs", 3489, "ctrl_c_cancels_history_search_without_clearing_draft_or_showing_quit_hint", Mock_io);
    ("mod.rs", 3529, "overlay_not_shown_above_approval_modal", Pure_semantic);
    ("mod.rs", 3564, "approval_request_shows_immediately_without_recent_typing", Mock_io);
    ("mod.rs", 3577, "approval_request_is_delayed_after_recent_typing", Mock_io);
    ("mod.rs", 3641, "continued_typing_resets_delayed_approval_idle_deadline", Mock_io);
    ("mod.rs", 3663, "typed_approval_shortcuts_during_delay_stay_in_composer", Mock_io);
    ("mod.rs", 3694, "delayed_approval_shortcut_works_after_idle_deadline", Mock_io);
    ("mod.rs", 3723, "dismiss_app_server_request_prunes_delayed_approval", Mock_io);
    ("mod.rs", 3752, "dismiss_app_server_request_removes_matching_buried_view", Mock_io);
    ("mod.rs", 3782, "cancel_vim_count_targets_the_focused_prompt", Pure_semantic);
    ("mod.rs", 3827, "apply_text_suggestion_updates_matching_prompt_beneath_an_overlay", Pure_semantic);
    ("mod.rs", 3862, "dismiss_app_server_request_returns_false_when_no_view_matches", Mock_io);
    ("mod.rs", 3892, "completing_top_view_preserves_underlying_view", Mock_io);
    ("mod.rs", 3917, "composer_shown_after_denied_while_task_running", Pure_semantic);
    ("mod.rs", 3986, "status_indicator_visible_during_command_execution", Snapshot_golden);
    ("mod.rs", 4038, "turn_start_keeps_an_outstanding_approval_paused", Pure_semantic);
    ("mod.rs", 4061, "status_and_composer_fill_height_without_bottom_padding", Snapshot_golden);
    ("mod.rs", 4093, "status_only_snapshot", Snapshot_golden);
    ("mod.rs", 4117, "unified_exec_summary_does_not_increase_height_when_status_visible", Pure_semantic);
    ("mod.rs", 4147, "status_with_details_and_queued_messages_snapshot", Snapshot_golden);
    ("mod.rs", 4185, "queued_messages_visible_when_status_hidden_snapshot", Snapshot_golden);
    ("mod.rs", 4218, "status_and_queued_messages_snapshot", Snapshot_golden);
    ("mod.rs", 4250, "remote_images_render_above_composer_text", Pure_semantic);
    ("mod.rs", 4280, "drain_pending_submission_state_clears_remote_image_urls", Pure_semantic);
    ("mod.rs", 4304, "esc_with_skill_popup_does_not_interrupt_task", Mock_io);
    ("mod.rs", 4353, "esc_dismisses_slash_command_popup_without_interrupting_task", Snapshot_golden);
    ("mod.rs", 4422, "esc_with_agent_command_without_popup_does_not_interrupt_task", Mock_io);
    ("mod.rs", 4464, "esc_release_after_dismissing_agent_picker_does_not_interrupt_task", Mock_io);
    ("mod.rs", 4513, "esc_interrupts_running_task_when_no_popup", Mock_io);
    ("mod.rs", 4546, "narrow_status_keeps_the_complete_vim_interrupt_hint", Snapshot_golden);
    ("mod.rs", 4576, "clipped_steer_preview_keeps_the_status_interrupt_hint", Snapshot_golden);
    ("mod.rs", 4618, "remapped_interrupt_turn_uses_configured_key_including_agent_drafts", Mock_io);
    ("mod.rs", 4651, "selection_view_esc_respects_remapped_list_cancel", Mock_io);
    ("mod.rs", 4682, "esc_routes_to_handle_key_event_when_requested", Mock_io);
    ("mod.rs", 4742, "release_events_are_ignored_for_active_view", Mock_io);
    ("mod.rs", 4797, "paste_completion_clears_stacked_views_and_restores_composer_input", Mock_io);
    ("status_surface_tests.rs", 27, "extension_status_line_clips_links_to_footer_layout", Pure_semantic);
    ("status_surface_tests.rs", 131, "status_line_keeps_the_caret_anchored_while_typing", Pure_semantic);
    ("status_surface_tests.rs", 151, "extension_uses_the_full_width_after_resize", Pure_semantic);
    ("status_surface_tests.rs", 198, "provider_status_and_hints_use_separate_rows", Snapshot_golden);
    ("status_surface_tests.rs", 239, "status_rows_respect_host_budget_and_yield_to_the_draft", Snapshot_golden);
    ("status_surface_tests.rs", 314, "sidebar_focus_keeps_dim_extension_status_rows", Snapshot_golden);
    ("status_surface_tests.rs", 360, "thumbnails_fit_after_basic_footer_rows_and_before_extra_status", Snapshot_golden);
    ("status_surface_tests.rs", 462, "extension_status_paints_with_the_current_theme_at_the_same_width", Pure_semantic);
    ("status_surface_tests.rs", 506, "extension_status_keeps_its_rows_when_effort_changes", Pure_semantic);
    ("status_surface_tests.rs", 535, "native_status_wraps_links_within_the_host_budget", Snapshot_golden);
    ("status_surface_tests.rs", 588, "native_wrap_tracks_agent_label_and_content_changes_at_the_same_width", Pure_semantic);
    ("status_surface_tests.rs", 617, "native_effort_transition_restores_wrapping_after_its_final_frame", Mock_io);
    ("status_surface_tests.rs", 697, "passive_activity_keeps_shortcuts_only_when_the_complete_hint_fits", Pure_semantic);
    ("status_surface_tests.rs", 729, "paging_keeps_the_persistent_timer_on_one_row", Snapshot_golden);
    ("status_surface_tests.rs", 761, "fullscreen_plan_indicator_keeps_the_cycle_hint_when_it_fits", Snapshot_golden);
    ("status_surface_tests.rs", 849, "footer_layout_in_fullscreen_and_scrollback", Snapshot_golden);
    ("status_surface_tests.rs", 908, "active_side_action_keeps_plan_expanded_on_the_other_row", Pure_semantic);
    ("status_surface_tests.rs", 930, "saved_side_shortcuts_follow_input_availability", Mock_io);
    ("status_surface_tests.rs", 966, "oversized_goal_yields_to_an_eligible_whole_hint_with_status_disabled", Pure_semantic);
    ("status_surface_tests.rs", 997, "shortcut_help_stays_above_the_prompt_and_bottom_status", Snapshot_golden);
    ("status_surface_tests.rs", 1052, "shortcut_help_keeps_bottom_anchored_composer_status_and_cursor_stable", Pure_semantic);
    ("status_surface_tests.rs", 1089, "shortcut_help_keeps_input_and_close_hint_visible_when_height_is_tiny", Pure_semantic);
    ("status_surface_tests.rs", 1125, "shortcut_help_close_row_uses_runtime_binding_and_narrow_fallback", Pure_semantic);
    ("status_surface_tests.rs", 1154, "status_survives_hints_feedback_and_queue", Snapshot_golden);
    ("status_surface_tests.rs", 1187, "transcript_search_keeps_status_and_query_cursor", Pure_semantic);
    ("status_surface_tests.rs", 1221, "input_history_search_uses_the_final_row", Pure_semantic);
    ("status_surface_tests.rs", 1232, "slash_suggestions_take_space_before_status_expands", Snapshot_golden);
    ("status_surface_tests.rs", 1258, "slash_popup_preserves_footer_and_selection_style", Snapshot_golden);
    ("status_surface_tests.rs", 1326, "activity_shortcut_help_follows_runtime_binding", Snapshot_golden);
    ("slash_commands.rs", 261, "worktree_command_lookup_requires_feature", Pure_semantic);
    ("slash_commands.rs", 273, "debug_command_still_resolves_for_dispatch", Pure_semantic);
    ("slash_commands.rs", 279, "clear_command_resolves_for_dispatch", Pure_semantic);
    ("slash_commands.rs", 287, "goal_command_allows_extra_os_for_dispatch", Pure_semantic);
    ("slash_commands.rs", 295, "stop_command_resolves_for_dispatch", Pure_semantic);
    ("slash_commands.rs", 303, "clean_command_alias_resolves_for_dispatch", Pure_semantic);
    ("slash_commands.rs", 311, "service_tier_commands_are_hidden_when_disabled", Pure_semantic);
    ("slash_commands.rs", 324, "all_service_tiers_are_exposed_as_commands_after_model", Pure_semantic);
    ("slash_commands.rs", 357, "goal_command_is_hidden_when_disabled", Pure_semantic);
    ("slash_commands.rs", 365, "dot_command_requires_opt_in", Pure_semantic);
    ("slash_commands.rs", 373, "voice_command_is_hidden_when_disabled", Pure_semantic);
    ("slash_commands.rs", 380, "usage_command_is_hidden_from_input_when_account_token_activity_is_disabled", Pure_semantic);
    ("slash_commands.rs", 392, "usage_command_exact_lookup_still_resolves_when_account_token_activity_is_disabled", Pure_semantic);
    ("slash_commands.rs", 402, "side_conversation_hides_commands_without_side_flag", Pure_semantic);
    ("slash_commands.rs", 435, "side_conversation_exact_lookup_still_resolves_hidden_commands_for_dispatch_error", Pure_semantic);
    ("slash_commands.rs", 449, "side_conversation_exact_lookup_still_resolves_service_tier_commands_for_dispatch_error", Pure_semantic);
  ]

let count c =
  List.length (List.filter (fun (_, _, _, k) -> k = c) entries)

let census_pin =
  List.length entries = 89
  && List.length files = 3
  && count Pure_semantic = 40
  && count Mock_io = 25
  && count Snapshot_golden = 24
  && count Platform_blocked = 0
