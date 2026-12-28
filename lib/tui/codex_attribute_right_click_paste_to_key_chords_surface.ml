(* Attribute semantics surface: seventh embodied chunk of
   the attribute-occurrence census (completeness deepening
   round forty-five).  Upstream codex-rs/tui at 52baeae.
   This chunk continues the test-harness / test-gate layer
   with the next 350 occurrences in path order after round
   forty-four's app/right_click_paste_tests.rs:73
   #[tokio::test] (app/right_click_paste_tests.rs:107
   #[cfg(not(target_os = "android"))] ..
   app/tests/key_chords.rs:1753 #[tokio::test];
   tokio::test 218, cfg 73, test 47, path 12).  Each entry
   carries source, line, head, full attribute text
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
  ("src/app/right_click_paste_tests.rs", 107, "cfg", "#[cfg(not(target_os = \"android\"))]", "async fn keyboard_guide_modifier_preserves_pending_right_click_paste() -> Result<()> {");
  ("src/app/right_click_paste_tests.rs", 108, "tokio::test", "#[tokio::test]", "async fn keyboard_guide_modifier_preserves_pending_right_click_paste() -> Result<()> {");
  ("src/app/safety_buffering.rs", 311, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/app/safety_buffering.rs", 312, "path", "#[path = \"safety_buffering_tests.rs\"]", "mod tests;");
  ("src/app/safety_buffering_tests.rs", 19, "test", "#[test]", "fn retry_rejects_a_stale_or_in_progress_turn() {");
  ("src/app/safety_buffering_tests.rs", 37, "test", "#[test]", "fn retry_accepts_a_targeted_latest_turn_and_its_completed_predecessor() {");
  ("src/app/session_lifecycle.rs", 1312, "cfg", "#[cfg(test)]", "let retained = retained.or_else(|| {");
  ("src/app/session_lifecycle.rs", 2482, "cfg", "#[cfg(test)]", "mod tests {");
  ("src/app/session_lifecycle.rs", 2486, "test", "#[test]", "fn closed_state_for_thread_read_error_preserves_live_state_without_cache_on_transient_error() {");
  ("src/app/session_lifecycle.rs", 2497, "test", "#[test]", "fn closed_state_for_thread_read_error_marks_terminal_uncached_threads_closed() {");
  ("src/app/session_lifecycle.rs", 2508, "test", "#[test]", "fn include_turns_fallback_detection_handles_unmaterialized_and_ephemeral_threads() {");
  ("src/app/side.rs", 75, "cfg", "#[cfg(test)]", "mod tests {");
  ("src/app/side.rs", 84, "test", "#[test]", "fn side_boundary_prompt_marks_inherited_history_reference_only() {");
  ("src/app/side.rs", 108, "test", "#[test]", "fn side_start_error_message_explains_missing_first_prompt() {");
  ("src/app/side.rs", 120, "test", "#[test]", "fn side_start_error_message_uses_generic_start_wording() {");
  ("src/app/side.rs", 130, "test", "#[test]", "fn side_developer_instructions_appends_existing_policy() {");
  ("src/app/sidebar_agent_status.rs", 179, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/app/sidebar_agent_status.rs", 180, "path", "#[path = \"sidebar_agent_status_tests.rs\"]", "mod tests;");
  ("src/app/sidebar_agent_status_tests.rs", 1, "cfg", "#![cfg(test)]", "use super::*;");
  ("src/app/sidebar_agent_status_tests.rs", 13, "test", "#[test]", "fn idle_preserves_explicit_outcome_until_new_work() {");
  ("src/app/sidebar_agent_status_tests.rs", 102, "tokio::test", "#[tokio::test]", "async fn chooser_lists_subagents_by_observed_outcome() -> color_eyre::Result<()> {");
  ("src/app/sidebar_agent_status_tests.rs", 184, "tokio::test", "#[tokio::test]", "async fn discovery_updates_provisional_status_without_overwriting_newer_outcomes()");
  ("src/app/sidebar_agent_status_tests.rs", 433, "tokio::test", "#[tokio::test]", "async fn opens_agent_transcript_beside_parent_and_returns_to_chooser() -> color_eyre::Result<()> {");
  ("src/app/sidebar_document/cloud_tests.rs", 1, "cfg", "#![cfg(test)]", "//! Check the source computer survives replay, streaming and sidebar activation.");
  ("src/app/sidebar_document/cloud_tests.rs", 23, "tokio::test", "#[tokio::test]", "async fn live_and_saved_cloud_replies_open_the_original_computers_file() -> Result<()> {");
  ("src/app/sidebar_document/cloud_tests.rs", 201, "tokio::test", "#[tokio::test]", "async fn parked_links_use_the_streaming_computer_before_completion() -> Result<()> {");
  ("src/app/sidebar_document/diff.rs", 11, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/app/sidebar_document/diff.rs", 12, "path", "#[path = \"diff_tests.rs\"]", "mod tests;");
  ("src/app/sidebar_document/diff_tests.rs", 1, "cfg", "#![cfg(test)]", "use super::*;");
  ("src/app/sidebar_document/diff_tests.rs", 36, "tokio::test", "#[tokio::test]", "async fn slash_diff_opens_one_reader_and_only_the_latest_result_updates_it() -> Result<()> {");
  ("src/app/sidebar_document/diff_tests.rs", 146, "tokio::test", "#[tokio::test]", "async fn large_diff_keeps_its_last_hunk_visible_across_resize_and_refresh() -> Result<()> {");
  ("src/app/sidebar_document/path_actions.rs", 389, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/app/sidebar_document/path_actions.rs", 390, "path", "#[path = \"path_actions_tests.rs\"]", "mod tests;");
  ("src/app/sidebar_document/path_actions_tests.rs", 1, "cfg", "#![cfg(test)]", "use super::*;");
  ("src/app/sidebar_document/path_actions_tests.rs", 4, "cfg", "#[cfg(not(windows))]", "use crate::sidebar_file::Viewer;");
  ("src/app/sidebar_document/path_actions_tests.rs", 9, "test", "#[test]", "fn launch_and_copy_do_not_hide_each_others_errors() {");
  ("src/app/sidebar_document/path_actions_tests.rs", 42, "test", "#[test]", "fn unconfirmed_copy_reveals_path_and_feedback_expires() {");
  ("src/app/sidebar_document/path_actions_tests.rs", 63, "test", "#[test]", "fn dismissal_keeps_copy_feedback_without_reopening_the_path() {");
  ("src/app/sidebar_document/path_actions_tests.rs", 82, "cfg", "#[cfg(not(windows))]", "async fn local_media_keeps_click_targets_when_shortcuts_conflict() -> color_eyre::Result<()> {");
  ("src/app/sidebar_document/path_actions_tests.rs", 83, "tokio::test", "#[tokio::test]", "async fn local_media_keeps_click_targets_when_shortcuts_conflict() -> color_eyre::Result<()> {");
  ("src/app/sidebar_document/path_actions_tests.rs", 106, "cfg", "#[cfg(target_os = \"linux\")]", "insta::assert_snapshot!(ratatui::text::Text::from(narrow).to_string(), @\"");
  ("src/app/sidebar_document/path_actions_tests.rs", 112, "cfg", "#[cfg(not(target_os = \"linux\"))]", "insta::assert_snapshot!(ratatui::text::Text::from(narrow).to_string(), @\"");
  ("src/app/sidebar_document/path_actions_tests.rs", 158, "cfg", "#[cfg(target_os = \"linux\")]", "insta::assert_snapshot!(footer(&mut actions, &keys, HintFocus::Active), @\"esc close \xc2\xb7 o open with\xe2\x80\xa6 \xc2\xb7 f show in folder \xc2\xb7 c copy path \xc2\xb7 p show");
  ("src/app/sidebar_document/path_actions_tests.rs", 160, "cfg", "#[cfg(not(target_os = \"linux\"))]", "insta::assert_snapshot!(footer(&mut actions, &keys, HintFocus::Active), @\"esc close \xc2\xb7 o open \xc2\xb7 f show in Finder \xc2\xb7 c copy path \xc2\xb7 p show path\"");
  ("src/app/sidebar_document/path_actions_tests.rs", 175, "cfg", "#[cfg(target_os = \"linux\")]", "insta::assert_snapshot!(footer(&mut actions, &keys, HintFocus::Inactive), @\"open with\xe2\x80\xa6 \xc2\xb7 show in folder \xc2\xb7 copy path \xc2\xb7 show path\");");
  ("src/app/sidebar_document/path_actions_tests.rs", 177, "cfg", "#[cfg(not(target_os = \"linux\"))]", "insta::assert_snapshot!(footer(&mut actions, &keys, HintFocus::Inactive), @\"open \xc2\xb7 show in Finder \xc2\xb7 copy path \xc2\xb7 show path\");");
  ("src/app/sidebar_document/path_actions_tests.rs", 209, "cfg", "#[cfg(target_os = \"macos\")]", "async fn failed_reveal_keeps_finder_and_path_buttons_available() -> color_eyre::Result<()> {");
  ("src/app/sidebar_document/path_actions_tests.rs", 210, "tokio::test", "#[tokio::test]", "async fn failed_reveal_keeps_finder_and_path_buttons_available() -> color_eyre::Result<()> {");
  ("src/app/sidebar_document/path_actions_tests.rs", 237, "cfg", "#[cfg(unix)]", "async fn file_identity_and_open_eligibility_are_independent_of_text_preview()");
  ("src/app/sidebar_document/path_actions_tests.rs", 238, "tokio::test", "#[tokio::test]", "async fn file_identity_and_open_eligibility_are_independent_of_text_preview()");
  ("src/app/sidebar_document/path_actions_tests.rs", 276, "cfg", "#[cfg(not(windows))]", "async fn image_actions_fit_the_remaining_rows() -> color_eyre::Result<()> {");
  ("src/app/sidebar_document/path_actions_tests.rs", 277, "tokio::test", "#[tokio::test]", "async fn image_actions_fit_the_remaining_rows() -> color_eyre::Result<()> {");
  ("src/app/sidebar_document/path_actions_tests.rs", 304, "cfg", "#[cfg(target_os = \"linux\")]", "insta::assert_snapshot!(normal, @\"");
  ("src/app/sidebar_document/path_actions_tests.rs", 317, "cfg", "#[cfg(not(target_os = \"linux\"))]", "insta::assert_snapshot!(normal, @\"");
  ("src/app/sidebar_document/path_actions_tests.rs", 335, "cfg", "#[cfg(target_os = \"linux\")]", "insta::assert_snapshot!(narrow, @\"");
  ("src/app/sidebar_document/path_actions_tests.rs", 347, "cfg", "#[cfg(not(target_os = \"linux\"))]", "insta::assert_snapshot!(narrow, @\"");
  ("src/app/sidebar_document/path_actions_tests.rs", 372, "cfg", "#[cfg(target_os = \"linux\")]", "insta::assert_snapshot!(render(&mut actions, 34, 5), @\"");
  ("src/app/sidebar_document/path_actions_tests.rs", 380, "cfg", "#[cfg(not(target_os = \"linux\"))]", "insta::assert_snapshot!(render(&mut actions, 34, 5), @\"");
  ("src/app/sidebar_document/path_actions_tests.rs", 405, "cfg", "#[cfg(windows)]", "async fn windows_files_use_notepad_only_for_text_and_reject_replacements() -> color_eyre::Result<()>");
  ("src/app/sidebar_document/path_actions_tests.rs", 406, "tokio::test", "#[tokio::test]", "async fn windows_files_use_notepad_only_for_text_and_reject_replacements() -> color_eyre::Result<()>");
  ("src/app/sidebar_document.rs", 12, "cfg", "#[cfg(test)]", "mod cloud_tests;");
  ("src/app/sidebar_document.rs", 13, "path", "#[path = \"sidebar_document/cloud_tests.rs\"]", "mod cloud_tests;");
  ("src/app/sidebar_document.rs", 1598, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/app/sidebar_document.rs", 1599, "path", "#[path = \"sidebar_document_tests.rs\"]", "mod tests;");
  ("src/app/sidebar_document.rs", 1602, "cfg", "#[cfg(all(test, windows))]", "mod windows_preview_tests;");
  ("src/app/sidebar_document.rs", 1603, "path", "#[path = \"sidebar_windows_preview_tests.rs\"]", "mod windows_preview_tests;");
  ("src/app/sidebar_document_tests.rs", 1, "cfg", "#![cfg(test)]", "use super::*;");
  ("src/app/sidebar_document_tests.rs", 2, "cfg", "#![cfg(not(windows))]", "use super::*;");
  ("src/app/sidebar_document_tests.rs", 20, "tokio::test", "#[tokio::test]", "async fn sidebar_links_restore_hidden_and_unfocused_tabs_until_a_manual_switch() -> Result<()> {");
  ("src/app/sidebar_document_tests.rs", 134, "test", "#[test]", "fn focused_markdown_link_opens_read_only_preview_only_with_workspace() -> Result<()> {");
  ("src/app/sidebar_document_tests.rs", 1247, "cfg", "#[cfg(unix)]", "async fn folder_retry_symlink_updates_and_matching_tabs() -> Result<()> {");
  ("src/app/sidebar_document_tests.rs", 1248, "tokio::test", "#[tokio::test]", "async fn folder_retry_symlink_updates_and_matching_tabs() -> Result<()> {");
  ("src/app/sidebar_document_tests.rs", 1379, "test", "#[test]", "fn closing_a_preview_waits_for_image_decoding() -> Result<()> {");
  ("src/app/sidebar_document_tests.rs", 1409, "tokio::test", "#[tokio::test]", "async fn binary_preview_notice_depends_on_contents() -> Result<()> {");
  ("src/app/sidebar_document_tests.rs", 1460, "test", "#[test]", "fn preview_error_keeps_the_filename_visible_in_a_narrow_pane() -> Result<()> {");
  ("src/app/sidebar_document_tests.rs", 1516, "test", "#[test]", "fn file_ranges_clamp_to_source_and_keep_grapheme_offsets() {");
  ("src/app/sidebar_document_tests.rs", 1558, "test", "#[test]", "fn file_ranges_highlight_wrapped_rows_and_blank_lines() {");
  ("src/app/sidebar_document_tests.rs", 1576, "test", "#[test]", "fn file_ranges_keep_syntax_foregrounds_on_light_dark_and_unknown_backgrounds() {");
  ("src/app/sidebar_files.rs", 516, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/app/sidebar_files.rs", 517, "path", "#[path = \"sidebar_files_tests.rs\"]", "mod tests;");
  ("src/app/sidebar_files_tests.rs", 1, "cfg", "#![cfg(test)]", "use super::*;");
  ("src/app/sidebar_files_tests.rs", 18, "test", "#[test]", "fn foreign_server_paths_can_be_previewed_by_the_app_server() {");
  ("src/app/sidebar_files_tests.rs", 33, "test", "#[test]", "fn posix_drive_names_are_local_but_network_shares_stay_display_only() {");
  ("src/app/sidebar_files_tests.rs", 66, "test", "#[test]", "fn sidebar_files_chooser_matches_the_grouped_file_inventory() -> color_eyre::eyre::Result<()> {");
  ("src/app/sidebar_files_tests.rs", 376, "test", "#[test]", "fn sidebar_files_follow_latest_mentions_and_preserve_selection() {");
  ("src/app/sidebar_files_tests.rs", 402, "test", "#[test]", "fn sidebar_files_scrolls_the_body_without_wrapping_or_moving_the_wheel_selection() {");
  ("src/app/sidebar_files_tests.rs", 522, "test", "#[test]", "fn files_from_missed_pages_precede_older_cached_paths_and_reader_opens() {");
  ("src/app/sidebar_files_tests.rs", 549, "test", "#[test]", "fn sidebar_files_keeps_remote_paths_for_the_owning_reader() {");
  ("src/app/sidebar_files_tests.rs", 582, "test", "#[test]", "fn sidebar_files_skip_local_directories_and_keep_extensionless_files()");
  ("src/app/sidebar_files_tests.rs", 619, "test", "#[test]", "fn sidebar_files_respect_page_boundaries_for_typed_voice_and_review_items() {");
  ("src/app/sidebar_open_in_codex_tests.rs", 1, "cfg", "#![cfg(test)]", "use super::sidebar::PaneFocus;");
  ("src/app/sidebar_open_in_codex_tests.rs", 26, "tokio::test", "#[tokio::test]", "async fn open_in_codex_reveals_a_file_when_the_calling_thread_returns() -> Result<()> {");
  ("src/app/sidebar_windows_preview_tests.rs", 1, "cfg", "#![cfg(test)]", "//! Exercise local text reads through the embedded server and the sidebar renderer.");
  ("src/app/sidebar_windows_preview_tests.rs", 15, "tokio::test", "#[tokio::test]", "async fn windows_text_preview_uses_the_workspace_and_existing_reader() -> Result<()> {");
  ("src/app/sidebar_windows_preview_tests.rs", 184, "tokio::test", "#[tokio::test(start_paused = true)]", "async fn windows_preview_recovers_when_an_editor_releases_its_write_handle() -> Result<()> {");
  ("src/app/sidebar_windows_preview_tests.rs", 217, "tokio::test", "#[tokio::test]", "async fn windows_tabs_preserve_the_spelling_of_each_file() -> Result<()> {");
  ("src/app/sidebar_windows_preview_tests.rs", 246, "tokio::test", "#[tokio::test(start_paused = true)]", "async fn windows_load_deadline_covers_verification_and_retry_ignores_unchanged_metadata()");
  ("src/app/startup.rs", 1484, "cfg", "#[cfg(test)]", "_test_codex_home: None,");
  ("src/app/startup_prompts.rs", 429, "cfg", "#[cfg(test)]", "mod tests {");
  ("src/app/startup_prompts.rs", 439, "test", "#[test]", "fn normalize_harness_overrides_resolves_relative_add_dirs() -> Result<()> {");
  ("src/app/startup_prompts.rs", 499, "test", "#[test]", "fn skill_load_warning_state_reemits_after_error_clears() {");
  ("src/app/startup_prompts.rs", 515, "test", "#[test]", "fn skill_load_warning_state_displays_new_message_for_active_path() {");
  ("src/app/startup_prompts.rs", 531, "test", "#[test]", "fn skill_load_warnings_suppress_repeats_until_cleared() {");
  ("src/app/startup_prompts.rs", 553, "test", "#[test]", "fn repeated_active_skill_load_warning_renders_once() {");
  ("src/app/status_line_settings.rs", 62, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/app/status_line_settings.rs", 63, "path", "#[path = \"status_line_settings_tests.rs\"]", "mod tests;");
  ("src/app/status_line_settings_tests.rs", 1, "cfg", "#![cfg(test)]", "use crate::AppServerTarget;");
  ("src/app/status_line_settings_tests.rs", 13, "tokio::test", "#[tokio::test]", "async fn remote_session_saves_to_the_active_local_profile() -> anyhow::Result<()> {");
  ("src/app/status_line_settings_tests.rs", 102, "tokio::test", "#[tokio::test]", "async fn failed_write_preserves_the_file_and_the_live_selection() -> anyhow::Result<()> {");
  ("src/app/status_line_settings_tests.rs", 144, "tokio::test", "#[tokio::test]", "async fn reloading_the_local_provider_preserves_the_server_feature_gate() {");
  ("src/app/statusline_picker.rs", 323, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/app/statusline_picker.rs", 324, "path", "#[path = \"statusline_picker_tests.rs\"]", "mod tests;");
  ("src/app/statusline_picker_tests.rs", 1, "cfg", "#![cfg(test)]", "//! Verify focus during discovery and the handoff from a saved selection to the reader.");
  ("src/app/statusline_picker_tests.rs", 40, "tokio::test", "#[tokio::test(start_paused = true)]", "async fn quick_second_enter_opens_the_statusline_picker_without_selecting() -> anyhow::Result<()> {");
  ("src/app/statusline_picker_tests.rs", 85, "tokio::test", "#[tokio::test]", "async fn statusline_create_is_ignored_after_dismissing_setup() -> anyhow::Result<()> {");
  ("src/app/statusline_picker_tests.rs", 111, "tokio::test", "#[tokio::test(start_paused = true)]", "async fn statusline_picker_disconnect_leaves_the_item_editor_open() -> anyhow::Result<()> {");
  ("src/app/statusline_picker_tests.rs", 147, "tokio::test", "#[tokio::test(start_paused = true)]", "async fn discovery_batch_keeps_the_highlight() -> anyhow::Result<()> {");
  ("src/app/statusline_picker_tests.rs", 221, "tokio::test", "#[tokio::test(start_paused = true)]", "async fn discovery_only_starts_a_reader_on_explicit_selection() -> anyhow::Result<()> {");
  ("src/app/statusline_picker_tests.rs", 271, "tokio::test", "#[tokio::test]", "async fn discovery_shows_a_bounded_warning_without_rpc_details() -> anyhow::Result<()> {");
  ("src/app/terminal_resume.rs", 298, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/app/terminal_resume.rs", 299, "path", "#[path = \"terminal_resume_tests.rs\"]", "mod tests;");
  ("src/app/terminal_resume_tests.rs", 1, "cfg", "#![cfg(test)]", "use super::*;");
  ("src/app/terminal_resume_tests.rs", 4, "cfg", "#[cfg(unix)]", "use crate::app::tests::test_thread_session;");
  ("src/app/terminal_resume_tests.rs", 6, "cfg", "#[cfg(unix)]", "use futures::FutureExt;");
  ("src/app/terminal_resume_tests.rs", 8, "cfg", "#[cfg(unix)]", "use pretty_assertions::assert_eq;");
  ("src/app/terminal_resume_tests.rs", 18, "test", "#[test]", "fn restore_requires_the_default_codex_home() -> std::io::Result<()> {");
  ("src/app/terminal_resume_tests.rs", 26, "cfg", "#[cfg(not(unix))]", "fn resume_requires_platform_executable_checks() {");
  ("src/app/terminal_resume_tests.rs", 27, "test", "#[test]", "fn resume_requires_platform_executable_checks() {");
  ("src/app/terminal_resume_tests.rs", 32, "cfg", "#[cfg(unix)]", "fn validates_the_native_path_and_redacts_the_token() {");
  ("src/app/terminal_resume_tests.rs", 33, "test", "#[test]", "fn validates_the_native_path_and_redacts_the_token() {");
  ("src/app/terminal_resume_tests.rs", 47, "cfg", "#[cfg(unix)]", "fn confirmed_session(cwd: &Path) -> ThreadSessionState {");
  ("src/app/terminal_resume_tests.rs", 64, "cfg", "#[cfg(unix)]", "async fn saved_chat_switch_handoff_and_clear() -> std::io::Result<()> {");
  ("src/app/terminal_resume_tests.rs", 65, "tokio::test", "#[tokio::test]", "async fn saved_chat_switch_handoff_and_clear() -> std::io::Result<()> {");
  ("src/app/terminal_resume_tests.rs", 131, "cfg", "#[cfg(unix)]", "async fn background_side_grants_withdraw_and_recheck_the_parent_record() -> color_eyre::Result<()> {");
  ("src/app/terminal_resume_tests.rs", 132, "tokio::test", "#[tokio::test]", "async fn background_side_grants_withdraw_and_recheck_the_parent_record() -> color_eyre::Result<()> {");
  ("src/app/tests/active_reconnect_tests.rs", 15, "cfg", "#[cfg(windows)]", "async fn disconnect_releases_pending_editor_input() {");
  ("src/app/tests/active_reconnect_tests.rs", 16, "tokio::test", "#[tokio::test]", "async fn disconnect_releases_pending_editor_input() {");
  ("src/app/tests/active_reconnect_tests.rs", 32, "tokio::test", "#[tokio::test]", "async fn reconnect_restores_history_permissions_and_resumes_unsent_input() -> Result<()> {");
  ("src/app/tests/active_reconnect_tests.rs", 592, "tokio::test", "#[tokio::test]", "async fn reconnect_reconciles_offscreen_pending_profile_before_restoring_permissions() -> Result<()>");
  ("src/app/tests/active_reconnect_tests.rs", 755, "tokio::test", "#[tokio::test]", "async fn reconnect_undoes_daybreak_only_if_the_model_switch_did_not_commit() -> Result<()> {");
  ("src/app/tests/active_reconnect_tests.rs", 813, "tokio::test", "#[tokio::test]", "async fn reconnect_exhaustion_and_unknown_initial_thread_stay_offline() -> Result<()> {");
  ("src/app/tests/active_reconnect_tests.rs", 936, "tokio::test", "#[tokio::test]", "async fn reconnect_timeout_during_typing_requires_confirming_draft_loss() -> Result<()> {");
  ("src/app/tests/active_reconnect_tests.rs", 997, "tokio::test", "#[tokio::test]", "async fn reconnect_allows_slow_hydration_but_bounds_a_stalled_server() -> Result<()> {");
  ("src/app/tests/active_reconnect_tests.rs", 1153, "tokio::test", "#[tokio::test]", "async fn interrupt_failure_reaches_its_original_store_while_another_backend_is_offline()");
  ("src/app/tests/active_reconnect_tests.rs", 1197, "tokio::test", "#[tokio::test]", "async fn interrupt_failure_displays_once_when_replay_beats_live_delivery() -> Result<()> {");
  ("src/app/tests/advanced_reasoning_tests.rs", 7, "tokio::test", "#[tokio::test]", "async fn fork_current_session_preserves_conversation_ultra() -> Result<()> {");
  ("src/app/tests/advanced_reasoning_tests.rs", 75, "tokio::test", "#[tokio::test]", "async fn switching_from_ultra_thread_restores_configured_plan_effort() {");
  ("src/app/tests/advanced_reasoning_tests.rs", 131, "tokio::test", "#[tokio::test]", "async fn switching_threads_restores_session_speed_for_the_next_turn() {");
  ("src/app/tests/agents_navigation_tests.rs", 18, "tokio::test", "#[tokio::test]", "async fn passive_parent_receives_late_branch_headline_and_copy_feedback_once() -> Result<()> {");
  ("src/app/tests/agents_navigation_tests.rs", 83, "tokio::test", "#[tokio::test]", "async fn selecting_loaded_threads_keeps_local_history_and_the_edit_position() -> Result<()> {");
  ("src/app/tests/agents_navigation_tests.rs", 145, "tokio::test", "#[tokio::test]", "async fn selecting_a_thread_after_lost_events_refreshes_it_and_keeps_the_draft() -> Result<()> {");
  ("src/app/tests/agents_navigation_tests.rs", 177, "tokio::test", "#[tokio::test]", "async fn clearing_focus_keeps_unread_events_on_the_original_thread() -> Result<()> {");
  ("src/app/tests/agents_navigation_tests.rs", 210, "tokio::test", "#[tokio::test]", "async fn agents_navigation_opens_the_command_center_on_every_target() -> Result<()> {");
  ("src/app/tests/agents_navigation_tests.rs", 256, "tokio::test", "#[tokio::test]", "async fn held_vim_open_key_cannot_trigger_a_remapped_stop() -> Result<()> {");
  ("src/app/tests/agents_navigation_tests.rs", 304, "tokio::test", "#[tokio::test]", "async fn externally_archived_thread_keeps_advertised_agents_navigation() -> Result<()> {");
  ("src/app/tests/agents_navigation_tests.rs", 390, "tokio::test", "#[tokio::test]", "async fn provider_error_opens_command_center_with_left() -> Result<()> {");
  ("src/app/tests/agents_navigation_tests.rs", 435, "tokio::test", "#[tokio::test]", "async fn pending_windows_sandbox_setup_blocks_thread_replacement() -> Result<()> {");
  ("src/app/tests/agents_navigation_tests.rs", 486, "tokio::test", "#[tokio::test]", "async fn refresh_agent_picker_thread_liveness_prunes_closed_metadata_only_threads() -> Result<()> {");
  ("src/app/tests/agents_navigation_tests.rs", 511, "test", "#[test]", "fn thread_links_navigate_and_missing_threads_preserve_the_draft() -> Result<()> {");
  ("src/app/tests/agents_navigation_tests.rs", 856, "tokio::test", "#[tokio::test]", "async fn collab_history_resolves_replayed_and_live_names_in_background() -> Result<()> {");
  ("src/app/tests/approvals_reviewer_error_tests.rs", 5, "tokio::test", "#[tokio::test]", "async fn approvals_reviewer_error_retains_config_cause() -> Result<()> {");
  ("src/app/tests/archived_thread_tests.rs", 1, "cfg", "#![cfg(test)]", "use super::*;");
  ("src/app/tests/archived_thread_tests.rs", 6, "tokio::test", "#[tokio::test]", "async fn archived_thread_notice_blocks_input_and_unarchives_with_draft() -> Result<()> {");
  ("src/app/tests/archived_thread_tests.rs", 159, "tokio::test", "#[tokio::test]", "async fn archived_thread_notice_retains_draft_when_recovery_fails() -> Result<()> {");
  ("src/app/tests/archived_thread_tests.rs", 213, "tokio::test", "#[tokio::test]", "async fn unarchived_child_writer_conflict_preserves_retry_notice_and_draft() -> Result<()> {");
  ("src/app/tests/backend_banner_fallback_tests.rs", 49, "tokio::test", "#[tokio::test]", "async fn backend_banner_fallback_updates_task_settings_and_keeps_notice() -> Result<()> {");
  ("src/app/tests/backend_banner_fallback_tests.rs", 180, "tokio::test", "#[tokio::test]", "async fn backend_banner_fallback_uses_current_task_and_accepted_generation() -> Result<()> {");
  ("src/app/tests/backend_banner_fallback_tests.rs", 233, "tokio::test", "#[tokio::test]", "async fn returning_to_a_parked_task_releases_its_first_prompt_on_the_recovered_model() -> Result<()>");
  ("src/app/tests/backend_banner_fallback_tests.rs", 274, "tokio::test", "#[tokio::test]", "async fn backend_banner_fallback_keeps_existing_recovery_without_candidate() -> Result<()> {");
  ("src/app/tests/backend_banner_fallback_tests.rs", 312, "tokio::test", "#[tokio::test]", "async fn backend_banner_fallback_handles_settings_failure_and_queued_manual_selection() -> Result<()>");
  ("src/app/tests/backend_banner_fallback_tests.rs", 478, "tokio::test", "#[tokio::test]", "async fn backend_banner_fallback_preserves_permissions_for_first_eligible_cyber_model() -> Result<()>");
  ("src/app/tests/backend_banner_recovery_tests.rs", 58, "tokio::test", "#[tokio::test]", "async fn new_chat_without_a_chatgpt_account_rejects_stale_recovery() -> Result<()> {");
  ("src/app/tests/backend_banner_recovery_tests.rs", 123, "tokio::test", "#[tokio::test]", "async fn luna_reserve_periodic_refresh_adapts_without_an_experiment_banner() -> Result<()> {");
  ("src/app/tests/backend_banner_recovery_tests.rs", 196, "tokio::test", "#[tokio::test]", "async fn backend_banner_limit_error_refreshes_again_after_intervening_rolling_hard_stop()");
  ("src/app/tests/backend_banner_recovery_tests.rs", 369, "test", "#[test]", "fn backend_banner_recovery_follows_rolling_invalidation_without_another_error() {");
  ("src/app/tests/backend_banner_recovery_tests.rs", 383, "tokio::test", "#[tokio::test]", "async fn backend_banner_rolling_only_recovery_holds_new_input() -> Result<()> {");
  ("src/app/tests/backend_banner_recovery_tests.rs", 434, "tokio::test", "#[tokio::test]", "async fn backend_banner_account_changes_invalidate_pending_recovery() -> Result<()> {");
  ("src/app/tests/backend_banner_recovery_tests.rs", 494, "tokio::test", "#[tokio::test]", "async fn backend_banner_reset_redemption_rejects_pre_reset_content() -> Result<()> {");
  ("src/app/tests/backend_banner_recovery_tests.rs", 593, "test", "#[test]", "fn backend_banner_post_reset_read_preserves_newer_recovery_hold() {");
  ("src/app/tests/backend_banner_recovery_tests.rs", 628, "test", "#[test]", "fn backend_banner_recovery_coalesces_until_newer_epoch_can_be_read() {");
  ("src/app/tests/backend_banner_startup_tests.rs", 7, "tokio::test", "#[tokio::test]", "async fn backend_banner_fallback_applies_before_initial_and_queued_startup_prompts() -> Result<()> {");
  ("src/app/tests/backend_event_tests.rs", 15, "tokio::test", "#[tokio::test]", "async fn background_archive_and_delete_remove_only_owned_rows() -> Result<()> {");
  ("src/app/tests/backend_event_tests.rs", 172, "tokio::test", "#[tokio::test]", "async fn foreign_backend_events_leave_thread_cache_and_connection_untouched() -> Result<()> {");
  ("src/app/tests/backend_event_tests.rs", 318, "tokio::test", "#[tokio::test]", "async fn transport_events_retain_the_session_backend() -> Result<()> {");
  ("src/app/tests/backend_ownership_tests.rs", 16, "tokio::test", "#[tokio::test]", "async fn foreign_backend_selection_cannot_resume_same_id_or_unarchive() -> Result<()> {");
  ("src/app/tests/backend_ownership_tests.rs", 162, "tokio::test", "#[tokio::test]", "async fn cancelled_saved_opening_keeps_a_concurrent_background_subscription() -> Result<()> {");
  ("src/app/tests/backend_ownership_tests.rs", 205, "tokio::test", "#[tokio::test]", "async fn saved_release_preserves_only_a_competing_foreground_resume() -> Result<()> {");
  ("src/app/tests/backend_ownership_tests.rs", 259, "tokio::test", "#[tokio::test]", "async fn failed_background_resume_releases_only_unclaimed_subscriptions() -> Result<()> {");
  ("src/app/tests/backend_ownership_tests.rs", 355, "tokio::test", "#[tokio::test]", "async fn selected_view_reserves_its_thread_before_backend_registration() -> Result<()> {");
  ("src/app/tests/backend_ownership_tests.rs", 374, "tokio::test", "#[tokio::test]", "async fn startup_fallback_requires_no_established_backend() -> Result<()> {");
  ("src/app/tests/backend_ownership_tests.rs", 432, "tokio::test", "#[tokio::test]", "async fn auxiliary_picker_connection_preserves_backend_selection() -> Result<()> {");
  ("src/app/tests/backend_ownership_tests.rs", 487, "tokio::test", "#[tokio::test]", "async fn startup_rejects_foreign_resume_and_fork_before_requests() -> Result<()> {");
  ("src/app/tests/backend_ownership_tests.rs", 532, "tokio::test", "#[tokio::test]", "async fn prepared_resume_cannot_activate_through_another_backend() -> Result<()> {");
  ("src/app/tests/backend_ownership_tests.rs", 581, "tokio::test", "#[tokio::test]", "async fn read_only_resume_reconciles_receipts_before_writable_retry() -> Result<()> {");
  ("src/app/tests/backend_sessions_tests.rs", 29, "tokio::test", "#[tokio::test]", "async fn local_and_hosted_editors_offer_connected_cloud_tasks() -> Result<()> {");
  ("src/app/tests/backend_sessions_tests.rs", 261, "tokio::test", "#[tokio::test]", "async fn late_cloud_discovery_preserves_the_local_draft_and_owns_shutdown() -> Result<()> {");
  ("src/app/tests/backend_sessions_tests.rs", 347, "tokio::test", "#[tokio::test]", "async fn backend_sessions_parked_request_does_not_hide_disconnect() -> Result<()> {");
  ("src/app/tests/backend_sessions_tests.rs", 548, "tokio::test", "#[tokio::test]", "async fn backend_sessions_poll_three_sources_and_isolate_closed_or_paused_streams() -> Result<()> {");
  ("src/app/tests/background_exit_tests.rs", 4, "tokio::test", "#[tokio::test]", "async fn external_writer_view_quits_with_ctrl_c_or_q() -> Result<()> {");
  ("src/app/tests/background_exit_tests.rs", 42, "tokio::test", "#[tokio::test]", "async fn embedded_quit_confirms_stopping_a_running_side_conversation() -> Result<()> {");
  ("src/app/tests/background_exit_tests.rs", 78, "tokio::test", "#[tokio::test]", "async fn external_writer_view_preserves_draft_from_keys_and_paste() -> Result<()> {");
  ("src/app/tests/background_exit_tests.rs", 148, "tokio::test", "#[tokio::test]", "async fn external_writer_view_opens_agents_with_left_and_vim_h() -> Result<()> {");
  ("src/app/tests/background_exit_tests.rs", 193, "tokio::test", "#[tokio::test]", "async fn external_writer_view_respects_remapped_left() -> Result<()> {");
  ("src/app/tests/background_exit_tests.rs", 238, "tokio::test", "#[tokio::test]", "async fn daemon_disconnect_exit_summary_before_and_after_turn_completion() -> Result<()> {");
  ("src/app/tests/background_exit_tests.rs", 332, "tokio::test", "#[tokio::test]", "async fn remote_disconnect_exit_summary_does_not_require_a_local_rollout_or_print_credentials() {");
  ("src/app/tests/background_exit_tests.rs", 362, "tokio::test", "#[tokio::test]", "async fn embedded_exit_keeps_the_session_summary() {");
  ("src/app/tests/background_exit_tests.rs", 437, "tokio::test", "#[tokio::test]", "async fn daemon_ctrl_c_shows_background_exit_menu_and_escape_dismisses_it() -> Result<()> {");
  ("src/app/tests/background_exit_tests.rs", 472, "tokio::test", "#[tokio::test]", "async fn cancel_task_interrupts_without_exiting() -> Result<()> {");
  ("src/app/tests/background_exit_tests.rs", 498, "tokio::test", "#[tokio::test]", "async fn run_in_background_detaches_without_interrupting_main_or_side_threads() -> Result<()> {");
  ("src/app/tests/background_exit_tests.rs", 531, "tokio::test", "#[tokio::test]", "async fn exit_interrupts_before_requesting_shutdown() -> Result<()> {");
  ("src/app/tests/background_exit_tests.rs", 671, "tokio::test", "#[tokio::test]", "async fn daemon_ctrl_c_closes_running_side_thread_and_returns_to_parent() -> Result<()> {");
  ("src/app/tests/background_exit_tests.rs", 701, "tokio::test", "#[tokio::test]", "async fn daemon_ctrl_c_hides_background_exit_for_running_background_side_thread() -> Result<()> {");
  ("src/app/tests/background_exit_tests.rs", 748, "tokio::test", "#[tokio::test]", "async fn daemon_ctrl_c_hides_background_exit_with_queued_follow_up() -> Result<()> {");
  ("src/app/tests/background_exit_tests.rs", 771, "tokio::test", "#[tokio::test]", "async fn non_daemon_ctrl_c_keeps_interrupt_behavior() -> Result<()> {");
  ("src/app/tests/background_exit_tests.rs", 797, "tokio::test", "#[tokio::test]", "async fn daemon_ctrl_c_with_draft_preserves_composer_cancellation() -> Result<()> {");
  ("src/app/tests/background_exit_tests.rs", 817, "tokio::test", "#[tokio::test]", "async fn daemon_ctrl_c_during_paste_burst_does_not_show_exit_menu() -> Result<()> {");
  ("src/app/tests/background_exit_tests.rs", 837, "tokio::test", "#[tokio::test]", "async fn daemon_ctrl_c_during_mcp_startup_does_not_show_background_exit_menu() -> Result<()> {");
  ("src/app/tests/background_reconnect_tests.rs", 1, "cfg", "#![cfg(test)]", "//! Recovery of a daemon that disconnects while Cloud owns the selected editor.");
  ("src/app/tests/background_reconnect_tests.rs", 12, "tokio::test", "#[tokio::test]", "async fn local_daemon_reconnects_while_cloud_keeps_its_draft() -> Result<()> {");
  ("src/app/tests/background_task_defaults_tests.rs", 63, "tokio::test", "#[tokio::test]", "async fn command_center_new_keeps_startup_draft_visible_through_handoff() -> Result<()> {");
  ("src/app/tests/background_task_defaults_tests.rs", 139, "tokio::test", "#[tokio::test]", "async fn review_regression_agents_overview_creation_is_fresh_but_returning_is_not() -> Result<()> {");
  ("src/app/tests/background_task_defaults_tests.rs", 205, "tokio::test", "#[tokio::test]", "async fn command_center_new_reads_server_defaults_for_actual_destination() -> Result<()> {");
  ("src/app/tests/background_task_defaults_tests.rs", 435, "tokio::test", "#[tokio::test]", "async fn command_center_new_preserves_explicit_choices_and_managed_defaults() -> Result<()> {");
  ("src/app/tests/background_task_defaults_tests.rs", 546, "tokio::test", "#[tokio::test]", "async fn command_center_new_read_failure_keeps_overview_and_does_not_start() -> Result<()> {");
  ("src/app/tests/background_task_defaults_tests.rs", 647, "tokio::test", "#[tokio::test]", "async fn command_center_new_preserves_permissions_across_sessions() -> Result<()> {");
  ("src/app/tests/background_task_defaults_tests.rs", 713, "tokio::test", "#[tokio::test]", "async fn command_center_new_preserves_only_selected_server_profiles() -> Result<()> {");
  ("src/app/tests/background_task_defaults_tests.rs", 894, "tokio::test", "#[tokio::test]", "async fn command_center_new_restores_blank_drafts_and_builtin_permissions() -> Result<()> {");
  ("src/app/tests/background_task_defaults_tests.rs", 1100, "tokio::test", "#[tokio::test]", "async fn command_center_new_checkout_and_worktree_preserve_source_and_default_branch() -> Result<()>");
  ("src/app/tests/browsing_pagination_tests.rs", 10, "tokio::test", "#[tokio::test]", "async fn browsing_loads_before_the_oldest_prompt_after_a_partial_answer() -> Result<()> {");
  ("src/app/tests/buffered_replay.rs", 42, "tokio::test", "#[tokio::test]", "async fn refreshed_active_reasoning_accepts_later_deltas_and_complete_summary() {");
  ("src/app/tests/buffered_replay.rs", 193, "test", "#[test]", "fn buffered_replay_keeps_unfinished_and_unrelated_deltas_in_order() {");
  ("src/app/tests/buffered_replay.rs", 234, "test", "#[test]", "fn evicted_voice_delegation_marker_still_suppresses_private_replay() {");
  ("src/app/tests/buffered_replay.rs", 348, "test", "#[test]", "fn saved_voice_turn_suppresses_reasoning_without_hiding_typed_reasoning() {");
  ("src/app/tests/buffered_replay.rs", 395, "test", "#[test]", "fn snapshot_keeps_typed_output_before_voice_handoff_in_the_same_turn() {");
  ("src/app/tests/buffered_replay.rs", 472, "test", "#[test]", "fn snapshot_keeps_typed_item_completed_after_voice_handoff() {");
  ("src/app/tests/buffered_replay.rs", 542, "tokio::test", "#[tokio::test]", "async fn voice_handoff_replay_keeps_public_reasoning_and_hides_private_reasoning() {");
  ("src/app/tests/buffered_replay.rs", 689, "tokio::test", "#[tokio::test]", "async fn switching_back_to_a_long_running_turn_preserves_steering() {");
  ("src/app/tests/buffered_replay.rs", 736, "tokio::test", "#[tokio::test]", "async fn buffered_replay_renders_completed_text_without_streaming_again() {");
  ("src/app/tests/buffered_replay.rs", 763, "test", "#[test]", "fn buffered_replay_preserves_text_before_interactive_requests() {");
  ("src/app/tests/buffered_replay.rs", 787, "tokio::test", "#[tokio::test]", "async fn misalignment_buffered_replay_preserves_input_after_continuation() {");
  ("src/app/tests/buffered_replay.rs", 902, "tokio::test", "#[tokio::test]", "async fn misalignment_replay_blocks_when_turn_start_was_evicted() {");
  ("src/app/tests/buffered_replay.rs", 966, "tokio::test", "#[tokio::test]", "async fn foreground_events_keep_arrival_order_beyond_the_replay_capacity() -> Result<()> {");
  ("src/app/tests/buffered_replay.rs", 997, "tokio::test", "#[tokio::test]", "async fn active_history_batch_is_delivered_without_replay_buffering() -> Result<()> {");
  ("src/app/tests/cloud_feedback_tests.rs", 1, "cfg", "#![cfg(test)]", "//! Exercise Cloud feedback from consent through receipt delivery across editor changes.");
  ("src/app/tests/cloud_feedback_tests.rs", 13, "tokio::test", "#[tokio::test]", "async fn cloud_feedback_survives_failed_reconnect_only_in_its_original_thread() -> Result<()> {");
  ("src/app/tests/cloud_feedback_tests.rs", 47, "tokio::test", "#[tokio::test]", "async fn cloud_feedback_shares_only_the_consented_threads_history() -> Result<()> {");
  ("src/app/tests/cloud_rows_tests.rs", 1, "cfg", "#![cfg(test)]", "//! A visible Cloud task keeps its editor while history and live events arrive.");
  ("src/app/tests/cloud_rows_tests.rs", 49, "tokio::test", "#[tokio::test]", "async fn cloud_replies_can_finish_in_either_order_without_initial_history() -> Result<()> {");
  ("src/app/tests/cloud_rows_tests.rs", 97, "tokio::test", "#[tokio::test]", "async fn starting_a_cloud_task_cancels_the_previous_editors_retry() -> Result<()> {");
  ("src/app/tests/cloud_rows_tests.rs", 103, "tokio::test", "#[tokio::test]", "async fn forking_a_connecting_cloud_task_does_not_reselect_the_parent() -> Result<()> {");
  ("src/app/tests/cloud_rows_tests.rs", 109, "tokio::test", "#[tokio::test]", "async fn resume_picker_revokes_a_pending_cloud_selection() -> Result<()> {");
  ("src/app/tests/cloud_rows_tests.rs", 115, "tokio::test", "#[tokio::test]", "async fn resuming_the_terminal_rechecks_cloud_login_before_installing_history() -> Result<()> {");
  ("src/app/tests/cloud_rows_tests.rs", 121, "tokio::test", "#[tokio::test]", "async fn editor_return_rechecks_cloud_login_before_installing_history() -> Result<()> {");
  ("src/app/tests/cloud_rows_tests.rs", 127, "tokio::test", "#[tokio::test]", "async fn held_visible_cloud_row_opens_a_real_editor_and_reuses_its_history() -> Result<()> {");
  ("src/app/tests/cloud_rows_tests.rs", 133, "tokio::test", "#[tokio::test]", "async fn archived_cloud_task_opens_read_only_and_cancels_only_the_send() -> Result<()> {");
  ("src/app/tests/cloud_rows_tests.rs", 616, "tokio::test", "#[tokio::test]", "async fn opening_a_preloaded_cloud_thread_fills_the_collapsed_viewport() -> Result<()> {");
  ("src/app/tests/command_auth_daybreak_tests.rs", 8, "tokio::test", "#[tokio::test]", "async fn loaded_threads_keep_their_own_model_access_metadata() -> Result<()> {");
  ("src/app/tests/command_auth_daybreak_tests.rs", 64, "tokio::test", "#[tokio::test]", "async fn command_auth_daybreak_refresh_respects_server_forwarding() -> Result<()> {");
  ("src/app/tests/config_toggles_tests.rs", 1, "cfg", "#![cfg(test)]", "//! Hold completions across focus and connection changes while recording the actual writes.");
  ("src/app/tests/config_toggles_tests.rs", 51, "tokio::test", "#[tokio::test]", "async fn queued_toggles_stay_on_their_connection_across_backend_switches() -> Result<()> {");
  ("src/app/tests/config_toggles_tests.rs", 146, "tokio::test", "#[tokio::test]", "async fn queued_plugin_toggles_follow_the_live_connection_and_latest_tab_press() -> Result<()> {");
  ("src/app/tests/config_toggles_tests.rs", 216, "tokio::test", "#[tokio::test]", "async fn overridden_enable_and_failed_disable_leave_the_plugin_disabled() -> Result<()> {");
  ("src/app/tests/connector_policy.rs", 7, "tokio::test", "#[tokio::test]", "async fn installed_connector_mentions_ignore_stale_thread_workspace_and_account() -> Result<()> {");
  ("src/app/tests/connector_policy.rs", 64, "tokio::test", "#[tokio::test]", "async fn queued_connector_fetches_are_bound_to_their_original_account() -> Result<()> {");
  ("src/app/tests/connector_policy.rs", 99, "tokio::test", "#[tokio::test]", "async fn app_list_notifications_revalidate_installed_mentions_and_the_current_directory()");
  ("src/app/tests/conversation_width_tests.rs", 1, "cfg", "#![cfg(test)]", "use super::*;");
  ("src/app/tests/conversation_width_tests.rs", 6, "tokio::test", "#[tokio::test]", "async fn max_conversation_width_caps_the_owned_pane_without_moving_it() {");
  ("src/app/tests/conversation_width_tests.rs", 31, "tokio::test", "#[tokio::test]", "async fn max_conversation_width_caps_the_inline_frame_without_resizing_the_terminal() -> Result<()>");
  ("src/app/tests/conversation_width_tests.rs", 46, "tokio::test", "#[tokio::test]", "async fn max_conversation_width_keeps_fullscreen_shell_links_on_continuation_rows() -> Result<()> {");
  ("src/app/tests/conversation_width_tests.rs", 121, "tokio::test", "#[tokio::test]", "async fn split_status_lines_reflow_across_focus_switches() -> Result<()> {");
  ("src/app/tests/conversation_width_tests.rs", 277, "tokio::test", "#[tokio::test]", "async fn max_conversation_width_reloads_on_resume_picker_exit() -> Result<()> {");
  ("src/app/tests/conversation_width_tests.rs", 316, "tokio::test", "#[tokio::test]", "async fn max_conversation_width_keeps_full_access_dialog_centered_over_capped_backdrop()");
  ("src/app/tests/conversation_width_tests.rs", 341, "tokio::test", "#[tokio::test]", "async fn max_conversation_width_replays_inline_history_on_resume_picker_exit() -> Result<()> {");
  ("src/app/tests/copy_mode_tests.rs", 5, "tokio::test", "#[tokio::test]", "async fn empty_owned_copy_reports_feedback() -> Result<()> {");
  ("src/app/tests/disconnect_tests.rs", 19, "path", "#[path = \"background_reconnect_tests.rs\"]", "mod background_reconnect;");
  ("src/app/tests/disconnect_tests.rs", 28, "tokio::test", "#[tokio::test]", "async fn lost_mutation_reply_preserves_work_without_resubmitting() -> Result<()> {");
  ("src/app/tests/disconnect_tests.rs", 255, "tokio::test", "#[tokio::test]", "async fn disconnected_command_center_keeps_input_and_blocks_actions() -> Result<()> {");
  ("src/app/tests/disconnect_tests.rs", 312, "tokio::test", "#[tokio::test]", "async fn disconnected_config_panel_keeps_input() -> Result<()> {");
  ("src/app/tests/disconnect_tests.rs", 385, "tokio::test", "#[tokio::test]", "async fn remote_disconnect_retires_voice_before_reconnecting() -> Result<()> {");
  ("src/app/tests/disconnect_tests.rs", 506, "tokio::test", "#[tokio::test]", "async fn reconnect_rechecks_managed_statusline_before_resuming_a_saved_provider() -> Result<()> {");
  ("src/app/tests/disconnect_tests.rs", 601, "tokio::test", "#[tokio::test]", "async fn lost_initial_thread_reply_keeps_startup_draft_offline() -> Result<()> {");
  ("src/app/tests/disconnect_tests.rs", 682, "tokio::test", "#[tokio::test]", "async fn rejected_initial_thread_start_reconnects_and_submits_prompt_once() -> Result<()> {");
  ("src/app/tests/external_writer_fork_tests.rs", 9, "tokio::test", "#[tokio::test]", "async fn external_writer_fork_shortcut_respects_input_ownership() -> Result<()> {");
  ("src/app/tests/external_writer_fork_tests.rs", 118, "tokio::test", "#[tokio::test]", "async fn external_writer_fork_opens_editable_thread_without_taking_source_lease() -> Result<()> {");
  ("src/app/tests/external_writer_fork_tests.rs", 253, "tokio::test", "#[tokio::test]", "async fn external_writer_fork_failure_keeps_the_locked_view_and_draft() -> Result<()> {");
  ("src/app/tests/fork_workspace_roots_tests.rs", 12, "tokio::test", "#[tokio::test]", "async fn remote_fork_dispatch_preserves_server_workspace_roots() -> Result<()> {");
  ("src/app/tests/fork_workspace_roots_tests.rs", 17, "tokio::test", "#[tokio::test]", "async fn local_daemon_fork_dispatch_preserves_idle_source_and_children() -> Result<()> {");
  ("src/app/tests/fresh_sparkle_tests.rs", 87, "tokio::test", "#[tokio::test]", "async fn only_a_confirmed_empty_new_task_shows_the_sparkle() -> Result<()> {");
  ("src/app/tests/fresh_sparkle_tests.rs", 139, "tokio::test", "#[tokio::test]", "async fn disconnected_sparkle_input_routed_by_app_consumes_the_opportunity_without_drawing()");
  ("src/app/tests/fresh_sparkle_tests.rs", 187, "tokio::test", "#[tokio::test]", "async fn commands_can_precede_the_sparkle_but_inserted_or_typed_drafts_cannot() -> Result<()> {");
  ("src/app/tests/fresh_sparkle_tests.rs", 284, "tokio::test", "#[tokio::test]", "async fn overlays_shortcuts_and_key_chords_leave_the_main_sparkle_untouched() -> Result<()> {");
  ("src/app/tests/fresh_sparkle_tests.rs", 347, "tokio::test", "#[tokio::test]", "async fn a_command_pending_on_fresh_astra_start_can_finish_before_the_sparkle() -> Result<()> {");
  ("src/app/tests/fresh_sparkle_tests.rs", 375, "tokio::test", "#[tokio::test]", "async fn only_confirmed_picker_model_changes_can_arm_the_sparkle() -> Result<()> {");
  ("src/app/tests/fresh_sparkle_tests.rs", 482, "tokio::test", "#[tokio::test]", "async fn astra_picker_confirms_the_model_at_application_after_an_automatic_update() -> Result<()> {");
  ("src/app/tests/fresh_sparkle_tests.rs", 581, "test", "#[test]", "fn astra_picker_xhigh_applies_on_a_bounded_stack() -> Result<()> {");
  ("src/app/tests/fresh_sparkle_tests.rs", 654, "tokio::test", "#[tokio::test]", "async fn session_only_astra_picker_shows_stars_only_on_an_untouched_task() -> Result<()> {");
  ("src/app/tests/fresh_sparkle_tests.rs", 744, "tokio::test", "#[tokio::test]", "async fn a_read_only_command_can_return_to_active_stars_but_mention_ends_them() -> Result<()> {");
  ("src/app/tests/fresh_sparkle_tests.rs", 774, "tokio::test", "#[tokio::test]", "async fn early_input_and_real_work_consume_the_sparkle() -> Result<()> {");
  ("src/app/tests/history_hydration_tests.rs", 123, "tokio::test", "#[tokio::test]", "async fn history_hydration_metadata_tracks_missing_turns_and_stale_completions_keep_new_request()");
  ("src/app/tests/history_hydration_tests.rs", 269, "tokio::test", "#[tokio::test]", "async fn history_hydration_archived_retry_uses_first_attempt_runtime_settings() -> Result<()> {");
  ("src/app/tests/history_hydration_tests.rs", 358, "tokio::test", "#[tokio::test]", "async fn incomplete_history_blocks_transcript_copy_save_and_replacement() -> Result<()> {");
  ("src/app/tests/history_hydration_tests.rs", 497, "tokio::test", "#[tokio::test]", "async fn cloud_complete_transcript_includes_error_from_an_older_zero_item_turn() -> Result<()> {");
  ("src/app/tests/home_cleanup_tests.rs", 6, "tokio::test", "#[tokio::test]", "async fn app_home_survives_widget_replacement_until_app_drop() {");
  ("src/app/tests/key_chords.rs", 19, "cfg", "#[cfg(unix)]", "use crate::pager_overlay::TranscriptHistoryState;");
  ("src/app/tests/key_chords.rs", 100, "tokio::test", "#[tokio::test]", "async fn kitty_control_keys_fall_back_when_the_layout_binding_is_inactive() -> Result<()> {");
  ("src/app/tests/key_chords.rs", 142, "tokio::test", "#[tokio::test]", "async fn kitty_control_keys_dispatch_active_layout_bindings_before_fixed_shortcuts() -> Result<()> {");
  ("src/app/tests/key_chords.rs", 162, "tokio::test", "#[tokio::test]", "async fn kitty_physical_ctrl_c_cancels_approval_with_safe_layout_accept_binding() -> Result<()> {");
  ("src/app/tests/key_chords.rs", 204, "tokio::test", "#[tokio::test]", "async fn kitty_physical_ctrl_c_cannot_confirm_full_access_through_list_binding() -> Result<()> {");
  ("src/app/tests/key_chords.rs", 269, "tokio::test", "#[tokio::test]", "async fn kitty_physical_ctrl_c_cannot_approve_guardian_denial_through_list_binding() -> Result<()> {");
  ("src/app/tests/key_chords.rs", 349, "tokio::test", "#[tokio::test]", "async fn empty_thread_backend_chord_preserves_draft_until_first_submission() -> Result<()> {");
  ("src/app/tests/key_chords.rs", 433, "tokio::test", "#[tokio::test]", "async fn vim_buffer_jumps_route_default_chords_in_normal_and_operator_contexts() -> Result<()> {");
  ("src/app/tests/key_chords.rs", 472, "tokio::test", "#[tokio::test]", "async fn vim_count_survives_only_completed_chords() -> Result<()> {");
  ("src/app/tests/key_chords.rs", 507, "tokio::test", "#[tokio::test]", "async fn focus_loss_cancels_count_with_pending_vim_chord() -> Result<()> {");
  ("src/app/tests/key_chords.rs", 528, "tokio::test", "#[tokio::test]", "async fn vim_count_clears_when_a_chord_times_out() -> Result<()> {");
  ("src/app/tests/key_chords.rs", 565, "tokio::test", "#[tokio::test]", "async fn global_chord_keeps_hints_and_completes_before_deadline() -> Result<()> {");
  ("src/app/tests/key_chords.rs", 630, "tokio::test", "#[tokio::test]", "async fn command_center_focus_releases_held_shortcut_modifiers() -> Result<()> {");
  ("src/app/tests/key_chords.rs", 660, "tokio::test", "#[tokio::test]", "async fn queued_modifier_report_preserves_shortcut_guide_chord() -> Result<()> {");
  ("src/app/tests/key_chords.rs", 697, "tokio::test", "#[tokio::test]", "async fn completed_global_chords_toggle_output_and_request_external_editor() -> Result<()> {");
  ("src/app/tests/key_chords.rs", 745, "tokio::test", "#[tokio::test]", "async fn disconnected_command_popup_accepts_the_composer_submit_chord() -> Result<()> {");
  ("src/app/tests/key_chords.rs", 769, "tokio::test", "#[tokio::test]", "async fn composer_submit_chord_works_with_slash_argument_popup() -> Result<()> {");
  ("src/app/tests/key_chords.rs", 794, "tokio::test", "#[tokio::test]", "async fn wrong_second_stroke_passes_through_but_escape_is_consumed() -> Result<()> {");
  ("src/app/tests/key_chords.rs", 813, "tokio::test", "#[tokio::test]", "async fn config_editor_chord_preserves_physical_completion_key_until_release() -> Result<()> {");
  ("src/app/tests/key_chords.rs", 881, "tokio::test", "#[tokio::test]", "async fn queued_config_handoff_observes_a_consumed_chord_prefix() -> Result<()> {");
  ("src/app/tests/key_chords.rs", 914, "cfg", "#[cfg(unix)]", "async fn legacy_terminal_recovers_vim_escape_before_normal_commands() -> Result<()> {");
  ("src/app/tests/key_chords.rs", 915, "tokio::test", "#[tokio::test]", "async fn legacy_terminal_recovers_vim_escape_before_normal_commands() -> Result<()> {");
  ("src/app/tests/key_chords.rs", 958, "cfg", "#[cfg(unix)]", "async fn legacy_terminal_preserves_default_and_configured_editor_alt_bindings() -> Result<()> {");
  ("src/app/tests/key_chords.rs", 959, "tokio::test", "#[tokio::test]", "async fn legacy_terminal_preserves_default_and_configured_editor_alt_bindings() -> Result<()> {");
  ("src/app/tests/key_chords.rs", 1000, "cfg", "#[cfg(unix)]", "async fn legacy_terminal_preserves_active_global_alt_shortcuts() -> Result<()> {");
  ("src/app/tests/key_chords.rs", 1001, "tokio::test", "#[tokio::test]", "async fn legacy_terminal_preserves_active_global_alt_shortcuts() -> Result<()> {");
  ("src/app/tests/key_chords.rs", 1030, "cfg", "#[cfg(unix)]", "async fn owned_transcript_alt_jumps_preserve_legacy_vim_insert_and_draft() -> Result<()> {");
  ("src/app/tests/key_chords.rs", 1031, "tokio::test", "#[tokio::test]", "async fn owned_transcript_alt_jumps_preserve_legacy_vim_insert_and_draft() -> Result<()> {");
  ("src/app/tests/key_chords.rs", 1094, "cfg", "#[cfg(unix)]", "async fn legacy_terminal_preserves_configured_composer_alt_shortcuts() -> Result<()> {");
  ("src/app/tests/key_chords.rs", 1095, "tokio::test", "#[tokio::test]", "async fn legacy_terminal_preserves_configured_composer_alt_shortcuts() -> Result<()> {");
  ("src/app/tests/key_chords.rs", 1127, "cfg", "#[cfg(unix)]", "async fn terminal_fallbacks_preserve_active_chord_strokes() -> Result<()> {");
  ("src/app/tests/key_chords.rs", 1128, "tokio::test", "#[tokio::test]", "async fn terminal_fallbacks_preserve_active_chord_strokes() -> Result<()> {");
  ("src/app/tests/key_chords.rs", 1171, "cfg", "#[cfg(unix)]", "async fn legacy_terminal_preserves_image_paste_without_reading_clipboard() -> Result<()> {");
  ("src/app/tests/key_chords.rs", 1172, "tokio::test", "#[tokio::test]", "async fn legacy_terminal_preserves_image_paste_without_reading_clipboard() -> Result<()> {");
  ("src/app/tests/key_chords.rs", 1199, "cfg", "#[cfg(target_os = \"macos\")]", "async fn legacy_terminal_preserves_agent_shortcuts_without_editor_word_bindings() -> Result<()> {");
  ("src/app/tests/key_chords.rs", 1200, "tokio::test", "#[tokio::test]", "async fn legacy_terminal_preserves_agent_shortcuts_without_editor_word_bindings() -> Result<()> {");
  ("src/app/tests/key_chords.rs", 1233, "tokio::test", "#[tokio::test]", "async fn vim_escape_recovery_preserves_enhanced_terminals_and_altgr() -> Result<()> {");
  ("src/app/tests/key_chords.rs", 1267, "cfg", "#[cfg(unix)]", "async fn recovered_vim_escape_cancels_a_pending_key_chord_first() -> Result<()> {");
  ("src/app/tests/key_chords.rs", 1268, "tokio::test", "#[tokio::test]", "async fn recovered_vim_escape_cancels_a_pending_key_chord_first() -> Result<()> {");
  ("src/app/tests/key_chords.rs", 1301, "tokio::test", "#[tokio::test]", "async fn physical_dispatch_band_events_are_dropped() -> Result<()> {");
  ("src/app/tests/key_chords.rs", 1324, "tokio::test", "#[tokio::test]", "async fn physical_chords_route_list_and_mixed_request_input_modals() -> Result<()> {");
  ("src/app/tests/key_chords.rs", 1413, "tokio::test", "#[tokio::test]", "async fn dashboard_chord_hint_survives_refresh_and_clears_on_cancel() -> Result<()> {");
  ("src/app/tests/key_chords.rs", 1445, "tokio::test", "#[tokio::test]", "async fn command_center_chords_do_not_capture_search_text() -> Result<()> {");
  ("src/app/tests/key_chords.rs", 1474, "tokio::test", "#[tokio::test]", "async fn preset_menu_keys_take_precedence_over_transcript_find() -> Result<()> {");
  ("src/app/tests/key_chords.rs", 1498, "tokio::test", "#[tokio::test]", "async fn transcript_fixed_keys_take_precedence_over_pager_chord_prefixes() -> Result<()> {");
  ("src/app/tests/key_chords.rs", 1668, "tokio::test", "#[tokio::test]", "async fn selection_after_live_commit_uses_the_refreshed_frame() -> Result<()> {");
  ("src/app/tests/key_chords.rs", 1753, "tokio::test", "#[tokio::test]", "async fn pane_direction_without_neighbor_preserves_fresh_typing() -> Result<()> {");
  ]

(* ---- attribute effect semantics for this chunk ---- *)

let count_head head =
  List.length
    (List.filter (fun (_, _, h, _, _) -> h = head) embodied_entries)

(* Test harness: #[test] versus #[tokio::test], the tokio
   runtime arguments (six start_paused timers in this
   chunk), and the harness fn names in source order. *)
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

(* cfg gates: cfg(test) test-module gates, outer and inner
   (#![cfg(test)] at the top of a *_tests.rs file), plus
   the platform gates this chunk is rich in -- unix /
   not(unix), windows / not(windows) (one inner),
   target_os linux / macos / not(linux) / not(android)
   and all(test, windows) on individual tests. *)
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

(* #[path = ".."] test-module redirects, in source
   order. *)
let path_redirects =
  List.filter_map
    (fun (_, _, head, attr, _) ->
      if head <> "path" then None
      else
        match A.classify attr with
        | A.Path_redirect target -> Some target
        | _ -> None)
    embodied_entries

let attribute_right_click_paste_key_chords_pin =
  List.length embodied_entries = 350
  && count_head "tokio::test" = 218
  && count_head "cfg" = 73 && count_head "test" = 47
  && count_head "path" = 12
  && List.for_all
       (fun (_, _, _, attr, _) ->
         match A.classify attr with
         | A.Other_attribute _ -> false
         | _ -> true)
       embodied_entries
  && List.length harness_kinds = 265
  && List.length
       (List.filter (fun k -> k = "test") harness_kinds)
     = 47
  && List.length
       (List.filter (fun k -> k = "tokio::test") harness_kinds)
     = 218
  && tokio_runtime_args
     = [ "start_paused = true"; "start_paused = true";
         "start_paused = true"; "start_paused = true";
         "start_paused = true"; "start_paused = true" ]
  && List.length harness_fn_names = 265
  && List.hd harness_fn_names
     = "keyboard_guide_modifier_preserves_pending_right_click_paste"
  && List.nth harness_fn_names 264
     = "pane_direction_without_neighbor_preserves_fresh_typing"
  && List.length cfg_gate_exprs = 73
  && count_cfg_expr "not(target_os = \"android\")" = 1 && count_cfg_expr "test" = 32 && count_cfg_expr "not(windows)" = 4 && count_cfg_expr "target_os = \"linux\"" = 6 && count_cfg_expr "not(target_os = \"linux\")" = 6 && count_cfg_expr "target_os = \"macos\"" = 2 && count_cfg_expr "unix" = 18 && count_cfg_expr "windows" = 2 && count_cfg_expr "all(test, windows)" = 1 && count_cfg_expr "not(unix)" = 1
  && inner_cfg_count = 18
  && path_redirects = [ "safety_buffering_tests.rs"; "sidebar_agent_status_tests.rs"; "diff_tests.rs"; "path_actions_tests.rs"; "sidebar_document/cloud_tests.rs"; "sidebar_document_tests.rs"; "sidebar_windows_preview_tests.rs"; "sidebar_files_tests.rs"; "status_line_settings_tests.rs"; "statusline_picker_tests.rs"; "terminal_resume_tests.rs"; "background_reconnect_tests.rs" ]
  (* Production deviation fixed this round:
     sidebar_document/diff.rs cells treats text that is
     empty after Rust str::trim (Unicode White_Space) as
     a single empty chunk; diff_chunks trimmed with
     OCaml String.trim (ASCII whitespace only), so an
     NBSP-only diff was chunked as content. *)
  && Codex_sidebar_document.diff_chunks "\194\160"
     = [ "" ]
  && Codex_sidebar_document.diff_chunks
       "\227\128\128" = [ "" ]
  && Codex_sidebar_document.diff_chunks "a\nb"
     = [ "a\nb" ]
