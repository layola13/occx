(* Attribute semantics surface: sixteenth embodied chunk
   of the attribute-occurrence census (completeness
   deepening round fifty-four).  Upstream codex-rs/tui at
   52baeae.  This chunk continues the test-harness /
   test-gate layer with the next 700 occurrences in path
   order after round fifty-three's
   markdown_render_tests.rs:1397 #[test]
   (markdown_render_tests.rs:1423 #[test] ..
   startup_draft_tests.rs:700 #[tokio::test]; test 366,
   tokio::test 169, cfg 124, path 39, derive 1,
   cfg_attr 1), taking the first 700 entries of the
   markdown_render_to_table_detect residual module
   (1,039 -> 339).  Each entry carries source, line,
   head, full attribute text (whitespace-collapsed) and
   target line, moved verbatim out of the
   codex_attribute_residual_* registry.  The effect
   classifier in
   codex_attribute_activation_to_app_event_surface gives
   every embodied attribute its semantic effect
   (Test_harness with tokio runtime arguments, Cfg_gate,
   Path_redirect, Derive_traits, Cfg_attr_gate).
   ococ overlap: registry only, no replacement. *)

module A = Codex_attribute_activation_to_app_event_surface

type entry = string * int * string * string * string

let embodied_entries : entry list =
  [
  ("src/markdown_render_tests.rs", 1423, "test", "#[test]", "fn file_link_keeps_absolute_paths_outside_cwd() {");
  ("src/markdown_render_tests.rs", 1441, "test", "#[test]", "fn file_links_preserve_foreign_windows_paths_and_anchors_snapshot() {");
  ("src/markdown_render_tests.rs", 1467, "test", "#[test]", "fn multiline_file_link_label_after_styled_prefix_does_not_panic() {");
  ("src/markdown_render_tests.rs", 1490, "test", "#[test]", "fn url_link_shows_destination() {");
  ("src/markdown_render_tests.rs", 1503, "test", "#[test]", "fn markdown_render_file_link_snapshot() {");
  ("src/markdown_render_tests.rs", 1516, "test", "#[test]", "fn unordered_list_local_file_link_stays_inline_with_following_text() {");
  ("src/markdown_render_tests.rs", 1543, "test", "#[test]", "fn unordered_list_local_file_link_soft_break_before_colon_stays_inline() {");
  ("src/markdown_render_tests.rs", 1566, "test", "#[test]", "fn consecutive_unordered_list_local_file_links_do_not_detach_paths() {");
  ("src/markdown_render_tests.rs", 1593, "test", "#[test]", "fn code_block_known_lang_has_syntax_colors() {");
  ("src/markdown_render_tests.rs", 1626, "test", "#[test]", "fn code_block_unknown_lang_plain() {");
  ("src/markdown_render_tests.rs", 1658, "test", "#[test]", "fn code_block_no_lang_plain() {");
  ("src/markdown_render_tests.rs", 1679, "test", "#[test]", "fn code_block_multiple_lines_root() {");
  ("src/markdown_render_tests.rs", 1690, "test", "#[test]", "fn code_block_indented() {");
  ("src/markdown_render_tests.rs", 1702, "test", "#[test]", "fn horizontal_rule_renders_em_dashes() {");
  ("src/markdown_render_tests.rs", 1719, "test", "#[test]", "fn code_block_with_inner_triple_backticks_outer_four() {");
  ("src/markdown_render_tests.rs", 1765, "test", "#[test]", "fn code_block_inside_unordered_list_item_is_indented() {");
  ("src/markdown_render_tests.rs", 1782, "test", "#[test]", "fn code_block_multiple_lines_inside_unordered_list() {");
  ("src/markdown_render_tests.rs", 1799, "test", "#[test]", "fn list_item_after_code_block_keeps_blank_separator() {");
  ("src/markdown_render_tests.rs", 1814, "test", "#[test]", "fn outer_list_item_after_nested_code_block_keeps_blank_separator() {");
  ("src/markdown_render_tests.rs", 1833, "test", "#[test]", "fn list_item_after_simple_item_stays_compact() {");
  ("src/markdown_render_tests.rs", 1840, "test", "#[test]", "fn multiline_finding_items_are_separated_snapshot() {");
  ("src/markdown_render_tests.rs", 1860, "test", "#[test]", "fn wrapped_list_item_is_separated_from_next_sibling() {");
  ("src/markdown_render_tests.rs", 1876, "test", "#[test]", "fn mixed_url_markdown_wraps_prose_without_splitting_words_snapshot() {");
  ("src/markdown_render_tests.rs", 1883, "test", "#[test]", "fn markdown_render_complex_snapshot() {");
  ("src/markdown_render_tests.rs", 1954, "test", "#[test]", "fn ordered_item_with_code_block_and_nested_bullet() {");
  ("src/markdown_render_tests.rs", 1980, "test", "#[test]", "fn nested_five_levels_mixed_lists() {");
  ("src/markdown_render_tests.rs", 1998, "test", "#[test]", "fn html_inline_is_verbatim() {");
  ("src/markdown_render_tests.rs", 2006, "test", "#[test]", "fn html_block_is_verbatim_multiline() {");
  ("src/markdown_render_tests.rs", 2018, "test", "#[test]", "fn html_in_tight_ordered_item_soft_breaks_with_space() {");
  ("src/markdown_render_tests.rs", 2029, "test", "#[test]", "fn html_continuation_paragraph_in_unordered_item_indented() {");
  ("src/markdown_render_tests.rs", 2042, "test", "#[test]", "fn unordered_item_continuation_paragraph_is_indented() {");
  ("src/markdown_render_tests.rs", 2067, "test", "#[test]", "fn ordered_item_continuation_paragraph_is_indented() {");
  ("src/markdown_render_tests.rs", 2079, "test", "#[test]", "fn nested_item_continuation_paragraph_is_indented() {");
  ("src/markdown_render_tests.rs", 2095, "test", "#[test]", "fn code_block_preserves_trailing_blank_lines() {");
  ("src/markdown_render_tests.rs", 2129, "test", "#[test]", "fn table_renders_app_style_rows_with_themed_bold_header() {");
  ("src/markdown_render_tests.rs", 2161, "test", "#[test]", "fn table_alignment_respects_markers() {");
  ("src/markdown_render_tests.rs", 2175, "test", "#[test]", "fn table_separates_logical_rows_after_wrapped_content() {");
  ("src/markdown_render_tests.rs", 2214, "test", "#[test]", "fn table_wraps_file_paths_before_collapsing_narrative_columns_snapshot() {");
  ("src/markdown_render_tests.rs", 2230, "test", "#[test]", "fn table_renders_stacked_key_value_records_when_path_column_becomes_too_narrow_snapshot() {");
  ("src/markdown_render_tests.rs", 2243, "test", "#[test]", "fn table_renders_records_when_multiple_prose_columns_are_starved_snapshot() {");
  ("src/markdown_render_tests.rs", 2258, "test", "#[test]", "fn table_keeps_grid_when_only_one_compact_record_fragments_snapshot() {");
  ("src/markdown_render_tests.rs", 2271, "test", "#[test]", "fn table_renders_key_value_records_when_compact_fragmentation_is_systemic_snapshot() {");
  ("src/markdown_render_tests.rs", 2284, "test", "#[test]", "fn table_renders_halfwidth_sound_marks_at_constrained_width_snapshot() {");
  ("src/markdown_render_tests.rs", 2302, "test", "#[test]", "fn table_inside_blockquote_has_quote_prefix() {");
  ("src/markdown_render_tests.rs", 2316, "test", "#[test]", "fn escaped_pipes_render_in_table_cells() {");
  ("src/markdown_render_tests.rs", 2329, "test", "#[test]", "fn table_falls_back_to_key_value_records_if_grid_cannot_fit() {");
  ("src/markdown_render_tests.rs", 2352, "test", "#[test]", "fn table_key_value_fallback_preserves_rich_values_and_themed_labels() {");
  ("src/markdown_render_tests.rs", 2378, "test", "#[test]", "fn narrow_header_only_table_retains_local_file_target() {");
  ("src/markdown_render_tests.rs", 2407, "test", "#[test]", "fn narrow_header_only_table_preserves_link_columns_and_escaped_pipes() {");
  ("src/markdown_render_tests.rs", 2427, "test", "#[test]", "fn narrow_table_record_labels_keep_local_file_targets() {");
  ("src/markdown_render_tests.rs", 2453, "test", "#[test]", "fn posix_file_uri_keeps_literal_backslash_in_preview_target() {");
  ("src/markdown_stream.rs", 11, "cfg", "#[cfg(test)]", "use ratatui::text::Line;");
  ("src/markdown_stream.rs", 14, "cfg", "#[cfg(test)]", "use std::path::PathBuf;");
  ("src/markdown_stream.rs", 17, "cfg", "#[cfg(test)]", "use crate::markdown;");
  ("src/markdown_stream.rs", 33, "cfg", "#[cfg(test)]", "committed_line_count: usize,");
  ("src/markdown_stream.rs", 36, "cfg", "#[cfg(test)]", "cwd: PathBuf,");
  ("src/markdown_stream.rs", 53, "cfg", "#[cfg(test)]", "committed_line_count: 0,");
  ("src/markdown_stream.rs", 56, "cfg", "#[cfg(test)]", "cwd: cwd.to_path_buf(),");
  ("src/markdown_stream.rs", 70, "cfg", "#[cfg(test)]", "{");
  ("src/markdown_stream.rs", 130, "cfg", "#[cfg(test)]", "pub fn commit_complete_lines(&mut self) -> Vec<Line<'static>> {");
  ("src/markdown_stream.rs", 165, "cfg", "#[cfg(test)]", "pub fn finalize_and_drain(&mut self) -> Vec<Line<'static>> {");
  ("src/markdown_stream.rs", 199, "cfg", "#[cfg(test)]", "fn test_cwd() -> PathBuf {");
  ("src/markdown_stream.rs", 206, "cfg", "#[cfg(test)]", "pub(crate) fn simulate_stream_markdown_for_tests(");
  ("src/markdown_stream.rs", 225, "cfg", "#[cfg(test)]", "mod tests {");
  ("src/markdown_stream.rs", 232, "tokio::test", "#[tokio::test]", "async fn no_commit_until_newline() {");
  ("src/markdown_stream.rs", 243, "tokio::test", "#[tokio::test]", "async fn finalize_commits_partial_line() {");
  ("src/markdown_stream.rs", 251, "tokio::test", "#[tokio::test]", "async fn e2e_stream_blockquote_simple_follows_theme() {");
  ("src/markdown_stream.rs", 267, "tokio::test", "#[tokio::test]", "async fn e2e_stream_blockquote_nested_follows_theme() {");
  ("src/markdown_stream.rs", 294, "tokio::test", "#[tokio::test]", "async fn e2e_stream_blockquote_with_list_items_follows_theme() {");
  ("src/markdown_stream.rs", 308, "tokio::test", "#[tokio::test]", "async fn e2e_stream_nested_mixed_lists_ordered_marker_uses_terminal_palette() {");
  ("src/markdown_stream.rs", 339, "tokio::test", "#[tokio::test]", "async fn e2e_stream_blockquote_wrap_preserves_theme_style() {");
  ("src/markdown_stream.rs", 369, "tokio::test", "#[tokio::test]", "async fn heading_starts_on_new_line_when_following_paragraph() {");
  ("src/markdown_stream.rs", 424, "tokio::test", "#[tokio::test]", "async fn heading_not_inlined_when_split_across_chunks() {");
  ("src/markdown_stream.rs", 511, "tokio::test", "#[tokio::test]", "async fn table_header_commits_without_holdback() {");
  ("src/markdown_stream.rs", 538, "tokio::test", "#[tokio::test]", "async fn pipe_text_without_table_prefix_is_not_delayed() {");
  ("src/markdown_stream.rs", 547, "tokio::test", "#[tokio::test]", "async fn lists_and_fences_commit_without_duplication() {");
  ("src/markdown_stream.rs", 556, "tokio::test", "#[tokio::test]", "async fn utf8_boundary_safety_and_wide_chars() {");
  ("src/markdown_stream.rs", 591, "tokio::test", "#[tokio::test]", "async fn e2e_stream_deep_nested_third_level_marker_uses_terminal_palette() {");
  ("src/markdown_stream.rs", 640, "tokio::test", "#[tokio::test]", "async fn empty_fenced_block_is_dropped_and_separator_preserved_before_heading() {");
  ("src/markdown_stream.rs", 658, "tokio::test", "#[tokio::test]", "async fn paragraph_then_empty_fence_then_heading_keeps_heading_on_new_line() {");
  ("src/markdown_stream.rs", 677, "tokio::test", "#[tokio::test]", "async fn loose_list_with_split_dashes_matches_full_render() {");
  ("src/markdown_stream.rs", 703, "tokio::test", "#[tokio::test]", "async fn loose_vs_tight_list_items_streaming_matches_full() {");
  ("src/markdown_stream.rs", 827, "tokio::test", "#[tokio::test]", "async fn fuzz_class_bullet_duplication_variant_1() {");
  ("src/markdown_stream.rs", 836, "tokio::test", "#[tokio::test]", "async fn fuzz_class_bullet_duplication_variant_2() {");
  ("src/markdown_stream.rs", 845, "tokio::test", "#[tokio::test]", "async fn streaming_html_block_then_text_matches_full() {");
  ("src/markdown_stream.rs", 855, "tokio::test", "#[tokio::test]", "async fn table_like_lines_inside_fenced_code_are_not_held() {");
  ("src/markdown_stream.rs", 860, "tokio::test", "#[tokio::test]", "async fn collector_source_chunks_round_trip_into_agent_fence_unwrapping() {");
  ("src/markdown_stream.rs", 898, "test", "#[test]", "fn finalizing_empty_collector_returns_empty_source() {");
  ("src/mention_codec.rs", 728, "cfg", "#[cfg(test)]", "mod tests {");
  ("src/mention_codec.rs", 733, "test", "#[test]", "fn parse_linked_mentions_preserves_byte_offsets_and_trims_paths() {");
  ("src/mention_codec.rs", 750, "test", "#[test]", "fn parse_linked_mentions_rejects_malformed_links() {");
  ("src/mention_codec.rs", 772, "test", "#[test]", "fn decode_history_mentions_restores_visible_tokens() {");
  ("src/mention_codec.rs", 801, "test", "#[test]", "fn decode_history_mentions_restores_plugin_links_with_at_sigil() {");
  ("src/mention_codec.rs", 825, "test", "#[test]", "fn decode_history_mentions_without_at_mentions_uses_legacy_plugin_fallback() {");
  ("src/mention_codec.rs", 849, "test", "#[test]", "fn cloud_history_keeps_selected_range_next_to_text() {");
  ("src/mention_codec.rs", 879, "test", "#[test]", "fn recalled_question_links_stay_literal_and_do_not_take_the_answers_binding() {");
  ("src/mention_codec.rs", 900, "test", "#[test]", "fn saved_account_links_in_code_remain_literal() {");
  ("src/mention_codec.rs", 922, "test", "#[test]", "fn plugin_labels_matching_environment_variables_survive_saved_history() {");
  ("src/mention_codec.rs", 948, "test", "#[test]", "fn decode_history_mentions_without_at_mentions_ignores_at_non_plugin_paths() {");
  ("src/mention_codec.rs", 959, "test", "#[test]", "fn decode_history_mentions_restores_at_sigil_for_tool_paths() {");
  ("src/mention_codec.rs", 977, "test", "#[test]", "fn encode_history_mentions_links_bound_mentions_in_order() {");
  ("src/mention_codec.rs", 1006, "test", "#[test]", "fn encode_history_mentions_links_dollar_mentions_after_punctuation() {");
  ("src/mention_codec.rs", 1019, "test", "#[test]", "fn encode_history_mentions_links_dollar_mentions_with_path_like_suffixes() {");
  ("src/mention_codec.rs", 1041, "test", "#[test]", "fn encode_history_mentions_preserves_at_sigils() {");
  ("src/mention_codec.rs", 1065, "test", "#[test]", "fn encode_history_mentions_links_both_sigils_for_same_name() {");
  ("src/mention_codec.rs", 1089, "test", "#[test]", "fn encode_history_mentions_does_not_let_at_token_steal_later_tool_binding() {");
  ("src/mention_codec.rs", 1103, "test", "#[test]", "fn encode_history_mentions_links_at_mentions_after_unicode_whitespace() {");
  ("src/mention_codec.rs", 1118, "test", "#[test]", "fn encode_history_mentions_links_sentence_ending_at_mentions() {");
  ("src/mention_codec.rs", 1132, "test", "#[test]", "fn encode_history_mentions_links_parenthesized_at_mentions() {");
  ("src/mention_codec.rs", 1146, "test", "#[test]", "fn encode_history_mentions_skips_embedded_at_substrings() {");
  ("src/model_catalog.rs", 419, "cfg", "#[cfg(test)]", "pub(crate) fn select_default_for_test(&self, id: &str) -> uuid::Uuid {");
  ("src/model_catalog.rs", 427, "cfg", "#[cfg(test)]", "pub(crate) fn default_models(&self) -> Vec<ModelPreset> {");
  ("src/model_migration.rs", 409, "cfg", "#[cfg(test)]", "mod tests {");
  ("src/model_migration.rs", 425, "test", "#[test]", "fn prompt_snapshot() {");
  ("src/model_migration.rs", 459, "test", "#[test]", "fn prompt_snapshot_gpt5_family() {");
  ("src/model_migration.rs", 486, "test", "#[test]", "fn escape_key_accepts_prompt() {");
  ("src/model_migration.rs", 515, "test", "#[test]", "fn selecting_use_existing_model_rejects_upgrade() {");
  ("src/model_migration.rs", 547, "test", "#[test]", "fn markdown_prompt_keeps_long_url_tail_visible_when_narrow() {");
  ("src/model_migration.rs", 577, "test", "#[test]", "fn migration_choice_and_hints_stay_visible_in_a_short_viewport() {");
  ("src/motion.rs", 118, "cfg", "#[cfg(test)]", "mod tests {");
  ("src/motion.rs", 124, "test", "#[test]", "fn reduced_motion_activity_indicator_uses_explicit_fallback() {");
  ("src/motion.rs", 144, "test", "#[test]", "fn reduced_motion_shimmer_text_is_plain_text() {");
  ("src/multi_agents.rs", 704, "cfg", "#[cfg(test)]", "mod tests {");
  ("src/multi_agents.rs", 718, "test", "#[test]", "fn interacted_sub_agent_activity_does_not_change_liveness() {");
  ("src/multi_agents.rs", 732, "test", "#[test]", "fn completed_sub_agent_activity_stops_running_liveness() {");
  ("src/multi_agents.rs", 754, "test", "#[test]", "fn collab_events_snapshot() {");
  ("src/multi_agents.rs", 938, "test", "#[test]", "fn agent_shortcut_matches_option_arrow_word_motion_fallbacks_only_when_allowed() {");
  ("src/multi_agents.rs", 967, "test", "#[test]", "fn agent_shortcut_matches_option_arrows_only() {");
  ("src/multi_agents.rs", 987, "test", "#[test]", "fn title_styles_nickname_and_role() {");
  ("src/multi_agents.rs", 1025, "test", "#[test]", "fn collab_resume_interrupted_snapshot() {");
  ("src/named_session_lookup.rs", 240, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/named_session_lookup.rs", 241, "path", "#[path = \"named_session_lookup_tests.rs\"]", "mod tests;");
  ("src/named_session_lookup_tests.rs", 180, "tokio::test", "#[tokio::test]", "async fn resolves_name_and_preview_from_server_list() -> color_eyre::Result<()> {");
  ("src/named_session_lookup_tests.rs", 279, "tokio::test", "#[tokio::test]", "async fn paginated_exec_names_require_agreement_with_the_index() -> color_eyre::Result<()> {");
  ("src/named_session_lookup_tests.rs", 336, "tokio::test", "#[tokio::test]", "async fn rejects_duplicate_labels_across_server_pages() -> color_eyre::Result<()> {");
  ("src/named_session_lookup_tests.rs", 409, "tokio::test", "#[tokio::test]", "async fn skips_stale_listed_thread_before_valid_label() -> color_eyre::Result<()> {");
  ("src/named_session_lookup_tests.rs", 479, "tokio::test", "#[tokio::test]", "async fn verifies_name_uniqueness_across_server_pages() -> color_eyre::Result<()> {");
  ("src/notifications/mod.rs", 56, "cfg", "#[cfg(test)]", "mod tests {");
  ("src/notifications/mod.rs", 76, "test", "#[test]", "fn selects_explicit_notification_method() {");
  ("src/notifications/mod.rs", 87, "test", "#[test]", "fn supports_osc9_for_supported_terminals() {");
  ("src/notifications/mod.rs", 101, "test", "#[test]", "fn supports_osc9_for_unsupported_terminals() {");
  ("src/notifications/osc.rs", 94, "cfg", "#[cfg(test)]", "mod tests {");
  ("src/notifications/osc.rs", 102, "test", "#[test]", "fn post_notification_writes_plain_osc9_sequence() {");
  ("src/notifications/osc.rs", 120, "test", "#[test]", "fn long_approval_in_ghostty_fits_the_notification_body() {");
  ("src/notifications/osc.rs", 145, "test", "#[test]", "fn post_notification_writes_tmux_dcs_wrapped_osc9_sequence() {");
  ("src/notifications/osc.rs", 162, "test", "#[test]", "fn post_notification_keeps_control_characters_out_of_osc9_body() {");
  ("src/notifications/osc.rs", 182, "test", "#[test]", "fn osc777_sends_title_and_plain_text_body_directly_and_through_tmux() {");
  ("src/npm_registry.rs", 71, "cfg", "#[cfg(test)]", "mod tests {");
  ("src/npm_registry.rs", 95, "test", "#[test]", "fn ready_version_requires_latest_dist_tag_and_root_dist() {");
  ("src/npm_registry.rs", 103, "test", "#[test]", "fn ready_version_rejects_stale_latest_dist_tag() {");
  ("src/npm_registry.rs", 115, "test", "#[test]", "fn ready_version_rejects_missing_root_dist() {");
  ("src/onboarding/auth/activation_key_tests.rs", 1, "cfg", "#![cfg(test)]", "//! Regression coverage for a key held across the sign-in menus.");
  ("src/onboarding/auth/activation_key_tests.rs", 8, "tokio::test", "#[tokio::test]", "async fn held_enter_requires_a_fresh_confirmation_to_save_a_prefilled_api_key() {");
  ("src/onboarding/auth/headless_chatgpt_login.rs", 214, "cfg", "#[cfg(test)]", "mod tests {");
  ("src/onboarding/auth/headless_chatgpt_login.rs", 227, "test", "#[test]", "fn device_code_attempt_matches_only_for_matching_request_id() {");
  ("src/onboarding/auth/headless_chatgpt_login.rs", 241, "test", "#[test]", "fn set_device_code_state_for_active_attempt_updates_only_when_active() {");
  ("src/onboarding/auth/headless_chatgpt_login.rs", 286, "test", "#[test]", "fn set_device_code_error_for_active_attempt_updates_only_when_active() {");
  ("src/onboarding/auth.rs", 1331, "cfg", "#[cfg(test)]", "mod tests {");
  ("src/onboarding/auth.rs", 1364, "test", "#[test]", "fn opens_login_browser_for_local_app_servers() -> color_eyre::Result<()> {");
  ("src/onboarding/auth.rs", 1407, "tokio::test", "#[tokio::test]", "async fn login_can_complete_while_browser_is_opening() {");
  ("src/onboarding/auth.rs", 1501, "tokio::test", "#[tokio::test]", "async fn api_key_entry_snapshots() {");
  ("src/onboarding/auth.rs", 1524, "tokio::test", "#[tokio::test]", "async fn api_key_flow_disabled_when_chatgpt_forced() {");
  ("src/onboarding/auth.rs", 1540, "tokio::test", "#[tokio::test]", "async fn bedrock_option_requires_feature_and_api_login_permission() {");
  ("src/onboarding/auth.rs", 1615, "tokio::test", "#[tokio::test]", "async fn saving_api_key_is_blocked_when_chatgpt_forced() {");
  ("src/onboarding/auth.rs", 1632, "tokio::test", "#[tokio::test]", "async fn existing_non_oauth_chatgpt_login_counts_as_signed_in() {");
  ("src/onboarding/auth.rs", 1648, "tokio::test", "#[tokio::test]", "async fn cancel_active_attempt_resets_browser_login_state() {");
  ("src/onboarding/auth.rs", 1667, "tokio::test", "#[tokio::test]", "async fn cancel_active_attempt_notifies_device_code_login() {");
  ("src/onboarding/auth.rs", 1707, "test", "#[test]", "fn continue_in_browser_preserves_long_link_and_footer_at_narrow_width() {");
  ("src/onboarding/auth.rs", 1746, "test", "#[test]", "fn chatgpt_success_message_renders_osc8_hyperlinks() {");
  ("src/onboarding/auth.rs", 1808, "test", "#[test]", "fn auth_widget_suppresses_animations_when_device_code_is_visible() {");
  ("src/onboarding/auth.rs", 1823, "test", "#[test]", "fn auth_widget_suppresses_animations_while_requesting_device_code() {");
  ("src/onboarding/auth.rs", 1834, "tokio::test", "#[tokio::test]", "async fn device_code_login_completion_advances_to_success_message() {");
  ("src/onboarding/auth.rs", 1858, "test", "#[test]", "fn mark_url_hyperlink_wraps_cyan_underlined_cells() {");
  ("src/onboarding/auth.rs", 1884, "test", "#[test]", "fn mark_url_hyperlink_sanitizes_control_chars() {");
  ("src/onboarding/auth.rs", 1914, "cfg", "#[cfg(test)]", "mod activation_key_tests;");
  ("src/onboarding/auth.rs", 1917, "cfg", "#[cfg(test)]", "mod gcp_tests;");
  ("src/onboarding/auth.rs", 1918, "path", "#[path = \"gcp_tests.rs\"]", "mod gcp_tests;");
  ("src/onboarding/auth.rs", 1921, "cfg", "#[cfg(test)]", "mod gateway_tests;");
  ("src/onboarding/auth.rs", 1922, "path", "#[path = \"gateway_tests.rs\"]", "mod gateway_tests;");
  ("src/onboarding/bedrock.rs", 831, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/onboarding/bedrock.rs", 832, "path", "#[path = \"bedrock_tests.rs\"]", "mod tests;");
  ("src/onboarding/bedrock_tests.rs", 5, "test", "#[test]", "fn gov_cloud_guidance_requires_acknowledgement() {");
  ("src/onboarding/bedrock_tests.rs", 27, "test", "#[test]", "fn gov_cloud_guidance_scrolls_in_short_panes() {");
  ("src/onboarding/bedrock_tests.rs", 86, "test", "#[test]", "fn discovery_prioritizes_profiles_and_groups_other_sign_in_methods() {");
  ("src/onboarding/bedrock_tests.rs", 384, "test", "#[test]", "fn credential_entries_share_region_and_keep_aws_secrets_hidden() {");
  ("src/onboarding/gateway_tests.rs", 1, "cfg", "#![cfg(test)]", "use super::*;");
  ("src/onboarding/gateway_tests.rs", 32, "tokio::test", "#[tokio::test]", "async fn select_a_saved_gateway_during_sign_in() -> color_eyre::Result<()> {");
  ("src/onboarding/gateway_tests.rs", 78, "tokio::test", "#[tokio::test]", "async fn create_highlights_the_saved_gateway_until_explicitly_selected() -> color_eyre::Result<()> {");
  ("src/onboarding/gateway_tests.rs", 183, "tokio::test", "#[tokio::test]", "async fn gateway_oauth_displays_the_browser_link_and_retry_action() {");
  ("src/onboarding/gcp_tests.rs", 1, "cfg", "#![cfg(test)]", "//! Exercises Google Cloud onboarding through the widget and embedded app-server.");
  ("src/onboarding/gcp_tests.rs", 16, "tokio::test", "#[tokio::test]", "async fn gcp_menu_gating_and_setup_flow() {");
  ("src/onboarding/onboarding_screen.rs", 1050, "cfg", "#[cfg(test)]", "mod tests {");
  ("src/onboarding/onboarding_screen.rs", 1069, "tokio::test", "#[tokio::test]", "async fn folder_disconnect_wins_over_queued_enter() {");
  ("src/onboarding/onboarding_screen.rs", 1077, "test", "#[test]", "fn suppresses_printable_quit_key_during_api_key_entry() {");
  ("src/onboarding/onboarding_screen.rs", 1089, "test", "#[test]", "fn does_not_suppress_printable_quit_key_when_api_key_input_is_empty() {");
  ("src/onboarding/onboarding_screen.rs", 1101, "test", "#[test]", "fn does_not_suppress_control_quit_key_during_api_key_entry() {");
  ("src/onboarding/onboarding_screen.rs", 1113, "test", "#[test]", "fn does_not_suppress_when_not_in_api_key_entry() {");
  ("src/onboarding/onboarding_screen.rs", 1125, "test", "#[test]", "fn buffered_enter_is_discarded_when_trust_step_becomes_active() {");
  ("src/onboarding/onboarding_screen.rs", 1191, "tokio::test", "#[tokio::test]", "async fn restricted_acceptance_and_cancellation_do_not_persist_trust() {");
  ("src/onboarding/onboarding_screen.rs", 1223, "tokio::test", "#[tokio::test]", "async fn trust_persistence_failure_keeps_trust_step_in_progress() {");
  ("src/onboarding/trust_directory.rs", 278, "cfg", "#[cfg(test)]", "mod tests {");
  ("src/onboarding/trust_directory.rs", 307, "test", "#[test]", "fn release_event_does_not_change_selection() {");
  ("src/onboarding/trust_directory.rs", 339, "test", "#[test]", "fn fragmented_terminal_response_cannot_grant_directory_trust() {");
  ("src/onboarding/trust_directory.rs", 357, "test", "#[test]", "fn renders_snapshot_for_git_repo() {");
  ("src/onboarding/trust_directory.rs", 374, "test", "#[test]", "fn distinct_trust_targets_remain_visible() {");
  ("src/onboarding/trust_directory.rs", 393, "test", "#[test]", "fn directory_change_consent_can_keep_current_directory() {");
  ("src/onboarding/trust_directory.rs", 407, "test", "#[test]", "fn renders_snapshot_for_remote_git_subdirectory() {");
  ("src/onboarding/trust_directory.rs", 435, "test", "#[test]", "fn renders_restricted_folder() {");
  ("src/onboarding/trust_directory.rs", 457, "test", "#[test]", "fn renders_snapshot_for_trust_error() {");
  ("src/onboarding/trust_directory.rs", 473, "test", "#[test]", "fn picker_wraps_paths_and_restricted_actions() {");
  ("src/onboarding/trust_directory.rs", 489, "test", "#[test]", "fn long_paths_keep_disclosure_and_choices_visible() {");
  ("src/onboarding/welcome.rs", 155, "cfg", "#[cfg(test)]", "mod tests {");
  ("src/onboarding/welcome.rs", 172, "test", "#[test]", "fn welcome_renders_animation_on_first_draw() {");
  ("src/onboarding/welcome.rs", 190, "test", "#[test]", "fn welcome_skips_animation_below_height_breakpoint() {");
  ("src/onboarding/welcome.rs", 205, "test", "#[test]", "fn welcome_logo_layout() {");
  ("src/oss_selection.rs", 394, "cfg", "#[cfg(test)]", "mod tests {");
  ("src/oss_selection.rs", 398, "test", "#[test]", "fn ctrl_h_l_move_provider_selection() {");
  ("src/oss_selection.rs", 409, "tokio::test", "#[tokio::test]", "async fn localhost_probe_succeeds_with_invalid_inherited_ca_bundle() {");
  ("src/oss_selection.rs", 460, "cfg", "#[cfg(test)]", "mod presentation_tests;");
  ("src/oss_selection.rs", 461, "path", "#[path = \"oss_selection_tests.rs\"]", "mod presentation_tests;");
  ("src/oss_selection_tests.rs", 8, "test", "#[test]", "fn provider_picker_snapshots() {");
  ("src/oss_selection_tests.rs", 54, "test", "#[test]", "fn navigation_wraps_without_confirming() {");
  ("src/oss_selection_tests.rs", 70, "test", "#[test]", "fn shortcuts_select_the_provider_even_when_unavailable() {");
  ("src/pager_overlay/scrolling.rs", 42, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/pager_overlay/scrolling.rs", 43, "path", "#[path = \"scrolling_tests.rs\"]", "mod tests;");
  ("src/pager_overlay/scrolling_tests.rs", 17, "test", "#[test]", "fn scrolled_static_renderables_match_clipped_buffer_slices() {");
  ("src/pager_overlay/scrolling_tests.rs", 71, "test", "#[test]", "fn fallback_handles_offsets_near_maximum_height() {");
  ("src/pager_overlay/transcript_tests.rs", 10, "derive", "#[derive(Debug)]", "struct TestCell {");
  ("src/pager_overlay/transcript_tests.rs", 32, "test", "#[test]", "fn empty_pending_select_mode_closes_instead_of_retaining_overlay_focus() {");
  ("src/pager_overlay/transcript_tests.rs", 45, "tokio::test", "#[tokio::test]", "async fn select_enter_closes_and_remapped_action_marks_in_the_inline_overlay() -> Result<()> {");
  ("src/pager_overlay/transcript_tests.rs", 127, "test", "#[test]", "fn copy_notice_completes_without_a_selection_and_ignores_stale_results() {");
  ("src/pager_overlay/transcript_tests.rs", 153, "test", "#[test]", "fn scrolling_prepend_and_resize_preserve_reading_content() {");
  ("src/pager_overlay/transcript_tests.rs", 185, "test", "#[test]", "fn repeated_prepend_keeps_fork_lineage_first() {");
  ("src/pager_overlay/transcript_tests.rs", 208, "tokio::test", "#[tokio::test]", "async fn activity_hint_uses_the_configured_pager_jump_binding() -> Result<()> {");
  ("src/pager_overlay/transcript_tests.rs", 267, "tokio::test", "#[tokio::test]", "async fn pager_bindings_use_rendered_page_height_and_keep_control_f_navigation() -> Result<()> {");
  ("src/pager_overlay/transcript_tests.rs", 300, "tokio::test", "#[tokio::test]", "async fn focus_loss_stops_edge_drag_and_preserves_selection_after_focus_returns() -> Result<()> {");
  ("src/pager_overlay/transcript_tests.rs", 406, "tokio::test", "#[tokio::test]", "async fn opening_find_retains_the_selected_mutable_revision() -> Result<()> {");
  ("src/pager_overlay/transcript_tests.rs", 474, "test", "#[test]", "fn jump_top_requests_older_history_from_the_bottom() {");
  ("src/pager_overlay/transcript_tests.rs", 490, "tokio::test", "#[tokio::test]", "async fn paged_yank_copies_once_unless_canceled_or_failed() -> Result<()> {");
  ("src/pager_overlay/transcript_tests.rs", 551, "tokio::test", "#[tokio::test]", "async fn jump_top_holds_the_visible_page_until_all_history_arrives() -> Result<()> {");
  ("src/pager_overlay/transcript_tests.rs", 618, "test", "#[test]", "fn highlighting_reveals_prompt_body_when_only_padding_is_visible() {");
  ("src/pager_overlay/transcript_tests.rs", 653, "test", "#[test]", "fn transcript_overlay_snapshots_paginated_history_states() {");
  ("src/pager_overlay/transcript_tests.rs", 678, "tokio::test", "#[tokio::test]", "async fn reaching_the_loaded_top_reveals_only_the_next_page_with_reduced_motion() -> Result<()> {");
  ("src/pager_overlay/transcript_tests.rs", 748, "test", "#[test]", "fn transcript_overlay_preserves_semantic_web_links() {");
  ("src/pager_overlay/transcript_tests.rs", 769, "test", "#[test]", "fn transcript_overlay_preserves_live_tail_when_prepending_history() {");
  ("src/pager_overlay/transcript_tests.rs", 799, "test", "#[test]", "fn transcript_overlay_absorbs_older_tail_into_live_without_duplicate_cells() {");
  ("src/pager_overlay/transcript_tests.rs", 842, "test", "#[test]", "fn transcript_overlay_live_tail_preserves_semantic_web_links() {");
  ("src/pager_overlay/transcript_tests.rs", 872, "test", "#[test]", "fn transcript_overlay_reuses_identical_live_keys_only_when_cacheable() {");
  ("src/pager_overlay/transcript_tests.rs", 915, "test", "#[test]", "fn transcript_overlay_history_rebuild_preserves_only_the_live_tail() {");
  ("src/pager_overlay/transcript_tests.rs", 969, "test", "#[test]", "fn transcript_overlay_consolidation_remaps_highlight_inside_range() {");
  ("src/pager_overlay/transcript_tests.rs", 996, "test", "#[test]", "fn transcript_overlay_consolidation_remaps_highlight_after_range() {");
  ("src/pager_overlay/transcript_tests.rs", 1038, "test", "#[test]", "fn completing_agent_and_plan_streams_preserves_reading_in_later_fragments() {");
  ("src/pager_overlay/transcript_tests.rs", 1128, "tokio::test", "#[tokio::test]", "async fn navigation_supersedes_home_before_and_after_the_first_draw() {");
  ("src/pager_overlay/transcript_tests.rs", 1195, "tokio::test", "#[tokio::test]", "async fn thread_links_return_navigation_to_the_overlay_owner() -> Result<()> {");
  ("src/pager_overlay.rs", 12, "cfg", "#[cfg(test)]", "mod transcript_tests;");
  ("src/pager_overlay.rs", 13, "path", "#[path = \"pager_overlay/transcript_tests.rs\"]", "mod transcript_tests;");
  ("src/pager_overlay.rs", 520, "cfg", "#[cfg(test)]", "mod tests {");
  ("src/pager_overlay.rs", 558, "test", "#[test]", "fn footer_hints_display_chords_without_internal_dispatch_keys() {");
  ("src/pager_overlay.rs", 579, "test", "#[test]", "fn static_overlay_snapshot_basic() {");
  ("src/pager_overlay.rs", 593, "test", "#[test]", "fn static_overlay_wraps_long_lines() {");
  ("src/pager_overlay.rs", 605, "test", "#[test]", "fn pager_view_content_height_counts_renderables() {");
  ("src/permission_discovery.rs", 20, "cfg", "#[cfg(test)]", "use codex_utils_approval_presets::builtin_approval_presets;");
  ("src/permission_discovery.rs", 33, "cfg", "#[cfg(test)]", "pub(crate) fn local(config: &Config) -> Self {");
  ("src/permission_discovery.rs", 181, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/permission_discovery.rs", 182, "path", "#[path = \"permission_discovery_tests.rs\"]", "mod tests;");
  ("src/permission_discovery_tests.rs", 10, "tokio::test", "#[tokio::test]", "async fn discovery_preserves_config_scope_and_bounds_server_requests() {");
  ("src/permission_discovery_tests.rs", 186, "tokio::test", "#[tokio::test]", "async fn cloud_discovery_reports_server_selected_permissions_without_sending_requests() {");
  ("src/pets/ambient.rs", 31, "cfg", "#[cfg(test)]", "use super::model::AnimationFrame;");
  ("src/pets/ambient.rs", 212, "cfg", "#[cfg(test)]", "pub(crate) fn set_image_support_for_tests(&mut self, support: PetImageSupport) {");
  ("src/pets/ambient.rs", 379, "cfg", "#[cfg(test)]", "fn default_image_support() -> PetImageSupport {");
  ("src/pets/ambient.rs", 472, "cfg", "#[cfg(test)]", "pub(crate) fn test_ambient_pet(");
  ("src/pets/ambient.rs", 504, "cfg", "#[cfg(test)]", "fn test_animation() -> Animation {");
  ("src/pets/ambient.rs", 522, "cfg", "#[cfg(test)]", "mod tests {");
  ("src/pets/ambient.rs", 527, "test", "#[test]", "fn notification_labels_match_codex_app_vocabulary() {");
  ("src/pets/ambient.rs", 535, "test", "#[test]", "fn active_pet_tracks_keep_playing_but_ready_settles_into_idle() {");
  ("src/pets/ambient.rs", 559, "test", "#[test]", "fn animation_frame_uses_per_frame_duration() {");
  ("src/pets/ambient.rs", 580, "test", "#[test]", "fn reduced_motion_uses_stable_first_frame_and_schedules_no_follow_up() {");
  ("src/pets/asset_pack.rs", 181, "cfg", "#[cfg(test)]", "pub(crate) fn write_test_pack(codex_home: &Path) {");
  ("src/pets/asset_pack.rs", 191, "cfg", "#[cfg(test)]", "mod tests {");
  ("src/pets/asset_pack.rs", 196, "test", "#[test]", "fn builtin_pet_url_uses_public_cdn_path() {");
  ("src/pets/asset_pack.rs", 208, "test", "#[test]", "fn oversized_download_chunk_is_rejected() {");
  ("src/pets/asset_pack.rs", 224, "test", "#[test]", "fn write_test_pack_installs_all_builtins() {");
  ("src/pets/catalog.rs", 3, "cfg", "#[cfg(test)]", "use std::fs;");
  ("src/pets/catalog.rs", 5, "cfg", "#[cfg(test)]", "use std::io::Cursor;");
  ("src/pets/catalog.rs", 7, "cfg", "#[cfg(test)]", "use std::sync::LazyLock;");
  ("src/pets/catalog.rs", 80, "cfg", "#[cfg(test)]", "pub(super) fn write_test_spritesheet(path: &std::path::Path) {");
  ("src/pets/frames.rs", 73, "cfg", "#[cfg(test)]", "mod tests {");
  ("src/pets/frames.rs", 82, "test", "#[test]", "fn prepare_png_frames_slices_spritesheet_without_external_command() {");
  ("src/pets/image_protocol.rs", 26, "cfg", "#[cfg(test)]", "pub(crate) use crate::terminal_capabilities::images::PetImageUnsupportedReason;");
  ("src/pets/image_protocol.rs", 195, "cfg", "#[cfg(test)]", "mod tests {");
  ("src/pets/image_protocol.rs", 203, "test", "#[test]", "fn kitty_png_transmission_encodes_inline_data() {");
  ("src/pets/image_protocol.rs", 244, "test", "#[test]", "fn tmux_passthrough_wraps_and_escapes_control_sequence() {");
  ("src/pets/image_protocol.rs", 254, "test", "#[test]", "fn parses_protocol_selection() {");
  ("src/pets/image_protocol.rs", 270, "test", "#[test]", "fn auto_protocol_requires_virtual_placements_inside_tmux() {");
  ("src/pets/image_protocol.rs", 293, "test", "#[test]", "fn explicit_protocol_still_resolves_inside_tmux() {");
  ("src/pets/image_protocol.rs", 308, "test", "#[test]", "fn sixel_frame_encodes_without_external_crate() {");
  ("src/pets/image_protocol.rs", 325, "test", "#[test]", "fn kitty_file_png_transmission_encodes_local_file_reference() {");
  ("src/pets/mod.rs", 38, "cfg", "#[cfg(test)]", "pub(crate) use ambient::test_ambient_pet;");
  ("src/pets/mod.rs", 41, "cfg", "#[cfg(test)]", "pub(crate) use asset_pack::write_test_pack;");
  ("src/pets/mod.rs", 46, "cfg", "#[cfg(test)]", "pub(crate) use image_protocol::PetImageUnsupportedReason;");
  ("src/pets/mod.rs", 316, "cfg", "#[cfg(test)]", "mod tests {");
  ("src/pets/mod.rs", 329, "test", "#[test]", "fn ambient_pet_image_restores_cursor_after_drawing() {");
  ("src/pets/mod.rs", 360, "test", "#[test]", "fn kitty_pet_image_clear_deletes_without_moving_cursor() {");
  ("src/pets/mod.rs", 418, "test", "#[test]", "fn kitty_local_file_pet_image_uses_file_reference_without_inline_payload() {");
  ("src/pets/mod.rs", 457, "test", "#[test]", "fn sixel_pet_image_clears_cell_area_before_redrawing() {");
  ("src/pets/mod.rs", 488, "test", "#[test]", "fn sixel_pet_image_clear_erases_last_drawn_area() {");
  ("src/pets/mod.rs", 523, "test", "#[test]", "fn missing_frame_is_an_asset_error() {");
  ("src/pets/mod.rs", 546, "test", "#[test]", "fn writer_failure_is_a_terminal_error() {");
  ("src/pets/model.rs", 634, "cfg", "#[cfg(test)]", "mod tests {");
  ("src/pets/model.rs", 665, "test", "#[test]", "fn load_builtin_pet_uses_app_catalog_storage() {");
  ("src/pets/model.rs", 686, "test", "#[test]", "fn app_idle_animation_uses_calm_loop() {");
  ("src/pets/model.rs", 696, "test", "#[test]", "fn app_notification_states_use_expected_rows() {");
  ("src/pets/model.rs", 714, "test", "#[test]", "fn custom_task_tracks_follow_state_and_other_tracks_honor_manifest() {");
  ("src/pets/model.rs", 744, "test", "#[test]", "fn load_pet_directory_uses_app_pet_manifest_defaults() {");
  ("src/pets/model.rs", 760, "test", "#[test]", "fn frame_cache_key_changes_with_spritesheet_contents() {");
  ("src/pets/model.rs", 778, "test", "#[test]", "fn frame_cache_key_changes_with_frame_spec() {");
  ("src/pets/model.rs", 797, "test", "#[test]", "fn load_pet_json_path_uses_containing_directory() {");
  ("src/pets/model.rs", 811, "test", "#[test]", "fn custom_pet_selector_loads_codex_home_pet_manifest() {");
  ("src/pets/model.rs", 834, "test", "#[test]", "fn custom_pet_selector_falls_back_to_legacy_avatar_manifest() {");
  ("src/pets/model.rs", 857, "test", "#[test]", "fn custom_pet_rejects_spritesheet_path_escape() {");
  ("src/pets/model.rs", 883, "test", "#[test]", "fn custom_pet_rejects_zero_frame_dimensions() {");
  ("src/pets/model.rs", 901, "test", "#[test]", "fn custom_pet_rejects_frame_grid_that_does_not_cover_spritesheet() {");
  ("src/pets/model.rs", 919, "test", "#[test]", "fn custom_pet_rejects_excessive_frame_count() {");
  ("src/pets/model.rs", 934, "test", "#[test]", "fn custom_pet_rejects_empty_animation_frames() {");
  ("src/pets/model.rs", 954, "test", "#[test]", "fn custom_pet_rejects_animation_frame_outside_grid() {");
  ("src/pets/model.rs", 974, "test", "#[test]", "fn custom_pet_rejects_invalid_animation_fps() {");
  ("src/pets/model.rs", 994, "test", "#[test]", "fn custom_pet_rejects_animation_fallback_to_missing_animation() {");
  ("src/pets/picker.rs", 196, "cfg", "#[cfg(test)]", "mod tests {");
  ("src/pets/picker.rs", 235, "test", "#[test]", "fn picker_lists_app_bundled_and_custom_pets() {");
  ("src/pets/picker.rs", 272, "test", "#[test]", "fn picker_preselects_codex_without_marking_it_current_when_no_pet_is_configured() {");
  ("src/pets/picker.rs", 286, "test", "#[test]", "fn picker_marks_disabled_pet_as_current() {");
  ("src/pets/picker.rs", 305, "test", "#[test]", "fn picker_imports_legacy_avatar_manifests() {");
  ("src/pets/preview.rs", 149, "cfg", "#[cfg(test)]", "mod tests {");
  ("src/pets/preview.rs", 153, "test", "#[test]", "fn centered_text_area_centers_vertically() {");
  ("src/pets/sixel.rs", 251, "cfg", "#[cfg(test)]", "mod tests {");
  ("src/pets/sixel.rs", 257, "test", "#[test]", "fn encodes_red_pixel_with_palette_and_pixel_data() {");
  ("src/pets/sixel.rs", 268, "test", "#[test]", "fn transparent_pixels_do_not_emit_palette_or_pixel_data() {");
  ("src/pets/sixel.rs", 279, "test", "#[test]", "fn multi_band_images_advance_to_next_sixel_band() {");
  ("src/pets/sixel.rs", 297, "test", "#[test]", "fn repeated_cells_use_sixel_run_length_encoding() {");
  ("src/pets/sixel.rs", 310, "test", "#[test]", "fn rejects_mismatched_rgba_buffer_length() {");
  ("src/reactive/edits.rs", 150, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/reactive/edits.rs", 151, "path", "#[path = \"edits_tests.rs\"]", "mod tests;");
  ("src/reactive/edits_tests.rs", 1, "cfg", "#![cfg(test)]", "use super::Edits;");
  ("src/reactive/edits_tests.rs", 15, "tokio::test", "#[tokio::test]", "async fn superseded_errors_stay_hidden_and_the_latest_error_restores_confirmed_state() {");
  ("src/reactive/edits_tests.rs", 45, "tokio::test", "#[tokio::test]", "async fn title_rollback_respects_server_updates_and_delayed_echoes() {");
  ("src/reactive.rs", 198, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/reactive.rs", 199, "path", "#[path = \"reactive_tests.rs\"]", "mod tests;");
  ("src/reactive_tests.rs", 1, "cfg", "#![cfg(test)]", "use super::*;");
  ("src/reactive_tests.rs", 7, "tokio::test", "#[tokio::test(start_paused = true)]", "async fn bindings_share_work_and_keep_the_last_value_on_refresh_failure() {");
  ("src/reactive_tests.rs", 26, "tokio::test", "#[tokio::test]", "async fn clearing_detaches_old_results_and_changing_input_cancels_orphaned_reads() {");
  ("src/reactive_tests.rs", 55, "tokio::test", "#[tokio::test(start_paused = true)]", "async fn guarded_refresh_retains_cached_history_until_revocation() {");
  ("src/reactive_tests.rs", 83, "tokio::test", "#[tokio::test(flavor = \"multi_thread\", worker_threads = 2)]", "async fn task_progress_and_cancellation_do_not_require_ui_polls() -> color_eyre::Result<()> {");
  ("src/realtime_call.rs", 208, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/realtime_call.rs", 209, "path", "#[path = \"realtime_call_tests.rs\"]", "mod tests;");
  ("src/realtime_call_tests.rs", 1, "cfg", "#![cfg(test)]", "//! Verify local voice calls use the selected auth mode and retain their credential lifecycle.");
  ("src/realtime_call_tests.rs", 77, "tokio::test", "#[tokio::test(flavor = \"multi_thread\", worker_threads = 2)]", "async fn local_calls_share_runtime_and_follow_auth_changes() -> Result<()> {");
  ("src/realtime_call_tests.rs", 231, "tokio::test", "#[tokio::test(flavor = \"multi_thread\", worker_threads = 2)]", "async fn local_calls_require_chatgpt_even_with_provider_credentials() -> Result<()> {");
  ("src/recap/mod.rs", 46, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/recap/mod.rs", 47, "path", "#[path = \"recap_tests.rs\"]", "mod tests;");
  ("src/recap/recap_tests.rs", 2, "cfg", "#![cfg(test)]", "use super::film::Card;");
  ("src/recap/recap_tests.rs", 27, "tokio::test", "#[tokio::test]", "async fn invitation_navigates_with_arrows_and_accepts_with_enter() {");
  ("src/recap/recap_tests.rs", 54, "tokio::test", "#[tokio::test]", "async fn usage_menu_keeps_the_recap_available_after_watching() -> anyhow::Result<()> {");
  ("src/recap/recap_tests.rs", 95, "tokio::test", "#[tokio::test]", "async fn counts_local_prompts_but_skips_side_chats_and_other_accounts() -> anyhow::Result<()> {");
  ("src/recap/recap_tests.rs", 224, "test", "#[test]", "fn player_prompts() -> std::io::Result<()> {");
  ("src/recap/recap_tests.rs", 296, "test", "#[test]", "fn marine_details() {");
  ("src/recap/recap_tests.rs", 320, "test", "#[test]", "fn farewell_blossom() {");
  ("src/recap/recap_tests.rs", 343, "test", "#[test]", "fn optional_scenes_and_cues_follow_activity() {");
  ("src/recap/recap_tests.rs", 397, "test", "#[test]", "fn work_captions_agree_with_their_counts() {");
  ("src/render/highlight.rs", 72, "cfg", "#[cfg(test)]", "thread_local! {");
  ("src/render/highlight.rs", 115, "cfg", "#[cfg(test)]", "let initialized = TEST_THEME.with(|theme| theme.get().is_some());");
  ("src/render/highlight.rs", 259, "cfg", "#[cfg(test)]", "TEST_THEME.with(|theme| {");
  ("src/render/highlight.rs", 277, "cfg", "#[cfg(test)]", "TEST_THEME_REVISION.with(|revision| revision.set(revision.get().wrapping_add(1)));");
  ("src/render/highlight.rs", 287, "cfg", "#[cfg(test)]", "TEST_THEME_REVISION.with(std::cell::Cell::get)");
  ("src/render/highlight.rs", 805, "cfg", "#[cfg(test)]", "mod tests {");
  ("src/render/highlight.rs", 817, "test", "#[test]", "fn active_theme_and_revision_are_isolated_between_test_threads() {");
  ("src/render/highlight.rs", 940, "test", "#[test]", "fn highlight_rust_has_keyword_style() {");
  ("src/render/highlight.rs", 956, "test", "#[test]", "fn highlight_unknown_lang_falls_back() {");
  ("src/render/highlight.rs", 973, "test", "#[test]", "fn fallback_trailing_newline_no_phantom_line() {");
  ("src/render/highlight.rs", 988, "test", "#[test]", "fn highlight_empty_string() {");
  ("src/render/highlight.rs", 995, "test", "#[test]", "fn highlight_bash_preserves_content() {");
  ("src/render/highlight.rs", 1009, "test", "#[test]", "fn highlight_bash_preserves_plain_lines_for_long_tokens() {");
  ("src/render/highlight.rs", 1020, "test", "#[test]", "fn highlight_crlf_strips_carriage_return() {");
  ("src/render/highlight.rs", 1037, "test", "#[test]", "fn style_conversion_correctness() {");
  ("src/render/highlight.rs", 1068, "test", "#[test]", "fn convert_style_suppresses_underline() {");
  ("src/render/highlight.rs", 1097, "test", "#[test]", "fn style_conversion_uses_ansi_named_color_when_alpha_is_zero_low_index() {");
  ("src/render/highlight.rs", 1118, "test", "#[test]", "fn style_conversion_uses_indexed_color_when_alpha_is_zero_high_index() {");
  ("src/render/highlight.rs", 1142, "test", "#[test]", "fn style_conversion_uses_terminal_default_when_alpha_is_one() {");
  ("src/render/highlight.rs", 1163, "test", "#[test]", "fn style_conversion_unexpected_alpha_falls_back_to_rgb() {");
  ("src/render/highlight.rs", 1187, "test", "#[test]", "fn ansi_palette_color_maps_ansi_white_to_gray() {");
  ("src/render/highlight.rs", 1192, "test", "#[test]", "fn ansi_family_themes_use_terminal_palette_colors_not_rgb() {");
  ("src/render/highlight.rs", 1223, "test", "#[test]", "fn ansi_family_foreground_palette_snapshot() {");
  ("src/render/highlight.rs", 1236, "test", "#[test]", "fn highlight_multiline_python() {");
  ("src/render/highlight.rs", 1244, "test", "#[test]", "fn highlight_code_to_styled_spans_returns_none_for_unknown() {");
  ("src/render/highlight.rs", 1249, "test", "#[test]", "fn highlight_code_prefix_preserves_multiline_styles() {");
  ("src/render/highlight.rs", 1257, "test", "#[test]", "fn highlight_markdown_preserves_content() {");
  ("src/render/highlight.rs", 1268, "test", "#[test]", "fn highlight_large_input_falls_back() {");
  ("src/render/highlight.rs", 1277, "test", "#[test]", "fn long_single_line_bash_skips_highlighting_and_preserves_text() {");
  ("src/render/highlight.rs", 1289, "test", "#[test]", "fn highlight_many_lines_falls_back() {");
  ("src/render/highlight.rs", 1298, "test", "#[test]", "fn highlight_many_lines_no_trailing_newline_falls_back() {");
  ("src/render/highlight.rs", 1313, "test", "#[test]", "fn find_syntax_resolves_languages_and_aliases() {");
  ("src/render/highlight.rs", 1379, "test", "#[test]", "fn diff_scope_backgrounds_prefer_markup_scope_then_diff_fallback() {");
  ("src/render/highlight.rs", 1399, "test", "#[test]", "fn diff_scope_backgrounds_return_none_when_no_background_scope_matches() {");
  ("src/render/highlight.rs", 1416, "test", "#[test]", "fn foreground_style_for_scopes_reads_matching_theme_scope() {");
  ("src/render/highlight.rs", 1433, "test", "#[test]", "fn foreground_style_for_scopes_uses_first_scope_with_foreground() {");
  ("src/render/highlight.rs", 1450, "test", "#[test]", "fn bundled_theme_can_provide_diff_scope_backgrounds() {");
  ("src/render/highlight.rs", 1461, "test", "#[test]", "fn custom_tmtheme_diff_scope_backgrounds_are_resolved() {");
  ("src/render/highlight.rs", 1486, "test", "#[test]", "fn parse_theme_name_covers_all_variants() {");
  ("src/render/highlight.rs", 1546, "test", "#[test]", "fn parse_theme_name_returns_none_for_unknown() {");
  ("src/render/highlight.rs", 1552, "test", "#[test]", "fn load_custom_theme_from_tmtheme_file() {");
  ("src/render/highlight.rs", 1562, "test", "#[test]", "fn load_custom_theme_returns_none_for_missing() {");
  ("src/render/highlight.rs", 1568, "test", "#[test]", "fn validate_theme_name_none_for_bundled() {");
  ("src/render/highlight.rs", 1575, "test", "#[test]", "fn validate_theme_name_none_when_no_override() {");
  ("src/render/highlight.rs", 1580, "test", "#[test]", "fn validate_theme_name_warns_for_missing_custom() {");
  ("src/render/highlight.rs", 1592, "test", "#[test]", "fn validate_theme_name_none_when_custom_file_is_valid() {");
  ("src/render/highlight.rs", 1604, "test", "#[test]", "fn validate_theme_name_warns_when_custom_file_is_invalid() {");
  ("src/render/highlight.rs", 1623, "test", "#[test]", "fn list_available_themes_excludes_invalid_custom_files() {");
  ("src/render/highlight.rs", 1647, "test", "#[test]", "fn list_available_themes_returns_stable_sorted_order() {");
  ("src/render/highlight.rs", 1671, "test", "#[test]", "fn parse_theme_name_is_exhaustive() {");
  ("src/render/highlight.rs", 1735, "cfg", "#[cfg(test)]", "mod model_tests;");
  ("src/render/highlight.rs", 1736, "path", "#[path = \"highlight_model_tests.rs\"]", "mod model_tests;");
  ("src/render/highlight_model_tests.rs", 6, "test", "#[test]", "fn model_theme_files_preserve_custom_precedence_and_invalid_file_warnings() {");
  ("src/render/highlight_streaming.rs", 117, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/render/highlight_streaming.rs", 118, "path", "#[path = \"highlight_streaming_tests.rs\"]", "mod tests;");
  ("src/render/highlight_streaming_tests.rs", 9, "test", "#[test]", "fn appended_lines_preserve_multiline_syntax_state() {");
  ("src/render/highlight_streaming_tests.rs", 27, "test", "#[test]", "fn empty_and_unknown_language_fences_append() {");
  ("src/render/highlight_streaming_tests.rs", 36, "test", "#[test]", "fn incomplete_lines_and_theme_changes_discard_state() {");
  ("src/render/highlight_streaming_tests.rs", 49, "test", "#[test]", "fn crossing_each_highlighting_limit_requires_a_canonical_render() {");
  ("src/render/line_utils.rs", 45, "cfg", "#[cfg(test)]", "pub fn is_blank_line_spaces_only(line: &Line<'_>) -> bool {");
  ("src/render/renderable.rs", 499, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/render/renderable.rs", 500, "path", "#[path = \"renderable_tests.rs\"]", "mod tests;");
  ("src/render/renderable_tests.rs", 21, "test", "#[test]", "fn flex_redistributes_space_unused_by_short_children() {");
  ("src/render/renderable_tests.rs", 46, "test", "#[test]", "fn flex_reserves_non_flex_space_before_flexible_children() {");
  ("src/render/renderable_tests.rs", 75, "test", "#[test]", "fn flex_caches_child_height_across_frame_passes() {");
  ("src/rendered_selection.rs", 219, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/rendered_selection.rs", 220, "path", "#[path = \"footer_selection_tests.rs\"]", "mod tests;");
  ("src/resume_permissions.rs", 282, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/resume_permissions.rs", 283, "path", "#[path = \"resume_permissions_tests.rs\"]", "mod tests;");
  ("src/resume_permissions_tests.rs", 7, "tokio::test", "#[tokio::test]", "async fn only_direct_launch_choices_override_saved_permissions() -> color_eyre::Result<()> {");
  ("src/resume_picker/archive.rs", 196, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/resume_picker/archive.rs", 197, "path", "#[path = \"archive_tests.rs\"]", "mod tests;");
  ("src/resume_picker/archive_tests.rs", 67, "tokio::test", "#[tokio::test]", "async fn archive_shortcut_archives_selected_session_once() {");
  ("src/resume_picker/archive_tests.rs", 117, "test", "#[test]", "fn archive_request_rejects_current_session() {");
  ("src/resume_picker/archive_tests.rs", 136, "test", "#[test]", "fn archive_failure_preserves_session_and_reports_server_error() {");
  ("src/resume_picker/archive_tests.rs", 171, "test", "#[test]", "fn archive_shortcut_preserves_configured_list_binding() {");
  ("src/resume_picker/archive_tests.rs", 182, "test", "#[test]", "fn archive_footer_shows_shortcut_for_resume_sessions() {");
  ("src/resume_picker/archive_tests.rs", 198, "test", "#[test]", "fn archived_status_preserves_directory_filter_and_hides_archive_shortcut() {");
  ("src/resume_picker/archive_tests.rs", 263, "tokio::test", "#[tokio::test]", "async fn archived_session_restore_resumes_after_completion() {");
  ("src/resume_picker/archive_tests.rs", 313, "test", "#[test]", "fn archived_session_restore_failure_preserves_session_and_allows_retry() {");
  ("src/resume_picker/archive_tests.rs", 337, "tokio::test", "#[tokio::test]", "async fn archive_cloud_preserves_same_id_current_local_row_and_transcript() {");
  ("src/resume_picker/catalog.rs", 95, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/resume_picker/catalog.rs", 96, "path", "#[path = \"catalog_tests.rs\"]", "mod tests;");
  ("src/resume_picker/catalog_tests.rs", 1, "cfg", "#![cfg(test)]", "//! Source pagination, stale completions, and row-specific source routing.");
  ("src/resume_picker/catalog_tests.rs", 36, "test", "#[test]", "fn sources_progress_independently_and_retry_their_own_cursor() {");
  ("src/resume_picker/catalog_tests.rs", 79, "test", "#[test]", "fn reset_rejects_old_completions_without_finishing_new_requests() {");
  ("src/resume_picker/catalog_tests.rs", 100, "tokio::test", "#[tokio::test]", "async fn picker_selections_retain_each_rows_source() {");
  ("src/resume_picker/page_loading.rs", 39, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/resume_picker/page_loading.rs", 40, "path", "#[path = \"page_loading_tests.rs\"]", "mod tests;");
  ("src/resume_picker/page_loading_tests.rs", 6, "test", "#[test]", "fn directory_scope_changes_only_affect_the_next_listing_cycle() {");
  ("src/resume_picker/sources.rs", 288, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/resume_picker/sources.rs", 289, "path", "#[path = \"sources_tests.rs\"]", "mod tests;");
  ("src/resume_picker/sources_tests.rs", 1, "cfg", "#![cfg(test)]", "//! Exercises independent worker replies, stale pages, and action ownership.");
  ("src/resume_picker/sources_tests.rs", 80, "tokio::test", "#[tokio::test]", "async fn directory_filters_only_query_the_backend_that_owns_the_directory() {");
  ("src/resume_picker/sources_tests.rs", 175, "tokio::test", "#[tokio::test]", "async fn mixed_sources_keep_indexed_and_recovery_modes_separate() {");
  ("src/resume_picker/sources_tests.rs", 268, "tokio::test", "#[tokio::test]", "async fn sources_stream_rows_and_route_actions_to_each_source() {");
  ("src/resume_picker/sources_tests.rs", 434, "tokio::test", "#[tokio::test]", "async fn late_source_failure_clears_pending_cursor() {");
  ("src/resume_picker/sources_tests.rs", 480, "tokio::test", "#[tokio::test]", "async fn late_source_failure_finishes_catalog_progress() {");
  ("src/resume_picker/sources_tests.rs", 535, "tokio::test", "#[tokio::test]", "async fn single_source_initial_failure_preserves_fallback_error() {");
  ("src/resume_picker/sources_tests.rs", 592, "tokio::test", "#[tokio::test]", "async fn reset_rejects_old_replies_and_missing_sources_never_fall_back() {");
  ("src/resume_picker/sources_tests.rs", 639, "tokio::test", "#[tokio::test]", "async fn reset_does_not_restore_a_disconnected_source() {");
  ("src/resume_picker/sources_tests.rs", 691, "tokio::test", "#[tokio::test]", "async fn detached_picker_cleanup_drains_accepted_mutations() {");
  ("src/resume_picker/sources_tests.rs", 730, "tokio::test", "#[tokio::test]", "async fn partial_failure_keeps_healthy_rows_visible() {");
  ("src/resume_picker/sources_tests.rs", 792, "tokio::test", "#[tokio::test]", "async fn queued_partial_page_from_previous_listing_is_ignored() {");
  ("src/resume_picker.rs", 85, "cfg", "#[cfg(test)]", "mod color_tests;");
  ("src/resume_picker.rs", 86, "path", "#[path = \"resume_picker_color_tests.rs\"]", "mod color_tests;");
  ("src/resume_picker.rs", 89, "cfg", "#[cfg(test)]", "mod pagination_error_tests;");
  ("src/resume_picker.rs", 90, "path", "#[path = \"resume_picker_pagination_error_tests.rs\"]", "mod pagination_error_tests;");
  ("src/resume_picker.rs", 1297, "cfg_attr", "#[cfg_attr(test, derive(Debug, PartialEq))]", "struct Row {");
  ("src/resume_picker.rs", 4261, "cfg", "#[cfg(test)]", "mod tests {");
  ("src/resume_picker.rs", 4284, "tokio::test", "#[tokio::test]", "async fn cloud_picker_pages_send_desktop_originators() {");
  ("src/resume_picker.rs", 4471, "test", "#[test]", "fn row_display_preview_prefers_thread_name() {");
  ("src/resume_picker.rs", 4489, "tokio::test", "#[tokio::test]", "async fn linked_worktree_sessions_follow_directory_scope() {");
  ("src/resume_picker.rs", 4694, "test", "#[test]", "fn local_picker_thread_list_params_include_cwd_filter() {");
  ("src/resume_picker.rs", 4719, "tokio::test", "#[tokio::test]", "async fn local_db_first_treats_empty_later_page_as_end_of_db_listing() {");
  ("src/resume_picker.rs", 4753, "tokio::test", "#[tokio::test]", "async fn local_db_first_falls_back_when_initial_db_page_is_empty() {");
  ("src/resume_picker.rs", 4847, "tokio::test", "#[tokio::test]", "async fn local_db_first_accepts_db_thread_id_and_latest_history_mode() {");
  ("src/resume_picker.rs", 4896, "test", "#[test]", "fn row_search_matches_metadata_fields() {");
  ("src/resume_picker.rs", 4918, "test", "#[test]", "fn relative_time_formats_zero_seconds_as_now() {");
  ("src/resume_picker.rs", 4931, "test", "#[test]", "fn long_relative_time_uses_words() {");
  ("src/resume_picker.rs", 4948, "test", "#[test]", "fn expanded_session_details_include_metadata() {");
  ("src/resume_picker.rs", 5000, "test", "#[test]", "fn footer_prioritizes_active_sort_timestamp() {");
  ("src/resume_picker.rs", 5031, "test", "#[test]", "fn footer_marks_missing_branch() {");
  ("src/resume_picker.rs", 5050, "test", "#[test]", "fn footer_branch_expands_when_line_has_room() {");
  ("src/resume_picker.rs", 5067, "test", "#[test]", "fn footer_cwd_truncates_to_responsive_column() {");
  ("src/resume_picker.rs", 5089, "test", "#[test]", "fn footer_omits_cwd_when_hidden() {");
  ("src/resume_picker.rs", 5116, "test", "#[test]", "fn remote_thread_list_params_omit_provider_filter() {");
  ("src/resume_picker.rs", 5140, "test", "#[test]", "fn remote_thread_list_params_can_include_non_interactive_sources() {");
  ("src/resume_picker.rs", 5158, "test", "#[test]", "fn remote_picker_sends_cwd_filter_without_local_post_filtering() {");
  ("src/resume_picker.rs", 5203, "test", "#[test]", "fn remote_picker_does_not_filter_rows_by_local_cwd() {");
  ("src/resume_picker.rs", 5231, "test", "#[test]", "fn mixed_backend_resume_table_snapshot() {");
  ("src/resume_picker.rs", 5348, "test", "#[test]", "fn resume_search_error_snapshot() {");
  ("src/resume_picker.rs", 5394, "test", "#[test]", "fn hint_line_switches_esc_label_for_search_mode() {");
  ("src/resume_picker.rs", 5414, "test", "#[test]", "fn hint_line_labels_cancel_keys_as_exit_for_existing_session_resume_picker() {");
  ("src/resume_picker.rs", 5443, "test", "#[test]", "fn hint_line_switches_density_label() {");
  ("src/resume_picker.rs", 5475, "test", "#[test]", "fn hint_line_compacts_on_narrow_width() {");
  ("src/resume_picker.rs", 5499, "test", "#[test]", "fn hint_line_snapshot_uses_distributed_wide_footer() {");
  ("src/resume_picker.rs", 5518, "test", "#[test]", "fn hint_line_snapshot_uses_compact_footer() {");
  ("src/resume_picker.rs", 5539, "test", "#[test]", "fn hint_line_preserves_primary_action_labels_when_very_narrow() {");
  ("src/resume_picker.rs", 5568, "test", "#[test]", "fn hint_line_shows_loading_transcript_mode() {");
  ("src/resume_picker.rs", 5589, "test", "#[test]", "fn picker_footer_percent_reports_scroll_progress() {");
  ("src/resume_picker.rs", 5618, "test", "#[test]", "fn picker_footer_progress_label_shows_position_total_and_percent() {");
  ("src/resume_picker.rs", 5647, "test", "#[test]", "fn picker_footer_progress_label_uses_known_count_when_more_pages_exist() {");
  ("src/resume_picker.rs", 5676, "test", "#[test]", "fn picker_footer_progress_label_freezes_percent_while_loading() {");
  ("src/resume_picker.rs", 5712, "test", "#[test]", "fn picker_footer_percent_is_complete_when_not_scrollable() {");
  ("src/resume_picker.rs", 5735, "tokio::test", "#[tokio::test]", "async fn ctrl_o_toggles_density_without_typing_into_search() {");
  ("src/resume_picker.rs", 5758, "tokio::test", "#[tokio::test]", "async fn ctrl_t_requests_selected_session_transcript() {");
  ("src/resume_picker.rs", 5805, "tokio::test", "#[tokio::test]", "async fn transcript_loading_consumes_picker_input() {");
  ("src/resume_picker.rs", 5864, "tokio::test", "#[tokio::test]", "async fn escape_cancels_transcript_loading_and_restores_picker_navigation() {");
  ("src/resume_picker.rs", 5921, "tokio::test", "#[tokio::test]", "async fn transcript_loading_still_allows_ctrl_c_exit() {");
  ("src/resume_picker.rs", 5943, "test", "#[test]", "fn transcript_loading_overlay_snapshot() {");
  ("src/resume_picker.rs", 6012, "tokio::test", "#[tokio::test]", "async fn raw_ctrl_t_requests_selected_session_transcript() {");
  ("src/resume_picker.rs", 6052, "tokio::test", "#[tokio::test]", "async fn ctrl_t_on_row_without_thread_id_shows_inline_error() {");
  ("src/resume_picker.rs", 6088, "tokio::test", "#[tokio::test]", "async fn loaded_transcript_waits_for_loading_frame_before_opening_overlay() {");
  ("src/resume_picker.rs", 6243, "tokio::test", "#[tokio::test]", "async fn linked_transcript_handoff_restores_mouse_capture() {");
  ("src/resume_picker.rs", 6317, "tokio::test", "#[tokio::test]", "async fn cached_transcript_still_shows_loading_frame_before_opening_overlay() {");
  ("src/resume_picker.rs", 6368, "tokio::test", "#[tokio::test]", "async fn ctrl_o_persists_density_preference() {");
  ("src/resume_picker.rs", 6401, "tokio::test", "#[tokio::test]", "async fn ctrl_o_keeps_toggled_density_when_persistence_fails() {");
  ("src/resume_picker.rs", 6436, "tokio::test", "#[tokio::test]", "async fn raw_ctrl_o_toggles_density_without_typing_into_search() {");
  ("src/resume_picker.rs", 6459, "tokio::test", "#[tokio::test]", "async fn space_appends_to_search_query() {");
  ("src/resume_picker.rs", 6486, "tokio::test", "#[tokio::test]", "async fn ctrl_e_toggles_selected_session_expansion() {");
  ("src/resume_picker.rs", 6537, "tokio::test", "#[tokio::test]", "async fn raw_ctrl_e_toggles_selected_session_expansion() {");
  ("src/resume_picker.rs", 6574, "test", "#[test]", "fn toolbar_renders_sort_and_filter_tabs() {");
  ("src/resume_picker.rs", 6609, "test", "#[test]", "fn toolbar_compacts_on_narrow_width() {");
  ("src/resume_picker.rs", 6690, "test", "#[test]", "fn dense_session_snapshot_omits_cwd_in_cwd_filter() {");
  ("src/resume_picker.rs", 6704, "test", "#[test]", "fn dense_session_snapshot_drops_metadata_when_narrow() {");
  ("src/resume_picker.rs", 6714, "test", "#[test]", "fn dense_session_line_prefers_thread_name_over_preview() {");
  ("src/resume_picker.rs", 6746, "test", "#[test]", "fn dense_selected_summary_line_uses_full_width_selection_style() {");
  ("src/resume_picker.rs", 6766, "test", "#[test]", "fn dense_zebra_summary_line_uses_full_width_background() {");
  ("src/resume_picker.rs", 6785, "test", "#[test]", "fn comfortable_zebra_lines_use_full_width_background() {");
  ("src/resume_picker.rs", 6819, "test", "#[test]", "fn dense_session_snapshot_uses_no_blank_lines_between_rows() {");
  ("src/resume_picker.rs", 6865, "test", "#[test]", "fn expanded_session_snapshot() {");
  ("src/resume_picker.rs", 6940, "test", "#[test]", "fn narrow_session_snapshot() {");
  ("src/resume_picker.rs", 6993, "test", "#[test]", "fn session_list_more_indicators_snapshot() {");
  ("src/resume_picker.rs", 7048, "test", "#[test]", "fn density_toggle_clears_stale_more_indicator() {");
  ("src/resume_picker.rs", 7109, "test", "#[test]", "fn pageless_scrolling_deduplicates_and_keeps_order() {");
  ("src/resume_picker.rs", 7165, "test", "#[test]", "fn page_ingestion_globally_sorts_rows_and_preserves_selection() {");
  ("src/resume_picker.rs", 7238, "test", "#[test]", "fn ensure_minimum_rows_prefetches_when_underfilled() {");
  ("src/resume_picker.rs", 7273, "test", "#[test]", "fn ensure_minimum_rows_does_not_prefetch_when_comfortable_cards_fill_view() {");
  ("src/resume_picker.rs", 7309, "test", "#[test]", "fn ensure_minimum_rows_still_prefetches_when_dense_rows_underfill_view() {");
  ("src/resume_picker.rs", 7346, "test", "#[test]", "fn list_viewport_width_matches_rendered_list_inset() {");
  ("src/resume_picker.rs", 7352, "tokio::test", "#[tokio::test]", "async fn toggle_sort_key_reloads_with_new_sort() {");
  ("src/resume_picker.rs", 7395, "tokio::test", "#[tokio::test]", "async fn default_filter_focus_arrows_reload_with_new_filter() {");
  ("src/resume_picker.rs", 7448, "tokio::test", "#[tokio::test]", "async fn all_filter_can_switch_back_to_cwd_when_cwd_candidate_exists() {");
  ("src/resume_picker.rs", 7483, "tokio::test", "#[tokio::test]", "async fn status_changes_when_directory_filter_is_unavailable() {");
  ("src/resume_picker.rs", 7531, "tokio::test", "#[tokio::test]", "async fn page_navigation_uses_view_rows() {");
  ("src/resume_picker.rs", 7612, "tokio::test", "#[tokio::test]", "async fn page_and_jump_navigation_use_list_keymap() {");
  ("src/resume_picker.rs", 7675, "tokio::test", "#[tokio::test]", "async fn ctrl_c_exits_even_when_cancel_is_remapped_to_ctrl_c() {");
  ("src/resume_picker.rs", 7697, "tokio::test", "#[tokio::test]", "async fn end_jumps_to_last_known_row_and_starts_loading_more() {");
  ("src/resume_picker.rs", 7746, "tokio::test", "#[tokio::test]", "async fn enter_on_row_without_resolvable_thread_id_shows_inline_error() {");
  ("src/resume_picker.rs", 7788, "tokio::test", "#[tokio::test]", "async fn enter_on_pathless_thread_uses_thread_id() {");
  ("src/resume_picker.rs", 7833, "test", "#[test]", "fn app_server_row_keeps_pathless_threads() {");
  ("src/resume_picker.rs", 7880, "test", "#[test]", "fn thread_to_transcript_cells_renders_core_message_types() {");
  ("src/resume_picker.rs", 7987, "test", "#[test]", "fn thread_to_transcript_cells_hides_raw_reasoning_when_not_enabled() {");
  ("src/resume_picker.rs", 8069, "test", "#[test]", "fn thread_to_transcript_cells_retains_summary_and_raw_reasoning_when_enabled() {");
  ("src/resume_picker.rs", 8140, "tokio::test", "#[tokio::test]", "async fn moving_to_last_card_scrolls_when_cards_exceed_viewport() {");
  ("src/resume_picker.rs", 8183, "tokio::test", "#[tokio::test]", "async fn up_from_bottom_keeps_viewport_stable_when_card_remains_visible() {");
  ("src/resume_picker.rs", 8226, "tokio::test", "#[tokio::test]", "async fn up_scrolls_only_after_crossing_top_edge() {");
  ("src/resume_picker.rs", 8265, "test", "#[test]", "fn list_reports_more_rows_above_and_below() {");
  ("src/resume_picker.rs", 8302, "tokio::test", "#[tokio::test]", "async fn set_query_loads_until_match_and_respects_scan_cap() {");
  ("src/resume_picker.rs", 8453, "tokio::test", "#[tokio::test]", "async fn paste_appends_to_existing_query() {");
  ("src/resume_picker.rs", 8472, "tokio::test", "#[tokio::test]", "async fn whitespace_only_paste_is_ignored() {");
  ("src/resume_picker.rs", 8491, "tokio::test", "#[tokio::test]", "async fn paste_uses_existing_search_loading_path() {");
  ("src/resume_picker.rs", 8529, "tokio::test", "#[tokio::test]", "async fn esc_with_empty_query_starts_fresh() {");
  ("src/resume_picker.rs", 8550, "tokio::test", "#[tokio::test]", "async fn esc_with_query_clears_search_and_preserves_selected_result() {");
  ("src/resume_picker_color_tests.rs", 9, "test", "#[test]", "fn thread_colors_and_selection_contrast_in_both_picker_layouts() {");
  ("src/resume_picker_color_tests.rs", 116, "test", "#[test]", "fn loading_overlay_clears_inherited_selection_colors_and_reversal() {");
  ("src/resume_picker_color_tests.rs", 153, "test", "#[test]", "fn compact_picker_keeps_metadata_and_labeled_primary_actions() {");
  ("src/resume_picker_color_tests.rs", 241, "test", "#[test]", "fn reversed_selection_overrides_thread_color() {");
  ("src/resume_picker_color_tests.rs", 262, "tokio::test", "#[tokio::test]", "async fn narrow_toolbar_keeps_keyboard_focused_control_visible() {");
  ("src/resume_picker_pagination_error_tests.rs", 8, "tokio::test", "#[tokio::test]", "async fn later_page_error_preserves_loaded_sessions() {");
  ("src/resume_picker_transcript_preview.rs", 337, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/resume_picker_transcript_preview.rs", 338, "path", "#[path = \"resume_picker_transcript_preview_tests.rs\"]", "mod tests;");
  ("src/resume_picker_transcript_preview_tests.rs", 71, "test", "#[test]", "fn legacy_transcript_preview_scans_tail_across_compaction() {");
  ("src/resume_picker_transcript_preview_tests.rs", 122, "test", "#[test]", "fn legacy_transcript_preview_falls_back_when_rollback_is_in_the_tail() {");
  ("src/resume_picker_transcript_preview_tests.rs", 149, "test", "#[test]", "fn legacy_transcript_preview_stops_before_rollback_outside_the_tail() {");
  ("src/resume_picker_transcript_preview_tests.rs", 187, "test", "#[test]", "fn legacy_transcript_preview_falls_back_for_oversized_visible_record() {");
  ("src/resume_picker_transcript_preview_tests.rs", 208, "test", "#[test]", "fn legacy_transcript_preview_falls_back_for_oversized_hidden_record() {");
  ("src/resume_picker_transcript_preview_tests.rs", 244, "test", "#[test]", "fn legacy_transcript_preview_falls_back_when_scan_budget_is_exhausted() {");
  ("src/resume_picker_transcript_preview_tests.rs", 277, "test", "#[test]", "fn transcript_preview_reverse_scan_stops_before_older_items() {");
  ("src/resume_picker_transcript_preview_tests.rs", 449, "tokio::test", "#[tokio::test(flavor = \"multi_thread\", worker_threads = 2)]", "async fn transcript_preview_preserves_legacy_and_paginated_output() {");
  ("src/resume_picker_transcript_preview_tests.rs", 472, "tokio::test", "#[tokio::test(flavor = \"multi_thread\", worker_threads = 2)]", "async fn paginated_transcript_preview_pages_past_old_item_budget() {");
  ("src/screen_reader.rs", 191, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/screen_reader.rs", 192, "path", "#[path = \"screen_reader_tests.rs\"]", "mod tests;");
  ("src/screen_reader_tests.rs", 4, "tokio::test", "#[tokio::test]", "async fn seeds_only_missing_preferences_and_never_probes_again() -> anyhow::Result<()> {");
  ("src/screen_reader_tests.rs", 54, "tokio::test", "#[tokio::test(start_paused = true)]", "async fn timeout_is_recorded_without_changing_animations() -> anyhow::Result<()> {");
  ("src/screen_reader_tests.rs", 73, "tokio::test", "#[tokio::test]", "async fn preserves_preferences_from_other_layers_and_edits_during_detection() -> anyhow::Result<()>");
  ("src/screen_reader_tests.rs", 105, "tokio::test", "#[tokio::test]", "async fn persisted_default_loads_and_renders_without_animation() -> anyhow::Result<()> {");
  ("src/screen_reader_tests.rs", 163, "tokio::test", "#[tokio::test]", "async fn temporary_cli_override_does_not_suppress_the_saved_default() -> anyhow::Result<()> {");
  ("src/screen_reader_tests.rs", 185, "tokio::test", "#[tokio::test]", "async fn detected_preference_survives_failed_persistence() -> anyhow::Result<()> {");
  ("src/screen_reader_tests.rs", 207, "tokio::test", "#[tokio::test]", "async fn malformed_edit_during_detection_does_not_expose_config_contents() -> anyhow::Result<()> {");
  ("src/security_setup.rs", 126, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/security_setup.rs", 127, "path", "#[path = \"security_setup_tests.rs\"]", "mod tests;");
  ("src/security_setup_tests.rs", 5, "test", "#[test]", "fn security_setup_rejects_unsafe_actions_and_terminal_controls() {");
  ("src/session_archive_commands.rs", 464, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/session_archive_commands.rs", 465, "path", "#[path = \"session_archive_commands_tests.rs\"]", "mod tests;");
  ("src/session_archive_commands_tests.rs", 151, "tokio::test", "#[tokio::test]", "async fn archives_by_sqlite_name() -> color_eyre::Result<()> {");
  ("src/session_archive_commands_tests.rs", 242, "tokio::test", "#[tokio::test]", "async fn unarchives_by_sqlite_name() -> color_eyre::Result<()> {");
  ("src/session_archive_commands_tests.rs", 294, "tokio::test", "#[tokio::test]", "async fn session_commands_require_unique_explicit_exec_names() -> color_eyre::Result<()> {");
  ("src/session_archive_commands_tests.rs", 374, "tokio::test", "#[tokio::test]", "async fn delete_refuses_same_label_in_active_and_archived_sessions() -> color_eyre::Result<()> {");
  ("src/session_archive_commands_tests.rs", 428, "tokio::test", "#[tokio::test]", "async fn refuses_action_with_stale_sqlite_collection() -> color_eyre::Result<()> {");
  ("src/session_archive_commands_tests.rs", 491, "tokio::test", "#[tokio::test]", "async fn trusts_sqlite_name_over_legacy_index_for_delete() -> color_eyre::Result<()> {");
  ("src/session_archive_commands_tests.rs", 559, "tokio::test", "#[tokio::test]", "async fn queues_non_interactive_and_custom_sessions_by_server_label() -> color_eyre::Result<()> {");
  ("src/session_lock/macos.rs", 41, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/session_lock/macos.rs", 42, "path", "#[path = \"macos_tests.rs\"]", "mod tests;");
  ("src/session_lock/macos_tests.rs", 1, "cfg", "#![cfg(test)]", "use super::*;");
  ("src/session_lock/macos_tests.rs", 6, "test", "#[test]", "fn screen_saver_stops_voice_when_its_password_grace_period_expires() {");
  ("src/session_logs/files.rs", 308, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/session_logs/files.rs", 309, "path", "#[path = \"files_tests.rs\"]", "mod tests;");
  ("src/session_logs/files_tests.rs", 1, "cfg", "#![cfg(test)]", "use super::*;");
  ("src/session_logs/files_tests.rs", 7, "test", "#[test]", "fn cleanup_uses_last_activity_for_both_files_in_each_run() -> io::Result<()> {");
  ("src/session_logs/files_tests.rs", 37, "test", "#[test]", "fn failed_rotation_keeps_both_files() -> io::Result<()> {");
  ("src/session_logs/files_tests.rs", 68, "cfg", "#[cfg(unix)]", "fn new_log_root_is_private_and_existing_permissions_are_preserved() -> io::Result<()> {");
  ("src/session_logs/files_tests.rs", 69, "test", "#[test]", "fn new_log_root_is_private_and_existing_permissions_are_preserved() -> io::Result<()> {");
  ("src/session_logs/files_tests.rs", 83, "tokio::test", "#[tokio::test]", "async fn feedback_shares_space_across_recent_runs_without_following_links() -> io::Result<()> {");
  ("src/session_logs/files_tests.rs", 102, "cfg", "#[cfg(unix)]", "dir.symlink(\"unrelated.log\", format!(\"{}.1.log\", Uuid::new_v4()))?;");
  ("src/session_logs.rs", 93, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/session_logs.rs", 94, "path", "#[path = \"session_logs_tests.rs\"]", "mod tests;");
  ("src/session_logs_tests.rs", 1, "cfg", "#![cfg(test)]", "use super::*;");
  ("src/session_logs_tests.rs", 8, "test", "#[test]", "fn memory_and_file_logs_filter_events_and_spans_independently() -> io::Result<()> {");
  ("src/session_queue_commands.rs", 215, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/session_queue_commands.rs", 216, "path", "#[path = \"session_queue_commands_tests.rs\"]", "mod tests;");
  ("src/session_queue_commands_tests.rs", 12, "test", "#[test]", "fn recognizes_only_definitively_unsupported_queue_errors() {");
  ("src/session_resume.rs", 141, "cfg", "#[cfg(test)]", "mod tests {");
  ("src/session_resume.rs", 147, "tokio::test", "#[tokio::test]", "async fn configured_resume_cwd_skips_prompt() -> color_eyre::Result<()> {");
  ("src/session_resume.rs", 181, "tokio::test", "#[tokio::test]", "async fn matching_resume_cwd_skips_prompt_without_configured_mode() -> color_eyre::Result<()> {");
  ("src/session_resume.rs", 209, "tokio::test", "#[tokio::test]", "async fn configured_session_cwd_rejects_missing_metadata() -> color_eyre::Result<()> {");
  ("src/session_start.rs", 167, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/session_start.rs", 168, "path", "#[path = \"session_start_tests.rs\"]", "mod tests;");
  ("src/session_start_tests.rs", 37, "tokio::test", "#[tokio::test]", "async fn archived_session_requires_confirmation_before_resume_or_fork() -> Result<()> {");
  ("src/session_start_tests.rs", 170, "test", "#[test]", "fn session_start_error_surfaces_archived_guidance_without_rollout_path() {");
  ("src/sidebar_chooser.rs", 573, "cfg", "#[cfg(test)]", "pub(crate) fn choice_at(area: Rect, tabs: ChatTabs<'_>, choice: usize, y: u16) -> Option<usize> {");
  ("src/sidebar_file/linux.rs", 243, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/sidebar_file/linux.rs", 244, "path", "#[path = \"linux_tests.rs\"]", "mod tests;");
  ("src/sidebar_file/linux_tests.rs", 1, "cfg", "#![cfg(test)]", "use super::*;");
  ("src/sidebar_file/linux_tests.rs", 8, "test", "#[test]", "fn portal_failure_requests_fallback_but_user_cancellation_does_not() -> color_eyre::Result<()> {");
  ("src/sidebar_file/linux_tests.rs", 25, "tokio::test", "#[tokio::test]", "async fn file_descriptor_stays_bound_to_the_observed_file() -> color_eyre::Result<()> {");
  ("src/sidebar_file/linux_tests.rs", 51, "tokio::test", "#[tokio::test]", "async fn moving_a_resolved_ancestor_invalidates_the_guard_but_sibling_edits_do_not()");
  ("src/sidebar_file/macos_tests.rs", 1, "cfg", "#![cfg(test)]", "use super::*;");
  ("src/sidebar_file/macos_tests.rs", 7, "test", "#[test]", "fn transcript_viewers_include_system_safari_but_exclude_project_apps() {");
  ("src/sidebar_file/macos_tests.rs", 16, "tokio::test", "#[tokio::test]", "async fn transcript_clicks_recheck_files_before_open_or_reveal() -> color_eyre::Result<()> {");
  ("src/sidebar_file/macos_tests.rs", 62, "tokio::test", "#[tokio::test]", "async fn finder_reveals_the_previewed_file_without_opening_it() -> color_eyre::Result<()> {");
  ("src/sidebar_file/windows.rs", 263, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/sidebar_file/windows.rs", 264, "path", "#[path = \"windows_tests.rs\"]", "mod tests;");
  ("src/sidebar_file/windows_tests.rs", 1, "cfg", "#![cfg(test)]", "use super::Action;");
  ("src/sidebar_file/windows_tests.rs", 8, "test", "#[test]", "fn transcript_handoff_pins_documents_and_parents_until_canceled() -> std::io::Result<()> {");
  ("src/sidebar_file/windows_tests.rs", 37, "test", "#[test]", "fn desktop_handle_excludes_writes_and_replacement_during_dispatch() -> std::io::Result<()> {");
  ("src/sidebar_file/windows_tests.rs", 51, "tokio::test", "#[tokio::test]", "async fn preview_holds_parents_and_file_until_the_server_read_finishes() -> std::io::Result<()> {");
  ("src/sidebar_file/windows_tests.rs", 83, "tokio::test", "#[tokio::test]", "async fn preview_rejects_oversize_and_reveal_only_files() -> std::io::Result<()> {");
  ("src/sidebar_file.rs", 14, "cfg", "#[cfg(all(test, target_os = \"macos\"))]", "mod macos_tests;");
  ("src/sidebar_file.rs", 15, "path", "#[path = \"sidebar_file/macos_tests.rs\"]", "mod macos_tests;");
  ("src/sidebar_image.rs", 21, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/sidebar_image.rs", 22, "path", "#[path = \"sidebar_image_tests.rs\"]", "mod tests;");
  ("src/sidebar_image_tests.rs", 1, "cfg", "#![cfg(test)]", "use super::SidebarImage;");
  ("src/sidebar_image_tests.rs", 13, "test", "#[test]", "fn sequential_jpeg_above_raster_limit_opens_at_sidebar_size() {");
  ("src/sidebar_image_tests.rs", 29, "test", "#[test]", "fn split_progressive_preview_requires_intact_scans_and_enough_memory() {");
  ("src/sidebar_image_tests.rs", 57, "test", "#[test]", "fn sidebar_sends_pixels_directly_even_on_file_based_terminals() {");
  ("src/slash_command.rs", 386, "cfg", "#[cfg(test)]", "mod tests {");
  ("src/slash_command.rs", 393, "test", "#[test]", "fn stop_command_is_canonical_name() {");
  ("src/slash_command.rs", 398, "test", "#[test]", "fn clean_alias_parses_to_stop_command() {");
  ("src/slash_command.rs", 403, "test", "#[test]", "fn pet_alias_parses_to_pets_command() {");
  ("src/slash_command.rs", 409, "test", "#[test]", "fn certain_commands_are_available_during_task() {");
  ("src/slash_command.rs", 421, "test", "#[test]", "fn auto_review_command_is_approve() {");
  ("src/startup_draft.rs", 58, "cfg", "#[cfg(test)]", "use input::handle_startup_draft_key;");
  ("src/startup_draft.rs", 682, "cfg", "#[cfg(test)]", "pub(crate) mod tests;");
  ("src/startup_draft.rs", 683, "path", "#[path = \"startup_draft_tests.rs\"]", "pub(crate) mod tests;");
  ("src/startup_draft.rs", 686, "cfg", "#[cfg(test)]", "mod submission_tests;");
  ("src/startup_draft.rs", 687, "path", "#[path = \"startup_draft_submission_tests.rs\"]", "mod submission_tests;");
  ("src/startup_draft_layout.rs", 118, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/startup_draft_layout.rs", 119, "path", "#[path = \"startup_draft_layout_tests.rs\"]", "mod tests;");
  ("src/startup_draft_layout_tests.rs", 5, "test", "#[test]", "fn owned_startup_keeps_the_live_bottom_geometry() {");
  ("src/startup_draft_layout_tests.rs", 36, "test", "#[test]", "fn new_startup_decoration_tracks_draft_and_session_action() {");
  ("src/startup_draft_layout_tests.rs", 71, "tokio::test", "#[tokio::test]", "async fn configured_welcome_opt_out_disables_blossom_and_clicks() -> anyhow::Result<()> {");
  ("src/startup_draft_submission_tests.rs", 9, "tokio::test", "#[tokio::test]", "async fn startup_enter_confirms_one_visible_draft_and_escape_cancels() {");
  ("src/startup_draft_submission_tests.rs", 53, "tokio::test", "#[tokio::test]", "async fn startup_submission_honors_configured_submit_binding() {");
  ("src/startup_draft_submission_tests.rs", 100, "tokio::test", "#[tokio::test(start_paused = true)]", "async fn startup_submission_accepts_enter_after_paste_ambiguity_expires() {");
  ("src/startup_draft_submission_tests.rs", 121, "tokio::test", "#[tokio::test]", "async fn startup_submission_redirect_to_agents_preserves_only_editable_text() {");
  ("src/startup_draft_submission_tests.rs", 140, "tokio::test", "#[tokio::test]", "async fn startup_submission_thread_change_preserves_only_editable_text() {");
  ("src/startup_draft_tests.rs", 70, "tokio::test", "#[tokio::test]", "async fn new_session_composer_renders_edits_before_thread_start_finishes() {");
  ("src/startup_draft_tests.rs", 111, "tokio::test", "#[tokio::test]", "async fn failed_new_session_drains_queued_enter_before_returning_the_draft() {");
  ("src/startup_draft_tests.rs", 147, "tokio::test", "#[tokio::test(start_paused = true)]", "async fn new_session_handoff_keeps_delayed_raw_paste_newline() {");
  ("src/startup_draft_tests.rs", 187, "test", "#[test]", "fn startup_draft_renders_full_empty_and_multiline_composer_frames() {");
  ("src/startup_draft_tests.rs", 266, "test", "#[test]", "fn ssh_fallback_renders_inline_startup() {");
  ("src/startup_draft_tests.rs", 323, "tokio::test", "#[tokio::test]", "async fn startup_draft_clears_loading_status_when_starting_fresh() {");
  ("src/startup_draft_tests.rs", 412, "tokio::test", "#[tokio::test]", "async fn first_startup_frame_caps_the_draft_without_resizing_the_viewport() -> anyhow::Result<()> {");
  ("src/startup_draft_tests.rs", 486, "tokio::test", "#[tokio::test]", "async fn startup_draft_hydrates_its_header_without_moving_the_composer() {");
  ("src/startup_draft_tests.rs", 520, "test", "#[test]", "fn startup_draft_preserves_literal_text_without_popups_or_startup_actions() {");
  ("src/startup_draft_tests.rs", 555, "test", "#[test]", "fn startup_draft_preserves_control_cancellation_and_forward_deletion() {");
  ("src/startup_draft_tests.rs", 602, "test", "#[test]", "fn startup_draft_preserves_multiline_editing_without_submitting() {");
  ("src/startup_draft_tests.rs", 627, "tokio::test", "#[tokio::test(start_paused = true)]", "async fn startup_draft_preserves_non_bracketed_multiline_pastes_without_submitting() {");
  ("src/startup_draft_tests.rs", 660, "tokio::test", "#[tokio::test(start_paused = true)]", "async fn startup_draft_preserves_deferred_paste_newlines_across_handoff() {");
  ("src/startup_draft_tests.rs", 700, "tokio::test", "#[tokio::test(start_paused = true)]", "async fn startup_draft_does_not_turn_a_standalone_enter_into_a_newline_at_handoff() {");
  ]

(* ---- attribute effect semantics for this chunk ---- *)

let count_head head =
  List.length
    (List.filter (fun (_, _, h, _, _) -> h = head) embodied_entries)

(* Test harness: 366 plain #[test] versus 169
   #[tokio::test] (156 bare, eight start_paused, five
   multi_thread with two worker threads), and the
   harness fn names in source order. *)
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

(* cfg gates: 121 cfg(test) of which 16 inner
   #![cfg(test)] file gates, plus unix 2 and the
   all(test, target_os = "macos") gate. *)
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

(* Path redirects: the named-session, onboarding, pets,
   recap, resume-picker, session, sidebar and
   startup-draft test-module tables, ending at the
   startup-draft layout tests. *)
let path_redirects =
  List.filter_map
    (fun (_, _, head, attr, _) ->
      if head <> "path" then None
      else
        match A.classify attr with
        | A.Path_redirect p -> Some p
        | _ -> None)
    embodied_entries

(* The single derive: Debug on the pager-overlay
   transcript TestCell. *)
let derive_trait_lists =
  List.filter_map
    (fun (_, _, head, attr, _) ->
      if head <> "derive" then None
      else
        match A.classify attr with
        | A.Derive_traits traits -> Some traits
        | _ -> None)
    embodied_entries

(* The single cfg_attr gate: the test-gated
   Debug/PartialEq derive on the resume-picker Row. *)
let cfg_attr_gates =
  List.filter_map
    (fun (_, _, head, attr, _) ->
      if head <> "cfg_attr" then None
      else
        match A.classify attr with
        | A.Cfg_attr_gate (cond, rest) -> Some (cond, rest)
        | _ -> None)
    embodied_entries

(* Production deviation fixed this round:
   status/helpers.rs compose_model_display trims the
   reasoning-summaries value with Rust str::trim
   (Unicode White_Space) before the none/off and
   emptiness checks; Codex_pets_status_agents_dots_
   surface.compose_model_display trimmed with OCaml
   String.trim (ASCII whitespace only), so an NBSP-only
   value was kept as a summaries detail and NBSP /
   ideographic-space padding around none survived. *)
let attribute_markdown_render_startup_draft_pin =
  List.length embodied_entries = 700
  && count_head "test" = 366
  && count_head "tokio::test" = 169
  && count_head "cfg" = 124 && count_head "path" = 39
  && count_head "derive" = 1 && count_head "cfg_attr" = 1
  && List.for_all
       (fun (_, _, _, attr, _) ->
         match A.classify attr with
         | A.Other_attribute _ -> false
         | _ -> true)
       embodied_entries
  && List.length harness_kinds = 535
  && List.length
       (List.filter (fun k -> k = "test") harness_kinds)
     = 366
  && List.length
       (List.filter (fun k -> k = "tokio::test") harness_kinds)
     = 169
  && tokio_runtime_args
     = [ "start_paused = true"; "start_paused = true";
         "flavor = \"multi_thread\", worker_threads = 2";
         "flavor = \"multi_thread\", worker_threads = 2";
         "flavor = \"multi_thread\", worker_threads = 2";
         "flavor = \"multi_thread\", worker_threads = 2";
         "flavor = \"multi_thread\", worker_threads = 2";
         "start_paused = true"; "start_paused = true";
         "start_paused = true"; "start_paused = true";
         "start_paused = true"; "start_paused = true" ]
  && List.length harness_fn_names = 535
  && List.hd harness_fn_names
     = "file_link_keeps_absolute_paths_outside_cwd"
  && List.nth harness_fn_names 534
     = "startup_draft_does_not_turn_a_standalone_enter_into_a_newline_at_handoff"
  && List.length cfg_gate_exprs = 124
  && count_cfg_expr "test" = 121
  && count_cfg_expr "unix" = 2
  && count_cfg_expr
       "all(test, target_os = \"macos\")"
     = 1
  && inner_cfg_count = 16
  && List.length path_redirects = 39
  && List.hd path_redirects = "named_session_lookup_tests.rs"
  && List.nth path_redirects 38
     = "startup_draft_layout_tests.rs"
  && derive_trait_lists = [ [ "Debug" ] ]
  && cfg_attr_gates
     = [ ("test", "derive(Debug, PartialEq)") ]
  && Codex_pets_status_agents_dots_surface
     .compose_model_display "model"
       [ ("reasoning summaries", "\194\160") ]
     = ("model", [])
  && Codex_pets_status_agents_dots_surface
     .compose_model_display "model"
       [ ("reasoning summaries",
          "\227\128\128none\194\160") ]
     = ("model", [ "summaries off" ])
  && Codex_pets_status_agents_dots_surface
     .compose_model_display "model"
       [ ("reasoning summaries", "  Auto  ") ]
     = ("model", [ "summaries auto" ])
