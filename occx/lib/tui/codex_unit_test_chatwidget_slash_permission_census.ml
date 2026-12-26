(* Unit-test surface, sixth expansion census (tui line,
   2026-12-26).  Main-path chunk after chatwidget composer
   submission: slash_commands (160) + permissions (54)
   = 214 of the 7,407 denominator.  Lion four-way:
   Pure_semantic = A, Mock_io = B (terminal/clipboard/
   gateway/desktop/MCP-login channels), Render_frame /
   Snapshot_golden = D (frame/golden format frozen, state
   assertion pinned where present), Platform_blocked = C
   (windows cfg / windows sandbox arms, not fake-mapped
   on Linux).  Census classification alone does not
   reduce the residual; executable pins live in
   codex_unit_test_chatwidget_slash_permission_checks. *)

type classification =
  | Pure_semantic
  | Mock_io
  | Render_frame
  | Snapshot_golden
  | Platform_blocked

let files =
  [ "src/chatwidget/tests/slash_commands.rs";
    "src/chatwidget/tests/permissions.rs" ]

let entries =
  [
    (0, 109, "service_tier_commands_and_saved_selection_respect_independent_speed_policy", Snapshot_golden);
    (0, 159, "service_tier_commands_lowercase_catalog_names", Pure_semantic);
    (0, 188, "slash_compact_eagerly_queues_follow_up_before_turn_start", Pure_semantic);
    (0, 216, "slash_recap_requests_generation_for_current_thread", Pure_semantic);
    (0, 233, "queued_and_offline_dispatches_rank_the_next_slash_menu", Pure_semantic);
    (0, 264, "queued_goal_keeps_the_menu_after_catalog_refresh", Pure_semantic);
    (0, 288, "unavailable_queued_persistent_command_drains_next_prompt", Pure_semantic);
    (0, 311, "queued_persistent_command_keeps_draft_images", Pure_semantic);
    (0, 338, "queued_review_waits_for_its_picker_before_running_later_commands", Render_frame);
    (0, 385, "queued_slash_compact_dispatches_after_active_turn", Pure_semantic);
    (0, 416, "queued_slash_review_with_args_dispatches_after_active_turn", Pure_semantic);
    (0, 437, "queued_slash_review_with_args_restores_for_edit", Pure_semantic);
    (0, 452, "queued_bang_shell_dispatches_after_active_turn", Pure_semantic);
    (0, 481, "queued_empty_bang_shell_reports_help_when_dequeued_and_drains_next_input", Pure_semantic);
    (0, 518, "queued_bang_shell_waits_for_user_shell_completion_before_next_input", Render_frame);
    (0, 612, "queued_slash_menu_cancel_drains_next_input", Pure_semantic);
    (0, 628, "queued_settings_selection_applies_before_next_input", Render_frame);
    (0, 681, "queued_bare_rename_drains_next_input_after_name_update", Render_frame);
    (0, 732, "queued_inline_rename_does_not_drain_again_before_turn_started", Pure_semantic);
    (0, 825, "queued_unknown_slash_reports_error_when_dequeued", Pure_semantic);
    (0, 867, "ctrl_d_quits_without_prompt", Pure_semantic);
    (0, 875, "ctrl_d_with_modal_open_does_not_quit", Pure_semantic);
    (0, 885, "slash_init_does_not_depend_on_loaded_instruction_sources", Pure_semantic);
    (0, 899, "bare_slash_command_is_available_from_local_recall_after_dispatch", Pure_semantic);
    (0, 910, "inline_slash_command_is_available_from_local_recall_after_dispatch", Pure_semantic);
    (0, 921, "goal_slash_command_with_extra_os_emits_set_goal_event", Pure_semantic);
    (0, 948, "goal_slash_command_uses_plain_text_for_mentions", Pure_semantic);
    (0, 975, "goal_slash_command_emits_attached_images", Pure_semantic);
    (0, 1024, "persistent_commands_use_the_current_model_or_offer_only_eligible_models", Snapshot_golden);
    (0, 1088, "persistent_toggle_restores_supported_effort_and_goal_only_enables", Snapshot_golden);
    (0, 1127, "persistent_turn_footer_tracks_work_and_sleep", Snapshot_golden);
    (0, 1157, "blocked_model_selection_keeps_goal_creation", Pure_semantic);
    (0, 1179, "persistent_catalog_rejects_saved_goal_objectives", Snapshot_golden);
    (0, 1198, "persistent_catalog_preserves_typed_goal_text", Pure_semantic);
    (0, 1244, "bare_goal_slash_command_drains_pending_submission_state", Pure_semantic);
    (0, 1279, "goal_control_slash_commands_emit_goal_events", Pure_semantic);
    (0, 1335, "goal_control_slash_command_without_thread_shows_full_usage", Snapshot_golden);
    (0, 1350, "goal_edit_slash_command_opens_goal_editor", Pure_semantic);
    (0, 1372, "queued_goal_slash_command_emits_set_goal_event_after_thread_starts", Pure_semantic);
    (0, 1391, "persistent_goal_prompt_validates_paste_before_queueing", Pure_semantic);
    (0, 1425, "queued_goal_slash_command_preserves_large_paste", Pure_semantic);
    (0, 1450, "queued_goal_slash_command_restores_large_paste_for_edit", Pure_semantic);
    (0, 1472, "interrupt_disambiguates_same_sized_goal_pastes", Pure_semantic);
    (0, 1495, "queued_goal_slash_command_preserves_current_draft_metadata", Pure_semantic);
    (0, 1533, "restored_queued_goal_slash_command_emits_set_goal_event", Pure_semantic);
    (0, 1561, "merged_history_record_preserves_raw_text_and_rebased_elements", Pure_semantic);
    (0, 1602, "merged_history_record_remaps_override_image_placeholders", Pure_semantic);
    (0, 1675, "interrupted_merged_message_history_encodes_mentions_once", Pure_semantic);
    (0, 1734, "slash_rename_prefills_existing_thread_name", Snapshot_golden);
    (0, 1752, "slash_rename_requests_and_prefills_an_editable_title_suggestion", Snapshot_golden);
    (0, 1789, "slash_rename_preserves_manual_edits_when_suggestion_arrives", Render_frame);
    (0, 1824, "slash_rename_without_existing_thread_name_starts_empty", Render_frame);
    (0, 1839, "usage_error_slash_command_is_available_from_local_recall", Pure_semantic);
    (0, 1860, "signed_out_usage_command_reports_chatgpt_login_requirement", Snapshot_golden);
    (0, 1879, "signed_out_usage_command_with_args_reports_chatgpt_login_requirement", Pure_semantic);
    (0, 1898, "usage_command_with_invalid_view_reports_usage_snapshot", Snapshot_golden);
    (0, 1914, "usage_views_open_the_requested_summary_mode", Pure_semantic);
    (0, 1933, "usage_command_tracks_account_changes_in_the_open_picker", Snapshot_golden);
    (0, 1972, "usage_command_follows_the_active_provider_with_a_chatgpt_login", Snapshot_golden);
    (0, 2018, "usage_command_on_a_chatgpt_gateway_opens_account_analytics_without_resets", Snapshot_golden);
    (0, 2082, "usage_command_on_a_gateway_without_login_suggests_status", Snapshot_golden);
    (0, 2099, "unrecognized_slash_command_is_not_added_to_local_recall", Pure_semantic);
    (0, 2119, "unavailable_slash_command_is_available_from_local_recall", Pure_semantic);
    (0, 2151, "no_op_stub_slash_command_is_available_from_local_recall", Pure_semantic);
    (0, 2170, "slash_exit_aliases_request_exit", Pure_semantic);
    (0, 2179, "slash_logout_requests_app_server_logout", Pure_semantic);
    (0, 2188, "slash_copy_state_tracks_turn_complete_final_reply", Pure_semantic);
    (0, 2200, "slash_copy_picker_uses_completed_commentary_during_active_turn", Snapshot_golden);
    (0, 2239, "slash_copy_state_tracks_plan_item_completion", Render_frame);
    (0, 2298, "slash_copy_picker_preserves_completed_source_whitespace_and_hides_directives", Render_frame);
    (0, 2352, "slash_copy_picker_defers_queued_input_until_selection_or_cancellation_settles", Render_frame);
    (0, 2409, "slash_copy_picker_previews_whole_response_code_blocks_and_blockquotes", Render_frame);
    (0, 2436, "status_copies_the_open_report_from_any_tab", Snapshot_golden);
    (0, 2476, "status_copies_a_wrapped_directory_in_full", Render_frame);
    (0, 2491, "slash_copy_after_dismissing_status_targets_the_conversation", Pure_semantic);
    (0, 2509, "slash_copy_status_yields_to_queued_commands_after_queued_status", Pure_semantic);
    (0, 2532, "slash_copy_picker_waits_for_submission_after_typing_or_autocomplete", Render_frame);
    (0, 2569, "slash_copy_picker_waits_for_submission_after_paste", Render_frame);
    (0, 2589, "slash_copy_picker_numeric_shortcuts_copy_whole_response_and_exact_code", Pure_semantic);
    (0, 2614, "slash_copy_picker_renders_only_whole_responses_as_markdown", Pure_semantic);
    (0, 2647, "slash_copy_picker_preserves_nested_blockquote_markdown_and_code", Pure_semantic);
    (0, 2672, "slash_copy_picker_supports_arrow_navigation_enter_and_scrolling", Render_frame);
    (0, 2699, "slash_copy_picker_escape_dismisses_without_copying", Pure_semantic);
    (0, 2714, "slash_copy_picker_remains_available_from_parent_owned_threads", Render_frame);
    (0, 2740, "slash_daybreak_offers_an_application_when_unavailable", Pure_semantic);
    (0, 2745, "slash_daybreak_custom_provider_requires_capability", Snapshot_golden);
    (0, 2923, "slash_copy_reports_when_no_agent_response_exists", Snapshot_golden);
    (0, 2940, "slash_export_during_turn_offers_a_snapshot", Snapshot_golden);
    (0, 2963, "slash_export_opens_destination_picker", Snapshot_golden);
    (0, 2997, "copy_action_reports_when_no_agent_response_exists", Pure_semantic);
    (0, 3013, "settings_menus_open_and_close_during_a_turn", Snapshot_golden);
    (0, 3039, "slash_keymap_offers_change_host_only_with_an_alternate_backend", Snapshot_golden);
    (0, 3065, "keymap_capture_can_capture_current_copy_shortcut", Mock_io);
    (0, 3098, "slash_keymap_capture_can_capture_app_shortcuts", Pure_semantic);
    (0, 3130, "slash_keymap_debug_opens_keypress_inspector", Render_frame);
    (0, 3160, "slash_keymap_debug_can_inspect_app_shortcuts", Render_frame);
    (0, 3187, "slash_rc_arguments_direct_user_to_menu", Snapshot_golden);
    (0, 3198, "slash_keymap_invalid_args_show_usage", Pure_semantic);
    (0, 3218, "copy_shortcut_can_be_remapped", Mock_io);
    (0, 3294, "legacy_image_paste_ignores_buffered_press_until_other_input", Mock_io);
    (0, 3329, "copy_shortcut_submits_markdown_and_reports_completion_once", Snapshot_golden);
    (0, 3361, "slash_copy_state_is_preserved_during_running_task", Pure_semantic);
    (0, 3374, "slash_copy_uses_agent_message_item_when_turn_complete_omits_final_text", Pure_semantic);
    (0, 3399, "agent_turn_complete_notification_does_not_reuse_stale_copy_source", Pure_semantic);
    (0, 3414, "active_goal_without_follow_up_suppresses_agent_turn_complete_notification", Pure_semantic);
    (0, 3443, "queued_follow_up_suppresses_agent_turn_complete_notification", Pure_semantic);
    (0, 3457, "queued_menu_slash_keeps_agent_turn_complete_notification", Render_frame);
    (0, 3474, "slash_stop_submits_background_terminal_cleanup", Pure_semantic);
    (0, 3490, "slash_clear_requests_ui_clear_when_idle", Pure_semantic);
    (0, 3499, "session_commands_can_leave_a_running_thread_but_preserve_pending_input", Pure_semantic);
    (0, 3524, "slash_new_with_name_requests_named_session", Pure_semantic);
    (0, 3542, "slash_clear_with_name_requests_named_session", Pure_semantic);
    (0, 3562, "slash_clear_after_ctrl_c_keeps_stashed_draft_recallable", Pure_semantic);
    (0, 3595, "bare_plan_and_init_wait_for_a_separate_turn_and_keep_draft_images", Pure_semantic);
    (0, 3615, "interrupted_commands_keep_the_following_draft_separate", Pure_semantic);
    (0, 3642, "running_session_actions_require_explicit_confirmation", Snapshot_golden);
    (0, 3668, "slash_archive_cancellation_keeps_task_running", Render_frame);
    (0, 3698, "slash_memory_maintenance_reports_stubbed_feature", Pure_semantic);
    (0, 3720, "slash_mcp_requests_inventory_via_app_server", Pure_semantic);
    (0, 3739, "slash_mcp_verbose_requests_full_inventory_via_app_server", Pure_semantic);
    (0, 3759, "slash_mcp_login_targets_the_active_thread", Mock_io);
    (0, 3803, "slash_mcp_login_tab_preserves_collapsed_paste", Mock_io);
    (0, 3832, "slash_mcp_invalid_args_show_usage", Pure_semantic);
    (0, 3852, "slash_memories_opens_memory_menu", Render_frame);
    (0, 3865, "slash_resume_opens_picker_while_mcp_startup_is_running", Pure_semantic);
    (0, 3880, "slash_import_opens_claude_code_import_picker", Pure_semantic);
    (0, 3892, "slash_archive_confirmation_requests_current_thread_archive", Snapshot_golden);
    (0, 3924, "slash_delete_confirmation_requests_current_thread_delete", Snapshot_golden);
    (0, 3937, "slash_resume_with_arg_requests_named_session_while_mcp_startup_is_running", Pure_semantic);
    (0, 3957, "disabling_pets_hides_the_command_and_blocks_typed_and_queued_aliases", Snapshot_golden);
    (0, 3992, "slash_pets_opens_picker", Snapshot_golden);
    (0, 4008, "slash_pets_with_arg_selects_named_pet", Pure_semantic);
    (0, 4037, "slash_pet_disable_aliases_work_on_unsupported_terminal", Mock_io);
    (0, 4054, "slash_pets_in_tmux_shows_notice_and_preserves_draft", Snapshot_golden);
    (0, 4083, "slash_pets_with_arg_on_unsupported_terminal_shows_notice_without_selection", Mock_io);
    (0, 4114, "slash_pets_on_unsupported_terminal_shows_terminal_warning", Mock_io);
    (0, 4137, "slash_pets_on_old_iterm2_shows_upgrade_warning", Mock_io);
    (0, 4157, "slash_fork_requests_current_fork", Pure_semantic);
    (0, 4169, "slash_fork_with_name_requests_named_fork", Pure_semantic);
    (0, 4189, "slash_app_requests_desktop_handoff", Mock_io);
    (0, 4205, "slash_app_without_thread_id_shows_starting_error", Snapshot_golden);
    (0, 4219, "slash_pwd_and_cwd_alias_display_current_working_directory_from_composer", Snapshot_golden);
    (0, 4245, "slash_cd_changes_current_session_after_replay_and_defaults_to_home", Pure_semantic);
    (0, 4276, "rejected_queued_cd_drains_following_input", Pure_semantic);
    (0, 4291, "slash_cd_rejects_pending_input_and_unsupported_session_ownership", Snapshot_golden);
    (0, 4342, "slash_rollout_displays_current_path", Pure_semantic);
    (0, 4359, "slash_rollout_handles_missing_path", Pure_semantic);
    (0, 4378, "fast_slash_command_updates_and_persists_local_service_tier", Pure_semantic);
    (0, 4412, "fast_keybinding_toggle_uses_same_events_as_fast_slash_command", Pure_semantic);
    (0, 4445, "fast_keybinding_toggle_requires_feature_and_idle_surface", Pure_semantic);
    (0, 4460, "user_turn_carries_service_tier_after_fast_toggle", Pure_semantic);
    (0, 4485, "user_turn_preserves_flex_without_catalog_support", Pure_semantic);
    (0, 4518, "model_switch_recomputes_catalog_default_service_tier", Pure_semantic);
    (0, 4559, "queued_fast_slash_applies_before_next_queued_message", Pure_semantic);
    (0, 4601, "user_turn_sends_standard_override_after_fast_is_turned_off", Pure_semantic);
    (0, 4647, "raw_slash_command_toggles_and_accepts_on_off_args", Pure_semantic);
    (0, 4679, "raw_slash_command_reports_usage_for_invalid_arg", Pure_semantic);
    (0, 4698, "compact_queues_user_messages_snapshot", Snapshot_golden);
    (0, 4731, "transcript_copy_feedback_stays_in_the_footer_without_history_or_interrupts", Snapshot_golden);
    (0, 4762, "owned_copy_guard_defers_queued_input_until_released", Pure_semantic);
    (1, 16, "remote_windows_agent_permission_uses_server_selection", Platform_blocked);
    (1, 40, "diff_profile_requires_a_matching_local_daemon_workspace", Pure_semantic);
    (1, 117, "permission_discovery_uses_server_catalog_for_remote_custom_selection", Snapshot_golden);
    (1, 168, "permissions_command_waits_for_covering_modal_before_selecting_profile", Pure_semantic);
    (1, 198, "cancelled_permissions_command_does_not_apply_after_later_modal", Pure_semantic);
    (1, 229, "permissions_command_preserves_full_access_confirmation", Pure_semantic);
    (1, 275, "permissions_command_rejects_disabled_profile", Snapshot_golden);
    (1, 305, "permissions_command_rejects_unknown_profile", Snapshot_golden);
    (1, 324, "invalidating_inline_permission_discovery_recovers_queued_input", Pure_semantic);
    (1, 345, "inline_permission_discovery_retry_preserves_profile_id", Pure_semantic);
    (1, 372, "permission_discovery_discards_stale_results_and_preserves_covering_modal", Pure_semantic);
    (1, 423, "permission_discovery_failure_can_retry_and_empty_catalog_keeps_current_profile", Snapshot_golden);
    (1, 516, "approvals_selection_popup_snapshot", Snapshot_golden);
    (1, 532, "profile_permissions_selection_popup_snapshot", Snapshot_golden);
    (1, 552, "profile_permissions_selection_popup_with_disallowed_full_access_snapshot", Snapshot_golden);
    (1, 579, "profile_permissions_selection_popup_with_custom_profiles_snapshot", Snapshot_golden);
    (1, 611, "profile_permissions_selection_emits_named_profile_event_only", Pure_semantic);
    (1, 654, "profile_permissions_selection_emits_active_custom_profile", Pure_semantic);
    (1, 687, "profile_permissions_selection_emits_auto_review_mode_event", Pure_semantic);
    (1, 731, "permissions_command_selects_auto_review_mode", Pure_semantic);
    (1, 757, "permissions_command_restores_quoted_profile_and_complete_settings", Pure_semantic);
    (1, 792, "permissions_command_rejects_unavailable_auto_review_and_settles_input", Pure_semantic);
    (1, 817, "invalid_permissions_arguments_settle_suppressed_input", Pure_semantic);
    (1, 834, "profile_permissions_full_access_always_opens_confirmation", Pure_semantic);
    (1, 865, "approvals_selection_popup_snapshot_windows_degraded_sandbox", Platform_blocked);
    (1, 894, "preset_matching_accepts_workspace_write_with_extra_roots", Pure_semantic);
    (1, 923, "preset_matching_does_not_treat_non_cwd_writable_profile_as_read_only", Pure_semantic);
    (1, 964, "full_access_confirmation_popup_snapshot", Snapshot_golden);
    (1, 981, "windows_auto_mode_prompt_requests_enabling_sandbox_feature", Platform_blocked);
    (1, 1002, "startup_prompts_for_windows_sandbox_when_agent_requested", Platform_blocked);
    (1, 1065, "startup_windows_sandbox_prompt_blocks_disallowed_unelevated_fallback", Platform_blocked);
    (1, 1085, "windows_sandbox_help_links_keep_complete_wrapped_destinations", Platform_blocked);
    (1, 1128, "windows_sandbox_required_enable_prompt_snapshot", Platform_blocked);
    (1, 1146, "windows_sandbox_required_enable_prompt_reopens_on_cancel_when_unelevated_allowed", Platform_blocked);
    (1, 1169, "fragmented_terminal_response_cannot_select_non_admin_windows_sandbox", Platform_blocked);
    (1, 1204, "windows_sandbox_setup_starts_a_fresh_status_clock", Platform_blocked);
    (1, 1226, "required_windows_sandbox_setup_defers_configured_initial_prompt", Platform_blocked);
    (1, 1291, "mixed_executors_restore_required_sandbox_prompt_without_submitting", Pure_semantic);
    (1, 1328, "windows_sandbox_required_fallback_prompt_snapshot", Platform_blocked);
    (1, 1345, "startup_does_not_prompt_for_windows_sandbox_when_not_requested", Platform_blocked);
    (1, 1358, "approvals_popup_shows_disabled_presets", Render_frame);
    (1, 1395, "approvals_popup_navigation_skips_disabled", Render_frame);
    (1, 1491, "permissions_selection_emits_history_cell_when_selection_changes", Pure_semantic);
    (1, 1516, "permissions_selection_history_snapshot_after_mode_switch", Snapshot_golden);
    (1, 1552, "permissions_selection_history_snapshot_full_access_to_default", Snapshot_golden);
    (1, 1594, "permissions_selection_emits_history_cell_when_current_is_selected", Pure_semantic);
    (1, 1627, "permissions_selection_hides_auto_review_when_feature_disabled", Snapshot_golden);
    (1, 1652, "permissions_selection_hides_auto_review_when_feature_disabled_even_if_auto_review_is_active", Render_frame);
    (1, 1681, "permissions_selection_marks_auto_review_current_after_session_configured", Snapshot_golden);
    (1, 1735, "permissions_selection_marks_auto_review_current_with_custom_workspace_write_details", Render_frame);
    (1, 1792, "permissions_selection_can_disable_auto_review", Pure_semantic);
    (1, 1831, "permissions_selection_sends_approvals_reviewer_in_override_turn_context", Render_frame);
    (1, 1909, "permissions_full_access_history_cell_emitted_only_after_confirmation", Render_frame);
    (1, 1974, "windows_sandbox_unelevated_policy_hides_admin_setup", Platform_blocked) ]

let count classification =
  List.length
    (List.filter (fun (_, _, _, c) -> c = classification) entries)

let census_pin =
  List.length entries = 214
  && List.length files = 2
  && count Pure_semantic = 116
  && count Mock_io = 10
  && count Render_frame = 26
  && count Snapshot_golden = 48
  && count Platform_blocked = 14

