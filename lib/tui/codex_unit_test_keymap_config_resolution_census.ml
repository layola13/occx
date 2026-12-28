(* Unit-test surface, tui support round 3 F census
   (2026-12-27).  Top-level keymap cluster: every test
   in src/keymap.rs = 83 of the 7,407 denominator.
   Onboarding (49) and keymap_setup/chords (81) were
   already claimed by earlier unit-test censuses, so
   this line claims the adjacent unclaimed top-level
   keymap.rs semantic cluster; every name checked
   against all prior codex_unit_test_*census*.ml and
   the verdicts registry first: 0 already mapped,
   gross = net new 83.  Lion four-way: Pure_semantic
   = A (76), Mock_io = B (7, TOML/JSON config and
   workspace-session harness mocked, assertions
   pinned), Snapshot_golden = D (0), Platform_blocked
   = C (0 whole tests; the cfg(windows) AltGr and
   ctrl-alt permission arms inside two tests are
   skip-counted arms, never fake-cleared, while the
   cfg(unix) suspend arms run on this Linux host).
   Dual caliber: A+B semantic pins 83 versus D 0,
   reported separately, never mixed.  Census alone
   does not reduce the residual; executable pins live
   in codex_unit_test_keymap_config_resolution_checks. *)

type classification =
  | Pure_semantic
  | Mock_io
  | Render_frame
  | Snapshot_golden
  | Platform_blocked

let files = [ "src/keymap.rs" ]

let entries =
  [
    ("keymap.rs", 3530, "mutating_a_fixture_preserves_shared_defaults", Pure_semantic);
    ("keymap.rs", 3543, "parses_canonical_binding", Pure_semantic);
    ("keymap.rs", 3553, "rejects_shadowing_composer_binding_in_app_scope", Pure_semantic);
    ("keymap.rs", 3564, "rejects_shadowing_composer_queue_in_app_scope", Pure_semantic);
    ("keymap.rs", 3575, "rejects_shadowing_composer_toggle_shortcuts_in_app_scope", Pure_semantic);
    ("keymap.rs", 3586, "rejects_shadowing_editor_binding_in_main_scope", Pure_semantic);
    ("keymap.rs", 3597, "rejects_shadowing_editor_binding_from_outer_main_handler", Pure_semantic);
    ("keymap.rs", 3608, "rejects_shadowing_approval_binding_in_app_scope", Pure_semantic);
    ("keymap.rs", 3618, "rejects_shadowing_list_binding_in_app_scope", Pure_semantic);
    ("keymap.rs", 3628, "supports_string_or_array_bindings", Pure_semantic);
    ("keymap.rs", 3648, "deduplicates_repeated_bindings_while_preserving_first_seen_order", Pure_semantic);
    ("keymap.rs", 3667, "falls_back_to_global_binding_when_context_override_is_not_set", Pure_semantic);
    ("keymap.rs", 3679, "invalid_global_open_transcript_binding_reports_global_path", Pure_semantic);
    ("keymap.rs", 3688, "invalid_global_open_external_editor_binding_reports_global_path", Pure_semantic);
    ("keymap.rs", 3697, "permission_shortcuts_reserve_plain_text", Pure_semantic);
    ("keymap.rs", 3735, "defaults_include_reassignable_main_surface_actions", Pure_semantic);
    ("keymap.rs", 3777, "defaults_include_list_page_and_jump_actions", Pure_semantic);
    ("keymap.rs", 3834, "configured_main_surface_bindings_prune_reasoning_fallback_aliases", Pure_semantic);
    ("keymap.rs", 3857, "explicit_reasoning_binding_still_conflicts_with_editor_binding", Pure_semantic);
    ("keymap.rs", 3866, "configured_legacy_list_bindings_prune_new_default_overlaps", Pure_semantic);
    ("keymap.rs", 3889, "configured_legacy_list_bindings_can_prune_all_new_default_keys", Pure_semantic);
    ("keymap.rs", 3909, "explicit_new_list_bindings_still_conflict_with_legacy_bindings", Pure_semantic);
    ("keymap.rs", 3918, "configured_app_bindings_prune_new_list_default_overlaps", Pure_semantic);
    ("keymap.rs", 3932, "configured_approval_bindings_prune_new_list_default_overlaps", Pure_semantic);
    ("keymap.rs", 3946, "explicit_new_list_bindings_still_conflict_with_configured_approval_bindings", Pure_semantic);
    ("keymap.rs", 3955, "configured_legacy_vim_normal_bindings_prune_new_change_operator_default", Pure_semantic);
    ("keymap.rs", 3969, "explicit_new_vim_normal_binding_still_conflicts_with_legacy_binding", Pure_semantic);
    ("keymap.rs", 3978, "explicit_replace_mode_binding_conflicts_with_legacy_binding", Pure_semantic);
    ("keymap.rs", 3987, "configured_legacy_vim_normal_bindings_prune_new_substitute_default", Pure_semantic);
    ("keymap.rs", 4001, "explicit_new_vim_normal_substitute_binding_still_conflicts_with_legacy_binding", Pure_semantic);
    ("keymap.rs", 4010, "configured_legacy_vim_normal_bindings_prune_new_replace_default", Pure_semantic);
    ("keymap.rs", 4024, "configured_substitute_binding_prunes_new_replace_default", Pure_semantic);
    ("keymap.rs", 4038, "configured_vim_normal_chord_prefix_prunes_new_replace_default", Pure_semantic);
    ("keymap.rs", 4052, "explicit_new_vim_normal_replace_binding_still_conflicts_with_legacy_binding", Pure_semantic);
    ("keymap.rs", 4061, "configured_legacy_vim_normal_bindings_prune_new_repeat_default", Pure_semantic);
    ("keymap.rs", 4071, "configured_legacy_vim_bindings_prune_new_navigation_defaults", Pure_semantic);
    ("keymap.rs", 4089, "explicit_vim_navigation_binding_still_conflicts_with_legacy_binding", Pure_semantic);
    ("keymap.rs", 4105, "vim_count_digits_reject_bindings_and_chord_prefixes", Pure_semantic);
    ("keymap.rs", 4153, "vim_search_preserves_custom_motion_bindings", Pure_semantic);
    ("keymap.rs", 4174, "configured_vim_normal_chord_prefix_prunes_new_repeat_default", Pure_semantic);
    ("keymap.rs", 4188, "configured_legacy_bindings_prune_new_vim_defaults", Mock_io);
    ("keymap.rs", 4228, "configured_vim_actions_resolve_chords_and_unbindings", Mock_io);
    ("keymap.rs", 4252, "explicit_vim_history_bindings_still_conflict_with_legacy_bindings", Pure_semantic);
    ("keymap.rs", 4265, "explicit_empty_arrays_unbind_vim_history_actions", Pure_semantic);
    ("keymap.rs", 4277, "configured_legacy_vim_operator_bindings_prune_new_text_object_defaults", Pure_semantic);
    ("keymap.rs", 4297, "explicit_new_vim_operator_binding_still_conflicts_with_legacy_binding", Pure_semantic);
    ("keymap.rs", 4306, "invalid_global_copy_binding_reports_global_path", Pure_semantic);
    ("keymap.rs", 4315, "rejects_conflicting_editor_bindings", Pure_semantic);
    ("keymap.rs", 4324, "rejects_conflicting_pager_bindings", Pure_semantic);
    ("keymap.rs", 4333, "rejects_conflicting_list_bindings", Pure_semantic);
    ("keymap.rs", 4348, "rejects_conflicting_list_page_and_jump_bindings", Pure_semantic);
    ("keymap.rs", 4357, "rejects_conflicting_approval_bindings", Pure_semantic);
    ("keymap.rs", 4366, "rejects_conflicting_approval_deny_binding", Pure_semantic);
    ("keymap.rs", 4375, "rejects_conflicting_approval_overlay_accept_binding", Pure_semantic);
    ("keymap.rs", 4383, "rejects_conflicting_approval_overlay_cancel_binding", Pure_semantic);
    ("keymap.rs", 4391, "reassignable_fixed_shortcuts_conflict_until_original_action_is_unbound", Pure_semantic);
    ("keymap.rs", 4403, "kill_whole_line_can_be_assigned_without_default_binding", Pure_semantic);
    ("keymap.rs", 4419, "kill_whole_line_conflicts_until_kill_line_start_is_unbound", Pure_semantic);
    ("keymap.rs", 4434, "toggle_fast_mode_can_be_assigned_without_default_binding", Pure_semantic);
    ("keymap.rs", 4450, "toggle_fast_mode_conflicts_with_existing_main_surface_bindings", Pure_semantic);
    ("keymap.rs", 4458, "agents_overview_can_be_remapped_and_rejects_conflicts", Pure_semantic);
    ("keymap.rs", 4590, "grouping_yields_to_a_workspace_chord_only_when_active", Mock_io);
    ("keymap.rs", 4605, "agents_resume_default_yields_to_existing_custom_shortcuts", Pure_semantic);
    ("keymap.rs", 4619, "toggle_side_conversation_can_be_remapped_and_rejects_conflicts", Mock_io);
    ("keymap.rs", 4670, "toggle_side_conversation_default_yields_to_existing_configured_bindings", Mock_io);
    ("keymap.rs", 4715, "pane_binding_only_shadows_side_toggle_in_workspace_sessions", Mock_io);
    ("keymap.rs", 4729, "explicit_side_toggle_rejects_legacy_ctrl_slash_alias_conflicts", Pure_semantic);
    ("keymap.rs", 4738, "rejects_main_bindings_that_collide_with_remaining_fixed_shortcuts", Pure_semantic);
    ("keymap.rs", 4746, "interrupt_turn_allows_backtrack_escape_and_can_be_remapped_or_unbound", Pure_semantic);
    ("keymap.rs", 4767, "interrupt_turn_rejects_other_fixed_shortcuts", Pure_semantic);
    ("keymap.rs", 4775, "interrupt_turn_rejects_request_user_input_question_navigation_bindings", Pure_semantic);
    ("keymap.rs", 4784, "interrupt_turn_rejects_question_back_and_skip_bindings", Pure_semantic);
    ("keymap.rs", 4806, "rejects_pager_bindings_that_collide_with_transcript_backtrack_keys", Pure_semantic);
    ("keymap.rs", 4814, "parses_function_keys_and_rejects_out_of_range_function_keys", Pure_semantic);
    ("keymap.rs", 4827, "parses_all_named_non_character_keys", Pure_semantic);
    ("keymap.rs", 4855, "rejects_modifier_only_and_nonnumeric_function_key_specs", Pure_semantic);
    ("keymap.rs", 4861, "parses_minus_alias_and_legacy_literal_minus", Pure_semantic);
    ("keymap.rs", 4877, "explicit_empty_array_unbinds_action", Mock_io);
    ("keymap.rs", 4902, "raw_output_toggle_defaults_to_alt_r", Pure_semantic);
    ("keymap.rs", 4911, "raw_output_toggle_can_be_remapped", Pure_semantic);
    ("keymap.rs", 4924, "default_editor_insert_newline_includes_current_aliases", Pure_semantic);
    ("keymap.rs", 4939, "primary_binding_returns_first_or_none", Pure_semantic);
    ("keymap.rs", 4952, "defaults_pass_conflict_validation", Pure_semantic);
  ]

let count cls =
  List.fold_left
    (fun acc (_, _, _, c) -> if c = cls then acc + 1 else acc)
    0 entries

let skipped_platform_blocked = count Platform_blocked

let census_pin =
  List.length entries = 83
  && count Pure_semantic = 76
  && count Mock_io = 7
  && count Render_frame = 0
  && count Snapshot_golden = 0
  && count Platform_blocked = 0
  && skipped_platform_blocked = 0
