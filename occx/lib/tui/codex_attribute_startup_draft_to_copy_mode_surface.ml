(* Attribute semantics surface: seventeenth embodied chunk
   of the attribute-occurrence census (completeness
   deepening round fifty-five).  Upstream codex-rs/tui at
   52baeae.  This chunk continues the test-harness /
   test-gate layer with the next 700 occurrences in path
   order after round fifty-four's
   startup_draft_tests.rs:700 #[tokio::test]
   (startup_draft_tests.rs:730 #[test] ..
   transcript_view/copy_mode_tests.rs:27 #[test]; test
   432, tokio::test 88, cfg 125, path 52, derive 1,
   serial 1, cfg_attr 1), exhausting the
   markdown_render_to_table_detect residual module
   (339 -> 0, kept empty so the census table keeps its
   shape) and taking the first 361 entries of the
   table_detect_to_ui_tree_tests module (1,119 -> 758).
   Each entry carries source, line, head, full attribute
   text (whitespace-collapsed) and target line, moved
   verbatim out of the codex_attribute_residual_*
   registry.  The effect classifier in
   codex_attribute_activation_to_app_event_surface gives
   every embodied attribute its semantic effect
   (Test_harness with tokio runtime arguments, Cfg_gate,
   Path_redirect, Derive_traits, Serial_test,
   Cfg_attr_gate).
   ococ overlap: registry only, no replacement. *)

module A = Codex_attribute_activation_to_app_event_surface

type entry = string * int * string * string * string

let embodied_entries : entry list =
  [
  ("src/startup_draft_tests.rs", 730, "test", "#[test]", "fn startup_draft_allows_local_editor_shortcuts_without_startup_actions() {");
  ("src/startup_draft_tests.rs", 807, "cfg", "#[cfg(target_os = \"windows\")]", "async fn startup_draft_preserves_windows_altgr_text_input() {");
  ("src/startup_draft_tests.rs", 808, "tokio::test", "#[tokio::test]", "async fn startup_draft_preserves_windows_altgr_text_input() {");
  ("src/startup_draft_tests.rs", 826, "tokio::test", "#[tokio::test]", "async fn startup_draft_applies_paste_burst_preferences_without_losing_buffered_input() {");
  ("src/startup_draft_tests.rs", 875, "tokio::test", "#[tokio::test]", "async fn startup_draft_applies_super_editor_keymap_without_inserting_pending_newline() {");
  ("src/startup_draft_tests.rs", 955, "tokio::test", "#[tokio::test]", "async fn startup_draft_waits_for_onboarding_before_accepting_input() {");
  ("src/startup_draft_tests.rs", 1037, "tokio::test", "#[tokio::test]", "async fn startup_draft_allows_cancellation_before_onboarding_appears() {");
  ("src/startup_draft_tests.rs", 1055, "tokio::test", "#[tokio::test]", "async fn startup_draft_waits_for_session_picker_before_accepting_input() {");
  ("src/startup_draft_tests.rs", 1095, "tokio::test", "#[tokio::test]", "async fn startup_draft_allows_cancellation_before_session_picker_appears() {");
  ("src/startup_draft_tests.rs", 1111, "tokio::test", "#[tokio::test]", "async fn startup_draft_flushes_large_event_backlogs_without_submitting_or_retaining_app_events() {");
  ("src/startup_draft_tests.rs", 1135, "tokio::test", "#[tokio::test]", "async fn startup_draft_preserves_large_pastes_without_attaching_images() {");
  ("src/startup_hooks_review.rs", 350, "cfg", "#[cfg(test)]", "mod layout_tests;");
  ("src/startup_hooks_review.rs", 351, "path", "#[path = \"startup_hooks_review_layout_tests.rs\"]", "mod layout_tests;");
  ("src/startup_hooks_review.rs", 354, "cfg", "#[cfg(test)]", "mod tests {");
  ("src/startup_hooks_review.rs", 442, "test", "#[test]", "fn bypass_hook_trust_suppresses_startup_review() {");
  ("src/startup_hooks_review.rs", 447, "test", "#[test]", "fn untrusted_hooks_need_review_without_bypass() {");
  ("src/startup_hooks_review.rs", 452, "test", "#[test]", "fn fragmented_terminal_response_cannot_grant_startup_hook_trust() {");
  ("src/startup_hooks_review.rs", 481, "test", "#[test]", "fn non_trust_startup_hook_shortcuts_remain_immediate() {");
  ("src/startup_hooks_review.rs", 502, "test", "#[test]", "fn renders_prompt() {");
  ("src/startup_hooks_review.rs", 520, "test", "#[test]", "fn renders_prompt_with_trust_error() {");
  ("src/startup_hooks_review.rs", 540, "test", "#[test]", "fn picker_progress_blocks_selection() {");
  ("src/startup_hooks_review_layout_tests.rs", 3, "cfg", "#![cfg(test)]", "use super::tests::entry;");
  ("src/startup_hooks_review_layout_tests.rs", 12, "test", "#[test]", "fn physical_ctrl_c_cannot_confirm_startup_hook_trust_through_layout_binding() {");
  ("src/startup_orchestration.rs", 66, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/startup_orchestration.rs", 67, "path", "#[path = \"startup_orchestration_tests.rs\"]", "mod tests;");
  ("src/startup_orchestration_tests.rs", 1, "cfg", "#![cfg(test)]", "use super::DaemonEligibility;");
  ("src/startup_orchestration_tests.rs", 14, "test", "#[test]", "fn websocket_credentials_and_payloads_are_not_recorded_even_at_trace() {");
  ("src/startup_orchestration_tests.rs", 63, "test", "#[test]", "fn embedded_override_classification_needs_no_wizard_auth() {");
  ("src/startup_preflight.rs", 68, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/startup_preflight.rs", 69, "path", "#[path = \"startup_preflight_tests.rs\"]", "mod tests;");
  ("src/startup_preflight_tests.rs", 6, "test", "#[test]", "fn startup_delays_composer_for_homes_without_authentication_state() -> std::io::Result<()> {");
  ("src/startup_preflight_tests.rs", 151, "test", "#[test]", "fn startup_keeps_composer_when_home_state_cannot_be_confirmed() -> std::io::Result<()> {");
  ("src/startup_preflight_tests.rs", 166, "cfg", "#[cfg(unix)]", "{");
  ("src/startup_preflight_tests.rs", 192, "test", "#[test]", "fn startup_keeps_composer_for_workload_identity_markers() -> std::io::Result<()> {");
  ("src/startup_preflight_tests.rs", 213, "cfg", "#[cfg(unix)]", "{");
  ("src/startup_preflight_tests.rs", 230, "test", "#[test]", "fn startup_keeps_composer_when_system_configuration_is_possible() -> std::io::Result<()> {");
  ("src/startup_preflight_tests.rs", 246, "cfg", "#[cfg(unix)]", "{");
  ("src/startup_preflight_tests.rs", 268, "test", "#[test]", "fn startup_keeps_composer_when_managed_configuration_is_possible() -> std::io::Result<()> {");
  ("src/startup_presentation.rs", 98, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/startup_presentation.rs", 99, "path", "#[path = \"startup_presentation_tests.rs\"]", "mod tests;");
  ("src/startup_presentation_tests.rs", 8, "tokio::test", "#[tokio::test]", "async fn selected_profile_controls_submit_before_the_first_frame() -> anyhow::Result<()> {");
  ("src/startup_presentation_tests.rs", 54, "tokio::test", "#[tokio::test]", "async fn first_frame_respects_screen_and_status_line_overrides() -> anyhow::Result<()> {");
  ("src/startup_presentation_tests.rs", 108, "tokio::test", "#[tokio::test]", "async fn bootstrap_precedes_motion_but_first_frame_respects_it() -> anyhow::Result<()> {");
  ("src/startup_recovery.rs", 199, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/startup_recovery.rs", 200, "path", "#[path = \"startup_recovery_tests.rs\"]", "mod tests;");
  ("src/startup_recovery_tests.rs", 27, "tokio::test", "#[tokio::test]", "async fn draft_cleanup_preserves_the_hint_until_chat_or_stderr_takes_it() {");
  ("src/startup_recovery_tests.rs", 39, "tokio::test", "#[tokio::test]", "async fn recovery_keeps_edits_and_pastes_after_chatwidget_handoff() {");
  ("src/startup_recovery_tests.rs", 65, "tokio::test", "#[tokio::test(start_paused = true)]", "async fn recovery_after_handoff_preserves_pending_vim_replace_key() {");
  ("src/startup_recovery_tests.rs", 94, "tokio::test", "#[tokio::test]", "async fn recovery_refresh_stops_after_submission_or_startup_completion() {");
  ("src/startup_recovery_tests.rs", 150, "tokio::test", "#[tokio::test]", "async fn recovery_keeps_buffered_input_on_exit_or_queued_submission() {");
  ("src/startup_recovery_tests.rs", 183, "tokio::test", "#[tokio::test]", "async fn recovery_uses_pending_pastes_from_the_actual_queued_result() {");
  ("src/status/card.rs", 162, "cfg", "#[cfg(test)]", "pub(crate) fn new_status_output(");
  ("src/status/card.rs", 198, "cfg", "#[cfg(test)]", "pub(crate) fn new_status_output_with_rate_limits(");
  ("src/status/helpers.rs", 184, "cfg", "#[cfg(test)]", "mod tests {");
  ("src/status/helpers.rs", 201, "test", "#[test]", "fn plan_type_display_name_remaps_display_labels() {");
  ("src/status/helpers.rs", 241, "test", "#[test]", "fn format_directory_display_truncates_halfwidth_sound_marks() {");
  ("src/status/helpers.rs", 250, "tokio::test", "#[tokio::test]", "async fn compose_agents_summary_includes_global_agents_path() {");
  ("src/status/helpers.rs", 266, "tokio::test", "#[tokio::test]", "async fn compose_agents_summary_collapses_home_and_preserves_project_relative_paths() {");
  ("src/status/helpers.rs", 292, "tokio::test", "#[tokio::test]", "async fn compose_agents_summary_names_global_agents_override() {");
  ("src/status/helpers.rs", 305, "tokio::test", "#[tokio::test]", "async fn compose_agents_summary_shows_relative_native_and_full_foreign_paths() {");
  ("src/status/helpers.rs", 327, "tokio::test", "#[tokio::test]", "async fn compose_agents_summary_orders_global_before_project_agents() {");
  ("src/status/mod.rs", 19, "cfg", "#[cfg(test)]", "pub(crate) use card::new_status_output;");
  ("src/status/mod.rs", 21, "cfg", "#[cfg(test)]", "pub(crate) use card::new_status_output_with_rate_limits;");
  ("src/status/mod.rs", 32, "cfg", "#[cfg(test)]", "pub(crate) use rate_limits::rate_limit_snapshot_display;");
  ("src/status/mod.rs", 39, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/status/rate_limits.rs", 156, "cfg", "#[cfg(test)]", "pub(crate) fn rate_limit_snapshot_display(");
  ("src/status/rate_limits.rs", 532, "cfg", "#[cfg(test)]", "mod tests {");
  ("src/status/rate_limits.rs", 552, "test", "#[test]", "fn non_codex_single_limit_renders_combined_row() {");
  ("src/status/rate_limits.rs", 602, "test", "#[test]", "fn non_codex_multi_limit_keeps_group_row() {");
  ("src/status/remote_connection.rs", 175, "cfg", "#[cfg(test)]", "mod tests {");
  ("src/status/remote_connection.rs", 181, "test", "#[test]", "fn remote_connection_status_value_formats_display_value() -> color_eyre::Result<()> {");
  ("src/status/remote_connection.rs", 237, "test", "#[test]", "fn server_version_notice_uses_client_release_policy() {");
  ("src/status/remote_connection.rs", 265, "test", "#[test]", "fn update_command_is_only_suggested_for_implicit_local_daemon() -> color_eyre::Result<()> {");
  ("src/status/remote_connection.rs", 310, "test", "#[test]", "fn notice_key_identifies_socket_and_server_home_across_connection_modes() -> anyhow::Result<()>");
  ("src/status/tests.rs", 61, "test", "#[test]", "fn stale_monthly_limit_marks_fresh_rolling_snapshot_stale() {");
  ("src/status/tests.rs", 249, "tokio::test", "#[tokio::test]", "async fn status_snapshot_includes_reasoning_details() {");
  ("src/status/tests.rs", 332, "tokio::test", "#[tokio::test]", "async fn status_snapshot_shows_chatgpt_plan_without_email() {");
  ("src/status/tests.rs", 435, "tokio::test", "#[tokio::test]", "async fn status_permissions_non_default_workspace_write_uses_workspace_label() {");
  ("src/status/tests.rs", 460, "tokio::test", "#[tokio::test]", "async fn status_permissions_named_read_only_profile_shows_builtin_label() {");
  ("src/status/tests.rs", 483, "tokio::test", "#[tokio::test]", "async fn status_permissions_read_only_profile_shows_additional_writable_roots() {");
  ("src/status/tests.rs", 513, "tokio::test", "#[tokio::test]", "async fn status_permissions_named_workspace_profile_shows_builtin_label() {");
  ("src/status/tests.rs", 536, "tokio::test", "#[tokio::test]", "async fn status_permissions_workspace_auto_review_shows_reviewer_label() {");
  ("src/status/tests.rs", 560, "tokio::test", "#[tokio::test]", "async fn status_permissions_named_profile_shows_additional_writable_roots() {");
  ("src/status/tests.rs", 589, "tokio::test", "#[tokio::test]", "async fn status_permissions_workspace_roots_show_additional_directories() {");
  ("src/status/tests.rs", 621, "tokio::test", "#[tokio::test]", "async fn status_permissions_workspace_roots_include_profile_defined_directories() {");
  ("src/status/tests.rs", 657, "tokio::test", "#[tokio::test]", "async fn status_permissions_broadened_workspace_profile_shows_builtin_label() {");
  ("src/status/tests.rs", 685, "tokio::test", "#[tokio::test]", "async fn status_permissions_user_defined_profile_shows_name() {");
  ("src/status/tests.rs", 703, "tokio::test", "#[tokio::test]", "async fn status_snapshot_shows_active_user_defined_profile() {");
  ("src/status/tests.rs", 750, "tokio::test", "#[tokio::test]", "async fn status_uses_server_provider_id_and_auth_requirement() {");
  ("src/status/tests.rs", 839, "tokio::test", "#[tokio::test]", "async fn status_snapshot_shows_auto_review_permissions() {");
  ("src/status/tests.rs", 887, "tokio::test", "#[tokio::test]", "async fn status_permissions_full_disk_managed_with_network_is_danger_full_access() {");
  ("src/status/tests.rs", 910, "tokio::test", "#[tokio::test]", "async fn status_permissions_full_disk_managed_without_network_is_external_sandbox() {");
  ("src/status/tests.rs", 933, "tokio::test", "#[tokio::test]", "async fn status_snapshot_includes_forked_from() {");
  ("src/status/tests.rs", 988, "tokio::test", "#[tokio::test]", "async fn status_snapshot_includes_monthly_limit() {");
  ("src/status/tests.rs", 1055, "tokio::test", "#[tokio::test]", "async fn status_snapshot_provider_monthly_spend() {");
  ("src/status/tests.rs", 1126, "tokio::test", "#[tokio::test]", "async fn status_snapshot_includes_enterprise_monthly_credit_limit() {");
  ("src/status/tests.rs", 1215, "tokio::test", "#[tokio::test]", "async fn status_snapshot_uses_generic_limit_labels_for_unsupported_windows() {");
  ("src/status/tests.rs", 1286, "tokio::test", "#[tokio::test]", "async fn status_renders_unlimited_rounded_or_available_credits() {");
  ("src/status/tests.rs", 1351, "tokio::test", "#[tokio::test]", "async fn status_card_token_usage_excludes_cached_tokens() {");
  ("src/status/tests.rs", 1398, "tokio::test", "#[tokio::test]", "async fn status_wraps_long_paths_and_session_ids_without_losing_text() {");
  ("src/status/tests.rs", 1454, "tokio::test", "#[tokio::test]", "async fn status_snapshot_wraps_in_narrow_terminal() {");
  ("src/status/tests.rs", 1524, "tokio::test", "#[tokio::test]", "async fn status_snapshot_wraps_halfwidth_kana_in_narrow_terminal() {");
  ("src/status/tests.rs", 1564, "tokio::test", "#[tokio::test]", "async fn status_snapshot_shows_missing_limits_message() {");
  ("src/status/tests.rs", 1613, "tokio::test", "#[tokio::test]", "async fn status_snapshot_uses_default_reasoning_when_config_empty() {");
  ("src/status/tests.rs", 1709, "tokio::test", "#[tokio::test]", "async fn status_snapshot_shows_refreshing_limits_notice() {");
  ("src/status/tests.rs", 1778, "tokio::test", "#[tokio::test]", "async fn status_snapshot_includes_credits_and_limits() {");
  ("src/status/tests.rs", 1856, "tokio::test", "#[tokio::test]", "async fn status_snapshot_shows_unavailable_limits_message() {");
  ("src/status/tests.rs", 1918, "tokio::test", "#[tokio::test]", "async fn status_snapshot_treats_refreshing_empty_limits_as_unavailable() {");
  ("src/status/tests.rs", 1980, "tokio::test", "#[tokio::test]", "async fn status_snapshot_shows_stale_limits_message() {");
  ("src/status/tests.rs", 2051, "tokio::test", "#[tokio::test]", "async fn status_snapshot_cached_limits_hide_credits_without_flag() {");
  ("src/status/tests.rs", 2126, "tokio::test", "#[tokio::test]", "async fn status_context_window_uses_last_usage() {");
  ("src/status/tests.rs", 2192, "tokio::test", "#[tokio::test]", "async fn status_permissions_include_executor_profile_root() {");
  ("src/status/tests.rs", 2225, "test", "#[test]", "fn reset_timestamps_follow_clock_preference() {");
  ("src/status/thread_usage.rs", 316, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/status/thread_usage.rs", 317, "path", "#[path = \"thread_usage_tests.rs\"]", "mod tests;");
  ("src/status/thread_usage_tests.rs", 8, "test", "#[test]", "fn thread_usage_breakdown_groups_aggregate_model_credit_percentages() {");
  ("src/status/thread_usage_tests.rs", 52, "test", "#[test]", "fn thread_usage_credit_formatting_rounds_to_one_decimal_place() {");
  ("src/status/thread_usage_tests.rs", 64, "test", "#[test]", "fn thread_usage_model_names_match_desktop_display_names() {");
  ("src/status_indicator_widget/effects_tests.rs", 23, "test", "#[test]", "fn hook_status_reflows_at_the_prepared_frame() {");
  ("src/status_indicator_widget/effects_tests.rs", 78, "test", "#[test]", "fn shimmer_and_progress_are_independent_and_obey_master_switch() {");
  ("src/status_indicator_widget/timer.rs", 76, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/status_indicator_widget/timer.rs", 77, "path", "#[path = \"timer_tests.rs\"]", "mod tests;");
  ("src/status_indicator_widget/timer_tests.rs", 4, "test", "#[test]", "fn next_tick_tracks_the_displayed_clock_through_pauses_and_phase_overrides() {");
  ("src/status_indicator_widget/timer_tests.rs", 19, "test", "#[test]", "fn pauses_and_resumes_without_counting_wait_time() {");
  ("src/status_indicator_widget.rs", 241, "cfg", "#[cfg(test)]", "pub(crate) fn details(&self) -> Option<&str> {");
  ("src/status_indicator_widget.rs", 433, "cfg", "#[cfg(test)]", "mod tests {");
  ("src/status_indicator_widget.rs", 444, "test", "#[test]", "fn changed_summary_restarts_shimmer_but_repeated_summary_keeps_phase() {");
  ("src/status_indicator_widget.rs", 461, "test", "#[test]", "fn status_redraws_follow_animation_settings() {");
  ("src/status_indicator_widget.rs", 499, "test", "#[test]", "fn fmt_elapsed_compact_formats_seconds_minutes_hours() {");
  ("src/status_indicator_widget.rs", 513, "test", "#[test]", "fn renders_with_working_header() {");
  ("src/status_indicator_widget.rs", 533, "test", "#[test]", "fn renders_truncated() {");
  ("src/status_indicator_widget.rs", 553, "test", "#[test]", "fn compact_hint_keeps_the_entire_heading_when_it_just_fits() {");
  ("src/status_indicator_widget.rs", 572, "test", "#[test]", "fn renders_wrapped_details_panama_two_lines() {");
  ("src/status_indicator_widget.rs", 602, "test", "#[test]", "fn renders_without_spinner_when_animations_disabled() {");
  ("src/status_indicator_widget.rs", 627, "test", "#[test]", "fn renders_remapped_interrupt_hint() {");
  ("src/status_indicator_widget.rs", 648, "test", "#[test]", "fn hook_status_reflows_without_displacing_controls_or_details() {");
  ("src/status_indicator_widget.rs", 695, "test", "#[test]", "fn details_overflow_adds_ellipsis() {");
  ("src/status_indicator_widget.rs", 736, "test", "#[test]", "fn details_args_can_disable_capitalization_and_limit_lines() {");
  ("src/status_indicator_widget.rs", 769, "cfg", "#[cfg(test)]", "mod effects_tests;");
  ("src/status_indicator_widget.rs", 770, "path", "#[path = \"status_indicator_widget/effects_tests.rs\"]", "mod effects_tests;");
  ("src/statusline_metrics.rs", 93, "cfg", "#[cfg(test)]", "pub(crate) mod tests;");
  ("src/statusline_metrics.rs", 94, "path", "#[path = \"statusline_metrics_tests.rs\"]", "pub(crate) mod tests;");
  ("src/statusline_metrics_tests.rs", 1, "cfg", "#![cfg(test)]", "//! Collect the full label set so identifying attributes fail the same assertions as wrong counts.");
  ("src/statusline_metrics_tests.rs", 61, "test", "#[test]", "fn custom_resources_and_otlp_headers_suppress_builtin_reporting() {");
  ("src/statusline_metrics_tests.rs", 88, "test", "#[test]", "fn metrics_use_launch_settings_and_skip_custom_builtin_resources() {");
  ("src/statusline_provider/discovery.rs", 113, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/statusline_provider/discovery.rs", 114, "path", "#[path = \"discovery_tests.rs\"]", "mod tests;");
  ("src/statusline_provider/discovery_tests.rs", 1, "cfg", "#![cfg(test)]", "//! Drive global and selected inventory using independently controlled app-server replies.");
  ("src/statusline_provider/discovery_tests.rs", 25, "derive", "#[derive(Debug)]", "enum Call<'a> {");
  ("src/statusline_provider/discovery_tests.rs", 120, "tokio::test", "#[tokio::test(start_paused = true)]", "async fn a_fast_inventory_publishes_each_server_without_named_probes() {");
  ("src/statusline_provider/discovery_tests.rs", 145, "tokio::test", "#[tokio::test(start_paused = true)]", "async fn late_inventory_frees_probe_slots_and_keeps_discovering_servers() {");
  ("src/statusline_provider/discovery_tests.rs", 186, "tokio::test", "#[tokio::test(start_paused = true)]", "async fn a_late_page_preserves_completed_probes_and_unanswered_names_time_out() {");
  ("src/statusline_provider/discovery_tests.rs", 222, "tokio::test", "#[tokio::test(start_paused = true)]", "async fn a_cold_picker_and_configured_provider_have_independent_deadlines() {");
  ("src/statusline_provider/discovery_tests.rs", 259, "tokio::test", "#[tokio::test(start_paused = true)]", "async fn closing_cancels_requests_and_reopening_reads_the_current_inventory() {");
  ("src/statusline_provider/discovery_tests.rs", 280, "tokio::test", "#[tokio::test(start_paused = true)]", "async fn completed_inventory_probes_a_missing_cached_name_immediately() {");
  ("src/statusline_provider/discovery_tests.rs", 294, "tokio::test", "#[tokio::test(start_paused = true)]", "async fn repeated_inventory_cursor_reports_failure_after_the_first_catalog() {");
  ("src/statusline_provider/inventory.rs", 175, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/statusline_provider/inventory.rs", 176, "path", "#[path = \"inventory_tests.rs\"]", "mod tests;");
  ("src/statusline_provider/inventory_tests.rs", 1, "cfg", "#![cfg(test)]", "//! Verify global inventory against the connected app server and its configuration.");
  ("src/statusline_provider/inventory_tests.rs", 19, "tokio::test", "#[tokio::test]", "async fn global_inventory_ignores_the_startup_projects_overrides() -> Result<()> {");
  ("src/statusline_provider/inventory_tests.rs", 116, "tokio::test", "#[tokio::test]", "async fn global_pages_preserve_catalogs_and_skip_hosted_or_unidentified_transports() -> Result<()> {");
  ("src/statusline_provider/inventory_tests.rs", 171, "tokio::test", "#[tokio::test]", "async fn targeted_inventory_rejects_another_server() {");
  ("src/statusline_provider/test_support.rs", 1, "cfg", "#![cfg(test)]", "//! Drive statusline RPCs through the same request handle a remote TUI uses.");
  ("src/statusline_provider.rs", 6, "cfg", "#[cfg(test)]", "pub(crate) mod test_support;");
  ("src/statusline_provider.rs", 249, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/statusline_provider.rs", 250, "path", "#[path = \"statusline_provider_tests.rs\"]", "mod tests;");
  ("src/statusline_provider_tests.rs", 1, "cfg", "#![cfg(test)]", "//! Tool metadata identifies global picker choices. Selected resources use the displayed thread.");
  ("src/statusline_provider_tests.rs", 26, "test", "#[test]", "fn a_tool_contributes_exactly_one_valid_statusline_entry() {");
  ("src/statusline_provider_tests.rs", 84, "tokio::test", "#[tokio::test]", "async fn picker_choice_reads_the_displayed_threads_uri_with_the_snapshot() -> Result<()> {");
  ("src/statusline_provider_tests.rs", 144, "tokio::test", "#[tokio::test]", "async fn visible_project_registration_blocks_the_selected_provider() -> Result<()> {");
  ("src/statusline_provider_tests.rs", 195, "tokio::test", "#[tokio::test]", "async fn selecting_a_plugin_requires_the_globally_advertised_tool_and_the_connected_owner()");
  ("src/streaming/chunking.rs", 296, "cfg", "#[cfg(test)]", "mod tests {");
  ("src/streaming/chunking.rs", 308, "test", "#[test]", "fn smooth_mode_is_default() {");
  ("src/streaming/chunking.rs", 319, "test", "#[test]", "fn enters_catch_up_on_depth_threshold() {");
  ("src/streaming/chunking.rs", 330, "test", "#[test]", "fn enters_catch_up_on_age_threshold() {");
  ("src/streaming/chunking.rs", 341, "test", "#[test]", "fn severe_backlog_uses_faster_paced_batches() {");
  ("src/streaming/chunking.rs", 355, "test", "#[test]", "fn catch_up_batch_drains_current_backlog() {");
  ("src/streaming/chunking.rs", 364, "test", "#[test]", "fn exits_catch_up_after_hysteresis_hold() {");
  ("src/streaming/chunking.rs", 386, "test", "#[test]", "fn drops_back_to_smooth_when_idle() {");
  ("src/streaming/chunking.rs", 404, "test", "#[test]", "fn holds_reentry_after_catch_up_exit() {");
  ("src/streaming/chunking.rs", 436, "test", "#[test]", "fn severe_backlog_can_reenter_during_hold() {");
  ("src/streaming/code_fence.rs", 138, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/streaming/code_fence.rs", 139, "path", "#[path = \"code_fence_tests.rs\"]", "mod tests;");
  ("src/streaming/code_fence_render_tests.rs", 12, "test", "#[test]", "fn growing_code_fences_preserve_styles_unicode_links_and_blank_lines() {");
  ("src/streaming/code_fence_render_tests.rs", 48, "test", "#[test]", "fn long_open_fence_retains_its_rendered_prefix() {");
  ("src/streaming/code_fence_render_tests.rs", 76, "test", "#[test]", "fn ambiguous_and_normalized_fences_use_canonical_semantics() {");
  ("src/streaming/code_fence_render_tests.rs", 108, "test", "#[test]", "fn crossing_a_highlight_limit_removes_previously_highlighted_colors() {");
  ("src/streaming/code_fence_render_tests.rs", 123, "test", "#[test]", "fn recomputing_after_resize_or_mode_change_drops_fence_state() {");
  ("src/streaming/code_fence_tests.rs", 6, "test", "#[test]", "fn detects_only_source_preserving_open_fences() {");
  ("src/streaming/code_fence_tests.rs", 36, "test", "#[test]", "fn every_possible_closer_returns_to_the_canonical_parser() {");
  ("src/streaming/code_fence_tests.rs", 58, "test", "#[test]", "fn lazy_initialization_rejects_a_changed_theme() {");
  ("src/streaming/controller.rs", 65, "cfg", "#[cfg(test)]", "use super::render::render_source;");
  ("src/streaming/controller.rs", 70, "cfg", "#[cfg(test)]", "use super::table_holdback::table_holdback_state;");
  ("src/streaming/controller.rs", 616, "cfg", "#[cfg(test)]", "pub(crate) fn new(width: Option<usize>, cwd: &Path, render_mode: HistoryRenderMode) -> Self {");
  ("src/streaming/controller.rs", 951, "cfg", "#[cfg(test)]", "mod math_tests;");
  ("src/streaming/controller.rs", 952, "path", "#[path = \"math_tests.rs\"]", "mod math_tests;");
  ("src/streaming/controller.rs", 955, "cfg", "#[cfg(test)]", "mod preview_tests;");
  ("src/streaming/controller.rs", 956, "path", "#[path = \"controller_preview_tests.rs\"]", "mod preview_tests;");
  ("src/streaming/controller.rs", 959, "cfg", "#[cfg(test)]", "mod tests {");
  ("src/streaming/controller.rs", 1018, "test", "#[test]", "fn queued_heading_is_emitted_once_after_incremental_append() {");
  ("src/streaming/controller.rs", 1061, "test", "#[test]", "fn controller_set_width_rebuilds_queued_lines() {");
  ("src/streaming/controller.rs", 1083, "test", "#[test]", "fn controller_set_width_no_duplicate_after_emit() {");
  ("src/streaming/controller.rs", 1102, "test", "#[test]", "fn controller_tick_batch_zero_is_noop() {");
  ("src/streaming/controller.rs", 1118, "test", "#[test]", "fn controller_has_live_tail_reflects_tail_presence() {");
  ("src/streaming/controller.rs", 1131, "test", "#[test]", "fn plan_controller_has_live_tail_reflects_tail_presence() {");
  ("src/streaming/controller.rs", 1144, "test", "#[test]", "fn controller_live_tail_keeps_uncommitted_table_cell_newline_gated() {");
  ("src/streaming/controller.rs", 1158, "test", "#[test]", "fn controller_live_tail_rerenders_table_tail_after_resize() {");
  ("src/streaming/controller.rs", 1186, "test", "#[test]", "fn controller_set_width_partial_drain_no_lost_lines() {");
  ("src/streaming/controller.rs", 1212, "test", "#[test]", "fn controller_set_width_partial_drain_keeps_pending_queue() {");
  ("src/streaming/controller.rs", 1247, "test", "#[test]", "fn controller_set_width_preserves_in_flight_tail() {");
  ("src/streaming/controller.rs", 1263, "test", "#[test]", "fn controller_set_width_preserves_table_tail_when_queue_is_empty() {");
  ("src/streaming/controller.rs", 1294, "test", "#[test]", "fn plan_controller_set_width_preserves_in_flight_tail() {");
  ("src/streaming/controller.rs", 1316, "test", "#[test]", "fn plan_controller_holds_table_header_as_live_tail() {");
  ("src/streaming/controller.rs", 1330, "test", "#[test]", "fn controller_loose_vs_tight_with_commit_ticks_matches_full() {");
  ("src/streaming/controller.rs", 1449, "test", "#[test]", "fn controller_streamed_table_matches_full_render_widths() {");
  ("src/streaming/controller.rs", 1468, "test", "#[test]", "fn controller_holds_blockquoted_table_tail_until_stable() {");
  ("src/streaming/controller.rs", 1487, "test", "#[test]", "fn controller_keeps_pre_table_lines_queued_when_table_is_confirmed() {");
  ("src/streaming/controller.rs", 1574, "test", "#[test]", "fn controller_set_width_during_confirmed_table_stream_matches_finalize_render() {");
  ("src/streaming/controller.rs", 1610, "test", "#[test]", "fn controller_does_not_hold_back_pipe_prose_without_table_delimiter() {");
  ("src/streaming/controller.rs", 1626, "test", "#[test]", "fn controller_does_not_stall_repeated_pipe_prose_paragraphs() {");
  ("src/streaming/controller.rs", 1648, "test", "#[test]", "fn controller_handles_table_immediately_after_heading() {");
  ("src/streaming/controller.rs", 1669, "test", "#[test]", "fn controller_renders_separators_for_multi_table_response_shape() {");
  ("src/streaming/controller.rs", 1691, "test", "#[test]", "fn controller_renders_separators_for_no_outer_pipes_table_shape() {");
  ("src/streaming/controller.rs", 1721, "test", "#[test]", "fn controller_stabilizes_first_no_outer_pipes_table_in_response() {");
  ("src/streaming/controller.rs", 1752, "test", "#[test]", "fn controller_stabilizes_two_column_no_outer_table_in_response() {");
  ("src/streaming/controller.rs", 1779, "test", "#[test]", "fn controller_converts_no_outer_table_between_preboxed_sections() {");
  ("src/streaming/controller.rs", 1807, "test", "#[test]", "fn controller_keeps_markdown_fenced_tables_mutable_until_finalize() {");
  ("src/streaming/controller.rs", 1834, "test", "#[test]", "fn controller_keeps_markdown_fenced_no_outer_tables_mutable_until_finalize() {");
  ("src/streaming/controller.rs", 1865, "test", "#[test]", "fn controller_live_view_matches_render_during_interleaved_table_streaming() {");
  ("src/streaming/controller.rs", 1915, "test", "#[test]", "fn finalized_stream_table_preserves_semantic_url_fragments() {");
  ("src/streaming/controller.rs", 1939, "test", "#[test]", "fn controller_keeps_non_markdown_fenced_tables_as_code() {");
  ("src/streaming/controller.rs", 1968, "test", "#[test]", "fn plan_controller_streamed_table_matches_final_render() {");
  ("src/streaming/controller.rs", 1996, "test", "#[test]", "fn finalized_plan_stream_preserves_semantic_url_fragments() {");
  ("src/streaming/controller.rs", 2035, "test", "#[test]", "fn plan_controller_streamed_markdown_fenced_table_matches_final_render() {");
  ("src/streaming/controller.rs", 2065, "test", "#[test]", "fn table_holdback_state_detects_header_plus_delimiter() {");
  ("src/streaming/controller.rs", 2074, "test", "#[test]", "fn table_holdback_state_detects_single_column_header_plus_delimiter() {");
  ("src/streaming/controller.rs", 2083, "test", "#[test]", "fn table_holdback_state_ignores_table_like_lines_inside_unclosed_long_fence() {");
  ("src/streaming/controller.rs", 2092, "test", "#[test]", "fn table_holdback_state_treats_indented_fence_text_as_plain_content() {");
  ("src/streaming/controller.rs", 2105, "test", "#[test]", "fn table_holdback_state_ignores_table_like_lines_inside_blockquoted_other_fence() {");
  ("src/streaming/controller.rs", 2114, "test", "#[test]", "fn incremental_holdback_matches_stateless_scan_per_chunk() {");
  ("src/streaming/controller.rs", 2140, "test", "#[test]", "fn incremental_holdback_detects_header_delimiter_across_chunk_boundary() {");
  ("src/streaming/controller.rs", 2158, "test", "#[test]", "fn controller_set_width_after_first_line_emit_does_not_requeue_first_line() {");
  ("src/streaming/controller.rs", 2188, "test", "#[test]", "fn controller_set_width_partial_wrapped_emit_preserves_remaining_content() {");
  ("src/streaming/controller.rs", 2217, "test", "#[test]", "fn controller_set_width_partial_wrapped_emit_keeps_wrapped_remainder() {");
  ("src/streaming/controller.rs", 2244, "cfg", "#[cfg(test)]", "mod rendering_preferences_tests;");
  ("src/streaming/controller.rs", 2245, "path", "#[path = \"rendering_preferences_tests.rs\"]", "mod rendering_preferences_tests;");
  ("src/streaming/controller_preview_tests.rs", 5, "test", "#[test]", "fn followup_preview_hides_prompts_until_complete() {");
  ("src/streaming/controller_preview_tests.rs", 54, "test", "#[test]", "fn followup_preview_resumes_after_the_directive_leaves_the_window() {");
  ("src/streaming/controller_preview_tests.rs", 73, "test", "#[test]", "fn followup_preview_only_opens_quotes_at_value_boundaries() {");
  ("src/streaming/controller_preview_tests.rs", 99, "test", "#[test]", "fn followup_preview_handles_surrounding_unfinished_markdown() {");
  ("src/streaming/controller_preview_tests.rs", 134, "test", "#[test]", "fn unmatched_code_openers_do_not_expose_followup_prompts() {");
  ("src/streaming/controller_preview_tests.rs", 179, "test", "#[test]", "fn unfinished_link_destinations_do_not_expand_the_preview() {");
  ("src/streaming/controller_preview_tests.rs", 220, "test", "#[test]", "fn unfinished_links_flush_on_newline_or_completion() {");
  ("src/streaming/controller_preview_tests.rs", 266, "test", "#[test]", "fn link_preview_respects_code_escapes_and_raw_mode() {");
  ("src/streaming/controller_preview_tests.rs", 322, "test", "#[test]", "fn link_holdback_stays_rich_only_when_a_pipe_freezes_the_preview() {");
  ("src/streaming/controller_preview_tests.rs", 346, "test", "#[test]", "fn source_only_changes_refresh_the_preview_and_active_tail() {");
  ("src/streaming/controller_preview_tests.rs", 378, "test", "#[test]", "fn unterminated_prose_reflows_and_finishes_without_duplication() {");
  ("src/streaming/controller_preview_tests.rs", 440, "test", "#[test]", "fn partial_markdown_structures_remain_newline_gated() {");
  ("src/streaming/controller_preview_tests.rs", 464, "test", "#[test]", "fn long_unicode_preview_keeps_recent_text_and_finalizes_full_source() {");
  ("src/streaming/controller_preview_tests.rs", 483, "test", "#[test]", "fn prose_preview_resumes_after_fenced_code() {");
  ("src/streaming/controller_preview_tests.rs", 511, "test", "#[test]", "fn adjacent_fences_resume_preview_when_the_blockquote_ends() {");
  ("src/streaming/controller_preview_tests.rs", 529, "test", "#[test]", "fn prose_after_a_table_is_previewed_until_another_table_starts() {");
  ("src/streaming/inline_math_tests.rs", 6, "test", "#[test]", "fn unicode_math_inline_stream_preserves_display_exclusion_boundaries() {");
  ("src/streaming/math_tests.rs", 7, "test", "#[test]", "fn unicode_math_aligned_stream_matches_complete_render() {");
  ("src/streaming/math_tests.rs", 41, "test", "#[test]", "fn unicode_math_stream_holds_display_until_closed_and_preserves_source() {");
  ("src/streaming/math_tests.rs", 97, "test", "#[test]", "fn unicode_math_raw_preview_preserves_line_on_newline() {");
  ("src/streaming/math_tests.rs", 122, "test", "#[test]", "fn unicode_math_unfinished_display_is_visible_and_reflows() {");
  ("src/streaming/math_tests.rs", 172, "test", "#[test]", "fn unicode_math_rejected_display_keeps_its_closer_and_following_text() {");
  ("src/streaming/mermaid_tests.rs", 7, "test", "#[test]", "fn mermaid_stream_closes_resizes_and_preserves_raw_source() {");
  ("src/streaming/mermaid_tests.rs", 81, "test", "#[test]", "fn mermaid_holdback_tracks_nested_blocks_after_normalized_markdown() {");
  ("src/streaming/mermaid_tests.rs", 141, "test", "#[test]", "fn mermaid_controller_keeps_diagram_mutable_and_returns_original_source() {");
  ("src/streaming/mod.rs", 27, "cfg", "#[cfg(test)]", "mod mermaid_tests;");
  ("src/streaming/mod.rs", 28, "path", "#[path = \"mermaid_tests.rs\"]", "mod mermaid_tests;");
  ("src/streaming/mod.rs", 109, "cfg", "#[cfg(test)]", "mod tests {");
  ("src/streaming/mod.rs", 122, "test", "#[test]", "fn drain_n_clamps_to_available_lines() {");
  ("src/streaming/render.rs", 323, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/streaming/render.rs", 324, "path", "#[path = \"render_tests.rs\"]", "mod tests;");
  ("src/streaming/render.rs", 327, "cfg", "#[cfg(test)]", "mod inline_math_tests;");
  ("src/streaming/render.rs", 328, "path", "#[path = \"inline_math_tests.rs\"]", "mod inline_math_tests;");
  ("src/streaming/render_tests.rs", 14, "path", "#[path = \"code_fence_render_tests.rs\"]", "mod code_fence_tests;");
  ("src/streaming/render_tests.rs", 88, "test", "#[test]", "fn incremental_render_keeps_final_block_mutable_and_matches_full_render() {");
  ("src/streaming/render_tests.rs", 118, "test", "#[test]", "fn incremental_file_citations_preserve_metadata_unicode_and_markdown() {");
  ("src/streaming/render_tests.rs", 161, "test", "#[test]", "fn growing_single_top_level_blocks_render_and_scan_in_one_pass() {");
  ("src/streaming/render_tests.rs", 197, "test", "#[test]", "fn incremental_raw_render_preserves_blank_lines() {");
  ("src/streaming/render_tests.rs", 221, "test", "#[test]", "fn compact_list_spacing_keeps_incremental_and_full_renders_aligned() {");
  ("src/streaming/render_tests.rs", 274, "test", "#[test]", "fn inline_visualization_context_without_directives_keeps_stable_prefix() {");
  ("src/streaming/render_tests.rs", 309, "test", "#[test]", "fn inline_visualizations_use_canonical_full_render() {");
  ("src/streaming/render_tests.rs", 344, "test", "#[test]", "fn inline_visualizations_without_context_use_canonical_full_render() {");
  ("src/streaming/render_tests.rs", 359, "test", "#[test]", "fn inline_visualization_content_references_use_canonical_full_render() {");
  ("src/streaming/render_tests.rs", 373, "test", "#[test]", "fn inline_visualization_directive_survives_raw_to_rich_render_mode_switch() {");
  ("src/streaming/render_tests.rs", 414, "test", "#[test]", "fn reference_link_definition_recomputes_earlier_and_later_blocks() {");
  ("src/streaming/render_tests.rs", 442, "test", "#[test]", "fn reference_link_definition_survives_raw_to_rich_render_mode_switch() {");
  ("src/streaming/render_tests.rs", 471, "test", "#[test]", "fn incremental_render_does_not_add_blank_line_before_html_block() {");
  ("src/streaming/render_tests.rs", 490, "test", "#[test]", "fn incremental_render_preserves_heading_and_normalized_html_seams() {");
  ("src/streaming/render_tests.rs", 511, "test", "#[test]", "fn paragraphs_after_unwrapped_table_fence_advance_stable_source() {");
  ("src/streaming/render_tests.rs", 534, "test", "#[test]", "fn shell_pid_preserves_following_equations() {");
  ("src/streaming/render_tests.rs", 561, "test", "#[test]", "fn rejected_math_openers_allow_bounded_incremental_rendering() {");
  ("src/streaming/rendering_preferences_tests.rs", 8, "test", "#[test]", "fn empty_list_item_stays_mutable_until_finalization() {");
  ("src/streaming/rendering_preferences_tests.rs", 41, "test", "#[test]", "fn resizing_does_not_drop_held_list_marker() {");
  ("src/streaming/rendering_preferences_tests.rs", 61, "test", "#[test]", "fn lists_match_incremental_and_emitted_responses() {");
  ("src/streaming/rendering_preferences_tests.rs", 107, "test", "#[test]", "fn rendering_preferences_match_incremental_final_and_emitted_responses() {");
  ("src/streaming/table_holdback.rs", 203, "cfg", "#[cfg(test)]", "struct ParsedLine<'a> {");
  ("src/streaming/table_holdback.rs", 211, "cfg", "#[cfg(test)]", "fn parse_lines_with_fence_state(source: &str) -> Vec<ParsedLine<'_>> {");
  ("src/streaming/table_holdback.rs", 235, "cfg", "#[cfg(test)]", "pub(super) fn table_holdback_state(source: &str) -> TableHoldbackState {");
  ("src/style/contrast.rs", 392, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/style/contrast.rs", 393, "path", "#[path = \"contrast_tests.rs\"]", "mod tests;");
  ("src/style/contrast_tests.rs", 11, "test", "#[test]", "fn painted_prompts_pair_known_colors_with_each_fill() {");
  ("src/style/contrast_tests.rs", 54, "test", "#[test]", "fn prompt_fallback_preserves_contrast_at_each_color_level() {");
  ("src/style/contrast_tests.rs", 75, "test", "#[test]", "fn selection_text_stays_readable_after_palette_conversion() {");
  ("src/style/contrast_tests.rs", 115, "test", "#[test]", "fn selection_uses_terminal_defaults_without_a_known_palette() {");
  ("src/style/contrast_tests.rs", 142, "test", "#[test]", "fn foreground_meets_minimum_after_palette_conversion() {");
  ("src/style/contrast_tests.rs", 172, "test", "#[test]", "fn shaded_surface_contrast_uses_its_rendered_palette_background() {");
  ("src/style/contrast_tests.rs", 197, "test", "#[test]", "fn repeated_colors_follow_palette_changes_and_remain_bounded() {");
  ("src/style.rs", 400, "cfg", "#[cfg(test)]", "mod tests {");
  ("src/style.rs", 405, "test", "#[test]", "fn status_colors_preserve_light_terminal_themes() {");
  ("src/style.rs", 433, "test", "#[test]", "fn status_colors_preserve_ansi16_and_no_color_fallbacks() {");
  ("src/style.rs", 453, "test", "#[test]", "fn theme_accents_respect_terminal_color_depth() {");
  ("src/style.rs", 508, "test", "#[test]", "fn table_separator_blends_toward_dark_background() {");
  ("src/style.rs", 519, "test", "#[test]", "fn table_separator_blends_toward_light_background() {");
  ("src/style.rs", 530, "test", "#[test]", "fn table_separator_dims_when_palette_aware_color_is_unavailable() {");
  ("src/summary_shimmer.rs", 98, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/summary_shimmer.rs", 99, "path", "#[path = \"summary_shimmer_tests.rs\"]", "mod tests;");
  ("src/summary_shimmer_tests.rs", 21, "test", "#[test]", "fn rtl_headers_remain_stable_during_the_sweep() {");
  ("src/summary_shimmer_tests.rs", 63, "test", "#[test]", "fn short_and_long_labels_sweep_smoothly_in_both_themes() {");
  ("src/summary_shimmer_tests.rs", 115, "test", "#[test]", "fn working_has_overlapping_highlights_without_frame_to_frame_flashes() {");
  ("src/summary_shimmer_tests.rs", 159, "test", "#[test]", "fn sweep_preserves_combining_characters_and_emoji_clusters() {");
  ("src/system_sleep/linux.rs", 296, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/system_sleep/linux.rs", 297, "path", "#[path = \"linux_tests.rs\"]", "mod tests;");
  ("src/system_sleep/linux_tests.rs", 1, "cfg", "#![cfg(test)]", "//! Exercise the same cancellable subscription and acquisition futures used by logind.");
  ("src/system_sleep/linux_tests.rs", 17, "tokio::test", "#[tokio::test(start_paused = true)]", "async fn only_voice_subscribes_and_recovers_after_disconnect_and_job_control() {");
  ("src/system_sleep/linux_tests.rs", 59, "tokio::test", "#[tokio::test(start_paused = true)]", "async fn denial_keeps_sleep_notifications_without_polling_until_resume() {");
  ("src/system_sleep/linux_tests.rs", 102, "tokio::test", "#[tokio::test(start_paused = true)]", "async fn sleep_holds_inhibitor_until_voice_acknowledges_cleanup() {");
  ("src/system_sleep/linux_tests.rs", 123, "tokio::test", "#[tokio::test(start_paused = true)]", "async fn sleep_cancels_stalled_acquisition_and_stale_results_cannot_replace_a_new_call() {");
  ("src/system_sleep/linux_tests.rs", 149, "tokio::test", "#[tokio::test(start_paused = true)]", "async fn transient_failure_and_request_timeout_retry_with_backoff() {");
  ("src/system_sleep/macos.rs", 172, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/system_sleep/macos.rs", 173, "path", "#[path = \"macos_tests.rs\"]", "mod tests;");
  ("src/system_sleep/macos_tests.rs", 1, "cfg", "#![cfg(test)]", "//! Exercise notification delivery independently of host power settings.");
  ("src/system_sleep/macos_tests.rs", 10, "tokio::test", "#[tokio::test]", "async fn power_changes_latch_only_the_first_sleep_in_the_current_call() {");
  ("src/system_sleep/macos_tests.rs", 29, "test", "#[test]", "fn stopped_tui_can_reconcile_sleep_before_a_queued_wakeup() {");
  ("src/table_detect.rs", 253, "cfg", "#[cfg(test)]", "mod tests {");
  ("src/table_detect.rs", 257, "test", "#[test]", "fn parse_table_segments_basic() {");
  ("src/table_detect.rs", 265, "test", "#[test]", "fn parse_table_segments_no_outer_pipes() {");
  ("src/table_detect.rs", 270, "test", "#[test]", "fn parse_table_segments_no_leading_pipe() {");
  ("src/table_detect.rs", 278, "test", "#[test]", "fn parse_table_segments_no_trailing_pipe() {");
  ("src/table_detect.rs", 286, "test", "#[test]", "fn parse_table_segments_single_segment_is_allowed() {");
  ("src/table_detect.rs", 291, "test", "#[test]", "fn parse_table_segments_without_pipe_returns_none() {");
  ("src/table_detect.rs", 296, "test", "#[test]", "fn parse_table_segments_empty_returns_none() {");
  ("src/table_detect.rs", 302, "test", "#[test]", "fn parse_table_segments_escaped_pipe() {");
  ("src/table_detect.rs", 311, "test", "#[test]", "fn is_table_delimiter_segment_valid() {");
  ("src/table_detect.rs", 320, "test", "#[test]", "fn is_table_delimiter_segment_invalid() {");
  ("src/table_detect.rs", 328, "test", "#[test]", "fn is_table_delimiter_line_valid() {");
  ("src/table_detect.rs", 335, "test", "#[test]", "fn is_table_delimiter_line_invalid() {");
  ("src/table_detect.rs", 341, "test", "#[test]", "fn is_table_header_line_valid() {");
  ("src/table_detect.rs", 347, "test", "#[test]", "fn is_table_header_line_all_empty_segments() {");
  ("src/table_detect.rs", 356, "test", "#[test]", "fn fence_tracker_outside_by_default() {");
  ("src/table_detect.rs", 362, "test", "#[test]", "fn fence_tracker_opens_and_closes_backtick_fence() {");
  ("src/table_detect.rs", 375, "test", "#[test]", "fn fence_tracker_opens_and_closes_tilde_fence() {");
  ("src/table_detect.rs", 384, "test", "#[test]", "fn fence_tracker_markdown_fence() {");
  ("src/table_detect.rs", 395, "test", "#[test]", "fn fence_tracker_markdown_case_insensitive() {");
  ("src/table_detect.rs", 404, "test", "#[test]", "fn fence_tracker_nested_shorter_marker_does_not_close() {");
  ("src/table_detect.rs", 417, "test", "#[test]", "fn fence_tracker_mismatched_char_does_not_close() {");
  ("src/table_detect.rs", 429, "test", "#[test]", "fn fence_tracker_indented_4_spaces_ignored() {");
  ("src/table_detect.rs", 436, "test", "#[test]", "fn fence_tracker_blockquote_prefix_stripped() {");
  ("src/table_detect.rs", 447, "test", "#[test]", "fn fence_tracker_close_with_trailing_content_does_not_close() {");
  ("src/table_detect.rs", 463, "test", "#[test]", "fn parse_fence_marker_backtick() {");
  ("src/table_detect.rs", 469, "test", "#[test]", "fn parse_fence_marker_tilde() {");
  ("src/table_detect.rs", 474, "test", "#[test]", "fn parse_fence_marker_too_short() {");
  ("src/table_detect.rs", 480, "test", "#[test]", "fn parse_fence_marker_not_fence() {");
  ("src/table_detect.rs", 486, "test", "#[test]", "fn is_markdown_fence_info_basic() {");
  ("src/table_detect.rs", 495, "test", "#[test]", "fn strip_blockquote_prefix_basic() {");
  ("src/task_mentions.rs", 96, "cfg", "#[cfg(test)]", "pub(crate) verify_login: Option<VerifyLogin>,");
  ("src/task_mentions.rs", 123, "cfg", "#[cfg(test)]", "let verify_login = self.verify_login.unwrap_or(verify_login);");
  ("src/task_mentions.rs", 458, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/task_mentions.rs", 459, "path", "#[path = \"task_mentions_tests.rs\"]", "mod tests;");
  ("src/task_mentions_tests.rs", 1, "cfg", "#![cfg(test)]", "use super::*;");
  ("src/task_mentions_tests.rs", 17, "tokio::test", "#[tokio::test]", "async fn remote_task_search_uses_indexed_title_listing() {");
  ("src/task_mentions_tests.rs", 229, "tokio::test", "#[tokio::test]", "async fn cloud_task_search_keeps_the_title_query_local() {");
  ("src/task_mentions_tests.rs", 287, "test", "#[test]", "fn task_mention_history_round_trips_multiword_and_escaped_titles() {");
  ("src/task_mentions_tests.rs", 360, "test", "#[test]", "fn task_reference_context_deduplicates_and_merges_with_ide_context() {");
  ("src/task_mentions_tests.rs", 440, "test", "#[test]", "fn task_reference_before_a_pasted_heading_keeps_its_cloud_selection() {");
  ("src/task_mentions_tests.rs", 477, "test", "#[test]", "fn task_reference_heading_inside_selected_title_is_not_a_context_boundary() {");
  ("src/temporary_structured_request.rs", 342, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/temporary_structured_request.rs", 343, "path", "#[path = \"temporary_structured_request_tests.rs\"]", "mod tests;");
  ("src/temporary_structured_request_tests.rs", 64, "tokio::test", "#[tokio::test]", "async fn managed_workspace_default_respects_read_only_availability() -> color_eyre::Result<()> {");
  ("src/temporary_structured_request_tests.rs", 190, "tokio::test", "#[tokio::test]", "async fn preserves_custom_permissions_and_disables_required_mcp_servers() -> color_eyre::Result<()>");
  ("src/temporary_structured_request_tests.rs", 247, "tokio::test", "#[tokio::test]", "async fn returns_latest_matching_assistant_message() {");
  ("src/temporary_structured_request_tests.rs", 276, "tokio::test", "#[tokio::test]", "async fn rejects_failed_turn() {");
  ("src/temporary_structured_request_tests.rs", 293, "tokio::test", "#[tokio::test]", "async fn rejects_completion_without_assistant_message() {");
  ("src/temporary_structured_request_tests.rs", 310, "tokio::test", "#[tokio::test]", "async fn rejects_closed_notification_channel() {");
  ("src/temporary_structured_request_tests.rs", 325, "tokio::test", "#[tokio::test]", "async fn rejects_oversized_assistant_message() {");
  ("src/terminal_capabilities/images.rs", 247, "cfg", "#[cfg(test)]", "pub(crate) mod tests;");
  ("src/terminal_capabilities/images.rs", 248, "path", "#[path = \"images_tests.rs\"]", "pub(crate) mod tests;");
  ("src/terminal_capabilities/images_tests.rs", 1, "cfg", "#![cfg(test)]", "use super::*;");
  ("src/terminal_capabilities/images_tests.rs", 29, "test", "#[test]", "fn pet_image_support_prefers_multiplexer_safety() {");
  ("src/terminal_capabilities/images_tests.rs", 51, "test", "#[test]", "fn pet_image_support_detects_iterm2_kitty_file_graphics() {");
  ("src/terminal_capabilities/images_tests.rs", 76, "test", "#[test]", "fn pet_image_support_rejects_old_iterm2_versions() {");
  ("src/terminal_capabilities/images_tests.rs", 108, "test", "#[test]", "fn pet_image_support_old_iterm2_message_mentions_upgrade() {");
  ("src/terminal_capabilities/images_tests.rs", 119, "test", "#[test]", "fn pet_image_support_detects_kitty_graphics_terminals() {");
  ("src/terminal_capabilities/images_tests.rs", 172, "test", "#[test]", "fn orca_graphics_require_a_direct_terminal_and_advertised_protocol() {");
  ("src/terminal_capabilities/images_tests.rs", 202, "test", "#[test]", "fn pet_image_support_detects_sixel_terminals() {");
  ("src/terminal_capabilities/images_tests.rs", 237, "test", "#[test]", "fn wezterm_env_uses_kitty_graphics_for_ambient_pets() {");
  ("src/terminal_capabilities/images_tests.rs", 238, "serial", "#[serial]", "fn wezterm_env_uses_kitty_graphics_for_ambient_pets() {");
  ("src/terminal_capabilities/images_tests.rs", 270, "test", "#[test]", "fn pet_image_support_rejects_unknown_terminals() {");
  ("src/terminal_capabilities/images_tests.rs", 315, "test", "#[test]", "fn parse_dotted_version_requires_simple_numeric_components() {");
  ("src/terminal_capabilities/keyboard_modes.rs", 214, "cfg", "#[cfg(all(test, unix))]", "mod windows_term_program_tests;");
  ("src/terminal_capabilities/keyboard_modes.rs", 215, "path", "#[path = \"windows_term_program_tests.rs\"]", "mod windows_term_program_tests;");
  ("src/terminal_capabilities/keyboard_modes.rs", 397, "cfg", "#[cfg(test)]", "mod tests {");
  ("src/terminal_capabilities/keyboard_modes.rs", 419, "test", "#[test]", "fn keyboard_enhancement_suppresses_release_reporting_for_iterm() {");
  ("src/terminal_capabilities/keyboard_modes.rs", 431, "test", "#[test]", "fn keyboard_enhancement_suppresses_release_reporting_for_ghostty() {");
  ("src/terminal_capabilities/keyboard_modes.rs", 443, "test", "#[test]", "fn keyboard_enhancement_preserves_repeat_reporting_for_kitty() {");
  ("src/terminal_capabilities/keyboard_modes.rs", 455, "test", "#[test]", "fn keyboard_enhancement_preserves_repeat_reporting_for_csi_u_tmux() {");
  ("src/terminal_capabilities/keyboard_modes.rs", 467, "test", "#[test]", "fn keyboard_enhancement_preserves_shift_enter_for_xterm_tmux() {");
  ("src/terminal_capabilities/keyboard_modes.rs", 479, "test", "#[test]", "fn keyboard_enhancement_preserves_repeat_reporting_for_unknown_terminals() {");
  ("src/terminal_capabilities/keyboard_modes.rs", 491, "test", "#[test]", "fn keyboard_enhancement_uses_conservative_flags_when_tmux_format_is_unknown() {");
  ("src/terminal_capabilities/keyboard_modes.rs", 503, "test", "#[test]", "fn keyboard_enhancement_env_flag_parses_common_values() {");
  ("src/terminal_capabilities/keyboard_modes.rs", 515, "test", "#[test]", "fn keyboard_enhancement_auto_disables_for_vscode_or_unknown_in_wsl() {");
  ("src/terminal_capabilities/keyboard_modes.rs", 534, "test", "#[test]", "fn keyboard_enhancement_env_flag_overrides_auto_detection() {");
  ("src/terminal_capabilities/keyboard_modes.rs", 554, "test", "#[test]", "fn tmux_session_detection_accepts_tmux_or_tmux_pane() {");
  ("src/terminal_capabilities/keyboard_modes.rs", 566, "test", "#[test]", "fn tmux_modify_other_keys_only_requests_confirmed_csi_u_format() {");
  ("src/terminal_capabilities/keyboard_modes.rs", 589, "test", "#[test]", "fn reset_keyboard_enhancement_flags_clears_all_pushed_levels() {");
  ("src/terminal_capabilities/keyboard_modes.rs", 594, "test", "#[test]", "fn enable_modify_other_keys_requests_xterm_keyboard_reporting() {");
  ("src/terminal_capabilities/keyboard_modes.rs", 599, "test", "#[test]", "fn disable_modify_other_keys_resets_xterm_keyboard_reporting() {");
  ("src/terminal_capabilities/primary.rs", 81, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/terminal_capabilities/primary.rs", 82, "path", "#[path = \"primary_tests.rs\"]", "mod tests;");
  ("src/terminal_capabilities/primary_tests.rs", 1, "cfg", "#![cfg(test)]", "use super::wayland_primary_available;");
  ("src/terminal_capabilities/primary_tests.rs", 8, "test", "#[test]", "fn missing_data_control_requires_the_compositors_own_x11_listener() {");
  ("src/terminal_capabilities/resize_reflow_cap.rs", 80, "cfg", "#[cfg(test)]", "mod tests {");
  ("src/terminal_capabilities/resize_reflow_cap.rs", 96, "test", "#[test]", "fn auto_resize_reflow_max_rows_uses_terminal_defaults() {");
  ("src/terminal_capabilities/resize_reflow_cap.rs", 127, "test", "#[test]", "fn auto_resize_reflow_max_rows_prefers_vscode_probe() {");
  ("src/terminal_capabilities/resize_reflow_cap.rs", 138, "test", "#[test]", "fn configured_resize_reflow_max_rows_overrides_auto_detection() {");
  ("src/terminal_capabilities/resize_reflow_cap.rs", 153, "test", "#[test]", "fn disabled_resize_reflow_max_rows_keeps_all_rows() {");
  ("src/terminal_capabilities/resize_reflow_cap.rs", 168, "test", "#[test]", "fn unknown_terminal_uses_fallback_even_under_multiplexer() {");
  ("src/terminal_capabilities/terminal_identity.rs", 47, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/terminal_capabilities/terminal_identity.rs", 48, "path", "#[path = \"terminal_identity_tests.rs\"]", "mod tests;");
  ("src/terminal_capabilities/terminal_identity_tests.rs", 7, "test", "#[test]", "fn distinguishes_the_native_terminal_replies() {");
  ("src/terminal_capabilities/terminal_identity_tests.rs", 39, "test", "#[test]", "fn vte_keeps_fullscreen_with_forwarded_x11() {");
  ("src/terminal_capabilities/terminal_identity_tests.rs", 63, "test", "#[test]", "fn unrelated_csi_replies_cannot_consume_typed_text_as_device_attributes() {");
  ("src/terminal_capabilities/terminal_identity_tests.rs", 74, "test", "#[test]", "fn identity_waits_for_complete_replies_and_ignores_pasted_signatures() {");
  ("src/terminal_capabilities/terminal_probe/exit_report_tests.rs", 1, "cfg", "#![cfg(test)]", "//! A stale startup reply must not release the fallback exit wait.");
  ("src/terminal_capabilities/terminal_probe/exit_report_tests.rs", 7, "test", "#[test]", "fn only_a_complete_device_status_ends_the_drain() {");
  ("src/terminal_capabilities/terminal_probe/startup_replay.rs", 175, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/terminal_capabilities/terminal_probe/startup_replay.rs", 176, "path", "#[path = \"startup_replay_tests.rs\"]", "mod tests;");
  ("src/terminal_capabilities/terminal_probe/startup_replay_tests.rs", 1, "cfg", "#![cfg(test)]", "use super::MAX_REPLAYED_OSC_BYTES;");
  ("src/terminal_capabilities/terminal_probe/startup_replay_tests.rs", 5, "cfg", "#[cfg(unix)]", "use super::pending_color_replies;");
  ("src/terminal_capabilities/terminal_probe/startup_replay_tests.rs", 16, "test", "#[test]", "fn startup_replay_bounds_oversized_osc_without_exposing_its_payload() {");
  ("src/terminal_capabilities/terminal_probe/startup_replay_tests.rs", 36, "test", "#[test]", "fn startup_replay_preserves_osc_looking_bracketed_paste() {");
  ("src/terminal_capabilities/terminal_probe/startup_replay_tests.rs", 45, "test", "#[test]", "fn startup_replay_omits_terminal_color_replies_interleaved_with_bracketed_paste() {");
  ("src/terminal_capabilities/terminal_probe/startup_replay_tests.rs", 84, "test", "#[test]", "fn herdr_graphics_reply_selects_previews_without_replaying_the_response_as_keys() {");
  ("src/terminal_capabilities/terminal_probe/startup_replay_tests.rs", 103, "test", "#[test]", "fn bidi_replies_interleaved_with_paste_are_consumed_only_when_queried() {");
  ("src/terminal_capabilities/terminal_probe/startup_replay_tests.rs", 124, "cfg", "#[cfg(unix)]", "fn pending_color_tracks_each_complete_slot_without_requiring_rgb() {");
  ("src/terminal_capabilities/terminal_probe/startup_replay_tests.rs", 125, "test", "#[test]", "fn pending_color_tracks_each_complete_slot_without_requiring_rgb() {");
  ("src/terminal_capabilities/terminal_probe/startup_replay_tests.rs", 135, "cfg", "#[cfg(unix)]", "fn pending_color_interrupted_reply_does_not_consume_the_next_frame() {");
  ("src/terminal_capabilities/terminal_probe/startup_replay_tests.rs", 136, "test", "#[test]", "fn pending_color_interrupted_reply_does_not_consume_the_next_frame() {");
  ("src/terminal_capabilities/terminal_probe/startup_replay_tests.rs", 146, "cfg", "#[cfg(unix)]", "fn pending_color_paste_and_interrupted_replies_stay_pending() {");
  ("src/terminal_capabilities/terminal_probe/startup_replay_tests.rs", 147, "test", "#[test]", "fn pending_color_paste_and_interrupted_replies_stay_pending() {");
  ("src/terminal_capabilities/terminal_probe/windows.rs", 410, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/terminal_capabilities/terminal_probe/windows.rs", 411, "path", "#[path = \"windows_tests.rs\"]", "mod tests;");
  ("src/terminal_capabilities/terminal_probe/windows_replay.rs", 82, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/terminal_capabilities/terminal_probe/windows_replay.rs", 83, "path", "#[path = \"windows_replay_tests.rs\"]", "mod tests;");
  ("src/terminal_capabilities/terminal_probe/windows_replay_tests.rs", 18, "test", "#[test]", "fn preserves_typeahead_before_between_and_after_terminal_color_replies() {");
  ("src/terminal_capabilities/terminal_probe/windows_replay_tests.rs", 25, "test", "#[test]", "fn preserves_unrelated_malformed_and_partial_osc_sequences() {");
  ("src/terminal_capabilities/terminal_probe/windows_replay_tests.rs", 32, "test", "#[test]", "fn preserves_terminal_color_response_that_exceeds_the_byte_limit() {");
  ("src/terminal_capabilities/terminal_probe/windows_replay_tests.rs", 41, "test", "#[test]", "fn finds_terminal_color_replies_after_unrelated_escape_sequences() {");
  ("src/terminal_capabilities/terminal_probe/windows_replay_tests.rs", 48, "test", "#[test]", "fn consumes_one_and_three_digit_terminal_color_replies() {");
  ("src/terminal_capabilities/terminal_probe/windows_replay_tests.rs", 62, "test", "#[test]", "fn preserves_complete_osc_looking_bracketed_paste() {");
  ("src/terminal_capabilities/terminal_probe/windows_replay_tests.rs", 70, "test", "#[test]", "fn preserves_unfinished_osc_looking_bracketed_paste() {");
  ("src/terminal_capabilities/terminal_probe/windows_replay_tests.rs", 78, "test", "#[test]", "fn parses_real_color_replies_around_bracketed_paste() {");
  ("src/terminal_capabilities/terminal_probe/windows_tests.rs", 50, "test", "#[test]", "fn preserves_typeahead_records_and_modifier_state_around_color_responses() {");
  ("src/terminal_capabilities/terminal_probe/windows_tests.rs", 78, "test", "#[test]", "fn preserves_focus_unicode_and_key_release_console_records() {");
  ("src/terminal_capabilities/terminal_probe/windows_tests.rs", 111, "test", "#[test]", "fn preserves_fifo_order_when_later_console_records_are_buffered() {");
  ("src/terminal_capabilities/terminal_probe/windows_tests.rs", 138, "test", "#[test]", "fn preserves_osc_looking_bracketed_paste_records() {");
  ("src/terminal_capabilities/terminal_probe/windows_tests.rs", 149, "test", "#[test]", "fn preserves_every_record_when_no_valid_color_response_arrives() {");
  ("src/terminal_capabilities/terminal_probe/windows_tests.rs", 157, "test", "#[test]", "fn decodes_console_color_attribute_indices() {");
  ("src/terminal_capabilities/terminal_probe/windows_tests.rs", 168, "test", "#[test]", "fn decodes_console_color_intensity_indices() {");
  ("src/terminal_capabilities/terminal_probe/windows_tests.rs", 179, "test", "#[test]", "fn decodes_console_color_ref_byte_order() {");
  ("src/terminal_capabilities/terminal_probe/windows_tests.rs", 194, "test", "#[test]", "fn ignores_reverse_video_when_decoding_default_colors() {");
  ("src/terminal_capabilities/terminal_probe.rs", 19, "cfg", "#[cfg(all(test, unix))]", "mod exit_report_tests;");
  ("src/terminal_capabilities/terminal_probe.rs", 20, "path", "#[path = \"terminal_probe/exit_report_tests.rs\"]", "mod exit_report_tests;");
  ("src/terminal_capabilities/terminal_probe.rs", 64, "cfg_attr", "#[cfg_attr(test, allow(dead_code))]", "mod imp {");
  ("src/terminal_capabilities/terminal_probe.rs", 657, "cfg", "#[cfg(test)]", "mod tests {");
  ("src/terminal_capabilities/terminal_probe.rs", 673, "test", "#[test]", "fn terminal_probe_stops_reading_when_its_deadline_expires() {");
  ("src/terminal_capabilities/terminal_probe.rs", 694, "test", "#[test]", "fn terminal_probe_leaves_input_queued_after_reaching_its_byte_budget() {");
  ("src/terminal_capabilities/terminal_probe.rs", 722, "test", "#[test]", "fn parses_cursor_position_as_zero_based() {");
  ("src/terminal_capabilities/terminal_probe.rs", 734, "test", "#[test]", "fn parses_keyboard_enhancement_flags_and_pda_fallback() {");
  ("src/terminal_capabilities/terminal_probe.rs", 758, "test", "#[test]", "fn startup_probe_parses_batched_terminal_responses() {");
  ("src/terminal_capabilities/terminal_probe.rs", 812, "test", "#[test]", "fn startup_probe_waits_for_identity_even_when_keyboard_probe_is_skipped() {");
  ("src/terminal_capabilities/terminal_probe.rs", 851, "test", "#[test]", "fn startup_deadline_preserves_background_without_foreground_or_identity() {");
  ("src/terminal_capabilities/terminal_probe.rs", 871, "test", "#[test]", "fn startup_probe_finds_responses_after_large_typeahead() {");
  ("src/terminal_capabilities/terminal_probe.rs", 918, "test", "#[test]", "fn startup_probe_finds_valid_responses_after_many_incomplete_sequences() {");
  ("src/terminal_capabilities/terminal_probe.rs", 995, "cfg", "#[cfg(test)]", "mod tests {");
  ("src/terminal_capabilities/terminal_probe.rs", 1001, "test", "#[test]", "fn parses_osc_colors_with_bel_and_st() {");
  ("src/terminal_capabilities/terminal_probe.rs", 1013, "test", "#[test]", "fn parses_one_to_four_digit_color_components() {");
  ("src/terminal_capabilities/terminal_probe.rs", 1025, "test", "#[test]", "fn parses_default_colors_from_one_buffer() {");
  ("src/terminal_capabilities/terminal_probe.rs", 1047, "test", "#[test]", "fn ignores_malformed_or_partial_default_color_responses() {");
  ("src/terminal_capabilities/terminal_probe.rs", 1063, "test", "#[test]", "fn parses_default_colors_with_unrelated_bytes() {");
  ("src/terminal_capabilities/tmux.rs", 174, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/terminal_capabilities/tmux.rs", 175, "path", "#[path = \"tmux_tests.rs\"]", "mod tests;");
  ("src/terminal_capabilities/tmux_clipboard.rs", 147, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/terminal_capabilities/tmux_clipboard.rs", 148, "path", "#[path = \"tmux_clipboard_tests.rs\"]", "mod tests;");
  ("src/terminal_capabilities/tmux_clipboard_tests.rs", 6, "test", "#[test]", "fn tmux_clipboard_copy_ready_accepts_forwarding_configuration() {");
  ("src/terminal_capabilities/tmux_clipboard_tests.rs", 20, "test", "#[test]", "fn tmux_clipboard_copy_ready_rejects_disabled_forwarding() {");
  ("src/terminal_capabilities/tmux_clipboard_tests.rs", 34, "test", "#[test]", "fn tmux_clipboard_target_requires_nonempty_ms_capability() {");
  ("src/terminal_capabilities/tmux_clipboard_tests.rs", 53, "test", "#[test]", "fn tmux_clipboard_target_rejects_no_attached_client() {");
  ("src/terminal_capabilities/tmux_tests.rs", 6, "cfg", "#[cfg(unix)]", "fn completed_probe_returns_stdout() {");
  ("src/terminal_capabilities/tmux_tests.rs", 7, "test", "#[test]", "fn completed_probe_returns_stdout() {");
  ("src/terminal_capabilities/tmux_tests.rs", 21, "cfg", "#[cfg(unix)]", "fn hanging_probe_times_out_and_reaps_child() {");
  ("src/terminal_capabilities/tmux_tests.rs", 22, "test", "#[test]", "fn hanging_probe_times_out_and_reaps_child() {");
  ("src/terminal_capabilities/tmux_tests.rs", 57, "cfg", "#[cfg(unix)]", "fn completed_probe_does_not_wait_for_descendant_holding_stdout() {");
  ("src/terminal_capabilities/tmux_tests.rs", 58, "test", "#[test]", "fn completed_probe_does_not_wait_for_descendant_holding_stdout() {");
  ("src/terminal_capabilities/tmux_tests.rs", 81, "test", "#[test]", "fn input_probe_targets_the_containing_pane_and_only_disables_confirmed_mouse_off() {");
  ("src/terminal_capabilities/tmux_tests.rs", 114, "test", "#[test]", "fn visible_only_passthrough_disables_kitty_previews() {");
  ("src/terminal_capabilities/tmux_tests.rs", 122, "test", "#[test]", "fn keyboard_fallback_preserves_confirmed_mouse_policy_without_guessing_on_failure() {");
  ("src/terminal_capabilities/windows_term_program_tests.rs", 13, "test", "#[test]", "fn reads_term_program_only_from_successful_probe() {");
  ("src/terminal_capabilities/windows_term_program_tests.rs", 46, "test", "#[test]", "fn failed_launch_is_unknown() {");
  ("src/terminal_capabilities/windows_term_program_tests.rs", 54, "test", "#[test]", "fn times_out_and_reaps_running_probe() {");
  ("src/terminal_capabilities/windows_term_program_tests.rs", 78, "test", "#[test]", "fn times_out_during_launch_and_reaps_child_when_launch_finishes() {");
  ("src/terminal_capabilities.rs", 13, "cfg", "#[cfg(all(test, unix))]", "mod tests;");
  ("src/terminal_capabilities.rs", 14, "path", "#[path = \"terminal_capabilities_tests.rs\"]", "mod tests;");
  ("src/terminal_capabilities_tests.rs", 1, "cfg", "#![cfg(test)]", "use super::LivePalette;");
  ("src/terminal_capabilities_tests.rs", 11, "test", "#[test]", "fn ambiguous_width_requires_a_direct_console_and_a_complete_measurement() {");
  ("src/terminal_capabilities_tests.rs", 34, "test", "#[test]", "fn program_resume_does_not_require_a_known_terminal_brand() {");
  ("src/terminal_capabilities_tests.rs", 51, "test", "#[test]", "fn live_palette_requires_a_supported_direct_local_terminal() {");
  ("src/terminal_capabilities_tests.rs", 97, "test", "#[test]", "fn wsl_image_hint_avoids_altgr_when_the_terminal_probe_is_inconclusive() {");
  ("src/terminal_capabilities_tests.rs", 114, "test", "#[test]", "fn macos_wezterm_falls_back_for_files_only() {");
  ("src/terminal_capabilities_tests.rs", 130, "test", "#[test]", "fn desktop_and_file_links_follow_the_current_pane() {");
  ("src/terminal_capabilities_tests.rs", 260, "test", "#[test]", "fn hc_clipboard_routing() {");
  ("src/terminal_hyperlinks.rs", 1016, "cfg", "#[cfg(test)]", "pub(crate) fn strip_osc8(text: &str) -> String {");
  ("src/terminal_hyperlinks.rs", 1256, "cfg", "#[cfg(test)]", "mod regression_tests;");
  ("src/terminal_hyperlinks.rs", 1257, "path", "#[path = \"terminal_hyperlinks_tests.rs\"]", "mod regression_tests;");
  ("src/terminal_hyperlinks.rs", 1260, "cfg", "#[cfg(test)]", "mod tests {");
  ("src/terminal_hyperlinks.rs", 1267, "test", "#[test]", "fn terminal_links_exclude_devices_and_pipes() {");
  ("src/terminal_hyperlinks.rs", 1275, "test", "#[test]", "fn local_file_links_keep_drive_like_posix_directories_distinct() {");
  ("src/terminal_hyperlinks.rs", 1288, "test", "#[test]", "fn only_web_destinations_receive_osc8() {");
  ("src/terminal_hyperlinks.rs", 1302, "test", "#[test]", "fn discovers_punctuated_web_url_columns() {");
  ("src/terminal_hyperlinks.rs", 1318, "test", "#[test]", "fn hyperlink_columns_follow_a_long_prefix_without_wrapping() {");
  ("src/terminal_hyperlinks.rs", 1337, "test", "#[test]", "fn preserves_balanced_parentheses_in_bare_web_urls() {");
  ("src/terminal_hyperlinks.rs", 1353, "test", "#[test]", "fn decorates_a_contiguous_web_link_with_one_osc8_pair() {");
  ("src/terminal_hyperlinks.rs", 1375, "test", "#[test]", "fn wrapping_maps_repeated_link_labels_by_source_position() {");
  ("src/terminal_hyperlinks.rs", 1394, "test", "#[test]", "fn wrapping_maps_multiple_links_across_indented_unicode_lines() {");
  ("src/terminal_hyperlinks.rs", 1442, "test", "#[test]", "fn buffer_hyperlinks_follow_word_wrapping() {");
  ("src/terminal_hyperlinks.rs", 1469, "test", "#[test]", "fn buffer_hyperlinks_follow_scrolled_wrapped_rows() {");
  ("src/terminal_hyperlinks.rs", 1516, "test", "#[test]", "fn buffer_hyperlinks_follow_wrapped_wide_glyphs() {");
  ("src/terminal_hyperlinks.rs", 1544, "test", "#[test]", "fn buffer_hyperlinks_follow_wrapped_halfwidth_dakuten() {");
  ("src/terminal_hyperlinks.rs", 1572, "test", "#[test]", "fn forced_width_hyperlinks_render_wide_and_halfwidth_cells_snapshot() {");
  ("src/terminal_hyperlinks.rs", 1607, "test", "#[test]", "fn buffer_hyperlinks_preserve_visible_cell_width_for_ratatui_diff() {");
  ("src/terminal_hyperlinks.rs", 1644, "test", "#[test]", "fn matching_hyperlinks_preserve_visible_cell_width_for_ratatui_diff() {");
  ("src/terminal_hyperlinks.rs", 1682, "test", "#[test]", "fn trusted_file_destination_receives_osc8_without_enabling_plain_file_links() {");
  ("src/terminal_hyperlinks.rs", 1707, "test", "#[test]", "fn trusted_workspace_files_require_confined_regular_inert_sources() {");
  ("src/terminal_hyperlinks_tests.rs", 4, "test", "#[test]", "fn oversized_destinations_remain_plain_text() {");
  ("src/terminal_hyperlinks_tests.rs", 32, "test", "#[test]", "fn discovers_many_web_urls_with_incremental_columns() {");
  ("src/terminal_hyperlinks_tests.rs", 46, "test", "#[test]", "fn trims_long_runs_of_unmatched_closing_delimiters() {");
  ("src/terminal_hyperlinks_tests.rs", 59, "test", "#[test]", "fn decorated_hyperlinks_preserve_joined_emoji_columns() {");
  ("src/terminal_hyperlinks_tests.rs", 72, "test", "#[test]", "fn source_wrapping_clips_a_cursor_sentinel_at_the_input_boundary() {");
  ("src/terminal_palette.rs", 27, "cfg", "#[cfg(test)]", "if let Some((_, level)) = TEST_PALETTE.get() {");
  ("src/terminal_palette.rs", 94, "cfg", "#[cfg(test)]", "type TestPalette = (Option<DefaultColors>, StdoutColorLevel);");
  ("src/terminal_palette.rs", 97, "cfg", "#[cfg(test)]", "thread_local! {");
  ("src/terminal_palette.rs", 105, "cfg", "#[cfg(test)]", "if let Some((colors, _)) = TEST_PALETTE.get() {");
  ("src/terminal_palette.rs", 114, "cfg", "#[cfg(test)]", "pub(crate) fn with_test_default_colors<T>(");
  ("src/terminal_palette.rs", 122, "cfg", "#[cfg(test)]", "pub(crate) fn with_test_palette<T>(colors: Option<DefaultColors>, render: impl FnOnce() -> T) -> T {");
  ("src/terminal_palette.rs", 127, "cfg", "#[cfg(test)]", "pub(crate) fn with_test_palette_for_level<T>(");
  ("src/terminal_palette.rs", 500, "cfg", "#[cfg(test)]", "mod tests {");
  ("src/terminal_palette.rs", 505, "test", "#[test]", "fn best_color_uses_truecolor_without_quantization() {");
  ("src/terminal_palette.rs", 513, "test", "#[test]", "fn best_color_resets_for_ansi16() {");
  ("src/terminal_program_status.rs", 357, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/terminal_program_status.rs", 358, "path", "#[path = \"iterm_session_status_tests.rs\"]", "mod tests;");
  ("src/terminal_title.rs", 208, "cfg", "#[cfg(test)]", "mod tests {");
  ("src/terminal_title.rs", 217, "test", "#[test]", "fn sanitizes_terminal_title() {");
  ("src/terminal_title.rs", 226, "test", "#[test]", "fn strips_invisible_format_chars_from_terminal_title() {");
  ("src/terminal_title.rs", 235, "test", "#[test]", "fn truncates_terminal_title() {");
  ("src/terminal_title.rs", 242, "test", "#[test]", "fn truncation_prefers_visible_char_over_pending_space() {");
  ("src/terminal_title.rs", 250, "test", "#[test]", "fn writes_osc_title_with_bel_terminator() {");
  ("src/terminal_title.rs", 259, "test", "#[test]", "fn screen_title_stays_ascii_across_activity_and_user_named_fields() {");
  ("src/text_formatting.rs", 344, "cfg", "#[cfg(test)]", "mod tests {");
  ("src/text_formatting.rs", 349, "test", "#[test]", "fn truncate_text_respects_the_grapheme_limit_and_leaves_room_for_ellipsis() {");
  ("src/text_formatting.rs", 366, "test", "#[test]", "fn test_truncate_emoji() {");
  ("src/text_formatting.rs", 376, "test", "#[test]", "fn test_truncate_unicode_combining_characters() {");
  ("src/text_formatting.rs", 383, "test", "#[test]", "fn test_truncate_very_long_text() {");
  ("src/text_formatting.rs", 391, "test", "#[test]", "fn test_format_json_compact_simple_object() {");
  ("src/text_formatting.rs", 398, "test", "#[test]", "fn test_format_json_compact_nested_object() {");
  ("src/text_formatting.rs", 408, "test", "#[test]", "fn test_center_truncate_doesnt_truncate_short_path() {");
  ("src/text_formatting.rs", 417, "test", "#[test]", "fn test_center_truncate_truncates_long_path() {");
  ("src/text_formatting.rs", 429, "test", "#[test]", "fn test_center_truncate_truncates_long_windows_path() {");
  ("src/text_formatting.rs", 442, "test", "#[test]", "fn test_center_truncate_handles_long_segment() {");
  ("src/text_formatting.rs", 451, "test", "#[test]", "fn test_format_json_compact_array() {");
  ("src/text_formatting.rs", 458, "test", "#[test]", "fn test_format_json_compact_already_compact() {");
  ("src/text_formatting.rs", 465, "test", "#[test]", "fn test_format_json_compact_with_whitespace() {");
  ("src/text_formatting.rs", 483, "test", "#[test]", "fn test_format_json_compact_invalid_json() {");
  ("src/text_formatting.rs", 490, "test", "#[test]", "fn test_format_json_compact_empty_object() {");
  ("src/text_formatting.rs", 497, "test", "#[test]", "fn test_format_json_compact_empty_array() {");
  ("src/text_formatting.rs", 504, "test", "#[test]", "fn test_format_json_compact_primitive_values() {");
  ("src/text_formatting.rs", 513, "test", "#[test]", "fn test_proper_join() {");
  ("src/theme_picker.rs", 413, "cfg", "#[cfg(test)]", "mod tests {");
  ("src/theme_picker.rs", 469, "test", "#[test]", "fn theme_picker_uses_half_width_with_stacked_fallback_preview() {");
  ("src/theme_picker.rs", 479, "test", "#[test]", "fn theme_picker_items_include_search_values_for_preview_mapping() {");
  ("src/theme_picker.rs", 490, "test", "#[test]", "fn wide_preview_renders_all_lines_with_vertical_center_and_left_inset() {");
  ("src/theme_picker.rs", 540, "test", "#[test]", "fn narrow_preview_renders_single_add_and_single_remove_in_four_lines() {");
  ("src/theme_picker.rs", 570, "test", "#[test]", "fn subtitle_uses_tilde_path_when_codex_home_under_home_directory() {");
  ("src/theme_picker.rs", 581, "test", "#[test]", "fn subtitle_falls_back_when_tilde_path_subtitle_is_too_wide() {");
  ("src/theme_picker.rs", 592, "test", "#[test]", "fn subtitle_falls_back_to_preview_instructions_without_tilde_path() {");
  ("src/theme_picker.rs", 599, "test", "#[test]", "fn subtitle_falls_back_for_94_column_terminal_side_by_side_layout() {");
  ("src/theme_picker.rs", 609, "test", "#[test]", "fn unavailable_configured_theme_falls_back_to_configured_or_default_selection() {");
  ("src/theme_picker.rs", 629, "cfg", "#[cfg(test)]", "mod model_tests;");
  ("src/theme_picker.rs", 630, "path", "#[path = \"theme_picker_model_tests.rs\"]", "mod model_tests;");
  ("src/theme_picker_model_tests.rs", 8, "test", "#[test]", "fn model_theme_files_preview_select_and_restore() {");
  ("src/thread_color.rs", 81, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/thread_color.rs", 82, "path", "#[path = \"thread_color_tests.rs\"]", "mod tests;");
  ("src/thread_color_tests.rs", 9, "test", "#[test]", "fn assignments_reach_all_fourteen_default_accents() {");
  ("src/thread_color_tests.rs", 25, "test", "#[test]", "fn theme_colors_are_preserved_without_a_replacement_palette() {");
  ("src/thread_color_tests.rs", 73, "test", "#[test]", "fn theme_revision_refreshes_the_cached_palette() {");
  ("src/thread_links.rs", 12, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/thread_links.rs", 13, "path", "#[path = \"thread_links_tests.rs\"]", "mod tests;");
  ("src/thread_links_tests.rs", 6, "test", "#[test]", "fn only_exact_thread_links_are_navigable() {");
  ("src/thread_links_tests.rs", 24, "test", "#[test]", "fn thread_links_are_clickable_without_desktop_hyperlinks() {");
  ("src/thread_transcript/computer_groups.rs", 107, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/thread_transcript/computer_groups.rs", 108, "path", "#[path = \"computer_groups_tests.rs\"]", "mod tests;");
  ("src/thread_transcript/computer_groups_tests.rs", 49, "test", "#[test]", "fn every_page_split_retains_the_same_rich_computer_group() {");
  ("src/thread_transcript/computer_groups_tests.rs", 104, "test", "#[test]", "fn successive_single_item_pages_reunite_without_duplicating_calls() {");
  ("src/thread_transcript/computer_groups_tests.rs", 123, "test", "#[test]", "fn joins_respect_actual_turns_and_intervening_items() {");
  ("src/thread_transcript/other_items.rs", 142, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/thread_transcript/other_items.rs", 143, "path", "#[path = \"other_items_tests.rs\"]", "mod tests;");
  ("src/thread_transcript/other_items_tests.rs", 22, "test", "#[test]", "fn completed_patch_restores_rich_diff_and_styles() {");
  ("src/thread_transcript/other_items_tests.rs", 66, "test", "#[test]", "fn unfinished_and_rejected_patches_keep_their_outcome() {");
  ("src/thread_transcript/other_items_tests.rs", 102, "test", "#[test]", "fn tool_and_notice_projection_uses_normal_transcript_presentation() {");
  ("src/thread_transcript/tools.rs", 265, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/thread_transcript/tools.rs", 266, "path", "#[path = \"tools_tests.rs\"]", "mod tests;");
  ("src/thread_transcript/tools_tests.rs", 62, "test", "#[test]", "fn completed_tools_keep_compact_and_detailed_presentations() {");
  ("src/thread_transcript/tools_tests.rs", 101, "test", "#[test]", "fn failed_commands_keep_failure_when_exit_code_is_missing_or_zero() {");
  ("src/thread_transcript/tools_tests.rs", 113, "test", "#[test]", "fn incomplete_tool_payloads_preserve_last_known_status_and_output() {");
  ("src/thread_transcript/tools_tests.rs", 141, "test", "#[test]", "fn historical_command_fallbacks_preserve_status_output_and_group_boundaries() {");
  ("src/thread_transcript/tools_tests.rs", 265, "test", "#[test]", "fn agent_tool_fallbacks_preserve_status_without_duplicating_v2_activity() {");
  ("src/tool_output.rs", 137, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/tool_output.rs", 138, "path", "#[path = \"tool_output_tests.rs\"]", "mod tests;");
  ("src/tool_output_tests.rs", 5, "test", "#[test]", "fn preview_caps_wrapped_output_and_counts_hidden_logical_lines() {");
  ("src/tool_output_tests.rs", 32, "test", "#[test]", "fn preview_preserves_short_output_and_blank_lines() {");
  ("src/tool_output_tests.rs", 42, "test", "#[test]", "fn preview_preserves_hyperlinks_and_original_logical_source() {");
  ("src/tool_output_tests.rs", 91, "test", "#[test]", "fn preview_counts_newline_dense_output() {");
  ("src/tool_output_tests.rs", 106, "test", "#[test]", "fn preview_caps_combining_text_across_styled_spans() {");
  ("src/tool_output_tests.rs", 135, "test", "#[test]", "fn command_preview_matches_streamed_and_completed_output() {");
  ("src/tool_output_tests.rs", 181, "test", "#[test]", "fn command_preview_links_every_fragment_of_a_bare_url() {");
  ("src/tool_output_tests.rs", 222, "test", "#[test]", "fn bounded_preview_does_not_invent_a_destination_for_a_partial_url() {");
  ("src/tooltips/keybinding_tests.rs", 8, "test", "#[test]", "fn configured_shortcut_tips_render_at_narrow_width() {");
  ("src/tooltips/keybinding_tests.rs", 72, "test", "#[test]", "fn skips_unbound_or_invalid_placeholders() {");
  ("src/tooltips/keybinding_tests.rs", 97, "test", "#[test]", "fn reasoning_tip_requires_both_bindings() {");
  ("src/tooltips/keybinding_tests.rs", 110, "test", "#[test]", "fn subsequent_tips_reflect_remapped_bindings() {");
  ("src/tooltips.rs", 12, "cfg", "#[cfg(test)]", "mod keybinding_tests;");
  ("src/tooltips.rs", 13, "path", "#[path = \"tooltips/keybinding_tests.rs\"]", "mod keybinding_tests;");
  ("src/tooltips.rs", 376, "cfg", "#[cfg(test)]", "mod tests {");
  ("src/tooltips.rs", 384, "test", "#[test]", "fn random_tooltip_returns_some_tip_when_available() {");
  ("src/tooltips.rs", 390, "test", "#[test]", "fn random_tooltip_is_reproducible_with_seed() {");
  ("src/tooltips.rs", 401, "test", "#[test]", "fn desktop_app_tips_render_at_narrow_width() {");
  ("src/tooltips.rs", 418, "test", "#[test]", "fn desktop_app_tooltip_uses_supported_platform_launcher() {");
  ("src/tooltips.rs", 440, "test", "#[test]", "fn linux_desktop_app_tooltip_requires_graphical_native_session() {");
  ("src/tooltips.rs", 466, "test", "#[test]", "fn plans_use_platform_app_tip() {");
  ("src/tooltips.rs", 487, "test", "#[test]", "fn announcement_tip_toml_picks_last_matching() {");
  ("src/tooltips.rs", 530, "test", "#[test]", "fn announcement_tip_toml_picks_no_match() {");
  ("src/tooltips.rs", 553, "test", "#[test]", "fn announcement_tip_toml_bad_deserialization() {");
  ("src/tooltips.rs", 567, "test", "#[test]", "fn announcement_tip_toml_parse_comments() {");
  ("src/tooltips.rs", 595, "test", "#[test]", "fn announcement_tip_toml_matches_target_plan_type() {");
  ("src/tooltips.rs", 626, "test", "#[test]", "fn announcement_tip_toml_rejects_unknown_target_plan_type() {");
  ("src/tooltips.rs", 643, "test", "#[test]", "fn announcement_tip_toml_matches_target_os() {");
  ("src/tooltips.rs", 672, "test", "#[test]", "fn announcement_tip_toml_rejects_unknown_target_os() {");
  ("src/transcript_image.rs", 295, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/transcript_image.rs", 296, "path", "#[path = \"transcript_image_tests.rs\"]", "mod tests;");
  ("src/transcript_image_tests.rs", 1, "cfg", "#![cfg(test)]", "//! Pixel-level checks for fitting previews into terminal cells.");
  ("src/transcript_image_tests.rs", 7, "test", "#[test]", "fn padding_keeps_fitted_pixels_at_their_original_scale() {");
  ("src/transcript_image_tests.rs", 22, "test", "#[test]", "fn sixel_output_fits_wide_images_within_the_original_encoding_budget() {");
  ("src/transcript_reflow.rs", 113, "cfg", "#[cfg(test)]", "pub(crate) fn set_due_for_test(&mut self) {");
  ("src/transcript_reflow.rs", 194, "cfg", "#[cfg(test)]", "mod tests {");
  ("src/transcript_reflow.rs", 198, "test", "#[test]", "fn visible_history_rows_are_cached_for_resize_replay() {");
  ("src/transcript_reflow.rs", 207, "test", "#[test]", "fn visible_history_rows_keep_one_row_for_a_full_height_composer() {");
  ("src/transcript_reflow.rs", 216, "test", "#[test]", "fn schedule_debounced_postpones_existing_reflow() {");
  ("src/transcript_reflow.rs", 232, "test", "#[test]", "fn schedule_debounced_postpones_due_existing_reflow() {");
  ("src/transcript_reflow.rs", 245, "test", "#[test]", "fn first_observed_width_marks_reflow_baseline() {");
  ("src/transcript_reflow.rs", 257, "test", "#[test]", "fn mark_reflowed_width_records_actual_rebuild_width() {");
  ("src/transcript_reflow.rs", 268, "test", "#[test]", "fn reflow_needed_compares_against_actual_rebuild_width() {");
  ("src/transcript_reflow.rs", 278, "test", "#[test]", "fn pending_reflow_target_prevents_repeated_reschedule() {");
  ("src/transcript_reflow.rs", 289, "test", "#[test]", "fn clear_pending_reflow_allows_same_width_to_be_rescheduled() {");
  ("src/transcript_reflow.rs", 300, "test", "#[test]", "fn mark_reflowed_width_reports_unchanged_width() {");
  ("src/transcript_reflow.rs", 309, "test", "#[test]", "fn take_stream_finish_reflow_needed_drains_resize_request() {");
  ("src/transcript_reflow.rs", 318, "test", "#[test]", "fn take_stream_finish_reflow_needed_drains_ran_during_stream() {");
  ("src/transcript_reflow.rs", 327, "test", "#[test]", "fn clear_resets_stream_reflow_flags() {");
  ("src/transcript_view/activity.rs", 45, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/transcript_view/activity.rs", 46, "path", "#[path = \"activity_tests.rs\"]", "mod tests;");
  ("src/transcript_view/activity_tests.rs", 22, "test", "#[test]", "fn visible_updates_and_empty_tail_cells_do_not_report_activity() {");
  ("src/transcript_view/activity_tests.rs", 39, "test", "#[test]", "fn unchanged_live_revisions_do_not_report_activity_but_hidden_text_does() {");
  ("src/transcript_view/activity_tests.rs", 70, "test", "#[test]", "fn escape_closes_selection_and_search_before_returning_to_latest() {");
  ("src/transcript_view/bookmark.rs", 44, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/transcript_view/bookmark.rs", 45, "path", "#[path = \"bookmark_tests.rs\"]", "mod tests;");
  ("src/transcript_view/bookmark_tests.rs", 7, "test", "#[test]", "fn cancel_restores_both_positions_after_resize_and_pagination() {");
  ("src/transcript_view/bookmark_tests.rs", 37, "test", "#[test]", "fn following_origin_returns_to_new_output_in_original_presentation() {");
  ("src/transcript_view/bookmark_tests.rs", 56, "test", "#[test]", "fn cancel_restores_a_group_replaced_during_browsing() {");
  ("src/transcript_view/composer_gap.rs", 165, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/transcript_view/composer_gap.rs", 166, "path", "#[path = \"composer_gap_tests.rs\"]", "mod tests;");
  ("src/transcript_view/composer_gap_tests.rs", 13, "test", "#[test]", "fn pending_copy_feedback_survives_expiry_and_selection_replacement() {");
  ("src/transcript_view/composer_gap_tests.rs", 84, "test", "#[test]", "fn copy_feedback_is_right_aligned_and_does_not_claim_terminal_delivery() {");
  ("src/transcript_view/composer_gap_tests.rs", 117, "test", "#[test]", "fn feedback_releases_navigation_targets_and_expiry_restores_them() {");
  ("src/transcript_view/composer_gap_tests.rs", 148, "test", "#[test]", "fn tip_links_follow_alignment_and_release_stale_targets() {");
  ("src/transcript_view/copy_mode.rs", 414, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/transcript_view/copy_mode.rs", 415, "path", "#[path = \"copy_mode_tests.rs\"]", "mod tests;");
  ("src/transcript_view/copy_mode_tests.rs", 27, "test", "#[test]", "fn navigate_copy_resize_and_exit() {");
  ]

let count_head head =
  List.length
    (List.filter (fun (_, _, h, _, _) -> h = head) embodied_entries)

(* Test harness: 432 plain #[test] versus 88
   #[tokio::test] (75 bare, thirteen start_paused), and
   the harness fn names in source order. *)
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

(* cfg gates: 111 cfg(test) of which 16 inner
   #![cfg(test)] file gates, plus unix 10,
   all(test, unix) 3 and the target_os = "windows"
   AltGr gate. *)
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

(* Path redirects: the startup, status, statusline,
   streaming, style, summary-shimmer, system-sleep,
   task-mentions, terminal-capabilities, theme-picker,
   thread, tool-output, tooltips and transcript-view
   test-module tables, ending at the copy-mode tests. *)
let path_redirects =
  List.filter_map
    (fun (_, _, head, attr, _) ->
      if head <> "path" then None
      else
        match A.classify attr with
        | A.Path_redirect p -> Some p
        | _ -> None)
    embodied_entries

(* The single keyless #[serial]: the WezTerm ambient-pet
   kitty-graphics image test. *)
let serial_args =
  List.filter_map
    (fun (_, _, head, attr, _) ->
      if head <> "serial" then None
      else
        match A.classify attr with
        | A.Serial_test args -> Some args
        | _ -> None)
    embodied_entries

(* The single derive: Debug on the statusline-provider
   discovery-tests Call enum. *)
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
   allow(dead_code) on the terminal-probe imp module. *)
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
   analytics/summary_panel.rs summary_lines trims the
   display name and username with Rust str::trim
   (Unicode White_Space) before the non-blank filter
   and rendering; Codex_analytics_dashboard_summary_
   surface.summary_lines trimmed with OCaml String.trim
   (ASCII whitespace only), so an NBSP-only identity
   name was centred as a line and NBSP / ideographic-
   space padding around a username survived. *)
let summary_input display_name username width =
  Codex_analytics_dashboard_summary_surface.
    { sm_width = width; sm_zoomed = false;
      sm_message = None; sm_ready = true;
      sm_display_name = display_name;
      sm_username = username; sm_plan_label = None;
      sm_fields = []; sm_activity_lines = None;
      sm_metrics = []; sm_top_invocations = None;
      sm_stats_as_of = None; sm_stats_error = false;
      sm_wrap = (fun lines _ -> lines) }

let attribute_startup_draft_copy_mode_pin =
  List.length embodied_entries = 700
  && count_head "test" = 432
  && count_head "tokio::test" = 88
  && count_head "cfg" = 125 && count_head "path" = 52
  && count_head "derive" = 1 && count_head "serial" = 1
  && count_head "cfg_attr" = 1
  && List.for_all
       (fun (_, _, _, attr, _) ->
         match A.classify attr with
         | A.Other_attribute _ -> false
         | _ -> true)
       embodied_entries
  && List.length harness_kinds = 520
  && List.length
       (List.filter (fun k -> k = "test") harness_kinds)
     = 432
  && List.length
       (List.filter (fun k -> k = "tokio::test") harness_kinds)
     = 88
  && tokio_runtime_args
     = [ "start_paused = true"; "start_paused = true";
         "start_paused = true"; "start_paused = true";
         "start_paused = true"; "start_paused = true";
         "start_paused = true"; "start_paused = true";
         "start_paused = true"; "start_paused = true";
         "start_paused = true"; "start_paused = true";
         "start_paused = true" ]
  && List.length harness_fn_names = 520
  && List.hd harness_fn_names
     = "startup_draft_allows_local_editor_shortcuts_without_startup_actions"
  && List.nth harness_fn_names 519
     = "navigate_copy_resize_and_exit"
  && List.length cfg_gate_exprs = 125
  && count_cfg_expr "test" = 111
  && count_cfg_expr "unix" = 10
  && count_cfg_expr "all(test, unix)" = 3
  && count_cfg_expr "target_os = \"windows\"" = 1
  && inner_cfg_count = 16
  && List.length path_redirects = 52
  && List.hd path_redirects
     = "startup_hooks_review_layout_tests.rs"
  && List.nth path_redirects 51 = "copy_mode_tests.rs"
  && serial_args = [ None ]
  && derive_trait_lists = [ [ "Debug" ] ]
  && cfg_attr_gates = [ ("test", "allow(dead_code)") ]
  && Codex_analytics_dashboard_summary_surface
     .summary_lines
       (summary_input (Some "\194\160")
          (Some "\227\128\128@bob\194\160") 8)
     = [ "  @bob"; "" ]
  && Codex_analytics_dashboard_summary_surface
     .summary_lines
       (summary_input
          (Some "\227\128\128Ada\194\160")
          (Some "\194\160") 7)
     = [ "  Ada"; "" ]
