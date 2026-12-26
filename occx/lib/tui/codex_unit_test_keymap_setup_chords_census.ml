(* Unit-test surface, nineteenth expansion census (tui
   line, 2026-12-27).  Keymap input-gate cluster after
   resume picker + startup draft: keymap_setup 49 +
   keymap/chords 32 = 81 of the 7,407 denominator.
   Lion four-way: Pure_semantic = A, Mock_io = B
   (bottom-pane stack / paused-clock harness mocked,
   assertions pinned), Snapshot_golden = D (frame/
   golden format frozen, state/wording pinned),
   Platform_blocked = C (1: windows AltGr arm,
   cfg(windows), frozen and skip-counted, not
   fake-cleared; the unix Ctrl-Z arm runs on this
   Linux host).  Census alone does not reduce the
   residual; executable pins live in
   codex_unit_test_keymap_setup_chords_checks. *)

type classification =
  | Pure_semantic
  | Mock_io
  | Render_frame
  | Snapshot_golden
  | Platform_blocked

let files =
  [ "src/keymap_setup.rs"; "src/keymap/chords_tests.rs" ]

let entries =
  [
    ("keymap_setup.rs", 903, "picker_covers_every_replaceable_action", Pure_semantic);
    ("keymap_setup.rs", 937, "picker_hides_fast_mode_action_when_feature_is_disabled", Pure_semantic);
    ("keymap_setup.rs", 951, "picker_shows_fast_mode_action_when_feature_is_enabled", Pure_semantic);
    ("keymap_setup.rs", 973, "keymap_picker_fast_mode_enabled_snapshot", Snapshot_golden);
    ("keymap_setup.rs", 988, "picker_common_tab_lists_curated_actions", Pure_semantic);
    ("keymap_setup.rs", 1034, "picker_approval_tab_lists_all_approval_actions", Pure_semantic);
    ("keymap_setup.rs", 1067, "picker_content_snapshot", Snapshot_golden);
    ("keymap_setup.rs", 1113, "picker_customized_tab_contains_root_overrides", Pure_semantic);
    ("keymap_setup.rs", 1139, "picker_unbound_tab_lists_default_unbound_actions", Pure_semantic);
    ("keymap_setup.rs", 1176, "picker_debug_tab_is_last_and_opens_inspector", Pure_semantic);
    ("keymap_setup.rs", 1198, "picker_selected_action_starts_on_matching_all_tab_row", Pure_semantic);
    ("keymap_setup.rs", 1216, "picker_repeat_and_redo_render_snapshots", Snapshot_golden);
    ("keymap_setup.rs", 1248, "picker_voice_toggle_snapshot", Snapshot_golden);
    ("keymap_setup.rs", 1264, "picker_question_actions_snapshot", Snapshot_golden);
    ("keymap_setup.rs", 1287, "picker_all_tab_items_remain_searchable", Snapshot_golden);
    ("keymap_setup.rs", 1318, "picker_wide_render_snapshot", Snapshot_golden);
    ("keymap_setup.rs", 1326, "picker_narrow_render_snapshot", Snapshot_golden);
    ("keymap_setup.rs", 1334, "picker_editor_render_snapshot", Snapshot_golden);
    ("keymap_setup.rs", 1343, "picker_custom_render_snapshot", Snapshot_golden);
    ("keymap_setup.rs", 1353, "picker_global_chord_render_snapshot", Snapshot_golden);
    ("keymap_setup.rs", 1371, "configured_global_chord_alternatives_remain_in_order", Pure_semantic);
    ("keymap_setup.rs", 1392, "action_menu_content_snapshot", Snapshot_golden);
    ("keymap_setup.rs", 1478, "action_menu_responsive_render_snapshot", Snapshot_golden);
    ("keymap_setup.rs", 1505, "action_menu_disables_clear_when_action_has_no_custom_binding", Pure_semantic);
    ("keymap_setup.rs", 1539, "capture_view_snapshot", Snapshot_golden);
    ("keymap_setup.rs", 1557, "debug_view_initial_snapshot", Snapshot_golden);
    ("keymap_setup.rs", 1567, "debug_view_shows_delayed_missing_key_hint", Snapshot_golden);
    ("keymap_setup.rs", 1577, "debug_view_reports_detected_key_and_matching_actions", Snapshot_golden);
    ("keymap_setup.rs", 1589, "debug_view_uses_custom_binding_source", Snapshot_golden);
    ("keymap_setup.rs", 1605, "debug_view_labels_custom_global_fallback_source", Pure_semantic);
    ("keymap_setup.rs", 1619, "capture_completion_returns_to_selected_keymap_picker_row", Mock_io);
    ("keymap_setup.rs", 1701, "clear_completion_returns_to_selected_keymap_picker_row", Mock_io);
    ("keymap_setup.rs", 1768, "replace_one_completion_drops_focused_keymap_submenus", Mock_io);
    ("keymap_setup.rs", 1815, "key_capture_serializes_modifier_order_for_config", Pure_semantic);
    ("keymap_setup.rs", 1828, "key_capture_serializes_special_keys", Pure_semantic);
    ("keymap_setup.rs", 1844, "key_capture_serializes_function_keys_through_f24", Pure_semantic);
    ("keymap_setup.rs", 1860, "key_capture_serializes_c0_control_chars_as_ctrl_bindings", Pure_semantic);
    ("keymap_setup.rs", 1885, "key_capture_serializes_minus_as_named_key", Pure_semantic);
    ("keymap_setup.rs", 1904, "replacement_sets_single_binding", Pure_semantic);
    ("keymap_setup.rs", 1918, "replace_all_collapses_multi_binding_to_single", Pure_semantic);
    ("keymap_setup.rs", 1955, "add_alternate_grows_single_binding", Pure_semantic);
    ("keymap_setup.rs", 1986, "add_alternate_grows_default_multi_binding", Pure_semantic);
    ("keymap_setup.rs", 2018, "add_alternate_preserves_super_default_binding", Pure_semantic);
    ("keymap_setup.rs", 2037, "add_alternate_duplicate_is_noop", Pure_semantic);
    ("keymap_setup.rs", 2058, "replace_one_preserves_other_bindings", Pure_semantic);
    ("keymap_setup.rs", 2098, "replace_one_deduplicates_replacement", Pure_semantic);
    ("keymap_setup.rs", 2137, "replace_one_rejects_stale_old_key", Pure_semantic);
    ("keymap_setup.rs", 2156, "clear_removes_custom_binding", Pure_semantic);
    ("keymap_setup.rs", 2174, "replacement_rejects_unknown_action", Pure_semantic);
    ("chords_tests.rs", 35, "conversation_only_reserves_standalone_keys_copy_and_quit_shortcuts", Pure_semantic);
    ("chords_tests.rs", 73, "conversation_only_prefixes_cannot_silently_replace_existing_shortcuts", Pure_semantic);
    ("chords_tests.rs", 93, "rejects_fixed_resume_picker_keys_inside_list_chords", Pure_semantic);
    ("chords_tests.rs", 111, "rejects_ctrl_c_inside_approval_chords", Pure_semantic);
    ("chords_tests.rs", 122, "resolves_chords_for_actions_in_different_contexts", Pure_semantic);
    ("chords_tests.rs", 152, "default_vim_jump_top_uses_contextual_gg_chords", Pure_semantic);
    ("chords_tests.rs", 193, "default_vim_jump_chords_yield_to_configured_singles_and_chords", Pure_semantic);
    ("chords_tests.rs", 211, "vim_jump_top_supports_single_and_custom_chord_remaps", Pure_semantic);
    ("chords_tests.rs", 228, "composer_chord_inherits_global_fallback", Pure_semantic);
    ("chords_tests.rs", 242, "allows_shared_prefixes_with_distinct_completions", Pure_semantic);
    ("chords_tests.rs", 288, "allows_super_modified_character_prefixes_and_leaders", Pure_semantic);
    ("chords_tests.rs", 299, "allows_plain_prefixes_in_vim_and_repeated_chords_in_all_contexts", Pure_semantic);
    ("chords_tests.rs", 310, "rejects_plain_printable_prefixes_outside_vim", Pure_semantic);
    ("chords_tests.rs", 321, "rejects_prefixes_that_shadow_overlapping_single_bindings", Pure_semantic);
    ("chords_tests.rs", 332, "permits_the_same_chord_in_non_overlapping_contexts", Pure_semantic);
    ("chords_tests.rs", 342, "rejects_duplicate_chords_in_overlapping_contexts", Pure_semantic);
    ("chords_tests.rs", 355, "rejects_duplicate_chat_and_list_chords_used_by_request_user_input", Pure_semantic);
    ("chords_tests.rs", 368, "normalizes_ctrl_slash_terminal_aliases", Pure_semantic);
    ("chords_tests.rs", 379, "rejects_alias_equivalent_duplicate_chords", Pure_semantic);
    ("chords_tests.rs", 392, "rejects_plain_escape_inside_a_chord", Pure_semantic);
    ("chords_tests.rs", 402, "rejects_reserved_interrupt_keys_inside_a_main_chord", Pure_semantic);
    ("chords_tests.rs", 413, "rejects_unix_suspend_key_in_any_chord_stroke", Pure_semantic);
    ("chords_tests.rs", 427, "rejects_windows_altgr_prefixes_outside_vim", Platform_blocked);
    ("chords_tests.rs", 438, "dispatch_tokens_are_unique_and_cover_the_action_inventory", Pure_semantic);
    ("chords_tests.rs", 454, "physical_dispatch_tokens_do_not_clear_pending_chords", Pure_semantic);
    ("chords_tests.rs", 488, "matching_chords_dispatches_the_active_context_action", Pure_semantic);
    ("chords_tests.rs", 534, "matcher_cancels_on_escape_context_change_and_timeout", Mock_io);
    ("chords_tests.rs", 574, "context_transition_discards_prefix_before_routing_the_next_stroke", Pure_semantic);
    ("chords_tests.rs", 606, "activity_context_preserves_list_chords_and_its_remapped_focus_toggle", Pure_semantic);
    ("chords_tests.rs", 674, "warning_context_keeps_local_chords_ahead_of_copy_and_hides_unreachable_hints", Pure_semantic);
    ("chords_tests.rs", 698, "cloud_picker_preserves_composer_undo_and_stays_hidden_in_edit_only_popups", Pure_semantic);
    ("chords_tests.rs", 712, "composer_undo_defaults_yield_without_shadowing_vim_redo", Pure_semantic);
  ]

let count cls =
  List.fold_left
    (fun acc (_, _, _, c) -> if c = cls then acc + 1 else acc)
    0 entries

let skipped_platform_blocked = count Platform_blocked

let census_pin =
  List.length entries = 81
  && count Pure_semantic = 58
  && count Mock_io = 4
  && count Render_frame = 0
  && count Snapshot_golden = 18
  && count Platform_blocked = 1
  && skipped_platform_blocked = 1
