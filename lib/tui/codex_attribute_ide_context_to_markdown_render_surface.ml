(* Attribute semantics surface: fifteenth embodied chunk
   of the attribute-occurrence census (completeness
   deepening round fifty-three).  Upstream codex-rs/tui at
   52baeae.  This chunk continues the test-harness /
   test-gate layer with the next 700 occurrences in path
   order after round fifty-two's
   ide_context/ipc.rs:1081 #[test]
   (ide_context/ipc.rs:1105 #[test] ..
   markdown_render_tests.rs:1397 #[test]; test 523,
   cfg 92, tokio::test 48, path 36, cfg_attr 1),
   exhausting the daybreak_to_markdown_render residual
   module (591 -> 0) and taking the first 109 entries of
   the markdown_render_to_table_detect module
   (1,148 -> 1,039).  Each entry carries source, line,
   head, full attribute text (whitespace-collapsed) and
   target line, moved verbatim out of the
   codex_attribute_residual_* registry.  The effect
   classifier in
   codex_attribute_activation_to_app_event_surface gives
   every embodied attribute its semantic effect
   (Test_harness with tokio runtime arguments, Cfg_gate,
   Path_redirect, Cfg_attr_gate).
   ococ overlap: registry only, no replacement. *)

module A = Codex_attribute_activation_to_app_event_surface

type entry = string * int * string * string * string

let embodied_entries : entry list =
  [
  ("src/ide_context/ipc.rs", 1105, "test", "#[test]", "fn fetch_ide_context_does_not_fall_back_after_primary_protocol_error() {");
  ("src/ide_context/ipc.rs", 1131, "test", "#[test]", "fn unix_deadline_stream_uses_remaining_deadline_for_blocking_reads() {");
  ("src/ide_context/ipc.rs", 1149, "test", "#[test]", "fn validate_unix_socket_path_rejects_unsafe_parent_directory() {");
  ("src/ide_context/ipc.rs", 1167, "test", "#[test]", "fn fetch_ide_context_uses_unregistered_request_route() {");
  ("src/ide_context/prompt.rs", 117, "cfg", "#[cfg(test)]", "mod tests {");
  ("src/ide_context/prompt.rs", 138, "test", "#[test]", "fn async_question_reply_stays_recognizable_with_ide_context() {");
  ("src/ide_context/prompt.rs", 185, "test", "#[test]", "fn render_prompt_context_matches_app_format() {");
  ("src/ide_context/prompt.rs", 218, "test", "#[test]", "fn render_prompt_context_omits_empty_context() {");
  ("src/ide_context/prompt.rs", 228, "test", "#[test]", "fn apply_ide_context_uses_desktop_prompt_request_delimiter() {");
  ("src/ide_context/prompt.rs", 292, "test", "#[test]", "fn render_prompt_context_includes_selection_ranges_without_content() {");
  ("src/ide_context/prompt.rs", 333, "test", "#[test]", "fn render_prompt_context_truncates_large_selection() {");
  ("src/ide_context/prompt.rs", 361, "test", "#[test]", "fn render_prompt_context_omits_excess_open_tabs() {");
  ("src/ide_context/windows_pipe.rs", 335, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/ide_context/windows_pipe.rs", 336, "path", "#[path = \"windows_pipe_tests.rs\"]", "mod tests;");
  ("src/ide_context/windows_pipe_tests.rs", 18, "test", "#[test]", "fn pipe_server_cannot_impersonate_client() {");
  ("src/ide_context.rs", 53, "cfg", "#[cfg(test)]", "mod tests {");
  ("src/ide_context.rs", 59, "test", "#[test]", "fn deserializes_existing_ide_context_shape() {");
  ("src/image_decode.rs", 5, "cfg", "#[cfg(test)]", "pub(crate) use jpeg::decode_scaled as scaled_jpeg;");
  ("src/image_decode.rs", 85, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/image_decode.rs", 86, "path", "#[path = \"image_decode_tests.rs\"]", "mod tests;");
  ("src/image_decode_tests.rs", 1, "cfg", "#![cfg(test)]", "use super::decode_oriented;");
  ("src/image_decode_tests.rs", 52, "test", "#[test]", "fn decodes_images_in_display_orientation() {");
  ("src/image_decode_tests.rs", 65, "test", "#[test]", "fn rejects_images_larger_than_the_pixel_budget() {");
  ("src/inline_visualization.rs", 39, "cfg", "#[cfg(test)]", "thread_local! {");
  ("src/inline_visualization.rs", 54, "cfg", "#[cfg(test)]", "pub(crate) fn new(codex_home: &Path, thread_id: ThreadId) -> Option<Self> {");
  ("src/inline_visualization.rs", 72, "cfg", "#[cfg(test)]", "ROOT_RESOLUTIONS.set(ROOT_RESOLUTIONS.get() + 1);");
  ("src/inline_visualization.rs", 247, "cfg", "#[cfg(test)]", "CODE_BLOCK_SCANS.set(CODE_BLOCK_SCANS.get() + 1);");
  ("src/inline_visualization.rs", 384, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/inline_visualization.rs", 385, "path", "#[path = \"inline_visualization_tests.rs\"]", "mod tests;");
  ("src/inline_visualization_tests.rs", 25, "test", "#[test]", "fn unterminated_visualization_preview_uses_the_stream_context() {");
  ("src/inline_visualization_tests.rs", 43, "test", "#[test]", "fn granted_visualization_root_overrides_thread_id_derived_root() {");
  ("src/inline_visualization_tests.rs", 65, "cfg", "#[cfg(any(target_os = \"linux\", target_os = \"macos\"))]", "async fn viewer_cache_must_be_protected() -> anyhow::Result<()> {");
  ("src/inline_visualization_tests.rs", 66, "tokio::test", "#[tokio::test]", "async fn viewer_cache_must_be_protected() -> anyhow::Result<()> {");
  ("src/inline_visualization_tests.rs", 123, "test", "#[test]", "fn rewrites_complete_directive_to_trusted_static_file_placeholder() {");
  ("src/inline_visualization_tests.rs", 162, "test", "#[test]", "fn hides_incomplete_streaming_directive() {");
  ("src/inline_visualization_tests.rs", 173, "test", "#[test]", "fn hides_incomplete_streaming_content_reference() {");
  ("src/inline_visualization_tests.rs", 186, "test", "#[test]", "fn unavailable_or_invalid_content_reference_has_explicit_fallback() {");
  ("src/inline_visualization_tests.rs", 208, "test", "#[test]", "fn unavailable_artifact_has_explicit_fallback() {");
  ("src/inline_visualization_tests.rs", 221, "test", "#[test]", "fn rejects_parent_path_and_non_html_file() {");
  ("src/inline_visualization_tests.rs", 237, "test", "#[test]", "fn rejects_oversized_fragment() {");
  ("src/inline_visualization_tests.rs", 255, "test", "#[test]", "fn viewer_materializes_sandboxed_static_document() {");
  ("src/inline_visualization_tests.rs", 289, "test", "#[test]", "fn viewer_embeds_interactive_controls() {");
  ("src/inline_visualization_tests.rs", 343, "test", "#[test]", "fn viewer_reuses_path_and_refreshes_static_document() {");
  ("src/inline_visualization_tests.rs", 358, "cfg", "#[cfg(unix)]", "{");
  ("src/inline_visualization_tests.rs", 368, "cfg", "#[cfg(windows)]", "{");
  ("src/inline_visualization_tests.rs", 388, "test", "#[test]", "fn finalized_agent_cell_replays_visualization_link() {");
  ("src/inline_visualization_tests.rs", 478, "test", "#[test]", "fn transcript_overlay_remeasures_visualization_when_artifact_becomes_available() {");
  ("src/inline_visualization_tests.rs", 535, "test", "#[test]", "fn question_titles_have_independent_code_fences() {");
  ("src/inline_visualization_tests.rs", 558, "test", "#[test]", "fn agent_code_blocks_preserve_visualization_directive_literals() {");
  ("src/inline_visualization_tests.rs", 578, "test", "#[test]", "fn streaming_hides_partial_directive_and_renders_completed_link() {");
  ("src/inline_visualization_tests.rs", 611, "test", "#[test]", "fn visualization_link_uses_the_artifact_name() {");
  ("src/inline_visualization_tests.rs", 641, "test", "#[test]", "fn user_markdown_keeps_directive_literal() {");
  ("src/insert_history.rs", 519, "cfg", "#[cfg(test)]", "mod tests {");
  ("src/insert_history.rs", 540, "test", "#[test]", "fn measured_history_preserves_word_boundaries() {");
  ("src/insert_history.rs", 561, "test", "#[test]", "fn measured_prompt_rewrap_keeps_the_gutter_and_right_margin() {");
  ("src/insert_history.rs", 607, "test", "#[test]", "fn mirrored_wide_symbol_reserves_the_painted_history_rows() {");
  ("src/insert_history.rs", 633, "test", "#[test]", "fn native_history_keeps_words_intact_at_the_terminal_width() {");
  ("src/insert_history.rs", 660, "test", "#[test]", "fn capped_history_measures_ambiguous_cells_before_splitting() {");
  ("src/insert_history.rs", 681, "test", "#[test]", "fn capped_history_preserves_style_and_links_across_wide_rows() {");
  ("src/insert_history.rs", 712, "test", "#[test]", "fn native_history_respects_width_cap_on_a_wider_terminal() {");
  ("src/insert_history.rs", 753, "test", "#[test]", "fn capped_history_keeps_a_fitting_hyphenated_url_intact() {");
  ("src/insert_history.rs", 771, "test", "#[test]", "fn capped_history_writes_full_targets_on_every_styled_url_fragment() {");
  ("src/insert_history.rs", 821, "test", "#[test]", "fn long_history_batches_newlines_and_restores_the_cursor() {");
  ("src/insert_history.rs", 851, "test", "#[test]", "fn writes_bold_then_regular_spans() {");
  ("src/insert_history.rs", 879, "test", "#[test]", "fn writes_semantic_web_link_without_emitting_untrusted_controls() {");
  ("src/insert_history.rs", 914, "test", "#[test]", "fn markdown_link_label_survives_history_wrapping() {");
  ("src/insert_history.rs", 964, "test", "#[test]", "fn vt100_blockquote_line_emits_green_fg() {");
  ("src/insert_history.rs", 999, "test", "#[test]", "fn vt100_blockquote_wrap_preserves_color_on_all_wrapped_lines() {");
  ("src/insert_history.rs", 1065, "test", "#[test]", "fn vt100_colored_prefix_then_plain_text_resets_color() {");
  ("src/insert_history.rs", 1123, "test", "#[test]", "fn vt100_deep_nested_mixed_list_third_level_marker_is_colored() {");
  ("src/insert_history.rs", 1180, "test", "#[test]", "fn vt100_prefixed_url_keeps_prefix_and_url_on_same_row() {");
  ("src/insert_history.rs", 1206, "test", "#[test]", "fn vt100_prefixed_url_like_without_scheme_keeps_prefix_and_token_on_same_row() {");
  ("src/insert_history.rs", 1234, "test", "#[test]", "fn vt100_spoken_prompt_keeps_its_marker_color_without_a_terminal_palette() {");
  ("src/insert_history.rs", 1281, "test", "#[test]", "fn vt100_preserves_bold_at_the_start_of_a_typed_prompt() {");
  ("src/insert_history.rs", 1314, "test", "#[test]", "fn vt100_prompt_keeps_text_element_accent_with_known_or_missing_palette() {");
  ("src/insert_history.rs", 1358, "test", "#[test]", "fn vt100_async_reply_keeps_inline_code_color_with_known_or_missing_palette() {");
  ("src/insert_history.rs", 1401, "test", "#[test]", "fn rtl_transcript_stream_matches_finalized_scrollback() {");
  ("src/insert_history.rs", 1469, "test", "#[test]", "fn vt100_user_message_url_wrap_preserves_gutter_and_background() {");
  ("src/insert_history.rs", 1560, "test", "#[test]", "fn vt100_prefixed_mixed_url_line_wraps_suffix_words_together() {");
  ("src/insert_history.rs", 1590, "test", "#[test]", "fn vt100_prefixed_mixed_url_line_preserves_prefix_on_wrapped_rows() {");
  ("src/insert_history.rs", 1623, "test", "#[test]", "fn vt100_prefixed_non_url_line_preserves_prefix_on_wrapped_rows() {");
  ("src/insert_history.rs", 1655, "test", "#[test]", "fn vt100_terminal_wrap_policy_does_not_pre_wrap_long_paragraph() {");
  ("src/insert_history.rs", 1681, "test", "#[test]", "fn vt100_zellij_raw_insert_keeps_soft_wrapped_tail_above_viewport() {");
  ("src/insert_history.rs", 1721, "test", "#[test]", "fn vt100_zellij_raw_replay_keeps_overflowing_soft_wrapped_tail_above_viewport() {");
  ("src/insert_history.rs", 1760, "test", "#[test]", "fn vt100_unwrapped_url_like_clears_continuation_rows() {");
  ("src/insert_history.rs", 1800, "test", "#[test]", "fn vt100_long_unwrapped_url_preserves_adjacent_history() {");
  ("src/iterm_session_status_tests.rs", 20, "test", "#[test]", "fn encodes_iterm_session_status_fields() {");
  ("src/iterm_session_status_tests.rs", 52, "test", "#[test]", "fn encodes_generic_program_status() {");
  ("src/iterm_session_status_tests.rs", 67, "test", "#[test]", "fn detail_is_safe_bounded_osc_text() {");
  ("src/iterm_session_status_tests.rs", 79, "test", "#[test]", "fn clear_empties_every_owned_field() {");
  ("src/iterm_session_status_tests.rs", 103, "test", "#[test]", "fn cache_changes_only_after_a_successful_write() {");
  ("src/iterm_session_status_tests.rs", 151, "test", "#[test]", "fn selects_protocols_for_terminal_environment() {");
  ("src/iterm_session_status_tests.rs", 230, "test", "#[test]", "fn selects_protocols_for_vte_backends() {");
  ("src/key_hint.rs", 124, "cfg", "#[cfg(test)]", "KeyCode::Backspace => \"backspace\".to_string(),");
  ("src/key_hint.rs", 126, "cfg", "#[cfg(test)]", "KeyCode::Delete => \"del\".to_string(),");
  ("src/key_hint.rs", 385, "cfg", "#[cfg(test)]", "mod label_tests;");
  ("src/key_hint.rs", 386, "path", "#[path = \"key_hint_label_tests.rs\"]", "mod label_tests;");
  ("src/key_hint.rs", 389, "cfg", "#[cfg(test)]", "mod tests {");
  ("src/key_hint.rs", 393, "test", "#[test]", "fn is_press_accepts_press_and_repeat_but_rejects_release() {");
  ("src/key_hint.rs", 413, "test", "#[test]", "fn keybinding_list_ext_matches_any_binding() {");
  ("src/key_hint.rs", 422, "test", "#[test]", "fn super_char_event_is_not_plain_text() {");
  ("src/key_hint.rs", 430, "test", "#[test]", "fn shifted_letter_binding_matches_uppercase_char_events() {");
  ("src/key_hint.rs", 439, "test", "#[test]", "fn shift_letter_binding_preserves_other_modifiers_with_uppercase_compat() {");
  ("src/key_hint.rs", 449, "test", "#[test]", "fn shift_letter_binding_does_not_match_plain_lowercase_or_other_uppercase() {");
  ("src/key_hint.rs", 457, "test", "#[test]", "fn ctrl_letter_binding_matches_c0_control_char_events() {");
  ("src/key_hint.rs", 465, "test", "#[test]", "fn ctrl_bindings_match_all_supported_c0_control_char_events() {");
  ("src/key_hint.rs", 516, "test", "#[test]", "fn ctrl_binding_does_not_match_ambiguous_c0_escape_or_delete() {");
  ("src/key_hint.rs", 528, "test", "#[test]", "fn history_search_ctrl_bindings_match_c0_control_char_events() {");
  ("src/key_hint.rs", 540, "test", "#[test]", "fn ctrl_alt_sets_both_modifiers() {");
  ("src/key_hint.rs", 551, "test", "#[test]", "fn has_ctrl_or_alt_checks_supported_modifier_combinations() {");
  ("src/key_hint_label_tests.rs", 10, "test", "#[test]", "fn modifier_combinations_stay_compact_inside_chords() {");
  ("src/key_hint_label_tests.rs", 32, "test", "#[test]", "fn hint_cells_remain_readable_across_terminal_palettes() {");
  ("src/keymap/chords.rs", 1112, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/keymap/chords.rs", 1113, "path", "#[path = \"chords_tests.rs\"]", "mod tests;");
  ("src/keymap/chords_tests.rs", 35, "test", "#[test]", "fn conversation_only_reserves_standalone_keys_copy_and_quit_shortcuts() {");
  ("src/keymap/chords_tests.rs", 73, "test", "#[test]", "fn conversation_only_prefixes_cannot_silently_replace_existing_shortcuts() {");
  ("src/keymap/chords_tests.rs", 93, "test", "#[test]", "fn rejects_fixed_resume_picker_keys_inside_list_chords() {");
  ("src/keymap/chords_tests.rs", 111, "test", "#[test]", "fn rejects_ctrl_c_inside_approval_chords() {");
  ("src/keymap/chords_tests.rs", 122, "test", "#[test]", "fn resolves_chords_for_actions_in_different_contexts() {");
  ("src/keymap/chords_tests.rs", 152, "test", "#[test]", "fn default_vim_jump_top_uses_contextual_gg_chords() {");
  ("src/keymap/chords_tests.rs", 193, "test", "#[test]", "fn default_vim_jump_chords_yield_to_configured_singles_and_chords() {");
  ("src/keymap/chords_tests.rs", 211, "test", "#[test]", "fn vim_jump_top_supports_single_and_custom_chord_remaps() {");
  ("src/keymap/chords_tests.rs", 228, "test", "#[test]", "fn composer_chord_inherits_global_fallback() {");
  ("src/keymap/chords_tests.rs", 242, "test", "#[test]", "fn allows_shared_prefixes_with_distinct_completions() {");
  ("src/keymap/chords_tests.rs", 288, "test", "#[test]", "fn allows_super_modified_character_prefixes_and_leaders() {");
  ("src/keymap/chords_tests.rs", 299, "test", "#[test]", "fn allows_plain_prefixes_in_vim_and_repeated_chords_in_all_contexts() {");
  ("src/keymap/chords_tests.rs", 310, "test", "#[test]", "fn rejects_plain_printable_prefixes_outside_vim() {");
  ("src/keymap/chords_tests.rs", 321, "test", "#[test]", "fn rejects_prefixes_that_shadow_overlapping_single_bindings() {");
  ("src/keymap/chords_tests.rs", 332, "test", "#[test]", "fn permits_the_same_chord_in_non_overlapping_contexts() {");
  ("src/keymap/chords_tests.rs", 342, "test", "#[test]", "fn rejects_duplicate_chords_in_overlapping_contexts() {");
  ("src/keymap/chords_tests.rs", 355, "test", "#[test]", "fn rejects_duplicate_chat_and_list_chords_used_by_request_user_input() {");
  ("src/keymap/chords_tests.rs", 368, "test", "#[test]", "fn normalizes_ctrl_slash_terminal_aliases() {");
  ("src/keymap/chords_tests.rs", 379, "test", "#[test]", "fn rejects_alias_equivalent_duplicate_chords() {");
  ("src/keymap/chords_tests.rs", 392, "test", "#[test]", "fn rejects_plain_escape_inside_a_chord() {");
  ("src/keymap/chords_tests.rs", 402, "test", "#[test]", "fn rejects_reserved_interrupt_keys_inside_a_main_chord() {");
  ("src/keymap/chords_tests.rs", 412, "cfg", "#[cfg(unix)]", "fn rejects_unix_suspend_key_in_any_chord_stroke() {");
  ("src/keymap/chords_tests.rs", 413, "test", "#[test]", "fn rejects_unix_suspend_key_in_any_chord_stroke() {");
  ("src/keymap/chords_tests.rs", 426, "cfg", "#[cfg(windows)]", "fn rejects_windows_altgr_prefixes_outside_vim() {");
  ("src/keymap/chords_tests.rs", 427, "test", "#[test]", "fn rejects_windows_altgr_prefixes_outside_vim() {");
  ("src/keymap/chords_tests.rs", 438, "test", "#[test]", "fn dispatch_tokens_are_unique_and_cover_the_action_inventory() {");
  ("src/keymap/chords_tests.rs", 454, "test", "#[test]", "fn physical_dispatch_tokens_do_not_clear_pending_chords() {");
  ("src/keymap/chords_tests.rs", 488, "test", "#[test]", "fn matching_chords_dispatches_the_active_context_action() {");
  ("src/keymap/chords_tests.rs", 534, "tokio::test", "#[tokio::test(start_paused = true)]", "async fn matcher_cancels_on_escape_context_change_and_timeout() {");
  ("src/keymap/chords_tests.rs", 574, "test", "#[test]", "fn context_transition_discards_prefix_before_routing_the_next_stroke() {");
  ("src/keymap/chords_tests.rs", 606, "test", "#[test]", "fn activity_context_preserves_list_chords_and_its_remapped_focus_toggle() {");
  ("src/keymap/chords_tests.rs", 674, "test", "#[test]", "fn warning_context_keeps_local_chords_ahead_of_copy_and_hides_unreachable_hints() {");
  ("src/keymap/chords_tests.rs", 698, "test", "#[test]", "fn cloud_picker_preserves_composer_undo_and_stays_hidden_in_edit_only_popups() {");
  ("src/keymap/chords_tests.rs", 712, "test", "#[test]", "fn composer_undo_defaults_yield_without_shadowing_vim_redo() {");
  ("src/keymap/conflict_tests.rs", 9, "test", "#[test]", "fn chat_scroll_reserves_ctrl_space_for_transcript_selection() {");
  ("src/keymap/conflict_tests.rs", 25, "test", "#[test]", "fn chat_scroll_bindings_respect_editor_shortcuts() {");
  ("src/keymap/conflict_tests.rs", 50, "test", "#[test]", "fn chat_scroll_bindings_respect_vim_search_shortcuts() {");
  ("src/keymap/conflict_tests.rs", 65, "test", "#[test]", "fn chat_scroll_shortcuts_are_independent_of_pager_shortcuts() {");
  ("src/keymap/conflict_tests.rs", 77, "test", "#[test]", "fn conflicting_contexts_report_the_first_conflict_in_validation_order() {");
  ("src/keymap/conflict_tests.rs", 109, "test", "#[test]", "fn new_agents_defaults_preserve_existing_custom_bindings() {");
  ("src/keymap/conflict_tests.rs", 158, "test", "#[test]", "fn activity_default_preserves_configured_keys_and_prefixes() {");
  ("src/keymap/conflict_tests.rs", 181, "test", "#[test]", "fn explicit_activity_remapping_and_unbinding_replace_all_defaults() {");
  ("src/keymap/conflict_tests.rs", 213, "test", "#[test]", "fn warnings_defaults_preserve_custom_keys_and_chord_prefixes() {");
  ("src/keymap/conflict_tests.rs", 225, "test", "#[test]", "fn agents_search_keeps_unshadowed_fallbacks() {");
  ("src/keymap/consent_tests.rs", 3, "cfg", "#![cfg(test)]", "use super::RuntimeKeymap;");
  ("src/keymap/consent_tests.rs", 7, "test", "#[test]", "fn consent_actions_reject_ambiguous_unicode_strokes() {");
  ("src/keymap/consent_tests.rs", 60, "test", "#[test]", "fn unicode_control_bindings_remain_available_outside_consent() {");
  ("src/keymap/global_find_tests.rs", 7, "test", "#[test]", "fn global_find_resolves_remaps_unbinding_and_dispatch_in_main_and_activity_contexts() {");
  ("src/keymap/global_find_tests.rs", 57, "test", "#[test]", "fn new_find_defaults_yield_to_existing_keys_and_prefixes_but_explicit_conflicts_fail() {");
  ("src/keymap/navigation.rs", 36, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/keymap/navigation.rs", 37, "path", "#[path = \"navigation_tests.rs\"]", "mod tests;");
  ("src/keymap/navigation_tests.rs", 1, "cfg", "#![cfg(test)]", "use super::*;");
  ("src/keymap/navigation_tests.rs", 6, "test", "#[test]", "fn only_unreserved_right_motions_open_tasks() {");
  ("src/keymap/select_transcript_tests.rs", 31, "test", "#[test]", "fn select_transcript_uses_the_shared_leader_in_main_activity_and_overlay_contexts() {");
  ("src/keymap/select_transcript_tests.rs", 47, "test", "#[test]", "fn select_transcript_can_be_remapped_or_unbound() {");
  ("src/keymap/select_transcript_tests.rs", 70, "test", "#[test]", "fn default_select_suffix_yields_but_explicit_conflicts_fail() {");
  ("src/keymap/unicode_tests.rs", 3, "cfg", "#![cfg(test)]", "use super::KeyChordMatch;");
  ("src/keymap/unicode_tests.rs", 20, "test", "#[test]", "fn built_in_aliases_preserve_primary_hints_and_startup_validity() {");
  ("src/keymap/unicode_tests.rs", 53, "test", "#[test]", "fn shifted_unicode_config_matches_terminal_events_and_capture() {");
  ("src/keymap/unicode_tests.rs", 105, "test", "#[test]", "fn unicode_matching_aliases_deduplicate_and_conflict_consistently() {");
  ("src/keymap/unicode_tests.rs", 115, "test", "#[test]", "fn reserved_shift_tab_rejects_configured_chords_and_leader() {");
  ("src/keymap/unicode_tests.rs", 132, "test", "#[test]", "fn built_in_sidebar_shift_tab_completes_for_both_terminal_encodings() {");
  ("src/keymap/unicode_tests.rs", 155, "test", "#[test]", "fn unicode_aliases_conflict_across_vim_search_contexts() {");
  ("src/keymap/unicode_tests.rs", 175, "test", "#[test]", "fn unicode_aliases_conflict_in_chord_prefixes_and_completions() {");
  ("src/keymap/unicode_tests.rs", 188, "test", "#[test]", "fn unicode_case_folding_preserves_scalar_and_consent_boundaries() {");
  ("src/keymap/voice_tests.rs", 8, "test", "#[test]", "fn voice_mute_resolves_custom_bindings_unbinding_and_visible_hints() {");
  ("src/keymap/voice_tests.rs", 27, "test", "#[test]", "fn voice_mute_default_yields_to_existing_shortcuts_and_chord_prefixes() {");
  ("src/keymap/voice_tests.rs", 56, "test", "#[test]", "fn voice_mute_chord_dispatches_only_in_its_active_context() {");
  ("src/keymap/voice_tests.rs", 84, "test", "#[test]", "fn voice_toggle_resolves_custom_bindings_unbinding_and_visible_hints() {");
  ("src/keymap/voice_tests.rs", 103, "test", "#[test]", "fn voice_toggle_default_yields_to_existing_shortcuts_and_chord_prefixes() {");
  ("src/keymap/voice_tests.rs", 122, "cfg", "#[cfg(unix)]", "(\"ctrl-z\", \"ctrl-z is reserved for suspend\"),");
  ("src/keymap/voice_tests.rs", 135, "test", "#[test]", "fn global_voice_toggle_yields_to_overlay_bindings() {");
  ("src/keymap/voice_tests.rs", 175, "test", "#[test]", "fn voice_toggle_chord_dispatches_in_overview_without_an_active_voice_session() {");
  ("src/keymap/voice_tests.rs", 214, "test", "#[test]", "fn voice_toggle_reserves_text_input() {");
  ("src/keymap.rs", 42, "cfg", "#[cfg(test)]", "mod consent_tests;");
  ("src/keymap.rs", 43, "path", "#[path = \"keymap/consent_tests.rs\"]", "mod consent_tests;");
  ("src/keymap.rs", 46, "cfg", "#[cfg(test)]", "mod unicode_tests;");
  ("src/keymap.rs", 47, "path", "#[path = \"keymap/unicode_tests.rs\"]", "mod unicode_tests;");
  ("src/keymap.rs", 50, "cfg", "#[cfg(test)]", "mod conflict_tests;");
  ("src/keymap.rs", 51, "path", "#[path = \"keymap/conflict_tests.rs\"]", "mod conflict_tests;");
  ("src/keymap.rs", 54, "cfg", "#[cfg(test)]", "mod voice_tests;");
  ("src/keymap.rs", 55, "path", "#[path = \"keymap/voice_tests.rs\"]", "mod voice_tests;");
  ("src/keymap.rs", 58, "cfg", "#[cfg(test)]", "mod global_find_tests;");
  ("src/keymap.rs", 59, "path", "#[path = \"keymap/global_find_tests.rs\"]", "mod global_find_tests;");
  ("src/keymap.rs", 62, "cfg", "#[cfg(test)]", "mod select_transcript_tests;");
  ("src/keymap.rs", 63, "path", "#[path = \"keymap/select_transcript_tests.rs\"]", "mod select_transcript_tests;");
  ("src/keymap.rs", 73, "cfg", "#[cfg(test)]", "pub(crate) use chords::CHORD_REVEAL_DELAY;");
  ("src/keymap.rs", 75, "cfg", "#[cfg(test)]", "pub(crate) use chords::KEY_CHORD_TIMEOUT;");
  ("src/keymap.rs", 110, "cfg", "#[cfg(test)]", "impl std::ops::DerefMut for RuntimeKeymap {");
  ("src/keymap.rs", 119, "cfg_attr", "#[cfg_attr(test, derive(Clone))]", "pub(crate) struct RuntimeKeymapData {");
  ("src/keymap.rs", 3514, "cfg", "#[cfg(test)]", "mod tests {");
  ("src/keymap.rs", 3529, "test", "#[test]", "fn mutating_a_fixture_preserves_shared_defaults() {");
  ("src/keymap.rs", 3542, "test", "#[test]", "fn parses_canonical_binding() {");
  ("src/keymap.rs", 3552, "test", "#[test]", "fn rejects_shadowing_composer_binding_in_app_scope() {");
  ("src/keymap.rs", 3563, "test", "#[test]", "fn rejects_shadowing_composer_queue_in_app_scope() {");
  ("src/keymap.rs", 3574, "test", "#[test]", "fn rejects_shadowing_composer_toggle_shortcuts_in_app_scope() {");
  ("src/keymap.rs", 3585, "test", "#[test]", "fn rejects_shadowing_editor_binding_in_main_scope() {");
  ("src/keymap.rs", 3596, "test", "#[test]", "fn rejects_shadowing_editor_binding_from_outer_main_handler() {");
  ("src/keymap.rs", 3607, "test", "#[test]", "fn rejects_shadowing_approval_binding_in_app_scope() {");
  ("src/keymap.rs", 3617, "test", "#[test]", "fn rejects_shadowing_list_binding_in_app_scope() {");
  ("src/keymap.rs", 3627, "test", "#[test]", "fn supports_string_or_array_bindings() {");
  ("src/keymap.rs", 3647, "test", "#[test]", "fn deduplicates_repeated_bindings_while_preserving_first_seen_order() {");
  ("src/keymap.rs", 3666, "test", "#[test]", "fn falls_back_to_global_binding_when_context_override_is_not_set() {");
  ("src/keymap.rs", 3678, "test", "#[test]", "fn invalid_global_open_transcript_binding_reports_global_path() {");
  ("src/keymap.rs", 3687, "test", "#[test]", "fn invalid_global_open_external_editor_binding_reports_global_path() {");
  ("src/keymap.rs", 3696, "test", "#[test]", "fn permission_shortcuts_reserve_plain_text() {");
  ("src/keymap.rs", 3734, "test", "#[test]", "fn defaults_include_reassignable_main_surface_actions() {");
  ("src/keymap.rs", 3776, "test", "#[test]", "fn defaults_include_list_page_and_jump_actions() {");
  ("src/keymap.rs", 3833, "test", "#[test]", "fn configured_main_surface_bindings_prune_reasoning_fallback_aliases() {");
  ("src/keymap.rs", 3856, "test", "#[test]", "fn explicit_reasoning_binding_still_conflicts_with_editor_binding() {");
  ("src/keymap.rs", 3865, "test", "#[test]", "fn configured_legacy_list_bindings_prune_new_default_overlaps() {");
  ("src/keymap.rs", 3888, "test", "#[test]", "fn configured_legacy_list_bindings_can_prune_all_new_default_keys() {");
  ("src/keymap.rs", 3908, "test", "#[test]", "fn explicit_new_list_bindings_still_conflict_with_legacy_bindings() {");
  ("src/keymap.rs", 3917, "test", "#[test]", "fn configured_app_bindings_prune_new_list_default_overlaps() {");
  ("src/keymap.rs", 3931, "test", "#[test]", "fn configured_approval_bindings_prune_new_list_default_overlaps() {");
  ("src/keymap.rs", 3945, "test", "#[test]", "fn explicit_new_list_bindings_still_conflict_with_configured_approval_bindings() {");
  ("src/keymap.rs", 3954, "test", "#[test]", "fn configured_legacy_vim_normal_bindings_prune_new_change_operator_default() {");
  ("src/keymap.rs", 3968, "test", "#[test]", "fn explicit_new_vim_normal_binding_still_conflicts_with_legacy_binding() {");
  ("src/keymap.rs", 3977, "test", "#[test]", "fn explicit_replace_mode_binding_conflicts_with_legacy_binding() {");
  ("src/keymap.rs", 3986, "test", "#[test]", "fn configured_legacy_vim_normal_bindings_prune_new_substitute_default() {");
  ("src/keymap.rs", 4000, "test", "#[test]", "fn explicit_new_vim_normal_substitute_binding_still_conflicts_with_legacy_binding() {");
  ("src/keymap.rs", 4009, "test", "#[test]", "fn configured_legacy_vim_normal_bindings_prune_new_replace_default() {");
  ("src/keymap.rs", 4023, "test", "#[test]", "fn configured_substitute_binding_prunes_new_replace_default() {");
  ("src/keymap.rs", 4037, "test", "#[test]", "fn configured_vim_normal_chord_prefix_prunes_new_replace_default() {");
  ("src/keymap.rs", 4051, "test", "#[test]", "fn explicit_new_vim_normal_replace_binding_still_conflicts_with_legacy_binding() {");
  ("src/keymap.rs", 4060, "test", "#[test]", "fn configured_legacy_vim_normal_bindings_prune_new_repeat_default() {");
  ("src/keymap.rs", 4070, "test", "#[test]", "fn configured_legacy_vim_bindings_prune_new_navigation_defaults() {");
  ("src/keymap.rs", 4088, "test", "#[test]", "fn explicit_vim_navigation_binding_still_conflicts_with_legacy_binding() {");
  ("src/keymap.rs", 4104, "test", "#[test]", "fn vim_count_digits_reject_bindings_and_chord_prefixes() {");
  ("src/keymap.rs", 4152, "test", "#[test]", "fn vim_search_preserves_custom_motion_bindings() {");
  ("src/keymap.rs", 4173, "test", "#[test]", "fn configured_vim_normal_chord_prefix_prunes_new_repeat_default() {");
  ("src/keymap.rs", 4187, "test", "#[test]", "fn configured_legacy_bindings_prune_new_vim_defaults() {");
  ("src/keymap.rs", 4227, "test", "#[test]", "fn configured_vim_actions_resolve_chords_and_unbindings() {");
  ("src/keymap.rs", 4251, "test", "#[test]", "fn explicit_vim_history_bindings_still_conflict_with_legacy_bindings() {");
  ("src/keymap.rs", 4264, "test", "#[test]", "fn explicit_empty_arrays_unbind_vim_history_actions() {");
  ("src/keymap.rs", 4276, "test", "#[test]", "fn configured_legacy_vim_operator_bindings_prune_new_text_object_defaults() {");
  ("src/keymap.rs", 4296, "test", "#[test]", "fn explicit_new_vim_operator_binding_still_conflicts_with_legacy_binding() {");
  ("src/keymap.rs", 4305, "test", "#[test]", "fn invalid_global_copy_binding_reports_global_path() {");
  ("src/keymap.rs", 4314, "test", "#[test]", "fn rejects_conflicting_editor_bindings() {");
  ("src/keymap.rs", 4323, "test", "#[test]", "fn rejects_conflicting_pager_bindings() {");
  ("src/keymap.rs", 4332, "test", "#[test]", "fn rejects_conflicting_list_bindings() {");
  ("src/keymap.rs", 4347, "test", "#[test]", "fn rejects_conflicting_list_page_and_jump_bindings() {");
  ("src/keymap.rs", 4356, "test", "#[test]", "fn rejects_conflicting_approval_bindings() {");
  ("src/keymap.rs", 4365, "test", "#[test]", "fn rejects_conflicting_approval_deny_binding() {");
  ("src/keymap.rs", 4374, "test", "#[test]", "fn rejects_conflicting_approval_overlay_accept_binding() {");
  ("src/keymap.rs", 4382, "test", "#[test]", "fn rejects_conflicting_approval_overlay_cancel_binding() {");
  ("src/keymap.rs", 4390, "test", "#[test]", "fn reassignable_fixed_shortcuts_conflict_until_original_action_is_unbound() {");
  ("src/keymap.rs", 4402, "test", "#[test]", "fn kill_whole_line_can_be_assigned_without_default_binding() {");
  ("src/keymap.rs", 4418, "test", "#[test]", "fn kill_whole_line_conflicts_until_kill_line_start_is_unbound() {");
  ("src/keymap.rs", 4433, "test", "#[test]", "fn toggle_fast_mode_can_be_assigned_without_default_binding() {");
  ("src/keymap.rs", 4449, "test", "#[test]", "fn toggle_fast_mode_conflicts_with_existing_main_surface_bindings() {");
  ("src/keymap.rs", 4457, "test", "#[test]", "fn agents_overview_can_be_remapped_and_rejects_conflicts() {");
  ("src/keymap.rs", 4589, "test", "#[test]", "fn grouping_yields_to_a_workspace_chord_only_when_active() {");
  ("src/keymap.rs", 4604, "test", "#[test]", "fn agents_resume_default_yields_to_existing_custom_shortcuts() {");
  ("src/keymap.rs", 4618, "test", "#[test]", "fn toggle_side_conversation_can_be_remapped_and_rejects_conflicts() {");
  ("src/keymap.rs", 4669, "test", "#[test]", "fn toggle_side_conversation_default_yields_to_existing_configured_bindings() {");
  ("src/keymap.rs", 4714, "test", "#[test]", "fn pane_binding_only_shadows_side_toggle_in_workspace_sessions() {");
  ("src/keymap.rs", 4728, "test", "#[test]", "fn explicit_side_toggle_rejects_legacy_ctrl_slash_alias_conflicts() {");
  ("src/keymap.rs", 4737, "test", "#[test]", "fn rejects_main_bindings_that_collide_with_remaining_fixed_shortcuts() {");
  ("src/keymap.rs", 4745, "test", "#[test]", "fn interrupt_turn_allows_backtrack_escape_and_can_be_remapped_or_unbound() {");
  ("src/keymap.rs", 4766, "test", "#[test]", "fn interrupt_turn_rejects_other_fixed_shortcuts() {");
  ("src/keymap.rs", 4774, "test", "#[test]", "fn interrupt_turn_rejects_request_user_input_question_navigation_bindings() {");
  ("src/keymap.rs", 4783, "test", "#[test]", "fn interrupt_turn_rejects_question_back_and_skip_bindings() {");
  ("src/keymap.rs", 4805, "test", "#[test]", "fn rejects_pager_bindings_that_collide_with_transcript_backtrack_keys() {");
  ("src/keymap.rs", 4813, "test", "#[test]", "fn parses_function_keys_and_rejects_out_of_range_function_keys() {");
  ("src/keymap.rs", 4826, "test", "#[test]", "fn parses_all_named_non_character_keys() {");
  ("src/keymap.rs", 4854, "test", "#[test]", "fn rejects_modifier_only_and_nonnumeric_function_key_specs() {");
  ("src/keymap.rs", 4860, "test", "#[test]", "fn parses_minus_alias_and_legacy_literal_minus() {");
  ("src/keymap.rs", 4876, "test", "#[test]", "fn explicit_empty_array_unbinds_action() {");
  ("src/keymap.rs", 4901, "test", "#[test]", "fn raw_output_toggle_defaults_to_alt_r() {");
  ("src/keymap.rs", 4910, "test", "#[test]", "fn raw_output_toggle_can_be_remapped() {");
  ("src/keymap.rs", 4923, "test", "#[test]", "fn default_editor_insert_newline_includes_current_aliases() {");
  ("src/keymap.rs", 4938, "test", "#[test]", "fn primary_binding_returns_first_or_none() {");
  ("src/keymap.rs", 4951, "test", "#[test]", "fn defaults_pass_conflict_validation() {");
  ("src/keymap_setup/capture.rs", 212, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/keymap_setup/capture.rs", 213, "path", "#[path = \"capture_tests.rs\"]", "mod tests;");
  ("src/keymap_setup/capture_tests.rs", 63, "test", "#[test]", "fn chord_capture_instruction_snapshots() {");
  ("src/keymap_setup/capture_tests.rs", 84, "test", "#[test]", "fn chord_capture_instructions_wrap_to_narrow_panes() {");
  ("src/keymap_setup/capture_tests.rs", 119, "test", "#[test]", "fn captures_repeated_strokes_but_ignores_auto_repeat() {");
  ("src/keymap_setup/capture_tests.rs", 154, "test", "#[test]", "fn modified_escape_is_captured_as_a_chord_stroke() {");
  ("src/keymap_setup/capture_tests.rs", 192, "test", "#[test]", "fn replacing_one_list_binding_with_chord_preserves_other_alternatives() {");
  ("src/keymap_setup/capture_tests.rs", 259, "test", "#[test]", "fn physical_cancel_capture_warns_and_allows_another_list_key() {");
  ("src/keymap_setup/capture_tests.rs", 316, "test", "#[test]", "fn capture_preserves_unicode_keys_without_a_list_cancellation_conflict() {");
  ("src/keymap_setup/capture_tests.rs", 361, "test", "#[test]", "fn formatting_character_capture_keeps_the_view_open() {");
  ("src/keymap_setup/debug.rs", 136, "cfg", "#[cfg(test)]", "pub(crate) fn show_delayed_hint_for_test(&mut self) {");
  ("src/keymap_setup/menu_tests.rs", 67, "test", "#[test]", "fn child_menu_hints_and_actions_follow_configured_list_bindings() {");
  ("src/keymap_setup/menu_tests.rs", 100, "test", "#[test]", "fn disabled_reason_wraps_in_the_description_column() {");
  ("src/keymap_setup/picker.rs", 138, "cfg", "#[cfg(test)]", "pub(crate) fn build_keymap_picker_params(");
  ("src/keymap_setup/picker.rs", 163, "cfg", "#[cfg(test)]", "pub(crate) fn build_keymap_picker_params_for_selected_action(");
  ("src/keymap_setup/picker.rs", 497, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/keymap_setup/picker.rs", 498, "path", "#[path = \"picker_tests.rs\"]", "mod tests;");
  ("src/keymap_setup/picker_tests.rs", 14, "test", "#[test]", "fn tabs_and_search_keep_production_picker_geometry_stable() {");
  ("src/keymap_setup.rs", 25, "cfg", "#[cfg(test)]", "mod menu_tests;");
  ("src/keymap_setup.rs", 26, "path", "#[path = \"keymap_setup/menu_tests.rs\"]", "mod menu_tests;");
  ("src/keymap_setup.rs", 33, "cfg", "#[cfg(test)]", "pub(crate) use picker::build_keymap_picker_params;");
  ("src/keymap_setup.rs", 35, "cfg", "#[cfg(test)]", "pub(crate) use picker::build_keymap_picker_params_for_selected_action;");
  ("src/keymap_setup.rs", 69, "cfg", "#[cfg(test)]", "use debug::KeymapDebugView;");
  ("src/keymap_setup.rs", 483, "cfg", "#[cfg(test)]", "fn keymap_with_replacement(");
  ("src/keymap_setup.rs", 772, "cfg", "#[cfg(test)]", "mod tests {");
  ("src/keymap_setup.rs", 903, "test", "#[test]", "fn picker_covers_every_replaceable_action() {");
  ("src/keymap_setup.rs", 937, "test", "#[test]", "fn picker_hides_fast_mode_action_when_feature_is_disabled() {");
  ("src/keymap_setup.rs", 951, "test", "#[test]", "fn picker_shows_fast_mode_action_when_feature_is_enabled() {");
  ("src/keymap_setup.rs", 973, "test", "#[test]", "fn keymap_picker_fast_mode_enabled_snapshot() {");
  ("src/keymap_setup.rs", 988, "test", "#[test]", "fn picker_common_tab_lists_curated_actions() {");
  ("src/keymap_setup.rs", 1034, "test", "#[test]", "fn picker_approval_tab_lists_all_approval_actions() {");
  ("src/keymap_setup.rs", 1067, "test", "#[test]", "fn picker_content_snapshot() {");
  ("src/keymap_setup.rs", 1113, "test", "#[test]", "fn picker_customized_tab_contains_root_overrides() {");
  ("src/keymap_setup.rs", 1139, "test", "#[test]", "fn picker_unbound_tab_lists_default_unbound_actions() {");
  ("src/keymap_setup.rs", 1176, "test", "#[test]", "fn picker_debug_tab_is_last_and_opens_inspector() {");
  ("src/keymap_setup.rs", 1198, "test", "#[test]", "fn picker_selected_action_starts_on_matching_all_tab_row() {");
  ("src/keymap_setup.rs", 1216, "test", "#[test]", "fn picker_repeat_and_redo_render_snapshots() {");
  ("src/keymap_setup.rs", 1248, "test", "#[test]", "fn picker_voice_toggle_snapshot() {");
  ("src/keymap_setup.rs", 1264, "test", "#[test]", "fn picker_question_actions_snapshot() {");
  ("src/keymap_setup.rs", 1287, "test", "#[test]", "fn picker_all_tab_items_remain_searchable() {");
  ("src/keymap_setup.rs", 1318, "test", "#[test]", "fn picker_wide_render_snapshot() {");
  ("src/keymap_setup.rs", 1326, "test", "#[test]", "fn picker_narrow_render_snapshot() {");
  ("src/keymap_setup.rs", 1334, "test", "#[test]", "fn picker_editor_render_snapshot() {");
  ("src/keymap_setup.rs", 1343, "test", "#[test]", "fn picker_custom_render_snapshot() {");
  ("src/keymap_setup.rs", 1353, "test", "#[test]", "fn picker_global_chord_render_snapshot() {");
  ("src/keymap_setup.rs", 1371, "test", "#[test]", "fn configured_global_chord_alternatives_remain_in_order() {");
  ("src/keymap_setup.rs", 1392, "test", "#[test]", "fn action_menu_content_snapshot() {");
  ("src/keymap_setup.rs", 1478, "test", "#[test]", "fn action_menu_responsive_render_snapshot() {");
  ("src/keymap_setup.rs", 1505, "test", "#[test]", "fn action_menu_disables_clear_when_action_has_no_custom_binding() {");
  ("src/keymap_setup.rs", 1539, "test", "#[test]", "fn capture_view_snapshot() {");
  ("src/keymap_setup.rs", 1557, "test", "#[test]", "fn debug_view_initial_snapshot() {");
  ("src/keymap_setup.rs", 1567, "test", "#[test]", "fn debug_view_shows_delayed_missing_key_hint() {");
  ("src/keymap_setup.rs", 1577, "test", "#[test]", "fn debug_view_reports_detected_key_and_matching_actions() {");
  ("src/keymap_setup.rs", 1589, "test", "#[test]", "fn debug_view_uses_custom_binding_source() {");
  ("src/keymap_setup.rs", 1605, "test", "#[test]", "fn debug_view_labels_custom_global_fallback_source() {");
  ("src/keymap_setup.rs", 1619, "test", "#[test]", "fn capture_completion_returns_to_selected_keymap_picker_row() {");
  ("src/keymap_setup.rs", 1701, "test", "#[test]", "fn clear_completion_returns_to_selected_keymap_picker_row() {");
  ("src/keymap_setup.rs", 1768, "test", "#[test]", "fn replace_one_completion_drops_focused_keymap_submenus() {");
  ("src/keymap_setup.rs", 1815, "test", "#[test]", "fn key_capture_serializes_modifier_order_for_config() {");
  ("src/keymap_setup.rs", 1828, "test", "#[test]", "fn key_capture_serializes_special_keys() {");
  ("src/keymap_setup.rs", 1844, "test", "#[test]", "fn key_capture_serializes_function_keys_through_f24() {");
  ("src/keymap_setup.rs", 1860, "test", "#[test]", "fn key_capture_serializes_c0_control_chars_as_ctrl_bindings() {");
  ("src/keymap_setup.rs", 1885, "test", "#[test]", "fn key_capture_serializes_minus_as_named_key() {");
  ("src/keymap_setup.rs", 1904, "test", "#[test]", "fn replacement_sets_single_binding() {");
  ("src/keymap_setup.rs", 1918, "test", "#[test]", "fn replace_all_collapses_multi_binding_to_single() {");
  ("src/keymap_setup.rs", 1955, "test", "#[test]", "fn add_alternate_grows_single_binding() {");
  ("src/keymap_setup.rs", 1986, "test", "#[test]", "fn add_alternate_grows_default_multi_binding() {");
  ("src/keymap_setup.rs", 2018, "test", "#[test]", "fn add_alternate_preserves_super_default_binding() {");
  ("src/keymap_setup.rs", 2037, "test", "#[test]", "fn add_alternate_duplicate_is_noop() {");
  ("src/keymap_setup.rs", 2058, "test", "#[test]", "fn replace_one_preserves_other_bindings() {");
  ("src/keymap_setup.rs", 2098, "test", "#[test]", "fn replace_one_deduplicates_replacement() {");
  ("src/keymap_setup.rs", 2137, "test", "#[test]", "fn replace_one_rejects_stale_old_key() {");
  ("src/keymap_setup.rs", 2156, "test", "#[test]", "fn clear_removes_custom_binding() {");
  ("src/keymap_setup.rs", 2174, "test", "#[test]", "fn replacement_rejects_unknown_action() {");
  ("src/lib.rs", 15, "cfg", "#[cfg(test)]", "use crate::legacy_core::config::resolve_bootstrap_http_client_factory;");
  ("src/lib.rs", 270, "cfg", "#[cfg(test)]", "mod turn_end_questions;");
  ("src/lib.rs", 334, "cfg", "#[cfg(test)]", "let config = {");
  ("src/lib.rs", 574, "cfg", "#[cfg(test)]", "pub(crate) async fn start_app_server_for_picker(");
  ("src/lib.rs", 615, "cfg", "#[cfg(test)]", "pub(crate) async fn start_embedded_app_server_for_picker(");
  ("src/lib.rs", 622, "cfg", "#[cfg(test)]", "async fn start_embedded_app_server_for_test(");
  ("src/lib.rs", 2844, "cfg", "#[cfg(test)]", "pub(crate) mod tests;");
  ("src/lib.rs", 2845, "path", "#[path = \"lib_tests.rs\"]", "pub(crate) mod tests;");
  ("src/lib.rs", 2848, "cfg", "#[cfg(test)]", "pub(crate) use tests::test_backend;");
  ("src/lib.rs", 2850, "cfg", "#[cfg(test)]", "pub(crate) use tests::test_support;");
  ("src/lib_tests.rs", 1, "cfg", "#![cfg(test)]", "//! Unit tests for the crate and its related test suites.");
  ("src/lib_tests.rs", 20, "test", "#[test]", "fn tui_startup_future_stays_bounded() {");
  ("src/lib_tests.rs", 41, "tokio::test", "#[tokio::test]", "async fn cloud_startup_by_id_selects_the_unattached_thread() -> color_eyre::Result<()> {");
  ("src/lib_tests.rs", 79, "tokio::test", "#[tokio::test]", "async fn startup_account_errors_preserve_typed_diagnostics() -> color_eyre::Result<()> {");
  ("src/lib_tests.rs", 116, "tokio::test", "#[tokio::test]", "async fn server_account_requirement_controls_login_screen() -> color_eyre::Result<()> {");
  ("src/lib_tests.rs", 156, "tokio::test", "#[tokio::test]", "async fn provider_setup_wizards_require_eligible_onboarding() -> color_eyre::Result<()> {");
  ("src/lib_tests.rs", 400, "test", "#[test]", "fn startup_removes_legacy_tui_log_file() -> std::io::Result<()> {");
  ("src/lib_tests.rs", 414, "tokio::test", "#[tokio::test]", "async fn startup_services_use_final_cloud_managed_http_policy() -> color_eyre::Result<()> {");
  ("src/lib_tests.rs", 503, "tokio::test", "#[tokio::test]", "async fn startup_resume_rejects_guardian_thread() -> color_eyre::Result<()> {");
  ("src/lib_tests.rs", 546, "tokio::test", "#[tokio::test]", "async fn startup_resume_and_fork_use_configured_or_explicit_cwd() -> color_eyre::Result<()> {");
  ("src/lib_tests.rs", 677, "tokio::test", "#[tokio::test]", "async fn startup_remote_current_cwd_without_override_is_rejected() -> color_eyre::Result<()> {");
  ("src/lib_tests.rs", 740, "tokio::test", "#[tokio::test]", "async fn startup_session_cwd_without_metadata_is_rejected() -> color_eyre::Result<()> {");
  ("src/lib_tests.rs", 782, "test", "#[test]", "fn alternate_screen_respects_terminal_compatibility_and_overrides() {");
  ("src/lib_tests.rs", 803, "test", "#[test]", "fn session_target_display_label_falls_back_to_thread_id() {");
  ("src/lib_tests.rs", 817, "tokio::test", "#[tokio::test]", "async fn default_daemon_auto_connect_skips_missing_socket() -> color_eyre::Result<()> {");
  ("src/lib_tests.rs", 828, "tokio::test", "#[tokio::test]", "async fn default_daemon_auto_connect_probes_socket_only() -> color_eyre::Result<()> {");
  ("src/lib_tests.rs", 832, "cfg", "#[cfg(windows)]", "{");
  ("src/lib_tests.rs", 852, "cfg", "#[cfg(windows)]", "let expected = {");
  ("src/lib_tests.rs", 873, "test", "#[test]", "fn app_server_target_for_launch_uses_local_daemon_for_default_socket() -> color_eyre::Result<()> {");
  ("src/lib_tests.rs", 901, "test", "#[test]", "fn app_server_target_for_launch_preserves_executor_selection() -> color_eyre::Result<()> {");
  ("src/lib_tests.rs", 920, "test", "#[test]", "fn explicit_cloud_launch_skips_the_available_local_daemon() -> color_eyre::Result<()> {");
  ("src/lib_tests.rs", 935, "test", "#[test]", "fn app_server_target_for_launch_prefers_explicit_remote_endpoint() -> color_eyre::Result<()> {");
  ("src/lib_tests.rs", 960, "test", "#[test]", "fn app_server_target_for_launch_skips_local_daemon_when_launch_config_is_not_replayable()");
  ("src/lib_tests.rs", 977, "test", "#[test]", "fn workload_identity_requires_an_embedded_app_server() -> color_eyre::Result<()> {");
  ("src/lib_tests.rs", 1011, "test", "#[test]", "fn should_load_configured_environments_for_local_daemon() -> color_eyre::Result<()> {");
  ("src/lib_tests.rs", 1027, "tokio::test", "#[tokio::test]", "async fn latest_session_lookup_params_keep_local_filters_for_embedded_sessions()");
  ("src/lib_tests.rs", 1057, "tokio::test", "#[tokio::test]", "async fn latest_session_lookup_params_honor_explicit_provider() -> color_eyre::Result<()> {");
  ("src/lib_tests.rs", 1079, "tokio::test", "#[tokio::test]", "async fn latest_session_lookup_params_omit_local_filters_for_remote_sessions() -> std::io::Result<()>");
  ("src/lib_tests.rs", 1094, "tokio::test", "#[tokio::test]", "async fn latest_session_lookup_params_can_include_non_interactive_sources() -> std::io::Result<()> {");
  ("src/lib_tests.rs", 1115, "tokio::test", "#[tokio::test]", "async fn latest_session_lookup_params_keep_explicit_cwd_filter_for_remote_sessions()");
  ("src/lib_tests.rs", 1135, "tokio::test", "#[tokio::test]", "async fn latest_session_cwd_filter_respects_scope_options() -> std::io::Result<()> {");
  ("src/lib_tests.rs", 1162, "tokio::test", "#[tokio::test]", "async fn fork_last_filters_latest_session_by_cwd_unless_show_all() -> color_eyre::Result<()> {");
  ("src/lib_tests.rs", 1278, "tokio::test", "#[tokio::test]", "async fn latest_session_lookup_falls_back_for_rollout_missing_from_state_db()");
  ("src/lib_tests.rs", 1325, "tokio::test", "#[tokio::test]", "async fn config_cwd_for_app_server_target_omits_cwd_for_remote_sessions() -> std::io::Result<()> {");
  ("src/lib_tests.rs", 1351, "tokio::test", "#[tokio::test]", "async fn config_cwd_for_app_server_target_canonicalizes_embedded_cli_cwd() -> std::io::Result<()> {");
  ("src/lib_tests.rs", 1374, "tokio::test", "#[tokio::test]", "async fn config_cwd_for_app_server_target_canonicalizes_local_daemon_cli_cwd() -> std::io::Result<()>");
  ("src/lib_tests.rs", 1403, "tokio::test", "#[tokio::test]", "async fn config_cwd_for_app_server_target_errors_for_missing_embedded_cli_cwd()");
  ("src/lib_tests.rs", 1424, "tokio::test", "#[tokio::test]", "async fn config_cwd_for_app_server_target_omits_cwd_for_remote_exec_server() -> std::io::Result<()>");
  ("src/lib_tests.rs", 1487, "tokio::test", "#[tokio::test]", "async fn embedded_app_server_supports_thread_start_rpc() -> color_eyre::Result<()> {");
  ("src/lib_tests.rs", 1508, "tokio::test", "#[tokio::test]", "async fn resume_picker_loads_complete_paginated_and_legacy_transcripts() -> color_eyre::Result<()> {");
  ("src/lib_tests.rs", 1626, "tokio::test", "#[tokio::test]", "async fn embedded_app_server_start_failure_is_returned() -> color_eyre::Result<()> {");
  ("src/lib_tests.rs", 1656, "tokio::test", "#[tokio::test]", "async fn embedded_state_db_failure_is_typed_for_cli_recovery() -> color_eyre::Result<()> {");
  ("src/lib_tests.rs", 1687, "tokio::test", "#[tokio::test]", "async fn embedded_start_rebuilds_a_corrupt_logs_database() -> color_eyre::Result<()> {");
  ("src/lib_tests.rs", 1710, "tokio::test", "#[tokio::test]", "async fn config_rebuild_changes_trust_defaults_with_cwd() -> std::io::Result<()> {");
  ("src/lib_tests.rs", 1776, "tokio::test", "#[tokio::test]", "async fn theme_warning_uses_final_config() -> std::io::Result<()> {");
  ("src/lib_tests.rs", 1808, "path", "#[path = \"daemon_startup_tests.rs\"]", "mod daemon_startup_tests;");
  ("src/lib_tests.rs", 1810, "path", "#[path = \"test_backend.rs\"]", "pub(crate) mod test_backend;");
  ("src/lib_tests.rs", 1812, "path", "#[path = \"test_support.rs\"]", "pub(crate) mod test_support;");
  ("src/line_truncation.rs", 112, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/line_truncation.rs", 113, "path", "#[path = \"line_truncation_tests.rs\"]", "mod tests;");
  ("src/line_truncation_tests.rs", 6, "test", "#[test]", "fn halfwidth_sound_marks_stay_with_their_grapheme_when_truncated() {");
  ("src/live_wrap.rs", 195, "cfg", "#[cfg(test)]", "mod tests {");
  ("src/live_wrap.rs", 200, "test", "#[test]", "fn rows_do_not_exceed_width_ascii() {");
  ("src/live_wrap.rs", 220, "test", "#[test]", "fn rows_do_not_exceed_width_emoji_cjk() {");
  ("src/live_wrap.rs", 238, "test", "#[test]", "fn halfwidth_sound_marks_stay_with_their_grapheme_when_wrapping() {");
  ("src/live_wrap.rs", 254, "test", "#[test]", "fn fragmentation_invariance_long_token() {");
  ("src/live_wrap.rs", 271, "test", "#[test]", "fn newline_splits_rows() {");
  ("src/live_wrap.rs", 282, "test", "#[test]", "fn rewrap_on_width_change() {");
  ("src/local_chatgpt_auth.rs", 1, "cfg", "#![cfg(test)]", "use std::path::Path;");
  ("src/local_chatgpt_auth.rs", 61, "cfg", "#[cfg(test)]", "mod tests {");
  ("src/local_chatgpt_auth.rs", 132, "test", "#[test]", "fn loads_local_chatgpt_auth_from_managed_auth() {");
  ("src/local_chatgpt_auth.rs", 149, "test", "#[test]", "fn rejects_missing_local_auth() {");
  ("src/local_chatgpt_auth.rs", 163, "test", "#[test]", "fn rejects_api_key_auth() {");
  ("src/local_chatgpt_auth.rs", 193, "test", "#[test]", "fn prefers_managed_auth_over_external_ephemeral_tokens() {");
  ("src/local_chatgpt_auth.rs", 216, "test", "#[test]", "fn preserves_usage_based_plan_type_wire_name() {");
  ("src/local_settings.rs", 302, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/local_settings.rs", 303, "path", "#[path = \"local_settings_tests.rs\"]", "mod tests;");
  ("src/local_settings_tests.rs", 14, "tokio::test", "#[tokio::test]", "async fn launch_screen_mode_survives_configuration_reload() -> anyhow::Result<()> {");
  ("src/local_settings_tests.rs", 83, "tokio::test", "#[tokio::test]", "async fn system_motion_suppresses_animations_without_changing_saved_preferences()");
  ("src/local_settings_tests.rs", 120, "tokio::test", "#[tokio::test]", "async fn local_load_preserves_defaults_and_resolved_overrides() -> anyhow::Result<()> {");
  ("src/local_settings_tests.rs", 288, "tokio::test", "#[tokio::test]", "async fn malformed_status_line_provider_uses_project_and_user_validation_rules()");
  ("src/local_settings_tests.rs", 406, "tokio::test", "#[tokio::test]", "async fn status_line_provider_requires_a_complete_identity_in_the_selected_profile()");
  ("src/local_settings_tests.rs", 437, "tokio::test", "#[tokio::test]", "async fn copy_on_select_respects_terminal_defaults_and_config_overrides() -> anyhow::Result<()> {");
  ("src/local_settings_tests.rs", 544, "tokio::test", "#[tokio::test]", "async fn local_writes_preserve_selected_user_file_and_home_destinations() -> anyhow::Result<()> {");
  ("src/local_settings_tests.rs", 597, "tokio::test", "#[tokio::test]", "async fn screen_reader_default_yields_to_preferences_on_reload() -> anyhow::Result<()> {");
  ("src/managed_new_thread_defaults.rs", 49, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/managed_new_thread_defaults.rs", 50, "path", "#[path = \"managed_new_thread_defaults_tests.rs\"]", "mod tests;");
  ("src/managed_new_thread_defaults_tests.rs", 28, "tokio::test", "#[tokio::test]", "async fn applies_managed_defaults_to_a_new_thread_config() {");
  ("src/managed_new_thread_defaults_tests.rs", 49, "tokio::test", "#[tokio::test]", "async fn explicit_model_skips_managed_model_and_reasoning_effort() {");
  ("src/managed_new_thread_defaults_tests.rs", 67, "tokio::test", "#[tokio::test]", "async fn explicit_reasoning_effort_skips_managed_model_and_reasoning_effort() {");
  ("src/managed_new_thread_defaults_tests.rs", 90, "tokio::test", "#[tokio::test]", "async fn explicit_launch_overrides_take_precedence() {");
  ("src/managed_new_thread_defaults_tests.rs", 117, "tokio::test", "#[tokio::test]", "async fn selected_custom_provider_and_service_tier_preserve_the_profile_model() {");
  ("src/managed_new_thread_defaults_tests.rs", 152, "tokio::test", "#[tokio::test]", "async fn managed_defaults_win_when_a_project_setting_shadows_the_selected_profile() {");
  ("src/managed_worktree_tools.rs", 342, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/managed_worktree_tools.rs", 343, "path", "#[path = \"managed_worktree_tools_tests.rs\"]", "mod tests;");
  ("src/managed_worktree_tools_tests.rs", 60, "tokio::test", "#[tokio::test]", "async fn creation_attaches_to_original_task_and_survives_service_restart() -> color_eyre::Result<()>");
  ("src/managed_worktree_tools_tests.rs", 287, "cfg", "#[cfg(target_os = \"linux\")]", "{");
  ("src/managed_worktree_tools_tests.rs", 376, "path", "#[path = \"managed_worktree_model_tests.rs\"]", "mod model_tests;");
  ("src/markdown.rs", 99, "cfg", "#[cfg(test)]", "pub(crate) fn append_markdown_agent(");
  ("src/markdown.rs", 114, "cfg", "#[cfg(test)]", "pub(crate) fn render_markdown_agent_with_links_and_cwd(");
  ("src/markdown.rs", 467, "cfg", "#[cfg(test)]", "mod tests {");
  ("src/markdown.rs", 473, "test", "#[test]", "fn copy_targets_preserve_fenced_code_language_and_exact_content() {");
  ("src/markdown.rs", 499, "test", "#[test]", "fn copy_targets_preserve_nested_quote_markdown_and_source_order() {");
  ("src/markdown.rs", 516, "test", "#[test]", "fn copy_targets_exclude_blockquotes_without_prose() {");
  ("src/markdown.rs", 547, "test", "#[test]", "fn citations_render_as_plain_text() {");
  ("src/markdown.rs", 562, "test", "#[test]", "fn indented_code_blocks_preserve_leading_whitespace() {");
  ("src/markdown.rs", 572, "test", "#[test]", "fn append_markdown_preserves_full_text_line() {");
  ("src/markdown.rs", 594, "test", "#[test]", "fn append_markdown_matches_tui_markdown_for_ordered_item() {");
  ("src/markdown.rs", 607, "test", "#[test]", "fn append_markdown_keeps_ordered_list_line_unsplit_in_context() {");
  ("src/markdown.rs", 629, "test", "#[test]", "fn append_markdown_agent_unwraps_markdown_fences_for_table_rendering() {");
  ("src/markdown.rs", 639, "test", "#[test]", "fn append_markdown_agent_unwraps_markdown_fences_for_no_outer_table_rendering() {");
  ("src/markdown.rs", 658, "test", "#[test]", "fn append_markdown_agent_unwraps_markdown_fences_for_two_column_no_outer_table() {");
  ("src/markdown.rs", 669, "test", "#[test]", "fn append_markdown_agent_unwraps_markdown_fences_for_single_column_table() {");
  ("src/markdown.rs", 679, "test", "#[test]", "fn append_markdown_agent_keeps_non_markdown_fences_as_code() {");
  ("src/markdown.rs", 695, "test", "#[test]", "fn append_markdown_agent_unwraps_blockquoted_markdown_fence_table() {");
  ("src/markdown.rs", 705, "test", "#[test]", "fn append_markdown_agent_keeps_non_blockquoted_markdown_fence_with_blockquote_table_example() {");
  ("src/markdown.rs", 712, "test", "#[test]", "fn append_markdown_agent_keeps_markdown_fence_when_content_is_not_table() {");
  ("src/markdown.rs", 721, "test", "#[test]", "fn unwrap_markdown_fences_repro_keeps_fence_without_header_delimiter_pair() {");
  ("src/markdown.rs", 728, "test", "#[test]", "fn append_markdown_agent_keeps_markdown_fence_with_blank_line_between_header_and_delimiter() {");
  ("src/markdown_copy/table.rs", 19, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/markdown_copy/table.rs", 20, "path", "#[path = \"table_tests.rs\"]", "mod tests;");
  ("src/markdown_copy/table_tests.rs", 7, "test", "#[test]", "fn table_layouts_preserve_cell_fragments() {");
  ("src/markdown_copy.rs", 802, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/markdown_copy.rs", 803, "path", "#[path = \"markdown_copy_tests.rs\"]", "mod tests;");
  ("src/markdown_copy_tests.rs", 8, "test", "#[test]", "fn escaping_tracks_block_prefixes_without_rescanning_them() {");
  ("src/markdown_copy_tests.rs", 30, "test", "#[test]", "fn deeply_nested_lazy_continuations_keep_bounded_relative_copy_prefixes() {");
  ("src/markdown_copy_tests.rs", 58, "test", "#[test]", "fn code_display_padding_does_not_displace_a_retained_container() {");
  ("src/markdown_copy_tests.rs", 78, "test", "#[test]", "fn link_runs_share_destinations_and_bound_nested_formatting() {");
  ("src/markdown_render/file_citations_tests.rs", 17, "test", "#[test]", "fn web_file_citations_preserve_rendered_labels_and_destinations() {");
  ("src/markdown_render/file_citations_tests.rs", 58, "test", "#[test]", "fn web_file_citation_snapshot() {");
  ("src/markdown_render/file_citations_tests.rs", 66, "test", "#[test]", "fn file_citation_paths_preserve_markdown_significant_characters() {");
  ("src/markdown_render/file_citations_tests.rs", 84, "test", "#[test]", "fn file_url_citation_preserves_literal_query_delimiters_snapshot() {");
  ("src/markdown_render/file_citations_tests.rs", 100, "test", "#[test]", "fn file_citations_inside_code_existing_links_and_html_remain_literal() {");
  ("src/markdown_render/file_citations_tests.rs", 125, "test", "#[test]", "fn file_citations_accept_unquoted_paths_and_trailing_windows_separators() {");
  ("src/markdown_render/file_citations_tests.rs", 149, "test", "#[test]", "fn file_citations_preserve_escaped_nested_and_reference_directives() {");
  ("src/markdown_render/file_citations_tests.rs", 189, "test", "#[test]", "fn multiple_file_citations_render_without_interpreting_encoded_source() {");
  ("src/markdown_render/file_citations_tests.rs", 211, "test", "#[test]", "fn file_citations_preserve_adjacent_entities_and_escaped_punctuation() {");
  ("src/markdown_render/file_citations_tests.rs", 235, "test", "#[test]", "fn file_citation_after_local_link_soft_break_starts_a_new_line_snapshot() {");
  ("src/markdown_render/file_citations_tests.rs", 250, "test", "#[test]", "fn generic_markdown_keeps_assistant_directives_literal() {");
  ("src/markdown_render/followups_tests.rs", 10, "test", "#[test]", "fn followup_labels_render_like_ordinary_markdown_snapshot() {");
  ("src/markdown_render/followups_tests.rs", 47, "test", "#[test]", "fn followups_preserve_literal_and_malformed_source() {");
  ("src/markdown_render/followups_tests.rs", 68, "test", "#[test]", "fn followups_do_not_consume_neighbors_or_nested_directives() {");
  ("src/markdown_render/followups_tests.rs", 92, "test", "#[test]", "fn followup_labels_cannot_introduce_blocks() {");
  ("src/markdown_render/followups_tests.rs", 121, "test", "#[test]", "fn unmatched_label_backticks_render_and_copy_as_literal_text() {");
  ("src/markdown_render/followups_tests.rs", 133, "test", "#[test]", "fn malformed_directives_leave_budget_for_followups() {");
  ("src/markdown_render/inline_directives.rs", 251, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/markdown_render/inline_directives.rs", 252, "path", "#[path = \"file_citations_tests.rs\"]", "mod tests;");
  ("src/markdown_render/inline_directives.rs", 255, "cfg", "#[cfg(test)]", "mod followups_tests;");
  ("src/markdown_render/inline_directives.rs", 256, "path", "#[path = \"followups_tests.rs\"]", "mod followups_tests;");
  ("src/markdown_render/list_spacing_tests.rs", 7, "test", "#[test]", "fn list_spacing_is_uniform_per_list_and_preserves_item_paragraphs() {");
  ("src/markdown_render/list_spacing_tests.rs", 39, "test", "#[test]", "fn list_spacing_preserves_links_and_source_when_removing_separators() {");
  ("src/markdown_render/local_links.rs", 442, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/markdown_render/local_links.rs", 443, "path", "#[path = \"local_links_tests.rs\"]", "mod tests;");
  ("src/markdown_render/local_links_tests.rs", 9, "test", "#[test]", "fn trailing_separator_trimming_preserves_local_roots() {");
  ("src/markdown_render/local_links_tests.rs", 49, "test", "#[test]", "fn sidebar_keeps_line_and_column_for_extensionless_source_links() {");
  ("src/markdown_render/local_links_tests.rs", 72, "test", "#[test]", "fn file_ranges_parse_both_spellings_and_keep_columns() {");
  ("src/markdown_render/local_links_tests.rs", 102, "test", "#[test]", "fn file_ranges_reject_malformed_reversed_and_overflowing_coordinates() {");
  ("src/markdown_render/local_links_tests.rs", 130, "test", "#[test]", "fn file_ranges_inventory_skips_code_and_link_labels() {");
  ("src/markdown_render/math.rs", 320, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/markdown_render/math.rs", 321, "path", "#[path = \"math_tests.rs\"]", "mod tests;");
  ("src/markdown_render/math.rs", 324, "cfg", "#[cfg(test)]", "mod display_tests;");
  ("src/markdown_render/math.rs", 325, "path", "#[path = \"math_display_tests.rs\"]", "mod display_tests;");
  ("src/markdown_render/math_display_tests.rs", 22, "test", "#[test]", "fn unicode_math_snapshot() {");
  ("src/markdown_render/math_display_tests.rs", 79, "test", "#[test]", "fn issue_48403_renders_zero_and_multiline_display() {");
  ("src/markdown_render/math_display_tests.rs", 94, "test", "#[test]", "fn unicode_math_schrodinger_equation_snapshot() {");
  ("src/markdown_render/math_display_tests.rs", 108, "test", "#[test]", "fn unicode_math_optimization_model() {");
  ("src/markdown_render/math_display_tests.rs", 148, "test", "#[test]", "fn unicode_math_display_limits() {");
  ("src/markdown_render/math_display_tests.rs", 199, "test", "#[test]", "fn unicode_math_underbrace() {");
  ("src/markdown_render/math_display_tests.rs", 230, "test", "#[test]", "fn unicode_math_grouped_scripts_and_annotations() {");
  ("src/markdown_render/math_display_tests.rs", 240, "test", "#[test]", "fn integral_limits_and_parenthesized_matrices() {");
  ("src/markdown_render/math_display_tests.rs", 258, "test", "#[test]", "fn unicode_math_aligned_fraction_and_narrow_fallback() {");
  ("src/markdown_render/math_display_tests.rs", 273, "test", "#[test]", "fn unicode_math_aligned_preserves_fraction_geometry() {");
  ("src/markdown_render/math_display_tests.rs", 298, "test", "#[test]", "fn unicode_math_structured_bounds_and_invalid_input() {");
  ("src/markdown_render/math_display_tests.rs", 351, "test", "#[test]", "fn unicode_math_narrow_layout_stays_meaningful() {");
  ("src/markdown_render/math_display_tests.rs", 377, "test", "#[test]", "fn unicode_math_pending_display_tracks_original_offset() {");
  ("src/markdown_render/math_display_tests.rs", 408, "test", "#[test]", "fn unicode_math_nested_fractions_and_oversized_pending_stay_source() {");
  ("src/markdown_render/math_display_tests.rs", 420, "test", "#[test]", "fn unicode_math_oversized_display_stays_literal() {");
  ("src/markdown_render/math_display_tests.rs", 430, "test", "#[test]", "fn unicode_math_pending_source_and_pid_boundaries() {");
  ("src/markdown_render/math_tests.rs", 15, "test", "#[test]", "fn unicode_math_inline_snapshot() {");
  ("src/markdown_render/math_tests.rs", 28, "test", "#[test]", "fn unicode_math_inline_narrow_snapshot() {");
  ("src/markdown_render/math_tests.rs", 36, "test", "#[test]", "fn unicode_math_accents_and_symbols_snapshot() {");
  ("src/markdown_render/math_tests.rs", 56, "test", "#[test]", "fn unicode_math_named_delimiters_snapshot() {");
  ("src/markdown_render/math_tests.rs", 68, "test", "#[test]", "fn unicode_math_accents_reject_ambiguous_arguments() {");
  ("src/markdown_render/math_tests.rs", 90, "test", "#[test]", "fn unicode_math_preserves_markdown_contexts() {");
  ("src/markdown_render/math_tests.rs", 120, "test", "#[test]", "fn unicode_math_bounds_and_unsupported_input() {");
  ("src/markdown_render/math_tests.rs", 155, "test", "#[test]", "fn unicode_math_oversized_display_does_not_hide_following_inline_math() {");
  ("src/markdown_render/mermaid.rs", 89, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/markdown_render/mermaid.rs", 90, "path", "#[path = \"mermaid_tests.rs\"]", "mod tests;");
  ("src/markdown_render/mermaid_tests.rs", 19, "test", "#[test]", "fn mermaid_fences_use_native_renderer_for_every_family() {");
  ("src/markdown_render/mermaid_tests.rs", 40, "test", "#[test]", "fn mermaid_nested_fences_and_unicode() {");
  ("src/markdown_render/mermaid_tests.rs", 46, "test", "#[test]", "fn mermaid_quoted_labels_and_ampersands() {");
  ("src/markdown_render/mermaid_tests.rs", 57, "test", "#[test]", "fn mermaid_entities_keep_source() {");
  ("src/markdown_render/mermaid_tests.rs", 67, "test", "#[test]", "fn mermaid_stadium_flowchart() {");
  ("src/markdown_render/mermaid_tests.rs", 95, "test", "#[test]", "fn mermaid_unclosed_blocks_keep_source_without_notice() {");
  ("src/markdown_render/mermaid_tests.rs", 111, "test", "#[test]", "fn mermaid_fallback_notices_preserve_source() {");
  ("src/markdown_render/mermaid_tests.rs", 161, "test", "#[test]", "fn mermaid_fallback_notices_follow_nested_indentation() {");
  ("src/markdown_render/mermaid_tests.rs", 167, "test", "#[test]", "fn mermaid_styles_follow_the_supplied_theme() {");
  ("src/markdown_render/preferences.rs", 12, "cfg", "#[cfg(test)]", "thread_local! {");
  ("src/markdown_render/preferences.rs", 24, "cfg", "#[cfg(test)]", "RENDERING.set(rendering);");
  ("src/markdown_render/preferences.rs", 35, "cfg", "#[cfg(test)]", "{");
  ("src/markdown_render/preferences.rs", 41, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/markdown_render/preferences.rs", 42, "path", "#[path = \"preferences_tests.rs\"]", "mod tests;");
  ("src/markdown_render/preferences.rs", 69, "cfg", "#[cfg(test)]", "thread_local! {");
  ("src/markdown_render/preferences.rs", 77, "cfg", "#[cfg(test)]", "DOCUMENT_LINKS.set(mode);");
  ("src/markdown_render/preferences.rs", 113, "cfg", "#[cfg(test)]", "{");
  ("src/markdown_render/preferences_tests.rs", 14, "test", "#[test]", "fn sandbox_links_are_documents_only_in_the_cloud_reader() {");
  ("src/markdown_render/preferences_tests.rs", 62, "test", "#[test]", "fn disabled_renderers_preserve_source_independently() {");
  ("src/markdown_render/preferences_tests.rs", 109, "test", "#[test]", "fn disabled_mermaid_keeps_unsupported_source_without_notice() {");
  ("src/markdown_render/preferences_tests.rs", 124, "test", "#[test]", "fn disabled_tables_keep_markdown_fences_and_cell_markup() {");
  ("src/markdown_render/task_list_tests.rs", 9, "test", "#[test]", "fn lists_preserve_layout() {");
  ("src/markdown_render/task_list_tests.rs", 45, "test", "#[test]", "fn recovered_tasks_keep_copy_prefixes_and_streaming_boundary() {");
  ("src/markdown_render/web_links.rs", 91, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/markdown_render/web_links.rs", 92, "path", "#[path = \"web_links_tests.rs\"]", "mod tests;");
  ("src/markdown_render/web_links_tests.rs", 22, "test", "#[test]", "fn bare_urls_are_styled_without_coloring_surrounding_prose() {");
  ("src/markdown_render/web_links_tests.rs", 43, "test", "#[test]", "fn bare_link_styling_preserves_tabs_and_unicode() {");
  ("src/markdown_render/web_links_tests.rs", 62, "test", "#[test]", "fn bare_urls_keep_link_style_when_wrapped_in_tables() {");
  ("src/markdown_render/web_links_tests.rs", 94, "test", "#[test]", "fn supporting_terminals_render_only_the_styled_label_and_keep_its_target() {");
  ("src/markdown_render/web_links_tests.rs", 154, "test", "#[test]", "fn unknown_terminals_and_multiplexers_keep_visible_destinations() {");
  ("src/markdown_render/web_links_tests.rs", 183, "test", "#[test]", "fn label_only_policy_keeps_non_web_links_and_literal_urls_unchanged() {");
  ("src/markdown_render/web_links_tests.rs", 192, "test", "#[test]", "fn empty_web_link_labels_keep_a_visible_destination() {");
  ("src/markdown_render/web_links_tests.rs", 206, "test", "#[test]", "fn empty_reader_local_links_keep_a_visible_destination() {");
  ("src/markdown_render/web_links_tests.rs", 235, "test", "#[test]", "fn label_only_web_links_keep_targets_after_prose_and_table_wrapping() {");
  ("src/markdown_render/web_links_tests.rs", 266, "test", "#[test]", "fn streaming_and_full_render_agree_with_label_only_links() {");
  ("src/markdown_render/web_links_tests.rs", 291, "test", "#[test]", "fn label_only_and_fallback_presentations_snapshot() {");
  ("src/markdown_render.rs", 114, "cfg", "#[cfg(test)]", "mod list_spacing_tests;");
  ("src/markdown_render.rs", 115, "path", "#[path = \"markdown_render/list_spacing_tests.rs\"]", "mod list_spacing_tests;");
  ("src/markdown_render.rs", 117, "cfg", "#[cfg(test)]", "mod task_list_tests;");
  ("src/markdown_render.rs", 118, "path", "#[path = \"markdown_render/task_list_tests.rs\"]", "mod task_list_tests;");
  ("src/markdown_render.rs", 124, "cfg", "#[cfg(test)]", "pub(crate) fn question_math_ranges(input: &str, options: Options) -> Vec<Range<usize>> {");
  ("src/markdown_render.rs", 3056, "cfg", "#[cfg(test)]", "mod markdown_render_tests {");
  ("src/markdown_render.rs", 3061, "cfg", "#[cfg(test)]", "mod tests {");
  ("src/markdown_render.rs", 3079, "test", "#[test]", "fn wraps_plain_text_when_width_provided() {");
  ("src/markdown_render.rs", 3094, "test", "#[test]", "fn wraps_list_items_preserving_indent() {");
  ("src/markdown_render.rs", 3105, "test", "#[test]", "fn wraps_nested_lists() {");
  ("src/markdown_render.rs", 3124, "test", "#[test]", "fn wraps_ordered_lists() {");
  ("src/markdown_render.rs", 3140, "test", "#[test]", "fn wraps_blockquotes() {");
  ("src/markdown_render.rs", 3166, "test", "#[test]", "fn wraps_blockquotes_inside_lists() {");
  ("src/markdown_render.rs", 3181, "test", "#[test]", "fn wraps_list_items_containing_blockquotes() {");
  ("src/markdown_render.rs", 3196, "test", "#[test]", "fn does_not_wrap_code_blocks() {");
  ("src/markdown_render.rs", 3207, "test", "#[test]", "fn does_not_split_long_url_like_token_without_scheme() {");
  ("src/markdown_render.rs", 3221, "test", "#[test]", "fn fenced_code_info_string_with_metadata_highlights() {");
  ("src/markdown_render.rs", 3247, "test", "#[test]", "fn crlf_code_block_no_extra_blank_lines() {");
  ("src/markdown_render.rs", 3262, "test", "#[test]", "fn wrap_cell_preserves_hard_break_lines() {");
  ("src/markdown_render.rs", 3293, "test", "#[test]", "fn blank_table_continuations_do_not_repeat_the_first_cell() {");
  ("src/markdown_render.rs", 3337, "test", "#[test]", "fn column_classification_narrative_by_word_count() {");
  ("src/markdown_render.rs", 3351, "test", "#[test]", "fn column_classification_token_heavy_by_url_like_tokens() {");
  ("src/markdown_render.rs", 3362, "test", "#[test]", "fn column_classification_token_heavy_for_local_path_lists() {");
  ("src/markdown_render.rs", 3377, "test", "#[test]", "fn column_classification_compact_all_short() {");
  ("src/markdown_render.rs", 3390, "test", "#[test]", "fn preferred_floor_narrative_retains_readable_width() {");
  ("src/markdown_render.rs", 3409, "test", "#[test]", "fn preferred_floor_token_heavy_retains_readable_width() {");
  ("src/markdown_render.rs", 3420, "test", "#[test]", "fn preferred_floor_compact_uses_body_token() {");
  ("src/markdown_render.rs", 3443, "test", "#[test]", "fn bulk_column_shrink_matches_one_cell_at_a_time() {");
  ("src/markdown_render.rs", 3518, "test", "#[test]", "fn column_widths_bulk_shrink_large_token_heavy_column() {");
  ("src/markdown_render.rs", 3543, "test", "#[test]", "fn spillover_detects_single_cell_row() {");
  ("src/markdown_render.rs", 3552, "test", "#[test]", "fn spillover_keeps_single_cell_row_with_table_pipe_syntax() {");
  ("src/markdown_render.rs", 3561, "test", "#[test]", "fn spillover_detects_html_content() {");
  ("src/markdown_render.rs", 3575, "test", "#[test]", "fn spillover_detects_label_followed_by_html() {");
  ("src/markdown_render.rs", 3589, "test", "#[test]", "fn spillover_detects_trailing_html_label() {");
  ("src/markdown_render.rs", 3599, "test", "#[test]", "fn spillover_keeps_normal_multi_cell_row() {");
  ("src/markdown_render.rs", 3609, "test", "#[test]", "fn spillover_keeps_label_when_next_is_not_html() {");
  ("src/markdown_render.rs", 3623, "test", "#[test]", "fn annotates_explicit_web_link_label_and_visible_destination() {");
  ("src/markdown_render.rs", 3643, "test", "#[test]", "fn wrapped_table_url_fragments_keep_complete_web_destination() {");
  ("src/markdown_render.rs", 3668, "test", "#[test]", "fn table_widths_count_halfwidth_sound_marks() {");
  ("src/markdown_render.rs", 3675, "test", "#[test]", "fn key_value_table_keeps_web_annotations() {");
  ("src/markdown_render.rs", 3695, "test", "#[test]", "fn does_not_annotate_code_or_non_web_markdown_links() {");
  ("src/markdown_render.rs", 3707, "test", "#[test]", "fn pipe_table_fallback_keeps_web_annotations() {");
  ("src/markdown_render_tests.rs", 35, "test", "#[test]", "fn bare_url_with_tilde_keeps_complete_hyperlink() {");
  ("src/markdown_render_tests.rs", 64, "test", "#[test]", "fn table_url_with_tilde_keeps_complete_hyperlink() {");
  ("src/markdown_render_tests.rs", 83, "test", "#[test]", "fn links_keep_their_columns_after_styled_fragments() {");
  ("src/markdown_render_tests.rs", 108, "test", "#[test]", "fn merged_text_events_preserve_entity_decoding() {");
  ("src/markdown_render_tests.rs", 144, "test", "#[test]", "fn empty() {");
  ("src/markdown_render_tests.rs", 149, "test", "#[test]", "fn paragraph_single() {");
  ("src/markdown_render_tests.rs", 157, "test", "#[test]", "fn paragraph_soft_break() {");
  ("src/markdown_render_tests.rs", 165, "test", "#[test]", "fn paragraph_multiple() {");
  ("src/markdown_render_tests.rs", 173, "test", "#[test]", "fn headings() {");
  ("src/markdown_render_tests.rs", 194, "test", "#[test]", "fn blockquote_single() {");
  ("src/markdown_render_tests.rs", 202, "test", "#[test]", "fn blockquote_soft_break() {");
  ("src/markdown_render_tests.rs", 225, "test", "#[test]", "fn blockquote_multiple_with_break() {");
  ("src/markdown_render_tests.rs", 237, "test", "#[test]", "fn blockquote_three_paragraphs_short_lines() {");
  ("src/markdown_render_tests.rs", 252, "test", "#[test]", "fn blockquote_nested_two_levels() {");
  ("src/markdown_render_tests.rs", 265, "test", "#[test]", "fn blockquote_with_list_items() {");
  ("src/markdown_render_tests.rs", 277, "test", "#[test]", "fn blockquote_with_ordered_list() {");
  ("src/markdown_render_tests.rs", 299, "test", "#[test]", "fn blockquote_list_then_nested_blockquote() {");
  ("src/markdown_render_tests.rs", 311, "test", "#[test]", "fn list_item_with_inline_blockquote_on_same_line() {");
  ("src/markdown_render_tests.rs", 322, "test", "#[test]", "fn blockquote_surrounded_by_blank_lines() {");
  ("src/markdown_render_tests.rs", 348, "test", "#[test]", "fn blockquote_in_ordered_list_on_next_line() {");
  ("src/markdown_render_tests.rs", 367, "test", "#[test]", "fn blockquote_in_unordered_list_on_next_line() {");
  ("src/markdown_render_tests.rs", 386, "test", "#[test]", "fn blockquote_two_paragraphs_inside_ordered_list_has_blank_line() {");
  ("src/markdown_render_tests.rs", 412, "test", "#[test]", "fn blockquote_inside_nested_list() {");
  ("src/markdown_render_tests.rs", 429, "test", "#[test]", "fn list_item_text_then_blockquote() {");
  ("src/markdown_render_tests.rs", 446, "test", "#[test]", "fn list_item_blockquote_then_text() {");
  ("src/markdown_render_tests.rs", 463, "test", "#[test]", "fn list_item_text_blockquote_text() {");
  ("src/markdown_render_tests.rs", 480, "test", "#[test]", "fn blockquote_with_heading_and_paragraph() {");
  ("src/markdown_render_tests.rs", 505, "test", "#[test]", "fn blockquote_heading_inherits_heading_style() {");
  ("src/markdown_render_tests.rs", 524, "test", "#[test]", "fn blockquote_with_code_block() {");
  ("src/markdown_render_tests.rs", 541, "test", "#[test]", "fn blockquote_with_multiline_code_block() {");
  ("src/markdown_render_tests.rs", 558, "test", "#[test]", "fn nested_blockquote_with_inline_and_fenced_code() {");
  ("src/markdown_render_tests.rs", 601, "test", "#[test]", "fn list_unordered_single() {");
  ("src/markdown_render_tests.rs", 609, "test", "#[test]", "fn list_unordered_multiple() {");
  ("src/markdown_render_tests.rs", 620, "test", "#[test]", "fn list_ordered() {");
  ("src/markdown_render_tests.rs", 630, "test", "#[test]", "fn empty_list_items_keep_their_markers() {");
  ("src/markdown_render_tests.rs", 637, "test", "#[test]", "fn list_nested() {");
  ("src/markdown_render_tests.rs", 648, "test", "#[test]", "fn ordered_list_markers_use_terminal_palette_snapshot() {");
  ("src/markdown_render_tests.rs", 656, "test", "#[test]", "fn list_ordered_custom_start() {");
  ("src/markdown_render_tests.rs", 666, "test", "#[test]", "fn nested_unordered_in_ordered() {");
  ("src/markdown_render_tests.rs", 681, "test", "#[test]", "fn nested_ordered_in_unordered() {");
  ("src/markdown_render_tests.rs", 696, "test", "#[test]", "fn loose_list_item_multiple_paragraphs() {");
  ("src/markdown_render_tests.rs", 710, "test", "#[test]", "fn tight_item_with_soft_break() {");
  ("src/markdown_render_tests.rs", 722, "test", "#[test]", "fn deeply_nested_mixed_three_levels() {");
  ("src/markdown_render_tests.rs", 737, "test", "#[test]", "fn loose_items_due_to_blank_line_between_items() {");
  ("src/markdown_render_tests.rs", 748, "test", "#[test]", "fn mixed_tight_then_loose_in_one_list() {");
  ("src/markdown_render_tests.rs", 759, "test", "#[test]", "fn ordered_item_with_indented_continuation_is_tight() {");
  ("src/markdown_render_tests.rs", 770, "test", "#[test]", "fn inline_code() {");
  ("src/markdown_render_tests.rs", 850, "test", "#[test]", "fn markdown_colors_avoid_the_quote_foreground() {");
  ("src/markdown_render_tests.rs", 886, "test", "#[test]", "fn markdown_colors_distinguish_code_from_default_black_on_gray() {");
  ("src/markdown_render_tests.rs", 898, "test", "#[test]", "fn markdown_colors_keep_inline_code_readable_on_a_matching_background() {");
  ("src/markdown_render_tests.rs", 915, "test", "#[test]", "fn markdown_colors_keep_inline_emphasis_across_wrapping() {");
  ("src/markdown_render_tests.rs", 926, "test", "#[test]", "fn markdown_colors_in_live_replies_and_history() {");
  ("src/markdown_render_tests.rs", 982, "test", "#[test]", "fn markdown_colors_keep_shared_styles_across_stream_ticks() {");
  ("src/markdown_render_tests.rs", 998, "test", "#[test]", "fn markdown_colors_skip_code_blocks_and_keep_inline_cues_after_them() {");
  ("src/markdown_render_tests.rs", 1043, "test", "#[test]", "fn inline_code_and_file_paths_follow_syntax_theme() {");
  ("src/markdown_render_tests.rs", 1109, "test", "#[test]", "fn strong() {");
  ("src/markdown_render_tests.rs", 1118, "test", "#[test]", "fn emphasis() {");
  ("src/markdown_render_tests.rs", 1127, "test", "#[test]", "fn strikethrough() {");
  ("src/markdown_render_tests.rs", 1135, "test", "#[test]", "fn strong_emphasis() {");
  ("src/markdown_render_tests.rs", 1146, "test", "#[test]", "fn link() {");
  ("src/markdown_render_tests.rs", 1159, "test", "#[test]", "fn web_link_labels_use_link_style_and_preserve_inline_formatting() {");
  ("src/markdown_render_tests.rs", 1187, "test", "#[test]", "fn web_link_labels_keep_link_style_in_wrapped_prose_and_tables() {");
  ("src/markdown_render_tests.rs", 1217, "test", "#[test]", "fn web_link_labels_have_a_visible_underline_snapshot() {");
  ("src/markdown_render_tests.rs", 1225, "test", "#[test]", "fn file_link_preserves_label_and_decodes_fallback_destination() {");
  ("src/markdown_render_tests.rs", 1243, "test", "#[test]", "fn file_link_keeps_descriptive_label_and_target() {");
  ("src/markdown_render_tests.rs", 1278, "test", "#[test]", "fn file_link_preserves_tilde_and_absolute_destinations() {");
  ("src/markdown_render_tests.rs", 1292, "test", "#[test]", "fn file_link_preserves_path_labels_and_formats_destinations() {");
  ("src/markdown_render_tests.rs", 1347, "test", "#[test]", "fn file_link_decodes_percent_encoded_bare_path_destination() {");
  ("src/markdown_render_tests.rs", 1365, "test", "#[test]", "fn file_link_preserves_labels_with_invalid_percent_encoding() {");
  ("src/markdown_render_tests.rs", 1374, "test", "#[test]", "fn file_link_preserves_directory_labels_and_destinations() {");
  ("src/markdown_render_tests.rs", 1383, "test", "#[test]", "fn file_link_keeps_unrelated_relative_label_with_matching_suffix() {");
  ("src/markdown_render_tests.rs", 1397, "test", "#[test]", "fn file_link_preserves_the_label_and_formats_the_target_location() {");
  ]

(* ---- attribute effect semantics for this chunk ---- *)

let count_head head =
  List.length
    (List.filter (fun (_, _, h, _, _) -> h = head) embodied_entries)

(* Test harness: 523 plain #[test] versus 48
   #[tokio::test] (47 bare, one start_paused, no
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

(* cfg gates: 83 cfg(test) of which 6 inner #![cfg(test)]
   file gates, plus windows 4, unix 3 and the linux /
   linux-macos platform gates. *)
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

(* Path redirects: the ide-context, image, inline
   visualization, keymap and markdown test-module tables,
   ending at the markdown task-list tests. *)
let path_redirects =
  List.filter_map
    (fun (_, _, head, attr, _) ->
      if head <> "path" then None
      else
        match A.classify attr with
        | A.Path_redirect p -> Some p
        | _ -> None)
    embodied_entries

(* The single cfg_attr gate: the test-gated Clone derive
   on the runtime keymap data. *)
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
   app/recap_history.rs recent_exchanges trims each cell's
   joined raw lines with Rust str::trim (Unicode
   White_Space) and skips the cell when empty after
   trimming; Codex_welcome_provider_recap_resume_
   backtrack_surface.recent_exchanges trimmed with OCaml
   String.trim (ASCII whitespace only), so an NBSP-only
   cell was kept as an exchange and NBSP /
   ideographic-space padding survived. *)
let attribute_ide_context_markdown_render_pin =
  List.length embodied_entries = 700
  && count_head "test" = 523 && count_head "cfg" = 92
  && count_head "tokio::test" = 48
  && count_head "path" = 36 && count_head "cfg_attr" = 1
  && List.for_all
       (fun (_, _, _, attr, _) ->
         match A.classify attr with
         | A.Other_attribute _ -> false
         | _ -> true)
       embodied_entries
  && List.length harness_kinds = 571
  && List.length
       (List.filter (fun k -> k = "test") harness_kinds)
     = 523
  && List.length
       (List.filter (fun k -> k = "tokio::test") harness_kinds)
     = 48
  && tokio_runtime_args = [ "start_paused = true" ]
  && List.length harness_fn_names = 571
  && List.hd harness_fn_names
     = "fetch_ide_context_does_not_fall_back_after_primary_protocol_error"
  && List.nth harness_fn_names 570
     = "file_link_preserves_the_label_and_formats_the_target_location"
  && List.length cfg_gate_exprs = 92
  && count_cfg_expr "test" = 83
  && count_cfg_expr "windows" = 4
  && count_cfg_expr "unix" = 3
  && count_cfg_expr
       "any(target_os = \"linux\", target_os = \"macos\")"
     = 1
  && count_cfg_expr "target_os = \"linux\"" = 1
  && inner_cfg_count = 6
  && List.length path_redirects = 36
  && List.hd path_redirects = "windows_pipe_tests.rs"
  && List.nth path_redirects 35
     = "markdown_render/task_list_tests.rs"
  && cfg_attr_gates = [ ("test", "derive(Clone)") ]
  && Codex_welcome_provider_recap_resume_backtrack_surface
     .recent_exchanges [ ("UserHistoryCell", "\194\160") ]
     = []
  && Codex_welcome_provider_recap_resume_backtrack_surface
     .recent_exchanges
       [ ("UserHistoryCell",
          "\227\128\128hello\227\128\128") ]
     = [ { Codex_welcome_provider_recap_resume_backtrack_surface
           .ex_user = "hello";
           ex_assistant = "" } ]
  && Codex_welcome_provider_recap_resume_backtrack_surface
     .recent_exchanges [ ("UserHistoryCell", "  hello  ") ]
     = [ { Codex_welcome_provider_recap_resume_backtrack_surface
           .ex_user = "hello";
           ex_assistant = "" } ]
