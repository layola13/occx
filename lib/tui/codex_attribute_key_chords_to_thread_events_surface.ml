(* Attribute semantics surface: eighth embodied chunk of
   the attribute-occurrence census (completeness deepening
   round forty-six).  Upstream codex-rs/tui at 52baeae.
   This chunk continues the test-harness / test-gate layer
   with the next 700 occurrences in path order after round
   forty-five's app/tests/key_chords.rs:1753
   #[tokio::test] (app/tests/key_chords.rs:1784
   #[tokio::test] .. app/thread_events.rs:1659 #[test];
   tokio::test 549, path 70, test 44, cfg 24, derive 10,
   cfg_attr 1, expect 1, serial_test::serial 1), exhausting
   the activation_key_guard_to_transcript_composer
   residual module and taking the first 294 entries of the
   transcript_composer_to_feedback_view residual module.
   Each entry carries source, line, head, full attribute
   text (whitespace-collapsed) and target line, moved
   verbatim out of the codex_attribute_residual_*
   registry.  The effect classifier in
   codex_attribute_activation_to_app_event_surface gives
   every embodied attribute its semantic effect
   (Test_harness with tokio runtime arguments, Cfg_gate,
   Path_redirect, Derive_traits, Cfg_attr_gate,
   Expect_lint, Serial_test).  ococ overlap: registry
   only, no replacement. *)

module A = Codex_attribute_activation_to_app_event_surface

type entry = string * int * string * string * string

let embodied_entries : entry list =
  [
  ("src/app/tests/key_chords.rs", 1784, "tokio::test", "#[tokio::test]", "async fn conversation_only_preserves_vim_commands_and_inactive_shortcuts() -> Result<()> {");
  ("src/app/tests/key_chords.rs", 1832, "cfg", "#[cfg(unix)]", "{");
  ("src/app/tests/key_chords.rs", 1843, "tokio::test", "#[tokio::test]", "async fn offline_quit_after_focusing_the_composer_from_command_center() -> Result<()> {");
  ("src/app/tests/key_chords.rs", 1869, "tokio::test", "#[tokio::test]", "async fn conversation_only_guide_requires_a_visible_action() -> Result<()> {");
  ("src/app/tests/key_chords.rs", 1900, "tokio::test", "#[tokio::test]", "async fn conversation_only_hides_both_panes_and_returns_typing_to_the_draft() -> Result<()> {");
  ("src/app/tests/key_chords.rs", 1986, "tokio::test", "#[tokio::test]", "async fn conversation_only_allows_fresh_typing_but_guards_action_keys() -> Result<()> {");
  ("src/app/tests/key_chords.rs", 2052, "tokio::test", "#[tokio::test]", "async fn sidebar_chooser_resize_survives_startup_thread_assignment() -> Result<()> {");
  ("src/app/tests/key_chords.rs", 2114, "tokio::test", "#[tokio::test]", "async fn focused_sidebar_chooser_keeps_tab_with_shortcut_guide_open() -> Result<()> {");
  ("src/app/tests/key_chords.rs", 2153, "tokio::test", "#[tokio::test]", "async fn sidebar_chooser_preserves_the_parent_draft_and_starts_a_side_chat() -> Result<()> {");
  ("src/app/tests/key_chords.rs", 2429, "tokio::test", "#[tokio::test]", "async fn key_capture_rejects_unusable_list_shortcuts_through_app() -> Result<()> {");
  ("src/app/tests/key_chords.rs", 2479, "tokio::test", "#[tokio::test]", "async fn key_capture_receives_voice_shortcut_and_chord_prefix() -> Result<()> {");
  ("src/app/tests/local_command_scroll_tests.rs", 48, "tokio::test", "#[tokio::test]", "async fn disconnected_feedback_reveals_the_thread_id_from_older_history() -> Result<()> {");
  ("src/app/tests/local_command_scroll_tests.rs", 82, "tokio::test", "#[tokio::test]", "async fn composer_modals_preserve_the_reading_anchor_through_open_and_close() -> Result<()> {");
  ("src/app/tests/local_command_scroll_tests.rs", 150, "tokio::test", "#[tokio::test]", "async fn settings_picker_save_failures_reveal_their_errors() -> Result<()> {");
  ("src/app/tests/local_command_scroll_tests.rs", 249, "tokio::test", "#[tokio::test]", "async fn settings_confirmations_reveal_their_history_output() -> Result<()> {");
  ("src/app/tests/local_command_scroll_tests.rs", 317, "tokio::test", "#[tokio::test]", "async fn keymap_daemon_validates_before_saving_or_applying_bindings() -> Result<()> {");
  ("src/app/tests/local_command_scroll_tests.rs", 399, "tokio::test", "#[tokio::test]", "async fn local_command_and_inline_error_reveal_their_history_output() -> Result<()> {");
  ("src/app/tests/local_command_scroll_tests.rs", 452, "tokio::test", "#[tokio::test]", "async fn copy_shortcut_reveals_its_feedback_without_changing_the_draft() -> Result<()> {");
  ("src/app/tests/local_command_scroll_tests.rs", 509, "tokio::test", "#[tokio::test]", "async fn dynamic_service_tier_command_returns_to_latest() -> Result<()> {");
  ("src/app/tests/local_command_scroll_tests.rs", 541, "tokio::test", "#[tokio::test]", "async fn usage_picker_opens_analytics_without_moving_the_background_transcript() -> Result<()> {");
  ("src/app/tests/local_command_scroll_tests.rs", 583, "tokio::test", "#[tokio::test]", "async fn background_history_insertion_keeps_the_visible_reading_rows() -> Result<()> {");
  ("src/app/tests/luna_reserve_recovery_tests.rs", 60, "tokio::test", "#[tokio::test]", "async fn luna_reserve_recovery_survives_task_reconstruction() -> Result<()> {");
  ("src/app/tests/luna_reserve_recovery_tests.rs", 116, "tokio::test", "#[tokio::test]", "async fn luna_reserve_entry_dispatches_an_already_queued_turn_with_accepted_settings() -> Result<()>");
  ("src/app/tests/luna_reserve_recovery_tests.rs", 182, "tokio::test", "#[tokio::test]", "async fn luna_reserve_recovery_restores_task_and_pending_turn_after_fresh_backend_read()");
  ("src/app/tests/luna_reserve_recovery_tests.rs", 310, "tokio::test", "#[tokio::test]", "async fn luna_reserve_recovery_requires_permission_and_no_remaining_blocker() -> Result<()> {");
  ("src/app/tests/luna_reserve_recovery_tests.rs", 356, "tokio::test", "#[tokio::test]", "async fn luna_reserve_recovery_does_not_override_manual_choice_or_account_change() -> Result<()> {");
  ("src/app/tests/marketplace_upgrade_tests.rs", 11, "tokio::test", "#[tokio::test]", "async fn automatic_marketplace_upgrade_failure_shows_warning() -> Result<()> {");
  ("src/app/tests/math_interruption_tests.rs", 4, "tokio::test", "#[tokio::test]", "async fn unicode_math_termination_preserves_source_through_mode_and_resize() -> Result<()> {");
  ("src/app/tests/mcp_login_tests.rs", 7, "tokio::test", "#[tokio::test]", "async fn overlapping_mcp_login_preserves_first_start() {");
  ("src/app/tests/mcp_login_tests.rs", 62, "tokio::test", "#[tokio::test]", "async fn mcp_login_retry_suppresses_old_completion_and_late_browser_open() {");
  ("src/app/tests/mcp_login_tests.rs", 198, "tokio::test", "#[tokio::test]", "async fn mcp_login_results_survive_thread_switch_and_session_refresh() {");
  ("src/app/tests/mcp_login_tests.rs", 248, "tokio::test", "#[tokio::test]", "async fn rejected_mcp_login_retry_preserves_previous_result() {");
  ("src/app/tests/mcp_login_tests.rs", 326, "tokio::test", "#[tokio::test]", "async fn resolved_sign_in_ignores_stale_back_and_late_reply() -> Result<()> {");
  ("src/app/tests/mcp_startup.rs", 19, "tokio::test", "#[tokio::test]", "async fn remote_mcp_startup_settles_when_attaching_mid_round() -> Result<()> {");
  ("src/app/tests/mcp_startup.rs", 120, "tokio::test", "#[tokio::test]", "async fn remote_mcp_startup_reports_terminal_only_failures_and_cancellations() -> Result<()> {");
  ("src/app/tests/mcp_startup.rs", 224, "tokio::test", "#[tokio::test]", "async fn subagent_mcp_startup_settles_while_cached_servers_remain_deferred() {");
  ("src/app/tests/mcp_startup.rs", 302, "tokio::test", "#[tokio::test]", "async fn resumed_subagent_mcp_startup_settles_while_cached_servers_remain_deferred() {");
  ("src/app/tests/mcp_startup.rs", 332, "tokio::test", "#[tokio::test]", "async fn side_conversations_settle_despite_unreported_locally_configured_servers() {");
  ("src/app/tests/mcp_startup.rs", 365, "tokio::test", "#[tokio::test]", "async fn app_scoped_mcp_startup_notifications_do_not_render_in_active_thread() {");
  ("src/app/tests/misalignment_policy_tests.rs", 43, "tokio::test", "#[tokio::test]", "async fn misalignment_continuation_requires_current_review_and_submits_once() -> Result<()> {");
  ("src/app/tests/model_catalog.rs", 26, "tokio::test", "#[tokio::test]", "async fn queued_model_choice_expires_when_the_default_provider_changes() -> Result<()> {");
  ("src/app/tests/model_catalog.rs", 74, "tokio::test", "#[tokio::test]", "async fn model_picker_refresh_updates_app_catalog_from_app_server() -> Result<()> {");
  ("src/app/tests/model_catalog.rs", 323, "tokio::test", "#[tokio::test]", "async fn model_migration_prompt_only_shows_for_deprecated_models() {");
  ("src/app/tests/model_catalog.rs", 342, "test", "#[test]", "fn retired_model_migration_respects_catalog_metadata() {");
  ("src/app/tests/model_catalog.rs", 367, "test", "#[test]", "fn select_model_availability_nux_picks_only_eligible_model() {");
  ("src/app/tests/model_catalog.rs", 392, "test", "#[test]", "fn select_model_availability_nux_does_not_fall_back_to_older_announcement() {");
  ("src/app/tests/model_catalog.rs", 421, "test", "#[test]", "fn select_model_availability_nux_uses_existing_model_order_as_priority() {");
  ("src/app/tests/model_catalog.rs", 453, "test", "#[test]", "fn select_model_availability_nux_returns_none_when_all_models_are_exhausted() {");
  ("src/app/tests/model_catalog.rs", 475, "tokio::test", "#[tokio::test]", "async fn prepare_startup_tooltip_override_persists_model_availability_nux_count() {");
  ("src/app/tests/model_catalog.rs", 535, "tokio::test", "#[tokio::test]", "async fn accepted_model_migration_persists_target_default_reasoning_effort() -> Result<()> {");
  ("src/app/tests/model_catalog.rs", 675, "tokio::test", "#[tokio::test]", "async fn model_migration_prompt_respects_hide_flag_and_self_target() {");
  ("src/app/tests/model_catalog.rs", 724, "tokio::test", "#[tokio::test]", "async fn model_migration_prompt_skips_when_target_missing_or_hidden() {");
  ("src/app/tests/model_catalog.rs", 766, "tokio::test", "#[tokio::test]", "async fn model_migration_prompt_shows_for_hidden_model() {");
  ("src/app/tests/model_catalog.rs", 846, "tokio::test", "#[tokio::test]", "async fn routing_ready_catalog_enables_reasoning_before_first_prompt() -> Result<()> {");
  ("src/app/tests/model_catalog.rs", 966, "tokio::test", "#[tokio::test]", "async fn startup_catalog_reply_expires_on_account_or_provider_change() -> Result<()> {");
  ("src/app/tests/model_defaults_tests.rs", 11, "tokio::test", "#[tokio::test]", "async fn session_model_selection_preserves_defaults_and_updates_active_thread() -> Result<()> {");
  ("src/app/tests/model_defaults_tests.rs", 121, "tokio::test", "#[tokio::test]", "async fn standard_speed_selection_falls_back_for_older_app_servers() -> Result<()> {");
  ("src/app/tests/model_defaults_tests.rs", 160, "tokio::test", "#[tokio::test]", "async fn cloud_ultrafast_toggle_updates_the_conversation_on_admission() -> Result<()> {");
  ("src/app/tests/model_defaults_tests.rs", 283, "tokio::test", "#[tokio::test]", "async fn cloud_speed_tracks_the_model_staged_for_the_next_turn() -> Result<()> {");
  ("src/app/tests/model_defaults_tests.rs", 458, "tokio::test", "#[tokio::test]", "async fn cloud_picker_saves_shared_defaults_for_new_threads() -> Result<()> {");
  ("src/app/tests/model_defaults_tests.rs", 559, "tokio::test", "#[tokio::test]", "async fn cloud_account_update_clears_accepted_model_from_slash_menu() {");
  ("src/app/tests/model_defaults_tests.rs", 602, "tokio::test", "#[tokio::test]", "async fn cloud_model_selection_is_displayed_before_native_admission() -> Result<()> {");
  ("src/app/tests/model_defaults_tests.rs", 845, "tokio::test", "#[tokio::test]", "async fn model_default_saves_report_server_outcomes_and_target_server_profile() -> Result<()> {");
  ("src/app/tests/model_defaults_tests.rs", 1046, "tokio::test", "#[tokio::test]", "async fn changing_cloud_environment_carries_staged_settings_to_first_turn() -> Result<()> {");
  ("src/app/tests/model_defaults_tests.rs", 1209, "tokio::test", "#[tokio::test]", "async fn cloud_environment_preference_falls_back_when_catalog_is_unavailable() -> Result<()> {");
  ("src/app/tests/navigation_reconnect_tests.rs", 14, "tokio::test", "#[tokio::test]", "async fn reconnect_daemon_command_center_after_socket_replacement_without_a_conversation()");
  ("src/app/tests/new_session_tests.rs", 21, "tokio::test", "#[tokio::test]", "async fn session_lookup_distinguishes_missing_and_unreadable_rollouts() -> color_eyre::Result<()> {");
  ("src/app/tests/new_session_tests.rs", 71, "tokio::test", "#[tokio::test]", "async fn interactive_named_resume_waits_for_the_source_turn_and_keeps_approvals_live() -> Result<()>");
  ("src/app/tests/new_session_tests.rs", 171, "tokio::test", "#[tokio::test]", "async fn cloud_resume_by_id_points_to_picker_for_unopened_chat() -> Result<()> {");
  ("src/app/tests/new_session_tests.rs", 199, "tokio::test", "#[tokio::test]", "async fn new_and_resumed_sessions_use_quota_for_the_active_provider() -> Result<()> {");
  ("src/app/tests/new_session_tests.rs", 513, "tokio::test", "#[tokio::test]", "async fn cloud_fresh_session_refreshes_account_without_project_config() -> Result<()> {");
  ("src/app/tests/new_session_tests.rs", 635, "tokio::test", "#[tokio::test]", "async fn new_session_on_same_provider_preserves_quota_and_pending_recovery() -> Result<()> {");
  ("src/app/tests/new_session_tests.rs", 750, "tokio::test", "#[tokio::test]", "async fn switching_to_a_cached_side_chat_clears_the_previous_providers_quota() -> Result<()> {");
  ("src/app/tests/new_session_tests.rs", 814, "tokio::test", "#[tokio::test]", "async fn thread_account_uses_only_a_matching_server_default() -> Result<()> {");
  ("src/app/tests/new_session_tests.rs", 868, "tokio::test", "#[tokio::test]", "async fn new_sessions_preserve_yolo_launch_and_later_permission_choices() -> Result<()> {");
  ("src/app/tests/new_session_tests.rs", 961, "tokio::test", "#[tokio::test]", "async fn new_session_preserves_vim_line_yank() -> Result<()> {");
  ("src/app/tests/new_session_tests.rs", 1013, "tokio::test", "#[tokio::test]", "async fn widget_replacement_preserves_mention_usage_with_history_disabled() -> Result<()> {");
  ("src/app/tests/new_session_tests.rs", 1076, "tokio::test", "#[tokio::test]", "async fn replacement_uses_server_defaults_and_preserves_explicit_launch_settings() -> Result<()> {");
  ("src/app/tests/new_session_tests.rs", 1365, "tokio::test", "#[tokio::test(flavor = \"multi_thread\", worker_threads = 2)]", "async fn plan_implementation_reads_approved_plan_file_in_fresh_session() -> Result<()> {");
  ("src/app/tests/new_session_tests.rs", 1470, "tokio::test", "#[tokio::test]", "async fn plan_implementation_handles_unavailable_attachment() -> Result<()> {");
  ("src/app/tests/new_session_tests.rs", 1482, "tokio::test", "#[tokio::test]", "async fn plan_implementation_cancels_only_its_cloud_inventory_refresh() -> Result<()> {");
  ("src/app/tests/new_session_tests.rs", 1636, "tokio::test", "#[tokio::test]", "async fn replacement_failure_keeps_current_task_and_restores_input() -> Result<()> {");
  ("src/app/tests/new_session_tests.rs", 1796, "tokio::test", "#[tokio::test(flavor = \"multi_thread\", worker_threads = 2)]", "async fn backend_handoff_errors_are_snapshotted() -> Result<()> {");
  ("src/app/tests/new_session_tests.rs", 1863, "tokio::test", "#[tokio::test]", "async fn a_conflicting_fork_or_start_keeps_the_original_editors() -> Result<()> {");
  ("src/app/tests/new_session_tests.rs", 1928, "tokio::test", "#[tokio::test]", "async fn start_accepts_a_shared_id_but_resume_requires_the_requested_id() -> Result<()> {");
  ("src/app/tests/new_session_tests.rs", 1999, "tokio::test", "#[tokio::test(flavor = \"multi_thread\", worker_threads = 2)]", "async fn resumed_backend_handoff_detaches_through_the_source_connection() -> Result<()> {");
  ("src/app/tests/new_session_tests.rs", 2004, "tokio::test", "#[tokio::test(flavor = \"multi_thread\", worker_threads = 2)]", "async fn resumed_backend_handoff_keeps_a_running_source_subscribed() -> Result<()> {");
  ("src/app/tests/new_session_tests.rs", 2311, "tokio::test", "#[tokio::test]", "async fn backend_handoff_restores_a_live_blank_session_without_resuming_it() -> Result<()> {");
  ("src/app/tests/new_session_tests.rs", 2321, "tokio::test", "#[tokio::test]", "async fn backend_handoff_restores_a_live_blank_session_on_an_older_server() -> Result<()> {");
  ("src/app/tests/new_session_tests.rs", 2332, "tokio::test", "#[tokio::test]", "async fn backend_handoff_falls_back_when_the_first_turn_page_is_unsupported() -> Result<()> {");
  ("src/app/tests/new_session_tests.rs", 2342, "tokio::test", "#[tokio::test]", "async fn backend_handoff_reads_saved_turns_instead_of_reusing_a_stale_blank() -> Result<()> {");
  ("src/app/tests/new_session_tests.rs", 2352, "tokio::test", "#[tokio::test]", "async fn backend_handoff_keeps_resumed_settings_for_populated_task_draft() -> Result<()> {");
  ("src/app/tests/new_session_tests.rs", 2362, "tokio::test", "#[tokio::test]", "async fn same_backend_reopen_recovers_history_for_a_stale_blank() -> Result<()> {");
  ("src/app/tests/new_session_tests.rs", 2805, "tokio::test", "#[tokio::test]", "async fn replacement_preserves_remote_launch_paths_and_older_servers() -> Result<()> {");
  ("src/app/tests/new_session_tests.rs", 2886, "tokio::test", "#[tokio::test]", "async fn returning_to_cloud_replays_a_turn_identified_after_navigation() -> Result<()> {");
  ("src/app/tests/new_session_tests.rs", 2944, "tokio::test", "#[tokio::test]", "async fn fresh_session_saves_input_restored_by_a_queued_interrupt() -> Result<()> {");
  ("src/app/tests/new_session_tests.rs", 3040, "tokio::test", "#[tokio::test]", "async fn create_statusline_keeps_the_draft_editable() -> Result<()> {");
  ("src/app/tests/new_session_tests.rs", 3131, "tokio::test", "#[tokio::test]", "async fn provider_continuation_starts_current_provider_and_drafts_saved_reference() -> Result<()> {");
  ("src/app/tests/new_session_tests.rs", 3294, "tokio::test", "#[tokio::test]", "async fn backend_cycling_waits_for_foreground_and_parked_voice_calls() -> Result<()> {");
  ("src/app/tests/new_session_tests.rs", 3358, "tokio::test", "#[tokio::test(start_paused = true)]", "async fn cloud_switch_wait_keeps_draft_editable_without_submitting_to_local() -> Result<()> {");
  ("src/app/tests/new_session_tests.rs", 3454, "tokio::test", "#[tokio::test]", "async fn cloud_switch_wait_quits_on_ctrl_c_before_adopting_the_thread() -> Result<()> {");
  ("src/app/tests/new_session_tests.rs", 3490, "tokio::test", "#[tokio::test(start_paused = true)]", "async fn cloud_switch_wait_ctrl_c_clears_buffered_draft_before_quitting() -> Result<()> {");
  ("src/app/tests/new_session_tests.rs", 3532, "tokio::test", "#[tokio::test(start_paused = true)]", "async fn cloud_switch_wait_routes_ctrl_d_to_the_draft_or_queues_shutdown() -> Result<()> {");
  ("src/app/tests/new_session_tests.rs", 3570, "cfg", "#[cfg(unix)]", "async fn cloud_switch_wait_preserves_legacy_vim_escape_and_search_acceptance() -> Result<()> {");
  ("src/app/tests/new_session_tests.rs", 3571, "tokio::test", "#[tokio::test]", "async fn cloud_switch_wait_preserves_legacy_vim_escape_and_search_acceptance() -> Result<()> {");
  ("src/app/tests/new_session_tests.rs", 3627, "tokio::test", "#[tokio::test]", "async fn cloud_switch_wait_displays_pending_submission_hint() -> Result<()> {");
  ("src/app/tests/pagination_completion_tests.rs", 132, "tokio::test", "#[tokio::test]", "async fn older_page_updates_the_parked_parent_without_moving_focus() -> Result<()> {");
  ("src/app/tests/pagination_completion_tests.rs", 245, "tokio::test", "#[tokio::test]", "async fn older_pagination_completion_footers_follow_answers_without_overlap_duplicates()");
  ("src/app/tests/pagination_completion_tests.rs", 323, "tokio::test", "#[tokio::test]", "async fn beginning_navigation_holds_the_view_until_the_last_page_arrives() -> Result<()> {");
  ("src/app/tests/pagination_completion_tests.rs", 442, "tokio::test", "#[tokio::test]", "async fn returning_to_latest_retains_pending_pages_without_continuing_to_the_beginning()");
  ("src/app/tests/pagination_completion_tests.rs", 526, "tokio::test", "#[tokio::test]", "async fn stale_history_completions_preserve_the_current_request_and_failure_can_retry() -> Result<()>");
  ("src/app/tests/pagination_completion_tests.rs", 678, "cfg", "#[cfg(not(windows))]", "async fn closing_the_first_preview_restores_the_draft_and_keeps_the_file_available() -> Result<()> {");
  ("src/app/tests/pagination_completion_tests.rs", 679, "tokio::test", "#[tokio::test]", "async fn closing_the_first_preview_restores_the_draft_and_keeps_the_file_available() -> Result<()> {");
  ("src/app/tests/pagination_completion_tests.rs", 749, "cfg", "#[cfg(not(windows))]", "async fn sidebar_files_load_older_items_without_advancing_transcript_history() -> Result<()> {");
  ("src/app/tests/pagination_completion_tests.rs", 750, "tokio::test", "#[tokio::test]", "async fn sidebar_files_load_older_items_without_advancing_transcript_history() -> Result<()> {");
  ("src/app/tests/patch_approval_tests.rs", 150, "tokio::test", "#[tokio::test]", "async fn active_patch_approval_pager_preserves_changes_and_accepts_once() -> Result<()> {");
  ("src/app/tests/patch_approval_tests.rs", 279, "tokio::test", "#[tokio::test]", "async fn active_patch_approval_cancel_and_resolved_replay() -> Result<()> {");
  ("src/app/tests/patch_approval_tests.rs", 304, "tokio::test", "#[tokio::test]", "async fn active_patch_approval_preserves_deferred_startup_protection() -> Result<()> {");
  ("src/app/tests/patch_approval_tests.rs", 345, "tokio::test", "#[tokio::test]", "async fn replayed_patch_approval_pager_recovers_stored_turn_changes() {");
  ("src/app/tests/patch_approval_tests.rs", 368, "test", "#[test]", "fn patch_approval_lookup_keeps_turn_and_item_identity() {");
  ("src/app/tests/permission_selection_tests.rs", 6, "tokio::test", "#[tokio::test]", "async fn statusline_uses_embedded_enforcement_for_an_ambiguous_sandbox() -> Result<()> {");
  ("src/app/tests/permission_selection_tests.rs", 41, "tokio::test", "#[tokio::test]", "async fn builtin_permission_selection_adopts_server_settings() -> Result<()> {");
  ("src/app/tests/permission_selection_tests.rs", 162, "tokio::test", "#[tokio::test]", "async fn matching_builtin_permission_selection_submits_pending_prompt() -> Result<()> {");
  ("src/app/tests/permission_selection_tests.rs", 196, "tokio::test", "#[tokio::test]", "async fn inline_server_permission_selection_holds_queued_prompt_until_confirmation() -> Result<()> {");
  ("src/app/tests/permission_selection_tests.rs", 282, "tokio::test", "#[tokio::test]", "async fn custom_permission_selection_uses_server_definition_and_preserves_state_on_rejection()");
  ("src/app/tests/permission_selection_tests.rs", 520, "tokio::test", "#[tokio::test]", "async fn accepted_permissions_survive_directory_change_before_notification() -> Result<()> {");
  ("src/app/tests/permission_shortcuts_tests.rs", 14, "tokio::test", "#[tokio::test]", "async fn permission_shortcut_rejections_leave_state_unchanged() -> Result<()> {");
  ("src/app/tests/permission_shortcuts_tests.rs", 71, "tokio::test", "#[tokio::test]", "async fn permission_shortcut_confirms_without_persisting() -> Result<()> {");
  ("src/app/tests/plugin_catalog.rs", 7, "tokio::test", "#[tokio::test]", "async fn successful_plugin_uninstall_dispatches_plugin_list_refresh() -> Result<()> {");
  ("src/app/tests/projectless_tests.rs", 11, "tokio::test", "#[tokio::test]", "async fn projectless_new_uses_the_reviewer_for_the_final_permissions() -> Result<()> {");
  ("src/app/tests/projectless_tests.rs", 76, "tokio::test", "#[tokio::test]", "async fn projectless_permissions_survive_session_transitions_without_trust() -> Result<()> {");
  ("src/app/tests/projectless_tests.rs", 303, "tokio::test", "#[tokio::test]", "async fn local_projectless_defaults_respect_trust_scope_and_explicit_settings() -> Result<()> {");
  ("src/app/tests/projectless_tests.rs", 308, "cfg", "#[cfg(target_os = \"windows\")]", "(\"\", false, \":read-only\", None, false),");
  ("src/app/tests/quick_dials_tests.rs", 8, "tokio::test", "#[tokio::test]", "async fn quick_dials_persist_save_replace_and_delete() -> Result<()> {");
  ("src/app/tests/quick_dials_tests.rs", 61, "tokio::test", "#[tokio::test]", "async fn quick_dials_respect_profile_and_external_ownership() -> Result<()> {");
  ("src/app/tests/quick_dials_tests.rs", 146, "tokio::test", "#[tokio::test]", "async fn quick_dial_write_failure_leaves_file_and_memory_unchanged() -> Result<()> {");
  ("src/app/tests/rate_limits.rs", 121, "tokio::test", "#[tokio::test]", "async fn remote_account_retries_without_params_on_legacy_server() -> Result<()> {");
  ("src/app/tests/rate_limits.rs", 161, "tokio::test", "#[tokio::test]", "async fn monthly_provider_notice_waits_for_fresh_spend_after_a_thread_switch() -> Result<()> {");
  ("src/app/tests/rate_limits.rs", 250, "tokio::test", "#[tokio::test]", "async fn provider_usage_refreshes_status_and_rejects_stale_thread_reads() -> Result<()> {");
  ("src/app/tests/rate_limits.rs", 551, "tokio::test", "#[tokio::test]", "async fn backend_banner_state_survives_widget_replacement() -> Result<()> {");
  ("src/app/tests/rate_limits.rs", 600, "tokio::test", "#[tokio::test]", "async fn accepted_rate_limit_read_updates_billing_after_its_status_card_is_gone() -> Result<()> {");
  ("src/app/tests/rate_limits.rs", 658, "tokio::test", "#[tokio::test]", "async fn rolling_workspace_hard_stops_invalidate_older_rate_limit_reads() -> Result<()> {");
  ("src/app/tests/rate_limits.rs", 716, "tokio::test", "#[tokio::test]", "async fn stale_rate_limit_reads_preserve_newer_workspace_hard_stop_for_every_origin() -> Result<()>");
  ("src/app/tests/rate_limits.rs", 846, "tokio::test", "#[tokio::test]", "async fn stale_rate_limit_read_does_not_dismiss_visible_workspace_advisory() -> Result<()> {");
  ("src/app/tests/rate_limits.rs", 903, "tokio::test", "#[tokio::test]", "async fn post_hard_stop_rate_limit_read_clears_recovered_workspace_limit() -> Result<()> {");
  ("src/app/tests/rate_limits.rs", 962, "tokio::test", "#[tokio::test]", "async fn failed_rate_limit_read_preserves_visible_backend_banner() -> Result<()> {");
  ("src/app/tests/rate_limits.rs", 1006, "tokio::test", "#[tokio::test]", "async fn backend_banner_reads_ignore_older_completions() -> Result<()> {");
  ("src/app/tests/realtime_handoff_e2e.rs", 26, "path", "#[path = \"voice_merge_tests.rs\"]", "mod voice_merge;");
  ("src/app/tests/realtime_handoff_e2e.rs", 29, "tokio::test", "#[tokio::test(flavor = \"multi_thread\", worker_threads = 2)]", "async fn delegated_core_events_keep_private_output_hidden_and_deliver_final_speech() -> Result<()> {");
  ("src/app/tests/realtime_requests.rs", 42, "test", "#[test]", "fn voice_snapshot_directory_keeps_header_width_for_windows_paths() {");
  ("src/app/tests/realtime_requests.rs", 147, "tokio::test", "#[tokio::test]", "async fn remote_voice_start_routes_v3_offer_and_effective_preference() -> Result<()> {");
  ("src/app/tests/realtime_requests.rs", 313, "tokio::test", "#[tokio::test]", "async fn voice_cancel_restart_only_attaches_the_new_attempt() -> Result<()> {");
  ("src/app/tests/realtime_requests.rs", 416, "tokio::test", "#[tokio::test]", "async fn shutdown_stops_backend_voice_once_through_app_server() -> Result<()> {");
  ("src/app/tests/realtime_requests.rs", 444, "tokio::test", "#[tokio::test]", "async fn stalled_sleep_stop_allows_the_app_to_process_the_logical_close() -> Result<()> {");
  ("src/app/tests/realtime_requests.rs", 486, "tokio::test", "#[tokio::test]", "async fn stalled_voice_stop_leaves_time_for_shutdown_unsubscribe() -> Result<()> {");
  ("src/app/tests/realtime_requests.rs", 519, "tokio::test", "#[tokio::test]", "async fn switching_agent_threads_preserves_backend_voice_and_routes_pending_speech() -> Result<()> {");
  ("src/app/tests/realtime_requests.rs", 674, "tokio::test", "#[tokio::test]", "async fn switching_threads_keeps_the_source_voice_partial_only_on_reattach() {");
  ("src/app/tests/realtime_requests.rs", 766, "tokio::test", "#[tokio::test]", "async fn queued_voice_caption_after_switch_returns_once_to_its_source_thread() {");
  ("src/app/tests/realtime_requests.rs", 906, "tokio::test", "#[tokio::test]", "async fn replay_reconciles_only_matching_voice_captions_one_for_one() {");
  ("src/app/tests/realtime_requests.rs", 991, "tokio::test", "#[tokio::test]", "async fn retained_caption_consumes_only_one_matching_answer_fallback_on_reattach() -> Result<()> {");
  ("src/app/tests/realtime_requests.rs", 1053, "tokio::test", "#[tokio::test]", "async fn inactive_voice_replay_is_bounded_and_discarded_with_its_thread() {");
  ("src/app/tests/realtime_requests.rs", 1094, "tokio::test", "#[tokio::test]", "async fn buffered_voice_items_reconcile_captions_after_thread_switch() {");
  ("src/app/tests/realtime_requests.rs", 1174, "tokio::test", "#[tokio::test]", "async fn unrendered_buffered_items_do_not_consume_retained_captions() {");
  ("src/app/tests/realtime_requests.rs", 1280, "tokio::test", "#[tokio::test]", "async fn switching_after_voice_ends_keeps_the_caption_for_display_and_replay() {");
  ("src/app/tests/realtime_requests.rs", 1311, "tokio::test", "#[tokio::test]", "async fn completed_voice_caption_survives_repeated_thread_replacement() {");
  ("src/app/tests/realtime_requests.rs", 1417, "tokio::test", "#[tokio::test]", "async fn inactive_caption_precedes_later_buffered_turn_without_start_event() {");
  ("src/app/tests/realtime_requests.rs", 1490, "tokio::test", "#[tokio::test]", "async fn rejected_realtime_speech_restores_the_delegated_final_answer() -> Result<()> {");
  ("src/app/tests/realtime_requests.rs", 1588, "tokio::test", "#[tokio::test]", "async fn switching_threads_retains_undelivered_voice_answer_after_replay_eviction() -> Result<()> {");
  ("src/app/tests/realtime_requests.rs", 1881, "tokio::test", "#[tokio::test]", "async fn delegated_final_speech_reaches_app_server_once_and_stale_speech_is_rejected() -> Result<()>");
  ("src/app/tests/realtime_requests.rs", 2075, "tokio::test", "#[tokio::test]", "async fn remote_voice_catalog_success_and_failure() -> Result<()> {");
  ("src/app/tests/realtime_requests.rs", 2163, "tokio::test", "#[tokio::test]", "async fn microphone_channel_is_persisted_locally_and_reloaded() -> Result<()> {");
  ("src/app/tests/realtime_requests.rs", 2205, "tokio::test", "#[tokio::test]", "async fn audio_devices_are_persisted_and_input_changes_clear_channels() -> Result<()> {");
  ("src/app/tests/realtime_requests.rs", 2275, "tokio::test", "#[tokio::test]", "async fn microphone_channel_is_machine_local_across_project_and_remote_transitions() -> Result<()> {");
  ("src/app/tests/realtime_requests.rs", 2337, "tokio::test", "#[tokio::test]", "async fn microphone_discovery_ignores_another_threads_completion() -> Result<()> {");
  ("src/app/tests/realtime_start.rs", 8, "tokio::test", "#[tokio::test]", "async fn cloud_voice_start_waits_off_ui_and_can_be_canceled() -> Result<()> {");
  ("src/app/tests/realtime_start.rs", 87, "tokio::test", "#[tokio::test]", "async fn rejected_voice_start_does_not_leave_local_capture_active() -> Result<()> {");
  ("src/app/tests/realtime_start.rs", 143, "tokio::test", "#[tokio::test]", "async fn rejected_voice_stop_clears_the_owned_session() -> Result<()> {");
  ("src/app/tests/realtime_start.rs", 175, "tokio::test", "#[tokio::test]", "async fn background_voice_closes_with_its_owner_not_the_visible_thread() -> Result<()> {");
  ("src/app/tests/realtime_start.rs", 216, "tokio::test", "#[tokio::test]", "async fn stopped_cloud_voice_replays_a_caption_queued_before_unsubscribe() -> Result<()> {");
  ("src/app/tests/realtime_start.rs", 299, "tokio::test", "#[tokio::test]", "async fn local_thread_removal_and_direct_voice_stop_use_their_respective_backends() -> Result<()> {");
  ("src/app/tests/realtime_start.rs", 335, "tokio::test", "#[tokio::test]", "async fn lifecycle_actions_stop_parked_voice_before_removing_owner() -> Result<()> {");
  ("src/app/tests/realtime_start.rs", 424, "tokio::test", "#[tokio::test]", "async fn voice_mute_shortcut_reaches_the_active_widget() -> Result<()> {");
  ("src/app/tests/reasoning_resume_tests.rs", 8, "tokio::test", "#[tokio::test]", "async fn resumed_reasoning_without_start_accepts_deltas_and_completion() {");
  ("src/app/tests/reasoning_resume_tests.rs", 118, "tokio::test", "#[tokio::test]", "async fn resumed_trailing_reasoning_is_kept_when_no_more_reasoning_arrives() {");
  ("src/app/tests/recap_generation_tests.rs", 61, "tokio::test", "#[tokio::test]", "async fn recap_generation_uses_bounded_structured_request_and_inserts_result() -> Result<()> {");
  ("src/app/tests/recap_generation_tests.rs", 231, "tokio::test", "#[tokio::test]", "async fn manual_recap_works_when_auto_recap_disabled() -> Result<()> {");
  ("src/app/tests/recap_generation_tests.rs", 340, "tokio::test", "#[tokio::test]", "async fn cloud_recap_stays_idle_and_reports_manual_unavailability() -> Result<()> {");
  ("src/app/tests/recap_generation_tests.rs", 379, "tokio::test", "#[tokio::test]", "async fn auto_recap_opt_out_blocks_requests_and_cleans_up_pending_start() -> Result<()> {");
  ("src/app/tests/recap_generation_tests.rs", 445, "tokio::test", "#[tokio::test]", "async fn recap_generation_uses_remote_workspace_cwd() -> Result<()> {");
  ("src/app/tests/recap_generation_tests.rs", 483, "tokio::test", "#[tokio::test]", "async fn temporary_recap_threads_disable_memories_and_remote_mcp_servers() -> Result<()> {");
  ("src/app/tests/recap_generation_tests.rs", 594, "tokio::test", "#[tokio::test]", "async fn recap_check_rejects_a_non_displayed_thread() -> Result<()> {");
  ("src/app/tests/recap_generation_tests.rs", 624, "tokio::test", "#[tokio::test]", "async fn recap_check_rejects_a_running_turn() -> Result<()> {");
  ("src/app/tests/resume_shutdown_tests.rs", 11, "tokio::test", "#[tokio::test]", "async fn thread_close_exits_only_when_displayed_thread_is_unloaded() -> Result<()> {");
  ("src/app/tests/resume_shutdown_tests.rs", 63, "tokio::test", "#[tokio::test]", "async fn failed_close_status_read_reconnects_remote_or_closes_embedded() -> Result<()> {");
  ("src/app/tests/safety_buffering.rs", 46, "derive", "#[derive(Clone, Copy, PartialEq, Eq)]", "enum SafetyRetryScenario {");
  ("src/app/tests/safety_buffering.rs", 179, "tokio::test", "#[tokio::test(flavor = \"multi_thread\", worker_threads = 2)]", "async fn safety_recourse_handles_a_policy_block() -> Result<()> {");
  ("src/app/tests/safety_buffering.rs", 368, "tokio::test", "#[tokio::test(flavor = \"multi_thread\", worker_threads = 2)]", "async fn active_turn_interrupt_is_nonblocking_and_coalesces_repeated_requests() -> Result<()> {");
  ("src/app/tests/safety_buffering.rs", 373, "tokio::test", "#[tokio::test(flavor = \"multi_thread\", worker_threads = 2)]", "async fn agents_overview_acknowledges_inactive_steer_before_interrupt() -> Result<()> {");
  ("src/app/tests/safety_buffering.rs", 416, "tokio::test", "#[tokio::test(flavor = \"multi_thread\", worker_threads = 2)]", "async fn returning_to_a_running_task_restores_its_partial_reply() -> Result<()> {");
  ("src/app/tests/safety_buffering.rs", 956, "tokio::test", "#[tokio::test(flavor = \"multi_thread\", worker_threads = 2)]", "async fn cold_command_center_opens_release_older_idle_roots() -> Result<()> {");
  ("src/app/tests/safety_buffering.rs", 1028, "tokio::test", "#[tokio::test(flavor = \"multi_thread\", worker_threads = 2)]", "async fn embedded_session_switch_routes_background_approval_and_restores_draft() -> Result<()> {");
  ("src/app/tests/safety_buffering.rs", 2217, "tokio::test", "#[tokio::test(flavor = \"multi_thread\", worker_threads = 2)]", "async fn safety_retry_forks_after_the_previous_turn_and_uses_faster_settings() -> Result<()> {");
  ("src/app/tests/safety_buffering.rs", 2228, "tokio::test", "#[tokio::test(flavor = \"multi_thread\", worker_threads = 2)]", "async fn safety_retry_preserves_a_committed_steer_from_the_interrupted_turn() -> Result<()> {");
  ("src/app/tests/safety_buffering.rs", 2239, "tokio::test", "#[tokio::test(flavor = \"multi_thread\", worker_threads = 2)]", "async fn safety_retry_forks_first_turn_and_continues_without_duplicating_prompt() -> Result<()> {");
  ("src/app/tests/safety_buffering.rs", 2250, "tokio::test", "#[tokio::test(flavor = \"multi_thread\", worker_threads = 2)]", "async fn safety_retry_can_retry_a_first_turn_a_second_time() -> Result<()> {");
  ("src/app/tests/safety_buffering.rs", 2261, "tokio::test", "#[tokio::test(flavor = \"multi_thread\", worker_threads = 2)]", "async fn safety_retry_replays_older_interruption_notices() -> Result<()> {");
  ("src/app/tests/safety_buffering.rs", 2272, "tokio::test", "#[tokio::test(flavor = \"multi_thread\", worker_threads = 2)]", "async fn safety_retry_branch_failure_preserves_unsent_draft() -> Result<()> {");
  ("src/app/tests/safety_buffering.rs", 2283, "tokio::test", "#[tokio::test(flavor = \"multi_thread\", worker_threads = 2)]", "async fn safety_retry_rejects_unsupported_permissions_before_interrupting() -> Result<()> {");
  ("src/app/tests/safety_buffering.rs", 2294, "tokio::test", "#[tokio::test(flavor = \"multi_thread\", worker_threads = 2)]", "async fn safety_retry_preserves_unconfirmed_permissions_on_its_first_turn() -> Result<()> {");
  ("src/app/tests/saved_chat_loading_tests.rs", 1, "cfg", "#![cfg(test)]", "use super::*;");
  ("src/app/tests/saved_chat_loading_tests.rs", 6, "tokio::test", "#[tokio::test]", "async fn docked_replay_finishes_while_skills_refresh_is_pending() -> Result<()> {");
  ("src/app/tests/saved_chat_loading_tests.rs", 99, "tokio::test", "#[tokio::test]", "async fn sidebar_reopens_saved_side_chat_after_restart() -> Result<()> {");
  ("src/app/tests/saved_chat_loading_tests.rs", 104, "tokio::test", "#[tokio::test]", "async fn closed_saved_chat_keeps_its_live_read_receipt_during_install() -> Result<()> {");
  ("src/app/tests/saved_chat_loading_tests.rs", 109, "tokio::test", "#[tokio::test]", "async fn saved_chat_replays_approval_after_a_stale_runtime_close() -> Result<()> {");
  ("src/app/tests/saved_chat_loading_tests.rs", 114, "tokio::test", "#[tokio::test]", "async fn fork_releases_a_provisional_saved_chat_on_its_original_connection() -> Result<()> {");
  ("src/app/tests/saved_chat_loading_tests.rs", 119, "tokio::test", "#[tokio::test]", "async fn saved_chat_retry_and_supersession_with_pending_requests() -> Result<()> {");
  ("src/app/tests/security_setup_tests.rs", 17, "tokio::test", "#[tokio::test]", "async fn security_setup_fetch_with_default_features_uses_authenticated_codex_endpoint() -> Result<()>");
  ("src/app/tests/security_setup_tests.rs", 198, "tokio::test", "#[tokio::test]", "async fn security_setup_skips_unavailable_or_mismatched_server_notice() -> Result<()> {");
  ("src/app/tests/session_lifecycle_requests.rs", 1, "path", "#[path = \"archived_thread_tests.rs\"]", "mod archived_thread_tests;");
  ("src/app/tests/session_lifecycle_requests.rs", 3, "path", "#[path = \"cloud_rows_tests.rs\"]", "mod cloud_rows;");
  ("src/app/tests/session_lifecycle_requests.rs", 5, "path", "#[path = \"dynamic_tool_test_support.rs\"]", "mod dynamic_tool_test_support;");
  ("src/app/tests/session_lifecycle_requests.rs", 58, "tokio::test", "#[tokio::test]", "async fn diff_result_matches_the_server_session_thread_and_cwd() -> Result<()> {");
  ("src/app/tests/session_lifecycle_requests.rs", 101, "tokio::test", "#[tokio::test]", "async fn late_startup_skills_do_not_overwrite_a_notification_refresh() -> Result<()> {");
  ("src/app/tests/session_lifecycle_requests.rs", 138, "tokio::test", "#[tokio::test]", "async fn cloud_refreshes_account_skills_without_a_skills_list_rpc() -> Result<()> {");
  ("src/app/tests/session_lifecycle_requests.rs", 213, "tokio::test", "#[tokio::test]", "async fn cloud_enter_recovers_drafts_from_server_receipts() -> Result<()> {");
  ("src/app/tests/session_lifecycle_requests.rs", 388, "tokio::test", "#[tokio::test]", "async fn failed_cloud_interrupt_can_be_retried_on_the_same_turn() -> Result<()> {");
  ("src/app/tests/session_lifecycle_requests.rs", 437, "tokio::test", "#[tokio::test]", "async fn passive_native_correction_preserves_rendered_markdown() -> Result<()> {");
  ("src/app/tests/session_lifecycle_requests.rs", 534, "tokio::test", "#[tokio::test]", "async fn passive_native_correction_retires_a_deferred_stream_fragment() -> Result<()> {");
  ("src/app/tests/session_lifecycle_requests.rs", 585, "tokio::test", "#[tokio::test]", "async fn recovered_native_tail_prints_before_a_pending_reply() -> Result<()> {");
  ("src/app/tests/session_lifecycle_requests.rs", 612, "tokio::test", "#[tokio::test]", "clippy::await_holding_invalid_type,");
  ("src/app/tests/session_lifecycle_requests.rs", 613, "expect", "#[expect( clippy::await_holding_invalid_type, reason = \"Exercise the recovery timeout while the history store is locked.\" )]", "async fn quiet_cloud_recovery_keeps_the_draft() -> Result<()> {");
  ("src/app/tests/session_lifecycle_requests.rs", 620, "derive", "#[derive(Clone, Copy, PartialEq)]", "enum HistoryCase {");
  ("src/app/tests/session_lifecycle_requests.rs", 646, "derive", "#[derive(Clone, Copy, PartialEq)]", "enum Receipt {");
  ("src/app/tests/session_lifecycle_requests.rs", 1674, "tokio::test", "#[tokio::test(start_paused = true)]", "async fn cloud_recovery_discards_a_reply_cut_short_by_steers() -> Result<()> {");
  ("src/app/tests/session_lifecycle_requests.rs", 1881, "tokio::test", "#[tokio::test]", "async fn cloud_question_draft_survives_a_partial_preload_until_its_outcome_arrives() {");
  ("src/app/tests/session_lifecycle_requests.rs", 1908, "tokio::test", "#[tokio::test]", "async fn replayed_start_and_question_cannot_reopen_a_settled_turn() {");
  ("src/app/tests/session_lifecycle_requests.rs", 1945, "tokio::test", "#[tokio::test]", "async fn superseded_question_draft_still_suppresses_a_replayed_skip() {");
  ("src/app/tests/session_lifecycle_requests.rs", 1968, "tokio::test", "#[tokio::test]", "async fn question_replay_keeps_drafts_only_for_the_same_successful_turn() {");
  ("src/app/tests/session_lifecycle_requests.rs", 2041, "tokio::test", "#[tokio::test]", "async fn cloud_async_question_reply_uses_cloud_admission() -> Result<()> {");
  ("src/app/tests/session_lifecycle_requests.rs", 2077, "derive", "#[derive(Clone, Copy, PartialEq, Eq)]", "enum Pages {");
  ("src/app/tests/session_lifecycle_requests.rs", 2091, "derive", "#[derive(Clone, Copy, PartialEq, Eq)]", "enum CatchUpAnswer {");
  ("src/app/tests/session_lifecycle_requests.rs", 2639, "tokio::test", "#[tokio::test]", "async fn cloud_startup_prompt_retries_before_queued_input_after_attachment_loss() -> Result<()> {");
  ("src/app/tests/session_lifecycle_requests.rs", 2718, "tokio::test", "#[tokio::test]", "async fn cloud_startup_loss_holds_input_and_preserves_event_order() -> Result<()> {");
  ("src/app/tests/session_lifecycle_requests.rs", 3198, "tokio::test", "#[tokio::test]", "async fn reopening_disconnected_cloud_thread_resumes_only_unsent_input() -> Result<()> {");
  ("src/app/tests/session_lifecycle_requests.rs", 3404, "tokio::test", "#[tokio::test]", "async fn cloud_resume_picker_reconciles_admitted_steers() -> Result<()> {");
  ("src/app/tests/session_lifecycle_requests.rs", 4382, "tokio::test", "#[tokio::test]", "async fn conventional_steer_defers_review_and_holds_a_lost_reply() -> Result<()> {");
  ("src/app/tests/session_lifecycle_requests.rs", 4536, "tokio::test", "#[tokio::test]", "async fn queued_start_rejection_restores_the_draft() -> Result<()> {");
  ("src/app/tests/session_lifecycle_requests.rs", 4627, "tokio::test", "#[tokio::test]", "async fn daybreak_refusal_switch_changes_only_the_offered_thread_without_resending() -> Result<()> {");
  ("src/app/tests/session_lifecycle_requests.rs", 4698, "tokio::test", "#[tokio::test]", "async fn daybreak_command_persists_and_confirms_each_selection() -> Result<()> {");
  ("src/app/tests/session_lifecycle_requests.rs", 5041, "tokio::test", "#[tokio::test]", "async fn returning_from_side_chat_reads_parent_only_when_reattaching() -> Result<()> {");
  ("src/app/tests/session_lifecycle_requests.rs", 5118, "tokio::test", "#[tokio::test]", "async fn same_thread_retry_keeps_subscription_and_restores_draft() -> Result<()> {");
  ("src/app/tests/session_lifecycle_requests.rs", 5190, "derive", "#[derive(Clone, Copy, Debug, Eq, PartialEq)]", "pub(super) enum HistoryCapabilities {");
  ("src/app/tests/session_lifecycle_requests.rs", 5284, "derive", "#[derive(Clone, Copy, PartialEq, Eq)]", "pub(super) enum RealtimeRequestBehavior {");
  ("src/app/tests/session_lifecycle_requests.rs", 5839, "tokio::test", "#[tokio::test]", "async fn fork_keeps_a_collapsed_question_draft_in_the_source_chat() -> Result<()> {");
  ("src/app/tests/session_lifecycle_requests.rs", 5880, "tokio::test", "#[tokio::test]", "async fn oss_daemon_resume_rejects_a_loaded_thread_using_another_provider() -> Result<()> {");
  ("src/app/tests/session_lifecycle_requests.rs", 5942, "tokio::test", "#[tokio::test]", "async fn approve_for_me_updates_only_the_initially_resumed_thread() -> Result<()> {");
  ("src/app/tests/session_lifecycle_requests.rs", 6061, "cfg", "#[cfg(unix)]", "{");
  ("src/app/tests/session_lifecycle_requests.rs", 6082, "tokio::test", "#[tokio::test]", "async fn first_prompt_counts_once_before_and_after_resume() -> Result<()> {");
  ("src/app/tests/session_lifecycle_requests.rs", 6139, "tokio::test", "#[tokio::test]", "async fn read_only_history_hides_the_statusline_until_interactive_resume() -> Result<()> {");
  ("src/app/tests/session_lifecycle_requests.rs", 6213, "tokio::test", "#[tokio::test]", "async fn cloud_resume_with_current_directory_needs_no_cwd_override() -> Result<()> {");
  ("src/app/tests/session_lifecycle_requests.rs", 6256, "tokio::test", "#[tokio::test]", "async fn in_app_resume_picker_uses_the_host_directory_from_local_and_cloud() -> Result<()> {");
  ("src/app/tests/session_lifecycle_requests.rs", 6323, "tokio::test", "#[tokio::test]", "async fn in_app_remote_resume_picker_lists_all_providers_after_provider_switch() -> Result<()> {");
  ("src/app/tests/session_lifecycle_requests.rs", 6369, "tokio::test", "#[tokio::test]", "async fn delete_current_thread_navigates_only_after_success() -> Result<()> {");
  ("src/app/tests/session_lifecycle_requests.rs", 6511, "tokio::test", "#[tokio::test]", "async fn external_transport_registers_dynamic_tools_and_finds_task_mentions() -> Result<()> {");
  ("src/app/tests/session_lifecycle_requests.rs", 6624, "tokio::test", "#[tokio::test]", "async fn embedded_archive_completes_after_opening_command_center() -> Result<()> {");
  ("src/app/tests/session_lifecycle_requests.rs", 6642, "tokio::test", "#[tokio::test]", "async fn archive_opens_command_center_before_the_server_replies() -> Result<()> {");
  ("src/app/tests/session_lifecycle_requests.rs", 6793, "tokio::test", "#[tokio::test]", "async fn archive_shows_progress_and_keeps_the_session_when_side_chat_cleanup_fails() -> Result<()> {");
  ("src/app/tests/session_lifecycle_requests.rs", 6798, "tokio::test", "#[tokio::test]", "async fn fullscreen_archive_progress_handles_terminal_shrink() -> Result<()> {");
  ("src/app/tests/session_lifecycle_requests.rs", 6891, "tokio::test", "#[tokio::test]", "async fn archive_current_thread_returns_to_agents() -> Result<()> {");
  ("src/app/tests/session_lifecycle_requests.rs", 7025, "tokio::test", "#[tokio::test]", "async fn local_daemon_registers_approval_gated_mcp_tools_for_both_start_paths() -> Result<()> {");
  ("src/app/tests/session_lifecycle_requests.rs", 7390, "tokio::test", "#[tokio::test]", "async fn local_mcp_respects_configured_servers_and_managed_requirements() -> Result<()> {");
  ("src/app/tests/session_lifecycle_requests.rs", 7458, "tokio::test", "#[tokio::test]", "async fn older_external_server_starts_without_unsupported_dynamic_tools_or_history() -> Result<()> {");
  ("src/app/tests/session_lifecycle_requests.rs", 7503, "tokio::test", "#[tokio::test]", "async fn embedded_server_dispatches_only_its_own_dynamic_tools() -> Result<()> {");
  ("src/app/tests/session_lifecycle_requests.rs", 7547, "tokio::test", "#[tokio::test]", "async fn dynamic_tool_requests_ignore_other_namespaces_and_dispatch_tui_namespace() -> Result<()> {");
  ("src/app/tests/session_lifecycle_requests.rs", 8150, "tokio::test", "#[tokio::test]", "async fn older_pagination_reconciles_review_prompts_across_page_boundaries() -> Result<()> {");
  ("src/app/tests/session_lifecycle_requests.rs", 8361, "tokio::test", "#[tokio::test]", "async fn transcript_alt_beginning_loads_every_older_history_page() -> Result<()> {");
  ("src/app/tests/session_lifecycle_requests.rs", 8548, "tokio::test", "#[tokio::test]", "async fn remote_legacy_history_start_negotiates_once_for_resume_and_fork() -> Result<()> {");
  ("src/app/tests/session_lifecycle_requests.rs", 8650, "tokio::test", "#[tokio::test]", "async fn remote_legacy_history_start_retries_unsupported_paginated_variant() -> Result<()> {");
  ("src/app/tests/session_lifecycle_requests.rs", 8675, "derive", "#[derive(Clone, Copy, Debug, Eq, PartialEq)]", "enum LegacyHistoryRequest {");
  ("src/app/tests/session_lifecycle_requests.rs", 8735, "tokio::test", "#[tokio::test]", "async fn remote_legacy_history_resume_retries_generic_method_not_found() -> Result<()> {");
  ("src/app/tests/session_lifecycle_requests.rs", 8743, "tokio::test", "#[tokio::test]", "async fn remote_legacy_history_fork_avoids_unsupported_fields() -> Result<()> {");
  ("src/app/tests/session_lifecycle_requests.rs", 8748, "tokio::test", "#[tokio::test]", "async fn paginated_fork_survives_post_response_hydration_failure() -> Result<()> {");
  ("src/app/tests/session_lifecycle_requests.rs", 8787, "tokio::test", "#[tokio::test]", "async fn underfilled_scrollback_fetches_older_pages_without_opening_the_transcript() -> Result<()> {");
  ("src/app/tests/session_lifecycle_requests.rs", 9083, "tokio::test", "#[tokio::test]", "async fn paginated_workflows_never_request_full_thread_history() -> Result<()> {");
  ("src/app/tests/session_lifecycle_requests.rs", 9184, "tokio::test", "#[tokio::test]", "async fn agents_overview_stop_uses_history_mode_for_turn_lookup() -> Result<()> {");
  ("src/app/tests/session_lifecycle_requests.rs", 9238, "tokio::test", "#[tokio::test]", "async fn agents_overview_seeds_loaded_threads_when_recent_listing_is_unavailable() -> Result<()> {");
  ("src/app/tests/session_lifecycle_requests.rs", 9385, "tokio::test", "#[tokio::test]", "async fn agents_overview_stop_uses_full_history_after_legacy_negotiation() -> Result<()> {");
  ("src/app/tests/session_lifecycle_requests.rs", 9419, "tokio::test", "#[tokio::test]", "async fn cold_paginated_subagent_transcript_excludes_inherited_parent_history() -> Result<()> {");
  ("src/app/tests/session_lifecycle_requests.rs", 9612, "tokio::test", "#[tokio::test]", "async fn managed_worktree_transitions_bind_owner_and_preserve_only_fork_history() -> Result<()> {");
  ("src/app/tests/session_lifecycle_requests.rs", 10222, "test", "#[test]", "fn changing_directory_preserves_project_trust_permissions_history_and_hooks() -> Result<()> {");
  ("src/app/tests/session_lifecycle_requests.rs", 10774, "test", "#[test]", "fn fresh_session_keeps_its_name_and_draft_when_cycling_backends() -> Result<()> {");
  ("src/app/tests/session_lifecycle_requests.rs", 11024, "test", "#[test]", "fn session_lifecycle_avoids_redundant_subagent_metadata_reads() -> Result<()> {");
  ("src/app/tests/session_lifecycle_requests.rs", 11342, "path", "#[path = \"new_session_tests.rs\"]", "mod new_session_tests;");
  ("src/app/tests/session_lifecycle_requests.rs", 11344, "path", "#[path = \"startup_defaults_tests.rs\"]", "mod startup_defaults_tests;");
  ("src/app/tests/session_lifecycle_requests.rs", 11347, "tokio::test", "#[tokio::test]", "async fn external_writer_escape_preserves_snapshot_and_explicit_quits() -> Result<()> {");
  ("src/app/tests/session_lifecycle_requests.rs", 11431, "tokio::test", "#[tokio::test]", "async fn command_center_read_only_open_requests_and_failure_preservation() -> Result<()> {");
  ("src/app/tests/session_lifecycle_requests.rs", 11660, "path", "#[path = \"backend_ownership_tests.rs\"]", "mod backend_ownership_tests;");
  ("src/app/tests/session_lifecycle_requests.rs", 11663, "tokio::test", "#[tokio::test]", "async fn provider_error_preserves_partial_history_notice() -> Result<()> {");
  ("src/app/tests/session_lifecycle_requests.rs", 11734, "tokio::test", "#[tokio::test]", "async fn snapshot_thread_switch_discards_queued_previous_history() -> Result<()> {");
  ("src/app/tests/side_chat_policy_tests.rs", 3, "cfg", "#![cfg(test)]", "use super::*;");
  ("src/app/tests/side_chat_policy_tests.rs", 59, "tokio::test", "#[tokio::test]", "async fn temporary_side_chat_sends_policy_on_its_first_request() -> Result<()> {");
  ("src/app/tests/side_chat_policy_tests.rs", 64, "tokio::test", "#[tokio::test]", "async fn saved_side_chats_preserve_the_parent_prefix_and_retire_persistent_mode() -> Result<()> {");
  ("src/app/tests/side_chat_policy_tests.rs", 173, "tokio::test", "#[tokio::test]", "async fn temporary_side_archive_warns_about_queued_input_and_keeps_chat_on_failure() -> Result<()> {");
  ("src/app/tests/side_chat_policy_tests.rs", 265, "tokio::test", "#[tokio::test(flavor = \"multi_thread\", worker_threads = 2)]", "async fn saved_side_chat_title_uses_only_its_first_direct_input() -> Result<()> {");
  ("src/app/tests/side_chat_policy_tests.rs", 397, "tokio::test", "#[tokio::test(flavor = \"multi_thread\", worker_threads = 2)]", "async fn a_parked_side_chat_finishes_on_its_original_backend() -> Result<()> {");
  ("src/app/tests/side_chat_policy_tests.rs", 403, "tokio::test", "#[tokio::test(flavor = \"multi_thread\", worker_threads = 2)]", "async fn a_lagged_side_chat_buffers_updates_without_changing_the_detached_editor() -> Result<()> {");
  ("src/app/tests/side_chat_policy_tests.rs", 408, "tokio::test", "#[tokio::test(flavor = \"multi_thread\", worker_threads = 2)]", "async fn a_side_history_page_survives_another_backends_reconnect() -> Result<()> {");
  ("src/app/tests/side_chat_policy_tests.rs", 413, "tokio::test", "#[tokio::test(flavor = \"multi_thread\", worker_threads = 2)]", "async fn leaving_a_selected_side_for_another_root_preserves_its_editor() -> Result<()> {");
  ("src/app/tests/side_chat_policy_tests.rs", 654, "tokio::test", "#[tokio::test]", "async fn reopening_a_saved_side_chat_restores_search_only_on_cold_resume() -> Result<()> {");
  ("src/app/tests/side_chat_policy_tests.rs", 709, "tokio::test", "#[tokio::test]", "async fn pending_scrollback_switch_keeps_pasted_input_in_the_source_draft() -> Result<()> {");
  ("src/app/tests/side_chat_policy_tests.rs", 783, "tokio::test", "#[tokio::test]", "async fn scrollback_cycles_saved_side_chats_after_resume() -> Result<()> {");
  ("src/app/tests/side_chat_policy_tests.rs", 955, "tokio::test", "#[tokio::test]", "async fn overview_delete_removes_only_verified_saved_side_chats() -> Result<()> {");
  ("src/app/tests/side_chat_policy_tests.rs", 999, "tokio::test", "#[tokio::test(flavor = \"multi_thread\", worker_threads = 2)]", "async fn reselecting_a_rebound_side_chat_restores_evicted_history() -> Result<()> {");
  ("src/app/tests/sidebar_chooser_hover_tests.rs", 1, "cfg", "#![cfg(test)]", "use super::*;");
  ("src/app/tests/sidebar_chooser_hover_tests.rs", 6, "tokio::test", "#[tokio::test]", "async fn hovering_a_saved_chat_highlights_both_lines_without_moving_selection() -> Result<()> {");
  ("src/app/tests/sidebar_file_path_tests.rs", 1, "cfg", "#![cfg(test)]", "use super::key_chords::press;");
  ("src/app/tests/sidebar_file_path_tests.rs", 11, "cfg", "#[cfg(not(windows))]", "struct SplitLinks {");
  ("src/app/tests/sidebar_file_path_tests.rs", 23, "cfg", "#[cfg(not(windows))]", "async fn split_links(remote: Option<PaneFocus>) -> Result<SplitLinks> {");
  ("src/app/tests/sidebar_file_path_tests.rs", 123, "cfg", "#[cfg(not(windows))]", "async fn clicking_a_file_in_the_other_chat_opens_the_file_under_the_pointer() -> Result<()> {");
  ("src/app/tests/sidebar_file_path_tests.rs", 124, "tokio::test", "#[tokio::test]", "async fn clicking_a_file_in_the_other_chat_opens_the_file_under_the_pointer() -> Result<()> {");
  ("src/app/tests/sidebar_file_path_tests.rs", 207, "cfg", "#[cfg(not(windows))]", "async fn passive_drag_preserves_find_and_owns_copy() -> Result<()> {");
  ("src/app/tests/sidebar_file_path_tests.rs", 208, "tokio::test", "#[tokio::test]", "async fn passive_drag_preserves_find_and_owns_copy() -> Result<()> {");
  ("src/app/tests/sidebar_file_path_tests.rs", 239, "cfg", "#[cfg(not(windows))]", "async fn file_labels_follow_the_source_workspace_in_both_panes() -> Result<()> {");
  ("src/app/tests/sidebar_file_path_tests.rs", 240, "tokio::test", "#[tokio::test]", "async fn file_labels_follow_the_source_workspace_in_both_panes() -> Result<()> {");
  ("src/app/tests/sidebar_file_path_tests.rs", 272, "cfg", "#[cfg(not(windows))]", "async fn passive_file_error_belongs_to_the_source_chat() -> Result<()> {");
  ("src/app/tests/sidebar_file_path_tests.rs", 273, "tokio::test", "#[tokio::test]", "async fn passive_file_error_belongs_to_the_source_chat() -> Result<()> {");
  ("src/app/tests/sidebar_file_path_tests.rs", 348, "tokio::test", "#[tokio::test]", "async fn sidebar_file_path_escape_requires_focus_but_mouse_back_does_not() -> Result<()> {");
  ("src/app/tests/sidebar_file_path_tests.rs", 408, "tokio::test", "#[tokio::test]", "async fn sidebar_file_path_body_click_focuses_without_bypassing_pending_chord() -> Result<()> {");
  ("src/app/tests/sidebar_file_path_tests.rs", 460, "tokio::test", "#[tokio::test]", "async fn parking_preserves_link_rows_under_the_current_preview_policy() -> Result<()> {");
  ("src/app/tests/startup.rs", 20, "tokio::test", "#[tokio::test]", "async fn windows_sandbox_setup_uses_local_app_server_connection() {");
  ("src/app/tests/startup.rs", 40, "tokio::test", "#[tokio::test]", "async fn windows_sandbox_setup_uses_observed_thread_host() {");
  ("src/app/tests/startup.rs", 85, "tokio::test", "#[tokio::test]", "async fn uncertain_windows_sandbox_setup_keeps_intent_and_input_locked() {");
  ("src/app/tests/startup.rs", 134, "tokio::test", "#[tokio::test]", "async fn windows_sandbox_setup_completion_requires_matching_pending_mode() -> Result<()> {");
  ("src/app/tests/startup.rs", 225, "tokio::test", "#[tokio::test]", "async fn late_startup_palette_refreshes_only_automatic_theme() {");
  ("src/app/tests/startup.rs", 262, "tokio::test", "#[tokio::test]", "async fn terminal_color_probe_waits_for_startup_sandbox_choice() {");
  ("src/app/tests/startup.rs", 293, "test", "#[test]", "fn startup_waiting_gate_is_only_for_fresh_or_exit_session_selection() {");
  ("src/app/tests/startup.rs", 332, "test", "#[test]", "fn startup_paused_goal_prompt_gate_is_only_for_quiet_resume() {");
  ("src/app/tests/startup.rs", 374, "test", "#[test]", "fn startup_waiting_gate_holds_active_thread_events_until_primary_thread_configured() {");
  ("src/app/tests/startup.rs", 409, "test", "#[test]", "fn startup_waiting_gate_not_applied_for_resume_or_fork_session_selection() {");
  ("src/app/tests/startup.rs", 439, "tokio::test", "#[tokio::test]", "async fn queued_startup_requests_block_terminal_input_after_draft_handoff() -> Result<()> {");
  ("src/app/tests/startup.rs", 515, "tokio::test", "#[tokio::test]", "async fn queued_startup_requests_block_draft_restore_until_drained() -> Result<()> {");
  ("src/app/tests/startup.rs", 564, "tokio::test", "#[tokio::test]", "async fn startup_draft_handoff_keeps_approval_shortcuts_in_recently_active_composer() -> Result<()>");
  ("src/app/tests/startup.rs", 614, "tokio::test", "#[tokio::test]", "async fn startup_draft_delayed_approval_becomes_protected_on_redraw() -> Result<()> {");
  ("src/app/tests/startup.rs", 702, "tokio::test", "#[tokio::test]", "async fn remotely_resolved_startup_approvals_release_the_draft_after_the_last_request() -> Result<()>");
  ("src/app/tests/startup.rs", 772, "tokio::test", "#[tokio::test]", "async fn later_thread_approval_preserves_input_after_startup_boundary_ends() -> Result<()> {");
  ("src/app/tests/startup.rs", 827, "cfg", "#[cfg(unix)]", "async fn unattended_modals_survive_unfinished_terminal_input() -> Result<()> {");
  ("src/app/tests/startup.rs", 828, "tokio::test", "#[tokio::test]", "async fn unattended_modals_survive_unfinished_terminal_input() -> Result<()> {");
  ("src/app/tests/startup.rs", 1123, "tokio::test", "#[tokio::test]", "async fn auto_declined_mcp_elicitations_do_not_leave_startup_quarantine_armed() {");
  ("src/app/tests/startup.rs", 1182, "tokio::test", "#[tokio::test]", "async fn startup_draft_handoff_protects_delayed_question_until_resolved() -> Result<()> {");
  ("src/app/tests/startup.rs", 1249, "tokio::test", "#[tokio::test]", "async fn fresh_startup_thread_drains_buffered_approval_before_draft_handoff() -> Result<()> {");
  ("src/app/tests/startup.rs", 1335, "tokio::test", "#[tokio::test]", "async fn queued_startup_app_event_owns_protected_view_before_draft_restore() -> Result<()> {");
  ("src/app/tests/startup.rs", 1384, "tokio::test", "#[tokio::test]", "async fn known_thread_started_preserves_session_without_reading_unmaterialized_rollout() {");
  ("src/app/tests/startup.rs", 1473, "tokio::test", "#[tokio::test]", "async fn startup_thread_started_submits_queued_startup_input() {");
  ("src/app/tests/startup.rs", 1537, "tokio::test", "#[tokio::test]", "async fn fresh_startup_notice_follows_session_attachment() {");
  ("src/app/tests/startup.rs", 1585, "tokio::test", "#[tokio::test]", "async fn remote_overview_startup_hides_disabled_older_server_notice() -> Result<()> {");
  ("src/app/tests/startup.rs", 1658, "tokio::test", "#[tokio::test]", "async fn startup_thread_started_discards_another_threads_buffered_events() {");
  ("src/app/tests/startup.rs", 1725, "tokio::test", "#[tokio::test]", "async fn startup_thread_started_does_not_replay_resolved_approval() -> Result<()> {");
  ("src/app/tests/startup.rs", 1773, "tokio::test", "#[tokio::test]", "async fn subagent_approval_respects_root_ownership() -> Result<()> {");
  ("src/app/tests/startup.rs", 1893, "tokio::test", "#[tokio::test]", "async fn startup_thread_start_failure_returns_error() {");
  ("src/app/tests/startup.rs", 1925, "test", "#[test]", "fn stale_startup_thread_started_removes_local_routing_state() -> Result<()> {");
  ("src/app/tests/startup.rs", 1989, "tokio::test", "#[tokio::test]", "async fn ignore_same_thread_resume_reports_noop_for_current_thread() {");
  ("src/app/tests/startup.rs", 2022, "tokio::test", "#[tokio::test]", "async fn ignore_same_thread_resume_allows_reattaching_displayed_inactive_thread() {");
  ("src/app/tests/startup.rs", 2041, "tokio::test", "#[tokio::test]", "async fn ignore_same_thread_resume_allows_retrying_read_only_view() -> Result<()> {");
  ("src/app/tests/startup.rs", 2088, "tokio::test", "#[tokio::test]", "async fn read_only_startup_keeps_initial_prompt_as_draft() -> Result<()> {");
  ("src/app/tests/startup.rs", 2125, "tokio::test", "#[tokio::test]", "async fn windows_sandbox_config_refresh_uses_connected_server() -> Result<()> {");
  ("src/app/tests/startup.rs", 2191, "derive", "#[derive(Clone, Copy)]", "enum ProviderResumeRoute {");
  ("src/app/tests/startup.rs", 2198, "tokio::test", "#[tokio::test]", "async fn provider_resume_keeps_history_readable_and_retries_after_configuration_restored()");
  ("src/app/tests/startup.rs", 2204, "tokio::test", "#[tokio::test]", "async fn provider_resume_retries_via_overview_preserve_fresh_errors_and_drafts() -> Result<()> {");
  ("src/app/tests/startup.rs", 2209, "tokio::test", "#[tokio::test]", "async fn provider_resume_retries_via_picker_preserve_fresh_errors_and_drafts() -> Result<()> {");
  ("src/app/tests/startup.rs", 2319, "tokio::test", "#[tokio::test]", "async fn cloud_switch_wait_applies_navigation_before_polling_terminal_input() -> Result<()> {");
  ("src/app/tests/startup_defaults_tests.rs", 75, "tokio::test", "#[tokio::test]", "async fn cloud_login_completed_behind_a_modal_is_rechecked() {");
  ("src/app/tests/startup_defaults_tests.rs", 85, "tokio::test", "#[tokio::test]", "async fn agents_overview_startup_restores_saved_grouping_and_lists_late_cloud_threads() -> Result<()>");
  ("src/app/tests/startup_defaults_tests.rs", 188, "tokio::test", "#[tokio::test]", "async fn cli_fork_omits_implicit_model_and_effort() -> Result<()> {");
  ("src/app/tests/startup_defaults_tests.rs", 347, "tokio::test", "#[tokio::test]", "async fn fresh_startup_uses_server_defaults_with_explicit_and_managed_precedence() -> Result<()> {");
  ("src/app/tests/startup_defaults_tests.rs", 870, "tokio::test", "#[tokio::test]", "async fn first_prompt_uses_the_workspace_selected_after_startup() -> Result<()> {");
  ("src/app/tests/startup_defaults_tests.rs", 920, "test", "#[test]", "fn daybreak_off_respects_server_only_command_auth_on_first_turn() -> Result<()> {");
  ("src/app/tests/startup_defaults_tests.rs", 993, "tokio::test", "#[tokio::test]", "async fn fresh_startup_reads_destination_and_cleared_model_uses_catalog() -> Result<()> {");
  ("src/app/tests/startup_defaults_tests.rs", 1167, "test", "#[test]", "fn fresh_startup_observes_config_edits_after_directory_trust() -> Result<()> {");
  ("src/app/tests/startup_defaults_tests.rs", 1231, "test", "#[test]", "fn startup_reads_server_defaults_before_starting_thread() -> Result<()> {");
  ("src/app/tests/startup_defaults_tests.rs", 1312, "test", "#[test]", "fn cloud_startup_sends_the_initial_prompt_to_the_new_thread() -> Result<()> {");
  ("src/app/tests/startup_defaults_tests.rs", 1398, "tokio::test", "#[tokio::test]", "async fn startup_read_failure_exits_before_thread_creation() -> Result<()> {");
  ("src/app/tests/startup_defaults_tests.rs", 1433, "tokio::test", "#[tokio::test]", "async fn startup_failure_shuts_down_every_initial_backend() -> Result<()> {");
  ("src/app/tests/startup_frame_tests.rs", 19, "tokio::test", "#[tokio::test]", "async fn getting_started_disappears_on_first_submission() -> Result<()> {");
  ("src/app/tests/startup_frame_tests.rs", 66, "tokio::test", "#[tokio::test]", "async fn getting_started_survives_startup_notices_until_queued_command_runs() -> Result<()> {");
  ("src/app/tests/startup_frame_tests.rs", 124, "tokio::test", "#[tokio::test]", "async fn startup_draft_shortcut_guide_stays_inside_the_conversation() -> Result<()> {");
  ("src/app/tests/startup_frame_tests.rs", 162, "tokio::test", "#[tokio::test]", "async fn owned_startup_hides_tip_in_transcript() -> Result<()> {");
  ("src/app/tests/startup_frame_tests.rs", 238, "tokio::test", "#[tokio::test]", "async fn owned_startup_preserves_loading_until_resume_replay_is_applied() -> Result<()> {");
  ("src/app/tests/startup_frame_tests.rs", 315, "tokio::test", "#[tokio::test]", "async fn owned_startup_renders_visible_decisions_and_overview_before_pending_events() -> Result<()>");
  ("src/app/tests/startup_frame_tests.rs", 347, "tokio::test", "#[tokio::test]", "async fn inline_startup_still_renders_with_pending_history() -> Result<()> {");
  ("src/app/tests/startup_warnings_tests.rs", 45, "tokio::test", "#[tokio::test]", "async fn deprecation_delivery_deduplicates_retained_transcript() -> Result<()> {");
  ("src/app/tests/startup_warnings_tests.rs", 142, "tokio::test", "#[tokio::test]", "async fn startup_warnings_preserve_stream_repair_and_backtrack_selection() -> Result<()> {");
  ("src/app/tests/startup_warnings_tests.rs", 185, "tokio::test", "#[tokio::test]", "async fn mcp_startup_summary_counts_servers_and_sign_in_subset() -> Result<()> {");
  ("src/app/tests/startup_warnings_tests.rs", 236, "tokio::test", "#[tokio::test]", "async fn startup_warnings_wait_for_splash_and_coalesce_with_full_details() -> Result<()> {");
  ("src/app/tests/startup_warnings_tests.rs", 265, "tokio::test", "#[tokio::test]", "async fn startup_skill_load_order_preserves_runtime_error_recurrence() -> Result<()> {");
  ("src/app/tests/stream_animation_tests.rs", 8, "tokio::test", "#[tokio::test]", "async fn stream_animation_preserves_pacing_and_discards_stopped_ticks() -> Result<()> {");
  ("src/app/tests/stream_animation_tests.rs", 56, "tokio::test", "#[tokio::test]", "async fn inline_streamed_table_stays_visible_until_history_is_painted() -> Result<()> {");
  ("src/app/tests/streaming_interleave_e2e.rs", 19, "tokio::test", "#[tokio::test(flavor = \"multi_thread\", worker_threads = 2)]", "async fn command_start_before_message_completion_does_not_duplicate_preamble() -> Result<()> {");
  ("src/app/tests/thread_usage.rs", 58, "tokio::test", "#[tokio::test]", "async fn account_updated_with_backend_only_auth_enables_thread_usage() -> Result<()> {");
  ("src/app/tests/thread_usage.rs", 98, "tokio::test", "#[tokio::test]", "async fn quota_reply_updates_account_in_open_status_view() -> Result<()> {");
  ("src/app/tests/thread_usage.rs", 153, "tokio::test", "#[tokio::test]", "async fn thread_usage_reply_updates_only_the_open_status_modal() -> Result<()> {");
  ("src/app/tests/transcript_composer.rs", 44, "tokio::test", "#[tokio::test]", "async fn proposed_plan_preserves_interleaved_warnings_in_transcript_and_reflow() -> Result<()> {");
  ("src/app/tests/transcript_composer.rs", 99, "tokio::test", "#[tokio::test]", "async fn interleaved_notices_preserve_the_answer_in_transcript_and_reflow() -> Result<()> {");
  ("src/app/tests/transcript_composer.rs", 174, "tokio::test", "#[tokio::test]", "async fn analytics_preserves_the_draft_and_retains_the_view_on_reopen() -> Result<()> {");
  ("src/app/tests/transcript_composer.rs", 226, "tokio::test", "#[tokio::test]", "async fn analytics_menu_reopen_preserves_navigation_and_explicit_view_selects_summary() -> Result<()>");
  ("src/app/tests/transcript_composer.rs", 322, "tokio::test", "#[tokio::test]", "async fn analytics_keeps_queued_and_late_startup_history_out_of_the_overlay() -> Result<()> {");
  ("src/app/tests/transcript_composer.rs", 357, "tokio::test", "#[tokio::test]", "async fn transcript_flag_off_preserves_viewer_and_backtracking() -> Result<()> {");
  ("src/app/tests/transcript_composer.rs", 488, "tokio::test", "#[tokio::test]", "async fn transcript_viewer_close_repaints_preserved_inline_draft() -> Result<()> {");
  ("src/app/tests/transcript_selection.rs", 7, "tokio::test", "#[tokio::test]", "async fn text_selection_temporarily_replaces_the_rendered_backtrack_highlight() -> Result<()> {");
  ("src/app/tests/transcript_selection.rs", 99, "tokio::test", "#[tokio::test]", "async fn offline_selection_reserves_keys_and_preserves_draft_and_backtrack_state() -> Result<()> {");
  ("src/app/tests/transcript_selection.rs", 184, "tokio::test", "#[tokio::test]", "async fn markdown_key_marks_whole_cells_in_the_transcript_overlay() -> Result<()> {");
  ("src/app/tests/turn_submission.rs", 14, "tokio::test", "#[tokio::test]", "async fn cloud_admission_keeps_tab_input_queued_until_the_admitted_turn_finishes() {");
  ("src/app/tests/turn_submission.rs", 78, "tokio::test", "#[tokio::test]", "async fn worktree_creation_rejects_untrusted_source_before_allocation() -> Result<()> {");
  ("src/app/tests/turn_submission.rs", 126, "tokio::test", "#[tokio::test]", "async fn worktree_creation_rejects_running_agent_and_terminal_before_allocation() -> Result<()> {");
  ("src/app/tests/turn_submission.rs", 187, "tokio::test", "#[tokio::test]", "async fn turn_start_failure_is_shown_without_exiting() -> Result<()> {");
  ("src/app/tests/turn_submission.rs", 239, "tokio::test", "#[tokio::test]", "async fn misalignment_policy_blocks_queued_turns_and_goal_resumption() -> Result<()> {");
  ("src/app/tests/turn_submission.rs", 364, "tokio::test", "#[tokio::test]", "async fn misalignment_policy_in_parent_stops_active_side_conversation() -> Result<()> {");
  ("src/app/tests/turn_submission.rs", 407, "tokio::test", "#[tokio::test]", "async fn launch_permissions_preserve_server_owned_constrained_profile() -> Result<()> {");
  ("src/app/tests/turn_submission.rs", 476, "tokio::test", "#[tokio::test]", "async fn unsupported_legacy_permissions_are_shown_without_exiting() -> Result<()> {");
  ("src/app/tests/turn_submission.rs", 582, "tokio::test", "#[tokio::test]", "async fn interrupt_after_steer_commit_follows_the_displayed_preview() -> Result<()> {");
  ("src/app/tests/unavailable_commands_tests.rs", 7, "tokio::test", "#[tokio::test]", "async fn cloud_shell_command_reports_error_and_allows_next_prompt() -> Result<()> {");
  ("src/app/tests/unavailable_commands_tests.rs", 59, "tokio::test", "#[tokio::test]", "async fn unavailable_thread_routes_local_and_recovery_commands() -> Result<()> {");
  ("src/app/tests/unavailable_commands_tests.rs", 193, "tokio::test", "#[tokio::test]", "async fn unavailable_thread_new_and_clear_start_a_writable_session() -> Result<()> {");
  ("src/app/tests/unavailable_commands_tests.rs", 262, "tokio::test", "#[tokio::test]", "async fn argument_popup_tracks_thread_availability_before_the_next_key() -> Result<()> {");
  ("src/app/tests/user_verification_routes_tests.rs", 41, "tokio::test", "#[tokio::test]", "async fn inactive_thread_user_verification_replays_queued_request_once() -> Result<()> {");
  ("src/app/tests/user_verification_routes_tests.rs", 105, "tokio::test", "#[tokio::test]", "async fn side_toggle_surfaces_pending_verification_from_an_inactive_thread() -> Result<()> {");
  ("src/app/tests/user_verification_routes_tests.rs", 171, "tokio::test", "#[tokio::test]", "async fn discarding_side_cancels_verification_and_ignores_late_proof() -> Result<()> {");
  ("src/app/tests/user_verification_routes_tests.rs", 225, "tokio::test", "#[tokio::test]", "async fn inactive_thread_user_verification_preserves_foreground_stream() -> Result<()> {");
  ("src/app/tests/user_verification_routes_tests.rs", 352, "tokio::test", "#[tokio::test]", "async fn active_thread_user_verification_cancels_through_original_request() {");
  ("src/app/tests/view_routing_tests.rs", 1, "cfg", "#![cfg(test)]", "//! Exercise the production mailbox across widget binding, replacement and recovery.");
  ("src/app/tests/view_routing_tests.rs", 72, "tokio::test", "#[tokio::test]", "async fn navigation_releases_older_idle_roots_but_keeps_working_roots() -> Result<()> {");
  ("src/app/tests/view_routing_tests.rs", 77, "tokio::test", "#[tokio::test]", "async fn cold_open_releases_idle_roots_while_retaining_the_current_task() -> Result<()> {");
  ("src/app/tests/view_routing_tests.rs", 216, "tokio::test", "#[tokio::test]", "async fn connector_changes_invalidate_parked_views_on_their_backend() -> Result<()> {");
  ("src/app/tests/view_routing_tests.rs", 250, "tokio::test", "#[tokio::test]", "async fn invalidated_root_unsubscribes_only_after_its_child_and_request_finish() -> Result<()> {");
  ("src/app/tests/view_routing_tests.rs", 364, "tokio::test", "#[tokio::test]", "async fn callbacks_follow_the_original_widget_until_replaced() -> Result<()> {");
  ("src/app/tests/view_routing_tests.rs", 401, "tokio::test", "#[tokio::test]", "async fn parked_editors_apply_account_updates_only_to_compatible_providers() -> Result<()> {");
  ("src/app/tests/view_routing_tests.rs", 464, "tokio::test", "#[tokio::test]", "async fn parked_tool_preserves_native_output_order() -> Result<()> {");
  ("src/app/tests/view_routing_tests.rs", 533, "tokio::test", "#[tokio::test]", "async fn parked_view_coalesces_refreshes_and_expires_navigation() -> Result<()> {");
  ("src/app/tests/view_routing_tests.rs", 625, "tokio::test", "#[tokio::test]", "async fn warm_cloud_editors_keep_their_own_plugin_picker_refresh() -> Result<()> {");
  ("src/app/tests/view_routing_tests.rs", 740, "tokio::test", "#[tokio::test]", "async fn parked_inventory_keeps_every_request_and_result() -> Result<()> {");
  ("src/app/tests/view_routing_tests.rs", 789, "tokio::test", "#[tokio::test(start_paused = true)]", "async fn slow_cloud_login_hides_rows_until_the_same_check_finishes() -> Result<()> {");
  ("src/app/tests/view_routing_tests.rs", 828, "tokio::test", "#[tokio::test]", "async fn cloud_skill_lookup_survives_editor_replacement_and_stays_with_its_account() -> Result<()> {");
  ("src/app/tests/view_routing_tests.rs", 998, "tokio::test", "#[tokio::test]", "async fn widget_callbacks_preserve_connection_and_view_addresses() -> Result<()> {");
  ("src/app/tests/view_routing_tests.rs", 1022, "tokio::test", "#[tokio::test]", "async fn parked_editors_revalidate_account_and_app_changes_on_their_backend() -> Result<()> {");
  ("src/app/tests/view_routing_tests.rs", 1148, "tokio::test", "#[tokio::test]", "async fn restoring_or_replacing_an_editor_recovers_undispatched_input_once() -> Result<()> {");
  ("src/app/tests/view_routing_tests.rs", 1242, "tokio::test", "#[tokio::test]", "async fn switching_as_a_turn_finishes_keeps_its_queued_side_command() -> Result<()> {");
  ("src/app/tests/view_routing_tests.rs", 1292, "tokio::test", "#[tokio::test]", "async fn detached_peer_keeps_callbacks_pages_and_the_active_command() -> Result<()> {");
  ("src/app/tests/view_routing_tests.rs", 1391, "tokio::test", "#[tokio::test]", "async fn stream_loss_stops_passive_turns_only_on_the_affected_backend() -> Result<()> {");
  ("src/app/tests/view_routing_tests.rs", 1429, "tokio::test", "#[tokio::test]", "async fn local_history_reads_keep_their_address_after_switching_backends() -> Result<()> {");
  ("src/app/tests/view_routing_tests.rs", 1461, "tokio::test", "#[tokio::test]", "async fn parked_command_requires_full_history_when_its_completion_is_missing() -> Result<()> {");
  ("src/app/tests/view_routing_tests.rs", 1528, "tokio::test", "#[tokio::test]", "async fn activation_presents_only_requests_still_pending_in_the_ledger() -> Result<()> {");
  ("src/app/tests/view_routing_tests.rs", 1569, "tokio::test", "#[tokio::test]", "async fn gap_recovery_revalidates_requests_in_a_running_turn() -> Result<()> {");
  ("src/app/tests/view_routing_tests.rs", 1643, "tokio::test", "#[tokio::test]", "async fn closing_settings_before_switching_settles_only_the_original_queue() -> Result<()> {");
  ("src/app/tests/view_routing_tests.rs", 1696, "tokio::test", "#[tokio::test]", "async fn server_permission_confirmation_settles_its_editor_after_switching() -> Result<()> {");
  ("src/app/tests/view_routing_tests.rs", 1737, "tokio::test", "#[tokio::test]", "async fn parked_editor_keeps_accepted_permission_actions_in_order() -> Result<()> {");
  ("src/app/tests/view_routing_tests.rs", 1774, "cfg", "#[cfg(target_os = \"windows\")]", "{");
  ("src/app/tests/view_routing_tests.rs", 1826, "tokio::test", "#[tokio::test]", "async fn history_search_uses_the_retained_editors_store_without_its_channel() -> Result<()> {");
  ("src/app/tests/view_routing_tests.rs", 1892, "tokio::test", "#[tokio::test]", "async fn invalidated_root_unsubscribes_after_its_child_finishes() -> Result<()> {");
  ("src/app/tests/view_routing_tests.rs", 1956, "tokio::test", "#[tokio::test]", "async fn invalidated_root_survives_failed_unsubscribe_until_stream_replacement() -> Result<()> {");
  ("src/app/tests/view_routing_tests.rs", 1995, "tokio::test", "#[tokio::test]", "async fn parked_image_links_use_the_originating_workspace() -> Result<()> {");
  ("src/app/tests/voice_merge_tests.rs", 33, "tokio::test", "#[tokio::test(flavor = \"multi_thread\", worker_threads = 2)]", "async fn local_voice_merge_delegation() -> Result<()> {");
  ("src/app/tests/voice_merge_tests.rs", 255, "cfg", "#[cfg(target_os = \"linux\")]", "codex_linux_sandbox_exe: Some(core_test_support::find_codex_linux_sandbox_exe()?),");
  ("src/app/tests/worktree_background_terminals_tests.rs", 6, "test", "#[test]", "fn old_local_daemon_worktree_error_suggests_update() -> Result<()> {");
  ("src/app/tests.rs", 3, "path", "#[path = \"tests/conversation_width_tests.rs\"]", "mod conversation_width_tests;");
  ("src/app/tests.rs", 6, "path", "#[path = \"tests/copy_mode_tests.rs\"]", "mod copy_mode_tests;");
  ("src/app/tests.rs", 8, "path", "#[path = \"tests/mcp_login_tests.rs\"]", "mod mcp_login_tests;");
  ("src/app/tests.rs", 11, "path", "#[path = \"tests/math_interruption_tests.rs\"]", "mod math_interruption_tests;");
  ("src/app/tests.rs", 13, "path", "#[path = \"tests/security_setup_tests.rs\"]", "mod security_setup_tests;");
  ("src/app/tests.rs", 16, "path", "#[path = \"tests/advanced_reasoning_tests.rs\"]", "mod advanced_reasoning_tests;");
  ("src/app/tests.rs", 18, "path", "#[path = \"tests/agents_navigation_tests.rs\"]", "mod agents_navigation_tests;");
  ("src/app/tests.rs", 20, "path", "#[path = \"tests/approvals_reviewer_error_tests.rs\"]", "mod approvals_reviewer_error_tests;");
  ("src/app/tests.rs", 22, "path", "#[path = \"tests/backend_banner_fallback_tests.rs\"]", "mod backend_banner_fallback_tests;");
  ("src/app/tests.rs", 24, "path", "#[path = \"tests/backend_banner_recovery_tests.rs\"]", "mod backend_banner_recovery_tests;");
  ("src/app/tests.rs", 26, "path", "#[path = \"tests/backend_banner_startup_tests.rs\"]", "mod backend_banner_startup_tests;");
  ("src/app/tests.rs", 28, "path", "#[path = \"tests/background_exit_tests.rs\"]", "mod background_exit_tests;");
  ("src/app/tests.rs", 30, "path", "#[path = \"tests/background_task_defaults_tests.rs\"]", "mod background_task_defaults_tests;");
  ("src/app/tests.rs", 32, "path", "#[path = \"tests/browsing_pagination_tests.rs\"]", "mod browsing_pagination_tests;");
  ("src/app/tests.rs", 34, "path", "#[path = \"tests/buffered_replay.rs\"]", "mod buffered_replay;");
  ("src/app/tests.rs", 36, "path", "#[path = \"tests/cloud_feedback_tests.rs\"]", "mod cloud_feedback;");
  ("src/app/tests.rs", 38, "path", "#[path = \"tests/command_auth_daybreak_tests.rs\"]", "mod command_auth_daybreak;");
  ("src/app/tests.rs", 40, "path", "#[path = \"tests/config_toggles_tests.rs\"]", "mod config_toggles_tests;");
  ("src/app/tests.rs", 42, "path", "#[path = \"tests/connector_policy.rs\"]", "mod connector_policy;");
  ("src/app/tests.rs", 44, "path", "#[path = \"tests/disconnect_tests.rs\"]", "mod disconnect;");
  ("src/app/tests.rs", 46, "path", "#[path = \"tests/external_writer_fork_tests.rs\"]", "mod external_writer_fork_tests;");
  ("src/app/tests.rs", 48, "path", "#[path = \"tests/fork_workspace_roots_tests.rs\"]", "mod fork_workspace_roots_tests;");
  ("src/app/tests.rs", 50, "path", "#[path = \"tests/fresh_sparkle_tests.rs\"]", "mod fresh_sparkle_tests;");
  ("src/app/tests.rs", 52, "path", "#[path = \"tests/home_cleanup_tests.rs\"]", "mod home_cleanup_tests;");
  ("src/app/tests.rs", 54, "path", "#[path = \"tests/key_chords.rs\"]", "mod key_chords;");
  ("src/app/tests.rs", 56, "path", "#[path = \"tests/local_command_scroll_tests.rs\"]", "mod local_command_scroll_tests;");
  ("src/app/tests.rs", 58, "path", "#[path = \"tests/luna_reserve_recovery_tests.rs\"]", "mod luna_reserve_recovery_tests;");
  ("src/app/tests.rs", 60, "path", "#[path = \"tests/marketplace_upgrade_tests.rs\"]", "mod marketplace_upgrade_tests;");
  ("src/app/tests.rs", 62, "path", "#[path = \"tests/mcp_startup.rs\"]", "mod mcp_startup;");
  ("src/app/tests.rs", 64, "path", "#[path = \"tests/misalignment_policy_tests.rs\"]", "mod misalignment_policy;");
  ("src/app/tests.rs", 67, "path", "#[path = \"tests/model_defaults_tests.rs\"]", "mod model_defaults;");
  ("src/app/tests.rs", 69, "path", "#[path = \"tests/pagination_completion_tests.rs\"]", "mod pagination_completion_tests;");
  ("src/app/tests.rs", 71, "path", "#[path = \"tests/patch_approval_tests.rs\"]", "mod patch_approval_tests;");
  ("src/app/tests.rs", 73, "path", "#[path = \"tests/permission_selection_tests.rs\"]", "mod permission_selection_tests;");
  ("src/app/tests.rs", 75, "path", "#[path = \"tests/projectless_tests.rs\"]", "mod projectless_tests;");
  ("src/app/tests.rs", 77, "path", "#[path = \"tests/quick_dials_tests.rs\"]", "mod quick_dials_tests;");
  ("src/app/tests.rs", 79, "path", "#[path = \"tests/unavailable_commands_tests.rs\"]", "mod unavailable_commands;");
  ("src/app/tests.rs", 81, "path", "#[path = \"tests/view_routing_tests.rs\"]", "mod view_routing_tests;");
  ("src/app/tests.rs", 85, "path", "#[path = \"tests/backend_sessions_tests.rs\"]", "mod backend_sessions;");
  ("src/app/tests.rs", 87, "path", "#[path = \"tests/history_hydration_tests.rs\"]", "mod history_hydration_tests;");
  ("src/app/tests.rs", 89, "path", "#[path = \"tests/permission_shortcuts_tests.rs\"]", "mod permission_shortcuts_tests;");
  ("src/app/tests.rs", 96, "path", "#[path = \"tests/reasoning_resume_tests.rs\"]", "mod reasoning_resume_tests;");
  ("src/app/tests.rs", 98, "path", "#[path = \"tests/recap_generation_tests.rs\"]", "mod recap_generation;");
  ("src/app/tests.rs", 100, "path", "#[path = \"tests/resume_shutdown_tests.rs\"]", "mod resume_shutdown_tests;");
  ("src/app/tests.rs", 103, "cfg", "#[cfg(not(windows))]", "pub(super) use safety_buffering::wait_for_turn_completed;");
  ("src/app/tests.rs", 105, "path", "#[path = \"tests/saved_chat_loading_tests.rs\"]", "mod saved_chat_loading;");
  ("src/app/tests.rs", 107, "path", "#[path = \"tests/session_lifecycle_requests.rs\"]", "mod session_lifecycle_requests;");
  ("src/app/tests.rs", 109, "path", "#[path = \"tests/side_chat_policy_tests.rs\"]", "mod side_chat_policy_tests;");
  ("src/app/tests.rs", 111, "path", "#[path = \"tests/sidebar_chooser_hover_tests.rs\"]", "mod sidebar_chooser_hover_tests;");
  ("src/app/tests.rs", 113, "path", "#[path = \"tests/sidebar_file_path_tests.rs\"]", "mod sidebar_file_path_tests;");
  ("src/app/tests.rs", 116, "path", "#[path = \"tests/startup_frame_tests.rs\"]", "mod startup_frame_tests;");
  ("src/app/tests.rs", 118, "path", "#[path = \"tests/startup_warnings_tests.rs\"]", "mod startup_warnings_tests;");
  ("src/app/tests.rs", 120, "path", "#[path = \"tests/stream_animation_tests.rs\"]", "mod stream_animation_tests;");
  ("src/app/tests.rs", 122, "path", "#[path = \"tests/streaming_interleave_e2e.rs\"]", "mod streaming_interleave_e2e;");
  ("src/app/tests.rs", 124, "path", "#[path = \"tests/thread_usage.rs\"]", "mod thread_usage;");
  ("src/app/tests.rs", 126, "path", "#[path = \"tests/transcript_composer.rs\"]", "mod transcript_composer;");
  ("src/app/tests.rs", 128, "path", "#[path = \"tests/transcript_selection.rs\"]", "mod transcript_selection;");
  ("src/app/tests.rs", 130, "path", "#[path = \"tests/turn_submission.rs\"]", "mod turn_submission;");
  ("src/app/tests.rs", 132, "path", "#[path = \"tests/user_verification_routes_tests.rs\"]", "mod user_verification_routes;");
  ("src/app/tests.rs", 134, "path", "#[path = \"tests/worktree_background_terminals_tests.rs\"]", "mod worktree_background_terminals_tests;");
  ("src/app/tests.rs", 290, "tokio::test", "#[tokio::test]", "async fn pasted_text_normalizes_mixed_line_endings_at_app_boundary() -> Result<()> {");
  ("src/app/tests.rs", 313, "tokio::test", "#[tokio::test]", "async fn program_status_acknowledges_deliberate_mouse_events() -> Result<()> {");
  ("src/app/tests.rs", 371, "tokio::test", "#[tokio::test]", "async fn duplicate_named_resume_renders_error_without_replacing_current_session() -> Result<()> {");
  ("src/app/tests.rs", 462, "tokio::test", "#[tokio::test]", "async fn chat_widget_frame_reuses_active_cell_height_across_frame_passes() {");
  ("src/app/tests.rs", 464, "derive", "#[derive(Debug)]", "struct CountingHistoryCell {");
  ("src/app/tests.rs", 532, "tokio::test", "#[tokio::test]", "async fn handle_mcp_inventory_result_respects_origin_thread() {");
  ("src/app/tests.rs", 578, "test", "#[test]", "fn bypass_hook_trust_startup_warning_snapshot() {");
  ("src/app/tests.rs", 591, "tokio::test", "#[tokio::test]", "async fn cyber_model_auto_review_notice_snapshot() -> Result<()> {");
  ("src/app/tests.rs", 614, "tokio::test", "#[tokio::test]", "async fn external_editor_writable_directory_rejected_snapshot() -> Result<()> {");
  ("src/app/tests.rs", 615, "serial_test::serial", "#[serial_test::serial]", "async fn external_editor_writable_directory_rejected_snapshot() -> Result<()> {");
  ("src/app/tests.rs", 661, "tokio::test", "#[tokio::test]", "async fn enqueue_primary_thread_session_replays_buffered_approval_after_attach() -> Result<()> {");
  ("src/app/tests.rs", 811, "tokio::test", "#[tokio::test]", "async fn resolved_buffered_approval_does_not_become_actionable_after_drain() -> Result<()> {");
  ("src/app/tests.rs", 869, "tokio::test", "#[tokio::test]", "async fn background_resolution_keeps_matching_foreground_user_input_visible() -> Result<()> {");
  ("src/app/tests.rs", 939, "tokio::test", "#[tokio::test]", "async fn enqueue_primary_thread_session_replays_turns_before_initial_prompt_submit() -> Result<()> {");
  ("src/app/tests.rs", 1010, "tokio::test", "#[tokio::test]", "async fn reset_thread_event_state_aborts_listener_tasks() {");
  ("src/app/tests.rs", 1108, "tokio::test", "#[tokio::test]", "async fn history_lookup_response_is_routed_to_requesting_thread() -> Result<()> {");
  ("src/app/tests.rs", 1176, "tokio::test", "#[tokio::test]", "async fn active_thread_drain_yields_after_frame_deadline_without_dropping_events() -> Result<()> {");
  ("src/app/tests.rs", 1273, "tokio::test", "#[tokio::test]", "async fn selected_side_thread_close_is_handled_by_foreground_event_owner() -> Result<()> {");
  ("src/app/tests.rs", 1332, "tokio::test", "#[tokio::test]", "async fn replay_thread_snapshot_renders_only_retained_agent_message_deltas() {");
  ("src/app/tests.rs", 1408, "tokio::test", "#[tokio::test]", "async fn replay_thread_snapshot_restores_draft_and_queued_input() {");
  ("src/app/tests.rs", 1491, "tokio::test", "#[tokio::test]", "async fn replay_thread_snapshot_restores_the_matching_safety_buffer_prompt() {");
  ("src/app/tests.rs", 1548, "tokio::test", "#[tokio::test]", "async fn active_turn_id_for_thread_uses_snapshot_turns() {");
  ("src/app/tests.rs", 1568, "tokio::test", "#[tokio::test]", "async fn replayed_turn_complete_submits_restored_queued_follow_up() {");
  ("src/app/tests.rs", 1635, "tokio::test", "#[tokio::test]", "async fn replay_only_thread_keeps_restored_queue_visible() {");
  ("src/app/tests.rs", 1698, "tokio::test", "#[tokio::test]", "async fn replay_thread_snapshot_keeps_queue_when_running_state_only_comes_from_snapshot() {");
  ("src/app/tests.rs", 1749, "tokio::test", "#[tokio::test]", "async fn replay_thread_snapshot_in_progress_turn_restores_running_queue_state() {");
  ("src/app/tests.rs", 1800, "tokio::test", "#[tokio::test]", "async fn replay_thread_snapshot_in_progress_turn_restores_running_state_without_input_state() {");
  ("src/app/tests.rs", 1825, "tokio::test", "#[tokio::test]", "async fn replay_thread_snapshot_does_not_submit_queue_before_replay_catches_up() {");
  ("src/app/tests.rs", 1928, "tokio::test", "#[tokio::test]", "async fn replay_thread_snapshot_restores_pending_pastes_for_submit() {");
  ("src/app/tests.rs", 1988, "tokio::test", "#[tokio::test]", "async fn replay_thread_snapshot_restores_collaboration_mode_for_draft_submit() {");
  ("src/app/tests.rs", 2074, "tokio::test", "#[tokio::test]", "async fn replay_thread_snapshot_restores_collaboration_mode_without_input() {");
  ("src/app/tests.rs", 2145, "tokio::test", "#[tokio::test]", "async fn replayed_interrupted_turn_restores_queued_input_to_composer() {");
  ("src/app/tests.rs", 2199, "tokio::test", "#[tokio::test]", "async fn token_usage_update_refreshes_status_line_with_runtime_context_window() {");
  ("src/app/tests.rs", 2244, "tokio::test", "#[tokio::test]", "async fn collab_receiver_notification_does_not_cache_not_found_thread() {");
  ("src/app/tests.rs", 2281, "tokio::test", "#[tokio::test]", "async fn archived_untracked_threads_do_not_appear_in_agent_picker() -> Result<()> {");
  ("src/app/tests.rs", 2400, "tokio::test", "#[tokio::test]", "async fn open_agent_picker_keeps_missing_threads_for_replay() -> Result<()> {");
  ("src/app/tests.rs", 2433, "tokio::test", "#[tokio::test]", "async fn open_agent_picker_preserves_cached_metadata_for_replay_threads() -> Result<()> {");
  ("src/app/tests.rs", 2471, "tokio::test", "#[tokio::test]", "async fn open_agent_picker_preserves_running_hints_until_observed_completion() -> Result<()> {");
  ("src/app/tests.rs", 2559, "tokio::test", "#[tokio::test]", "async fn open_agent_picker_clears_running_hint_from_completed_snapshot() -> Result<()> {");
  ("src/app/tests.rs", 2599, "tokio::test", "#[tokio::test]", "async fn open_agent_picker_selects_path_backed_agent() -> Result<()> {");
  ("src/app/tests.rs", 2694, "tokio::test", "#[tokio::test]", "async fn open_agent_picker_refreshes_replay_only_path_backed_liveness() -> Result<()> {");
  ("src/app/tests.rs", 2732, "tokio::test", "#[tokio::test]", "async fn open_agent_picker_prunes_terminal_metadata_only_threads() -> Result<()> {");
  ("src/app/tests.rs", 2755, "tokio::test", "#[tokio::test]", "async fn open_agent_picker_marks_terminal_read_errors_closed() -> Result<()> {");
  ("src/app/tests.rs", 2789, "test", "#[test]", "fn open_agent_picker_marks_loaded_threads_open() -> Result<()> {");
  ("src/app/tests.rs", 2831, "test", "#[test]", "fn selected_and_resumed_threads_use_server_capability_for_v1_and_v2_children() -> Result<()> {");
  ("src/app/tests.rs", 3125, "test", "#[test]", "fn attach_live_thread_for_selection_rejects_empty_non_ephemeral_fallback_threads() -> Result<()> {");
  ("src/app/tests.rs", 3166, "test", "#[test]", "fn attach_live_thread_for_selection_rejects_unmaterialized_fallback_threads() -> Result<()> {");
  ("src/app/tests.rs", 4062, "tokio::test", "#[tokio::test]", "async fn handle_start_side_seeds_navigation_before_thread_started() -> Result<()> {");
  ("src/app/tests.rs", 5802, "tokio::test", "#[tokio::test]", "async fn side_close_key_cannot_accept_a_replacing_approval() -> Result<()> {");
  ("src/app/tests.rs", 5871, "tokio::test", "#[tokio::test]", "async fn select_uncached_agent_thread_still_refreshes_liveness() -> Result<()> {");
  ("src/app/tests.rs", 5895, "tokio::test", "#[tokio::test]", "async fn open_agent_picker_prompts_when_subagents_disabled() -> Result<()> {");
  ("src/app/tests.rs", 5934, "tokio::test", "#[tokio::test]", "async fn update_memory_settings_persists_and_updates_widget_config() -> Result<()> {");
  ("src/app/tests.rs", 5993, "test", "#[test]", "fn update_memory_settings_updates_current_thread_memory_mode() -> Result<()> {");
  ("src/app/tests.rs", 6042, "tokio::test", "#[tokio::test]", "async fn reset_memories_clears_local_memory_directories() -> Result<()> {");
  ("src/app/tests.rs", 6074, "tokio::test", "#[tokio::test]", "async fn server_only_profile_selection_keeps_turns_on_the_selected_profile() -> Result<()> {");
  ("src/app/tests.rs", 6222, "tokio::test", "#[tokio::test]", "async fn apply_permission_profile_selection_preserves_loader_overrides() -> Result<()> {");
  ("src/app/tests.rs", 6310, "tokio::test", "#[tokio::test]", "async fn update_feature_flags_enabling_guardian_selects_auto_review() -> Result<()> {");
  ("src/app/tests.rs", 6414, "tokio::test", "#[tokio::test]", "async fn update_feature_flags_disabling_guardian_clears_review_policy_and_restores_default()");
  ("src/app/tests.rs", 6507, "tokio::test", "#[tokio::test]", "async fn update_feature_flags_enabling_guardian_overrides_explicit_manual_review_policy()");
  ("src/app/tests.rs", 6575, "tokio::test", "#[tokio::test]", "async fn update_feature_flags_disabling_guardian_clears_manual_review_policy_without_history()");
  ("src/app/tests.rs", 6635, "tokio::test", "#[tokio::test]", "async fn open_agent_picker_allows_existing_agent_threads_when_feature_is_disabled() -> Result<()> {");
  ("src/app/tests.rs", 6659, "tokio::test", "#[tokio::test]", "async fn refresh_pending_thread_approvals_only_lists_inactive_threads() {");
  ("src/app/tests.rs", 6704, "tokio::test", "#[tokio::test]", "async fn inactive_thread_approval_bubbles_into_active_view() -> Result<()> {");
  ("src/app/tests.rs", 6757, "tokio::test", "#[tokio::test]", "async fn side_defers_parent_approval_overlay_until_parent_replay() -> Result<()> {");
  ("src/app/tests.rs", 6831, "tokio::test", "#[tokio::test]", "async fn replay_snapshot_with_pending_request_retains_warnings_without_covering_approval() {");
  ("src/app/tests.rs", 6885, "tokio::test", "#[tokio::test]", "async fn side_defers_subagent_approval_overlay_until_side_exits() -> Result<()> {");
  ("src/app/tests.rs", 6967, "tokio::test", "#[tokio::test]", "async fn inactive_thread_exec_approval_preserves_context() {");
  ("src/app/tests.rs", 7045, "tokio::test", "#[tokio::test]", "async fn inactive_thread_exec_approval_splits_shell_wrapped_command() {");
  ("src/app/tests.rs", 7089, "tokio::test", "#[tokio::test]", "async fn inactive_thread_file_change_approval_recovers_buffered_changes() {");
  ("src/app/tests.rs", 7148, "tokio::test", "#[tokio::test]", "async fn active_thread_file_change_approval_recovers_buffered_changes() {");
  ("src/app/tests.rs", 7243, "tokio::test", "#[tokio::test]", "async fn replayed_file_change_approval_recovers_snapshot_changes() {");
  ("src/app/tests.rs", 7285, "tokio::test", "#[tokio::test]", "async fn inactive_thread_permissions_approval_preserves_file_system_permissions() {");
  ("src/app/tests.rs", 7336, "tokio::test", "#[tokio::test]", "async fn inactive_thread_url_elicitation_routes_to_app_link() {");
  ("src/app/tests.rs", 7377, "tokio::test", "#[tokio::test]", "async fn inactive_thread_invalid_url_elicitation_is_declined() {");
  ("src/app/tests.rs", 7418, "tokio::test", "#[tokio::test]", "async fn inactive_thread_approval_badge_clears_after_turn_completion_notification() -> Result<()> {");
  ("src/app/tests.rs", 7480, "tokio::test", "#[tokio::test]", "async fn inactive_thread_started_notification_initializes_replay_session() -> Result<()> {");
  ("src/app/tests.rs", 7629, "tokio::test", "#[tokio::test]", "async fn inactive_thread_started_notification_preserves_primary_model_when_path_missing()");
  ("src/app/tests.rs", 7721, "tokio::test", "#[tokio::test]", "async fn thread_read_session_state_does_not_reuse_primary_permission_profile() {");
  ("src/app/tests.rs", 7817, "test", "#[test]", "fn agent_picker_item_name_snapshot() {");
  ("src/app/tests.rs", 7870, "tokio::test", "#[tokio::test]", "async fn side_fork_config_is_ephemeral_and_appends_developer_guardrails() {");
  ("src/app/tests.rs", 7919, "tokio::test", "#[tokio::test]", "async fn side_fork_config_inherits_parent_thread_runtime_settings() {");
  ("src/app/tests.rs", 7964, "tokio::test", "#[tokio::test]", "async fn side_start_block_message_allows_replacing_open_side_conversation() {");
  ("src/app/tests.rs", 7996, "tokio::test", "#[tokio::test]", "async fn side_parent_status_tracks_parent_turn_lifecycle() -> Result<()> {");
  ("src/app/tests.rs", 8049, "tokio::test", "#[tokio::test]", "async fn side_parent_status_prioritizes_input_over_approval() -> Result<()> {");
  ("src/app/tests.rs", 8243, "tokio::test", "#[tokio::test]", "async fn side_thread_snapshot_hides_forked_parent_transcript() {");
  ("src/app/tests.rs", 8277, "tokio::test", "#[tokio::test]", "async fn side_thread_snapshot_does_not_refresh_from_fork_history() {");
  ("src/app/tests.rs", 8305, "tokio::test", "#[tokio::test]", "async fn side_thread_snapshot_skips_session_header_preamble() {");
  ("src/app/tests.rs", 8348, "tokio::test", "#[tokio::test]", "async fn primary_thread_ignores_child_mcp_startup_notifications() {");
  ("src/app/tests.rs", 8447, "tokio::test", "#[tokio::test]", "async fn active_side_thread_renders_live_mcp_startup_notifications() {");
  ("src/app/tests.rs", 8554, "tokio::test", "#[tokio::test]", "async fn side_restore_user_message_puts_inline_question_back_in_composer() {");
  ("src/app/tests.rs", 8567, "tokio::test", "#[tokio::test]", "async fn side_discard_selection_only_closes_the_active_side() {");
  ("src/app/tests.rs", 8597, "tokio::test", "#[tokio::test]", "async fn discard_side_thread_removes_agent_navigation_entry() -> Result<()> {");
  ("src/app/tests.rs", 8629, "tokio::test", "#[tokio::test]", "async fn discard_side_thread_keeps_local_state_when_server_close_fails() -> Result<()> {");
  ("src/app/tests.rs", 8667, "tokio::test", "#[tokio::test]", "async fn background_side_cleanup_removes_local_state_and_ignores_late_events() -> Result<()> {");
  ("src/app/tests.rs", 8773, "tokio::test", "#[tokio::test]", "async fn discard_closed_side_thread_removes_local_state_without_server_rpc() {");
  ("src/app/tests.rs", 8804, "tokio::test", "#[tokio::test]", "async fn closed_agent_return_target_returns_none_for_non_shutdown_event() -> Result<()> {");
  ("src/app/tests.rs", 8819, "tokio::test", "#[tokio::test]", "async fn closed_agent_return_target_returns_none_for_primary_thread_shutdown() -> Result<()> {");
  ("src/app/tests.rs", 8833, "tokio::test", "#[tokio::test]", "async fn closed_agent_return_target_returns_ids_for_non_primary_shutdown() -> Result<()> {");
  ("src/app/tests.rs", 8848, "tokio::test", "#[tokio::test]", "async fn closed_agent_return_target_returns_none_when_shutdown_exit_is_pending() -> Result<()> {");
  ("src/app/tests.rs", 8864, "tokio::test", "#[tokio::test]", "async fn closed_agent_return_target_still_switches_for_other_pending_exit_thread() -> Result<()> {");
  ("src/app/tests.rs", 9003, "tokio::test", "#[tokio::test]", "target_os = \"windows\",");
  ("src/app/tests.rs", 9004, "cfg_attr", "#[cfg_attr( target_os = \"windows\", ignore = \"snapshot path rendering differs on Windows\" )]", "async fn clear_ui_after_long_transcript_snapshots_fresh_header_only() {");
  ("src/app/tests.rs", 9013, "tokio::test", "#[tokio::test]", "async fn ctrl_l_preserves_the_transcript_and_draft_after_clearing_the_screen() -> Result<()> {");
  ("src/app/tests.rs", 9362, "tokio::test", "#[tokio::test]", "async fn thread_goal_pause_and_resume_without_a_goal_explain_how_to_create_one() -> Result<()> {");
  ("src/app/tests.rs", 9432, "tokio::test", "#[tokio::test]", "async fn set_thread_goal_draft_materializes_long_objective_and_confirms_before_paste() -> Result<()>");
  ("src/app/tests.rs", 9654, "tokio::test", "#[tokio::test]", "async fn replace_goal_confirmation_snapshot() {");
  ("src/app/tests.rs", 9704, "tokio::test", "#[tokio::test]", "async fn owned_stream_reflows_at_allocated_width_without_reporting_activity() -> Result<()> {");
  ("src/app/tests.rs", 9809, "tokio::test", "#[tokio::test]", "async fn app_server_thread_replacement_clears_previous_transcript_before_replay() -> Result<()> {");
  ("src/app/tests.rs", 9907, "tokio::test", "#[tokio::test]", "async fn capped_resize_reflow_renders_recent_suffix_only() {");
  ("src/app/tests.rs", 9934, "tokio::test", "#[tokio::test]", "async fn uncapped_resize_reflow_renders_all_cells_when_row_cap_absent() {");
  ("src/app/tests.rs", 9949, "tokio::test", "#[tokio::test]", "async fn resize_reflow_wraps_transcript_early_when_pet_is_enabled() {");
  ("src/app/tests.rs", 9975, "tokio::test", "#[tokio::test]", "async fn closing_fullscreen_inline_overlay_restores_history_once() -> Result<()> {");
  ("src/app/tests.rs", 10007, "tokio::test", "#[tokio::test]", "async fn copy_picker_opening_preserves_terminal_scrollback_without_reflow() {");
  ("src/app/tests.rs", 10083, "tokio::test", "#[tokio::test]", "async fn uncapped_resize_reflow_renders_all_cells_under_row_limit() {");
  ("src/app/tests.rs", 10109, "tokio::test", "#[tokio::test]", "async fn initial_replay_buffer_keeps_recent_rows_when_row_cap_present() {");
  ("src/app/tests.rs", 10143, "tokio::test", "#[tokio::test]", "async fn required_stream_reflow_during_capped_initial_replay_uses_transcript_tail() -> Result<()> {");
  ("src/app/tests.rs", 10197, "tokio::test", "#[tokio::test]", "async fn directive_only_completion_removes_streamed_directive() -> Result<()> {");
  ("src/app/tests.rs", 10232, "tokio::test", "#[tokio::test]", "async fn required_stream_reflow_during_capped_initial_replay_survives_transcript_overlay()");
  ("src/app/tests.rs", 10295, "tokio::test", "#[tokio::test]", "async fn thread_switch_replay_buffer_uses_transcript_tail_mode_when_row_cap_present() {");
  ("src/app/tests.rs", 10310, "tokio::test", "#[tokio::test]", "async fn thread_switch_replay_buffer_is_disabled_without_row_cap() {");
  ("src/app/tests.rs", 10320, "tokio::test", "#[tokio::test]", "async fn height_shrink_schedules_resize_reflow() {");
  ("src/app/tests.rs", 10339, "tokio::test", "#[tokio::test]", "async fn resizing_empty_transcript_schedules_settled_size_recheck() {");
  ("src/app/tests.rs", 10494, "tokio::test", "#[tokio::test]", "async fn feedback_submission_stages_logs_cleans_up_and_emits_error_history_cell() -> Result<()> {");
  ("src/app/tests.rs", 10603, "tokio::test", "#[tokio::test]", "async fn local_feedback_saves_a_zip_with_only_consented_logs_and_never_uploads() -> Result<()> {");
  ("src/app/tests.rs", 10696, "tokio::test", "#[tokio::test]", "async fn feedback_saved_receipt_shows_the_full_archive_path() {");
  ("src/app/tests.rs", 10712, "tokio::test", "#[tokio::test]", "async fn feedback_submission_for_inactive_thread_replays_into_origin_thread() {");
  ("src/app/tests.rs", 10835, "test", "#[test]", "fn active_turn_not_steerable_turn_error_extracts_structured_server_error() {");
  ("src/app/tests.rs", 10860, "test", "#[test]", "fn active_turn_steer_race_detects_missing_active_turn() {");
  ("src/app/tests.rs", 10878, "test", "#[test]", "fn active_turn_steer_race_extracts_actual_turn_id_from_mismatch() {");
  ("src/app/tests.rs", 10897, "test", "#[test]", "fn active_turn_interrupt_race_extracts_actual_turn_id_from_mismatch() {");
  ("src/app/tests.rs", 10914, "tokio::test", "#[tokio::test]", "async fn backtrack_selection_preserves_selected_prompt_and_requests_branch() {");
  ("src/app/tests.rs", 11089, "tokio::test", "#[tokio::test]", "async fn backtrack_branch_failure_restores_selected_prompt_snapshot() {");
  ("src/app/tests.rs", 11113, "tokio::test", "#[tokio::test]", "async fn remote_resume_current_cwd_rejection_snapshot() -> Result<()> {");
  ("src/app/tests.rs", 11155, "tokio::test", "#[tokio::test]", "async fn remote_exec_resume_current_cwd_is_rejected() -> Result<()> {");
  ("src/app/tests.rs", 11204, "tokio::test", "#[tokio::test]", "async fn in_app_resume_session_cwd_without_metadata_is_non_fatal() -> Result<()> {");
  ("src/app/tests.rs", 11247, "tokio::test", "#[tokio::test]", "async fn remote_resume_keeps_server_only_cwd_out_of_local_config() -> Result<()> {");
  ("src/app/tests.rs", 11387, "tokio::test", "#[tokio::test(flavor = \"multi_thread\", worker_threads = 4)]", "async fn in_app_resume_uses_configured_or_explicit_cwd() -> Result<()> {");
  ("src/app/tests.rs", 11582, "tokio::test", "#[tokio::test]", "async fn remembered_current_cwd_stays_at_launch_across_in_app_resumes() -> Result<()> {");
  ("src/app/tests.rs", 11704, "tokio::test", "#[tokio::test]", "async fn prompt_edit_reverts_earlier_and_first_visible_prompts_in_place() -> Result<()> {");
  ("src/app/tests.rs", 12186, "tokio::test", "#[tokio::test]", "async fn replay_thread_snapshot_replays_turn_history_in_order() {");
  ("src/app/tests.rs", 12279, "tokio::test", "#[tokio::test]", "async fn replace_chat_widget_reseeds_collab_agent_metadata_for_replay() {");
  ("src/app/tests.rs", 12361, "tokio::test", "#[tokio::test]", "async fn refreshed_snapshot_session_persists_resumed_turns() {");
  ("src/app/tests.rs", 12438, "tokio::test", "#[tokio::test]", "async fn new_session_requests_shutdown_for_previous_conversation() {");
  ("src/app/tests.rs", 12492, "tokio::test", "#[tokio::test]", "async fn shutdown_first_exit_returns_immediate_exit_when_shutdown_submit_fails() {");
  ("src/app/tests.rs", 12512, "tokio::test", "#[tokio::test]", "async fn shutdown_first_exit_uses_app_server_shutdown_without_submitting_op() {");
  ("src/app/tests.rs", 12536, "tokio::test", "#[tokio::test]", "async fn interrupt_without_active_turn_is_treated_as_handled() {");
  ("src/app/tests.rs", 12570, "tokio::test", "#[tokio::test]", "async fn override_turn_context_sends_thread_settings_update() {");
  ("src/app/tests.rs", 12698, "tokio::test", "#[tokio::test]", "async fn selecting_cyber_model_defaults_active_thread_to_auto_review() {");
  ("src/app/tests.rs", 12830, "tokio::test", "#[tokio::test]", "async fn changing_cyber_model_reasoning_preserves_selected_permissions() {");
  ("src/app/tests.rs", 12970, "tokio::test", "#[tokio::test]", "async fn selecting_cyber_model_falls_back_to_user_when_auto_review_is_unavailable() {");
  ("src/app/tests.rs", 13004, "tokio::test", "#[tokio::test]", "async fn selecting_cyber_model_respects_auto_review_requirements() {");
  ("src/app/tests.rs", 13090, "tokio::test", "#[tokio::test]", "async fn thread_setting_update_params_sync_model_and_default_reasoning() {");
  ("src/app/tests.rs", 13141, "tokio::test", "#[tokio::test]", "async fn inactive_thread_settings_notification_updates_cached_collaboration_mode() {");
  ("src/app/tests.rs", 13240, "tokio::test", "#[tokio::test]", "async fn clear_only_ui_reset_preserves_chat_session_state() {");
  ("src/app/tests.rs", 13307, "tokio::test", "#[tokio::test]", "async fn clear_only_ui_reset_allows_active_skill_warning_to_render_again() {");
  ("src/app/tests.rs", 13335, "tokio::test", "#[tokio::test]", "async fn backtrack_esc_does_not_steal_empty_vim_insert_escape() {");
  ("src/app/tests.rs", 13361, "tokio::test", "#[tokio::test]", "async fn side_conversations_reject_backtrack_esc_without_stealing_vim_insert_escape() {");
  ("src/app/tests.rs", 13384, "tokio::test", "#[tokio::test]", "async fn side_backtrack_rejection_reports_unavailable_message_snapshot() {");
  ("src/app/tests.rs", 13411, "path", "#[path = \"tests/active_reconnect_tests.rs\"]", "mod active_reconnect;");
  ("src/app/tests.rs", 13414, "cfg", "#[cfg(unix)]", "mod navigation_reconnect;");
  ("src/app/tests.rs", 13415, "path", "#[path = \"tests/navigation_reconnect_tests.rs\"]", "mod navigation_reconnect;");
  ("src/app/tests.rs", 13418, "path", "#[path = \"tests/backend_event_tests.rs\"]", "mod backend_event_tests;");
  ("src/app/thread_event_buffer.rs", 101, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/app/thread_event_buffer.rs", 102, "path", "#[path = \"thread_event_buffer_tests.rs\"]", "mod tests;");
  ("src/app/thread_event_buffer_tests.rs", 63, "test", "#[test]", "fn thread_event_store_coalesces_only_adjacent_matching_agent_message_deltas() {");
  ("src/app/thread_events.rs", 1073, "cfg", "#[cfg(test)]", "mod tests {");
  ("src/app/thread_events.rs", 1262, "test", "#[test]", "fn thread_event_store_tracks_active_turn_lifecycle() {");
  ("src/app/thread_events.rs", 1286, "test", "#[test]", "fn thread_event_store_preserves_recap_progress_across_replay() {");
  ("src/app/thread_events.rs", 1318, "test", "#[test]", "fn revert_invalidates_feedback_until_a_fresh_turn_or_snapshot() {");
  ("src/app/thread_events.rs", 1341, "test", "#[test]", "fn thread_event_store_restores_active_turn_from_snapshot_turns() {");
  ("src/app/thread_events.rs", 1391, "test", "#[test]", "fn thread_event_store_clear_active_turn_id_resets_cached_turn() {");
  ("src/app/thread_events.rs", 1402, "test", "#[test]", "fn mcp_tool_call_progress_replays_only_the_last_live_update_after_a_thread_switch() {");
  ("src/app/thread_events.rs", 1488, "test", "#[test]", "fn thread_event_store_skips_large_replay_irrelevant_notifications() {");
  ("src/app/thread_events.rs", 1548, "test", "#[test]", "fn thread_event_store_rebase_preserves_resolved_request_state() {");
  ("src/app/thread_events.rs", 1572, "test", "#[test]", "fn preloaded_failure_waits_for_its_history_page() {");
  ("src/app/thread_events.rs", 1590, "test", "#[test]", "fn refresh_retains_live_questions_without_replaying_their_text() {");
  ("src/app/thread_events.rs", 1628, "test", "#[test]", "fn thread_event_store_rebase_preserves_hook_notifications() {");
  ("src/app/thread_events.rs", 1659, "test", "#[test]", "fn thread_event_store_rebase_preserves_mcp_startup_notifications() {");
  ]

(* ---- attribute effect semantics for this chunk ---- *)

let count_head head =
  List.length
    (List.filter (fun (_, _, h, _, _) -> h = head) embodied_entries)

(* Test harness: #[test] versus #[tokio::test], the tokio
   runtime arguments (multi_thread worker_threads = 2 in
   the main, five start_paused timers and one
   worker_threads = 4), and the harness fn names in source
   order.  Two harness targets are the continuation line
   of a multi-line attribute (the expect and cfg_attr
   entries below), so their recorded target is that line,
   not the fn line. *)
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

(* cfg gates: five inner #![cfg(test)] file gates and two
   outer cfg(test) module gates, plus the platform gates
   on individual tests (not(windows), unix, target_os
   windows / linux).  Most test-module declarations in
   this chunk carry only their #[path] redirect here,
   their cfg(test) gate having been embodied with the
   enclosing test file in an earlier chunk. *)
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
   order: the app/tests.rs submodule table in the main. *)
let path_redirects =
  List.filter_map
    (fun (_, _, head, attr, _) ->
      if head <> "path" then None
      else
        match A.classify attr with
        | A.Path_redirect target -> Some target
        | _ -> None)
    embodied_entries

(* The single cfg_attr gate ignores the clear-ui snapshot
   test on Windows, where snapshot path rendering
   differs. *)
let cfg_attr_gates =
  List.filter_map
    (fun (_, _, head, attr, _) ->
      if head <> "cfg_attr" then None
      else
        match A.classify attr with
        | A.Cfg_attr_gate (cond, applied) -> Some (cond, applied)
        | _ -> None)
    embodied_entries

(* The ten derive attributes sit on test-local helper
   enums and one counting history cell. *)
let derive_trait_lists =
  List.filter_map
    (fun (_, _, head, attr, _) ->
      if head <> "derive" then None
      else
        match A.classify attr with
        | A.Derive_traits traits -> Some traits
        | _ -> None)
    embodied_entries

(* The single expect lint is the last residual expect:
   the quiet-cloud-recovery test holds the history store
   lock across an await on purpose. *)
let expect_lints =
  List.filter_map
    (fun (_, _, head, attr, _) ->
      if head <> "expect" then None
      else
        match A.classify attr with
        | A.Expect_lint lint -> Some lint
        | _ -> None)
    embodied_entries

(* The single serial_test::serial is the census's only
   fully-qualified serial head: the external-editor
   writable-directory snapshot test. *)
let serial_args =
  List.filter_map
    (fun (_, _, head, attr, _) ->
      if head <> "serial_test::serial" then None
      else
        match A.classify attr with
        | A.Serial_test args -> Some args
        | _ -> None)
    embodied_entries

let attribute_key_chords_thread_events_pin =
  List.length embodied_entries = 700
  && count_head "tokio::test" = 549
  && count_head "path" = 70 && count_head "test" = 44
  && count_head "cfg" = 24 && count_head "derive" = 10
  && count_head "cfg_attr" = 1 && count_head "expect" = 1
  && count_head "serial_test::serial" = 1
  && List.for_all
       (fun (_, _, _, attr, _) ->
         match A.classify attr with
         | A.Other_attribute _ -> false
         | _ -> true)
       embodied_entries
  && List.length harness_kinds = 593
  && List.length
       (List.filter (fun k -> k = "test") harness_kinds)
     = 44
  && List.length
       (List.filter (fun k -> k = "tokio::test") harness_kinds)
     = 549
  && tokio_runtime_args = [ "flavor = \"multi_thread\", worker_threads = 2"; "flavor = \"multi_thread\", worker_threads = 2"; "flavor = \"multi_thread\", worker_threads = 2"; "flavor = \"multi_thread\", worker_threads = 2"; "start_paused = true"; "start_paused = true"; "start_paused = true"; "flavor = \"multi_thread\", worker_threads = 2"; "flavor = \"multi_thread\", worker_threads = 2"; "flavor = \"multi_thread\", worker_threads = 2"; "flavor = \"multi_thread\", worker_threads = 2"; "flavor = \"multi_thread\", worker_threads = 2"; "flavor = \"multi_thread\", worker_threads = 2"; "flavor = \"multi_thread\", worker_threads = 2"; "flavor = \"multi_thread\", worker_threads = 2"; "flavor = \"multi_thread\", worker_threads = 2"; "flavor = \"multi_thread\", worker_threads = 2"; "flavor = \"multi_thread\", worker_threads = 2"; "flavor = \"multi_thread\", worker_threads = 2"; "flavor = \"multi_thread\", worker_threads = 2"; "flavor = \"multi_thread\", worker_threads = 2"; "flavor = \"multi_thread\", worker_threads = 2"; "start_paused = true"; "flavor = \"multi_thread\", worker_threads = 2"; "flavor = \"multi_thread\", worker_threads = 2"; "flavor = \"multi_thread\", worker_threads = 2"; "flavor = \"multi_thread\", worker_threads = 2"; "flavor = \"multi_thread\", worker_threads = 2"; "flavor = \"multi_thread\", worker_threads = 2"; "flavor = \"multi_thread\", worker_threads = 2"; "start_paused = true"; "flavor = \"multi_thread\", worker_threads = 2"; "flavor = \"multi_thread\", worker_threads = 4" ]
  && List.length harness_fn_names = 593
  && List.hd harness_fn_names
     = "conversation_only_preserves_vim_commands_and_inactive_shortcuts"
  && List.nth harness_fn_names 592
     = "thread_event_store_rebase_preserves_mcp_startup_notifications"
  && List.length cfg_gate_exprs = 24
  && count_cfg_expr "unix" = 5
  && count_cfg_expr "not(windows)" = 9
  && count_cfg_expr "target_os = \"windows\"" = 2
  && count_cfg_expr "test" = 7
  && count_cfg_expr "target_os = \"linux\"" = 1
  && inner_cfg_count = 5
  && path_redirects = [ "voice_merge_tests.rs"; "archived_thread_tests.rs"; "cloud_rows_tests.rs"; "dynamic_tool_test_support.rs"; "new_session_tests.rs"; "startup_defaults_tests.rs"; "backend_ownership_tests.rs"; "tests/conversation_width_tests.rs"; "tests/copy_mode_tests.rs"; "tests/mcp_login_tests.rs"; "tests/math_interruption_tests.rs"; "tests/security_setup_tests.rs"; "tests/advanced_reasoning_tests.rs"; "tests/agents_navigation_tests.rs"; "tests/approvals_reviewer_error_tests.rs"; "tests/backend_banner_fallback_tests.rs"; "tests/backend_banner_recovery_tests.rs"; "tests/backend_banner_startup_tests.rs"; "tests/background_exit_tests.rs"; "tests/background_task_defaults_tests.rs"; "tests/browsing_pagination_tests.rs"; "tests/buffered_replay.rs"; "tests/cloud_feedback_tests.rs"; "tests/command_auth_daybreak_tests.rs"; "tests/config_toggles_tests.rs"; "tests/connector_policy.rs"; "tests/disconnect_tests.rs"; "tests/external_writer_fork_tests.rs"; "tests/fork_workspace_roots_tests.rs"; "tests/fresh_sparkle_tests.rs"; "tests/home_cleanup_tests.rs"; "tests/key_chords.rs"; "tests/local_command_scroll_tests.rs"; "tests/luna_reserve_recovery_tests.rs"; "tests/marketplace_upgrade_tests.rs"; "tests/mcp_startup.rs"; "tests/misalignment_policy_tests.rs"; "tests/model_defaults_tests.rs"; "tests/pagination_completion_tests.rs"; "tests/patch_approval_tests.rs"; "tests/permission_selection_tests.rs"; "tests/projectless_tests.rs"; "tests/quick_dials_tests.rs"; "tests/unavailable_commands_tests.rs"; "tests/view_routing_tests.rs"; "tests/backend_sessions_tests.rs"; "tests/history_hydration_tests.rs"; "tests/permission_shortcuts_tests.rs"; "tests/reasoning_resume_tests.rs"; "tests/recap_generation_tests.rs"; "tests/resume_shutdown_tests.rs"; "tests/saved_chat_loading_tests.rs"; "tests/session_lifecycle_requests.rs"; "tests/side_chat_policy_tests.rs"; "tests/sidebar_chooser_hover_tests.rs"; "tests/sidebar_file_path_tests.rs"; "tests/startup_frame_tests.rs"; "tests/startup_warnings_tests.rs"; "tests/stream_animation_tests.rs"; "tests/streaming_interleave_e2e.rs"; "tests/thread_usage.rs"; "tests/transcript_composer.rs"; "tests/transcript_selection.rs"; "tests/turn_submission.rs"; "tests/user_verification_routes_tests.rs"; "tests/worktree_background_terminals_tests.rs"; "tests/active_reconnect_tests.rs"; "tests/navigation_reconnect_tests.rs"; "tests/backend_event_tests.rs"; "thread_event_buffer_tests.rs" ]
  && cfg_attr_gates = [ ("target_os = \"windows\"", "ignore = \"snapshot path rendering differs on Windows\"") ]
  && derive_trait_lists = [ [ "Clone"; "Copy"; "PartialEq"; "Eq" ]; [ "Clone"; "Copy"; "PartialEq" ]; [ "Clone"; "Copy"; "PartialEq" ]; [ "Clone"; "Copy"; "PartialEq"; "Eq" ]; [ "Clone"; "Copy"; "PartialEq"; "Eq" ]; [ "Clone"; "Copy"; "Debug"; "Eq"; "PartialEq" ]; [ "Clone"; "Copy"; "PartialEq"; "Eq" ]; [ "Clone"; "Copy"; "Debug"; "Eq"; "PartialEq" ]; [ "Clone"; "Copy" ]; [ "Debug" ] ]
  && expect_lints = [ "clippy::await_holding_invalid_type, reason = \"Exercise the recovery timeout while the history store is locked.\"" ]
  && serial_args = [ None ]
  (* Production deviation fixed this round:
     plugin_mentions.rs plugin_mention_description trims
     with Rust str::trim (Unicode White_Space) and falls
     through to the marketplace name when the short
     description is empty after trimming;
     plugin_mention_description trimmed with OCaml
     String.trim (ASCII whitespace only), so an
     NBSP-only description was kept and NBSP padding
     survived. *)
  && Codex_app_state.plugin_mention_description
       ~short_description:(Some "\194\160")
       ~marketplace_name:"market"
     = Some "market"
  && Codex_app_state.plugin_mention_description
       ~short_description:
         (Some "\227\128\128desc\227\128\128")
       ~marketplace_name:"market"
     = Some "desc"
  && Codex_app_state.plugin_mention_description
       ~short_description:None
       ~marketplace_name:"\194\160"
     = None
