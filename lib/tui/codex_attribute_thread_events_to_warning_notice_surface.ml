(* Attribute semantics surface: ninth embodied chunk of
   the attribute-occurrence census (completeness deepening
   round forty-seven).  Upstream codex-rs/tui at 52baeae.
   This chunk continues the test-harness / test-gate layer
   with the next 700 occurrences in path order after round
   forty-six's app/thread_events.rs:1659 #[test]
   (app/thread_events.rs:1689 #[test] ..
   bottom_pane/chat_composer/warning_notice.rs:104
   #[cfg(test)]; test 444, tokio::test 113, cfg 98,
   path 43, derive 2), taking the next 700 entries of the
   transcript_composer_to_feedback_view residual module
   (1,058 -> 358 remaining there).  Each entry carries
   source, line, head, full attribute text
   (whitespace-collapsed) and target line, moved verbatim
   out of the codex_attribute_residual_* registry.  The
   effect classifier in
   codex_attribute_activation_to_app_event_surface gives
   every embodied attribute its semantic effect
   (Test_harness with tokio runtime arguments, Cfg_gate,
   Path_redirect, Derive_traits).  ococ overlap: registry
   only, no replacement. *)

module A = Codex_attribute_activation_to_app_event_surface

type entry = string * int * string * string * string

let embodied_entries : entry list =
  [
  ("src/app/thread_events.rs", 1689, "test", "#[test]", "fn buffered_voice_handoff_retains_only_preexisting_typed_reasoning() {");
  ("src/app/thread_goal_actions.rs", 459, "cfg", "#[cfg(test)]", "mod tests {");
  ("src/app/thread_goal_actions.rs", 467, "tokio::test", "#[tokio::test]", "async fn thread_goal_pause_after_replacement_suggests_retry() {");
  ("src/app/thread_goal_actions.rs", 512, "test", "#[test]", "fn thread_goal_error_message_explains_temporary_session() {");
  ("src/app/thread_goal_actions.rs", 525, "test", "#[test]", "fn thread_goal_ephemeral_error_message_renders_snapshot() {");
  ("src/app/thread_goal_actions.rs", 548, "test", "#[test]", "fn thread_goal_error_message_preserves_generic_failure_context() {");
  ("src/app/thread_goal_actions.rs", 559, "test", "#[test]", "fn completed_goal_does_not_require_replace_confirmation() {");
  ("src/app/thread_goal_actions.rs", 566, "test", "#[test]", "fn unfinished_goals_require_replace_confirmation() {");
  ("src/app/thread_routing.rs", 2579, "cfg", "#[cfg(test)]", "mod tests {");
  ("src/app/thread_routing.rs", 2598, "tokio::test", "#[tokio::test]", "async fn turn_permissions_use_active_profile_when_available() {");
  ("src/app/thread_routing.rs", 2615, "tokio::test", "#[tokio::test]", "async fn turn_permissions_preserve_server_snapshot_without_local_override() {");
  ("src/app/thread_routing.rs", 2632, "tokio::test", "#[tokio::test]", "async fn turn_permissions_send_legacy_sandbox_for_local_override() {");
  ("src/app/thread_session_state.rs", 142, "cfg", "#[cfg(test)]", "mod tests {");
  ("src/app/thread_session_state.rs", 205, "tokio::test", "#[tokio::test]", "async fn permission_settings_sync_updates_active_snapshot_without_rewriting_side_thread() {");
  ("src/app/thread_session_state.rs", 294, "tokio::test", "#[tokio::test]", "async fn permission_settings_sync_preserves_active_profile_only_rules() {");
  ("src/app/thread_session_state.rs", 358, "tokio::test", "#[tokio::test]", "async fn service_tier_sync_updates_active_cached_session() {");
  ("src/app/thread_session_state.rs", 398, "tokio::test", "#[tokio::test]", "async fn reconstructed_session_uses_target_lineage_and_active_permissions() {");
  ("src/app/thread_title.rs", 621, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/app/thread_title.rs", 622, "path", "#[path = \"thread_title_tests.rs\"]", "mod tests;");
  ("src/app/thread_title_tests.rs", 39, "test", "#[test]", "fn first_title_keeps_the_request_after_a_long_preamble() {");
  ("src/app/thread_title_tests.rs", 49, "tokio::test", "#[tokio::test(start_paused = true)]", "async fn cloud_admission_names_the_thread_even_if_the_first_item_is_still_in_flight()");
  ("src/app/thread_title_tests.rs", 55, "tokio::test", "#[tokio::test(start_paused = true)]", "async fn cloud_completion_names_from_history_outside_the_viewport() -> color_eyre::Result<()> {");
  ("src/app/thread_title_tests.rs", 209, "tokio::test", "#[tokio::test]", "async fn automatic_thread_title_respects_origin_metadata_after_switching() -> color_eyre::Result<()>");
  ("src/app/thread_title_tests.rs", 306, "tokio::test", "#[tokio::test]", "async fn slash_rename_generates_editable_title_through_embedded_app_server()");
  ("src/app/thread_title_tests.rs", 312, "tokio::test", "#[tokio::test]", "async fn automatic_thread_title_replaces_the_provisional_name() -> color_eyre::Result<()> {");
  ("src/app/thread_title_tests.rs", 317, "tokio::test", "#[tokio::test]", "async fn automatic_thread_title_saves_the_first_message_if_generation_fails()");
  ("src/app/thread_title_tests.rs", 323, "tokio::test", "#[tokio::test]", "async fn manual_rename_cancels_running_thread_title() -> color_eyre::Result<()> {");
  ("src/app/thread_title_tests.rs", 328, "tokio::test", "#[tokio::test]", "async fn overview_rename_cancels_running_thread_title() -> color_eyre::Result<()> {");
  ("src/app/thread_title_tests.rs", 333, "derive", "#[derive(Clone, Copy)]", "enum TitleScenario {");
  ("src/app/thread_title_tests.rs", 702, "tokio::test", "#[tokio::test]", "async fn canceled_thread_title_ignores_late_start_and_completion() -> color_eyre::Result<()> {");
  ("src/app/thread_title_tests.rs", 813, "tokio::test", "#[tokio::test]", "async fn cloud_manual_rename_can_retry_after_an_in_flight_automatic_write() -> color_eyre::Result<()>");
  ("src/app/thread_title_tests.rs", 878, "test", "#[test]", "fn rename_prompt_uses_latest_request_and_final_answer_of_two_recent_turns() {");
  ("src/app/thread_title_tests.rs", 918, "test", "#[test]", "fn rename_prompt_pairs_only_answers_after_the_latest_request_in_a_turn() {");
  ("src/app/thread_title_tests.rs", 942, "test", "#[test]", "fn rename_prompt_strips_ide_context_and_quotes_pending_request_as_data() {");
  ("src/app/thread_title_tests.rs", 966, "test", "#[test]", "fn title_prompts_bound_each_field_independently_on_unicode_boundaries() {");
  ("src/app/thread_title_tests.rs", 990, "test", "#[test]", "fn rename_prompt_requires_conversation_text_even_with_an_existing_title() {");
  ("src/app/thread_title_tests.rs", 1008, "test", "#[test]", "fn normalizes_generated_title_whitespace() {");
  ("src/app/thread_title_tests.rs", 1016, "test", "#[test]", "fn removes_wrapping_quotes_and_trailing_punctuation_from_generated_titles() {");
  ("src/app/thread_title_tests.rs", 1034, "test", "#[test]", "fn preserves_meaningful_leading_punctuation_in_generated_titles() {");
  ("src/app/thread_title_tests.rs", 1050, "test", "#[test]", "fn rejects_invalid_or_empty_generated_titles() {");
  ("src/app/thread_title_tests.rs", 1071, "test", "#[test]", "fn truncates_generated_titles_without_splitting_unicode() {");
  ("src/app/thread_title_tests.rs", 1104, "tokio::test", "#[tokio::test]", "async fn failed_thread_title_requests_are_removed() -> color_eyre::Result<()> {");
  ("src/app/thread_title_tests.rs", 1176, "tokio::test", "#[tokio::test]", "async fn title_helper_conflict_preserves_existing_owner() -> color_eyre::Result<()> {");
  ("src/app/thread_views.rs", 462, "cfg", "#[cfg(test)]", "pub(super) fn bind_test_backend(&mut self, backend_id: BackendId) {");
  ("src/app/transcript_export.rs", 469, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/app/transcript_export.rs", 470, "path", "#[path = \"transcript_export_tests.rs\"]", "mod tests;");
  ("src/app/transcript_export_tests.rs", 20, "tokio::test", "#[tokio::test]", "async fn live_export_captures_streamed_markdown_once_without_ending_the_stream() {");
  ("src/app/transcript_export_tests.rs", 55, "test", "#[test]", "fn markdown_transcript_preserves_messages_and_formats_activity() {");
  ("src/app/transcript_export_tests.rs", 100, "test", "#[test]", "fn transcript_export_excludes_hidden_review_prompts_and_nested_duplicates() {");
  ("src/app/transcript_export_tests.rs", 161, "test", "#[test]", "fn persisted_transcript_includes_file_and_mcp_details() {");
  ("src/app/transcript_export_tests.rs", 216, "test", "#[test]", "fn transcript_file_requires_explicit_replacement_of_the_resolved_path() {");
  ("src/app/transcript_export_tests.rs", 254, "cfg", "#[cfg(unix)]", "fn replacement_rejects_a_redirected_directory_or_changed_file() {");
  ("src/app/transcript_export_tests.rs", 255, "test", "#[test]", "fn replacement_rejects_a_redirected_directory_or_changed_file() {");
  ("src/app/transcript_export_tests.rs", 276, "test", "#[test]", "fn persisted_web_and_image_activity_preserves_full_details() {");
  ("src/app/tui_mode_picker.rs", 36, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/app/tui_mode_picker.rs", 37, "path", "#[path = \"tui_mode_picker_tests.rs\"]", "mod tests;");
  ("src/app/tui_mode_picker_tests.rs", 12, "tokio::test", "#[tokio::test]", "async fn tui_mode_picker_requires_confirmation_and_explains_restart() {");
  ("src/app/tui_mode_picker_tests.rs", 51, "tokio::test", "#[tokio::test]", "async fn tui_mode_picker_saves_selected_config_without_changing_the_live_mode() -> anyhow::Result<()>");
  ("src/app/tui_mode_picker_tests.rs", 91, "tokio::test", "#[tokio::test]", "async fn tui_mode_picker_failed_save_preserves_the_preference() -> anyhow::Result<()> {");
  ("src/app/turn_tips.rs", 277, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/app/turn_tips.rs", 278, "path", "#[path = \"turn_tips_tests.rs\"]", "mod tests;");
  ("src/app/turn_tips_tests.rs", 41, "test", "#[test]", "fn completion_cadence_counts_exposure_and_ignores_duplicate_or_failed_turns() {");
  ("src/app/turn_tips_tests.rs", 87, "tokio::test", "#[tokio::test]", "async fn working_deadline_rearms_and_hidden_rows_do_not_spend_exposure() {");
  ("src/app/turn_tips_tests.rs", 196, "tokio::test", "#[tokio::test]", "async fn turn_tip_placements_and_completion_barrier() -> Result<()> {");
  ("src/app/turn_tips_tests.rs", 419, "tokio::test", "#[tokio::test]", "async fn working_tip_stays_put_through_mouse_selection() -> Result<()> {");
  ("src/app/turn_tips_tests.rs", 590, "tokio::test", "#[tokio::test]", "async fn streaming_keeps_the_working_row_and_composer_stable() -> Result<()> {");
  ("src/app/user_verification.rs", 162, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/app/user_verification.rs", 163, "path", "#[path = \"user_verification_tests.rs\"]", "mod tests;");
  ("src/app/user_verification_errors.rs", 66, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/app/user_verification_errors.rs", 67, "path", "#[path = \"user_verification_errors_tests.rs\"]", "mod tests;");
  ("src/app/user_verification_errors_tests.rs", 5, "test", "#[test]", "fn user_verification_errors_use_typed_reasons_without_raw_provider_diagnostics() {");
  ("src/app/user_verification_errors_tests.rs", 35, "test", "#[test]", "fn unavailable_reasons_use_device_and_session_neutral_copy() {");
  ("src/app/user_verification_requests.rs", 148, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/app/user_verification_requests.rs", 149, "path", "#[path = \"user_verification_requests_tests.rs\"]", "mod tests;");
  ("src/app/user_verification_requests_tests.rs", 40, "test", "#[test]", "fn user_verification_cancellation_invalidates_the_inflight_result() {");
  ("src/app/user_verification_requests_tests.rs", 94, "test", "#[test]", "fn discarded_thread_cancels_only_its_verification_attempts() {");
  ("src/app/user_verification_requests_tests.rs", 140, "test", "#[test]", "fn user_verification_reconnect_cannot_accept_a_previous_connections_proof() {");
  ("src/app/user_verification_requests_tests.rs", 170, "test", "#[test]", "fn user_verification_server_resolution_invalidates_the_inflight_result() {");
  ("src/app/user_verification_requests_tests.rs", 198, "test", "#[test]", "fn user_verification_proof_is_sent_to_the_server() {");
  ("src/app/user_verification_tests.rs", 29, "derive", "#[derive(Clone, Copy, PartialEq, Eq)]", "enum RpcScenario {");
  ("src/app/user_verification_tests.rs", 43, "tokio::test", "#[tokio::test]", "async fn user_verification_controller_uses_the_local_binary_rpc_and_original_response()");
  ("src/app/user_verification_tests.rs", 49, "tokio::test", "#[tokio::test]", "async fn user_verification_controller_cancels_for_an_older_binary() -> color_eyre::Result<()> {");
  ("src/app/user_verification_tests.rs", 54, "tokio::test", "#[tokio::test]", "async fn user_verification_controller_suppresses_a_late_proof_after_cancellation()");
  ("src/app/user_verification_tests.rs", 61, "tokio::test", "#[tokio::test]", "async fn user_verification_remote_workspace_dismisses_the_waiting_prompt() -> color_eyre::Result<()>");
  ("src/app/user_verification_tests.rs", 67, "tokio::test", "#[tokio::test]", "async fn user_verification_controller_preserves_typed_error_reasons_in_the_rpc_response()");
  ("src/app/warning_notice_tests.rs", 22, "tokio::test", "#[tokio::test]", "async fn warning_notice_keeps_details_in_transcript_and_preserves_draft() -> Result<()> {");
  ("src/app/warning_notice_tests.rs", 110, "tokio::test", "#[tokio::test]", "async fn elevated_launch_warning_appears_in_warning_center() -> Result<()> {");
  ("src/app/warnings_tests.rs", 6, "tokio::test", "#[tokio::test]", "async fn warnings_hide_and_restore_draft_and_freeze_until_reopened() -> Result<()> {");
  ("src/app/warnings_tests.rs", 195, "tokio::test", "#[tokio::test]", "async fn warnings_badge_and_pages_work_with_terminal_scrollback() -> Result<()> {");
  ("src/app/warnings_tests.rs", 232, "tokio::test", "#[tokio::test]", "async fn warnings_changed_details_reappear_and_clear_resets_dismissal() -> Result<()> {");
  ("src/app/warnings_tests.rs", 308, "tokio::test", "#[tokio::test]", "async fn warnings_keep_remapped_copy_keys_out_of_composer_handlers() {");
  ("src/app.rs", 86, "cfg", "#[cfg(test)]", "use crate::test_support::PathBufExt;");
  ("src/app.rs", 88, "cfg", "#[cfg(test)]", "use crate::test_support::test_path_buf;");
  ("src/app.rs", 90, "cfg", "#[cfg(test)]", "use crate::test_support::test_path_display;");
  ("src/app.rs", 231, "cfg", "#[cfg(test)]", "pub(crate) use cloud_switch_wait::wait_for_cloud_switch;");
  ("src/app.rs", 306, "cfg", "#[cfg(all(test, not(windows)))]", "mod sidebar_open_in_codex_tests;");
  ("src/app.rs", 307, "path", "#[path = \"app/sidebar_open_in_codex_tests.rs\"]", "mod sidebar_open_in_codex_tests;");
  ("src/app.rs", 348, "cfg", "#[cfg(test)]", "mod warnings_tests;");
  ("src/app.rs", 349, "path", "#[path = \"app/warnings_tests.rs\"]", "mod warnings_tests;");
  ("src/app.rs", 513, "cfg", "#[cfg(test)]", "impl AutoReviewMode {");
  ("src/app.rs", 727, "cfg", "#[cfg(test)]", "_test_codex_home: Option<tempfile::TempDir>,");
  ("src/app.rs", 1932, "cfg", "#[cfg(test)]", "pub(super) mod test_support;");
  ("src/app.rs", 1934, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/app_backtrack.rs", 822, "cfg", "#[cfg(test)]", "mod tests {");
  ("src/app_backtrack.rs", 847, "test", "#[test]", "fn pending_select_exit_key_ends_on_completion_or_release() {");
  ("src/app_backtrack.rs", 914, "test", "#[test]", "fn backtrack_revert_before_turn_id_resolves_first_and_later_prompts() {");
  ("src/app_backtrack.rs", 959, "test", "#[test]", "fn backtrack_revert_before_turn_id_rejects_mid_turn_steers() {");
  ("src/app_backtrack.rs", 982, "test", "#[test]", "fn backtrack_revert_skips_unloaded_prompts_after_a_late_item() {");
  ("src/app_backtrack.rs", 1026, "test", "#[test]", "fn backtrack_revert_partial_history_does_not_make_a_steer_editable() {");
  ("src/app_backtrack.rs", 1051, "test", "#[test]", "fn backtrack_revert_before_turn_id_rejects_in_progress_and_missing_prompts() {");
  ("src/app_backtrack.rs", 1103, "test", "#[test]", "fn backtrack_revert_before_turn_id_skips_hidden_review_prompts() {");
  ("src/app_backtrack.rs", 1158, "test", "#[test]", "fn backtrack_revert_before_turn_id_skips_hidden_nested_review_prompts() {");
  ("src/app_backtrack.rs", 1230, "test", "#[test]", "fn backtrack_matches_the_display_before_restoring_a_question_for_editing() {");
  ("src/app_backtrack.rs", 1254, "test", "#[test]", "fn cloud_backtrack_restores_an_unannotated_desktop_plugin() {");
  ("src/app_backtrack.rs", 1289, "test", "#[test]", "fn backtrack_revert_before_turn_id_restores_canonical_mention_bindings() {");
  ("src/app_backtrack.rs", 1353, "test", "#[test]", "fn backtrack_target_requires_user_message() {");
  ("src/app_backtrack.rs", 1379, "test", "#[test]", "fn backtrack_unavailable_info_message_snapshot() {");
  ("src/app_command.rs", 387, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/app_command.rs", 388, "path", "#[path = \"app_command_tests.rs\"]", "mod tests;");
  ("src/app_command_tests.rs", 7, "test", "#[test]", "fn realtime_offer_is_redacted_in_diagnostics_and_preserved_for_signaling() {");
  ("src/app_command_tests.rs", 32, "test", "#[test]", "fn realtime_speech_is_redacted_in_diagnostics_and_preserved_for_signaling() {");
  ("src/app_event_sender.rs", 169, "cfg", "#[cfg(test)]", "pub(crate) fn for_backend(&self, backend_id: crate::backend_id::BackendId) -> Self {");
  ("src/app_server_approval_conversions.rs", 25, "cfg", "#[cfg(test)]", "mod tests {");
  ("src/app_server_approval_conversions.rs", 45, "test", "#[test]", "fn converts_request_permissions_into_granted_permissions() {");
  ("src/app_server_approval_conversions.rs", 90, "test", "#[test]", "fn converts_request_permissions_into_canonical_granted_permissions() {");
  ("src/app_server_session/cloud_project_tests.rs", 1, "cfg", "#![cfg(test)]", "use pretty_assertions::assert_eq;");
  ("src/app_server_session/cloud_project_tests.rs", 5, "tokio::test", "#[tokio::test]", "async fn cloud_starts_use_each_requests_host_project_without_caching() {");
  ("src/app_server_session/collaboration_catalog_tests.rs", 16, "tokio::test", "#[tokio::test]", "async fn collaboration_catalog_is_optional_and_refetched_on_bootstrap() -> Result<()> {");
  ("src/app_server_session/external_agent_config.rs", 73, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/app_server_session/external_agent_config.rs", 74, "path", "#[path = \"external_agent_config_tests.rs\"]", "mod tests;");
  ("src/app_server_session/external_agent_config_tests.rs", 16, "tokio::test", "#[tokio::test]", "async fn external_agent_config_migration_over_shared_transport() -> Result<()> {");
  ("src/app_server_session/fs/cloud_preview.rs", 87, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/app_server_session/fs/cloud_preview.rs", 88, "path", "#[path = \"cloud_preview_tests.rs\"]", "mod tests;");
  ("src/app_server_session/fs/cloud_preview_tests.rs", 1, "cfg", "#![cfg(test)]", "//! Check path resolution against the workspace roots saved with the message.");
  ("src/app_server_session/fs/cloud_preview_tests.rs", 7, "test", "#[test]", "fn links_use_the_original_computer_and_most_specific_workspace() -> Result<()> {");
  ("src/app_server_session/fs.rs", 271, "cfg", "#[cfg(all(test, windows))]", "if self.disable_local_desktop {");
  ("src/app_server_session/fs.rs", 514, "cfg", "#[cfg(test)]", "mod preview_tests;");
  ("src/app_server_session/fs.rs", 515, "path", "#[path = \"fs_preview_tests.rs\"]", "mod preview_tests;");
  ("src/app_server_session/fs_preview_tests.rs", 1, "cfg", "#![cfg(test)]", "use super::*;");
  ("src/app_server_session/fs_preview_tests.rs", 14, "tokio::test", "#[tokio::test]", "async fn snapshot_stops_at_the_first_byte_over_the_limit() -> Result<()> {");
  ("src/app_server_session/fs_preview_tests.rs", 32, "tokio::test", "#[tokio::test]", "async fn remote_preview_validates_workspace_text_and_file_size() -> Result<()> {");
  ("src/app_server_session/fs_preview_tests.rs", 140, "cfg", "#[cfg(windows)]", "{");
  ("src/app_server_session/fs_preview_tests.rs", 160, "cfg", "#[cfg(unix)]", "{");
  ("src/app_server_session/fs_preview_tests.rs", 270, "cfg", "#[cfg(windows)]", "async fn windows_preview_pins_outlive_the_ui_timeout() -> Result<()> {");
  ("src/app_server_session/fs_preview_tests.rs", 271, "tokio::test", "#[tokio::test(start_paused = true)]", "async fn windows_preview_pins_outlive_the_ui_timeout() -> Result<()> {");
  ("src/app_server_session/history.rs", 1108, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/app_server_session/history.rs", 1109, "path", "#[path = \"history_tests.rs\"]", "mod tests;");
  ("src/app_server_session/history_tests.rs", 9, "tokio::test", "#[tokio::test]", "async fn cloud_history_overlaps_initial_pages_only_during_prepared_navigation()");
  ("src/app_server_session/history_tests.rs", 120, "tokio::test", "#[tokio::test]", "async fn cloud_history_surfaces_item_error_when_scope_closes_between_polls() {");
  ("src/app_server_session/history_tests.rs", 141, "test", "#[test]", "fn advancing_cursor_rejects_repeated_cursors() {");
  ("src/app_server_session/history_tests.rs", 166, "test", "#[test]", "fn owned_initial_history_stops_after_viewport_or_scan_budget() {");
  ("src/app_server_session/models.rs", 530, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/app_server_session/models.rs", 531, "path", "#[path = \"models_tests.rs\"]", "mod tests;");
  ("src/app_server_session/models_tests.rs", 1, "cfg", "#![cfg(test)]", "//! Keep Cloud discovery deferred and preserve typed model-list behavior on other targets.");
  ("src/app_server_session/models_tests.rs", 14, "tokio::test", "#[tokio::test]", "async fn model_catalog_prefetch_and_refresh_use_server_discovery() -> color_eyre::Result<()> {");
  ("src/app_server_session/models_tests.rs", 137, "tokio::test", "#[tokio::test]", "async fn startup_keeps_discovered_models_on_page_failure_or_repeated_cursor() {");
  ("src/app_server_session/models_tests.rs", 189, "tokio::test", "#[tokio::test(start_paused = true)]", "async fn refresh_deadline_preserves_the_best_available_catalog() {");
  ("src/app_server_session/models_tests.rs", 245, "tokio::test", "#[tokio::test]", "async fn later_pages_supply_hidden_model_programs_for_the_requested_provider() {");
  ("src/app_server_session/models_tests.rs", 330, "tokio::test", "#[tokio::test]", "async fn background_discovery_never_falls_back_to_the_default_provider() {");
  ("src/app_server_session/models_tests.rs", 374, "test", "#[test]", "fn only_hosts_with_scoped_discovery_can_verify_a_custom_provider() {");
  ("src/app_server_session/models_tests.rs", 382, "tokio::test", "#[tokio::test]", "async fn legacy_servers_and_failed_discovery_keep_the_startup_catalog_unscoped() {");
  ("src/app_server_session/models_tests.rs", 458, "tokio::test", "#[tokio::test]", "async fn account_update_invalidates_all_providers_including_request_views() {");
  ("src/app_server_session/network_policy.rs", 148, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/app_server_session/network_policy.rs", 149, "path", "#[path = \"network_policy_tests.rs\"]", "mod tests;");
  ("src/app_server_session/network_policy_tests.rs", 1, "cfg", "#![cfg(test)]", "use super::*;");
  ("src/app_server_session/network_policy_tests.rs", 12, "tokio::test", "#[tokio::test(start_paused = true)]", "async fn shared_clients_observe_server_rules_and_revocation() {");
  ("src/app_server_session/network_policy_tests.rs", 85, "test", "#[test]", "fn missing_application_rules_do_not_grant_access() {");
  ("src/app_server_session/prompt_history_tests.rs", 10, "tokio::test", "#[tokio::test]", "async fn lifecycle_metadata_uses_local_prompt_history() -> Result<()> {");
  ("src/app_server_session/provider_selection_tests.rs", 8, "tokio::test", "#[tokio::test]", "async fn starts_and_forks_use_server_provider_unless_explicitly_selected() -> Result<()> {");
  ("src/app_server_session/provider_selection_tests.rs", 116, "tokio::test", "#[tokio::test]", "async fn selected_profile_provider_is_explicit() -> Result<()> {");
  ("src/app_server_session/provider_selection_tests.rs", 147, "tokio::test", "#[tokio::test]", "async fn required_provider_overrides_oss_history_selection() -> Result<()> {");
  ("src/app_server_session/provider_selection_tests.rs", 203, "tokio::test", "#[tokio::test]", "async fn resume_discovers_and_reopens_the_saved_gateway() -> Result<()> {");
  ("src/app_server_session/reasoning_defaults_tests.rs", 16, "tokio::test", "#[tokio::test]", "async fn reasoning_defaults_reach_responses() -> Result<()> {");
  ("src/app_server_session/reasoning_defaults_tests.rs", 210, "tokio::test", "#[tokio::test]", "async fn reasoning_summary_default_preserves_websocket_prewarm() -> Result<()> {");
  ("src/app_server_session/rollout_history.rs", 599, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/app_server_session/rollout_history.rs", 600, "path", "#[path = \"rollout_history_tests.rs\"]", "mod tests;");
  ("src/app_server_session/rollout_history_tests.rs", 25, "test", "#[test]", "fn remote_resume_restores_saved_server_profile_without_permission_overrides() -> Result<()> {");
  ("src/app_server_session/rollout_history_tests.rs", 238, "tokio::test", "#[tokio::test]", "async fn viewing_thread_reads_history_without_resuming_it() -> Result<()> {");
  ("src/app_server_session/rollout_history_tests.rs", 272, "test", "#[test]", "fn only_active_writer_failures_offer_read_only_view() {");
  ("src/app_server_session/rollout_history_tests.rs", 282, "tokio::test", "#[tokio::test]", "async fn legacy_resume_preserves_history_mode_after_picker_server_replacement() -> Result<()> {");
  ("src/app_server_session/rollout_history_tests.rs", 322, "tokio::test", "#[tokio::test]", "async fn cached_legacy_resume_revalidates_history_across_migration_settings() -> Result<()> {");
  ("src/app_server_session/rollout_history_tests.rs", 386, "tokio::test", "#[tokio::test]", "async fn rollout_maintenance_contention_disables_cached_legacy_resume_shortcut() -> Result<()> {");
  ("src/app_server_session/rollout_history_tests.rs", 431, "tokio::test", "#[tokio::test]", "async fn stale_legacy_history_mode_is_revalidated_before_resume() -> Result<()> {");
  ("src/app_server_session/thread_list.rs", 55, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/app_server_session/thread_list.rs", 56, "path", "#[path = \"thread_list_tests.rs\"]", "mod tests;");
  ("src/app_server_session/thread_list_tests.rs", 12, "tokio::test", "#[tokio::test]", "async fn thread_list_preserves_filters_and_retries_only_legacy_cwd_errors() -> Result<()> {");
  ("src/app_server_session/web_search.rs", 119, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/app_server_session/web_search.rs", 120, "path", "#[path = \"web_search_tests.rs\"]", "mod tests;");
  ("src/app_server_session/web_search_tests.rs", 22, "tokio::test", "#[tokio::test]", "async fn search_overrides_respect_launch_origins() -> Result<()> {");
  ("src/app_server_session/web_search_tests.rs", 66, "tokio::test", "#[tokio::test]", "async fn web_search_overrides_preserve_explicit_legacy_choices() -> Result<()> {");
  ("src/app_server_session/web_search_tests.rs", 107, "tokio::test", "#[tokio::test]", "async fn embedded_legacy_search_honors_shared_feature_requirements() -> Result<()> {");
  ("src/app_server_session/web_search_tests.rs", 167, "tokio::test", "#[tokio::test]", "async fn legacy_search_disables_keep_indexed_default_implicit() -> Result<()> {");
  ("src/app_server_session/web_search_tests.rs", 224, "tokio::test", "#[tokio::test]", "async fn local_indexed_default_preserves_remote_legacy_search_disable() -> Result<()> {");
  ("src/app_server_session/web_search_tests.rs", 266, "tokio::test", "#[tokio::test]", "async fn legacy_search_disables_preserve_server_policy_with_indexed_default() -> Result<()> {");
  ("src/app_server_session/workspace_roots_tests.rs", 11, "tokio::test", "#[tokio::test]", "async fn thread_start_preserves_foreign_workspace_and_writable_roots() -> Result<()> {");
  ("src/app_server_session/workspace_roots_tests.rs", 65, "test", "#[test]", "fn remote_workspace_roots_survive_start_turn_resume_and_fork() -> Result<()> {");
  ("src/app_server_session/workspace_roots_tests.rs", 309, "tokio::test", "#[tokio::test]", "async fn embedded_lifecycle_requests_preserve_constrained_profile_and_workspace_roots() -> Result<()>");
  ("src/app_server_session.rs", 9, "cfg", "#[cfg(test)]", "mod cloud_project_tests;");
  ("src/app_server_session.rs", 10, "path", "#[path = \"app_server_session/cloud_project_tests.rs\"]", "mod cloud_project_tests;");
  ("src/app_server_session.rs", 21, "cfg", "#[cfg(test)]", "mod provider_selection_tests;");
  ("src/app_server_session.rs", 22, "path", "#[path = \"app_server_session/provider_selection_tests.rs\"]", "mod provider_selection_tests;");
  ("src/app_server_session.rs", 38, "cfg", "#[cfg(test)]", "mod collaboration_catalog_tests;");
  ("src/app_server_session.rs", 39, "path", "#[path = \"app_server_session/collaboration_catalog_tests.rs\"]", "mod collaboration_catalog_tests;");
  ("src/app_server_session.rs", 478, "cfg", "#[cfg(all(test, windows))]", "pub(crate) disable_local_desktop: bool,");
  ("src/app_server_session.rs", 799, "cfg", "#[cfg(all(test, windows))]", "disable_local_desktop: false,");
  ("src/app_server_session.rs", 909, "cfg", "#[cfg(all(test, windows))]", "{");
  ("src/app_server_session.rs", 1453, "cfg", "#[cfg(test)]", "pub(crate) async fn start_thread(&mut self, config: &Config) -> Result<AppServerStartedThread> {");
  ("src/app_server_session.rs", 1675, "cfg", "#[cfg(test)]", "pub(crate) async fn fork_thread(");
  ("src/app_server_session.rs", 3022, "cfg", "#[cfg(test)]", "pub(crate) async fn resolve_server_request(");
  ("src/app_server_session.rs", 4067, "cfg", "#[cfg(test)]", "mod reasoning_defaults_tests;");
  ("src/app_server_session.rs", 4068, "path", "#[path = \"app_server_session/reasoning_defaults_tests.rs\"]", "mod reasoning_defaults_tests;");
  ("src/app_server_session.rs", 4071, "cfg", "#[cfg(test)]", "mod workspace_roots_tests;");
  ("src/app_server_session.rs", 4072, "path", "#[path = \"app_server_session/workspace_roots_tests.rs\"]", "mod workspace_roots_tests;");
  ("src/app_server_session.rs", 4075, "cfg", "#[cfg(test)]", "mod prompt_history_tests;");
  ("src/app_server_session.rs", 4076, "path", "#[path = \"app_server_session/prompt_history_tests.rs\"]", "mod prompt_history_tests;");
  ("src/app_server_session.rs", 4079, "cfg", "#[cfg(test)]", "mod tests {");
  ("src/app_server_session.rs", 4119, "test", "#[test]", "fn picker_views_use_distinct_request_id_namespaces() {");
  ("src/app_server_session.rs", 4136, "tokio::test", "#[tokio::test]", "async fn picker_view_shutdown_preserves_live_event_stream() {");
  ("src/app_server_session.rs", 4162, "tokio::test", "#[tokio::test]", "async fn session_discards_ui_patches_and_keeps_text_before_routing() {");
  ("src/app_server_session.rs", 4208, "tokio::test", "#[tokio::test]", "async fn bootstrap_reuses_prefetched_account_without_another_account_read() -> Result<()> {");
  ("src/app_server_session.rs", 4338, "tokio::test", "#[tokio::test]", "async fn bootstrap_reads_account_when_no_prefetched_account_is_available() -> Result<()> {");
  ("src/app_server_session.rs", 4352, "tokio::test", "#[tokio::test]", "async fn cloud_bootstrap_waits_for_the_thread_to_supply_its_model() -> Result<()> {");
  ("src/app_server_session.rs", 4405, "tokio::test", "#[tokio::test]", "async fn bootstrap_empty_catalog_reports_configuration_error() -> Result<()> {");
  ("src/app_server_session.rs", 4473, "test", "#[test]", "fn model_preset_from_api_model_preserves_upgrade_retirement_at() {");
  ("src/app_server_session.rs", 4510, "test", "#[test]", "fn app_server_rate_limit_snapshots_deduplicates_top_level_limit_from_map() {");
  ("src/app_server_session.rs", 4535, "test", "#[test]", "fn thread_settings_update_compat_detects_unsupported_errors() {");
  ("src/app_server_session.rs", 4566, "test", "#[test]", "fn history_pagination_compat_detects_unsupported_server_fields() {");
  ("src/app_server_session.rs", 4618, "tokio::test", "#[tokio::test]", "async fn ephemeral_thread_start_does_not_request_paginated_history() {");
  ("src/app_server_session.rs", 4636, "tokio::test", "#[tokio::test]", "async fn cloud_start_resume_and_turn_leave_settings_server_owned() {");
  ("src/app_server_session.rs", 4845, "tokio::test", "#[tokio::test]", "async fn shared_thread_start_preserves_explicit_session_overrides() -> Result<()> {");
  ("src/app_server_session.rs", 4945, "tokio::test", "#[tokio::test]", "async fn thread_start_params_include_cwd_for_embedded_sessions() {");
  ("src/app_server_session.rs", 4984, "tokio::test", "#[tokio::test]", "async fn thread_start_params_can_mark_clear_source() {");
  ("src/app_server_session.rs", 5000, "test", "#[test]", "fn embedded_turn_permissions_use_active_profile_selection() {");
  ("src/app_server_session.rs", 5018, "test", "#[test]", "fn embedded_turn_permissions_select_profile_id_only() {");
  ("src/app_server_session.rs", 5037, "test", "#[test]", "fn turn_permissions_preserve_thread_permissions_without_override() {");
  ("src/app_server_session.rs", 5049, "test", "#[test]", "fn legacy_turn_permissions_project_to_sandbox_when_explicitly_overridden() {");
  ("src/app_server_session.rs", 5068, "test", "#[test]", "fn legacy_turn_permissions_preserve_workspace_write() {");
  ("src/app_server_session.rs", 5090, "test", "#[test]", "fn legacy_turn_permissions_reject_non_cwd_write_roots() {");
  ("src/app_server_session.rs", 5129, "test", "#[test]", "fn legacy_turn_permissions_reject_restrictions_lost_by_projection() {");
  ("src/app_server_session.rs", 5186, "test", "#[test]", "fn remote_turn_permissions_preserve_active_profile_selection() {");
  ("src/app_server_session.rs", 5203, "tokio::test", "#[tokio::test]", "async fn thread_lifecycle_params_omit_local_paths_for_remote_sessions() {");
  ("src/app_server_session.rs", 5261, "tokio::test", "#[tokio::test]", "async fn remote_resume_params_keep_cwd_without_overriding_saved_permissions() {");
  ("src/app_server_session.rs", 5285, "test", "#[test]", "fn sandbox_mode_preserves_workspace_metadata_at_the_destination() {");
  ("src/app_server_session.rs", 5311, "test", "#[test]", "fn sandbox_mode_does_not_project_non_cwd_write_roots_for_remote_sessions() {");
  ("src/app_server_session.rs", 5346, "test", "#[test]", "fn sandbox_mode_projects_cwd_write_for_remote_sessions() {");
  ("src/app_server_session.rs", 5378, "tokio::test", "#[tokio::test]", "async fn thread_lifecycle_params_forward_explicit_remote_cwd_override_for_remote_sessions() {");
  ("src/app_server_session.rs", 5435, "tokio::test", "#[tokio::test]", "async fn thread_lifecycle_params_forward_config_overrides_and_service_tier() {");
  ("src/app_server_session.rs", 5491, "tokio::test", "#[tokio::test]", "async fn config_overrides_forward_explicit_summary_verbosity_and_web_search() -> Result<()> {");
  ("src/app_server_session.rs", 5600, "tokio::test", "#[tokio::test]", "async fn thread_resume_params_can_restore_persisted_model_settings() {");
  ("src/app_server_session.rs", 5643, "tokio::test", "#[tokio::test]", "async fn thread_resume_params_can_rejoin_without_overriding_existing_settings() {");
  ("src/app_server_session.rs", 5668, "tokio::test", "#[tokio::test]", "async fn connected_thread_start_preserves_flex_without_catalog_support() -> Result<()> {");
  ("src/app_server_session.rs", 5706, "tokio::test", "#[tokio::test]", "async fn persisted_resume_does_not_forward_implicit_service_tier() -> Result<()> {");
  ("src/app_server_session.rs", 5801, "tokio::test", "#[tokio::test]", "async fn side_fork_skips_parent_title_lookup_but_normal_ephemeral_fork_keeps_it() -> Result<()>");
  ("src/app_server_session.rs", 5856, "tokio::test", "#[tokio::test]", "async fn ephemeral_paginated_fork_skips_unsupported_history_hydration() -> Result<()> {");
  ("src/app_server_session.rs", 5891, "tokio::test", "#[tokio::test]", "async fn side_fork_uses_one_request_for_long_paginated_history() -> Result<()> {");
  ("src/app_server_session.rs", 5990, "tokio::test", "#[tokio::test]", "async fn thread_fork_params_forward_instruction_overrides() {");
  ("src/app_server_session.rs", 6027, "tokio::test", "#[tokio::test]", "async fn cloud_fork_opens_only_the_child_and_reports_its_id_on_failure() {");
  ("src/app_server_session.rs", 6088, "tokio::test", "#[tokio::test]", "async fn side_fork_excludes_turns_without_clearing_regular_ephemeral_fork() -> Result<()> {");
  ("src/app_server_session.rs", 6135, "tokio::test", "#[tokio::test]", "async fn terminal_visualization_instructions_are_gated_for_all_tui_thread_flows() {");
  ("src/app_server_session.rs", 6224, "tokio::test", "#[tokio::test]", "async fn resume_response_restores_turns_from_thread_items() {");
  ("src/app_server_session.rs", 6551, "tokio::test", "#[tokio::test]", "async fn session_configured_populates_history_metadata() {");
  ("src/app_server_session.rs", 6598, "tokio::test", "#[tokio::test]", "async fn session_configured_preserves_fork_source_thread_id() {");
  ("src/app_server_session.rs", 6636, "test", "#[test]", "fn status_account_display_from_auth_mode_uses_remapped_plan_labels() {");
  ("src/assistant_directives.rs", 213, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/assistant_directives.rs", 214, "path", "#[path = \"assistant_directives_tests.rs\"]", "mod tests;");
  ("src/assistant_directives_tests.rs", 11, "test", "#[test]", "fn parses_git_receipts_with_unquoted_attributes() {");
  ("src/assistant_directives_tests.rs", 30, "test", "#[test]", "fn parses_triple_colon_comments_with_escaped_quotes_and_closing_braces() {");
  ("src/assistant_directives_tests.rs", 55, "test", "#[test]", "fn preserves_artifact_metadata_and_single_quoted_values() {");
  ("src/assistant_directives_tests.rs", 75, "test", "#[test]", "fn rejects_ambiguous_or_incomplete_directives() {");
  ("src/assistant_directives_tests.rs", 95, "test", "#[test]", "fn malformed_retries_exhaust_the_shared_scan_budget() {");
  ("src/assistant_directives_tests.rs", 121, "test", "#[test]", "fn scan_budget_counts_inspected_values_not_the_unread_suffix() {");
  ("src/async_question_reply.rs", 128, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/async_question_reply.rs", 129, "path", "#[path = \"async_question_reply_tests.rs\"]", "mod tests;");
  ("src/async_question_reply_tests.rs", 5, "test", "#[test]", "fn desktop_question_reply_accepts_single_and_batched_envelopes() {");
  ("src/async_question_reply_tests.rs", 24, "test", "#[test]", "fn tagged_replies_bound_model_fields_and_preserve_user_mentions() {");
  ("src/async_question_reply_tests.rs", 51, "test", "#[test]", "fn replies_without_any_bounded_id_keep_plain_single_line_quotes() {");
  ("src/async_question_reply_tests.rs", 71, "test", "#[test]", "fn editable_question_keeps_literal_commands_and_user_mentions() {");
  ("src/async_question_reply_tests.rs", 92, "test", "#[test]", "fn malformed_or_embedded_question_envelopes_remain_ordinary_text() {");
  ("src/auto_review_denials.rs", 86, "cfg", "#[cfg(test)]", "mod tests {");
  ("src/auto_review_denials.rs", 119, "test", "#[test]", "fn keeps_only_ten_most_recent_denials() {");
  ("src/backend_banners.rs", 14, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/backend_banners.rs", 15, "path", "#[path = \"backend_banners_tests.rs\"]", "mod tests;");
  ("src/backend_banners_tests.rs", 5, "test", "#[test]", "fn parse_rejects_more_actions_than_the_inline_banner_can_display() {");
  ("src/backend_banners_tests.rs", 32, "test", "#[test]", "fn parse_rejects_unsupported_or_unrenderable_content() {");
  ("src/bottom_pane/app_link_view.rs", 259, "cfg", "#[cfg(test)]", "pub(crate) fn new(params: AppLinkViewParams, app_event_tx: AppEventSender) -> Self {");
  ("src/bottom_pane/app_link_view.rs", 940, "cfg", "#[cfg(test)]", "mod tests {");
  ("src/bottom_pane/app_link_view.rs", 985, "test", "#[test]", "fn codex_apps_auth_url_elicitation_builds_auth_app_link_params() {");
  ("src/bottom_pane/app_link_view.rs", 1010, "test", "#[test]", "fn non_codex_apps_url_elicitation_builds_generic_app_link_params() {");
  ("src/bottom_pane/app_link_view.rs", 1047, "test", "#[test]", "fn codex_apps_auth_url_elicitation_rejects_untrusted_urls() {");
  ("src/bottom_pane/app_link_view.rs", 1068, "test", "#[test]", "fn generic_url_elicitation_rejects_untrusted_urls() {");
  ("src/bottom_pane/app_link_view.rs", 1117, "test", "#[test]", "fn installed_app_has_toggle_action() {");
  ("src/bottom_pane/app_link_view.rs", 1143, "test", "#[test]", "fn regular_app_link_does_not_require_terminal_title_action() {");
  ("src/bottom_pane/app_link_view.rs", 1166, "test", "#[test]", "fn tool_suggestion_requires_terminal_title_action() {");
  ("src/bottom_pane/app_link_view.rs", 1189, "test", "#[test]", "fn horizontal_list_keys_move_action_selection() {");
  ("src/bottom_pane/app_link_view.rs", 1216, "test", "#[test]", "fn remapped_horizontal_list_keys_control_action_selection() {");
  ("src/bottom_pane/app_link_view.rs", 1257, "test", "#[test]", "fn toggle_action_sends_set_app_enabled_and_updates_label() {");
  ("src/bottom_pane/app_link_view.rs", 1294, "test", "#[test]", "fn generic_url_elicitation_resolves_without_connector_refresh() {");
  ("src/bottom_pane/app_link_view.rs", 1347, "test", "#[test]", "fn install_confirmation_does_not_split_long_url_like_token_without_scheme() {");
  ("src/bottom_pane/app_link_view.rs", 1391, "test", "#[test]", "fn install_confirmation_render_keeps_url_tail_visible_when_narrow() {");
  ("src/bottom_pane/app_link_view.rs", 1444, "test", "#[test]", "fn install_tool_suggestion_resolves_elicitation_after_confirmation() {");
  ("src/bottom_pane/app_link_view.rs", 1502, "test", "#[test]", "fn declined_tool_suggestion_resolves_elicitation_decline() {");
  ("src/bottom_pane/app_link_view.rs", 1544, "test", "#[test]", "fn enable_tool_suggestion_resolves_elicitation_after_enable() {");
  ("src/bottom_pane/app_link_view.rs", 1594, "test", "#[test]", "fn resolved_tool_suggestion_dismisses_matching_view() {");
  ("src/bottom_pane/app_link_view.rs", 1623, "test", "#[test]", "fn resolved_tool_suggestion_ignores_non_matching_request() {");
  ("src/bottom_pane/app_link_view.rs", 1652, "test", "#[test]", "fn install_suggestion_with_reason_snapshot() {");
  ("src/bottom_pane/app_link_view.rs", 1681, "test", "#[test]", "fn enable_suggestion_with_reason_snapshot() {");
  ("src/bottom_pane/app_link_view.rs", 1710, "test", "#[test]", "fn auth_suggestion_with_reason_snapshot() {");
  ("src/bottom_pane/app_link_view.rs", 1740, "test", "#[test]", "fn generic_url_elicitation_snapshot() {");
  ("src/bottom_pane/app_link_view.rs", 1770, "test", "#[test]", "fn generic_url_elicitation_confirmation_snapshot() {");
  ("src/bottom_pane/approval_overlay/clipping_tests.rs", 7, "test", "#[test]", "fn clipped_exec_approval_opens_the_complete_command() {");
  ("src/bottom_pane/approval_overlay.rs", 15, "cfg", "#[cfg(test)]", "use crate::app_command::AppCommand as Op;");
  ("src/bottom_pane/approval_overlay.rs", 1164, "cfg", "#[cfg(test)]", "mod tests {");
  ("src/bottom_pane/approval_overlay.rs", 1319, "test", "#[test]", "fn approval_shortcuts_display_chords_in_configured_order() {");
  ("src/bottom_pane/approval_overlay.rs", 1371, "test", "#[test]", "fn ctrl_c_aborts_and_clears_queue() {");
  ("src/bottom_pane/approval_overlay.rs", 1382, "test", "#[test]", "fn configured_list_cancel_aborts_exec_approval() {");
  ("src/bottom_pane/approval_overlay.rs", 1413, "test", "#[test]", "fn configured_list_cancel_cancels_mcp_elicitation() {");
  ("src/bottom_pane/approval_overlay.rs", 1448, "test", "#[test]", "fn shortcut_triggers_selection() {");
  ("src/bottom_pane/approval_overlay.rs", 1466, "test", "#[test]", "fn deny_shortcut_submits_denied_exec_decision() {");
  ("src/bottom_pane/approval_overlay.rs", 1507, "test", "#[test]", "fn approval_headers_preserve_wrapped_url_destinations() {");
  ("src/bottom_pane/approval_overlay.rs", 1561, "test", "#[test]", "fn network_deny_shortcut_submits_policy_deny_decision() {");
  ("src/bottom_pane/approval_overlay.rs", 1619, "test", "#[test]", "fn resolved_request_dismisses_overlay_without_emitting_abort() {");
  ("src/bottom_pane/approval_overlay.rs", 1650, "test", "#[test]", "fn o_opens_source_thread_for_cross_thread_approval() {");
  ("src/bottom_pane/approval_overlay.rs", 1684, "test", "#[test]", "fn configured_open_thread_shortcut_opens_source_thread() {");
  ("src/bottom_pane/approval_overlay.rs", 1727, "test", "#[test]", "fn cross_thread_footer_hint_mentions_o_shortcut() {");
  ("src/bottom_pane/approval_overlay.rs", 1757, "test", "#[test]", "fn exec_prefix_option_emits_execpolicy_amendment() {");
  ("src/bottom_pane/approval_overlay.rs", 1811, "test", "#[test]", "fn network_deny_forever_shortcut_is_not_bound() {");
  ("src/bottom_pane/approval_overlay.rs", 1852, "test", "#[test]", "fn header_includes_command_snippet() {");
  ("src/bottom_pane/approval_overlay.rs", 1895, "test", "#[test]", "fn network_exec_options_use_expected_labels_and_hide_execpolicy_amendment() {");
  ("src/bottom_pane/approval_overlay.rs", 1931, "test", "#[test]", "fn generic_exec_options_can_offer_allow_for_session() {");
  ("src/bottom_pane/approval_overlay.rs", 1956, "test", "#[test]", "fn additional_permissions_exec_options_hide_execpolicy_amendment() {");
  ("src/bottom_pane/approval_overlay.rs", 1989, "test", "#[test]", "fn permissions_options_use_expected_labels() {");
  ("src/bottom_pane/approval_overlay.rs", 2007, "test", "#[test]", "fn additional_permissions_rule_shows_non_path_file_system_entries() {");
  ("src/bottom_pane/approval_overlay.rs", 2038, "test", "#[test]", "fn additional_permissions_rule_uses_workspace_roots_label() {");
  ("src/bottom_pane/approval_overlay.rs", 2065, "test", "#[test]", "fn permissions_session_shortcut_submits_session_scope() {");
  ("src/bottom_pane/approval_overlay.rs", 2085, "test", "#[test]", "fn permissions_deny_shortcut_uses_deny_keymap() {");
  ("src/bottom_pane/approval_overlay.rs", 2122, "test", "#[test]", "fn permissions_strict_auto_review_shortcut_submits_turn_scope_with_strict_review() {");
  ("src/bottom_pane/approval_overlay.rs", 2149, "test", "#[test]", "fn additional_permissions_prompt_shows_permission_rule_line() {");
  ("src/bottom_pane/approval_overlay.rs", 2207, "test", "#[test]", "fn additional_permissions_prompt_snapshot() {");
  ("src/bottom_pane/approval_overlay.rs", 2245, "test", "#[test]", "fn permissions_prompt_snapshot() {");
  ("src/bottom_pane/approval_overlay.rs", 2256, "test", "#[test]", "fn apply_patch_prompt_with_thread_label_omits_command_line() {");
  ("src/bottom_pane/approval_overlay.rs", 2375, "test", "#[test]", "fn apply_patch_prompt_without_changes_shows_unavailable_destination() {");
  ("src/bottom_pane/approval_overlay.rs", 2394, "test", "#[test]", "fn network_exec_prompt_title_includes_host() {");
  ("src/bottom_pane/approval_overlay.rs", 2456, "test", "#[test]", "fn ctrl_shift_a_opens_fullscreen() {");
  ("src/bottom_pane/approval_overlay.rs", 2477, "test", "#[test]", "fn exec_history_cell_wraps_with_two_space_indent() {");
  ("src/bottom_pane/approval_overlay.rs", 2508, "test", "#[test]", "fn exec_history_cell_does_not_render_blank_action_for_empty_command() {");
  ("src/bottom_pane/approval_overlay.rs", 2531, "test", "#[test]", "fn network_access_command_history_uses_target_without_structured_context() {");
  ("src/bottom_pane/approval_overlay.rs", 2577, "test", "#[test]", "fn esc_cancels_mcp_elicitation() {");
  ("src/bottom_pane/approval_overlay.rs", 2608, "test", "#[test]", "fn esc_still_cancels_elicitation_with_custom_overlap() {");
  ("src/bottom_pane/approval_overlay.rs", 2687, "test", "#[test]", "fn enter_sets_last_selected_index_without_dismissing() {");
  ("src/bottom_pane/approval_overlay.rs", 2714, "cfg", "#[cfg(test)]", "mod clipping_tests;");
  ("src/bottom_pane/approval_overlay.rs", 2715, "path", "#[path = \"approval_overlay/clipping_tests.rs\"]", "mod clipping_tests;");
  ("src/bottom_pane/async_questions/mod.rs", 327, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/bottom_pane/async_questions/mod.rs", 328, "path", "#[path = \"state_tests.rs\"]", "mod tests;");
  ("src/bottom_pane/async_questions/state_tests.rs", 30, "test", "#[test]", "fn completed_requests_keep_large_pastes_and_confirmed_choices_but_drop_untouched_requests() {");
  ("src/bottom_pane/async_questions/state_tests.rs", 68, "test", "#[test]", "fn replay_preserves_drafts_and_does_not_reopen_handled_questions() {");
  ("src/bottom_pane/async_questions/state_tests.rs", 95, "test", "#[test]", "fn arrival_preserves_vim_undo_and_navigation_flushes_buffered_input() {");
  ("src/bottom_pane/async_questions/state_tests.rs", 133, "test", "#[test]", "fn long_prompt_keeps_the_active_input_visible() {");
  ("src/bottom_pane/async_questions/state_tests.rs", 144, "test", "#[test]", "fn wrapped_question_url_keeps_its_complete_destination() {");
  ("src/bottom_pane/async_questions/state_tests.rs", 184, "test", "#[test]", "fn markdown_question_preserves_formatting_and_link_destinations() {");
  ("src/bottom_pane/async_questions/state_tests.rs", 232, "test", "#[test]", "fn selected_other_renders_as_a_dim_placeholder() {");
  ("src/bottom_pane/async_questions/state_tests.rs", 305, "test", "#[test]", "fn question_choice_remaps_paging_and_inline_feedback() {");
  ("src/bottom_pane/async_questions/state_tests.rs", 340, "test", "#[test]", "fn question_inline_history_search() {");
  ("src/bottom_pane/async_questions/state_tests.rs", 367, "test", "#[test]", "fn question_other_remains_visible_at_nine_columns_and_distinguishes_named_other() {");
  ("src/bottom_pane/async_questions/state_tests.rs", 386, "test", "#[test]", "fn horizontally_clipped_choice_cannot_be_submitted() {");
  ("src/bottom_pane/async_questions/state_tests.rs", 410, "test", "#[test]", "fn question_options_reserve_wrapped_height_at_the_width_boundary() {");
  ("src/bottom_pane/async_questions/state_tests.rs", 446, "test", "#[test]", "fn question_other_excludes_clipped_options_at_the_width_boundary() {");
  ("src/bottom_pane/async_questions/state_tests.rs", 467, "test", "#[test]", "fn question_wrapped_options_and_other_share_the_text_indent() {");
  ("src/bottom_pane/async_questions/state_tests.rs", 548, "test", "#[test]", "fn question_wrapped_other_shares_the_text_indent() {");
  ("src/bottom_pane/async_questions/state_tests.rs", 591, "test", "#[test]", "fn existing_cross_context_keymaps_load_without_misleading_submit_hints() {");
  ("src/bottom_pane/async_questions/state_tests.rs", 606, "test", "#[test]", "fn question_navigation_resets_history_recall() {");
  ("src/bottom_pane/async_questions/state_tests.rs", 622, "test", "#[test]", "fn named_choices_share_selection_while_other_keeps_its_inline_cursor() {");
  ("src/bottom_pane/async_questions/state_tests.rs", 673, "test", "#[test]", "fn resolving_another_question_preserves_the_displayed_choice() {");
  ("src/bottom_pane/async_questions/state_tests.rs", 684, "test", "#[test]", "fn answered_questions_do_not_reopen_when_history_precedes_local_drafts() {");
  ("src/bottom_pane/async_questions/state_tests.rs", 709, "test", "#[test]", "fn oversized_question_ids_keep_questions_answerable_without_echoing_the_id() {");
  ("src/bottom_pane/async_questions/state_tests.rs", 728, "test", "#[test]", "fn scrolling_an_oversized_choice_preserves_selection_and_requires_reading_every_line() {");
  ("src/bottom_pane/async_questions/state_tests.rs", 780, "test", "#[test]", "fn paging_waits_for_the_current_choice_to_be_rendered() {");
  ("src/bottom_pane/async_questions/state_tests.rs", 798, "test", "#[test]", "fn leaving_a_clipped_choice_cannot_submit_it_or_the_previous_choice() {");
  ("src/bottom_pane/async_questions/state_tests.rs", 819, "test", "#[test]", "fn empty_paste_does_not_queue_another_answer() {");
  ("src/bottom_pane/chat_composer/agents_navigation_tests.rs", 11, "test", "#[test]", "fn parent_owned_thread_allows_local_commands() {");
  ("src/bottom_pane/chat_composer/agents_navigation_tests.rs", 51, "test", "#[test]", "fn parent_owned_thread_allows_safe_command_selected_from_prefix() {");
  ("src/bottom_pane/chat_composer/agents_navigation_tests.rs", 64, "test", "#[test]", "fn left_navigates_only_from_an_empty_prompt() {");
  ("src/bottom_pane/chat_composer/agents_navigation_tests.rs", 90, "test", "#[test]", "fn left_respects_attachments_pastes_and_other_input_surfaces() {");
  ("src/bottom_pane/chat_composer/agents_navigation_tests.rs", 114, "test", "#[test]", "fn agents_navigation_hint_snapshots() {");
  ("src/bottom_pane/chat_composer/agents_navigation_tests.rs", 146, "test", "#[test]", "fn left_respects_editor_and_edit_history_remaps() {");
  ("src/bottom_pane/chat_composer/agents_navigation_tests.rs", 181, "test", "#[test]", "fn text_entry_keeps_ctrl_b_in_the_editor() {");
  ("src/bottom_pane/chat_composer/agents_navigation_tests.rs", 193, "test", "#[test]", "fn vim_h_opens_agents_only_from_empty_normal_mode() {");
  ("src/bottom_pane/chat_composer/agents_navigation_tests.rs", 225, "test", "#[test]", "fn vim_horizontal_agents_navigation_respects_remaps() {");
  ("src/bottom_pane/chat_composer/agents_navigation_tests.rs", 243, "test", "#[test]", "fn vim_navigation_yields_to_shell_entry() {");
  ("src/bottom_pane/chat_composer/agents_navigation_tests.rs", 256, "test", "#[test]", "fn vim_h_preserves_configured_composer_shortcut() {");
  ("src/bottom_pane/chat_composer/agents_navigation_tests.rs", 269, "test", "#[test]", "fn read_only_vim_navigation_preserves_arrow_and_motion_remaps() {");
  ("src/bottom_pane/chat_composer/attachment_state.rs", 114, "cfg", "#[cfg(test)]", "pub(super) fn take_recent_submission_images(&mut self) -> Vec<PathBuf> {");
  ("src/bottom_pane/chat_composer/blockquote_paste_tests.rs", 8, "test", "#[test]", "fn blockquote_paste_continues_current_line_prefix() {");
  ("src/bottom_pane/chat_composer/blockquote_paste_tests.rs", 40, "test", "#[test]", "fn blockquote_paste_uses_cursor_line_and_preserves_suffix() {");
  ("src/bottom_pane/chat_composer/blockquote_paste_tests.rs", 57, "test", "#[test]", "fn blockquote_paste_large_expands_quoted_text_on_submit() {");
  ("src/bottom_pane/chat_composer/blockquote_paste_tests.rs", 81, "test", "#[test]", "fn blockquote_paste_rendered() {");
  ("src/bottom_pane/chat_composer/blockquote_paste_tests.rs", 95, "test", "#[test]", "fn blockquote_paste_replacing_selected_prefix_stays_literal() {");
  ("src/bottom_pane/chat_composer/blockquote_paste_tests.rs", 125, "test", "#[test]", "fn blockquote_paste_embedded_answer_starts_next_block() {");
  ("src/bottom_pane/chat_composer/blockquote_paste_tests.rs", 135, "test", "#[test]", "fn blockquote_paste_embedded_answer_rendered() {");
  ("src/bottom_pane/chat_composer/completion_target.rs", 355, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/bottom_pane/chat_composer/completion_target.rs", 356, "path", "#[path = \"completion_target_tests.rs\"]", "mod tests;");
  ("src/bottom_pane/chat_composer/completion_target_tests.rs", 5, "test", "#[test]", "fn current_prefixed_token_affinity_does_not_cross_line_break() {");
  ("src/bottom_pane/chat_composer/completion_target_tests.rs", 24, "test", "#[test]", "fn current_prefixed_token_affinity_does_not_cross_separator_before_plain_text() {");
  ("src/bottom_pane/chat_composer/completion_target_tests.rs", 38, "test", "#[test]", "fn current_prefixed_token_prefers_right_after_adjacent_target() {");
  ("src/bottom_pane/chat_composer/completion_target_tests.rs", 55, "test", "#[test]", "fn current_prefixed_token_prefers_right_at_token_start() {");
  ("src/bottom_pane/chat_composer/completion_target_tests.rs", 69, "test", "#[test]", "fn current_prefixed_token_falls_back_from_bound_at_token_on_right() {");
  ("src/bottom_pane/chat_composer/completion_target_tests.rs", 84, "test", "#[test]", "fn current_prefixed_token_falls_back_from_bound_dollar_suffix_on_right() {");
  ("src/bottom_pane/chat_composer/completion_target_tests.rs", 102, "test", "#[test]", "fn current_prefixed_token_targets_later_segment_between_bound_elements() {");
  ("src/bottom_pane/chat_composer/completion_target_tests.rs", 121, "test", "#[test]", "fn current_prefixed_token_bounds_right_candidate_before_bound_element() {");
  ("src/bottom_pane/chat_composer/completion_target_tests.rs", 137, "test", "#[test]", "fn current_prefixed_token_stops_before_overlapping_element() {");
  ("src/bottom_pane/chat_composer/completion_target_tests.rs", 153, "test", "#[test]", "fn current_prefixed_token_stops_at_trailing_space_before_line_break() {");
  ("src/bottom_pane/chat_composer/completion_target_tests.rs", 166, "test", "#[test]", "fn current_prefixed_token_keeps_nested_dollar_prefix_in_same_token() {");
  ("src/bottom_pane/chat_composer/completion_target_tests.rs", 179, "test", "#[test]", "fn typed_qualified_suffix_preserves_bound_plain_mention() {");
  ("src/bottom_pane/chat_composer/completion_target_tests.rs", 198, "test", "#[test]", "fn dollar_query_classifies_shell_and_skill_syntax() {");
  ("src/bottom_pane/chat_composer/edit_history.rs", 443, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/bottom_pane/chat_composer/edit_history.rs", 444, "path", "#[path = \"edit_history_tests.rs\"]", "mod tests;");
  ("src/bottom_pane/chat_composer/edit_history_tests.rs", 53, "test", "#[test]", "fn only_a_shell_prefix_cancels_an_implicit_paste() {");
  ("src/bottom_pane/chat_composer/edit_history_tests.rs", 66, "test", "#[test]", "fn undo_and_redo_group_complete_vim_edits() {");
  ("src/bottom_pane/chat_composer/edit_history_tests.rs", 100, "test", "#[test]", "fn recovered_answers_undo_as_one_vim_edit() {");
  ("src/bottom_pane/chat_composer/edit_history_tests.rs", 210, "test", "#[test]", "fn undo_preserves_repeat_and_pending_operator_bindings() {");
  ("src/bottom_pane/chat_composer/edit_history_tests.rs", 226, "test", "#[test]", "fn undo_and_redo_preserve_confirmed_vim_search() {");
  ("src/bottom_pane/chat_composer/edit_history_tests.rs", 251, "test", "#[test]", "fn externally_canceled_search_operator_finishes_the_undo_transaction() {");
  ("src/bottom_pane/chat_composer/edit_history_tests.rs", 262, "test", "#[test]", "fn normal_mode_explicit_paste_is_its_own_edit_and_replaces_stale_redo() {");
  ("src/bottom_pane/chat_composer/edit_history_tests.rs", 285, "test", "#[test]", "fn normal_mode_direct_insert_and_image_attachment_are_undoable() {");
  ("src/bottom_pane/chat_composer/edit_history_tests.rs", 317, "test", "#[test]", "fn deleting_a_selected_remote_image_is_one_undoable_vim_edit() {");
  ("src/bottom_pane/chat_composer/edit_history_tests.rs", 339, "test", "#[test]", "fn direct_edits_join_the_active_vim_insert_transaction() {");
  ("src/bottom_pane/chat_composer/edit_history_tests.rs", 356, "test", "#[test]", "fn vim_search_query_paste_does_not_invalidate_draft_redo() {");
  ("src/bottom_pane/chat_composer/edit_history_tests.rs", 373, "test", "#[test]", "fn vim_redo_keeps_its_binding_when_history_is_empty() {");
  ("src/bottom_pane/chat_composer/edit_history_tests.rs", 418, "test", "#[test]", "fn ctrl_r_searches_history_in_insert_and_non_vim_modes() {");
  ("src/bottom_pane/chat_composer/edit_history_tests.rs", 432, "test", "#[test]", "fn removing_the_shell_prefix_is_its_own_undoable_edit() {");
  ("src/bottom_pane/chat_composer/edit_history_tests.rs", 445, "test", "#[test]", "fn canceled_reverse_history_preview_preserves_vim_undo_and_repeat() {");
  ("src/bottom_pane/chat_composer/edit_history_tests.rs", 470, "test", "#[test]", "fn canceled_history_preview_preserves_active_vim_commands() {");
  ("src/bottom_pane/chat_composer/edit_history_tests.rs", 500, "test", "#[test]", "fn accepted_reverse_history_preview_starts_a_fresh_vim_edit_history() {");
  ("src/bottom_pane/chat_composer/edit_history_tests.rs", 516, "test", "#[test]", "fn undo_and_redo_use_configured_bindings_and_support_unbinding() {");
  ("src/bottom_pane/chat_composer/edit_history_tests.rs", 586, "test", "#[test]", "fn undo_and_redo_restore_deleted_large_paste_payload() {");
  ("src/bottom_pane/chat_composer/edit_history_tests.rs", 609, "test", "#[test]", "fn undo_and_redo_restore_deleted_image_attachment() {");
  ("src/bottom_pane/chat_composer/edit_history_tests.rs", 639, "test", "#[test]", "fn vim_replace_yank_preserves_existing_image_and_recovers_atomically() {");
  ("src/bottom_pane/chat_composer/edit_history_tests.rs", 658, "test", "#[test]", "fn find_jump_and_search_navigation_never_snapshot_the_draft() {");
  ("src/bottom_pane/chat_composer/edit_history_tests.rs", 708, "test", "#[test]", "fn vim_replace_preserves_slash_completion_and_dispatch() {");
  ("src/bottom_pane/chat_composer/edit_history_tests.rs", 718, "test", "#[test]", "fn vim_replace_backspace_restores_characters_in_new_slash_element() {");
  ("src/bottom_pane/chat_composer/edit_history_tests.rs", 742, "test", "#[test]", "fn vim_replace_delete_backward_restores_characters_hidden_by_prompt_prefixes() {");
  ("src/bottom_pane/chat_composer/edit_history_tests.rs", 753, "test", "#[test]", "fn vim_editing_modes_use_the_same_large_and_image_paste_handling() {");
  ("src/bottom_pane/chat_composer/edit_history_tests.rs", 785, "test", "#[test]", "fn vim_replace_paste_bursts_preserve_overwritten_text_and_repeat() {");
  ("src/bottom_pane/chat_composer/edit_history_tests.rs", 804, "test", "#[test]", "fn vim_replace_completion_preserves_suffix() {");
  ("src/bottom_pane/chat_composer/edit_history_tests.rs", 836, "test", "#[test]", "fn external_editor_import_preserves_replace_backspace_recovery() {");
  ("src/bottom_pane/chat_composer/edit_history_tests.rs", 854, "test", "#[test]", "fn repeated_deletion_leaves_exposed_bang_literal() {");
  ("src/bottom_pane/chat_composer/edit_history_tests.rs", 868, "test", "#[test]", "fn cancelled_history_search_preserves_literal_bang_draft() {");
  ("src/bottom_pane/chat_composer/edit_history_tests.rs", 890, "test", "#[test]", "fn editor_actions_insert_shell_prefixes() {");
  ("src/bottom_pane/chat_composer/edit_history_tests.rs", 917, "test", "#[test]", "fn ordinary_composer_undo_redo_restores_grouped_typing_and_paste() {");
  ("src/bottom_pane/chat_composer/edit_history_tests.rs", 972, "test", "#[test]", "fn detected_paste_is_separate_from_preceding_typing() {");
  ("src/bottom_pane/chat_composer/edit_history_tests.rs", 1032, "test", "#[test]", "fn deferred_command_preserves_undo_until_consumed() {");
  ("src/bottom_pane/chat_composer/edit_history_tests.rs", 1046, "test", "#[test]", "fn disabling_ordinary_undo_discards_vim_redo_on_mode_change() {");
  ("src/bottom_pane/chat_composer/edit_history_tests.rs", 1060, "cfg", "#[cfg(windows)]", "fn altgr_delete_word_is_an_undoable_deletion() {");
  ("src/bottom_pane/chat_composer/edit_history_tests.rs", 1061, "test", "#[test]", "fn altgr_delete_word_is_an_undoable_deletion() {");
  ("src/bottom_pane/chat_composer/edit_history_tests.rs", 1075, "test", "#[test]", "fn vim_put_keeps_an_exposed_bang_literal_on_submission() {");
  ("src/bottom_pane/chat_composer/edit_history_tests.rs", 1094, "test", "#[test]", "fn linewise_put_fills_empty_composer_and_supports_undo_repeat() {");
  ("src/bottom_pane/chat_composer/edit_history_tests.rs", 1117, "test", "#[test]", "fn vim_put_preserves_recalled_literal_slash() {");
  ("src/bottom_pane/chat_composer/edit_history_tests.rs", 1142, "test", "#[test]", "fn paste_before_keeps_a_literal_slash_when_later_exposed() {");
  ("src/bottom_pane/chat_composer/edit_history_tests.rs", 1156, "tokio::test", "#[tokio::test(start_paused = true)]", "async fn expired_count_before_undo_preserves_redo_after_movement() {");
  ("src/bottom_pane/chat_composer/edit_history_tests.rs", 1167, "test", "#[test]", "fn shell_prefix_backspace_cancels_bare_count() {");
  ("src/bottom_pane/chat_composer/edit_history_tests.rs", 1177, "test", "#[test]", "fn explicit_paste_cancels_bare_count_and_keeps_undo_separate() {");
  ("src/bottom_pane/chat_composer/edit_history_tests.rs", 1190, "test", "#[test]", "fn zero_bound_to_repeat_still_extends_decimal_counts() {");
  ("src/bottom_pane/chat_composer/embedded_input_tests.rs", 7, "test", "#[test]", "fn plain_text_composer_keeps_command_prefixes_literal() {");
  ("src/bottom_pane/chat_composer/embedded_input_tests.rs", 31, "test", "#[test]", "fn buffered_typing_survives_vim_changes_and_cancellation() {");
  ("src/bottom_pane/chat_composer/embedded_input_tests.rs", 45, "test", "#[test]", "fn paste_enter_retains_a_one_character_first_line() {");
  ("src/bottom_pane/chat_composer/embedded_input_tests.rs", 53, "test", "#[test]", "fn embedded_composer_shows_validation_error_without_losing_draft() {");
  ("src/bottom_pane/chat_composer/footer_state.rs", 531, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/bottom_pane/chat_composer/footer_state.rs", 532, "path", "#[path = \"footer_state_tests.rs\"]", "mod tests;");
  ("src/bottom_pane/chat_composer/footer_state_tests.rs", 61, "test", "#[test]", "fn retained_command_suggestions_yield_paint_and_cursor_to_find() {");
  ("src/bottom_pane/chat_composer/footer_state_tests.rs", 109, "test", "#[test]", "fn copying_from_find_preserves_the_query_above_selection_feedback() {");
  ("src/bottom_pane/chat_composer/footer_state_tests.rs", 133, "test", "#[test]", "fn interactive_query_keeps_focus_over_underlying_hints_but_empty_override_wins() {");
  ("src/bottom_pane/chat_composer/history_search.rs", 103, "cfg", "#[cfg(test)]", "pub(in crate::bottom_pane) fn history_search_active(&self) -> bool {");
  ("src/bottom_pane/chat_composer/history_search.rs", 544, "cfg", "#[cfg(test)]", "mod paste_tests;");
  ("src/bottom_pane/chat_composer/history_search.rs", 545, "path", "#[path = \"history_search_paste_tests.rs\"]", "mod paste_tests;");
  ("src/bottom_pane/chat_composer/history_search.rs", 548, "cfg", "#[cfg(test)]", "mod tests {");
  ("src/bottom_pane/chat_composer/history_search.rs", 570, "test", "#[test]", "fn vim_normal_j_k_navigate_history_at_history_boundaries() {");
  ("src/bottom_pane/chat_composer/history_search.rs", 618, "test", "#[test]", "fn remapped_vim_normal_history_navigation_does_not_fall_back_to_j_k() {");
  ("src/bottom_pane/chat_composer/history_search.rs", 656, "test", "#[test]", "fn vim_normal_j_k_fall_back_to_multiline_cursor_movement() {");
  ("src/bottom_pane/chat_composer/history_search.rs", 681, "test", "#[test]", "fn vim_normal_operator_motion_does_not_navigate_history() {");
  ("src/bottom_pane/chat_composer/history_search.rs", 714, "test", "#[test]", "fn history_search_opens_without_previewing_latest_entry() {");
  ("src/bottom_pane/chat_composer/history_search.rs", 737, "test", "#[test]", "fn unavailable_history_search_restores_idle_draft() {");
  ("src/bottom_pane/chat_composer/history_search.rs", 763, "test", "#[test]", "fn history_search_match_ranges_are_case_insensitive() {");
  ("src/bottom_pane/chat_composer/history_search.rs", 782, "test", "#[test]", "fn history_search_match_ranges_preserve_unicode_boundaries() {");
  ("src/bottom_pane/chat_composer/history_search.rs", 806, "test", "#[test]", "fn history_search_accepts_matching_entry() {");
  ("src/bottom_pane/chat_composer/history_search.rs", 844, "test", "#[test]", "fn vim_normal_history_search_preview_places_cursor_on_last_char() {");
  ("src/bottom_pane/chat_composer/history_search.rs", 875, "test", "#[test]", "fn history_search_stays_on_single_match_at_boundaries() {");
  ("src/bottom_pane/chat_composer/history_search.rs", 930, "test", "#[test]", "fn history_search_footer_action_hints_are_emphasized() {");
  ("src/bottom_pane/chat_composer/history_search.rs", 1007, "test", "#[test]", "fn history_search_highlights_matches_until_accepted() {");
  ("src/bottom_pane/chat_composer/history_search.rs", 1115, "test", "#[test]", "fn history_search_esc_restores_original_draft() {");
  ("src/bottom_pane/chat_composer/history_search.rs", 1143, "test", "#[test]", "fn history_search_ctrl_c_restores_original_draft() {");
  ("src/bottom_pane/chat_composer/history_search.rs", 1183, "test", "#[test]", "fn history_search_flushes_pending_first_char_before_snapshot() {");
  ("src/bottom_pane/chat_composer/history_search.rs", 1211, "test", "#[test]", "fn history_search_flushes_buffered_paste_before_snapshot() {");
  ("src/bottom_pane/chat_composer/history_search.rs", 1249, "test", "#[test]", "fn history_search_esc_resets_normal_history_navigation() {");
  ("src/bottom_pane/chat_composer/history_search.rs", 1282, "test", "#[test]", "fn history_search_no_match_restores_preview_but_keeps_search_open() {");
  ("src/bottom_pane/chat_composer/history_search_paste_tests.rs", 45, "test", "#[test]", "fn history_search_paste_appends_query_and_accepts_match() {");
  ("src/bottom_pane/chat_composer/history_search_paste_tests.rs", 82, "test", "#[test]", "fn history_search_large_paste_clamps_cursor() {");
  ("src/bottom_pane/chat_composer/history_search_paste_tests.rs", 100, "test", "#[test]", "fn history_search_empty_paste_preserves_selected_match() {");
  ("src/bottom_pane/chat_composer/history_search_paste_tests.rs", 120, "test", "#[test]", "fn history_search_paste_shows_separators_and_matches_original_query() {");
  ("src/bottom_pane/chat_composer/history_search_paste_tests.rs", 157, "test", "#[test]", "fn history_search_paste_preserves_original_draft_on_miss_and_cancel() {");
  ("src/bottom_pane/chat_composer/history_search_paste_tests.rs", 185, "test", "#[test]", "fn history_search_paste_uses_full_sanitized_text() {");
  ("src/bottom_pane/chat_composer/image_completion_tests.rs", 1, "cfg", "#![cfg(test)]", "//! Image attachment and text fallback for file picker selections.");
  ("src/bottom_pane/chat_composer/image_completion_tests.rs", 10, "test", "#[test]", "fn image_completion_submits_the_file_from_the_search_root() {");
  ("src/bottom_pane/chat_composer/image_completion_tests.rs", 30, "cfg", "#[cfg(unix)]", "fn image_completion_keeps_a_named_pipe_as_relative_text() {");
  ("src/bottom_pane/chat_composer/image_completion_tests.rs", 31, "test", "#[test]", "fn image_completion_keeps_a_named_pipe_as_relative_text() {");
  ("src/bottom_pane/chat_composer/mentions_layout_tests.rs", 86, "test", "#[test]", "fn mention_scopes_overlay_history_without_moving_composer_or_footer() {");
  ("src/bottom_pane/chat_composer/mentions_layout_tests.rs", 154, "test", "#[test]", "fn mention_menu_reserves_height_above_composer_and_owns_cursor_over_interactive_footer() {");
  ("src/bottom_pane/chat_composer/mentions_layout_tests.rs", 191, "test", "#[test]", "fn fallback_completions_keep_the_draft_cursor_and_footer_anchored() {");
  ("src/bottom_pane/chat_composer/mentions_layout_tests.rs", 244, "test", "#[test]", "fn task_mention_titles_are_normalized_and_bounded_before_insertion() {");
  ("src/bottom_pane/chat_composer/mouse.rs", 166, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/bottom_pane/chat_composer/mouse.rs", 167, "path", "#[path = \"mouse_tests.rs\"]", "mod tests;");
  ("src/bottom_pane/chat_composer/mouse_tests.rs", 23, "test", "#[test]", "fn composer_mouse_edits_flush_typing_and_reconcile_placeholders() {");
  ("src/bottom_pane/chat_composer/mouse_tests.rs", 61, "test", "#[test]", "fn recovery_keeps_unselected_text_after_a_held_replace_key() {");
  ("src/bottom_pane/chat_composer/mouse_tests.rs", 91, "test", "#[test]", "fn backspace_deletes_a_body_selection_before_an_absorbed_prefix() {");
  ("src/bottom_pane/chat_composer/mouse_tests.rs", 114, "test", "#[test]", "fn selected_text_navigation_does_not_recall_history_or_select_images() {");
  ("src/bottom_pane/chat_composer/mouse_tests.rs", 165, "test", "#[test]", "fn right_click_copy_uses_the_refreshed_editor_bounds() {");
  ("src/bottom_pane/chat_composer/mouse_tests.rs", 243, "test", "#[test]", "fn selection_release_copies_and_keeps_the_editable_selection() {");
  ("src/bottom_pane/chat_composer/mouse_tests.rs", 301, "test", "#[test]", "fn selection_release_reports_only_clipboard_result() {");
  ("src/bottom_pane/chat_composer/paste_input.rs", 453, "cfg", "#[cfg(test)]", "mod blockquote_paste_tests;");
  ("src/bottom_pane/chat_composer/paste_input.rs", 454, "path", "#[path = \"blockquote_paste_tests.rs\"]", "mod blockquote_paste_tests;");
  ("src/bottom_pane/chat_composer/paste_tests.rs", 12, "cfg", "#[cfg(unix)]", "fn pasting_fifo_path_keeps_it_editable() {");
  ("src/bottom_pane/chat_composer/paste_tests.rs", 13, "test", "#[test]", "fn pasting_fifo_path_keeps_it_editable() {");
  ("src/bottom_pane/chat_composer/paste_tests.rs", 33, "tokio::test", "#[tokio::test(start_paused = true)]", "async fn paste_burst_keeps_newlines_after_short_unicode_and_flushed_lines() {");
  ("src/bottom_pane/chat_composer/paste_tests.rs", 66, "test", "#[test]", "fn paste_burst_tabs_preserve_multiline_draft() {");
  ("src/bottom_pane/chat_composer/paste_tests.rs", 119, "test", "#[test]", "fn paste_burst_tabs_refresh_idle_timeout() {");
  ("src/bottom_pane/chat_composer/paste_tests.rs", 141, "test", "#[test]", "fn paste_burst_tab_does_not_accept_a_completion() {");
  ("src/bottom_pane/chat_composer/paste_tests.rs", 163, "test", "#[test]", "fn paste_burst_expired_before_tab_still_queues() {");
  ("src/bottom_pane/chat_composer/paste_tests.rs", 185, "test", "#[test]", "fn paste_burst_modified_queue_binding_still_dispatches() {");
  ("src/bottom_pane/chat_composer/paste_tests.rs", 206, "test", "#[test]", "fn pasting_filepath_attaches_image() {");
  ("src/bottom_pane/chat_composer/paste_tests.rs", 237, "test", "#[test]", "fn pasting_relative_image_paths_preserves_shell_escaping() {");
  ("src/bottom_pane/chat_composer/paste_tests.rs", 249, "cfg", "#[cfg(unix)]", "(\"Photo of 12\\\".png\", [22, 23, 24, 255]),");
  ("src/bottom_pane/chat_composer/paste_tests.rs", 251, "cfg", "#[cfg(unix)]", "(\"Photo\\\\ of\\\\ 12\\\\\\\".png\", [25, 26, 27, 255]),");
  ("src/bottom_pane/chat_composer/paste_tests.rs", 273, "cfg", "#[cfg(unix)]", "(\"Photo of 12\\\".png\", \"Photo of 12\\\".png\"),");
  ("src/bottom_pane/chat_composer/paste_tests.rs", 275, "cfg", "#[cfg(unix)]", "(\"'Photo of 12\\\".png'\", \"Photo of 12\\\".png\"),");
  ("src/bottom_pane/chat_composer/paste_tests.rs", 277, "cfg", "#[cfg(unix)]", "(\"Photo\\\\ of\\\\ 12\\\\\\\".png\", \"Photo of 12\\\".png\"),");
  ("src/bottom_pane/chat_composer/paste_tests.rs", 298, "test", "#[test]", "fn pasting_invalid_image_paths_keeps_the_exact_text() {");
  ("src/bottom_pane/chat_composer/paste_tests.rs", 340, "cfg", "#[cfg(unix)]", "fn oversized_pasted_image_reports_error_without_copying() {");
  ("src/bottom_pane/chat_composer/paste_tests.rs", 341, "test", "#[test]", "fn oversized_pasted_image_reports_error_without_copying() {");
  ("src/bottom_pane/chat_composer/paste_tests.rs", 381, "test", "#[test]", "fn burst_paste_fast_small_buffers_and_flushes_on_stop() {");
  ("src/bottom_pane/chat_composer/popup_state.rs", 141, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/bottom_pane/chat_composer/popup_state.rs", 142, "path", "#[path = \"popup_state_tests.rs\"]", "mod tests;");
  ("src/bottom_pane/chat_composer/popup_state_tests.rs", 5, "test", "#[test]", "fn dismissed_tokens_after_adjacent_elements_are_occurrence_scoped() {");
  ("src/bottom_pane/chat_composer/popup_state_tests.rs", 31, "test", "#[test]", "fn nested_at_query_does_not_count_as_complete_dismissed_token() {");
  ("src/bottom_pane/chat_composer/popup_state_tests.rs", 44, "test", "#[test]", "fn non_sigil_elements_delimit_dismissed_token_occurrences() {");
  ("src/bottom_pane/chat_composer/reconnect.rs", 377, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/bottom_pane/chat_composer/reconnect.rs", 378, "path", "#[path = \"reconnect_tests.rs\"]", "mod tests;");
  ("src/bottom_pane/chat_composer/reconnect_tests.rs", 9, "tokio::test", "#[tokio::test(start_paused = true)]", "async fn draft_handoff_preserves_newline_after_short_unicode_prefix() {");
  ("src/bottom_pane/chat_composer/reconnect_tests.rs", 30, "tokio::test", "#[tokio::test(start_paused = true)]", "async fn handoff_edit_discards_stale_command_before_ordinary_enter() {");
  ("src/bottom_pane/chat_composer/reconnect_tests.rs", 59, "test", "#[test]", "fn offline_delete_reveals_the_edited_row_without_moving_the_caret() {");
  ("src/bottom_pane/chat_composer/reconnect_tests.rs", 115, "test", "#[test]", "fn reconnect_expands_pastes_preserving_images_and_cursor() {");
  ("src/bottom_pane/chat_composer/reconnect_tests.rs", 146, "test", "#[test]", "fn reconnect_edit_removes_deleted_attachment_and_paste_metadata() {");
  ("src/bottom_pane/chat_composer/reconnect_tests.rs", 162, "test", "#[test]", "fn reconnect_edit_cancels_history_preview_without_losing_original_draft() {");
  ("src/bottom_pane/chat_composer/reconnect_tests.rs", 179, "test", "#[test]", "fn unavailable_thread_dispatches_recovery_and_local_commands() {");
  ("src/bottom_pane/chat_composer/reconnect_tests.rs", 233, "test", "#[test]", "fn unavailable_thread_accepts_highlighted_recovery_completion() {");
  ("src/bottom_pane/chat_composer/reconnect_tests.rs", 300, "test", "#[test]", "fn unavailable_thread_vim_escape_and_search_keep_popup_closed() {");
  ("src/bottom_pane/chat_composer/reconnect_tests.rs", 329, "test", "#[test]", "fn disconnected_vim_submit_after_escape_dispatches_the_complete_command() {");
  ("src/bottom_pane/chat_composer/reconnect_tests.rs", 346, "test", "#[test]", "fn disconnected_menu_keeps_its_selection_across_redraws_and_restores_the_catalog() {");
  ("src/bottom_pane/chat_composer/reconnect_tests.rs", 393, "test", "#[test]", "fn disconnected_popup_never_retargets_export_to_exit() {");
  ("src/bottom_pane/chat_composer/reconnect_tests.rs", 422, "test", "#[test]", "fn disconnected_popup_does_not_submit_the_draft_when_the_cursor_splits_the_name() {");
  ("src/bottom_pane/chat_composer/reconnect_tests.rs", 449, "test", "#[test]", "fn disconnected_popup_requires_navigation_when_the_selection_disappears() {");
  ("src/bottom_pane/chat_composer/reconnect_tests.rs", 473, "test", "#[test]", "fn disconnected_input_dispatches_local_config_command() {");
  ("src/bottom_pane/chat_composer/reconnect_tests.rs", 493, "test", "#[test]", "fn unavailable_thread_dispatches_inline_commands_with_configured_submit_key() {");
  ("src/bottom_pane/chat_composer/reconnect_tests.rs", 520, "test", "#[test]", "fn restricted_input_preserves_blocked_drafts_and_attachments() {");
  ("src/bottom_pane/chat_composer/reconnect_tests.rs", 579, "test", "#[test]", "fn unavailable_thread_expands_pasted_commands_without_dispatching() {");
  ("src/bottom_pane/chat_composer/reconnect_tests.rs", 595, "test", "#[test]", "fn disconnected_edit_invalidates_ordinary_redo() {");
  ("src/bottom_pane/chat_composer/reconnect_tests.rs", 608, "test", "#[test]", "fn disconnected_completion_checks_the_full_command_and_task_state() {");
  ("src/bottom_pane/chat_composer/reconnect_tests.rs", 629, "test", "#[test]", "fn disconnected_mid_token_keeps_arguments_and_dispatches_literal_aliases() {");
  ("src/bottom_pane/chat_composer/reconnect_tests.rs", 654, "test", "#[test]", "fn disconnected_shutdown_prefix_requires_completion_before_submit() {");
  ("src/bottom_pane/chat_composer/skill_completion_tests.rs", 1, "cfg", "#![cfg(test)]", "//! Skill completion and its rendering in both mention pickers.");
  ("src/bottom_pane/chat_composer/skill_completion_tests.rs", 11, "test", "#[test]", "fn skill_completion_attaches_typed_punctuation_snapshot() {");
  ("src/bottom_pane/chat_composer/skill_completion_tests.rs", 42, "test", "#[test]", "fn unified_skill_completion_keeps_draft_spacing_after_punctuation() {");
  ("src/bottom_pane/chat_composer/skill_completion_tests.rs", 83, "test", "#[test]", "fn skill_completion_keeps_space_after_cursor_navigation() {");
  ("src/bottom_pane/chat_composer/skill_completion_tests.rs", 101, "tokio::test", "#[tokio::test(start_paused = true)]", "async fn skill_completion_keeps_space_before_a_punctuation_paste_burst() {");
  ("src/bottom_pane/chat_composer/skill_completion_tests.rs", 123, "test", "#[test]", "fn default_unified_mention_popup_snapshot() {");
  ("src/bottom_pane/chat_composer/skill_completion_tests.rs", 166, "test", "#[test]", "fn skill_popup_accepts_lowercase_skill_named_like_env_var() {");
  ("src/bottom_pane/chat_composer/slash_argument.rs", 377, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/bottom_pane/chat_composer/slash_argument.rs", 378, "path", "#[path = \"slash_argument_tests.rs\"]", "mod tests;");
  ("src/bottom_pane/chat_composer/slash_argument_tests.rs", 1, "cfg", "#![cfg(test)]", "use super::*;");
  ("src/bottom_pane/chat_composer/slash_argument_tests.rs", 11, "test", "#[test]", "fn slash_argument_completion_and_dismissal() {");
  ("src/bottom_pane/chat_composer/slash_argument_tests.rs", 48, "test", "#[test]", "fn removing_the_recalled_slash_enables_the_exposed_command() {");
  ("src/bottom_pane/chat_composer/slash_argument_tests.rs", 67, "test", "#[test]", "fn slash_argument_completion_preserves_tail_and_enter_submits_literal() {");
  ("src/bottom_pane/chat_composer/slash_argument_tests.rs", 88, "test", "#[test]", "fn slash_mcp_login_opens_before_names_arrive() {");
  ("src/bottom_pane/chat_composer/slash_argument_tests.rs", 147, "test", "#[test]", "fn slash_mcp_login_empty_and_stale_results_do_not_dismiss_or_reopen_picker() {");
  ("src/bottom_pane/chat_composer/slash_argument_tests.rs", 177, "test", "#[test]", "fn slash_mcp_login_scope_change_rejects_old_names_and_preserves_settings() {");
  ("src/bottom_pane/chat_composer/slash_argument_tests.rs", 218, "test", "#[test]", "fn slash_argument_popup_gives_modified_down_to_submit_binding() {");
  ("src/bottom_pane/chat_composer/slash_argument_tests.rs", 237, "test", "#[test]", "fn slash_argument_respects_catalog_and_unavailable_thread() {");
  ("src/bottom_pane/chat_composer/slash_argument_tests.rs", 272, "test", "#[test]", "fn named_settings_complete_names_and_both_value_forms() {");
  ("src/bottom_pane/chat_composer/slash_argument_tests.rs", 297, "test", "#[test]", "fn named_setting_completion_preserves_tail_and_respects_shell_context() {");
  ("src/bottom_pane/chat_composer/slash_argument_tests.rs", 375, "test", "#[test]", "fn named_setting_popup_snapshot() {");
  ("src/bottom_pane/chat_composer/slash_argument_tests.rs", 392, "test", "#[test]", "fn slash_argument_acceptance_revalidates_the_draft() {");
  ("src/bottom_pane/chat_composer/slash_argument_tests.rs", 419, "test", "#[test]", "fn slash_argument_revalidates_restricted_mode_before_acceptance_and_redraw() {");
  ("src/bottom_pane/chat_composer/slash_argument_tests.rs", 436, "test", "#[test]", "fn slash_argument_respects_parent_owned_policy_before_acceptance() {");
  ("src/bottom_pane/chat_composer/slash_argument_tests.rs", 455, "test", "#[test]", "fn slash_argument_restricted_completion_retains_single_line_recovery_semantics() {");
  ("src/bottom_pane/chat_composer/slash_argument_tests.rs", 470, "test", "#[test]", "fn parent_owned_unavailable_thread_retains_argument_recovery() {");
  ("src/bottom_pane/chat_composer/slash_argument_tests.rs", 491, "test", "#[test]", "fn slash_tab_completion_moves_cursor_to_end() {");
  ("src/bottom_pane/chat_composer/slash_input.rs", 783, "cfg", "#[cfg(test)]", "mod tests {");
  ("src/bottom_pane/chat_composer/slash_input.rs", 820, "test", "#[test]", "fn shutdown_prefix_requires_completion_before_submission() {");
  ("src/bottom_pane/chat_composer/slash_input.rs", 834, "test", "#[test]", "fn second_tab_queues_completed_shutdown_command_while_running() {");
  ("src/bottom_pane/chat_composer/slash_input.rs", 852, "test", "#[test]", "fn shutdown_completion_consumes_existing_trailing_space() {");
  ("src/bottom_pane/chat_composer/slash_input.rs", 864, "test", "#[test]", "fn tab_queues_exact_shutdown_before_trailing_space() {");
  ("src/bottom_pane/chat_composer/slash_input.rs", 876, "test", "#[test]", "fn shutdown_tab_completes_explicit_selection() {");
  ("src/bottom_pane/chat_composer/slash_input.rs", 888, "test", "#[test]", "fn shutdown_tab_preserves_text_after_the_cursor() {");
  ("src/bottom_pane/chat_composer/slash_input.rs", 902, "test", "#[test]", "fn unavailable_side_conversation_command_still_opens_popup() {");
  ("src/bottom_pane/chat_composer/slash_input.rs", 913, "test", "#[test]", "fn side_conversation_tab_completes_available_match_after_unavailable_rows() {");
  ("src/bottom_pane/chat_composer/slash_input.rs", 925, "test", "#[test]", "fn side_conversation_tab_does_not_queue_unavailable_match_while_task_running() {");
  ("src/bottom_pane/chat_composer/slash_input.rs", 938, "test", "#[test]", "fn side_conversation_tab_queues_exact_available_match_while_task_running() {");
  ("src/bottom_pane/chat_composer/slash_input.rs", 962, "test", "#[test]", "fn side_conversation_slash_is_inserted_after_unavailable_match() {");
  ("src/bottom_pane/chat_composer/slash_input.rs", 975, "test", "#[test]", "fn esc_dismisses_slash_popup_while_idle() {");
  ("src/bottom_pane/chat_composer/slash_input.rs", 986, "test", "#[test]", "fn slash_completion_preserves_existing_draft_tail_for_inline_arg_commands() {");
  ("src/bottom_pane/chat_composer/slash_input.rs", 1004, "test", "#[test]", "fn persistent_menu_selection_dispatches_existing_goal_controls() {");
  ("src/bottom_pane/chat_composer/slash_input.rs", 1017, "test", "#[test]", "fn persistent_menu_selection_keeps_the_draft_for_the_next_turn() {");
  ("src/bottom_pane/chat_composer/slash_input.rs", 1046, "test", "#[test]", "fn slash_completion_does_not_preserve_existing_draft_tail_for_other_commands() {");
  ("src/bottom_pane/chat_composer/slash_input.rs", 1058, "test", "#[test]", "fn slash_completion_does_not_turn_command_suffix_into_args() {");
  ("src/bottom_pane/chat_composer/snapshot_tests.rs", 20, "test", "#[test]", "fn painted_draft_preserves_text_cursor_and_element_styles() {");
  ("src/bottom_pane/chat_composer/snapshot_tests.rs", 80, "test", "#[test]", "fn typing_preview_matches_settled_row_and_cursor_without_changing_draft() {");
  ("src/bottom_pane/chat_composer/snapshot_tests.rs", 132, "test", "#[test]", "fn plugin_mention_uses_display_name_for_opaque_id() {");
  ("src/bottom_pane/chat_composer/snapshot_tests.rs", 160, "test", "#[test]", "fn shortcut_footer_displays_configured_chords() {");
  ("src/bottom_pane/chat_composer/snapshot_tests.rs", 205, "test", "#[test]", "fn draft_and_voice_composer_snapshots() {");
  ("src/bottom_pane/chat_composer/sparkle.rs", 429, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/bottom_pane/chat_composer/sparkle.rs", 430, "path", "#[path = \"sparkle_tests.rs\"]", "mod tests;");
  ("src/bottom_pane/chat_composer/sparkle_tests.rs", 113, "test", "#[test]", "fn sparkle_matches_the_original_starfield_and_protects_the_placeholder_and_cursor() {");
  ("src/bottom_pane/chat_composer/sparkle_tests.rs", 175, "test", "#[test]", "fn sparkle_fades_without_adding_dots_and_finishes_by_fifteen_seconds() {");
  ("src/bottom_pane/chat_composer/sparkle_tests.rs", 226, "test", "#[test]", "fn the_first_buffered_character_and_empty_escape_clear_visible_stars() {");
  ("src/bottom_pane/chat_composer/sparkle_tests.rs", 255, "test", "#[test]", "fn shortcut_help_preserves_an_unused_sparkle_but_literal_question_marks_do_not() {");
  ("src/bottom_pane/chat_composer/sparkle_tests.rs", 371, "test", "#[test]", "fn shortcut_help_hides_visible_sparkles_without_restarting_their_deadline() {");
  ("src/bottom_pane/chat_composer/sparkle_tests.rs", 458, "test", "#[test]", "fn disconnected_sparkle_edits_are_tracked_between_renders() {");
  ("src/bottom_pane/chat_composer/sparkle_tests.rs", 528, "test", "#[test]", "fn a_fresh_astra_response_waits_for_the_pending_command_to_leave() {");
  ("src/bottom_pane/chat_composer/sparkle_tests.rs", 573, "test", "#[test]", "fn an_attachment_ends_the_sparkle_even_after_the_composer_is_cleared() {");
  ("src/bottom_pane/chat_composer/sparkle_tests.rs", 590, "test", "#[test]", "fn history_search_acceptance_and_cancellation_update_sparkles_before_rendering() {");
  ("src/bottom_pane/chat_composer/sparkle_tests.rs", 636, "test", "#[test]", "fn canceled_history_search_restores_visible_stars_only_before_the_original_deadline() {");
  ("src/bottom_pane/chat_composer/sparkle_tests.rs", 700, "test", "#[test]", "fn history_search_preserves_a_held_sparkle_command_without_reclassifying_it() {");
  ("src/bottom_pane/chat_composer/sparkle_tests.rs", 761, "test", "#[test]", "fn cancelling_history_search_preserves_a_typed_command_despite_attachment_previews() {");
  ("src/bottom_pane/chat_composer/sparkle_tests.rs", 790, "test", "#[test]", "fn fresh_draft_replacement_ends_search_and_dismisses_sparkles() {");
  ("src/bottom_pane/chat_composer/sparkle_tests.rs", 805, "test", "#[test]", "fn arbitrary_commands_preserve_a_never_used_fresh_opportunity() {");
  ("src/bottom_pane/chat_composer/sparkle_tests.rs", 854, "test", "#[test]", "fn canceled_commands_remain_eligible_but_inserted_content_and_ordinary_paste_do_not() {");
  ("src/bottom_pane/chat_composer/sparkle_tests.rs", 912, "test", "#[test]", "fn review_regression_canceling_a_held_slash_restores_sparkle_command_tracking() {");
  ("src/bottom_pane/chat_composer/sparkle_tests.rs", 953, "test", "#[test]", "fn buffered_commands_and_read_only_inline_arguments_preserve_eligibility() {");
  ("src/bottom_pane/chat_composer/sparkle_tests.rs", 991, "test", "#[test]", "fn commands_hide_a_started_sparkle_without_restarting_its_deadline() {");
  ("src/bottom_pane/chat_composer/sparkle_tests.rs", 1045, "test", "#[test]", "fn focus_startup_work_and_configuration_do_not_extend_a_started_deadline() {");
  ("src/bottom_pane/chat_composer/status_surface.rs", 198, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/bottom_pane/chat_composer/status_surface.rs", 199, "path", "#[path = \"status_surface_tests.rs\"]", "mod tests;");
  ("src/bottom_pane/chat_composer/status_surface_tests.rs", 26, "test", "#[test]", "fn extension_status_line_clips_links_to_footer_layout() {");
  ("src/bottom_pane/chat_composer/status_surface_tests.rs", 130, "test", "#[test]", "fn status_line_keeps_the_caret_anchored_while_typing() {");
  ("src/bottom_pane/chat_composer/status_surface_tests.rs", 150, "test", "#[test]", "fn extension_uses_the_full_width_after_resize() {");
  ("src/bottom_pane/chat_composer/status_surface_tests.rs", 197, "test", "#[test]", "fn provider_status_and_hints_use_separate_rows() {");
  ("src/bottom_pane/chat_composer/status_surface_tests.rs", 238, "test", "#[test]", "fn status_rows_respect_host_budget_and_yield_to_the_draft() {");
  ("src/bottom_pane/chat_composer/status_surface_tests.rs", 313, "test", "#[test]", "fn sidebar_focus_keeps_dim_extension_status_rows() {");
  ("src/bottom_pane/chat_composer/status_surface_tests.rs", 359, "test", "#[test]", "fn thumbnails_fit_after_basic_footer_rows_and_before_extra_status() {");
  ("src/bottom_pane/chat_composer/status_surface_tests.rs", 461, "test", "#[test]", "fn extension_status_paints_with_the_current_theme_at_the_same_width() {");
  ("src/bottom_pane/chat_composer/status_surface_tests.rs", 505, "test", "#[test]", "fn extension_status_keeps_its_rows_when_effort_changes() {");
  ("src/bottom_pane/chat_composer/status_surface_tests.rs", 534, "test", "#[test]", "fn native_status_wraps_links_within_the_host_budget() {");
  ("src/bottom_pane/chat_composer/status_surface_tests.rs", 587, "test", "#[test]", "fn native_wrap_tracks_agent_label_and_content_changes_at_the_same_width() {");
  ("src/bottom_pane/chat_composer/status_surface_tests.rs", 616, "tokio::test", "#[tokio::test(start_paused = true)]", "async fn native_effort_transition_restores_wrapping_after_its_final_frame() {");
  ("src/bottom_pane/chat_composer/status_surface_tests.rs", 696, "test", "#[test]", "fn passive_activity_keeps_shortcuts_only_when_the_complete_hint_fits() {");
  ("src/bottom_pane/chat_composer/status_surface_tests.rs", 728, "test", "#[test]", "fn paging_keeps_the_persistent_timer_on_one_row() {");
  ("src/bottom_pane/chat_composer/status_surface_tests.rs", 760, "test", "#[test]", "fn fullscreen_plan_indicator_keeps_the_cycle_hint_when_it_fits() {");
  ("src/bottom_pane/chat_composer/status_surface_tests.rs", 848, "test", "#[test]", "fn footer_layout_in_fullscreen_and_scrollback() {");
  ("src/bottom_pane/chat_composer/status_surface_tests.rs", 907, "test", "#[test]", "fn active_side_action_keeps_plan_expanded_on_the_other_row() {");
  ("src/bottom_pane/chat_composer/status_surface_tests.rs", 929, "test", "#[test]", "fn saved_side_shortcuts_follow_input_availability() {");
  ("src/bottom_pane/chat_composer/status_surface_tests.rs", 965, "test", "#[test]", "fn oversized_goal_yields_to_an_eligible_whole_hint_with_status_disabled() {");
  ("src/bottom_pane/chat_composer/status_surface_tests.rs", 996, "test", "#[test]", "fn shortcut_help_stays_above_the_prompt_and_bottom_status() {");
  ("src/bottom_pane/chat_composer/status_surface_tests.rs", 1051, "test", "#[test]", "fn shortcut_help_keeps_bottom_anchored_composer_status_and_cursor_stable() {");
  ("src/bottom_pane/chat_composer/status_surface_tests.rs", 1088, "test", "#[test]", "fn shortcut_help_keeps_input_and_close_hint_visible_when_height_is_tiny() {");
  ("src/bottom_pane/chat_composer/status_surface_tests.rs", 1124, "test", "#[test]", "fn shortcut_help_close_row_uses_runtime_binding_and_narrow_fallback() {");
  ("src/bottom_pane/chat_composer/status_surface_tests.rs", 1153, "test", "#[test]", "fn status_survives_hints_feedback_and_queue() {");
  ("src/bottom_pane/chat_composer/status_surface_tests.rs", 1186, "test", "#[test]", "fn transcript_search_keeps_status_and_query_cursor() {");
  ("src/bottom_pane/chat_composer/status_surface_tests.rs", 1220, "test", "#[test]", "fn input_history_search_uses_the_final_row() {");
  ("src/bottom_pane/chat_composer/status_surface_tests.rs", 1231, "test", "#[test]", "fn slash_suggestions_take_space_before_status_expands() {");
  ("src/bottom_pane/chat_composer/status_surface_tests.rs", 1257, "test", "#[test]", "fn slash_popup_preserves_footer_and_selection_style() {");
  ("src/bottom_pane/chat_composer/status_surface_tests.rs", 1325, "test", "#[test]", "fn activity_shortcut_help_follows_runtime_binding() {");
  ("src/bottom_pane/chat_composer/vim_register.rs", 163, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/bottom_pane/chat_composer/vim_register.rs", 164, "path", "#[path = \"vim_register_tests.rs\"]", "mod tests;");
  ("src/bottom_pane/chat_composer/vim_register_tests.rs", 1, "cfg", "#![cfg(test)]", "//! Rich register coverage through real composer input and submission preparation.");
  ("src/bottom_pane/chat_composer/vim_register_tests.rs", 38, "test", "#[test]", "fn yank_and_repeated_paste_create_fresh_rich_objects() {");
  ("src/bottom_pane/chat_composer/vim_register_tests.rs", 70, "test", "#[test]", "fn deleted_rich_register_survives_clear_and_linewise_paste() {");
  ("src/bottom_pane/chat_composer/vim_register_tests.rs", 96, "test", "#[test]", "fn composer_handoff_preserves_only_the_live_rich_register() {");
  ("src/bottom_pane/chat_composer/vim_register_tests.rs", 136, "test", "#[test]", "fn insert_yank_and_dot_preserve_rich_payloads() {");
  ("src/bottom_pane/chat_composer/vim_register_tests.rs", 171, "test", "#[test]", "fn insert_yank_repeat_keeps_original_text_after_word_deletion() {");
  ("src/bottom_pane/chat_composer/vim_register_tests.rs", 191, "test", "#[test]", "fn plain_delete_replaces_rich_register() {");
  ("src/bottom_pane/chat_composer/vim_register_tests.rs", 203, "test", "#[test]", "fn rich_paste_renders_unique_image_and_paste_labels() {");
  ("src/bottom_pane/chat_composer/vim_register_tests.rs", 219, "test", "#[test]", "fn replace_yank_inserts_rich_objects_without_stale_character_recovery() {");
  ("src/bottom_pane/chat_composer/vim_register_tests.rs", 249, "test", "#[test]", "fn equal_length_plain_replace_yank_records_dot() {");
  ("src/bottom_pane/chat_composer/vim_register_tests.rs", 264, "test", "#[test]", "fn empty_insert_and_replace_yanks_do_not_replay_a_later_register() {");
  ("src/bottom_pane/chat_composer/vim_register_tests.rs", 282, "test", "#[test]", "fn linewise_rich_paste_preserves_the_cursor_on_the_leading_element() {");
  ("src/bottom_pane/chat_composer/vim_register_tests.rs", 338, "test", "#[test]", "fn yank_replaces_selection_without_recording_pointer_edits() {");
  ("src/bottom_pane/chat_composer/vim_register_tests.rs", 371, "test", "#[test]", "fn normal_dot_clears_pointer_selection_before_each_replay() {");
  ("src/bottom_pane/chat_composer/vim_register_tests.rs", 384, "test", "#[test]", "fn plain_replace_yank_preserves_previous_backspace_recovery() {");
  ("src/bottom_pane/chat_composer/vim_register_tests.rs", 399, "test", "#[test]", "fn linewise_rich_put_fills_empty_composer_and_supports_undo_repeat() {");
  ("src/bottom_pane/chat_composer/vim_register_tests.rs", 426, "test", "#[test]", "fn counted_rich_delete_is_one_undo_and_repeat_transaction() {");
  ("src/bottom_pane/chat_composer/vim_register_tests.rs", 453, "tokio::test", "#[tokio::test(start_paused = true)]", "async fn count_prefix_does_not_bypass_rich_repeat_reconciliation() {");
  ("src/bottom_pane/chat_composer/vim_register_tests.rs", 478, "test", "#[test]", "fn empty_counted_change_enters_insert_and_records_replacement() {");
  ("src/bottom_pane/chat_composer/vim_register_tests.rs", 500, "test", "#[test]", "fn counted_change_preserves_rich_lines_and_trailing_blank_line() {");
  ("src/bottom_pane/chat_composer/vim_register_tests.rs", 526, "test", "#[test]", "fn paste_before_preserves_rich_register_payloads_through_undo_and_repeat() {");
  ("src/bottom_pane/chat_composer/vim_register_tests.rs", 575, "test", "#[test]", "fn uppercase_delete_and_substitute_preserve_rich_undo_and_repeat() {");
  ("src/bottom_pane/chat_composer/vim_register_tests.rs", 600, "test", "#[test]", "fn internal_snapshot_restores_exact_mention_identity() {");
  ("src/bottom_pane/chat_composer/vim_search.rs", 24, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/bottom_pane/chat_composer/vim_search.rs", 25, "path", "#[path = \"vim_search_tests.rs\"]", "mod tests;");
  ("src/bottom_pane/chat_composer/vim_search_tests.rs", 15, "test", "#[test]", "fn fresh_vim_draft_records_typing_after_submission() {");
  ("src/bottom_pane/chat_composer/vim_search_tests.rs", 40, "test", "#[test]", "fn backspace_cancels_empty_vim_search() {");
  ("src/bottom_pane/chat_composer/vim_search_tests.rs", 73, "test", "#[test]", "fn vim_search_query_edits_and_paste_preserve_the_draft() {");
  ("src/bottom_pane/chat_composer/vim_search_tests.rs", 115, "test", "#[test]", "fn empty_vim_normal_slash_opens_commands() {");
  ("src/bottom_pane/chat_composer/warning_notice.rs", 104, "cfg", "#[cfg(test)]", "mod tests;");
  ]

(* ---- attribute effect semantics for this chunk ---- *)

let count_head head =
  List.length
    (List.filter (fun (_, _, h, _, _) -> h = head) embodied_entries)

(* Test harness: #[test] versus #[tokio::test], the tokio
   runtime arguments (twelve start_paused timers, no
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

(* cfg gates: nine inner #![cfg(test)] file gates and 71
   outer cfg(test) module gates, plus the platform gates
   on individual tests and modules (unix, windows,
   all(test, windows), all(test, not(windows))). *)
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
   the app thread-title / transcript-export / turn-tips
   modules, the app_command external-agent and preview
   tables, the app_server_session submodule table and the
   bottom_pane chat_composer test modules in the main. *)
let path_redirects =
  List.filter_map
    (fun (_, _, head, attr, _) ->
      if head <> "path" then None
      else
        match A.classify attr with
        | A.Path_redirect target -> Some target
        | _ -> None)
    embodied_entries

(* The two derive attributes sit on test-local scenario
   enums (thread-title and user-verification). *)
let derive_trait_lists =
  List.filter_map
    (fun (_, _, head, attr, _) ->
      if head <> "derive" then None
      else
        match A.classify attr with
        | A.Derive_traits traits -> Some traits
        | _ -> None)
    embodied_entries

let attribute_thread_events_warning_notice_pin =
  List.length embodied_entries = 700
  && count_head "test" = 444
  && count_head "tokio::test" = 113
  && count_head "cfg" = 98 && count_head "path" = 43
  && count_head "derive" = 2
  && List.for_all
       (fun (_, _, _, attr, _) ->
         match A.classify attr with
         | A.Other_attribute _ -> false
         | _ -> true)
       embodied_entries
  && List.length harness_kinds = 557
  && List.length
       (List.filter (fun k -> k = "test") harness_kinds)
     = 444
  && List.length
       (List.filter (fun k -> k = "tokio::test") harness_kinds)
     = 113
  && tokio_runtime_args
     = List.init 12 (fun _ -> "start_paused = true")
  && List.length harness_fn_names = 557
  && List.hd harness_fn_names
     = "buffered_voice_handoff_retains_only_preexisting_typed_reasoning"
  && List.nth harness_fn_names 556
     = "empty_vim_normal_slash_opens_commands"
  && List.length cfg_gate_exprs = 98
  && count_cfg_expr "test" = 80
  && count_cfg_expr "unix" = 10
  && count_cfg_expr "all(test, windows)" = 4
  && count_cfg_expr "windows" = 3
  && count_cfg_expr "all(test, not(windows))" = 1
  && inner_cfg_count = 9
  && path_redirects = [ "thread_title_tests.rs";
       "transcript_export_tests.rs"; "tui_mode_picker_tests.rs";
       "turn_tips_tests.rs"; "user_verification_tests.rs";
       "user_verification_errors_tests.rs";
       "user_verification_requests_tests.rs";
       "app/sidebar_open_in_codex_tests.rs"; "app/warnings_tests.rs";
       "app_command_tests.rs"; "external_agent_config_tests.rs";
       "cloud_preview_tests.rs"; "fs_preview_tests.rs";
       "history_tests.rs"; "models_tests.rs";
       "network_policy_tests.rs"; "rollout_history_tests.rs";
       "thread_list_tests.rs"; "web_search_tests.rs";
       "app_server_session/cloud_project_tests.rs";
       "app_server_session/provider_selection_tests.rs";
       "app_server_session/collaboration_catalog_tests.rs";
       "app_server_session/reasoning_defaults_tests.rs";
       "app_server_session/workspace_roots_tests.rs";
       "app_server_session/prompt_history_tests.rs";
       "assistant_directives_tests.rs";
       "async_question_reply_tests.rs"; "backend_banners_tests.rs";
       "approval_overlay/clipping_tests.rs"; "state_tests.rs";
       "completion_target_tests.rs"; "edit_history_tests.rs";
       "footer_state_tests.rs"; "history_search_paste_tests.rs";
       "mouse_tests.rs"; "blockquote_paste_tests.rs";
       "popup_state_tests.rs"; "reconnect_tests.rs";
       "slash_argument_tests.rs"; "sparkle_tests.rs";
       "status_surface_tests.rs"; "vim_register_tests.rs";
       "vim_search_tests.rs" ]
  && derive_trait_lists
     = [ [ "Clone"; "Copy" ];
         [ "Clone"; "Copy"; "PartialEq"; "Eq" ] ]
  (* Production deviation fixed this round:
     feedback_note_view.rs submit trims the note with
     Rust str::trim (Unicode White_Space) and omits the
     reason when empty after trimming;
     note_submit_reason trimmed with OCaml String.trim
     (ASCII whitespace only), so an NBSP-only note was
     submitted as a reason and NBSP / ideographic-space
     padding survived. *)
  && Codex_feedback_archive.note_submit_reason "\194\160"
     = None
  && Codex_feedback_archive.note_submit_reason
       "\227\128\128note\227\128\128"
     = Some "note"
  && Codex_feedback_archive.note_submit_reason "  note  "
     = Some "note"
