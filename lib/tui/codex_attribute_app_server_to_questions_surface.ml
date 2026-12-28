(* Attribute semantics surface: twelfth embodied chunk
   of the attribute-occurrence census (completeness
   deepening round fifty).  Upstream codex-rs/tui at
   52baeae.  This chunk continues the test-harness /
   test-gate layer with the next 700 occurrences in path
   order after round forty-nine's
   chatwidget/tests/app_server.rs:544 #[tokio::test]
   (chatwidget/tests/app_server.rs:587 #[tokio::test] ..
   chatwidget/tests/questions_tests.rs:1625
   #[tokio::test]; tokio::test 658, cfg 30, test 9,
   track_caller 1, serial 1, derive 1), taking all 183
   remaining entries of the
   feedback_view_to_copy_export_picker_tests residual
   module (183 -> 0, exhausting it) plus the first 517
   entries of the copy_export_picker_tests_to_daybreak
   residual module (1402 -> 885 remaining there).  Each
   entry carries source, line, head, full attribute text
   (whitespace-collapsed) and target line, moved verbatim
   out of the codex_attribute_residual_* registry.  The
   effect classifier in
   codex_attribute_activation_to_app_event_surface gives
   every embodied attribute its semantic effect
   (Test_harness with tokio runtime arguments, Cfg_gate,
   Track_caller, Serial_test, Derive_traits).
   ococ overlap: registry only, no replacement. *)

module A = Codex_attribute_activation_to_app_event_surface

type entry = string * int * string * string * string

let embodied_entries : entry list =
  [
  ("src/chatwidget/tests/app_server.rs", 587, "tokio::test", "#[tokio::test]", "async fn safety_buffering_without_retry_shows_short_app_message() {");
  ("src/chatwidget/tests/app_server.rs", 627, "tokio::test", "#[tokio::test]", "async fn safety_buffering_ignores_hidden_stale_and_historical_updates() {");
  ("src/chatwidget/tests/app_server.rs", 680, "tokio::test", "#[tokio::test]", "async fn tool_suggestion_install_url_is_validated_before_opening() {");
  ("src/chatwidget/tests/app_server.rs", 753, "tokio::test", "#[tokio::test]", "async fn invalid_url_elicitation_is_declined() {");
  ("src/chatwidget/tests/app_server.rs", 791, "tokio::test", "#[tokio::test]", "async fn statusline_workspace_follows_sole_executor_and_legacy_settings() {");
  ("src/chatwidget/tests/app_server.rs", 819, "tokio::test", "#[tokio::test]", "async fn statusline_and_title_abbreviate_only_the_local_workspace() {");
  ("src/chatwidget/tests/app_server.rs", 859, "tokio::test", "#[tokio::test]", "async fn thread_settings_updated_updates_visible_state_without_transcript() {");
  ("src/chatwidget/tests/app_server.rs", 959, "tokio::test", "#[tokio::test]", "async fn thread_settings_updated_during_replay_restores_effort_without_animating() {");
  ("src/chatwidget/tests/app_server.rs", 1006, "tokio::test", "#[tokio::test]", "async fn thread_settings_updated_preserves_default_settings_for_plan_mode() {");
  ("src/chatwidget/tests/app_server.rs", 1042, "tokio::test", "#[tokio::test]", "async fn collab_spawn_end_shows_requested_model_and_effort() {");
  ("src/chatwidget/tests/app_server.rs", 1112, "tokio::test", "#[tokio::test]", "async fn live_app_server_user_message_item_completed_does_not_duplicate_rendered_prompt() {");
  ("src/chatwidget/tests/app_server.rs", 1151, "tokio::test", "#[tokio::test]", "async fn live_app_server_user_message_omits_unsupported_media() {");
  ("src/chatwidget/tests/app_server.rs", 1191, "tokio::test", "#[tokio::test]", "async fn live_app_server_turn_completed_clears_working_status_after_answer_item() {");
  ("src/chatwidget/tests/app_server.rs", 1283, "tokio::test", "#[tokio::test]", "async fn live_app_server_turn_started_sets_feedback_turn_id() {");
  ("src/chatwidget/tests/app_server.rs", 1327, "tokio::test", "#[tokio::test]", "async fn live_app_server_warning_notification_renders_message() {");
  ("src/chatwidget/tests/app_server.rs", 1381, "tokio::test", "#[tokio::test]", "async fn live_app_server_guardian_warning_notification_renders_message() {");
  ("src/chatwidget/tests/app_server.rs", 1402, "tokio::test", "#[tokio::test]", "async fn live_app_server_strict_review_required_notification_renders_message() {");
  ("src/chatwidget/tests/app_server.rs", 1435, "tokio::test", "#[tokio::test]", "async fn config_warning_during_turn_retains_transcript_details() {");
  ("src/chatwidget/tests/app_server.rs", 1458, "tokio::test", "#[tokio::test]", "async fn sqlite_recovery_warning_shows_backup_and_metadata_limitations() {");
  ("src/chatwidget/tests/app_server.rs", 1480, "tokio::test", "#[tokio::test]", "async fn startup_config_warning_is_not_repeated_by_thread() {");
  ("src/chatwidget/tests/app_server.rs", 1552, "tokio::test", "#[tokio::test]", "async fn live_app_server_file_change_item_started_preserves_changes() {");
  ("src/chatwidget/tests/app_server.rs", 1600, "tokio::test", "#[tokio::test]", "async fn live_app_server_command_execution_strips_shell_wrapper() {");
  ("src/chatwidget/tests/app_server.rs", 1676, "tokio::test", "#[tokio::test]", "async fn live_app_server_command_output_delta_transcript_snapshot() {");
  ("src/chatwidget/tests/app_server.rs", 1727, "tokio::test", "#[tokio::test]", "async fn live_app_server_sub_agent_activity_renders_once() {");
  ("src/chatwidget/tests/app_server.rs", 1765, "tokio::test", "#[tokio::test]", "async fn live_app_server_collab_wait_items_render_history() {");
  ("src/chatwidget/tests/app_server.rs", 1855, "tokio::test", "#[tokio::test]", "async fn live_app_server_collab_spawn_completed_renders_requested_model_and_effort() {");
  ("src/chatwidget/tests/app_server.rs", 1921, "tokio::test", "#[tokio::test]", "async fn live_app_server_failed_turn_does_not_duplicate_error_history() {");
  ("src/chatwidget/tests/app_server.rs", 1990, "tokio::test", "#[tokio::test]", "async fn live_app_server_failed_turn_consolidates_streamed_answer() {");
  ("src/chatwidget/tests/app_server.rs", 2026, "tokio::test", "#[tokio::test]", "async fn live_app_server_turn_completion_repairs_dropped_message_deltas() {");
  ("src/chatwidget/tests/app_server.rs", 2098, "tokio::test", "#[tokio::test]", "async fn live_app_server_interleaved_flush_repairs_mismatched_completion() {");
  ("src/chatwidget/tests/app_server.rs", 2146, "tokio::test", "#[tokio::test]", "async fn live_app_server_stream_recovery_restores_previous_status_header() {");
  ("src/chatwidget/tests/app_server.rs", 2271, "tokio::test", "#[tokio::test]", "async fn live_app_server_errors_render_upstream_message() {");
  ("src/chatwidget/tests/app_server.rs", 2304, "tokio::test", "#[tokio::test]", "async fn live_app_server_server_overloaded_error_renders_error() {");
  ("src/chatwidget/tests/app_server.rs", 2366, "tokio::test", "#[tokio::test]", "async fn live_app_server_cyber_policy_error_renders_dedicated_notice() {");
  ("src/chatwidget/tests/app_server.rs", 2414, "tokio::test", "#[tokio::test]", "async fn app_server_safety_access_errors_render_dedicated_notice() {");
  ("src/chatwidget/tests/app_server.rs", 2457, "tokio::test", "#[tokio::test]", "async fn live_app_server_model_verification_renders_warning() {");
  ("src/chatwidget/tests/app_server.rs", 2479, "tokio::test", "#[tokio::test]", "async fn live_app_server_invalid_thread_name_update_is_ignored() {");
  ("src/chatwidget/tests/app_server.rs", 2500, "tokio::test", "#[tokio::test]", "async fn live_app_server_manual_thread_name_updates_status_surfaces() {");
  ("src/chatwidget/tests/app_server.rs", 2535, "tokio::test", "#[tokio::test]", "async fn live_app_server_automatic_thread_name_update_is_silent() {");
  ("src/chatwidget/tests/app_server.rs", 2570, "tokio::test", "#[tokio::test]", "async fn live_app_server_manual_thread_name_is_visible_before_notification() {");
  ("src/chatwidget/tests/app_server.rs", 2595, "tokio::test", "#[tokio::test]", "async fn thread_name_suggestion_requires_matching_thread_and_request() {");
  ("src/chatwidget/tests/app_server.rs", 2626, "tokio::test", "#[tokio::test]", "async fn live_app_server_thread_closed_requests_immediate_exit() {");
  ("src/chatwidget/tests/app_server.rs", 2640, "tokio::test", "#[tokio::test]", "async fn permission_discovery_invalidates_on_thread_settings_and_uses_updated_cwd() {");
  ("src/chatwidget/tests/app_server.rs", 2664, "tokio::test", "#[tokio::test]", "async fn sqlite_log_write_warning_is_visible_in_warnings() {");
  ("src/chatwidget/tests/approval_requests.rs", 7, "tokio::test", "#[tokio::test]", "async fn exec_approval_emits_proposed_command_and_decision_history() {");
  ("src/chatwidget/tests/approval_requests.rs", 52, "tokio::test", "#[tokio::test]", "async fn app_server_exec_approval_request_splits_shell_wrapped_command() {");
  ("src/chatwidget/tests/approval_requests.rs", 97, "tokio::test", "#[tokio::test]", "async fn app_server_write_stdin_approval_renders_terminal_input() {");
  ("src/chatwidget/tests/approval_requests.rs", 137, "test", "#[test]", "fn app_server_exec_approval_request_preserves_permissions_context() {");
  ("src/chatwidget/tests/approval_requests.rs", 203, "tokio::test", "#[tokio::test]", "async fn network_exec_approval_history_describes_session_host_allowance() {");
  ("src/chatwidget/tests/approval_requests.rs", 250, "tokio::test", "#[tokio::test]", "async fn network_exec_approval_history_describes_one_time_host_allowance() {");
  ("src/chatwidget/tests/approval_requests.rs", 293, "tokio::test", "#[tokio::test]", "async fn network_exec_approval_history_describes_canceled_host_request() {");
  ("src/chatwidget/tests/approval_requests.rs", 336, "test", "#[test]", "fn app_server_request_permissions_preserves_file_system_permissions() {");
  ("src/chatwidget/tests/approval_requests.rs", 395, "tokio::test", "#[tokio::test]", "async fn exec_approval_uses_approval_id_when_present() {");
  ("src/chatwidget/tests/approval_requests.rs", 442, "tokio::test", "#[tokio::test]", "async fn exec_approval_decision_truncates_multiline_and_long_commands() {");
  ("src/chatwidget/tests/backend_banners_tests.rs", 28, "tokio::test", "#[tokio::test]", "async fn backend_banner_presentation_and_cta_do_not_imply_recovery() {");
  ("src/chatwidget/tests/backend_banners_tests.rs", 104, "tokio::test", "#[tokio::test]", "async fn backend_banner_zero_actions_preserve_guidance_and_composer_input() {");
  ("src/chatwidget/tests/backend_banners_tests.rs", 141, "tokio::test", "#[tokio::test]", "async fn backend_banner_dismissal_tracks_occurrence_not_copy_or_model() {");
  ("src/chatwidget/tests/backend_banners_tests.rs", 164, "tokio::test", "#[tokio::test]", "async fn backend_banner_occurrence_uses_explicit_or_legacy_source_model() {");
  ("src/chatwidget/tests/backend_banners_tests.rs", 188, "tokio::test", "#[tokio::test]", "async fn backend_banner_turn_on_another_model_preserves_hidden_occurrence() {");
  ("src/chatwidget/tests/backend_banners_tests.rs", 207, "tokio::test", "#[tokio::test]", "async fn backend_banner_restores_only_programmatically_displaced_switch_prompt() {");
  ("src/chatwidget/tests/backend_banners_tests.rs", 233, "tokio::test", "#[tokio::test]", "async fn owner_notification_completion_cannot_cross_account_change() {");
  ("src/chatwidget/tests/backend_banners_tests.rs", 261, "tokio::test", "#[tokio::test]", "async fn backend_banner_new_turn_dismisses_only_shown_dismissible_content() {");
  ("src/chatwidget/tests/backend_banners_tests.rs", 291, "tokio::test", "#[tokio::test]", "async fn backend_banner_invalid_content_and_absence_restore_fallback() {");
  ("src/chatwidget/tests/backend_banners_tests.rs", 321, "tokio::test", "#[tokio::test]", "async fn backend_banner_fallback_candidates_and_notice_follow_selected_model() {");
  ("src/chatwidget/tests/backend_banners_tests.rs", 372, "tokio::test", "#[tokio::test]", "async fn backend_banner_sparse_updates_preserve_visible_and_dismissed_occurrences() {");
  ("src/chatwidget/tests/backend_banners_tests.rs", 395, "tokio::test", "#[tokio::test]", "async fn backend_banner_changed_remedy_keeps_fallback_until_applicable_replacement() {");
  ("src/chatwidget/tests/bedrock_catalog_tests.rs", 10, "tokio::test", "#[tokio::test]", "async fn bedrock_astra_model_and_reasoning_pickers() {");
  ("src/chatwidget/tests/bedrock_catalog_tests.rs", 93, "tokio::test", "#[tokio::test]", "async fn bedrock_govcloud_model_pickers() {");
  ("src/chatwidget/tests/bedrock_catalog_tests.rs", 121, "tokio::test", "#[tokio::test]", "async fn bedrock_ultrafast_slash_command_selects_and_clears_tier() {");
  ("src/chatwidget/tests/cloud_skill_tests.rs", 1, "cfg", "#![cfg(test)]", "use super::*;");
  ("src/chatwidget/tests/cloud_skill_tests.rs", 7, "tokio::test", "#[tokio::test]", "async fn cloud_skill_picker_distinguishes_same_named_builtin_and_hosted_skills_without_plugins_enabled()");
  ("src/chatwidget/tests/cloud_skill_tests.rs", 97, "tokio::test", "#[tokio::test]", "async fn cloud_skill_picker_shows_plugin_skills_and_submits_the_selected_uri() {");
  ("src/chatwidget/tests/cloud_skill_tests.rs", 164, "tokio::test", "#[tokio::test]", "async fn cloud_skill_recall_reconciles_structured_and_linked_duplicates() {");
  ("src/chatwidget/tests/cloud_skill_tests.rs", 214, "tokio::test", "#[tokio::test]", "async fn cloud_skill_recall_preserves_the_desktop_link_and_its_exact_span() {");
  ("src/chatwidget/tests/collaboration_catalog_tests.rs", 6, "tokio::test", "#[tokio::test]", "async fn collaboration_catalog_selection_clears_restored_prompt_and_survives_model_refresh() {");
  ("src/chatwidget/tests/collaboration_catalog_tests.rs", 60, "tokio::test", "#[tokio::test]", "async fn collaboration_catalog_unavailable_preserves_task_and_plan_input() {");
  ("src/chatwidget/tests/compaction_tests.rs", 30, "tokio::test", "#[tokio::test]", "async fn compaction_status_survives_follow_up_and_preserves_turn_time() {");
  ("src/chatwidget/tests/compaction_tests.rs", 92, "tokio::test", "#[tokio::test]", "async fn manual_compaction_shows_status_before_backend_events() {");
  ("src/chatwidget/tests/compaction_tests.rs", 105, "tokio::test", "#[tokio::test]", "async fn compaction_status_clears_when_turn_ends_without_item_completion() {");
  ("src/chatwidget/tests/compaction_tests.rs", 137, "tokio::test", "#[tokio::test]", "async fn compaction_history_does_not_start_a_timer_or_finish_live_compaction() {");
  ("src/chatwidget/tests/compaction_tests.rs", 161, "tokio::test", "#[tokio::test]", "async fn compaction_snapshot_restores_elapsed_time_and_clears_on_replayed_completion() {");
  ("src/chatwidget/tests/compaction_tests.rs", 203, "tokio::test", "#[tokio::test]", "async fn compaction_retry_status_returns_to_compacting() {");
  ("src/chatwidget/tests/completion_styling_tests.rs", 73, "tokio::test", "#[tokio::test]", "async fn completion_follows_plain_and_streamed_tool_answers() {");
  ("src/chatwidget/tests/completion_styling_tests.rs", 101, "tokio::test", "#[tokio::test]", "async fn completion_live_shows_known_durations_and_preserves_timestamp_fallback() {");
  ("src/chatwidget/tests/completion_styling_tests.rs", 133, "tokio::test", "#[tokio::test]", "async fn completion_replay_preserves_metadata_and_input_without_live_side_effects() {");
  ("src/chatwidget/tests/completion_styling_tests.rs", 196, "tokio::test", "#[tokio::test]", "async fn completion_replay_waits_for_older_turn_items_to_load() {");
  ("src/chatwidget/tests/completion_styling_tests.rs", 239, "tokio::test", "#[tokio::test]", "async fn completion_failed_and_interrupted_turns_do_not_report_success() {");
  ("src/chatwidget/tests/completion_styling_tests.rs", 267, "test", "#[test]", "fn completion_snapshot_normalization_preserves_clock_only_message_lines() {");
  ("src/chatwidget/tests/composer_submission.rs", 17, "tokio::test", "#[tokio::test]", "async fn cloud_recovery_fills_an_earlier_gap_without_replacing_the_active_copy() {");
  ("src/chatwidget/tests/composer_submission.rs", 244, "tokio::test", "#[tokio::test]", "async fn cloud_recovery_settles_an_admitted_turn_before_its_stream_start() {");
  ("src/chatwidget/tests/composer_submission.rs", 320, "tokio::test", "#[tokio::test]", "async fn cloud_connection_keeps_the_editable_draft_until_its_session_arrives() {");
  ("src/chatwidget/tests/composer_submission.rs", 351, "tokio::test", "#[tokio::test]", "async fn disconnected_tab_keeps_exact_exit_out_of_the_queue() {");
  ("src/chatwidget/tests/composer_submission.rs", 364, "tokio::test", "#[tokio::test]", "async fn reconnect_keeps_a_split_command_unselected_in_the_new_widget() {");
  ("src/chatwidget/tests/composer_submission.rs", 387, "tokio::test", "#[tokio::test]", "async fn reconnect_keeps_a_dismissed_command_popup_closed() {");
  ("src/chatwidget/tests/composer_submission.rs", 402, "tokio::test", "#[tokio::test]", "async fn reconnect_queues_enter_and_resumes_ordinary_next_turn_submission() {");
  ("src/chatwidget/tests/composer_submission.rs", 461, "tokio::test", "#[tokio::test]", "async fn alt_v_pastes_with_a_pager_remap_but_sends_with_a_queue_remap() {");
  ("src/chatwidget/tests/composer_submission.rs", 496, "tokio::test", "#[tokio::test]", "async fn composer_submission_sends_once_and_requests_latest() {");
  ("src/chatwidget/tests/composer_submission.rs", 524, "tokio::test", "#[tokio::test]", "async fn dot_composer_sends_expanded_paste_only_to_the_open_room() {");
  ("src/chatwidget/tests/composer_submission.rs", 545, "tokio::test", "#[tokio::test]", "async fn dot_reply_accepts_clipboard_and_file_images_with_a_text_only_coding_model() {");
  ("src/chatwidget/tests/composer_submission.rs", 584, "tokio::test", "#[tokio::test]", "async fn dot_composer_restores_rejected_image_drafts() {");
  ("src/chatwidget/tests/composer_submission.rs", 619, "tokio::test", "#[tokio::test]", "async fn dot_reply_composer_keeps_the_quote_separate_from_the_draft() {");
  ("src/chatwidget/tests/composer_submission.rs", 683, "tokio::test", "#[tokio::test]", "async fn user_submission_does_not_commit_recap_loading_to_history() {");
  ("src/chatwidget/tests/composer_submission.rs", 702, "tokio::test", "#[tokio::test]", "async fn hidden_shell_paste_submits_literal_prompt() {");
  ("src/chatwidget/tests/composer_submission.rs", 713, "tokio::test", "#[tokio::test]", "async fn hidden_shell_paste_recalled_from_history_submits_literal_prompt() {");
  ("src/chatwidget/tests/composer_submission.rs", 729, "tokio::test", "#[tokio::test]", "async fn hidden_shell_paste_queued_during_turn_submits_literal_prompt() {");
  ("src/chatwidget/tests/composer_submission.rs", 750, "tokio::test", "#[tokio::test]", "async fn hidden_shell_paste_restored_by_queue_edit_submits_literal_prompt() {");
  ("src/chatwidget/tests/composer_submission.rs", 766, "tokio::test", "#[tokio::test]", "async fn hidden_shell_paste_restored_by_interrupt_submits_literal_prompt() {");
  ("src/chatwidget/tests/composer_submission.rs", 780, "tokio::test", "#[tokio::test]", "async fn hidden_shell_paste_restored_after_image_rejection_submits_literal_prompt() {");
  ("src/chatwidget/tests/composer_submission.rs", 803, "tokio::test", "#[tokio::test]", "async fn hidden_shell_paste_restored_after_unavailable_model_submits_literal_prompt() {");
  ("src/chatwidget/tests/composer_submission.rs", 818, "tokio::test", "#[tokio::test]", "async fn rejected_hidden_shell_paste_preserves_colliding_draft_paste() {");
  ("src/chatwidget/tests/composer_submission.rs", 844, "tokio::test", "#[tokio::test]", "async fn hidden_shell_paste_queued_before_session_submits_literal_prompt() {");
  ("src/chatwidget/tests/composer_submission.rs", 857, "tokio::test", "#[tokio::test]", "async fn parent_owned_thread_blocks_all_direct_input_entry_points() {");
  ("src/chatwidget/tests/composer_submission.rs", 916, "tokio::test", "#[tokio::test]", "async fn parent_owned_thread_blocks_settings_shortcuts() {");
  ("src/chatwidget/tests/composer_submission.rs", 962, "tokio::test", "#[tokio::test]", "async fn disconnect_restores_initial_prompt_without_submitting_it() {");
  ("src/chatwidget/tests/composer_submission.rs", 973, "tokio::test", "#[tokio::test]", "async fn parent_owned_thread_restores_pending_initial_prompt() {");
  ("src/chatwidget/tests/composer_submission.rs", 1003, "tokio::test", "#[tokio::test]", "async fn parent_owned_thread_preserves_queued_input_before_draining() {");
  ("src/chatwidget/tests/composer_submission.rs", 1037, "tokio::test", "#[tokio::test]", "async fn handoff_image_survives_model_rejection_and_submission_failure() {");
  ("src/chatwidget/tests/composer_submission.rs", 1140, "tokio::test", "#[tokio::test(start_paused = true)]", "async fn local_clipboard_image_does_not_turn_a_held_bang_into_a_shell_command() {");
  ("src/chatwidget/tests/composer_submission.rs", 1199, "tokio::test", "#[tokio::test]", "async fn submission_preserves_text_elements_and_local_images() {");
  ("src/chatwidget/tests/composer_submission.rs", 1293, "tokio::test", "#[tokio::test]", "async fn submission_includes_configured_active_permission_profile() {");
  ("src/chatwidget/tests/composer_submission.rs", 1372, "tokio::test", "#[tokio::test]", "async fn submission_omits_active_permission_profile_for_legacy_snapshot() {");
  ("src/chatwidget/tests/composer_submission.rs", 1426, "tokio::test", "#[tokio::test]", "async fn submission_with_remote_and_local_images_keeps_local_placeholder_numbering() {");
  ("src/chatwidget/tests/composer_submission.rs", 1531, "tokio::test", "#[tokio::test]", "async fn enter_with_only_remote_images_submits_user_turn() {");
  ("src/chatwidget/tests/composer_submission.rs", 1608, "tokio::test", "#[tokio::test]", "async fn shift_enter_with_only_remote_images_does_not_submit_user_turn() {");
  ("src/chatwidget/tests/composer_submission.rs", 1654, "tokio::test", "#[tokio::test]", "async fn enter_with_only_remote_images_does_not_submit_when_modal_is_active() {");
  ("src/chatwidget/tests/composer_submission.rs", 1700, "tokio::test", "#[tokio::test]", "async fn enter_with_only_remote_images_does_not_submit_when_input_disabled() {");
  ("src/chatwidget/tests/composer_submission.rs", 1749, "tokio::test", "#[tokio::test]", "async fn submission_prefers_selected_duplicate_skill_path() {");
  ("src/chatwidget/tests/composer_submission.rs", 1839, "tokio::test", "#[tokio::test]", "async fn plugin_mention_does_not_suppress_same_name_skill() {");
  ("src/chatwidget/tests/composer_submission.rs", 1938, "tokio::test", "#[tokio::test]", "async fn blocked_image_restore_preserves_mention_bindings() {");
  ("src/chatwidget/tests/composer_submission.rs", 1993, "tokio::test", "#[tokio::test]", "async fn blocked_image_restore_with_remote_images_keeps_local_placeholder_mapping() {");
  ("src/chatwidget/tests/composer_submission.rs", 2037, "tokio::test", "#[tokio::test]", "async fn draft_handoffs_preserve_literal_and_shell_bang() {");
  ("src/chatwidget/tests/composer_submission.rs", 2095, "tokio::test", "#[tokio::test]", "async fn startup_draft_handoff_preserves_cursor_and_large_paste() {");
  ("src/chatwidget/tests/composer_submission.rs", 2117, "tokio::test", "#[tokio::test]", "async fn startup_draft_handoff_merges_existing_prompt_images_and_large_pastes() {");
  ("src/chatwidget/tests/composer_submission.rs", 2182, "tokio::test", "#[tokio::test]", "async fn startup_draft_handoff_rebases_cursor_around_colliding_large_pastes() {");
  ("src/chatwidget/tests/composer_submission.rs", 2227, "tokio::test", "#[tokio::test]", "async fn startup_draft_handoff_preserves_cleared_history_across_session_configuration() {");
  ("src/chatwidget/tests/composer_submission.rs", 2289, "tokio::test", "#[tokio::test]", "async fn startup_draft_handoff_keeps_vim_insert_mode_for_nonempty_drafts() {");
  ("src/chatwidget/tests/composer_submission.rs", 2310, "tokio::test", "#[tokio::test]", "async fn startup_draft_handoff_syncs_file_search_with_restored_interior_cursor() {");
  ("src/chatwidget/tests/composer_submission.rs", 2333, "tokio::test", "#[tokio::test]", "async fn startup_draft_file_search_waits_for_protected_view_and_enabled_input() {");
  ("src/chatwidget/tests/composer_submission.rs", 2373, "tokio::test", "#[tokio::test]", "async fn queued_restore_with_remote_images_keeps_local_placeholder_mapping() {");
  ("src/chatwidget/tests/composer_submission.rs", 2418, "tokio::test", "#[tokio::test]", "async fn restored_message_preserves_existing_composer_draft_and_attachments() {");
  ("src/chatwidget/tests/composer_submission.rs", 2464, "tokio::test", "#[tokio::test]", "async fn interrupted_turn_restore_keeps_active_mode_for_resubmission() {");
  ("src/chatwidget/tests/composer_submission.rs", 2510, "tokio::test", "#[tokio::test]", "async fn remap_placeholders_uses_attachment_labels() {");
  ("src/chatwidget/tests/composer_submission.rs", 2579, "tokio::test", "#[tokio::test]", "async fn remap_placeholders_uses_byte_ranges_when_placeholder_missing() {");
  ("src/chatwidget/tests/composer_submission.rs", 2641, "tokio::test", "#[tokio::test]", "async fn empty_enter_during_task_does_not_queue() {");
  ("src/chatwidget/tests/composer_submission.rs", 2678, "tokio::test", "#[tokio::test]", "async fn output_free_esc_interrupt_keeps_prompt_and_opens_blank_composer() {");
  ("src/chatwidget/tests/composer_submission.rs", 2714, "tokio::test", "#[tokio::test]", "async fn output_free_ctrl_c_interrupt_keeps_prompt_and_opens_blank_composer() {");
  ("src/chatwidget/tests/composer_submission.rs", 2740, "tokio::test", "#[tokio::test]", "async fn pending_steer_esc_does_not_steal_vim_insert_escape() {");
  ("src/chatwidget/tests/composer_submission.rs", 2769, "tokio::test", "#[tokio::test]", "async fn pending_steer_interrupt_uses_remapped_binding() {");
  ("src/chatwidget/tests/composer_submission.rs", 2795, "tokio::test", "#[tokio::test]", "async fn interrupted_reopened_steer_keeps_its_receipt_while_parked() {");
  ("src/chatwidget/tests/composer_submission.rs", 2844, "tokio::test", "#[tokio::test]", "async fn cloud_interrupt_retries_only_the_discarded_steer_after_handoff() {");
  ("src/chatwidget/tests/composer_submission.rs", 2980, "tokio::test", "#[tokio::test]", "async fn cloud_follow_up_returns_to_draft_when_either_interrupt_succeeds() {");
  ("src/chatwidget/tests/composer_submission.rs", 3015, "tokio::test", "#[tokio::test]", "async fn rejected_cloud_follow_up_keeps_the_new_draft_separate() {");
  ("src/chatwidget/tests/composer_submission.rs", 3042, "tokio::test", "#[tokio::test]", "async fn resumed_steers_reconcile_by_client_id_and_hold_unmatched_admissions() {");
  ("src/chatwidget/tests/composer_submission.rs", 3136, "tokio::test", "#[tokio::test]", "async fn restore_thread_input_state_applies_running_state_policy() {");
  ("src/chatwidget/tests/composer_submission.rs", 3277, "tokio::test", "#[tokio::test]", "async fn default_shortcuts_edit_most_recent_queued_message() {");
  ("src/chatwidget/tests/composer_submission.rs", 3299, "tokio::test", "#[tokio::test]", "async fn unbound_queued_message_edit_does_not_fall_back_to_alt_up() {");
  ("src/chatwidget/tests/composer_submission.rs", 3320, "tokio::test", "#[tokio::test]", "async fn queued_message_edit_hint_displays_configured_chords() {");
  ("src/chatwidget/tests/composer_submission.rs", 3351, "tokio::test", "#[tokio::test]", "async fn enqueueing_history_prompt_multiple_times_is_stable() {");
  ("src/chatwidget/tests/composer_submission.rs", 3379, "tokio::test", "#[tokio::test]", "async fn submit_user_message_ignores_inaccessible_app_mentions_from_bindings() {");
  ("src/chatwidget/tests/composer_submission.rs", 3437, "test", "#[test]", "fn user_message_display_from_inputs_matches_flattened_user_message_shape() {");
  ("src/chatwidget/tests/composer_submission.rs", 3483, "test", "#[test]", "fn user_message_display_from_inputs_hides_prompt_context() {");
  ("src/chatwidget/tests/composer_submission.rs", 3509, "test", "#[test]", "fn task_and_plugin_mentions_with_same_name_keep_prompt_order() {");
  ("src/chatwidget/tests/composer_submission.rs", 3641, "tokio::test", "#[tokio::test]", "async fn task_mention_submission_and_transcript_preserve_the_visible_title() {");
  ("src/chatwidget/tests/composer_submission.rs", 3717, "tokio::test", "#[tokio::test]", "async fn switching_task_hosts_keeps_only_the_supported_reference_at_its_original_position() {");
  ("src/chatwidget/tests/composer_submission.rs", 3832, "tokio::test", "#[tokio::test]", "async fn committed_user_message_with_hidden_prompt_context_renders_local_images() {");
  ("src/chatwidget/tests/composer_submission.rs", 3869, "tokio::test", "#[tokio::test]", "async fn interrupt_restores_queued_messages_into_composer() {");
  ("src/chatwidget/tests/composer_submission.rs", 3907, "tokio::test", "#[tokio::test]", "async fn interrupt_prepends_queued_messages_before_existing_composer_text() {");
  ("src/chatwidget/tests/composer_submission.rs", 3938, "tokio::test", "#[tokio::test]", "async fn reconnect_resumes_unsent_input_and_reconciles_confirmed_submissions() {");
  ("src/chatwidget/tests/composer_submission.rs", 4046, "tokio::test", "#[tokio::test]", "async fn reconnect_keeps_queue_paused_after_pending_compact() {");
  ("src/chatwidget/tests/composer_submission.rs", 4063, "tokio::test", "#[tokio::test(flavor = \"multi_thread\")]", "async fn image_submission_is_portable_for_new_turns_and_steers() {");
  ("src/chatwidget/tests/composer_submission.rs", 4210, "tokio::test", "#[tokio::test(flavor = \"multi_thread\")]", "async fn image_preparation_failure_restores_full_input_without_submitting() {");
  ("src/chatwidget/tests/composer_submission.rs", 4331, "test", "#[test]", "fn image_preparation_keeps_input_responsive_and_preserves_pending_input() {");
  ("src/chatwidget/tests/composer_submission.rs", 4501, "tokio::test", "#[tokio::test]", "async fn archived_view_preserves_pending_steer_when_interrupt_arrives() {");
  ("src/chatwidget/tests/composer_submission.rs", 4520, "tokio::test", "#[tokio::test]", "async fn archived_view_preserves_initial_prompt_and_dismisses_search() {");
  ("src/chatwidget/tests/composer_submission.rs", 4541, "tokio::test", "#[tokio::test]", "async fn provider_error_recovers_only_the_rejected_steer() {");
  ("src/chatwidget/tests/composer_submission.rs", 4569, "tokio::test", "#[tokio::test]", "async fn provider_error_recovers_the_rejected_initial_prompt() {");
  ("src/chatwidget/tests/computer_activity_tests.rs", 30, "tokio::test", "#[tokio::test]", "async fn computer_activity_live_and_replay_group_identically() {");
  ("src/chatwidget/tests/computer_activity_tests.rs", 66, "tokio::test", "#[tokio::test]", "async fn computer_activity_keeps_reasoning_in_order_live_and_replayed() {");
  ("src/chatwidget/tests/computer_activity_tests.rs", 133, "tokio::test", "#[tokio::test]", "async fn computer_activity_preserves_boundaries_and_expanded_output() {");
  ("src/chatwidget/tests/computer_activity_tests.rs", 157, "tokio::test", "#[tokio::test]", "async fn computer_activity_out_of_order_completion_and_interruption() {");
  ("src/chatwidget/tests/computer_activity_tests.rs", 180, "tokio::test", "#[tokio::test]", "async fn restored_computer_activity_stops_showing_progress_at_idle() {");
  ("src/chatwidget/tests/config_errors_tests.rs", 3, "tokio::test", "#[tokio::test]", "async fn chained_config_error_wraps_in_history_snapshot() {");
  ("src/chatwidget/tests/copy_export_picker_tests.rs", 8, "tokio::test", "#[tokio::test]", "async fn whole_response_copy_uses_followup_labels() {");
  ("src/chatwidget/tests/copy_export_picker_tests.rs", 38, "tokio::test", "#[tokio::test]", "async fn completed_response_copy_preserves_markdown_line_endings() {");
  ("src/chatwidget/tests/copy_export_picker_tests.rs", 61, "tokio::test", "#[tokio::test]", "async fn copy_export_picker_custom_keys_preserve_payloads_and_composer_draft() {");
  ("src/chatwidget/tests/copy_export_picker_tests.rs", 191, "tokio::test", "#[tokio::test]", "async fn owned_copy_opens_transcript_selection() {");
  ("src/chatwidget/tests/copy_export_picker_tests.rs", 207, "tokio::test", "#[tokio::test]", "async fn completed_copy_source_survives_replay_and_stream_consolidation() {");
  ("src/chatwidget/tests/dynamic_activity_tests.rs", 33, "tokio::test", "#[tokio::test]", "async fn terminal_dynamic_activity_retains_calls_across_both_fallbacks() {");
  ("src/chatwidget/tests/dynamic_activity_tests.rs", 85, "tokio::test", "#[tokio::test]", "async fn owned_dynamic_activity_updates_the_retained_row_after_config_refresh() {");
  ("src/chatwidget/tests/dynamic_activity_tests.rs", 114, "tokio::test", "#[tokio::test]", "async fn turn_finalization_drains_lifecycle_queue_before_interrupting_remaining_calls() {");
  ("src/chatwidget/tests/exec_flow.rs", 5, "tokio::test", "#[tokio::test]", "async fn external_writer_snapshot_freezes_active_command_and_mcp_rows() {");
  ("src/chatwidget/tests/exec_flow.rs", 54, "tokio::test", "#[tokio::test]", "async fn replayed_background_terminals_belong_to_the_displayed_thread() {");
  ("src/chatwidget/tests/exec_flow.rs", 109, "tokio::test", "#[tokio::test]", "async fn replayed_command_completion_preserves_tracking_without_duplicate_starts() {");
  ("src/chatwidget/tests/exec_flow.rs", 142, "tokio::test", "#[tokio::test]", "async fn replayed_completion_preserves_unrelated_running_command() {");
  ("src/chatwidget/tests/exec_flow.rs", 185, "tokio::test", "#[tokio::test]", "async fn failed_exploration_keeps_overlapping_commands_active_until_all_finish() {");
  ("src/chatwidget/tests/exec_flow.rs", 224, "tokio::test", "#[tokio::test]", "async fn exploration_nonzero_exits_remain_visible_beside_successful_reads() {");
  ("src/chatwidget/tests/exec_flow.rs", 275, "tokio::test", "#[tokio::test]", "async fn exploration_reasoning_during_followup_command_stays_ordered() {");
  ("src/chatwidget/tests/exec_flow.rs", 291, "tokio::test", "#[tokio::test]", "async fn adjacent_exploration_groups_across_reasoning_live_and_replayed() {");
  ("src/chatwidget/tests/exec_flow.rs", 396, "tokio::test", "#[tokio::test]", "async fn replayed_commands_preserve_individual_output_and_failure_status() {");
  ("src/chatwidget/tests/exec_flow.rs", 495, "tokio::test", "#[tokio::test]", "async fn unified_exec_begin_restores_status_indicator_after_preamble() {");
  ("src/chatwidget/tests/exec_flow.rs", 512, "tokio::test", "#[tokio::test]", "async fn unified_exec_begin_restores_working_status_snapshot() {");
  ("src/chatwidget/tests/exec_flow.rs", 536, "tokio::test", "#[tokio::test]", "async fn exec_history_cell_shows_working_then_completed() {");
  ("src/chatwidget/tests/exec_flow.rs", 566, "tokio::test", "#[tokio::test]", "async fn exec_history_cell_shows_working_then_failed() {");
  ("src/chatwidget/tests/exec_flow.rs", 590, "tokio::test", "#[tokio::test]", "async fn exec_end_without_begin_uses_event_command() {");
  ("src/chatwidget/tests/exec_flow.rs", 637, "tokio::test", "#[tokio::test]", "async fn exec_end_without_begin_does_not_flush_unrelated_running_exploring_cell() {");
  ("src/chatwidget/tests/exec_flow.rs", 678, "tokio::test", "#[tokio::test]", "async fn exec_end_without_begin_flushes_completed_unrelated_exploring_cell() {");
  ("src/chatwidget/tests/exec_flow.rs", 717, "tokio::test", "#[tokio::test]", "async fn overlapping_exploring_exec_end_is_not_misclassified_as_orphan() {");
  ("src/chatwidget/tests/exec_flow.rs", 749, "tokio::test", "#[tokio::test]", "async fn exec_history_shows_unified_exec_startup_commands() {");
  ("src/chatwidget/tests/exec_flow.rs", 782, "tokio::test", "#[tokio::test]", "async fn exec_history_shows_unified_exec_tool_calls() {");
  ("src/chatwidget/tests/exec_flow.rs", 810, "tokio::test", "#[tokio::test]", "async fn unified_exec_unknown_end_with_active_exploring_cell_snapshot() {");
  ("src/chatwidget/tests/exec_flow.rs", 839, "tokio::test", "#[tokio::test]", "async fn unified_exec_late_exit_updates_the_original_row() -> color_eyre::Result<()> {");
  ("src/chatwidget/tests/exec_flow.rs", 886, "tokio::test", "#[tokio::test]", "async fn unified_exec_interaction_after_task_complete_is_suppressed() {");
  ("src/chatwidget/tests/exec_flow.rs", 903, "tokio::test", "#[tokio::test]", "async fn unified_exec_wait_after_final_agent_message_snapshot() {");
  ("src/chatwidget/tests/exec_flow.rs", 922, "tokio::test", "#[tokio::test]", "async fn unified_exec_wait_before_streamed_agent_message_snapshot() {");
  ("src/chatwidget/tests/exec_flow.rs", 946, "tokio::test", "#[tokio::test]", "async fn final_worked_for_uses_cumulative_turn_duration_snapshot() {");
  ("src/chatwidget/tests/exec_flow.rs", 992, "tokio::test", "#[tokio::test]", "async fn unified_exec_wait_status_header_updates_on_late_command_display() {");
  ("src/chatwidget/tests/exec_flow.rs", 1019, "tokio::test", "#[tokio::test]", "async fn unified_exec_empty_poll_for_finished_process_does_not_show_waiting_status() {");
  ("src/chatwidget/tests/exec_flow.rs", 1035, "tokio::test", "#[tokio::test]", "async fn unified_exec_waiting_multiple_empty_snapshots() {");
  ("src/chatwidget/tests/exec_flow.rs", 1084, "tokio::test", "#[tokio::test]", "async fn unified_exec_wait_status_renders_command_in_single_details_row_snapshot() {");
  ("src/chatwidget/tests/exec_flow.rs", 1104, "tokio::test", "#[tokio::test]", "async fn unified_exec_empty_then_non_empty_snapshot() {");
  ("src/chatwidget/tests/exec_flow.rs", 1122, "tokio::test", "#[tokio::test]", "async fn unified_exec_non_empty_then_empty_snapshots() {");
  ("src/chatwidget/tests/exec_flow.rs", 1151, "tokio::test", "#[tokio::test]", "async fn view_image_tool_call_adds_history_cell() {");
  ("src/chatwidget/tests/exec_flow.rs", 1164, "tokio::test", "#[tokio::test]", "async fn view_image_tool_call_preserves_foreign_path() {");
  ("src/chatwidget/tests/exec_flow.rs", 1179, "tokio::test", "#[tokio::test]", "async fn image_generation_begin_restores_working_status_after_single_line_preamble() {");
  ("src/chatwidget/tests/exec_flow.rs", 1191, "tokio::test", "#[tokio::test]", "async fn image_generation_call_adds_history_cell() {");
  ("src/chatwidget/tests/exec_flow.rs", 1245, "tokio::test", "#[tokio::test]", "async fn exec_history_extends_previous_when_consecutive() {");
  ("src/chatwidget/tests/exec_flow.rs", 1295, "tokio::test", "#[tokio::test]", "async fn user_shell_command_renders_output_not_exploring() {");
  ("src/chatwidget/tests/exec_flow.rs", 1323, "tokio::test", "#[tokio::test]", "async fn bang_shell_enter_while_task_running_submits_run_user_shell_command() {");
  ("src/chatwidget/tests/exec_flow.rs", 1376, "tokio::test", "#[tokio::test]", "async fn user_message_during_user_shell_command_is_queued_not_steered() {");
  ("src/chatwidget/tests/exec_flow.rs", 1423, "tokio::test", "#[tokio::test]", "async fn disabled_slash_command_while_task_running_snapshot() {");
  ("src/chatwidget/tests/exec_flow.rs", 1447, "tokio::test", "#[tokio::test]", "async fn approval_modal_exec_snapshot() -> anyhow::Result<()> {");
  ("src/chatwidget/tests/exec_flow.rs", 1508, "tokio::test", "#[tokio::test]", "async fn approval_modal_exec_without_reason_snapshot() -> anyhow::Result<()> {");
  ("src/chatwidget/tests/exec_flow.rs", 1552, "tokio::test", "#[tokio::test]", "async fn approval_modal_exec_multiline_prefix_hides_execpolicy_option_snapshot()");
  ("src/chatwidget/tests/exec_flow.rs", 1598, "tokio::test", "#[tokio::test]", "async fn approval_modal_patch_snapshot() -> anyhow::Result<()> {");
  ("src/chatwidget/tests/exec_flow.rs", 1640, "tokio::test", "#[tokio::test]", "async fn interrupt_preserves_unified_exec_processes() {");
  ("src/chatwidget/tests/exec_flow.rs", 1671, "tokio::test", "#[tokio::test]", "async fn interrupt_preserves_unified_exec_wait_streak_snapshot() {");
  ("src/chatwidget/tests/exec_flow.rs", 1698, "tokio::test", "#[tokio::test]", "async fn turn_complete_keeps_unified_exec_processes() {");
  ("src/chatwidget/tests/exec_flow.rs", 1729, "tokio::test", "#[tokio::test]", "async fn apply_patch_events_emit_history_cells() {");
  ("src/chatwidget/tests/exec_flow.rs", 1810, "tokio::test", "#[tokio::test]", "async fn apply_patch_manual_approval_adjusts_header() {");
  ("src/chatwidget/tests/exec_flow.rs", 1855, "tokio::test", "#[tokio::test]", "async fn apply_patch_manual_flow_snapshot() {");
  ("src/chatwidget/tests/exec_flow.rs", 1904, "tokio::test", "#[tokio::test]", "async fn apply_patch_approval_sends_op_with_call_id() {");
  ("src/chatwidget/tests/exec_flow.rs", 1949, "tokio::test", "#[tokio::test]", "async fn apply_patch_full_flow_integration_like() {");
  ("src/chatwidget/tests/exec_flow.rs", 2021, "tokio::test", "#[tokio::test]", "async fn apply_patch_untrusted_shows_approval_modal() -> anyhow::Result<()> {");
  ("src/chatwidget/tests/exec_flow.rs", 2074, "tokio::test", "#[tokio::test]", "async fn apply_patch_request_omits_diff_summary_from_modal() -> anyhow::Result<()> {");
  ("src/chatwidget/tests/gateway_organization_notice_tests.rs", 1, "cfg", "#![cfg(test)]", "use super::*;");
  ("src/chatwidget/tests/gateway_organization_notice_tests.rs", 7, "tokio::test", "#[tokio::test]", "async fn informational_notice() {");
  ("src/chatwidget/tests/goal_menu.rs", 3, "tokio::test", "#[tokio::test]", "async fn goal_menu_active_snapshot() {");
  ("src/chatwidget/tests/goal_menu.rs", 17, "tokio::test", "#[tokio::test]", "async fn goal_menu_paused_snapshot() {");
  ("src/chatwidget/tests/goal_menu.rs", 31, "tokio::test", "#[tokio::test]", "async fn goal_menu_budget_limited_snapshot() {");
  ("src/chatwidget/tests/goal_menu.rs", 45, "tokio::test", "#[tokio::test]", "async fn resume_paused_goal_prompt_snapshot() {");
  ("src/chatwidget/tests/goal_menu.rs", 61, "tokio::test", "#[tokio::test]", "async fn goal_edit_prompt_snapshot() {");
  ("src/chatwidget/tests/goal_menu.rs", 81, "tokio::test", "#[tokio::test]", "async fn goal_edit_prompt_submits_preserved_status_and_budget() {");
  ("src/chatwidget/tests/goal_menu.rs", 120, "tokio::test", "#[tokio::test]", "async fn goal_edit_prompt_preserves_resumable_stopped_statuses() {");
  ("src/chatwidget/tests/goal_menu.rs", 156, "tokio::test", "#[tokio::test]", "async fn goal_edit_prompt_resets_terminal_status_to_active() {");
  ("src/chatwidget/tests/goal_menu.rs", 194, "tokio::test", "#[tokio::test]", "async fn resume_paused_goal_prompt_default_resumes_goal() {");
  ("src/chatwidget/tests/goal_menu.rs", 215, "tokio::test", "#[tokio::test]", "async fn resume_paused_goal_prompt_can_leave_goal_paused() {");
  ("src/chatwidget/tests/goal_validation.rs", 51, "tokio::test", "#[tokio::test]", "async fn goal_slash_command_accepts_objective_at_limit() {");
  ("src/chatwidget/tests/goal_validation.rs", 77, "tokio::test", "#[tokio::test]", "async fn goal_slash_command_accepts_multiline_objective_after_blank_first_line() {");
  ("src/chatwidget/tests/goal_validation.rs", 102, "tokio::test", "#[tokio::test]", "async fn goal_slash_command_emits_oversized_objective() {");
  ("src/chatwidget/tests/goal_validation.rs", 116, "tokio::test", "#[tokio::test]", "async fn goal_slash_command_preserves_large_pasted_objective() {");
  ("src/chatwidget/tests/goal_validation.rs", 138, "tokio::test", "#[tokio::test]", "async fn queued_goal_slash_command_emits_oversized_objective_and_stops_queue() {");
  ("src/chatwidget/tests/goal_validation.rs", 158, "tokio::test", "#[tokio::test]", "async fn goal_slash_command_emits_only_inserted_paste_text_element() {");
  ("src/chatwidget/tests/guardian.rs", 102, "tokio::test", "#[tokio::test]", "async fn app_server_guardian_write_stdin_denial_preserves_child_action() {");
  ("src/chatwidget/tests/guardian.rs", 161, "tokio::test", "#[tokio::test]", "async fn app_server_guardian_write_stdin_approval_and_timeout_clear_review_status() {");
  ("src/chatwidget/tests/guardian.rs", 201, "tokio::test", "#[tokio::test]", "async fn auto_review_denials_popup_lists_stored_auto_review_denials() {");
  ("src/chatwidget/tests/guardian.rs", 214, "tokio::test", "#[tokio::test]", "async fn approving_recent_denial_emits_structured_core_op_once() {");
  ("src/chatwidget/tests/guardian.rs", 240, "tokio::test", "#[tokio::test]", "async fn prompt_revert_discards_recent_denial_actions() {");
  ("src/chatwidget/tests/guardian.rs", 255, "tokio::test", "#[tokio::test]", "async fn guardian_denied_exec_renders_warning_and_denied_request() {");
  ("src/chatwidget/tests/guardian.rs", 327, "tokio::test", "#[tokio::test]", "async fn guardian_approved_exec_is_hidden_from_history() {");
  ("src/chatwidget/tests/guardian.rs", 383, "tokio::test", "#[tokio::test]", "async fn guardian_approved_request_permissions_clears_status_without_history() {");
  ("src/chatwidget/tests/guardian.rs", 469, "tokio::test", "#[tokio::test]", "async fn guardian_timed_out_exec_renders_warning_and_timed_out_request() {");
  ("src/chatwidget/tests/guardian.rs", 543, "tokio::test", "#[tokio::test]", "async fn app_server_guardian_review_started_sets_review_status() {");
  ("src/chatwidget/tests/guardian.rs", 584, "tokio::test", "#[tokio::test]", "async fn app_server_guardian_review_denied_renders_denied_request_snapshot() {");
  ("src/chatwidget/tests/guardian.rs", 662, "tokio::test", "#[tokio::test]", "async fn app_server_guardian_review_timed_out_renders_timed_out_request_snapshot() {");
  ("src/chatwidget/tests/guardian.rs", 743, "tokio::test", "#[tokio::test]", "async fn guardian_parallel_reviews_render_aggregate_status_snapshot() {");
  ("src/chatwidget/tests/guardian.rs", 767, "tokio::test", "#[tokio::test]", "async fn guardian_parallel_reviews_keep_remaining_review_visible_after_denial() {");
  ("src/chatwidget/tests/guardian.rs", 801, "tokio::test", "#[tokio::test]", "async fn guardian_cleanup_drops_stale_reviews_and_restores_mcp_status() {");
  ("src/chatwidget/tests/helpers.rs", 9, "track_caller", "#[track_caller]", "pub(crate) fn assert_pending_steers_unadmitted(input: &ThreadInputState) {");
  ("src/chatwidget/tests/history_projection.rs", 11, "tokio::test", "#[tokio::test]", "async fn replay_resolves_visualizations_only_for_messages_that_can_use_them() -> anyhow::Result<()>");
  ("src/chatwidget/tests/history_projection.rs", 120, "tokio::test", "#[tokio::test]", "async fn older_tool_projection_matches_initial_replay() {");
  ("src/chatwidget/tests/history_projection.rs", 291, "tokio::test", "#[tokio::test]", "async fn snapshot_formatter_reasoning_matches_compact_and_detailed_replay() {");
  ("src/chatwidget/tests/history_projection.rs", 361, "test", "#[test]", "fn raw_reasoning_keeps_its_own_heading() {");
  ("src/chatwidget/tests/history_projection.rs", 380, "tokio::test", "#[tokio::test]", "async fn snapshot_formatter_completed_patch_needs_no_started_notification() {");
  ("src/chatwidget/tests/history_projection.rs", 418, "tokio::test", "#[tokio::test]", "async fn snapshot_formatter_live_and_buffered_patch_notifications_render_once() {");
  ("src/chatwidget/tests/history_projection.rs", 455, "tokio::test", "#[tokio::test]", "async fn snapshot_formatter_empty_success_and_failed_patch_keep_their_outcomes() {");
  ("src/chatwidget/tests/history_replay.rs", 15, "tokio::test", "#[tokio::test]", "async fn resumed_initial_messages_render_history() {");
  ("src/chatwidget/tests/history_replay.rs", 133, "tokio::test", "#[tokio::test]", "async fn replayed_failed_turns_preserve_overload_warnings_between_retries() {");
  ("src/chatwidget/tests/history_replay.rs", 184, "tokio::test", "#[tokio::test]", "async fn restored_conversation_ultra_remains_selected_after_switching_to_plan() {");
  ("src/chatwidget/tests/history_replay.rs", 226, "tokio::test", "#[tokio::test]", "async fn replayed_user_messages_seed_composer_history() {");
  ("src/chatwidget/tests/history_replay.rs", 316, "tokio::test", "#[tokio::test]", "async fn replayed_review_prompt_does_not_seed_composer_history() {");
  ("src/chatwidget/tests/history_replay.rs", 340, "tokio::test", "#[tokio::test]", "async fn replayed_delegated_tool_output_is_attributed_without_seeding_composer_history() {");
  ("src/chatwidget/tests/history_replay.rs", 419, "tokio::test", "#[tokio::test]", "async fn replayed_explicit_prompts_render_without_thread_attribution_or_composer_history() {");
  ("src/chatwidget/tests/history_replay.rs", 525, "tokio::test", "#[tokio::test]", "async fn replayed_nested_review_prompts_do_not_render_or_seed_composer_history() {");
  ("src/chatwidget/tests/history_replay.rs", 613, "tokio::test", "#[tokio::test]", "async fn replayed_user_message_preserves_text_elements_and_local_images() {");
  ("src/chatwidget/tests/history_replay.rs", 695, "tokio::test", "#[tokio::test]", "async fn replayed_user_message_preserves_remote_image_urls() {");
  ("src/chatwidget/tests/history_replay.rs", 772, "tokio::test", "#[tokio::test]", "async fn session_configured_syncs_widget_config_permissions_and_cwd() {");
  ("src/chatwidget/tests/history_replay.rs", 876, "tokio::test", "#[tokio::test]", "async fn session_configured_preserves_profile_workspace_roots() {");
  ("src/chatwidget/tests/history_replay.rs", 938, "tokio::test", "#[tokio::test]", "async fn session_configured_external_sandbox_keeps_external_runtime_policy() {");
  ("src/chatwidget/tests/history_replay.rs", 982, "tokio::test", "#[tokio::test]", "async fn replayed_user_message_with_only_remote_images_renders_history_cell() {");
  ("src/chatwidget/tests/history_replay.rs", 1047, "tokio::test", "#[tokio::test]", "async fn replayed_user_message_with_only_local_images_renders_history_cell() {");
  ("src/chatwidget/tests/history_replay.rs", 1110, "tokio::test", "#[tokio::test]", "async fn forked_thread_history_line_includes_name_and_id_snapshot() {");
  ("src/chatwidget/tests/history_replay.rs", 1140, "tokio::test", "#[tokio::test]", "async fn forked_thread_history_line_without_name_shows_id_once_snapshot() {");
  ("src/chatwidget/tests/history_replay.rs", 1169, "tokio::test", "#[tokio::test]", "async fn prompt_edit_stops_streaming_without_submitting_queued_input() {");
  ("src/chatwidget/tests/history_replay.rs", 1233, "tokio::test", "#[tokio::test]", "async fn prompt_edit_thread_history_line_snapshot() {");
  ("src/chatwidget/tests/history_replay.rs", 1255, "tokio::test", "#[tokio::test]", "async fn app_server_forked_thread_history_line_uses_app_server_title_snapshot() {");
  ("src/chatwidget/tests/history_replay.rs", 1295, "tokio::test", "#[tokio::test]", "async fn app_server_forked_thread_history_line_without_app_server_name_ignores_local_snapshot() {");
  ("src/chatwidget/tests/history_replay.rs", 1337, "tokio::test", "#[tokio::test]", "async fn thread_snapshot_replay_preserves_agent_message_during_review_mode() {");
  ("src/chatwidget/tests/history_replay.rs", 1356, "tokio::test", "#[tokio::test]", "async fn replayed_retryable_app_server_error_keeps_turn_running() {");
  ("src/chatwidget/tests/history_replay.rs", 1405, "tokio::test", "#[tokio::test]", "async fn replayed_thread_closed_notification_does_not_exit_tui() {");
  ("src/chatwidget/tests/history_replay.rs", 1419, "tokio::test", "#[tokio::test]", "async fn replayed_reasoning_item_preserves_summary_parts_and_hides_raw_reasoning_when_disabled() {");
  ("src/chatwidget/tests/history_replay.rs", 1475, "tokio::test", "#[tokio::test]", "async fn replayed_reasoning_item_shows_raw_reasoning_when_enabled() {");
  ("src/chatwidget/tests/history_replay.rs", 1527, "tokio::test", "#[tokio::test]", "async fn replayed_mcp_tool_call_stays_active_until_completion() {");
  ("src/chatwidget/tests/history_replay.rs", 1571, "tokio::test", "#[tokio::test]", "async fn failed_repl_mcp_tool_call_preserves_status_and_result() {");
  ("src/chatwidget/tests/history_replay.rs", 1635, "tokio::test", "#[tokio::test]", "async fn deferred_mcp_lifecycle_events_keep_fifo_after_stream_finishes() {");
  ("src/chatwidget/tests/history_replay.rs", 1702, "tokio::test", "#[tokio::test]", "async fn live_reasoning_summary_is_not_rendered_twice_when_item_completes() {");
  ("src/chatwidget/tests/history_replay.rs", 1764, "tokio::test", "#[tokio::test]", "async fn live_reasoning_summary_drops_empty_parts_without_losing_content() {");
  ("src/chatwidget/tests/history_replay.rs", 1845, "tokio::test", "#[tokio::test]", "async fn thread_snapshot_replayed_turn_started_marks_task_running() {");
  ("src/chatwidget/tests/history_replay.rs", 1883, "tokio::test", "#[tokio::test]", "async fn cloud_final_answer_replay_keeps_working_until_turn_completion() {");
  ("src/chatwidget/tests/history_replay.rs", 1935, "tokio::test", "#[tokio::test]", "async fn replayed_in_progress_turn_marks_task_running() {");
  ("src/chatwidget/tests/history_replay.rs", 2022, "tokio::test", "#[tokio::test]", "async fn replayed_stream_error_does_not_set_retry_status_or_status_indicator() {");
  ("src/chatwidget/tests/history_replay.rs", 2044, "tokio::test", "#[tokio::test]", "async fn thread_snapshot_replayed_stream_recovery_restores_previous_status_header() {");
  ("src/chatwidget/tests/history_replay.rs", 2069, "tokio::test", "#[tokio::test]", "async fn stream_recovery_restores_previous_status_header() {");
  ("src/chatwidget/tests/home_cleanup_tests.rs", 6, "tokio::test", "#[tokio::test]", "async fn widget_homes_remain_isolated_until_their_owners_drop() {");
  ("src/chatwidget/tests/list_spacing_tests.rs", 7, "tokio::test", "#[tokio::test]", "async fn list_spacing_streams_compact_then_reflows_on_completion_or_interruption() {");
  ("src/chatwidget/tests/luna_reserve_usage_tests.rs", 29, "tokio::test", "#[tokio::test]", "async fn luna_reserve_selector_supports_arrows_enter_shortcuts_and_escape_without_losing_draft() {");
  ("src/chatwidget/tests/luna_reserve_usage_tests.rs", 108, "tokio::test", "#[tokio::test]", "async fn luna_reserve_status_tracks_the_active_model() {");
  ("src/chatwidget/tests/luna_reserve_usage_tests.rs", 140, "tokio::test", "#[tokio::test]", "async fn luna_reserve_usage_survives_banner_dismissal_and_typing_during_a_turn() {");
  ("src/chatwidget/tests/luna_reserve_usage_tests.rs", 216, "tokio::test", "#[tokio::test]", "async fn luna_reserve_prompt_preserves_the_composer_palette_on_exit() {");
  ("src/chatwidget/tests/mcp_startup.rs", 35, "tokio::test", "#[tokio::test]", "async fn mcp_startup_ignores_status_for_other_thread() {");
  ("src/chatwidget/tests/mcp_startup.rs", 78, "tokio::test", "#[tokio::test]", "async fn mcp_apps_readiness_retries_an_in_flight_installed_mention_lookup() {");
  ("src/chatwidget/tests/mcp_startup.rs", 102, "tokio::test", "#[tokio::test]", "async fn mcp_startup_dedupes_same_round_duplicate_failure_warning() {");
  ("src/chatwidget/tests/mcp_startup.rs", 138, "tokio::test", "#[tokio::test]", "async fn mcp_startup_header_booting_snapshot() {");
  ("src/chatwidget/tests/mcp_startup.rs", 159, "tokio::test", "#[tokio::test]", "async fn mcp_startup_updates_preserve_plan_stream_status_suppression() {");
  ("src/chatwidget/tests/mcp_startup.rs", 176, "tokio::test", "#[tokio::test]", "async fn mcp_startup_warning_identity_survives_resume_and_task_switch() {");
  ("src/chatwidget/tests/mcp_startup.rs", 210, "tokio::test", "#[tokio::test]", "async fn mcp_startup_complete_does_not_clear_running_task() {");
  ("src/chatwidget/tests/mcp_startup.rs", 227, "tokio::test", "#[tokio::test]", "async fn review_opens_during_mcp_startup() {");
  ("src/chatwidget/tests/mcp_startup.rs", 253, "tokio::test", "#[tokio::test]", "async fn inline_review_submits_during_mcp_startup() {");
  ("src/chatwidget/tests/mcp_startup.rs", 277, "tokio::test", "#[tokio::test]", "async fn review_and_fork_during_mcp_startup_preserve_drafts_when_foreground_work_is_pending() {");
  ("src/chatwidget/tests/mcp_startup.rs", 333, "tokio::test", "#[tokio::test]", "async fn pending_mcp_startup_does_not_block_queued_follow_up() {");
  ("src/chatwidget/tests/mcp_startup.rs", 358, "tokio::test", "#[tokio::test]", "async fn pending_mcp_startup_dispatches_queued_slash_commands() {");
  ("src/chatwidget/tests/mcp_startup.rs", 387, "tokio::test", "#[tokio::test]", "async fn pending_mcp_startup_does_not_reject_queued_compaction() {");
  ("src/chatwidget/tests/mcp_startup.rs", 405, "tokio::test", "#[tokio::test]", "async fn pending_mcp_startup_does_not_drain_follow_up_before_review_starts() {");
  ("src/chatwidget/tests/mcp_startup.rs", 435, "tokio::test", "#[tokio::test]", "async fn pending_mcp_startup_does_not_unblock_external_review() {");
  ("src/chatwidget/tests/mcp_startup.rs", 475, "tokio::test", "#[tokio::test]", "async fn pending_mcp_startup_does_not_unblock_foreground_shell() {");
  ("src/chatwidget/tests/mcp_startup.rs", 504, "tokio::test", "#[tokio::test]", "async fn pending_mcp_startup_does_not_unblock_foreground_compaction() {");
  ("src/chatwidget/tests/mcp_startup.rs", 517, "tokio::test", "#[tokio::test]", "async fn turn_start_preserves_active_mcp_startup_header() {");
  ("src/chatwidget/tests/mcp_startup.rs", 535, "tokio::test", "#[tokio::test]", "async fn turn_start_replaces_idle_completed_mcp_startup_header() {");
  ("src/chatwidget/tests/mcp_startup.rs", 554, "tokio::test", "#[tokio::test]", "async fn app_server_mcp_startup_failure_renders_warning_history() {");
  ("src/chatwidget/tests/mcp_startup.rs", 651, "tokio::test", "#[tokio::test]", "async fn mcp_startup_failure_restores_running_status_header() {");
  ("src/chatwidget/tests/mcp_startup.rs", 686, "tokio::test", "#[tokio::test]", "async fn mcp_startup_complete_preserves_review_status() {");
  ("src/chatwidget/tests/mcp_startup.rs", 736, "tokio::test", "#[tokio::test]", "async fn app_server_mcp_startup_lag_settles_startup_and_tracks_new_starts() {");
  ("src/chatwidget/tests/mcp_startup.rs", 774, "tokio::test", "#[tokio::test]", "async fn app_server_mcp_startup_lag_reports_only_explicit_cancellations() {");
  ("src/chatwidget/tests/mcp_startup.rs", 799, "tokio::test", "#[tokio::test]", "async fn app_server_mcp_startup_reports_failure_after_lag() {");
  ("src/chatwidget/tests/mcp_startup.rs", 823, "tokio::test", "#[tokio::test]", "async fn reported_mcp_startup_rechecks_an_identical_failure_after_lag() {");
  ("src/chatwidget/tests/mcp_startup.rs", 836, "tokio::test", "#[tokio::test]", "async fn app_server_mcp_startup_reports_cancellation_after_lag() {");
  ("src/chatwidget/tests/mcp_startup.rs", 857, "tokio::test", "#[tokio::test]", "async fn app_server_mcp_startup_after_lag_can_settle_without_starting_updates() {");
  ("src/chatwidget/tests/mcp_startup.rs", 888, "tokio::test", "#[tokio::test]", "async fn app_server_mcp_startup_late_failure_does_not_reopen_the_next_round() {");
  ("src/chatwidget/tests/mcp_startup.rs", 932, "tokio::test", "#[tokio::test]", "async fn app_server_mcp_startup_completed_failure_does_not_carry_into_the_next_round() {");
  ("src/chatwidget/tests/mcp_startup.rs", 969, "tokio::test", "#[tokio::test]", "async fn app_server_mcp_startup_next_reported_start_reactivates_progress() {");
  ("src/chatwidget/tests/mcp_startup.rs", 995, "tokio::test", "#[tokio::test]", "async fn disconnect_drops_stale_mcp_activity_but_keeps_an_active_turn_busy() {");
  ("src/chatwidget/tests/misalignment_policy_tests.rs", 7, "tokio::test", "#[tokio::test]", "async fn misalignment_precaution_retires_voice_and_keeps_late_turn_blocked() {");
  ("src/chatwidget/tests/misalignment_policy_tests.rs", 49, "tokio::test", "#[tokio::test]", "async fn misalignment_policy_failure_stops_the_thread_and_renders_once() {");
  ("src/chatwidget/tests/misalignment_policy_tests.rs", 173, "tokio::test", "#[tokio::test]", "async fn misalignment_turn_end_discards_history_search_and_question_drafts() {");
  ("src/chatwidget/tests/misalignment_policy_tests.rs", 255, "tokio::test", "#[tokio::test]", "async fn misalignment_review_requires_current_findings() {");
  ("src/chatwidget/tests/model_display_name_tests.rs", 6, "tokio::test", "#[tokio::test]", "async fn model_command_popup_tracks_current_display_name() {");
  ("src/chatwidget/tests/model_display_name_tests.rs", 25, "tokio::test", "#[tokio::test]", "async fn custom_model_display_name_in_pickers_preserves_selection_slug() {");
  ("src/chatwidget/tests/model_display_name_tests.rs", 76, "tokio::test", "#[tokio::test]", "async fn custom_model_display_name_in_status_line_and_fallback() {");
  ("src/chatwidget/tests/model_picker_tests.rs", 10, "tokio::test", "#[tokio::test]", "async fn model_picker_explains_an_older_local_server_catalog() {");
  ("src/chatwidget/tests/model_picker_tests.rs", 63, "tokio::test", "#[tokio::test]", "async fn model_picker_compact_hint_and_actions_follow_configured_bindings() {");
  ("src/chatwidget/tests/model_picker_tests.rs", 79, "tokio::test", "#[tokio::test]", "async fn model_picker_opens_after_discovery_populates_an_empty_catalog() {");
  ("src/chatwidget/tests/model_picker_tests.rs", 102, "tokio::test", "#[tokio::test]", "async fn model_picker_keeps_choices_session_only_until_the_new_source_is_verified() {");
  ("src/chatwidget/tests/model_picker_tests.rs", 141, "tokio::test", "#[tokio::test]", "async fn daybreak_refresh_releases_queued_input_only_after_the_current_lookup_finishes() {");
  ("src/chatwidget/tests/model_picker_tests.rs", 162, "tokio::test", "#[tokio::test]", "async fn model_picker_restores_provider_models_and_ignores_late_replies() {");
  ("src/chatwidget/tests/model_picker_tests.rs", 209, "tokio::test", "#[tokio::test]", "async fn first_remote_thread_checks_the_catalog_provider_not_the_local_default() {");
  ("src/chatwidget/tests/model_picker_tests.rs", 236, "tokio::test", "#[tokio::test]", "async fn switching_threads_restarts_a_pending_refresh_for_the_same_provider() {");
  ("src/chatwidget/tests/model_picker_tests.rs", 256, "tokio::test", "#[tokio::test]", "async fn legacy_remote_picker_keeps_the_server_catalog_unscoped() {");
  ("src/chatwidget/tests/model_picker_tests.rs", 276, "tokio::test", "#[tokio::test]", "async fn initial_session_catalog_refresh_restores_reasoning_shortcuts() {");
  ("src/chatwidget/tests/permission_picker_tests.rs", 6, "tokio::test", "#[tokio::test]", "async fn clipped_full_access_confirmation_discloses_hidden_warning_text() {");
  ("src/chatwidget/tests/permission_picker_tests.rs", 63, "tokio::test", "#[tokio::test]", "async fn permission_picker_retry_and_confirmation_follow_configured_bindings() {");
  ("src/chatwidget/tests/permission_shortcuts_tests.rs", 7, "tokio::test", "#[tokio::test]", "async fn permission_shortcuts_reject_ambiguous_control_bindings() {");
  ("src/chatwidget/tests/permission_shortcuts_tests.rs", 13, "cfg", "#[cfg(target_os = \"windows\")]", "chat.set_windows_sandbox_mode(Some(WindowsSandboxSetupMode::Unelevated));");
  ("src/chatwidget/tests/permission_shortcuts_tests.rs", 56, "tokio::test", "#[tokio::test]", "async fn permission_shortcuts_cycle_builtin_modes() {");
  ("src/chatwidget/tests/permission_shortcuts_tests.rs", 64, "cfg", "#[cfg(target_os = \"windows\")]", "{");
  ("src/chatwidget/tests/permission_shortcuts_tests.rs", 127, "cfg", "#[cfg(target_os = \"windows\")]", "{");
  ("src/chatwidget/tests/permission_shortcuts_tests.rs", 164, "tokio::test", "#[tokio::test]", "async fn permission_shortcuts_respect_managed_mode_requirements() {");
  ("src/chatwidget/tests/permission_shortcuts_tests.rs", 200, "tokio::test", "#[tokio::test]", "async fn permission_shortcuts_load_once_and_reuse_the_picker_catalog() {");
  ("src/chatwidget/tests/permissions.rs", 15, "cfg", "#[cfg(target_os = \"windows\")]", "async fn remote_windows_agent_permission_uses_server_selection() {");
  ("src/chatwidget/tests/permissions.rs", 16, "tokio::test", "#[tokio::test]", "async fn remote_windows_agent_permission_uses_server_selection() {");
  ("src/chatwidget/tests/permissions.rs", 40, "tokio::test", "#[tokio::test]", "async fn diff_profile_requires_a_matching_local_daemon_workspace() {");
  ("src/chatwidget/tests/permissions.rs", 117, "tokio::test", "#[tokio::test]", "async fn permission_discovery_uses_server_catalog_for_remote_custom_selection() {");
  ("src/chatwidget/tests/permissions.rs", 168, "tokio::test", "#[tokio::test]", "async fn permissions_command_waits_for_covering_modal_before_selecting_profile() {");
  ("src/chatwidget/tests/permissions.rs", 198, "tokio::test", "#[tokio::test]", "async fn cancelled_permissions_command_does_not_apply_after_later_modal() {");
  ("src/chatwidget/tests/permissions.rs", 229, "tokio::test", "#[tokio::test]", "async fn permissions_command_preserves_full_access_confirmation() {");
  ("src/chatwidget/tests/permissions.rs", 275, "tokio::test", "#[tokio::test]", "async fn permissions_command_rejects_disabled_profile() {");
  ("src/chatwidget/tests/permissions.rs", 305, "tokio::test", "#[tokio::test]", "async fn permissions_command_rejects_unknown_profile() {");
  ("src/chatwidget/tests/permissions.rs", 324, "tokio::test", "#[tokio::test]", "async fn invalidating_inline_permission_discovery_recovers_queued_input() {");
  ("src/chatwidget/tests/permissions.rs", 345, "tokio::test", "#[tokio::test]", "async fn inline_permission_discovery_retry_preserves_profile_id() {");
  ("src/chatwidget/tests/permissions.rs", 372, "tokio::test", "#[tokio::test]", "async fn permission_discovery_discards_stale_results_and_preserves_covering_modal() {");
  ("src/chatwidget/tests/permissions.rs", 423, "tokio::test", "#[tokio::test]", "async fn permission_discovery_failure_can_retry_and_empty_catalog_keeps_current_profile() {");
  ("src/chatwidget/tests/permissions.rs", 516, "tokio::test", "#[tokio::test]", "async fn approvals_selection_popup_snapshot() {");
  ("src/chatwidget/tests/permissions.rs", 524, "cfg", "#[cfg(target_os = \"windows\")]", "insta::with_settings!({ snapshot_suffix => \"windows\" }, {");
  ("src/chatwidget/tests/permissions.rs", 528, "cfg", "#[cfg(not(target_os = \"windows\"))]", "assert_chatwidget_snapshot!(\"approvals_selection_popup\", popup);");
  ("src/chatwidget/tests/permissions.rs", 532, "tokio::test", "#[tokio::test]", "async fn profile_permissions_selection_popup_snapshot() {");
  ("src/chatwidget/tests/permissions.rs", 552, "tokio::test", "#[tokio::test]", "async fn profile_permissions_selection_popup_with_disallowed_full_access_snapshot() {");
  ("src/chatwidget/tests/permissions.rs", 579, "tokio::test", "#[tokio::test]", "async fn profile_permissions_selection_popup_with_custom_profiles_snapshot() {");
  ("src/chatwidget/tests/permissions.rs", 611, "tokio::test", "#[tokio::test]", "async fn profile_permissions_selection_emits_named_profile_event_only() {");
  ("src/chatwidget/tests/permissions.rs", 614, "cfg", "#[cfg(target_os = \"windows\")]", "{");
  ("src/chatwidget/tests/permissions.rs", 654, "tokio::test", "#[tokio::test]", "async fn profile_permissions_selection_emits_active_custom_profile() {");
  ("src/chatwidget/tests/permissions.rs", 687, "tokio::test", "#[tokio::test]", "async fn profile_permissions_selection_emits_auto_review_mode_event() {");
  ("src/chatwidget/tests/permissions.rs", 690, "cfg", "#[cfg(target_os = \"windows\")]", "{");
  ("src/chatwidget/tests/permissions.rs", 731, "tokio::test", "#[tokio::test]", "async fn permissions_command_selects_auto_review_mode() {");
  ("src/chatwidget/tests/permissions.rs", 734, "cfg", "#[cfg(target_os = \"windows\")]", "{");
  ("src/chatwidget/tests/permissions.rs", 757, "tokio::test", "#[tokio::test]", "async fn permissions_command_restores_quoted_profile_and_complete_settings() {");
  ("src/chatwidget/tests/permissions.rs", 792, "tokio::test", "#[tokio::test]", "async fn permissions_command_rejects_unavailable_auto_review_and_settles_input() {");
  ("src/chatwidget/tests/permissions.rs", 817, "tokio::test", "#[tokio::test]", "async fn invalid_permissions_arguments_settle_suppressed_input() {");
  ("src/chatwidget/tests/permissions.rs", 834, "tokio::test", "#[tokio::test]", "async fn profile_permissions_full_access_always_opens_confirmation() {");
  ("src/chatwidget/tests/permissions.rs", 864, "cfg", "#[cfg(target_os = \"windows\")]", "async fn approvals_selection_popup_snapshot_windows_degraded_sandbox() {");
  ("src/chatwidget/tests/permissions.rs", 865, "tokio::test", "#[tokio::test]", "async fn approvals_selection_popup_snapshot_windows_degraded_sandbox() {");
  ("src/chatwidget/tests/permissions.rs", 866, "serial", "#[serial]", "async fn approvals_selection_popup_snapshot_windows_degraded_sandbox() {");
  ("src/chatwidget/tests/permissions.rs", 894, "tokio::test", "#[tokio::test]", "async fn preset_matching_accepts_workspace_write_with_extra_roots() {");
  ("src/chatwidget/tests/permissions.rs", 923, "tokio::test", "#[tokio::test]", "async fn preset_matching_does_not_treat_non_cwd_writable_profile_as_read_only() {");
  ("src/chatwidget/tests/permissions.rs", 964, "tokio::test", "#[tokio::test]", "async fn full_access_confirmation_popup_snapshot() {");
  ("src/chatwidget/tests/permissions.rs", 980, "cfg", "#[cfg(target_os = \"windows\")]", "async fn windows_auto_mode_prompt_requests_enabling_sandbox_feature() {");
  ("src/chatwidget/tests/permissions.rs", 981, "tokio::test", "#[tokio::test]", "async fn windows_auto_mode_prompt_requests_enabling_sandbox_feature() {");
  ("src/chatwidget/tests/permissions.rs", 1002, "tokio::test", "#[tokio::test]", "async fn startup_prompts_for_windows_sandbox_when_agent_requested() {");
  ("src/chatwidget/tests/permissions.rs", 1064, "cfg", "#[cfg(target_os = \"windows\")]", "async fn startup_windows_sandbox_prompt_blocks_disallowed_unelevated_fallback() {");
  ("src/chatwidget/tests/permissions.rs", 1065, "tokio::test", "#[tokio::test]", "async fn startup_windows_sandbox_prompt_blocks_disallowed_unelevated_fallback() {");
  ("src/chatwidget/tests/permissions.rs", 1085, "tokio::test", "#[tokio::test]", "async fn windows_sandbox_help_links_keep_complete_wrapped_destinations() {");
  ("src/chatwidget/tests/permissions.rs", 1128, "tokio::test", "#[tokio::test]", "async fn windows_sandbox_required_enable_prompt_snapshot() {");
  ("src/chatwidget/tests/permissions.rs", 1146, "tokio::test", "#[tokio::test]", "async fn windows_sandbox_required_enable_prompt_reopens_on_cancel_when_unelevated_allowed() {");
  ("src/chatwidget/tests/permissions.rs", 1169, "tokio::test", "#[tokio::test]", "async fn fragmented_terminal_response_cannot_select_non_admin_windows_sandbox() {");
  ("src/chatwidget/tests/permissions.rs", 1204, "tokio::test", "#[tokio::test]", "async fn windows_sandbox_setup_starts_a_fresh_status_clock() {");
  ("src/chatwidget/tests/permissions.rs", 1226, "tokio::test", "#[tokio::test]", "async fn required_windows_sandbox_setup_defers_configured_initial_prompt() {");
  ("src/chatwidget/tests/permissions.rs", 1291, "tokio::test", "#[tokio::test]", "async fn mixed_executors_restore_required_sandbox_prompt_without_submitting() {");
  ("src/chatwidget/tests/permissions.rs", 1328, "tokio::test", "#[tokio::test]", "async fn windows_sandbox_required_fallback_prompt_snapshot() {");
  ("src/chatwidget/tests/permissions.rs", 1344, "cfg", "#[cfg(target_os = \"windows\")]", "async fn startup_does_not_prompt_for_windows_sandbox_when_not_requested() {");
  ("src/chatwidget/tests/permissions.rs", 1345, "tokio::test", "#[tokio::test]", "async fn startup_does_not_prompt_for_windows_sandbox_when_not_requested() {");
  ("src/chatwidget/tests/permissions.rs", 1358, "tokio::test", "#[tokio::test]", "async fn approvals_popup_shows_disabled_presets() {");
  ("src/chatwidget/tests/permissions.rs", 1395, "tokio::test", "#[tokio::test]", "async fn approvals_popup_navigation_skips_disabled() {");
  ("src/chatwidget/tests/permissions.rs", 1491, "tokio::test", "#[tokio::test]", "async fn permissions_selection_emits_history_cell_when_selection_changes() {");
  ("src/chatwidget/tests/permissions.rs", 1494, "cfg", "#[cfg(target_os = \"windows\")]", "{");
  ("src/chatwidget/tests/permissions.rs", 1516, "tokio::test", "#[tokio::test]", "async fn permissions_selection_history_snapshot_after_mode_switch() {");
  ("src/chatwidget/tests/permissions.rs", 1519, "cfg", "#[cfg(target_os = \"windows\")]", "{");
  ("src/chatwidget/tests/permissions.rs", 1526, "cfg", "#[cfg(target_os = \"windows\")]", "chat.handle_key_event(KeyEvent::from(KeyCode::Down));");
  ("src/chatwidget/tests/permissions.rs", 1552, "tokio::test", "#[tokio::test]", "async fn permissions_selection_history_snapshot_full_access_to_default() {");
  ("src/chatwidget/tests/permissions.rs", 1555, "cfg", "#[cfg(target_os = \"windows\")]", "{");
  ("src/chatwidget/tests/permissions.rs", 1580, "cfg", "#[cfg(target_os = \"windows\")]", "insta::with_settings!({ snapshot_suffix => \"windows\" }, {");
  ("src/chatwidget/tests/permissions.rs", 1587, "cfg", "#[cfg(not(target_os = \"windows\"))]", "assert_chatwidget_snapshot!(");
  ("src/chatwidget/tests/permissions.rs", 1594, "tokio::test", "#[tokio::test]", "async fn permissions_selection_emits_history_cell_when_current_is_selected() {");
  ("src/chatwidget/tests/permissions.rs", 1597, "cfg", "#[cfg(target_os = \"windows\")]", "{");
  ("src/chatwidget/tests/permissions.rs", 1627, "tokio::test", "#[tokio::test]", "async fn permissions_selection_hides_auto_review_when_feature_disabled() {");
  ("src/chatwidget/tests/permissions.rs", 1630, "cfg", "#[cfg(target_os = \"windows\")]", "{");
  ("src/chatwidget/tests/permissions.rs", 1652, "tokio::test", "#[tokio::test]", "async fn permissions_selection_hides_auto_review_when_feature_disabled_even_if_auto_review_is_active()");
  ("src/chatwidget/tests/permissions.rs", 1656, "cfg", "#[cfg(target_os = \"windows\")]", "{");
  ("src/chatwidget/tests/permissions.rs", 1681, "tokio::test", "#[tokio::test]", "async fn permissions_selection_marks_auto_review_current_after_session_configured() {");
  ("src/chatwidget/tests/permissions.rs", 1684, "cfg", "#[cfg(target_os = \"windows\")]", "{");
  ("src/chatwidget/tests/permissions.rs", 1735, "tokio::test", "#[tokio::test]", "async fn permissions_selection_marks_auto_review_current_with_custom_workspace_write_details() {");
  ("src/chatwidget/tests/permissions.rs", 1738, "cfg", "#[cfg(target_os = \"windows\")]", "{");
  ("src/chatwidget/tests/permissions.rs", 1792, "tokio::test", "#[tokio::test]", "async fn permissions_selection_can_disable_auto_review() {");
  ("src/chatwidget/tests/permissions.rs", 1795, "cfg", "#[cfg(target_os = \"windows\")]", "{");
  ("src/chatwidget/tests/permissions.rs", 1831, "tokio::test", "#[tokio::test]", "async fn permissions_selection_sends_approvals_reviewer_in_override_turn_context() {");
  ("src/chatwidget/tests/permissions.rs", 1834, "cfg", "#[cfg(target_os = \"windows\")]", "{");
  ("src/chatwidget/tests/permissions.rs", 1909, "tokio::test", "#[tokio::test]", "async fn permissions_full_access_history_cell_emitted_only_after_confirmation() {");
  ("src/chatwidget/tests/permissions.rs", 1912, "cfg", "#[cfg(target_os = \"windows\")]", "{");
  ("src/chatwidget/tests/permissions.rs", 1919, "cfg", "#[cfg(target_os = \"windows\")]", "chat.handle_key_event(KeyEvent::from(KeyCode::Down));");
  ("src/chatwidget/tests/permissions.rs", 1974, "tokio::test", "#[tokio::test]", "async fn windows_sandbox_unelevated_policy_hides_admin_setup() {");
  ("src/chatwidget/tests/plan_mode.rs", 71, "tokio::test", "#[tokio::test]", "async fn plan_draft_footer_snapshot() {");
  ("src/chatwidget/tests/plan_mode.rs", 87, "tokio::test", "#[tokio::test]", "async fn plan_implementation_popup_snapshot() {");
  ("src/chatwidget/tests/plan_mode.rs", 97, "tokio::test", "#[tokio::test]", "async fn plan_implementation_popup_context_usage_snapshot() {");
  ("src/chatwidget/tests/plan_mode.rs", 110, "tokio::test", "#[tokio::test]", "async fn plan_implementation_popup_yes_emits_submit_message_event() {");
  ("src/chatwidget/tests/plan_mode.rs", 133, "tokio::test", "#[tokio::test]", "async fn plan_implementation_popup_clear_context_emits_clear_submit_event() {");
  ("src/chatwidget/tests/plan_mode.rs", 151, "tokio::test", "#[tokio::test]", "async fn plan_implementation_clear_context_requires_default_mode_and_plan() {");
  ("src/chatwidget/tests/plan_mode.rs", 211, "tokio::test", "#[tokio::test]", "async fn submit_user_message_with_mode_sets_coding_collaboration_mode() {");
  ("src/chatwidget/tests/plan_mode.rs", 236, "tokio::test", "#[tokio::test]", "async fn reasoning_selection_in_plan_mode_opens_scope_prompt_event() {");
  ("src/chatwidget/tests/plan_mode.rs", 267, "tokio::test", "#[tokio::test]", "async fn reasoning_selection_in_plan_mode_without_effort_change_does_not_open_scope_prompt_event() {");
  ("src/chatwidget/tests/plan_mode.rs", 295, "tokio::test", "#[tokio::test]", "async fn reasoning_selection_in_plan_mode_matching_plan_effort_but_different_global_opens_scope_prompt()");
  ("src/chatwidget/tests/plan_mode.rs", 326, "tokio::test", "#[tokio::test]", "async fn reasoning_shortcut_in_plan_mode_updates_plan_override_without_prompt_or_persist() {");
  ("src/chatwidget/tests/plan_mode.rs", 373, "tokio::test", "#[tokio::test]", "async fn advanced_reasoning_selection_in_plan_mode_uses_expected_scope() {");
  ("src/chatwidget/tests/plan_mode.rs", 419, "tokio::test", "#[tokio::test]", "async fn plan_mode_reasoning_override_is_marked_current_in_reasoning_popup() {");
  ("src/chatwidget/tests/plan_mode.rs", 442, "tokio::test", "#[tokio::test]", "async fn reasoning_selection_in_plan_mode_model_switch_does_not_open_scope_prompt_event() {");
  ("src/chatwidget/tests/plan_mode.rs", 468, "tokio::test", "#[tokio::test]", "async fn plan_reasoning_scope_popup_all_modes_persists_global_and_plan_override() {");
  ("src/chatwidget/tests/plan_mode.rs", 501, "test", "#[test]", "fn plan_mode_prompt_notification_uses_dedicated_type_name() {");
  ("src/chatwidget/tests/plan_mode.rs", 519, "tokio::test", "#[tokio::test]", "async fn open_plan_implementation_prompt_sets_pending_notification() {");
  ("src/chatwidget/tests/plan_mode.rs", 533, "tokio::test", "#[tokio::test]", "async fn open_plan_reasoning_scope_prompt_sets_pending_notification() {");
  ("src/chatwidget/tests/plan_mode.rs", 547, "tokio::test", "#[tokio::test]", "async fn agent_turn_complete_does_not_override_pending_plan_mode_prompt_notification() {");
  ("src/chatwidget/tests/plan_mode.rs", 562, "tokio::test", "#[tokio::test]", "async fn request_user_input_notification_overrides_pending_agent_turn_complete_notification() {");
  ("src/chatwidget/tests/plan_mode.rs", 592, "tokio::test", "#[tokio::test]", "async fn delayed_user_input_notifies_and_is_discarded_on_disconnect() {");
  ("src/chatwidget/tests/plan_mode.rs", 628, "tokio::test", "#[tokio::test]", "async fn plan_reasoning_scope_popup_mentions_selected_reasoning() {");
  ("src/chatwidget/tests/plan_mode.rs", 650, "tokio::test", "#[tokio::test]", "async fn plan_reasoning_scope_popup_mentions_built_in_plan_default_when_no_override() {");
  ("src/chatwidget/tests/plan_mode.rs", 667, "tokio::test", "#[tokio::test]", "async fn plan_reasoning_scope_popup_plan_only_does_not_update_all_modes_reasoning() {");
  ("src/chatwidget/tests/plan_mode.rs", 694, "tokio::test", "#[tokio::test]", "async fn submit_user_message_with_mode_errors_when_mode_changes_during_running_turn() {");
  ("src/chatwidget/tests/plan_mode.rs", 722, "tokio::test", "#[tokio::test]", "async fn submit_user_message_blocks_when_thread_model_is_unavailable() {");
  ("src/chatwidget/tests/plan_mode.rs", 744, "tokio::test", "#[tokio::test]", "async fn submit_user_message_with_mode_allows_same_mode_during_running_turn() {");
  ("src/chatwidget/tests/plan_mode.rs", 773, "tokio::test", "#[tokio::test]", "async fn submit_user_message_with_mode_submits_when_plan_stream_is_not_active() {");
  ("src/chatwidget/tests/plan_mode.rs", 802, "tokio::test", "#[tokio::test]", "async fn plan_implementation_popup_skips_replayed_turn_complete() {");
  ("src/chatwidget/tests/plan_mode.rs", 845, "tokio::test", "#[tokio::test]", "async fn plan_implementation_popup_shows_once_when_replay_precedes_live_turn_complete() {");
  ("src/chatwidget/tests/plan_mode.rs", 925, "tokio::test", "#[tokio::test]", "async fn plan_implementation_popup_skips_when_messages_queued() {");
  ("src/chatwidget/tests/plan_mode.rs", 948, "tokio::test", "#[tokio::test]", "async fn plan_implementation_popup_skips_without_proposed_plan() {");
  ("src/chatwidget/tests/plan_mode.rs", 975, "tokio::test", "#[tokio::test]", "async fn plan_implementation_popup_shows_after_proposed_plan_output() {");
  ("src/chatwidget/tests/plan_mode.rs", 997, "tokio::test", "#[tokio::test]", "async fn plan_implementation_popup_skips_when_steer_follows_proposed_plan() {");
  ("src/chatwidget/tests/plan_mode.rs", 1040, "tokio::test", "#[tokio::test]", "async fn plan_implementation_popup_shows_after_new_plan_follows_steer() {");
  ("src/chatwidget/tests/plan_mode.rs", 1087, "tokio::test", "#[tokio::test]", "async fn plan_implementation_popup_skips_when_rate_limit_prompt_pending() {");
  ("src/chatwidget/tests/plan_mode.rs", 1120, "tokio::test", "#[tokio::test]", "async fn plan_completion_restores_status_indicator_after_streaming_plan_output() {");
  ("src/chatwidget/tests/plan_mode.rs", 1144, "tokio::test", "#[tokio::test]", "async fn unterminated_plan_delta_does_not_redraw_unchanged_stream_tail() {");
  ("src/chatwidget/tests/plan_mode.rs", 1166, "tokio::test", "#[tokio::test]", "async fn submit_user_message_queues_while_compaction_turn_is_running() {");
  ("src/chatwidget/tests/plan_mode.rs", 1263, "tokio::test", "#[tokio::test]", "async fn local_plugin_selection_survives_unparseable_links() {");
  ("src/chatwidget/tests/plan_mode.rs", 1304, "tokio::test", "#[tokio::test]", "async fn oversized_plugin_link_preserves_draft_and_pauses_follow_ups() {");
  ("src/chatwidget/tests/plan_mode.rs", 1353, "tokio::test", "#[tokio::test]", "async fn recalled_local_plugin_mentions_send_links_for_installed_plugins() {");
  ("src/chatwidget/tests/plan_mode.rs", 1410, "tokio::test", "#[tokio::test]", "async fn enter_submits_when_plan_stream_is_not_active() {");
  ("src/chatwidget/tests/plan_mode.rs", 1431, "tokio::test", "#[tokio::test]", "async fn collab_mode_shift_tab_cycles_only_when_idle() {");
  ("src/chatwidget/tests/plan_mode.rs", 1450, "tokio::test", "#[tokio::test]", "async fn mode_switch_surfaces_model_change_notification_when_effective_model_changes() {");
  ("src/chatwidget/tests/plan_mode.rs", 1489, "tokio::test", "#[tokio::test]", "async fn mode_switch_surfaces_reasoning_change_notification_when_model_stays_same() {");
  ("src/chatwidget/tests/plan_mode.rs", 1510, "tokio::test", "#[tokio::test]", "async fn plan_slash_command_switches_to_plan_mode() {");
  ("src/chatwidget/tests/plan_mode.rs", 1528, "tokio::test", "#[tokio::test]", "async fn queued_plan_applies_to_the_next_prompt_without_steering_the_current_turn() {");
  ("src/chatwidget/tests/plan_mode.rs", 1551, "tokio::test", "#[tokio::test]", "async fn rejected_queued_plan_does_not_submit_the_following_prompt() {");
  ("src/chatwidget/tests/plan_mode.rs", 1582, "tokio::test", "#[tokio::test]", "async fn queued_plan_retries_literal_prompt_after_image_failure_or_cancel() {");
  ("src/chatwidget/tests/plan_mode.rs", 1617, "tokio::test", "#[tokio::test]", "async fn plan_slash_command_with_args_submits_prompt_in_plan_mode() {");
  ("src/chatwidget/tests/plan_mode.rs", 1643, "tokio::test", "#[tokio::test]", "async fn plan_slash_command_with_hidden_shell_paste_submits_literal_prompt() {");
  ("src/chatwidget/tests/plan_mode.rs", 1654, "tokio::test", "#[tokio::test]", "async fn plan_slash_command_with_hidden_shell_paste_rejected_image_remains_literal() {");
  ("src/chatwidget/tests/plan_mode.rs", 1677, "tokio::test", "#[tokio::test]", "async fn plan_slash_command_with_hidden_shell_paste_unavailable_model_remains_literal() {");
  ("src/chatwidget/tests/plan_mode.rs", 1692, "tokio::test", "#[tokio::test]", "async fn plan_slash_command_with_hidden_shell_paste_queued_during_turn_submits_literal_prompt() {");
  ("src/chatwidget/tests/plan_mode.rs", 1713, "tokio::test", "#[tokio::test]", "async fn plan_slash_command_with_hidden_shell_paste_queued_before_session_submits_literal_prompt() {");
  ("src/chatwidget/tests/plan_mode.rs", 1730, "tokio::test", "#[tokio::test]", "async fn rejected_initial_image_does_not_submit_later_queued_prompt() {");
  ("src/chatwidget/tests/plan_mode.rs", 1760, "tokio::test", "#[tokio::test]", "async fn collaboration_modes_defaults_to_code_on_startup() {");
  ("src/chatwidget/tests/plan_mode.rs", 1774, "tokio::test", "#[tokio::test]", "async fn vim_mode_default_disabled_starts_composer_in_insert_mode() {");
  ("src/chatwidget/tests/plan_mode.rs", 1780, "tokio::test", "#[tokio::test]", "async fn vim_mode_default_enabled_starts_composer_in_insert_mode() {");
  ("src/chatwidget/tests/plan_mode.rs", 1838, "tokio::test", "#[tokio::test]", "async fn set_model_updates_active_collaboration_mask() {");
  ("src/chatwidget/tests/plan_mode.rs", 1852, "tokio::test", "#[tokio::test]", "async fn set_reasoning_effort_updates_active_collaboration_mask() {");
  ("src/chatwidget/tests/plan_mode.rs", 1869, "tokio::test", "#[tokio::test]", "async fn set_reasoning_effort_does_not_override_active_plan_override() {");
  ("src/chatwidget/tests/plan_mode.rs", 1887, "tokio::test", "#[tokio::test]", "async fn collab_mode_applies_default_preset() {");
  ("src/chatwidget/tests/plan_mode.rs", 1913, "tokio::test", "#[tokio::test]", "async fn plan_update_renders_history_cell() {");
  ("src/chatwidget/tests/plugin_catalog_tests.rs", 4, "tokio::test", "#[tokio::test]", "async fn cloud_plugins_picker_resolves_beneath_another_modal() {");
  ("src/chatwidget/tests/plugin_catalog_tests.rs", 27, "tokio::test", "#[tokio::test]", "async fn cloud_plugin_autocomplete_submits_the_selected_hosted_link() {");
  ("src/chatwidget/tests/plugin_catalog_tests.rs", 70, "tokio::test", "#[tokio::test]", "async fn cloud_plugins_picker_preserves_draft_and_autocomplete_submits() {");
  ("src/chatwidget/tests/plugin_catalog_tests.rs", 223, "tokio::test", "#[tokio::test]", "async fn desktop_cloud_plugin_link_renders_as_a_mention() {");
  ("src/chatwidget/tests/plugin_catalog_tests.rs", 263, "tokio::test", "#[tokio::test]", "async fn cloud_recall_resubmits_desktop_links_and_legacy_mentions() {");
  ("src/chatwidget/tests/plugin_catalog_tests.rs", 455, "tokio::test", "#[tokio::test]", "async fn plugins_popup_uses_product_labels_for_remote_and_personal_tabs() {");
  ("src/chatwidget/tests/plugin_catalog_tests.rs", 567, "tokio::test", "#[tokio::test]", "async fn plugins_popup_preserves_workspace_tab_across_load_and_detail_navigation() {");
  ("src/chatwidget/tests/plugin_catalog_tests.rs", 626, "tokio::test", "#[tokio::test]", "async fn plugins_popup_remote_local_dedupe_prefers_installed_remote_after_mapped_shares() {");
  ("src/chatwidget/tests/plugin_catalog_tests.rs", 694, "tokio::test", "#[tokio::test]", "async fn plugin_detail_not_installable_plugin_disables_install_action() {");
  ("src/chatwidget/tests/popups_and_settings.rs", 17, "tokio::test", "#[tokio::test]", "async fn experimental_mode_plan_is_ignored_on_startup() {");
  ("src/chatwidget/tests/popups_and_settings.rs", 65, "tokio::test", "#[tokio::test]", "async fn plugins_popup_loading_state_snapshot() {");
  ("src/chatwidget/tests/popups_and_settings.rs", 111, "tokio::test", "#[tokio::test]", "async fn marketplace_upgrade_loading_popup_snapshot() {");
  ("src/chatwidget/tests/popups_and_settings.rs", 131, "tokio::test", "#[tokio::test]", "async fn marketplace_upgrade_failure_includes_backend_messages_snapshot() {");
  ("src/chatwidget/tests/popups_and_settings.rs", 166, "tokio::test", "#[tokio::test]", "async fn hooks_popup_shows_list_diagnostics() {");
  ("src/chatwidget/tests/popups_and_settings.rs", 190, "tokio::test", "#[tokio::test]", "async fn plugins_popup_snapshot_shows_all_marketplaces_and_sorts_installed_then_name() {");
  ("src/chatwidget/tests/popups_and_settings.rs", 253, "tokio::test", "#[tokio::test]", "async fn plugins_popup_keeps_loaded_marketplace_state_with_load_errors() {");
  ("src/chatwidget/tests/popups_and_settings.rs", 274, "tokio::test", "#[tokio::test]", "async fn plugins_popup_truncates_long_descriptions_in_list_rows() {");
  ("src/chatwidget/tests/popups_and_settings.rs", 320, "tokio::test", "#[tokio::test]", "async fn plugins_popup_add_marketplace_tab_opens_prompt_and_submits_source() {");
  ("src/chatwidget/tests/popups_and_settings.rs", 376, "tokio::test", "#[tokio::test]", "async fn plugins_popup_upgrades_user_configured_git_marketplace_from_marketplace_tab() {");
  ("src/chatwidget/tests/popups_and_settings.rs", 445, "tokio::test", "#[tokio::test]", "async fn marketplace_add_success_refreshes_to_new_marketplace_tab() {");
  ("src/chatwidget/tests/popups_and_settings.rs", 539, "tokio::test", "#[tokio::test]", "async fn plugins_popup_removes_user_configured_marketplace_flow() {");
  ("src/chatwidget/tests/popups_and_settings.rs", 650, "tokio::test", "#[tokio::test]", "async fn plugin_detail_popup_snapshot_labels_personal_marketplace_as_local() {");
  ("src/chatwidget/tests/popups_and_settings.rs", 702, "tokio::test", "#[tokio::test]", "async fn plugins_popup_stays_disabled_when_feature_is_disabled() {");
  ("src/chatwidget/tests/popups_and_settings.rs", 716, "tokio::test", "#[tokio::test]", "async fn plugin_detail_popup_collapses_blank_lines_and_preserves_wrapping() {");
  ("src/chatwidget/tests/popups_and_settings.rs", 824, "tokio::test", "#[tokio::test]", "async fn plugin_detail_popup_preserves_plain_text_and_dim_style() {");
  ("src/chatwidget/tests/popups_and_settings.rs", 900, "tokio::test", "#[tokio::test]", "async fn plugin_detail_popup_preserves_description_fallbacks() {");
  ("src/chatwidget/tests/popups_and_settings.rs", 968, "tokio::test", "#[tokio::test]", "async fn plugin_detail_popup_long_description_keeps_actions_in_short_viewport() {");
  ("src/chatwidget/tests/popups_and_settings.rs", 1016, "tokio::test", "#[tokio::test]", "async fn plugin_detail_popup_snapshot_shows_npm_source() {");
  ("src/chatwidget/tests/popups_and_settings.rs", 1061, "tokio::test", "#[tokio::test]", "async fn plugin_detail_popup_distinguishes_admin_installed_from_enabled() {");
  ("src/chatwidget/tests/popups_and_settings.rs", 1130, "tokio::test", "#[tokio::test]", "async fn plugins_popup_remote_row_opens_remote_detail() {");
  ("src/chatwidget/tests/popups_and_settings.rs", 1186, "tokio::test", "#[tokio::test]", "async fn plugin_detail_unmaterialized_default_uses_remote_install_path() {");
  ("src/chatwidget/tests/popups_and_settings.rs", 1266, "tokio::test", "#[tokio::test]", "async fn plugin_detail_remote_uninstall_uses_remote_plugin_id() {");
  ("src/chatwidget/tests/popups_and_settings.rs", 1326, "tokio::test", "#[tokio::test]", "async fn plugin_detail_remote_without_remote_id_disables_uninstall_action() {");
  ("src/chatwidget/tests/popups_and_settings.rs", 1381, "tokio::test", "#[tokio::test]", "async fn plugin_detail_popup_shows_local_share_context_as_read_only_snapshot() {");
  ("src/chatwidget/tests/popups_and_settings.rs", 1424, "tokio::test", "#[tokio::test]", "async fn plugin_detail_popup_shows_admin_disabled_status_snapshot() {");
  ("src/chatwidget/tests/popups_and_settings.rs", 1476, "tokio::test", "#[tokio::test]", "async fn plugins_popup_admin_disabled_installed_plugin_has_no_toggle_hint() {");
  ("src/chatwidget/tests/popups_and_settings.rs", 1520, "tokio::test", "#[tokio::test]", "async fn plugins_popup_admin_disabled_available_plugin_has_view_only_hint() {");
  ("src/chatwidget/tests/popups_and_settings.rs", 1554, "tokio::test", "#[tokio::test]", "async fn plugins_popup_remote_section_fallback_states_when_remote_plugin_disabled_snapshot() {");
  ("src/chatwidget/tests/popups_and_settings.rs", 1661, "tokio::test", "#[tokio::test]", "async fn plugins_popup_remote_detail_tracks_physical_and_policy_install_state() {");
  ("src/chatwidget/tests/popups_and_settings.rs", 1808, "tokio::test", "#[tokio::test]", "async fn plugin_detail_error_popup_skips_disabled_row_numbering() {");
  ("src/chatwidget/tests/popups_and_settings.rs", 1836, "tokio::test", "#[tokio::test]", "async fn plugins_popup_refresh_preserves_selected_row_position() {");
  ("src/chatwidget/tests/popups_and_settings.rs", 1917, "tokio::test", "#[tokio::test]", "async fn plugins_popup_refreshes_installed_counts_after_install() {");
  ("src/chatwidget/tests/popups_and_settings.rs", 1986, "tokio::test", "#[tokio::test]", "async fn plugins_popup_toggle_keys_preserve_search_and_selection() {");
  ("src/chatwidget/tests/popups_and_settings.rs", 2081, "tokio::test", "#[tokio::test]", "async fn plugins_popup_hides_tab_toggle_hint_when_tab_is_configured() {");
  ("src/chatwidget/tests/popups_and_settings.rs", 2113, "tokio::test", "#[tokio::test]", "async fn plugins_popup_space_on_uninstalled_row_does_not_start_search() {");
  ("src/chatwidget/tests/popups_and_settings.rs", 2154, "tokio::test", "#[tokio::test]", "async fn plugins_popup_space_with_active_search_does_not_toggle_installed_plugin() {");
  ("src/chatwidget/tests/popups_and_settings.rs", 2194, "tokio::test", "#[tokio::test]", "async fn plugins_popup_search_filters_visible_rows_snapshot() {");
  ("src/chatwidget/tests/popups_and_settings.rs", 2242, "tokio::test", "#[tokio::test]", "async fn plugins_popup_search_matches_plugin_descriptions() {");
  ("src/chatwidget/tests/popups_and_settings.rs", 2280, "tokio::test", "#[tokio::test]", "async fn plugins_popup_installed_tab_filters_rows_and_clears_search() {");
  ("src/chatwidget/tests/popups_and_settings.rs", 2327, "tokio::test", "#[tokio::test]", "async fn plugins_popup_openai_curated_tab_omits_marketplace_in_rows() {");
  ("src/chatwidget/tests/popups_and_settings.rs", 2374, "tokio::test", "#[tokio::test]", "async fn plugins_popup_refresh_preserves_duplicate_marketplace_tab_by_path() {");
  ("src/chatwidget/tests/popups_and_settings.rs", 2445, "tokio::test", "#[tokio::test]", "async fn plugins_popup_search_no_matches_and_backspace_restores_results() {");
  ("src/chatwidget/tests/popups_and_settings.rs", 2501, "tokio::test", "#[tokio::test]", "async fn apps_popup_stays_loading_until_final_snapshot_updates() {");
  ("src/chatwidget/tests/popups_and_settings.rs", 2610, "tokio::test", "#[tokio::test]", "async fn apps_notification_update_excludes_inaccessible_apps_from_mentions() {");
  ("src/chatwidget/tests/popups_and_settings.rs", 2733, "tokio::test", "#[tokio::test]", "async fn apps_installed_mentions_revoke_access_and_reject_stale_account_results() {");
  ("src/chatwidget/tests/popups_and_settings.rs", 2799, "tokio::test", "#[tokio::test]", "async fn apps_refresh_failure_keeps_existing_full_snapshot() {");
  ("src/chatwidget/tests/popups_and_settings.rs", 2894, "tokio::test", "#[tokio::test]", "async fn apps_popup_preserves_selected_app_across_refresh() {");
  ("src/chatwidget/tests/popups_and_settings.rs", 3024, "tokio::test", "#[tokio::test]", "async fn apps_refresh_failure_with_cached_snapshot_triggers_pending_force_refetch() {");
  ("src/chatwidget/tests/popups_and_settings.rs", 3070, "tokio::test", "#[tokio::test]", "async fn apps_popup_keeps_existing_full_snapshot_while_partial_refresh_loads() {");
  ("src/chatwidget/tests/popups_and_settings.rs", 3182, "tokio::test", "#[tokio::test]", "async fn apps_popup_replaces_loading_state_after_initial_refresh_failure() {");
  ("src/chatwidget/tests/popups_and_settings.rs", 3223, "tokio::test", "#[tokio::test]", "async fn apps_refresh_failure_without_full_snapshot_falls_back_to_installed_apps() {");
  ("src/chatwidget/tests/popups_and_settings.rs", 3284, "tokio::test", "#[tokio::test]", "async fn apps_popup_shows_disabled_status_for_installed_but_disabled_apps() {");
  ("src/chatwidget/tests/popups_and_settings.rs", 3329, "tokio::test", "#[tokio::test]", "async fn apps_refresh_preserves_toggled_enabled_state() {");
  ("src/chatwidget/tests/popups_and_settings.rs", 3404, "tokio::test", "#[tokio::test]", "async fn apps_popup_for_not_installed_app_uses_install_only_selected_description() {");
  ("src/chatwidget/tests/popups_and_settings.rs", 3449, "tokio::test", "#[tokio::test]", "async fn experimental_features_popup_snapshot() {");
  ("src/chatwidget/tests/popups_and_settings.rs", 3512, "tokio::test", "#[tokio::test]", "async fn experimental_features_cancel_discards_toggle() {");
  ("src/chatwidget/tests/popups_and_settings.rs", 3546, "tokio::test", "#[tokio::test]", "async fn experimental_popup_loading_snapshot() {");
  ("src/chatwidget/tests/popups_and_settings.rs", 3572, "tokio::test", "#[tokio::test]", "async fn experimental_popup_available_snapshot() {");
  ("src/chatwidget/tests/popups_and_settings.rs", 3601, "tokio::test", "#[tokio::test]", "async fn feature_enable_prompts_snapshot() {");
  ("src/chatwidget/tests/popups_and_settings.rs", 3631, "tokio::test", "#[tokio::test]", "async fn memories_settings_popup_snapshot() {");
  ("src/chatwidget/tests/popups_and_settings.rs", 3644, "tokio::test", "#[tokio::test]", "async fn memories_reset_confirmation_snapshot() {");
  ("src/chatwidget/tests/popups_and_settings.rs", 3665, "tokio::test", "#[tokio::test]", "async fn memories_settings_toggle_saves_on_enter() {");
  ("src/chatwidget/tests/popups_and_settings.rs", 3686, "tokio::test", "#[tokio::test]", "async fn memories_reset_confirmation_sends_event_on_confirm() {");
  ("src/chatwidget/tests/popups_and_settings.rs", 3702, "tokio::test", "#[tokio::test]", "async fn model_selection_popup_snapshot() {");
  ("src/chatwidget/tests/popups_and_settings.rs", 3717, "tokio::test", "#[tokio::test]", "async fn model_picker_refresh_rejects_obsolete_and_unusable_replies() {");
  ("src/chatwidget/tests/popups_and_settings.rs", 3761, "tokio::test", "#[tokio::test]", "async fn model_picker_refreshes_startup_catalog() {");
  ("src/chatwidget/tests/popups_and_settings.rs", 3805, "tokio::test", "#[tokio::test]", "async fn model_picker_queued_all_models_uses_refreshed_catalog() {");
  ("src/chatwidget/tests/popups_and_settings.rs", 3829, "tokio::test", "#[tokio::test]", "async fn model_picker_refresh_preserves_highlight() {");
  ("src/chatwidget/tests/popups_and_settings.rs", 3878, "tokio::test", "#[tokio::test]", "async fn model_picker_refreshes_service_tier_controls() {");
  ("src/chatwidget/tests/popups_and_settings.rs", 3903, "tokio::test", "#[tokio::test]", "async fn model_picker_refresh_preserves_dismissal_and_reasoning_submenu() {");
  ("src/chatwidget/tests/popups_and_settings.rs", 3957, "tokio::test", "#[tokio::test]", "async fn model_picker_refresh_dismisses_empty_choices() {");
  ("src/chatwidget/tests/popups_and_settings.rs", 4009, "tokio::test", "#[tokio::test]", "async fn skills_menu_default_mentions_shortcut_snapshot() {");
  ("src/chatwidget/tests/popups_and_settings.rs", 4018, "tokio::test", "#[tokio::test]", "async fn model_picker_hides_show_in_picker_false_models_from_cache() {");
  ("src/chatwidget/tests/popups_and_settings.rs", 4063, "tokio::test", "#[tokio::test]", "async fn server_overloaded_error_does_not_switch_models() {");
  ("src/chatwidget/tests/popups_and_settings.rs", 4095, "tokio::test", "#[tokio::test]", "async fn model_reasoning_selection_popup_snapshot() {");
  ("src/chatwidget/tests/popups_and_settings.rs", 4128, "tokio::test", "#[tokio::test]", "async fn model_advanced_reasoning_selection_popup_snapshot() {");
  ("src/chatwidget/tests/popups_and_settings.rs", 4150, "tokio::test", "#[tokio::test]", "async fn model_reasoning_selection_popup_applies_custom_effort() {");
  ("src/chatwidget/tests/popups_and_settings.rs", 4233, "tokio::test", "#[tokio::test]", "async fn ultra_reasoning_selection_warns_for_high_multi_agent_concurrency() {");
  ("src/chatwidget/tests/popups_and_settings.rs", 4246, "tokio::test", "#[tokio::test]", "async fn ultra_reasoning_selection_skips_warning_below_threshold() {");
  ("src/chatwidget/tests/popups_and_settings.rs", 4253, "tokio::test", "#[tokio::test]", "async fn max_reasoning_selection_persists_model_selection() {");
  ("src/chatwidget/tests/popups_and_settings.rs", 4315, "tokio::test", "#[tokio::test]", "async fn reasoning_up_shortcuts_raise_reasoning_effort() {");
  ("src/chatwidget/tests/popups_and_settings.rs", 4327, "tokio::test", "#[tokio::test]", "async fn reasoning_down_shortcuts_lower_reasoning_effort() {");
  ("src/chatwidget/tests/popups_and_settings.rs", 4339, "tokio::test", "#[tokio::test]", "async fn reasoning_shortcut_clears_armed_quit_shortcut() {");
  ("src/chatwidget/tests/popups_and_settings.rs", 4360, "tokio::test", "#[tokio::test]", "async fn reasoning_shortcut_is_ignored_with_model_popup_open() {");
  ("src/chatwidget/tests/popups_and_settings.rs", 4384, "tokio::test", "#[tokio::test]", "async fn reasoning_up_shortcuts_reach_max_in_default_and_plan_modes() {");
  ("src/chatwidget/tests/popups_and_settings.rs", 4463, "tokio::test", "#[tokio::test]", "async fn reasoning_up_shortcut_does_not_silently_enter_ultra() {");
  ("src/chatwidget/tests/popups_and_settings.rs", 4514, "tokio::test", "#[tokio::test]", "async fn reasoning_down_shortcut_can_leave_advanced_effort() {");
  ("src/chatwidget/tests/popups_and_settings.rs", 4551, "tokio::test", "#[tokio::test]", "async fn reasoning_popup_shows_extra_high_with_space() {");
  ("src/chatwidget/tests/popups_and_settings.rs", 4571, "tokio::test", "#[tokio::test]", "async fn single_reasoning_option_skips_selection() {");
  ("src/chatwidget/tests/popups_and_settings.rs", 4621, "tokio::test", "#[tokio::test]", "async fn advanced_only_reasoning_option_requires_explicit_selection() {");
  ("src/chatwidget/tests/popups_and_settings.rs", 4643, "tokio::test", "#[tokio::test]", "async fn auto_model_advertising_advanced_effort_opens_reasoning_picker() {");
  ("src/chatwidget/tests/popups_and_settings.rs", 4675, "tokio::test", "#[tokio::test]", "async fn feedback_selection_popup_snapshot() {");
  ("src/chatwidget/tests/popups_and_settings.rs", 4696, "tokio::test", "#[tokio::test]", "async fn cloud_feedback_requires_rendering_each_disclosure_page_before_sharing() {");
  ("src/chatwidget/tests/popups_and_settings.rs", 4733, "tokio::test", "#[tokio::test]", "async fn feedback_stops_before_collecting_a_note_when_no_destination_is_available() {");
  ("src/chatwidget/tests/popups_and_settings.rs", 4756, "tokio::test", "#[tokio::test]", "async fn feedback_upload_consent_popup_snapshot() {");
  ("src/chatwidget/tests/popups_and_settings.rs", 4813, "tokio::test", "#[tokio::test]", "async fn feedback_good_result_consent_popup_includes_connectivity_diagnostics_filename() {");
  ("src/chatwidget/tests/popups_and_settings.rs", 4835, "tokio::test", "#[tokio::test]", "async fn reasoning_popup_escape_returns_to_model_popup() {");
  ("src/chatwidget/tests/popups_and_settings.rs", 4854, "tokio::test", "#[tokio::test]", "async fn account_change_dismisses_the_previous_app_directory_snapshot() {");
  ("src/chatwidget/tests/program_status.rs", 9, "tokio::test", "#[tokio::test]", "async fn program_status_tracks_live_results_and_resolved_approvals() {");
  ("src/chatwidget/tests/program_status.rs", 99, "tokio::test", "#[tokio::test]", "async fn program_status_does_not_treat_replayed_results_as_new_or_hide_follow_up_work() {");
  ("src/chatwidget/tests/question_notifications_tests.rs", 7, "tokio::test", "#[tokio::test]", "async fn live_async_question_notifies_once_and_takes_priority_over_turn_completion() {");
  ("src/chatwidget/tests/question_notifications_tests.rs", 55, "tokio::test", "#[tokio::test]", "async fn async_question_notifications_respect_settings_and_ignore_empty_batches() {");
  ("src/chatwidget/tests/question_notifications_tests.rs", 81, "tokio::test", "#[tokio::test]", "async fn async_question_notification_summarizes_batches_and_bounds_long_titles() {");
  ("src/chatwidget/tests/question_notifications_tests.rs", 106, "tokio::test", "#[tokio::test]", "async fn async_question_notification_expires_when_turn_ends() {");
  ("src/chatwidget/tests/question_turn_end_tests.rs", 17, "tokio::test", "#[tokio::test]", "async fn question_turn_end_never_merges_unsubmitted_text_with_the_main_draft() {");
  ("src/chatwidget/tests/question_turn_end_tests.rs", 43, "tokio::test", "#[tokio::test]", "async fn question_turn_end_keeps_collapsed_drafts_only_on_success() {");
  ("src/chatwidget/tests/question_turn_end_tests.rs", 116, "tokio::test", "#[tokio::test]", "async fn question_turn_end_interrupt_restores_only_queued_input_and_main_draft() {");
  ("src/chatwidget/tests/question_turn_end_tests.rs", 214, "tokio::test", "#[tokio::test]", "async fn only_a_terminal_error_for_the_replayed_turn_retires_its_draft() {");
  ("src/chatwidget/tests/question_turn_end_tests.rs", 284, "tokio::test", "#[tokio::test]", "async fn older_completion_cannot_displace_an_active_or_completed_question_draft() {");
  ("src/chatwidget/tests/question_turn_end_tests.rs", 325, "tokio::test", "#[tokio::test]", "async fn delayed_live_failure_or_interruption_leaves_the_current_question_alone() {");
  ("src/chatwidget/tests/question_turn_end_tests.rs", 363, "tokio::test", "#[tokio::test]", "async fn replayed_idle_preserves_question_draft_until_completion() {");
  ("src/chatwidget/tests/question_turn_end_tests.rs", 404, "tokio::test", "#[tokio::test]", "async fn completed_question_keeps_drafted_request_in_place_until_superseded() {");
  ("src/chatwidget/tests/question_turn_end_tests.rs", 441, "tokio::test", "#[tokio::test]", "async fn question_completion_requires_redraw_before_next_becomes_send() {");
  ("src/chatwidget/tests/question_turn_end_tests.rs", 462, "tokio::test", "#[tokio::test]", "async fn completed_question_still_submits_a_tagged_reply() {");
  ("src/chatwidget/tests/questions_tests.rs", 15, "tokio::test", "#[tokio::test]", "async fn unavailable_send_keeps_answer_and_skip_remains_available() {");
  ("src/chatwidget/tests/questions_tests.rs", 35, "tokio::test", "#[tokio::test]", "async fn accepted_question_answer_uses_existing_delivery_and_keeps_main_draft() {");
  ("src/chatwidget/tests/questions_tests.rs", 80, "tokio::test", "#[tokio::test]", "async fn async_question_answers_preserve_ambiguous_skill_selection_and_dismiss_remotely() {");
  ("src/chatwidget/tests/questions_tests.rs", 132, "tokio::test", "#[tokio::test]", "async fn recalled_question_with_an_empty_title_cannot_queue_a_command() {");
  ("src/chatwidget/tests/questions_tests.rs", 153, "tokio::test", "#[tokio::test]", "async fn question_titles_never_attach_skills_on_send_completion_or_recall() {");
  ("src/chatwidget/tests/questions_tests.rs", 155, "derive", "#[derive(Debug)]", "enum Path {");
  ("src/chatwidget/tests/questions_tests.rs", 217, "tokio::test", "#[tokio::test]", "async fn ordinary_follow_up_clears_unanswered_questions_after_accepted_input() {");
  ("src/chatwidget/tests/questions_tests.rs", 259, "tokio::test", "#[tokio::test]", "async fn local_shell_command_preserves_unanswered_questions() {");
  ("src/chatwidget/tests/questions_tests.rs", 275, "tokio::test", "#[tokio::test]", "async fn queued_prompt_clears_questions_arriving_after_enqueue_when_it_starts() {");
  ("src/chatwidget/tests/questions_tests.rs", 297, "tokio::test", "#[tokio::test]", "async fn queued_question_answer_preserves_other_questions_on_delivery() {");
  ("src/chatwidget/tests/questions_tests.rs", 315, "tokio::test", "#[tokio::test]", "async fn recovered_question_answers_preserve_other_questions() {");
  ("src/chatwidget/tests/questions_tests.rs", 349, "tokio::test", "#[tokio::test]", "async fn slash_and_mode_prompts_clear_unanswered_questions_after_delivery() {");
  ("src/chatwidget/tests/questions_tests.rs", 369, "tokio::test", "#[tokio::test]", "async fn accepted_review_clears_questions_but_rejected_review_preserves_them() {");
  ("src/chatwidget/tests/questions_tests.rs", 396, "tokio::test", "#[tokio::test]", "async fn queued_model_slash_prompt_clears_questions_but_local_slash_command_does_not() {");
  ("src/chatwidget/tests/questions_tests.rs", 439, "tokio::test", "#[tokio::test]", "async fn rejected_synchronous_literal_prompt_keeps_questions() {");
  ("src/chatwidget/tests/questions_tests.rs", 458, "tokio::test", "#[tokio::test]", "async fn reconnect_preserves_buffered_question_answer_source() {");
  ("src/chatwidget/tests/questions_tests.rs", 505, "tokio::test", "#[tokio::test]", "async fn blocked_follow_up_keeps_unanswered_questions() {");
  ("src/chatwidget/tests/questions_tests.rs", 519, "tokio::test", "#[tokio::test]", "async fn disconnected_questions_remain_editable_without_sending() {");
  ("src/chatwidget/tests/questions_tests.rs", 550, "tokio::test", "#[tokio::test]", "async fn selected_answers_preserve_long_labels_and_reject_oversized_submissions() {");
  ("src/chatwidget/tests/questions_tests.rs", 587, "tokio::test", "#[tokio::test]", "async fn question_inputs_support_vim_editing_and_search() {");
  ("src/chatwidget/tests/questions_tests.rs", 647, "tokio::test", "#[tokio::test]", "async fn question_history_search_uses_updated_bindings() {");
  ("src/chatwidget/tests/questions_tests.rs", 713, "tokio::test", "#[tokio::test]", "async fn question_editor_keeps_working_status_and_queued_messages_visible() {");
  ("src/chatwidget/tests/questions_tests.rs", 746, "tokio::test", "#[tokio::test]", "async fn async_questions_reject_blank_answers_but_allow_explicit_skip() {");
  ("src/chatwidget/tests/questions_tests.rs", 798, "tokio::test", "#[tokio::test]", "async fn expanded_question_yields_mouse_to_terminal_for_links() {");
  ("src/chatwidget/tests/questions_tests.rs", 819, "tokio::test", "#[tokio::test]", "async fn question_queue_key_does_not_steer_the_running_turn() {");
  ("src/chatwidget/tests/questions_tests.rs", 847, "tokio::test", "#[tokio::test]", "async fn reconfirming_or_skipping_a_queued_page_clears_its_queue_intent() {");
  ("src/chatwidget/tests/questions_tests.rs", 872, "tokio::test", "#[tokio::test]", "async fn question_choices_deliver_digits_and_leading_letters() {");
  ("src/chatwidget/tests/questions_tests.rs", 904, "tokio::test", "#[tokio::test]", "async fn rapid_choices_steer_once_and_recall_only_unconfirmed_answers() {");
  ("src/chatwidget/tests/questions_tests.rs", 935, "tokio::test", "#[tokio::test]", "async fn question_key_repeats_do_not_consume_another_question() {");
  ("src/chatwidget/tests/questions_tests.rs", 959, "tokio::test", "#[tokio::test]", "async fn question_queue_pop_becomes_an_ordinary_composer_draft_and_clears_questions_on_send() {");
  ("src/chatwidget/tests/questions_tests.rs", 998, "tokio::test", "#[tokio::test]", "async fn question_drafts_survive_navigation_and_snapshot_replay() {");
  ("src/chatwidget/tests/questions_tests.rs", 1052, "tokio::test", "#[tokio::test]", "async fn single_question_spacing_with_working_status() {");
  ("src/chatwidget/tests/questions_tests.rs", 1108, "tokio::test", "#[tokio::test]", "async fn questions_and_queued_messages_share_the_resolved_shortcut() {");
  ("src/chatwidget/tests/questions_tests.rs", 1204, "tokio::test", "#[tokio::test]", "async fn desktop_async_answer_dismisses_only_its_question_and_preserves_the_other_draft() {");
  ("src/chatwidget/tests/questions_tests.rs", 1287, "tokio::test", "#[tokio::test]", "async fn async_question_markdown_matches_loaded_history() {");
  ("src/chatwidget/tests/questions_tests.rs", 1330, "tokio::test", "#[tokio::test]", "async fn distinct_async_question_replies_with_identical_text_both_render() {");
  ("src/chatwidget/tests/questions_tests.rs", 1352, "tokio::test", "#[tokio::test]", "async fn interrupt_retry_of_a_settled_answer_leaves_follow_ups_queued() {");
  ("src/chatwidget/tests/questions_tests.rs", 1383, "tokio::test", "#[tokio::test]", "async fn retried_question_answers_keep_separate_envelopes_and_order() {");
  ("src/chatwidget/tests/questions_tests.rs", 1432, "tokio::test", "#[tokio::test]", "async fn blocked_questions_never_recall_over_a_draft() {");
  ("src/chatwidget/tests/questions_tests.rs", 1477, "tokio::test", "#[tokio::test]", "async fn archived_view_collapses_questions_and_retains_answers() {");
  ("src/chatwidget/tests/questions_tests.rs", 1494, "tokio::test", "#[tokio::test]", "async fn question_receipt_cannot_turn_visible_next_into_send() {");
  ("src/chatwidget/tests/questions_tests.rs", 1524, "tokio::test", "#[tokio::test]", "async fn question_last_skip_obeys_send_lock_and_shows_queue_intent() {");
  ("src/chatwidget/tests/questions_tests.rs", 1565, "tokio::test", "#[tokio::test]", "async fn late_question_receipt_releases_one_follow_up() {");
  ("src/chatwidget/tests/questions_tests.rs", 1601, "tokio::test", "#[tokio::test]", "async fn interrupted_question_restores_only_unanswered_pages() {");
  ("src/chatwidget/tests/questions_tests.rs", 1625, "tokio::test", "#[tokio::test]", "async fn question_next_waits_for_a_new_frame_even_when_the_footer_is_clipped() {");
  ]

(* ---- attribute effect semantics for this chunk ---- *)

let count_head head =
  List.length
    (List.filter (fun (_, _, h, _, _) -> h = head) embodied_entries)

(* Test harness: 9 plain #[test] versus 658
   #[tokio::test] (655 bare, two multi_thread flavour
   for image submission / preparation, one start_paused
   timer), and the harness fn names in source order. *)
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

(* cfg gates: two inner #![cfg(test)] file gates
   (cloud_skill_tests, gateway_organization_notice_tests)
   plus the Windows platform gates in the permission
   tests (target_os = "windows" 26,
   not(target_os = "windows") 2). *)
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

(* The singletons: #[track_caller] on the helpers.rs
   pending-steers assertion, #[serial] (no key) on the
   Windows degraded-sandbox approvals snapshot, and
   #[derive(Debug)] on the questions_tests Path enum. *)
let track_caller_targets =
  List.filter_map
    (fun (_, _, head, attr, target) ->
      if head <> "track_caller" then None
      else
        match A.classify attr with
        | A.Track_caller -> Some target
        | _ -> None)
    embodied_entries

let serial_args =
  List.filter_map
    (fun (_, _, head, attr, _) ->
      if head <> "serial" then None
      else
        match A.classify attr with
        | A.Serial_test args -> Some args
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
   chatwidget.rs normalize_thread_name trims the rename
   prompt text with Rust str::trim (Unicode White_Space)
   and rejects it when empty after trimming; the
   Rename_thread panel in Codex_dispatch_surfaces
   trimmed with OCaml String.trim (ASCII whitespace
   only), so an NBSP-only name was accepted as a rename
   and NBSP / ideographic-space padding survived. *)
let rename_enter input =
  let panel =
    { (Codex_dispatch_surfaces.panel_of_kind
         Codex_dispatch_surfaces.Rename_thread) with
      Codex_dispatch_surfaces.input }
  in
  Codex_dispatch_surfaces.handle_key
    Codex_dispatch_surfaces.default_state panel
    (Codex_key.plain Codex_key.Enter)

let attribute_app_server_questions_pin =
  List.length embodied_entries = 700
  && count_head "tokio::test" = 658
  && count_head "cfg" = 30 && count_head "test" = 9
  && count_head "track_caller" = 1
  && count_head "serial" = 1 && count_head "derive" = 1
  && List.for_all
       (fun (_, _, _, attr, _) ->
         match A.classify attr with
         | A.Other_attribute _ -> false
         | _ -> true)
       embodied_entries
  && List.length harness_kinds = 667
  && List.length
       (List.filter (fun k -> k = "test") harness_kinds)
     = 9
  && List.length
       (List.filter (fun k -> k = "tokio::test") harness_kinds)
     = 658
  && tokio_runtime_args
     = [ "start_paused = true";
         "flavor = \"multi_thread\"";
         "flavor = \"multi_thread\"" ]
  && List.length harness_fn_names = 667
  && List.hd harness_fn_names
     = "safety_buffering_without_retry_shows_short_app_message"
  && List.nth harness_fn_names 666
     = "question_next_waits_for_a_new_frame_even_when_the_footer_is_clipped"
  && List.length cfg_gate_exprs = 30
  && count_cfg_expr "test" = 2
  && count_cfg_expr "target_os = \"windows\"" = 26
  && count_cfg_expr "not(target_os = \"windows\")" = 2
  && inner_cfg_count = 2
  && track_caller_targets
     = [ "pub(crate) fn assert_pending_steers_unadmitted(input: &ThreadInputState) {" ]
  && serial_args = [ None ]
  && derive_trait_lists = [ [ "Debug" ] ]
  && (match rename_enter "\194\160" with
      | (_, Some _, Codex_dispatch_surfaces.Stay) -> true
      | _ -> false)
  && (match rename_enter "\227\128\128value\227\128\128" with
      | (_, None, Codex_dispatch_surfaces.Rename_to "value") ->
          true
      | _ -> false)
  && (match rename_enter "  value  " with
      | (_, None, Codex_dispatch_surfaces.Rename_to "value") ->
          true
      | _ -> false)
