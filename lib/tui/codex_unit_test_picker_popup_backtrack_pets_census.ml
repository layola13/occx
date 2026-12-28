(* Unit-test surface, tui support round 9 line B census
   (2026-12-27).  Picker/popup/list remainder cluster on
   the round-8 integrated base (registered 5,945,
   residual 1,462 of 7,407): bottom_pane proper
   (composer/popup/picker/list) was verified census-
   and pin-complete by name against every prior census,
   checks module, the verdicts registry and COVERAGE.md
   (its only unpinned census names are the mcp
   elicitation 23 already claimed by the approval-
   elicitation expansion), so this line takes the
   remaining census-unregistered picker/popup/list-
   class surfaces: backtrack prompt list 13 + external-
   agent migration picker/flow/source 22 + pets
   picker/model/ambient/asset/render 37 + slash-command
   list 5 + update popup 7 = 84 gross, all net new
   (prompt_snapshot is a distinct occurrence from the
   bottom_pane one of the same name).  Lion four-way:
   Pure_semantic = A 33, Mock_io = B
   41 (fs/tempdir/channel/clock harness
   mocked, assertions pinned), Snapshot_golden = D
   10 (format frozen, state/wording
   pinned, never auto-accepted), Platform_blocked = C 0
   (windows snapshot arms are data branches; the Linux
   arm runs, nothing skip-counted).  Dual caliber,
   never mixed: A+B = 74
   versus D = 10.  Census alone
   does not reduce the residual; executable pins live
   in codex_unit_test_picker_popup_backtrack_pets_checks. *)

type classification =
  | Pure_semantic
  | Mock_io
  | Render_frame
  | Snapshot_golden
  | Platform_blocked

let files =
  [
    "src/app_backtrack.rs";
    "src/external_agent_config_migration/flow_tests.rs";
    "src/external_agent_config_migration/mod.rs";
    "src/external_agent_config_migration/source_tests.rs";
    "src/pets/ambient.rs";
    "src/pets/asset_pack.rs";
    "src/pets/mod.rs";
    "src/pets/model.rs";
    "src/pets/picker.rs";
    "src/pets/preview.rs";
    "src/slash_command.rs";
    "src/update_prompt.rs";
  ]

let entries =
  [
    ("src/app_backtrack.rs", 848, "pending_select_exit_key_ends_on_completion_or_release", Pure_semantic);
    ("src/app_backtrack.rs", 915, "backtrack_revert_before_turn_id_resolves_first_and_later_prompts", Mock_io);
    ("src/app_backtrack.rs", 960, "backtrack_revert_before_turn_id_rejects_mid_turn_steers", Pure_semantic);
    ("src/app_backtrack.rs", 983, "backtrack_revert_skips_unloaded_prompts_after_a_late_item", Mock_io);
    ("src/app_backtrack.rs", 1027, "backtrack_revert_partial_history_does_not_make_a_steer_editable", Pure_semantic);
    ("src/app_backtrack.rs", 1052, "backtrack_revert_before_turn_id_rejects_in_progress_and_missing_prompts", Mock_io);
    ("src/app_backtrack.rs", 1104, "backtrack_revert_before_turn_id_skips_hidden_review_prompts", Mock_io);
    ("src/app_backtrack.rs", 1159, "backtrack_revert_before_turn_id_skips_hidden_nested_review_prompts", Mock_io);
    ("src/app_backtrack.rs", 1231, "backtrack_matches_the_display_before_restoring_a_question_for_editing", Mock_io);
    ("src/app_backtrack.rs", 1255, "cloud_backtrack_restores_an_unannotated_desktop_plugin", Mock_io);
    ("src/app_backtrack.rs", 1290, "backtrack_revert_before_turn_id_restores_canonical_mention_bindings", Mock_io);
    ("src/app_backtrack.rs", 1354, "backtrack_target_requires_user_message", Pure_semantic);
    ("src/app_backtrack.rs", 1380, "backtrack_unavailable_info_message_snapshot", Snapshot_golden);
    ("src/external_agent_config_migration/flow_tests.rs", 178, "external_agent_config_migration_messages_snapshot", Snapshot_golden);
    ("src/external_agent_config_migration/flow_tests.rs", 206, "memory_without_a_selection_counts_as_zero", Pure_semantic);
    ("src/external_agent_config_migration/flow_tests.rs", 218, "external_agent_config_migration_status_lines_use_semantic_colors", Pure_semantic);
    ("src/external_agent_config_migration/flow_tests.rs", 329, "external_agent_config_detection_keeps_one_or_multiple_available_sources", Pure_semantic);
    ("src/external_agent_config_migration/flow_tests.rs", 361, "external_agent_config_detection_tolerates_a_partial_failure", Pure_semantic);
    ("src/external_agent_config_migration/flow_tests.rs", 377, "external_agent_config_detection_distinguishes_no_items_from_total_failure", Pure_semantic);
    ("src/external_agent_config_migration/mod.rs", 861, "prompt_snapshot", Snapshot_golden);
    ("src/external_agent_config_migration/mod.rs", 875, "customize_snapshot", Snapshot_golden);
    ("src/external_agent_config_migration/mod.rs", 896, "secondary_source_customize_snapshot", Snapshot_golden);
    ("src/external_agent_config_migration/mod.rs", 921, "customize_action_snapshot", Snapshot_golden);
    ("src/external_agent_config_migration/mod.rs", 943, "action_rows_keep_single_line_allocation_and_focus_style", Snapshot_golden);
    ("src/external_agent_config_migration/mod.rs", 998, "proceed_returns_selected_items", Mock_io);
    ("src/external_agent_config_migration/mod.rs", 1017, "toggle_item_then_proceed_keeps_remaining_selection", Mock_io);
    ("src/external_agent_config_migration/mod.rs", 1043, "escape_skips_prompt", Mock_io);
    ("src/external_agent_config_migration/mod.rs", 1059, "numeric_shortcuts_follow_visible_actions_when_proceed_is_disabled", Mock_io);
    ("src/external_agent_config_migration/mod.rs", 1077, "empty_selection_enter_opens_customize_instead_of_proceeding", Pure_semantic);
    ("src/external_agent_config_migration/mod.rs", 1093, "control_exit_shortcuts_cancel_prompt", Mock_io);
    ("src/external_agent_config_migration/mod.rs", 1111, "numeric_shortcuts_choose_actions", Mock_io);
    ("src/external_agent_config_migration/mod.rs", 1151, "summary_does_not_toggle_selection", Pure_semantic);
    ("src/external_agent_config_migration/source_tests.rs", 17, "external_agent_config_source_prompt_snapshot", Snapshot_golden);
    ("src/external_agent_config_migration/source_tests.rs", 28, "external_agent_config_source_prompt_selects_highlighted_source", Mock_io);
    ("src/external_agent_config_migration/source_tests.rs", 39, "external_agent_config_source_prompt_can_cancel", Mock_io);
    ("src/pets/ambient.rs", 528, "notification_labels_match_codex_app_vocabulary", Pure_semantic);
    ("src/pets/ambient.rs", 536, "active_pet_tracks_keep_playing_but_ready_settles_into_idle", Mock_io);
    ("src/pets/ambient.rs", 560, "animation_frame_uses_per_frame_duration", Pure_semantic);
    ("src/pets/ambient.rs", 581, "reduced_motion_uses_stable_first_frame_and_schedules_no_follow_up", Mock_io);
    ("src/pets/asset_pack.rs", 197, "builtin_pet_url_uses_public_cdn_path", Pure_semantic);
    ("src/pets/asset_pack.rs", 209, "oversized_download_chunk_is_rejected", Pure_semantic);
    ("src/pets/asset_pack.rs", 225, "write_test_pack_installs_all_builtins", Mock_io);
    ("src/pets/mod.rs", 330, "ambient_pet_image_restores_cursor_after_drawing", Mock_io);
    ("src/pets/mod.rs", 361, "kitty_pet_image_clear_deletes_without_moving_cursor", Mock_io);
    ("src/pets/mod.rs", 419, "kitty_local_file_pet_image_uses_file_reference_without_inline_payload", Mock_io);
    ("src/pets/mod.rs", 458, "sixel_pet_image_clears_cell_area_before_redrawing", Mock_io);
    ("src/pets/mod.rs", 489, "sixel_pet_image_clear_erases_last_drawn_area", Mock_io);
    ("src/pets/mod.rs", 524, "missing_frame_is_an_asset_error", Mock_io);
    ("src/pets/mod.rs", 547, "writer_failure_is_a_terminal_error", Mock_io);
    ("src/pets/model.rs", 666, "load_builtin_pet_uses_app_catalog_storage", Mock_io);
    ("src/pets/model.rs", 687, "app_idle_animation_uses_calm_loop", Pure_semantic);
    ("src/pets/model.rs", 697, "app_notification_states_use_expected_rows", Pure_semantic);
    ("src/pets/model.rs", 715, "custom_task_tracks_follow_state_and_other_tracks_honor_manifest", Pure_semantic);
    ("src/pets/model.rs", 745, "load_pet_directory_uses_app_pet_manifest_defaults", Mock_io);
    ("src/pets/model.rs", 761, "frame_cache_key_changes_with_spritesheet_contents", Mock_io);
    ("src/pets/model.rs", 779, "frame_cache_key_changes_with_frame_spec", Mock_io);
    ("src/pets/model.rs", 798, "load_pet_json_path_uses_containing_directory", Mock_io);
    ("src/pets/model.rs", 812, "custom_pet_selector_loads_codex_home_pet_manifest", Mock_io);
    ("src/pets/model.rs", 835, "custom_pet_selector_falls_back_to_legacy_avatar_manifest", Mock_io);
    ("src/pets/model.rs", 858, "custom_pet_rejects_spritesheet_path_escape", Pure_semantic);
    ("src/pets/model.rs", 884, "custom_pet_rejects_zero_frame_dimensions", Pure_semantic);
    ("src/pets/model.rs", 902, "custom_pet_rejects_frame_grid_that_does_not_cover_spritesheet", Pure_semantic);
    ("src/pets/model.rs", 920, "custom_pet_rejects_excessive_frame_count", Pure_semantic);
    ("src/pets/model.rs", 935, "custom_pet_rejects_empty_animation_frames", Pure_semantic);
    ("src/pets/model.rs", 955, "custom_pet_rejects_animation_frame_outside_grid", Pure_semantic);
    ("src/pets/model.rs", 975, "custom_pet_rejects_invalid_animation_fps", Pure_semantic);
    ("src/pets/model.rs", 995, "custom_pet_rejects_animation_fallback_to_missing_animation", Pure_semantic);
    ("src/pets/picker.rs", 236, "picker_lists_app_bundled_and_custom_pets", Mock_io);
    ("src/pets/picker.rs", 273, "picker_preselects_codex_without_marking_it_current_when_no_pet_is_configured", Mock_io);
    ("src/pets/picker.rs", 287, "picker_marks_disabled_pet_as_current", Mock_io);
    ("src/pets/picker.rs", 306, "picker_imports_legacy_avatar_manifests", Mock_io);
    ("src/pets/preview.rs", 154, "centered_text_area_centers_vertically", Pure_semantic);
    ("src/slash_command.rs", 394, "stop_command_is_canonical_name", Pure_semantic);
    ("src/slash_command.rs", 399, "clean_alias_parses_to_stop_command", Pure_semantic);
    ("src/slash_command.rs", 404, "pet_alias_parses_to_pets_command", Pure_semantic);
    ("src/slash_command.rs", 410, "certain_commands_are_available_during_task", Pure_semantic);
    ("src/slash_command.rs", 422, "auto_review_command_is_approve", Pure_semantic);
    ("src/update_prompt.rs", 302, "update_prompt_snapshot", Snapshot_golden);
    ("src/update_prompt.rs", 313, "update_prompt_confirm_selects_update", Mock_io);
    ("src/update_prompt.rs", 321, "update_prompt_dismiss_option_leaves_prompt_in_normal_state", Mock_io);
    ("src/update_prompt.rs", 330, "update_prompt_dont_remind_selects_dismissal", Mock_io);
    ("src/update_prompt.rs", 340, "update_prompt_ctrl_c_skips_update", Mock_io);
    ("src/update_prompt.rs", 348, "update_prompt_navigation_wraps_between_entries", Pure_semantic);
    ("src/update_prompt.rs", 357, "long_update_command_keeps_selected_skip_visible_in_a_short_viewport", Snapshot_golden);
  ]

let count cls =
  List.fold_left
    (fun acc (_, _, _, c) -> if c = cls then acc + 1 else acc)
    0 entries

let skipped_platform_blocked = count Platform_blocked

let census_pin =
  List.length entries = 84
  && count Pure_semantic = 33
  && count Mock_io = 41
  && count Render_frame = 0
  && count Snapshot_golden = 10
  && count Platform_blocked = 0
  && skipped_platform_blocked = 0
