(* Attribute semantics surface: tenth embodied chunk of
   the attribute-occurrence census (completeness deepening
   round forty-eight).  Upstream codex-rs/tui at 52baeae.
   This chunk continues the test-harness / test-gate layer
   with the next 700 occurrences in path order after round
   forty-seven's
   bottom_pane/chat_composer/warning_notice.rs:104
   #[cfg(test)]
   (bottom_pane/chat_composer/warning_notice.rs:105
   #[path = "warning_notice_tests.rs"] ..
   bottom_pane/request_user_input/tests/long_question_tests.rs:1
   #![cfg(test)]; test 594, cfg 77, path 26,
   tokio::test 3), exhausting the
   transcript_composer_to_feedback_view residual module
   (358 -> 0 remaining there) and taking the first 342
   entries of the feedback_view_to_copy_export_picker_tests
   residual module (1,225 -> 883 remaining there).  Each
   entry carries source, line, head, full attribute text
   (whitespace-collapsed) and target line, moved verbatim
   out of the codex_attribute_residual_* registry.  The
   effect classifier in
   codex_attribute_activation_to_app_event_surface gives
   every embodied attribute its semantic effect
   (Test_harness with tokio runtime arguments, Cfg_gate,
   Path_redirect).  ococ overlap: registry only, no
   replacement. *)

module A = Codex_attribute_activation_to_app_event_surface

type entry = string * int * string * string * string

let embodied_entries : entry list =
  [
  ("src/bottom_pane/chat_composer/warning_notice.rs", 105, "path", "#[path = \"warning_notice_tests.rs\"]", "mod tests;");
  ("src/bottom_pane/chat_composer/warning_notice_tests.rs", 56, "test", "#[test]", "fn warning_notice_styles() {");
  ("src/bottom_pane/chat_composer/warning_notice_tests.rs", 70, "test", "#[test]", "fn light_warning_notice_clears_inherited_dimming() {");
  ("src/bottom_pane/chat_composer/warning_notice_tests.rs", 101, "test", "#[test]", "fn warning_notice_respects_shortcuts_and_interactive_hints() {");
  ("src/bottom_pane/chat_composer/warning_notice_tests.rs", 138, "test", "#[test]", "fn warnings_yield_to_queue_controls_and_complete_navigation_hints() {");
  ("src/bottom_pane/chat_composer.rs", 466, "cfg", "#[cfg(test)]", "mod test_support;");
  ("src/bottom_pane/chat_composer.rs", 500, "cfg", "#[cfg(test)]", "use codex_app_server_protocol::SkillInterface;");
  ("src/bottom_pane/chat_composer.rs", 505, "cfg", "#[cfg(test)]", "use codex_plugin::AppConnectorId;");
  ("src/bottom_pane/chat_composer.rs", 1237, "cfg", "#[cfg(test)]", "pub fn set_steer_enabled(&mut self, _enabled: bool) {}");
  ("src/bottom_pane/chat_composer.rs", 1691, "cfg", "#[cfg(test)]", "pub(crate) fn cursor(&self) -> usize {");
  ("src/bottom_pane/chat_composer.rs", 1926, "cfg", "#[cfg(test)]", "pub(crate) fn mention_bindings(&self) -> Vec<MentionBinding> {");
  ("src/bottom_pane/chat_composer.rs", 1970, "cfg", "#[cfg(test)]", "pub fn take_recent_submission_images(&mut self) -> Vec<PathBuf> {");
  ("src/bottom_pane/chat_composer.rs", 5105, "cfg", "#[cfg(test)]", "mod agents_navigation_tests;");
  ("src/bottom_pane/chat_composer.rs", 5106, "path", "#[path = \"chat_composer/agents_navigation_tests.rs\"]", "mod agents_navigation_tests;");
  ("src/bottom_pane/chat_composer.rs", 5109, "cfg", "#[cfg(test)]", "mod effort_tests;");
  ("src/bottom_pane/chat_composer.rs", 5110, "path", "#[path = \"chat_composer_effort_tests.rs\"]", "mod effort_tests;");
  ("src/bottom_pane/chat_composer.rs", 5113, "cfg", "#[cfg(test)]", "mod enter_tests;");
  ("src/bottom_pane/chat_composer.rs", 5114, "path", "#[path = \"chat_composer_enter_tests.rs\"]", "mod enter_tests;");
  ("src/bottom_pane/chat_composer.rs", 5117, "cfg", "#[cfg(test)]", "mod embedded_input_tests;");
  ("src/bottom_pane/chat_composer.rs", 5118, "path", "#[path = \"chat_composer/embedded_input_tests.rs\"]", "mod embedded_input_tests;");
  ("src/bottom_pane/chat_composer.rs", 5121, "cfg", "#[cfg(test)]", "mod paste_tests;");
  ("src/bottom_pane/chat_composer.rs", 5122, "path", "#[path = \"chat_composer/paste_tests.rs\"]", "mod paste_tests;");
  ("src/bottom_pane/chat_composer.rs", 5125, "cfg", "#[cfg(test)]", "mod snapshot_tests;");
  ("src/bottom_pane/chat_composer.rs", 5126, "path", "#[path = \"chat_composer/snapshot_tests.rs\"]", "mod snapshot_tests;");
  ("src/bottom_pane/chat_composer.rs", 5129, "cfg", "#[cfg(test)]", "mod mentions_layout_tests;");
  ("src/bottom_pane/chat_composer.rs", 5130, "path", "#[path = \"chat_composer/mentions_layout_tests.rs\"]", "mod mentions_layout_tests;");
  ("src/bottom_pane/chat_composer.rs", 5133, "cfg", "#[cfg(test)]", "mod image_completion_tests;");
  ("src/bottom_pane/chat_composer.rs", 5134, "path", "#[path = \"chat_composer/image_completion_tests.rs\"]", "mod image_completion_tests;");
  ("src/bottom_pane/chat_composer.rs", 5137, "cfg", "#[cfg(test)]", "mod skill_completion_tests;");
  ("src/bottom_pane/chat_composer.rs", 5138, "path", "#[path = \"chat_composer/skill_completion_tests.rs\"]", "mod skill_completion_tests;");
  ("src/bottom_pane/chat_composer.rs", 5141, "cfg", "#[cfg(test)]", "mod tests {");
  ("src/bottom_pane/chat_composer.rs", 5163, "test", "#[test]", "fn parent_owned_thread_placeholder_snapshot() {");
  ("src/bottom_pane/chat_composer.rs", 5172, "test", "#[test]", "fn composer_with_light_or_missing_palette() {");
  ("src/bottom_pane/chat_composer.rs", 5203, "test", "#[test]", "fn footer_hint_row_is_separated_from_composer() {");
  ("src/bottom_pane/chat_composer.rs", 5257, "test", "#[test]", "fn footer_flash_overrides_footer_hint_override() {");
  ("src/bottom_pane/chat_composer.rs", 5295, "test", "#[test]", "fn footer_flash_expires_and_falls_back_to_hint_override() {");
  ("src/bottom_pane/chat_composer.rs", 5378, "test", "#[test]", "fn footer_mode_snapshots() {");
  ("src/bottom_pane/chat_composer.rs", 5525, "test", "#[test]", "fn shell_command_cursor_uses_absorbed_prefix() {");
  ("src/bottom_pane/chat_composer.rs", 5547, "test", "#[test]", "fn shell_command_uses_shell_accent_style() {");
  ("src/bottom_pane/chat_composer.rs", 5606, "test", "#[test]", "fn plugin_at_mentions_use_plugin_accent_style() {");
  ("src/bottom_pane/chat_composer.rs", 5634, "test", "#[test]", "fn plugin_at_mentions_render_with_plugin_accent_snapshot() {");
  ("src/bottom_pane/chat_composer.rs", 5685, "test", "#[test]", "fn recalled_plugin_at_mentions_keep_plugin_accent_style() {");
  ("src/bottom_pane/chat_composer.rs", 5725, "test", "#[test]", "fn status_line_hyperlink_marks_pr_number_cells() {");
  ("src/bottom_pane/chat_composer.rs", 5762, "test", "#[test]", "fn deleting_prefix_keeps_bang_literal_on_submission() {");
  ("src/bottom_pane/chat_composer.rs", 5802, "test", "#[test]", "fn deleting_prefix_keeps_bang_editable_snapshot() {");
  ("src/bottom_pane/chat_composer.rs", 5827, "test", "#[test]", "fn esc_exits_empty_shell_mode() {");
  ("src/bottom_pane/chat_composer.rs", 5856, "test", "#[test]", "fn esc_keeps_shell_mode_when_paste_burst_flushes_pending_text() {");
  ("src/bottom_pane/chat_composer.rs", 5886, "test", "#[test]", "fn footer_collapse_snapshots() {");
  ("src/bottom_pane/chat_composer.rs", 6125, "test", "#[test]", "fn esc_hint_stays_hidden_with_draft_content() {");
  ("src/bottom_pane/chat_composer.rs", 6154, "test", "#[test]", "fn empty_vim_insert_escape_enters_normal_without_esc_hint() {");
  ("src/bottom_pane/chat_composer.rs", 6205, "test", "#[test]", "fn slash_opens_command_popup_in_vim_insert_mode() {");
  ("src/bottom_pane/chat_composer.rs", 6234, "test", "#[test]", "fn slash_command_dispatches_after_vim_insert_slash() {");
  ("src/bottom_pane/chat_composer.rs", 6266, "test", "#[test]", "fn inline_slash_command_dispatch_resets_vim_mode_to_insert() {");
  ("src/bottom_pane/chat_composer.rs", 6309, "test", "#[test]", "fn bang_enters_shell_mode_in_vim_normal_mode() {");
  ("src/bottom_pane/chat_composer.rs", 6337, "test", "#[test]", "fn shell_command_can_be_typed_after_vim_normal_bang() {");
  ("src/bottom_pane/chat_composer.rs", 6364, "test", "#[test]", "fn base_footer_mode_tracks_empty_state_after_quit_hint_expires() {");
  ("src/bottom_pane/chat_composer.rs", 6390, "tokio::test", "#[tokio::test(start_paused = true)]", "async fn clear_for_ctrl_c_records_cleared_draft() {");
  ("src/bottom_pane/chat_composer.rs", 6409, "test", "#[test]", "fn clear_for_ctrl_c_preserves_pending_paste_history_entry() {");
  ("src/bottom_pane/chat_composer.rs", 6481, "test", "#[test]", "fn large_paste_numbering_reuses_after_ctrl_c_clear() {");
  ("src/bottom_pane/chat_composer.rs", 6510, "test", "#[test]", "fn vim_mode_resets_to_insert_after_submission() {");
  ("src/bottom_pane/chat_composer.rs", 6545, "test", "#[test]", "fn vim_mode_resets_to_insert_after_queued_submission() {");
  ("src/bottom_pane/chat_composer.rs", 6576, "test", "#[test]", "fn vim_mode_stays_insert_after_suppressed_submission() {");
  ("src/bottom_pane/chat_composer.rs", 6604, "test", "#[test]", "fn esc_switches_vim_insert_to_normal() {");
  ("src/bottom_pane/chat_composer.rs", 6635, "test", "#[test]", "fn vim_cursor_style_tracks_draft_and_search_focus() {");
  ("src/bottom_pane/chat_composer.rs", 6676, "test", "#[test]", "fn clear_for_ctrl_c_preserves_image_draft_state() {");
  ("src/bottom_pane/chat_composer.rs", 6722, "test", "#[test]", "fn clear_for_ctrl_c_preserves_remote_offset_image_labels() {");
  ("src/bottom_pane/chat_composer.rs", 6764, "test", "#[test]", "fn apply_history_entry_preserves_local_placeholders_after_remote_prefix() {");
  ("src/bottom_pane/chat_composer.rs", 6803, "test", "#[test]", "fn question_mark_only_toggles_on_first_char() {");
  ("src/bottom_pane/chat_composer.rs", 6843, "test", "#[test]", "fn shift_question_mark_toggles_shortcut_overlay_when_empty() {");
  ("src/bottom_pane/chat_composer.rs", 6869, "test", "#[test]", "fn question_mark_does_not_toggle_during_paste_burst() {");
  ("src/bottom_pane/chat_composer.rs", 6903, "test", "#[test]", "fn set_connector_mentions_refreshes_open_mention_popup() {");
  ("src/bottom_pane/chat_composer.rs", 6947, "test", "#[test]", "fn set_connector_mentions_skips_disabled_connectors() {");
  ("src/bottom_pane/chat_composer.rs", 6987, "test", "#[test]", "fn set_plugin_mentions_refreshes_open_mention_popup() {");
  ("src/bottom_pane/chat_composer.rs", 7175, "test", "#[test]", "fn skill_popup_targets_unbound_mention_left_of_bound_mention() {");
  ("src/bottom_pane/chat_composer.rs", 7200, "test", "#[test]", "fn skill_popup_targets_unbound_mention_left_of_bound_mention_snapshot() {");
  ("src/bottom_pane/chat_composer.rs", 7209, "test", "#[test]", "fn skill_popup_prefers_confirmed_selections_within_match_tier() {");
  ("src/bottom_pane/chat_composer.rs", 7276, "test", "#[test]", "fn skill_popup_targets_unbound_mention_right_of_adjacent_bound_mention_snapshot() {");
  ("src/bottom_pane/chat_composer.rs", 7285, "test", "#[test]", "fn skill_popup_falls_back_from_bound_skill_with_path_suffix_snapshot() {");
  ("src/bottom_pane/chat_composer.rs", 7304, "test", "#[test]", "fn skill_popup_closes_after_trailing_space_snapshot() {");
  ("src/bottom_pane/chat_composer.rs", 7313, "test", "#[test]", "fn unified_mention_popup_falls_back_from_bound_plugin_on_right_snapshot() {");
  ("src/bottom_pane/chat_composer.rs", 7322, "test", "#[test]", "fn adjacent_plugin_completion_inserts_separator_snapshot() {");
  ("src/bottom_pane/chat_composer.rs", 7335, "test", "#[test]", "fn skill_completion_replaces_only_middle_adjacent_target() {");
  ("src/bottom_pane/chat_composer.rs", 7353, "test", "#[test]", "fn unified_completion_replaces_only_middle_adjacent_target() {");
  ("src/bottom_pane/chat_composer.rs", 7371, "test", "#[test]", "fn skill_popup_falls_back_from_shell_variable_to_skill_on_right() {");
  ("src/bottom_pane/chat_composer.rs", 7391, "test", "#[test]", "fn file_popup_ignores_shell_positional_parameter_snapshot() {");
  ("src/bottom_pane/chat_composer.rs", 7407, "test", "#[test]", "fn file_popup_ignores_bare_shell_parameter_with_matching_skill_snapshot() {");
  ("src/bottom_pane/chat_composer.rs", 7423, "test", "#[test]", "fn file_popup_ignores_definite_shell_parameters_with_matching_skills() {");
  ("src/bottom_pane/chat_composer.rs", 7436, "test", "#[test]", "fn skill_popup_accepts_loaded_hyphen_leading_skill_name() {");
  ("src/bottom_pane/chat_composer.rs", 7456, "test", "#[test]", "fn file_popup_ignores_unbindable_qualified_skill_snapshot() {");
  ("src/bottom_pane/chat_composer.rs", 7472, "test", "#[test]", "fn skill_popup_preserves_normal_target_after_ambiguous_probe_snapshot() {");
  ("src/bottom_pane/chat_composer.rs", 7497, "test", "#[test]", "fn mention_target_prebuilds_catalog_only_for_ambiguous_query() {");
  ("src/bottom_pane/chat_composer.rs", 7525, "test", "#[test]", "fn skill_popup_accepts_digit_leading_skill_snapshot() {");
  ("src/bottom_pane/chat_composer.rs", 7541, "test", "#[test]", "fn skill_popup_does_not_fuzzy_match_shell_variable_snapshot() {");
  ("src/bottom_pane/chat_composer.rs", 7557, "test", "#[test]", "fn skill_popup_preserves_loaded_shell_like_skill_at_separator() {");
  ("src/bottom_pane/chat_composer.rs", 7580, "test", "#[test]", "fn legacy_file_popup_falls_back_when_right_skill_is_unavailable() {");
  ("src/bottom_pane/chat_composer.rs", 7590, "test", "#[test]", "fn unified_popup_falls_back_when_right_skill_is_unavailable() {");
  ("src/bottom_pane/chat_composer.rs", 7601, "test", "#[test]", "fn skill_popup_falls_back_when_right_at_mention_is_bound() {");
  ("src/bottom_pane/chat_composer.rs", 7630, "test", "#[test]", "fn legacy_popup_prefers_right_at_token_over_left_skill() {");
  ("src/bottom_pane/chat_composer.rs", 7641, "test", "#[test]", "fn unified_popup_prefers_right_skill_over_left_at_token() {");
  ("src/bottom_pane/chat_composer.rs", 7653, "test", "#[test]", "fn skill_popup_closes_at_plain_text_after_whitespace() {");
  ("src/bottom_pane/chat_composer.rs", 7664, "test", "#[test]", "fn skill_popup_closes_between_spaces_before_plain_text_snapshot() {");
  ("src/bottom_pane/chat_composer.rs", 7696, "test", "#[test]", "fn typing_empty_skill_prefix_before_existing_skill_starts_new_mention() {");
  ("src/bottom_pane/chat_composer.rs", 7701, "test", "#[test]", "fn typing_partial_skill_prefix_before_existing_skill_starts_new_mention() {");
  ("src/bottom_pane/chat_composer.rs", 7706, "test", "#[test]", "fn set_skill_mentions_refreshes_open_mention_popup() {");
  ("src/bottom_pane/chat_composer.rs", 7743, "test", "#[test]", "fn mention_items_keep_direct_skills_and_apps_with_unified_mentions() {");
  ("src/bottom_pane/chat_composer.rs", 7842, "test", "#[test]", "fn plugin_mention_popup_snapshot() {");
  ("src/bottom_pane/chat_composer.rs", 7873, "test", "#[test]", "fn task_mention_popup_and_selected_composer_snapshots() {");
  ("src/bottom_pane/chat_composer.rs", 7929, "test", "#[test]", "fn cloud_picker_queries_refresh_even_with_empty_catalog() {");
  ("src/bottom_pane/chat_composer.rs", 7946, "test", "#[test]", "fn bare_unified_mention_resets_an_inherited_file_search() {");
  ("src/bottom_pane/chat_composer.rs", 7964, "test", "#[test]", "fn reopening_identical_unified_mention_restarts_file_search() {");
  ("src/bottom_pane/chat_composer.rs", 8001, "test", "#[test]", "fn restored_unified_mention_restarts_file_search() {");
  ("src/bottom_pane/chat_composer.rs", 8019, "test", "#[test]", "fn mention_popup_type_prefixes_snapshot() {");
  ("src/bottom_pane/chat_composer.rs", 8086, "test", "#[test]", "fn shortcut_overlay_persists_while_task_running() {");
  ("src/bottom_pane/chat_composer.rs", 8110, "test", "#[test]", "fn test_current_at_token_basic_cases() {");
  ("src/bottom_pane/chat_composer.rs", 8168, "test", "#[test]", "fn test_current_at_token_cursor_positions() {");
  ("src/bottom_pane/chat_composer.rs", 8202, "test", "#[test]", "fn test_current_at_token_whitespace_boundaries() {");
  ("src/bottom_pane/chat_composer.rs", 8259, "test", "#[test]", "fn test_current_at_token_tracks_tokens_with_second_at() {");
  ("src/bottom_pane/chat_composer.rs", 8287, "test", "#[test]", "fn test_current_at_token_allows_file_queries_with_second_at() {");
  ("src/bottom_pane/chat_composer.rs", 8313, "test", "#[test]", "fn test_current_at_token_ignores_mid_word_at() {");
  ("src/bottom_pane/chat_composer.rs", 8335, "test", "#[test]", "fn set_text_content_rebinds_at_sigiled_mentions() {");
  ("src/bottom_pane/chat_composer.rs", 8377, "test", "#[test]", "fn set_text_content_rebinds_matching_sigil_only() {");
  ("src/bottom_pane/chat_composer.rs", 8410, "test", "#[test]", "fn set_text_content_rebinds_both_sigil_forms() {");
  ("src/bottom_pane/chat_composer.rs", 8453, "test", "#[test]", "fn set_text_content_rebinds_at_mentions_after_email_substrings() {");
  ("src/bottom_pane/chat_composer.rs", 8494, "test", "#[test]", "fn set_text_content_rebinds_at_mentions_after_punctuation() {");
  ("src/bottom_pane/chat_composer.rs", 8534, "test", "#[test]", "fn bound_at_mentions_do_not_block_arrow_navigation() {");
  ("src/bottom_pane/chat_composer.rs", 8579, "test", "#[test]", "fn restored_bound_at_mentions_do_not_open_mention_popup() {");
  ("src/bottom_pane/chat_composer.rs", 8636, "test", "#[test]", "fn enter_submits_when_file_popup_has_no_selection() {");
  ("src/bottom_pane/chat_composer.rs", 8668, "test", "#[test]", "fn enter_submits_when_unified_mention_popup_has_no_selection() {");
  ("src/bottom_pane/chat_composer.rs", 8704, "test", "#[test]", "fn ascii_prefix_survives_non_ascii_followup() {");
  ("src/bottom_pane/chat_composer.rs", 8735, "test", "#[test]", "fn non_ascii_char_inserts_immediately_without_burst_state() {");
  ("src/bottom_pane/chat_composer.rs", 8759, "test", "#[test]", "fn non_ascii_burst_buffers_enter_and_flushes_multiline() {");
  ("src/bottom_pane/chat_composer.rs", 8793, "test", "#[test]", "fn non_ascii_burst_preserves_ideographic_space_and_ascii() {");
  ("src/bottom_pane/chat_composer.rs", 8830, "test", "#[test]", "fn non_ascii_burst_buffers_large_multiline_mixed_ascii_and_unicode() {");
  ("src/bottom_pane/chat_composer.rs", 8880, "test", "#[test]", "fn ascii_burst_treats_enter_as_newline_even_when_parent_owned() {");
  ("src/bottom_pane/chat_composer.rs", 8930, "test", "#[test]", "fn queued_submission_flushes_ascii_burst_instead_of_inserting_newline() {");
  ("src/bottom_pane/chat_composer.rs", 8974, "test", "#[test]", "fn slash_context_enter_ignores_paste_burst_enter_suppression() {");
  ("src/bottom_pane/chat_composer.rs", 9005, "test", "#[test]", "fn non_char_key_flushes_active_burst_before_input() {");
  ("src/bottom_pane/chat_composer.rs", 9041, "test", "#[test]", "fn disable_paste_burst_flushes_pending_first_char_and_inserts_immediately() {");
  ("src/bottom_pane/chat_composer.rs", 9074, "test", "#[test]", "fn handle_paste_small_inserts_text() {");
  ("src/bottom_pane/chat_composer.rs", 9105, "test", "#[test]", "fn empty_enter_returns_none() {");
  ("src/bottom_pane/chat_composer.rs", 9134, "test", "#[test]", "fn handle_paste_large_uses_placeholder_and_replaces_on_submit() {");
  ("src/bottom_pane/chat_composer.rs", 9168, "test", "#[test]", "fn submit_at_character_limit_succeeds() {");
  ("src/bottom_pane/chat_composer.rs", 9196, "test", "#[test]", "fn oversized_submit_reports_error_and_restores_draft() {");
  ("src/bottom_pane/chat_composer.rs", 9238, "test", "#[test]", "fn oversized_queued_submission_reports_error_and_restores_draft() {");
  ("src/bottom_pane/chat_composer.rs", 9282, "test", "#[test]", "fn edit_clears_pending_paste() {");
  ("src/bottom_pane/chat_composer.rs", 9307, "test", "#[test]", "fn ui_snapshots() {");
  ("src/bottom_pane/chat_composer.rs", 9370, "test", "#[test]", "fn image_placeholder_snapshots() {");
  ("src/bottom_pane/chat_composer.rs", 9396, "test", "#[test]", "fn remote_image_rows_snapshots() {");
  ("src/bottom_pane/chat_composer.rs", 9432, "test", "#[test]", "fn slash_popup_model_clipping_snapshot() {");
  ("src/bottom_pane/chat_composer.rs", 9464, "test", "#[test]", "fn slash_popup_selects_first_matching_command() {");
  ("src/bottom_pane/chat_composer.rs", 9500, "test", "#[test]", "fn service_tier_slash_command_dispatches_from_catalog_name() {");
  ("src/bottom_pane/chat_composer.rs", 9536, "test", "#[test]", "fn dynamic_slash_command_becomes_editable_and_is_not_exported() {");
  ("src/bottom_pane/chat_composer.rs", 9575, "test", "#[test]", "fn slash_init_dispatches_command_and_does_not_submit_literal_text() {");
  ("src/bottom_pane/chat_composer.rs", 9623, "test", "#[test]", "fn kill_buffer_preserves_image_after_submit() {");
  ("src/bottom_pane/chat_composer.rs", 9676, "test", "#[test]", "fn kill_buffer_persists_after_slash_command_dispatch() {");
  ("src/bottom_pane/chat_composer.rs", 9714, "test", "#[test]", "fn slash_command_disabled_while_task_running_keeps_text() {");
  ("src/bottom_pane/chat_composer.rs", 9755, "test", "#[test]", "fn enter_queues_when_queue_submissions_is_enabled() {");
  ("src/bottom_pane/chat_composer.rs", 9790, "test", "#[test]", "fn tab_queues_slash_led_prompts_while_task_running_without_validation() {");
  ("src/bottom_pane/chat_composer.rs", 9838, "test", "#[test]", "fn remapped_submit_does_not_fall_back_to_enter() {");
  ("src/bottom_pane/chat_composer.rs", 9874, "test", "#[test]", "fn remapped_queue_does_not_fall_back_to_tab() {");
  ("src/bottom_pane/chat_composer.rs", 9907, "test", "#[test]", "fn remapped_history_search_does_not_fall_back_to_ctrl_r() {");
  ("src/bottom_pane/chat_composer.rs", 9935, "test", "#[test]", "fn tab_queues_leading_space_slash_as_plain_text_while_task_running() {");
  ("src/bottom_pane/chat_composer.rs", 9968, "test", "#[test]", "fn tab_queues_bang_shell_prompts_while_task_running_without_execution() {");
  ("src/bottom_pane/chat_composer.rs", 10019, "test", "#[test]", "fn slash_tab_completion_wins_over_queueing_while_task_running() {");
  ("src/bottom_pane/chat_composer.rs", 10049, "test", "#[test]", "fn slash_key_completes_selected_slash_command_as_text() {");
  ("src/bottom_pane/chat_composer.rs", 10078, "test", "#[test]", "fn slash_tab_then_enter_dispatches_builtin_command() {");
  ("src/bottom_pane/chat_composer.rs", 10122, "test", "#[test]", "fn slash_command_elementizes_on_space() {");
  ("src/bottom_pane/chat_composer.rs", 10144, "test", "#[test]", "fn slash_command_elementizes_only_known_commands() {");
  ("src/bottom_pane/chat_composer.rs", 10165, "test", "#[test]", "fn slash_command_element_removed_when_not_at_start() {");
  ("src/bottom_pane/chat_composer.rs", 10193, "test", "#[test]", "fn tab_submits_when_no_task_running() {");
  ("src/bottom_pane/chat_composer.rs", 10221, "test", "#[test]", "fn tab_does_not_submit_for_bang_shell_command() {");
  ("src/bottom_pane/chat_composer.rs", 10250, "test", "#[test]", "fn bang_commands_submit_literal_completion_tokens() {");
  ("src/bottom_pane/chat_composer.rs", 10275, "test", "#[test]", "fn slash_mention_dispatches_command_and_inserts_at() {");
  ("src/bottom_pane/chat_composer.rs", 10325, "test", "#[test]", "fn slash_plan_args_preserve_text_elements() {");
  ("src/bottom_pane/chat_composer.rs", 10363, "test", "#[test]", "fn file_completion_preserves_large_paste_placeholder_elements() {");
  ("src/bottom_pane/chat_composer.rs", 10450, "test", "#[test]", "fn legacy_file_completion_ignores_shell_variable_to_the_right() {");
  ("src/bottom_pane/chat_composer.rs", 10465, "test", "#[test]", "fn unified_popup_preserves_empty_at_before_existing_text() {");
  ("src/bottom_pane/chat_composer.rs", 10476, "test", "#[test]", "fn adjacent_file_completion_inserts_leading_separator() {");
  ("src/bottom_pane/chat_composer.rs", 10489, "test", "#[test]", "fn adjacent_image_completion_inserts_leading_separator() {");
  ("src/bottom_pane/chat_composer.rs", 10514, "test", "#[test]", "fn file_completion_preserves_separator_before_existing_suffix() {");
  ("src/bottom_pane/chat_composer.rs", 10529, "test", "#[test]", "fn file_completion_preserves_separator_before_sigiled_suffix() {");
  ("src/bottom_pane/chat_composer.rs", 10541, "test", "#[test]", "fn file_completion_inserts_separator_before_line_break() {");
  ("src/bottom_pane/chat_composer.rs", 10556, "test", "#[test]", "fn file_completion_for_sigil_path_does_not_reopen_popup() {");
  ("src/bottom_pane/chat_composer.rs", 10579, "test", "#[test]", "fn file_completion_does_not_dismiss_identical_next_token() {");
  ("src/bottom_pane/chat_composer.rs", 10595, "test", "#[test]", "fn dismissed_file_popup_tracks_token_across_prefix_edits() {");
  ("src/bottom_pane/chat_composer.rs", 10622, "test", "#[test]", "fn dismissed_file_popup_ignores_token_substrings_in_leading_paste() {");
  ("src/bottom_pane/chat_composer.rs", 10642, "test", "#[test]", "fn test_multiple_pastes_submission() {");
  ("src/bottom_pane/chat_composer.rs", 10721, "test", "#[test]", "fn test_placeholder_deletion() {");
  ("src/bottom_pane/chat_composer.rs", 10798, "test", "#[test]", "fn deleting_duplicate_length_pastes_removes_only_target() {");
  ("src/bottom_pane/chat_composer.rs", 10840, "test", "#[test]", "fn large_paste_numbering_continues_with_same_length_placeholder() {");
  ("src/bottom_pane/chat_composer.rs", 10885, "test", "#[test]", "fn large_paste_numbering_reuses_after_all_deleted() {");
  ("src/bottom_pane/chat_composer.rs", 10922, "test", "#[test]", "fn test_partial_placeholder_deletion() {");
  ("src/bottom_pane/chat_composer.rs", 10975, "test", "#[test]", "fn attach_image_and_submit_includes_local_image_paths() {");
  ("src/bottom_pane/chat_composer.rs", 11013, "test", "#[test]", "fn submit_captures_recent_mention_bindings_before_clearing_textarea() {");
  ("src/bottom_pane/chat_composer.rs", 11047, "test", "#[test]", "fn history_navigation_restores_remote_and_local_image_attachments() {");
  ("src/bottom_pane/chat_composer.rs", 11081, "test", "#[test]", "fn history_navigation_restores_remote_only_submissions() {");
  ("src/bottom_pane/chat_composer.rs", 11113, "test", "#[test]", "fn history_navigation_leaves_cursor_at_end_of_line() {");
  ("src/bottom_pane/chat_composer.rs", 11168, "test", "#[test]", "fn vim_normal_operator_pending_consumes_submit_key() {");
  ("src/bottom_pane/chat_composer.rs", 11194, "test", "#[test]", "fn remapped_editor_history_navigation_does_not_fall_back_to_up() {");
  ("src/bottom_pane/chat_composer.rs", 11199, "test", "#[test]", "fn remapping_in_vim_normal_mode_preserves_mode_and_history_navigation() {");
  ("src/bottom_pane/chat_composer.rs", 11246, "test", "#[test]", "fn history_navigation_from_start_of_bang_command_recalls_older_entry() {");
  ("src/bottom_pane/chat_composer.rs", 11282, "test", "#[test]", "fn vim_normal_history_navigation_from_start_of_bang_command_recalls_older_entry() {");
  ("src/bottom_pane/chat_composer.rs", 11317, "test", "#[test]", "fn set_text_content_reattaches_images_without_placeholder_metadata() {");
  ("src/bottom_pane/chat_composer.rs", 11342, "test", "#[test]", "fn large_paste_preserves_image_text_elements_on_submit() {");
  ("src/bottom_pane/chat_composer.rs", 11385, "test", "#[test]", "fn large_paste_with_leading_whitespace_trims_and_shifts_elements() {");
  ("src/bottom_pane/chat_composer.rs", 11428, "test", "#[test]", "fn pasted_crlf_normalizes_newlines_for_elements() {");
  ("src/bottom_pane/chat_composer.rs", 11471, "test", "#[test]", "fn suppressed_submission_restores_pending_paste_payload() {");
  ("src/bottom_pane/chat_composer.rs", 11524, "test", "#[test]", "fn attach_image_without_text_submits_empty_text_and_images() {");
  ("src/bottom_pane/chat_composer.rs", 11563, "test", "#[test]", "fn duplicate_image_placeholders_get_suffix() {");
  ("src/bottom_pane/chat_composer.rs", 11592, "test", "#[test]", "fn image_placeholder_backspace_behaves_like_text_placeholder() {");
  ("src/bottom_pane/chat_composer.rs", 11631, "test", "#[test]", "fn backspace_with_multibyte_text_before_placeholder_does_not_panic() {");
  ("src/bottom_pane/chat_composer.rs", 11661, "test", "#[test]", "fn deleting_one_of_duplicate_image_placeholders_removes_one_entry() {");
  ("src/bottom_pane/chat_composer.rs", 11717, "test", "#[test]", "fn deleting_reordered_image_one_renumbers_text_in_place() {");
  ("src/bottom_pane/chat_composer.rs", 11780, "test", "#[test]", "fn deleting_first_text_element_renumbers_following_text_element() {");
  ("src/bottom_pane/chat_composer.rs", 11819, "test", "#[test]", "fn slash_path_input_submits_without_command_error() {");
  ("src/bottom_pane/chat_composer.rs", 11856, "test", "#[test]", "fn slash_with_leading_space_submits_as_text() {");
  ("src/bottom_pane/chat_composer.rs", 11893, "test", "#[test]", "fn shortcut_modified_input_does_not_enter_paste_bursts() {");
  ("src/bottom_pane/chat_composer.rs", 11939, "test", "#[test]", "fn plain_and_shift_spaces_insert_normally() {");
  ("src/bottom_pane/chat_composer.rs", 11977, "test", "#[test]", "fn non_text_input_flushes_pending_paste_without_inserting_text() {");
  ("src/bottom_pane/chat_composer.rs", 12004, "test", "#[test]", "fn platform_specific_altgr_input_remains_text() {");
  ("src/bottom_pane/chat_composer.rs", 12034, "test", "#[test]", "fn pending_first_ascii_char_flushes_as_typed() {");
  ("src/bottom_pane/chat_composer.rs", 12063, "test", "#[test]", "fn burst_paste_fast_large_inserts_placeholder_on_flush() {");
  ("src/bottom_pane/chat_composer.rs", 12102, "test", "#[test]", "fn humanlike_typing_1000_chars_appears_live_no_placeholder() {");
  ("src/bottom_pane/chat_composer.rs", 12130, "test", "#[test]", "fn slash_popup_not_activated_for_slash_space_text_history_like_input() {");
  ("src/bottom_pane/chat_composer.rs", 12162, "test", "#[test]", "fn slash_popup_activated_for_bare_slash_and_valid_prefixes() {");
  ("src/bottom_pane/chat_composer.rs", 12207, "test", "#[test]", "fn bare_slash_command_can_be_recalled_after_recording_pending_history() {");
  ("src/bottom_pane/chat_composer.rs", 12232, "test", "#[test]", "fn popup_selected_slash_command_records_canonical_command_history() {");
  ("src/bottom_pane/chat_composer.rs", 12257, "test", "#[test]", "fn inline_slash_command_can_be_recalled_after_recording_pending_history() {");
  ("src/bottom_pane/chat_composer.rs", 12291, "test", "#[test]", "fn apply_external_edit_rebuilds_text_and_attachments() {");
  ("src/bottom_pane/chat_composer.rs", 12335, "test", "#[test]", "fn apply_external_edit_absorbs_bash_prefix_without_duplication() {");
  ("src/bottom_pane/chat_composer.rs", 12355, "test", "#[test]", "fn apply_external_edit_can_leave_bash_mode() {");
  ("src/bottom_pane/chat_composer.rs", 12375, "test", "#[test]", "fn apply_external_edit_can_enter_bash_mode() {");
  ("src/bottom_pane/chat_composer.rs", 12395, "test", "#[test]", "fn apply_external_edit_drops_missing_attachments() {");
  ("src/bottom_pane/chat_composer.rs", 12423, "test", "#[test]", "fn apply_external_edit_renumbers_image_placeholders() {");
  ("src/bottom_pane/chat_composer.rs", 12457, "test", "#[test]", "fn current_text_with_pending_expands_placeholders() {");
  ("src/bottom_pane/chat_composer.rs", 12483, "test", "#[test]", "fn current_text_with_pending_expands_overlapping_placeholders() {");
  ("src/bottom_pane/chat_composer.rs", 12510, "test", "#[test]", "fn apply_external_edit_limits_duplicates_to_occurrences() {");
  ("src/bottom_pane/chat_composer.rs", 12541, "test", "#[test]", "fn remote_images_do_not_modify_textarea_text_or_elements() {");
  ("src/bottom_pane/chat_composer.rs", 12562, "test", "#[test]", "fn attach_image_after_remote_prefix_uses_offset_label() {");
  ("src/bottom_pane/chat_composer.rs", 12587, "test", "#[test]", "fn prepare_submission_keeps_remote_offset_local_placeholder_numbering() {");
  ("src/bottom_pane/chat_composer.rs", 12624, "test", "#[test]", "fn prepare_submission_with_only_remote_images_returns_empty_text() {");
  ("src/bottom_pane/chat_composer.rs", 12644, "test", "#[test]", "fn delete_selected_remote_image_relabels_local_placeholders() {");
  ("src/bottom_pane/chat_composer.rs", 12685, "test", "#[test]", "fn input_disabled_ignores_keypresses_and_hides_cursor() {");
  ("src/bottom_pane/chat_composer.rs", 12723, "test", "#[test]", "fn shutdown_in_progress_disables_input_and_uses_hint_without_footer() {");
  ("src/bottom_pane/chat_composer_effort_tests.rs", 6, "test", "#[test]", "fn effort_composer_baseline_repeat_and_lowering_do_not_replay() {");
  ("src/bottom_pane/chat_composer_effort_tests.rs", 42, "test", "#[test]", "fn extension_content_skips_the_effort_transition_in_both_directions() {");
  ("src/bottom_pane/chat_composer_effort_tests.rs", 66, "test", "#[test]", "fn effort_transition_does_not_queue_a_missing_outgoing_status_line() {");
  ("src/bottom_pane/chat_composer_effort_tests.rs", 86, "test", "#[test]", "fn effort_composer_restored_baseline_and_reduced_motion_do_not_start() {");
  ("src/bottom_pane/chat_composer_effort_tests.rs", 122, "test", "#[test]", "fn effort_transition_never_replaces_a_footer_flash() {");
  ("src/bottom_pane/chat_composer_effort_tests.rs", 153, "test", "#[test]", "fn effort_transition_keeps_the_full_footer_row() {");
  ("src/bottom_pane/chat_composer_effort_tests.rs", 187, "test", "#[test]", "fn ultra_accent_upgrades_prompt_glyph() {");
  ("src/bottom_pane/chat_composer_enter_tests.rs", 15, "test", "#[test]", "fn enter_expires_paste_state_without_a_ui_tick() {");
  ("src/bottom_pane/chat_composer_enter_tests.rs", 58, "test", "#[test]", "fn slow_first_draw_keeps_a_queued_paste_newline_and_later_enter_submits() {");
  ("src/bottom_pane/chat_composer_enter_tests.rs", 87, "test", "#[test]", "fn plain_enter_submits_expired_vim_insert_input() {");
  ("src/bottom_pane/chat_composer_history/search_batch_tests.rs", 84, "test", "#[test]", "fn search_batch_late_data_is_cache_only_after_cancel_or_query_edit() {");
  ("src/bottom_pane/chat_composer_history/search_batch_tests.rs", 150, "test", "#[test]", "fn search_batch_rejects_stale_thread_and_log_metadata() {");
  ("src/bottom_pane/chat_composer_history/search_batch_tests.rs", 178, "test", "#[test]", "fn search_batch_read_failure_stops_after_bounded_retries() {");
  ("src/bottom_pane/chat_composer_history/search_batch_tests.rs", 216, "test", "#[test]", "fn search_batch_match_preserves_cursor_for_next_older_search() {");
  ("src/bottom_pane/chat_composer_history/search_batch_tests.rs", 268, "test", "#[test]", "fn search_batch_absent_1024_uses_one_single_and_eight_batches() {");
  ("src/bottom_pane/chat_composer_history.rs", 34, "cfg", "#[cfg(test)]", "mod search_batch_tests;");
  ("src/bottom_pane/chat_composer_history.rs", 35, "path", "#[path = \"chat_composer_history/search_batch_tests.rs\"]", "mod search_batch_tests;");
  ("src/bottom_pane/chat_composer_history.rs", 110, "cfg", "#[cfg(test)]", "pub(crate) fn with_pending(");
  ("src/bottom_pane/chat_composer_history.rs", 127, "cfg", "#[cfg(test)]", "pub(crate) fn with_pending_and_remote(");
  ("src/bottom_pane/chat_composer_history.rs", 1002, "cfg", "#[cfg(test)]", "mod tests {");
  ("src/bottom_pane/chat_composer_history.rs", 1022, "test", "#[test]", "fn duplicate_submissions_are_not_recorded() {");
  ("src/bottom_pane/chat_composer_history.rs", 1051, "test", "#[test]", "fn initial_metadata_preserves_startup_history_but_session_changes_clear_it() {");
  ("src/bottom_pane/chat_composer_history.rs", 1075, "test", "#[test]", "fn persistent_restore_gates_at_mentions() {");
  ("src/bottom_pane/chat_composer_history.rs", 1150, "test", "#[test]", "fn navigation_with_async_fetch() {");
  ("src/bottom_pane/chat_composer_history.rs", 1224, "test", "#[test]", "fn local_history_search_skips_duplicates_and_stops_at_boundaries() {");
  ("src/bottom_pane/chat_composer_history.rs", 1301, "test", "#[test]", "fn repeated_boundary_search_does_not_refetch_persistent_history() {");
  ("src/bottom_pane/chat_composer_history.rs", 1380, "test", "#[test]", "fn search_fetches_persistent_history_until_match() {");
  ("src/bottom_pane/chat_composer_history.rs", 1445, "test", "#[test]", "fn search_skips_duplicate_persistent_matches() {");
  ("src/bottom_pane/chat_composer_history.rs", 1535, "test", "#[test]", "fn search_is_case_insensitive_and_empty_query_finds_latest() {");
  ("src/bottom_pane/chat_composer_history.rs", 1563, "test", "#[test]", "fn reset_navigation_resets_cursor() {");
  ("src/bottom_pane/chat_composer_history.rs", 1596, "test", "#[test]", "fn should_handle_navigation_when_cursor_is_at_line_boundaries() {");
  ("src/bottom_pane/command_popup.rs", 400, "cfg", "#[cfg(test)]", "mod tests {");
  ("src/bottom_pane/command_popup.rs", 405, "test", "#[test]", "fn unavailable_side_conversation_command_is_shown_only_when_searched() {");
  ("src/bottom_pane/command_popup.rs", 443, "test", "#[test]", "fn filter_includes_init_when_typing_prefix() {");
  ("src/bottom_pane/command_popup.rs", 463, "test", "#[test]", "fn selecting_init_by_exact_match() {");
  ("src/bottom_pane/command_popup.rs", 480, "test", "#[test]", "fn model_is_first_suggestion_for_mo() {");
  ("src/bottom_pane/command_popup.rs", 494, "test", "#[test]", "fn service_tier_command_uses_catalog_name_and_description() {");
  ("src/bottom_pane/command_popup.rs", 527, "test", "#[test]", "fn command_popup_wrap_boundary_preserves_following_choice() {");
  ("src/bottom_pane/command_popup.rs", 572, "test", "#[test]", "fn filtered_commands_keep_presentation_order_for_prefix() {");
  ("src/bottom_pane/command_popup.rs", 597, "test", "#[test]", "fn app_command_popup_snapshot() {");
  ("src/bottom_pane/command_popup.rs", 616, "test", "#[test]", "fn voice_command_popup_snapshot() {");
  ("src/bottom_pane/command_popup.rs", 640, "test", "#[test]", "fn prefix_filter_limits_matches_for_ac() {");
  ("src/bottom_pane/command_popup.rs", 659, "test", "#[test]", "fn changing_filter_resets_selection_after_scrolling() {");
  ("src/bottom_pane/command_popup.rs", 691, "test", "#[test]", "fn ranked_shutdown_commands_require_explicit_selection() {");
  ("src/bottom_pane/command_popup.rs", 719, "test", "#[test]", "fn quit_hidden_in_empty_filter_but_shown_for_prefix() {");
  ("src/bottom_pane/command_popup.rs", 731, "test", "#[test]", "fn btw_hidden_in_empty_filter_but_shown_for_prefix() {");
  ("src/bottom_pane/command_popup.rs", 743, "test", "#[test]", "fn plan_command_hidden_when_collaboration_modes_disabled() {");
  ("src/bottom_pane/command_popup.rs", 762, "test", "#[test]", "fn plan_command_visible_when_collaboration_modes_enabled() {");
  ("src/bottom_pane/command_popup.rs", 795, "test", "#[test]", "fn debug_commands_are_hidden_from_popup() {");
  ("src/bottom_pane/custom_prompt_view.rs", 292, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/bottom_pane/custom_prompt_view.rs", 293, "path", "#[path = \"custom_prompt_view_tests.rs\"]", "mod tests;");
  ("src/bottom_pane/custom_prompt_view_tests.rs", 8, "test", "#[test]", "fn picker_prompt_keeps_multiline_cursor_and_escape_hint_visible_after_resize() {");
  ("src/bottom_pane/custom_prompt_view_tests.rs", 46, "test", "#[test]", "fn paste_burst_newline_does_not_submit_short_first_line() {");
  ("src/bottom_pane/custom_prompt_view_tests.rs", 78, "test", "#[test]", "fn paste_burst_newline_after_tab_does_not_submit() {");
  ("src/bottom_pane/custom_prompt_view_tests.rs", 104, "test", "#[test]", "fn delayed_enter_after_typing_submits() {");
  ("src/bottom_pane/custom_prompt_view_tests.rs", 118, "test", "#[test]", "fn vim_insert_escape_clears_paste_burst_before_enter() {");
  ("src/bottom_pane/custom_prompt_view_tests.rs", 134, "test", "#[test]", "fn vim_prompt_hint_tracks_escape_behavior() {");
  ("src/bottom_pane/custom_prompt_view_tests.rs", 169, "test", "#[test]", "fn vim_insert_cursor_tracks_mode_and_normal_mode_commands() {");
  ("src/bottom_pane/custom_prompt_view_tests.rs", 253, "test", "#[test]", "fn escape_without_vim_cancels_prompt() {");
  ("src/bottom_pane/custom_prompt_view_tests.rs", 263, "test", "#[test]", "fn background_prefill_requires_a_matching_unedited_prompt() {");
  ("src/bottom_pane/custom_prompt_view_tests.rs", 279, "test", "#[test]", "fn background_prefill_failure_clears_loading_without_changing_text() {");
  ("src/bottom_pane/custom_prompt_view_tests.rs", 293, "test", "#[test]", "fn background_prefill_preserves_typing_even_after_the_text_is_deleted() {");
  ("src/bottom_pane/custom_prompt_view_tests.rs", 309, "test", "#[test]", "fn background_prefill_preserves_pasted_text() {");
  ("src/bottom_pane/custom_prompt_view_tests.rs", 323, "test", "#[test]", "fn background_prefill_survives_cursor_movement() {");
  ("src/bottom_pane/custom_prompt_view_tests.rs", 340, "test", "#[test]", "fn background_prefill_preserves_replace_backspace_recovery() {");
  ("src/bottom_pane/effort_ignition.rs", 252, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/bottom_pane/effort_ignition.rs", 253, "path", "#[path = \"effort_ignition_tests.rs\"]", "mod tests;");
  ("src/bottom_pane/effort_ignition_tests.rs", 74, "test", "#[test]", "fn effort_tier_maps_only_max_and_ultra() {");
  ("src/bottom_pane/effort_ignition_tests.rs", 88, "test", "#[test]", "fn effort_animation_requires_motion_and_a_reliable_palette() {");
  ("src/bottom_pane/effort_ignition_tests.rs", 107, "test", "#[test]", "fn prompt_accent_blends_with_the_terminal_foreground() {");
  ("src/bottom_pane/effort_ignition_tests.rs", 130, "test", "#[test]", "fn prompt_accent_degrades_with_terminal_color_support() {");
  ("src/bottom_pane/effort_ignition_tests.rs", 164, "test", "#[test]", "fn max_and_ultra_prompts_render_their_accent_and_glyph() {");
  ("src/bottom_pane/effort_ignition_tests.rs", 188, "test", "#[test]", "fn effort_ignition_clock_waits_for_its_first_visible_frame() {");
  ("src/bottom_pane/effort_ignition_tests.rs", 200, "cfg", "#[cfg(unix)]", "fn effort_ignition_finishes_when_palette_is_unavailable() {");
  ("src/bottom_pane/effort_ignition_tests.rs", 201, "test", "#[test]", "fn effort_ignition_finishes_when_palette_is_unavailable() {");
  ("src/bottom_pane/effort_ignition_tests.rs", 216, "test", "#[test]", "fn effort_ignition_random_styles_do_not_repeat_immediately() {");
  ("src/bottom_pane/effort_ignition_tests.rs", 226, "test", "#[test]", "fn envelope_is_zero_outside_and_full_in_the_middle() {");
  ("src/bottom_pane/effort_ignition_tests.rs", 238, "test", "#[test]", "fn wave_only_paints_while_a_sweep_is_crossing_the_composer() {");
  ("src/bottom_pane/effort_ignition_tests.rs", 257, "test", "#[test]", "fn spark_only_fires_after_landing() {");
  ("src/bottom_pane/effort_ignition_tests.rs", 267, "test", "#[test]", "fn effort_ignition_styles_preserve_draft_and_paint_expected_content() {");
  ("src/bottom_pane/effort_ignition_tests.rs", 298, "test", "#[test]", "fn effort_ignition_styles_are_safe_on_tiny_and_offset_areas() {");
  ("src/bottom_pane/effort_ignition_tests.rs", 324, "test", "#[test]", "fn effort_ignition_animation_gallery_snapshot() {");
  ("src/bottom_pane/effort_status_line.rs", 277, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/bottom_pane/effort_status_line.rs", 278, "path", "#[path = \"effort_status_line_tests.rs\"]", "mod tests;");
  ("src/bottom_pane/effort_status_line_tests.rs", 17, "test", "#[test]", "fn clock_waits_for_the_first_visible_frame() {");
  ("src/bottom_pane/effort_status_line_tests.rs", 35, "test", "#[test]", "fn outgoing_status_line_moves_right_and_clips_at_the_edge() {");
  ("src/bottom_pane/effort_status_line_tests.rs", 68, "test", "#[test]", "fn label_and_refreshed_line_appear_in_order() {");
  ("src/bottom_pane/effort_status_line_tests.rs", 94, "test", "#[test]", "fn unicode_and_span_boundaries_are_safe_on_narrow_rows() {");
  ("src/bottom_pane/effort_status_line_tests.rs", 123, "test", "#[test]", "fn links_follow_the_visible_text_through_the_effort_transition() {");
  ("src/bottom_pane/effort_status_line_tests.rs", 163, "test", "#[test]", "fn palette_status_line_colors_survive_the_fade() {");
  ("src/bottom_pane/effort_status_line_tests.rs", 183, "test", "#[test]", "fn ultra_letters_start_wide_at_the_edges_and_converge_to_the_center() {");
  ("src/bottom_pane/effort_status_line_tests.rs", 212, "test", "#[test]", "fn transition_frames_snapshot() {");
  ("src/bottom_pane/experimental_features_view.rs", 464, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/bottom_pane/experimental_features_view.rs", 465, "path", "#[path = \"experimental_features_view_tests.rs\"]", "mod tests;");
  ("src/bottom_pane/experimental_features_view_tests.rs", 4, "test", "#[test]", "fn experimental_features_keep_following_choice_at_wrap_boundary() {");
  ("src/bottom_pane/experimental_features_view_tests.rs", 51, "test", "#[test]", "fn experimental_features_display_metadata() {");
  ("src/bottom_pane/experimental_features_view_tests.rs", 85, "test", "#[test]", "fn experimental_features_discovery_preserves_server_order_and_accepts_new_keys() {");
  ("src/bottom_pane/experimental_features_view_tests.rs", 199, "test", "#[test]", "fn experimental_features_empty_error_and_cancel_remain_usable() {");
  ("src/bottom_pane/feedback_note_view.rs", 483, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/bottom_pane/feedback_note_view.rs", 484, "path", "#[path = \"feedback_note_view_tests.rs\"]", "mod tests;");
  ("src/bottom_pane/feedback_note_view_tests.rs", 51, "test", "#[test]", "fn feedback_category_titles() {");
  ("src/bottom_pane/feedback_note_view_tests.rs", 64, "test", "#[test]", "fn feedback_view_bug() {");
  ("src/bottom_pane/feedback_note_view_tests.rs", 71, "test", "#[test]", "fn feedback_view_safety_check() {");
  ("src/bottom_pane/feedback_note_view_tests.rs", 78, "test", "#[test]", "fn feedback_disclosure_matches_audience_at_normal_and_narrow_widths() {");
  ("src/bottom_pane/feedback_note_view_tests.rs", 129, "test", "#[test]", "fn feedback_disclosure_scrolls_without_hiding_input_in_short_panes() {");
  ("src/bottom_pane/feedback_note_view_tests.rs", 164, "test", "#[test]", "fn feedback_disclosure_keeps_editor_visible_in_four_rows() {");
  ("src/bottom_pane/feedback_note_view_tests.rs", 213, "test", "#[test]", "fn feedback_paste_burst_preserves_multiline_note_until_submit() {");
  ("src/bottom_pane/feedback_note_view_tests.rs", 271, "test", "#[test]", "fn feedback_bracketed_paste_does_not_reach_chat_composer() {");
  ("src/bottom_pane/feedback_note_view_tests.rs", 310, "test", "#[test]", "fn remote_save_shortcut_keeps_the_note_for_explicit_upload() {");
  ("src/bottom_pane/feedback_note_view_tests.rs", 343, "test", "#[test]", "fn submit_feedback_omits_empty_note() {");
  ("src/bottom_pane/feedback_note_view_tests.rs", 371, "test", "#[test]", "fn save_shortcut_keeps_note_and_consent_with_or_without_uploads() {");
  ("src/bottom_pane/feedback_note_view_tests.rs", 405, "test", "#[test]", "fn feedback_note_cancel_does_not_submit() {");
  ("src/bottom_pane/feedback_view.rs", 341, "cfg", "#[cfg(test)]", "mod tests {");
  ("src/bottom_pane/feedback_view.rs", 398, "test", "#[test]", "fn feedback_upload_consent_lists_doctor_report() {");
  ("src/bottom_pane/feedback_view.rs", 415, "test", "#[test]", "fn feedback_upload_consent_lists_windows_sandbox_log_when_included() {");
  ("src/bottom_pane/feedback_view.rs", 435, "test", "#[test]", "fn should_show_feedback_connectivity_details_only_for_non_good_result_with_diagnostics() {");
  ("src/bottom_pane/feedback_view.rs", 460, "test", "#[test]", "fn issue_url_available_for_bug_bad_result_safety_check_and_other() {");
  ("src/bottom_pane/feedback_view.rs", 505, "test", "#[test]", "fn feedback_success_cell_matches_external_bug_copy() {");
  ("src/bottom_pane/feedback_view.rs", 523, "test", "#[test]", "fn feedback_success_cell_matches_employee_bug_copy() {");
  ("src/bottom_pane/feedback_view.rs", 543, "test", "#[test]", "fn feedback_success_cell_matches_good_result_copy() {");
  ("src/bottom_pane/feedback_view.rs", 561, "test", "#[test]", "fn feedback_success_cell_uses_issue_links_for_remaining_categories() {");
  ("src/bottom_pane/file_search_popup.rs", 189, "cfg", "#[cfg(test)]", "mod tests {");
  ("src/bottom_pane/file_search_popup.rs", 206, "test", "#[test]", "fn long_paths_keep_distinguishing_filenames_and_original_selection() {");
  ("src/bottom_pane/file_search_popup.rs", 283, "test", "#[test]", "fn set_matches_keeps_only_the_first_page_of_results() {");
  ("src/bottom_pane/footer.rs", 114, "cfg", "#[cfg(test)]", "pub(crate) fn default_bindings() -> Self {");
  ("src/bottom_pane/footer.rs", 285, "cfg", "#[cfg(test)]", "pub(crate) fn left_fits(area: Rect, left_width: u16) -> bool {");
  ("src/bottom_pane/footer.rs", 296, "cfg", "#[cfg(test)]", "QueueShort,");
  ("src/bottom_pane/footer.rs", 333, "cfg", "#[cfg(test)]", "SummaryHintKind::QueueShort => {");
  ("src/bottom_pane/footer.rs", 356, "cfg", "#[cfg(test)]", "pub(crate) enum SummaryLeft {");
  ("src/bottom_pane/footer.rs", 363, "cfg", "#[cfg(test)]", "pub(crate) fn single_line_footer_layout(");
  ("src/bottom_pane/footer.rs", 970, "cfg", "#[cfg(test)]", "mod tests {");
  ("src/bottom_pane/footer.rs", 981, "test", "#[test]", "fn voice_live_microphone_indicator_is_red() {");
  ("src/bottom_pane/footer.rs", 987, "test", "#[test]", "fn voice_footer_rendering_preserves_text_and_styles() {");
  ("src/bottom_pane/footer.rs", 1291, "test", "#[test]", "fn footer_snapshots() {");
  ("src/bottom_pane/footer.rs", 1703, "test", "#[test]", "fn footer_status_line_truncates_to_keep_mode_indicator() {");
  ("src/bottom_pane/hooks_browser_render.rs", 241, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/bottom_pane/hooks_browser_render.rs", 242, "path", "#[path = \"hooks_browser_render_tests.rs\"]", "mod tests;");
  ("src/bottom_pane/hooks_browser_render_tests.rs", 23, "test", "#[test]", "fn wide_titles_preserve_reverse_video_selection_and_dim_index() {");
  ("src/bottom_pane/hooks_browser_render_tests.rs", 56, "test", "#[test]", "fn wrapped_hook_command_preserves_the_complete_url_destination() {");
  ("src/bottom_pane/hooks_browser_view.rs", 62, "cfg", "#[cfg(test)]", "pub(crate) fn new(");
  ("src/bottom_pane/hooks_browser_view.rs", 760, "cfg", "#[cfg(test)]", "mod tests {");
  ("src/bottom_pane/hooks_browser_view.rs", 901, "test", "#[test]", "fn renders_event_browser() {");
  ("src/bottom_pane/hooks_browser_view.rs", 914, "test", "#[test]", "fn compact_hooks_keep_the_last_event_and_selection_visible() {");
  ("src/bottom_pane/hooks_browser_view.rs", 944, "test", "#[test]", "fn selected_event_rows_use_the_shared_selection_style() {");
  ("src/bottom_pane/hooks_browser_view.rs", 964, "test", "#[test]", "fn renders_event_browser_with_review_column_when_needed() {");
  ("src/bottom_pane/hooks_browser_view.rs", 1001, "test", "#[test]", "fn renders_event_browser_with_issues() {");
  ("src/bottom_pane/hooks_browser_view.rs", 1020, "test", "#[test]", "fn renders_handler_browser_with_details() {");
  ("src/bottom_pane/hooks_browser_view.rs", 1027, "test", "#[test]", "fn renders_handler_status_messages_with_blank_fallback() {");
  ("src/bottom_pane/hooks_browser_view.rs", 1067, "test", "#[test]", "fn renders_mcp_tool_handler_with_server_and_tool_details() {");
  ("src/bottom_pane/hooks_browser_view.rs", 1099, "test", "#[test]", "fn renders_handler_additional_context_limit() {");
  ("src/bottom_pane/hooks_browser_view.rs", 1128, "test", "#[test]", "fn renders_untrusted_enabled_handler_as_inactive() {");
  ("src/bottom_pane/hooks_browser_view.rs", 1160, "test", "#[test]", "fn review_needed_handler_rows_use_warning_color() {");
  ("src/bottom_pane/hooks_browser_view.rs", 1202, "test", "#[test]", "fn review_needed_handler_header_uses_warning_color() {");
  ("src/bottom_pane/hooks_browser_view.rs", 1216, "test", "#[test]", "fn renders_managed_handler_without_toggle_hint() {");
  ("src/bottom_pane/hooks_browser_view.rs", 1227, "test", "#[test]", "fn renders_selected_managed_handler() {");
  ("src/bottom_pane/hooks_browser_view.rs", 1265, "test", "#[test]", "fn renders_scrolled_handler_window() {");
  ("src/bottom_pane/hooks_browser_view.rs", 1303, "test", "#[test]", "fn renders_command_details_with_three_line_cap() {");
  ("src/bottom_pane/hooks_browser_view.rs", 1332, "test", "#[test]", "fn renders_empty_handler_browser_message() {");
  ("src/bottom_pane/hooks_browser_view.rs", 1349, "test", "#[test]", "fn managed_hooks_count_as_active() {");
  ("src/bottom_pane/hooks_browser_view.rs", 1378, "test", "#[test]", "fn review_needed_hooks_are_not_active() {");
  ("src/bottom_pane/hooks_browser_view.rs", 1410, "test", "#[test]", "fn review_needed_event_is_selected_by_default() {");
  ("src/bottom_pane/hooks_browser_view.rs", 1437, "test", "#[test]", "fn renders_review_needed_handler() {");
  ("src/bottom_pane/hooks_browser_view.rs", 1494, "test", "#[test]", "fn toggle_keys_toggle_unmanaged_handler() {");
  ("src/bottom_pane/hooks_browser_view.rs", 1501, "test", "#[test]", "fn space_does_not_toggle_managed_handler() {");
  ("src/bottom_pane/hooks_browser_view.rs", 1525, "test", "#[test]", "fn trust_key_trusts_review_needed_handler_without_changing_enablement() {");
  ("src/bottom_pane/hooks_browser_view.rs", 1561, "test", "#[test]", "fn trust_key_preserves_disabled_modified_handler() {");
  ("src/bottom_pane/hooks_browser_view.rs", 1600, "test", "#[test]", "fn trust_key_on_event_page_trusts_all_review_needed_hooks() {");
  ("src/bottom_pane/hooks_browser_view.rs", 1678, "test", "#[test]", "fn escape_returns_to_the_selected_event() {");
  ("src/bottom_pane/hooks_browser_view.rs", 1692, "test", "#[test]", "fn esc_routes_through_the_view() {");
  ("src/bottom_pane/list_selection_view.rs", 2052, "cfg", "#[cfg(test)]", "mod tests {");
  ("src/bottom_pane/list_selection_view.rs", 2068, "test", "#[test]", "fn chord_cancellation_reaches_editable_filter() {");
  ("src/bottom_pane/list_selection_view.rs", 2146, "test", "#[test]", "fn secondary_action_respects_search_disabled_rows_and_dismissal() {");
  ("src/bottom_pane/list_selection_view.rs", 2189, "test", "#[test]", "fn searchable_list_honors_configured_printable_accept_alternative() {");
  ("src/bottom_pane/list_selection_view.rs", 2333, "test", "#[test]", "fn renders_blank_line_between_title_and_items_without_subtitle() {");
  ("src/bottom_pane/list_selection_view.rs", 2342, "test", "#[test]", "fn renders_blank_line_between_subtitle_and_items() {");
  ("src/bottom_pane/list_selection_view.rs", 2356, "test", "#[test]", "fn theme_picker_subtitle_uses_fallback_text_in_94x35_terminal() {");
  ("src/bottom_pane/list_selection_view.rs", 2373, "test", "#[test]", "fn theme_picker_enables_side_content_background_preservation() {");
  ("src/bottom_pane/list_selection_view.rs", 2386, "test", "#[test]", "fn preserve_side_content_bg_keeps_rendered_background_colors() {");
  ("src/bottom_pane/list_selection_view.rs", 2429, "test", "#[test]", "fn snapshot_footer_note_wraps() {");
  ("src/bottom_pane/list_selection_view.rs", 2461, "test", "#[test]", "fn renders_search_query_line_when_enabled() {");
  ("src/bottom_pane/list_selection_view.rs", 2492, "test", "#[test]", "fn empty_searchable_list_keeps_search_and_no_matches_visible() {");
  ("src/bottom_pane/list_selection_view.rs", 2515, "test", "#[test]", "fn paste_appends_to_search_query_and_filters_items() {");
  ("src/bottom_pane/list_selection_view.rs", 2547, "test", "#[test]", "fn whitespace_only_paste_is_ignored() {");
  ("src/bottom_pane/list_selection_view.rs", 2570, "test", "#[test]", "fn switching_tabs_changes_visible_items_and_clears_search() {");
  ("src/bottom_pane/list_selection_view.rs", 2622, "test", "#[test]", "fn tabbed_view_preserves_current_row_on_initial_selection_and_tab_switch() {");
  ("src/bottom_pane/list_selection_view.rs", 2682, "test", "#[test]", "fn space_appends_to_active_search_instead_of_toggling_selected_item() {");
  ("src/bottom_pane/list_selection_view.rs", 2722, "test", "#[test]", "fn configured_list_binding_takes_precedence_over_search_toggle_key() {");
  ("src/bottom_pane/list_selection_view.rs", 2770, "test", "#[test]", "fn configured_cancel_binding_takes_precedence_over_space_toggle() {");
  ("src/bottom_pane/list_selection_view.rs", 2807, "test", "#[test]", "fn single_line_row_display_truncates_instead_of_wrapping() {");
  ("src/bottom_pane/list_selection_view.rs", 2862, "test", "#[test]", "fn name_column_width_override_moves_description_column_right() {");
  ("src/bottom_pane/list_selection_view.rs", 2929, "test", "#[test]", "fn enter_with_no_matches_triggers_cancel_callback() {");
  ("src/bottom_pane/list_selection_view.rs", 2960, "test", "#[test]", "fn move_down_without_selection_change_does_not_fire_callback() {");
  ("src/bottom_pane/list_selection_view.rs", 2989, "test", "#[test]", "fn disabled_current_rows_skip_default_selection_and_number_shortcuts() {");
  ("src/bottom_pane/list_selection_view.rs", 3047, "test", "#[test]", "fn automatic_shortcuts_stop_at_nine() {");
  ("src/bottom_pane/list_selection_view.rs", 3071, "test", "#[test]", "fn c0_ctrl_p_respects_unbound_list_move_up() {");
  ("src/bottom_pane/list_selection_view.rs", 3103, "test", "#[test]", "fn c0_ctrl_n_respects_unbound_list_move_down() {");
  ("src/bottom_pane/list_selection_view.rs", 3134, "test", "#[test]", "fn c0_ctrl_p_respects_remapped_list_move_down() {");
  ("src/bottom_pane/list_selection_view.rs", 3165, "test", "#[test]", "fn page_and_jump_navigation_use_list_keymap() {");
  ("src/bottom_pane/list_selection_view.rs", 3204, "test", "#[test]", "fn page_and_jump_navigation_skip_trailing_disabled_rows_without_wrapping() {");
  ("src/bottom_pane/list_selection_view.rs", 3236, "test", "#[test]", "fn wraps_long_option_without_overflowing_columns() {");
  ("src/bottom_pane/list_selection_view.rs", 3277, "test", "#[test]", "fn width_changes_do_not_hide_rows() {");
  ("src/bottom_pane/list_selection_view.rs", 3331, "test", "#[test]", "fn narrow_width_keeps_all_rows_visible() {");
  ("src/bottom_pane/list_selection_view.rs", 3359, "test", "#[test]", "fn snapshot_model_picker_width_80() {");
  ("src/bottom_pane/list_selection_view.rs", 3406, "test", "#[test]", "fn snapshot_narrow_width_preserves_third_option() {");
  ("src/bottom_pane/list_selection_view.rs", 3433, "test", "#[test]", "fn snapshot_narrow_width_counts_halfwidth_sound_marks() {");
  ("src/bottom_pane/list_selection_view.rs", 3468, "test", "#[test]", "fn snapshot_auto_visible_col_width_mode_scroll_behavior() {");
  ("src/bottom_pane/list_selection_view.rs", 3476, "test", "#[test]", "fn snapshot_auto_all_rows_col_width_mode_scroll_behavior() {");
  ("src/bottom_pane/list_selection_view.rs", 3484, "test", "#[test]", "fn auto_all_rows_col_width_does_not_shift_when_scrolling() {");
  ("src/bottom_pane/list_selection_view.rs", 3519, "test", "#[test]", "fn side_layout_width_half_uses_exact_split() {");
  ("src/bottom_pane/list_selection_view.rs", 3546, "test", "#[test]", "fn side_layout_width_half_falls_back_when_list_would_be_too_narrow() {");
  ("src/bottom_pane/list_selection_view.rs", 3571, "test", "#[test]", "fn stacked_side_content_is_used_when_side_by_side_does_not_fit() {");
  ("src/bottom_pane/list_selection_view.rs", 3609, "test", "#[test]", "fn side_content_clearing_resets_symbols_and_style() {");
  ("src/bottom_pane/list_selection_view.rs", 3668, "test", "#[test]", "fn side_content_clearing_handles_non_zero_buffer_origin() {");
  ("src/bottom_pane/list_selection_view.rs", 3710, "cfg", "#[cfg(test)]", "mod picker_tests;");
  ("src/bottom_pane/list_selection_view.rs", 3711, "path", "#[path = \"selection_picker_tests.rs\"]", "mod picker_tests;");
  ("src/bottom_pane/mcp_server_elicitation.rs", 5, "cfg", "#[cfg(test)]", "use crate::app_command::AppCommand as Op;");
  ("src/bottom_pane/mcp_server_elicitation.rs", 746, "cfg", "#[cfg(test)]", "pub(crate) fn new(");
  ("src/bottom_pane/mcp_server_elicitation.rs", 1831, "cfg", "#[cfg(test)]", "mod consent_tests;");
  ("src/bottom_pane/mcp_server_elicitation.rs", 1832, "path", "#[path = \"mcp_server_elicitation_consent_tests.rs\"]", "mod consent_tests;");
  ("src/bottom_pane/mcp_server_elicitation.rs", 1835, "cfg", "#[cfg(test)]", "mod tests {");
  ("src/bottom_pane/mcp_server_elicitation.rs", 1959, "test", "#[test]", "fn parses_boolean_form_request() {");
  ("src/bottom_pane/mcp_server_elicitation.rs", 2019, "test", "#[test]", "fn empty_object_schema_uses_approval_actions() {");
  ("src/bottom_pane/mcp_server_elicitation.rs", 2074, "test", "#[test]", "fn empty_tool_approval_schema_uses_approval_actions() {");
  ("src/bottom_pane/mcp_server_elicitation.rs", 2128, "test", "#[test]", "fn tool_suggestion_meta_is_parsed_into_request_payload() {");
  ("src/bottom_pane/mcp_server_elicitation.rs", 2161, "test", "#[test]", "fn plugin_tool_suggestion_meta_without_install_url_is_parsed_into_request_payload() {");
  ("src/bottom_pane/mcp_server_elicitation.rs", 2193, "test", "#[test]", "fn tool_approval_display_params_prefer_explicit_display_order() {");
  ("src/bottom_pane/mcp_server_elicitation.rs", 2240, "test", "#[test]", "fn rejects_numbers_outside_integer_bounds() {");
  ("src/bottom_pane/mcp_server_elicitation.rs", 2253, "test", "#[test]", "fn submit_sends_accept_with_typed_content() {");
  ("src/bottom_pane/mcp_server_elicitation.rs", 2356, "test", "#[test]", "fn horizontal_list_keys_move_between_select_fields() {");
  ("src/bottom_pane/mcp_server_elicitation.rs", 2400, "test", "#[test]", "fn switching_fields_clears_length_validation_flash() {");
  ("src/bottom_pane/mcp_server_elicitation.rs", 2428, "test", "#[test]", "fn text_fields_inherit_composer_chord_context_and_submit_binding() {");
  ("src/bottom_pane/mcp_server_elicitation.rs", 2488, "test", "#[test]", "fn empty_tool_approval_schema_session_choice_sets_persist_meta() {");
  ("src/bottom_pane/mcp_server_elicitation.rs", 2542, "test", "#[test]", "fn empty_tool_approval_schema_always_allow_sets_persist_meta() {");
  ("src/bottom_pane/mcp_server_elicitation.rs", 2596, "test", "#[test]", "fn ctrl_c_cancels_elicitation() {");
  ("src/bottom_pane/mcp_server_elicitation.rs", 2647, "test", "#[test]", "fn queues_requests_fifo() {");
  ("src/bottom_pane/mcp_server_elicitation.rs", 2729, "test", "#[test]", "fn resolved_request_dismisses_overlay_without_emitting_events() {");
  ("src/bottom_pane/mcp_server_elicitation.rs", 2798, "test", "#[test]", "fn form_prompt_preserves_the_complete_wrapped_url_destination() {");
  ("src/bottom_pane/mcp_server_elicitation.rs", 2835, "test", "#[test]", "fn boolean_form_snapshot() {");
  ("src/bottom_pane/mcp_server_elicitation.rs", 2875, "test", "#[test]", "fn approval_form_tool_approval_snapshot() {");
  ("src/bottom_pane/mcp_server_elicitation.rs", 2906, "test", "#[test]", "fn message_only_form_snapshot() {");
  ("src/bottom_pane/mcp_server_elicitation.rs", 2929, "test", "#[test]", "fn message_only_form_with_persist_options_snapshot() {");
  ("src/bottom_pane/mcp_server_elicitation.rs", 2957, "test", "#[test]", "fn approval_form_tool_approval_with_persist_options_snapshot() {");
  ("src/bottom_pane/mcp_server_elicitation.rs", 2987, "test", "#[test]", "fn approval_form_tool_approval_with_param_summary_snapshot() {");
  ("src/bottom_pane/mcp_server_elicitation_consent_tests.rs", 3, "cfg", "#![cfg(test)]", "use super::tests::form_request;");
  ("src/bottom_pane/mcp_server_elicitation_consent_tests.rs", 11, "test", "#[test]", "fn text_fields_cannot_accept_through_ambiguous_control_bindings() {");
  ("src/bottom_pane/memories_settings_view.rs", 470, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/bottom_pane/memories_settings_view.rs", 471, "path", "#[path = \"memories_settings_view_tests.rs\"]", "mod tests;");
  ("src/bottom_pane/memories_settings_view_tests.rs", 5, "test", "#[test]", "fn reset_confirmation_keeps_both_choices_at_wrap_boundary() {");
  ("src/bottom_pane/mentions_v2/render.rs", 402, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/bottom_pane/mentions_v2/render.rs", 403, "path", "#[path = \"render_tests.rs\"]", "mod tests;");
  ("src/bottom_pane/mentions_v2/render_tests.rs", 55, "test", "#[test]", "fn live_picker_frame_snapshots() {");
  ("src/bottom_pane/mentions_v2/render_tests.rs", 81, "test", "#[test]", "fn selection_covers_the_row_and_empty_filter_clears_previous_results() {");
  ("src/bottom_pane/mentions_v2/render_tests.rs", 140, "test", "#[test]", "fn filesystem_columns_use_terminal_cell_widths() {");
  ("src/bottom_pane/mentions_v2/render_tests.rs", 171, "test", "#[test]", "fn fuzzy_matches_preserve_graphemes_when_truncated() {");
  ("src/bottom_pane/mentions_v2/render_tests.rs", 211, "test", "#[test]", "fn parent_path_highlight_after_joined_emoji() {");
  ("src/bottom_pane/mentions_v2/render_tests.rs", 239, "test", "#[test]", "fn long_mentions_leave_room_for_distinguishing_parent_paths() {");
  ("src/bottom_pane/mentions_v2/search_catalog.rs", 265, "cfg", "#[cfg(test)]", "mod tests {");
  ("src/bottom_pane/mentions_v2/search_catalog.rs", 270, "test", "#[test]", "fn cloud_task_mention_matches_the_original_title_and_inserts_safe_text() {");
  ("src/bottom_pane/mentions_v2/search_catalog.rs", 292, "test", "#[test]", "fn plugin_mention_name_uses_display_segments_when_they_match_plugin_name() {");
  ("src/bottom_pane/mentions_v2/search_catalog.rs", 311, "test", "#[test]", "fn generated_app_mentions_use_bounded_display_names() {");
  ("src/bottom_pane/mentions_v2/search_catalog.rs", 332, "test", "#[test]", "fn plugin_mention_name_falls_back_to_title_cased_plugin_name() {");
  ("src/bottom_pane/mod.rs", 98, "cfg", "#[cfg(test)]", "mod question_tests;");
  ("src/bottom_pane/mod.rs", 99, "path", "#[path = \"questions_tests.rs\"]", "mod question_tests;");
  ("src/bottom_pane/mod.rs", 189, "cfg", "#[cfg(test)]", "pub(crate) use footer::goal_status_indicator_line;");
  ("src/bottom_pane/mod.rs", 225, "cfg", "#[cfg(test)]", "pub(crate) use title_setup::preview_line_for_title_items;");
  ("src/bottom_pane/mod.rs", 303, "cfg", "#[cfg(test)]", "pub(crate) use experimental_features_view::ExperimentalFeatureItem;");
  ("src/bottom_pane/mod.rs", 833, "cfg", "#[cfg(test)]", "pub(crate) fn context_window_percent(&self) -> Option<i64> {");
  ("src/bottom_pane/mod.rs", 838, "cfg", "#[cfg(test)]", "pub(crate) fn context_window_used_tokens(&self) -> Option<i64> {");
  ("src/bottom_pane/mod.rs", 1411, "cfg", "#[cfg(test)]", "pub(crate) fn composer_cursor(&self) -> usize {");
  ("src/bottom_pane/mod.rs", 1416, "cfg", "#[cfg(test)]", "pub(crate) fn composer_text_elements(&self) -> Vec<TextElement> {");
  ("src/bottom_pane/mod.rs", 1425, "cfg", "#[cfg(test)]", "pub(crate) fn composer_local_image_paths(&self) -> Vec<PathBuf> {");
  ("src/bottom_pane/mod.rs", 1553, "cfg", "#[cfg(test)]", "pub(crate) fn quit_shortcut_hint_visible(&self) -> bool {");
  ("src/bottom_pane/mod.rs", 1558, "cfg", "#[cfg(test)]", "pub(crate) fn status_indicator_visible(&self) -> bool {");
  ("src/bottom_pane/mod.rs", 1978, "cfg", "#[cfg(test)]", "pub(crate) fn pending_thread_approvals(&self) -> &[String] {");
  ("src/bottom_pane/mod.rs", 2716, "cfg", "#[cfg(test)]", "pub(crate) fn take_recent_submission_images(&mut self) -> Vec<PathBuf> {");
  ("src/bottom_pane/mod.rs", 3051, "cfg", "#[cfg(test)]", "mod tests {");
  ("src/bottom_pane/mod.rs", 3053, "path", "#[path = \"actionable_banner_tests.rs\"]", "mod actionable_banner_tests;");
  ("src/bottom_pane/mod.rs", 3055, "path", "#[path = \"picker_hint_tests.rs\"]", "mod picker_hint_tests;");
  ("src/bottom_pane/mod.rs", 3103, "test", "#[test]", "fn clipboard_image_undo_preserves_buffered_typing() {");
  ("src/bottom_pane/mod.rs", 3151, "test", "#[test]", "fn flush_buffered_typing_in_background_and_covering_editors() {");
  ("src/bottom_pane/mod.rs", 3192, "test", "#[test]", "fn inline_banner_snapshot() {");
  ("src/bottom_pane/mod.rs", 3228, "test", "#[test]", "fn escape_closes_shortcut_help_before_inline_banner() {");
  ("src/bottom_pane/mod.rs", 3257, "test", "#[test]", "fn backend_banner_snapshots_and_numbered_actions() {");
  ("src/bottom_pane/mod.rs", 3347, "test", "#[test]", "fn view_transition_key_guard_survives_an_intervening_modal() {");
  ("src/bottom_pane/mod.rs", 3375, "test", "#[test]", "fn transition_events_reach_a_view_covered_by_a_modal() {");
  ("src/bottom_pane/mod.rs", 3461, "test", "#[test]", "fn ctrl_c_on_modal_consumes_without_showing_quit_hint() {");
  ("src/bottom_pane/mod.rs", 3488, "test", "#[test]", "fn ctrl_c_cancels_history_search_without_clearing_draft_or_showing_quit_hint() {");
  ("src/bottom_pane/mod.rs", 3528, "test", "#[test]", "fn overlay_not_shown_above_approval_modal() {");
  ("src/bottom_pane/mod.rs", 3563, "test", "#[test]", "fn approval_request_shows_immediately_without_recent_typing() {");
  ("src/bottom_pane/mod.rs", 3576, "test", "#[test]", "fn approval_request_is_delayed_after_recent_typing() {");
  ("src/bottom_pane/mod.rs", 3640, "test", "#[test]", "fn continued_typing_resets_delayed_approval_idle_deadline() {");
  ("src/bottom_pane/mod.rs", 3662, "test", "#[test]", "fn typed_approval_shortcuts_during_delay_stay_in_composer() {");
  ("src/bottom_pane/mod.rs", 3693, "test", "#[test]", "fn delayed_approval_shortcut_works_after_idle_deadline() {");
  ("src/bottom_pane/mod.rs", 3722, "test", "#[test]", "fn dismiss_app_server_request_prunes_delayed_approval() {");
  ("src/bottom_pane/mod.rs", 3751, "test", "#[test]", "fn dismiss_app_server_request_removes_matching_buried_view() {");
  ("src/bottom_pane/mod.rs", 3781, "test", "#[test]", "fn cancel_vim_count_targets_the_focused_prompt() {");
  ("src/bottom_pane/mod.rs", 3826, "test", "#[test]", "fn apply_text_suggestion_updates_matching_prompt_beneath_an_overlay() {");
  ("src/bottom_pane/mod.rs", 3861, "test", "#[test]", "fn dismiss_app_server_request_returns_false_when_no_view_matches() {");
  ("src/bottom_pane/mod.rs", 3891, "test", "#[test]", "fn completing_top_view_preserves_underlying_view() {");
  ("src/bottom_pane/mod.rs", 3916, "test", "#[test]", "fn composer_shown_after_denied_while_task_running() {");
  ("src/bottom_pane/mod.rs", 3985, "test", "#[test]", "fn status_indicator_visible_during_command_execution() {");
  ("src/bottom_pane/mod.rs", 4037, "test", "#[test]", "fn turn_start_keeps_an_outstanding_approval_paused() {");
  ("src/bottom_pane/mod.rs", 4060, "test", "#[test]", "fn status_and_composer_fill_height_without_bottom_padding() {");
  ("src/bottom_pane/mod.rs", 4092, "test", "#[test]", "fn status_only_snapshot() {");
  ("src/bottom_pane/mod.rs", 4116, "test", "#[test]", "fn unified_exec_summary_does_not_increase_height_when_status_visible() {");
  ("src/bottom_pane/mod.rs", 4146, "test", "#[test]", "fn status_with_details_and_queued_messages_snapshot() {");
  ("src/bottom_pane/mod.rs", 4184, "test", "#[test]", "fn queued_messages_visible_when_status_hidden_snapshot() {");
  ("src/bottom_pane/mod.rs", 4217, "test", "#[test]", "fn status_and_queued_messages_snapshot() {");
  ("src/bottom_pane/mod.rs", 4249, "test", "#[test]", "fn remote_images_render_above_composer_text() {");
  ("src/bottom_pane/mod.rs", 4279, "test", "#[test]", "fn drain_pending_submission_state_clears_remote_image_urls() {");
  ("src/bottom_pane/mod.rs", 4303, "test", "#[test]", "fn esc_with_skill_popup_does_not_interrupt_task() {");
  ("src/bottom_pane/mod.rs", 4352, "test", "#[test]", "fn esc_dismisses_slash_command_popup_without_interrupting_task() {");
  ("src/bottom_pane/mod.rs", 4421, "test", "#[test]", "fn esc_with_agent_command_without_popup_does_not_interrupt_task() {");
  ("src/bottom_pane/mod.rs", 4463, "test", "#[test]", "fn esc_release_after_dismissing_agent_picker_does_not_interrupt_task() {");
  ("src/bottom_pane/mod.rs", 4512, "test", "#[test]", "fn esc_interrupts_running_task_when_no_popup() {");
  ("src/bottom_pane/mod.rs", 4545, "test", "#[test]", "fn narrow_status_keeps_the_complete_vim_interrupt_hint() {");
  ("src/bottom_pane/mod.rs", 4575, "test", "#[test]", "fn clipped_steer_preview_keeps_the_status_interrupt_hint() {");
  ("src/bottom_pane/mod.rs", 4617, "test", "#[test]", "fn remapped_interrupt_turn_uses_configured_key_including_agent_drafts() {");
  ("src/bottom_pane/mod.rs", 4650, "test", "#[test]", "fn selection_view_esc_respects_remapped_list_cancel() {");
  ("src/bottom_pane/mod.rs", 4681, "test", "#[test]", "fn esc_routes_to_handle_key_event_when_requested() {");
  ("src/bottom_pane/mod.rs", 4741, "test", "#[test]", "fn release_events_are_ignored_for_active_view() {");
  ("src/bottom_pane/mod.rs", 4796, "test", "#[test]", "fn paste_completion_clears_stacked_views_and_restores_composer_input() {");
  ("src/bottom_pane/multi_select_picker.rs", 918, "cfg", "#[cfg(test)]", "pub(super) mod tests {");
  ("src/bottom_pane/multi_select_picker.rs", 968, "test", "#[test]", "fn non_orderable_items_cannot_move_or_be_crossed() {");
  ("src/bottom_pane/multi_select_picker.rs", 1007, "test", "#[test]", "fn horizontal_list_keys_reorder_orderable_items() {");
  ("src/bottom_pane/multi_select_picker.rs", 1039, "test", "#[test]", "fn section_break_after_item_renders_separator_row() {");
  ("src/bottom_pane/multi_select_picker.rs", 1064, "test", "#[test]", "fn searchable_plain_j_updates_query_instead_of_navigating() {");
  ("src/bottom_pane/multi_select_picker.rs", 1082, "test", "#[test]", "fn page_and_jump_navigation_use_list_keymap() {");
  ("src/bottom_pane/multi_select_picker.rs", 1126, "test", "#[test]", "fn short_picker_preserves_selected_row_when_overflow_spacers_yield() {");
  ("src/bottom_pane/multi_select_picker.rs", 1177, "test", "#[test]", "fn picker_appearance_renders_checkboxes_preview_and_overflow() {");
  ("src/bottom_pane/paste_burst.rs", 218, "cfg", "#[cfg(test)]", "pub(crate) fn recommended_active_flush_delay() -> Duration {");
  ("src/bottom_pane/paste_burst.rs", 518, "cfg", "#[cfg(test)]", "mod tests {");
  ("src/bottom_pane/paste_burst.rs", 525, "test", "#[test]", "fn ascii_first_char_is_held_then_flushes_as_typed() {");
  ("src/bottom_pane/paste_burst.rs", 541, "test", "#[test]", "fn ascii_two_fast_chars_start_buffer_from_pending_and_flush_as_paste() {");
  ("src/bottom_pane/paste_burst.rs", 566, "test", "#[test]", "fn flush_before_modified_input_includes_pending_first_char() {");
  ("src/bottom_pane/paste_burst.rs", 581, "test", "#[test]", "fn decide_begin_buffer_only_triggers_for_pastey_prefixes() {");
  ("src/bottom_pane/paste_burst.rs", 603, "test", "#[test]", "fn newline_suppression_window_outlives_buffer_flush() {");
  ("src/bottom_pane/pending_input_preview.rs", 295, "cfg", "#[cfg(test)]", "mod tests {");
  ("src/bottom_pane/pending_input_preview.rs", 301, "test", "#[test]", "fn desired_height_empty() {");
  ("src/bottom_pane/pending_input_preview.rs", 307, "test", "#[test]", "fn oversized_preview_urls_keep_complete_destinations() {");
  ("src/bottom_pane/pending_input_preview.rs", 348, "test", "#[test]", "fn narrow_preview_clips_the_overflow_and_edit_hint() {");
  ("src/bottom_pane/pending_input_preview.rs", 361, "test", "#[test]", "fn render_one_message() {");
  ("src/bottom_pane/pending_input_preview.rs", 372, "test", "#[test]", "fn render_two_messages() {");
  ("src/bottom_pane/pending_input_preview.rs", 386, "test", "#[test]", "fn render_more_than_three_messages() {");
  ("src/bottom_pane/pending_input_preview.rs", 406, "test", "#[test]", "fn render_wrapped_message() {");
  ("src/bottom_pane/pending_input_preview.rs", 422, "test", "#[test]", "fn render_many_line_message() {");
  ("src/bottom_pane/pending_input_preview.rs", 435, "test", "#[test]", "fn long_url_like_message_does_not_expand_into_wrapped_ellipsis_rows() {");
  ("src/bottom_pane/pending_input_preview.rs", 467, "test", "#[test]", "fn render_one_pending_steer() {");
  ("src/bottom_pane/pending_input_preview.rs", 478, "test", "#[test]", "fn render_one_pending_steer_with_remapped_interrupt_binding() {");
  ("src/bottom_pane/pending_input_preview.rs", 493, "test", "#[test]", "fn render_pending_steers_above_queued_messages() {");
  ("src/bottom_pane/pending_input_preview.rs", 516, "test", "#[test]", "fn render_multiline_pending_steer_uses_single_prefix_and_truncates() {");
  ("src/bottom_pane/pending_thread_approvals.rs", 35, "cfg", "#[cfg(test)]", "pub(crate) fn threads(&self) -> &[String] {");
  ("src/bottom_pane/pending_thread_approvals.rs", 87, "cfg", "#[cfg(test)]", "mod tests {");
  ("src/bottom_pane/pending_thread_approvals.rs", 108, "test", "#[test]", "fn desired_height_empty() {");
  ("src/bottom_pane/pending_thread_approvals.rs", 114, "test", "#[test]", "fn render_single_thread_snapshot() {");
  ("src/bottom_pane/pending_thread_approvals.rs", 128, "test", "#[test]", "fn render_multiple_threads_snapshot() {");
  ("src/bottom_pane/picker_usage.rs", 223, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/bottom_pane/picker_usage.rs", 224, "path", "#[path = \"picker_usage_tests.rs\"]", "mod tests;");
  ("src/bottom_pane/picker_usage_tests.rs", 4, "tokio::test", "#[tokio::test]", "async fn selection_frequency_persists_after_handoff_and_flush() {");
  ("src/bottom_pane/picker_usage_tests.rs", 29, "tokio::test", "#[tokio::test]", "async fn changing_storage_keeps_usage_separate_and_flushes_prior_writes() {");
  ("src/bottom_pane/picker_usage_tests.rs", 56, "test", "#[test]", "fn old_selections_expire() {");
  ("src/bottom_pane/picker_usage_tests.rs", 69, "test", "#[test]", "fn selection_replaces_malformed_history() {");
  ("src/bottom_pane/picker_usage_tests.rs", 85, "test", "#[test]", "fn contended_lock_does_not_prevent_later_selections() {");
  ("src/bottom_pane/questions_tests.rs", 15, "test", "#[test]", "fn questions_flush_buffered_typing_and_record_activity() {");
  ("src/bottom_pane/questions_tests.rs", 37, "test", "#[test]", "fn collapsed_preview_keeps_the_draft_and_separates_queued_messages() {");
  ("src/bottom_pane/questions_tests.rs", 91, "test", "#[test]", "fn collapsed_question_preview_shows_the_last_option_instead_of_a_single_remainder() {");
  ("src/bottom_pane/questions_tests.rs", 122, "test", "#[test]", "fn collapsed_question_preview_ends_with_a_tinted_answer_hint() {");
  ("src/bottom_pane/questions_tests.rs", 171, "test", "#[test]", "fn question_preview_is_a_bounded_markdown_summary() {");
  ("src/bottom_pane/questions_tests.rs", 221, "test", "#[test]", "fn short_question_panes_preserve_activity_before_spacing() {");
  ("src/bottom_pane/request_user_input/mod.rs", 45, "cfg", "#[cfg(test)]", "use crate::app_command::AppCommand as Op;");
  ("src/bottom_pane/request_user_input/mod.rs", 49, "cfg", "#[cfg(test)]", "use codex_app_server_protocol::ToolRequestUserInputOption;");
  ("src/bottom_pane/request_user_input/mod.rs", 181, "cfg", "#[cfg(test)]", "pub(crate) fn new(");
  ("src/bottom_pane/request_user_input/mod.rs", 1516, "cfg", "#[cfg(test)]", "mod tests {");
  ("src/bottom_pane/request_user_input/mod.rs", 1752, "test", "#[test]", "fn queued_requests_are_fifo() {");
  ("src/bottom_pane/request_user_input/mod.rs", 1784, "test", "#[test]", "fn interrupt_discards_queued_requests_and_emits_interrupt() {");
  ("src/bottom_pane/request_user_input/mod.rs", 1809, "test", "#[test]", "fn auto_resolution_absent_has_no_timer() {");
  ("src/bottom_pane/request_user_input/mod.rs", 1829, "test", "#[test]", "fn nonblocking_question_auto_resolves_over_picker_after_typing_delay() {");
  ("src/bottom_pane/request_user_input/mod.rs", 1864, "test", "#[test]", "fn nonblocking_question_times_out_during_paste_capture() {");
  ("src/bottom_pane/request_user_input/mod.rs", 1882, "test", "#[test]", "fn auto_resolution_hides_timer_during_grace_period() {");
  ("src/bottom_pane/request_user_input/mod.rs", 1913, "test", "#[test]", "fn auto_resolution_visible_countdown_snapshot() {");
  ("src/bottom_pane/request_user_input/mod.rs", 1939, "test", "#[test]", "fn auto_resolution_visible_countdown_is_red() {");
  ("src/bottom_pane/request_user_input/mod.rs", 1979, "test", "#[test]", "fn auto_resolution_expiry_emits_empty_answer() {");
  ("src/bottom_pane/request_user_input/mod.rs", 2008, "test", "#[test]", "fn auto_resolution_key_interaction_snoozes_timer() {");
  ("src/bottom_pane/request_user_input/mod.rs", 2035, "test", "#[test]", "fn auto_resolution_paste_interaction_snoozes_timer() {");
  ("src/bottom_pane/request_user_input/mod.rs", 2062, "test", "#[test]", "fn auto_resolution_resets_for_queued_request() {");
  ("src/bottom_pane/request_user_input/mod.rs", 2100, "test", "#[test]", "fn resolved_request_dismisses_overlay_without_emitting_events() {");
  ("src/bottom_pane/request_user_input/mod.rs", 2123, "test", "#[test]", "fn resolved_current_request_advances_to_next_same_turn_prompt() {");
  ("src/bottom_pane/request_user_input/mod.rs", 2162, "test", "#[test]", "fn resolved_queued_request_removes_only_that_prompt() {");
  ("src/bottom_pane/request_user_input/mod.rs", 2207, "test", "#[test]", "fn options_can_submit_empty_when_unanswered() {");
  ("src/bottom_pane/request_user_input/mod.rs", 2228, "test", "#[test]", "fn enter_commits_default_selection_on_last_option_question() {");
  ("src/bottom_pane/request_user_input/mod.rs", 2247, "test", "#[test]", "fn enter_commits_default_selection_on_non_last_option_question() {");
  ("src/bottom_pane/request_user_input/mod.rs", 2293, "test", "#[test]", "fn number_keys_select_and_submit_options_only_after_typing_pauses() {");
  ("src/bottom_pane/request_user_input/mod.rs", 2343, "test", "#[test]", "fn numbered_question_waits_for_pending_chord_after_idle_deadline() {");
  ("src/bottom_pane/request_user_input/mod.rs", 2371, "test", "#[test]", "fn vim_keys_move_option_selection() {");
  ("src/bottom_pane/request_user_input/mod.rs", 2393, "test", "#[test]", "fn typing_in_options_does_not_open_notes() {");
  ("src/bottom_pane/request_user_input/mod.rs", 2419, "test", "#[test]", "fn h_l_move_between_questions_in_options() {");
  ("src/bottom_pane/request_user_input/mod.rs", 2443, "test", "#[test]", "fn left_right_move_between_questions_in_options() {");
  ("src/bottom_pane/request_user_input/mod.rs", 2467, "test", "#[test]", "fn horizontal_list_keys_move_between_questions_in_options() {");
  ("src/bottom_pane/request_user_input/mod.rs", 2491, "test", "#[test]", "fn options_notes_focus_hides_question_navigation_tip() {");
  ("src/bottom_pane/request_user_input/mod.rs", 2528, "test", "#[test]", "fn freeform_shows_ctrl_p_and_ctrl_n_question_navigation_tip() {");
  ("src/bottom_pane/request_user_input/mod.rs", 2558, "test", "#[test]", "fn freeform_footer_shows_configured_submit_binding() {");
  ("src/bottom_pane/request_user_input/mod.rs", 2577, "test", "#[test]", "fn freeform_footer_displays_configured_chords_without_internal_dispatch_keys() {");
  ("src/bottom_pane/request_user_input/mod.rs", 2620, "test", "#[test]", "fn request_user_input_uses_remapped_interrupt_binding_while_notes_are_visible() {");
  ("src/bottom_pane/request_user_input/mod.rs", 2654, "test", "#[test]", "fn tab_opens_notes_when_option_selected() {");
  ("src/bottom_pane/request_user_input/mod.rs", 2673, "test", "#[test]", "fn switching_to_options_resets_notes_focus_when_notes_hidden() {");
  ("src/bottom_pane/request_user_input/mod.rs", 2697, "test", "#[test]", "fn switching_from_freeform_with_text_resets_focus_and_keeps_last_option_empty() {");
  ("src/bottom_pane/request_user_input/mod.rs", 2741, "test", "#[test]", "fn esc_in_notes_mode_without_options_interrupts() {");
  ("src/bottom_pane/request_user_input/mod.rs", 2758, "test", "#[test]", "fn esc_in_options_mode_interrupts() {");
  ("src/bottom_pane/request_user_input/mod.rs", 2775, "test", "#[test]", "fn esc_in_notes_mode_clears_notes_and_hides_ui() {");
  ("src/bottom_pane/request_user_input/mod.rs", 2803, "test", "#[test]", "fn esc_in_notes_mode_with_text_clears_notes_and_hides_ui() {");
  ("src/bottom_pane/request_user_input/mod.rs", 2832, "test", "#[test]", "fn esc_drops_committed_answers() {");
  ("src/bottom_pane/request_user_input/mod.rs", 2860, "test", "#[test]", "fn backspace_in_options_clears_selection() {");
  ("src/bottom_pane/request_user_input/mod.rs", 2881, "test", "#[test]", "fn backspace_on_empty_notes_closes_notes_ui() {");
  ("src/bottom_pane/request_user_input/mod.rs", 2907, "test", "#[test]", "fn tab_in_notes_clears_notes_and_hides_ui() {");
  ("src/bottom_pane/request_user_input/mod.rs", 2936, "test", "#[test]", "fn skipped_option_questions_count_as_unanswered() {");
  ("src/bottom_pane/request_user_input/mod.rs", 2950, "test", "#[test]", "fn highlighted_option_questions_are_unanswered() {");
  ("src/bottom_pane/request_user_input/mod.rs", 2966, "test", "#[test]", "fn freeform_requires_enter_with_text_to_mark_answered() {");
  ("src/bottom_pane/request_user_input/mod.rs", 2995, "test", "#[test]", "fn freeform_enter_with_empty_text_is_unanswered() {");
  ("src/bottom_pane/request_user_input/mod.rs", 3018, "test", "#[test]", "fn freeform_shift_enter_inserts_newline_without_advancing() {");
  ("src/bottom_pane/request_user_input/mod.rs", 3047, "test", "#[test]", "fn freeform_uses_configured_composer_submit_binding() {");
  ("src/bottom_pane/request_user_input/mod.rs", 3078, "test", "#[test]", "fn freeform_submit_binding_wins_over_question_navigation() {");
  ("src/bottom_pane/request_user_input/mod.rs", 3109, "test", "#[test]", "fn freeform_questions_submit_empty_when_empty() {");
  ("src/bottom_pane/request_user_input/mod.rs", 3128, "test", "#[test]", "fn freeform_draft_is_not_submitted_without_enter() {");
  ("src/bottom_pane/request_user_input/mod.rs", 3151, "test", "#[test]", "fn freeform_commit_resets_when_draft_changes() {");
  ("src/bottom_pane/request_user_input/mod.rs", 3192, "test", "#[test]", "fn notes_are_captured_for_selected_option() {");
  ("src/bottom_pane/request_user_input/mod.rs", 3232, "test", "#[test]", "fn notes_submission_commits_selected_option() {");
  ("src/bottom_pane/request_user_input/mod.rs", 3264, "test", "#[test]", "fn tab_and_enter_open_notes_for_other_option() {");
  ("src/bottom_pane/request_user_input/mod.rs", 3293, "test", "#[test]", "fn is_other_adds_none_of_the_above_and_submits_it() {");
  ("src/bottom_pane/request_user_input/mod.rs", 3344, "test", "#[test]", "fn large_paste_is_preserved_when_switching_questions() {");
  ("src/bottom_pane/request_user_input/mod.rs", 3372, "test", "#[test]", "fn pending_paste_placeholder_survives_submission_and_back_navigation() {");
  ("src/bottom_pane/request_user_input/mod.rs", 3403, "test", "#[test]", "fn request_user_input_options_snapshot() {");
  ("src/bottom_pane/request_user_input/mod.rs", 3423, "test", "#[test]", "fn request_user_input_options_notes_visible_snapshot() {");
  ("src/bottom_pane/request_user_input/mod.rs", 3446, "test", "#[test]", "fn request_user_input_tight_height_snapshot() {");
  ("src/bottom_pane/request_user_input/mod.rs", 3463, "test", "#[test]", "fn layout_allocates_all_wrapped_options_when_space_allows() {");
  ("src/bottom_pane/request_user_input/mod.rs", 3491, "test", "#[test]", "fn desired_height_keeps_spacers_and_preferred_options_visible() {");
  ("src/bottom_pane/request_user_input/mod.rs", 3520, "test", "#[test]", "fn footer_wraps_tips_without_splitting_individual_tips() {");
  ("src/bottom_pane/request_user_input/mod.rs", 3557, "test", "#[test]", "fn request_user_input_wrapped_options_snapshot() {");
  ("src/bottom_pane/request_user_input/mod.rs", 3590, "test", "#[test]", "fn request_user_input_long_option_text_snapshot() {");
  ("src/bottom_pane/request_user_input/mod.rs", 3610, "test", "#[test]", "fn selected_long_wrapped_option_stays_visible() {");
  ("src/bottom_pane/request_user_input/mod.rs", 3633, "test", "#[test]", "fn request_user_input_footer_wrap_snapshot() {");
  ("src/bottom_pane/request_user_input/mod.rs", 3661, "test", "#[test]", "fn request_user_input_scroll_options_snapshot() {");
  ("src/bottom_pane/request_user_input/mod.rs", 3713, "test", "#[test]", "fn request_user_input_hidden_options_footer_snapshot() {");
  ("src/bottom_pane/request_user_input/mod.rs", 3765, "test", "#[test]", "fn wrapped_question_preserves_the_complete_url_destination() {");
  ("src/bottom_pane/request_user_input/mod.rs", 3806, "test", "#[test]", "fn request_user_input_freeform_snapshot() {");
  ("src/bottom_pane/request_user_input/mod.rs", 3823, "test", "#[test]", "fn request_user_input_freeform_chord_only_submit_snapshot() {");
  ("src/bottom_pane/request_user_input/mod.rs", 3861, "test", "#[test]", "fn request_user_input_freeform_remapped_submit_snapshot() {");
  ("src/bottom_pane/request_user_input/mod.rs", 3881, "test", "#[test]", "fn request_user_input_freeform_remapped_interrupt_snapshot() {");
  ("src/bottom_pane/request_user_input/mod.rs", 3901, "test", "#[test]", "fn request_user_input_multi_question_first_snapshot() {");
  ("src/bottom_pane/request_user_input/mod.rs", 3924, "test", "#[test]", "fn request_user_input_multi_question_last_snapshot() {");
  ("src/bottom_pane/request_user_input/mod.rs", 3948, "test", "#[test]", "fn request_user_input_unanswered_confirmation_snapshot() {");
  ("src/bottom_pane/request_user_input/mod.rs", 3974, "test", "#[test]", "fn options_scroll_while_editing_notes() {");
  ("src/bottom_pane/request_user_input/render.rs", 590, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/bottom_pane/request_user_input/render.rs", 591, "path", "#[path = \"render_tests.rs\"]", "mod tests;");
  ("src/bottom_pane/request_user_input/render_tests.rs", 11, "test", "#[test]", "fn halfwidth_sound_marks_are_truncated_at_a_grapheme_boundary() {");
  ("src/bottom_pane/request_user_input/render_tests.rs", 21, "test", "#[test]", "fn halfwidth_sound_marks_are_truncated_and_rendered_at_a_grapheme_boundary() {");
  ("src/bottom_pane/request_user_input/tests/long_question_tests.rs", 1, "cfg", "#![cfg(test)]", "use super::*;");
  ]

(* ---- attribute effect semantics for this chunk ---- *)

let count_head head =
  List.length
    (List.filter (fun (_, _, h, _, _) -> h = head) embodied_entries)

(* Test harness: #[test] versus #[tokio::test], the tokio
   runtime arguments (one start_paused timer, no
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

(* cfg gates: two inner #![cfg(test)] file gates and 74
   outer cfg(test) module / helper gates, plus the single
   unix platform gate. *)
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
   the warning-notice and chat_composer test tables in the
   main, then the bottom_pane view test modules through
   the request_user_input render tests. *)
let path_redirects =
  List.filter_map
    (fun (_, _, head, attr, _) ->
      if head <> "path" then None
      else
        match A.classify attr with
        | A.Path_redirect target -> Some target
        | _ -> None)
    embodied_entries

let attribute_warning_notice_long_question_pin =
  List.length embodied_entries = 700
  && count_head "test" = 594
  && count_head "tokio::test" = 3
  && count_head "cfg" = 77 && count_head "path" = 26
  && List.for_all
       (fun (_, _, _, attr, _) ->
         match A.classify attr with
         | A.Other_attribute _ -> false
         | _ -> true)
       embodied_entries
  && List.length harness_kinds = 597
  && List.length
       (List.filter (fun k -> k = "test") harness_kinds)
     = 594
  && List.length
       (List.filter (fun k -> k = "tokio::test") harness_kinds)
     = 3
  && tokio_runtime_args = [ "start_paused = true" ]
  && List.length harness_fn_names = 597
  && List.hd harness_fn_names = "warning_notice_styles"
  && List.nth harness_fn_names 596
     = "halfwidth_sound_marks_are_truncated_and_rendered_at_a_grapheme_boundary"
  && List.length cfg_gate_exprs = 77
  && count_cfg_expr "test" = 76
  && count_cfg_expr "unix" = 1
  && inner_cfg_count = 2
  && path_redirects = [ "warning_notice_tests.rs";
       "chat_composer/agents_navigation_tests.rs";
       "chat_composer_effort_tests.rs";
       "chat_composer_enter_tests.rs";
       "chat_composer/embedded_input_tests.rs";
       "chat_composer/paste_tests.rs";
       "chat_composer/snapshot_tests.rs";
       "chat_composer/mentions_layout_tests.rs";
       "chat_composer/image_completion_tests.rs";
       "chat_composer/skill_completion_tests.rs";
       "chat_composer_history/search_batch_tests.rs";
       "custom_prompt_view_tests.rs";
       "effort_ignition_tests.rs";
       "effort_status_line_tests.rs";
       "experimental_features_view_tests.rs";
       "feedback_note_view_tests.rs";
       "hooks_browser_render_tests.rs";
       "selection_picker_tests.rs";
       "mcp_server_elicitation_consent_tests.rs";
       "memories_settings_view_tests.rs"; "render_tests.rs";
       "questions_tests.rs"; "actionable_banner_tests.rs";
       "picker_hint_tests.rs"; "picker_usage_tests.rs";
       "render_tests.rs" ]
  (* Production deviation fixed this round:
     custom_prompt_view.rs submit trims the prompt text
     with Rust str::trim (Unicode White_Space) and does
     not submit when empty after trimming;
     custom_prompt_submit trimmed only space / tab /
     newline / carriage return, so an NBSP-only prompt
     was submitted and NBSP / ideographic-space padding
     survived. *)
  && Codex_terminal_input_launch_directive_prompt_surface
     .custom_prompt_submit
       (Codex_terminal_input_launch_directive_prompt_surface
        .custom_prompt_new ~title:"t" ~placeholder:"p"
          ~initial_text:"\194\160" ~context_label:None)
     = None
  && Codex_terminal_input_launch_directive_prompt_surface
     .custom_prompt_submit
       (Codex_terminal_input_launch_directive_prompt_surface
        .custom_prompt_new ~title:"t" ~placeholder:"p"
          ~initial_text:"\227\128\128note\227\128\128"
          ~context_label:None)
     = Some ("note", Some "Accepted")
  && Codex_terminal_input_launch_directive_prompt_surface
     .custom_prompt_submit
       (Codex_terminal_input_launch_directive_prompt_surface
        .custom_prompt_new ~title:"t" ~placeholder:"p"
          ~initial_text:"  note  " ~context_label:None)
     = Some ("note", Some "Accepted")
