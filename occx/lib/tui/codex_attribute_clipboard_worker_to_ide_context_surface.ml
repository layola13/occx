(* Attribute semantics surface: fourteenth embodied chunk
   of the attribute-occurrence census (completeness
   deepening round fifty-two).  Upstream codex-rs/tui at
   52baeae.  This chunk continues the test-harness /
   test-gate layer with the next 700 occurrences in path
   order after round fifty-one's
   clipboard_copy/worker.rs:580 #[cfg(test)]
   (clipboard_copy/worker.rs:581 #[path] ..
   ide_context/ipc.rs:1081 #[test]; test 473, cfg 114,
   tokio::test 66, path 45, cfg_attr 2), exhausting the
   copy_export_picker_tests_to_daybreak residual module
   (185 -> 0) and taking the first 515 entries of the
   daybreak_to_markdown_render module (1,106 -> 591).
   Each entry carries source, line, head, full attribute
   text (whitespace-collapsed) and target line, moved
   verbatim out of the codex_attribute_residual_*
   registry.  The effect classifier in
   codex_attribute_activation_to_app_event_surface gives
   every embodied attribute its semantic effect
   (Test_harness with tokio runtime arguments, Cfg_gate,
   Path_redirect, Cfg_attr_gate).
   ococ overlap: registry only, no replacement. *)

module A = Codex_attribute_activation_to_app_event_surface

type entry = string * int * string * string * string

let embodied_entries : entry list =
  [
  ("src/clipboard_copy/worker.rs", 581, "path", "#[path = \"worker_tests.rs\"]", "mod tests;");
  ("src/clipboard_copy/worker_tests.rs", 16, "tokio::test", "#[tokio::test]", "async fn test_tuis_paste_their_own_clipboard_and_primary_selections() {");
  ("src/clipboard_copy/worker_tests.rs", 50, "tokio::test", "#[tokio::test(start_paused = true)]", "async fn cloud_config_completion_does_not_wait_for_the_clipboard() {");
  ("src/clipboard_copy/worker_tests.rs", 95, "tokio::test", "#[tokio::test]", "async fn blocked_copy_allows_overlay_exit_rejects_backlog_and_wakes_completion() {");
  ("src/clipboard_copy/worker_tests.rs", 210, "test", "#[test]", "fn dropping_worker_does_not_wait_for_blocked_backend() {");
  ("src/clipboard_copy/worker_tests.rs", 245, "tokio::test", "#[tokio::test]", "async fn expired_setup_discards_delivery_and_keeps_worker_busy_until_it_returns() {");
  ("src/clipboard_copy/worker_tests.rs", 319, "test", "#[test]", "fn drop_waits_for_response_channel_disconnect() {");
  ("src/clipboard_copy/worker_tests.rs", 349, "test", "#[test]", "fn delivery_claim_cannot_be_abandoned() {");
  ("src/clipboard_copy/worker_tests.rs", 368, "tokio::test", "#[tokio::test]", "async fn right_click_paste_uses_normal_input_and_discards_stale_reads() {");
  ("src/clipboard_copy/worker_tests.rs", 585, "test", "#[test]", "fn expired_text_read_rejects_backlog_and_discards_late_completion() {");
  ("src/clipboard_copy/worker_tests.rs", 637, "tokio::test", "#[tokio::test(start_paused = true)]", "async fn cloud_handoff_keeps_an_owned_clipboard_read_until_completion_or_input() {");
  ("src/clipboard_copy/worker_tests.rs", 735, "test", "#[test]", "fn latest_primary_is_published_before_read_but_does_not_preempt_explicit_copy() {");
  ("src/clipboard_copy/worker_tests.rs", 819, "test", "#[test]", "fn cancelling_owners_after_poll_drops_deferred_work_without_releasing_worker_early() {");
  ("src/clipboard_copy/wsl.rs", 252, "cfg", "#[cfg(all(test, unix))]", "mod tests;");
  ("src/clipboard_copy/wsl.rs", 253, "path", "#[path = \"wsl_tests.rs\"]", "mod tests;");
  ("src/clipboard_copy/wsl_tests.rs", 1, "cfg", "#![cfg(test)]", "use super::write_command;");
  ("src/clipboard_copy/wsl_tests.rs", 8, "tokio::test", "#[tokio::test]", "async fn installed_adapter_receives_compatible_command_and_never_copies_expired_work() {");
  ("src/clipboard_copy/wsl_tests.rs", 78, "tokio::test", "#[tokio::test]", "async fn stalled_input_and_stalled_exit_are_reaped_before_returning() {");
  ("src/clipboard_copy.rs", 160, "cfg", "#[cfg(test)]", "pub(crate) fn test() -> Self {");
  ("src/clipboard_copy.rs", 360, "cfg", "#[cfg(test)]", "mod tests {");
  ("src/clipboard_copy.rs", 405, "test", "#[test]", "fn osc52_encoding_roundtrips() {");
  ("src/clipboard_copy.rs", 419, "test", "#[test]", "fn osc52_rejects_payload_larger_than_limit() {");
  ("src/clipboard_copy.rs", 431, "test", "#[test]", "fn osc52_wraps_tmux_passthrough() {");
  ("src/clipboard_copy.rs", 439, "test", "#[test]", "fn write_osc52_to_writer_emits_sequence_verbatim() {");
  ("src/clipboard_copy.rs", 447, "test", "#[test]", "fn ssh_on_wsl_with_forwarded_x11_uses_native_clipboard() {");
  ("src/clipboard_copy.rs", 465, "test", "#[test]", "fn ssh_on_wsl_attempts_windows_and_osc52() {");
  ("src/clipboard_copy.rs", 501, "test", "#[test]", "fn ssh_reports_failure_when_all_backends_fail() {");
  ("src/clipboard_copy.rs", 542, "test", "#[test]", "fn ssh_on_wsl_inside_tmux_attempts_windows_and_tmux() {");
  ("src/clipboard_copy.rs", 577, "test", "#[test]", "fn ssh_inside_tmux_falls_back_to_osc52_when_tmux_copy_fails() {");
  ("src/clipboard_copy.rs", 612, "test", "#[test]", "fn ssh_inside_tmux_reports_tmux_and_osc52_errors_when_both_fail() {");
  ("src/clipboard_copy.rs", 630, "test", "#[test]", "fn local_uses_native_clipboard_first() {");
  ("src/clipboard_copy.rs", 660, "test", "#[test]", "fn local_copy_offers_html_only_for_markdown() {");
  ("src/clipboard_copy.rs", 693, "test", "#[test]", "fn local_non_wsl_falls_back_to_osc52_when_native_fails() {");
  ("src/clipboard_copy.rs", 724, "test", "#[test]", "fn local_tmux_fallback_prefers_tmux_when_native_fails() {");
  ("src/clipboard_copy.rs", 762, "test", "#[test]", "fn local_wsl_uses_windows_and_skips_osc52_on_success() {");
  ("src/clipboard_copy.rs", 792, "test", "#[test]", "fn local_wsl_falls_back_to_osc52_when_powershell_fails() {");
  ("src/clipboard_copy.rs", 822, "test", "#[test]", "fn local_reports_both_errors_when_native_and_osc52_fail() {");
  ("src/clipboard_copy.rs", 858, "test", "#[test]", "fn local_wsl_reports_windows_and_osc52_errors_when_all_fail() {");
  ("src/clipboard_copy.rs", 895, "cfg", "#[cfg(test)]", "mod routing_tests;");
  ("src/clipboard_copy.rs", 896, "path", "#[path = \"clipboard_copy/routing_tests.rs\"]", "mod routing_tests;");
  ("src/clipboard_html.rs", 47, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/clipboard_html.rs", 48, "path", "#[path = \"clipboard_html_tests.rs\"]", "mod tests;");
  ("src/clipboard_html_tests.rs", 4, "test", "#[test]", "fn markdown_clipboard_preserves_rich_formatting() {");
  ("src/clipboard_html_tests.rs", 14, "test", "#[test]", "fn markdown_clipboard_preserves_local_link_destinations() {");
  ("src/clipboard_html_tests.rs", 35, "test", "#[test]", "fn markdown_clipboard_images_are_inert() {");
  ("src/clipboard_html_tests.rs", 47, "test", "#[test]", "fn markdown_clipboard_escapes_raw_html_and_rejects_unsafe_destinations() {");
  ("src/clipboard_html_tests.rs", 70, "test", "#[test]", "fn markdown_clipboard_unwraps_table_fences_independent_of_tui_preferences() {");
  ("src/clipboard_paste/macos.rs", 63, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/clipboard_paste/macos.rs", 64, "path", "#[path = \"macos_tests.rs\"]", "mod tests;");
  ("src/clipboard_paste/macos_tests.rs", 1, "cfg", "#![cfg(test)]", "use super::*;");
  ("src/clipboard_paste/macos_tests.rs", 23, "test", "#[test]", "fn tiff_item_precedes_later_png() {");
  ("src/clipboard_paste/macos_tests.rs", 34, "test", "#[test]", "fn jpeg_item_precedes_later_png() {");
  ("src/clipboard_paste/text.rs", 191, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/clipboard_paste/text.rs", 192, "path", "#[path = \"text_tests.rs\"]", "mod tests;");
  ("src/clipboard_paste/text_tests.rs", 5, "test", "#[test]", "fn text_preserves_whitespace_and_rejects_late_or_oversized_reads() {");
  ("src/clipboard_paste/text_tests.rs", 16, "cfg", "#[cfg(unix)]", "async fn command_drains_large_output_and_bounds_waiting() {");
  ("src/clipboard_paste/text_tests.rs", 17, "tokio::test", "#[tokio::test]", "async fn command_drains_large_output_and_bounds_waiting() {");
  ("src/clipboard_paste/windows.rs", 91, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/clipboard_paste/windows.rs", 92, "path", "#[path = \"windows_tests.rs\"]", "mod tests;");
  ("src/clipboard_paste/windows_tests.rs", 1, "cfg", "#![cfg(test)]", "use super::*;");
  ("src/clipboard_paste/windows_tests.rs", 6, "test", "#[test]", "fn dibv5_preserves_pixels_and_respects_allocation_limits() {");
  ("src/clipboard_paste/wsl_image.rs", 55, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/clipboard_paste/wsl_image.rs", 56, "path", "#[path = \"wsl_image_tests.rs\"]", "mod tests;");
  ("src/clipboard_paste/wsl_image_tests.rs", 1, "cfg", "#![cfg(test)]", "use super::*;");
  ("src/clipboard_paste/wsl_image_tests.rs", 7, "tokio::test", "#[tokio::test]", "async fn interrupted_reads_reap_the_provider() {");
  ("src/clipboard_paste/wsl_image_tests.rs", 40, "tokio::test", "#[tokio::test]", "async fn binary_output_is_complete_or_rejected_at_the_limit() {");
  ("src/clipboard_paste.rs", 540, "cfg", "#[cfg(all(test, not(target_os = \"android\")))]", "mod tests;");
  ("src/clipboard_paste.rs", 541, "path", "#[path = \"clipboard_paste_tests.rs\"]", "mod tests;");
  ("src/clipboard_paste.rs", 544, "cfg", "#[cfg(test)]", "mod pasted_search_query_tests {");
  ("src/clipboard_paste.rs", 548, "test", "#[test]", "fn collapses_whitespace() {");
  ("src/clipboard_paste.rs", 557, "cfg", "#[cfg(test)]", "mod pasted_paths_tests {");
  ("src/clipboard_paste.rs", 563, "test", "#[test]", "fn normalize_file_url() {");
  ("src/clipboard_paste.rs", 570, "test", "#[test]", "fn normalize_shell_escaped_single_path() {");
  ("src/clipboard_paste.rs", 577, "test", "#[test]", "fn normalize_simple_quoted_path_fallback() {");
  ("src/clipboard_paste.rs", 584, "test", "#[test]", "fn normalize_single_quoted_unix_path() {");
  ("src/clipboard_paste.rs", 591, "test", "#[test]", "fn normalize_multiple_tokens_returns_none() {");
  ("src/clipboard_paste.rs", 599, "test", "#[test]", "fn pasted_image_format_png_jpeg_unknown() {");
  ("src/clipboard_paste.rs", 623, "test", "#[test]", "fn normalize_windows_paths_with_spaces() {");
  ("src/clipboard_paste.rs", 657, "test", "#[test]", "fn windows_path_fallback_requires_missing_wslpath_and_default_mount() {");
  ("src/clipboard_paste.rs", 684, "test", "#[test]", "fn normalize_unc_windows_path() {");
  ("src/clipboard_paste.rs", 694, "test", "#[test]", "fn pasted_image_format_with_windows_style_paths() {");
  ("src/clipboard_paste_tests.rs", 1, "cfg", "#![cfg(test)]", "use super::clipboard_images;");
  ("src/clipboard_paste_tests.rs", 7, "test", "#[test]", "fn clipboard_images_prefer_all_decodable_files_in_clipboard_order() {");
  ("src/clipboard_paste_tests.rs", 30, "cfg", "#[cfg(windows)]", "fn wsl_helper_handles_bitmap_and_raw_png_without_accessing_the_clipboard() {");
  ("src/clipboard_paste_tests.rs", 31, "test", "#[test]", "fn wsl_helper_handles_bitmap_and_raw_png_without_accessing_the_clipboard() {");
  ("src/clock_format.rs", 196, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/clock_format.rs", 197, "path", "#[path = \"clock_format_tests.rs\"]", "mod tests;");
  ("src/clock_format_tests.rs", 6, "test", "#[test]", "fn time_locale_uses_first_nonempty_setting() {");
  ("src/clock_format_tests.rs", 34, "test", "#[test]", "fn standard_locales_and_unavailable_locales() {");
  ("src/clock_format_tests.rs", 49, "cfg", "#[cfg(not(all(target_os = \"linux\", target_env = \"gnu\")))]", "assert_eq!(detect_time_locale(\"de_DE.UTF-8\"), None);");
  ("src/clock_format_tests.rs", 53, "test", "#[test]", "fn strftime_hour_fields_determine_the_clock() {");
  ("src/clock_format_tests.rs", 77, "test", "#[test]", "fn native_patterns_ignore_literals_and_use_the_first_alternative() {");
  ("src/config_panel/config_panel_tests.rs", 69, "test", "#[test]", "fn config_panel_renders_each_group_at_a_stable_height() {");
  ("src/config_panel/config_panel_tests.rs", 94, "test", "#[test]", "fn effects_picker_groups_animation_settings() {");
  ("src/config_panel/config_panel_tests.rs", 124, "test", "#[test]", "fn deselect_after_copy_requires_effective_copy_on_select() {");
  ("src/config_panel/config_panel_tests.rs", 160, "test", "#[test]", "fn notification_controls_render_dependency_states_and_condition_picker() {");
  ("src/config_panel/config_panel_tests.rs", 204, "test", "#[test]", "fn search_finds_settings_across_groups_and_preserves_the_selected_group() {");
  ("src/config_panel/config_panel_tests.rs", 230, "test", "#[test]", "fn on_demand_search_preserves_printable_list_bindings() {");
  ("src/config_panel/config_panel_tests.rs", 274, "test", "#[test]", "fn search_matches_displayed_values() {");
  ("src/config_panel/config_panel_tests.rs", 295, "test", "#[test]", "fn session_picker_layout_uses_editor_handoff_and_saves_choice() {");
  ("src/config_panel/config_panel_tests.rs", 332, "test", "#[test]", "fn reasoning_summary_picker_saves_explicit_auto() {");
  ("src/config_panel/config_panel_tests.rs", 355, "test", "#[test]", "fn mouse_scroll_speed_picker_preserves_a_custom_value_and_saves_a_preset() {");
  ("src/config_panel/config_panel_tests.rs", 391, "test", "#[test]", "fn copy_on_select_uses_editor_handoff_and_saves_choice() {");
  ("src/config_panel/config_panel_tests.rs", 425, "test", "#[test]", "fn unavailable_right_click_paste_remains_editable() {");
  ("src/config_panel/config_panel_tests.rs", 480, "test", "#[test]", "fn resume_directory_disables_current_without_remote_cwd_override() {");
  ("src/config_panel/config_panel_tests.rs", 508, "test", "#[test]", "fn refresh_preserves_search_and_updates_visible_state() {");
  ("src/config_panel/config_panel_tests.rs", 548, "test", "#[test]", "fn config_panel_wraps_complete_save_error() {");
  ("src/config_panel/config_panel_tests.rs", 564, "test", "#[test]", "fn editor_handoff_blocks_input_until_acknowledged() {");
  ("src/config_panel/mod.rs", 22, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/config_panel/mod.rs", 23, "path", "#[path = \"config_panel_tests.rs\"]", "mod tests;");
  ("src/config_update.rs", 502, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/config_update.rs", 503, "path", "#[path = \"config_update_tests.rs\"]", "mod tests;");
  ("src/config_update_tests.rs", 12, "test", "#[test]", "fn app_scoped_key_path_quotes_dotted_app_ids() {");
  ("src/config_update_tests.rs", 20, "test", "#[test]", "fn trusted_project_edit_targets_project_trust_level() {");
  ("src/config_update_tests.rs", 32, "tokio::test", "#[tokio::test]", "async fn remote_project_trust_guards_thread_start_and_preserves_repository_decisions() -> Result<()>");
  ("src/config_update_tests.rs", 69, "cfg", "#[cfg(unix)]", "{");
  ("src/config_update_tests.rs", 238, "cfg", "#[cfg(windows)]", "let (legacy_key, lookup_cwd) = (key.to_ascii_uppercase(), canonical_project_cwd.clone());");
  ("src/config_update_tests.rs", 240, "cfg", "#[cfg(unix)]", "let (legacy_key, lookup_cwd) = {");
  ("src/config_update_tests.rs", 317, "test", "#[test]", "fn format_config_error_preserves_server_validation_message() {");
  ("src/config_update_tests.rs", 333, "test", "#[test]", "fn effective_defaults_accept_foreign_layer_paths() -> Result<()> {");
  ("src/custom_terminal/tests/cursor_tests.rs", 1, "cfg", "#![cfg(test)]", "use super::*;");
  ("src/custom_terminal/tests/cursor_tests.rs", 7, "test", "#[test]", "fn message_text_survives_a_double_width_bullet() {");
  ("src/custom_terminal/tests/cursor_tests.rs", 43, "test", "#[test]", "fn emoji_redraw_keeps_sidebar_titles_and_resize_guides_in_their_columns() {");
  ("src/custom_terminal/tests/cursor_tests.rs", 81, "test", "#[test]", "fn terminal_draw_keeps_intermediate_cursor_positions_hidden() {");
  ("src/custom_terminal/tests/cursor_tests.rs", 135, "test", "#[test]", "fn terminal_draw_repaints_the_cursor_anchor_only_when_its_style_needs_restoring() {");
  ("src/custom_terminal/tests/cursor_tests.rs", 170, "test", "#[test]", "fn terminal_draw_repairs_styled_anchor_on_cursor_only_frames() {");
  ("src/custom_terminal/tests/cursor_tests.rs", 218, "test", "#[test]", "fn terminal_draw_repairs_owned_wide_hyperlink_after_skipped_glyphs() {");
  ("src/custom_terminal/tests/cursor_tests.rs", 249, "test", "#[test]", "fn terminal_draw_repairs_single_column_without_scrolling() {");
  ("src/custom_terminal/tests/cursor_tests.rs", 283, "test", "#[test]", "fn terminal_draw_omits_cursor_style_without_an_owned_glyph() {");
  ("src/custom_terminal/tests/shading_tests.rs", 1, "cfg", "#![cfg(test)]", "//! Regression coverage for shaded spaces across terminal redraws.");
  ("src/custom_terminal/tests/shading_tests.rs", 8, "test", "#[test]", "fn shaded_spaces_survive_narrowing_a_shaded_row() {");
  ("src/custom_terminal/tests/shading_tests.rs", 37, "test", "#[test]", "fn scrolling_a_shaded_heading_over_a_wide_glyph_repaints_the_exposed_space() {");
  ("src/custom_terminal/tests/shading_tests.rs", 63, "test", "#[test]", "fn wide_overlap_repaints_each_exposed_styled_space() {");
  ("src/custom_terminal/tests/shading_tests.rs", 87, "test", "#[test]", "fn wide_overlap_does_not_repaint_inside_the_next_glyph() {");
  ("src/custom_terminal.rs", 63, "cfg", "#[cfg(test)]", "pub(crate) mod test_support;");
  ("src/custom_terminal.rs", 64, "path", "#[path = \"custom_terminal_test_support.rs\"]", "pub(crate) mod test_support;");
  ("src/custom_terminal.rs", 178, "cfg", "#[cfg(test)]", "screen_size_override: Option<Size>,");
  ("src/custom_terminal.rs", 267, "cfg", "#[cfg(test)]", "screen_size_override: None,");
  ("src/custom_terminal.rs", 272, "cfg", "#[cfg(test)]", "pub(crate) fn with_screen_size_and_cursor_position_for_test(");
  ("src/custom_terminal.rs", 284, "cfg", "#[cfg(test)]", "pub(crate) fn set_screen_size_for_test(&mut self, size: Size) {");
  ("src/custom_terminal.rs", 572, "cfg", "#[cfg(test)]", "let _ =");
  ("src/custom_terminal.rs", 721, "cfg", "#[cfg(test)]", "if let Some(size) = self.screen_size_override {");
  ("src/custom_terminal.rs", 1076, "cfg", "#[cfg(test)]", "mod tests {");
  ("src/custom_terminal.rs", 1094, "path", "#[path = \"cursor_tests.rs\"]", "mod cursor;");
  ("src/custom_terminal.rs", 1096, "path", "#[path = \"shading_tests.rs\"]", "mod shading;");
  ("src/custom_terminal.rs", 1132, "test", "#[test]", "fn transcript_images_survive_unrelated_redraws_and_are_removed_for_overlays() {");
  ("src/custom_terminal.rs", 1220, "test", "#[test]", "fn native_kitty_moves_an_image_without_resending_other_visible_images() {");
  ("src/custom_terminal.rs", 1365, "test", "#[test]", "fn invalidate_viewport_repaints_default_style_spaces_over_stale_terminal_cells() {");
  ("src/custom_terminal.rs", 1407, "tokio::test", "#[tokio::test]", "async fn leaving_alternate_screen_repaints_restored_inline_viewport() {");
  ("src/custom_terminal.rs", 1481, "test", "#[test]", "fn terminal_size_tracks_pty_resizes_and_falls_back_for_non_terminals() -> io::Result<()> {");
  ("src/custom_terminal.rs", 1534, "test", "#[test]", "fn ordinary_redraws_with_known_size_do_not_query_backend_size() {");
  ("src/custom_terminal.rs", 1556, "test", "#[test]", "fn resize_draw_applies_event_dimensions_without_querying_backend_size() {");
  ("src/custom_terminal.rs", 1601, "test", "#[test]", "fn diff_buffers_only_updates_changed_cells_when_row_tails_are_unchanged() {");
  ("src/custom_terminal.rs", 1623, "test", "#[test]", "fn diff_buffers_does_not_emit_clear_to_end_for_full_width_row() {");
  ("src/custom_terminal.rs", 1651, "test", "#[test]", "fn diff_buffers_clear_to_end_starts_after_wide_char() {");
  ("src/custom_terminal.rs", 1681, "test", "#[test]", "fn terminal_draw_coalesces_wrapped_hyperlink_output() {");
  ("src/custom_terminal.rs", 1716, "test", "#[test]", "fn diff_buffers_emits_always_update_cells() {");
  ("src/custom_terminal.rs", 1738, "test", "#[test]", "fn diff_buffers_clears_styled_trailing_cell_replaced_by_forced_width_cell() {");
  ("src/custom_terminal.rs", 1768, "test", "#[test]", "fn terminal_draw_moves_cursor_before_showing_it() {");
  ("src/custom_terminal.rs", 1802, "test", "#[test]", "fn reset_cursor_style_emits_default_user_shape() {");
  ("src/cwd_prompt.rs", 352, "cfg", "#[cfg(test)]", "mod tests {");
  ("src/cwd_prompt.rs", 375, "test", "#[test]", "fn cwd_prompt_snapshot() {");
  ("src/cwd_prompt.rs", 386, "test", "#[test]", "fn cwd_prompt_fork_snapshot() {");
  ("src/cwd_prompt.rs", 404, "test", "#[test]", "fn cwd_prompt_remote_exec_snapshot() {");
  ("src/cwd_prompt.rs", 428, "test", "#[test]", "fn cwd_prompt_remembered_current_snapshot() {");
  ("src/cwd_prompt.rs", 452, "test", "#[test]", "fn cwd_prompt_selects_session_by_default() {");
  ("src/cwd_prompt.rs", 459, "test", "#[test]", "fn cwd_prompt_can_select_current() {");
  ("src/cwd_prompt.rs", 467, "test", "#[test]", "fn narrow_picker_keeps_selected_choice_and_escape_uses_session() {");
  ("src/cwd_prompt.rs", 487, "test", "#[test]", "fn cwd_prompt_omits_unusable_remembered_current_choice() {");
  ("src/cwd_prompt.rs", 504, "test", "#[test]", "fn cwd_prompt_ctrl_c_exits_instead_of_selecting() {");
  ("src/cwd_prompt.rs", 512, "tokio::test", "#[tokio::test]", "async fn cwd_prompt_remembered_choices_select_and_persist_matching_directory() -> Result<()> {");
  ("src/cwd_prompt.rs", 563, "tokio::test", "#[tokio::test]", "async fn cwd_prompt_persistence_failure_snapshot() -> Result<()> {");
  ("src/daemon_recovery.rs", 213, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/daemon_recovery.rs", 214, "path", "#[path = \"daemon_recovery_tests.rs\"]", "mod tests;");
  ("src/daemon_recovery_tests.rs", 10, "test", "#[test]", "fn daemon_recovery_requires_explicit_restart_and_defaults_to_cancel() {");
  ("src/daemon_startup_tests.rs", 8, "test", "#[test]", "fn feature_overrides_allow_daemon_without_allowing_arbitrary_config() {");
  ("src/daemon_startup_tests.rs", 50, "tokio::test", "#[tokio::test]", "async fn daemon_launch_telemetry_counts_one_failure_without_exposing_unknown_os_codes() {");
  ("src/daemon_startup_tests.rs", 87, "test", "#[test]", "fn daemon_launch_telemetry_records_once_on_connection_update_or_early_return() {");
  ("src/daemon_startup_tests.rs", 107, "tokio::test", "#[tokio::test]", "async fn daemon_feature_compatibility_respects_required_and_optional_attachment()");
  ("src/daemon_startup_tests.rs", 287, "cfg", "#[cfg(windows)]", "async fn daemon_connection_rejects_unprotected_socket_before_handshake() -> color_eyre::Result<()> {");
  ("src/daemon_startup_tests.rs", 288, "tokio::test", "#[tokio::test]", "async fn daemon_connection_rejects_unprotected_socket_before_handshake() -> color_eyre::Result<()> {");
  ("src/daemon_startup_tests.rs", 306, "tokio::test", "#[tokio::test]", "async fn daemon_startup_falls_back_only_for_implicit_endpoints() -> color_eyre::Result<()> {");
  ("src/daemon_startup_tests.rs", 390, "test", "#[test]", "fn daemon_eligibility_preserves_launch_options_and_explains_exclusions() {");
  ("src/daemon_startup_tests.rs", 484, "test", "#[test]", "fn daemon_exclusion_warning_snapshot() {");
  ("src/daybreak.rs", 149, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/daybreak.rs", 150, "path", "#[path = \"daybreak_tests.rs\"]", "mod tests;");
  ("src/daybreak_tests.rs", 5, "test", "#[test]", "fn turn_program_uses_catalog_and_preserves_legacy_models() {");
  ("src/daybreak_tests.rs", 69, "test", "#[test]", "fn side_chats_never_request_daybreak() {");
  ("src/daybreak_tests.rs", 92, "test", "#[test]", "fn automatic_turns_respect_required_programs_but_never_override_off() {");
  ("src/daybreak_tests.rs", 113, "test", "#[test]", "fn refusal_guidance_uses_the_model_catalog() {");
  ("src/debug_config.rs", 669, "cfg", "#[cfg(test)]", "mod tests {");
  ("src/debug_config.rs", 717, "tokio::test", "#[tokio::test]", "async fn debug_config_output_lists_agents_fields() {");
  ("src/debug_config.rs", 778, "test", "#[test]", "fn debug_config_output_lists_all_layers_including_disabled() {");
  ("src/debug_config.rs", 819, "test", "#[test]", "fn debug_config_output_lists_requirement_sources() {");
  ("src/debug_config.rs", 1099, "test", "#[test]", "fn debug_config_output_filters_sandbox_modes_blocked_by_deny_read_requirements() {");
  ("src/debug_config.rs", 1186, "test", "#[test]", "fn debug_config_output_lists_approvals_reviewer_as_requirement() {");
  ("src/debug_config.rs", 1209, "test", "#[test]", "fn debug_config_output_formats_unix_socket_permissions() {");
  ("src/debug_config.rs", 1244, "test", "#[test]", "fn debug_config_network_requirement_surfaces() {");
  ("src/debug_config.rs", 1272, "test", "#[test]", "fn debug_config_output_lists_session_flag_key_value_pairs() {");
  ("src/debug_config.rs", 1302, "test", "#[test]", "fn debug_config_output_shows_legacy_mdm_layer_value() {");
  ("src/debug_config.rs", 1336, "test", "#[test]", "fn debug_config_output_shows_enterprise_managed_layer_value() {");
  ("src/debug_config.rs", 1374, "test", "#[test]", "fn debug_config_output_normalizes_empty_web_search_mode_list() {");
  ("src/debug_config.rs", 1423, "test", "#[test]", "fn debug_config_output_lists_managed_hooks_requirement() {");
  ("src/debug_config.rs", 1472, "test", "#[test]", "fn session_all_proxy_url_uses_socks_when_enabled() {");
  ("src/debug_config.rs", 1484, "test", "#[test]", "fn session_all_proxy_url_uses_http_when_socks_disabled() {");
  ("src/device_login.rs", 206, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/device_login.rs", 207, "path", "#[path = \"device_login_tests.rs\"]", "mod tests;");
  ("src/device_login_tests.rs", 1, "cfg", "#![cfg(test)]", "//! Exercise gateway sign-in over the app-server protocol and snapshot the device prompt.");
  ("src/device_login_tests.rs", 17, "test", "#[test]", "fn device_prompt_shows_where_to_enter_the_code_and_how_to_cancel() {");
  ("src/device_login_tests.rs", 38, "tokio::test", "#[tokio::test]", "async fn login_success_is_not_lost_while_waiting_for_the_device_code() -> color_eyre::Result<()> {");
  ("src/device_login_tests.rs", 77, "tokio::test", "#[tokio::test]", "async fn losing_the_connection_during_device_login_explains_how_to_recover()");
  ("src/device_login_tests.rs", 98, "tokio::test", "#[tokio::test]", "async fn selecting_openai_skips_gateway_sign_in() -> color_eyre::Result<()> {");
  ("src/device_login_tests.rs", 128, "tokio::test", "#[tokio::test]", "async fn legacy_servers_skip_device_login_but_current_servers_report_read_errors()");
  ("src/device_login_tests.rs", 157, "tokio::test", "#[tokio::test]", "async fn resuming_a_running_thread_signs_in_to_its_saved_gateway() -> color_eyre::Result<()> {");
  ("src/diff_render.rs", 1259, "cfg", "#[cfg(test)]", "mod tests {");
  ("src/diff_render.rs", 1276, "test", "#[test]", "fn syntax_colors_follow_the_actual_diff_background() {");
  ("src/diff_render.rs", 1331, "test", "#[test]", "fn ansi16_add_style_uses_foreground_only() {");
  ("src/diff_render.rs", 1342, "test", "#[test]", "fn ansi16_del_style_uses_foreground_only() {");
  ("src/diff_render.rs", 1353, "test", "#[test]", "fn ansi16_sign_styles_use_foreground_only() {");
  ("src/diff_render.rs", 1503, "test", "#[test]", "fn display_path_prefers_cwd_without_git_repo() {");
  ("src/diff_render.rs", 1523, "test", "#[test]", "fn ui_snapshot_wrap_behavior_insert() {");
  ("src/diff_render.rs", 1547, "test", "#[test]", "fn ui_snapshot_apply_update_block() {");
  ("src/diff_render.rs", 1572, "test", "#[test]", "fn ui_snapshot_apply_update_with_rename_block() {");
  ("src/diff_render.rs", 1597, "test", "#[test]", "fn ui_snapshot_apply_multiple_files_block() {");
  ("src/diff_render.rs", 1630, "test", "#[test]", "fn ui_snapshot_apply_add_block() {");
  ("src/diff_render.rs", 1656, "test", "#[test]", "fn ui_snapshot_apply_delete_block() {");
  ("src/diff_render.rs", 1675, "test", "#[test]", "fn ui_snapshot_apply_update_block_wraps_long_lines() {");
  ("src/diff_render.rs", 1702, "test", "#[test]", "fn ui_snapshot_apply_update_block_wraps_long_lines_text() {");
  ("src/diff_render.rs", 1723, "test", "#[test]", "fn ui_snapshot_apply_update_block_line_numbers_three_digits_text() {");
  ("src/diff_render.rs", 1750, "test", "#[test]", "fn ui_snapshot_apply_update_block_relativizes_path() {");
  ("src/diff_render.rs", 1779, "test", "#[test]", "fn ui_snapshot_syntax_highlighted_insert_wraps() {");
  ("src/diff_render.rs", 1830, "test", "#[test]", "fn ui_snapshot_diff_gallery_80x24() {");
  ("src/diff_render.rs", 1835, "test", "#[test]", "fn ui_snapshot_diff_gallery_94x35() {");
  ("src/diff_render.rs", 1840, "test", "#[test]", "fn ui_snapshot_diff_gallery_120x40() {");
  ("src/diff_render.rs", 1849, "test", "#[test]", "fn ui_snapshot_ansi16_insert_delete_no_background() {");
  ("src/diff_render.rs", 1890, "test", "#[test]", "fn truecolor_dark_theme_uses_configured_backgrounds() {");
  ("src/diff_render.rs", 1924, "test", "#[test]", "fn ansi256_dark_theme_uses_distinct_add_and_delete_backgrounds() {");
  ("src/diff_render.rs", 1953, "test", "#[test]", "fn theme_scope_backgrounds_override_truecolor_fallback_when_available() {");
  ("src/diff_render.rs", 1973, "test", "#[test]", "fn explicit_default_scope_disables_only_its_diff_fill() {");
  ("src/diff_render.rs", 2004, "test", "#[test]", "fn theme_scope_backgrounds_quantize_to_ansi256() {");
  ("src/diff_render.rs", 2024, "test", "#[test]", "fn ui_snapshot_theme_scope_background_resolution() {");
  ("src/diff_render.rs", 2042, "test", "#[test]", "fn ansi16_disables_line_and_gutter_backgrounds() {");
  ("src/diff_render.rs", 2092, "test", "#[test]", "fn light_truecolor_theme_uses_readable_gutter_and_line_backgrounds() {");
  ("src/diff_render.rs", 2130, "test", "#[test]", "fn light_theme_wrapped_lines_keep_number_gutter_contrast() {");
  ("src/diff_render.rs", 2168, "test", "#[test]", "fn add_diff_uses_path_extension_for_highlighting() {");
  ("src/diff_render.rs", 2198, "test", "#[test]", "fn cpp_module_extensions_use_cpp_highlighting() {");
  ("src/diff_render.rs", 2243, "test", "#[test]", "fn unknown_extension_falls_back_without_syntax_highlighting() {");
  ("src/diff_render.rs", 2261, "test", "#[test]", "fn delete_diff_uses_path_extension_for_highlighting() {");
  ("src/diff_render.rs", 2291, "test", "#[test]", "fn detect_lang_for_common_paths() {");
  ("src/diff_render.rs", 2303, "test", "#[test]", "fn wrap_styled_spans_single_line() {");
  ("src/diff_render.rs", 2311, "test", "#[test]", "fn wrap_styled_spans_splits_long_content() {");
  ("src/diff_render.rs", 2324, "test", "#[test]", "fn wrap_styled_spans_flushes_at_span_boundary() {");
  ("src/diff_render.rs", 2349, "test", "#[test]", "fn wrap_styled_spans_preserves_styles() {");
  ("src/diff_render.rs", 2363, "test", "#[test]", "fn wrap_styled_spans_tabs_have_visible_width() {");
  ("src/diff_render.rs", 2379, "test", "#[test]", "fn wrap_styled_spans_wraps_before_first_overflowing_char() {");
  ("src/diff_render.rs", 2408, "test", "#[test]", "fn fallback_wrapping_uses_display_width_for_tabs_and_wide_chars() {");
  ("src/diff_render.rs", 2429, "test", "#[test]", "fn large_update_diff_skips_highlighting() {");
  ("src/diff_render.rs", 2476, "test", "#[test]", "fn compact_changes_keep_relative_paths_and_exact_references() {");
  ("src/diff_render.rs", 2492, "test", "#[test]", "fn rename_diff_uses_destination_extension_for_highlighting() {");
  ("src/diff_render.rs", 2530, "test", "#[test]", "fn update_diff_preserves_multiline_highlight_state_within_hunk() {");
  ("src/dot/dot_tests.rs", 1, "cfg", "#![cfg(test)]", "use super::irc::DotMessageCell;");
  ("src/dot/dot_tests.rs", 32, "tokio::test", "#[tokio::test(start_paused = true)]", "async fn typing_pulse_keeps_its_phase_across_heartbeats() {");
  ("src/dot/dot_tests.rs", 110, "test", "#[test]", "fn messages_focus_rail_and_scoped_selection() {");
  ("src/dot/dot_tests.rs", 186, "test", "#[test]", "fn message_navigation_can_return_to_the_first_row_and_exit_after_removal() {");
  ("src/dot/dot_tests.rs", 228, "test", "#[test]", "fn moving_down_reveals_the_message_at_the_bottom_edge() {");
  ("src/dot/dot_tests.rs", 297, "test", "#[test]", "fn reaction_picker_previews_the_target_and_confirms_pasted_emoji() {");
  ("src/dot/dot_tests.rs", 359, "test", "#[test]", "fn irc_pending_reaction_becomes_the_viewers_emoji_in_place() {");
  ("src/dot/dot_tests.rs", 404, "tokio::test", "#[tokio::test]", "async fn restored_dot_reply_shows_draft_thumbnails_above_editable_text() -> color_eyre::Result<()> {");
  ("src/dot/dot_tests.rs", 465, "test", "#[test]", "fn attachment_pixels_clip_independently_without_becoming_message_text() {");
  ("src/dot/dot_tests.rs", 611, "test", "#[test]", "fn image_only_message_keeps_the_filename_with_its_upload_status() {");
  ("src/dot/irc.rs", 491, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/dot/irc.rs", 492, "path", "#[path = \"irc_tests.rs\"]", "mod tests;");
  ("src/dot/irc_tests.rs", 1, "cfg", "#![cfg(test)]", "use super::*;");
  ("src/dot/irc_tests.rs", 7, "test", "#[test]", "fn primary_dot_transcript_reflows() {");
  ("src/dot/irc_tests.rs", 46, "test", "#[test]", "fn reply_cell_shows_parent_and_reply_count() {");
  ("src/dot/irc_tests.rs", 70, "test", "#[test]", "fn dot_task_label_preserves_source_text_and_shows_status() {");
  ("src/dot/live.rs", 393, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/dot/live.rs", 394, "path", "#[path = \"live_tests.rs\"]", "mod tests;");
  ("src/dot/live_tests.rs", 1, "cfg", "#![cfg(test)]", "use super::*;");
  ("src/dot/live_tests.rs", 8, "tokio::test", "#[tokio::test]", "async fn dot_websocket_reconnect_resumes_the_saved_checkpoint() {");
  ("src/dot/live_tests.rs", 66, "test", "#[test]", "fn dot_activity_uses_the_servers_active_signal() {");
  ("src/dot/live_tests.rs", 80, "tokio::test", "#[tokio::test]", "async fn dot_activity_keeps_the_latest_state_for_each_pending_subscription() {");
  ("src/dot/mod.rs", 13, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/dot/mod.rs", 14, "path", "#[path = \"dot_tests.rs\"]", "mod tests;");
  ("src/dot/transport.rs", 896, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/dot/transport.rs", 897, "path", "#[path = \"transport_tests.rs\"]", "mod tests;");
  ("src/dot/transport_tests.rs", 1, "cfg", "#![cfg(test)]", "use super::*;");
  ("src/dot/transport_tests.rs", 19, "tokio::test", "#[tokio::test]", "async fn primary_room_checks_membership_and_confirms_delivery() -> Result<()> {");
  ("src/dot/transport_tests.rs", 203, "tokio::test", "#[tokio::test]", "async fn a_different_login_without_user_claims_cannot_reuse_a_room() -> Result<()> {");
  ("src/dot/transport_tests.rs", 251, "test", "#[test]", "fn rotated_daemon_token_must_identify_the_same_dot_user_and_workspace() {");
  ("src/dot/transport_tests.rs", 282, "test", "#[test]", "fn room_history_keeps_messages_with_malformed_task_attachments() -> Result<()> {");
  ("src/dot/transport_tests.rs", 336, "tokio::test", "#[tokio::test]", "async fn primary_dot_requires_the_selected_account_viewer() -> Result<()> {");
  ("src/dot/transport_tests.rs", 450, "tokio::test", "#[tokio::test]", "async fn rotated_dot_membership_matters_only_in_workspaces() -> Result<()> {");
  ("src/dot/upload.rs", 387, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/dot/upload.rs", 388, "path", "#[path = \"upload_tests.rs\"]", "mod tests;");
  ("src/dot/upload_tests.rs", 1, "cfg", "#![cfg(test)]", "use super::*;");
  ("src/dot/upload_tests.rs", 4, "test", "#[test]", "fn a_busy_preview_decoder_does_not_delay_an_upload() {");
  ("src/dot/upload_tests.rs", 15, "test", "#[test]", "fn room_download_credentials_are_scoped_to_backend_content() {");
  ("src/dynamic_tools.rs", 2086, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/dynamic_tools.rs", 2087, "path", "#[path = \"dynamic_tools_tests.rs\"]", "mod tests;");
  ("src/dynamic_tools_response.rs", 119, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/dynamic_tools_response.rs", 120, "path", "#[path = \"dynamic_tools_response_tests.rs\"]", "mod tests;");
  ("src/dynamic_tools_response_tests.rs", 4, "test", "#[test]", "fn oversized_wait_preserves_every_target_and_marks_shortened_answers() {");
  ("src/dynamic_tools_response_tests.rs", 40, "test", "#[test]", "fn oversized_list_preserves_entries_and_pagination() {");
  ("src/dynamic_tools_tests.rs", 153, "tokio::test", "#[tokio::test]", "async fn cancelling_discovery_releases_new_and_unclaimed_resumed_threads() {");
  ("src/dynamic_tools_tests.rs", 215, "tokio::test", "#[tokio::test]", "async fn cancelled_registration_waits_for_the_ui_before_releasing_ownership() {");
  ("src/dynamic_tools_tests.rs", 266, "tokio::test", "#[tokio::test(start_paused = true)]", "async fn stalled_background_discovery_does_not_block_validation() {");
  ("src/dynamic_tools_tests.rs", 309, "tokio::test", "#[tokio::test(start_paused = true)]", "async fn stalled_resume_config_leaves_automatic_daybreak_with_the_host() {");
  ("src/dynamic_tools_tests.rs", 366, "tokio::test", "#[tokio::test]", "async fn failed_background_validation_releases_only_the_requested_subscription() {");
  ("src/dynamic_tools_tests.rs", 525, "tokio::test", "#[tokio::test(flavor = \"multi_thread\", worker_threads = 2)]", "async fn read_thread_returns_the_newest_twenty_items_in_order() -> color_eyre::Result<()> {");
  ("src/dynamic_tools_tests.rs", 558, "tokio::test", "#[tokio::test(flavor = \"multi_thread\", worker_threads = 2)]", "async fn oversized_read_preserves_answer_in_next_model_request() -> color_eyre::Result<()> {");
  ("src/dynamic_tools_tests.rs", 700, "test", "#[test]", "fn delegated_prompts_match_desktop_xml_contract() {");
  ("src/dynamic_tools_tests.rs", 735, "test", "#[test]", "fn activity_metadata_is_retained_without_including_outputs() -> color_eyre::Result<()> {");
  ("src/dynamic_tools_tests.rs", 862, "test", "#[test]", "fn reading_another_chats_remote_history_does_not_export_its_selectors() -> color_eyre::Result<()> {");
  ("src/dynamic_tools_tests.rs", 911, "test", "#[test]", "fn file_backed_image_generation_is_retained_as_a_reference() -> color_eyre::Result<()> {");
  ("src/dynamic_tools_tests.rs", 948, "tokio::test", "#[tokio::test]", "async fn task_management_tools_use_existing_app_server_operations() -> color_eyre::Result<()> {");
  ("src/dynamic_tools_tests.rs", 1127, "tokio::test", "#[tokio::test]", "async fn wait_threads_preserves_snapshots_and_rejects_self_wait() -> color_eyre::Result<()> {");
  ("src/dynamic_tools_tests.rs", 1220, "tokio::test", "#[tokio::test]", "async fn task_creation_and_followup_start_background_turns() -> color_eyre::Result<()> {");
  ("src/dynamic_tools_tests.rs", 1353, "tokio::test", "#[tokio::test]", "async fn non_openai_background_turn_skips_discovery() {");
  ("src/empty_state_animation.rs", 325, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/empty_state_animation.rs", 326, "path", "#[path = \"empty_state_animation_tests.rs\"]", "mod tests;");
  ("src/empty_state_animation_tests.rs", 7, "test", "#[test]", "fn first_screen_stage_ignores_notices_and_hides_instead_of_shrinking() {");
  ("src/empty_state_animation_tests.rs", 65, "test", "#[test]", "fn first_screen_single_click_replays_the_visible_blossom() {");
  ("src/empty_state_animation_tests.rs", 210, "test", "#[test]", "fn loop_closes_and_light_themes_preserve_coverage() {");
  ("src/empty_state_animation_tests.rs", 248, "test", "#[test]", "fn background_only_keeps_logo_visible_and_composer_shaded() {");
  ("src/empty_state_animation_tests.rs", 273, "test", "#[test]", "fn faded_presentation_settles_without_redraws_then_resumes() {");
  ("src/empty_state_animation_tests.rs", 355, "test", "#[test]", "fn skipped_frames_preserve_spin_until_visible_time_resumes() {");
  ("src/empty_state_animation_tests.rs", 390, "test", "#[test]", "fn hidden_and_clipped_frames_preserve_spin_budget_without_restarting() {");
  ("src/empty_state_animation_tests.rs", 438, "test", "#[test]", "fn onboarding_keeps_full_color_after_budget_and_pause() {");
  ("src/exec_cell/live_output.rs", 310, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/exec_cell/live_output.rs", 311, "path", "#[path = \"live_output_tests.rs\"]", "mod tests;");
  ("src/exec_cell/live_output_tests.rs", 8, "test", "#[test]", "fn keeps_all_short_lines_and_chunk_boundaries_within_the_live_byte_budget() {");
  ("src/exec_cell/live_output_tests.rs", 31, "test", "#[test]", "fn switches_to_bounded_storage_after_the_byte_budget_and_preserves_split_crlf() {");
  ("src/exec_cell/live_output_tests.rs", 69, "test", "#[test]", "fn truncated_ansi_sequence_does_not_hide_the_retained_tail() {");
  ("src/exec_cell/live_output_tests.rs", 91, "test", "#[test]", "fn bounds_long_no_newline_output_and_preserves_utf8_head_and_tail() {");
  ("src/exec_cell/live_output_tests.rs", 115, "test", "#[test]", "fn retained_output_stays_within_the_live_byte_budget() {");
  ("src/exec_cell/live_output_tests.rs", 137, "test", "#[test]", "fn progress_redraws_agree_across_chunks_and_the_live_byte_limit() {");
  ("src/exec_cell/live_output_tests.rs", 172, "test", "#[test]", "fn overwritten_colors_do_not_consume_the_preview_budget() {");
  ("src/exec_cell/live_output_tests.rs", 191, "test", "#[test]", "fn long_redraw_overwrites_columns_before_abbreviating_the_row() {");
  ("src/exec_cell/mod.rs", 10, "cfg", "#[cfg(test)]", "pub(crate) use model::ExecCall;");
  ("src/exec_cell/render.rs", 893, "cfg", "#[cfg(test)]", "mod tests {");
  ("src/exec_cell/render.rs", 910, "test", "#[test]", "fn user_shell_output_is_limited_by_screen_lines() {");
  ("src/exec_cell/render.rs", 1011, "test", "#[test]", "fn truncate_lines_middle_keeps_omitted_count_in_line_units() {");
  ("src/exec_cell/render.rs", 1043, "test", "#[test]", "fn output_lines_ellipsis_includes_transcript_hint() {");
  ("src/exec_cell/render.rs", 1070, "test", "#[test]", "fn output_lines_handles_newline_dense_output_without_materializing_every_line() {");
  ("src/exec_cell/render.rs", 1088, "test", "#[test]", "fn streamed_output_renders_head_tail_previews() {");
  ("src/exec_cell/render.rs", 1135, "test", "#[test]", "fn truncated_live_output_preview_and_transcript_snapshot() {");
  ("src/exec_cell/render.rs", 1163, "test", "#[test]", "fn powershell_skill_read_snapshot() {");
  ("src/exec_cell/render.rs", 1191, "test", "#[test]", "fn command_truncation_ellipsis_does_not_include_transcript_hint() {");
  ("src/exec_cell/render.rs", 1216, "test", "#[test]", "fn truncate_lines_middle_does_not_truncate_blank_prefixed_output_lines() {");
  ("src/exec_cell/render.rs", 1233, "test", "#[test]", "fn command_display_does_not_split_long_url_token() {");
  ("src/exec_cell/render.rs", 1267, "test", "#[test]", "fn active_command_without_animations_is_stable() {");
  ("src/exec_cell/render.rs", 1296, "test", "#[test]", "fn exploring_display_does_not_split_long_url_like_search_query() {");
  ("src/exec_cell/render.rs", 1336, "test", "#[test]", "fn output_display_does_not_split_long_url_like_token_without_scheme() {");
  ("src/exec_cell/render.rs", 1370, "test", "#[test]", "fn transcript_view_renders_wrapped_url_like_rows_without_clipping() {");
  ("src/exec_cell/transcript.rs", 73, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/exec_cell/transcript.rs", 74, "path", "#[path = \"transcript_tests.rs\"]", "mod tests;");
  ("src/exec_cell/transcript_tests.rs", 33, "test", "#[test]", "fn raw_grouped_history_retains_terminal_input_and_omits_reasoning() {");
  ("src/exec_command.rs", 53, "cfg", "#[cfg(test)]", "mod tests {");
  ("src/exec_command.rs", 57, "test", "#[test]", "fn test_escape_command() {");
  ("src/exec_command.rs", 64, "test", "#[test]", "fn test_strip_bash_lc_and_escape() {");
  ("src/exec_command.rs", 87, "test", "#[test]", "fn split_command_string_round_trips_shell_wrappers() {");
  ("src/exec_command.rs", 102, "test", "#[test]", "fn split_command_string_preserves_non_roundtrippable_windows_commands() {");
  ("src/experimental_features.rs", 187, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/experimental_features.rs", 188, "path", "#[path = \"experimental_features_tests.rs\"]", "mod tests;");
  ("src/experimental_features_tests.rs", 12, "tokio::test", "#[tokio::test]", "async fn experimental_features_rpc_paginates_thread_config_and_bounds_bad_servers() {");
  ("src/experimental_features_tests.rs", 155, "tokio::test", "#[tokio::test]", "async fn experimental_feature_writes_use_server_defaults_and_refresh_configured_values() {");
  ("src/external_agent_config_migration/flow.rs", 371, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/external_agent_config_migration/flow.rs", 372, "path", "#[path = \"flow_tests.rs\"]", "mod tests;");
  ("src/external_agent_config_migration/flow_tests.rs", 177, "test", "#[test]", "fn external_agent_config_migration_messages_snapshot() {");
  ("src/external_agent_config_migration/flow_tests.rs", 205, "test", "#[test]", "fn memory_without_a_selection_counts_as_zero() {");
  ("src/external_agent_config_migration/flow_tests.rs", 217, "test", "#[test]", "fn external_agent_config_migration_status_lines_use_semantic_colors() {");
  ("src/external_agent_config_migration/flow_tests.rs", 328, "test", "#[test]", "fn external_agent_config_detection_keeps_one_or_multiple_available_sources() {");
  ("src/external_agent_config_migration/flow_tests.rs", 360, "test", "#[test]", "fn external_agent_config_detection_tolerates_a_partial_failure() {");
  ("src/external_agent_config_migration/flow_tests.rs", 376, "test", "#[test]", "fn external_agent_config_detection_distinguishes_no_items_from_total_failure() {");
  ("src/external_agent_config_migration/mod.rs", 712, "cfg", "#[cfg(test)]", "mod tests {");
  ("src/external_agent_config_migration/mod.rs", 860, "test", "#[test]", "fn prompt_snapshot() {");
  ("src/external_agent_config_migration/mod.rs", 874, "test", "#[test]", "fn customize_snapshot() {");
  ("src/external_agent_config_migration/mod.rs", 895, "test", "#[test]", "fn secondary_source_customize_snapshot() {");
  ("src/external_agent_config_migration/mod.rs", 920, "test", "#[test]", "fn customize_action_snapshot() {");
  ("src/external_agent_config_migration/mod.rs", 942, "test", "#[test]", "fn action_rows_keep_single_line_allocation_and_focus_style() {");
  ("src/external_agent_config_migration/mod.rs", 997, "test", "#[test]", "fn proceed_returns_selected_items() {");
  ("src/external_agent_config_migration/mod.rs", 1016, "test", "#[test]", "fn toggle_item_then_proceed_keeps_remaining_selection() {");
  ("src/external_agent_config_migration/mod.rs", 1042, "test", "#[test]", "fn escape_skips_prompt() {");
  ("src/external_agent_config_migration/mod.rs", 1058, "test", "#[test]", "fn numeric_shortcuts_follow_visible_actions_when_proceed_is_disabled() {");
  ("src/external_agent_config_migration/mod.rs", 1076, "test", "#[test]", "fn empty_selection_enter_opens_customize_instead_of_proceeding() {");
  ("src/external_agent_config_migration/mod.rs", 1092, "test", "#[test]", "fn control_exit_shortcuts_cancel_prompt() {");
  ("src/external_agent_config_migration/mod.rs", 1110, "test", "#[test]", "fn numeric_shortcuts_choose_actions() {");
  ("src/external_agent_config_migration/mod.rs", 1150, "test", "#[test]", "fn summary_does_not_toggle_selection() {");
  ("src/external_agent_config_migration/source.rs", 208, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/external_agent_config_migration/source.rs", 209, "path", "#[path = \"source_tests.rs\"]", "mod tests;");
  ("src/external_agent_config_migration/source_tests.rs", 16, "test", "#[test]", "fn external_agent_config_source_prompt_snapshot() {");
  ("src/external_agent_config_migration/source_tests.rs", 27, "test", "#[test]", "fn external_agent_config_source_prompt_selects_highlighted_source() {");
  ("src/external_agent_config_migration/source_tests.rs", 38, "test", "#[test]", "fn external_agent_config_source_prompt_can_cancel() {");
  ("src/external_editor.rs", 235, "cfg", "#[cfg(test)]", "mod tests {");
  ("src/external_editor.rs", 271, "test", "#[test]", "fn resolve_editor_prefers_visual() {");
  ("src/external_editor.rs", 283, "test", "#[test]", "fn resolve_editor_errors_when_unset() {");
  ("src/external_editor.rs", 297, "tokio::test", "#[tokio::test]", "async fn run_editor_returns_updated_content() {");
  ("src/external_editor.rs", 317, "cfg", "#[cfg(test)]", "mod buffer_tests;");
  ("src/external_editor.rs", 318, "path", "#[path = \"external_editor_tests.rs\"]", "mod buffer_tests;");
  ("src/external_editor_tests.rs", 2, "cfg", "#[cfg(unix)]", "use super::run_editor;");
  ("src/external_editor_tests.rs", 51, "test", "#[test]", "fn editor_directory_is_inside_isolated_codex_home() {");
  ("src/external_editor_tests.rs", 62, "cfg", "#[cfg(any(target_os = \"linux\", target_os = \"macos\"))]", "{");
  ("src/external_editor_tests.rs", 69, "test", "#[test]", "fn editor_directory_rejects_writable_home_editor_and_parent() {");
  ("src/external_editor_tests.rs", 87, "test", "#[test]", "fn editor_directory_rejects_writable_descendant() {");
  ("src/external_editor_tests.rs", 97, "test", "#[test]", "fn editor_directory_rejects_read_only_carveout_with_writable_parent() {");
  ("src/external_editor_tests.rs", 120, "test", "#[test]", "fn editor_directory_rejects_preexisting_symlink() {");
  ("src/external_editor_tests.rs", 121, "cfg", "#[cfg(unix)]", "fn editor_directory_rejects_preexisting_symlink() {");
  ("src/external_editor_tests.rs", 134, "test", "#[test]", "fn editor_directory_rejects_writable_codex_home_alias() {");
  ("src/external_editor_tests.rs", 135, "cfg", "#[cfg(unix)]", "fn editor_directory_rejects_writable_codex_home_alias() {");
  ("src/external_editor_tests.rs", 149, "test", "#[test]", "fn editor_directory_rejects_writable_codex_home_alias_target() {");
  ("src/external_editor_tests.rs", 150, "cfg", "#[cfg(unix)]", "fn editor_directory_rejects_writable_codex_home_alias_target() {");
  ("src/external_editor_tests.rs", 170, "test", "#[test]", "fn editor_directory_uses_protected_workspace_fallback_with_default_temporary_grants() {");
  ("src/external_editor_tests.rs", 171, "cfg", "#[cfg(unix)]", "fn editor_directory_uses_protected_workspace_fallback_with_default_temporary_grants() {");
  ("src/external_editor_tests.rs", 202, "test", "#[test]", "fn editor_directory_rejects_explicitly_writable_workspace_fallback() {");
  ("src/external_editor_tests.rs", 203, "cfg", "#[cfg(unix)]", "fn editor_directory_rejects_explicitly_writable_workspace_fallback() {");
  ("src/external_editor_tests.rs", 228, "test", "#[test]", "fn editor_directory_rejects_workspace_fallback_symlink_to_writable_target() {");
  ("src/external_editor_tests.rs", 229, "cfg", "#[cfg(unix)]", "fn editor_directory_rejects_workspace_fallback_symlink_to_writable_target() {");
  ("src/external_editor_tests.rs", 250, "test", "#[test]", "fn editor_directory_uses_next_protected_candidate_after_creation_error() {");
  ("src/external_editor_tests.rs", 267, "test", "#[test]", "fn editor_directory_rejects_windows_temporary_directory_outside_tmpdir_policy_root() {");
  ("src/external_editor_tests.rs", 268, "cfg", "#[cfg(windows)]", "fn editor_directory_rejects_windows_temporary_directory_outside_tmpdir_policy_root() {");
  ("src/external_editor_tests.rs", 284, "test", "#[test]", "fn editor_directory_allows_full_disk_write_policies() {");
  ("src/external_editor_tests.rs", 299, "tokio::test", "#[tokio::test]", "async fn editor_process_receives_buffer_in_isolated_codex_home() {");
  ("src/external_editor_tests.rs", 300, "cfg", "#[cfg(unix)]", "async fn editor_process_receives_buffer_in_isolated_codex_home() {");
  ("src/external_editor_tests.rs", 326, "tokio::test", "#[tokio::test]", "async fn editor_process_uses_protected_workspace_fallback_with_default_temporary_grants() {");
  ("src/external_editor_tests.rs", 327, "cfg", "#[cfg(any(target_os = \"macos\", target_os = \"linux\"))]", "async fn editor_process_uses_protected_workspace_fallback_with_default_temporary_grants() {");
  ("src/footer_hint.rs", 235, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/footer_hint.rs", 236, "path", "#[path = \"footer_hint_tests.rs\"]", "mod tests;");
  ("src/footer_hint_tests.rs", 5, "test", "#[test]", "fn wraps_whole_hints_using_display_width() {");
  ("src/footer_hint_tests.rs", 19, "test", "#[test]", "fn retains_oversized_hints_and_an_empty_row() {");
  ("src/footer_hint_tests.rs", 41, "test", "#[test]", "fn inactive_hints_keep_controls_and_measure_only_visible_items() {");
  ("src/footer_selection_tests.rs", 24, "test", "#[test]", "fn rendered_selection_preserves_unicode_links_and_the_selected_revision() {");
  ("src/footer_selection_tests.rs", 67, "test", "#[test]", "fn release_copy_and_cross_surface_drags_use_only_visible_text() {");
  ("src/footer_selection_tests.rs", 134, "test", "#[test]", "fn stationary_clicks_are_deferred_but_dragging_back_does_not_activate() {");
  ("src/get_git_diff.rs", 340, "cfg", "#[cfg(test)]", "mod tests {");
  ("src/get_git_diff.rs", 364, "tokio::test", "#[tokio::test]", "async fn diff_profile_after_live_reattachment() -> color_eyre::Result<()> {");
  ("src/get_git_diff.rs", 430, "tokio::test", "#[tokio::test]", "async fn get_git_diff_returns_not_git_for_non_git_cwd() {");
  ("src/get_git_diff.rs", 447, "tokio::test", "#[tokio::test]", "async fn get_git_diff_preserves_profiled_worktree_discovery_errors() {");
  ("src/get_git_diff.rs", 466, "tokio::test", "#[tokio::test]", "async fn get_git_diff_disables_helpers_for_tracked_and_untracked_diffs() {");
  ("src/get_git_diff.rs", 574, "tokio::test", "#[tokio::test]", "async fn get_git_diff_preserves_builtin_fsmonitor_for_diff_workflow() {");
  ("src/get_git_diff.rs", 674, "tokio::test", "#[tokio::test]", "async fn get_git_diff_accepts_diff_exit_code_one() {");
  ("src/get_git_diff.rs", 735, "tokio::test", "#[tokio::test]", "async fn get_git_diff_rejects_unexpected_git_diff_status() {");
  ("src/get_git_diff.rs", 801, "tokio::test", "#[tokio::test]", "async fn staged_changes_remain_visible_when_reversed_in_the_working_tree() {");
  ("src/get_git_diff.rs", 836, "tokio::test", "#[tokio::test]", "async fn subdirectory_diff_matches_worktree_root() {");
  ("src/get_git_diff.rs", 899, "tokio::test", "#[tokio::test]", "async fn get_git_diff_does_not_fetch_missing_blobs() {");
  ("src/get_git_diff.rs", 927, "tokio::test", "#[tokio::test]", "async fn get_git_diff_does_not_execute_configured_filters_fsmonitor_or_hooks() {");
  ("src/get_git_diff.rs", 1016, "tokio::test", "#[tokio::test]", "async fn get_git_diff_does_not_execute_helpers_while_checking_dirty_submodules() {");
  ("src/git_action_directives.rs", 209, "cfg", "#[cfg(test)]", "mod tests {");
  ("src/git_action_directives.rs", 214, "test", "#[test]", "fn strips_and_parses_git_action_directives() {");
  ("src/git_action_directives.rs", 243, "test", "#[test]", "fn hides_malformed_directives_without_materializing_rows() {");
  ("src/git_action_directives.rs", 251, "test", "#[test]", "fn parses_unquoted_git_flags_and_quoted_closing_braces() {");
  ("src/git_action_directives.rs", 270, "test", "#[test]", "fn renders_code_comment_directives_as_markdown() {");
  ("src/git_action_directives.rs", 291, "test", "#[test]", "fn preserves_non_directive_and_malformed_code_comment_text() {");
  ("src/git_action_directives.rs", 299, "test", "#[test]", "fn last_created_branch_cwd_uses_the_last_matching_directive() {");
  ("src/goal_display.rs", 62, "cfg", "#[cfg(test)]", "mod tests {");
  ("src/goal_display.rs", 69, "test", "#[test]", "fn format_goal_elapsed_seconds_is_compact() {");
  ("src/goal_display.rs", 101, "test", "#[test]", "fn goal_usage_summary_formats_time_and_budgeted_tokens() {");
  ("src/history_cell/base.rs", 284, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/history_cell/base.rs", 285, "path", "#[path = \"base_tests.rs\"]", "mod tests;");
  ("src/history_cell/base_tests.rs", 7, "test", "#[test]", "fn prefixed_wrapping_retains_one_source_line_across_widths_and_gutters() {");
  ("src/history_cell/base_tests.rs", 76, "test", "#[test]", "fn prefixed_wrapping_keeps_hard_lines_distinct_even_when_their_text_repeats() {");
  ("src/history_cell/computer_activity.rs", 292, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/history_cell/computer_activity.rs", 293, "path", "#[path = \"computer_activity_tests.rs\"]", "mod tests;");
  ("src/history_cell/computer_activity_tests.rs", 36, "test", "#[test]", "fn prepending_completed_history_preserves_the_pending_call_clock() {");
  ("src/history_cell/computer_activity_tests.rs", 68, "test", "#[test]", "fn computer_activity_active_and_interrupted() {");
  ("src/history_cell/computer_activity_tests.rs", 87, "test", "#[test]", "fn computer_activity_prioritizes_errors_and_images_without_reordering() {");
  ("src/history_cell/computer_activity_tests.rs", 146, "test", "#[test]", "fn computer_activity_completed_and_transport_errors_keep_full_details() {");
  ("src/history_cell/computer_activity_tests.rs", 179, "test", "#[test]", "fn computer_activity_preview_handles_unicode_and_long_diagnostics() {");
  ("src/history_cell/dynamic.rs", 283, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/history_cell/dynamic.rs", 284, "path", "#[path = \"dynamic_tests.rs\"]", "mod tests;");
  ("src/history_cell/dynamic_tests.rs", 28, "test", "#[test]", "fn dynamic_status_and_output_match_persisted_presentations() {");
  ("src/history_cell/dynamic_tests.rs", 79, "test", "#[test]", "fn dynamic_preview_reports_hidden_lines_and_retains_full_output() {");
  ("src/history_cell/hook_cell.rs", 255, "cfg", "#[cfg(test)]", "pub(crate) fn expire_quiet_runs_now_for_test(&mut self) {");
  ("src/history_cell/hook_cell.rs", 262, "cfg", "#[cfg(test)]", "pub(crate) fn reveal_running_runs_now_for_test(&mut self) {");
  ("src/history_cell/hook_cell.rs", 270, "cfg", "#[cfg(test)]", "pub(crate) fn reveal_running_runs_after_delayed_redraw_for_test(&mut self) {");
  ("src/history_cell/hook_cell.rs", 363, "cfg", "#[cfg(test)]", "fn expire_quiet_linger_now_for_test(&mut self) {");
  ("src/history_cell/hook_cell.rs", 373, "cfg", "#[cfg(test)]", "fn reveal_running_now_for_test(&mut self, now: Instant) {");
  ("src/history_cell/hook_cell.rs", 383, "cfg", "#[cfg(test)]", "fn reveal_running_after_delayed_redraw_for_test(&mut self, now: Instant) {");
  ("src/history_cell/hook_cell.rs", 544, "cfg", "#[cfg(test)]", "mod tests {");
  ("src/history_cell/hook_cell.rs", 554, "test", "#[test]", "fn completed_hook_system_message_uses_dim_provenance_and_hides_context() {");
  ("src/history_cell/hook_cell.rs", 580, "test", "#[test]", "fn completed_hook_system_message_renders_ansi_styles() {");
  ("src/history_cell/hook_cell.rs", 603, "test", "#[test]", "fn completed_hook_with_only_context_is_quiet_on_every_tui_surface() {");
  ("src/history_cell/hook_cell.rs", 620, "test", "#[test]", "fn running_hook_summary_uses_only_revealed_messages() {");
  ("src/history_cell/hook_cell.rs", 680, "test", "#[test]", "fn completed_hook_non_context_entries_are_not_truncated() {");
  ("src/history_cell/hook_cell.rs", 705, "test", "#[test]", "fn unsuccessful_hooks_use_bold_red_bullets_and_actionable_details() {");
  ("src/history_cell/hook_cell.rs", 737, "test", "#[test]", "fn completed_stop_hook_multiline_system_message_prefixes_first_line_only() {");
  ("src/history_cell/mcp.rs", 44, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/history_cell/mcp.rs", 45, "path", "#[path = \"mcp_tests.rs\"]", "mod tests;");
  ("src/history_cell/mcp_tests.rs", 11, "test", "#[test]", "fn mcp_inventory_connection_states() {");
  ("src/history_cell/mcp_tests.rs", 80, "test", "#[test]", "fn mcp_inventory_older_app_server_authentication() {");
  ("src/history_cell/mcp_tests.rs", 147, "test", "#[test]", "fn mcp_preview_shares_one_limit_across_blocks_and_preserves_transcript() {");
  ("src/history_cell/mcp_tests.rs", 203, "test", "#[test]", "fn code_mode_output_shares_a_row_budget_across_blocks() {");
  ("src/history_cell/mcp_tests.rs", 247, "test", "#[test]", "fn code_mode_output_preserves_trailing_failure_diagnostics_in_transcript() {");
  ("src/history_cell/mcp_tests.rs", 292, "test", "#[test]", "fn code_mode_output_row_budget_applies_after_wrapping_and_to_errors() {");
  ("src/history_cell/mcp_tests.rs", 356, "test", "#[test]", "fn projected_content_preserves_full_rendering() {");
  ("src/history_cell/mcp_tests.rs", 399, "test", "#[test]", "fn projected_image_marker_still_requires_a_complete_image() {");
  ("src/history_cell/mcp_tests.rs", 416, "test", "#[test]", "fn code_mode_preserves_text_fields_on_nontext_and_unknown_blocks() {");
  ("src/history_cell/mcp_tests.rs", 547, "test", "#[test]", "fn titled_image_call_keeps_error_and_full_title_when_narrow() {");
  ("src/history_cell/mcp_tests.rs", 618, "test", "#[test]", "fn code_mode_transcript_preserves_long_code_and_indentation_across_wrapping() {");
  ("src/history_cell/mcp_tests.rs", 647, "test", "#[test]", "fn mcp_result_preview_preserves_source_text_and_excludes_tree_gutters() {");
  ("src/history_cell/messages.rs", 473, "cfg", "#[cfg(test)]", "pub(crate) fn new(lines: Vec<Line<'static>>, is_first_line: bool) -> Self {");
  ("src/history_cell/messages.rs", 641, "cfg", "#[cfg(test)]", "pub(crate) fn new(markdown_source: String, cwd: &Path) -> Self {");
  ("src/history_cell/messages.rs", 823, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/history_cell/messages.rs", 824, "path", "#[path = \"messages_tests.rs\"]", "mod tests;");
  ("src/history_cell/messages_tests.rs", 6, "test", "#[test]", "fn typed_prompt_markdown_keeps_the_prompt_gutter_and_links() {");
  ("src/history_cell/messages_tests.rs", 50, "test", "#[test]", "fn user_prompt_urls_keep_destinations_across_widths() {");
  ("src/history_cell/messages_tests.rs", 106, "test", "#[test]", "fn local_image_only_user_message_remains_visible() {");
  ("src/history_cell/messages_tests.rs", 120, "test", "#[test]", "fn mixed_image_labels_preserve_existing_placeholders_without_duplicates() {");
  ("src/history_cell/messages_tests.rs", 136, "test", "#[test]", "fn sanitizer_borrows_clean_text_and_removes_control_sequences() {");
  ("src/history_cell/messages_tests.rs", 170, "test", "#[test]", "fn sanitizer_preserves_owned_buffer_for_clean_and_edge_trimmed_text() {");
  ("src/history_cell/messages_tests.rs", 193, "test", "#[test]", "fn sanitizer_preallocates_owned_multi_fragment_text() {");
  ("src/history_cell/messages_tests.rs", 204, "test", "#[test]", "fn spoken_user_messages_have_a_red_chevron_without_changing_raw_text() {");
  ("src/history_cell/messages_tests.rs", 269, "test", "#[test]", "fn finalized_markdown_reuses_rendered_transcript_lines() {");
  ("src/history_cell/messages_tests.rs", 286, "test", "#[test]", "fn finalized_assistant_file_citation_renders_as_local_path_snapshot() {");
  ("src/history_cell/messages_tests.rs", 302, "test", "#[test]", "fn finalized_markdown_cache_misses_when_width_or_render_style_changes() {");
  ("src/history_cell/messages_tests.rs", 324, "test", "#[test]", "fn raw_markdown_bypasses_the_rich_render_cache() {");
  ("src/history_cell/messages_tests.rs", 339, "test", "#[test]", "fn visualization_directives_are_not_cached() {");
  ("src/history_cell/messages_tests.rs", 353, "test", "#[test]", "fn spoken_artifacts_link_only_real_workspace_files_and_preserve_existing_urls() {");
  ("src/history_cell/messages_tests.rs", 438, "test", "#[test]", "fn spoken_windows_relative_paths_keep_original_text_and_link_the_workspace_file() {");
  ("src/history_cell/mod.rs", 39, "cfg", "#[cfg(test)]", "use crate::test_support::PathBufExt;");
  ("src/history_cell/mod.rs", 41, "cfg", "#[cfg(test)]", "use crate::test_support::test_path_buf;");
  ("src/history_cell/mod.rs", 63, "cfg", "#[cfg(test)]", "use codex_protocol::mcp::Resource;");
  ("src/history_cell/mod.rs", 65, "cfg", "#[cfg(test)]", "use codex_protocol::mcp::ResourceTemplate;");
  ("src/history_cell/mod.rs", 78, "cfg", "#[cfg(test)]", "use ratatui::style::Color;");
  ("src/history_cell/mod.rs", 94, "cfg", "#[cfg(test)]", "use url::Url;");
  ("src/history_cell/mod.rs", 150, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/history_cell/mod.rs", 154, "cfg_attr", "#[cfg_attr( test, derive(ts_rs::TS), ts(export_to = \"statusline.d.ts\", rename = \"DisplayMode\") )]", "pub(crate) enum HistoryRenderMode {");
  ("src/history_cell/patches.rs", 19, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/history_cell/patches.rs", 20, "path", "#[path = \"patches_tests.rs\"]", "mod tests;");
  ("src/history_cell/patches_tests.rs", 7, "test", "#[test]", "fn compact_patches_retain_full_changes_and_failure_details() {");
  ("src/history_cell/patches_tests.rs", 50, "test", "#[test]", "fn generated_images_keep_the_label_without_linking_a_different_machine() {");
  ("src/history_cell/patches_tests.rs", 97, "cfg", "#[cfg(unix)]", "assert_eq!(");
  ("src/history_cell/patches_tests.rs", 108, "test", "#[test]", "fn a_display_name_is_not_a_local_image() {");
  ("src/history_cell/patches_tests.rs", 113, "cfg", "#[cfg(unix)]", "assert_eq!(");
  ("src/history_cell/patches_tests.rs", 130, "test", "#[test]", "fn viewed_image_retains_original_path_in_details() {");
  ("src/history_cell/patches_tests.rs", 164, "test", "#[test]", "fn viewed_image_narrow_summary() {");
  ("src/history_cell/patches_tests.rs", 190, "test", "#[test]", "fn failed_patch_keeps_diagnostics_beyond_the_legacy_preview() {");
  ("src/history_cell/plans.rs", 208, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/history_cell/plans.rs", 209, "path", "#[path = \"plans_tests.rs\"]", "mod tests;");
  ("src/history_cell/plans_tests.rs", 4, "test", "#[test]", "fn finalized_plan_reuses_rendered_transcript_lines() {");
  ("src/history_cell/plans_tests.rs", 27, "test", "#[test]", "fn finalized_plan_file_citation_renders_as_local_path_snapshot() {");
  ("src/history_cell/request_user_input.rs", 215, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/history_cell/request_user_input.rs", 216, "path", "#[path = \"request_user_input_tests.rs\"]", "mod tests;");
  ("src/history_cell/request_user_input_tests.rs", 8, "test", "#[test]", "fn completed_and_interrupted_results() {");
  ("src/history_cell/search.rs", 6, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/history_cell/search.rs", 7, "path", "#[path = \"search_tests.rs\"]", "mod tests;");
  ("src/history_cell/search_tests.rs", 4, "test", "#[test]", "fn web_action_labels_and_missing_details() {");
  ("src/history_cell/search_tests.rs", 41, "test", "#[test]", "fn web_action_compact_display_preserves_transcript_and_raw_details() {");
  ("src/history_cell/search_tests.rs", 67, "test", "#[test]", "fn pending_web_action_and_legacy_query() {");
  ("src/history_cell/search_tests.rs", 82, "test", "#[test]", "fn batched_search_retains_each_query() {");
  ("src/history_cell/separators.rs", 177, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/history_cell/separators.rs", 178, "path", "#[path = \"separators_tests.rs\"]", "mod tests;");
  ("src/history_cell/separators_tests.rs", 21, "test", "#[test]", "fn completion_label_shows_known_durations_including_short_turns() {");
  ("src/history_cell/separators_tests.rs", 53, "test", "#[test]", "fn completion_label_includes_date_when_viewed_on_another_day() {");
  ("src/history_cell/separators_tests.rs", 68, "test", "#[test]", "fn completion_uses_twelve_hour_time_at_midnight_noon_and_afternoon() {");
  ("src/history_cell/separators_tests.rs", 84, "test", "#[test]", "fn completion_uses_twenty_four_hour_time_with_dates_and_wrapping() {");
  ("src/history_cell/separators_tests.rs", 117, "test", "#[test]", "fn completion_without_metadata_has_no_visible_or_raw_lines() {");
  ("src/history_cell/separators_tests.rs", 125, "test", "#[test]", "fn completion_without_timestamp_retains_known_elapsed_duration() {");
  ("src/history_cell/separators_tests.rs", 134, "test", "#[test]", "fn completion_wraps_metadata_and_preserves_unwrapped_raw_text() {");
  ("src/history_cell/separators_tests.rs", 167, "test", "#[test]", "fn completion_renders_with_dim_default_colors() {");
  ("src/history_cell/separators_tests.rs", 191, "test", "#[test]", "fn completion_rendering_uses_the_captured_display_date() {");
  ("src/history_cell/session.rs", 429, "cfg", "#[cfg(test)]", "mod transcript_tests;");
  ("src/history_cell/session.rs", 430, "path", "#[path = \"session_transcript_tests.rs\"]", "mod transcript_tests;");
  ("src/history_cell/session_transcript_tests.rs", 14, "test", "#[test]", "fn wheel_at_hidden_session_header_keeps_the_loaded_message_anchor() {");
  ("src/history_cell/session_transcript_tests.rs", 63, "test", "#[test]", "fn session_information_waits_for_older_pages_and_reappears_after_completion() {");
  ("src/history_cell/tests.rs", 38, "test", "#[test]", "fn connected_server_version_notice_snapshot() {");
  ("src/history_cell/tests.rs", 66, "test", "#[test]", "fn local_daemon_version_notice_snapshot() {");
  ("src/history_cell/tests.rs", 130, "test", "#[test]", "fn streaming_agent_tail_blank_line_uses_one_viewport_row() {");
  ("src/history_cell/tests.rs", 199, "test", "#[test]", "fn raw_lines_from_source_preserves_explicit_blank_lines() {");
  ("src/history_cell/tests.rs", 210, "test", "#[test]", "fn raw_lines_from_source_preserves_trailing_blank_but_not_trailing_newline() {");
  ("src/history_cell/tests.rs", 219, "test", "#[test]", "fn source_backed_cells_render_raw_source_without_prefix_or_style() {");
  ("src/history_cell/tests.rs", 287, "test", "#[test]", "fn proposed_plan_cell_renders_markdown_table() {");
  ("src/history_cell/tests.rs", 312, "test", "#[test]", "fn proposed_plan_cell_preserves_wrapped_table_web_links() {");
  ("src/history_cell/tests.rs", 334, "test", "#[test]", "fn composite_cell_preserves_child_web_links() {");
  ("src/history_cell/tests.rs", 353, "test", "#[test]", "fn empty_mcp_output_preserves_docs_hyperlink() {");
  ("src/history_cell/tests.rs", 404, "test", "#[test]", "fn proposed_plan_cell_unwraps_markdown_fenced_table() {");
  ("src/history_cell/tests.rs", 424, "test", "#[test]", "fn structured_tool_cell_renders_raw_plain_text_without_prefix_or_style() {");
  ("src/history_cell/tests.rs", 452, "test", "#[test]", "fn delegated_message_list_spacing_in_scrollback_and_transcript() {");
  ("src/history_cell/tests.rs", 473, "test", "#[test]", "fn raw_mode_toggle_transcript_snapshot() {");
  ("src/history_cell/tests.rs", 531, "test", "#[test]", "fn image_generation_call_renders_saved_path() {");
  ("src/history_cell/tests.rs", 598, "test", "#[test]", "fn unified_exec_interaction_cell_retains_detailed_input() {");
  ("src/history_cell/tests.rs", 624, "test", "#[test]", "fn unified_exec_interaction_cell_retains_detailed_wait() {");
  ("src/history_cell/tests.rs", 631, "test", "#[test]", "fn final_message_separator_preserves_runtime_metrics_for_short_turns() {");
  ("src/history_cell/tests.rs", 679, "test", "#[test]", "fn runtime_metrics_label_rounds_fractional_tbt_milliseconds() {");
  ("src/history_cell/tests.rs", 690, "test", "#[test]", "fn final_message_separator_includes_worked_label_after_one_minute() {");
  ("src/history_cell/tests.rs", 699, "test", "#[test]", "fn ps_output_empty_snapshot() {");
  ("src/history_cell/tests.rs", 706, "tokio::test", "#[tokio::test]", "async fn session_info_availability_nux_tooltip_snapshot() {");
  ("src/history_cell/tests.rs", 724, "tokio::test", "#[tokio::test]", "async fn session_info_preserves_styled_tooltip_links() {");
  ("src/history_cell/tests.rs", 776, "tokio::test", "#[tokio::test]", "async fn session_info_first_event_only_commits_the_header() {");
  ("src/history_cell/tests.rs", 800, "tokio::test", "#[tokio::test]", "async fn session_info_hides_tooltips_when_disabled() {");
  ("src/history_cell/tests.rs", 820, "test", "#[test]", "fn ps_output_multiline_snapshot() {");
  ("src/history_cell/tests.rs", 844, "test", "#[test]", "fn ps_output_multiline_long_command_snapshot() {");
  ("src/history_cell/tests.rs", 854, "test", "#[test]", "fn cyber_policy_error_event_snapshot() {");
  ("src/history_cell/tests.rs", 861, "test", "#[test]", "fn cyber_policy_error_event_astra_snapshot() {");
  ("src/history_cell/tests.rs", 868, "test", "#[test]", "fn cyber_policy_error_event_available_snapshot() {");
  ("src/history_cell/tests.rs", 883, "test", "#[test]", "fn safety_access_block_event_snapshot() {");
  ("src/history_cell/tests.rs", 892, "test", "#[test]", "fn cyber_policy_error_event_narrow_snapshot() {");
  ("src/history_cell/tests.rs", 899, "test", "#[test]", "fn ps_output_long_command_snapshot() {");
  ("src/history_cell/tests.rs", 911, "test", "#[test]", "fn ps_output_halfwidth_sound_marks_snapshot() {");
  ("src/history_cell/tests.rs", 921, "test", "#[test]", "fn ps_output_many_sessions_snapshot() {");
  ("src/history_cell/tests.rs", 935, "test", "#[test]", "fn ps_output_chunk_leading_whitespace_snapshot() {");
  ("src/history_cell/tests.rs", 948, "test", "#[test]", "fn error_event_oversized_input_snapshot() {");
  ("src/history_cell/tests.rs", 957, "test", "#[test]", "fn error_event_gateway_device_login_snapshot() {");
  ("src/history_cell/tests.rs", 968, "test", "#[test]", "fn error_event_bedrock_expired_signature_snapshot() {");
  ("src/history_cell/tests.rs", 993, "test", "#[test]", "fn mcp_tools_output_from_statuses_renders_status_only_servers() {");
  ("src/history_cell/tests.rs", 1031, "test", "#[test]", "fn mcp_tools_output_from_statuses_renders_verbose_inventory() {");
  ("src/history_cell/tests.rs", 1085, "test", "#[test]", "fn empty_agent_message_cell_transcript() {");
  ("src/history_cell/tests.rs", 1091, "test", "#[test]", "fn prefixed_wrapped_history_cell_indents_wrapped_lines() {");
  ("src/history_cell/tests.rs", 1114, "test", "#[test]", "fn prefixed_wrapped_history_cell_does_not_split_url_like_token() {");
  ("src/history_cell/tests.rs", 1130, "test", "#[test]", "fn unified_exec_interaction_details_do_not_split_url_like_stdin_token() {");
  ("src/history_cell/tests.rs", 1146, "test", "#[test]", "fn prefixed_wrapped_history_cell_height_matches_wrapped_rendering() {");
  ("src/history_cell/tests.rs", 1183, "test", "#[test]", "fn unified_exec_interaction_details_wrap_long_input() {");
  ("src/history_cell/tests.rs", 1221, "test", "#[test]", "fn web_search_history_cell_snapshot() {");
  ("src/history_cell/tests.rs", 1237, "test", "#[test]", "fn standalone_unix_update_available_history_cell_snapshot() {");
  ("src/history_cell/tests.rs", 1246, "test", "#[test]", "fn standalone_windows_update_available_history_cell_snapshot() {");
  ("src/history_cell/tests.rs", 1255, "test", "#[test]", "fn pnpm_update_available_history_cell_snapshot() {");
  ("src/history_cell/tests.rs", 1264, "test", "#[test]", "fn web_search_history_cell_without_detail_snapshot() {");
  ("src/history_cell/tests.rs", 1272, "test", "#[test]", "fn web_search_history_cell_truncates() {");
  ("src/history_cell/tests.rs", 1291, "test", "#[test]", "fn web_search_history_cell_short_query_does_not_wrap() {");
  ("src/history_cell/tests.rs", 1310, "test", "#[test]", "fn web_search_history_cell_transcript_snapshot() {");
  ("src/history_cell/tests.rs", 1326, "test", "#[test]", "fn active_mcp_tool_call_snapshot() {");
  ("src/history_cell/tests.rs", 1348, "test", "#[test]", "fn code_mode_tool_call_uses_title_and_preserves_full_transcript() {");
  ("src/history_cell/tests.rs", 1400, "test", "#[test]", "fn code_mode_tool_call_preserves_failure_details() {");
  ("src/history_cell/tests.rs", 1439, "test", "#[test]", "fn mcp_inventory_loading_snapshot() {");
  ("src/history_cell/tests.rs", 1447, "test", "#[test]", "fn mcp_inventory_loading_without_animations_is_stable() {");
  ("src/history_cell/tests.rs", 1457, "test", "#[test]", "fn thread_recap_loading_without_animations_snapshot() {");
  ("src/history_cell/tests.rs", 1465, "test", "#[test]", "fn completed_mcp_tool_call_success_snapshot() {");
  ("src/history_cell/tests.rs", 1496, "test", "#[test]", "fn completed_mcp_tool_call_image_after_text_snapshot() {");
  ("src/history_cell/tests.rs", 1528, "test", "#[test]", "fn completed_mcp_tool_call_accepts_data_url_image_blocks() {");
  ("src/history_cell/tests.rs", 1558, "test", "#[test]", "fn completed_mcp_tool_call_multiple_image_blocks_snapshot() {");
  ("src/history_cell/tests.rs", 1587, "test", "#[test]", "fn completed_mcp_tool_call_error_snapshot() {");
  ("src/history_cell/tests.rs", 1611, "test", "#[test]", "fn completed_mcp_tool_call_multiple_outputs_snapshot() {");
  ("src/history_cell/tests.rs", 1652, "test", "#[test]", "fn completed_mcp_tool_call_wrapped_outputs_snapshot() {");
  ("src/history_cell/tests.rs", 1685, "test", "#[test]", "fn completed_mcp_tool_call_multiple_outputs_inline_snapshot() {");
  ("src/history_cell/tests.rs", 1719, "test", "#[test]", "fn session_header_clamps_to_narrow_width() {");
  ("src/history_cell/tests.rs", 1737, "test", "#[test]", "target_os = \"windows\",");
  ("src/history_cell/tests.rs", 1738, "cfg_attr", "#[cfg_attr( target_os = \"windows\", ignore = \"snapshot path rendering differs on Windows\" )]", "fn session_header_indicates_yolo_mode() {");
  ("src/history_cell/tests.rs", 1755, "test", "#[test]", "fn session_header_truncates_halfwidth_directory() {");
  ("src/history_cell/tests.rs", 1773, "test", "#[test]", "fn yolo_mode_includes_managed_full_access_profiles() {");
  ("src/history_cell/tests.rs", 1786, "test", "#[test]", "fn yolo_mode_excludes_external_sandbox_profiles() {");
  ("src/history_cell/tests.rs", 1798, "test", "#[test]", "fn session_header_directory_center_truncates() {");
  ("src/history_cell/tests.rs", 1811, "test", "#[test]", "fn session_header_directory_front_truncates_long_segment() {");
  ("src/history_cell/tests.rs", 1822, "test", "#[test]", "fn coalesces_sequential_reads_within_one_call() {");
  ("src/history_cell/tests.rs", 1863, "test", "#[test]", "fn coalesces_reads_across_multiple_calls() {");
  ("src/history_cell/tests.rs", 1916, "test", "#[test]", "fn coalesced_reads_dedupe_names() {");
  ("src/history_cell/tests.rs", 1953, "test", "#[test]", "fn multiline_command_wraps_with_extra_indent_on_subsequent_lines() {");
  ("src/history_cell/tests.rs", 1981, "test", "#[test]", "fn single_line_command_compact_when_fits() {");
  ("src/history_cell/tests.rs", 2004, "test", "#[test]", "fn single_line_command_wraps_with_four_space_continuation() {");
  ("src/history_cell/tests.rs", 2027, "test", "#[test]", "fn single_line_command_over_highlight_limit_uses_plain_text_fallback() {");
  ("src/history_cell/tests.rs", 2051, "test", "#[test]", "fn multiline_command_without_wrap_uses_branch_then_eight_spaces() {");
  ("src/history_cell/tests.rs", 2074, "test", "#[test]", "fn multiline_command_both_lines_wrap_with_correct_prefixes() {");
  ("src/history_cell/tests.rs", 2098, "test", "#[test]", "fn stderr_tail_more_than_five_lines_snapshot() {");
  ("src/history_cell/tests.rs", 2140, "test", "#[test]", "fn ran_cell_multiline_with_stderr_snapshot() {");
  ("src/history_cell/tests.rs", 2185, "test", "#[test]", "fn user_history_cell_wraps_and_prefixes_each_line_snapshot() {");
  ("src/history_cell/tests.rs", 2205, "test", "#[test]", "fn user_history_cell_wraps_long_urls_inside_the_message_gutter() {");
  ("src/history_cell/tests.rs", 2261, "test", "#[test]", "fn user_history_cell_renders_remote_image_urls() {");
  ("src/history_cell/tests.rs", 2278, "test", "#[test]", "fn user_image_labels_follow_the_painted_prompt_surface() {");
  ("src/history_cell/tests.rs", 2318, "test", "#[test]", "fn user_history_cell_summarizes_inline_data_urls() {");
  ("src/history_cell/tests.rs", 2344, "test", "#[test]", "fn user_history_cell_numbers_multiple_remote_images() {");
  ("src/history_cell/tests.rs", 2364, "test", "#[test]", "fn user_history_cell_height_matches_rendered_lines_with_remote_images() {");
  ("src/history_cell/tests.rs", 2387, "test", "#[test]", "fn user_history_cell_trims_trailing_blank_message_lines() {");
  ("src/history_cell/tests.rs", 2407, "test", "#[test]", "fn user_history_cell_trims_trailing_blank_message_lines_with_text_elements() {");
  ("src/history_cell/tests.rs", 2431, "test", "#[test]", "fn render_uses_wrapping_for_long_url_like_line() {");
  ("src/history_cell/tests.rs", 2493, "test", "#[test]", "fn plan_update_with_note_and_wrapping_snapshot() {");
  ("src/history_cell/tests.rs", 2530, "test", "#[test]", "fn plan_update_without_note_snapshot() {");
  ("src/history_cell/tests.rs", 2552, "test", "#[test]", "fn plan_update_does_not_split_url_like_tokens_in_note_or_step() {");
  ("src/history_cell/tests.rs", 2587, "test", "#[test]", "fn reasoning_summary_block() {");
  ("src/history_cell/tests.rs", 2601, "test", "#[test]", "fn reasoning_summary_height_matches_wrapped_rendering_for_url_like_content() {");
  ("src/history_cell/tests.rs", 2645, "test", "#[test]", "fn reasoning_summary_block_returns_reasoning_cell_when_feature_disabled() {");
  ("src/history_cell/tests.rs", 2656, "tokio::test", "#[tokio::test]", "async fn reasoning_summary_block_respects_config_overrides() {");
  ("src/history_cell/tests.rs", 2669, "test", "#[test]", "fn reasoning_summary_block_falls_back_when_header_is_missing() {");
  ("src/history_cell/tests.rs", 2680, "test", "#[test]", "fn reasoning_summary_block_falls_back_when_summary_is_missing() {");
  ("src/history_cell/tests.rs", 2699, "test", "#[test]", "fn reasoning_summary_block_keeps_title_only_summary_in_expanded_transcript() {");
  ("src/history_cell/tests.rs", 2716, "test", "#[test]", "fn reasoning_summary_block_splits_header_and_summary_when_present() {");
  ("src/history_cell/tests.rs", 2730, "test", "#[test]", "fn reasoning_summary_block_hides_empty_html_comment_parts() {");
  ("src/history_cell/tests.rs", 2747, "test", "#[test]", "fn reasoning_summary_block_preserves_bold_content_after_empty_html_comment_part() {");
  ("src/history_cell/tests.rs", 2776, "test", "#[test]", "fn reasoning_summary_block_strips_header_after_leading_empty_part() {");
  ("src/history_cell/tests.rs", 2793, "test", "#[test]", "fn reasoning_summary_block_drops_empty_part_after_real_content() {");
  ("src/history_cell/tests.rs", 2810, "test", "#[test]", "fn reasoning_summary_block_preserves_literal_html_comment() {");
  ("src/history_cell/tests.rs", 2824, "test", "#[test]", "fn deprecation_notice_renders_summary_with_details() {");
  ("src/history_cell/tests.rs", 2843, "test", "#[test]", "fn legacy_zsh_migration_notice_snapshot() {");
  ("src/history_cell/tests.rs", 2855, "test", "#[test]", "fn agent_markdown_cell_renders_source_at_different_widths() {");
  ("src/history_cell/tests.rs", 2875, "test", "#[test]", "fn agent_markdown_cell_does_not_split_words_after_inline_markdown() {");
  ("src/history_cell/tests.rs", 2891, "test", "#[test]", "fn streamed_agent_list_paragraph_preserves_item_indent_when_wrapped() {");
  ("src/history_cell/tests.rs", 2915, "test", "#[test]", "fn agent_markdown_cell_narrow_width_shows_prefix_only() {");
  ("src/history_cell/tests.rs", 2924, "test", "#[test]", "fn wrapped_and_prefixed_cells_handle_tiny_widths() {");
  ("src/history_cell/tests.rs", 2966, "test", "#[test]", "fn render_clears_area_when_cell_content_shrinks() {");
  ("src/history_cell/tests.rs", 3003, "test", "#[test]", "fn agent_markdown_cell_survives_insert_history_rewrap() {");
  ("src/history_cell/tests.rs", 3028, "test", "#[test]", "fn consolidation_walker_replaces_agent_message_cells() {");
  ("src/history_cell/warnings.rs", 104, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/history_cell/warnings.rs", 105, "path", "#[path = \"warnings_tests.rs\"]", "mod tests;");
  ("src/history_cell/warnings_tests.rs", 6, "test", "#[test]", "fn usage_warnings_render_in_both_transcripts_including_composites() {");
  ("src/history_cell/warnings_tests.rs", 46, "test", "#[test]", "fn warning_count_deduplicates_messages_mcp_summaries_and_composites() {");
  ("src/ide_context/ipc.rs", 872, "cfg", "#[cfg(all(test, unix))]", "mod tests {");
  ("src/ide_context/ipc.rs", 961, "test", "#[test]", "fn primary_ipc_socket_path_uses_codex_home() {");
  ("src/ide_context/ipc.rs", 971, "test", "#[test]", "fn fetch_ide_context_prefers_primary_socket() {");
  ("src/ide_context/ipc.rs", 996, "test", "#[test]", "fn fetch_ide_context_falls_back_to_legacy_socket() {");
  ("src/ide_context/ipc.rs", 1019, "test", "#[test]", "fn fetch_ide_context_falls_back_to_uid_zero_legacy_socket() {");
  ("src/ide_context/ipc.rs", 1047, "test", "#[test]", "fn fetch_ide_context_falls_back_to_pre_migration_uid_zero_legacy_socket() {");
  ("src/ide_context/ipc.rs", 1081, "test", "#[test]", "fn fetch_ide_context_does_not_fall_back_after_primary_timeout() {");

  ]

(* ---- attribute effect semantics for this chunk ---- *)

let count_head head =
  List.length
    (List.filter (fun (_, _, h, _, _) -> h = head) embodied_entries)

(* Test harness: 473 plain #[test] versus 66
   #[tokio::test] (59 bare, five start_paused, two
   multi_thread with two worker threads), and the harness
   fn names in source order. *)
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

(* cfg gates: 91 cfg(test) of which 13 inner #![cfg(test)]
   file gates (clipboard paste, custom terminal, device
   login and dot test modules), plus unix 13, windows 4,
   all(test, unix) 2 and the android / linux-gnu /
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

(* Path redirects: the clipboard, dot, exec-cell,
   external-agent-config and history-cell test-module
   tables, ending at the history-cell warnings tests. *)
let path_redirects =
  List.filter_map
    (fun (_, _, head, attr, _) ->
      if head <> "path" then None
      else
        match A.classify attr with
        | A.Path_redirect p -> Some p
        | _ -> None)
    embodied_entries

(* The two cfg_attr gates: the test-gated ts_rs
   TypeScript export for the history render mode and the
   windows-ignore gate on the session-header snapshot. *)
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
   mentions_v2/search_catalog.rs
   optional_skill_description trims the skill description
   with Rust str::trim (Unicode White_Space) and drops it
   when empty after trimming;
   Codex_composer_reconnect_mentions_surface
   .optional_skill_description trimmed with OCaml
   String.trim (ASCII whitespace only), so an NBSP-only
   description was kept and NBSP / ideographic-space
   padding survived. *)
let attribute_clipboard_worker_ide_context_pin =
  List.length embodied_entries = 700
  && count_head "test" = 473 && count_head "cfg" = 114
  && count_head "tokio::test" = 66
  && count_head "path" = 45 && count_head "cfg_attr" = 2
  && List.for_all
       (fun (_, _, _, attr, _) ->
         match A.classify attr with
         | A.Other_attribute _ -> false
         | _ -> true)
       embodied_entries
  && List.length harness_kinds = 539
  && List.length
       (List.filter (fun k -> k = "test") harness_kinds)
     = 473
  && List.length
       (List.filter (fun k -> k = "tokio::test") harness_kinds)
     = 66
  && tokio_runtime_args
     = [ "start_paused = true"; "start_paused = true";
         "start_paused = true"; "start_paused = true";
         "start_paused = true";
         "flavor = \"multi_thread\", worker_threads = 2";
         "flavor = \"multi_thread\", worker_threads = 2" ]
  && List.length harness_fn_names = 539
  && List.hd harness_fn_names
     = "test_tuis_paste_their_own_clipboard_and_primary_selections"
  && List.nth harness_fn_names 538
     = "fetch_ide_context_does_not_fall_back_after_primary_timeout"
  && List.length cfg_gate_exprs = 114
  && count_cfg_expr "test" = 91
  && count_cfg_expr "unix" = 13
  && count_cfg_expr "windows" = 4
  && count_cfg_expr "all(test, unix)" = 2
  && count_cfg_expr
       "all(test, not(target_os = \"android\"))"
     = 1
  && count_cfg_expr
       "not(all(target_os = \"linux\", target_env = \"gnu\"))"
     = 1
  && count_cfg_expr
       "any(target_os = \"linux\", target_os = \"macos\")"
     = 1
  && count_cfg_expr
       "any(target_os = \"macos\", target_os = \"linux\")"
     = 1
  && inner_cfg_count = 13
  && List.length path_redirects = 45
  && List.hd path_redirects = "worker_tests.rs"
  && List.nth path_redirects 44 = "warnings_tests.rs"
  && cfg_attr_gates
     = [ ( "test",
           "derive(ts_rs::TS), ts(export_to = \"statusline.d.ts\", rename = \"DisplayMode\")" );
         ( "target_os = \"windows\"",
           "ignore = \"snapshot path rendering differs on Windows\"" ) ]
  && Codex_composer_reconnect_mentions_surface
     .optional_skill_description "\194\160"
     = None
  && Codex_composer_reconnect_mentions_surface
     .optional_skill_description
       "\227\128\128value\227\128\128"
     = Some "value"
  && Codex_composer_reconnect_mentions_surface
     .optional_skill_description "  value  "
     = Some "value"
