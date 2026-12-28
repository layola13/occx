(* Unit-test surface, twentieth expansion census (tui
   line, 2026-12-27).  Onboarding trust/auth + config
   cluster after keymap setup + chords: onboarding
   auth 16 + trust_directory 10 + onboarding_screen 8
   + welcome 3 + bedrock 4 + gateway 3 + gcp 1 +
   activation_key 1 + headless_chatgpt_login 3 = 49,
   plus app/config_persistence 21 +
   config_panel/config_panel_tests 16 +
   app/config_panel_tests 8 = 45; total 94 of the
   7,407 denominator.  Lion four-way: Pure_semantic
   = A, Mock_io = B (app-server/tempdir/config-file/
   paused-clock harness mocked, assertions pinned),
   Snapshot_golden = D (frame/golden format frozen,
   state/wording pinned), Platform_blocked = C
   (0 in this chunk: no windows/macOS cfg test arm;
   the windows sandbox hint and the gcp windows
   command arm are data branches, not test arms, so
   nothing is skip-counted and nothing fake-cleared).
   Census alone does not reduce the residual;
   executable pins live in
   codex_unit_test_onboarding_config_checks. *)

type classification =
  | Pure_semantic
  | Mock_io
  | Render_frame
  | Snapshot_golden
  | Platform_blocked

let files =
  [ "src/onboarding/auth.rs";
    "src/onboarding/trust_directory.rs";
    "src/onboarding/onboarding_screen.rs";
    "src/onboarding/welcome.rs";
    "src/onboarding/bedrock_tests.rs";
    "src/onboarding/gateway_tests.rs";
    "src/onboarding/gcp_tests.rs";
    "src/onboarding/auth/activation_key_tests.rs";
    "src/onboarding/auth/headless_chatgpt_login.rs";
    "src/app/config_persistence.rs";
    "src/config_panel/config_panel_tests.rs";
    "src/app/config_panel_tests.rs" ]

let entries =
  [
    ("auth.rs", 1365, "opens_login_browser_for_local_app_servers", Mock_io);
    ("auth.rs", 1408, "login_can_complete_while_browser_is_opening", Mock_io);
    ("auth.rs", 1502, "api_key_entry_snapshots", Snapshot_golden);
    ("auth.rs", 1525, "api_key_flow_disabled_when_chatgpt_forced", Mock_io);
    ("auth.rs", 1541, "bedrock_option_requires_feature_and_api_login_permission", Mock_io);
    ("auth.rs", 1616, "saving_api_key_is_blocked_when_chatgpt_forced", Mock_io);
    ("auth.rs", 1633, "existing_non_oauth_chatgpt_login_counts_as_signed_in", Mock_io);
    ("auth.rs", 1649, "cancel_active_attempt_resets_browser_login_state", Mock_io);
    ("auth.rs", 1668, "cancel_active_attempt_notifies_device_code_login", Mock_io);
    ("auth.rs", 1708, "continue_in_browser_preserves_long_link_and_footer_at_narrow_width", Snapshot_golden);
    ("auth.rs", 1747, "chatgpt_success_message_renders_osc8_hyperlinks", Snapshot_golden);
    ("auth.rs", 1809, "auth_widget_suppresses_animations_when_device_code_is_visible", Pure_semantic);
    ("auth.rs", 1824, "auth_widget_suppresses_animations_while_requesting_device_code", Pure_semantic);
    ("auth.rs", 1835, "device_code_login_completion_advances_to_success_message", Mock_io);
    ("auth.rs", 1859, "mark_url_hyperlink_wraps_cyan_underlined_cells", Pure_semantic);
    ("auth.rs", 1885, "mark_url_hyperlink_sanitizes_control_chars", Pure_semantic);
    ("trust_directory.rs", 308, "release_event_does_not_change_selection", Pure_semantic);
    ("trust_directory.rs", 340, "fragmented_terminal_response_cannot_grant_directory_trust", Pure_semantic);
    ("trust_directory.rs", 358, "renders_snapshot_for_git_repo", Snapshot_golden);
    ("trust_directory.rs", 375, "distinct_trust_targets_remain_visible", Snapshot_golden);
    ("trust_directory.rs", 394, "directory_change_consent_can_keep_current_directory", Snapshot_golden);
    ("trust_directory.rs", 408, "renders_snapshot_for_remote_git_subdirectory", Snapshot_golden);
    ("trust_directory.rs", 436, "renders_restricted_folder", Snapshot_golden);
    ("trust_directory.rs", 458, "renders_snapshot_for_trust_error", Snapshot_golden);
    ("trust_directory.rs", 474, "picker_wraps_paths_and_restricted_actions", Snapshot_golden);
    ("trust_directory.rs", 490, "long_paths_keep_disclosure_and_choices_visible", Snapshot_golden);
    ("onboarding_screen.rs", 1070, "folder_disconnect_wins_over_queued_enter", Mock_io);
    ("onboarding_screen.rs", 1078, "suppresses_printable_quit_key_during_api_key_entry", Pure_semantic);
    ("onboarding_screen.rs", 1090, "does_not_suppress_printable_quit_key_when_api_key_input_is_empty", Pure_semantic);
    ("onboarding_screen.rs", 1102, "does_not_suppress_control_quit_key_during_api_key_entry", Pure_semantic);
    ("onboarding_screen.rs", 1114, "does_not_suppress_when_not_in_api_key_entry", Pure_semantic);
    ("onboarding_screen.rs", 1126, "buffered_enter_is_discarded_when_trust_step_becomes_active", Mock_io);
    ("onboarding_screen.rs", 1192, "restricted_acceptance_and_cancellation_do_not_persist_trust", Mock_io);
    ("onboarding_screen.rs", 1224, "trust_persistence_failure_keeps_trust_step_in_progress", Mock_io);
    ("welcome.rs", 173, "welcome_renders_animation_on_first_draw", Pure_semantic);
    ("welcome.rs", 191, "welcome_skips_animation_below_height_breakpoint", Pure_semantic);
    ("welcome.rs", 206, "welcome_logo_layout", Snapshot_golden);
    ("bedrock_tests.rs", 6, "gov_cloud_guidance_requires_acknowledgement", Snapshot_golden);
    ("bedrock_tests.rs", 28, "gov_cloud_guidance_scrolls_in_short_panes", Snapshot_golden);
    ("bedrock_tests.rs", 87, "discovery_prioritizes_profiles_and_groups_other_sign_in_methods", Snapshot_golden);
    ("bedrock_tests.rs", 385, "credential_entries_share_region_and_keep_aws_secrets_hidden", Snapshot_golden);
    ("gateway_tests.rs", 33, "select_a_saved_gateway_during_sign_in", Mock_io);
    ("gateway_tests.rs", 79, "create_highlights_the_saved_gateway_until_explicitly_selected", Mock_io);
    ("gateway_tests.rs", 184, "gateway_oauth_displays_the_browser_link_and_retry_action", Snapshot_golden);
    ("gcp_tests.rs", 17, "gcp_menu_gating_and_setup_flow", Mock_io);
    ("activation_key_tests.rs", 9, "held_enter_requires_a_fresh_confirmation_to_save_a_prefilled_api_key", Mock_io);
    ("headless_chatgpt_login.rs", 228, "device_code_attempt_matches_only_for_matching_request_id", Pure_semantic);
    ("headless_chatgpt_login.rs", 242, "set_device_code_state_for_active_attempt_updates_only_when_active", Pure_semantic);
    ("headless_chatgpt_login.rs", 287, "set_device_code_error_for_active_attempt_updates_only_when_active", Pure_semantic);
    ("config_persistence.rs", 1498, "update_reasoning_effort_updates_collaboration_mode", Mock_io);
    ("config_persistence.rs", 1516, "conversation_reasoning_uses_compatible_default_for_new_threads", Mock_io);
    ("config_persistence.rs", 1552, "conversation_reasoning_keeps_previous_default_for_ultra_only_model", Mock_io);
    ("config_persistence.rs", 1594, "conversation_reasoning_updates_active_plan_without_changing_plan_default", Mock_io);
    ("config_persistence.rs", 1638, "leaving_conversation_ultra_in_default_clears_the_ephemeral_plan_effort", Mock_io);
    ("config_persistence.rs", 1663, "leaving_conversation_ultra_in_plan_clears_the_ephemeral_default_effort", Mock_io);
    ("config_persistence.rs", 1690, "resume_model_settings_preserves_only_explicit_model_overrides", Mock_io);
    ("config_persistence.rs", 1811, "refresh_in_memory_config_from_disk_loads_latest_apps_state", Mock_io);
    ("config_persistence.rs", 1852, "refresh_in_memory_config_from_disk_keeps_cloud_requirements_for_thread_transitions", Mock_io);
    ("config_persistence.rs", 1910, "new_session_and_config_rebuilds_keep_the_live_application_network_policy", Mock_io);
    ("config_persistence.rs", 1982, "refresh_in_memory_config_from_disk_best_effort_keeps_current_config_on_error", Mock_io);
    ("config_persistence.rs", 1998, "refresh_in_memory_config_from_disk_uses_active_chat_widget_cwd", Mock_io);
    ("config_persistence.rs", 2071, "refresh_in_memory_config_from_disk_updates_live_widget_preferences", Mock_io);
    ("config_persistence.rs", 2112, "overridden_disabled_guardian_does_not_apply_auto_review_companions", Mock_io);
    ("config_persistence.rs", 2152, "new_thread_keeps_live_settings_after_failed_reload", Mock_io);
    ("config_persistence.rs", 2171, "rebuild_config_for_resume_or_fallback_uses_current_config_on_same_cwd_error", Mock_io);
    ("config_persistence.rs", 2193, "rebuild_config_for_resume_or_fallback_errors_when_cwd_changes", Mock_io);
    ("config_persistence.rs", 2214, "sync_tui_theme_selection_updates_chat_widget_config_copy", Mock_io);
    ("config_persistence.rs", 2231, "replacement_preserves_live_local_settings_and_server_auth_requirement", Mock_io);
    ("config_persistence.rs", 2259, "sync_tui_pet_selection_updates_chat_widget_config_copy", Mock_io);
    ("config_persistence.rs", 2272, "sync_tui_pet_disabled_updates_chat_widget_config_copy", Mock_io);
    ("config_panel_tests.rs", 70, "config_panel_renders_each_group_at_a_stable_height", Snapshot_golden);
    ("config_panel_tests.rs", 95, "effects_picker_groups_animation_settings", Pure_semantic);
    ("config_panel_tests.rs", 125, "deselect_after_copy_requires_effective_copy_on_select", Pure_semantic);
    ("config_panel_tests.rs", 161, "notification_controls_render_dependency_states_and_condition_picker", Snapshot_golden);
    ("config_panel_tests.rs", 205, "search_finds_settings_across_groups_and_preserves_the_selected_group", Pure_semantic);
    ("config_panel_tests.rs", 231, "on_demand_search_preserves_printable_list_bindings", Pure_semantic);
    ("config_panel_tests.rs", 275, "search_matches_displayed_values", Pure_semantic);
    ("config_panel_tests.rs", 296, "session_picker_layout_uses_editor_handoff_and_saves_choice", Pure_semantic);
    ("config_panel_tests.rs", 333, "reasoning_summary_picker_saves_explicit_auto", Pure_semantic);
    ("config_panel_tests.rs", 356, "mouse_scroll_speed_picker_preserves_a_custom_value_and_saves_a_preset", Pure_semantic);
    ("config_panel_tests.rs", 392, "copy_on_select_uses_editor_handoff_and_saves_choice", Pure_semantic);
    ("config_panel_tests.rs", 426, "unavailable_right_click_paste_remains_editable", Pure_semantic);
    ("config_panel_tests.rs", 481, "resume_directory_disables_current_without_remote_cwd_override", Pure_semantic);
    ("config_panel_tests.rs", 509, "refresh_preserves_search_and_updates_visible_state", Pure_semantic);
    ("config_panel_tests.rs", 549, "config_panel_wraps_complete_save_error", Snapshot_golden);
    ("config_panel_tests.rs", 565, "editor_handoff_blocks_input_until_acknowledged", Pure_semantic);
    ("config_panel_tests.rs", 28, "reasoning_summary_saves_explicit_auto_for_new_chats", Mock_io);
    ("config_panel_tests.rs", 110, "config_toggle_save_uses_host_config_and_applies_live_while_offline", Mock_io);
    ("config_panel_tests.rs", 230, "command_center_auto_close_saves_and_applies_immediately", Mock_io);
    ("config_panel_tests.rs", 257, "mouse_scroll_speed_save_updates_local_settings_and_config_file", Mock_io);
    ("config_panel_tests.rs", 286, "effects_editor_refresh_preserves_pending_toggles", Mock_io);
    ("config_panel_tests.rs", 322, "effects_editor_preserves_pending_stars_while_disabled", Mock_io);
    ("config_panel_tests.rs", 372, "effects_editor_reset_clears_pending_toggle_state", Mock_io);
    ("config_panel_tests.rs", 404, "notification_test_delay_rejects_cancelled_and_rescheduled_timers", Mock_io);
  ]

let count cls =
  List.fold_left
    (fun acc (_, _, _, c) -> if c = cls then acc + 1 else acc)
    0 entries

let skipped_platform_blocked = count Platform_blocked

let census_pin =
  List.length entries = 94
  && count Pure_semantic = 28
  && count Mock_io = 46
  && count Render_frame = 0
  && count Snapshot_golden = 20
  && count Platform_blocked = 0
  && skipped_platform_blocked = 0
