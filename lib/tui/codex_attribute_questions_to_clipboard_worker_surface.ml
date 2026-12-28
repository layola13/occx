(* Attribute semantics surface: thirteenth embodied chunk
   of the attribute-occurrence census (completeness
   deepening round fifty-one).  Upstream codex-rs/tui at
   52baeae.  This chunk continues the test-harness /
   test-gate layer with the next 700 occurrences in path
   order after round fifty's
   chatwidget/tests/questions_tests.rs:1625
   #[tokio::test] (chatwidget/tests/questions_tests.rs:1655
   #[tokio::test] .. clipboard_copy/worker.rs:580
   #[cfg(test)]; tokio::test 575, path 44, cfg 32, test 29,
   serial 16, derive 2, cfg_attr 1, ignore 1), taking the
   first 700 entries of the
   copy_export_picker_tests_to_daybreak residual module
   (885 -> 185 remaining there).  Each entry carries
   source, line, head, full attribute text
   (whitespace-collapsed) and target line, moved verbatim
   out of the codex_attribute_residual_* registry.  The
   effect classifier in
   codex_attribute_activation_to_app_event_surface gives
   every embodied attribute its semantic effect
   (Test_harness with tokio runtime arguments, Cfg_gate,
   Path_redirect, Serial_test, Derive_traits,
   Cfg_attr_gate, Ignore_test).
   ococ overlap: registry only, no replacement. *)

module A = Codex_attribute_activation_to_app_event_surface

type entry = string * int * string * string * string

let embodied_entries : entry list =
  [
  ("src/chatwidget/tests/questions_tests.rs", 1655, "tokio::test", "#[tokio::test]", "async fn question_footer_tracks_streaming_plan_delivery() {");
  ("src/chatwidget/tests/quick_dials_tests.rs", 7, "tokio::test", "#[tokio::test]", "async fn openai_api_key_can_recall_unadvertised_flex_without_suggesting_it() {");
  ("src/chatwidget/tests/quick_dials_tests.rs", 36, "tokio::test", "#[tokio::test]", "async fn current_settings_offer_model_permissions_and_status_layouts() {");
  ("src/chatwidget/tests/quick_dials_tests.rs", 169, "tokio::test", "#[tokio::test]", "async fn saved_quick_dials_save_and_clear_picker_snapshots() {");
  ("src/chatwidget/tests/rate_limit_recovery_tests.rs", 4, "tokio::test", "#[tokio::test]", "async fn rate_limit_recovery_holds_submissions_until_model_change() {");
  ("src/chatwidget/tests/rate_limit_recovery_tests.rs", 44, "tokio::test", "#[tokio::test]", "async fn rate_limit_recovery_preserves_settings_hold_and_clears_on_account_change() {");
  ("src/chatwidget/tests/reasoning_status_tests.rs", 44, "tokio::test", "#[tokio::test]", "async fn finishes_the_visible_heading_when_the_next_heading_arrives_before_a_draw() {");
  ("src/chatwidget/tests/reasoning_status_tests.rs", 79, "tokio::test", "#[tokio::test]", "async fn a_split_bold_opener_waits_for_the_heading_text() {");
  ("src/chatwidget/tests/reasoning_status_tests.rs", 96, "tokio::test", "#[tokio::test]", "async fn reasoning_status_accepts_bold_text_with_a_plain_suffix() {");
  ("src/chatwidget/tests/reasoning_status_tests.rs", 135, "tokio::test", "#[tokio::test]", "async fn reasoning_status_tracks_items_and_restores_after_tool_activity() {");
  ("src/chatwidget/tests/reasoning_status_tests.rs", 218, "tokio::test", "#[tokio::test]", "async fn voice_handoff_preserves_typed_reasoning_and_ignores_private_items() {");
  ("src/chatwidget/tests/reasoning_status_tests.rs", 247, "tokio::test", "#[tokio::test]", "async fn reasoning_status_preserves_an_explicit_wait_and_restores_the_heading() {");
  ("src/chatwidget/tests/reasoning_status_tests.rs", 272, "tokio::test", "#[tokio::test]", "async fn reasoning_status_replay_retains_last_usable_heading() {");
  ("src/chatwidget/tests/reasoning_status_tests.rs", 302, "tokio::test", "#[tokio::test]", "async fn reasoning_status_accepts_plain_lines_and_ignores_empty_sections() {");
  ("src/chatwidget/tests/reasoning_status_tests.rs", 330, "tokio::test", "#[tokio::test]", "async fn completed_reasoning_stays_in_expanded_transcript_for_live_and_replay() {");
  ("src/chatwidget/tests/replay_render_tests.rs", 6, "tokio::test", "#[tokio::test]", "async fn completed_replay_preserves_messages_and_draft_across_reconstruction() {");
  ("src/chatwidget/tests/replay_render_tests.rs", 46, "tokio::test", "#[tokio::test]", "async fn hidden_cloud_reply_preserves_only_this_turns_committed_notification() {");
  ("src/chatwidget/tests/replay_render_tests.rs", 223, "tokio::test", "#[tokio::test]", "async fn cloud_turn_start_separates_replies_when_completion_was_intercepted() {");
  ("src/chatwidget/tests/review_mode.rs", 7, "tokio::test", "#[tokio::test]", "async fn interrupted_turn_restores_queued_messages_with_images_and_elements() {");
  ("src/chatwidget/tests/review_mode.rs", 105, "tokio::test", "#[tokio::test]", "async fn entered_review_mode_uses_request_hint() {");
  ("src/chatwidget/tests/review_mode.rs", 118, "tokio::test", "#[tokio::test]", "async fn entered_review_mode_defaults_to_current_changes_banner() {");
  ("src/chatwidget/tests/review_mode.rs", 130, "tokio::test", "#[tokio::test]", "async fn live_review_prompt_item_is_not_rendered() {");
  ("src/chatwidget/tests/review_mode.rs", 148, "tokio::test", "#[tokio::test]", "async fn live_app_server_review_prompt_item_is_not_rendered() {");
  ("src/chatwidget/tests/review_mode.rs", 202, "tokio::test", "#[tokio::test]", "async fn steer_rejection_queues_review_follow_up_before_existing_queued_messages() {");
  ("src/chatwidget/tests/review_mode.rs", 292, "tokio::test", "#[tokio::test]", "async fn esc_with_review_queued_steers_shows_warning_and_does_not_interrupt() {");
  ("src/chatwidget/tests/review_mode.rs", 315, "tokio::test", "#[tokio::test]", "async fn live_agent_message_renders_during_review_mode() {");
  ("src/chatwidget/tests/review_mode.rs", 335, "tokio::test", "#[tokio::test]", "async fn review_restores_context_window_indicator() {");
  ("src/chatwidget/tests/review_mode.rs", 364, "tokio::test", "#[tokio::test]", "async fn failed_turn_completion_preserves_queued_review_start() {");
  ("src/chatwidget/tests/review_mode.rs", 402, "tokio::test", "#[tokio::test]", "async fn restore_thread_input_state_restores_pending_steers_without_downgrading_them() {");
  ("src/chatwidget/tests/review_mode.rs", 465, "tokio::test", "#[tokio::test]", "async fn identical_steer_receipts_only_acknowledge_the_matching_submission() {");
  ("src/chatwidget/tests/review_mode.rs", 491, "tokio::test", "#[tokio::test]", "async fn steer_enter_queues_while_plan_stream_is_active() {");
  ("src/chatwidget/tests/review_mode.rs", 518, "tokio::test", "#[tokio::test]", "async fn steer_enter_uses_pending_steers_while_turn_is_running_without_streaming() {");
  ("src/chatwidget/tests/review_mode.rs", 553, "tokio::test", "#[tokio::test]", "async fn steer_enter_uses_pending_steers_while_final_answer_stream_is_active() {");
  ("src/chatwidget/tests/review_mode.rs", 594, "tokio::test", "#[tokio::test]", "async fn failed_pending_steer_submit_does_not_add_pending_preview() {");
  ("src/chatwidget/tests/review_mode.rs", 613, "tokio::test", "#[tokio::test]", "async fn item_completed_only_pops_front_pending_steer() {");
  ("src/chatwidget/tests/review_mode.rs", 657, "tokio::test", "#[tokio::test(flavor = \"multi_thread\")]", "async fn item_completed_pops_pending_steer_with_local_image_and_text_elements() {");
  ("src/chatwidget/tests/review_mode.rs", 743, "tokio::test", "#[tokio::test]", "async fn steer_enter_during_final_stream_preserves_follow_up_prompts_in_order() {");
  ("src/chatwidget/tests/review_mode.rs", 828, "tokio::test", "#[tokio::test]", "async fn manual_interrupt_restores_pending_steers_to_composer() {");
  ("src/chatwidget/tests/review_mode.rs", 873, "tokio::test", "#[tokio::test]", "async fn esc_interrupt_sends_all_pending_steers_immediately_and_keeps_existing_draft() {");
  ("src/chatwidget/tests/review_mode.rs", 953, "tokio::test", "#[tokio::test]", "async fn interrupted_steer_precedes_queued_follow_ups_after_parking() {");
  ("src/chatwidget/tests/review_mode.rs", 990, "tokio::test", "#[tokio::test]", "async fn esc_with_pending_steers_overrides_agent_command_interrupt_behavior() {");
  ("src/chatwidget/tests/review_mode.rs", 1012, "tokio::test", "#[tokio::test]", "async fn manual_interrupt_restores_pending_steer_mention_bindings_to_composer() {");
  ("src/chatwidget/tests/review_mode.rs", 1056, "tokio::test", "#[tokio::test]", "async fn manual_interrupt_restores_pending_steers_before_queued_messages() {");
  ("src/chatwidget/tests/review_mode.rs", 1099, "tokio::test", "#[tokio::test]", "async fn live_interruption_during_reconnect_leaves_outage_queue_intact() {");
  ("src/chatwidget/tests/review_mode.rs", 1139, "tokio::test", "#[tokio::test]", "async fn ctrl_c_shutdown_works_with_caps_lock() {");
  ("src/chatwidget/tests/review_mode.rs", 1148, "tokio::test", "#[tokio::test]", "async fn ctrl_c_interrupts_without_arming_quit_when_double_press_disabled() {");
  ("src/chatwidget/tests/review_mode.rs", 1166, "tokio::test", "#[tokio::test]", "async fn ctrl_c_cleared_prompt_is_recoverable_via_history() {");
  ("src/chatwidget/tests/review_mode.rs", 1199, "tokio::test", "#[tokio::test]", "async fn review_popup_custom_prompt_action_sends_event() {");
  ("src/chatwidget/tests/review_mode.rs", 1225, "tokio::test", "#[tokio::test]", "async fn review_commit_picker_shows_subjects_without_timestamps() {");
  ("src/chatwidget/tests/review_mode.rs", 1287, "tokio::test", "#[tokio::test]", "async fn custom_prompt_submit_sends_review_op() {");
  ("src/chatwidget/tests/review_mode.rs", 1312, "tokio::test", "#[tokio::test]", "async fn custom_prompt_enter_empty_does_not_send() {");
  ("src/chatwidget/tests/review_mode.rs", 1326, "tokio::test", "#[tokio::test]", "async fn interrupt_exec_marks_failed_snapshot() {");
  ("src/chatwidget/tests/review_mode.rs", 1349, "tokio::test", "#[tokio::test]", "async fn interrupted_turn_error_message_snapshot() {");
  ("src/chatwidget/tests/review_mode.rs", 1377, "tokio::test", "#[tokio::test]", "async fn interrupted_turn_after_goal_budget_limited_uses_budget_message_snapshot() {");
  ("src/chatwidget/tests/review_mode.rs", 1447, "tokio::test", "#[tokio::test]", "async fn direct_budget_limited_turn_uses_budget_message_snapshot() {");
  ("src/chatwidget/tests/review_mode.rs", 1459, "tokio::test", "#[tokio::test]", "async fn budget_limited_turn_restores_queued_input_without_submitting() {");
  ("src/chatwidget/tests/review_mode.rs", 1479, "tokio::test", "#[tokio::test]", "async fn interrupted_turn_pending_steers_message_snapshot() {");
  ("src/chatwidget/tests/review_mode.rs", 1501, "tokio::test", "#[tokio::test]", "async fn last_steer_receipt_arrives_between_esc_and_interrupt() {");
  ("src/chatwidget/tests/review_mode.rs", 1524, "tokio::test", "#[tokio::test]", "async fn review_custom_prompt_escape_navigates_back_then_dismisses() {");
  ("src/chatwidget/tests/review_mode.rs", 1559, "tokio::test", "#[tokio::test]", "async fn review_branch_picker_escape_navigates_back_then_dismisses() {");
  ("src/chatwidget/tests/review_mode.rs", 1593, "tokio::test", "#[tokio::test]", "async fn enter_submits_steer_while_review_is_running() {");
  ("src/chatwidget/tests/review_mode.rs", 1633, "tokio::test", "#[tokio::test]", "async fn review_queues_user_messages_snapshot() {");
  ("src/chatwidget/tests/review_picker_tests.rs", 6, "tokio::test", "#[tokio::test]", "async fn review_picker_filtered_accept_and_cancel_preserve_parent_and_draft() {");
  ("src/chatwidget/tests/security_setup_tests.rs", 22, "tokio::test", "#[tokio::test]", "async fn security_setup_preserves_draft_action_and_dismissal_across_widgets() {");
  ("src/chatwidget/tests/security_setup_tests.rs", 68, "tokio::test", "#[tokio::test]", "async fn security_setup_dismissal_survives_usage_banner_replacement() {");
  ("src/chatwidget/tests/security_setup_tests.rs", 125, "tokio::test", "#[tokio::test]", "async fn security_setup_after_cutoff_wraps_in_narrow_terminal() {");
  ("src/chatwidget/tests/security_setup_tests.rs", 138, "tokio::test", "#[tokio::test]", "async fn security_setup_after_persona_grace_wraps_in_narrow_terminal() {");
  ("src/chatwidget/tests/security_setup_tests.rs", 151, "tokio::test", "#[tokio::test]", "async fn security_setup_respects_applicable_backend_banner() {");
  ("src/chatwidget/tests/session_model_selection_tests.rs", 5, "tokio::test", "#[tokio::test]", "async fn existing_thread_picker_saves_only_a_model_switch() {");
  ("src/chatwidget/tests/session_model_selection_tests.rs", 23, "tokio::test", "#[tokio::test]", "async fn session_model_selection_accepts_final_choices_without_saving() {");
  ("src/chatwidget/tests/session_model_selection_tests.rs", 28, "tokio::test", "#[tokio::test]", "async fn enter_on_an_alternate_provider_only_changes_the_session() {");
  ("src/chatwidget/tests/session_model_selection_tests.rs", 119, "tokio::test", "#[tokio::test]", "async fn session_model_selection_notifies_the_original_task_after_each_final_astra_choice() {");
  ("src/chatwidget/tests/session_model_selection_tests.rs", 169, "tokio::test", "#[tokio::test]", "async fn model_settings_only_command_accepts_the_current_hidden_model() {");
  ("src/chatwidget/tests/session_model_selection_tests.rs", 196, "tokio::test", "#[tokio::test]", "async fn model_speed_completion_and_submission_follow_the_target_model() {");
  ("src/chatwidget/tests/session_model_selection_tests.rs", 236, "tokio::test", "#[tokio::test]", "async fn session_model_selection_hides_conflicting_shortcut() {");
  ("src/chatwidget/tests/session_model_selection_tests.rs", 257, "tokio::test", "#[tokio::test]", "async fn unconfirmed_provider_switch_blocks_cached_choices_in_old_and_new_chats() {");
  ("src/chatwidget/tests/side.rs", 7, "tokio::test", "#[tokio::test]", "async fn suppressed_interrupted_turn_notice_skips_history_warning() {");
  ("src/chatwidget/tests/side.rs", 49, "tokio::test", "#[tokio::test]", "async fn slash_rename_is_rejected_for_side_threads() {");
  ("src/chatwidget/tests/side.rs", 60, "tokio::test", "#[tokio::test]", "async fn slash_rename_with_args_is_rejected_for_side_threads() {");
  ("src/chatwidget/tests/side.rs", 71, "tokio::test", "#[tokio::test]", "async fn slash_commands_without_side_flag_are_rejected_for_side_threads() {");
  ("src/chatwidget/tests/side.rs", 108, "tokio::test", "#[tokio::test]", "async fn slash_side_is_rejected_for_side_threads() {");
  ("src/chatwidget/tests/side.rs", 137, "tokio::test", "#[tokio::test]", "async fn side_aliases_are_rejected_during_review_mode() {");
  ("src/chatwidget/tests/side.rs", 168, "tokio::test", "#[tokio::test]", "async fn slash_btw_is_rejected_before_the_session_starts() {");
  ("src/chatwidget/tests/side.rs", 194, "tokio::test", "#[tokio::test]", "async fn submit_user_message_as_plain_user_turn_does_not_run_shell_commands() {");
  ("src/chatwidget/tests/side.rs", 220, "tokio::test", "#[tokio::test]", "async fn side_aliases_without_args_start_empty_side_conversations() {");
  ("src/chatwidget/tests/side.rs", 249, "tokio::test", "#[tokio::test]", "async fn side_aliases_request_forked_questions_while_task_running() {");
  ("src/chatwidget/tests/side.rs", 302, "tokio::test", "#[tokio::test]", "async fn side_context_label_preserves_status_line_snapshot() {");
  ("src/chatwidget/tests/side.rs", 325, "tokio::test", "#[tokio::test]", "async fn side_context_label_shows_parent_status_snapshot() {");
  ("src/chatwidget/tests/side.rs", 346, "tokio::test", "#[tokio::test]", "async fn side_context_label_shows_hidden_side_snapshot() {");
  ("src/chatwidget/tests/skills_summary_tests.rs", 1, "cfg", "#![cfg(test)]", "//! Snapshots change-count wording and silence when skill state is unchanged.");
  ("src/chatwidget/tests/skills_summary_tests.rs", 7, "tokio::test", "#[tokio::test]", "async fn manage_skills_summary_snapshot() {");
  ("src/chatwidget/tests/slash_commands.rs", 109, "tokio::test", "#[tokio::test]", "async fn service_tier_commands_and_saved_selection_respect_independent_speed_policy() {");
  ("src/chatwidget/tests/slash_commands.rs", 159, "tokio::test", "#[tokio::test]", "async fn service_tier_commands_lowercase_catalog_names() {");
  ("src/chatwidget/tests/slash_commands.rs", 188, "tokio::test", "#[tokio::test]", "async fn slash_compact_eagerly_queues_follow_up_before_turn_start() {");
  ("src/chatwidget/tests/slash_commands.rs", 216, "tokio::test", "#[tokio::test]", "async fn slash_recap_requests_generation_for_current_thread() {");
  ("src/chatwidget/tests/slash_commands.rs", 233, "tokio::test", "#[tokio::test]", "async fn queued_and_offline_dispatches_rank_the_next_slash_menu() {");
  ("src/chatwidget/tests/slash_commands.rs", 264, "tokio::test", "#[tokio::test]", "async fn queued_goal_keeps_the_menu_after_catalog_refresh() {");
  ("src/chatwidget/tests/slash_commands.rs", 288, "tokio::test", "#[tokio::test]", "async fn unavailable_queued_persistent_command_drains_next_prompt() {");
  ("src/chatwidget/tests/slash_commands.rs", 311, "tokio::test", "#[tokio::test]", "async fn queued_persistent_command_keeps_draft_images() {");
  ("src/chatwidget/tests/slash_commands.rs", 338, "tokio::test", "#[tokio::test]", "async fn queued_review_waits_for_its_picker_before_running_later_commands() {");
  ("src/chatwidget/tests/slash_commands.rs", 385, "tokio::test", "#[tokio::test]", "async fn queued_slash_compact_dispatches_after_active_turn() {");
  ("src/chatwidget/tests/slash_commands.rs", 416, "tokio::test", "#[tokio::test]", "async fn queued_slash_review_with_args_dispatches_after_active_turn() {");
  ("src/chatwidget/tests/slash_commands.rs", 437, "tokio::test", "#[tokio::test]", "async fn queued_slash_review_with_args_restores_for_edit() {");
  ("src/chatwidget/tests/slash_commands.rs", 452, "tokio::test", "#[tokio::test]", "async fn queued_bang_shell_dispatches_after_active_turn() {");
  ("src/chatwidget/tests/slash_commands.rs", 481, "tokio::test", "#[tokio::test]", "async fn queued_empty_bang_shell_reports_help_when_dequeued_and_drains_next_input() {");
  ("src/chatwidget/tests/slash_commands.rs", 518, "tokio::test", "#[tokio::test]", "async fn queued_bang_shell_waits_for_user_shell_completion_before_next_input() {");
  ("src/chatwidget/tests/slash_commands.rs", 612, "tokio::test", "#[tokio::test]", "async fn queued_slash_menu_cancel_drains_next_input() {");
  ("src/chatwidget/tests/slash_commands.rs", 628, "tokio::test", "#[tokio::test]", "async fn queued_settings_selection_applies_before_next_input() {");
  ("src/chatwidget/tests/slash_commands.rs", 681, "tokio::test", "#[tokio::test]", "async fn queued_bare_rename_drains_next_input_after_name_update() {");
  ("src/chatwidget/tests/slash_commands.rs", 732, "tokio::test", "#[tokio::test]", "async fn queued_inline_rename_does_not_drain_again_before_turn_started() {");
  ("src/chatwidget/tests/slash_commands.rs", 825, "tokio::test", "#[tokio::test]", "async fn queued_unknown_slash_reports_error_when_dequeued() {");
  ("src/chatwidget/tests/slash_commands.rs", 867, "tokio::test", "#[tokio::test]", "async fn ctrl_d_quits_without_prompt() {");
  ("src/chatwidget/tests/slash_commands.rs", 875, "tokio::test", "#[tokio::test]", "async fn ctrl_d_with_modal_open_does_not_quit() {");
  ("src/chatwidget/tests/slash_commands.rs", 885, "tokio::test", "#[tokio::test]", "async fn slash_init_does_not_depend_on_loaded_instruction_sources() {");
  ("src/chatwidget/tests/slash_commands.rs", 899, "tokio::test", "#[tokio::test]", "async fn bare_slash_command_is_available_from_local_recall_after_dispatch() {");
  ("src/chatwidget/tests/slash_commands.rs", 910, "tokio::test", "#[tokio::test]", "async fn inline_slash_command_is_available_from_local_recall_after_dispatch() {");
  ("src/chatwidget/tests/slash_commands.rs", 921, "tokio::test", "#[tokio::test]", "async fn goal_slash_command_with_extra_os_emits_set_goal_event() {");
  ("src/chatwidget/tests/slash_commands.rs", 948, "tokio::test", "#[tokio::test]", "async fn goal_slash_command_uses_plain_text_for_mentions() {");
  ("src/chatwidget/tests/slash_commands.rs", 975, "tokio::test", "#[tokio::test]", "async fn goal_slash_command_emits_attached_images() {");
  ("src/chatwidget/tests/slash_commands.rs", 1024, "tokio::test", "#[tokio::test]", "async fn persistent_commands_use_the_current_model_or_offer_only_eligible_models() {");
  ("src/chatwidget/tests/slash_commands.rs", 1088, "tokio::test", "#[tokio::test]", "async fn persistent_toggle_restores_supported_effort_and_goal_only_enables() {");
  ("src/chatwidget/tests/slash_commands.rs", 1127, "tokio::test", "#[tokio::test]", "async fn persistent_turn_footer_tracks_work_and_sleep() {");
  ("src/chatwidget/tests/slash_commands.rs", 1157, "tokio::test", "#[tokio::test]", "async fn blocked_model_selection_keeps_goal_creation() {");
  ("src/chatwidget/tests/slash_commands.rs", 1179, "tokio::test", "#[tokio::test]", "async fn persistent_catalog_rejects_saved_goal_objectives() {");
  ("src/chatwidget/tests/slash_commands.rs", 1198, "tokio::test", "#[tokio::test]", "async fn persistent_catalog_preserves_typed_goal_text() {");
  ("src/chatwidget/tests/slash_commands.rs", 1244, "tokio::test", "#[tokio::test]", "async fn bare_goal_slash_command_drains_pending_submission_state() {");
  ("src/chatwidget/tests/slash_commands.rs", 1279, "tokio::test", "#[tokio::test]", "async fn goal_control_slash_commands_emit_goal_events() {");
  ("src/chatwidget/tests/slash_commands.rs", 1335, "tokio::test", "#[tokio::test]", "async fn goal_control_slash_command_without_thread_shows_full_usage() {");
  ("src/chatwidget/tests/slash_commands.rs", 1350, "tokio::test", "#[tokio::test]", "async fn goal_edit_slash_command_opens_goal_editor() {");
  ("src/chatwidget/tests/slash_commands.rs", 1372, "tokio::test", "#[tokio::test]", "async fn queued_goal_slash_command_emits_set_goal_event_after_thread_starts() {");
  ("src/chatwidget/tests/slash_commands.rs", 1391, "tokio::test", "#[tokio::test]", "async fn persistent_goal_prompt_validates_paste_before_queueing() {");
  ("src/chatwidget/tests/slash_commands.rs", 1425, "tokio::test", "#[tokio::test]", "async fn queued_goal_slash_command_preserves_large_paste() {");
  ("src/chatwidget/tests/slash_commands.rs", 1450, "tokio::test", "#[tokio::test]", "async fn queued_goal_slash_command_restores_large_paste_for_edit() {");
  ("src/chatwidget/tests/slash_commands.rs", 1472, "tokio::test", "#[tokio::test]", "async fn interrupt_disambiguates_same_sized_goal_pastes() {");
  ("src/chatwidget/tests/slash_commands.rs", 1495, "tokio::test", "#[tokio::test]", "async fn queued_goal_slash_command_preserves_current_draft_metadata() {");
  ("src/chatwidget/tests/slash_commands.rs", 1533, "tokio::test", "#[tokio::test]", "async fn restored_queued_goal_slash_command_emits_set_goal_event() {");
  ("src/chatwidget/tests/slash_commands.rs", 1561, "test", "#[test]", "fn merged_history_record_preserves_raw_text_and_rebased_elements() {");
  ("src/chatwidget/tests/slash_commands.rs", 1602, "test", "#[test]", "fn merged_history_record_remaps_override_image_placeholders() {");
  ("src/chatwidget/tests/slash_commands.rs", 1675, "tokio::test", "#[tokio::test]", "async fn interrupted_merged_message_history_encodes_mentions_once() {");
  ("src/chatwidget/tests/slash_commands.rs", 1734, "tokio::test", "#[tokio::test]", "async fn slash_rename_prefills_existing_thread_name() {");
  ("src/chatwidget/tests/slash_commands.rs", 1752, "tokio::test", "#[tokio::test]", "async fn slash_rename_requests_and_prefills_an_editable_title_suggestion() {");
  ("src/chatwidget/tests/slash_commands.rs", 1789, "tokio::test", "#[tokio::test]", "async fn slash_rename_preserves_manual_edits_when_suggestion_arrives() {");
  ("src/chatwidget/tests/slash_commands.rs", 1824, "tokio::test", "#[tokio::test]", "async fn slash_rename_without_existing_thread_name_starts_empty() {");
  ("src/chatwidget/tests/slash_commands.rs", 1839, "tokio::test", "#[tokio::test]", "async fn usage_error_slash_command_is_available_from_local_recall() {");
  ("src/chatwidget/tests/slash_commands.rs", 1860, "tokio::test", "#[tokio::test]", "async fn signed_out_usage_command_reports_chatgpt_login_requirement() {");
  ("src/chatwidget/tests/slash_commands.rs", 1879, "tokio::test", "#[tokio::test]", "async fn signed_out_usage_command_with_args_reports_chatgpt_login_requirement() {");
  ("src/chatwidget/tests/slash_commands.rs", 1898, "tokio::test", "#[tokio::test]", "async fn usage_command_with_invalid_view_reports_usage_snapshot() {");
  ("src/chatwidget/tests/slash_commands.rs", 1914, "tokio::test", "#[tokio::test]", "async fn usage_views_open_the_requested_summary_mode() {");
  ("src/chatwidget/tests/slash_commands.rs", 1933, "tokio::test", "#[tokio::test]", "async fn usage_command_tracks_account_changes_in_the_open_picker() {");
  ("src/chatwidget/tests/slash_commands.rs", 1972, "tokio::test", "#[tokio::test]", "async fn usage_command_follows_the_active_provider_with_a_chatgpt_login() {");
  ("src/chatwidget/tests/slash_commands.rs", 2018, "tokio::test", "#[tokio::test]", "async fn usage_command_on_a_chatgpt_gateway_opens_account_analytics_without_resets() {");
  ("src/chatwidget/tests/slash_commands.rs", 2082, "tokio::test", "#[tokio::test]", "async fn usage_command_on_a_gateway_without_login_suggests_status() {");
  ("src/chatwidget/tests/slash_commands.rs", 2099, "tokio::test", "#[tokio::test]", "async fn unrecognized_slash_command_is_not_added_to_local_recall() {");
  ("src/chatwidget/tests/slash_commands.rs", 2119, "tokio::test", "#[tokio::test]", "async fn unavailable_slash_command_is_available_from_local_recall() {");
  ("src/chatwidget/tests/slash_commands.rs", 2151, "tokio::test", "#[tokio::test]", "async fn no_op_stub_slash_command_is_available_from_local_recall() {");
  ("src/chatwidget/tests/slash_commands.rs", 2170, "tokio::test", "#[tokio::test]", "async fn slash_exit_aliases_request_exit() {");
  ("src/chatwidget/tests/slash_commands.rs", 2179, "tokio::test", "#[tokio::test]", "async fn slash_logout_requests_app_server_logout() {");
  ("src/chatwidget/tests/slash_commands.rs", 2188, "tokio::test", "#[tokio::test]", "async fn slash_copy_state_tracks_turn_complete_final_reply() {");
  ("src/chatwidget/tests/slash_commands.rs", 2200, "tokio::test", "#[tokio::test]", "async fn slash_copy_picker_uses_completed_commentary_during_active_turn() {");
  ("src/chatwidget/tests/slash_commands.rs", 2239, "tokio::test", "#[tokio::test]", "async fn slash_copy_state_tracks_plan_item_completion() {");
  ("src/chatwidget/tests/slash_commands.rs", 2298, "tokio::test", "#[tokio::test]", "async fn slash_copy_picker_preserves_completed_source_whitespace_and_hides_directives() {");
  ("src/chatwidget/tests/slash_commands.rs", 2352, "tokio::test", "#[tokio::test]", "async fn slash_copy_picker_defers_queued_input_until_selection_or_cancellation_settles() {");
  ("src/chatwidget/tests/slash_commands.rs", 2409, "tokio::test", "#[tokio::test]", "async fn slash_copy_picker_previews_whole_response_code_blocks_and_blockquotes() {");
  ("src/chatwidget/tests/slash_commands.rs", 2436, "tokio::test", "#[tokio::test]", "async fn status_copies_the_open_report_from_any_tab() {");
  ("src/chatwidget/tests/slash_commands.rs", 2476, "tokio::test", "#[tokio::test]", "async fn status_copies_a_wrapped_directory_in_full() {");
  ("src/chatwidget/tests/slash_commands.rs", 2491, "tokio::test", "#[tokio::test]", "async fn slash_copy_after_dismissing_status_targets_the_conversation() {");
  ("src/chatwidget/tests/slash_commands.rs", 2509, "tokio::test", "#[tokio::test]", "async fn slash_copy_status_yields_to_queued_commands_after_queued_status() {");
  ("src/chatwidget/tests/slash_commands.rs", 2532, "tokio::test", "#[tokio::test]", "async fn slash_copy_picker_waits_for_submission_after_typing_or_autocomplete() {");
  ("src/chatwidget/tests/slash_commands.rs", 2569, "tokio::test", "#[tokio::test]", "async fn slash_copy_picker_waits_for_submission_after_paste() {");
  ("src/chatwidget/tests/slash_commands.rs", 2589, "tokio::test", "#[tokio::test]", "async fn slash_copy_picker_numeric_shortcuts_copy_whole_response_and_exact_code() {");
  ("src/chatwidget/tests/slash_commands.rs", 2614, "tokio::test", "#[tokio::test]", "async fn slash_copy_picker_renders_only_whole_responses_as_markdown() {");
  ("src/chatwidget/tests/slash_commands.rs", 2647, "tokio::test", "#[tokio::test]", "async fn slash_copy_picker_preserves_nested_blockquote_markdown_and_code() {");
  ("src/chatwidget/tests/slash_commands.rs", 2672, "tokio::test", "#[tokio::test]", "async fn slash_copy_picker_supports_arrow_navigation_enter_and_scrolling() {");
  ("src/chatwidget/tests/slash_commands.rs", 2699, "tokio::test", "#[tokio::test]", "async fn slash_copy_picker_escape_dismisses_without_copying() {");
  ("src/chatwidget/tests/slash_commands.rs", 2714, "tokio::test", "#[tokio::test]", "async fn slash_copy_picker_remains_available_from_parent_owned_threads() {");
  ("src/chatwidget/tests/slash_commands.rs", 2740, "tokio::test", "#[tokio::test]", "async fn slash_daybreak_offers_an_application_when_unavailable() {");
  ("src/chatwidget/tests/slash_commands.rs", 2745, "tokio::test", "#[tokio::test]", "async fn slash_daybreak_custom_provider_requires_capability() {");
  ("src/chatwidget/tests/slash_commands.rs", 2923, "tokio::test", "#[tokio::test]", "async fn slash_copy_reports_when_no_agent_response_exists() {");
  ("src/chatwidget/tests/slash_commands.rs", 2940, "tokio::test", "#[tokio::test]", "async fn slash_export_during_turn_offers_a_snapshot() {");
  ("src/chatwidget/tests/slash_commands.rs", 2963, "tokio::test", "#[tokio::test]", "async fn slash_export_opens_destination_picker() {");
  ("src/chatwidget/tests/slash_commands.rs", 2997, "tokio::test", "#[tokio::test]", "async fn copy_action_reports_when_no_agent_response_exists() {");
  ("src/chatwidget/tests/slash_commands.rs", 3013, "tokio::test", "#[tokio::test]", "async fn settings_menus_open_and_close_during_a_turn() {");
  ("src/chatwidget/tests/slash_commands.rs", 3014, "serial", "#[serial]", "async fn settings_menus_open_and_close_during_a_turn() {");
  ("src/chatwidget/tests/slash_commands.rs", 3039, "tokio::test", "#[tokio::test]", "async fn slash_keymap_offers_change_host_only_with_an_alternate_backend() {");
  ("src/chatwidget/tests/slash_commands.rs", 3065, "tokio::test", "#[tokio::test]", "async fn keymap_capture_can_capture_current_copy_shortcut() {");
  ("src/chatwidget/tests/slash_commands.rs", 3098, "tokio::test", "#[tokio::test]", "async fn slash_keymap_capture_can_capture_app_shortcuts() {");
  ("src/chatwidget/tests/slash_commands.rs", 3130, "tokio::test", "#[tokio::test]", "async fn slash_keymap_debug_opens_keypress_inspector() {");
  ("src/chatwidget/tests/slash_commands.rs", 3160, "tokio::test", "#[tokio::test]", "async fn slash_keymap_debug_can_inspect_app_shortcuts() {");
  ("src/chatwidget/tests/slash_commands.rs", 3187, "tokio::test", "#[tokio::test]", "async fn slash_rc_arguments_direct_user_to_menu() {");
  ("src/chatwidget/tests/slash_commands.rs", 3198, "tokio::test", "#[tokio::test]", "async fn slash_keymap_invalid_args_show_usage() {");
  ("src/chatwidget/tests/slash_commands.rs", 3218, "tokio::test", "#[tokio::test]", "async fn copy_shortcut_can_be_remapped() {");
  ("src/chatwidget/tests/slash_commands.rs", 3294, "tokio::test", "#[tokio::test]", "async fn legacy_image_paste_ignores_buffered_press_until_other_input() {");
  ("src/chatwidget/tests/slash_commands.rs", 3329, "tokio::test", "#[tokio::test]", "async fn copy_shortcut_submits_markdown_and_reports_completion_once() {");
  ("src/chatwidget/tests/slash_commands.rs", 3361, "tokio::test", "#[tokio::test]", "async fn slash_copy_state_is_preserved_during_running_task() {");
  ("src/chatwidget/tests/slash_commands.rs", 3374, "tokio::test", "#[tokio::test]", "async fn slash_copy_uses_agent_message_item_when_turn_complete_omits_final_text() {");
  ("src/chatwidget/tests/slash_commands.rs", 3399, "tokio::test", "#[tokio::test]", "async fn agent_turn_complete_notification_does_not_reuse_stale_copy_source() {");
  ("src/chatwidget/tests/slash_commands.rs", 3414, "tokio::test", "#[tokio::test]", "async fn active_goal_without_follow_up_suppresses_agent_turn_complete_notification() {");
  ("src/chatwidget/tests/slash_commands.rs", 3443, "tokio::test", "#[tokio::test]", "async fn queued_follow_up_suppresses_agent_turn_complete_notification() {");
  ("src/chatwidget/tests/slash_commands.rs", 3457, "tokio::test", "#[tokio::test]", "async fn queued_menu_slash_keeps_agent_turn_complete_notification() {");
  ("src/chatwidget/tests/slash_commands.rs", 3474, "tokio::test", "#[tokio::test]", "async fn slash_stop_submits_background_terminal_cleanup() {");
  ("src/chatwidget/tests/slash_commands.rs", 3490, "tokio::test", "#[tokio::test]", "async fn slash_clear_requests_ui_clear_when_idle() {");
  ("src/chatwidget/tests/slash_commands.rs", 3499, "tokio::test", "#[tokio::test]", "async fn session_commands_can_leave_a_running_thread_but_preserve_pending_input() {");
  ("src/chatwidget/tests/slash_commands.rs", 3524, "tokio::test", "#[tokio::test]", "async fn slash_new_with_name_requests_named_session() {");
  ("src/chatwidget/tests/slash_commands.rs", 3542, "tokio::test", "#[tokio::test]", "async fn slash_clear_with_name_requests_named_session() {");
  ("src/chatwidget/tests/slash_commands.rs", 3562, "tokio::test", "#[tokio::test]", "async fn slash_clear_after_ctrl_c_keeps_stashed_draft_recallable() {");
  ("src/chatwidget/tests/slash_commands.rs", 3595, "tokio::test", "#[tokio::test]", "async fn bare_plan_and_init_wait_for_a_separate_turn_and_keep_draft_images() {");
  ("src/chatwidget/tests/slash_commands.rs", 3615, "tokio::test", "#[tokio::test]", "async fn interrupted_commands_keep_the_following_draft_separate() {");
  ("src/chatwidget/tests/slash_commands.rs", 3642, "tokio::test", "#[tokio::test]", "async fn running_session_actions_require_explicit_confirmation() {");
  ("src/chatwidget/tests/slash_commands.rs", 3668, "tokio::test", "#[tokio::test]", "async fn slash_archive_cancellation_keeps_task_running() {");
  ("src/chatwidget/tests/slash_commands.rs", 3698, "tokio::test", "#[tokio::test]", "async fn slash_memory_maintenance_reports_stubbed_feature() {");
  ("src/chatwidget/tests/slash_commands.rs", 3720, "tokio::test", "#[tokio::test]", "async fn slash_mcp_requests_inventory_via_app_server() {");
  ("src/chatwidget/tests/slash_commands.rs", 3739, "tokio::test", "#[tokio::test]", "async fn slash_mcp_verbose_requests_full_inventory_via_app_server() {");
  ("src/chatwidget/tests/slash_commands.rs", 3759, "tokio::test", "#[tokio::test]", "async fn slash_mcp_login_targets_the_active_thread() {");
  ("src/chatwidget/tests/slash_commands.rs", 3803, "tokio::test", "#[tokio::test]", "async fn slash_mcp_login_tab_preserves_collapsed_paste() {");
  ("src/chatwidget/tests/slash_commands.rs", 3832, "tokio::test", "#[tokio::test]", "async fn slash_mcp_invalid_args_show_usage() {");
  ("src/chatwidget/tests/slash_commands.rs", 3852, "tokio::test", "#[tokio::test]", "async fn slash_memories_opens_memory_menu() {");
  ("src/chatwidget/tests/slash_commands.rs", 3865, "tokio::test", "#[tokio::test]", "async fn slash_resume_opens_picker_while_mcp_startup_is_running() {");
  ("src/chatwidget/tests/slash_commands.rs", 3880, "tokio::test", "#[tokio::test]", "async fn slash_import_opens_claude_code_import_picker() {");
  ("src/chatwidget/tests/slash_commands.rs", 3892, "tokio::test", "#[tokio::test]", "async fn slash_archive_confirmation_requests_current_thread_archive() {");
  ("src/chatwidget/tests/slash_commands.rs", 3924, "tokio::test", "#[tokio::test]", "async fn slash_delete_confirmation_requests_current_thread_delete() {");
  ("src/chatwidget/tests/slash_commands.rs", 3937, "tokio::test", "#[tokio::test]", "async fn slash_resume_with_arg_requests_named_session_while_mcp_startup_is_running() {");
  ("src/chatwidget/tests/slash_commands.rs", 3957, "tokio::test", "#[tokio::test]", "async fn disabling_pets_hides_the_command_and_blocks_typed_and_queued_aliases() {");
  ("src/chatwidget/tests/slash_commands.rs", 3992, "tokio::test", "#[tokio::test]", "async fn slash_pets_opens_picker() {");
  ("src/chatwidget/tests/slash_commands.rs", 3993, "serial", "#[serial]", "async fn slash_pets_opens_picker() {");
  ("src/chatwidget/tests/slash_commands.rs", 4008, "tokio::test", "#[tokio::test]", "async fn slash_pets_with_arg_selects_named_pet() {");
  ("src/chatwidget/tests/slash_commands.rs", 4009, "serial", "#[serial]", "async fn slash_pets_with_arg_selects_named_pet() {");
  ("src/chatwidget/tests/slash_commands.rs", 4037, "tokio::test", "#[tokio::test]", "async fn slash_pet_disable_aliases_work_on_unsupported_terminal() {");
  ("src/chatwidget/tests/slash_commands.rs", 4038, "serial", "#[serial]", "async fn slash_pet_disable_aliases_work_on_unsupported_terminal() {");
  ("src/chatwidget/tests/slash_commands.rs", 4054, "tokio::test", "#[tokio::test]", "async fn slash_pets_in_tmux_shows_notice_and_preserves_draft() {");
  ("src/chatwidget/tests/slash_commands.rs", 4055, "serial", "#[serial]", "async fn slash_pets_in_tmux_shows_notice_and_preserves_draft() {");
  ("src/chatwidget/tests/slash_commands.rs", 4083, "tokio::test", "#[tokio::test]", "async fn slash_pets_with_arg_on_unsupported_terminal_shows_notice_without_selection() {");
  ("src/chatwidget/tests/slash_commands.rs", 4084, "serial", "#[serial]", "async fn slash_pets_with_arg_on_unsupported_terminal_shows_notice_without_selection() {");
  ("src/chatwidget/tests/slash_commands.rs", 4114, "tokio::test", "#[tokio::test]", "async fn slash_pets_on_unsupported_terminal_shows_terminal_warning() {");
  ("src/chatwidget/tests/slash_commands.rs", 4115, "serial", "#[serial]", "async fn slash_pets_on_unsupported_terminal_shows_terminal_warning() {");
  ("src/chatwidget/tests/slash_commands.rs", 4137, "tokio::test", "#[tokio::test]", "async fn slash_pets_on_old_iterm2_shows_upgrade_warning() {");
  ("src/chatwidget/tests/slash_commands.rs", 4138, "serial", "#[serial]", "async fn slash_pets_on_old_iterm2_shows_upgrade_warning() {");
  ("src/chatwidget/tests/slash_commands.rs", 4157, "tokio::test", "#[tokio::test]", "async fn slash_fork_requests_current_fork() {");
  ("src/chatwidget/tests/slash_commands.rs", 4169, "tokio::test", "#[tokio::test]", "async fn slash_fork_with_name_requests_named_fork() {");
  ("src/chatwidget/tests/slash_commands.rs", 4189, "tokio::test", "#[tokio::test]", "async fn slash_app_requests_desktop_handoff() {");
  ("src/chatwidget/tests/slash_commands.rs", 4205, "tokio::test", "#[tokio::test]", "async fn slash_app_without_thread_id_shows_starting_error() {");
  ("src/chatwidget/tests/slash_commands.rs", 4219, "tokio::test", "#[tokio::test]", "async fn slash_pwd_and_cwd_alias_display_current_working_directory_from_composer() {");
  ("src/chatwidget/tests/slash_commands.rs", 4245, "tokio::test", "#[tokio::test]", "async fn slash_cd_changes_current_session_after_replay_and_defaults_to_home() {");
  ("src/chatwidget/tests/slash_commands.rs", 4276, "tokio::test", "#[tokio::test]", "async fn rejected_queued_cd_drains_following_input() {");
  ("src/chatwidget/tests/slash_commands.rs", 4291, "tokio::test", "#[tokio::test]", "async fn slash_cd_rejects_pending_input_and_unsupported_session_ownership() {");
  ("src/chatwidget/tests/slash_commands.rs", 4342, "tokio::test", "#[tokio::test]", "async fn slash_rollout_displays_current_path() {");
  ("src/chatwidget/tests/slash_commands.rs", 4359, "tokio::test", "#[tokio::test]", "async fn slash_rollout_handles_missing_path() {");
  ("src/chatwidget/tests/slash_commands.rs", 4378, "tokio::test", "#[tokio::test]", "async fn fast_slash_command_updates_and_persists_local_service_tier() {");
  ("src/chatwidget/tests/slash_commands.rs", 4412, "tokio::test", "#[tokio::test]", "async fn fast_keybinding_toggle_uses_same_events_as_fast_slash_command() {");
  ("src/chatwidget/tests/slash_commands.rs", 4445, "tokio::test", "#[tokio::test]", "async fn fast_keybinding_toggle_requires_feature_and_idle_surface() {");
  ("src/chatwidget/tests/slash_commands.rs", 4460, "tokio::test", "#[tokio::test]", "async fn user_turn_carries_service_tier_after_fast_toggle() {");
  ("src/chatwidget/tests/slash_commands.rs", 4485, "tokio::test", "#[tokio::test]", "async fn user_turn_preserves_flex_without_catalog_support() {");
  ("src/chatwidget/tests/slash_commands.rs", 4518, "tokio::test", "#[tokio::test]", "async fn model_switch_recomputes_catalog_default_service_tier() {");
  ("src/chatwidget/tests/slash_commands.rs", 4559, "tokio::test", "#[tokio::test]", "async fn queued_fast_slash_applies_before_next_queued_message() {");
  ("src/chatwidget/tests/slash_commands.rs", 4601, "tokio::test", "#[tokio::test]", "async fn user_turn_sends_standard_override_after_fast_is_turned_off() {");
  ("src/chatwidget/tests/slash_commands.rs", 4647, "tokio::test", "#[tokio::test]", "async fn raw_slash_command_toggles_and_accepts_on_off_args() {");
  ("src/chatwidget/tests/slash_commands.rs", 4679, "tokio::test", "#[tokio::test]", "async fn raw_slash_command_reports_usage_for_invalid_arg() {");
  ("src/chatwidget/tests/slash_commands.rs", 4698, "tokio::test", "#[tokio::test]", "async fn compact_queues_user_messages_snapshot() {");
  ("src/chatwidget/tests/slash_commands.rs", 4731, "tokio::test", "#[tokio::test]", "async fn transcript_copy_feedback_stays_in_the_footer_without_history_or_interrupts() {");
  ("src/chatwidget/tests/slash_commands.rs", 4762, "tokio::test", "#[tokio::test]", "async fn owned_copy_guard_defers_queued_input_until_released() {");
  ("src/chatwidget/tests/sparkle_submission_tests.rs", 10, "tokio::test", "#[tokio::test]", "async fn ordinary_and_prepared_image_submissions_consume_the_sparkle_before_rendering() {");
  ("src/chatwidget/tests/startup_submission_tests.rs", 6, "tokio::test", "#[tokio::test]", "async fn host_switch_snapshot_preserves_buffered_typing() {");
  ("src/chatwidget/tests/startup_submission_tests.rs", 22, "tokio::test", "#[tokio::test]", "async fn initial_prompt_recall_precedes_cross_session_history() {");
  ("src/chatwidget/tests/startup_submission_tests.rs", 107, "tokio::test", "#[tokio::test]", "async fn initial_prompt_image_preparation_preserves_recall_metadata() {");
  ("src/chatwidget/tests/startup_submission_tests.rs", 206, "tokio::test", "#[tokio::test]", "async fn initial_prompt_queued_before_session_is_recalled_once_after_dispatch() {");
  ("src/chatwidget/tests/startup_submission_tests.rs", 233, "tokio::test", "#[tokio::test]", "async fn rejected_initial_prompt_is_not_recorded_in_recall_history() {");
  ("src/chatwidget/tests/startup_submission_tests.rs", 254, "tokio::test", "#[tokio::test]", "async fn startup_submission_waits_for_session_and_sends_exactly_once() {");
  ("src/chatwidget/tests/startup_submission_tests.rs", 290, "tokio::test", "#[tokio::test]", "async fn startup_submission_escape_restores_editing_without_submitting() {");
  ("src/chatwidget/tests/startup_submission_tests.rs", 323, "tokio::test", "#[tokio::test]", "async fn startup_submission_waits_for_protected_view_and_preserves_paste_provenance() {");
  ("src/chatwidget/tests/startup_submission_tests.rs", 369, "tokio::test", "#[tokio::test]", "async fn startup_submission_edit_or_disconnect_cancels_without_losing_draft() {");
  ("src/chatwidget/tests/startup_submission_tests.rs", 410, "tokio::test", "#[tokio::test]", "async fn startup_submission_does_not_confirm_merged_destination_text() {");
  ("src/chatwidget/tests/startup_submission_tests.rs", 427, "tokio::test", "#[tokio::test]", "async fn voice_shortcut_cancels_startup_submission_before_app_dispatch() -> color_eyre::Result<()> {");
  ("src/chatwidget/tests/startup_submission_tests.rs", 458, "tokio::test", "#[tokio::test]", "async fn connecting_task_steers_once_after_admission() {");
  ("src/chatwidget/tests/startup_submission_tests.rs", 479, "tokio::test", "#[tokio::test]", "async fn cloud_pending_submission_waits_for_destination_and_protected_input_once() {");
  ("src/chatwidget/tests/status_and_layout.rs", 16, "tokio::test", "#[tokio::test]", "async fn finalized_voice_transcript_renders_beside_the_streamed_cell() {");
  ("src/chatwidget/tests/status_and_layout.rs", 61, "tokio::test", "#[tokio::test]", "async fn token_count_none_resets_context_indicator() {");
  ("src/chatwidget/tests/status_and_layout.rs", 78, "tokio::test", "#[tokio::test]", "async fn resumed_session_hides_unknown_token_usage_until_an_update_arrives() {");
  ("src/chatwidget/tests/status_and_layout.rs", 124, "tokio::test", "#[tokio::test]", "async fn app_server_cyber_policy_error_renders_dedicated_notice() {");
  ("src/chatwidget/tests/status_and_layout.rs", 143, "tokio::test", "#[tokio::test]", "async fn daybreak_refusal_offers_enable_for_the_next_turn() {");
  ("src/chatwidget/tests/status_and_layout.rs", 437, "tokio::test", "#[tokio::test]", "async fn app_server_model_verification_renders_warning() {");
  ("src/chatwidget/tests/status_and_layout.rs", 455, "tokio::test", "#[tokio::test]", "async fn context_indicator_shows_used_tokens_when_window_unknown() {");
  ("src/chatwidget/tests/status_and_layout.rs", 506, "tokio::test", "#[tokio::test]", "async fn token_usage_update_uses_runtime_context_window() {");
  ("src/chatwidget/tests/status_and_layout.rs", 543, "tokio::test", "#[tokio::test]", "async fn status_line_git_summary_items_render_values() {");
  ("src/chatwidget/tests/status_and_layout.rs", 567, "tokio::test", "#[tokio::test]", "async fn raw_output_status_line_value_only_shows_when_enabled() {");
  ("src/chatwidget/tests/status_and_layout.rs", 584, "tokio::test", "#[tokio::test]", "async fn status_line_branch_changes_render_no_changes() {");
  ("src/chatwidget/tests/status_and_layout.rs", 601, "tokio::test", "#[tokio::test]", "async fn stale_status_line_git_summary_update_is_ignored() {");
  ("src/chatwidget/tests/status_and_layout.rs", 673, "tokio::test", "#[tokio::test]", "async fn raw_output_mode_can_change_without_inserting_notice() {");
  ("src/chatwidget/tests/status_and_layout.rs", 696, "tokio::test", "#[tokio::test]", "async fn flush_answer_stream_keeps_default_reflow_for_plain_text_tail() {");
  ("src/chatwidget/tests/status_and_layout.rs", 744, "tokio::test", "#[tokio::test]", "async fn flush_answer_stream_requests_scrollback_reflow_for_tables() {");
  ("src/chatwidget/tests/status_and_layout.rs", 815, "tokio::test", "#[tokio::test]", "async fn completed_plan_table_tail_skips_provisional_history_insert() {");
  ("src/chatwidget/tests/status_and_layout.rs", 903, "tokio::test", "#[tokio::test]", "async fn managed_pets_requirement_prevents_loading_a_saved_pet() {");
  ("src/chatwidget/tests/status_and_layout.rs", 926, "tokio::test", "#[tokio::test]", "async fn configured_pet_load_is_deferred_until_after_construction() {");
  ("src/chatwidget/tests/status_and_layout.rs", 927, "cfg_attr", "#[cfg_attr(target_os = \"windows\", ignore = \"disabled on windows\")]", "async fn configured_pet_load_is_deferred_until_after_construction() {");
  ("src/chatwidget/tests/status_and_layout.rs", 946, "tokio::test", "#[tokio::test]", "async fn rate_limit_source_requires_account_auth_or_an_attached_gateway() {");
  ("src/chatwidget/tests/status_and_layout.rs", 995, "tokio::test", "#[tokio::test]", "async fn rate_limit_warnings_emit_thresholds() {");
  ("src/chatwidget/tests/status_and_layout.rs", 1020, "tokio::test", "#[tokio::test]", "async fn rate_limit_usage_warnings_early_threshold_is_scoped_and_deduplicated() {");
  ("src/chatwidget/tests/status_and_layout.rs", 1066, "tokio::test", "#[tokio::test]", "async fn test_rate_limit_warnings_monthly() {");
  ("src/chatwidget/tests/status_and_layout.rs", 1087, "test", "#[test]", "fn rate_limit_duration_labels_only_render_supported_windows() {");
  ("src/chatwidget/tests/status_and_layout.rs", 1097, "tokio::test", "#[tokio::test]", "async fn test_rate_limit_warnings_use_generic_fallback_labels() {");
  ("src/chatwidget/tests/status_and_layout.rs", 1116, "tokio::test", "#[tokio::test]", "async fn test_rate_limit_warnings_use_secondary_fallback_for_unsupported_window() {");
  ("src/chatwidget/tests/status_and_layout.rs", 1134, "tokio::test", "#[tokio::test]", "async fn status_line_uses_secondary_fallback_for_unsupported_window() {");
  ("src/chatwidget/tests/status_and_layout.rs", 1161, "tokio::test", "#[tokio::test]", "async fn status_line_legacy_limit_items_prefer_matching_windows() {");
  ("src/chatwidget/tests/status_and_layout.rs", 1196, "tokio::test", "#[tokio::test]", "async fn status_line_shows_secondary_non_weekly_when_primary_is_weekly() {");
  ("src/chatwidget/tests/status_and_layout.rs", 1231, "tokio::test", "#[tokio::test]", "async fn status_line_five_hour_item_omits_weekly_only_limit() {");
  ("src/chatwidget/tests/status_and_layout.rs", 1262, "tokio::test", "#[tokio::test]", "async fn status_line_single_monthly_primary_omits_weekly_limit_item() {");
  ("src/chatwidget/tests/status_and_layout.rs", 1293, "tokio::test", "#[tokio::test]", "async fn status_line_secondary_only_non_weekly_limit_omits_primary_limit_item() {");
  ("src/chatwidget/tests/status_and_layout.rs", 1324, "tokio::test", "#[tokio::test]", "async fn rate_limit_snapshot_keeps_prior_credits_when_missing_from_headers() {");
  ("src/chatwidget/tests/status_and_layout.rs", 1389, "tokio::test", "#[tokio::test]", "async fn rolling_rate_limit_snapshot_preserves_prior_individual_limit() {");
  ("src/chatwidget/tests/status_and_layout.rs", 1423, "tokio::test", "#[tokio::test]", "async fn rate_limit_snapshot_updates_and_retains_plan_type() {");
  ("src/chatwidget/tests/status_and_layout.rs", 1498, "tokio::test", "#[tokio::test]", "async fn rate_limit_snapshots_keep_separate_entries_per_limit_id() {");
  ("src/chatwidget/tests/status_and_layout.rs", 1576, "tokio::test", "#[tokio::test]", "async fn rate_limit_switch_prompt_skips_when_on_lower_cost_model() {");
  ("src/chatwidget/tests/status_and_layout.rs", 1589, "tokio::test", "#[tokio::test]", "async fn hidden_usage_limit_warnings_skip_history_footer_and_model_switch() {");
  ("src/chatwidget/tests/status_and_layout.rs", 1604, "tokio::test", "#[tokio::test]", "async fn hidden_usage_limit_warnings_keep_tracking_monthly_usage() {");
  ("src/chatwidget/tests/status_and_layout.rs", 1626, "tokio::test", "#[tokio::test]", "async fn provider_monthly_spend_warns_once_per_threshold_and_refreshes_the_notice() {");
  ("src/chatwidget/tests/status_and_layout.rs", 1735, "tokio::test", "#[tokio::test]", "async fn custom_provider_warns_from_turn_without_rate_limit_switch_prompt() {");
  ("src/chatwidget/tests/status_and_layout.rs", 1783, "tokio::test", "#[tokio::test]", "async fn rate_limit_switch_prompt_skips_non_codex_limit() {");
  ("src/chatwidget/tests/status_and_layout.rs", 1811, "tokio::test", "#[tokio::test]", "async fn rate_limit_usage_warnings_follow_workspace_credit_flags() {");
  ("src/chatwidget/tests/status_and_layout.rs", 1890, "tokio::test", "#[tokio::test]", "async fn rate_limit_usage_warnings_show_when_authoritative_snapshot_clears_credits() {");
  ("src/chatwidget/tests/status_and_layout.rs", 1915, "tokio::test", "#[tokio::test]", "async fn rate_limit_switch_prompt_clears_pending_when_workspace_credits_become_usable() {");
  ("src/chatwidget/tests/status_and_layout.rs", 1940, "tokio::test", "#[tokio::test]", "async fn rate_limit_switch_prompt_clears_when_account_usage_recovers() {");
  ("src/chatwidget/tests/status_and_layout.rs", 1975, "tokio::test", "#[tokio::test]", "async fn rate_limit_recovery_prompt_can_be_dismissed_manually() {");
  ("src/chatwidget/tests/status_and_layout.rs", 1988, "tokio::test", "#[tokio::test]", "async fn rate_limit_switch_prompt_dismisses_shown_when_workspace_credits_become_usable() {");
  ("src/chatwidget/tests/status_and_layout.rs", 2026, "tokio::test", "#[tokio::test]", "async fn rate_limit_usage_warnings_preserve_workspace_limit_for_sparse_snapshots() {");
  ("src/chatwidget/tests/status_and_layout.rs", 2059, "tokio::test", "#[tokio::test]", "async fn rate_limit_usage_warnings_keep_workspace_limit_after_rolling_credits() {");
  ("src/chatwidget/tests/status_and_layout.rs", 2131, "tokio::test", "#[tokio::test]", "async fn rate_limit_usage_warnings_keep_explicit_rolling_workspace_limit() {");
  ("src/chatwidget/tests/status_and_layout.rs", 2169, "tokio::test", "#[tokio::test]", "async fn rate_limit_usage_warnings_keep_newly_reached_workspace_limit() {");
  ("src/chatwidget/tests/status_and_layout.rs", 2217, "tokio::test", "#[tokio::test]", "async fn rate_limit_usage_warnings_preserve_and_clear_spend_control_state() {");
  ("src/chatwidget/tests/status_and_layout.rs", 2281, "tokio::test", "#[tokio::test]", "async fn rolling_credits_preserve_depleted_workspace_error_routing() {");
  ("src/chatwidget/tests/status_and_layout.rs", 2321, "tokio::test", "#[tokio::test]", "async fn rate_limit_usage_warnings_clear_workspace_limit_from_authoritative_snapshot() {");
  ("src/chatwidget/tests/status_and_layout.rs", 2356, "tokio::test", "#[tokio::test]", "async fn rate_limit_switch_prompt_shows_once_per_session() {");
  ("src/chatwidget/tests/status_and_layout.rs", 2379, "tokio::test", "#[tokio::test]", "async fn account_update_clears_derived_usage_limit_state_and_prompt() {");
  ("src/chatwidget/tests/status_and_layout.rs", 2415, "tokio::test", "#[tokio::test]", "async fn rate_limit_switch_prompt_respects_hidden_notice() {");
  ("src/chatwidget/tests/status_and_layout.rs", 2429, "tokio::test", "#[tokio::test]", "async fn rate_limit_switch_prompt_defers_until_task_complete() {");
  ("src/chatwidget/tests/status_and_layout.rs", 2449, "tokio::test", "#[tokio::test]", "async fn rate_limit_switch_prompt_popup_snapshot() {");
  ("src/chatwidget/tests/status_and_layout.rs", 2461, "tokio::test", "#[tokio::test]", "async fn workspace_member_credits_depleted_prompts_and_sends_credits() {");
  ("src/chatwidget/tests/status_and_layout.rs", 2480, "tokio::test", "#[tokio::test]", "async fn workspace_member_usage_limit_prompts_and_sends_usage_limit() {");
  ("src/chatwidget/tests/status_and_layout.rs", 2500, "tokio::test", "#[tokio::test]", "async fn sparse_rate_limit_snapshot_preserves_member_limit_type_for_error_prompt() {");
  ("src/chatwidget/tests/status_and_layout.rs", 2527, "tokio::test", "#[tokio::test]", "async fn usage_limit_error_remaps_stale_member_credits_state_to_usage_limit_prompt() {");
  ("src/chatwidget/tests/status_and_layout.rs", 2549, "tokio::test", "#[tokio::test]", "async fn workspace_owner_limit_states_do_not_prompt_for_owner_nudge() {");
  ("src/chatwidget/tests/status_and_layout.rs", 2577, "tokio::test", "#[tokio::test]", "async fn workspace_owner_limit_states_render_state_specific_messages() {");
  ("src/chatwidget/tests/status_and_layout.rs", 2614, "tokio::test", "#[tokio::test]", "async fn gateway_spend_limit_keeps_guidance_despite_stale_workspace_state() {");
  ("src/chatwidget/tests/status_and_layout.rs", 2642, "tokio::test", "#[tokio::test]", "async fn academic_researchers_usage_limit_renders_admin_guidance() {");
  ("src/chatwidget/tests/status_and_layout.rs", 2665, "tokio::test", "#[tokio::test]", "async fn missing_rate_limit_reached_type_does_not_prompt_or_refresh() {");
  ("src/chatwidget/tests/status_and_layout.rs", 2679, "tokio::test", "#[tokio::test]", "async fn workspace_owner_nudge_default_no_dismisses_without_sending() {");
  ("src/chatwidget/tests/status_and_layout.rs", 2695, "tokio::test", "#[tokio::test]", "async fn workspace_owner_nudge_reappears_after_dismissing_no() {");
  ("src/chatwidget/tests/status_and_layout.rs", 2720, "tokio::test", "#[tokio::test]", "async fn workspace_owner_credits_nudge_completion_renders_feedback() {");
  ("src/chatwidget/tests/status_and_layout.rs", 2758, "tokio::test", "#[tokio::test]", "async fn workspace_owner_usage_limit_nudge_completion_renders_feedback() {");
  ("src/chatwidget/tests/status_and_layout.rs", 2829, "tokio::test", "#[tokio::test]", "async fn streaming_final_answer_keeps_task_running_state() {");
  ("src/chatwidget/tests/status_and_layout.rs", 2865, "tokio::test", "#[tokio::test]", "async fn single_line_answer_keeps_working_until_turn_completion_snapshot() {");
  ("src/chatwidget/tests/status_and_layout.rs", 2918, "tokio::test", "#[tokio::test]", "async fn ctrl_c_interrupt_pauses_active_goal_turn() {");
  ("src/chatwidget/tests/status_and_layout.rs", 2929, "tokio::test", "#[tokio::test]", "async fn program_status_stays_working_when_input_acknowledges_an_active_goal() {");
  ("src/chatwidget/tests/status_and_layout.rs", 2960, "tokio::test", "#[tokio::test]", "async fn esc_interrupt_pauses_active_goal_turn() {");
  ("src/chatwidget/tests/status_and_layout.rs", 2982, "tokio::test", "#[tokio::test]", "async fn request_user_input_interrupt_pauses_active_goal_turn() {");
  ("src/chatwidget/tests/status_and_layout.rs", 3050, "tokio::test", "#[tokio::test]", "async fn unphased_stream_keeps_activity_visible_until_turn_completion() {");
  ("src/chatwidget/tests/status_and_layout.rs", 3116, "tokio::test", "#[tokio::test]", "async fn stop_hook_retry_restores_working_after_final_answer() {");
  ("src/chatwidget/tests/status_and_layout.rs", 3154, "tokio::test", "#[tokio::test]", "async fn final_answer_completion_restores_status_indicator_for_pending_steer() {");
  ("src/chatwidget/tests/status_and_layout.rs", 3238, "tokio::test", "#[tokio::test]", "async fn commentary_keeps_working_through_next_command() {");
  ("src/chatwidget/tests/status_and_layout.rs", 3313, "tokio::test", "#[tokio::test]", "async fn long_answer_keeps_working_until_turn_completion() {");
  ("src/chatwidget/tests/status_and_layout.rs", 3340, "tokio::test", "#[tokio::test]", "async fn final_answer_phase_after_queue_drain_keeps_working() {");
  ("src/chatwidget/tests/status_and_layout.rs", 3357, "tokio::test", "#[tokio::test]", "async fn ui_snapshots_small_heights_idle() {");
  ("src/chatwidget/tests/status_and_layout.rs", 3373, "tokio::test", "#[tokio::test]", "async fn ui_small_heights_hide_running_state() {");
  ("src/chatwidget/tests/status_and_layout.rs", 3398, "tokio::test", "#[tokio::test]", "async fn ambient_pet_stays_hidden_until_a_pet_is_selected() {");
  ("src/chatwidget/tests/status_and_layout.rs", 3399, "serial", "#[serial]", "async fn ambient_pet_stays_hidden_until_a_pet_is_selected() {");
  ("src/chatwidget/tests/status_and_layout.rs", 3439, "tokio::test", "#[tokio::test]", "async fn ambient_pet_screen_bottom_anchor_uses_terminal_bottom() {");
  ("src/chatwidget/tests/status_and_layout.rs", 3440, "serial", "#[serial]", "async fn ambient_pet_screen_bottom_anchor_uses_terminal_bottom() {");
  ("src/chatwidget/tests/status_and_layout.rs", 3472, "tokio::test", "#[tokio::test]", "async fn ambient_pet_can_be_disabled() {");
  ("src/chatwidget/tests/status_and_layout.rs", 3473, "serial", "#[serial]", "async fn ambient_pet_can_be_disabled() {");
  ("src/chatwidget/tests/status_and_layout.rs", 3482, "tokio::test", "#[tokio::test]", "async fn added_history_uses_pet_adjusted_terminal_width() {");
  ("src/chatwidget/tests/status_and_layout.rs", 3484, "derive", "#[derive(Debug)]", "struct WidthCell(std::sync::Arc<std::sync::atomic::AtomicU16>);");
  ("src/chatwidget/tests/status_and_layout.rs", 3536, "tokio::test", "#[tokio::test]", "async fn ambient_pet_reserves_history_wrap_width() {");
  ("src/chatwidget/tests/status_and_layout.rs", 3537, "serial", "#[serial]", "async fn ambient_pet_reserves_history_wrap_width() {");
  ("src/chatwidget/tests/status_and_layout.rs", 3549, "tokio::test", "#[tokio::test]", "async fn ambient_pet_reduces_stream_width_and_composer_text_width() {");
  ("src/chatwidget/tests/status_and_layout.rs", 3550, "serial", "#[serial]", "async fn ambient_pet_reduces_stream_width_and_composer_text_width() {");
  ("src/chatwidget/tests/status_and_layout.rs", 3606, "tokio::test", "#[tokio::test]", "async fn sparkle_redraws_leave_the_sixel_pet_intact() -> std::io::Result<()> {");
  ("src/chatwidget/tests/status_and_layout.rs", 3607, "serial", "#[serial]", "async fn sparkle_redraws_leave_the_sixel_pet_intact() -> std::io::Result<()> {");
  ("src/chatwidget/tests/status_and_layout.rs", 3690, "tokio::test", "#[tokio::test]", "async fn ambient_pet_draw_uses_terminal_screen_area_not_short_inline_viewport() {");
  ("src/chatwidget/tests/status_and_layout.rs", 3691, "serial", "#[serial]", "async fn ambient_pet_draw_uses_terminal_screen_area_not_short_inline_viewport() {");
  ("src/chatwidget/tests/status_and_layout.rs", 3733, "tokio::test", "#[tokio::test]", "async fn ambient_pet_hides_notification_text_overlay() {");
  ("src/chatwidget/tests/status_and_layout.rs", 3734, "serial", "#[serial]", "async fn ambient_pet_hides_notification_text_overlay() {");
  ("src/chatwidget/tests/status_and_layout.rs", 3762, "tokio::test", "#[tokio::test]", "async fn status_widget_and_approval_modal_snapshot() {");
  ("src/chatwidget/tests/status_and_layout.rs", 3852, "tokio::test", "#[tokio::test]", "async fn status_widget_active_snapshot() {");
  ("src/chatwidget/tests/status_and_layout.rs", 3872, "tokio::test", "#[tokio::test]", "async fn stream_error_updates_status_indicator() {");
  ("src/chatwidget/tests/status_and_layout.rs", 3893, "tokio::test", "#[tokio::test]", "async fn stream_error_restores_hidden_status_indicator() {");
  ("src/chatwidget/tests/status_and_layout.rs", 3914, "tokio::test", "#[tokio::test]", "async fn warning_event_adds_warning_history_cell() {");
  ("src/chatwidget/tests/status_and_layout.rs", 3928, "tokio::test", "#[tokio::test]", "async fn unsupported_code_mode_warning_renders_as_warning_history_cell() {");
  ("src/chatwidget/tests/status_and_layout.rs", 3944, "tokio::test", "#[tokio::test]", "async fn repeated_model_metadata_warning_is_hidden_for_same_slug() {");
  ("src/chatwidget/tests/status_and_layout.rs", 3961, "tokio::test", "#[tokio::test]", "async fn repeated_generic_warning_is_not_hidden() {");
  ("src/chatwidget/tests/status_and_layout.rs", 3972, "tokio::test", "#[tokio::test]", "async fn status_line_invalid_items_warn_once() {");
  ("src/chatwidget/tests/status_and_layout.rs", 4000, "tokio::test", "#[tokio::test]", "async fn status_line_hostname_renders_current_machine_hostname() {");
  ("src/chatwidget/tests/status_and_layout.rs", 4015, "tokio::test", "#[tokio::test]", "async fn status_line_context_used_renders_labeled_percent() {");
  ("src/chatwidget/tests/status_and_layout.rs", 4030, "tokio::test", "#[tokio::test]", "async fn status_line_context_remaining_renders_labeled_percent() {");
  ("src/chatwidget/tests/status_and_layout.rs", 4048, "tokio::test", "#[tokio::test]", "async fn status_line_legacy_context_usage_renders_context_used_percent() {");
  ("src/chatwidget/tests/status_and_layout.rs", 4063, "tokio::test", "#[tokio::test]", "async fn status_line_estimated_thread_cost_fetches_and_renders_backend_estimate() {");
  ("src/chatwidget/tests/status_and_layout.rs", 4100, "tokio::test", "#[tokio::test]", "async fn status_line_thread_credits_fetches_and_renders_fractional_credits() {");
  ("src/chatwidget/tests/status_and_layout.rs", 4137, "tokio::test", "#[tokio::test]", "async fn status_line_thread_credits_and_cost_share_one_backend_request() {");
  ("src/chatwidget/tests/status_and_layout.rs", 4174, "tokio::test", "#[tokio::test]", "async fn status_line_thread_credits_remain_visible_when_usd_is_unavailable() {");
  ("src/chatwidget/tests/status_and_layout.rs", 4210, "tokio::test", "#[tokio::test]", "async fn terminal_title_thread_usage_fetches_and_renders_without_status_line() {");
  ("src/chatwidget/tests/status_and_layout.rs", 4254, "tokio::test", "#[tokio::test]", "async fn terminal_title_thread_credits_remain_visible_when_usd_is_unavailable() {");
  ("src/chatwidget/tests/status_and_layout.rs", 4291, "tokio::test", "#[tokio::test]", "async fn terminal_title_and_status_line_share_one_thread_usage_request() {");
  ("src/chatwidget/tests/status_and_layout.rs", 4326, "tokio::test", "#[tokio::test]", "async fn status_line_estimated_thread_cost_avoids_unsupported_plan_requests() {");
  ("src/chatwidget/tests/status_and_layout.rs", 4346, "tokio::test", "#[tokio::test]", "async fn status_line_estimated_thread_cost_stops_after_backend_disables_feature() {");
  ("src/chatwidget/tests/status_and_layout.rs", 4371, "tokio::test", "#[tokio::test]", "async fn status_line_estimated_thread_cost_preserves_cached_amount_during_settlement() {");
  ("src/chatwidget/tests/status_and_layout.rs", 4420, "tokio::test", "#[tokio::test]", "async fn completed_turn_refreshes_estimated_thread_cost() {");
  ("src/chatwidget/tests/status_and_layout.rs", 4473, "tokio::test", "#[tokio::test]", "async fn completed_turn_refreshes_credits_only_terminal_title() {");
  ("src/chatwidget/tests/status_and_layout.rs", 4527, "tokio::test", "#[tokio::test]", "async fn interrupted_turn_refreshes_estimated_thread_usage() {");
  ("src/chatwidget/tests/status_and_layout.rs", 4569, "tokio::test", "#[tokio::test]", "async fn failed_turn_refreshes_estimated_thread_usage() {");
  ("src/chatwidget/tests/status_and_layout.rs", 4614, "tokio::test", "#[tokio::test]", "async fn status_line_estimated_thread_cost_rejects_stale_thread_completions() {");
  ("src/chatwidget/tests/status_and_layout.rs", 4662, "tokio::test", "#[tokio::test]", "async fn status_line_estimated_thread_cost_footer_snapshot() {");
  ("src/chatwidget/tests/status_and_layout.rs", 4707, "tokio::test", "#[tokio::test]", "async fn status_line_workspace_headline_renders_cached_value() {");
  ("src/chatwidget/tests/status_and_layout.rs", 4731, "tokio::test", "#[tokio::test]", "async fn status_line_workspace_headline_omits_when_unavailable() {");
  ("src/chatwidget/tests/status_and_layout.rs", 4749, "tokio::test", "#[tokio::test]", "async fn workspace_headline_update_applies_feature_disabled_result() {");
  ("src/chatwidget/tests/status_and_layout.rs", 4766, "tokio::test", "#[tokio::test]", "async fn workspace_headline_update_applies_available_headline() {");
  ("src/chatwidget/tests/status_and_layout.rs", 4789, "tokio::test", "#[tokio::test]", "async fn account_update_clears_workspace_headline_state() {");
  ("src/chatwidget/tests/status_and_layout.rs", 4814, "tokio::test", "#[tokio::test]", "async fn workspace_headline_fetch_allows_backend_auth_without_chatgpt_account() {");
  ("src/chatwidget/tests/status_and_layout.rs", 4831, "tokio::test", "#[tokio::test]", "async fn replacement_widget_rejects_the_previous_widgets_workspace_headline() {");
  ("src/chatwidget/tests/status_and_layout.rs", 4850, "tokio::test", "#[tokio::test]", "async fn account_update_discards_stale_workspace_headline_results() {");
  ("src/chatwidget/tests/status_and_layout.rs", 4919, "tokio::test", "#[tokio::test]", "async fn status_line_branch_state_resets_when_git_branch_disabled() {");
  ("src/chatwidget/tests/status_and_layout.rs", 4934, "tokio::test", "#[tokio::test]", "async fn status_line_branch_refreshes_after_turn_complete() {");
  ("src/chatwidget/tests/status_and_layout.rs", 4947, "tokio::test", "#[tokio::test]", "async fn status_line_branch_refreshes_after_interrupt() {");
  ("src/chatwidget/tests/status_and_layout.rs", 4998, "tokio::test", "#[tokio::test]", "async fn interrupted_turn_clears_visible_running_hook() {");
  ("src/chatwidget/tests/status_and_layout.rs", 5025, "tokio::test", "#[tokio::test]", "async fn completed_turn_clears_visible_running_hook() {");
  ("src/chatwidget/tests/status_and_layout.rs", 5052, "tokio::test", "#[tokio::test]", "async fn status_line_processing_tier_updates_with_selection() {");
  ("src/chatwidget/tests/status_and_layout.rs", 5086, "tokio::test", "#[tokio::test]", "async fn status_line_fast_mode_updates_on_model_change() {");
  ("src/chatwidget/tests/status_and_layout.rs", 5107, "tokio::test", "#[tokio::test]", "async fn status_line_fast_mode_footer_snapshot() {");
  ("src/chatwidget/tests/status_and_layout.rs", 5134, "tokio::test", "#[tokio::test]", "async fn status_line_model_with_reasoning_includes_fast_for_fast_capable_models() {");
  ("src/chatwidget/tests/status_and_layout.rs", 5163, "tokio::test", "#[tokio::test]", "async fn terminal_title_model_updates_on_model_change_without_manual_refresh() {");
  ("src/chatwidget/tests/status_and_layout.rs", 5179, "tokio::test", "#[tokio::test]", "async fn status_line_and_terminal_title_reasoning_render_only_effort() {");
  ("src/chatwidget/tests/status_and_layout.rs", 5194, "tokio::test", "#[tokio::test]", "async fn status_line_reasoning_updates_on_mode_switch_without_manual_refresh() {");
  ("src/chatwidget/tests/status_and_layout.rs", 5210, "tokio::test", "#[tokio::test]", "async fn status_line_model_with_reasoning_updates_on_mode_switch_without_manual_refresh() {");
  ("src/chatwidget/tests/status_and_layout.rs", 5232, "tokio::test", "#[tokio::test]", "async fn status_line_model_with_reasoning_plan_mode_footer_snapshot() {");
  ("src/chatwidget/tests/status_and_layout.rs", 5259, "tokio::test", "#[tokio::test]", "async fn renamed_thread_footer_title_snapshot() {");
  ("src/chatwidget/tests/status_and_layout.rs", 5297, "tokio::test", "#[tokio::test]", "async fn status_line_model_with_reasoning_speed_footer_snapshots() {");
  ("src/chatwidget/tests/status_and_layout.rs", 5371, "tokio::test", "#[tokio::test]", "async fn status_line_model_with_reasoning_context_remaining_footer_snapshot() {");
  ("src/chatwidget/tests/status_and_layout.rs", 5405, "tokio::test", "#[tokio::test]", "async fn status_line_goal_active_token_budget_footer_snapshot() {");
  ("src/chatwidget/tests/status_and_layout.rs", 5442, "tokio::test", "#[tokio::test]", "async fn status_line_goal_complete_elapsed_footer_snapshot() {");
  ("src/chatwidget/tests/status_and_layout.rs", 5481, "tokio::test", "#[tokio::test]", "async fn session_configured_clears_goal_status_footer() {");
  ("src/chatwidget/tests/status_and_layout.rs", 5542, "tokio::test", "#[tokio::test]", "async fn thread_goal_update_for_other_thread_is_ignored() {");
  ("src/chatwidget/tests/status_and_layout.rs", 5571, "test", "#[test]", "fn goal_status_indicator_formats_statuses_and_budgets() {");
  ("src/chatwidget/tests/status_and_layout.rs", 5639, "test", "#[test]", "fn goal_status_indicator_line_formats_goal_text() {");
  ("src/chatwidget/tests/status_and_layout.rs", 5705, "tokio::test", "#[tokio::test]", "async fn runtime_metrics_websocket_timing_logs_and_final_separator_sums_totals() {");
  ("src/chatwidget/tests/status_and_layout.rs", 5751, "tokio::test", "#[tokio::test]", "async fn multiple_agent_messages_in_single_turn_emit_multiple_headers() {");
  ("src/chatwidget/tests/status_and_layout.rs", 5790, "tokio::test", "#[tokio::test]", "async fn final_reasoning_then_message_without_deltas_are_rendered() {");
  ("src/chatwidget/tests/status_and_layout.rs", 5815, "tokio::test", "#[tokio::test]", "async fn deltas_then_same_final_message_are_rendered_snapshot() {");
  ("src/chatwidget/tests/status_and_layout.rs", 5849, "tokio::test", "#[tokio::test]", "async fn unterminated_prose_is_visible_before_completion() {");
  ("src/chatwidget/tests/status_and_layout.rs", 5908, "tokio::test", "#[tokio::test]", "async fn unterminated_agent_delta_does_not_redraw_unchanged_stream_tail() {");
  ("src/chatwidget/tests/status_and_layout.rs", 5926, "tokio::test", "#[tokio::test]", "async fn newline_agent_delta_redraws_stream_tail_after_noop_catch_up() {");
  ("src/chatwidget/tests/status_and_layout.rs", 5951, "tokio::test", "#[tokio::test]", "async fn newline_plan_delta_redraws_stream_tail_after_noop_catch_up() {");
  ("src/chatwidget/tests/status_and_layout.rs", 5980, "tokio::test", "#[tokio::test]", "async fn regular_commit_tick_clears_orphaned_plan_stream_tail() {");
  ("src/chatwidget/tests/status_and_layout.rs", 5998, "tokio::test", "#[tokio::test]", "async fn reasoning_delta_redraws_when_latest_usable_line_changes() {");
  ("src/chatwidget/tests/status_and_layout.rs", 6031, "tokio::test", "#[tokio::test]", "async fn reasoning_delta_does_not_double_schedule_visible_status_redraw() {");
  ("src/chatwidget/tests/status_and_layout.rs", 6058, "tokio::test", "#[tokio::test]", "async fn reasoning_delta_restores_recreated_status_indicator_header() {");
  ("src/chatwidget/tests/status_and_layout.rs", 6097, "tokio::test", "#[tokio::test]", "async fn user_prompt_submit_app_server_hook_notifications_render_snapshot() {");
  ("src/chatwidget/tests/status_and_layout.rs", 6173, "tokio::test", "#[tokio::test]", "async fn hook_events_render_consistently() {");
  ("src/chatwidget/tests/status_and_layout.rs", 6201, "tokio::test", "#[tokio::test]", "async fn quiet_hook_cleanup_starts_when_the_hook_is_revealed() {");
  ("src/chatwidget/tests/status_and_layout.rs", 6241, "tokio::test", "#[tokio::test]", "async fn blocked_and_failed_hooks_render_feedback_and_errors() {");
  ("src/chatwidget/tests/status_and_layout.rs", 6304, "tokio::test", "#[tokio::test]", "async fn completed_hook_with_output_flushes_immediately() {");
  ("src/chatwidget/tests/status_and_layout.rs", 6343, "tokio::test", "#[tokio::test]", "async fn completed_hook_output_precedes_following_assistant_message() {");
  ("src/chatwidget/tests/status_and_layout.rs", 6397, "tokio::test", "#[tokio::test]", "async fn completed_same_id_hook_output_survives_restart() {");
  ("src/chatwidget/tests/status_and_layout.rs", 6447, "tokio::test", "#[tokio::test]", "async fn running_hooks_fit_around_background_activity_and_finish_without_history_snapshot() {");
  ("src/chatwidget/tests/status_and_layout.rs", 6514, "tokio::test", "#[tokio::test]", "async fn session_end_hook_has_standalone_activity_row() {");
  ("src/chatwidget/tests/status_and_layout.rs", 6552, "tokio::test", "#[tokio::test]", "async fn overlapping_hook_live_cell_tracks_parallel_quiet_hooks() {");
  ("src/chatwidget/tests/status_and_layout.rs", 6626, "tokio::test", "#[tokio::test]", "async fn running_hook_does_not_displace_active_exec_cell() {");
  ("src/chatwidget/tests/status_and_layout.rs", 6673, "tokio::test", "#[tokio::test]", "async fn running_hook_never_adds_active_transcript_lines() {");
  ("src/chatwidget/tests/status_and_layout.rs", 6703, "tokio::test", "#[tokio::test]", "async fn context_only_hook_completed_before_reveal_stays_out_of_history() {");
  ("src/chatwidget/tests/status_and_layout.rs", 6733, "tokio::test", "#[tokio::test]", "async fn stopped_hook_hides_model_context_and_preserves_stop_reason_snapshot() {");
  ("src/chatwidget/tests/status_and_layout.rs", 6849, "tokio::test", "#[tokio::test]", "async fn chatwidget_exec_and_status_layout_vt100_snapshot() {");
  ("src/chatwidget/tests/status_and_layout.rs", 6952, "tokio::test", "#[tokio::test]", "async fn chatwidget_markdown_code_blocks_vt100_snapshot() {");
  ("src/chatwidget/tests/status_and_layout.rs", 7033, "tokio::test", "#[tokio::test]", "async fn chatwidget_tall() {");
  ("src/chatwidget/tests/status_command_tests.rs", 12, "tokio::test", "#[tokio::test]", "async fn status_command_renders_immediately_and_refreshes_rate_limits_for_chatgpt_auth() {");
  ("src/chatwidget/tests/status_command_tests.rs", 31, "tokio::test", "#[tokio::test]", "async fn status_command_refresh_updates_cached_limits_for_future_status_outputs() {");
  ("src/chatwidget/tests/status_command_tests.rs", 88, "tokio::test", "#[tokio::test]", "async fn status_command_renders_immediately_without_rate_limit_refresh() {");
  ("src/chatwidget/tests/status_command_tests.rs", 109, "tokio::test", "#[tokio::test]", "async fn status_command_uses_catalog_default_reasoning_when_config_empty() {");
  ("src/chatwidget/tests/status_command_tests.rs", 123, "tokio::test", "#[tokio::test]", "async fn status_command_renders_native_and_foreign_instruction_sources() {");
  ("src/chatwidget/tests/status_command_tests.rs", 156, "tokio::test", "#[tokio::test]", "async fn status_command_overlapping_refreshes_finish_only_the_matching_report() {");
  ("src/chatwidget/tests/status_command_tests.rs", 189, "tokio::test", "#[tokio::test]", "async fn account_update_rejects_stale_status_rate_limit_snapshots() {");
  ("src/chatwidget/tests/status_command_tests.rs", 210, "tokio::test", "#[tokio::test]", "async fn reopened_status_gets_pending_thread_usage_without_status_line() {");
  ("src/chatwidget/tests/status_command_tests.rs", 296, "tokio::test", "#[tokio::test]", "async fn status_command_omits_thread_usage_for_unsupported_plans() {");
  ("src/chatwidget/tests/status_command_tests.rs", 323, "tokio::test", "#[tokio::test]", "async fn status_command_stays_visible_and_updates_after_thread_usage_retry() {");
  ("src/chatwidget/tests/status_command_tests.rs", 367, "tokio::test", "#[tokio::test]", "async fn status_command_renders_credits_and_breakdowns_without_usd_estimate() {");
  ("src/chatwidget/tests/status_command_tests.rs", 428, "tokio::test", "#[tokio::test]", "async fn status_command_drops_stale_usd_when_updated_usage_has_only_credits() {");
  ("src/chatwidget/tests/status_command_tests.rs", 482, "tokio::test", "#[tokio::test]", "async fn status_command_requests_thread_usage_for_remote_connection_metadata() {");
  ("src/chatwidget/tests/status_command_tests.rs", 504, "tokio::test", "#[tokio::test]", "async fn status_command_requests_thread_usage_with_backend_only_authentication() {");
  ("src/chatwidget/tests/status_command_tests.rs", 521, "tokio::test", "#[tokio::test]", "async fn account_change_dismisses_status_during_usage_refresh() {");
  ("src/chatwidget/tests/status_command_tests.rs", 558, "tokio::test", "#[tokio::test]", "async fn thread_change_dismisses_status_during_usage_refresh() {");
  ("src/chatwidget/tests/status_command_tests.rs", 591, "tokio::test", "#[tokio::test]", "async fn status_modal_selects_and_copies_fields_through_an_active_turn() {");
  ("src/chatwidget/tests/status_command_tests.rs", 704, "tokio::test", "#[tokio::test]", "async fn status_modal_fits_the_tallest_tab_and_scrolls_only_in_a_short_pane() {");
  ("src/chatwidget/tests/status_command_tests.rs", 753, "tokio::test", "#[tokio::test]", "async fn status_modal_yields_shortcuts_to_custom_tab_keys() {");
  ("src/chatwidget/tests/status_command_tests.rs", 795, "tokio::test", "#[tokio::test]", "async fn quota_selection_follows_its_bucket_and_window_when_the_report_changes() {");
  ("src/chatwidget/tests/status_surface_command_tests.rs", 28, "tokio::test", "#[tokio::test]", "async fn built_in_statusline_accepts_a_second_enter() {");
  ("src/chatwidget/tests/status_surface_command_tests.rs", 40, "tokio::test", "#[tokio::test]", "async fn inline_status_surface_commands_are_session_only_and_atomic() {");
  ("src/chatwidget/tests/status_surface_command_tests.rs", 148, "tokio::test", "#[tokio::test]", "async fn session_status_surface_overrides_follow_thread_state_and_editor_saves() {");
  ("src/chatwidget/tests/status_surface_previews.rs", 7, "tokio::test", "#[tokio::test]", "async fn thread_color_preview_matches_footer() {");
  ("src/chatwidget/tests/status_surface_previews.rs", 118, "tokio::test", "#[tokio::test]", "async fn status_surface_hostname_preview_uses_current_machine_hostname() {");
  ("src/chatwidget/tests/status_surface_previews.rs", 128, "tokio::test", "#[tokio::test]", "async fn status_surface_preview_lines_live_only_snapshot() {");
  ("src/chatwidget/tests/status_surface_previews.rs", 154, "tokio::test", "#[tokio::test]", "async fn status_line_setup_popup_live_only_snapshot() {");
  ("src/chatwidget/tests/status_surface_previews.rs", 173, "tokio::test", "#[tokio::test]", "async fn status_line_setup_popup_cloud_shows_only_builtin_settings() {");
  ("src/chatwidget/tests/status_surface_previews.rs", 184, "tokio::test", "#[tokio::test]", "async fn status_surface_preview_lines_hardcoded_only_snapshot() {");
  ("src/chatwidget/tests/status_surface_previews.rs", 207, "tokio::test", "#[tokio::test]", "async fn thread_title_falls_back_to_thread_id_when_unnamed() {");
  ("src/chatwidget/tests/status_surface_previews.rs", 223, "tokio::test", "#[tokio::test]", "async fn status_line_setup_popup_hardcoded_only_snapshot() {");
  ("src/chatwidget/tests/status_surface_previews.rs", 240, "tokio::test", "#[tokio::test]", "async fn status_line_setup_popup_workspace_headline_snapshot() {");
  ("src/chatwidget/tests/status_surface_previews.rs", 252, "tokio::test", "#[tokio::test]", "async fn status_surface_preview_lines_mixed_snapshot() {");
  ("src/chatwidget/tests/status_surface_previews.rs", 275, "tokio::test", "#[tokio::test]", "async fn status_surface_preview_lines_rate_limits_snapshot() {");
  ("src/chatwidget/tests/status_surface_previews.rs", 292, "tokio::test", "#[tokio::test]", "async fn status_surface_preview_lines_thread_usage_snapshot() {");
  ("src/chatwidget/tests/status_surface_previews.rs", 340, "tokio::test", "#[tokio::test]", "async fn status_surface_thread_usage_previews_omit_unavailable_usd_estimates() {");
  ("src/chatwidget/tests/status_surface_previews.rs", 395, "tokio::test", "#[tokio::test]", "async fn status_surface_preview_omits_unavailable_rate_limit_items() {");
  ("src/chatwidget/tests/status_surface_previews.rs", 439, "tokio::test", "#[tokio::test]", "async fn status_line_setup_popup_rate_limits_snapshot() {");
  ("src/chatwidget/tests/status_surface_previews.rs", 454, "tokio::test", "#[tokio::test]", "async fn status_line_setup_popup_mixed_snapshot() {");
  ("src/chatwidget/tests/status_surface_previews.rs", 475, "tokio::test", "#[tokio::test]", "async fn terminal_title_setup_popup_live_only_snapshot() {");
  ("src/chatwidget/tests/status_surface_previews.rs", 495, "tokio::test", "#[tokio::test]", "async fn terminal_title_setup_popup_hardcoded_only_snapshot() {");
  ("src/chatwidget/tests/status_surface_previews.rs", 510, "tokio::test", "#[tokio::test]", "async fn terminal_title_setup_popup_mixed_snapshot() {");
  ("src/chatwidget/tests/status_surface_previews.rs", 530, "tokio::test", "#[tokio::test]", "async fn terminal_title_setup_popup_rate_limits_snapshot() {");
  ("src/chatwidget/tests/status_surface_previews.rs", 545, "tokio::test", "#[tokio::test]", "async fn terminal_title_setup_popup_thread_usage_snapshot() {");
  ("src/chatwidget/tests/status_surface_previews.rs", 559, "tokio::test", "#[tokio::test]", "async fn missing_project_root_uses_different_status_and_title_preview_sources() {");
  ("src/chatwidget/tests/status_surface_previews.rs", 581, "tokio::test", "#[tokio::test]", "async fn terminal_title_preview_uses_title_truncation_for_live_values() {");
  ("src/chatwidget/tests/statusline_state_tests.rs", 1, "cfg", "#![cfg(test)]", "//! Check the provider-facing values for the displayed conversation.");
  ("src/chatwidget/tests/statusline_state_tests.rs", 10, "tokio::test", "#[tokio::test]", "async fn statusline_state_projects_the_displayed_settings() {");
  ("src/chatwidget/tests/statusline_state_tests.rs", 58, "tokio::test", "#[tokio::test]", "async fn statusline_totals_use_the_reported_token_breakdown() {");
  ("src/chatwidget/tests/statusline_state_tests.rs", 102, "tokio::test", "#[tokio::test]", "async fn statusline_context_uses_the_footer_window_and_percentage() {");
  ("src/chatwidget/tests/subagent_activity_tests.rs", 10, "derive", "#[derive(Debug, PartialEq, Eq)]", "enum FinalizedEvent {");
  ("src/chatwidget/tests/subagent_activity_tests.rs", 80, "tokio::test", "#[tokio::test]", "async fn subagent_completion_preserves_stream_and_authoritative_answer() {");
  ("src/chatwidget/tests/subagent_activity_tests.rs", 135, "tokio::test", "#[tokio::test]", "async fn interrupted_answer_flushes_queued_subagent_activity() {");
  ("src/chatwidget/tests/subagent_activity_tests.rs", 163, "tokio::test", "#[tokio::test]", "async fn terminal_turn_drains_subagents_without_opening_queued_questions() {");
  ("src/chatwidget/tests/terminal_program_status.rs", 10, "tokio::test", "#[tokio::test]", "async fn session_status_follows_existing_lifecycle_state() {");
  ("src/chatwidget/tests/terminal_program_status.rs", 62, "tokio::test", "#[tokio::test]", "async fn session_status_detail_uses_only_foreground_activity() {");
  ("src/chatwidget/tests/terminal_title.rs", 7, "tokio::test", "#[tokio::test]", "async fn daybreak_status_surfaces_follow_the_model_and_thread_preference() {");
  ("src/chatwidget/tests/terminal_title.rs", 53, "tokio::test", "#[tokio::test]", "async fn goal_clock_refresh_redraws_only_when_elapsed_label_changes() {");
  ("src/chatwidget/tests/terminal_title.rs", 111, "tokio::test", "#[tokio::test]", "async fn terminal_title_shows_action_required_while_exec_approval_is_pending() {");
  ("src/chatwidget/tests/terminal_title.rs", 188, "tokio::test", "#[tokio::test]", "async fn terminal_title_action_required_respects_spinner_setting() {");
  ("src/chatwidget/tests/terminal_title.rs", 218, "tokio::test", "#[tokio::test]", "async fn terminal_title_action_required_blinks_when_animations_are_enabled() {");
  ("src/chatwidget/tests/terminal_title.rs", 264, "tokio::test", "#[tokio::test]", "async fn terminal_title_activity_indicators_do_not_animate_when_animations_are_disabled() {");
  ("src/chatwidget/tests/terminal_title.rs", 301, "tokio::test", "#[tokio::test]", "async fn thread_identity_renders_names_and_fallbacks_on_both_surfaces() {");
  ("src/chatwidget/tests/tool_activity_tests.rs", 3, "tokio::test", "#[tokio::test]", "async fn image_result_live_and_replay_render_in_the_owning_call() {");
  ("src/chatwidget/tests/tool_activity_tests.rs", 49, "tokio::test", "#[tokio::test]", "async fn mcp_tool_call_progress_preserves_out_of_order_results_in_read_only_history() {");
  ("src/chatwidget/tests/tool_activity_tests.rs", 66, "tokio::test", "#[tokio::test]", "async fn mcp_tool_call_progress_updates_only_the_matching_live_row() {");
  ("src/chatwidget/tests/tool_activity_tests.rs", 164, "tokio::test", "#[tokio::test]", "async fn mcp_tool_call_progress_follows_a_deferred_start_and_stops_at_interruption() {");
  ("src/chatwidget/tests/tool_activity_tests.rs", 205, "tokio::test", "#[tokio::test]", "async fn mcp_tool_call_progress_survives_an_interleaved_command() {");
  ("src/chatwidget/tests/tool_activity_tests.rs", 276, "tokio::test", "#[tokio::test]", "async fn cloud_recovery_finishes_a_seen_mcp_call_only_in_its_owning_turn() {");
  ("src/chatwidget/tests/tool_activity_tests.rs", 317, "tokio::test", "#[tokio::test]", "async fn mcp_calls_release_native_scrollback_when_the_attachment_stops() {");
  ("src/chatwidget/tests/tool_activity_tests.rs", 368, "tokio::test", "#[tokio::test]", "async fn mcp_result_survives_a_plan_tail_refresh() {");
  ("src/chatwidget/tests/usage.rs", 16, "tokio::test", "#[tokio::test]", "async fn usage_menu_opens_analytics() {");
  ("src/chatwidget/tests/usage.rs", 33, "tokio::test", "#[tokio::test]", "async fn hidden_member_usage_keeps_resets_and_quota_available() {");
  ("src/chatwidget/tests/usage.rs", 124, "test", "#[test]", "fn reset_credit_options_use_generic_copy_when_backend_copy_is_missing() {");
  ("src/chatwidget/tests/usage.rs", 143, "tokio::test", "#[tokio::test]", "async fn usage_command_opens_menu_when_reset_is_available_snapshot() {");
  ("src/chatwidget/tests/usage.rs", 168, "tokio::test", "#[tokio::test]", "async fn usage_command_disables_reset_after_cached_zero_snapshot() {");
  ("src/chatwidget/tests/usage.rs", 195, "tokio::test", "#[tokio::test]", "async fn usage_menu_refresh_enables_newly_available_reset() {");
  ("src/chatwidget/tests/usage.rs", 224, "tokio::test", "#[tokio::test]", "async fn usage_menu_refresh_failure_preserves_disabled_known_zero() {");
  ("src/chatwidget/tests/usage.rs", 253, "tokio::test", "#[tokio::test]", "async fn account_update_invalidates_usage_menu_refresh_when_visible_state_is_unchanged() {");
  ("src/chatwidget/tests/usage.rs", 286, "tokio::test", "#[tokio::test]", "async fn usage_command_can_check_reset_availability_before_startup_refresh_finishes_snapshot() {");
  ("src/chatwidget/tests/usage.rs", 303, "tokio::test", "#[tokio::test]", "async fn usage_command_can_check_reset_availability_for_workspace_accounts() {");
  ("src/chatwidget/tests/usage.rs", 316, "tokio::test", "#[tokio::test]", "async fn usage_menu_rate_limit_reset_entry_opens_reset_flow() {");
  ("src/chatwidget/tests/usage.rs", 334, "tokio::test", "#[tokio::test]", "async fn rate_limit_reset_popup_states_snapshot() {");
  ("src/chatwidget/tests/usage.rs", 445, "tokio::test", "#[tokio::test]", "async fn rate_limit_reset_picker_wraps_expiry_details_snapshot() {");
  ("src/chatwidget/tests/usage.rs", 469, "tokio::test", "#[tokio::test]", "async fn rate_limit_reset_confirmation_uses_backend_copy_snapshot() {");
  ("src/chatwidget/tests/usage.rs", 529, "tokio::test", "#[tokio::test]", "async fn rate_limit_reset_confirmation_no_and_escape_return_to_picker() {");
  ("src/chatwidget/tests/usage.rs", 558, "tokio::test", "#[tokio::test]", "async fn reset_picker_allows_only_one_pending_confirmation() {");
  ("src/chatwidget/tests/usage.rs", 589, "tokio::test", "#[tokio::test]", "async fn rate_limit_reset_picker_starts_with_soonest_expiries_and_keeps_all_rows_reachable() {");
  ("src/chatwidget/tests/usage.rs", 638, "tokio::test", "#[tokio::test]", "async fn rate_limit_reset_confirmation_can_use_reset() {");
  ("src/chatwidget/tests/usage.rs", 687, "tokio::test", "#[tokio::test]", "async fn rate_limit_reset_retry_reuses_idempotency_key() {");
  ("src/chatwidget/tests/usage.rs", 718, "tokio::test", "#[tokio::test]", "async fn no_credit_outcome_disables_reset_entry_in_usage_menu() {");
  ("src/chatwidget/tests/usage.rs", 766, "tokio::test", "#[tokio::test]", "async fn rate_limit_reset_redemption_cannot_be_dismissed_while_in_flight() {");
  ("src/chatwidget/tests/usage.rs", 793, "tokio::test", "#[tokio::test]", "async fn rate_limit_reset_redemption_allows_ctrl_c_to_quit_while_in_flight() {");
  ("src/chatwidget/tests/usage.rs", 804, "tokio::test", "#[tokio::test]", "async fn already_redeemed_is_an_idempotent_success() {");
  ("src/chatwidget/tests/usage.rs", 826, "tokio::test", "#[tokio::test]", "async fn failed_post_consume_refresh_does_not_keep_stale_reset_count() {");
  ("src/chatwidget/tests/usage.rs", 857, "tokio::test", "#[tokio::test]", "async fn account_change_invalidates_pending_reset_requests() {");
  ("src/chatwidget/tests/usage.rs", 876, "tokio::test", "#[tokio::test]", "async fn clearing_pending_reset_hint_preserves_in_flight_redemption() {");
  ("src/chatwidget/tests/usage.rs", 899, "tokio::test", "#[tokio::test]", "async fn rate_limit_reset_load_result_updates_popup_beneath_overlay() {");
  ("src/chatwidget/tests/usage.rs", 919, "tokio::test", "#[tokio::test]", "async fn rate_limit_reset_success_updates_popup_beneath_overlay() {");
  ("src/chatwidget/tests/usage.rs", 948, "tokio::test", "#[tokio::test]", "async fn account_change_dismisses_reset_popup_beneath_overlay() {");
  ("src/chatwidget/tests/usage.rs", 1002, "tokio::test", "#[tokio::test]", "async fn startup_check_shows_available_reset_hint_snapshot() {");
  ("src/chatwidget/tests/usage.rs", 1022, "tokio::test", "#[tokio::test]", "async fn startup_reset_hint_waits_for_active_output_snapshot() {");
  ("src/chatwidget/tests/usage.rs", 1054, "tokio::test", "#[tokio::test]", "async fn opening_rate_limit_reset_flow_invalidates_in_flight_startup_hint() {");
  ("src/chatwidget/tests/usage.rs", 1070, "tokio::test", "#[tokio::test]", "async fn starting_rate_limit_reset_redemption_clears_deferred_startup_hint() {");
  ("src/chatwidget/tests/usage.rs", 1087, "tokio::test", "#[tokio::test]", "async fn startup_check_omits_reset_hint_when_none_are_available() {");
  ("src/chatwidget/tests/usage.rs", 1101, "tokio::test", "#[tokio::test]", "async fn startup_check_shows_reset_hint_for_workspace_account_with_credit() {");
  ("src/chatwidget/tests/worktree_picker_tests.rs", 8, "tokio::test", "#[tokio::test]", "async fn slash_new_and_fork_offer_checkout_choices_inside_local_git_repository() {");
  ("src/chatwidget/tests/worktree_picker_tests.rs", 107, "tokio::test", "#[tokio::test]", "async fn slash_worktree_offers_current_or_new_conversation() {");
  ("src/chatwidget/tests/worktree_picker_tests.rs", 129, "tokio::test", "#[tokio::test]", "async fn worktree_browser_actions_and_stale_results() {");
  ("src/chatwidget/tests/worktree_picker_tests.rs", 236, "tokio::test", "#[tokio::test]", "async fn worktree_browser_names_archived_and_missing_owners() {");
  ("src/chatwidget/tests/worktree_picker_tests.rs", 295, "tokio::test", "#[tokio::test]", "async fn worktree_picker_custom_keys_preserve_draft_and_protect_current_checkout() {");
  ("src/chatwidget/tests.rs", 169, "cfg", "#[cfg(target_os = \"windows\")]", "pub(super) use serial_test::serial;");
  ("src/chatwidget/tests.rs", 231, "path", "#[path = \"tests/backend_banners_tests.rs\"]", "mod backend_banners_tests;");
  ("src/chatwidget/tests.rs", 233, "path", "#[path = \"tests/bedrock_catalog_tests.rs\"]", "mod bedrock_catalog_tests;");
  ("src/chatwidget/tests.rs", 235, "path", "#[path = \"tests/cloud_skill_tests.rs\"]", "mod cloud_skill_tests;");
  ("src/chatwidget/tests.rs", 237, "path", "#[path = \"tests/collaboration_catalog_tests.rs\"]", "mod collaboration_catalog_tests;");
  ("src/chatwidget/tests.rs", 239, "path", "#[path = \"tests/compaction_tests.rs\"]", "mod compaction_tests;");
  ("src/chatwidget/tests.rs", 241, "path", "#[path = \"tests/completion_styling_tests.rs\"]", "mod completion_styling;");
  ("src/chatwidget/tests.rs", 244, "path", "#[path = \"tests/computer_activity_tests.rs\"]", "mod computer_activity_tests;");
  ("src/chatwidget/tests.rs", 246, "path", "#[path = \"tests/config_errors_tests.rs\"]", "mod config_errors;");
  ("src/chatwidget/tests.rs", 248, "path", "#[path = \"tests/copy_export_picker_tests.rs\"]", "mod copy_export_picker_tests;");
  ("src/chatwidget/tests.rs", 250, "path", "#[path = \"tests/dynamic_activity_tests.rs\"]", "mod dynamic_activity_tests;");
  ("src/chatwidget/tests.rs", 253, "path", "#[path = \"tests/gateway_organization_notice_tests.rs\"]", "mod gateway_organization_notice_tests;");
  ("src/chatwidget/tests.rs", 259, "path", "#[path = \"tests/history_projection.rs\"]", "mod history_projection;");
  ("src/chatwidget/tests.rs", 262, "path", "#[path = \"tests/home_cleanup_tests.rs\"]", "mod home_cleanup_tests;");
  ("src/chatwidget/tests.rs", 264, "path", "#[path = \"tests/luna_reserve_usage_tests.rs\"]", "mod luna_reserve_usage_tests;");
  ("src/chatwidget/tests.rs", 267, "path", "#[path = \"tests/misalignment_policy_tests.rs\"]", "mod misalignment_policy;");
  ("src/chatwidget/tests.rs", 269, "path", "#[path = \"tests/model_display_name_tests.rs\"]", "mod model_display_name_tests;");
  ("src/chatwidget/tests.rs", 271, "path", "#[path = \"tests/model_picker_tests.rs\"]", "mod model_picker_tests;");
  ("src/chatwidget/tests.rs", 273, "path", "#[path = \"tests/permission_picker_tests.rs\"]", "mod permission_picker_tests;");
  ("src/chatwidget/tests.rs", 275, "path", "#[path = \"tests/permission_shortcuts_tests.rs\"]", "mod permission_shortcuts_tests;");
  ("src/chatwidget/tests.rs", 279, "path", "#[path = \"tests/plugin_catalog_tests.rs\"]", "mod plugin_catalog;");
  ("src/chatwidget/tests.rs", 282, "path", "#[path = \"tests/program_status.rs\"]", "mod program_status;");
  ("src/chatwidget/tests.rs", 284, "path", "#[path = \"tests/rate_limit_recovery_tests.rs\"]", "mod rate_limit_recovery_tests;");
  ("src/chatwidget/tests.rs", 286, "path", "#[path = \"tests/reasoning_status_tests.rs\"]", "mod reasoning_status_tests;");
  ("src/chatwidget/tests.rs", 288, "path", "#[path = \"tests/replay_render_tests.rs\"]", "mod replay_render_tests;");
  ("src/chatwidget/tests.rs", 291, "path", "#[path = \"tests/review_picker_tests.rs\"]", "mod review_picker_tests;");
  ("src/chatwidget/tests.rs", 293, "path", "#[path = \"tests/session_model_selection_tests.rs\"]", "mod session_model_selection_tests;");
  ("src/chatwidget/tests.rs", 296, "path", "#[path = \"tests/skills_summary_tests.rs\"]", "mod skills_summary_tests;");
  ("src/chatwidget/tests.rs", 299, "path", "#[path = \"tests/sparkle_submission_tests.rs\"]", "mod sparkle_submission_tests;");
  ("src/chatwidget/tests.rs", 301, "path", "#[path = \"tests/startup_submission_tests.rs\"]", "mod startup_submission_tests;");
  ("src/chatwidget/tests.rs", 305, "path", "#[path = \"tests/status_surface_command_tests.rs\"]", "mod status_surface_command_tests;");
  ("src/chatwidget/tests.rs", 308, "path", "#[path = \"tests/statusline_state_tests.rs\"]", "mod statusline_state;");
  ("src/chatwidget/tests.rs", 310, "path", "#[path = \"tests/subagent_activity_tests.rs\"]", "mod subagent_activity;");
  ("src/chatwidget/tests.rs", 312, "path", "#[path = \"tests/terminal_program_status.rs\"]", "mod terminal_program_status;");
  ("src/chatwidget/tests.rs", 315, "path", "#[path = \"tests/tool_activity_tests.rs\"]", "mod tool_activity_tests;");
  ("src/chatwidget/tests.rs", 318, "path", "#[path = \"tests/worktree_picker_tests.rs\"]", "mod worktree_picker;");
  ("src/chatwidget/tests.rs", 327, "path", "#[path = \"tests/questions_tests.rs\"]", "mod questions_tests;");
  ("src/chatwidget/tests.rs", 330, "path", "#[path = \"tests/question_turn_end_tests.rs\"]", "mod question_turn_end_tests;");
  ("src/chatwidget/tests.rs", 333, "path", "#[path = \"tests/list_spacing_tests.rs\"]", "mod list_spacing_tests;");
  ("src/chatwidget/tests.rs", 336, "path", "#[path = \"tests/question_notifications_tests.rs\"]", "mod question_notifications_tests;");
  ("src/chatwidget/tests.rs", 339, "path", "#[path = \"tests/security_setup_tests.rs\"]", "mod security_setup_tests;");
  ("src/chatwidget/tests.rs", 342, "path", "#[path = \"tests/quick_dials_tests.rs\"]", "mod quick_dials_tests;");
  ("src/chatwidget/thread_usage.rs", 458, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/chatwidget/thread_usage.rs", 459, "path", "#[path = \"thread_usage_tests.rs\"]", "mod tests;");
  ("src/chatwidget/thread_usage_tests.rs", 60, "tokio::test", "#[tokio::test]", "async fn replacement_widget_rejects_a_previous_widgets_read_for_the_same_thread() {");
  ("src/chatwidget/thread_usage_tests.rs", 73, "tokio::test", "#[tokio::test]", "async fn billing_prefers_a_known_quota_plan_in_either_reply_order() {");
  ("src/chatwidget/thread_usage_tests.rs", 107, "tokio::test", "#[tokio::test]", "async fn pending_status_card_uses_the_corrected_plan_for_its_usage_reply() {");
  ("src/chatwidget/thread_usage_tests.rs", 164, "tokio::test", "#[tokio::test]", "async fn rolling_quota_cannot_restore_an_obsolete_billing_plan() {");
  ("src/chatwidget/thread_usage_tests.rs", 194, "test", "#[test]", "fn estimated_cost_formats_dollars_and_sub_cent_values() {");
  ("src/chatwidget/thread_usage_tests.rs", 219, "tokio::test", "#[tokio::test]", "async fn temporary_thread_usage_failures_have_bounded_retries() {");
  ("src/chatwidget/thread_usage_tests.rs", 251, "tokio::test", "#[tokio::test]", "async fn status_report_survives_exhausted_billing_retries() {");
  ("src/chatwidget/thread_usage_tests.rs", 296, "tokio::test", "#[tokio::test]", "async fn status_report_updates_again_after_billing_settles() {");
  ("src/chatwidget/thread_usage_tests.rs", 351, "tokio::test", "#[tokio::test]", "async fn replayed_turn_completions_do_not_start_live_billing_refreshes() {");
  ("src/chatwidget/thread_usage_tests.rs", 418, "tokio::test", "#[tokio::test]", "async fn replayed_errors_do_not_start_live_billing_refreshes() {");
  ("src/chatwidget/thread_usage_tests.rs", 470, "tokio::test", "#[tokio::test]", "async fn transient_zero_cost_preserves_fresh_credits_and_breakdowns() {");
  ("src/chatwidget/thread_usage_tests.rs", 538, "tokio::test", "#[tokio::test]", "async fn transient_zero_credits_preserves_credits_only_estimates() {");
  ("src/chatwidget/thread_usage_tests.rs", 589, "tokio::test", "#[tokio::test]", "async fn cost_settlement_waits_for_new_or_missing_usd_estimates() {");
  ("src/chatwidget/thread_usage_tests.rs", 670, "tokio::test", "#[tokio::test]", "async fn credits_only_settlement_completes_without_usd_estimates() {");
  ("src/chatwidget/thread_usage_tests.rs", 706, "tokio::test", "#[tokio::test]", "async fn combined_billing_surfaces_wait_for_credits_and_cost() {");
  ("src/chatwidget/thread_usage_tests.rs", 763, "tokio::test", "#[tokio::test]", "async fn billing_surfaces_render_for_every_supported_enterprise_plan() {");
  ("src/chatwidget/thread_usage_tests.rs", 836, "tokio::test", "#[tokio::test]", "async fn early_draw_rearms_thread_usage_retry_after_immediate_redraw() {");
  ("src/chatwidget/thread_usage_tests.rs", 874, "tokio::test", "#[tokio::test]", "async fn unchanged_thread_usage_has_bounded_settlement_refreshes() {");
  ("src/chatwidget/thread_usage_tests.rs", 936, "tokio::test", "#[tokio::test]", "async fn early_draw_rearms_thread_usage_settlement_after_immediate_redraw() {");
  ("src/chatwidget/thread_usage_tests.rs", 999, "tokio::test", "#[tokio::test]", "async fn thread_usage_settlement_requires_request_started_after_turn_completion() {");
  ("src/chatwidget/thread_usage_tests.rs", 1093, "tokio::test", "#[tokio::test]", "async fn deselecting_billing_surfaces_cancels_polling_and_preserves_status_cache() {");
  ("src/chatwidget/transcript.rs", 186, "cfg", "#[cfg(test)]", "mod tests {");
  ("src/chatwidget/transcript.rs", 192, "test", "#[test]", "fn active_cell_revision_wraps() {");
  ("src/chatwidget/turn_lifecycle.rs", 192, "cfg", "#[cfg(test)]", "mod tests {");
  ("src/chatwidget/turn_lifecycle.rs", 196, "test", "#[test]", "fn start_and_finish_update_running_state() {");
  ("src/chatwidget/turn_lifecycle.rs", 211, "test", "#[test]", "fn budget_limited_turn_ids_are_consumed() {");
  ("src/chatwidget/usage_notice.rs", 22, "cfg", "#[cfg(test)]", "if crate::test_support::HIDE_USAGE_LIMIT_WARNINGS");
  ("src/chatwidget/usage_notice.rs", 305, "cfg", "#[cfg(test)]", "mod tests;");
  ("src/chatwidget/usage_notice.rs", 306, "path", "#[path = \"usage_notice_tests.rs\"]", "mod tests;");
  ("src/chatwidget/usage_notice_tests.rs", 32, "test", "#[test]", "fn notice_details_fit_without_truncating_the_warning() {");
  ("src/chatwidget/usage_notice_tests.rs", 76, "test", "#[test]", "fn notice_shows_only_valid_future_reset_times() {");
  ("src/chatwidget/usage_notice_tests.rs", 104, "test", "#[test]", "fn notice_emphasis_tracks_utilization_without_claiming_a_hard_stop() {");
  ("src/chatwidget/usage_notice_tests.rs", 136, "test", "#[test]", "fn notice_uses_existing_plan_and_window_thresholds() {");
  ("src/chatwidget/usage_notice_tests.rs", 160, "test", "#[test]", "fn most_constrained_window_wins_with_primary_tie_break() {");
  ("src/chatwidget/usage_notice_tests.rs", 185, "test", "#[test]", "fn sparse_updates_preserve_metadata_until_confirmed_recovery() {");
  ("src/chatwidget/usage_notice_tests.rs", 227, "test", "#[test]", "fn authoritative_reads_replace_windows_and_metadata() {");
  ("src/chatwidget/usage_notice_tests.rs", 253, "test", "#[test]", "fn usable_credits_suppress_notices_and_survive_sparse_updates() {");
  ("src/chatwidget/usage_notice_tests.rs", 284, "tokio::test", "#[tokio::test]", "async fn notice_redraws_when_only_limit_blockers_change() {");
  ("src/chatwidget/usage_notice_tests.rs", 319, "tokio::test", "#[tokio::test]", "async fn overlapping_reads_keep_older_success_when_newer_read_fails() -> color_eyre::Result<()> {");
  ("src/chatwidget/usage_notice_tests.rs", 383, "tokio::test", "#[tokio::test]", "async fn rolling_updates_invalidate_only_reads_already_started() {");
  ("src/chatwidget/usage_notice_tests.rs", 410, "tokio::test", "#[tokio::test]", "async fn notice_follows_threads_and_clears_on_account_change() {");
  ("src/chatwidget/user_messages.rs", 547, "cfg", "#[cfg(test)]", "pub(super) fn remap_placeholders_for_message(");
  ("src/chatwidget/user_messages.rs", 831, "cfg", "#[cfg(test)]", "pub(crate) fn mention_bindings_from_user_inputs(items: &[UserInput]) -> Vec<MentionBinding> {");
  ("src/chatwidget.rs", 278, "cfg", "#[cfg(test)]", "use self::goal_status::goal_status_indicator_from_app_goal;");
  ("src/chatwidget.rs", 377, "cfg", "#[cfg(test)]", "pub(crate) use realtime::tests::activate_voice_for_thread;");
  ("src/chatwidget.rs", 379, "cfg", "#[cfg(test)]", "pub(crate) use realtime::tests::commit_realtime_history_events;");
  ("src/chatwidget.rs", 381, "cfg", "#[cfg(test)]", "pub(crate) use realtime::tests::start_voice_attempt_for_test;");
  ("src/chatwidget.rs", 436, "cfg", "#[cfg(test)]", "use self::user_messages::PendingSteerCompareKey;");
  ("src/chatwidget.rs", 446, "cfg", "#[cfg(test)]", "use self::user_messages::UserMessageHistoryOverride;");
  ("src/chatwidget.rs", 452, "cfg", "#[cfg(test)]", "pub(crate) use self::user_messages::mention_bindings_from_user_inputs;");
  ("src/chatwidget.rs", 457, "cfg", "#[cfg(test)]", "use self::user_messages::remap_placeholders_for_message;");
  ("src/chatwidget.rs", 745, "cfg", "#[cfg(test)]", "pet_image_support_override: Option<crate::pets::PetImageSupport>,");
  ("src/chatwidget.rs", 893, "cfg", "#[cfg(test)]", "pub(crate) test_codex_home: Option<tempfile::TempDir>,");
  ("src/chatwidget.rs", 1971, "cfg", "#[cfg(test)]", "pub(crate) fn is_task_running_for_test(&self) -> bool {");
  ("src/chatwidget.rs", 2010, "cfg", "#[cfg(test)]", "pub(crate) fn remote_image_urls(&self) -> Vec<Arc<str>> {");
  ("src/chatwidget.rs", 2015, "cfg", "#[cfg(test)]", "pub(crate) fn pending_thread_approvals(&self) -> &[String] {");
  ("src/chatwidget.rs", 2269, "cfg", "#[cfg(test)]", "pub(crate) fn active_cell_transcript_lines(&self, width: u16) -> Option<Vec<Line<'static>>> {");
  ("src/chatwidget.rs", 2281, "cfg", "#[cfg(test)]", "pub(crate) fn status_line_text(&self) -> Option<String> {");
  ("src/chatwidget.rs", 2355, "cfg", "#[cfg(test)]", "pub(crate) mod tests;");
  ("src/clipboard_copy/routing_tests.rs", 15, "test", "#[test]", "fn local_tmux_preserves_native_html_when_terminal_silently_rejects_copy() {");
  ("src/clipboard_copy/routing_tests.rs", 46, "test", "#[test]", "fn copy_uses_osc52_when_tmux_fails_even_if_native_copy_succeeds() {");
  ("src/clipboard_copy/routing_tests.rs", 84, "test", "#[test]", "fn terminal_only_copy_reports_the_send_result() {");
  ("src/clipboard_copy/routing_tests.rs", 114, "test", "#[test]", "fn oversized_dev_container_copy_can_keep_native_ownership_without_confirming_delivery() {");
  ("src/clipboard_copy/routing_tests.rs", 143, "test", "#[test]", "fn rex_selects_osc52_without_ssh_or_tmux() {");
  ("src/clipboard_copy/routing_tests.rs", 151, "test", "#[test]", "fn osc52_forwarding_runs_even_when_native_copy_succeeds() {");
  ("src/clipboard_copy/routing_tests.rs", 179, "test", "#[test]", "fn oversized_tmux_copy_preserves_native_copy() {");
  ("src/clipboard_copy/routing_tests.rs", 212, "test", "#[test]", "fn empty_copy_reports_failure_without_touching_clipboards() {");
  ("src/clipboard_copy/routing_tests.rs", 226, "test", "#[test]", "fn confirmed_copy_without_new_lease_preserves_native_ownership() {");
  ("src/clipboard_copy/routing_tests.rs", 237, "cfg", "#[cfg(any(target_os = \"linux\", target_os = \"openbsd\"))]", "fn native_copy_keeps_text_and_html_available_after_the_write() {");
  ("src/clipboard_copy/routing_tests.rs", 238, "test", "#[test]", "fn native_copy_keeps_text_and_html_available_after_the_write() {");
  ("src/clipboard_copy/routing_tests.rs", 239, "ignore", "#[ignore = \"writes to a disposable X11 display without a clipboard manager\"]", "fn native_copy_keeps_text_and_html_available_after_the_write() {");
  ("src/clipboard_copy/routing_tests.rs", 258, "test", "#[test]", "fn screen_forwards_one_complete_osc52_across_bounded_passthrough_strings() {");
  ("src/clipboard_copy/worker.rs", 143, "cfg", "#[cfg(test)]", "InMemory(test_support::MemoryClipboard),");
  ("src/clipboard_copy/worker.rs", 154, "cfg", "#[cfg(test)]", "Self::InMemory(clipboard) => {");
  ("src/clipboard_copy/worker.rs", 261, "cfg", "#[cfg(test)]", "if let Backend::InMemory(clipboard) = &mut self.backend {");
  ("src/clipboard_copy/worker.rs", 576, "cfg", "#[cfg(test)]", "mod test_support;");
  ("src/clipboard_copy/worker.rs", 577, "path", "#[path = \"worker_test_support.rs\"]", "mod test_support;");
  ("src/clipboard_copy/worker.rs", 580, "cfg", "#[cfg(test)]", "mod tests;");

  ]

(* ---- attribute effect semantics for this chunk ---- *)

let count_head head =
  List.length
    (List.filter (fun (_, _, h, _, _) -> h = head) embodied_entries)

(* Test harness: 29 plain #[test] versus 575
   #[tokio::test] (574 bare, one multi_thread flavour for
   the pending-steer local-image test), and the harness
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

(* cfg gates: 30 cfg(test) of which two inner
   #![cfg(test)] file gates (skills_summary_tests,
   statusline_state_tests), plus the Windows gate on the
   serial_test import and the linux/openbsd gate on the
   native clipboard copy test. *)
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

(* Path redirects: the chatwidget/tests.rs submodule
   table in the main, ending at the clipboard worker
   test-support module. *)
let path_redirects =
  List.filter_map
    (fun (_, _, head, attr, _) ->
      if head <> "path" then None
      else
        match A.classify attr with
        | A.Path_redirect p -> Some p
        | _ -> None)
    embodied_entries

(* The 16 keyless #[serial] tests (slash-command pets /
   settings menus, status-and-layout pet snapshots), the
   2 derive trait lists on test-local helpers, the single
   cfg_attr windows-ignore gate and the single ignore
   reason on the X11 clipboard test. *)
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

let cfg_attr_gates =
  List.filter_map
    (fun (_, _, head, attr, _) ->
      if head <> "cfg_attr" then None
      else
        match A.classify attr with
        | A.Cfg_attr_gate (cond, rest) -> Some (cond, rest)
        | _ -> None)
    embodied_entries

let ignore_args =
  List.filter_map
    (fun (_, _, head, attr, _) ->
      if head <> "ignore" then None
      else
        match A.classify attr with
        | A.Ignore_test args -> Some args
        | _ -> None)
    embodied_entries

(* Production deviation fixed this round:
   app_server_session.rs workspace_display trims the
   workspace name with Rust str::trim (Unicode
   White_Space) and drops it when empty after trimming;
   Codex_app_server_session_surface.workspace_display
   trimmed with OCaml String.trim (ASCII whitespace
   only), so an NBSP-only name was shown and NBSP /
   ideographic-space padding survived. *)
let attribute_questions_clipboard_worker_pin =
  List.length embodied_entries = 700
  && count_head "tokio::test" = 575
  && count_head "path" = 44 && count_head "cfg" = 32
  && count_head "test" = 29 && count_head "serial" = 16
  && count_head "derive" = 2 && count_head "cfg_attr" = 1
  && count_head "ignore" = 1
  && List.for_all
       (fun (_, _, _, attr, _) ->
         match A.classify attr with
         | A.Other_attribute _ -> false
         | _ -> true)
       embodied_entries
  && List.length harness_kinds = 604
  && List.length
       (List.filter (fun k -> k = "test") harness_kinds)
     = 29
  && List.length
       (List.filter (fun k -> k = "tokio::test") harness_kinds)
     = 575
  && tokio_runtime_args = [ "flavor = \"multi_thread\"" ]
  && List.length harness_fn_names = 604
  && List.hd harness_fn_names
     = "question_footer_tracks_streaming_plan_delivery"
  && List.nth harness_fn_names 603
     = "screen_forwards_one_complete_osc52_across_bounded_passthrough_strings"
  && List.length cfg_gate_exprs = 32
  && count_cfg_expr "test" = 30
  && count_cfg_expr "target_os = \"windows\"" = 1
  && count_cfg_expr
       "any(target_os = \"linux\", target_os = \"openbsd\")"
     = 1
  && inner_cfg_count = 2
  && List.length path_redirects = 44
  && List.hd path_redirects
     = "tests/backend_banners_tests.rs"
  && List.nth path_redirects 43 = "worker_test_support.rs"
  && serial_args
     = [ None; None; None; None; None; None; None; None;
         None; None; None; None; None; None; None; None ]
  && derive_trait_lists
     = [ [ "Debug" ]; [ "Debug"; "PartialEq"; "Eq" ] ]
  && cfg_attr_gates
     = [ ( "target_os = \"windows\"",
           "ignore = \"disabled on windows\"" ) ]
  && ignore_args
     = [ Some
           "\"writes to a disposable X11 display without a clipboard manager\""
       ]
  && Codex_app_server_session_surface.workspace_display
       (Some "\194\160") (Some "acct")
     = Some "acct"
  && Codex_app_server_session_surface.workspace_display
       (Some "\227\128\128value\227\128\128") None
     = Some "value"
  && Codex_app_server_session_surface.workspace_display
       (Some "  value  ") (Some "acct")
     = Some "value (acct)"
