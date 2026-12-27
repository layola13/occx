(* Unit-test surface, tui support B expansion census
   (config line supporting tui, 2026-12-27).  Bottom-pane
   list-selection / picker cluster: list_selection_view 43 +
   multi_select_picker 7 + selection_popup_common 9 +
   selection_picker_tests 6 + selection_tabs_tests 3 +
   picker_usage_tests 5 + picker_hint_tests 2 +
   selection_row_links_tests 1 + questions_tests 6 +
   shortcut_overlay_tests 7 + skill_popup 7 +
   skills_toggle_view 6 = 102 of the 7,407 denominator.
   Lion four-way: Pure_semantic = A (56), Mock_io = B (5,
   tempdir/lock/channel harness mocked), Snapshot_golden =
   D (33, golden format frozen, state/wording pinned),
   Render_frame = D-adjacent frame entries (8, wording/
   state pinned, frame format frozen), Platform_blocked =
   C (0: the cfg(not(windows)) palette arm and the WSL
   paste arm are data branches that run on this Linux
   host; nothing skip-counted, nothing fake-cleared).
   Dual caliber: A+B semantic pins (61) and D snapshot
   entries (33) plus render-frame entries (8) are reported
   separately, never mixed.  Census alone does not reduce
   the residual; executable pins live in
   codex_unit_test_list_picker_selection_checks.  Of the
   102 pins, 14 were already registered in the fourth
   expansion (list_selection_view 11 + multi_select_picker
   3) and are not re-counted: net new mapped 88. *)

type classification =
  | Pure_semantic
  | Mock_io
  | Render_frame
  | Snapshot_golden
  | Platform_blocked

let files =
  [
    "src/bottom_pane/list_selection_view.rs";
    "src/bottom_pane/multi_select_picker.rs";
    "src/bottom_pane/selection_popup_common.rs";
    "src/bottom_pane/selection_picker_tests.rs";
    "src/bottom_pane/selection_tabs_tests.rs";
    "src/bottom_pane/picker_usage_tests.rs";
    "src/bottom_pane/tests/picker_hint_tests.rs";
    "src/bottom_pane/selection_row_links_tests.rs";
    "src/bottom_pane/questions_tests.rs";
    "src/bottom_pane/shortcut_overlay_tests.rs";
    "src/bottom_pane/skill_popup.rs";
    "src/bottom_pane/skills_toggle_view.rs";
  ]

let entries =
  [
    ("list_selection_view.rs", 2069, "chord_cancellation_reaches_editable_filter", Pure_semantic);
    ("list_selection_view.rs", 2147, "secondary_action_respects_search_disabled_rows_and_dismissal", Pure_semantic);
    ("list_selection_view.rs", 2190, "searchable_list_honors_configured_printable_accept_alternative", Render_frame);
    ("list_selection_view.rs", 2334, "renders_blank_line_between_title_and_items_without_subtitle", Snapshot_golden);
    ("list_selection_view.rs", 2343, "renders_blank_line_between_subtitle_and_items", Snapshot_golden);
    ("list_selection_view.rs", 2357, "theme_picker_subtitle_uses_fallback_text_in_94x35_terminal", Pure_semantic);
    ("list_selection_view.rs", 2374, "theme_picker_enables_side_content_background_preservation", Pure_semantic);
    ("list_selection_view.rs", 2387, "preserve_side_content_bg_keeps_rendered_background_colors", Render_frame);
    ("list_selection_view.rs", 2430, "snapshot_footer_note_wraps", Snapshot_golden);
    ("list_selection_view.rs", 2462, "renders_search_query_line_when_enabled", Pure_semantic);
    ("list_selection_view.rs", 2493, "empty_searchable_list_keeps_search_and_no_matches_visible", Snapshot_golden);
    ("list_selection_view.rs", 2516, "paste_appends_to_search_query_and_filters_items", Pure_semantic);
    ("list_selection_view.rs", 2548, "whitespace_only_paste_is_ignored", Pure_semantic);
    ("list_selection_view.rs", 2571, "switching_tabs_changes_visible_items_and_clears_search", Pure_semantic);
    ("list_selection_view.rs", 2623, "tabbed_view_preserves_current_row_on_initial_selection_and_tab_switch", Pure_semantic);
    ("list_selection_view.rs", 2683, "space_appends_to_active_search_instead_of_toggling_selected_item", Pure_semantic);
    ("list_selection_view.rs", 2723, "configured_list_binding_takes_precedence_over_search_toggle_key", Pure_semantic);
    ("list_selection_view.rs", 2771, "configured_cancel_binding_takes_precedence_over_space_toggle", Pure_semantic);
    ("list_selection_view.rs", 2808, "single_line_row_display_truncates_instead_of_wrapping", Render_frame);
    ("list_selection_view.rs", 2863, "name_column_width_override_moves_description_column_right", Pure_semantic);
    ("list_selection_view.rs", 2930, "enter_with_no_matches_triggers_cancel_callback", Pure_semantic);
    ("list_selection_view.rs", 2961, "move_down_without_selection_change_does_not_fire_callback", Pure_semantic);
    ("list_selection_view.rs", 2990, "disabled_current_rows_skip_default_selection_and_number_shortcuts", Pure_semantic);
    ("list_selection_view.rs", 3048, "automatic_shortcuts_stop_at_nine", Pure_semantic);
    ("list_selection_view.rs", 3072, "c0_ctrl_p_respects_unbound_list_move_up", Pure_semantic);
    ("list_selection_view.rs", 3104, "c0_ctrl_n_respects_unbound_list_move_down", Pure_semantic);
    ("list_selection_view.rs", 3135, "c0_ctrl_p_respects_remapped_list_move_down", Pure_semantic);
    ("list_selection_view.rs", 3166, "page_and_jump_navigation_use_list_keymap", Pure_semantic);
    ("list_selection_view.rs", 3205, "page_and_jump_navigation_skip_trailing_disabled_rows_without_wrapping", Pure_semantic);
    ("list_selection_view.rs", 3237, "wraps_long_option_without_overflowing_columns", Pure_semantic);
    ("list_selection_view.rs", 3278, "width_changes_do_not_hide_rows", Pure_semantic);
    ("list_selection_view.rs", 3332, "narrow_width_keeps_all_rows_visible", Pure_semantic);
    ("list_selection_view.rs", 3360, "snapshot_model_picker_width_80", Snapshot_golden);
    ("list_selection_view.rs", 3407, "snapshot_narrow_width_preserves_third_option", Snapshot_golden);
    ("list_selection_view.rs", 3434, "snapshot_narrow_width_counts_halfwidth_sound_marks", Snapshot_golden);
    ("list_selection_view.rs", 3469, "snapshot_auto_visible_col_width_mode_scroll_behavior", Snapshot_golden);
    ("list_selection_view.rs", 3477, "snapshot_auto_all_rows_col_width_mode_scroll_behavior", Snapshot_golden);
    ("list_selection_view.rs", 3485, "auto_all_rows_col_width_does_not_shift_when_scrolling", Pure_semantic);
    ("list_selection_view.rs", 3520, "side_layout_width_half_uses_exact_split", Pure_semantic);
    ("list_selection_view.rs", 3547, "side_layout_width_half_falls_back_when_list_would_be_too_narrow", Pure_semantic);
    ("list_selection_view.rs", 3572, "stacked_side_content_is_used_when_side_by_side_does_not_fit", Pure_semantic);
    ("list_selection_view.rs", 3610, "side_content_clearing_resets_symbols_and_style", Render_frame);
    ("list_selection_view.rs", 3669, "side_content_clearing_handles_non_zero_buffer_origin", Render_frame);
    ("multi_select_picker.rs", 969, "non_orderable_items_cannot_move_or_be_crossed", Pure_semantic);
    ("multi_select_picker.rs", 1008, "horizontal_list_keys_reorder_orderable_items", Pure_semantic);
    ("multi_select_picker.rs", 1040, "section_break_after_item_renders_separator_row", Pure_semantic);
    ("multi_select_picker.rs", 1065, "searchable_plain_j_updates_query_instead_of_navigating", Pure_semantic);
    ("multi_select_picker.rs", 1083, "page_and_jump_navigation_use_list_keymap", Pure_semantic);
    ("multi_select_picker.rs", 1127, "short_picker_preserves_selected_row_when_overflow_spacers_yield", Snapshot_golden);
    ("multi_select_picker.rs", 1178, "picker_appearance_renders_checkboxes_preview_and_overflow", Snapshot_golden);
    ("selection_popup_common.rs", 760, "narrow_description_columns_hide_without_stacking", Snapshot_golden);
    ("selection_popup_common.rs", 833, "exact_fit_description_reserves_only_the_rendered_row", Snapshot_golden);
    ("selection_popup_common.rs", 867, "one_cell_width_falls_back_without_panic_for_wrapped_two_column_rows", Pure_semantic);
    ("selection_popup_common.rs", 880, "popup_name_truncation_counts_halfwidth_sound_marks", Pure_semantic);
    ("selection_popup_common.rs", 903, "fuzzy_matched_emoji_graphemes_keep_description_alignment", Snapshot_golden);
    ("selection_popup_common.rs", 945, "wrapped_two_column_rows_count_halfwidth_sound_marks", Snapshot_golden);
    ("selection_popup_common.rs", 982, "wrapped_two_column_rows_preserve_hard_line_breaks", Snapshot_golden);
    ("selection_popup_common.rs", 1003, "selection_preserves_semantic_spans_and_secondary_hierarchy", Pure_semantic);
    ("selection_popup_common.rs", 1106, "selected_rows_use_the_shared_accent_style", Render_frame);
    ("selection_picker_tests.rs", 62, "shared_menu_presentation_at_wide_and_narrow_sizes", Snapshot_golden);
    ("selection_picker_tests.rs", 111, "tiny_viewports_preserve_query_and_selection_when_enlarged", Pure_semantic);
    ("selection_picker_tests.rs", 130, "short_browser_keeps_header_tabs_search_and_footer", Snapshot_golden);
    ("selection_picker_tests.rs", 146, "browser_page_navigation_uses_rows_that_fit", Snapshot_golden);
    ("selection_picker_tests.rs", 167, "shrinking_the_browser_keeps_selection_visible_without_navigation", Pure_semantic);
    ("selection_picker_tests.rs", 192, "overflow_arrows_follow_the_painted_picker_surface", Pure_semantic);
    ("selection_tabs_tests.rs", 22, "filled_tabs_window_around_active_tab", Snapshot_golden);
    ("selection_tabs_tests.rs", 60, "filled_tabs_truncate_unicode_without_hiding_active_tab", Snapshot_golden);
    ("selection_tabs_tests.rs", 69, "filled_tab_unknown_palette_uses_readable_underlined_defaults", Pure_semantic);
    ("picker_usage_tests.rs", 5, "selection_frequency_persists_after_handoff_and_flush", Mock_io);
    ("picker_usage_tests.rs", 30, "changing_storage_keeps_usage_separate_and_flushes_prior_writes", Mock_io);
    ("picker_usage_tests.rs", 57, "old_selections_expire", Pure_semantic);
    ("picker_usage_tests.rs", 70, "selection_replaces_malformed_history", Mock_io);
    ("picker_usage_tests.rs", 86, "contended_lock_does_not_prevent_later_selections", Mock_io);
    ("tests/picker_hint_tests.rs", 7, "popup_hints_follow_configured_bindings", Snapshot_golden);
    ("tests/picker_hint_tests.rs", 42, "custom_and_noncancelable_popup_hints_keep_their_policy", Pure_semantic);
    ("selection_row_links_tests.rs", 4, "choice_labels_and_descriptions_keep_complete_url_destinations", Snapshot_golden);
    ("questions_tests.rs", 16, "questions_flush_buffered_typing_and_record_activity", Mock_io);
    ("questions_tests.rs", 38, "collapsed_preview_keeps_the_draft_and_separates_queued_messages", Snapshot_golden);
    ("questions_tests.rs", 92, "collapsed_question_preview_shows_the_last_option_instead_of_a_single_remainder", Pure_semantic);
    ("questions_tests.rs", 123, "collapsed_question_preview_ends_with_a_tinted_answer_hint", Snapshot_golden);
    ("questions_tests.rs", 172, "question_preview_is_a_bounded_markdown_summary", Pure_semantic);
    ("questions_tests.rs", 222, "short_question_panes_preserve_activity_before_spacing", Render_frame);
    ("shortcut_overlay_tests.rs", 80, "shortcut_overlay_uses_runtime_bindings_and_wsl_paste", Pure_semantic);
    ("shortcut_overlay_tests.rs", 158, "shortcut_overlay_leaves_remapped_tab_and_function_keys_available", Pure_semantic);
    ("shortcut_overlay_tests.rs", 194, "shortcut_overlay_keyboard_follows_held_modifiers", Pure_semantic);
    ("shortcut_overlay_tests.rs", 302, "shortcut_keyboard_fallback_keeps_modifier_navigation_visible", Pure_semantic);
    ("shortcut_overlay_tests.rs", 328, "shortcut_keyboard_adapts_to_probed_and_unknown_terminal_colors", Pure_semantic);
    ("shortcut_overlay_tests.rs", 371, "shortcut_keyboard_keeps_diagram_for_keys_outside_us_layout", Pure_semantic);
    ("shortcut_overlay_tests.rs", 406, "shortcut_overlay_clipping_preserves_customization_in_small_areas", Pure_semantic);
    ("skill_popup.rs", 456, "filtered_mentions_preserve_results_beyond_popup_height", Render_frame);
    ("skill_popup.rs", 485, "refresh_keeps_plain_skill_selected_over_same_named_link", Pure_semantic);
    ("skill_popup.rs", 497, "scrolling_mentions_shifts_rendered_window_snapshot", Snapshot_golden);
    ("skill_popup.rs", 509, "category_tags_distinguish_mentions_when_descriptions_hide", Snapshot_golden);
    ("skill_popup.rs", 535, "lowercase_expansion_preserves_match_ranking_and_highlighting", Snapshot_golden);
    ("skill_popup.rs", 562, "display_name_match_sorting_beats_worse_secondary_search_term_matches", Pure_semantic);
    ("skill_popup.rs", 594, "match_tier_precedes_preference_and_plugin_rank", Snapshot_golden);
    ("skills_toggle_view.rs", 422, "renders_basic_popup", Snapshot_golden);
    ("skills_toggle_view.rs", 448, "build_rows_preserves_full_skill_display_names", Pure_semantic);
    ("skills_toggle_view.rs", 473, "filtering_long_skill_names_preserves_the_matching_row", Snapshot_golden);
    ("skills_toggle_view.rs", 503, "renders_long_names_using_available_width", Snapshot_golden);
    ("skills_toggle_view.rs", 519, "renders_long_names_at_narrow_width", Snapshot_golden);
    ("skills_toggle_view.rs", 535, "footer_hint_uses_list_keymap_accept_and_cancel", Pure_semantic);
  ]

let count cls =
  List.fold_left
    (fun acc (_, _, _, c) -> if c = cls then acc + 1 else acc)
    0 entries

let skipped_platform_blocked = count Platform_blocked

let census_pin =
  List.length entries = 102
  && count Pure_semantic = 56
  && count Mock_io = 5
  && count Render_frame = 8
  && count Snapshot_golden = 33
  && count Platform_blocked = 0
  && skipped_platform_blocked = 0
