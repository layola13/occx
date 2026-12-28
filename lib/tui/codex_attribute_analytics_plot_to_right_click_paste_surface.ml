(* Attribute semantics surface: sixth embodied chunk of
   the attribute-occurrence census (completeness deepening
   round forty-four).  Upstream codex-rs/tui at 52baeae.
   The production-semantic layer was exhausted in round
   forty-three; this chunk continues the test-harness /
   test-gate layer with the next 700 occurrences in path
   order after round forty-three's
   analytics/plot_tests.rs:400 #[test]
   (analytics/plot_tests.rs:441 #[test] ..
   app/right_click_paste_tests.rs:73 #[tokio::test];
   tokio::test 384, test 138, cfg 100, path 61,
   cfg_attr 13, derive 4).  Each entry carries source,
   line, head, full attribute text (whitespace-collapsed)
   and target line, moved verbatim out of the
   codex_attribute_residual_* registry.  The effect
   classifier in
   codex_attribute_activation_to_app_event_surface gives
   every embodied attribute its semantic effect
   (Test_harness with tokio runtime arguments, Cfg_gate,
   Path_redirect, Cfg_attr_gate, Derive_traits).
   ococ overlap: registry only, no replacement. *)

module A = Codex_attribute_activation_to_app_event_surface

type entry = string * int * string * string * string

let embodied_entries : entry list =
  [
  ("src/analytics/plot_tests.rs", 441, "test", "#[test]", "fn duplicate_message_dates_render_the_full_other_remainder() {");
  ("src/analytics/plot_tests.rs", 471, "test", "#[test]", "fn seven_day_totals_render_without_selecting_each_bar() {");
  ("src/analytics/plot_tests.rs", 500, "test", "#[test]", "fn narrow_equal_height_totals_remain_separate_numbers() {");
  ("src/analytics/profile_identity_tests.rs", 5, "tokio::test", "#[tokio::test]", "async fn profile_rejects_account_change_during_success_or_error_response() {");
  ("src/analytics/recovery_tests.rs", 5, "test", "#[test]", "fn report_controls_show_dates_and_update_time() {");
  ("src/analytics/recovery_tests.rs", 18, "test", "#[test]", "fn twelve_hour_metadata_keeps_utc_across_renderers() {");
  ("src/analytics/recovery_tests.rs", 54, "test", "#[test]", "fn tall_reports_use_available_height_and_wide_reports_put_details_beside_plot() {");
  ("src/analytics/redesign_tests.rs", 5, "test", "#[test]", "fn reports_keep_tabs_fixed_and_expose_data_on_small_screens() {");
  ("src/analytics/redesign_tests.rs", 24, "test", "#[test]", "fn keyboard_tabs_and_help_preserve_report_reading_position() {");
  ("src/analytics/redesign_tests.rs", 86, "test", "#[test]", "fn dashboard_navigation_scrolls_to_selected_card() {");
  ("src/analytics/report_data.rs", 10, "cfg_attr", "#[cfg_attr(test, derive(serde::Deserialize))]", "pub(super) struct AnalyticsData {");
  ("src/analytics/report_data.rs", 19, "cfg_attr", "#[cfg_attr(test, derive(serde::Deserialize))]", "pub(super) struct AnalyticsSeries {");
  ("src/analytics/report_data.rs", 26, "cfg_attr", "#[cfg_attr(test, derive(serde::Deserialize))]", "pub(super) struct AnalyticsRecord {");
  ("src/analytics/report_data.rs", 44, "cfg_attr", "#[cfg_attr(test, derive(serde::Deserialize))]", "pub(super) struct PremiumUsage {");
  ("src/analytics/report_data.rs", 50, "cfg_attr", "#[cfg_attr(test, derive(serde::Deserialize))]", "pub(super) struct UsageAttribution {");
  ("src/analytics/report_data.rs", 60, "cfg_attr", "#[cfg_attr(test, derive(serde::Deserialize))]", "pub(super) struct AnalyticsCount {");
  ("src/analytics/report_data.rs", 66, "cfg_attr", "#[cfg_attr(test, derive(serde::Deserialize))]", "pub(super) struct AnalyticsModel {");
  ("src/analytics/report_data.rs", 81, "cfg_attr", "#[cfg_attr(test, derive(serde::Deserialize))]", "pub(super) struct AnalyticsTokenGroup {");
  ("src/analytics/report_data.rs", 84, "cfg_attr", "#[cfg_attr(test, serde(default))]", "pub(super) is_other: bool,");
  ("src/analytics/report_data.rs", 92, "cfg_attr", "#[cfg_attr(test, derive(serde::Deserialize))]", "pub(super) struct AnalyticsClient {");
  ("src/analytics/report_data.rs", 99, "cfg_attr", "#[cfg_attr(test, derive(serde::Deserialize))]", "pub(super) struct AnalyticsTool {");
  ("src/analytics/report_data.rs", 287, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/analytics/report_data.rs", 288, "path", "#[path = \"report_data_tests.rs\"]", "mod tests;");
  ("src/analytics/report_data_tests.rs", 4, "test", "#[test]", "fn typed_usage_preserves_missing_counts_and_supplied_zero() {");
  ("src/analytics/report_data_tests.rs", 33, "test", "#[test]", "fn typed_message_records_keep_independent_daily_remainders() {");
  ("src/analytics/styles_tests.rs", 26, "test", "#[test]", "fn analytics_sections_adapt_to_terminal_colors() {");
  ("src/analytics/styles_tests.rs", 130, "test", "#[test]", "fn chat_selection_keeps_a_highlighted_trailing_blank_after_wrapping() {");
  ("src/analytics/summary_tests.rs", 19, "test", "#[test]", "fn summary_modes_reflow_and_keep_selection_across_tabs() {");
  ("src/analytics/summary_tests.rs", 54, "test", "#[test]", "fn partial_summary_keeps_missing_values_and_zero() {");
  ("src/analytics/summary_tests.rs", 69, "tokio::test", "#[tokio::test]", "async fn summary_loads_once_per_open_and_does_not_block_other_reports() {");
  ("src/analytics/summary_tests.rs", 118, "tokio::test", "#[tokio::test]", "async fn closing_summary_aborts_its_pending_profile() {");
  ("src/analytics/summary_tests.rs", 133, "test", "#[test]", "fn summary_scroll_hints_follow_overflow_and_grouping_wraps() {");
  ("src/analytics/tasks.rs", 245, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/analytics/tasks.rs", 246, "path", "#[path = \"tasks_tests.rs\"]", "mod tests;");
  ("src/analytics/tasks_tests.rs", 13, "tokio::test", "#[tokio::test]", "async fn consumer_roots_include_paginated_archived_descendants_and_keep_missing_usage() {");
  ("src/analytics/tokens.rs", 133, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/analytics/tokens.rs", 134, "path", "#[path = \"tokens_tests.rs\"]", "mod tests;");
  ("src/analytics/tokens_tests.rs", 7, "test", "#[test]", "fn tokens_use_text_components_and_keep_daily_totals_across_groupings() {");
  ("src/analytics/tokens_tests.rs", 39, "test", "#[test]", "fn token_model_filter_retains_components_and_freshness() {");
  ("src/analytics/tokens_tests.rs", 69, "test", "#[test]", "fn model_totals_use_reported_total_and_missing_components_remain_unavailable() {");
  ("src/analytics/tokens_tests.rs", 98, "test", "#[test]", "fn explicit_zero_model_total_is_reported_without_components() {");
  ("src/analytics/tool_panel_tests.rs", 7, "test", "#[test]", "fn analytics_tools_reflow_and_keep_independent_days() {");
  ("src/analytics/tool_panel_tests.rs", 46, "test", "#[test]", "fn analytics_tools_handle_empty_days_and_independent_failures() {");
  ("src/analytics/tool_panel_tests.rs", 77, "test", "#[test]", "fn analytics_tool_names_preserve_acronyms_and_distinct_namespaces() {");
  ("src/analytics.rs", 13, "cfg", "#[cfg(test)]", "pub(crate) use client::connection_tests::test_server;");
  ("src/analytics.rs", 18, "cfg", "#[cfg(test)]", "mod fixture;");
  ("src/analytics.rs", 35, "cfg", "#[cfg(test)]", "mod test_support;");
  ("src/analytics.rs", 41, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/analytics.rs", 42, "path", "#[path = \"analytics_tests.rs\"]", "mod tests;");
  ("src/analytics.rs", 63, "cfg", "#[cfg(test)]", "if crate::test_support::HIDE_MEMBER_USAGE.try_get().is_ok() {");
  ("src/analytics_tests.rs", 4, "path", "#[path = \"analytics/compact_tests.rs\"]", "mod compact;");
  ("src/analytics_tests.rs", 6, "path", "#[path = \"analytics/recovery_tests.rs\"]", "mod recovery;");
  ("src/analytics_tests.rs", 8, "path", "#[path = \"analytics/redesign_tests.rs\"]", "mod redesign;");
  ("src/analytics_tests.rs", 10, "path", "#[path = \"analytics/summary_tests.rs\"]", "mod summary;");
  ("src/analytics_tests.rs", 13, "path", "#[path = \"analytics/account_layout_tests.rs\"]", "mod account_layout;");
  ("src/analytics_tests.rs", 16, "path", "#[path = \"analytics/navigation_tests.rs\"]", "mod navigation;");
  ("src/analytics_tests.rs", 19, "path", "#[path = \"analytics/consumer_refresh_tests.rs\"]", "mod consumer_refresh;");
  ("src/analytics_tests.rs", 22, "path", "#[path = \"analytics/tool_panel_tests.rs\"]", "mod tools_panel;");
  ("src/analytics_tests.rs", 25, "path", "#[path = \"analytics/styles_tests.rs\"]", "mod terminal_styles;");
  ("src/analytics_tests.rs", 47, "test", "#[test]", "fn analytics_exact_fit_content_has_no_scroll_hint() {");
  ("src/analytics_tests.rs", 64, "test", "#[test]", "fn analytics_narrow_charts_and_small_terminals_keep_valid_cursors() {");
  ("src/analytics_tests.rs", 87, "tokio::test", "#[tokio::test]", "async fn analytics_credits_grouping_preserves_selected_day_and_total() {");
  ("src/analytics_tests.rs", 127, "tokio::test", "#[tokio::test]", "async fn analytics_loading_errors_and_empty_reports_stay_independent() {");
  ("src/analytics_tests.rs", 168, "test", "#[test]", "fn analytics_preserves_full_denominators_and_signed_small_credits() {");
  ("src/analytics_tests.rs", 215, "test", "#[test]", "fn analytics_credit_display_retains_integer_precision() {");
  ("src/analytics_tests.rs", 266, "test", "#[test]", "fn analytics_dates_distinguish_zero_missing_and_exact_details() {");
  ("src/analytics_tests.rs", 324, "test", "#[test]", "fn analytics_model_labels_and_tool_remainders_are_unambiguous() {");
  ("src/analytics_tests.rs", 344, "test", "#[test]", "fn analytics_maximized_refunds_leave_room_for_both_bands() {");
  ("src/analytics_tests.rs", 366, "test", "#[test]", "fn analytics_day_navigation_keeps_geometry_and_legend() {");
  ("src/analytics_tests.rs", 418, "test", "#[test]", "fn analytics_series_rank_by_range_and_keep_calendar_ticks_stable() {");
  ("src/analytics_tests.rs", 498, "test", "#[test]", "fn analytics_usage_ranks_its_own_models_after_turns_load() {");
  ("src/analytics_tests.rs", 561, "test", "#[test]", "fn analytics_empty_turns_keep_geometry_and_disable_details() {");
  ("src/analytics_tests.rs", 613, "path", "#[path = \"analytics/chat_panel_tests.rs\"]", "mod chats_table;");
  ("src/analytics_tests.rs", 616, "test", "#[test]", "fn analytics_details_reflow_and_keep_focus() {");
  ("src/analytics_tests.rs", 663, "path", "#[path = \"analytics/dashboard_tests.rs\"]", "mod dashboard;");
  ("src/analytics_tests.rs", 666, "path", "#[path = \"analytics/mouse_tests.rs\"]", "mod mouse;");
  ("src/app/activity_groups.rs", 153, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/app/activity_groups.rs", 154, "path", "#[path = \"activity_groups_tests.rs\"]", "mod tests;");
  ("src/app/activity_groups_tests.rs", 11, "derive", "#[derive(Clone, Copy, Debug)]", "enum ActivityKind {");
  ("src/app/activity_groups_tests.rs", 73, "tokio::test", "#[tokio::test]", "async fn older_page_hydration_keeps_pending_computer_and_exploration_completion() {");
  ("src/app/activity_groups_tests.rs", 147, "tokio::test", "#[tokio::test]", "async fn trailing_reasoning_identity_rejects_identical_text_from_another_turn() {");
  ("src/app/activity_groups_tests.rs", 192, "tokio::test", "#[tokio::test]", "async fn every_page_split_folds_reasoning_before_answer_and_completion_boundaries() {");
  ("src/app/activity_groups_tests.rs", 254, "tokio::test", "#[tokio::test]", "async fn failed_exploration_retains_following_reasoning_at_every_page_split() {");
  ("src/app/agent_center_tests.rs", 45, "tokio::test", "#[tokio::test]", "async fn starting_task_follows_its_project_and_preserves_the_live_page() {");
  ("src/app/agent_center_tests.rs", 108, "tokio::test", "#[tokio::test]", "async fn starting_task_respects_the_status_filter() {");
  ("src/app/agent_center_tests.rs", 148, "tokio::test", "#[tokio::test]", "async fn task_progress_follows_the_visible_status() {");
  ("src/app/agent_center_tests.rs", 221, "tokio::test", "#[tokio::test]", "async fn dot_row_shares_task_columns_before_the_pinned_group() {");
  ("src/app/agent_center_tests.rs", 344, "tokio::test", "#[tokio::test]", "async fn live_center_jumps_preserve_selection_across_refreshes() {");
  ("src/app/agent_center_tests.rs", 373, "tokio::test", "#[tokio::test]", "async fn live_center_keeps_status_order_across_progress_refreshes() {");
  ("src/app/agent_center_tests.rs", 467, "tokio::test", "#[tokio::test]", "async fn failed_background_worker_only_needs_attention_for_a_pending_request() {");
  ("src/app/agent_center_tests.rs", 497, "tokio::test", "#[tokio::test]", "async fn live_center_sorts_arrivals_and_status_transitions_by_update_time() {");
  ("src/app/agent_center_tests.rs", 629, "tokio::test", "#[tokio::test]", "async fn live_center_status_order_tracks_updates_while_filtered_and_pinned() {");
  ("src/app/agent_center_tests.rs", 692, "tokio::test", "#[tokio::test]", "async fn live_center_columns() {");
  ("src/app/agent_center_tests.rs", 804, "tokio::test", "#[tokio::test]", "async fn holding_stop_after_wheeling_reveals_the_task_until_a_fresh_press() -> Result<()> {");
  ("src/app/agent_center_tests.rs", 875, "tokio::test", "#[tokio::test]", "async fn live_center_pages_visible_rows_without_wrapping() {");
  ("src/app/agent_center_tests.rs", 1070, "tokio::test", "#[tokio::test]", "async fn live_center_pages_full_task_rows_and_restores_the_first_heading() {");
  ("src/app/agent_center_tests.rs", 1153, "tokio::test", "#[tokio::test]", "async fn live_center_navigates_sections() {");
  ("src/app/agent_center_tests.rs", 1200, "tokio::test", "#[tokio::test]", "async fn live_center_metadata_clips_at_grapheme_boundaries() {");
  ("src/app/agent_center_tests.rs", 1239, "tokio::test", "#[tokio::test]", "async fn live_center_rename_retains_target_when_status_leaves_filter() -> Result<()> {");
  ("src/app/agent_center_tests.rs", 1333, "tokio::test", "#[tokio::test]", "async fn escape_returns_to_a_chat_that_is_still_starting() {");
  ("src/app/agent_center_tests.rs", 1342, "tokio::test", "#[tokio::test]", "async fn live_center_navigation_and_complete_hints() {");
  ("src/app/agent_center_tests.rs", 1440, "tokio::test", "#[tokio::test]", "async fn live_center_fixed_shortcuts_yield_to_configured_actions() {");
  ("src/app/agent_center_tests.rs", 1530, "tokio::test", "#[tokio::test]", "async fn live_center_hints_follow_configured_bindings() {");
  ("src/app/agent_center_tests.rs", 1582, "tokio::test", "#[tokio::test]", "async fn live_center_search_row_appears_only_while_editing() {");
  ("src/app/agent_center_tests.rs", 1642, "tokio::test", "#[tokio::test]", "async fn empty_search_moves_archives_below_active_groups_and_opens_them_by_id() -> Result<()> {");
  ("src/app/agent_center_tests.rs", 1727, "tokio::test", "#[tokio::test]", "async fn backspace_edits_search_and_rename_without_deleting_tasks() {");
  ("src/app/agent_center_tests.rs", 1758, "tokio::test", "#[tokio::test]", "async fn overview_clears_voice_badge_after_async_close() -> Result<()> {");
  ("src/app/agent_center_tests.rs", 1800, "tokio::test", "#[tokio::test]", "async fn live_center_show_more_navigation_search_and_loading() {");
  ("src/app/agent_center_tests.rs", 1863, "tokio::test", "#[tokio::test]", "async fn workspace_navigation_preserves_the_draft_and_reading_position() -> Result<()> {");
  ("src/app/agent_center_tests.rs", 2307, "tokio::test", "#[tokio::test]", "async fn grouping_header_fits_directory_and_a_custom_chord_in_the_dock() {");
  ("src/app/agent_center_tests.rs", 2325, "tokio::test", "#[tokio::test]", "async fn search_sort_tab_respects_configured_list_bindings_and_rename() {");
  ("src/app/agent_center_tests.rs", 2383, "tokio::test", "#[tokio::test]", "async fn chord_cancellation_reaches_docked_rename() {");
  ("src/app/agent_navigation.rs", 483, "cfg", "#[cfg(test)]", "pub(crate) fn ordered_thread_ids(&self) -> Vec<ThreadId> {");
  ("src/app/agent_navigation.rs", 496, "cfg", "#[cfg(test)]", "mod tests {");
  ("src/app/agent_navigation.rs", 532, "test", "#[test]", "fn upsert_preserves_first_seen_order() {");
  ("src/app/agent_navigation.rs", 549, "test", "#[test]", "fn parent_owned_state_is_removed_with_thread_metadata() {");
  ("src/app/agent_navigation.rs", 563, "test", "#[test]", "fn picker_refresh_rejects_responses_from_before_clear() {");
  ("src/app/agent_navigation.rs", 591, "test", "#[test]", "fn adjacent_thread_id_wraps_in_spawn_order() {");
  ("src/app/agent_navigation.rs", 618, "test", "#[test]", "fn picker_subtitle_mentions_shortcuts() {");
  ("src/app/agent_navigation.rs", 628, "test", "#[test]", "fn active_agent_label_tracks_current_thread() {");
  ("src/app/agent_status_feed.rs", 232, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/app/agent_status_feed.rs", 233, "path", "#[path = \"agent_status_feed_tests.rs\"]", "mod tests;");
  ("src/app/agent_status_feed_tests.rs", 7, "test", "#[test]", "fn agent_status_uses_bounded_buffered_activity() {");
  ("src/app/agent_status_feed_tests.rs", 77, "test", "#[test]", "fn agent_status_uses_reasoning_summaries_only() {");
  ("src/app/agents_overview.rs", 1938, "cfg", "#[cfg(test)]", "pub(super) mod tests;");
  ("src/app/agents_overview.rs", 1939, "path", "#[path = \"agents_overview_tests.rs\"]", "pub(super) mod tests;");
  ("src/app/agents_overview_action_progress_tests.rs", 16, "tokio::test", "#[tokio::test]", "async fn dashboard_accepts_more_archives_while_delete_stays_modal() -> color_eyre::Result<()> {");
  ("src/app/agents_overview_actions.rs", 751, "cfg", "#[cfg(test)]", "mod progress_tests;");
  ("src/app/agents_overview_actions.rs", 752, "path", "#[path = \"agents_overview_action_progress_tests.rs\"]", "mod progress_tests;");
  ("src/app/agents_overview_actions_tests.rs", 20, "tokio::test", "#[tokio::test]", "async fn pin_action_updates_shared_section_state() -> Result<()> {");
  ("src/app/agents_overview_actions_tests.rs", 113, "tokio::test", "#[tokio::test(start_paused = true)]", "async fn failed_archive_preflight_resumes_only_unresolved_tools() -> Result<()> {");
  ("src/app/agents_overview_actions_tests.rs", 210, "tokio::test", "#[tokio::test]", "async fn cloud_archive_preserves_attached_child_and_other_tasks() -> Result<()> {");
  ("src/app/agents_overview_actions_tests.rs", 344, "tokio::test", "#[tokio::test]", "async fn pin_completion_cancels_the_originating_backends_stale_refresh() -> Result<()> {");
  ("src/app/agents_overview_actions_tests.rs", 382, "tokio::test", "#[tokio::test]", "async fn archive_confirmation_number_keys_act_immediately() {");
  ("src/app/agents_overview_actions_tests.rs", 420, "tokio::test", "#[tokio::test]", "async fn lifecycle_shortcuts_target_filtered_task_in_any_state() {");
  ("src/app/agents_overview_actions_tests.rs", 482, "tokio::test", "#[tokio::test]", "async fn archiving_selects_the_next_displayed_task() -> Result<()> {");
  ("src/app/agents_overview_actions_tests.rs", 657, "tokio::test", "#[tokio::test]", "async fn archiving_local_task_keeps_cloud_chat_and_page_in_flight() -> Result<()> {");
  ("src/app/agents_overview_actions_tests.rs", 787, "tokio::test", "#[tokio::test]", "async fn local_archives_finish_while_cloud_waits_for_login_and_for_its_reply() -> Result<()> {");
  ("src/app/agents_overview_actions_tests.rs", 898, "tokio::test", "#[tokio::test]", "async fn archive_completion_respects_backend_and_restored_children() -> Result<()> {");
  ("src/app/agents_overview_actions_tests.rs", 946, "tokio::test", "#[tokio::test(start_paused = true)]", "async fn quit_during_cloud_login_waits_for_the_confirmed_archive() -> Result<()> {");
  ("src/app/agents_overview_actions_tests.rs", 978, "tokio::test", "#[tokio::test(start_paused = true)]", "async fn resume_all_lists_the_other_backend_while_cloud_waits_for_voice_reset() -> Result<()> {");
  ("src/app/agents_overview_actions_tests.rs", 1043, "tokio::test", "#[tokio::test(start_paused = true)]", "async fn archiving_a_cloud_row_requires_its_connected_login() -> Result<()> {");
  ("src/app/agents_overview_actions_tests.rs", 1152, "tokio::test", "#[tokio::test]", "async fn external_removals_preserve_adjacent_selection() {");
  ("src/app/agents_overview_actions_tests.rs", 1252, "tokio::test", "#[tokio::test]", "async fn hiding_tasks_keeps_selection_adjacent_in_display_order() -> Result<()> {");
  ("src/app/agents_overview_actions_tests.rs", 1384, "tokio::test", "#[tokio::test]", "async fn hiding_rename_target_does_not_transfer_draft_to_neighbor() -> Result<()> {");
  ("src/app/agents_overview_actions_tests.rs", 1439, "tokio::test", "#[tokio::test]", "async fn hidden_task_stays_hidden_through_activity_and_seed_until_explicit_resume() -> Result<()> {");
  ("src/app/agents_overview_actions_tests.rs", 1527, "tokio::test", "#[tokio::test]", "async fn rejected_delete_preserves_a_live_attachment_and_draft() -> Result<()> {");
  ("src/app/agents_overview_actions_tests.rs", 1560, "tokio::test", "#[tokio::test]", "async fn lifecycle_removes_background_and_current_tasks_without_losing_the_dashboard() -> Result<()>");
  ("src/app/agents_overview_actions_tests.rs", 2003, "tokio::test", "#[tokio::test]", "async fn fork_shortcut_respects_metadata_editing() {");
  ("src/app/agents_overview_discovery_tests.rs", 3, "cfg", "#![cfg(test)]", "use super::*;");
  ("src/app/agents_overview_discovery_tests.rs", 38, "tokio::test", "#[tokio::test]", "async fn rapid_search_edits_share_a_blocked_first_page() -> Result<()> {");
  ("src/app/agents_overview_discovery_tests.rs", 135, "tokio::test", "#[tokio::test]", "async fn deferred_subagent_backfill_replays_parked_request() -> Result<()> {");
  ("src/app/agents_overview_discovery_tests.rs", 207, "tokio::test", "#[tokio::test]", "async fn overview_refresh_grows_visible_history_and_preserves_the_show_more_cursor() {");
  ("src/app/agents_overview_discovery_tests.rs", 281, "derive", "#[derive(Clone, Copy, PartialEq)]", "enum CloudOpen {");
  ("src/app/agents_overview_discovery_tests.rs", 288, "tokio::test", "#[tokio::test]", "async fn overview_discovers_an_unopened_cloud_backend_and_finishes_its_pages() -> Result<()> {");
  ("src/app/agents_overview_discovery_tests.rs", 293, "tokio::test", "#[tokio::test]", "async fn stale_cloud_row_opens_archived_history_until_user_restores_it() -> Result<()> {");
  ("src/app/agents_overview_discovery_tests.rs", 298, "tokio::test", "#[tokio::test]", "async fn archived_cloud_recovery_notification_cannot_repeat_an_ambiguous_resume() -> Result<()> {");
  ("src/app/agents_overview_discovery_tests.rs", 756, "tokio::test", "#[tokio::test]", "async fn overview_cloud_search_filters_every_page_before_matching_titles() -> Result<()> {");
  ("src/app/agents_overview_discovery_tests.rs", 884, "tokio::test", "#[tokio::test]", "async fn overview_return_to_current_chat_cancels_the_cloud_list_and_allows_reopen() -> Result<()> {");
  ("src/app/agents_overview_discovery_tests.rs", 950, "tokio::test", "#[tokio::test]", "async fn overview_recovers_a_cloud_task_after_a_missed_unarchive() -> Result<()> {");
  ("src/app/agents_overview_discovery_tests.rs", 1109, "tokio::test", "#[tokio::test]", "async fn resume_picker_cancels_a_held_cloud_show_more_page() -> Result<()> {");
  ("src/app/agents_overview_discovery_tests.rs", 1163, "tokio::test", "#[tokio::test]", "async fn navigation_without_an_unsubscribe_keeps_the_cloud_page() -> Result<()> {");
  ("src/app/agents_overview_discovery_tests.rs", 1189, "tokio::test", "#[tokio::test]", "async fn selecting_a_loaded_cloud_root_releases_an_in_flight_inventory_page() -> Result<()> {");
  ("src/app/agents_overview_discovery_tests.rs", 1238, "tokio::test", "#[tokio::test]", "async fn failed_cloud_blank_release_waits_for_navigation() {");
  ("src/app/agents_overview_discovery_tests.rs", 1286, "tokio::test", "#[tokio::test]", "async fn cycling_from_a_blank_cloud_task_releases_its_page_before_unsubscribe() -> Result<()> {");
  ("src/app/agents_overview_discovery_tests.rs", 1367, "tokio::test", "#[tokio::test]", "async fn overview_local_enter_drops_the_displayed_cloud_list_before_detach() -> Result<()> {");
  ("src/app/agents_overview_discovery_tests.rs", 1597, "tokio::test", "#[tokio::test]", "async fn cloud_pins_keep_all_pages_without_a_local_source_query() {");
  ("src/app/agents_overview_discovery_tests.rs", 1675, "tokio::test", "#[tokio::test]", "async fn overview_parked_lifecycle_reseeds_and_ignores_the_canceled_page() -> Result<()> {");
  ("src/app/agents_overview_discovery_tests.rs", 1905, "tokio::test", "#[tokio::test]", "async fn overview_show_more_refills_archived_rows_and_retries_without_losing_rows() -> Result<()> {");
  ("src/app/agents_overview_discovery_tests.rs", 2533, "tokio::test", "#[tokio::test]", "async fn query_changes_keep_known_archives_out_of_delayed_dashboard_pages() -> Result<()> {");
  ("src/app/agents_overview_discovery_tests.rs", 2679, "tokio::test", "#[tokio::test]", "async fn relevance_reranks_on_show_more_without_paging_again_for_a_visible_pin() -> Result<()> {");
  ("src/app/agents_overview_discovery_tests.rs", 2800, "tokio::test", "#[tokio::test(start_paused = true)]", "async fn revealed_cloud_tasks_share_a_cap_and_prioritize_explicit_opens() -> Result<()> {");
  ("src/app/agents_overview_discovery_tests.rs", 2885, "tokio::test", "#[tokio::test(start_paused = true)]", "async fn full_cloud_list_checks_which_running_turns_the_worker_kept() -> Result<()> {");
  ("src/app/agents_overview_discovery_tests.rs", 2994, "tokio::test", "#[tokio::test(start_paused = true)]", "async fn filtering_out_stalled_cloud_tasks_releases_their_open_slots() -> Result<()> {");
  ("src/app/agents_overview_pins.rs", 274, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/app/agents_overview_pins.rs", 275, "path", "#[path = \"agents_overview_pins_tests.rs\"]", "mod tests;");
  ("src/app/agents_overview_pins_tests.rs", 1, "cfg", "#![cfg(test)]", "use super::*;");
  ("src/app/agents_overview_pins_tests.rs", 19, "tokio::test", "#[tokio::test]", "async fn cloud_device_pins_keep_order_and_scope_after_search() -> color_eyre::Result<()> {");
  ("src/app/agents_overview_pins_tests.rs", 82, "tokio::test", "#[tokio::test]", "async fn unpin_retries_only_device_cleanup_after_cloud_succeeds() -> color_eyre::Result<()> {");
  ("src/app/agents_overview_pins_tests.rs", 152, "tokio::test", "#[tokio::test(start_paused = true)]", "async fn inventory_retries_slow_pins_and_rechecks_cached_rows() {");
  ("src/app/agents_overview_preload.rs", 112, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/app/agents_overview_preload.rs", 113, "path", "#[path = \"agents_overview_preload_tests.rs\"]", "mod tests;");
  ("src/app/agents_overview_preload_tests.rs", 1, "cfg", "#![cfg(test)]", "use super::*;");
  ("src/app/agents_overview_preload_tests.rs", 13, "tokio::test", "#[tokio::test]", "async fn preview_is_scoped_to_owner_and_thread_and_discarded_on_discovery_reset() {");
  ("src/app/agents_overview_tests.rs", 1, "path", "#[path = \"agents_overview_discovery_tests.rs\"]", "mod discovery;");
  ("src/app/agents_overview_tests.rs", 7, "path", "#[path = \"agent_center_tests.rs\"]", "mod command_center;");
  ("src/app/agents_overview_tests.rs", 27, "tokio::test", "#[tokio::test]", "async fn overview_worktree_creation_busy_state() {");
  ("src/app/agents_overview_tests.rs", 53, "tokio::test", "#[tokio::test]", "async fn overview_thread_colors_match_footer_and_respect_color_suppression() {");
  ("src/app/agents_overview_tests.rs", 102, "tokio::test", "#[tokio::test]", "async fn older_server_notice_is_visible_in_agents_overview() {");
  ("src/app/agents_overview_tests.rs", 112, "tokio::test", "#[tokio::test]", "async fn server_version_overview_notice_updates_and_clears() {");
  ("src/app/agents_overview_tests.rs", 129, "tokio::test", "#[tokio::test]", "async fn older_server_notice_truncates_in_narrow_overview() {");
  ("src/app/agents_overview_tests.rs", 197, "tokio::test", "#[tokio::test]", "async fn pin_only_refresh_restores_the_released_startup_task() {");
  ("src/app/agents_overview_tests.rs", 243, "tokio::test", "#[tokio::test]", "async fn refreshing_one_backends_pins_preserves_cross_backend_rank() {");
  ("src/app/agents_overview_tests.rs", 284, "tokio::test", "#[tokio::test]", "async fn overview_opens_a_search_only_task_on_the_search_backend() -> Result<()> {");
  ("src/app/agents_overview_tests.rs", 358, "tokio::test", "#[tokio::test]", "async fn late_overview_page_only_refills_its_own_backend() {");
  ("src/app/agents_overview_tests.rs", 416, "tokio::test", "#[tokio::test]", "async fn queued_overview_page_survives_a_focus_change() -> Result<()> {");
  ("src/app/agents_overview_tests.rs", 493, "tokio::test", "#[tokio::test]", "async fn cloud_inventory_polls_when_visible_and_detached() {");
  ("src/app/agents_overview_tests.rs", 533, "tokio::test", "#[tokio::test]", "async fn overview_keeps_rows_and_routes_actions_to_the_owner() -> Result<()> {");
  ("src/app/agents_overview_tests.rs", 767, "tokio::test", "#[tokio::test]", "async fn overview_show_more_schedules_both_backends() {");
  ("src/app/agents_overview_tests.rs", 832, "tokio::test", "#[tokio::test]", "async fn overview_hides_show_more_when_only_paginated_backend_disconnects() {");
  ("src/app/agents_overview_tests.rs", 860, "tokio::test", "#[tokio::test]", "async fn overview_right_opens_current_or_highlighted_task() {");
  ("src/app/agents_overview_tests.rs", 928, "tokio::test", "#[tokio::test]", "async fn overview_vim_l_opens_highlighted_task() {");
  ("src/app/agents_overview_tests.rs", 965, "tokio::test", "#[tokio::test]", "async fn overview_hide_preserves_vim_navigation_and_explicit_bindings() {");
  ("src/app/agents_overview_tests.rs", 1007, "tokio::test", "#[tokio::test]", "async fn overview_vim_l_preserves_rename_and_offline_state() {");
  ("src/app/agents_overview_tests.rs", 1031, "tokio::test", "#[tokio::test]", "async fn overview_vim_l_respects_list_and_vim_remaps() {");
  ("src/app/agents_overview_tests.rs", 1049, "tokio::test", "#[tokio::test]", "async fn overview_right_preserves_editors_and_offline_state() {");
  ("src/app/agents_overview_tests.rs", 1141, "tokio::test", "#[tokio::test]", "async fn shared_overview_keeps_rows_and_replays_changes_over_stale_reads() -> Result<()> {");
  ("src/app/agents_overview_tests.rs", 1391, "tokio::test", "#[tokio::test(flavor = \"multi_thread\", worker_threads = 2)]", "async fn shared_overview_seeds_once_and_retains_locally_resumed_history() -> Result<()> {");
  ("src/app/agents_overview_tests.rs", 1623, "tokio::test", "#[tokio::test]", "async fn overview_restores_unarchived_session_without_search() -> Result<()> {");
  ("src/app/agents_overview_tests.rs", 1690, "tokio::test", "#[tokio::test]", "async fn delayed_activity_restores_a_hidden_startup_task_on_either_backend() -> Result<()> {");
  ("src/app/agents_overview_tests.rs", 1810, "tokio::test", "#[tokio::test]", "async fn hidden_system_thread_does_not_refresh_shared_overview() {");
  ("src/app/agents_overview_tests.rs", 1815, "tokio::test", "#[tokio::test]", "async fn hidden_title_thread_does_not_refresh_shared_overview() {");
  ("src/app/agents_overview_tests.rs", 1920, "tokio::test", "#[tokio::test]", "async fn agents_overview_details_show_available_attention() -> Result<()> {");
  ("src/app/agents_overview_tests.rs", 2044, "tokio::test", "#[tokio::test]", "async fn agents_overview_details_render_markdown() {");
  ("src/app/agents_overview_tests.rs", 2143, "tokio::test", "#[tokio::test]", "async fn agents_overview_preview_links_survive_wrapping_and_clipping() {");
  ("src/app/agents_overview_tests.rs", 2193, "test", "#[test]", "fn agents_overview_markdown_preview_preserves_layout_and_bounds() {");
  ("src/app/agents_overview_tests.rs", 2202, "tokio::test", "#[tokio::test]", "async fn agents_overview_reasoning_uses_existing_events_and_expires_with_attachment() {");
  ("src/app/agents_overview_tests.rs", 2312, "tokio::test", "#[tokio::test]", "async fn worktrees_overview_groups_by_project_or_directory() {");
  ("src/app/agents_overview_tests.rs", 2466, "cfg", "#[cfg(unix)]", "fn overview_directory_group_keys_normalize_aliases() {");
  ("src/app/agents_overview_tests.rs", 2467, "test", "#[test]", "fn overview_directory_group_keys_normalize_aliases() {");
  ("src/app/agents_overview_tests.rs", 2485, "tokio::test", "#[tokio::test]", "async fn overview_model_grouping_shows_details_and_preserves_selection() {");
  ("src/app/agents_overview_tests.rs", 2542, "tokio::test", "#[tokio::test]", "async fn shared_overview_shows_only_root_sessions() {");
  ("src/app/agents_overview_tests.rs", 2731, "tokio::test", "#[tokio::test]", "async fn filtered_dashboard_actions_use_configured_shortcuts() {");
  ("src/app/agents_overview_tests.rs", 2821, "tokio::test", "#[tokio::test]", "async fn failed_root_switch_keeps_background_requests_on_the_active_session() -> Result<()> {");
  ("src/app/agents_overview_tests.rs", 2851, "tokio::test", "#[tokio::test]", "async fn root_switch_preserves_vim_line_yank() -> Result<()> {");
  ("src/app/agents_overview_tests.rs", 2916, "tokio::test", "#[tokio::test]", "async fn new_session_highlights_the_pending_task_until_the_real_row_is_ready() -> Result<()> {");
  ("src/app/agents_overview_tests.rs", 3102, "tokio::test", "#[tokio::test]", "async fn blank_release_rechecks_foreground_and_pins_after_a_slow_reply() {");
  ("src/app/agents_overview_tests.rs", 3133, "tokio::test", "#[tokio::test]", "async fn root_switch_loads_local_preferences_from_disk() -> Result<()> {");
  ("src/app/agents_overview_tests.rs", 3297, "tokio::test", "#[tokio::test]", "async fn root_switch_preserves_idle_root_with_running_subagent() -> Result<()> {");
  ("src/app/agents_overview_tests.rs", 3378, "tokio::test", "#[tokio::test]", "async fn overview_resumes_without_reapplying_launch_permissions() -> Result<()> {");
  ("src/app/agents_overview_tests.rs", 3470, "tokio::test", "#[tokio::test]", "async fn overview_cold_resume_honors_working_directory_selection() -> Result<()> {");
  ("src/app/agents_overview_tests.rs", 3573, "tokio::test", "#[tokio::test]", "async fn restored_server_permission_profile_survives_cd_without_turn_override() -> Result<()> {");
  ("src/app/agents_overview_tests.rs", 3646, "tokio::test", "#[tokio::test]", "async fn cancelling_resume_picker_preserves_command_center_state() -> Result<()> {");
  ("src/app/agents_overview_tests.rs", 3706, "tokio::test", "#[tokio::test]", "async fn command_center_cursor_tracks_fixed_footer() {");
  ("src/app/agents_overview_tests.rs", 3745, "tokio::test", "#[tokio::test]", "async fn empty_command_center_can_open_resume_picker() {");
  ("src/app/agents_overview_tests.rs", 3768, "tokio::test", "#[tokio::test]", "async fn resuming_active_session_closes_command_center() -> Result<()> {");
  ("src/app/agents_overview_tests.rs", 3803, "tokio::test", "#[tokio::test]", "async fn resume_failure_keeps_command_center_available() {");
  ("src/app/agents_overview_tests.rs", 3818, "tokio::test", "#[tokio::test]", "async fn resume_round_trip_preserves_input_and_dispatches_idle_queue() -> Result<()> {");
  ("src/app/agents_overview_tests.rs", 3823, "tokio::test", "#[tokio::test]", "async fn resume_round_trip_drains_buffered_completion_without_sending_on_other_thread() -> Result<()>");
  ("src/app/agents_overview_tests.rs", 3829, "tokio::test", "#[tokio::test]", "async fn resume_round_trip_keeps_buffered_esc_retry_on_original_thread() -> Result<()> {");
  ("src/app/agents_overview_tests.rs", 3834, "derive", "#[derive(PartialEq, Eq)]", "enum ResumeRoundTrip {");
  ("src/app/agents_overview_tests.rs", 4179, "tokio::test", "#[tokio::test]", "async fn command_center_handles_resume_failure_and_success() -> Result<()> {");
  ("src/app/agents_overview_tests.rs", 4254, "tokio::test", "#[tokio::test]", "async fn command_center_attach_conflict_opens_read_only_and_retries() -> Result<()> {");
  ("src/app/agents_overview_tests.rs", 4496, "tokio::test", "#[tokio::test]", "async fn command_center_refresh_failure_is_inline_and_clears_on_success() -> Result<()> {");
  ("src/app/agents_overview_tests.rs", 4569, "tokio::test", "#[tokio::test]", "async fn command_center_and_chat_share_pending_renames() -> Result<()> {");
  ("src/app/agents_overview_tests.rs", 4654, "tokio::test", "#[tokio::test]", "async fn delayed_rename_error_follows_its_thread() {");
  ("src/app/agents_overview_tests.rs", 4685, "tokio::test", "#[tokio::test]", "async fn command_center_action_failures_remain_visible() -> Result<()> {");
  ("src/app/agents_overview_tests.rs", 4769, "path", "#[path = \"agents_overview_actions_tests.rs\"]", "mod actions;");
  ("src/app/agents_overview_tests.rs", 4772, "tokio::test", "#[tokio::test]", "async fn overview_fork_preserves_an_open_side_conversation() -> Result<()> {");
  ("src/app/agents_overview_tests.rs", 4805, "tokio::test", "#[tokio::test]", "async fn overview_fork_keeps_idle_source_input_queued() -> Result<()> {");
  ("src/app/agents_overview_tests.rs", 4945, "path", "#[path = \"agents_overview_usage_tests.rs\"]", "mod usage;");
  ("src/app/agents_overview_tests.rs", 4948, "tokio::test", "#[tokio::test]", "async fn overview_grouping_persists_across_config_reloads() -> Result<()> {");
  ("src/app/agents_overview_tests.rs", 5030, "tokio::test", "#[tokio::test]", "async fn command_center_new_actions_use_selection_and_leave_metadata_text_alone() {");
  ("src/app/agents_overview_usage_tests.rs", 13, "tokio::test", "#[tokio::test]", "async fn selected_usage_is_cached_and_account_changes_discard_old_results() -> Result<()> {");
  ("src/app/agents_overview_usage_tests.rs", 314, "test", "#[test]", "fn incomplete_billing_groups_do_not_display_partial_token_totals() {");
  ("src/app/app_server_event_targets.rs", 239, "cfg", "#[cfg(test)]", "pub(super) mod tests {");
  ("src/app/app_server_event_targets.rs", 290, "test", "#[test]", "fn warning_notifications_without_threads_are_global() {");
  ("src/app/app_server_event_targets.rs", 302, "test", "#[test]", "fn warning_notifications_route_to_threads_when_thread_id_is_present() {");
  ("src/app/app_server_event_targets.rs", 315, "test", "#[test]", "fn guardian_warning_notifications_route_to_threads() {");
  ("src/app/app_server_event_targets.rs", 328, "test", "#[test]", "fn mcp_startup_notifications_route_to_threads() {");
  ("src/app/app_server_event_targets.rs", 347, "test", "#[test]", "fn mcp_startup_notifications_without_threads_are_app_scoped() {");
  ("src/app/app_server_event_targets.rs", 365, "test", "#[test]", "fn thread_settings_updated_notifications_route_to_threads() {");
  ("src/app/app_server_event_targets.rs", 379, "test", "#[test]", "fn thread_attachment_updated_notifications_route_to_threads() {");
  ("src/app/app_server_requests.rs", 22, "cfg", "#[cfg(test)]", "pub(super) struct AppServerRequestResolution {");
  ("src/app/app_server_requests.rs", 100, "cfg", "#[cfg(test)]", "pub(super) fn clear(&mut self) {");
  ("src/app/app_server_requests.rs", 139, "cfg", "#[cfg(test)]", "pub(super) fn note_server_request(");
  ("src/app/app_server_requests.rs", 267, "cfg", "#[cfg(test)]", "pub(super) fn take_resolution<T>(");
  ("src/app/app_server_requests.rs", 637, "cfg", "#[cfg(test)]", "mod tests {");
  ("src/app/app_server_requests.rs", 672, "test", "#[test]", "fn resolves_exec_approval_through_app_server_request_id() {");
  ("src/app/app_server_requests.rs", 715, "test", "#[test]", "fn colliding_approvals_resolve_only_on_their_own_thread() {");
  ("src/app/app_server_requests.rs", 793, "test", "#[test]", "fn rejects_permissions_with_paths_that_cannot_be_localized() {");
  ("src/app/app_server_requests.rs", 841, "test", "#[test]", "fn resolves_permissions_and_user_input_through_app_server_request_id() {");
  ("src/app/app_server_requests.rs", 987, "test", "#[test]", "fn correlates_mcp_elicitation_server_request_with_resolution() {");
  ("src/app/app_server_requests.rs", 1039, "test", "#[test]", "fn does_not_mark_chatgpt_auth_refresh_as_unsupported() {");
  ("src/app/app_server_requests.rs", 1055, "test", "#[test]", "fn resolves_patch_approval_through_app_server_request_id() {");
  ("src/app/app_server_requests.rs", 1088, "test", "#[test]", "fn resolve_notification_returns_resolved_exec_request() {");
  ("src/app/app_server_requests.rs", 1136, "test", "#[test]", "fn resolve_notification_returns_resolved_mcp_request() {");
  ("src/app/app_server_requests.rs", 1174, "test", "#[test]", "fn resolve_notification_returns_resolved_user_input_request_id() {");
  ("src/app/app_server_requests.rs", 1201, "cfg", "#[cfg(test)]", "mod retained_reply_tests;");
  ("src/app/app_server_requests.rs", 1202, "path", "#[path = \"retained_reply_tests.rs\"]", "mod retained_reply_tests;");
  ("src/app/backend_preferences.rs", 14, "cfg", "#[cfg(test)]", "pub(super) test_cloud_environments: Option<Vec<codex_app_server_client::SavedEnvironment>>,");
  ("src/app/backend_preferences.rs", 35, "cfg", "#[cfg(test)]", "test_cloud_environments: None,");
  ("src/app/backend_preferences.rs", 62, "cfg", "#[cfg(test)]", "if let Some(catalog) = &self.test_cloud_environments {");
  ("src/app/background_requests.rs", 1526, "cfg", "#[cfg(test)]", "mod tests {");
  ("src/app/background_requests.rs", 1538, "tokio::test", "#[tokio::test]", "async fn fetch_thread_usage_uses_app_server_auth_after_persisted_account_changes() {");
  ("src/app/background_requests.rs", 1629, "test", "#[test]", "fn marketplace_add_source_for_request_resolves_relative_local_paths() {");
  ("src/app/background_requests.rs", 1654, "test", "#[test]", "fn hide_cli_only_plugin_marketplaces_removes_openai_bundled() {");
  ("src/app/background_requests.rs", 1688, "test", "#[test]", "fn plugin_location_request_params_select_exactly_one_location() {");
  ("src/app/background_requests.rs", 1708, "test", "#[test]", "fn plugin_remote_section_error_message_adds_concrete_next_steps() {");
  ("src/app/background_requests.rs", 1761, "test", "#[test]", "fn plugin_sharing_disabled_remote_section_error_targets_shared_with_me() {");
  ("src/app/background_requests.rs", 1774, "tokio::test", "#[tokio::test]", "async fn mcp_inventory_omits_thread_id_for_closed_agent_thread() {");
  ("src/app/background_requests.rs", 1794, "test", "#[test]", "fn build_feedback_params_includes_thread_id_and_rollout_path() {");
  ("src/app/background_requests.rs", 1824, "test", "#[test]", "fn build_feedback_params_omits_rollout_path_without_logs() {");
  ("src/app/cloud_environments.rs", 72, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/app/cloud_environments.rs", 73, "path", "#[path = \"cloud_environments_tests.rs\"]", "mod tests;");
  ("src/app/cloud_environments_tests.rs", 1, "cfg", "#![cfg(test)]", "use super::*;");
  ("src/app/cloud_environments_tests.rs", 9, "tokio::test", "#[tokio::test]", "async fn cloud_environment_picker_shows_default_and_saved_choice() {");
  ("src/app/cloud_environments_tests.rs", 49, "tokio::test", "#[tokio::test]", "async fn dismissing_cloud_environment_loading_keeps_the_draft() {");
  ("src/app/cloud_open.rs", 287, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/app/cloud_open.rs", 288, "path", "#[path = \"cloud_open_tests.rs\"]", "mod tests;");
  ("src/app/cloud_open_tests.rs", 1, "cfg", "#![cfg(test)]", "use super::*;");
  ("src/app/cloud_open_tests.rs", 21, "tokio::test", "#[tokio::test]", "async fn cached_history_is_scrollable_and_back_discards_preparation() -> Result<()> {");
  ("src/app/cloud_open_tests.rs", 94, "tokio::test", "#[tokio::test]", "async fn committing_finishes_adoption_even_when_back_arrives() -> Result<()> {");
  ("src/app/cloud_task_reads.rs", 4, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/app/cloud_task_reads.rs", 5, "path", "#[path = \"cloud_task_reads_tests.rs\"]", "mod tests;");
  ("src/app/cloud_task_reads_tests.rs", 18, "tokio::test", "#[tokio::test]", "async fn cloud_task_reads_require_both_a_device_selection_and_a_retained_message()");
  ("src/app/composer_hints.rs", 24, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/app/composer_hints.rs", 25, "path", "#[path = \"composer_hints_tests.rs\"]", "mod tests;");
  ("src/app/composer_hints_tests.rs", 19, "tokio::test", "#[tokio::test]", "async fn usage_notice_preserves_composer_geometry_on_recovery() -> Result<()> {");
  ("src/app/composer_hints_tests.rs", 128, "tokio::test", "#[tokio::test]", "async fn usage_notice_yields_to_interactions_and_blocking_banners() {");
  ("src/app/composer_hints_tests.rs", 179, "tokio::test", "#[tokio::test]", "async fn escape_closes_shortcut_help_before_transcript_backtracking() -> Result<()> {");
  ("src/app/composer_hints_tests.rs", 246, "tokio::test", "#[tokio::test]", "async fn shortcut_guide_yields_modifier_input_after_paste() -> Result<()> {");
  ("src/app/config_panel.rs", 312, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/app/config_panel.rs", 313, "path", "#[path = \"config_panel_tests.rs\"]", "mod tests;");
  ("src/app/config_panel_tests.rs", 27, "tokio::test", "#[tokio::test]", "async fn reasoning_summary_saves_explicit_auto_for_new_chats() -> Result<()> {");
  ("src/app/config_panel_tests.rs", 109, "tokio::test", "#[tokio::test]", "async fn config_toggle_save_uses_host_config_and_applies_live_while_offline() -> Result<()> {");
  ("src/app/config_panel_tests.rs", 229, "tokio::test", "#[tokio::test]", "async fn command_center_auto_close_saves_and_applies_immediately() -> Result<()> {");
  ("src/app/config_panel_tests.rs", 256, "tokio::test", "#[tokio::test]", "async fn mouse_scroll_speed_save_updates_local_settings_and_config_file() -> Result<()> {");
  ("src/app/config_panel_tests.rs", 285, "tokio::test", "#[tokio::test]", "async fn effects_editor_refresh_preserves_pending_toggles() -> Result<()> {");
  ("src/app/config_panel_tests.rs", 321, "tokio::test", "#[tokio::test]", "async fn effects_editor_preserves_pending_stars_while_disabled() -> Result<()> {");
  ("src/app/config_panel_tests.rs", 371, "tokio::test", "#[tokio::test]", "async fn effects_editor_reset_clears_pending_toggle_state() -> Result<()> {");
  ("src/app/config_panel_tests.rs", 403, "tokio::test", "#[tokio::test(start_paused = true)]", "async fn notification_test_delay_rejects_cancelled_and_rescheduled_timers() -> Result<()> {");
  ("src/app/config_persistence.rs", 9, "cfg", "#[cfg(test)]", "use codex_config::ConfigLayerSource;");
  ("src/app/config_persistence.rs", 112, "cfg", "#[cfg(test)]", "pub(super) async fn rebuild_config_for_permission_profile(");
  ("src/app/config_persistence.rs", 137, "cfg", "#[cfg(test)]", "pub(super) async fn apply_permission_profile_selection(");
  ("src/app/config_persistence.rs", 1204, "cfg", "#[cfg(test)]", "pub(super) fn resume_model_settings(");
  ("src/app/config_persistence.rs", 1217, "cfg", "#[cfg(test)]", "pub(super) fn sync_tui_pet_selection(&mut self, pet: String) {");
  ("src/app/config_persistence.rs", 1479, "cfg", "#[cfg(test)]", "mod tests {");
  ("src/app/config_persistence.rs", 1497, "tokio::test", "#[tokio::test]", "async fn update_reasoning_effort_updates_collaboration_mode() {");
  ("src/app/config_persistence.rs", 1515, "tokio::test", "#[tokio::test]", "async fn conversation_reasoning_uses_compatible_default_for_new_threads() {");
  ("src/app/config_persistence.rs", 1551, "tokio::test", "#[tokio::test]", "async fn conversation_reasoning_keeps_previous_default_for_ultra_only_model() {");
  ("src/app/config_persistence.rs", 1593, "tokio::test", "#[tokio::test]", "async fn conversation_reasoning_updates_active_plan_without_changing_plan_default() {");
  ("src/app/config_persistence.rs", 1637, "tokio::test", "#[tokio::test]", "async fn leaving_conversation_ultra_in_default_clears_the_ephemeral_plan_effort() {");
  ("src/app/config_persistence.rs", 1662, "tokio::test", "#[tokio::test]", "async fn leaving_conversation_ultra_in_plan_clears_the_ephemeral_default_effort() {");
  ("src/app/config_persistence.rs", 1689, "tokio::test", "#[tokio::test]", "async fn resume_model_settings_preserves_only_explicit_model_overrides() {");
  ("src/app/config_persistence.rs", 1810, "tokio::test", "#[tokio::test]", "async fn refresh_in_memory_config_from_disk_loads_latest_apps_state() -> Result<()> {");
  ("src/app/config_persistence.rs", 1851, "tokio::test", "#[tokio::test]", "async fn refresh_in_memory_config_from_disk_keeps_cloud_requirements_for_thread_transitions()");
  ("src/app/config_persistence.rs", 1909, "tokio::test", "#[tokio::test]", "async fn new_session_and_config_rebuilds_keep_the_live_application_network_policy() -> Result<()>");
  ("src/app/config_persistence.rs", 1981, "tokio::test", "#[tokio::test]", "async fn refresh_in_memory_config_from_disk_best_effort_keeps_current_config_on_error()");
  ("src/app/config_persistence.rs", 1997, "tokio::test", "#[tokio::test]", "async fn refresh_in_memory_config_from_disk_uses_active_chat_widget_cwd() -> Result<()> {");
  ("src/app/config_persistence.rs", 2070, "tokio::test", "#[tokio::test]", "async fn refresh_in_memory_config_from_disk_updates_live_widget_preferences() -> Result<()> {");
  ("src/app/config_persistence.rs", 2111, "tokio::test", "#[tokio::test]", "async fn overridden_disabled_guardian_does_not_apply_auto_review_companions() -> Result<()> {");
  ("src/app/config_persistence.rs", 2151, "tokio::test", "#[tokio::test]", "async fn new_thread_keeps_live_settings_after_failed_reload() -> Result<()> {");
  ("src/app/config_persistence.rs", 2170, "tokio::test", "#[tokio::test]", "async fn rebuild_config_for_resume_or_fallback_uses_current_config_on_same_cwd_error()");
  ("src/app/config_persistence.rs", 2192, "tokio::test", "#[tokio::test]", "async fn rebuild_config_for_resume_or_fallback_errors_when_cwd_changes() -> Result<()> {");
  ("src/app/config_persistence.rs", 2213, "tokio::test", "#[tokio::test]", "async fn sync_tui_theme_selection_updates_chat_widget_config_copy() {");
  ("src/app/config_persistence.rs", 2230, "tokio::test", "#[tokio::test]", "async fn replacement_preserves_live_local_settings_and_server_auth_requirement() -> Result<()> {");
  ("src/app/config_persistence.rs", 2258, "tokio::test", "#[tokio::test]", "async fn sync_tui_pet_selection_updates_chat_widget_config_copy() {");
  ("src/app/config_persistence.rs", 2271, "tokio::test", "#[tokio::test]", "async fn sync_tui_pet_disabled_updates_chat_widget_config_copy() {");
  ("src/app/connector_mentions.rs", 153, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/app/connector_mentions.rs", 154, "path", "#[path = \"connector_mentions_tests.rs\"]", "mod tests;");
  ("src/app/connector_mentions_tests.rs", 12, "derive", "#[derive(Clone, Copy, PartialEq, Eq)]", "enum MockResponses {");
  ("src/app/connector_mentions_tests.rs", 137, "tokio::test", "#[tokio::test]", "async fn installed_connector_mentions_read_callable_apps_in_bounded_thread_scoped_batches()");
  ("src/app/connector_mentions_tests.rs", 157, "tokio::test", "#[tokio::test]", "async fn installed_connector_mentions_fall_back_for_legacy_app_servers() -> Result<()> {");
  ("src/app/daemon_menu.rs", 217, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/app/daemon_menu.rs", 218, "path", "#[path = \"daemon_menu_tests.rs\"]", "mod tests;");
  ("src/app/daemon_menu_tests.rs", 9, "tokio::test", "#[tokio::test]", "async fn daemon_version_notice_preserves_manual_update_guidance() {");
  ("src/app/daemon_menu_tests.rs", 65, "tokio::test", "#[tokio::test]", "async fn daemon_menu_is_read_only_and_confirmation_can_cancel_or_handoff() {");
  ("src/app/daemon_menu_tests.rs", 296, "tokio::test", "#[tokio::test]", "async fn unavailable_daemon_menu_offers_guidance_without_update_actions() {");
  ("src/app/daemon_menu_tests.rs", 325, "tokio::test", "#[tokio::test]", "async fn managed_policy_removes_daemon_update_actions() {");
  ("src/app/dots/automation_tests.rs", 1, "cfg", "#![cfg(test)]", "use super::directory_tests::next_directory_event;");
  ("src/app/dots/automation_tests.rs", 43, "test", "#[test]", "fn untrusted_widget_does_not_discard_sibling_attachments() {");
  ("src/app/dots/automation_tests.rs", 99, "tokio::test", "#[tokio::test]", "async fn automation_labels_follow_the_room_and_refresh_both_views() -> Result<()> {");
  ("src/app/dots/automation_tests.rs", 252, "tokio::test", "#[tokio::test]", "async fn an_embedded_task_can_supply_a_quote_without_fetching_the_parent() -> Result<()> {");
  ("src/app/dots/automation_tests.rs", 294, "tokio::test", "#[tokio::test]", "async fn a_late_card_keeps_room_order_and_the_visible_read_target() -> Result<()> {");
  ("src/app/dots/automation_tests.rs", 341, "tokio::test", "#[tokio::test]", "async fn saved_task_replies_survive_reopening_without_replaying_a_send() -> Result<()> {");
  ("src/app/dots/automation_tests.rs", 425, "tokio::test", "#[tokio::test]", "async fn an_embedded_deletion_revokes_an_off_page_task_reply() -> Result<()> {");
  ("src/app/dots/directory_tests.rs", 1, "cfg", "#![cfg(test)]", "use super::tests::finish_dot_open;");
  ("src/app/dots/directory_tests.rs", 47, "tokio::test", "#[tokio::test]", "async fn rapid_opt_in_keeps_the_open_room_live_on_escape() -> Result<()> {");
  ("src/app/dots/directory_tests.rs", 75, "tokio::test", "#[tokio::test]", "async fn opting_out_of_an_active_dot_keeps_the_unsent_draft() -> Result<()> {");
  ("src/app/dots/directory_tests.rs", 137, "tokio::test", "#[tokio::test]", "async fn changing_login_after_a_cached_open_cannot_restore_the_previous_draft() -> Result<()> {");
  ("src/app/dots/directory_tests.rs", 191, "tokio::test", "#[tokio::test]", "async fn visible_directory_refreshes_after_account_switch_in_either_event_order() -> Result<()> {");
  ("src/app/dots/directory_tests.rs", 346, "tokio::test", "#[tokio::test]", "async fn selecting_a_parked_dot_keeps_the_sidebar_open_by_default() -> Result<()> {");
  ("src/app/dots/directory_tests.rs", 369, "tokio::test", "#[tokio::test]", "async fn cycling_to_a_parked_dot_keeps_a_later_command_center_open() -> Result<()> {");
  ("src/app/dots/directory_tests.rs", 390, "tokio::test", "#[tokio::test]", "async fn a_pending_dot_cannot_dismiss_a_reopened_command_center() -> Result<()> {");
  ("src/app/dots/directory_tests.rs", 420, "tokio::test", "#[tokio::test]", "async fn queued_cached_dot_open_survives_personal_token_rotation() -> Result<()> {");
  ("src/app/dots/directory_tests.rs", 425, "tokio::test", "#[tokio::test]", "async fn queued_dot_directory_survives_personal_token_rotation() -> Result<()> {");
  ("src/app/dots/directory_tests.rs", 477, "tokio::test", "#[tokio::test]", "async fn parked_dot_requires_fresh_access_after_opt_in() -> Result<()> {");
  ("src/app/dots/directory_tests.rs", 525, "tokio::test", "#[tokio::test]", "async fn interrupted_cached_presentation_leaves_safely_on_escape_or_denial() -> Result<()> {");
  ("src/app/dots/directory_tests.rs", 569, "tokio::test", "#[tokio::test]", "async fn embedded_shared_dot_open_preserves_dock_until_success() -> Result<()> {");
  ("src/app/dots/directory_tests.rs", 708, "tokio::test", "#[tokio::test]", "async fn paged_discovery_lists_shared_dots_without_opening_their_rooms() -> Result<()> {");
  ("src/app/dots/history.rs", 8, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/app/dots/history.rs", 9, "path", "#[path = \"history_tests.rs\"]", "mod tests;");
  ("src/app/dots/history_tests.rs", 1, "cfg", "#![cfg(test)]", "use super::messages_with_receipt;");
  ("src/app/dots/history_tests.rs", 9, "test", "#[test]", "fn receipt_tracks_the_latest_outgoing_message() {");
  ("src/app/dots/images.rs", 358, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/app/dots/images.rs", 359, "path", "#[path = \"images_tests.rs\"]", "mod tests;");
  ("src/app/dots/images_tests.rs", 1, "cfg", "#![cfg(test)]", "use super::super::tests::connect_fixture_dot;");
  ("src/app/dots/images_tests.rs", 7, "tokio::test", "#[tokio::test]", "async fn a_late_download_failure_cannot_erase_a_recovered_upload() -> Result<()> {");
  ("src/app/dots/mod.rs", 4, "cfg", "#[cfg(test)]", "mod automation_tests;");
  ("src/app/dots/mod.rs", 5, "path", "#[path = \"automation_tests.rs\"]", "mod automation_tests;");
  ("src/app/dots/mod.rs", 8, "cfg", "#[cfg(test)]", "mod directory_tests;");
  ("src/app/dots/mod.rs", 9, "path", "#[path = \"directory_tests.rs\"]", "mod directory_tests;");
  ("src/app/dots/mod.rs", 1027, "cfg", "#[cfg(test)]", "mod reply_tests;");
  ("src/app/dots/mod.rs", 1028, "path", "#[path = \"reply_tests.rs\"]", "mod reply_tests;");
  ("src/app/dots/mod.rs", 1030, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/app/dots/mod.rs", 1031, "path", "#[path = \"reader_tests.rs\"]", "mod tests;");
  ("src/app/dots/mod.rs", 1033, "cfg", "#[cfg(test)]", "pub(crate) use tests::connect_with_stable_fixture_login;");
  ("src/app/dots/reader_tests.rs", 1, "cfg", "#![cfg(test)]", "use super::directory_tests::next_directory_event;");
  ("src/app/dots/reader_tests.rs", 29, "tokio::test", "#[tokio::test]", "async fn looking_up_new_dot_tasks_does_not_postpone_refreshing_known_tasks() -> Result<()> {");
  ("src/app/dots/reader_tests.rs", 99, "tokio::test", "#[tokio::test]", "async fn closing_dot_cancels_task_status_lookups() -> Result<()> {");
  ("src/app/dots/reader_tests.rs", 138, "tokio::test", "#[tokio::test]", "async fn dot_reader_searches_and_jumps_to_a_reply_outside_room_history() -> Result<()> {");
  ("src/app/dots/reader_tests.rs", 294, "tokio::test", "#[tokio::test]", "async fn dot_reply_read_login_change_forgets_visible_and_parked_rooms() -> Result<()> {");
  ("src/app/dots/reader_tests.rs", 386, "tokio::test", "#[tokio::test]", "async fn dot_reply_history_404_rechecks_room_access_before_revoking() -> Result<()> {");
  ("src/app/dots/reader_tests.rs", 521, "tokio::test", "#[tokio::test]", "async fn dot_reply_panel_keeps_room_and_draft_through_repeated_visits() -> Result<()> {");
  ("src/app/dots/reader_tests.rs", 744, "tokio::test", "#[tokio::test]", "async fn dot_replies_reader_renders_history_and_original_message_states() -> Result<()> {");
  ("src/app/dots/reader_tests.rs", 851, "tokio::test", "#[tokio::test]", "async fn pending_dot_open_respects_escape_and_account_changes() -> Result<()> {");
  ("src/app/dots/reader_tests.rs", 912, "test", "#[test]", "fn dot_header_sanitizes_display_and_copy_text() {");
  ("src/app/dots/reader_tests.rs", 925, "tokio::test", "#[tokio::test]", "async fn dot_reconnect_targets_parked_coding_thread() -> Result<()> {");
  ("src/app/dots/reader_tests.rs", 952, "tokio::test", "#[tokio::test]", "async fn ctrl_slash_cycles_through_docked_agents_and_recovers_from_dot_open_failure() -> Result<()>");
  ("src/app/dots/reader_tests.rs", 1173, "tokio::test", "#[tokio::test]", "async fn deleted_dot_message_on_an_older_page_does_not_survive_reopening() -> Result<()> {");
  ("src/app/dots/reader_tests.rs", 1654, "tokio::test", "#[tokio::test]", "async fn dot_open_drains_coding_output_and_pages_into_pager_selection() -> Result<()> {");
  ("src/app/dots/reader_tests.rs", 1788, "tokio::test", "#[tokio::test]", "async fn dot_reply_quotes_follow_parent_visibility_and_confirmed_removal() -> Result<()> {");
  ("src/app/dots/reader_tests.rs", 1905, "tokio::test", "#[tokio::test]", "async fn identical_failed_dot_sends_restore_one_draft_and_request_id_at_a_time() -> Result<()> {");
  ("src/app/dots/reader_tests.rs", 1983, "tokio::test", "#[tokio::test]", "async fn delayed_dot_confirmation_only_clears_the_original_draft() -> Result<()> {");
  ("src/app/dots/reader_tests.rs", 2148, "tokio::test", "#[tokio::test]", "async fn submitted_dot_text_survives_switching_before_dispatch_and_failed_retry() -> Result<()> {");
  ("src/app/dots/reader_tests.rs", 2399, "tokio::test", "#[tokio::test]", "async fn identical_dot_sends_keep_distinct_ids_when_close_races_dispatch() -> Result<()> {");
  ("src/app/dots/reader_tests.rs", 2464, "tokio::test", "#[tokio::test]", "async fn queued_dot_send_rechecks_account_after_waiting() -> Result<()> {");
  ("src/app/dots/reader_tests.rs", 2533, "tokio::test", "#[tokio::test]", "async fn live_dot_messages_render_before_history_and_reconcile_both_send_orders() -> Result<()> {");
  ("src/app/dots/reader_tests.rs", 2627, "tokio::test", "#[tokio::test]", "async fn dot_receipt_update_keeps_indexed_cells_correct_after_history_insertion() -> Result<()> {");
  ("src/app/dots/reader_tests.rs", 2701, "tokio::test", "#[tokio::test]", "async fn dot_status_stays_by_the_draft_and_background_updates_stay_out_of_history() -> Result<()> {");
  ("src/app/dots/reader_tests.rs", 2880, "tokio::test", "#[tokio::test]", "async fn dot_reaction_survives_an_older_read_until_a_fresh_read_reconciles_it() -> Result<()> {");
  ("src/app/dots/reader_tests.rs", 3062, "tokio::test", "#[tokio::test]", "async fn only_visible_room_files_request_a_preview_and_stale_results_are_ignored() -> Result<()> {");
  ("src/app/dots/reader_tests.rs", 3278, "tokio::test", "#[tokio::test]", "async fn reconnect_retains_the_publication_identity_of_a_replaced_image() -> Result<()> {");
  ("src/app/dots/replies_tests.rs", 1, "cfg", "#![cfg(test)]", "use super::*;");
  ("src/app/dots/replies_tests.rs", 8, "test", "#[test]", "fn reply_refresh_reaches_a_displaced_message_after_a_gap_or_cursor_expiry() -> Result<()> {");
  ("src/app/dots/reply_history.rs", 13, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/app/dots/reply_history.rs", 14, "path", "#[path = \"replies_tests.rs\"]", "mod tests;");
  ("src/app/dots/reply_tests.rs", 1, "cfg", "#![cfg(test)]", "use super::tests::connect_fixture_dot;");
  ("src/app/dots/reply_tests.rs", 54, "tokio::test", "#[tokio::test]", "async fn conversation_only_returns_from_dot_navigation_without_typing_a_held_key() -> Result<()> {");
  ("src/app/dots/reply_tests.rs", 114, "tokio::test", "#[tokio::test]", "async fn a_draw_during_an_edit_keeps_copy_and_reply_on_the_focused_message() -> Result<()> {");
  ("src/app/dots/reply_tests.rs", 175, "tokio::test", "#[tokio::test]", "async fn nested_quote_refreshes_when_only_its_child_is_loaded() -> Result<()> {");
  ("src/app/dots/reply_tests.rs", 231, "tokio::test", "#[tokio::test]", "async fn uninterrupted_dot_replies_keep_the_exchange_accessible() -> Result<()> {");
  ("src/app/dots/reply_tests.rs", 396, "tokio::test", "#[tokio::test]", "async fn hidden_dot_rows_stay_out_of_replies_and_read_targets() -> Result<()> {");
  ("src/app/dots/reply_tests.rs", 447, "tokio::test", "#[tokio::test]", "async fn opened_reply_stays_selected_after_scrolling_into_the_panel() -> Result<()> {");
  ("src/app/dots/reply_tests.rs", 530, "tokio::test", "#[tokio::test]", "async fn replies_composer_copies_a_dragged_selection_on_explicit_request() -> Result<()> {");
  ("src/app/dots/reply_tests.rs", 581, "tokio::test", "#[tokio::test]", "async fn editing_replies_in_a_short_terminal_hides_room_thumbnails() -> Result<()> {");
  ("src/app/dots/reply_tests.rs", 614, "tokio::test", "#[tokio::test]", "async fn sixel_geometry_changes_keep_dot_find_in_place_and_the_draft_intact() -> Result<()> {");
  ("src/app/dots/reply_tests.rs", 684, "tokio::test", "#[tokio::test]", "async fn replies_keep_quotes_to_earlier_replies_but_not_the_root() -> Result<()> {");
  ("src/app/dots/reply_tests.rs", 801, "tokio::test", "#[tokio::test]", "async fn consecutive_escape_returns_from_inline_replies_and_room_reader() -> Result<()> {");
  ("src/app/dots/reply_tests.rs", 826, "tokio::test", "#[tokio::test]", "async fn returning_from_replies_preserves_the_accepted_find_hit() -> Result<()> {");
  ("src/app/dots/reply_tests.rs", 853, "tokio::test", "#[tokio::test]", "async fn enter_on_the_original_in_replies_keeps_the_reader_and_hints() -> Result<()> {");
  ("src/app/dots/sending.rs", 345, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/app/dots/sending.rs", 346, "path", "#[path = \"sending_tests.rs\"]", "mod tests;");
  ("src/app/dots/sending_tests.rs", 1, "cfg", "#![cfg(test)]", "use super::SendQueue;");
  ("src/app/dots/sending_tests.rs", 7, "tokio::test", "#[tokio::test]", "async fn ready_correction_waits_for_original_but_another_room_does_not() {");
  ("src/app/dynamic_tool_tasks.rs", 140, "cfg", "#[cfg(test)]", "if self.backend_event_generations.is_empty() {");
  ("src/app/empty_state_animation_tests.rs", 39, "tokio::test", "#[tokio::test]", "async fn fresh_logo_returns_only_to_the_ordinary_composer() -> Result<()> {");
  ("src/app/empty_state_animation_tests.rs", 90, "tokio::test", "#[tokio::test]", "async fn non_startup_history_dismisses_logo_until_a_new_thread() -> Result<()> {");
  ("src/app/empty_state_animation_tests.rs", 178, "tokio::test", "#[tokio::test]", "async fn empty_state_animation_preserves_header_cursor_and_footer() -> Result<()> {");
  ("src/app/empty_state_animation_tests.rs", 249, "tokio::test", "#[tokio::test]", "async fn submitting_a_draft_dismisses_logo_even_after_clear() -> Result<()> {");
  ("src/app/empty_state_animation_tests.rs", 290, "tokio::test", "#[tokio::test]", "async fn empty_state_animation_survives_plain_transcript_clicks() -> Result<()> {");
  ("src/app/experimental_features.rs", 117, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/app/experimental_features.rs", 118, "path", "#[path = \"experimental_features_tests.rs\"]", "mod tests;");
  ("src/app/experimental_features_tests.rs", 48, "tokio::test", "#[tokio::test]", "async fn experimental_features_use_selected_server_profile_and_preserve_task_settings() -> Result<()>");
  ("src/app/experimental_features_tests.rs", 164, "tokio::test", "#[tokio::test]", "async fn statusline_honors_server_requirements_over_conflicting_settings() -> Result<()> {");
  ("src/app/experimental_features_tests.rs", 203, "tokio::test", "#[tokio::test]", "async fn statusline_distinguishes_managed_config_from_an_identical_user_setting() -> Result<()> {");
  ("src/app/experimental_features_tests.rs", 231, "tokio::test", "#[tokio::test]", "async fn statusline_uses_the_startup_flag_until_restart() -> Result<()> {");
  ("src/app/history_completion.rs", 46, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/app/history_completion.rs", 47, "path", "#[path = \"history_completion_tests.rs\"]", "mod tests;");
  ("src/app/history_completion_tests.rs", 3, "cfg", "#![cfg(test)]", "use super::*;");
  ("src/app/history_completion_tests.rs", 41, "test", "#[test]", "fn split_turn_only_completes_on_the_page_with_its_last_item() {");
  ("src/app/history_completion_tests.rs", 58, "test", "#[test]", "fn multiple_turns_keep_item_groups_and_completion_order() {");
  ("src/app/history_completion_tests.rs", 79, "test", "#[test]", "fn itemless_interruptions_keep_their_position_on_the_owning_page() {");
  ("src/app/history_pagination.rs", 700, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/app/history_pagination.rs", 701, "path", "#[path = \"history_pagination_tests.rs\"]", "mod tests;");
  ("src/app/history_pagination_tests.rs", 38, "test", "#[test]", "fn overlapping_history_keeps_live_turn_state_and_newer_items() {");
  ("src/app/history_pagination_tests.rs", 69, "tokio::test", "#[tokio::test]", "async fn owned_paged_yank_only_copies_for_the_focused_thread() -> Result<()> {");
  ("src/app/history_pagination_tests.rs", 119, "tokio::test", "#[tokio::test]", "async fn fork_lineage_stays_before_repeated_older_history_pages() {");
  ("src/app/history_pagination_tests.rs", 158, "test", "#[test]", "fn repeated_prompt_matching_removes_only_the_hidden_occurrence() {");
  ("src/app/history_pagination_tests.rs", 170, "tokio::test", "#[tokio::test]", "async fn resume_places_interruption_before_searches_split_across_pages() {");
  ("src/app/history_pagination_tests.rs", 230, "tokio::test", "#[tokio::test]", "async fn generated_image_from_an_older_page_follows_its_answer() {");
  ("src/app/history_pagination_tests.rs", 315, "tokio::test", "#[tokio::test]", "async fn hidden_last_item_keeps_turn_groups_and_completion_boundaries() {");
  ("src/app/history_pagination_tests.rs", 420, "tokio::test", "#[tokio::test]", "async fn browsing_waits_for_a_prompt_outside_the_initial_history_window() -> Result<()> {");
  ("src/app/history_ui.rs", 367, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/app/history_ui.rs", 368, "path", "#[path = \"history_ui_tests.rs\"]", "mod tests;");
  ("src/app/history_ui_tests.rs", 10, "test", "#[test]", "fn desktop_thread_opened_history_snapshot() {");
  ("src/app/history_ui_tests.rs", 20, "test", "#[test]", "fn desktop_thread_open_error_history_snapshot() {");
  ("src/app/history_ui_tests.rs", 36, "tokio::test", "#[tokio::test]", "async fn viewed_image_links_follow_workspace_locality() -> Result<()> {");
  ("src/app/history_ui_tests.rs", 76, "tokio::test", "#[tokio::test]", "async fn owned_clear_resets_navigation_and_retains_one_fresh_header() -> Result<()> {");
  ("src/app/input.rs", 1093, "cfg", "#[cfg(test)]", "mod ownership_tests;");
  ("src/app/input.rs", 1094, "path", "#[path = \"input_ownership_tests.rs\"]", "mod ownership_tests;");
  ("src/app/input.rs", 1097, "cfg", "#[cfg(test)]", "mod tests {");
  ("src/app/input.rs", 1101, "tokio::test", "#[tokio::test]", "async fn app_keymap_shortcuts_are_disabled_while_keymap_view_is_active() {");
  ("src/app/input_ownership_tests.rs", 6, "tokio::test", "#[tokio::test]", "async fn selection_copy_cancels_a_pending_find_editor_chord() -> Result<()> {");
  ("src/app/input_ownership_tests.rs", 58, "tokio::test", "#[tokio::test]", "async fn keypress_inspector_distinguishes_ctrl_alt_c_from_ctrl_c() -> Result<()> {");
  ("src/app/loaded_threads.rs", 124, "cfg", "#[cfg(test)]", "mod tests {");
  ("src/app/loaded_threads.rs", 194, "test", "#[test]", "fn finds_loaded_subagent_tree_for_primary_thread() {");
  ("src/app/model_welcome.rs", 6, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/app/model_welcome.rs", 7, "path", "#[path = \"model_welcome_tests.rs\"]", "mod tests;");
  ("src/app/model_welcome.rs", 25, "cfg", "#[cfg(test)]", "now: Option<i64>,");
  ("src/app/model_welcome.rs", 30, "cfg_attr", "#[cfg_attr(test, derive(Clone))]", "pub(crate) struct ModelWelcome {");
  ("src/app/model_welcome.rs", 44, "cfg_attr", "#[cfg_attr(test, derive(Clone))]", "struct Trial {");
  ("src/app/model_welcome.rs", 157, "cfg", "#[cfg(test)]", "let now = self.model_offers.now.unwrap_or(now);");
  ("src/app/model_welcome_tests.rs", 1, "cfg", "#![cfg(test)]", "//! Exercise both introductions through the ordinary conversation layout and input paths.");
  ("src/app/model_welcome_tests.rs", 20, "test", "#[test]", "fn blossom_dots_arrive_before_the_star_stops() {");
  ("src/app/model_welcome_tests.rs", 74, "test", "#[test]", "fn settled_welcome_keeps_a_few_lights_moving_even_with_a_draft() {");
  ("src/app/model_welcome_tests.rs", 116, "test", "#[test]", "fn intro_retires_on_a_successor_or_at_midnight_pacific() {");
  ("src/app/model_welcome_tests.rs", 136, "test", "#[test]", "fn offers_respect_version_family_and_supported_efforts() {");
  ("src/app/model_welcome_tests.rs", 161, "tokio::test", "#[tokio::test]", "async fn fresh_and_resumed_trials_only_accept_a_visible_action() -> Result<()> {");
  ("src/app/model_welcome_tests.rs", 495, "tokio::test", "#[tokio::test]", "async fn new_threads_follow_access_and_preserve_deliberate_choices() -> Result<()> {");
  ("src/app/model_welcome_tests.rs", 604, "tokio::test", "#[tokio::test]", "async fn restored_threads_preserve_effort_and_require_enterprise_opt_in() -> Result<()> {");
  ("src/app/native_history.rs", 213, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/app/native_history.rs", 214, "path", "#[path = \"native_history_tests.rs\"]", "mod tests;");
  ("src/app/native_history_tests.rs", 8, "tokio::test", "#[tokio::test]", "async fn quota_warnings_are_emitted_once_and_survive_native_replay() -> Result<()> {");
  ("src/app/native_history_tests.rs", 48, "tokio::test", "#[tokio::test]", "async fn mcp_tool_call_progress_stays_visible_above_the_active_command() -> Result<()> {");
  ("src/app/native_history_tests.rs", 103, "tokio::test", "#[tokio::test]", "async fn settled_tool_precedes_queued_output_and_is_not_emitted_twice() -> Result<()> {");
  ("src/app/owned_transcript.rs", 25, "cfg", "#[cfg(test)]", "use crate::history_cell::HistoryRenderMode;");
  ("src/app/owned_transcript.rs", 1934, "cfg", "#[cfg(test)]", "pub(super) mod tests;");
  ("src/app/owned_transcript.rs", 1935, "path", "#[path = \"owned_transcript_tests.rs\"]", "pub(super) mod tests;");
  ("src/app/owned_transcript.rs", 1938, "cfg", "#[cfg(test)]", "mod empty_state_animation_tests;");
  ("src/app/owned_transcript.rs", 1939, "path", "#[path = \"empty_state_animation_tests.rs\"]", "mod empty_state_animation_tests;");
  ("src/app/owned_transcript.rs", 1942, "cfg", "#[cfg(test)]", "mod input_tests;");
  ("src/app/owned_transcript.rs", 1943, "path", "#[path = \"owned_transcript_input_tests.rs\"]", "mod input_tests;");
  ("src/app/owned_transcript.rs", 1946, "cfg", "#[cfg(test)]", "mod warning_notice_tests;");
  ("src/app/owned_transcript.rs", 1947, "path", "#[path = \"warning_notice_tests.rs\"]", "mod warning_notice_tests;");
  ("src/app/owned_transcript.rs", 1950, "cfg", "#[cfg(test)]", "mod follow_tests;");
  ("src/app/owned_transcript.rs", 1951, "path", "#[path = \"owned_transcript_follow_tests.rs\"]", "mod follow_tests;");
  ("src/app/owned_transcript_browsing_tests.rs", 10, "tokio::test", "#[tokio::test]", "async fn provider_error_escape_opens_resume_picker() -> Result<()> {");
  ("src/app/owned_transcript_browsing_tests.rs", 87, "tokio::test", "#[tokio::test]", "async fn escape_restores_reading_origin_after_details_navigation_and_resize() -> Result<()> {");
  ("src/app/owned_transcript_browsing_tests.rs", 165, "tokio::test", "#[tokio::test]", "async fn browsing_search_and_selection_consume_escape_before_mode_exit() -> Result<()> {");
  ("src/app/owned_transcript_browsing_tests.rs", 220, "tokio::test", "#[tokio::test]", "async fn browsing_footer_adapts_to_width() -> Result<()> {");
  ("src/app/owned_transcript_browsing_tests.rs", 283, "tokio::test", "#[tokio::test]", "async fn inline_browsing_is_compact_and_escape_restores_the_existing_overlay() -> Result<()> {");
  ("src/app/owned_transcript_browsing_tests.rs", 320, "tokio::test", "#[tokio::test]", "async fn browsing_details_use_the_remapped_chord_without_cancelling_preview() -> Result<()> {");
  ("src/app/owned_transcript_browsing_tests.rs", 429, "tokio::test", "#[tokio::test]", "async fn browsing_requires_fresh_escape_presses_and_ignores_confirmation_repeats() -> Result<()> {");
  ("src/app/owned_transcript_browsing_tests.rs", 552, "tokio::test", "#[tokio::test]", "async fn browsing_arrows_and_vim_keys_navigate_without_editing_the_draft() -> Result<()> {");
  ("src/app/owned_transcript_follow_tests.rs", 10, "tokio::test", "#[tokio::test]", "async fn follow_control_click_preserves_draft_caret_and_composer_geometry() -> Result<()> {");
  ("src/app/owned_transcript_input_tests.rs", 66, "tokio::test", "#[tokio::test]", "async fn configured_ctrl_space_submit_wins_over_transcript_selection() -> Result<()> {");
  ("src/app/owned_transcript_input_tests.rs", 136, "tokio::test", "#[tokio::test]", "async fn markdown_shortcut_respects_remapped_find_and_explicit_chords() -> Result<()> {");
  ("src/app/owned_transcript_input_tests.rs", 198, "tokio::test", "#[tokio::test]", "async fn default_page_up_still_scrolls_the_transcript() -> Result<()> {");
  ("src/app/owned_transcript_input_tests.rs", 297, "tokio::test", "#[tokio::test]", "async fn plan_menu_allows_transcript_wheel_scrolling_and_keeps_keyboard_ownership() -> Result<()> {");
  ("src/app/owned_transcript_input_tests.rs", 396, "tokio::test", "#[tokio::test]", "async fn plan_menu_allows_transcript_selection_and_copy_but_respects_popup_bounds() -> Result<()> {");
  ("src/app/owned_transcript_input_tests.rs", 512, "tokio::test", "#[tokio::test]", "async fn empty_enter_returns_to_latest_with_contextual_hints() -> Result<()> {");
  ("src/app/owned_transcript_input_tests.rs", 612, "tokio::test", "#[tokio::test]", "async fn submitting_a_draft_from_history_queues_once_and_follows_immediately() -> Result<()> {");
  ("src/app/owned_transcript_input_tests.rs", 653, "tokio::test", "#[tokio::test]", "async fn enter_preserves_search_backtrack_and_modal_ownership_while_scrolled() -> Result<()> {");
  ("src/app/owned_transcript_input_tests.rs", 745, "tokio::test", "#[tokio::test]", "async fn escape_returns_to_latest_without_changing_the_composer_draft() -> Result<()> {");
  ("src/app/owned_transcript_input_tests.rs", 817, "tokio::test", "#[tokio::test]", "async fn raw_multiline_paste_defers_rendering_and_submits_once() -> Result<()> {");
  ("src/app/owned_transcript_input_tests.rs", 855, "cfg", "#[cfg(windows)]", "let modifiers = match ch {");
  ("src/app/owned_transcript_input_tests.rs", 861, "cfg", "#[cfg(not(windows))]", "let modifiers = KeyModifiers::NONE;");
  ("src/app/owned_transcript_input_tests.rs", 900, "tokio::test", "#[tokio::test]", "async fn slash_popup_paints_pending_text_and_selection_together() -> Result<()> {");
  ("src/app/owned_transcript_input_tests.rs", 938, "tokio::test", "#[tokio::test]", "async fn external_editor_waits_for_pending_character_before_handoff() -> Result<()> {");
  ("src/app/owned_transcript_input_tests.rs", 970, "tokio::test", "#[tokio::test]", "async fn accepted_find_defers_paste_rendering_but_keeps_enter() -> Result<()> {");
  ("src/app/owned_transcript_input_tests.rs", 1034, "tokio::test", "#[tokio::test]", "async fn composer_paste_releases_selection_and_retains_normal_cursor_movement() -> Result<()> {");
  ("src/app/owned_transcript_input_tests.rs", 1082, "tokio::test", "#[tokio::test]", "async fn modified_arrows_and_editor_chords_resume_composer_movement() -> Result<()> {");
  ("src/app/owned_transcript_tests.rs", 82, "tokio::test", "#[tokio::test]", "async fn terminal_file_links_require_current_local_thread_metadata() {");
  ("src/app/owned_transcript_tests.rs", 112, "tokio::test", "#[tokio::test]", "async fn terminal_file_links_recover_on_live_settings_without_recovering_history() -> Result<()> {");
  ("src/app/owned_transcript_tests.rs", 173, "tokio::test", "#[tokio::test]", "async fn external_writer_escape_returns_to_command_center_without_editing() -> Result<()> {");
  ("src/app/owned_transcript_tests.rs", 248, "tokio::test", "#[tokio::test]", "async fn list_spacing_completion_preserves_the_scrolled_reader() -> Result<()> {");
  ("src/app/owned_transcript_tests.rs", 292, "tokio::test", "#[tokio::test]", "async fn older_page_loading_uses_the_status_row_without_moving_content_or_cursor() -> Result<()> {");
  ("src/app/owned_transcript_tests.rs", 356, "tokio::test", "#[tokio::test]", "async fn recap_spacing_belongs_to_the_transcript_tail() -> Result<()> {");
  ("src/app/owned_transcript_tests.rs", 419, "tokio::test", "#[tokio::test]", "async fn shortcut_action_list_leaves_room_for_the_owned_transcript() -> Result<()> {");
  ("src/app/owned_transcript_tests.rs", 471, "tokio::test", "#[tokio::test]", "async fn shortcut_keyboard_fits_in_owned_transcript_at_80x24() -> Result<()> {");
  ("src/app/owned_transcript_tests.rs", 516, "tokio::test", "#[tokio::test]", "async fn owned_transcript_reserves_a_row_above_the_composer() -> Result<()> {");
  ("src/app/owned_transcript_tests.rs", 614, "tokio::test", "#[tokio::test]", "async fn owned_drag_stops_when_focus_or_input_ownership_is_lost() -> Result<()> {");
  ("src/app/owned_transcript_tests.rs", 688, "tokio::test", "#[tokio::test]", "async fn owned_details_keep_the_composer_cursor_and_screen() -> Result<()> {");
  ("src/app/owned_transcript_tests.rs", 924, "tokio::test", "#[tokio::test]", "async fn owned_transcript_keeps_text_out_of_the_pet_columns() -> Result<()> {");
  ("src/app/owned_transcript_tests.rs", 999, "tokio::test", "#[tokio::test]", "async fn owned_details_escape_interrupts_work_without_starting_backtrack() -> Result<()> {");
  ("src/app/owned_transcript_tests.rs", 1052, "tokio::test", "#[tokio::test]", "async fn owned_backtrack_keys_edit_the_selected_prompt_and_restore_compact_view() -> Result<()> {");
  ("src/app/owned_transcript_tests.rs", 1112, "tokio::test", "#[tokio::test]", "async fn cancelling_owned_backtrack_returns_arrow_keys_to_the_composer() -> Result<()> {");
  ("src/app/owned_transcript_tests.rs", 1179, "tokio::test", "#[tokio::test]", "async fn owned_search_and_selection_consume_input_before_composer_and_backtrack() -> Result<()> {");
  ("src/app/owned_transcript_tests.rs", 1286, "tokio::test", "#[tokio::test]", "async fn keyboard_select_mode_preserves_the_draft_and_absorbs_enter_repeat() -> Result<()> {");
  ("src/app/owned_transcript_tests.rs", 1361, "tokio::test", "#[tokio::test]", "async fn inline_select_mode_routes_find_and_returns_to_the_preserved_draft() -> Result<()> {");
  ("src/app/owned_transcript_tests.rs", 1420, "tokio::test", "#[tokio::test]", "async fn inline_transcript_scroll_burst_moves_once_per_input_on_the_next_frame() -> Result<()> {");
  ("src/app/owned_transcript_tests.rs", 1503, "tokio::test", "#[tokio::test]", "async fn inline_scroll_reversal_resumes_following_across_a_prompt_boundary() -> Result<()> {");
  ("src/app/owned_transcript_tests.rs", 1543, "tokio::test", "#[tokio::test]", "async fn inline_transcript_search_draws_and_escape_precedes_backtrack() -> Result<()> {");
  ("src/app/owned_transcript_tests.rs", 1624, "tokio::test", "#[tokio::test]", "async fn find_owns_editor_chords_without_changing_the_composer_draft() -> Result<()> {");
  ("src/app/owned_transcript_tests.rs", 1733, "tokio::test", "#[tokio::test]", "async fn offline_find_closes_before_the_next_ctrl_c_quits() -> Result<()> {");
  ("src/app/owned_transcript_tests.rs", 1785, "tokio::test", "#[tokio::test]", "async fn offline_backtrack_keeps_the_preview_and_draft_without_reverting() -> Result<()> {");
  ("src/app/owned_transcript_tests.rs", 1877, "tokio::test", "#[tokio::test]", "async fn slash_picker_overlays_history_without_moving_the_transcript_or_composer() -> Result<()> {");
  ("src/app/owned_transcript_tests.rs", 1996, "tokio::test", "#[tokio::test]", "async fn double_escape_browses_prompts_without_reverting_and_explains_editing() -> Result<()> {");
  ("src/app/owned_transcript_tests.rs", 2064, "path", "#[path = \"owned_transcript_browsing_tests.rs\"]", "mod browsing;");
  ("src/app/owned_transcript_tests.rs", 2067, "tokio::test", "#[tokio::test]", "async fn find_refreshes_live_details_before_searching_the_first_query() -> Result<()> {");
  ("src/app/owned_transcript_tests.rs", 2171, "tokio::test", "#[tokio::test]", "async fn chat_scroll_keys_move_one_wrapped_row_and_preserve_the_draft() -> Result<()> {");
  ("src/app/owned_transcript_tests.rs", 2232, "tokio::test", "#[tokio::test]", "async fn fullscreen_composer_mouse_copy_and_input_ownership() -> Result<()> {");
  ("src/app/owned_transcript_tests.rs", 2433, "tokio::test", "#[tokio::test]", "async fn user_turn_redraw_handles_terminal_shrink_without_resize_event() -> Result<()> {");
  ("src/app/owned_transcript_tests.rs", 2461, "tokio::test", "#[tokio::test]", "async fn inline_confirmation_preserves_compact_viewport_without_replaying_history() -> Result<()> {");
  ("src/app/owned_transcript_tests.rs", 2494, "tokio::test", "#[tokio::test]", "async fn fullscreen_composer_scrolls_without_moving_caret_or_transcript() -> Result<()> {");
  ("src/app/owned_transcript_tests.rs", 2588, "tokio::test", "#[tokio::test]", "async fn composer_thumbnails_follow_draft_deletion_and_resize() -> Result<()> {");
  ("src/app/owned_transcript_tests.rs", 2715, "tokio::test", "#[tokio::test]", "async fn fullscreen_composer_remote_images_leave_an_editable_prompt_row() -> Result<()> {");
  ("src/app/owned_transcript_tests.rs", 2769, "tokio::test", "#[tokio::test]", "async fn clickable_transcript_foreground_follows_mouse_motion() -> Result<()> {");
  ("src/app/owned_transcript_tests.rs", 2914, "tokio::test", "#[tokio::test]", "async fn link_preview_tracks_repaint_without_mouse_motion() -> Result<()> {");
  ("src/app/owned_transcript_tests.rs", 2959, "tokio::test", "#[tokio::test]", "async fn footer_selection_defers_warning_clicks_and_preserves_the_draft() -> Result<()> {");
  ("src/app/pending_interactive_replay.rs", 222, "cfg", "#[cfg(test)]", "mod tests {");
  ("src/app/pending_interactive_replay.rs", 360, "test", "#[test]", "fn thread_event_snapshot_keeps_pending_request_user_input() {");
  ("src/app/pending_interactive_replay.rs", 380, "test", "#[test]", "fn thread_event_snapshot_drops_resolved_request_user_input_after_user_answer() {");
  ("src/app/pending_interactive_replay.rs", 399, "test", "#[test]", "fn thread_event_snapshot_drops_resolved_request_user_input_after_server_resolution() {");
  ("src/app/pending_interactive_replay.rs", 422, "test", "#[test]", "fn thread_event_snapshot_drops_resolved_exec_approval_after_outbound_approval_id() {");
  ("src/app/pending_interactive_replay.rs", 444, "test", "#[test]", "fn thread_event_snapshot_drops_resolved_exec_approval_after_server_resolution() {");
  ("src/app/pending_interactive_replay.rs", 471, "test", "#[test]", "fn thread_event_snapshot_drops_answered_request_user_input_for_multi_prompt_turn() {");
  ("src/app/pending_interactive_replay.rs", 498, "test", "#[test]", "fn answering_the_second_question_preserves_the_first_even_with_the_same_item_id() {");
  ("src/app/pending_interactive_replay.rs", 518, "test", "#[test]", "fn thread_event_snapshot_drops_resolved_patch_approval_after_outbound_approval() {");
  ("src/app/pending_interactive_replay.rs", 535, "test", "#[test]", "fn thread_event_snapshot_drops_pending_approvals_when_turn_completes() {");
  ("src/app/pending_interactive_replay.rs", 560, "test", "#[test]", "fn thread_event_snapshot_drops_resolved_elicitation_after_outbound_resolution() {");
  ("src/app/pending_interactive_replay.rs", 599, "test", "#[test]", "fn thread_event_store_reports_pending_thread_approvals() {");
  ("src/app/pending_interactive_replay.rs", 619, "test", "#[test]", "fn request_user_input_does_not_count_as_pending_thread_approval() {");
  ("src/app/pending_interactive_replay.rs", 627, "test", "#[test]", "fn thread_event_snapshot_drops_pending_requests_when_thread_closes() {");
  ("src/app/platform_actions.rs", 7, "cfg", "#[cfg(all(test, not(target_os = \"windows\")))]", "use crate::app_event::WindowsSandboxEnableMode;");
  ("src/app/platform_actions.rs", 274, "cfg", "#[cfg(test)]", "mod tests {");
  ("src/app/platform_actions.rs", 278, "test", "#[test]", "fn side_return_shortcuts_match_ctrl_c_and_ctrl_d() {");
  ("src/app/plugin_mentions.rs", 124, "cfg", "#[cfg(test)]", "mod tests {");
  ("src/app/plugin_mentions.rs", 136, "test", "#[test]", "fn plugin_mentions_use_installed_summaries_and_gui_eligibility() {");
  ("src/app/plugin_mentions.rs", 177, "test", "#[test]", "fn cloud_mentions_bind_remote_ids_and_normalize_dotted_names() {");
  ("src/app/provider/editor.rs", 375, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/app/provider/editor.rs", 376, "path", "#[path = \"editor_tests.rs\"]", "mod tests;");
  ("src/app/provider/editor_tests.rs", 1, "cfg", "#![cfg(test)]", "use super::*;");
  ("src/app/provider/editor_tests.rs", 28, "tokio::test", "#[tokio::test]", "async fn clearing_configured_url_keeps_the_form_open_until_corrected() {");
  ("src/app/provider/editor_tests.rs", 96, "test", "#[test]", "fn hidden_gateway_settings_stay_out_of_rename_patch() {");
  ("src/app/provider/editor_tests.rs", 111, "tokio::test", "#[tokio::test]", "async fn entering_a_key_for_a_legacy_gateway_prompts_for_its_address() {");
  ("src/app/provider/editor_tests.rs", 146, "test", "#[test]", "fn cloud_provider_edits_preserve_credentials() {");
  ("src/app/provider.rs", 421, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/app/provider.rs", 422, "path", "#[path = \"provider_tests.rs\"]", "mod tests;");
  ("src/app/provider_tests.rs", 2, "cfg", "#![cfg(test)]", "use super::*;");
  ("src/app/provider_tests.rs", 38, "tokio::test", "#[tokio::test]", "async fn loading_survives_initial_attachment_and_refreshes_under_an_overlay() -> Result<()> {");
  ("src/app/provider_tests.rs", 101, "tokio::test", "#[tokio::test]", "async fn provider_views_show_reported_endpoints_and_ids_outside_the_catalog() -> Result<()> {");
  ("src/app/provider_tests.rs", 161, "tokio::test", "#[tokio::test(flavor = \"current_thread\")]", "async fn space_saves_once_retries_and_preserves_the_current_chat() -> Result<()> {");
  ("src/app/provider_tests.rs", 300, "tokio::test", "#[tokio::test]", "async fn model_discovery_warnings_are_visible_and_failure_is_once_per_switch() {");
  ("src/app/provider_tests.rs", 324, "tokio::test", "#[tokio::test]", "async fn provider_switch_uses_the_gateway_default_for_new_chats() -> Result<()> {");
  ("src/app/provider_tests.rs", 352, "cfg", "#[cfg(target_os = \"linux\")]", "codex_linux_sandbox_exe: Some(core_test_support::find_codex_linux_sandbox_exe()?),");
  ("src/app/provider_tests.rs", 549, "tokio::test", "#[tokio::test]", "async fn provider_switch_uses_only_the_current_file_catalog() -> Result<()> {");
  ("src/app/provider_tests.rs", 617, "tokio::test", "#[tokio::test]", "async fn provider_fallback_requires_a_missing_pin_and_a_reliable_default() -> Result<()> {");
  ("src/app/provider_tests.rs", 652, "tokio::test", "#[tokio::test]", "async fn provider_switch_preserves_aliases_when_discovery_is_inconclusive() -> Result<()> {");
  ("src/app/provider_tests.rs", 762, "tokio::test", "#[tokio::test]", "async fn only_ambiguous_write_failures_invalidate_the_model_catalog() {");
  ("src/app/provider_tests.rs", 854, "tokio::test", "#[tokio::test]", "async fn endpoint_edits_expire_unscoped_models_and_pending_requests() {");
  ("src/app/provider_tests.rs", 871, "tokio::test", "#[tokio::test]", "async fn endpoint_edits_invalidate_models_only_if_they_may_have_committed() {");
  ("src/app/provider_tests.rs", 1000, "test", "#[test]", "fn unsupported_list_method_explains_server_compatibility() {");
  ("src/app/provider_tests.rs", 1024, "tokio::test", "#[tokio::test]", "async fn list_opened_before_first_attachment_shows_the_attached_provider() -> Result<()> {");
  ("src/app/provider_tests.rs", 1064, "tokio::test", "#[tokio::test]", "async fn adding_a_custom_provider_saves_to_the_server_and_preserves_the_default() -> Result<()> {");
  ("src/app/recap.rs", 45, "cfg", "#[cfg(test)]", "pub(super) const RECAP_PROMPT_MAX_BYTES: usize = RecapPrompt::MAX_BYTES;");
  ("src/app/recap.rs", 655, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/app/recap.rs", 656, "path", "#[path = \"recap_tests.rs\"]", "mod tests;");
  ("src/app/recap_tests.rs", 74, "test", "#[test]", "fn recap_history_preserves_chronological_user_and_assistant_messages() {");
  ("src/app/recap_tests.rs", 92, "test", "#[test]", "fn mid_turn_recap_stops_before_live_replies_and_steers() {");
  ("src/app/recap_tests.rs", 118, "test", "#[test]", "fn recap_history_keeps_only_the_most_recent_eight_user_turns() {");
  ("src/app/recap_tests.rs", 136, "test", "#[test]", "fn recap_history_ignores_activity_previous_recaps_and_empty_messages() {");
  ("src/app/recap_tests.rs", 154, "test", "#[test]", "fn recap_history_preserves_latest_user_turn_when_latest_response_is_oversized() {");
  ("src/app/recap_tests.rs", 167, "test", "#[test]", "fn recap_history_caps_utf8_bytes_without_splitting_characters() {");
  ("src/app/recap_tests.rs", 178, "test", "#[test]", "fn recap_history_keeps_eight_exchanges_and_the_pending_correction_once() {");
  ("src/app/recap_tests.rs", 194, "test", "#[test]", "fn recap_history_preserves_steering_and_intermediate_progress() {");
  ("src/app/recap_tests.rs", 214, "test", "#[test]", "fn recap_history_drops_old_whole_exchanges_before_clipping_newest() {");
  ("src/app/recap_tests.rs", 228, "test", "#[test]", "fn recap_history_excerpts_both_ends_and_keeps_the_latest_correction() {");
  ("src/app/recap_tests.rs", 251, "test", "#[test]", "fn oversized_request_uses_space_left_by_short_reply_and_correction() {");
  ("src/app/recap_tests.rs", 274, "test", "#[test]", "fn generated_recap_is_normalized_and_bounded() {");
  ("src/app/recap_tests.rs", 324, "test", "#[test]", "fn recap_requires_focus_loss_and_three_completed_turns() {");
  ("src/app/recap_tests.rs", 340, "test", "#[test]", "fn recap_waits_after_focus_loss_even_if_turn_completed_earlier() {");
  ("src/app/recap_tests.rs", 357, "test", "#[test]", "fn completed_turn_resets_recap_deadline_while_unfocused() {");
  ("src/app/recap_tests.rs", 374, "test", "#[test]", "fn failed_turn_invalidates_ready_recap_without_counting_as_completed() {");
  ("src/app/recap_tests.rs", 391, "test", "#[test]", "fn repeated_focus_loss_does_not_restart_recap_delay() {");
  ("src/app/recap_tests.rs", 406, "test", "#[test]", "fn regaining_focus_prevents_recap_generation() {");
  ("src/app/recap_tests.rs", 421, "tokio::test", "#[tokio::test(flavor = \"current_thread\", start_paused = true)]", "async fn regaining_focus_cancels_scheduled_check() {");
  ("src/app/recap_tests.rs", 445, "test", "#[test]", "fn regaining_focus_preserves_only_manual_in_flight_request() {");
  ("src/app/recap_tests.rs", 482, "tokio::test", "#[tokio::test(flavor = \"current_thread\", start_paused = true)]", "async fn scheduled_check_fires_after_thirty_minutes() {");
  ("src/app/recap_tests.rs", 511, "tokio::test", "#[tokio::test(flavor = \"current_thread\", start_paused = true)]", "async fn rescheduling_check_cancels_the_earlier_timer() {");
  ("src/app/recap_tests.rs", 549, "tokio::test", "#[tokio::test(flavor = \"current_thread\", start_paused = true)]", "async fn auto_recap_opt_out_cancels_scheduling_after_restored_progress() {");
  ("src/app/recap_tests.rs", 575, "tokio::test", "#[tokio::test(flavor = \"current_thread\", start_paused = true)]", "async fn dropping_recap_state_cancels_timer() {");
  ("src/app/recap_tests.rs", 596, "test", "#[test]", "fn another_recap_requires_two_additional_completed_turns() {");
  ("src/app/recap_tests.rs", 621, "test", "#[test]", "fn replacing_the_primary_thread_resets_progress_but_preserves_focus() {");
  ("src/app/recap_tests.rs", 642, "test", "#[test]", "fn restored_history_counts_only_completed_turns() {");
  ("src/app/recap_tests.rs", 663, "test", "#[test]", "fn restored_history_never_reduces_observed_completed_turns() {");
  ("src/app/recap_tests.rs", 684, "test", "#[test]", "fn recap_history_cell_uses_hanging_indent_and_right_padding() {");
  ("src/app/recap_tests.rs", 710, "test", "#[test]", "fn recap_history_cell_wraps_in_narrow_terminals() {");
  ("src/app/recap_tests.rs", 729, "tokio::test", "#[tokio::test]", "async fn recap_history_uses_one_separator_before_following_message() {");
  ("src/app/recap_tests.rs", 757, "test", "#[test]", "fn recap_history_cell_preserves_unicode_and_url_tokens() {");
  ("src/app/recap_tests.rs", 776, "test", "#[test]", "fn recap_history_cell_wraps_long_urls_in_narrow_terminals() {");
  ("src/app/recap_tests.rs", 810, "test", "#[test]", "fn recap_history_cell_splits_only_urls_wider_than_the_text_column() {");
  ("src/app/recap_tests.rs", 841, "test", "#[test]", "fn recap_history_cell_uses_available_space_below_indent_width() {");
  ("src/app/recap_tests.rs", 864, "test", "#[test]", "fn recap_history_cell_preserves_heading_in_raw_history() {");
  ("src/app/recap_tests.rs", 880, "test", "#[test]", "fn recap_history_cell_wraps_next_action_urls_in_narrow_terminals() {");
  ("src/app/recap_tests.rs", 908, "test", "#[test]", "fn recap_history_cell_preserves_line_breaks_and_optional_next() {");
  ("src/app/recap_tests.rs", 988, "tokio::test", "#[tokio::test]", "async fn generated_recap_is_returned_for_synchronous_insertion() {");
  ("src/app/recap_tests.rs", 1012, "tokio::test", "#[tokio::test]", "async fn auto_recap_opt_out_discards_results_without_retrying() {");
  ("src/app/recap_tests.rs", 1033, "tokio::test", "#[tokio::test]", "async fn obsolete_recap_result_does_not_clear_the_current_request() {");
  ("src/app/recap_tests.rs", 1053, "tokio::test", "#[tokio::test]", "async fn manual_recap_snapshot_can_arrive_after_the_turn_finishes() {");
  ("src/app/recap_tests.rs", 1073, "tokio::test", "#[tokio::test]", "async fn newer_terminal_turn_invalidates_generated_recap() {");
  ("src/app/recap_tests.rs", 1095, "tokio::test", "#[tokio::test(flavor = \"current_thread\", start_paused = true)]", "async fn manual_recap_failure_does_not_schedule_retry() {");
  ("src/app/recap_tests.rs", 1128, "tokio::test", "#[tokio::test(flavor = \"current_thread\", start_paused = true)]", "async fn recap_failure_retries_once_for_the_same_turn_revision() {");
  ("src/app/remote_control.rs", 381, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/app/remote_control.rs", 382, "path", "#[path = \"remote_control_tests.rs\"]", "mod tests;");
  ("src/app/remote_control_tests.rs", 1, "cfg", "#![cfg(test)]", "use super::*;");
  ("src/app/remote_control_tests.rs", 12, "tokio::test", "#[tokio::test]", "async fn rc_requests_durable_changes_and_manual_pairing() {");
  ("src/app/remote_control_tests.rs", 49, "tokio::test", "#[tokio::test]", "async fn rc_menu_snapshot() {");
  ("src/app/remote_control_tests.rs", 76, "tokio::test", "#[tokio::test]", "async fn rc_from_cloud_uses_only_the_parked_local_daemon() {");
  ("src/app/remote_control_tests.rs", 126, "tokio::test", "#[tokio::test(start_paused = true)]", "async fn stalled_mutation_reports_unknown_outcome() {");
  ("src/app/resize_reflow.rs", 767, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/app/resize_reflow.rs", 768, "path", "#[path = \"resize_reflow_tests.rs\"]", "mod tests;");
  ("src/app/resize_reflow_tests.rs", 24, "tokio::test", "#[tokio::test]", "async fn resize_reflow_preserves_configured_scrollback_beyond_the_visible_viewport() {");
  ("src/app/resize_reflow_tests.rs", 52, "tokio::test", "#[tokio::test]", "async fn initial_resume_replay_retains_scrollback_beyond_the_visible_viewport() -> Result<()> {");
  ("src/app/resize_reflow_tests.rs", 102, "tokio::test", "#[tokio::test]", "async fn resize_reflow_preserves_configured_scrollback_when_the_terminal_height_changes() {");
  ("src/app/resize_reflow_tests.rs", 133, "tokio::test", "#[tokio::test]", "async fn resize_reflow_preserves_explicitly_unlimited_history() {");
  ("src/app/resize_reflow_tests.rs", 154, "tokio::test", "#[tokio::test]", "async fn capped_resize_reflow_prepends_transcript_notice_without_changing_transcript() {");
  ("src/app/resize_reflow_tests.rs", 184, "tokio::test", "#[tokio::test]", "async fn capped_resize_reflow_counts_wrapped_notice_rows() {");
  ("src/app/resize_reflow_tests.rs", 213, "tokio::test", "#[tokio::test]", "async fn one_row_history_cap_preserves_conversation_instead_of_notice() {");
  ("src/app/resize_reflow_tests.rs", 234, "tokio::test", "#[tokio::test]", "async fn paginated_resize_reflow_prepends_transcript_notice_for_unloaded_history() {");
  ("src/app/resize_reflow_tests.rs", 259, "tokio::test", "#[tokio::test]", "async fn scrollback_refill_only_loads_older_pages_for_an_underfilled_row_cap() {");
  ("src/app/retained_reply_tests.rs", 116, "tokio::test", "#[tokio::test]", "async fn direct_and_buffered_colliding_ids_reply_on_their_origin() -> color_eyre::Result<()> {");
  ("src/app/retained_reply_tests.rs", 189, "tokio::test", "#[tokio::test]", "async fn closed_origin_consumes_reply_without_falling_through() -> color_eyre::Result<()> {");
  ("src/app/retained_reply_tests.rs", 223, "tokio::test", "#[tokio::test]", "async fn only_the_live_question_gets_a_reply_and_history() -> color_eyre::Result<()> {");
  ("src/app/right_click_paste.rs", 280, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/app/right_click_paste.rs", 281, "path", "#[path = \"right_click_paste_tests.rs\"]", "mod tests;");
  ("src/app/right_click_paste_tests.rs", 5, "test", "#[test]", "fn policy_preserves_explicit_modes_and_terminal_ownership() {");
  ("src/app/right_click_paste_tests.rs", 73, "tokio::test", "#[tokio::test]", "async fn pending_primary_paste_survives_release_but_not_other_input() {");
  ]

(* ---- attribute effect semantics for this chunk ---- *)

let count_head head =
  List.length
    (List.filter (fun (_, _, h, _, _) -> h = head) embodied_entries)

(* Test harness: #[test] versus #[tokio::test], the tokio
   runtime arguments (start_paused timers and the
   current_thread / multi_thread flavors), and the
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

(* cfg gates: mostly cfg(test) test-module gates, outer
   and inner (#![cfg(test)] at the top of a *_tests.rs
   file); the rest are platform gates on individual
   tests (unix / windows / not(windows) / linux and the
   all(test, not(windows)) gate). *)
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

(* cfg_attr(test, ..) gates: the analytics report_data
   structs gain serde::Deserialize only under test (plus
   one serde(default) field), and the model_welcome
   structs gain Clone only under test. *)
let cfg_attr_gates =
  List.filter_map
    (fun (_, _, head, attr, _) ->
      if head <> "cfg_attr" then None
      else
        match A.classify attr with
        | A.Cfg_attr_gate (cond, applied) -> Some (cond, applied)
        | _ -> None)
    embodied_entries

(* The four derive attributes in this chunk sit on
   test-local helper enums. *)
let derive_trait_lists =
  List.filter_map
    (fun (_, _, head, attr, _) ->
      if head <> "derive" then None
      else
        match A.classify attr with
        | A.Derive_traits traits -> Some traits
        | _ -> None)
    embodied_entries

let attribute_analytics_plot_right_click_paste_pin =
  List.length embodied_entries = 700
  && count_head "tokio::test" = 384
  && count_head "test" = 138 && count_head "cfg" = 100
  && count_head "path" = 61 && count_head "cfg_attr" = 13
  && count_head "derive" = 4
  && List.for_all
       (fun (_, _, _, attr, _) ->
         match A.classify attr with
         | A.Other_attribute _ -> false
         | _ -> true)
       embodied_entries
  && List.length harness_kinds = 522
  && List.length
       (List.filter (fun k -> k = "test") harness_kinds)
     = 138
  && List.length
       (List.filter (fun k -> k = "tokio::test") harness_kinds)
     = 384
  && tokio_runtime_args = [ "start_paused = true"; "start_paused = true"; "start_paused = true"; "start_paused = true"; "start_paused = true"; "start_paused = true"; "start_paused = true"; "start_paused = true"; "flavor = \"multi_thread\", worker_threads = 2"; "start_paused = true"; "flavor = \"current_thread\""; "flavor = \"current_thread\", start_paused = true"; "flavor = \"current_thread\", start_paused = true"; "flavor = \"current_thread\", start_paused = true"; "flavor = \"current_thread\", start_paused = true"; "flavor = \"current_thread\", start_paused = true"; "flavor = \"current_thread\", start_paused = true"; "flavor = \"current_thread\", start_paused = true"; "start_paused = true" ]
  && List.length harness_fn_names = 522
  && List.hd harness_fn_names
     = "duplicate_message_dates_render_the_full_other_remainder"
  && List.nth harness_fn_names 521
     = "pending_primary_paste_survives_release_but_not_other_input"
  && List.length cfg_gate_exprs = 100
  && count_cfg_expr "test" = 95
  && count_cfg_expr "unix" = 1
  && count_cfg_expr "windows" = 1
  && count_cfg_expr "not(windows)" = 1
  && count_cfg_expr "all(test, not(target_os = \"windows\"))" = 1
  && count_cfg_expr "target_os = \"linux\"" = 1
  && inner_cfg_count = 18
  && path_redirects = [ "report_data_tests.rs"; "tasks_tests.rs"; "tokens_tests.rs"; "analytics_tests.rs"; "analytics/compact_tests.rs"; "analytics/recovery_tests.rs"; "analytics/redesign_tests.rs"; "analytics/summary_tests.rs"; "analytics/account_layout_tests.rs"; "analytics/navigation_tests.rs"; "analytics/consumer_refresh_tests.rs"; "analytics/tool_panel_tests.rs"; "analytics/styles_tests.rs"; "analytics/chat_panel_tests.rs"; "analytics/dashboard_tests.rs"; "analytics/mouse_tests.rs"; "activity_groups_tests.rs"; "agent_status_feed_tests.rs"; "agents_overview_tests.rs"; "agents_overview_action_progress_tests.rs"; "agents_overview_pins_tests.rs"; "agents_overview_preload_tests.rs"; "agents_overview_discovery_tests.rs"; "agent_center_tests.rs"; "agents_overview_actions_tests.rs"; "agents_overview_usage_tests.rs"; "retained_reply_tests.rs"; "cloud_environments_tests.rs"; "cloud_open_tests.rs"; "cloud_task_reads_tests.rs"; "composer_hints_tests.rs"; "config_panel_tests.rs"; "connector_mentions_tests.rs"; "daemon_menu_tests.rs"; "history_tests.rs"; "images_tests.rs"; "automation_tests.rs"; "directory_tests.rs"; "reply_tests.rs"; "reader_tests.rs"; "replies_tests.rs"; "sending_tests.rs"; "experimental_features_tests.rs"; "history_completion_tests.rs"; "history_pagination_tests.rs"; "history_ui_tests.rs"; "input_ownership_tests.rs"; "model_welcome_tests.rs"; "native_history_tests.rs"; "owned_transcript_tests.rs"; "empty_state_animation_tests.rs"; "owned_transcript_input_tests.rs"; "warning_notice_tests.rs"; "owned_transcript_follow_tests.rs"; "owned_transcript_browsing_tests.rs"; "editor_tests.rs"; "provider_tests.rs"; "recap_tests.rs"; "remote_control_tests.rs"; "resize_reflow_tests.rs"; "right_click_paste_tests.rs" ]
  && cfg_attr_gates = [ ("test", "derive(serde::Deserialize)"); ("test", "derive(serde::Deserialize)"); ("test", "derive(serde::Deserialize)"); ("test", "derive(serde::Deserialize)"); ("test", "derive(serde::Deserialize)"); ("test", "derive(serde::Deserialize)"); ("test", "derive(serde::Deserialize)"); ("test", "derive(serde::Deserialize)"); ("test", "serde(default)"); ("test", "derive(serde::Deserialize)"); ("test", "derive(serde::Deserialize)"); ("test", "derive(Clone)"); ("test", "derive(Clone)") ]
  && derive_trait_lists = [ [ "Clone"; "Copy"; "Debug" ]; [ "Clone"; "Copy"; "PartialEq" ]; [ "PartialEq"; "Eq" ]; [ "Clone"; "Copy"; "PartialEq"; "Eq" ] ]
  (* Production deviation fixed this round:
     external_editor.rs resolve_editor_command prefers
     VISUAL over EDITOR by env::var presence only -- a
     set-but-blank VISUAL does not fall through to
     EDITOR, it is the empty-command error (blank by
     Rust str::trim, Unicode White_Space). *)
  && Codex_analytics_agent_panels.editor_command
       ~visual:(Some "  ") ~editor:(Some "vi")
     = Error Codex_analytics_agent_panels.Editor_empty_command
  && Codex_analytics_agent_panels.editor_command
       ~visual:(Some "\194\160") ~editor:(Some "vi")
     = Error Codex_analytics_agent_panels.Editor_empty_command
  && Codex_analytics_agent_panels.editor_command
       ~visual:None ~editor:(Some "vi")
     = Ok "vi"
  && Codex_analytics_agent_panels.editor_command
       ~visual:None ~editor:None
     = Error Codex_analytics_agent_panels.Editor_missing
