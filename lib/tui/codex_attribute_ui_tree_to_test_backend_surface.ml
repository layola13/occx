(* Attribute semantics surface: nineteenth and final
   embodied chunk of the attribute-occurrence census
   (completeness deepening round fifty-seven).
   Upstream codex-rs/tui at 52baeae.  This chunk takes
   the last 327 occurrences in path order after round
   fifty-six's ui_tree_tests.rs:1 #![cfg(test)]
   (ui_tree_tests.rs:14 #[test] .. tests/test_backend.rs:1
   #[path]; test 242, tokio::test 29, cfg 31, path 18,
   ignore 4, allow 2, derive 1), exhausting both
   remaining residual modules
   (table_detect_to_ui_tree_tests 58 -> 0 and
   ui_tree_tests_to_test_backend 269 -> 0), so the
   attribute-occurrence residual clears to zero of
   11,877.  Each entry carries source, line, head, full
   attribute text (whitespace-collapsed) and target
   line, moved verbatim out of the
   codex_attribute_residual_* registry.  The effect
   classifier in
   codex_attribute_activation_to_app_event_surface gives
   every embodied attribute its semantic effect
   (Test_harness with tokio runtime arguments, Cfg_gate,
   Path_redirect, Ignore_test, Allow_lint,
   Derive_traits).  ococ overlap: registry only, no
   replacement. *)

module A = Codex_attribute_activation_to_app_event_surface

type entry = string * int * string * string * string

let embodied_entries : entry list =
  [
  ("src/ui_tree_tests.rs", 14, "test", "#[test]", "fn ui_extensions_reference_matches_renderer() -> color_eyre::Result<()> {");
  ("src/ui_tree_tests.rs", 46, "test", "#[test]", "fn elements_round_trip_and_require_explicit_row_spacing() {");
  ("src/ui_tree_tests.rs", 73, "test", "#[test]", "fn code_accepts_inline_children_and_counts_them_toward_tree_limits() {");
  ("src/ui_tree_tests.rs", 103, "test", "#[test]", "fn inline_code_preserves_literal_spacing_and_wraps_in_the_text_flow() {");
  ("src/ui_tree_tests.rs", 114, "test", "#[test]", "fn prose_before_code_can_wrap_before_a_preserved_space() {");
  ("src/ui_tree_tests.rs", 126, "test", "#[test]", "fn punctuation_can_wrap_at_the_start_of_a_code_span() {");
  ("src/ui_tree_tests.rs", 134, "test", "#[test]", "fn literal_space_between_sibling_code_spans_can_start_a_line() {");
  ("src/ui_tree_tests.rs", 154, "test", "#[test]", "fn prose_after_code_keeps_one_separator_until_the_line_wraps() {");
  ("src/ui_tree_tests.rs", 167, "test", "#[test]", "fn inline_code_keeps_spaces_and_wraps_across_styled_arguments() {");
  ("src/ui_tree_tests.rs", 192, "test", "#[test]", "fn inline_code_uses_the_subdued_fallback_for_translucent_highlights() {");
  ("src/ui_tree_tests.rs", 219, "test", "#[test]", "fn preserved_text_keeps_spacing_across_inline_styles_and_wraps() {");
  ("src/ui_tree_tests.rs", 253, "test", "#[test]", "fn clamping_text_reserves_space_for_following_fields() {");
  ("src/ui_tree_tests.rs", 281, "test", "#[test]", "fn viewport_overflow_cannot_reclaim_padding_already_used_by_a_clamp() {");
  ("src/ui_tree_tests.rs", 299, "test", "#[test]", "fn clamped_link_keeps_whole_graphemes_and_an_unlinked_marker() {");
  ("src/ui_tree_tests.rs", 316, "test", "#[test]", "fn empty_horizontal_box_keeps_its_flex_slot_and_separates_text_blocks() {");
  ("src/ui_tree_tests.rs", 328, "test", "#[test]", "fn box_defaults_to_a_column_and_uses_row_options_in_row_direction() {");
  ("src/ui_tree_tests.rs", 358, "test", "#[test]", "fn wrapped_code_keeps_a_leading_hyphen_with_the_hash() {");
  ("src/ui_tree_tests.rs", 374, "test", "#[test]", "fn inline_code_wraps_at_spaces_then_graphemes_and_expands_tabs_on_each_line() {");
  ("src/ui_tree_tests.rs", 406, "test", "#[test]", "fn inline_code_uses_its_own_foreground_background_and_weight_inside_styled_links() {");
  ("src/ui_tree_tests.rs", 459, "test", "#[test]", "fn rejects_invalid_gaps_and_elements() {");
  ("src/ui_tree_tests.rs", 482, "test", "#[test]", "fn deserialization_checks_limits_across_the_whole_tree() {");
  ("src/ui_tree_tests.rs", 514, "test", "#[test]", "fn links_only_annotate_their_own_cells() {");
  ("src/ui_tree_tests.rs", 538, "test", "#[test]", "fn exactly_fitting_halfwidth_voiced_katakana_is_visible() {");
  ("src/ui_tree_tests.rs", 543, "test", "#[test]", "fn ellipsis_counts_toward_width_only_when_there_is_overflow() {");
  ("src/ui_tree_tests.rs", 553, "test", "#[test]", "fn zero_width_fragments_do_not_style_the_ellipsis_or_add_row_gaps() {");
  ("src/ui_tree_tests.rs", 585, "test", "#[test]", "fn single_line_view_marks_vertical_overflow() {");
  ("src/ui_tree_tests.rs", 596, "test", "#[test]", "fn directly_constructed_text_keeps_a_bounded_utf8_prefix() {");
  ("src/ui_tree_tests.rs", 606, "test", "#[test]", "fn text_and_row_share_the_color_contract() {");
  ("src/ui_tree_tests.rs", 647, "test", "#[test]", "fn inline_modifiers_and_row_surfaces_follow_the_tree() {");
  ("src/ui_tree_tests.rs", 684, "test", "#[test]", "fn hex_colors_use_the_terminal_palette_for_both_channels() {");
  ("src/ui_tree_tests.rs", 723, "test", "#[test]", "fn semantic_colors_follow_the_theme_and_terminal() {");
  ("src/ui_tree_tests.rs", 820, "test", "#[test]", "fn terminal_commands_are_sanitized_within_each_string() {");
  ("src/ui_tree_tests.rs", 833, "test", "#[test]", "fn split_graphemes_use_the_first_style_and_require_unanimous_links() {");
  ("src/ui_tree_tests.rs", 872, "test", "#[test]", "fn collapsed_space_keeps_the_first_whitespace_owners_link() {");
  ("src/ui_tree_tests.rs", 918, "test", "#[test]", "fn measures_viewport_sizes_in_cells() {");
  ("src/ui_tree_tests.rs", 929, "test", "#[test]", "fn row_gap_separates_wrapped_items_only() {");
  ("src/ui_tree_tests.rs", 956, "test", "#[test]", "fn wrapped_gap_preserves_the_nested_row_background() {");
  ("src/ui_tree_tests.rs", 976, "test", "#[test]", "fn clipped_row_gaps_only_mark_overflow_when_content_is_hidden() {");
  ("src/ui_tree_tests.rs", 993, "test", "#[test]", "fn col_stacks_rows_after_wrapping_and_skips_absent_children() {");
  ("src/ui_tree_tests.rs", 1017, "test", "#[test]", "fn col_groups_bare_strings_and_counts_empty_elements_in_its_gaps() {");
  ("src/ui_tree_tests.rs", 1039, "test", "#[test]", "fn col_skips_whitespace_only_anonymous_items_and_keeps_authored_breaks() {");
  ("src/ui_tree_tests.rs", 1063, "test", "#[test]", "fn col_interrupts_inline_flow_even_when_empty() {");
  ("src/ui_tree_tests.rs", 1089, "test", "#[test]", "fn wrapping_rows_reserve_a_gap_on_each_side_of_an_empty_column() {");
  ("src/ui_tree_tests.rs", 1106, "test", "#[test]", "fn col_inside_a_row_wraps_within_its_assigned_width() {");
  ("src/ui_tree_tests.rs", 1122, "test", "#[test]", "fn whitespace_collapses_across_styled_leaves() {");
  ("src/ui_tree_tests.rs", 1134, "test", "#[test]", "fn reads_named_row_layout_props() {");
  ("src/ui_tree_tests.rs", 1155, "test", "#[test]", "fn between_keeps_statusline_groups_at_opposite_edges_when_resized() {");
  ("src/ui_tree_tests.rs", 1175, "test", "#[test]", "fn center_and_end_align_each_wrapped_line_with_its_requested_gap() {");
  ("src/ui_tree_tests.rs", 1201, "test", "#[test]", "fn end_alignment_uses_spare_padding_for_vertical_overflow() {");
  ("src/ui_tree_tests.rs", 1216, "test", "#[test]", "fn center_and_end_place_consecutive_strings_as_one_item() {");
  ("src/ui_tree_tests.rs", 1228, "test", "#[test]", "fn aligned_rows_pad_visible_content_and_keep_link_targets_on_their_text() {");
  ("src/ui_tree_tests.rs", 1257, "test", "#[test]", "fn offscreen_blank_lines_count_toward_the_height_of_a_nested_row() {");
  ("src/ui_tree_tests.rs", 1272, "test", "#[test]", "fn nested_aligned_rows_leave_authored_blank_lines_unpainted() {");
  ("src/ui_tree_tests.rs", 1300, "test", "#[test]", "fn start_and_between_keep_their_gaps_before_blank_children() {");
  ("src/ui_tree_tests.rs", 1319, "test", "#[test]", "fn a_link_around_an_aligned_row_keeps_its_padding_unlinked() {");
  ("src/ui_tree_tests.rs", 1347, "test", "#[test]", "fn between_distributes_indivisible_cells_on_each_wrapped_line() {");
  ("src/ui_tree_tests.rs", 1360, "test", "#[test]", "fn rows_group_adjacent_strings_with_or_without_explicit_justification() {");
  ("src/ui_tree_tests.rs", 1372, "test", "#[test]", "fn between_matches_web_for_root_and_nested_rows() {");
  ("src/ui_tree_tests.rs", 1397, "test", "#[test]", "fn between_rounds_each_fractional_position_to_the_nearest_cell() {");
  ("src/ui_tree_tests.rs", 1405, "test", "#[test]", "fn wrapped_link_offsets_follow_each_row_and_stop_before_clipping() {");
  ("src/ui_tree_tests.rs", 1426, "test", "#[test]", "fn styled_text_wraps_in_the_space_its_nowrap_row_assigns() {");
  ("src/ui_tree_tests.rs", 1446, "test", "#[test]", "fn shrinking_a_hyphenated_word_reserves_the_siblings_column() {");
  ("src/ui_tree_tests.rs", 1456, "test", "#[test]", "fn wrapping_row_moves_a_hash_and_nonbreaking_pr_label_together() {");
  ("src/ui_tree_tests.rs", 1484, "test", "#[test]", "fn authored_line_breaks_and_collapsed_whitespace_preserve_styles_and_links() {");
  ("src/ui_tree_tests.rs", 1514, "test", "#[test]", "fn earlier_sibling_grows_after_reserving_the_later_siblings_minimum() {");
  ("src/ui_tree_tests.rs", 1525, "test", "#[test]", "fn width_fitting_respects_word_hyphens_across_styles() {");
  ("src/ui_tree_tests.rs", 1539, "test", "#[test]", "fn blank_nested_row_keeps_its_height_without_displacing_a_wide_sibling() {");
  ("src/ui_tree_tests.rs", 1558, "test", "#[test]", "fn clamped_word_shrinks_to_keep_its_sibling_visible() {");
  ("src/ui_tree_tests.rs", 1568, "test", "#[test]", "fn blank_clamp_keeps_its_sibling_end_aligned_without_a_marker() {");
  ("src/ui_tree_tests.rs", 1579, "test", "#[test]", "fn clamped_blank_text_keeps_its_height_in_a_zero_width_slot() {");
  ("src/ui_tree_tests.rs", 1590, "test", "#[test]", "fn spacer_only_wrapping_row_stays_in_its_zero_width_slot() {");
  ("src/ui_tree_tests.rs", 1604, "test", "#[test]", "fn trailing_gap_keeps_the_aligned_glyph_at_the_viewport_edge() {");
  ("src/ui_tree_tests.rs", 1618, "test", "#[test]", "fn blank_wrapped_band_keeps_spacer_padding_for_clipping() {");
  ("src/ui_tree_tests.rs", 1630, "test", "#[test]", "fn a_blank_nested_gap_retains_its_inline_code_surface() {");
  ("src/ui_tree_tests.rs", 1655, "test", "#[test]", "fn stretched_wrapped_band_fills_the_last_background_cell() {");
  ("src/ui_tree_tests.rs", 1669, "test", "#[test]", "fn a_blank_nested_gap_does_not_shift_text_when_clipped() {");
  ("src/ui_tree_tests.rs", 1684, "test", "#[test]", "fn nested_row_background_fills_blank_lines_independently_of_siblings() {");
  ("src/ui_tree_tests.rs", 1721, "test", "#[test]", "fn inline_code_checks_theme_contrast_on_its_fill() {");
  ("src/ui_tree_tests.rs", 1758, "test", "#[test]", "fn clipped_code_tab_styles_the_marker_only_when_it_paints_cells() {");
  ("src/ui_tree_tests.rs", 1773, "test", "#[test]", "fn spacer_is_an_empty_leaf() {");
  ("src/ui_tree_tests.rs", 1795, "test", "#[test]", "fn spacers_share_each_bands_spare_width_before_justification() {");
  ("src/ui_tree_tests.rs", 1809, "test", "#[test]", "fn spacers_share_height_only_in_stretched_columns() {");
  ("src/ui_tree_tests.rs", 1828, "test", "#[test]", "fn spacer_paints_the_row_fill_through_its_allocated_width() {");
  ("src/ui_tree_tests.rs", 1843, "test", "#[test]", "fn zero_width_spacer_keeps_vertical_overflow_safe() {");
  ("src/ui_tree_tests.rs", 1851, "test", "#[test]", "fn stretch_reaches_columns_through_nested_row_bands() {");
  ("src/ui_tree_tests.rs", 1862, "test", "#[test]", "fn wrapped_spacer_bands_share_a_taller_siblings_height() {");
  ("src/ui_tree_tests.rs", 1873, "test", "#[test]", "fn spacer_keeps_ordinary_gaps_on_authored_blank_lines() {");
  ("src/ui_tree_tests.rs", 1884, "test", "#[test]", "fn badge_is_one_sanitized_inline_box() {");
  ("src/ui_tree_tests.rs", 1900, "test", "#[test]", "fn badge_labels_count_toward_tree_limits() {");
  ("src/ui_tree_tests.rs", 1921, "test", "#[test]", "fn semantic_badge_paints_its_gutters_and_keeps_the_surrounding_style() {");
  ("src/ui_tree_tests.rs", 1948, "test", "#[test]", "fn linked_and_plain_badges_share_colors_but_keep_distinct_underlines() {");
  ("src/ui_tree_tests.rs", 1967, "test", "#[test]", "fn badge_uses_a_measurable_surface_for_its_fill() {");
  ("src/ui_tree_tests.rs", 2013, "test", "#[test]", "fn badge_text_and_fill_follow_theme_changes_on_the_painted_surface() {");
  ("src/ui_tree_tests.rs", 2068, "test", "#[test]", "fn clamped_text_reserves_room_for_a_whole_trailing_badge() {");
  ("src/ui_tree_tests.rs", 2079, "test", "#[test]", "fn clipped_badge_accounts_for_previous_row_children() {");
  ("src/ui_tree_tests.rs", 2093, "test", "#[test]", "fn clipping_only_the_badge_gutter_keeps_the_whole_label() {");
  ("src/ui_tree_tests.rs", 2102, "test", "#[test]", "fn list_markers_hang_beside_wrapped_and_composed_items() {");
  ("src/ui_tree_tests.rs", 2118, "test", "#[test]", "fn nested_lists_restart_numbering_and_keep_their_indent() {");
  ("src/ui_tree_tests.rs", 2132, "test", "#[test]", "fn list_rejects_unknown_markers_and_counts_nested_items() {");
  ("src/ui_tree_tests.rs", 2139, "test", "#[test]", "fn list_item_fills_the_remaining_width_with_one_indent_per_line() {");
  ("src/ui_tree_tests.rs", 2149, "test", "#[test]", "fn lists_reserve_space_for_indivisible_labels_beside_wrapping_siblings() {");
  ("src/ui_tree_tests.rs", 2167, "test", "#[test]", "fn descendant_items_use_the_nearest_lists_marker_lane_and_counter() {");
  ("src/ui_tree_tests.rs", 2183, "test", "#[test]", "fn list_color_resets_to_prose_and_accepts_local_overrides() {");
  ("src/ui_tree_tests.rs", 2204, "test", "#[test]", "fn nested_list_markers_use_the_free_space_before_each_label() {");
  ("src/ui_tree_tests.rs", 2236, "test", "#[test]", "fn list_in_code_uses_prose_on_the_surrounding_surface() {");
  ("src/ui_tree_tests.rs", 2249, "test", "#[test]", "fn clipped_list_keeps_a_lone_badge_after_its_marker() {");
  ("src/ui_tree_tests.rs", 2259, "test", "#[test]", "fn list_markers_preserve_the_surface_under_each_cell() {");
  ("src/ui_tree_tests.rs", 2286, "test", "#[test]", "fn icon_and_badge_compositions_wrap_as_units() {");
  ("src/ui_tree_tests.rs", 2316, "test", "#[test]", "fn icons_require_a_supported_name_and_empty_children() {");
  ("src/ui_tree_tests.rs", 2335, "test", "#[test]", "fn ellipsis_never_splits_a_multi_cell_icon() {");
  ("src/ui_tree_tests.rs", 2350, "test", "#[test]", "fn element_props_reject_positional_arrays() {");
  ("src/ui_tree_tests.rs", 2368, "test", "#[test]", "fn elements_reject_positional_arrays_at_every_depth() {");
  ("src/ui_tree_tests.rs", 2381, "test", "#[test]", "fn object_decoding_preserves_duplicate_field_errors() {");
  ("src/ui_tree_tests.rs", 2391, "test", "#[test]", "fn nested_spacer_rows_share_intrinsic_height_measurements() {");
  ("src/ui_tree_tests.rs", 2414, "test", "#[test]", "fn cold_layout_of_nested_clamps_has_bounded_work_at_every_supported_depth() {");
  ("src/unarchive_prompt.rs", 225, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/unarchive_prompt.rs", 226, "path", "#[path = \"unarchive_prompt_tests.rs\"]", "mod tests;");
  ("src/unarchive_prompt_tests.rs", 31, "test", "#[test]", "fn resume_prompt_snapshot() {");
  ("src/unarchive_prompt_tests.rs", 48, "test", "#[test]", "fn fork_prompt_cancel_snapshot() {");
  ("src/unarchive_prompt_tests.rs", 72, "test", "#[test]", "fn confirmation_requires_an_accept_key() {");
  ("src/unarchive_prompt_tests.rs", 130, "test", "#[test]", "fn inline_prompt_preserves_shell_context_snapshot() {");
  ("src/unarchive_prompt_tests.rs", 135, "test", "#[test]", "fn narrow_inline_prompt_wraps_snapshot() {");
  ("src/unarchive_prompt_tests.rs", 140, "tokio::test", "#[tokio::test]", "async fn inline_prompt_only_claims_content_height() -> Result<()> {");
  ("src/unarchive_prompt_tests.rs", 167, "tokio::test", "#[tokio::test]", "async fn alternate_prompt_restores_original_viewport() -> Result<()> {");
  ("src/update_action.rs", 87, "cfg", "#[cfg(test)]", "mod tests {");
  ("src/update_action.rs", 93, "test", "#[test]", "fn maps_install_context_to_update_action() {");
  ("src/update_action.rs", 165, "test", "#[test]", "fn standalone_windows_update_command_reruns_latest_installer() {");
  ("src/update_action.rs", 182, "test", "#[test]", "fn standalone_unix_update_fails_when_installer_download_fails() {");
  ("src/update_prompt.rs", 281, "cfg", "#[cfg(test)]", "mod tests {");
  ("src/update_prompt.rs", 301, "test", "#[test]", "fn update_prompt_snapshot() {");
  ("src/update_prompt.rs", 312, "test", "#[test]", "fn update_prompt_confirm_selects_update() {");
  ("src/update_prompt.rs", 320, "test", "#[test]", "fn update_prompt_dismiss_option_leaves_prompt_in_normal_state() {");
  ("src/update_prompt.rs", 329, "test", "#[test]", "fn update_prompt_dont_remind_selects_dismissal() {");
  ("src/update_prompt.rs", 339, "test", "#[test]", "fn update_prompt_ctrl_c_skips_update() {");
  ("src/update_prompt.rs", 347, "test", "#[test]", "fn update_prompt_navigation_wraps_between_entries() {");
  ("src/update_prompt.rs", 356, "test", "#[test]", "fn long_update_command_keeps_selected_skip_visible_in_a_short_viewport() {");
  ("src/update_versions.rs", 72, "cfg", "#[cfg(test)]", "mod tests {");
  ("src/update_versions.rs", 77, "test", "#[test]", "fn search_mcp_requires_a_compatible_daemon() {");
  ("src/update_versions.rs", 97, "test", "#[test]", "fn extracts_version_from_latest_tag() {");
  ("src/update_versions.rs", 105, "test", "#[test]", "fn latest_tag_without_prefix_is_invalid() {");
  ("src/update_versions.rs", 110, "test", "#[test]", "fn prerelease_version_is_not_considered_newer() {");
  ("src/update_versions.rs", 116, "test", "#[test]", "fn plain_semver_comparisons_work() {");
  ("src/update_versions.rs", 124, "test", "#[test]", "fn source_build_version_is_not_checked() {");
  ("src/update_versions.rs", 130, "test", "#[test]", "fn whitespace_is_ignored() {");
  ("src/update_versions.rs", 136, "test", "#[test]", "fn stable_clients_only_warn_for_older_releases() {");
  ("src/update_versions.rs", 162, "test", "#[test]", "fn prerelease_clients_compare_within_the_same_release_line() {");
  ("src/update_versions.rs", 182, "test", "#[test]", "fn prerelease_clients_on_other_release_lines_and_local_clients_warn_for_mismatches() {");
  ("src/update_versions.rs", 200, "test", "#[test]", "fn unknown_or_malformed_versions_do_not_produce_notices() {");
  ("src/updates_cache.rs", 49, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/updates_cache.rs", 50, "path", "#[path = \"updates_cache_tests.rs\"]", "mod tests;");
  ("src/updates_cache_tests.rs", 5, "tokio::test", "#[tokio::test]", "async fn dismiss_version_creates_cache_file_when_missing() {");
  ("src/user_prompt.rs", 81, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/user_prompt.rs", 82, "path", "#[path = \"user_prompt_tests.rs\"]", "mod tests;");
  ("src/user_prompt_tests.rs", 4, "test", "#[test]", "fn extract_prompt_request_returns_text_after_last_delimiter() {");
  ("src/width.rs", 134, "cfg", "#[cfg(test)]", "mod tests {");
  ("src/width.rs", 140, "test", "#[test]", "fn display_width_matches_ratatui_halfwidth_sound_marks_without_overflow() {");
  ("src/width.rs", 151, "test", "#[test]", "fn ambiguous_width_counts_the_extra_cells_and_native_history_wrap_gaps() {");
  ("src/width.rs", 165, "test", "#[test]", "fn narrow_characters_in_a_cluster_can_straddle_the_right_edge() {");
  ("src/width.rs", 176, "test", "#[test]", "fn usable_content_width_returns_none_when_reserved_exhausts_width() {");
  ("src/width.rs", 196, "test", "#[test]", "fn usable_content_width_u16_matches_usize_variant() {");
  ("src/windows_sandbox.rs", 167, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/windows_sandbox.rs", 168, "path", "#[path = \"windows_sandbox_tests.rs\"]", "mod tests;");
  ("src/windows_sandbox_tests.rs", 7, "test", "#[test]", "fn windows_sandbox_server_policy_controls_setup_choices() {");
  ("src/workspace_messages.rs", 27, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/workspace_messages.rs", 28, "path", "#[path = \"workspace_messages_tests.rs\"]", "mod tests;");
  ("src/workspace_messages_tests.rs", 5, "test", "#[test]", "fn workspace_headline_from_response_uses_first_non_empty_headline() {");
  ("src/workspace_messages_tests.rs", 48, "test", "#[test]", "fn workspace_headline_from_response_reports_feature_disabled() {");
  ("src/worktree_startup.rs", 361, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/worktree_startup.rs", 362, "path", "#[path = \"worktree_startup_tests.rs\"]", "mod tests;");
  ("src/worktree_startup_tests.rs", 6, "test", "#[test]", "fn recovery_message_names_checkout_and_safe_manual_action() {");
  ("src/worktree_startup_tests.rs", 21, "tokio::test", "#[tokio::test]", "async fn explicit_remote_worktree_rejection_is_snapshotted() -> anyhow::Result<()> {");
  ("src/worktree_startup_tests.rs", 40, "tokio::test", "#[tokio::test]", "async fn latest_directory_uses_turn_context_and_preserves_fallback() -> anyhow::Result<()> {");
  ("src/worktree_startup_tests.rs", 69, "tokio::test", "#[tokio::test]", "async fn refreshed_bundle_rechecks_source_during_config_reload() -> anyhow::Result<()> {");
  ("src/worktree_startup_tests.rs", 78, "cfg", "#[cfg(unix)]", "let source_cwd = {");
  ("src/worktree_startup_tests.rs", 84, "cfg", "#[cfg(not(unix))]", "let source_cwd = nested.clone();");
  ("src/wrapping.rs", 1496, "cfg", "#[cfg(test)]", "mod reuse_tests;");
  ("src/wrapping.rs", 1497, "path", "#[path = \"wrapping_reuse_tests.rs\"]", "mod reuse_tests;");
  ("src/wrapping.rs", 1500, "cfg", "#[cfg(test)]", "mod tests {");
  ("src/wrapping.rs", 1516, "test", "#[test]", "fn trivial_unstyled_no_indents_wide_width() {");
  ("src/wrapping.rs", 1524, "test", "#[test]", "fn narrow_wrap_ranges_preserve_compound_graphemes() {");
  ("src/wrapping.rs", 1546, "test", "#[test]", "fn simple_unstyled_wrap_narrow_width() {");
  ("src/wrapping.rs", 1555, "test", "#[test]", "fn simple_styled_wrap_preserves_styles() {");
  ("src/wrapping.rs", 1570, "test", "#[test]", "fn with_initial_and_subsequent_indents() {");
  ("src/wrapping.rs", 1587, "test", "#[test]", "fn empty_initial_indent_subsequent_spaces() {");
  ("src/wrapping.rs", 1600, "test", "#[test]", "fn empty_input_yields_single_empty_line() {");
  ("src/wrapping.rs", 1608, "test", "#[test]", "fn leading_spaces_preserved_on_first_line() {");
  ("src/wrapping.rs", 1616, "test", "#[test]", "fn multiple_spaces_between_words_dont_start_next_line_with_spaces() {");
  ("src/wrapping.rs", 1625, "test", "#[test]", "fn break_words_false_allows_overflow_for_long_word() {");
  ("src/wrapping.rs", 1634, "test", "#[test]", "fn hyphen_splitter_breaks_at_hyphen() {");
  ("src/wrapping.rs", 1643, "test", "#[test]", "fn indent_consumes_width_leaving_one_char_space() {");
  ("src/wrapping.rs", 1656, "test", "#[test]", "fn wide_unicode_wraps_by_display_width() {");
  ("src/wrapping.rs", 1665, "test", "#[test]", "fn styled_split_within_span_preserves_style() {");
  ("src/wrapping.rs", 1679, "test", "#[test]", "fn wrap_lines_applies_initial_indent_only_once() {");
  ("src/wrapping.rs", 1697, "test", "#[test]", "fn wrap_lines_without_indents_is_concat_of_single_wraps() {");
  ("src/wrapping.rs", 1705, "test", "#[test]", "fn wrap_lines_accepts_borrowed_iterators() {");
  ("src/wrapping.rs", 1713, "test", "#[test]", "fn wrap_lines_accepts_str_slices() {");
  ("src/wrapping.rs", 1721, "test", "#[test]", "fn line_height_counts_double_width_emoji() {");
  ("src/wrapping.rs", 1729, "test", "#[test]", "fn word_wrap_does_not_split_words_simple_english() {");
  ("src/wrapping.rs", 1748, "test", "#[test]", "fn ascii_space_separator_with_no_hyphenation_keeps_url_intact() {");
  ("src/wrapping.rs", 1767, "test", "#[test]", "fn text_contains_url_like_matches_expected_tokens() {");
  ("src/wrapping.rs", 1787, "test", "#[test]", "fn text_contains_url_like_rejects_non_urls() {");
  ("src/wrapping.rs", 1805, "test", "#[test]", "fn line_contains_url_like_checks_across_spans() {");
  ("src/wrapping.rs", 1816, "test", "#[test]", "fn line_has_mixed_url_and_non_url_tokens_detects_prose_plus_url() {");
  ("src/wrapping.rs", 1822, "test", "#[test]", "fn line_has_mixed_url_and_non_url_tokens_ignores_pipe_prefix() {");
  ("src/wrapping.rs", 1828, "test", "#[test]", "fn line_has_mixed_url_and_non_url_tokens_ignores_ordered_list_marker() {");
  ("src/wrapping.rs", 1834, "test", "#[test]", "fn text_contains_url_like_accepts_custom_scheme_with_separator() {");
  ("src/wrapping.rs", 1839, "test", "#[test]", "fn text_contains_url_like_rejects_invalid_ports() {");
  ("src/wrapping.rs", 1845, "test", "#[test]", "fn adaptive_wrap_line_keeps_long_url_like_token_intact() {");
  ("src/wrapping.rs", 1856, "test", "#[test]", "fn adaptive_wrap_line_preserves_default_behavior_for_non_url_tokens() {");
  ("src/wrapping.rs", 1866, "test", "#[test]", "fn adaptive_wrap_line_mixed_line_keeps_regular_words_intact() {");
  ("src/wrapping.rs", 1880, "test", "#[test]", "fn adaptive_wrap_line_keeps_url_split_across_styled_spans_intact() {");
  ("src/wrapping.rs", 1900, "test", "#[test]", "fn adaptive_wrap_line_mixed_line_wraps_long_non_url_token() {");
  ("src/wrapping.rs", 1918, "test", "#[test]", "fn adaptive_wrap_line_mixed_line_counts_leading_spaces_before_first_word() {");
  ("src/wrapping.rs", 1933, "test", "#[test]", "fn adaptive_wrap_line_mixed_line_resplits_long_token_for_continuation_width() {");
  ("src/wrapping.rs", 1952, "test", "#[test]", "fn adaptive_wrap_line_mixed_url_counts_halfwidth_sound_marks() {");
  ("src/wrapping.rs", 1961, "test", "#[test]", "fn adaptive_wrap_line_mixed_url_makes_progress_for_an_indivisible_grapheme() {");
  ("src/wrapping.rs", 1970, "test", "#[test]", "fn map_owned_wrapped_line_to_range_recovers_on_non_prefix_mismatch() {");
  ("src/wrapping.rs", 1978, "test", "#[test]", "fn borrowed_slice_range_rejects_slices_outside_source_text() {");
  ("src/wrapping.rs", 1989, "test", "#[test]", "fn map_owned_wrapped_line_to_range_indent_coincides_with_source() {");
  ("src/wrapping.rs", 2007, "test", "#[test]", "fn wrap_ranges_indent_prefix_coincides_with_source_char() {");
  ("src/wrapping.rs", 2033, "test", "#[test]", "fn wrap_ranges_count_halfwidth_sound_marks_without_changing_byte_offsets() {");
  ("src/wrapping.rs", 2080, "test", "#[test]", "fn wrap_ranges_preserve_crlf_source_boundaries_without_splitting_graphemes() {");
  ("src/wrapping.rs", 2111, "test", "#[test]", "fn map_owned_wrapped_line_to_range_repro_overconsumes_repeated_prefix_patterns() {");
  ("src/wrapping.rs", 2137, "test", "#[test]", "fn wrap_ranges_recovers_with_non_space_indents() {");
  ("src/wrapping.rs", 2178, "test", "#[test]", "fn wrap_ranges_trim_handles_owned_lines_with_penalty_char() {");
  ("src/wrapping_reuse_tests.rs", 7, "test", "#[test]", "fn custom_word_separator_reprocesses_the_remainder() {");
  ("src/wrapping_reuse_tests.rs", 31, "test", "#[test]", "fn first_fit_reuse_preserves_styled_rows_and_source_ranges() {");
  ("tests/all.rs", 1, "allow", "#![allow(clippy::expect_used)]", "// Single integration test binary that aggregates all test modules.");
  ("tests/manager_dependency_regression.rs", 1, "allow", "#![allow(clippy::expect_used)]", "use std::fs;");
  ("tests/manager_dependency_regression.rs", 22, "test", "#[test]", "fn tui_runtime_source_does_not_depend_on_manager_escape_hatches() {");
  ("tests/suite/daemon_compatibility.rs", 35, "tokio::test", "#[tokio::test(flavor = \"multi_thread\", worker_threads = 2)]", "async fn incompatible_daemon_can_run_embedded_for_explicitly_enabled_feature() -> Result<()> {");
  ("tests/suite/daemon_compatibility.rs", 40, "tokio::test", "#[tokio::test(flavor = \"multi_thread\", worker_threads = 2)]", "async fn incompatible_daemon_can_run_embedded_for_explicitly_disabled_feature() -> Result<()> {");
  ("tests/suite/daemon_compatibility.rs", 45, "tokio::test", "#[tokio::test(flavor = \"multi_thread\", worker_threads = 2)]", "async fn failed_handshake_after_compatibility_check_falls_back_to_embedded() -> Result<()> {");
  ("tests/suite/daemon_compatibility.rs", 204, "tokio::test", "#[tokio::test(flavor = \"multi_thread\", worker_threads = 2)]", "async fn approval_preset_is_scoped_to_the_initial_thread() -> Result<()> {");
  ("tests/suite/directory_trust.rs", 21, "tokio::test", "#[tokio::test(flavor = \"multi_thread\", worker_threads = 2)]", "async fn connected_trust_cancellation_and_acceptance_control_task_creation() -> Result<()> {");
  ("tests/suite/external_editor_tests.rs", 11, "test", "#[test]", "fn external_editors_keep_the_screen_and_return_the_draft() -> Result<()> {");
  ("tests/suite/focus_palette.rs", 28, "path", "#[path = \"external_editor_tests.rs\"]", "mod external_editor;");
  ("tests/suite/focus_palette.rs", 30, "path", "#[path = \"gov_cloud_guidance_tests.rs\"]", "mod gov_cloud_guidance;");
  ("tests/suite/focus_palette.rs", 32, "path", "#[path = \"job_control_tests.rs\"]", "mod job_control;");
  ("tests/suite/focus_palette.rs", 34, "path", "#[path = \"live_palette_tests.rs\"]", "mod live_palette;");
  ("tests/suite/focus_palette.rs", 36, "path", "#[path = \"oss_startup_tests.rs\"]", "mod oss_startup;");
  ("tests/suite/focus_palette.rs", 38, "path", "#[path = \"sixel_geometry_tests.rs\"]", "mod sixel_geometry;");
  ("tests/suite/focus_palette.rs", 40, "path", "#[path = \"startup_color_replay_tests.rs\"]", "mod startup_color_replay;");
  ("tests/suite/focus_palette.rs", 42, "path", "#[path = \"startup_idle_escape_tests.rs\"]", "mod startup_idle_escape;");
  ("tests/suite/focus_palette.rs", 44, "path", "#[path = \"tui_mode_picker_tests.rs\"]", "mod tui_mode_picker;");
  ("tests/suite/focus_palette.rs", 47, "test", "#[test]", "fn startup_finishes_when_launcher_restores_blocking_input() -> Result<()> {");
  ("tests/suite/focus_palette.rs", 77, "test", "#[test]", "fn focus_gained_with_unanswered_palette_queries_preserves_immediate_input() -> Result<()> {");
  ("tests/suite/focus_palette.rs", 102, "test", "#[test]", "fn idle_focus_loss_does_not_write_to_the_terminal() -> Result<()> {");
  ("tests/suite/focus_palette.rs", 155, "cfg", "#[cfg(target_os = \"macos\")]", "async fn interactive_startup_honors_codex_home_symlink_opt_out() -> Result<()> {");
  ("tests/suite/focus_palette.rs", 156, "tokio::test", "#[tokio::test(flavor = \"multi_thread\", worker_threads = 2)]", "async fn interactive_startup_honors_codex_home_symlink_opt_out() -> Result<()> {");
  ("tests/suite/focus_palette.rs", 262, "test", "#[test]", "fn default_owned_screen_entry_paints_before_sync_ends_and_exit_clears_inline_draft() -> Result<()> {");
  ("tests/suite/focus_palette.rs", 333, "test", "#[test]", "fn quit_drains_mouse_reports_when_startup_da1_is_late() -> Result<()> {");
  ("tests/suite/focus_palette.rs", 396, "test", "#[test]", "fn fullscreen_transcript_can_opt_out_to_terminal_scrollback() -> Result<()> {");
  ("tests/suite/focus_palette.rs", 749, "cfg", "#[cfg(target_os = \"macos\")]", "// SAFETY: the fixture owns the slave descriptor until after this call.");
  ("tests/suite/focus_palette.rs", 831, "test", "#[test]", "fn ctrl_c_exits_startup_directory_trust() -> Result<()> {");
  ("tests/suite/focus_palette.rs", 851, "tokio::test", "#[tokio::test]", "async fn ctrl_c_interrupts_embedded_storage_reopen_after_trust() -> Result<()> {");
  ("tests/suite/focus_palette.rs", 895, "test", "#[test]", "fn no_daemon_skips_startup_and_discovery() -> Result<()> {");
  ("tests/suite/focus_palette.rs", 948, "test", "#[test]", "fn resume_shows_loading_until_connection_fails() -> Result<()> {");
  ("tests/suite/focus_palette.rs", 970, "test", "#[test]", "fn auto_daemon_start_failure_exits_with_manual_fallback_hint() -> Result<()> {");
  ("tests/suite/gov_cloud_guidance_tests.rs", 6, "test", "#[test]", "fn gov_cloud_startup_persists_only_acknowledgment() -> Result<()> {");
  ("tests/suite/job_control_tests.rs", 14, "test", "#[test]", "fn background_continue_leaves_terminal_untouched_until_foregrounded() -> Result<()> {");
  ("tests/suite/job_control_tests.rs", 20, "cfg", "#[cfg(target_os = \"linux\")]", "fn background_continue_exits_quietly_when_the_terminal_is_detached() -> Result<()> {");
  ("tests/suite/job_control_tests.rs", 21, "test", "#[test]", "fn background_continue_exits_quietly_when_the_terminal_is_detached() -> Result<()> {");
  ("tests/suite/live_palette_idle_escape_tests.rs", 7, "test", "#[test]", "fn live_query_idle_escape_preserves_open_typing() -> Result<()> {");
  ("tests/suite/live_palette_idle_escape_tests.rs", 12, "test", "#[test]", "fn live_query_idle_escape_preserves_x_typing() -> Result<()> {");
  ("tests/suite/live_palette_tests.rs", 1, "cfg", "#![cfg(test)]", "//! Check color changes on an idle composer and input ownership across an editor handoff.");
  ("tests/suite/live_palette_tests.rs", 7, "path", "#[path = \"live_palette_idle_escape_tests.rs\"]", "mod idle_escape;");
  ("tests/suite/live_palette_tests.rs", 96, "test", "#[test]", "fn orca_disabled_mode_completes_a_focus_refresh() -> Result<()> {");
  ("tests/suite/live_palette_tests.rs", 110, "test", "#[test]", "fn orca_screen_transition_retires_the_previous_query() -> Result<()> {");
  ("tests/suite/live_palette_tests.rs", 146, "test", "#[test]", "fn orca_editor_before_refocus_needs_no_palette_reply() -> Result<()> {");
  ("tests/suite/live_palette_tests.rs", 159, "test", "#[test]", "fn orca_refocus_refreshes_without_owning_a_subscription() -> Result<()> {");
  ("tests/suite/live_palette_tests.rs", 214, "test", "#[test]", "fn idle_draft_and_editor_return_use_fresh_colors() -> Result<()> {");
  ("tests/suite/live_palette_tests.rs", 278, "test", "#[test]", "fn lost_initial_probe_retries_on_refocus() -> Result<()> {");
  ("tests/suite/live_palette_tests.rs", 294, "test", "#[test]", "fn focus_regain_refreshes_an_idle_draft_without_a_theme_notice() -> Result<()> {");
  ("tests/suite/live_palette_tests.rs", 323, "test", "#[test]", "fn inherited_subscription_is_left_to_its_owner() -> Result<()> {");
  ("tests/suite/live_palette_tests.rs", 338, "test", "#[test]", "fn lost_handoff_reply_recovers_theme_updates_before_editor_retry() -> Result<()> {");
  ("tests/suite/live_palette_tests.rs", 381, "test", "#[test]", "fn suspend_timeout_preserves_the_draft_and_retries_the_marker_on_exit() -> Result<()> {");
  ("tests/suite/live_palette_tests.rs", 386, "test", "#[test]", "fn editor_timeout_preserves_the_draft_and_retries_the_marker_on_exit() -> Result<()> {");
  ("tests/suite/mod.rs", 2, "cfg", "#[cfg(unix)]", "mod daemon_compatibility;");
  ("tests/suite/mod.rs", 4, "cfg", "#[cfg(unix)]", "mod directory_trust;");
  ("tests/suite/mod.rs", 6, "cfg", "#[cfg(unix)]", "mod focus_palette;");
  ("tests/suite/mod.rs", 8, "cfg", "#[cfg(unix)]", "mod provider_defaults;");
  ("tests/suite/mod.rs", 10, "cfg", "#[cfg(unix)]", "mod reconnect;");
  ("tests/suite/mod.rs", 13, "cfg", "#[cfg(unix)]", "mod screen_reader;");
  ("tests/suite/mod.rs", 16, "cfg", "#[cfg(unix)]", "mod statusline_provider;");
  ("tests/suite/mod.rs", 18, "cfg", "#[cfg(unix)]", "mod thread_title;");
  ("tests/suite/mod.rs", 20, "cfg", "#[cfg(unix)]", "mod unix_daemon;");
  ("tests/suite/mod.rs", 24, "cfg", "#[cfg(unix)]", "mod worktree_stack;");
  ("tests/suite/oss_startup_tests.rs", 1, "cfg", "#![cfg(test)]", "//! Exercise Ollama startup through the real terminal handoff and embedded server.");
  ("tests/suite/oss_startup_tests.rs", 19, "tokio::test", "#[tokio::test(flavor = \"multi_thread\", worker_threads = 2)]", "async fn ollama_pull_waits_for_embedded_storage() -> Result<()> {");
  ("tests/suite/provider_defaults.rs", 13, "tokio::test", "#[tokio::test(flavor = \"multi_thread\", worker_threads = 2)]", "async fn resume_lists_all_providers_and_fork_keeps_provider_filter() -> Result<()> {");
  ("tests/suite/provider_defaults.rs", 123, "tokio::test", "#[tokio::test(flavor = \"multi_thread\", worker_threads = 2)]", "async fn fresh_startup_uses_the_saved_providers_catalog_on_the_first_turn() -> Result<()> {");
  ("tests/suite/provider_defaults.rs", 198, "tokio::test", "#[tokio::test(flavor = \"multi_thread\", worker_threads = 2)]", "async fn selected_gateway_authenticates_before_its_first_chat() -> Result<()> {");
  ("tests/suite/reconnect.rs", 17, "tokio::test", "#[tokio::test(flavor = \"multi_thread\", worker_threads = 2)]", "async fn automatic_reconnect_restores_draft_and_routes_new_notifications() -> Result<()> {");
  ("tests/suite/resize_reflow.rs", 17, "tokio::test", "#[tokio::test(flavor = \"multi_thread\", worker_threads = 2)]", "async fn tmux_split_preserves_fresh_session_composer_row_after_resize_reflow() -> Result<()> {");
  ("tests/suite/resize_reflow.rs", 18, "ignore", "#[ignore = \"requires tmux and a locally built codex binary; run with --ignored for manual resize smoke\"]", "async fn tmux_split_preserves_fresh_session_composer_row_after_resize_reflow() -> Result<()> {");
  ("tests/suite/resize_reflow.rs", 164, "tokio::test", "#[tokio::test(flavor = \"multi_thread\", worker_threads = 2)]", "async fn tmux_repeated_resizes_do_not_push_composer_down() -> Result<()> {");
  ("tests/suite/resize_reflow.rs", 165, "ignore", "#[ignore = \"requires tmux and a locally built codex binary; run with --ignored for manual resize smoke\"]", "async fn tmux_repeated_resizes_do_not_push_composer_down() -> Result<()> {");
  ("tests/suite/resize_reflow.rs", 181, "tokio::test", "#[tokio::test(flavor = \"multi_thread\", worker_threads = 2)]", "async fn tmux_width_resize_restore_keeps_visible_content_anchored() -> Result<()> {");
  ("tests/suite/resize_reflow.rs", 182, "ignore", "#[ignore = \"requires tmux and a locally built codex binary; run with --ignored for manual resize smoke\"]", "async fn tmux_width_resize_restore_keeps_visible_content_anchored() -> Result<()> {");
  ("tests/suite/resize_reflow.rs", 309, "tokio::test", "#[tokio::test(flavor = \"multi_thread\", worker_threads = 2)]", "async fn tmux_scrolled_composer_resize_preserves_visible_draft_text() -> Result<()> {");
  ("tests/suite/resize_reflow.rs", 310, "ignore", "#[ignore = \"requires tmux and a locally built codex binary; run with --ignored for manual resize smoke\"]", "async fn tmux_scrolled_composer_resize_preserves_visible_draft_text() -> Result<()> {");
  ("tests/suite/screen_reader.rs", 10, "test", "#[test]", "fn startup_records_screen_reader_detection() -> Result<()> {");
  ("tests/suite/sixel_geometry_tests.rs", 1, "cfg", "#![cfg(test)]", "//! Exercise changes in terminal cell dimensions through the TUI image preview.");
  ("tests/suite/sixel_geometry_tests.rs", 173, "tokio::test", "#[tokio::test(flavor = \"multi_thread\", worker_threads = 2)]", "async fn os_cell_size_repaints_sixel_and_preserves_the_draft() -> Result<()> {");
  ("tests/suite/startup_color_replay_tests.rs", 19, "test", "#[test]", "fn startup_color_reply_completed_during_probe_preserves_input() -> Result<()> {");
  ("tests/suite/startup_color_replay_tests.rs", 24, "test", "#[test]", "fn startup_color_reply_completed_after_replay_preserves_input() -> Result<()> {");
  ("tests/suite/startup_color_replay_tests.rs", 29, "test", "#[test]", "fn startup_color_reply_started_after_probe_preserves_input() -> Result<()> {");
  ("tests/suite/startup_color_replay_tests.rs", 34, "tokio::test", "#[tokio::test]", "async fn startup_color_reply_consumed_inside_paste_does_not_delay_escape() -> Result<()> {");
  ("tests/suite/startup_idle_escape_tests.rs", 15, "tokio::test", "#[tokio::test]", "async fn startup_color_reply_idle_escape_preserves_open_typing() -> Result<()> {");
  ("tests/suite/startup_idle_escape_tests.rs", 20, "tokio::test", "#[tokio::test]", "async fn startup_color_reply_idle_escape_preserves_x_typing() -> Result<()> {");
  ("tests/suite/status_indicator.rs", 9, "test", "#[test]", "fn ansi_escape_line_strips_escape_sequences() {");
  ("tests/suite/statusline_provider.rs", 1, "cfg", "#![cfg(test)]", "//! A real CLI, app server and stdio MCP provider exercise the selected resource end to end.");
  ("tests/suite/statusline_provider.rs", 40, "derive", "#[derive(Clone, Copy, Debug, PartialEq, Eq)]", "enum Setup {");
  ("tests/suite/statusline_provider.rs", 47, "tokio::test", "#[tokio::test(flavor = \"multi_thread\", worker_threads = 2)]", "async fn statusline_reads_the_selected_stdio_resource_on_the_displayed_thread() -> Result<()> {");
  ("tests/suite/thread_title.rs", 11, "tokio::test", "#[tokio::test(flavor = \"multi_thread\", worker_threads = 2)]", "async fn automatic_title_after_continue_anyway() -> Result<()> {");
  ("tests/suite/tui_mode_picker_tests.rs", 6, "test", "#[test]", "fn tui_mode_picker_applies_only_after_restart() -> Result<()> {");
  ("tests/suite/vt100_history.rs", 41, "test", "#[test]", "fn basic_insertion_no_wrap() {");
  ("tests/suite/vt100_history.rs", 56, "test", "#[test]", "fn long_token_wraps() {");
  ("tests/suite/vt100_history.rs", 88, "test", "#[test]", "fn emoji_and_cjk() {");
  ("tests/suite/vt100_history.rs", 107, "test", "#[test]", "fn mixed_ansi_spans() {");
  ("tests/suite/vt100_history.rs", 120, "test", "#[test]", "fn cursor_restoration() {");
  ("tests/suite/vt100_history.rs", 132, "test", "#[test]", "fn word_wrap_no_mid_word_split() {");
  ("tests/suite/vt100_history.rs", 149, "test", "#[test]", "fn em_dash_and_space_word_wrap() {");
  ("tests/suite/vt100_live_commit.rs", 5, "test", "#[test]", "fn live_001_commit_on_overflow() {");
  ("tests/suite/worktree_stack.rs", 20, "tokio::test", "#[tokio::test(flavor = \"multi_thread\", worker_threads = 2)]", "async fn picker_side_worktree_fork_and_cd_run_on_the_production_stack() -> Result<()> {");
  ("tests/test_backend.rs", 1, "path", "#[path = \"../src/test_backend.rs\"]", "mod inner;");
  ]

let count_head head =
  List.length
    (List.filter (fun (_, _, h, _, _) -> h = head) embodied_entries)

(* Test harness: 242 plain #[test] versus 29
   #[tokio::test] (ten bare, 19 multi_thread with two
   worker threads -- the integration-suite runtime),
   and the harness fn names in source order. *)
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

let count_tokio_arg arg =
  List.length (List.filter (fun a -> a = arg) tokio_runtime_args)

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

(* cfg gates: 16 cfg(test) of which four inner
   #![cfg(test)] file gates (the live-palette, oss
   startup, sixel geometry and statusline-provider
   suites), plus unix 11 (the ten unix-only suite
   modules in tests/suite/mod.rs and the worktree
   source-cwd branch), not(unix), the two macos gates
   and the linux job-control gate. *)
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

(* Path redirects: the unarchive / updates-cache /
   user-prompt / windows-sandbox / workspace-messages /
   worktree-startup / wrapping test modules, the nine
   focus-palette suite modules, the live-palette idle
   escape tests, ending at the test-backend inner
   module. *)
let path_redirects =
  List.filter_map
    (fun (_, _, head, attr, _) ->
      if head <> "path" then None
      else
        match A.classify attr with
        | A.Path_redirect p -> Some p
        | _ -> None)
    embodied_entries

(* The four ignore gates are the tmux resize-reflow
   smoke tests; the two allow lints are the inner
   clippy::expect_used allowances on the integration
   test binaries; the single derive is the
   statusline-provider Setup enum. *)
let ignore_args =
  List.filter_map
    (fun (_, _, head, attr, _) ->
      if head <> "ignore" then None
      else
        match A.classify attr with
        | A.Ignore_test args -> Some args
        | _ -> None)
    embodied_entries

let allow_lints =
  List.filter_map
    (fun (_, _, head, attr, _) ->
      if head <> "allow" then None
      else
        match A.classify attr with
        | A.Allow_lint lint -> Some lint
        | _ -> None)
    embodied_entries

let derive_trait_lists =
  List.filter_map
    (fun (_, _, head, attr, _) ->
      if head <> "derive" then None
      else
        match A.classify attr with
        | A.Derive_traits traits -> Some traits
        | _ -> None)
    embodied_entries

(* Production deviation fixed this round:
   update_versions.rs parse_version trims with Rust
   str::trim (Unicode White_Space);
   Codex_update_prompt_surface.parse_version trimmed
   with OCaml String.trim (ASCII whitespace only), so
   an NBSP / ideographic-space padded version string
   failed to parse and the update prompt never showed
   for it. *)
let attribute_ui_tree_test_backend_pin =
  List.length embodied_entries = 327
  && count_head "test" = 242
  && count_head "tokio::test" = 29
  && count_head "cfg" = 31 && count_head "path" = 18
  && count_head "ignore" = 4 && count_head "allow" = 2
  && count_head "derive" = 1
  && List.for_all
       (fun (_, _, _, attr, _) ->
         match A.classify attr with
         | A.Other_attribute _ -> false
         | _ -> true)
       embodied_entries
  && List.length harness_kinds = 271
  && List.length
       (List.filter (fun k -> k = "test") harness_kinds)
     = 242
  && List.length
       (List.filter (fun k -> k = "tokio::test") harness_kinds)
     = 29
  && List.length tokio_runtime_args = 19
  && count_tokio_arg
       "flavor = \"multi_thread\", worker_threads = 2"
     = 19
  && List.length harness_fn_names = 271
  && List.hd harness_fn_names
     = "ui_extensions_reference_matches_renderer"
  && List.nth harness_fn_names 270
     = "picker_side_worktree_fork_and_cd_run_on_the_production_stack"
  && List.length cfg_gate_exprs = 31
  && count_cfg_expr "test" = 16
  && count_cfg_expr "unix" = 11
  && count_cfg_expr "not(unix)" = 1
  && count_cfg_expr "target_os = \"macos\"" = 2
  && count_cfg_expr "target_os = \"linux\"" = 1
  && inner_cfg_count = 4
  && List.length path_redirects = 18
  && List.hd path_redirects = "unarchive_prompt_tests.rs"
  && List.nth path_redirects 17 = "../src/test_backend.rs"
  && ignore_args
     = [ Some
           "\"requires tmux and a locally built codex binary; run with --ignored for manual resize smoke\"";
         Some
           "\"requires tmux and a locally built codex binary; run with --ignored for manual resize smoke\"";
         Some
           "\"requires tmux and a locally built codex binary; run with --ignored for manual resize smoke\"";
         Some
           "\"requires tmux and a locally built codex binary; run with --ignored for manual resize smoke\"" ]
  && allow_lints
     = [ "clippy::expect_used"; "clippy::expect_used" ]
  && derive_trait_lists
     = [ [ "Clone"; "Copy"; "Debug"; "PartialEq"; "Eq" ] ]
  && Codex_update_prompt_surface.parse_version
       "\194\1601.2.3\227\128\128"
     = Some (1, 2, 3)
  && Codex_update_prompt_surface.parse_version "\194\160"
     = None
  && Codex_update_prompt_surface.is_newer
       ~latest:"\194\1602.0.0" ~current:"1.9.9"
     = Some true
