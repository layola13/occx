(* Unit-test surface, tenth expansion census (tui line,
   2026-12-26).  Main-path chunk after chatwidget
   app_server + usage + startup: popups_and_settings
   99 of the 7,407 denominator.  Lion four-way:
   Pure_semantic = A, Mock_io = B (tempdir config
   harness mocked, assertions pinned), Snapshot_golden
   = D (frame/golden format frozen, state/wording
   assertion pinned where present), Platform_blocked
   = C (none in this chunk; no windows/macOS arm).
   Census alone does not reduce the residual;
   executable pins live in
   codex_unit_test_chatwidget_popups_settings_checks. *)

type classification =
  | Pure_semantic
  | Mock_io
  | Render_frame
  | Snapshot_golden
  | Platform_blocked

let files = [ "src/chatwidget/tests/popups_and_settings.rs" ]

let entries =
  [
    (18, "experimental_mode_plan_is_ignored_on_startup", Mock_io);
    (66, "plugins_popup_loading_state_snapshot", Snapshot_golden);
    (112, "marketplace_upgrade_loading_popup_snapshot", Snapshot_golden);
    (132, "marketplace_upgrade_failure_includes_backend_messages_snapshot", Snapshot_golden);
    (167, "hooks_popup_shows_list_diagnostics", Snapshot_golden);
    (191, "plugins_popup_snapshot_shows_all_marketplaces_and_sorts_installed_then_name", Snapshot_golden);
    (254, "plugins_popup_keeps_loaded_marketplace_state_with_load_errors", Pure_semantic);
    (275, "plugins_popup_truncates_long_descriptions_in_list_rows", Snapshot_golden);
    (321, "plugins_popup_add_marketplace_tab_opens_prompt_and_submits_source", Pure_semantic);
    (377, "plugins_popup_upgrades_user_configured_git_marketplace_from_marketplace_tab", Mock_io);
    (446, "marketplace_add_success_refreshes_to_new_marketplace_tab", Snapshot_golden);
    (540, "plugins_popup_removes_user_configured_marketplace_flow", Snapshot_golden);
    (651, "plugin_detail_popup_snapshot_labels_personal_marketplace_as_local", Snapshot_golden);
    (703, "plugins_popup_stays_disabled_when_feature_is_disabled", Pure_semantic);
    (717, "plugin_detail_popup_collapses_blank_lines_and_preserves_wrapping", Snapshot_golden);
    (825, "plugin_detail_popup_preserves_plain_text_and_dim_style", Pure_semantic);
    (901, "plugin_detail_popup_preserves_description_fallbacks", Pure_semantic);
    (969, "plugin_detail_popup_long_description_keeps_actions_in_short_viewport", Pure_semantic);
    (1017, "plugin_detail_popup_snapshot_shows_npm_source", Snapshot_golden);
    (1062, "plugin_detail_popup_distinguishes_admin_installed_from_enabled", Snapshot_golden);
    (1131, "plugins_popup_remote_row_opens_remote_detail", Pure_semantic);
    (1187, "plugin_detail_unmaterialized_default_uses_remote_install_path", Pure_semantic);
    (1267, "plugin_detail_remote_uninstall_uses_remote_plugin_id", Pure_semantic);
    (1327, "plugin_detail_remote_without_remote_id_disables_uninstall_action", Pure_semantic);
    (1382, "plugin_detail_popup_shows_local_share_context_as_read_only_snapshot", Snapshot_golden);
    (1425, "plugin_detail_popup_shows_admin_disabled_status_snapshot", Snapshot_golden);
    (1477, "plugins_popup_admin_disabled_installed_plugin_has_no_toggle_hint", Snapshot_golden);
    (1521, "plugins_popup_admin_disabled_available_plugin_has_view_only_hint", Pure_semantic);
    (1555, "plugins_popup_remote_section_fallback_states_when_remote_plugin_disabled_snapshot", Snapshot_golden);
    (1662, "plugins_popup_remote_detail_tracks_physical_and_policy_install_state", Pure_semantic);
    (1809, "plugin_detail_error_popup_skips_disabled_row_numbering", Snapshot_golden);
    (1837, "plugins_popup_refresh_preserves_selected_row_position", Pure_semantic);
    (1918, "plugins_popup_refreshes_installed_counts_after_install", Pure_semantic);
    (1987, "plugins_popup_toggle_keys_preserve_search_and_selection", Snapshot_golden);
    (2082, "plugins_popup_hides_tab_toggle_hint_when_tab_is_configured", Snapshot_golden);
    (2114, "plugins_popup_space_on_uninstalled_row_does_not_start_search", Pure_semantic);
    (2155, "plugins_popup_space_with_active_search_does_not_toggle_installed_plugin", Pure_semantic);
    (2195, "plugins_popup_search_filters_visible_rows_snapshot", Snapshot_golden);
    (2243, "plugins_popup_search_matches_plugin_descriptions", Pure_semantic);
    (2281, "plugins_popup_installed_tab_filters_rows_and_clears_search", Pure_semantic);
    (2328, "plugins_popup_openai_curated_tab_omits_marketplace_in_rows", Pure_semantic);
    (2375, "plugins_popup_refresh_preserves_duplicate_marketplace_tab_by_path", Pure_semantic);
    (2446, "plugins_popup_search_no_matches_and_backspace_restores_results", Pure_semantic);
    (2502, "apps_popup_stays_loading_until_final_snapshot_updates", Snapshot_golden);
    (2611, "apps_notification_update_excludes_inaccessible_apps_from_mentions", Snapshot_golden);
    (2734, "apps_installed_mentions_revoke_access_and_reject_stale_account_results", Pure_semantic);
    (2800, "apps_refresh_failure_keeps_existing_full_snapshot", Pure_semantic);
    (2895, "apps_popup_preserves_selected_app_across_refresh", Pure_semantic);
    (3025, "apps_refresh_failure_with_cached_snapshot_triggers_pending_force_refetch", Pure_semantic);
    (3071, "apps_popup_keeps_existing_full_snapshot_while_partial_refresh_loads", Pure_semantic);
    (3183, "apps_popup_replaces_loading_state_after_initial_refresh_failure", Snapshot_golden);
    (3224, "apps_refresh_failure_without_full_snapshot_falls_back_to_installed_apps", Pure_semantic);
    (3285, "apps_popup_shows_disabled_status_for_installed_but_disabled_apps", Pure_semantic);
    (3330, "apps_refresh_preserves_toggled_enabled_state", Pure_semantic);
    (3405, "apps_popup_for_not_installed_app_uses_install_only_selected_description", Pure_semantic);
    (3450, "experimental_features_popup_snapshot", Snapshot_golden);
    (3513, "experimental_features_cancel_discards_toggle", Pure_semantic);
    (3547, "experimental_popup_loading_snapshot", Snapshot_golden);
    (3573, "experimental_popup_available_snapshot", Snapshot_golden);
    (3602, "feature_enable_prompts_snapshot", Snapshot_golden);
    (3632, "memories_settings_popup_snapshot", Snapshot_golden);
    (3645, "memories_reset_confirmation_snapshot", Snapshot_golden);
    (3666, "memories_settings_toggle_saves_on_enter", Pure_semantic);
    (3687, "memories_reset_confirmation_sends_event_on_confirm", Pure_semantic);
    (3703, "model_selection_popup_snapshot", Snapshot_golden);
    (3718, "model_picker_refresh_rejects_obsolete_and_unusable_replies", Pure_semantic);
    (3762, "model_picker_refreshes_startup_catalog", Snapshot_golden);
    (3806, "model_picker_queued_all_models_uses_refreshed_catalog", Snapshot_golden);
    (3830, "model_picker_refresh_preserves_highlight", Snapshot_golden);
    (3879, "model_picker_refreshes_service_tier_controls", Snapshot_golden);
    (3904, "model_picker_refresh_preserves_dismissal_and_reasoning_submenu", Snapshot_golden);
    (3958, "model_picker_refresh_dismisses_empty_choices", Snapshot_golden);
    (4010, "skills_menu_default_mentions_shortcut_snapshot", Snapshot_golden);
    (4019, "model_picker_hides_show_in_picker_false_models_from_cache", Snapshot_golden);
    (4064, "server_overloaded_error_does_not_switch_models", Pure_semantic);
    (4096, "model_reasoning_selection_popup_snapshot", Snapshot_golden);
    (4129, "model_advanced_reasoning_selection_popup_snapshot", Snapshot_golden);
    (4151, "model_reasoning_selection_popup_applies_custom_effort", Pure_semantic);
    (4234, "ultra_reasoning_selection_warns_for_high_multi_agent_concurrency", Snapshot_golden);
    (4247, "ultra_reasoning_selection_skips_warning_below_threshold", Pure_semantic);
    (4254, "max_reasoning_selection_persists_model_selection", Pure_semantic);
    (4316, "reasoning_up_shortcuts_raise_reasoning_effort", Pure_semantic);
    (4328, "reasoning_down_shortcuts_lower_reasoning_effort", Pure_semantic);
    (4340, "reasoning_shortcut_clears_armed_quit_shortcut", Pure_semantic);
    (4361, "reasoning_shortcut_is_ignored_with_model_popup_open", Pure_semantic);
    (4385, "reasoning_up_shortcuts_reach_max_in_default_and_plan_modes", Snapshot_golden);
    (4464, "reasoning_up_shortcut_does_not_silently_enter_ultra", Snapshot_golden);
    (4515, "reasoning_down_shortcut_can_leave_advanced_effort", Pure_semantic);
    (4552, "reasoning_popup_shows_extra_high_with_space", Pure_semantic);
    (4572, "single_reasoning_option_skips_selection", Pure_semantic);
    (4622, "advanced_only_reasoning_option_requires_explicit_selection", Snapshot_golden);
    (4644, "auto_model_advertising_advanced_effort_opens_reasoning_picker", Pure_semantic);
    (4676, "feedback_selection_popup_snapshot", Snapshot_golden);
    (4697, "cloud_feedback_requires_rendering_each_disclosure_page_before_sharing", Snapshot_golden);
    (4734, "feedback_stops_before_collecting_a_note_when_no_destination_is_available", Snapshot_golden);
    (4757, "feedback_upload_consent_popup_snapshot", Snapshot_golden);
    (4814, "feedback_good_result_consent_popup_includes_connectivity_diagnostics_filename", Snapshot_golden);
    (4836, "reasoning_popup_escape_returns_to_model_popup", Pure_semantic);
    (4855, "account_change_dismisses_the_previous_app_directory_snapshot", Snapshot_golden);
  ]

let count cls =
  List.fold_left
    (fun acc (_, _, c) -> if c = cls then acc + 1 else acc)
    0 entries

let census_pin =
  List.length entries = 99
  && count Pure_semantic = 47
  && count Mock_io = 2
  && count Render_frame = 0
  && count Snapshot_golden = 50
  && count Platform_blocked = 0
