(* Unit-test surface, tui support round 10 line A census
   (2026-12-28).  App-domain remainder cluster on the
   round-9 integrated base (registered 6,454, residual 953
   of 7,407): every still-unregistered upstream app test
   (src/app/**, src/app.rs-adjacent app_*.rs), checked by
   exact name against every prior census, checks module,
   the verdicts registry and COVERAGE.md = 76 gross, all
   net new; the app domain is exhausted by this cluster.
   Lion four-way: Pure_semantic = A, Mock_io = B,
   Snapshot_golden = D (golden format frozen, state and
   wording pinned, never auto-accepted), Platform_blocked
   = C (0; no cfg(windows/macOS) arm in this cluster,
   skip count visible: 0, nothing fake-cleared).  Dual
   caliber, never mixed: A+B semantic pins versus D
   snapshot entries, counted in census_pin.  Pin/live
   double count: pins are the executable checks in
   codex_unit_test_app_remainder_checks; live-wired 0,
   wiring debt registered in COVERAGE.  Census alone does
   not reduce the residual. *)

type classification =
  | Pure_semantic
  | Mock_io
  | Render_frame
  | Snapshot_golden
  | Platform_blocked

let entries =
  [
    ("app_command_tests.rs", 7, "realtime_offer_is_redacted_in_diagnostics_and_preserved_for_signaling", Pure_semantic);
    ("app_command_tests.rs", 32, "realtime_speech_is_redacted_in_diagnostics_and_preserved_for_signaling", Pure_semantic);
    ("app_server_approval_conversions.rs", 45, "converts_request_permissions_into_granted_permissions", Pure_semantic);
    ("app_server_approval_conversions.rs", 90, "converts_request_permissions_into_canonical_granted_permissions", Pure_semantic);
    ("app/cloud_environments_tests.rs", 9, "cloud_environment_picker_shows_default_and_saved_choice", Snapshot_golden);
    ("app/cloud_environments_tests.rs", 49, "dismissing_cloud_environment_loading_keeps_the_draft", Mock_io);
    ("app/cloud_open_tests.rs", 21, "cached_history_is_scrollable_and_back_discards_preparation", Mock_io);
    ("app/cloud_open_tests.rs", 94, "committing_finishes_adoption_even_when_back_arrives", Mock_io);
    ("app/cloud_task_reads_tests.rs", 18, "cloud_task_reads_require_both_a_device_selection_and_a_retained_message", Mock_io);
    ("app/connector_mentions_tests.rs", 137, "installed_connector_mentions_read_callable_apps_in_bounded_thread_scoped_batches", Mock_io);
    ("app/connector_mentions_tests.rs", 157, "installed_connector_mentions_fall_back_for_legacy_app_servers", Mock_io);
    ("app/daemon_menu_tests.rs", 9, "daemon_version_notice_preserves_manual_update_guidance", Snapshot_golden);
    ("app/daemon_menu_tests.rs", 65, "daemon_menu_is_read_only_and_confirmation_can_cancel_or_handoff", Mock_io);
    ("app/daemon_menu_tests.rs", 296, "unavailable_daemon_menu_offers_guidance_without_update_actions", Snapshot_golden);
    ("app/daemon_menu_tests.rs", 325, "managed_policy_removes_daemon_update_actions", Pure_semantic);
    ("app/experimental_features_tests.rs", 48, "experimental_features_use_selected_server_profile_and_preserve_task_settings", Mock_io);
    ("app/experimental_features_tests.rs", 164, "statusline_honors_server_requirements_over_conflicting_settings", Pure_semantic);
    ("app/experimental_features_tests.rs", 203, "statusline_distinguishes_managed_config_from_an_identical_user_setting", Pure_semantic);
    ("app/input_ownership_tests.rs", 6, "selection_copy_cancels_a_pending_find_editor_chord", Mock_io);
    ("app/input_ownership_tests.rs", 58, "keypress_inspector_distinguishes_ctrl_alt_c_from_ctrl_c", Pure_semantic);
    ("app/platform_actions.rs", 278, "side_return_shortcuts_match_ctrl_c_and_ctrl_d", Pure_semantic);
    ("app/plugin_mentions.rs", 136, "plugin_mentions_use_installed_summaries_and_gui_eligibility", Pure_semantic);
    ("app/plugin_mentions.rs", 177, "cloud_mentions_bind_remote_ids_and_normalize_dotted_names", Pure_semantic);
    ("app/remote_control_tests.rs", 12, "rc_requests_durable_changes_and_manual_pairing", Mock_io);
    ("app/remote_control_tests.rs", 49, "rc_menu_snapshot", Snapshot_golden);
    ("app/remote_control_tests.rs", 76, "rc_from_cloud_uses_only_the_parked_local_daemon", Mock_io);
    ("app/remote_control_tests.rs", 126, "stalled_mutation_reports_unknown_outcome", Mock_io);
    ("app/retained_reply_tests.rs", 116, "direct_and_buffered_colliding_ids_reply_on_their_origin", Mock_io);
    ("app/retained_reply_tests.rs", 189, "closed_origin_consumes_reply_without_falling_through", Mock_io);
    ("app/retained_reply_tests.rs", 223, "only_the_live_question_gets_a_reply_and_history", Mock_io);
    ("app/right_click_paste_tests.rs", 5, "policy_preserves_explicit_modes_and_terminal_ownership", Pure_semantic);
    ("app/right_click_paste_tests.rs", 73, "pending_primary_paste_survives_release_but_not_other_input", Mock_io);
    ("app/right_click_paste_tests.rs", 108, "keyboard_guide_modifier_preserves_pending_right_click_paste", Mock_io);
    ("app/safety_buffering_tests.rs", 19, "retry_rejects_a_stale_or_in_progress_turn", Pure_semantic);
    ("app/safety_buffering_tests.rs", 37, "retry_accepts_a_targeted_latest_turn_and_its_completed_predecessor", Pure_semantic);
    ("app/user_verification_errors_tests.rs", 5, "user_verification_errors_use_typed_reasons_without_raw_provider_diagnostics", Pure_semantic);
    ("app/user_verification_errors_tests.rs", 35, "unavailable_reasons_use_device_and_session_neutral_copy", Pure_semantic);
    ("app/user_verification_tests.rs", 43, "user_verification_controller_uses_the_local_binary_rpc_and_original_response", Mock_io);
    ("app/user_verification_tests.rs", 49, "user_verification_controller_cancels_for_an_older_binary", Mock_io);
    ("app/user_verification_tests.rs", 54, "user_verification_controller_suppresses_a_late_proof_after_cancellation", Mock_io);
    ("app/user_verification_tests.rs", 61, "user_verification_remote_workspace_dismisses_the_waiting_prompt", Mock_io);
    ("app/user_verification_tests.rs", 67, "user_verification_controller_preserves_typed_error_reasons_in_the_rpc_response", Mock_io);
    ("app/warnings_tests.rs", 6, "warnings_hide_and_restore_draft_and_freeze_until_reopened", Mock_io);
    ("app/warnings_tests.rs", 195, "warnings_badge_and_pages_work_with_terminal_scrollback", Snapshot_golden);
    ("app/warnings_tests.rs", 232, "warnings_changed_details_reappear_and_clear_resets_dismissal", Mock_io);
    ("app/warnings_tests.rs", 308, "warnings_keep_remapped_copy_keys_out_of_composer_handlers", Mock_io);
    ("app/dots/automation_tests.rs", 43, "untrusted_widget_does_not_discard_sibling_attachments", Mock_io);
    ("app/dots/automation_tests.rs", 99, "automation_labels_follow_the_room_and_refresh_both_views", Mock_io);
    ("app/dots/automation_tests.rs", 252, "an_embedded_task_can_supply_a_quote_without_fetching_the_parent", Mock_io);
    ("app/dots/automation_tests.rs", 294, "a_late_card_keeps_room_order_and_the_visible_read_target", Mock_io);
    ("app/dots/automation_tests.rs", 341, "saved_task_replies_survive_reopening_without_replaying_a_send", Mock_io);
    ("app/dots/automation_tests.rs", 425, "an_embedded_deletion_revokes_an_off_page_task_reply", Mock_io);
    ("app/provider/editor_tests.rs", 28, "clearing_configured_url_keeps_the_form_open_until_corrected", Mock_io);
    ("app/provider/editor_tests.rs", 96, "hidden_gateway_settings_stay_out_of_rename_patch", Pure_semantic);
    ("app/provider/editor_tests.rs", 111, "entering_a_key_for_a_legacy_gateway_prompts_for_its_address", Snapshot_golden);
    ("app/provider/editor_tests.rs", 146, "cloud_provider_edits_preserve_credentials", Mock_io);
    ("app/tests/copy_mode_tests.rs", 5, "empty_owned_copy_reports_feedback", Snapshot_golden);
    ("app/tests/marketplace_upgrade_tests.rs", 11, "automatic_marketplace_upgrade_failure_shows_warning", Snapshot_golden);
    ("app/tests/math_interruption_tests.rs", 4, "unicode_math_termination_preserves_source_through_mode_and_resize", Snapshot_golden);
    ("app/tests/misalignment_policy_tests.rs", 43, "misalignment_continuation_requires_current_review_and_submits_once", Mock_io);
    ("app/tests/permission_shortcuts_tests.rs", 14, "permission_shortcut_rejections_leave_state_unchanged", Mock_io);
    ("app/tests/permission_shortcuts_tests.rs", 71, "permission_shortcut_confirms_without_persisting", Mock_io);
    ("app/tests/plugin_catalog.rs", 7, "successful_plugin_uninstall_dispatches_plugin_list_refresh", Mock_io);
    ("app/tests/security_setup_tests.rs", 17, "security_setup_fetch_with_default_features_uses_authenticated_codex_endpoint", Mock_io);
    ("app/tests/security_setup_tests.rs", 198, "security_setup_skips_unavailable_or_mismatched_server_notice", Mock_io);
    ("app/tests/sidebar_chooser_hover_tests.rs", 6, "hovering_a_saved_chat_highlights_both_lines_without_moving_selection", Snapshot_golden);
    ("app/tests/sidebar_file_path_tests.rs", 124, "clicking_a_file_in_the_other_chat_opens_the_file_under_the_pointer", Mock_io);
    ("app/tests/sidebar_file_path_tests.rs", 208, "passive_drag_preserves_find_and_owns_copy", Mock_io);
    ("app/tests/sidebar_file_path_tests.rs", 240, "file_labels_follow_the_source_workspace_in_both_panes", Snapshot_golden);
    ("app/tests/sidebar_file_path_tests.rs", 273, "passive_file_error_belongs_to_the_source_chat", Mock_io);
    ("app/tests/sidebar_file_path_tests.rs", 348, "sidebar_file_path_escape_requires_focus_but_mouse_back_does_not", Mock_io);
    ("app/tests/sidebar_file_path_tests.rs", 408, "sidebar_file_path_body_click_focuses_without_bypassing_pending_chord", Mock_io);
    ("app/tests/sidebar_file_path_tests.rs", 460, "parking_preserves_link_rows_under_the_current_preview_policy", Snapshot_golden);
    ("app/tests/streaming_interleave_e2e.rs", 19, "command_start_before_message_completion_does_not_duplicate_preamble", Mock_io);
    ("app/tests/voice_merge_tests.rs", 33, "local_voice_merge_delegation", Mock_io);
    ("app/tests/worktree_background_terminals_tests.rs", 6, "old_local_daemon_worktree_error_suggests_update", Snapshot_golden);
  ]

let count cls =
  List.fold_left
    (fun acc (_, _, _, c) -> if c = cls then acc + 1 else acc)
    0 entries

let census_pin =
  List.length entries = 76
  && count Pure_semantic = 17
  && count Mock_io = 46
  && count Render_frame = 0
  && count Snapshot_golden = 13
  && count Platform_blocked = 0
