(* Attribute semantics surface: eleventh embodied chunk
   of the attribute-occurrence census (completeness
   deepening round forty-nine).  Upstream codex-rs/tui at
   52baeae.  This chunk continues the test-harness /
   test-gate layer with the next 700 occurrences in path
   order after round forty-eight's
   bottom_pane/request_user_input/tests/long_question_tests.rs:1
   #![cfg(test)]
   (bottom_pane/request_user_input/tests/long_question_tests.rs:56
   #[test] .. chatwidget/tests/app_server.rs:544
   #[tokio::test]; test 374, tokio::test 177, cfg 70,
   cfg_attr 45, path 31, derive 3), taking the next 700
   entries of the
   feedback_view_to_copy_export_picker_tests residual
   module (883 -> 183 remaining there).  Each entry
   carries source, line, head, full attribute text
   (whitespace-collapsed) and target line, moved verbatim
   out of the codex_attribute_residual_* registry.  The
   effect classifier in
   codex_attribute_activation_to_app_event_surface gives
   every embodied attribute its semantic effect
   (Test_harness with tokio runtime arguments, Cfg_gate,
   Cfg_attr_gate, Path_redirect, Derive_traits).
   ococ overlap: registry only, no replacement. *)

module A = Codex_attribute_activation_to_app_event_surface

type entry = string * int * string * string * string

let embodied_entries : entry list =
  [
  ("src/bottom_pane/request_user_input/tests/long_question_tests.rs", 56, "test", "#[test]", "fn long_question_can_be_read_and_answered_in_a_short_terminal() {");
  ("src/bottom_pane/request_user_input/tests/long_question_tests.rs", 124, "test", "#[test]", "fn narrow_question_keeps_page_count_and_paging_hint() {");
  ("src/bottom_pane/request_user_input/tests/long_question_tests.rs", 158, "test", "#[test]", "fn paging_yields_to_custom_submit_and_displays_the_fallback() {");
  ("src/bottom_pane/request_user_input/tests/long_question_tests.rs", 175, "test", "#[test]", "fn resizing_keeps_the_first_visible_line_and_uses_the_new_page_size() {");
  ("src/bottom_pane/request_user_input/tests/long_question_tests.rs", 197, "test", "#[test]", "fn opening_notes_keeps_the_first_visible_line() {");
  ("src/bottom_pane/request_user_input/tests/long_question_tests.rs", 212, "test", "#[test]", "fn eight_lines_fit_with_options_and_notes_at_desired_height() {");
  ("src/bottom_pane/request_user_input/tests/long_question_tests.rs", 223, "test", "#[test]", "fn short_terminal_keeps_typed_notes_and_cursor_visible() {");
  ("src/bottom_pane/request_user_input/tests/long_question_tests.rs", 240, "test", "#[test]", "fn rewrapping_keeps_the_same_source_text_at_the_top() {");
  ("src/bottom_pane/request_user_input/tests/long_question_tests.rs", 284, "test", "#[test]", "fn occupied_page_up_variants_use_home_and_end_or_independent_keys() {");
  ("src/bottom_pane/request_user_input/tests/long_question_tests.rs", 305, "test", "#[test]", "fn one_available_direction_can_cycle_through_the_whole_question() {");
  ("src/bottom_pane/scroll_state.rs", 200, "cfg", "#[cfg(test)]", "mod tests {");
  ("src/bottom_pane/scroll_state.rs", 205, "test", "#[test]", "fn wrap_navigation_and_visibility() {");
  ("src/bottom_pane/scroll_state.rs", 228, "test", "#[test]", "fn page_and_jump_navigation_clamps() {");
  ("src/bottom_pane/selection_picker_tests.rs", 61, "test", "#[test]", "fn shared_menu_presentation_at_wide_and_narrow_sizes() {");
  ("src/bottom_pane/selection_picker_tests.rs", 110, "test", "#[test]", "fn tiny_viewports_preserve_query_and_selection_when_enlarged() {");
  ("src/bottom_pane/selection_picker_tests.rs", 129, "test", "#[test]", "fn short_browser_keeps_header_tabs_search_and_footer() {");
  ("src/bottom_pane/selection_picker_tests.rs", 145, "test", "#[test]", "fn browser_page_navigation_uses_rows_that_fit() {");
  ("src/bottom_pane/selection_picker_tests.rs", 166, "test", "#[test]", "fn shrinking_the_browser_keeps_selection_visible_without_navigation() {");
  ("src/bottom_pane/selection_picker_tests.rs", 191, "test", "#[test]", "fn overflow_arrows_follow_the_painted_picker_surface() {");
  ("src/bottom_pane/selection_popup_common.rs", 28, "cfg", "#[cfg(test)]", "use hyperlinks::wrap_two_column_row;");
  ("src/bottom_pane/selection_popup_common.rs", 750, "cfg", "#[cfg(test)]", "mod tests {");
  ("src/bottom_pane/selection_popup_common.rs", 759, "test", "#[test]", "fn narrow_description_columns_hide_without_stacking() {");
  ("src/bottom_pane/selection_popup_common.rs", 832, "test", "#[test]", "fn exact_fit_description_reserves_only_the_rendered_row() {");
  ("src/bottom_pane/selection_popup_common.rs", 866, "test", "#[test]", "fn one_cell_width_falls_back_without_panic_for_wrapped_two_column_rows() {");
  ("src/bottom_pane/selection_popup_common.rs", 879, "test", "#[test]", "fn popup_name_truncation_counts_halfwidth_sound_marks() {");
  ("src/bottom_pane/selection_popup_common.rs", 902, "test", "#[test]", "fn fuzzy_matched_emoji_graphemes_keep_description_alignment() {");
  ("src/bottom_pane/selection_popup_common.rs", 944, "test", "#[test]", "fn wrapped_two_column_rows_count_halfwidth_sound_marks() {");
  ("src/bottom_pane/selection_popup_common.rs", 981, "test", "#[test]", "fn wrapped_two_column_rows_preserve_hard_line_breaks() {");
  ("src/bottom_pane/selection_popup_common.rs", 1002, "test", "#[test]", "fn selection_preserves_semantic_spans_and_secondary_hierarchy() {");
  ("src/bottom_pane/selection_popup_common.rs", 1105, "test", "#[test]", "fn selected_rows_use_the_shared_accent_style() {");
  ("src/bottom_pane/selection_row_links.rs", 181, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/bottom_pane/selection_row_links.rs", 182, "path", "#[path = \"selection_row_links_tests.rs\"]", "mod tests;");
  ("src/bottom_pane/selection_row_links_tests.rs", 3, "test", "#[test]", "fn choice_labels_and_descriptions_keep_complete_url_destinations() {");
  ("src/bottom_pane/selection_tabs.rs", 109, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/bottom_pane/selection_tabs.rs", 110, "path", "#[path = \"selection_tabs_tests.rs\"]", "mod tests;");
  ("src/bottom_pane/selection_tabs_tests.rs", 21, "test", "#[test]", "fn filled_tabs_window_around_active_tab() {");
  ("src/bottom_pane/selection_tabs_tests.rs", 59, "test", "#[test]", "fn filled_tabs_truncate_unicode_without_hiding_active_tab() {");
  ("src/bottom_pane/selection_tabs_tests.rs", 67, "cfg", "#[cfg(not(windows))]", "fn filled_tab_unknown_palette_uses_readable_underlined_defaults() {");
  ("src/bottom_pane/selection_tabs_tests.rs", 68, "test", "#[test]", "fn filled_tab_unknown_palette_uses_readable_underlined_defaults() {");
  ("src/bottom_pane/shortcut_overlay.rs", 555, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/bottom_pane/shortcut_overlay.rs", 556, "path", "#[path = \"shortcut_overlay_tests.rs\"]", "mod tests;");
  ("src/bottom_pane/shortcut_overlay_tests.rs", 1, "cfg", "#![cfg(test)]", "use super::ModifierLayers;");
  ("src/bottom_pane/shortcut_overlay_tests.rs", 79, "test", "#[test]", "fn shortcut_overlay_uses_runtime_bindings_and_wsl_paste() {");
  ("src/bottom_pane/shortcut_overlay_tests.rs", 157, "test", "#[test]", "fn shortcut_overlay_leaves_remapped_tab_and_function_keys_available() {");
  ("src/bottom_pane/shortcut_overlay_tests.rs", 193, "test", "#[test]", "fn shortcut_overlay_keyboard_follows_held_modifiers() {");
  ("src/bottom_pane/shortcut_overlay_tests.rs", 301, "test", "#[test]", "fn shortcut_keyboard_fallback_keeps_modifier_navigation_visible() {");
  ("src/bottom_pane/shortcut_overlay_tests.rs", 327, "test", "#[test]", "fn shortcut_keyboard_adapts_to_probed_and_unknown_terminal_colors() {");
  ("src/bottom_pane/shortcut_overlay_tests.rs", 370, "test", "#[test]", "fn shortcut_keyboard_keeps_diagram_for_keys_outside_us_layout() {");
  ("src/bottom_pane/shortcut_overlay_tests.rs", 405, "test", "#[test]", "fn shortcut_overlay_clipping_preserves_customization_in_small_areas() {");
  ("src/bottom_pane/skill_popup.rs", 408, "cfg", "#[cfg(test)]", "mod tests {");
  ("src/bottom_pane/skill_popup.rs", 455, "test", "#[test]", "fn filtered_mentions_preserve_results_beyond_popup_height() {");
  ("src/bottom_pane/skill_popup.rs", 484, "test", "#[test]", "fn refresh_keeps_plain_skill_selected_over_same_named_link() {");
  ("src/bottom_pane/skill_popup.rs", 496, "test", "#[test]", "fn scrolling_mentions_shifts_rendered_window_snapshot() {");
  ("src/bottom_pane/skill_popup.rs", 508, "test", "#[test]", "fn category_tags_distinguish_mentions_when_descriptions_hide() {");
  ("src/bottom_pane/skill_popup.rs", 534, "test", "#[test]", "fn lowercase_expansion_preserves_match_ranking_and_highlighting() {");
  ("src/bottom_pane/skill_popup.rs", 561, "test", "#[test]", "fn display_name_match_sorting_beats_worse_secondary_search_term_matches() {");
  ("src/bottom_pane/skill_popup.rs", 593, "test", "#[test]", "fn match_tier_precedes_preference_and_plugin_rank() {");
  ("src/bottom_pane/skills_toggle_view.rs", 364, "cfg", "#[cfg(test)]", "mod tests {");
  ("src/bottom_pane/skills_toggle_view.rs", 421, "test", "#[test]", "fn renders_basic_popup() {");
  ("src/bottom_pane/skills_toggle_view.rs", 447, "test", "#[test]", "fn build_rows_preserves_full_skill_display_names() {");
  ("src/bottom_pane/skills_toggle_view.rs", 472, "test", "#[test]", "fn filtering_long_skill_names_preserves_the_matching_row() {");
  ("src/bottom_pane/skills_toggle_view.rs", 502, "test", "#[test]", "fn renders_long_names_using_available_width() {");
  ("src/bottom_pane/skills_toggle_view.rs", 518, "test", "#[test]", "fn renders_long_names_at_narrow_width() {");
  ("src/bottom_pane/skills_toggle_view.rs", 534, "test", "#[test]", "fn footer_hint_uses_list_keymap_accept_and_cancel() {");
  ("src/bottom_pane/slash_commands.rs", 235, "cfg", "#[cfg(test)]", "mod tests {");
  ("src/bottom_pane/slash_commands.rs", 260, "test", "#[test]", "fn worktree_command_lookup_requires_feature() {");
  ("src/bottom_pane/slash_commands.rs", 272, "test", "#[test]", "fn debug_command_still_resolves_for_dispatch() {");
  ("src/bottom_pane/slash_commands.rs", 278, "test", "#[test]", "fn clear_command_resolves_for_dispatch() {");
  ("src/bottom_pane/slash_commands.rs", 286, "test", "#[test]", "fn goal_command_allows_extra_os_for_dispatch() {");
  ("src/bottom_pane/slash_commands.rs", 294, "test", "#[test]", "fn stop_command_resolves_for_dispatch() {");
  ("src/bottom_pane/slash_commands.rs", 302, "test", "#[test]", "fn clean_command_alias_resolves_for_dispatch() {");
  ("src/bottom_pane/slash_commands.rs", 310, "test", "#[test]", "fn service_tier_commands_are_hidden_when_disabled() {");
  ("src/bottom_pane/slash_commands.rs", 323, "test", "#[test]", "fn all_service_tiers_are_exposed_as_commands_after_model() {");
  ("src/bottom_pane/slash_commands.rs", 356, "test", "#[test]", "fn goal_command_is_hidden_when_disabled() {");
  ("src/bottom_pane/slash_commands.rs", 364, "test", "#[test]", "fn dot_command_requires_opt_in() {");
  ("src/bottom_pane/slash_commands.rs", 372, "test", "#[test]", "fn voice_command_is_hidden_when_disabled() {");
  ("src/bottom_pane/slash_commands.rs", 379, "test", "#[test]", "fn usage_command_is_hidden_from_input_when_account_token_activity_is_disabled() {");
  ("src/bottom_pane/slash_commands.rs", 391, "test", "#[test]", "fn usage_command_exact_lookup_still_resolves_when_account_token_activity_is_disabled() {");
  ("src/bottom_pane/slash_commands.rs", 401, "test", "#[test]", "fn side_conversation_hides_commands_without_side_flag() {");
  ("src/bottom_pane/slash_commands.rs", 434, "test", "#[test]", "fn side_conversation_exact_lookup_still_resolves_hidden_commands_for_dispatch_error() {");
  ("src/bottom_pane/slash_commands.rs", 448, "test", "#[test]", "fn side_conversation_exact_lookup_still_resolves_service_tier_commands_for_dispatch_error() {");
  ("src/bottom_pane/status_line.rs", 261, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/bottom_pane/status_line.rs", 262, "path", "#[path = \"status_line_tests.rs\"]", "mod tests;");
  ("src/bottom_pane/status_line_setup.rs", 456, "cfg", "#[cfg(test)]", "mod tests {");
  ("src/bottom_pane/status_line_setup.rs", 467, "test", "#[test]", "fn configured_aliases_keep_their_first_position() {");
  ("src/bottom_pane/status_line_setup.rs", 487, "test", "#[test]", "fn context_used_accepts_context_usage_legacy_id() {");
  ("src/bottom_pane/status_line_setup.rs", 500, "test", "#[test]", "fn context_remaining_is_selectable_id() {");
  ("src/bottom_pane/status_line_setup.rs", 512, "test", "#[test]", "fn thread_usage_items_are_independently_selectable() {");
  ("src/bottom_pane/status_line_setup.rs", 524, "test", "#[test]", "fn project_name_is_canonical_and_accepts_legacy_ids() {");
  ("src/bottom_pane/status_line_setup.rs", 541, "test", "#[test]", "fn model_is_canonical_and_accepts_model_name_legacy_id() {");
  ("src/bottom_pane/status_line_setup.rs", 554, "test", "#[test]", "fn reasoning_is_selectable_id() {");
  ("src/bottom_pane/status_line_setup.rs", 563, "test", "#[test]", "fn run_state_is_canonical_and_accepts_status_legacy_id() {");
  ("src/bottom_pane/status_line_setup.rs", 576, "test", "#[test]", "fn git_summary_items_are_selectable_ids() {");
  ("src/bottom_pane/status_line_setup.rs", 588, "test", "#[test]", "fn parse_status_line_items_accepts_title_only_variants() {");
  ("src/bottom_pane/status_line_setup.rs", 600, "test", "#[test]", "fn preview_fills_missing_runtime_values_with_placeholders() {");
  ("src/bottom_pane/status_line_setup.rs", 626, "test", "#[test]", "fn picker_previews_the_pr_link_and_preserves_the_color_preference() {");
  ("src/bottom_pane/status_line_setup.rs", 654, "test", "#[test]", "fn setup_view_snapshot_uses_runtime_preview_values() {");
  ("src/bottom_pane/status_line_setup.rs", 690, "test", "#[test]", "fn setup_view_snapshot_includes_thread_usage_items() {");
  ("src/bottom_pane/status_line_setup.rs", 717, "test", "#[test]", "fn setup_view_snapshot_includes_hostname() {");
  ("src/bottom_pane/status_line_style.rs", 23, "cfg_attr", "#[cfg_attr( test, derive(ts_rs::TS), ts(export_to = \"ui-extensions.d.ts\", rename = \"StatusColor\") )]", "pub(crate) enum StatusLineAccent {");
  ("src/bottom_pane/status_line_style.rs", 241, "cfg", "#[cfg(test)]", "mod tests {");
  ("src/bottom_pane/status_line_style.rs", 255, "test", "#[test]", "fn status_line_segments_preserve_order_and_plain_text() {");
  ("src/bottom_pane/status_line_style.rs", 280, "test", "#[test]", "fn status_line_segments_use_secondary_separators_and_theme_styles_first() {");
  ("src/bottom_pane/status_line_style.rs", 305, "test", "#[test]", "fn thread_usage_items_share_an_accent_and_secondary_separator() {");
  ("src/bottom_pane/status_line_style.rs", 325, "test", "#[test]", "fn status_line_segments_soften_rgb_theme_styles_without_dimming_text() {");
  ("src/bottom_pane/status_line_style.rs", 354, "test", "#[test]", "fn status_line_segments_can_disable_theme_colors() {");
  ("src/bottom_pane/status_line_style.rs", 375, "test", "#[test]", "fn pull_request_number_uses_link_style() {");
  ("src/bottom_pane/status_line_style.rs", 390, "test", "#[test]", "fn status_line_segments_return_none_when_empty() {");
  ("src/bottom_pane/status_line_style.rs", 404, "test", "#[test]", "fn light_status_line_corrects_pale_custom_theme_colors() {");
  ("src/bottom_pane/status_line_style.rs", 447, "test", "#[test]", "fn status_line_theme_colors_at_limited_color_depths() {");
  ("src/bottom_pane/status_line_tests.rs", 1, "cfg", "#![cfg(test)]", "use super::StatusLine;");
  ("src/bottom_pane/status_line_tests.rs", 15, "test", "#[test]", "fn clipped_links_keep_their_cells_after_a_halfwidth_katakana_grapheme() {");
  ("src/bottom_pane/status_line_tests.rs", 42, "test", "#[test]", "fn arabic_prefix_keeps_link_on_the_painted_cells_at_exact_fit_and_overflow() {");
  ("src/bottom_pane/status_line_tests.rs", 64, "test", "#[test]", "fn prepared_tree_paints_only_the_footer_viewport() {");
  ("src/bottom_pane/status_line_tests.rs", 109, "test", "#[test]", "fn bundled_provider_fields_reflow_on_resize() {");
  ("src/bottom_pane/status_line_tests.rs", 158, "test", "#[test]", "fn extension_statusline_resize_and_measurement_agree_with_fresh_paint() {");
  ("src/bottom_pane/status_line_tests.rs", 206, "test", "#[test]", "fn extension_uses_measured_geometry_across_paint_focus_and_origin_changes() {");
  ("src/bottom_pane/tests/actionable_banner_tests.rs", 5, "test", "#[test]", "fn promoted_banner_uses_picker_hints_and_preserves_the_draft() {");
  ("src/bottom_pane/tests/actionable_banner_tests.rs", 65, "test", "#[test]", "fn hidden_banner_preserves_input_before_render_and_after_resize() {");
  ("src/bottom_pane/tests/actionable_banner_tests.rs", 152, "test", "#[test]", "fn partially_clipped_banner_preserves_hidden_action_shortcuts() {");
  ("src/bottom_pane/tests/actionable_banner_tests.rs", 197, "test", "#[test]", "fn banner_hidden_during_task_waits_for_redraw_before_accepting_dismissal() {");
  ("src/bottom_pane/tests/actionable_banner_tests.rs", 223, "test", "#[test]", "fn information_banner_preserves_input_and_honors_dismissal() {");
  ("src/bottom_pane/tests/actionable_banner_tests.rs", 265, "test", "#[test]", "fn banner_copy_preserves_wrapped_url_destinations() {");
  ("src/bottom_pane/tests/picker_hint_tests.rs", 6, "test", "#[test]", "fn popup_hints_follow_configured_bindings() {");
  ("src/bottom_pane/tests/picker_hint_tests.rs", 41, "test", "#[test]", "fn custom_and_noncancelable_popup_hints_keep_their_policy() {");
  ("src/bottom_pane/textarea/editing.rs", 86, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/bottom_pane/textarea/editing.rs", 87, "path", "#[path = \"editing_tests.rs\"]", "mod tests;");
  ("src/bottom_pane/textarea/editing_tests.rs", 8, "test", "#[test]", "fn editing_through_an_image_target_cancels_its_reservation() {");
  ("src/bottom_pane/textarea/editing_tests.rs", 28, "test", "#[test]", "fn target_replaces_forward_and_backward_selections_after_image_delivery() {");
  ("src/bottom_pane/textarea/editing_tests.rs", 72, "test", "#[test]", "fn target_element_insertion_preserves_adjacent_elements() {");
  ("src/bottom_pane/textarea/editing_tests.rs", 95, "test", "#[test]", "fn target_text_preserves_vim_replace_and_backspace_recovery() {");
  ("src/bottom_pane/textarea/hyperlinks.rs", 128, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/bottom_pane/textarea/hyperlinks.rs", 129, "path", "#[path = \"hyperlinks_tests.rs\"]", "mod tests;");
  ("src/bottom_pane/textarea/hyperlinks_tests.rs", 86, "test", "#[test]", "fn wrapped_url_fragments_keep_the_complete_destination() {");
  ("src/bottom_pane/textarea/hyperlinks_tests.rs", 114, "test", "#[test]", "fn composer_wrapped_url_fragments_keep_the_complete_destination() {");
  ("src/bottom_pane/textarea/hyperlinks_tests.rs", 138, "test", "#[test]", "fn scrolled_url_fragments_keep_the_offscreen_destination() {");
  ("src/bottom_pane/textarea/hyperlinks_tests.rs", 148, "test", "#[test]", "fn long_drafts_reuse_hyperlink_detection_across_cursor_redraws() {");
  ("src/bottom_pane/textarea/hyperlinks_tests.rs", 169, "test", "#[test]", "fn maximum_length_urls_render_without_osc8_annotations() {");
  ("src/bottom_pane/textarea/hyperlinks_tests.rs", 187, "test", "#[test]", "fn many_urls_render_with_the_complete_destination() {");
  ("src/bottom_pane/textarea/hyperlinks_tests.rs", 210, "test", "#[test]", "fn joined_emoji_preserve_complete_url_cell_ranges() {");
  ("src/bottom_pane/textarea/hyperlinks_tests.rs", 238, "test", "#[test]", "fn unicode_whitespace_separates_url_destinations() {");
  ("src/bottom_pane/textarea/hyperlinks_tests.rs", 270, "test", "#[test]", "fn hyperlink_cache_is_invalidated_when_text_changes() {");
  ("src/bottom_pane/textarea/hyperlinks_tests.rs", 285, "test", "#[test]", "fn distinct_urls_respect_punctuation_wide_prefixes_and_tabs() {");
  ("src/bottom_pane/textarea/hyperlinks_tests.rs", 307, "test", "#[test]", "fn url_hyperlinks_preserve_existing_highlight_styles() {");
  ("src/bottom_pane/textarea/hyperlinks_tests.rs", 336, "test", "#[test]", "fn masked_url_input_never_exposes_hyperlink_destinations() {");
  ("src/bottom_pane/textarea/mouse.rs", 212, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/bottom_pane/textarea/mouse.rs", 213, "path", "#[path = \"mouse_tests.rs\"]", "mod tests;");
  ("src/bottom_pane/textarea/mouse_tests.rs", 29, "test", "#[test]", "fn wheel_at_edges_preserves_caret_following_or_browsing_after_resize() {");
  ("src/bottom_pane/textarea/mouse_tests.rs", 87, "test", "#[test]", "fn wheel_after_edit_starts_at_the_caret_and_accumulates_without_painting() {");
  ("src/bottom_pane/textarea/mouse_tests.rs", 115, "test", "#[test]", "fn mouse_click_maps_wrapping_unicode_tabs_and_empty_lines() {");
  ("src/bottom_pane/textarea/mouse_tests.rs", 140, "test", "#[test]", "fn mouse_drag_highlights_and_edits_wrapped_selection() {");
  ("src/bottom_pane/textarea/mouse_tests.rs", 207, "test", "#[test]", "fn mouse_multiclick_preserves_the_initial_word_or_wrapped_line_when_reversing() {");
  ("src/bottom_pane/textarea/mouse_tests.rs", 230, "test", "#[test]", "fn mouse_click_cancels_pending_vim_counts() {");
  ("src/bottom_pane/textarea/single_line.rs", 45, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/bottom_pane/textarea/single_line.rs", 46, "path", "#[path = \"single_line_tests.rs\"]", "mod tests;");
  ("src/bottom_pane/textarea/single_line_tests.rs", 4, "test", "#[test]", "fn single_line_vim_newline_commands_are_noops_and_yanks_stay_inline() {");
  ("src/bottom_pane/textarea/single_line_tests.rs", 42, "test", "#[test]", "fn single_line_paste_before_separates_yanked_lines_with_spaces() {");
  ("src/bottom_pane/textarea/vim_commands.rs", 883, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/bottom_pane/textarea/vim_commands.rs", 884, "path", "#[path = \"vim_commands_tests.rs\"]", "mod tests;");
  ("src/bottom_pane/textarea/vim_commands_tests.rs", 42, "test", "#[test]", "fn counted_motions_and_multiplied_operators() {");
  ("src/bottom_pane/textarea/vim_commands_tests.rs", 136, "tokio::test", "#[tokio::test(start_paused = true)]", "async fn bare_count_expires_from_last_digit() {");
  ("src/bottom_pane/textarea/vim_commands_tests.rs", 150, "test", "#[test]", "fn counts_reset_and_keep_zero_and_literal_digits() {");
  ("src/bottom_pane/textarea/vim_commands_tests.rs", 207, "test", "#[test]", "fn counted_edits_repeat_semantically_after_remapping() {");
  ("src/bottom_pane/textarea/vim_commands_tests.rs", 219, "test", "#[test]", "fn replace_character_preserves_normal_mode_and_grapheme_boundaries() {");
  ("src/bottom_pane/textarea/vim_commands_tests.rs", 239, "cfg", "#[cfg(windows)]", "{");
  ("src/bottom_pane/textarea/vim_commands_tests.rs", 250, "test", "#[test]", "fn replace_mode_overwrites_graphemes_and_appends_at_line_end() {");
  ("src/bottom_pane/textarea/vim_commands_tests.rs", 279, "test", "#[test]", "fn replace_mode_uses_configured_binding_and_respects_unbinding() {");
  ("src/bottom_pane/textarea/vim_commands_tests.rs", 311, "test", "#[test]", "fn replace_mode_backspace_restores_original_text() {");
  ("src/bottom_pane/textarea/vim_commands_tests.rs", 339, "test", "#[test]", "fn replace_mode_preserves_atomic_attachments() {");
  ("src/bottom_pane/textarea/vim_commands_tests.rs", 378, "test", "#[test]", "fn replace_mode_replays_with_dot() {");
  ("src/bottom_pane/textarea/vim_commands_tests.rs", 400, "test", "#[test]", "fn replace_mode_overwrites_explicit_paste() {");
  ("src/bottom_pane/textarea/vim_commands_tests.rs", 412, "test", "#[test]", "fn repeat_replays_delete_replace_and_complete_change() {");
  ("src/bottom_pane/textarea/vim_commands_tests.rs", 430, "test", "#[test]", "fn repeat_records_pasted_insertions_and_survives_keymap_changes() {");
  ("src/bottom_pane/textarea/vim_commands_tests.rs", 449, "test", "#[test]", "fn repeat_aborts_when_change_motion_cannot_start() {");
  ("src/bottom_pane/textarea/vim_commands_tests.rs", 466, "test", "#[test]", "fn repeat_distinguishes_insert_mode_deletions_from_noops() {");
  ("src/bottom_pane/textarea/vim_commands_tests.rs", 491, "test", "#[test]", "fn repeat_omits_ineffective_deletions_before_inserted_text() {");
  ("src/bottom_pane/textarea/vim_commands_tests.rs", 515, "test", "#[test]", "fn repeat_replays_resolved_insert_actions_after_editor_keymap_changes() {");
  ("src/bottom_pane/textarea/vim_commands_tests.rs", 532, "test", "#[test]", "fn repeat_replays_literal_tab_insertions() {");
  ("src/bottom_pane/textarea/vim_commands_tests.rs", 544, "test", "#[test]", "fn repeat_replays_literal_newlines_with_custom_editor_bindings() {");
  ("src/bottom_pane/textarea/vim_commands_tests.rs", 558, "test", "#[test]", "fn repeat_uses_configured_binding_and_supports_unbinding() {");
  ("src/bottom_pane/textarea/vim_commands_tests.rs", 577, "test", "#[test]", "fn replacing_the_buffer_discards_incomplete_dot_repeat_history() {");
  ("src/bottom_pane/textarea/vim_commands_tests.rs", 591, "test", "#[test]", "fn replace_character_uses_configured_binding_and_supports_unbinding() {");
  ("src/bottom_pane/textarea/vim_commands_tests.rs", 610, "test", "#[test]", "fn change_accepts_word_line_and_repeated_operator_motions() {");
  ("src/bottom_pane/textarea/vim_commands_tests.rs", 660, "test", "#[test]", "fn character_find_is_line_local_and_works_as_operator_motion() {");
  ("src/bottom_pane/textarea/vim_commands_tests.rs", 713, "test", "#[test]", "fn find_and_till_handle_missing_cancelled_and_adjacent_targets() {");
  ("src/bottom_pane/textarea/vim_commands_tests.rs", 742, "test", "#[test]", "fn dot_repeat_replays_character_find_and_buffer_jump_operators() {");
  ("src/bottom_pane/textarea/vim_commands_tests.rs", 769, "test", "#[test]", "fn character_find_never_splits_extended_graphemes() {");
  ("src/bottom_pane/textarea/vim_commands_tests.rs", 813, "test", "#[test]", "fn character_find_and_operator_motion_use_configured_bindings() {");
  ("src/bottom_pane/textarea/vim_commands_tests.rs", 833, "test", "#[test]", "fn uppercase_commands_accept_shift_only_terminal_events() {");
  ("src/bottom_pane/textarea/vim_commands_tests.rs", 849, "test", "#[test]", "fn buffer_jumps_target_first_non_blank_and_support_operators() {");
  ("src/bottom_pane/textarea/vim_commands_tests.rs", 878, "test", "#[test]", "fn pending_replacement_owns_escape_before_turn_interruption() {");
  ("src/bottom_pane/textarea/vim_commands_tests.rs", 891, "test", "#[test]", "fn editor_commands_have_visual_snapshot_coverage() {");
  ("src/bottom_pane/textarea/vim_commands_tests.rs", 915, "test", "#[test]", "fn dot_repeat_has_visual_snapshot_coverage() {");
  ("src/bottom_pane/textarea/vim_commands_tests.rs", 936, "test", "#[test]", "fn find_and_navigation_have_visual_snapshot_coverage() {");
  ("src/bottom_pane/textarea/vim_commands_tests.rs", 969, "test", "#[test]", "fn search_motions_compose_with_operators_and_repeat() {");
  ("src/bottom_pane/textarea/vim_commands_tests.rs", 1011, "test", "#[test]", "fn search_and_toggle_case_preserve_elements_and_graphemes() {");
  ("src/bottom_pane/textarea/vim_commands_tests.rs", 1028, "test", "#[test]", "fn yank_capture_debug_redacts_register_contents() {");
  ("src/bottom_pane/textarea/vim_commands_tests.rs", 1036, "test", "#[test]", "fn linewise_delete_put_restores_a_single_line() {");
  ("src/bottom_pane/textarea/vim_commands_tests.rs", 1045, "test", "#[test]", "fn linewise_put_only_fills_completely_empty_drafts() {");
  ("src/bottom_pane/textarea/vim_commands_tests.rs", 1065, "test", "#[test]", "fn paste_before_respects_register_kind_and_cursor_boundaries() {");
  ("src/bottom_pane/textarea/vim_commands_tests.rs", 1107, "test", "#[test]", "fn linewise_paste_before_places_following_delete_on_first_non_blank() {");
  ("src/bottom_pane/textarea/vim_commands_tests.rs", 1123, "test", "#[test]", "fn linewise_paste_before_renders_cursor_after_indentation() {");
  ("src/bottom_pane/textarea/vim_commands_tests.rs", 1158, "test", "#[test]", "fn backward_delete_and_substitute_line_reuse_counted_semantic_edits() {");
  ("src/bottom_pane/textarea/vim_commands_tests.rs", 1180, "test", "#[test]", "fn paste_before_and_uppercase_aliases_support_remapping_and_unbinding() {");
  ("src/bottom_pane/textarea/vim_commands_tests.rs", 1209, "test", "#[test]", "fn linewise_register_preserves_selected_final_empty_lines() {");
  ("src/bottom_pane/textarea/vim_commands_tests.rs", 1252, "test", "#[test]", "fn linewise_final_empty_capture_keeps_rich_ranges_and_clears_empty_register() {");
  ("src/bottom_pane/textarea/vim_commands_tests.rs", 1272, "test", "#[test]", "fn linewise_paste_renders_selected_final_empty_line() {");
  ("src/bottom_pane/textarea/wrapping.rs", 278, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/bottom_pane/textarea/wrapping.rs", 279, "path", "#[path = \"wrapping_tests.rs\"]", "mod tests;");
  ("src/bottom_pane/textarea/wrapping_tests.rs", 25, "test", "#[test]", "fn vertical_navigation_preserves_destination_tab_columns() {");
  ("src/bottom_pane/textarea/wrapping_tests.rs", 38, "test", "#[test]", "fn mandatory_breaks_keep_distinct_cursor_positions() {");
  ("src/bottom_pane/textarea/wrapping_tests.rs", 79, "test", "#[test]", "fn visible_prefix_bounds_long_hanging_runs_without_splitting_graphemes() {");
  ("src/bottom_pane/textarea/wrapping_tests.rs", 102, "test", "#[test]", "fn preserves_textwrap_word_boundaries() {");
  ("src/bottom_pane/textarea/wrapping_tests.rs", 124, "test", "#[test]", "fn breakable_unicode_spaces_hang_before_following_words() {");
  ("src/bottom_pane/textarea/wrapping_tests.rs", 147, "test", "#[test]", "fn hanging_spaces_preserve_source_editing_and_visual_navigation() {");
  ("src/bottom_pane/textarea/wrapping_tests.rs", 174, "test", "#[test]", "fn hanging_tabs_keep_cursor_scrolling_and_navigation_aligned() {");
  ("src/bottom_pane/textarea/wrapping_tests.rs", 217, "test", "#[test]", "fn vertical_navigation_clamps_saved_column_after_resize() {");
  ("src/bottom_pane/textarea/wrapping_tests.rs", 272, "test", "#[test]", "fn typing_after_eol_spaces_reflows_without_changing_text() {");
  ("src/bottom_pane/textarea/wrapping_tests.rs", 305, "test", "#[test]", "fn explicit_indentation_and_trailing_spaces_do_not_hang() {");
  ("src/bottom_pane/textarea/wrapping_tests.rs", 323, "test", "#[test]", "fn nonbreaking_spaces_never_hang() {");
  ("src/bottom_pane/textarea/wrapping_tests.rs", 332, "test", "#[test]", "fn prose_wraps_like_the_queued_input_preview() {");
  ("src/bottom_pane/textarea/wrapping_tests.rs", 356, "test", "#[test]", "fn wraps_maximum_length_unbroken_word_in_one_pass() {");
  ("src/bottom_pane/textarea/wrapping_tests.rs", 373, "test", "#[test]", "fn ascii_wrapped_rows_fit_and_preserve_cursor_positions() {");
  ("src/bottom_pane/textarea/wrapping_tests.rs", 419, "test", "#[test]", "fn ambiguous_width_tracks_each_frame_and_the_edited_draft() {");
  ("src/bottom_pane/textarea/wrapping_tests.rs", 466, "test", "#[test]", "fn masked_rows_follow_measured_cursor_and_wrap_within_the_viewport() {");
  ("src/bottom_pane/textarea/wrapping_tests.rs", 492, "test", "#[test]", "fn hanging_wide_space_does_not_hide_the_next_widget() {");
  ("src/bottom_pane/textarea/wrapping_tests.rs", 526, "test", "#[test]", "fn measured_draft_uses_original_word_breaks() {");
  ("src/bottom_pane/textarea.rs", 467, "cfg", "#[cfg(test)]", "pub(crate) fn vim_mode_label(&self) -> Option<&'static str> {");
  ("src/bottom_pane/textarea.rs", 2629, "cfg", "#[cfg(test)]", "mod tests {");
  ("src/bottom_pane/textarea.rs", 2686, "test", "#[test]", "fn insert_and_replace_update_cursor_and_text() {");
  ("src/bottom_pane/textarea.rs", 2729, "test", "#[test]", "fn insert_str_at_clamps_to_char_boundary() {");
  ("src/bottom_pane/textarea.rs", 2739, "test", "#[test]", "fn set_text_clamps_cursor_to_char_boundary() {");
  ("src/bottom_pane/textarea.rs", 2750, "test", "#[test]", "fn delete_backward_and_forward_edges() {");
  ("src/bottom_pane/textarea.rs", 2776, "test", "#[test]", "fn delete_backward_removes_thai_marks_one_at_a_time() {");
  ("src/bottom_pane/textarea.rs", 2803, "test", "#[test]", "fn delete_backward_preserves_other_grapheme_behavior() {");
  ("src/bottom_pane/textarea.rs", 2818, "test", "#[test]", "fn delete_backward_keeps_thai_elements_atomic() {");
  ("src/bottom_pane/textarea.rs", 2833, "test", "#[test]", "fn delete_forward_deletes_element_at_left_edge() {");
  ("src/bottom_pane/textarea.rs", 2848, "test", "#[test]", "fn vim_insert_and_escape() {");
  ("src/bottom_pane/textarea.rs", 2862, "test", "#[test]", "fn vim_insert_key_enters_insert_mode() {");
  ("src/bottom_pane/textarea.rs", 2874, "test", "#[test]", "fn vim_normal_arrows_and_hjkl_move_cursor() {");
  ("src/bottom_pane/textarea.rs", 2895, "test", "#[test]", "fn vim_escape_from_insert_at_start_does_not_underflow() {");
  ("src/bottom_pane/textarea.rs", 2907, "test", "#[test]", "fn vim_escape_from_insert_at_line_start_stays_on_line() {");
  ("src/bottom_pane/textarea.rs", 2920, "test", "#[test]", "fn vim_escape_moves_by_grapheme_boundary() {");
  ("src/bottom_pane/textarea.rs", 2933, "test", "#[test]", "fn vim_escape_respects_atomic_element_boundary() {");
  ("src/bottom_pane/textarea.rs", 2947, "test", "#[test]", "fn vim_shift_i_enters_insert_at_first_non_blank_with_shift_only_binding() {");
  ("src/bottom_pane/textarea.rs", 2961, "test", "#[test]", "fn vim_shift_a_enters_insert_at_line_end_with_shift_only_binding() {");
  ("src/bottom_pane/textarea.rs", 2975, "test", "#[test]", "fn vim_shift_c_changes_to_line_end_and_enters_insert_mode() {");
  ("src/bottom_pane/textarea.rs", 2989, "test", "#[test]", "fn vim_uppercase_c_changes_to_line_end() {");
  ("src/bottom_pane/textarea.rs", 3002, "test", "#[test]", "fn vim_s_substitutes_current_character_and_enters_insert_mode() {");
  ("src/bottom_pane/textarea.rs", 3021, "test", "#[test]", "fn vim_s_on_empty_line_enters_insert_without_deleting_newline() {");
  ("src/bottom_pane/textarea.rs", 3034, "test", "#[test]", "fn vim_d_at_line_end_does_not_remove_newline() {");
  ("src/bottom_pane/textarea.rs", 3047, "test", "#[test]", "fn vim_c_at_line_end_enters_insert_without_removing_newline() {");
  ("src/bottom_pane/textarea.rs", 3061, "test", "#[test]", "fn vim_shift_o_opens_line_above_with_shift_only_binding() {");
  ("src/bottom_pane/textarea.rs", 3076, "test", "#[test]", "fn vim_o_opens_line_below_on_inserted_line() {");
  ("src/bottom_pane/textarea.rs", 3089, "test", "#[test]", "fn vim_o_opens_line_below_final_line_and_moves_to_new_line() {");
  ("src/bottom_pane/textarea.rs", 3102, "test", "#[test]", "fn vim_delete_word() {");
  ("src/bottom_pane/textarea.rs", 3115, "test", "#[test]", "fn vim_change_inner_word_deletes_word_and_enters_insert() {");
  ("src/bottom_pane/textarea.rs", 3131, "test", "#[test]", "fn vim_word_text_objects_cover_delete_yank_and_big_word() {");
  ("src/bottom_pane/textarea.rs", 3157, "test", "#[test]", "fn vim_word_text_objects_accept_cursor_at_word_end() {");
  ("src/bottom_pane/textarea.rs", 3184, "test", "#[test]", "fn vim_delimiter_text_objects_select_innermost_pair_and_aliases() {");
  ("src/bottom_pane/textarea.rs", 3210, "test", "#[test]", "fn vim_empty_inner_text_objects_are_valid_targets() {");
  ("src/bottom_pane/textarea.rs", 3239, "test", "#[test]", "fn vim_quote_text_objects_are_line_local_and_handle_escapes() {");
  ("src/bottom_pane/textarea.rs", 3265, "test", "#[test]", "fn vim_text_object_cancellation_does_not_edit() {");
  ("src/bottom_pane/textarea.rs", 3281, "test", "#[test]", "fn vim_operator_invalid_motion_is_consumed() {");
  ("src/bottom_pane/textarea.rs", 3298, "test", "#[test]", "fn vim_e_lands_on_word_end_character() {");
  ("src/bottom_pane/textarea.rs", 3314, "test", "#[test]", "fn vim_e_advances_from_each_word_end() {");
  ("src/bottom_pane/textarea.rs", 3329, "test", "#[test]", "fn vim_delete_to_word_end_advances_from_existing_word_end() {");
  ("src/bottom_pane/textarea.rs", 3342, "test", "#[test]", "fn vim_e_from_word_end_can_land_on_trailing_space() {");
  ("src/bottom_pane/textarea.rs", 3353, "test", "#[test]", "fn vim_e_advances_across_atomic_element_word_ends() {");
  ("src/bottom_pane/textarea.rs", 3370, "test", "#[test]", "fn vim_dollar_lands_on_line_end_character() {");
  ("src/bottom_pane/textarea.rs", 3386, "test", "#[test]", "fn vim_linewise_yank_pastes_below_current_line() {");
  ("src/bottom_pane/textarea.rs", 3402, "test", "#[test]", "fn delete_backward_word_and_kill_line_variants() {");
  ("src/bottom_pane/textarea.rs", 3453, "test", "#[test]", "fn super_line_editing_defaults_follow_macos_conventions() {");
  ("src/bottom_pane/textarea.rs", 3469, "test", "#[test]", "fn kill_current_line_removes_current_line_linewise() {");
  ("src/bottom_pane/textarea.rs", 3482, "test", "#[test]", "fn kill_current_line_keeps_previous_newline_for_final_line() {");
  ("src/bottom_pane/textarea.rs", 3495, "test", "#[test]", "fn kill_whole_line_keymap_dispatch_uses_linewise_kill() {");
  ("src/bottom_pane/textarea.rs", 3514, "test", "#[test]", "fn delete_forward_word_variants() {");
  ("src/bottom_pane/textarea.rs", 3553, "test", "#[test]", "fn delete_forward_word_handles_atomic_elements() {");
  ("src/bottom_pane/textarea.rs", 3587, "test", "#[test]", "fn delete_backward_word_respects_word_separators() {");
  ("src/bottom_pane/textarea.rs", 3612, "test", "#[test]", "fn delete_forward_word_respects_word_separators() {");
  ("src/bottom_pane/textarea.rs", 3637, "test", "#[test]", "fn yank_restores_last_kill() {");
  ("src/bottom_pane/textarea.rs", 3670, "test", "#[test]", "fn kill_buffer_persists_across_set_text() {");
  ("src/bottom_pane/textarea.rs", 3685, "test", "#[test]", "fn cursor_left_and_right_handle_graphemes() {");
  ("src/bottom_pane/textarea.rs", 3708, "test", "#[test]", "fn control_b_and_f_move_cursor() {");
  ("src/bottom_pane/textarea.rs", 3720, "test", "#[test]", "fn control_b_f_fallback_control_chars_move_cursor() {");
  ("src/bottom_pane/textarea.rs", 3735, "test", "#[test]", "fn c0_line_feed_inserts_newline_through_insert_newline_keymap() {");
  ("src/bottom_pane/textarea.rs", 3746, "test", "#[test]", "fn c0_control_chars_respect_unbound_editor_movement() {");
  ("src/bottom_pane/textarea.rs", 3761, "test", "#[test]", "fn c0_control_chars_respect_remapped_editor_movement() {");
  ("src/bottom_pane/textarea.rs", 3777, "test", "#[test]", "fn delete_backward_word_alt_keys() {");
  ("src/bottom_pane/textarea.rs", 3797, "test", "#[test]", "fn shift_backspace_and_shift_delete_keep_grapheme_delete_behavior() {");
  ("src/bottom_pane/textarea.rs", 3814, "test", "#[test]", "fn control_backspace_variants_delete_backward_word() {");
  ("src/bottom_pane/textarea.rs", 3829, "test", "#[test]", "fn control_delete_variants_delete_forward_word() {");
  ("src/bottom_pane/textarea.rs", 3844, "test", "#[test]", "fn delete_backward_word_handles_narrow_no_break_space() {");
  ("src/bottom_pane/textarea.rs", 3853, "test", "#[test]", "fn delete_forward_word_with_without_alt_modifier() {");
  ("src/bottom_pane/textarea.rs", 3868, "test", "#[test]", "fn delete_forward_word_alt_d() {");
  ("src/bottom_pane/textarea.rs", 3877, "test", "#[test]", "fn control_h_backspace() {");
  ("src/bottom_pane/textarea.rs", 3900, "test", "#[test]", "fn altgr_ctrl_alt_char_inserts_literal() {");
  ("src/bottom_pane/textarea.rs", 3911, "test", "#[test]", "fn cursor_vertical_movement_across_lines_and_bounds() {");
  ("src/bottom_pane/textarea.rs", 3943, "test", "#[test]", "fn home_end_and_emacs_style_home_end() {");
  ("src/bottom_pane/textarea.rs", 3968, "test", "#[test]", "fn end_of_line_or_down_at_end_of_text() {");
  ("src/bottom_pane/textarea.rs", 3984, "test", "#[test]", "fn word_navigation_helpers() {");
  ("src/bottom_pane/textarea.rs", 4003, "test", "#[test]", "fn word_navigation_cjk_each_char_is_boundary() {");
  ("src/bottom_pane/textarea.rs", 4021, "test", "#[test]", "fn word_navigation_cjk_forward() {");
  ("src/bottom_pane/textarea.rs", 4039, "test", "#[test]", "fn word_navigation_mixed_ascii_cjk() {");
  ("src/bottom_pane/textarea.rs", 4060, "test", "#[test]", "fn word_navigation_preserves_separator_breaks_within_unicode_segments() {");
  ("src/bottom_pane/textarea.rs", 4077, "test", "#[test]", "fn wrapping_and_cursor_positions() {");
  ("src/bottom_pane/textarea.rs", 4105, "test", "#[test]", "fn cursor_wraps_after_filling_the_final_line() {");
  ("src/bottom_pane/textarea.rs", 4117, "test", "#[test]", "fn full_non_final_lines_reserve_visible_cursor_rows() {");
  ("src/bottom_pane/textarea.rs", 4134, "test", "#[test]", "fn full_non_final_line_cursor_snapshot() {");
  ("src/bottom_pane/textarea.rs", 4153, "test", "#[test]", "fn trailing_spaces_wrap_without_letting_the_cursor_escape() {");
  ("src/bottom_pane/textarea.rs", 4173, "test", "#[test]", "fn separator_after_full_line_hangs_before_following_text() {");
  ("src/bottom_pane/textarea.rs", 4202, "test", "#[test]", "fn breakable_unicode_space_hangs_before_following_text() {");
  ("src/bottom_pane/textarea.rs", 4223, "test", "#[test]", "fn leading_space_reflows_across_following_wrapped_fragments() {");
  ("src/bottom_pane/textarea.rs", 4266, "test", "#[test]", "fn reflow_keeps_fitting_remainder_on_current_row() {");
  ("src/bottom_pane/textarea.rs", 4305, "test", "#[test]", "fn reflow_preserves_hyphenated_word_breakpoint_when_rendering() {");
  ("src/bottom_pane/textarea.rs", 4324, "test", "#[test]", "fn space_runs_hang_before_later_text() {");
  ("src/bottom_pane/textarea.rs", 4337, "test", "#[test]", "fn full_final_line_scrolls_to_its_visible_cursor_row() {");
  ("src/bottom_pane/textarea.rs", 4362, "test", "#[test]", "fn text_rendering_does_not_overwrite_cells_outside_the_textarea() {");
  ("src/bottom_pane/textarea.rs", 4377, "test", "#[test]", "fn styled_text_rendering_does_not_overwrite_cells_outside_the_textarea() {");
  ("src/bottom_pane/textarea.rs", 4421, "test", "#[test]", "fn empty_textarea_areas_do_not_have_a_cursor() {");
  ("src/bottom_pane/textarea.rs", 4435, "test", "#[test]", "fn render_highlights_apply_style_without_mutating_text() {");
  ("src/bottom_pane/textarea.rs", 4472, "test", "#[test]", "fn tabs_render_as_spaces_and_align_with_cursor_snapshot() {");
  ("src/bottom_pane/textarea.rs", 4499, "test", "#[test]", "fn tabs_wrap_at_their_rendered_width() {");
  ("src/bottom_pane/textarea.rs", 4514, "test", "#[test]", "fn halfwidth_sound_marks_wrap_and_align_with_the_cursor() {");
  ("src/bottom_pane/textarea.rs", 4564, "test", "#[test]", "fn masked_graphemes_align_with_the_cursor() {");
  ("src/bottom_pane/textarea.rs", 4588, "test", "#[test]", "fn overwide_halfwidth_sound_marks_keep_the_final_cursor_visible() {");
  ("src/bottom_pane/textarea.rs", 4605, "test", "#[test]", "fn tall_draft_height_saturates_at_the_terminal_limit() {");
  ("src/bottom_pane/textarea.rs", 4627, "test", "#[test]", "fn cursor_pos_with_state_basic_and_scroll_behaviors() {");
  ("src/bottom_pane/textarea.rs", 4675, "test", "#[test]", "fn wrapped_navigation_across_visual_lines() {");
  ("src/bottom_pane/textarea.rs", 4713, "test", "#[test]", "fn cursor_pos_with_state_after_movements() {");
  ("src/bottom_pane/textarea.rs", 4757, "test", "#[test]", "fn wrapped_navigation_with_newlines_and_spaces() {");
  ("src/bottom_pane/textarea.rs", 4782, "test", "#[test]", "fn wrapped_navigation_with_wide_graphemes() {");
  ("src/bottom_pane/textarea.rs", 4802, "test", "#[test]", "fn fuzz_textarea_randomized() {");
  ("src/bottom_pane/title_setup.rs", 303, "cfg", "#[cfg(test)]", "mod tests {");
  ("src/bottom_pane/title_setup.rs", 312, "test", "#[test]", "fn renders_title_setup_popup() {");
  ("src/bottom_pane/title_setup.rs", 335, "test", "#[test]", "fn parse_terminal_title_items_preserves_order() {");
  ("src/bottom_pane/title_setup.rs", 351, "test", "#[test]", "fn parse_terminal_title_items_rejects_invalid_ids() {");
  ("src/bottom_pane/title_setup.rs", 357, "test", "#[test]", "fn activity_is_canonical_and_accepts_spinner_legacy_id() {");
  ("src/bottom_pane/title_setup.rs", 370, "test", "#[test]", "fn project_name_is_canonical_and_accepts_project_legacy_id() {");
  ("src/bottom_pane/title_setup.rs", 383, "test", "#[test]", "fn thread_title_is_canonical_and_accepts_thread_legacy_id() {");
  ("src/bottom_pane/title_setup.rs", 396, "test", "#[test]", "fn model_is_canonical_and_accepts_model_name_legacy_id() {");
  ("src/bottom_pane/title_setup.rs", 409, "test", "#[test]", "fn run_state_is_canonical_and_accepts_status_legacy_id() {");
  ("src/bottom_pane/title_setup.rs", 422, "test", "#[test]", "fn model_with_reasoning_has_distinct_id() {");
  ("src/bottom_pane/title_setup.rs", 434, "test", "#[test]", "fn reasoning_is_selectable_id() {");
  ("src/bottom_pane/title_setup.rs", 443, "test", "#[test]", "fn thread_usage_items_are_independently_selectable() {");
  ("src/bottom_pane/title_setup.rs", 454, "test", "#[test]", "fn parse_terminal_title_items_accepts_kebab_case_variants() {");
  ("src/bottom_pane/unified_exec_footer.rs", 84, "cfg", "#[cfg(test)]", "mod tests {");
  ("src/bottom_pane/unified_exec_footer.rs", 90, "test", "#[test]", "fn desired_height_empty() {");
  ("src/bottom_pane/unified_exec_footer.rs", 96, "test", "#[test]", "fn render_more_sessions() {");
  ("src/bottom_pane/unified_exec_footer.rs", 107, "test", "#[test]", "fn render_many_sessions() {");
  ("src/bottom_pane/user_verification.rs", 321, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/bottom_pane/user_verification.rs", 322, "path", "#[path = \"user_verification_tests.rs\"]", "mod tests;");
  ("src/bottom_pane/user_verification_tests.rs", 58, "test", "#[test]", "fn prompt_snapshot() {");
  ("src/bottom_pane/user_verification_tests.rs", 67, "test", "#[test]", "fn clipped_prompt_exposes_fullscreen_hint() {");
  ("src/bottom_pane/user_verification_tests.rs", 76, "test", "#[test]", "fn waiting_snapshot_and_duplicate_approval_suppression() {");
  ("src/bottom_pane/user_verification_tests.rs", 93, "test", "#[test]", "fn cancellation_is_available_before_and_during_verification() {");
  ("src/bottom_pane/user_verification_tests.rs", 116, "test", "#[test]", "fn resolved_request_dismisses_the_matching_waiting_view() {");
  ("src/bottom_pane/user_verification_tests.rs", 135, "test", "#[test]", "fn full_screen_request_is_available_before_and_during_verification() {");
  ("src/bottom_pane/user_verification_tests.rs", 159, "test", "#[test]", "fn long_url_tokens_remain_visible_in_a_narrow_verification_prompt() {");
  ("src/bottom_pane/user_verification_tests.rs", 207, "tokio::test", "#[tokio::test]", "async fn full_screen_pager_reaches_the_end_of_a_long_request() -> std::io::Result<()> {");
  ("src/bottom_pane/view_stack.rs", 135, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/bottom_pane/view_stack.rs", 136, "path", "#[path = \"view_stack_tests.rs\"]", "mod tests;");
  ("src/bottom_pane/view_stack_tests.rs", 44, "test", "#[test]", "fn centered_dialog_retains_backdrop_and_routes_cursor() {");
  ("src/bottom_pane/voice_strip.rs", 201, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/bottom_pane/voice_strip.rs", 202, "path", "#[path = \"voice_strip_tests.rs\"]", "mod tests;");
  ("src/bottom_pane/voice_strip_tests.rs", 48, "test", "#[test]", "fn active_dashboard_preserves_live_colors_controls_and_width() {");
  ("src/bottom_pane/voice_strip_tests.rs", 83, "test", "#[test]", "fn connecting_and_muted_indicators_follow_actual_capture() {");
  ("src/bottom_pane/voice_strip_tests.rs", 126, "test", "#[test]", "fn waveform_preserves_real_sample_order_width_and_channel_colors() {");
  ("src/bottom_pane/voice_strip_tests.rs", 140, "test", "#[test]", "fn voice_controls_follow_configured_mute_binding_and_unbinding() {");
  ("src/bottom_pane/warnings_view.rs", 169, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/bottom_pane/warnings_view.rs", 170, "path", "#[path = \"warnings_view_tests.rs\"]", "mod tests;");
  ("src/bottom_pane/warnings_view_tests.rs", 52, "test", "#[test]", "fn warning_pages_copy_only_the_current_diagnostic() {");
  ("src/bottom_pane/warnings_view_tests.rs", 75, "test", "#[test]", "fn warning_pages_wrap_and_scroll_long_diagnostics() {");
  ("src/bottom_pane/warnings_view_tests.rs", 100, "test", "#[test]", "fn scroll_hint_tracks_wheel_and_keys_across_wrapped_rows() {");
  ("src/bottom_pane/warnings_view_tests.rs", 132, "test", "#[test]", "fn warnings_dismiss_only_drawn_pages_after_navigation_skips_a_frame() {");
  ("src/bottom_pane/warnings_view_tests.rs", 170, "test", "#[test]", "fn warnings_keep_current_and_next_without_dismissing_unvisited_pages() {");
  ("src/bottom_pane/warnings_view_tests.rs", 206, "test", "#[test]", "fn warning_links_preserve_destinations_when_wrapped_and_scrolled() {");
  ("src/branch_summary.rs", 13, "cfg", "#[cfg(test)]", "use std::collections::VecDeque;");
  ("src/branch_summary.rs", 21, "cfg", "#[cfg(test)]", "use crate::workspace_command::WorkspaceCommandError;");
  ("src/branch_summary.rs", 527, "cfg", "#[cfg(test)]", "mod tests {");
  ("src/branch_summary.rs", 536, "tokio::test", "#[tokio::test]", "async fn branch_diff_stats_prefers_remote_default_ref_over_stale_local_branch() {");
  ("src/branch_summary.rs", 587, "tokio::test", "#[tokio::test]", "async fn open_pull_request_uses_current_branch_view_first() {");
  ("src/branch_summary.rs", 613, "tokio::test", "#[tokio::test(start_paused = true)]", "async fn stalled_policy_read_skips_gh_and_commit_fallback() {");
  ("src/branch_summary.rs", 640, "tokio::test", "#[tokio::test]", "async fn open_pull_request_falls_back_to_parent_repo_commit_lookup() {");
  ("src/branch_summary.rs", 699, "test", "#[test]", "fn status_line_pr_view_parser_requires_open_pr() {");
  ("src/branch_summary.rs", 719, "test", "#[test]", "fn status_line_pr_fallback_searches_parent_repo_first() {");
  ("src/chatwidget/clipboard.rs", 252, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/chatwidget/clipboard.rs", 253, "path", "#[path = \"clipboard_tests.rs\"]", "mod tests;");
  ("src/chatwidget/clipboard_tests.rs", 1, "cfg", "#![cfg(test)]", "use super::*;");
  ("src/chatwidget/clipboard_tests.rs", 18, "tokio::test", "#[tokio::test]", "async fn image_job_typing_submission_timeout_and_stale_completion() {");
  ("src/chatwidget/constructor.rs", 324, "cfg", "#[cfg(test)]", "pet_image_support_override: None,");
  ("src/chatwidget/constructor.rs", 408, "cfg", "#[cfg(test)]", "test_codex_home: None,");
  ("src/chatwidget/goal_status.rs", 106, "cfg", "#[cfg(test)]", "mod tests {");
  ("src/chatwidget/goal_status.rs", 118, "test", "#[test]", "fn active_goal_usage_prefers_token_budget() {");
  ("src/chatwidget/goal_status.rs", 130, "test", "#[test]", "fn active_goal_usage_reports_time_without_budget() {");
  ("src/chatwidget/goal_status.rs", 141, "test", "#[test]", "fn stopped_goal_budget_usage_reports_budgeted_tokens() {");
  ("src/chatwidget/goal_status.rs", 149, "test", "#[test]", "fn stopped_goal_budget_usage_omits_unbudgeted_usage() {");
  ("src/chatwidget/goal_status.rs", 157, "test", "#[test]", "fn completed_goal_usage_reports_tokens_when_budgeted() {");
  ("src/chatwidget/goal_status.rs", 169, "test", "#[test]", "fn completed_goal_usage_reports_time_without_token_budget() {");
  ("src/chatwidget/goal_status.rs", 180, "test", "#[test]", "fn active_goal_status_includes_current_turn_elapsed_time() {");
  ("src/chatwidget/goal_status.rs", 196, "test", "#[test]", "fn active_goal_status_does_not_count_idle_time_before_turn_start() {");
  ("src/chatwidget/input_flow.rs", 610, "cfg", "#[cfg(test)]", "pub(crate) fn queued_user_message_texts(&self) -> Vec<String> {");
  ("src/chatwidget/input_queue.rs", 194, "cfg", "#[cfg(test)]", "mod tests {");
  ("src/chatwidget/input_queue.rs", 200, "test", "#[test]", "fn preview_keeps_queue_categories_separate() {");
  ("src/chatwidget/input_queue.rs", 234, "test", "#[test]", "fn clear_resets_all_input_queues() {");
  ("src/chatwidget/input_restore.rs", 488, "cfg", "#[cfg(test)]", "pub(super) fn on_interrupted_turn(&mut self, reason: TurnAbortReason) {");
  ("src/chatwidget/interaction.rs", 158, "cfg", "#[cfg(test)]", "pub(crate) fn handle_key_event(&mut self, key_event: KeyEvent) -> KeyEventAction {");
  ("src/chatwidget/interaction.rs", 696, "cfg", "#[cfg(test)]", "pub(crate) fn last_agent_markdown_text(&self) -> Option<&str> {");
  ("src/chatwidget/interrupts.rs", 178, "cfg", "#[cfg(test)]", "mod tests {");
  ("src/chatwidget/interrupts.rs", 236, "test", "#[test]", "fn remove_resolved_prompt_removes_matching_user_input_only() {");
  ("src/chatwidget/interrupts.rs", 266, "test", "#[test]", "fn remove_resolved_prompt_matches_exec_approval_id() {");
  ("src/chatwidget/interrupts.rs", 288, "test", "#[test]", "fn remove_resolved_prompt_keeps_lifecycle_events() {");
  ("src/chatwidget/pets.rs", 250, "cfg", "#[cfg(test)]", "if let Some(support) = self.pet_image_support_override {");
  ("src/chatwidget/pets.rs", 255, "cfg", "#[cfg(test)]", "return crate::pets::PetImageSupport::Unsupported(");
  ("src/chatwidget/pets.rs", 318, "cfg", "#[cfg(test)]", "fn apply_ambient_pet_image_support_override_for_tests(&mut self) {");
  ("src/chatwidget/pets.rs", 382, "cfg", "#[cfg(test)]", "if let Some(support) = self.pet_image_support_override");
  ("src/chatwidget/pets.rs", 426, "cfg", "#[cfg(test)]", "pub(crate) fn set_pet_image_support_for_tests(");
  ("src/chatwidget/pets.rs", 435, "cfg", "#[cfg(test)]", "pub(crate) fn install_test_ambient_pet_for_tests(&mut self, animations_enabled: bool) {");
  ("src/chatwidget/pets.rs", 475, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/chatwidget/pets.rs", 476, "path", "#[path = \"pets_tests.rs\"]", "mod tests;");
  ("src/chatwidget/pets_tests.rs", 5, "test", "#[test]", "fn pet_load_without_runtime_sends_completion_event() {");
  ("src/chatwidget/pets_tests.rs", 29, "tokio::test", "#[tokio::test]", "async fn configured_pet_loads_are_scoped_across_widget_replacements() {");
  ("src/chatwidget/pets_tests.rs", 96, "tokio::test", "#[tokio::test]", "async fn shared_pet_load_uses_cached_builtin_assets() {");
  ("src/chatwidget/pets_tests.rs", 124, "tokio::test", "#[tokio::test]", "async fn stale_pet_preview_completion_keeps_current_preview() {");
  ("src/chatwidget/pets_tests.rs", 140, "tokio::test", "#[tokio::test]", "async fn stale_pet_selection_completion_keeps_current_loading_popup() {");
  ("src/chatwidget/pets_tests.rs", 158, "tokio::test", "#[tokio::test]", "async fn reloading_pet_policy_hides_the_pet_and_discards_pending_selection() {");
  ("src/chatwidget/read_only.rs", 81, "cfg", "#[cfg(test)]", "pub(crate) fn show_external_writer_thread(&mut self) {");
  ("src/chatwidget/realtime/recording_controls_tests.rs", 9, "tokio::test", "#[tokio::test]", "async fn voice_mute_keymap_updates_the_composer_hint() {");
  ("src/chatwidget/realtime/recording_controls_tests.rs", 24, "tokio::test", "#[tokio::test]", "async fn voice_composer_preserves_normal_colors_across_microphone_states() {");
  ("src/chatwidget/realtime/recording_controls_tests.rs", 107, "tokio::test", "#[tokio::test]", "async fn voice_preserves_the_normal_composer_prompt() {");
  ("src/chatwidget/realtime/recording_controls_tests.rs", 143, "tokio::test", "#[tokio::test]", "async fn voice_meters_do_not_sample_again_on_early_redraws() {");
  ("src/chatwidget/realtime/recording_controls_tests.rs", 227, "tokio::test", "#[tokio::test]", "async fn voice_meters_preserve_silence_and_restart_sampling_after_reset() {");
  ("src/chatwidget/realtime/recording_controls_tests.rs", 250, "tokio::test", "#[tokio::test]", "async fn voice_footer_renders_the_main_conversation_states() {");
  ("src/chatwidget/realtime/recording_controls_tests.rs", 349, "tokio::test", "#[tokio::test]", "async fn narrow_voice_footer_keeps_the_stop_control_before_meters() {");
  ("src/chatwidget/realtime/recording_controls_tests.rs", 421, "tokio::test", "#[tokio::test]", "async fn voice_acknowledges_only_a_real_interruption_once() {");
  ("src/chatwidget/realtime/recording_controls_tests.rs", 463, "tokio::test", "#[tokio::test]", "async fn voice_terminal_title_tracks_capture_activity_and_user_settings() {");
  ("src/chatwidget/realtime/recording_controls_tests.rs", 513, "tokio::test", "#[tokio::test]", "async fn stopping_voice_clears_recording_title_without_restoring_cleared_titles() {");
  ("src/chatwidget/realtime/recording_controls_tests.rs", 544, "tokio::test", "#[tokio::test]", "async fn startup_timeout_clears_recording_title_before_backend_closes() {");
  ("src/chatwidget/realtime/recording_controls_tests.rs", 569, "tokio::test", "#[tokio::test]", "async fn clipped_voice_composer_keeps_the_draft_and_cursor_visible() {");
  ("src/chatwidget/realtime/recording_controls_tests.rs", 621, "tokio::test", "#[tokio::test]", "async fn compact_voice_meters_keep_real_speaker_history_when_the_microphone_is_muted() {");
  ("src/chatwidget/realtime/session_metrics_tests.rs", 86, "tokio::test", "#[tokio::test]", "async fn terminal_error_during_retry_cleanup_records_one_failure() {");
  ("src/chatwidget/realtime/session_metrics_tests.rs", 117, "tokio::test", "#[tokio::test]", "async fn completed_voice_duration_uses_terminal_success_or_failure_outcome() {");
  ("src/chatwidget/realtime/session_metrics_tests.rs", 181, "tokio::test", "#[tokio::test]", "async fn system_sleep_records_success_duration_with_end_reason() {");
  ("src/chatwidget/realtime/session_metrics_tests.rs", 185, "cfg", "#[cfg(target_os = \"linux\")]", "{");
  ("src/chatwidget/realtime/session_metrics_tests.rs", 208, "cfg", "#[cfg(target_os = \"linux\")]", "assert!(chat.realtime_conversation.sleep_session.is_some());");
  ("src/chatwidget/realtime/session_metrics_tests.rs", 211, "cfg", "#[cfg(target_os = \"linux\")]", "assert!(chat.realtime_conversation.sleep_session.is_none());");
  ("src/chatwidget/realtime/session_metrics_tests.rs", 229, "tokio::test", "#[tokio::test]", "async fn realtime_terminal_after_latched_system_sleep_records_the_observation_time() {");
  ("src/chatwidget/realtime/session_metrics_tests.rs", 256, "tokio::test", "#[tokio::test]", "async fn queued_terminal_outcome_precedes_sleep_even_when_reconnect_resets_the_session() {");
  ("src/chatwidget/realtime.rs", 50, "cfg", "#[cfg(test)]", "pub(crate) mod tests;");
  ("src/chatwidget/realtime.rs", 51, "path", "#[path = \"realtime_tests.rs\"]", "pub(crate) mod tests;");
  ("src/chatwidget/realtime_settings.rs", 269, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/chatwidget/realtime_settings.rs", 270, "path", "#[path = \"realtime_settings_tests.rs\"]", "mod tests;");
  ("src/chatwidget/realtime_settings_tests.rs", 12, "tokio::test", "#[tokio::test]", "async fn voice_settings_selects_a_voice_without_starting_audio() {");
  ("src/chatwidget/realtime_settings_tests.rs", 56, "tokio::test", "#[tokio::test]", "async fn microphone_channel_picker_routes_selection_without_starting_audio() {");
  ("src/chatwidget/realtime_settings_tests.rs", 170, "tokio::test", "#[tokio::test]", "async fn submenus_return_to_their_parent_with_back_or_escape() {");
  ("src/chatwidget/realtime_settings_tests.rs", 226, "tokio::test", "#[tokio::test]", "async fn device_pickers_route_selection_and_only_offer_channels_for_multichannel_inputs() {");
  ("src/chatwidget/realtime_settings_tests.rs", 298, "tokio::test", "#[tokio::test]", "async fn ambiguous_device_names_cannot_select_the_wrong_device() {");
  ("src/chatwidget/realtime_split_flap.rs", 16, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/chatwidget/realtime_split_flap.rs", 17, "path", "#[path = \"realtime_split_flap_tests.rs\"]", "mod tests;");
  ("src/chatwidget/realtime_split_flap_tests.rs", 11, "derive", "#[derive(Debug)]", "struct PlainTranscriptCell(String);");
  ("src/chatwidget/realtime_split_flap_tests.rs", 52, "test", "#[test]", "fn split_flap_frames_assemble_a_transcript_from_dark_tiles() {");
  ("src/chatwidget/realtime_split_flap_tests.rs", 90, "test", "#[test]", "fn split_flap_paints_the_entire_transcript_row_black() {");
  ("src/chatwidget/realtime_split_flap_tests.rs", 109, "test", "#[test]", "fn settled_tiles_briefly_glow_in_the_speakers_color() {");
  ("src/chatwidget/realtime_split_flap_tests.rs", 146, "test", "#[test]", "fn reduced_motion_keeps_the_original_transcript_and_requests_no_frames() {");
  ("src/chatwidget/realtime_split_flap_tests.rs", 164, "test", "#[test]", "fn appended_transcript_keeps_the_previous_words_settled() {");
  ("src/chatwidget/realtime_split_flap_tests.rs", 185, "test", "#[test]", "fn sliding_a_full_window_animates_only_new_tiles_even_when_text_repeats() {");
  ("src/chatwidget/realtime_split_flap_tests.rs", 226, "test", "#[test]", "fn retained_words_stay_visible_while_the_new_window_tail_flips() {");
  ("src/chatwidget/realtime_split_flap_tests.rs", 258, "test", "#[test]", "fn sliding_uses_rendered_glyphs_instead_of_raw_byte_offsets() {");
  ("src/chatwidget/realtime_split_flap_tests.rs", 304, "test", "#[test]", "fn replaced_or_changed_speaker_windows_start_fresh() {");
  ("src/chatwidget/realtime_split_flap_tests.rs", 334, "test", "#[test]", "fn unicode_graphemes_and_terminal_width_are_preserved() {");
  ("src/chatwidget/realtime_split_flap_tests.rs", 349, "test", "#[test]", "fn settled_split_flap_stops_scheduling_animation_frames() {");
  ("src/chatwidget/realtime_tests/caption_replay.rs", 7, "tokio::test", "#[tokio::test]", "async fn replay_preserves_typed_updates_before_voice_steers_the_turn() {");
  ("src/chatwidget/realtime_tests/caption_replay.rs", 75, "tokio::test", "#[tokio::test]", "async fn in_progress_voice_replay_restores_the_late_reasoning_guard() {");
  ("src/chatwidget/realtime_tests/caption_replay.rs", 143, "tokio::test", "#[tokio::test]", "async fn accepted_voice_answer_with_only_an_old_caption_returns_to_history_on_close() {");
  ("src/chatwidget/realtime_tests/caption_replay.rs", 191, "tokio::test", "#[tokio::test]", "async fn unrelated_caption_started_before_speech_queue_keeps_answer_fallback() {");
  ("src/chatwidget/realtime_tests/caption_replay.rs", 237, "tokio::test", "#[tokio::test]", "async fn done_only_caption_cannot_retire_a_newer_voice_answer() {");
  ("src/chatwidget/realtime_tests/caption_replay.rs", 287, "tokio::test", "#[tokio::test]", "async fn captioned_voice_answer_does_not_duplicate_on_close() {");
  ("src/chatwidget/realtime_tests/caption_replay.rs", 336, "tokio::test", "#[tokio::test]", "async fn restored_partial_caption_accepts_late_completion_without_duplicate_history() {");
  ("src/chatwidget/realtime_tests/caption_replay.rs", 377, "tokio::test", "#[tokio::test]", "async fn empty_late_completion_discards_the_restored_partial() {");
  ("src/chatwidget/realtime_tests/handoff_privacy.rs", 32, "tokio::test", "#[tokio::test]", "async fn typed_turn_remains_a_normal_text_response_while_voice_is_active() {");
  ("src/chatwidget/realtime_tests/handoff_privacy.rs", 69, "tokio::test", "#[tokio::test]", "async fn typed_steering_restores_normal_output_for_an_existing_voice_item() {");
  ("src/chatwidget/realtime_tests/handoff_privacy.rs", 124, "tokio::test", "#[tokio::test]", "async fn newer_voice_steering_an_existing_typed_turn_is_spoken_once() {");
  ("src/chatwidget/realtime_tests/handoff_privacy.rs", 171, "tokio::test", "#[tokio::test]", "async fn voice_handoff_preserves_started_typed_reasoning_but_hides_new_reasoning() {");
  ("src/chatwidget/realtime_tests/handoff_privacy.rs", 273, "tokio::test", "#[tokio::test]", "async fn voice_delegation_without_transcript_can_steer_an_existing_typed_turn() {");
  ("src/chatwidget/realtime_tests/handoff_privacy.rs", 312, "tokio::test", "#[tokio::test]", "async fn typed_agent_item_completes_visibly_after_voice_handoff() {");
  ("src/chatwidget/realtime_tests/handoff_privacy.rs", 355, "tokio::test", "#[tokio::test]", "async fn stale_voice_handoff_after_newer_typed_input_is_never_spoken() {");
  ("src/chatwidget/realtime_tests/handoff_privacy.rs", 366, "tokio::test", "#[tokio::test]", "async fn typed_submission_suppresses_old_speaker_audio() {");
  ("src/chatwidget/realtime_tests/handoff_privacy.rs", 388, "tokio::test", "#[tokio::test]", "async fn late_voice_transcript_after_typed_input_cannot_revive_a_stale_handoff() {");
  ("src/chatwidget/realtime_tests/handoff_privacy.rs", 403, "tokio::test", "#[tokio::test]", "async fn duplicate_delta_less_transcript_after_typed_input_cannot_revive_old_voice() {");
  ("src/chatwidget/realtime_tests/handoff_privacy.rs", 425, "tokio::test", "#[tokio::test]", "async fn stale_voice_handoff_longer_than_the_display_limit_cannot_be_revived() {");
  ("src/chatwidget/realtime_tests/handoff_privacy.rs", 448, "tokio::test", "#[tokio::test]", "async fn new_voice_handoff_without_transcript_still_speaks_after_a_typed_turn() {");
  ("src/chatwidget/realtime_tests/handoffs.rs", 6, "tokio::test", "#[tokio::test]", "async fn closing_voice_before_turn_completion_restores_the_delegated_answer_once() {");
  ("src/chatwidget/realtime_tests/handoffs.rs", 50, "tokio::test", "#[tokio::test]", "async fn delegated_voice_work_speaks_only_the_completed_final_answer_once() {");
  ("src/chatwidget/realtime_tests/handoffs.rs", 121, "tokio::test", "#[tokio::test]", "async fn delegation_started_before_peer_connection_keeps_its_voice_origin() {");
  ("src/chatwidget/realtime_tests/handoffs.rs", 173, "tokio::test", "#[tokio::test]", "async fn delegated_async_question_stays_local_and_expires_when_its_turn_ends() {");
  ("src/chatwidget/realtime_tests/handoffs.rs", 228, "tokio::test", "#[tokio::test]", "async fn typed_turn_running_during_peer_connection_stays_typed() {");
  ("src/chatwidget/realtime_tests/handoffs.rs", 248, "tokio::test", "#[tokio::test]", "async fn delegated_item_that_becomes_final_at_turn_completion_is_recoverable() {");
  ("src/chatwidget/realtime_tests/handoffs.rs", 292, "tokio::test", "#[tokio::test]", "async fn explicit_final_answer_can_explain_private_channel_markers() {");
  ("src/chatwidget/realtime_tests/handoffs.rs", 348, "tokio::test", "#[tokio::test]", "async fn newer_spoken_input_prevents_an_older_voice_turn_from_speaking() {");
  ("src/chatwidget/realtime_tests/handoffs.rs", 383, "tokio::test", "#[tokio::test]", "async fn newer_voice_delegation_on_the_same_turn_speaks_only_its_own_answer() {");
  ("src/chatwidget/realtime_tests/lifecycle.rs", 10, "tokio::test", "#[tokio::test]", "async fn voice_cannot_start_in_a_side_conversation() {");
  ("src/chatwidget/realtime_tests/lifecycle.rs", 33, "tokio::test", "#[tokio::test]", "async fn mute_during_startup_is_saved_before_the_offer_handle_exists() {");
  ("src/chatwidget/realtime_tests/lifecycle.rs", 48, "tokio::test", "#[tokio::test]", "async fn voice_cannot_start_on_a_parent_owned_thread() {");
  ("src/chatwidget/realtime_tests/lifecycle.rs", 65, "tokio::test", "#[tokio::test]", "async fn stopping_while_the_offer_is_pending_resets_the_session() {");
  ("src/chatwidget/realtime_tests/lifecycle.rs", 104, "tokio::test", "#[tokio::test]", "async fn resetting_pending_voice_aborts_without_reporting_a_backend_session() {");
  ("src/chatwidget/realtime_tests/lifecycle.rs", 123, "tokio::test", "#[tokio::test]", "async fn audio_failure_cancels_pending_voice_and_reports_the_device_error() {");
  ("src/chatwidget/realtime_tests/lifecycle.rs", 157, "tokio::test", "#[tokio::test]", "async fn cloud_stop_finishes_if_the_peer_closes_before_the_stop_reply() {");
  ("src/chatwidget/realtime_tests/lifecycle.rs", 179, "tokio::test", "#[tokio::test]", "async fn voice_waits_for_the_previous_session_to_close_before_restarting() {");
  ("src/chatwidget/realtime_tests/lifecycle.rs", 197, "tokio::test", "#[tokio::test]", "async fn canceled_offer_is_ignored_after_a_new_start_attempt() {");
  ("src/chatwidget/realtime_tests/lifecycle.rs", 222, "tokio::test", "#[tokio::test]", "async fn voice_startup_failure_preserves_the_specific_error() {");
  ("src/chatwidget/realtime_tests/lifecycle.rs", 254, "tokio::test", "#[tokio::test]", "async fn previous_terminals_close_on_shared_thread_does_not_cancel_local_offer() {");
  ("src/chatwidget/realtime_tests/lifecycle.rs", 280, "tokio::test", "#[tokio::test]", "async fn cloud_connection_replacement_can_end_a_call_before_started() {");
  ("src/chatwidget/realtime_tests/lifecycle.rs", 294, "tokio::test", "#[tokio::test]", "async fn queued_provider_answer_is_rejected_before_takeover_wakeup_is_handled() {");
  ("src/chatwidget/realtime_tests/lifecycle.rs", 313, "tokio::test", "#[tokio::test]", "async fn takeover_stops_the_original_thread_and_explains_why() {");
  ("src/chatwidget/realtime_tests/lifecycle.rs", 340, "tokio::test", "#[tokio::test]", "async fn voice_becomes_active_only_after_backend_and_current_peer_are_ready() {");
  ("src/chatwidget/realtime_tests/lifecycle.rs", 377, "tokio::test", "#[tokio::test]", "async fn voice_close_history_distinguishes_system_sleep() {");
  ("src/chatwidget/realtime_tests/lifecycle.rs", 410, "tokio::test", "#[tokio::test]", "async fn system_sleep_stop_error_accounts_for_old_close_in_either_order() {");
  ("src/chatwidget/realtime_tests/lifecycle.rs", 434, "tokio::test", "#[tokio::test(start_paused = true)]", "async fn sleep_stop_recovers_when_cleanup_fails_or_never_reports_a_close() {");
  ("src/chatwidget/realtime_tests/lifecycle.rs", 491, "tokio::test", "#[tokio::test]", "async fn realtime_error_observed_before_sleep_remains_visible_if_dispatched_after_sleep() {");
  ("src/chatwidget/realtime_tests/lifecycle.rs", 518, "tokio::test", "#[tokio::test]", "async fn voice_waits_for_peer_when_backend_starts_first() {");
  ("src/chatwidget/realtime_tests/lifecycle.rs", 537, "tokio::test", "#[tokio::test]", "async fn startup_retry_waits_for_closed_then_uses_a_fresh_attempt_and_preserves_mute() {");
  ("src/chatwidget/realtime_tests/lifecycle.rs", 615, "tokio::test", "#[tokio::test]", "async fn startup_retry_is_cancelled_while_waiting_for_backend_close() {");
  ("src/chatwidget/realtime_tests/lifecycle.rs", 654, "tokio::test", "#[tokio::test]", "async fn already_locked_session_prevents_microphone_startup() {");
  ("src/chatwidget/realtime_tests/lifecycle.rs", 671, "tokio::test", "#[tokio::test]", "async fn session_lock_stops_a_parked_call_and_ignores_its_late_notice_after_restart() {");
  ("src/chatwidget/realtime_tests/lifecycle.rs", 715, "tokio::test", "#[tokio::test]", "async fn session_lock_during_retry_cleanup_keeps_the_microphone_off() {");
  ("src/chatwidget/realtime_tests/lifecycle.rs", 760, "tokio::test", "#[tokio::test]", "async fn startup_transport_close_before_peer_timeout_retries_once_and_ignores_old_result() {");
  ("src/chatwidget/realtime_tests/lifecycle.rs", 830, "tokio::test", "#[tokio::test]", "async fn startup_retry_never_retries_twice_or_retries_other_errors_or_active_sessions() {");
  ("src/chatwidget/realtime_tests/lifecycle.rs", 868, "tokio::test", "#[tokio::test]", "async fn failure_cleanup_does_not_attribute_stop_to_the_user() {");
  ("src/chatwidget/realtime_tests/lifecycle.rs", 903, "tokio::test", "#[tokio::test]", "async fn acknowledged_stop_releases_voice_even_without_a_close_notification() {");
  ("src/chatwidget/realtime_tests/lifecycle.rs", 917, "tokio::test", "#[tokio::test]", "async fn local_live_stop_waits_for_attachment_rejection_in_either_order() {");
  ("src/chatwidget/realtime_tests/lifecycle.rs", 956, "tokio::test", "#[tokio::test]", "async fn local_live_attachment_that_succeeds_during_stop_still_waits_for_close() {");
  ("src/chatwidget/realtime_tests/lifecycle.rs", 972, "tokio::test", "#[tokio::test]", "async fn takeover_during_attachment_frees_voice_controls_without_a_close() {");
  ("src/chatwidget/realtime_tests/speech_recovery.rs", 20, "tokio::test", "#[tokio::test]", "async fn paraphrased_voice_answers_do_not_reappear_on_overflow_or_stop() {");
  ("src/chatwidget/realtime_tests/speech_recovery.rs", 74, "tokio::test", "#[tokio::test]", "async fn cloud_delegated_answer_stays_in_text_transcript() {");
  ("src/chatwidget/realtime_tests/speech_recovery.rs", 127, "tokio::test", "#[tokio::test]", "async fn failed_speech_recovers_only_for_the_current_input() {");
  ("src/chatwidget/realtime_tests/speech_recovery.rs", 174, "tokio::test", "#[tokio::test]", "async fn delayed_voice_transcript_preserves_unspoken_text_fallback() {");
  ("src/chatwidget/realtime_tests/speech_recovery.rs", 211, "tokio::test", "#[tokio::test]", "async fn queued_voice_answers_return_to_history_once_if_voice_closes_before_delivery() {");
  ("src/chatwidget/realtime_tests/speech_recovery.rs", 277, "tokio::test", "#[tokio::test]", "async fn pending_voice_answers_stay_bounded_without_restoring_old_inputs() {");
  ("src/chatwidget/realtime_tests/speech_recovery.rs", 351, "tokio::test", "#[tokio::test]", "async fn delegated_analysis_never_enters_history_on_completion_overflow_or_stop() {");
  ("src/chatwidget/realtime_tests/speech_recovery.rs", 427, "tokio::test", "#[tokio::test]", "async fn delegated_reasoning_never_enters_live_history() {");
  ("src/chatwidget/realtime_tests/speech_recovery.rs", 597, "tokio::test", "#[tokio::test]", "async fn answer_exceeding_speech_budget_is_shown_in_full_instead() {");
  ("src/chatwidget/realtime_tests/speech_recovery.rs", 650, "tokio::test", "#[tokio::test]", "async fn oversized_delegated_answer_remains_in_normal_history() {");
  ("src/chatwidget/realtime_tests/speech_recovery.rs", 685, "tokio::test", "#[tokio::test]", "async fn final_item_that_grows_after_completion_is_not_queued_without_recovery() {");
  ("src/chatwidget/realtime_tests/speech_recovery.rs", 727, "tokio::test", "#[tokio::test]", "async fn interrupted_voice_delegation_never_speaks_a_completed_item() {");
  ("src/chatwidget/realtime_tests/speech_recovery.rs", 752, "tokio::test", "#[tokio::test]", "async fn replay_projects_the_delegated_request_without_internal_xml() {");
  ("src/chatwidget/realtime_tests/speech_recovery.rs", 777, "tokio::test", "#[tokio::test]", "async fn locally_typed_delegation_shaped_text_keeps_its_normal_answer() {");
  ("src/chatwidget/realtime_tests/speech_recovery.rs", 811, "tokio::test", "#[tokio::test]", "async fn new_user_input_invalidates_already_queued_voice_speech() {");
  ("src/chatwidget/realtime_tests/transcripts.rs", 12, "tokio::test", "#[tokio::test]", "async fn interleaved_transcripts_keep_interrupted_speech_suppressed() {");
  ("src/chatwidget/realtime_tests/transcripts.rs", 41, "tokio::test", "#[tokio::test]", "async fn delayed_user_transcript_suppresses_old_audio_after_microphone_mute() {");
  ("src/chatwidget/realtime_tests/transcripts.rs", 59, "tokio::test", "#[tokio::test]", "async fn interleaved_transcripts_do_not_discard_the_interrupting_request() {");
  ("src/chatwidget/realtime_tests/transcripts.rs", 100, "tokio::test", "#[tokio::test]", "async fn completed_user_transcript_keeps_the_old_assistant_turn_suppressed() {");
  ("src/chatwidget/realtime_tests/transcripts.rs", 121, "tokio::test", "#[tokio::test]", "async fn final_only_assistant_transcript_cannot_release_an_interruption() {");
  ("src/chatwidget/realtime_tests/transcripts.rs", 138, "tokio::test", "#[tokio::test]", "async fn transcript_deltas_track_the_current_speaker() {");
  ("src/chatwidget/realtime_tests/transcripts.rs", 195, "tokio::test", "#[tokio::test]", "async fn reduced_motion_keeps_user_transcripts_hidden_until_finalized() {");
  ("src/chatwidget/realtime_tests/transcripts.rs", 224, "tokio::test", "#[tokio::test]", "async fn unexpected_voice_close_preserves_partial_transcripts_once() {");
  ("src/chatwidget/realtime_tests/transcripts.rs", 256, "tokio::test", "#[tokio::test]", "async fn interleaved_partial_transcripts_survive_voice_close() {");
  ("src/chatwidget/realtime_tests/transcripts.rs", 285, "tokio::test", "#[tokio::test]", "async fn interleaved_partials_transfer_once_on_thread_switch() {");
  ("src/chatwidget/realtime_tests/transcripts.rs", 302, "tokio::test", "#[tokio::test]", "async fn intentional_stop_preserves_both_interleaved_partials_once() {");
  ("src/chatwidget/realtime_tests/transcripts.rs", 329, "tokio::test", "#[tokio::test]", "async fn stopping_voice_keeps_the_complete_late_final_caption() {");
  ("src/chatwidget/realtime_tests/transcripts.rs", 360, "tokio::test", "#[tokio::test]", "async fn separate_late_finals_with_a_shared_prefix_keep_both_full_captions() {");
  ("src/chatwidget/realtime_tests/transcripts.rs", 384, "tokio::test", "#[tokio::test]", "async fn direct_reset_preserves_both_partial_speakers_for_replay() {");
  ("src/chatwidget/realtime_tests/transcripts.rs", 422, "tokio::test", "#[tokio::test]", "async fn stopping_voice_preserves_the_live_transcript_once() {");
  ("src/chatwidget/realtime_tests/transcripts.rs", 476, "tokio::test", "#[tokio::test]", "async fn transcript_completion_waits_for_normal_agent_stream_consolidation() {");
  ("src/chatwidget/realtime_tests/transcripts.rs", 526, "tokio::test", "#[tokio::test]", "async fn transcript_handoff_moves_deferred_repeats_and_partial_once() {");
  ("src/chatwidget/realtime_tests/transcripts.rs", 578, "tokio::test", "#[tokio::test]", "async fn dropped_deferred_captions_do_not_return_on_thread_replacement() {");
  ("src/chatwidget/realtime_tests/transcripts.rs", 603, "tokio::test", "#[tokio::test]", "async fn transcripts_are_preserved_while_the_peer_is_connecting() {");
  ("src/chatwidget/realtime_tests/transcripts.rs", 640, "tokio::test", "#[tokio::test]", "async fn transcript_deltas_keep_a_bounded_utf8_suffix() {");
  ("src/chatwidget/realtime_tests/transcripts.rs", 654, "tokio::test", "#[tokio::test]", "async fn completed_transcript_is_added_to_history_and_clears_the_caption() {");
  ("src/chatwidget/realtime_tests/transcripts.rs", 685, "tokio::test", "#[tokio::test]", "async fn completed_transcript_preserves_the_other_speakers_caption() {");
  ("src/chatwidget/realtime_tests/transcripts.rs", 702, "tokio::test", "#[tokio::test]", "async fn live_voice_split_flap_animates_without_changing_final_history() {");
  ("src/chatwidget/realtime_tests/transcripts.rs", 735, "tokio::test", "#[tokio::test]", "async fn spoken_user_transcript_preserves_red_chevron_and_canonical_history() {");
  ("src/chatwidget/realtime_tests/transcripts.rs", 775, "tokio::test", "#[tokio::test]", "async fn quiet_voice_turns_accept_audio_before_assistant_captions() {");
  ("src/chatwidget/realtime_tests/transcripts.rs", 798, "tokio::test", "#[tokio::test]", "async fn new_voice_turn_interrupts_uncaptioned_queued_speech() {");
  ("src/chatwidget/realtime_tests/transcripts.rs", 829, "tokio::test", "#[tokio::test]", "async fn completed_user_caption_stays_visible_until_history_commit() {");
  ("src/chatwidget/realtime_tests/transcripts.rs", 871, "tokio::test", "#[tokio::test]", "async fn animated_interleaved_captions_keep_settled_words_visible() {");
  ("src/chatwidget/realtime_tests/transcripts.rs", 927, "tokio::test", "#[tokio::test]", "async fn empty_interleaved_caption_completion_invalidates_overlay() {");
  ("src/chatwidget/realtime_tests.rs", 4, "path", "#[path = \"realtime/recording_controls_tests.rs\"]", "mod recording_controls_tests;");
  ("src/chatwidget/realtime_tests.rs", 6, "path", "#[path = \"realtime/session_metrics_tests.rs\"]", "mod session_metrics_tests;");
  ("src/chatwidget/realtime_tests.rs", 168, "path", "#[path = \"realtime_tests/caption_replay.rs\"]", "mod caption_replay;");
  ("src/chatwidget/realtime_tests.rs", 170, "path", "#[path = \"realtime_tests/handoff_privacy.rs\"]", "mod handoff_privacy;");
  ("src/chatwidget/realtime_tests.rs", 172, "path", "#[path = \"realtime_tests/handoffs.rs\"]", "mod handoffs;");
  ("src/chatwidget/realtime_tests.rs", 174, "path", "#[path = \"realtime_tests/lifecycle.rs\"]", "mod lifecycle;");
  ("src/chatwidget/realtime_tests.rs", 176, "path", "#[path = \"realtime_tests/speech_recovery.rs\"]", "mod speech_recovery;");
  ("src/chatwidget/realtime_tests.rs", 178, "path", "#[path = \"realtime_tests/transcripts.rs\"]", "mod transcripts;");
  ("src/chatwidget/reasoning_shortcuts.rs", 194, "cfg", "#[cfg(test)]", "mod tests {");
  ("src/chatwidget/reasoning_shortcuts.rs", 199, "test", "#[test]", "fn next_reasoning_effort_raises_from_default_anchor() {");
  ("src/chatwidget/reasoning_shortcuts.rs", 218, "test", "#[test]", "fn next_reasoning_effort_lowers_from_default_anchor() {");
  ("src/chatwidget/reasoning_shortcuts.rs", 236, "test", "#[test]", "fn next_reasoning_effort_does_not_infer_position_for_unsupported_current() {");
  ("src/chatwidget/reasoning_shortcuts.rs", 257, "test", "#[test]", "fn next_reasoning_effort_uses_advertised_order_for_custom_levels() {");
  ("src/chatwidget/reasoning_shortcuts.rs", 286, "test", "#[test]", "fn next_reasoning_effort_clamps_at_bounds() {");
  ("src/chatwidget/reasoning_shortcuts.rs", 312, "test", "#[test]", "fn next_reasoning_effort_single_option_is_noop() {");
  ("src/chatwidget/rendering.rs", 530, "cfg", "#[cfg(test)]", "pub(crate) fn active_cell_display_hyperlink_lines(");
  ("src/chatwidget/rendering.rs", 697, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/chatwidget/rendering.rs", 698, "path", "#[path = \"rendering_tests.rs\"]", "mod tests;");
  ("src/chatwidget/rendering_tests.rs", 8, "derive", "#[derive(Debug)]", "struct CountingHistoryCell {");
  ("src/chatwidget/rendering_tests.rs", 78, "tokio::test", "#[tokio::test]", "async fn owned_bottom_pane_preserves_draft_cursor_and_read_only_notice() {");
  ("src/chatwidget/rendering_tests.rs", 112, "derive", "#[derive(Debug)]", "struct PresentationCell(&'static str);");
  ("src/chatwidget/rendering_tests.rs", 129, "tokio::test", "#[tokio::test]", "async fn owned_live_history_keeps_all_sources_in_each_presentation() {");
  ("src/chatwidget/rendering_tests.rs", 231, "tokio::test", "#[tokio::test]", "async fn external_writer_view_shows_notice_instead_of_composer() {");
  ("src/chatwidget/rendering_tests.rs", 267, "tokio::test", "#[tokio::test]", "async fn external_writer_fork_progress_restores_the_previous_view() {");
  ("src/chatwidget/rendering_tests.rs", 296, "tokio::test", "#[tokio::test]", "async fn external_writer_notice_uses_current_transcript_shortcut() {");
  ("src/chatwidget/rendering_tests.rs", 310, "test", "#[test]", "fn active_transcript_preserves_clipped_markdown_hyperlinks() {");
  ("src/chatwidget/rendering_tests.rs", 380, "tokio::test", "#[tokio::test]", "async fn initial_session_header_starts_at_the_top_of_the_viewport() {");
  ("src/chatwidget/rendering_tests.rs", 410, "tokio::test", "#[tokio::test]", "async fn active_cell_layout_reuses_heights_without_freezing_animation() {");
  ("src/chatwidget/rendering_tests.rs", 433, "tokio::test", "#[tokio::test]", "async fn active_cell_layout_preserves_custom_height_and_bottom_scroll() {");
  ("src/chatwidget/rendering_tests.rs", 466, "tokio::test", "#[tokio::test]", "async fn active_cell_layout_invalidates_width_revision_mode_theme_and_identity() {");
  ("src/chatwidget/rendering_tests.rs", 510, "tokio::test", "#[tokio::test]", "async fn externally_mutable_active_cells_bypass_persistent_layout_cache() {");
  ("src/chatwidget/rendering_tests.rs", 525, "tokio::test", "#[tokio::test]", "async fn removing_active_cell_invalidates_layout_before_reusing_its_identity() {");
  ("src/chatwidget/rendering_tests.rs", 547, "tokio::test", "#[tokio::test]", "async fn external_writer_notice_offers_command_center() {");
  ("src/chatwidget/rendering_tests.rs", 557, "tokio::test", "#[tokio::test]", "async fn provider_error_preserves_draft_and_survives_thread_navigation() {");
  ("src/chatwidget/settings.rs", 116, "cfg", "#[cfg(test)]", "pub(crate) fn set_permission_profile_with_active_profile(");
  ("src/chatwidget/settings.rs", 509, "cfg", "#[cfg(test)]", "pub(crate) fn active_collaboration_mode_kind(&self) -> ModeKind {");
  ("src/chatwidget/skills.rs", 428, "cfg", "#[cfg(test)]", "mod tests {");
  ("src/chatwidget/skills.rs", 453, "test", "#[test]", "fn question_quotes_are_inert_but_answers_can_still_mention_skills() {");
  ("src/chatwidget/skills.rs", 465, "test", "#[test]", "fn question_mentions_cannot_cross_answers_or_come_from_a_title() {");
  ("src/chatwidget/skills.rs", 479, "test", "#[test]", "fn find_app_mentions_requires_accessible_enabled_apps_for_slugs() {");
  ("src/chatwidget/skills.rs", 500, "test", "#[test]", "fn find_app_mentions_requires_accessible_enabled_apps_for_bound_paths() {");
  ("src/chatwidget/slash_command_args.rs", 162, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/chatwidget/slash_command_args.rs", 163, "path", "#[path = \"slash_command_args_tests.rs\"]", "mod tests;");
  ("src/chatwidget/slash_command_args_tests.rs", 4, "test", "#[test]", "fn parses_positional_values_switches_and_quoted_arguments() {");
  ("src/chatwidget/slash_command_args_tests.rs", 43, "test", "#[test]", "fn rejects_invalid_named_arguments() {");
  ("src/chatwidget/status_state.rs", 161, "cfg", "#[cfg(test)]", "mod tests {");
  ("src/chatwidget/status_state.rs", 167, "test", "#[test]", "fn guardian_status_aggregates_parallel_reviews() {");
  ("src/chatwidget/status_state.rs", 183, "test", "#[test]", "fn retry_status_header_is_taken_once() {");
  ("src/chatwidget/statusline_contract_tests.rs", 1, "cfg", "#![cfg(test)]", "//! Check the installed authoring reference against the Rust types.");
  ("src/chatwidget/statusline_contract_tests.rs", 16, "test", "#[test]", "fn ui_extensions_reference_in_statusline_skill() -> color_eyre::Result<()> {");
  ("src/chatwidget/statusline_reader.rs", 399, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/chatwidget/statusline_reader.rs", 400, "path", "#[path = \"statusline_reader_tests.rs\"]", "mod tests;");
  ("src/chatwidget/statusline_reader_tests.rs", 1, "cfg", "#![cfg(test)]", "//! Exercise the MCP response envelope and the displayed footer\xe2\x80\x99s refresh lifecycle.");
  ("src/chatwidget/statusline_reader_tests.rs", 28, "test", "#[test]", "fn statusline_resource_requires_one_matching_json_text_item() {");
  ("src/chatwidget/statusline_reader_tests.rs", 77, "tokio::test", "#[tokio::test]", "async fn custom_statusline_requests_headline_and_billing_with_no_native_items() {");
  ("src/chatwidget/statusline_reader_tests.rs", 103, "tokio::test", "#[tokio::test]", "async fn statusline_reader_waits_for_the_displayed_thread_and_keeps_its_result() {");
  ("src/chatwidget/statusline_reader_tests.rs", 359, "tokio::test", "#[tokio::test(start_paused = true)]", "async fn statusline_debounces_changed_input_and_refreshes_unchanged_input() {");
  ("src/chatwidget/statusline_reader_tests.rs", 402, "tokio::test", "#[tokio::test(start_paused = true)]", "async fn statusline_invalid_content_stops_immediately() {");
  ("src/chatwidget/statusline_reader_tests.rs", 427, "tokio::test", "#[tokio::test(start_paused = true)]", "async fn statusline_transport_error_stops_immediately() {");
  ("src/chatwidget/statusline_reader_tests.rs", 450, "tokio::test", "#[tokio::test(start_paused = true)]", "async fn statusline_retries_server_errors_with_the_latest_input() {");
  ("src/chatwidget/statusline_reader_tests.rs", 482, "tokio::test", "#[tokio::test(start_paused = true)]", "async fn statusline_returning_to_a_thread_fetches_fresh_state_and_discards_its_old_reply() {");
  ("src/chatwidget/statusline_reader_tests.rs", 518, "tokio::test", "#[tokio::test(start_paused = true)]", "async fn statusline_deadline_wins_when_a_late_reply_is_already_queued() {");
  ("src/chatwidget/statusline_reader_tests.rs", 535, "tokio::test", "#[tokio::test(start_paused = true)]", "async fn statusline_hung_read_is_not_retried_while_outstanding() {");
  ("src/chatwidget/statusline_reader_tests.rs", 559, "tokio::test", "#[tokio::test(start_paused = true)]", "async fn statusline_timeouts_retry_after_late_replies_during_backoff() {");
  ("src/chatwidget/statusline_reader_tests.rs", 598, "tokio::test", "#[tokio::test(start_paused = true)]", "async fn statusline_startup_timeout_stops_before_the_first_read() {");
  ("src/chatwidget/statusline_reader_tests.rs", 624, "tokio::test", "#[tokio::test(start_paused = true)]", "async fn statusline_hung_retry_reports_the_remaining_startup_deadline() {");
  ("src/chatwidget/statusline_reader_tests.rs", 651, "tokio::test", "#[tokio::test(start_paused = true)]", "async fn statusline_uses_builtin_in_cloud_and_resumes_the_saved_provider_on_return() {");
  ("src/chatwidget/statusline_reader_tests.rs", 678, "tokio::test", "#[tokio::test(start_paused = true)]", "async fn statusline_changing_provider_or_reconnecting_discards_the_previous_read() {");
  ("src/chatwidget/statusline_reader_tests.rs", 736, "tokio::test", "#[tokio::test(start_paused = true)]", "async fn statusline_explicit_reselection_restarts_a_failed_reader() {");
  ("src/chatwidget/statusline_state/account.rs", 9, "cfg_attr", "#[cfg_attr(test, derive(ts_rs::TS), ts(export_to = \"statusline.d.ts\"))]", "pub(super) struct Account {");
  ("src/chatwidget/statusline_state/account.rs", 13, "cfg_attr", "#[cfg_attr(test, ts(optional))]", "workspace: Option<Workspace>,");
  ("src/chatwidget/statusline_state/account.rs", 18, "cfg_attr", "#[cfg_attr( test, derive(ts_rs::TS), ts(export_to = \"statusline.d.ts\", rename = \"AccountWorkspace\") )]", "struct Workspace {");
  ("src/chatwidget/statusline_state/account.rs", 28, "cfg_attr", "#[cfg_attr( test, derive(ts_rs::TS), ts(export_to = \"statusline.d.ts\", rename = \"RateLimitSnapshot\") )]", "struct RateLimit {");
  ("src/chatwidget/statusline_state/account.rs", 36, "cfg_attr", "#[cfg_attr(test, ts(type = \"RateLimitWindow | null\"))]", "primary_limit: Option<RateLimitWindow>,");
  ("src/chatwidget/statusline_state/account.rs", 38, "cfg_attr", "#[cfg_attr(test, ts(type = \"RateLimitWindow | null\"))]", "secondary_limit: Option<RateLimitWindow>,");
  ("src/chatwidget/statusline_state/usage.rs", 8, "cfg_attr", "#[cfg_attr( test, derive(ts_rs::TS), ts(export_to = \"statusline.d.ts\", optional_fields) )]", "pub(super) struct Usage {");
  ("src/chatwidget/statusline_state/usage.rs", 22, "cfg_attr", "#[cfg_attr( test, derive(ts_rs::TS), ts(export_to = \"statusline.d.ts\", optional_fields) )]", "struct Cost {");
  ("src/chatwidget/statusline_state/usage.rs", 35, "cfg_attr", "#[cfg_attr( test, derive(ts_rs::TS), ts(export_to = \"statusline.d.ts\", optional_fields) )]", "struct Context {");
  ("src/chatwidget/statusline_state/usage.rs", 42, "cfg_attr", "#[cfg_attr(test, ts(as = \"Option<f64>\"))]", "context_window_size: Option<i64>,");
  ("src/chatwidget/statusline_state/usage.rs", 45, "cfg_attr", "#[cfg_attr(test, ts(as = \"Option<f64>\"))]", "used_tokens: Option<i64>,");
  ("src/chatwidget/statusline_state/usage.rs", 48, "cfg_attr", "#[cfg_attr(test, ts(as = \"Option<f64>\"))]", "used_percentage: Option<i64>,");
  ("src/chatwidget/statusline_state/usage.rs", 53, "cfg_attr", "#[cfg_attr( test, derive(ts_rs::TS), ts(export_to = \"statusline.d.ts\", rename = \"TokenUsage\") )]", "struct Counts {");
  ("src/chatwidget/statusline_state/usage.rs", 59, "cfg_attr", "#[cfg_attr(test, ts(type = \"number\"))]", "total_input_tokens: i64,");
  ("src/chatwidget/statusline_state/usage.rs", 61, "cfg_attr", "#[cfg_attr(test, ts(type = \"number\"))]", "cache_read_input_tokens: i64,");
  ("src/chatwidget/statusline_state/usage.rs", 63, "cfg_attr", "#[cfg_attr(test, ts(type = \"number\"))]", "cache_write_input_tokens: i64,");
  ("src/chatwidget/statusline_state/usage.rs", 65, "cfg_attr", "#[cfg_attr(test, ts(type = \"number\"))]", "other_input_tokens: i64,");
  ("src/chatwidget/statusline_state/usage.rs", 67, "cfg_attr", "#[cfg_attr(test, ts(type = \"number\"))]", "output_tokens: i64,");
  ("src/chatwidget/statusline_state.rs", 27, "cfg_attr", "#[cfg_attr(test, derive(ts_rs::TS), ts(export_to = \"statusline.d.ts\"))]", "pub(crate) struct StatuslineState {");
  ("src/chatwidget/statusline_state.rs", 36, "cfg_attr", "#[cfg_attr( test, derive(ts_rs::TS), ts(export_to = \"statusline.d.ts\", rename = \"App\") )]", "struct StatuslineStateApp {");
  ("src/chatwidget/statusline_state.rs", 44, "cfg_attr", "#[cfg_attr(test, ts(as = \"Option<u32>\", optional))]", "ui_extensions_version: u32,");
  ("src/chatwidget/statusline_state.rs", 50, "cfg_attr", "#[cfg_attr( test, derive(ts_rs::TS), ts(export_to = \"statusline.d.ts\", rename = \"Config\") )]", "struct StatuslineStateConfig {");
  ("src/chatwidget/statusline_state.rs", 56, "cfg_attr", "#[cfg_attr(test, ts(type = \"StatuslineItemId[]\"))]", "statusline_items: Vec<StatusLineItem>,");
  ("src/chatwidget/statusline_state.rs", 59, "cfg_attr", "#[cfg_attr(test, ts(optional))]", "profile: Option<String>,");
  ("src/chatwidget/statusline_state.rs", 64, "cfg_attr", "#[cfg_attr( test, derive(ts_rs::TS), ts(export_to = \"statusline.d.ts\", rename = \"Thread\") )]", "struct StatuslineStateThread {");
  ("src/chatwidget/statusline_state.rs", 70, "cfg_attr", "#[cfg_attr(test, ts(inline))]", "id: codex_protocol::ThreadId,");
  ("src/chatwidget/statusline_state.rs", 78, "cfg_attr", "#[cfg_attr(test, ts(optional))]", "approval: Option<StatuslineStateApproval>,");
  ("src/chatwidget/statusline_state.rs", 81, "cfg_attr", "#[cfg_attr(test, ts(optional))]", "permissions: Option<StatuslineStatePermissions>,");
  ("src/chatwidget/statusline_state.rs", 86, "cfg_attr", "#[cfg_attr( test, derive(ts_rs::TS), ts(export_to = \"statusline.d.ts\", rename = \"Workspace\") )]", "struct StatuslineStateWorkspace {");
  ("src/chatwidget/statusline_state.rs", 92, "cfg_attr", "#[cfg_attr(test, ts(inline))]", "cwd: codex_utils_path_uri::LegacyAppPathString,");
  ("src/chatwidget/statusline_state.rs", 97, "cfg_attr", "#[cfg_attr( test, derive(ts_rs::TS), ts(export_to = \"statusline.d.ts\", rename = \"Agent\") )]", "struct StatuslineStateAgent {");
  ("src/chatwidget/statusline_state.rs", 108, "cfg_attr", "#[cfg_attr( test, derive(ts_rs::TS), ts(export_to = \"statusline.d.ts\", rename = \"RunState\") )]", "pub(super) enum StatuslineStateRunState {");
  ("src/chatwidget/statusline_state.rs", 122, "cfg_attr", "#[cfg_attr( test, derive(ts_rs::TS), ts(export_to = \"statusline.d.ts\", rename = \"Model\", optional_fields) )]", "struct StatuslineStateModel {");
  ("src/chatwidget/statusline_state.rs", 129, "cfg_attr", "#[cfg_attr(test, ts(inline))]", "access_program: Option<CyberAccessProgram>,");
  ("src/chatwidget/statusline_state.rs", 136, "cfg_attr", "#[cfg_attr(test, ts(inline))]", "reasoning_level: Option<ReasoningEffort>,");
  ("src/chatwidget/statusline_state.rs", 145, "cfg_attr", "#[cfg_attr( test, derive(ts_rs::TS), ts(export_to = \"statusline.d.ts\", rename = \"Approval\") )]", "struct StatuslineStateApproval {");
  ("src/chatwidget/statusline_state.rs", 157, "cfg_attr", "#[cfg_attr( test, derive(ts_rs::TS), ts(export_to = \"statusline.d.ts\", rename = \"ApprovalPolicy\") )]", "enum StatuslineStateApprovalPolicy {");
  ("src/chatwidget/statusline_state.rs", 171, "cfg_attr", "#[cfg_attr( test, derive(ts_rs::TS), ts(export_to = \"statusline.d.ts\", rename = \"ApprovalReviewer\") )]", "enum StatuslineStateApprovalReviewer {");
  ("src/chatwidget/statusline_state.rs", 182, "cfg_attr", "#[cfg_attr( test, derive(ts_rs::TS), ts(export_to = \"statusline.d.ts\", rename = \"Permissions\") )]", "struct StatuslineStatePermissions {");
  ("src/chatwidget/statusline_state.rs", 190, "cfg_attr", "#[cfg_attr(test, ts(optional))]", "profile_id: Option<String>,");
  ("src/chatwidget/statusline_state.rs", 198, "cfg_attr", "#[cfg_attr( test, derive(ts_rs::TS), ts(export_to = \"statusline.d.ts\", rename = \"Enforcement\") )]", "enum StatuslineStateEnforcement {");
  ("src/chatwidget/statusline_state.rs", 206, "cfg_attr", "#[cfg_attr(test, ts(inline))]", "network: NetworkSandboxPolicy,");
  ("src/chatwidget/statusline_state.rs", 211, "cfg_attr", "#[cfg_attr(test, ts(inline))]", "network: NetworkSandboxPolicy,");
  ("src/chatwidget/statusline_state.rs", 218, "cfg_attr", "#[cfg_attr( test, derive(ts_rs::TS), ts(export_to = \"statusline.d.ts\", rename = \"FileSystem\") )]", "enum StatuslineStateFileSystem {");
  ("src/chatwidget/statusline_state.rs", 394, "cfg", "#[cfg(test)]", "mod contract_tests;");
  ("src/chatwidget/statusline_state.rs", 395, "path", "#[path = \"statusline_contract_tests.rs\"]", "mod contract_tests;");
  ("src/chatwidget/tests/app_server.rs", 90, "tokio::test", "#[tokio::test]", "async fn session_header_uses_catalog_display_name_without_changing_model() {");
  ("src/chatwidget/tests/app_server.rs", 124, "tokio::test", "#[tokio::test]", "async fn permission_status_follows_the_displayed_thread() {");
  ("src/chatwidget/tests/app_server.rs", 172, "tokio::test", "#[tokio::test]", "async fn session_and_settings_sync_server_provider_id() {");
  ("src/chatwidget/tests/app_server.rs", 349, "tokio::test", "#[tokio::test]", "async fn safety_buffering_offers_one_retry_with_app_wording() {");
  ("src/chatwidget/tests/app_server.rs", 434, "tokio::test", "#[tokio::test]", "async fn safety_buffering_retry_confirmation_can_keep_waiting() {");
  ("src/chatwidget/tests/app_server.rs", 460, "tokio::test", "#[tokio::test]", "async fn safety_buffering_retry_confirmation_closes_when_turn_completes() {");
  ("src/chatwidget/tests/app_server.rs", 488, "tokio::test", "#[tokio::test]", "async fn safety_buffering_retry_does_not_enable_daybreak() {");
  ("src/chatwidget/tests/app_server.rs", 525, "tokio::test", "#[tokio::test]", "async fn safety_buffering_does_not_offer_retry_in_side_conversation() {");
  ("src/chatwidget/tests/app_server.rs", 544, "tokio::test", "#[tokio::test]", "async fn safety_buffering_retry_confirmation_closes_when_response_starts() {");
  ]

(* ---- attribute effect semantics for this chunk ---- *)

let count_head head =
  List.length
    (List.filter (fun (_, _, h, _, _) -> h = head) embodied_entries)

(* Test harness: #[test] versus #[tokio::test], the tokio
   runtime arguments (sixteen start_paused timers, no
   multi_thread in this chunk), and the harness fn names
   in source order. *)
let harness_kinds =
  List.filter_map
    (fun (_, _, head, attr, _) ->
      if head <> "test" && head <> "tokio::test" then None
      else
        match A.classify attr with
        | A.Test_harness (kind, _) -> Some kind
        | _ -> None)
    embodied_entries

let tokio_runtime_args =
  List.filter_map
    (fun (_, _, head, attr, _) ->
      if head <> "tokio::test" then None
      else
        match A.classify attr with
        | A.Test_harness (_, args) -> args
        | _ -> None)
    embodied_entries

let harness_fn_name target =
  let target = A.trim target in
  let target =
    if A.starts_with "async fn " target then
      String.sub target 9 (String.length target - 9)
    else if A.starts_with "fn " target then
      String.sub target 3 (String.length target - 3)
    else target
  in
  match String.index_opt target '(' with
  | Some i -> String.sub target 0 i
  | None -> target

let harness_fn_names =
  List.filter_map
    (fun (_, _, head, _, target) ->
      if head = "test" || head = "tokio::test"
      then Some (harness_fn_name target)
      else None)
    embodied_entries

(* cfg gates: five inner #![cfg(test)] file gates and 60
   outer cfg(test) module / helper gates, plus the
   platform gates (target_os linux 3, not(windows) 1,
   windows 1). *)
let cfg_gate_exprs =
  List.filter_map
    (fun (_, _, head, attr, _) ->
      if head <> "cfg" then None
      else
        match A.classify attr with
        | A.Cfg_gate expr -> Some expr
        | _ -> None)
    embodied_entries

let count_cfg_expr expr =
  List.length (List.filter (fun e -> e = expr) cfg_gate_exprs)

let inner_cfg_count =
  List.length
    (List.filter
       (fun (_, _, head, attr, _) ->
         head = "cfg" && A.starts_with "#![" attr)
       embodied_entries)

(* #[path = ".."] test-module redirects, in source order:
   the bottom_pane picker / textarea test tables, then
   the chatwidget realtime and statusline test modules. *)
let path_redirects =
  List.filter_map
    (fun (_, _, head, attr, _) ->
      if head <> "path" then None
      else
        match A.classify attr with
        | A.Path_redirect target -> Some target
        | _ -> None)
    embodied_entries

(* The 45 cfg_attr gates are all test-gated ts_rs
   TypeScript exports: the status-line accent enum plus
   the statusline_state account / usage / app / config /
   thread / workspace / agent / model / approval /
   permissions / enforcement / filesystem shapes, 22 of
   them deriving ts_rs::TS with an export_to .d.ts, the
   rest field-level ts(optional / inline / type / as)
   directives. *)
let cfg_attr_gates =
  List.filter_map
    (fun (_, _, head, attr, _) ->
      if head <> "cfg_attr" then None
      else
        match A.classify attr with
        | A.Cfg_attr_gate (cond, applied) -> Some (cond, applied)
        | _ -> None)
    embodied_entries

let contains_sub hay needle =
  let lh = String.length hay and ln = String.length needle in
  let rec go i =
    i + ln <= lh
    && (String.sub hay i ln = needle || go (i + 1))
  in
  ln = 0 || go 0

(* The three derive attributes are all Debug on test-local
   history cells (plain transcript, counting, presentation). *)
let derive_trait_lists =
  List.filter_map
    (fun (_, _, head, attr, _) ->
      if head <> "derive" then None
      else
        match A.classify attr with
        | A.Derive_traits traits -> Some traits
        | _ -> None)
    embodied_entries

let attribute_long_question_app_server_pin =
  List.length embodied_entries = 700
  && count_head "test" = 374
  && count_head "tokio::test" = 177
  && count_head "cfg" = 70 && count_head "cfg_attr" = 45
  && count_head "path" = 31 && count_head "derive" = 3
  && List.for_all
       (fun (_, _, _, attr, _) ->
         match A.classify attr with
         | A.Other_attribute _ -> false
         | _ -> true)
       embodied_entries
  && List.length harness_kinds = 551
  && List.length
       (List.filter (fun k -> k = "test") harness_kinds)
     = 374
  && List.length
       (List.filter (fun k -> k = "tokio::test") harness_kinds)
     = 177
  && tokio_runtime_args
     = List.init 16 (fun _ -> "start_paused = true")
  && List.length harness_fn_names = 551
  && List.hd harness_fn_names
     = "long_question_can_be_read_and_answered_in_a_short_terminal"
  && List.nth harness_fn_names 550
     = "safety_buffering_retry_confirmation_closes_when_response_starts"
  && List.length cfg_gate_exprs = 70
  && count_cfg_expr "test" = 65
  && count_cfg_expr "target_os = \"linux\"" = 3
  && count_cfg_expr "not(windows)" = 1
  && count_cfg_expr "windows" = 1
  && inner_cfg_count = 5
  && path_redirects = [ "selection_row_links_tests.rs";
       "selection_tabs_tests.rs"; "shortcut_overlay_tests.rs";
       "status_line_tests.rs"; "editing_tests.rs";
       "hyperlinks_tests.rs"; "mouse_tests.rs";
       "single_line_tests.rs"; "vim_commands_tests.rs";
       "wrapping_tests.rs"; "user_verification_tests.rs";
       "view_stack_tests.rs"; "voice_strip_tests.rs";
       "warnings_view_tests.rs"; "clipboard_tests.rs";
       "pets_tests.rs"; "realtime_tests.rs";
       "realtime_settings_tests.rs";
       "realtime_split_flap_tests.rs";
       "realtime/recording_controls_tests.rs";
       "realtime/session_metrics_tests.rs";
       "realtime_tests/caption_replay.rs";
       "realtime_tests/handoff_privacy.rs";
       "realtime_tests/handoffs.rs";
       "realtime_tests/lifecycle.rs";
       "realtime_tests/speech_recovery.rs";
       "realtime_tests/transcripts.rs"; "rendering_tests.rs";
       "slash_command_args_tests.rs";
       "statusline_reader_tests.rs";
       "statusline_contract_tests.rs" ]
  && List.length cfg_attr_gates = 45
  && List.for_all (fun (cond, _) -> cond = "test") cfg_attr_gates
  && List.length
       (List.filter
          (fun (_, applied) ->
            contains_sub applied "derive(ts_rs::TS)")
          cfg_attr_gates)
     = 22
  && List.length
       (List.filter
          (fun (_, applied) -> contains_sub applied "ts(export_to")
          cfg_attr_gates)
     = 22
  && snd (List.hd cfg_attr_gates)
     = "derive(ts_rs::TS), ts(export_to = \"ui-extensions.d.ts\", rename = \"StatusColor\")"
  && snd (List.nth cfg_attr_gates 44)
     = "derive(ts_rs::TS), ts(export_to = \"statusline.d.ts\", rename = \"FileSystem\")"
  && derive_trait_lists
     = [ [ "Debug" ]; [ "Debug" ]; [ "Debug" ] ]
  (* Production deviation fixed this round:
     onboarding/provider_setup.rs ProviderInput::value
     trims the editor text with Rust str::trim (Unicode
     White_Space) and returns None when empty after
     trimming; provider_input_value trimmed with OCaml
     String.trim (ASCII whitespace only), so an NBSP-only
     provider value was kept and NBSP / ideographic-space
     padding survived. *)
  && Codex_onboarding_auth_trust.provider_input_value
       (Codex_onboarding_auth_trust.provider_input_of "\194\160")
     = None
  && Codex_onboarding_auth_trust.provider_input_value
       (Codex_onboarding_auth_trust.provider_input_of
          "\227\128\128value\227\128\128")
     = Some "value"
  && Codex_onboarding_auth_trust.provider_input_value
       (Codex_onboarding_auth_trust.provider_input_of "  value  ")
     = Some "value"
