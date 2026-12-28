(* Unit-test surface, tui support round 5 line F census
   (2026-12-27).  Keymap/terminal/theme/statusline cluster
   on the round-4 integrated base (registered 3,972,
   residual 3,435 of 7,407): key_hint 12 + key_hint labels
   2 + keymap conflict 10 + consent 2 + global find 2 +
   navigation 1 + select transcript 3 + unicode 8 + voice
   8 + keymap_setup capture 8 + menu 2 + picker 1 +
   terminal keyboard modes 15 + style/theme 6 + statusline
   metrics 2 + status-line settings 3 = 85 gross, all net
   new (every name checked against all prior
   codex_unit_test_*census*.ml and the verdicts registry at
   a8465e07: 0 already mapped; round-2 terminal/theme/
   statusline and round-3 keymap.rs clusters avoided).
   Lion four-way: Pure_semantic = A 63, Mock_io = B 16
   (channel/capture harness, chord dispatch, child-process
   colour depth, metrics collector, config-file save/reload
   mocked, assertions pinned), Snapshot_golden = D 6
   (capture/menu/picker/hint frames pinned on state and
   wording only, golden format frozen, never auto-accepted),
   Platform_blocked = C 0 whole tests (the cfg(windows)
   AltGr arms inside has_ctrl_or_alt and
   voice_toggle_reserves_text_input are skip-counted arms,
   never fake-cleared; the cfg(unix) ctrl-z suspend arm
   runs on this Linux host).  Dual caliber, never mixed:
   A+B semantic pins 79 versus D snapshot entries 6.
   Census alone does not reduce the residual; executable
   pins live in
   codex_unit_test_keymap_terminal_theme_statusline_checks. *)

type classification =
  | Pure_semantic
  | Mock_io
  | Render_frame
  | Snapshot_golden
  | Platform_blocked

let files =
  [
    "src/key_hint.rs";
    "src/key_hint_label_tests.rs";
    "src/keymap/conflict_tests.rs";
    "src/keymap/consent_tests.rs";
    "src/keymap/global_find_tests.rs";
    "src/keymap/navigation_tests.rs";
    "src/keymap/select_transcript_tests.rs";
    "src/keymap/unicode_tests.rs";
    "src/keymap/voice_tests.rs";
    "src/keymap_setup/capture_tests.rs";
    "src/keymap_setup/menu_tests.rs";
    "src/keymap_setup/picker_tests.rs";
    "src/terminal_capabilities/keyboard_modes.rs";
    "src/style.rs";
    "src/statusline_metrics_tests.rs";
    "src/app/status_line_settings_tests.rs";
  ]

let entries =
  [
    ("src/key_hint.rs", 394, "is_press_accepts_press_and_repeat_but_rejects_release", Pure_semantic);
    ("src/key_hint.rs", 414, "keybinding_list_ext_matches_any_binding", Pure_semantic);
    ("src/key_hint.rs", 423, "super_char_event_is_not_plain_text", Pure_semantic);
    ("src/key_hint.rs", 431, "shifted_letter_binding_matches_uppercase_char_events", Pure_semantic);
    ("src/key_hint.rs", 440, "shift_letter_binding_preserves_other_modifiers_with_uppercase_compat", Pure_semantic);
    ("src/key_hint.rs", 450, "shift_letter_binding_does_not_match_plain_lowercase_or_other_uppercase", Pure_semantic);
    ("src/key_hint.rs", 458, "ctrl_letter_binding_matches_c0_control_char_events", Pure_semantic);
    ("src/key_hint.rs", 466, "ctrl_bindings_match_all_supported_c0_control_char_events", Pure_semantic);
    ("src/key_hint.rs", 517, "ctrl_binding_does_not_match_ambiguous_c0_escape_or_delete", Pure_semantic);
    ("src/key_hint.rs", 529, "history_search_ctrl_bindings_match_c0_control_char_events", Pure_semantic);
    ("src/key_hint.rs", 541, "ctrl_alt_sets_both_modifiers", Pure_semantic);
    ("src/key_hint.rs", 552, "has_ctrl_or_alt_checks_supported_modifier_combinations", Pure_semantic);
    ("src/key_hint_label_tests.rs", 11, "modifier_combinations_stay_compact_inside_chords", Pure_semantic);
    ("src/key_hint_label_tests.rs", 33, "hint_cells_remain_readable_across_terminal_palettes", Snapshot_golden);
    ("src/keymap/conflict_tests.rs", 10, "chat_scroll_reserves_ctrl_space_for_transcript_selection", Pure_semantic);
    ("src/keymap/conflict_tests.rs", 26, "chat_scroll_bindings_respect_editor_shortcuts", Pure_semantic);
    ("src/keymap/conflict_tests.rs", 51, "chat_scroll_bindings_respect_vim_search_shortcuts", Pure_semantic);
    ("src/keymap/conflict_tests.rs", 66, "chat_scroll_shortcuts_are_independent_of_pager_shortcuts", Pure_semantic);
    ("src/keymap/conflict_tests.rs", 78, "conflicting_contexts_report_the_first_conflict_in_validation_order", Pure_semantic);
    ("src/keymap/conflict_tests.rs", 110, "new_agents_defaults_preserve_existing_custom_bindings", Pure_semantic);
    ("src/keymap/conflict_tests.rs", 159, "activity_default_preserves_configured_keys_and_prefixes", Pure_semantic);
    ("src/keymap/conflict_tests.rs", 182, "explicit_activity_remapping_and_unbinding_replace_all_defaults", Pure_semantic);
    ("src/keymap/conflict_tests.rs", 214, "warnings_defaults_preserve_custom_keys_and_chord_prefixes", Pure_semantic);
    ("src/keymap/conflict_tests.rs", 226, "agents_search_keeps_unshadowed_fallbacks", Pure_semantic);
    ("src/keymap/consent_tests.rs", 8, "consent_actions_reject_ambiguous_unicode_strokes", Pure_semantic);
    ("src/keymap/consent_tests.rs", 61, "unicode_control_bindings_remain_available_outside_consent", Pure_semantic);
    ("src/keymap/global_find_tests.rs", 8, "global_find_resolves_remaps_unbinding_and_dispatch_in_main_and_activity_contexts", Mock_io);
    ("src/keymap/global_find_tests.rs", 58, "new_find_defaults_yield_to_existing_keys_and_prefixes_but_explicit_conflicts_fail", Pure_semantic);
    ("src/keymap/navigation_tests.rs", 7, "only_unreserved_right_motions_open_tasks", Pure_semantic);
    ("src/keymap/select_transcript_tests.rs", 32, "select_transcript_uses_the_shared_leader_in_main_activity_and_overlay_contexts", Mock_io);
    ("src/keymap/select_transcript_tests.rs", 48, "select_transcript_can_be_remapped_or_unbound", Pure_semantic);
    ("src/keymap/select_transcript_tests.rs", 71, "default_select_suffix_yields_but_explicit_conflicts_fail", Pure_semantic);
    ("src/keymap/unicode_tests.rs", 21, "built_in_aliases_preserve_primary_hints_and_startup_validity", Pure_semantic);
    ("src/keymap/unicode_tests.rs", 54, "shifted_unicode_config_matches_terminal_events_and_capture", Pure_semantic);
    ("src/keymap/unicode_tests.rs", 106, "unicode_matching_aliases_deduplicate_and_conflict_consistently", Pure_semantic);
    ("src/keymap/unicode_tests.rs", 116, "reserved_shift_tab_rejects_configured_chords_and_leader", Pure_semantic);
    ("src/keymap/unicode_tests.rs", 133, "built_in_sidebar_shift_tab_completes_for_both_terminal_encodings", Pure_semantic);
    ("src/keymap/unicode_tests.rs", 156, "unicode_aliases_conflict_across_vim_search_contexts", Pure_semantic);
    ("src/keymap/unicode_tests.rs", 176, "unicode_aliases_conflict_in_chord_prefixes_and_completions", Pure_semantic);
    ("src/keymap/unicode_tests.rs", 189, "unicode_case_folding_preserves_scalar_and_consent_boundaries", Pure_semantic);
    ("src/keymap/voice_tests.rs", 9, "voice_mute_resolves_custom_bindings_unbinding_and_visible_hints", Pure_semantic);
    ("src/keymap/voice_tests.rs", 28, "voice_mute_default_yields_to_existing_shortcuts_and_chord_prefixes", Pure_semantic);
    ("src/keymap/voice_tests.rs", 57, "voice_mute_chord_dispatches_only_in_its_active_context", Mock_io);
    ("src/keymap/voice_tests.rs", 85, "voice_toggle_resolves_custom_bindings_unbinding_and_visible_hints", Pure_semantic);
    ("src/keymap/voice_tests.rs", 104, "voice_toggle_default_yields_to_existing_shortcuts_and_chord_prefixes", Pure_semantic);
    ("src/keymap/voice_tests.rs", 136, "global_voice_toggle_yields_to_overlay_bindings", Pure_semantic);
    ("src/keymap/voice_tests.rs", 176, "voice_toggle_chord_dispatches_in_overview_without_an_active_voice_session", Mock_io);
    ("src/keymap/voice_tests.rs", 215, "voice_toggle_reserves_text_input", Pure_semantic);
    ("src/keymap_setup/capture_tests.rs", 64, "chord_capture_instruction_snapshots", Snapshot_golden);
    ("src/keymap_setup/capture_tests.rs", 85, "chord_capture_instructions_wrap_to_narrow_panes", Snapshot_golden);
    ("src/keymap_setup/capture_tests.rs", 120, "captures_repeated_strokes_but_ignores_auto_repeat", Mock_io);
    ("src/keymap_setup/capture_tests.rs", 155, "modified_escape_is_captured_as_a_chord_stroke", Mock_io);
    ("src/keymap_setup/capture_tests.rs", 193, "replacing_one_list_binding_with_chord_preserves_other_alternatives", Mock_io);
    ("src/keymap_setup/capture_tests.rs", 260, "physical_cancel_capture_warns_and_allows_another_list_key", Snapshot_golden);
    ("src/keymap_setup/capture_tests.rs", 317, "capture_preserves_unicode_keys_without_a_list_cancellation_conflict", Mock_io);
    ("src/keymap_setup/capture_tests.rs", 362, "formatting_character_capture_keeps_the_view_open", Mock_io);
    ("src/keymap_setup/menu_tests.rs", 68, "child_menu_hints_and_actions_follow_configured_list_bindings", Mock_io);
    ("src/keymap_setup/menu_tests.rs", 101, "disabled_reason_wraps_in_the_description_column", Snapshot_golden);
    ("src/keymap_setup/picker_tests.rs", 15, "tabs_and_search_keep_production_picker_geometry_stable", Snapshot_golden);
    ("src/terminal_capabilities/keyboard_modes.rs", 420, "keyboard_enhancement_suppresses_release_reporting_for_iterm", Pure_semantic);
    ("src/terminal_capabilities/keyboard_modes.rs", 432, "keyboard_enhancement_suppresses_release_reporting_for_ghostty", Pure_semantic);
    ("src/terminal_capabilities/keyboard_modes.rs", 444, "keyboard_enhancement_preserves_repeat_reporting_for_kitty", Pure_semantic);
    ("src/terminal_capabilities/keyboard_modes.rs", 456, "keyboard_enhancement_preserves_repeat_reporting_for_csi_u_tmux", Pure_semantic);
    ("src/terminal_capabilities/keyboard_modes.rs", 468, "keyboard_enhancement_preserves_shift_enter_for_xterm_tmux", Pure_semantic);
    ("src/terminal_capabilities/keyboard_modes.rs", 480, "keyboard_enhancement_preserves_repeat_reporting_for_unknown_terminals", Pure_semantic);
    ("src/terminal_capabilities/keyboard_modes.rs", 492, "keyboard_enhancement_uses_conservative_flags_when_tmux_format_is_unknown", Pure_semantic);
    ("src/terminal_capabilities/keyboard_modes.rs", 504, "keyboard_enhancement_env_flag_parses_common_values", Pure_semantic);
    ("src/terminal_capabilities/keyboard_modes.rs", 516, "keyboard_enhancement_auto_disables_for_vscode_or_unknown_in_wsl", Pure_semantic);
    ("src/terminal_capabilities/keyboard_modes.rs", 535, "keyboard_enhancement_env_flag_overrides_auto_detection", Pure_semantic);
    ("src/terminal_capabilities/keyboard_modes.rs", 555, "tmux_session_detection_accepts_tmux_or_tmux_pane", Pure_semantic);
    ("src/terminal_capabilities/keyboard_modes.rs", 567, "tmux_modify_other_keys_only_requests_confirmed_csi_u_format", Pure_semantic);
    ("src/terminal_capabilities/keyboard_modes.rs", 590, "reset_keyboard_enhancement_flags_clears_all_pushed_levels", Pure_semantic);
    ("src/terminal_capabilities/keyboard_modes.rs", 595, "enable_modify_other_keys_requests_xterm_keyboard_reporting", Pure_semantic);
    ("src/terminal_capabilities/keyboard_modes.rs", 600, "disable_modify_other_keys_resets_xterm_keyboard_reporting", Pure_semantic);
    ("src/style.rs", 406, "status_colors_preserve_light_terminal_themes", Pure_semantic);
    ("src/style.rs", 434, "status_colors_preserve_ansi16_and_no_color_fallbacks", Pure_semantic);
    ("src/style.rs", 454, "theme_accents_respect_terminal_color_depth", Mock_io);
    ("src/style.rs", 509, "table_separator_blends_toward_dark_background", Pure_semantic);
    ("src/style.rs", 520, "table_separator_blends_toward_light_background", Pure_semantic);
    ("src/style.rs", 531, "table_separator_dims_when_palette_aware_color_is_unavailable", Pure_semantic);
    ("src/statusline_metrics_tests.rs", 62, "custom_resources_and_otlp_headers_suppress_builtin_reporting", Mock_io);
    ("src/statusline_metrics_tests.rs", 89, "metrics_use_launch_settings_and_skip_custom_builtin_resources", Mock_io);
    ("src/app/status_line_settings_tests.rs", 14, "remote_session_saves_to_the_active_local_profile", Mock_io);
    ("src/app/status_line_settings_tests.rs", 103, "failed_write_preserves_the_file_and_the_live_selection", Mock_io);
    ("src/app/status_line_settings_tests.rs", 145, "reloading_the_local_provider_preserves_the_server_feature_gate", Mock_io);
  ]

let count cls =
  List.fold_left
    (fun acc (_, _, _, c) -> if c = cls then acc + 1 else acc)
    0 entries

let skipped_platform_blocked = count Platform_blocked

let census_pin =
  List.length entries = 85
  && count Pure_semantic = 63
  && count Mock_io = 16
  && count Render_frame = 0
  && count Snapshot_golden = 6
  && count Platform_blocked = 0
  && skipped_platform_blocked = 0
