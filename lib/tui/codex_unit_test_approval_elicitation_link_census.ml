(* Unit-test surface, twenty-second expansion census
   (tui line, 2026-12-27).  Approval-gate cluster:
   approval_overlay 37 + mcp_server_elicitation 23 +
   app_link_view 23 = 83 of the 7,407 denominator.
   Lion four-way: Pure_semantic = A, Mock_io = B
   (overlay key/channel harness mocked, assertions
   pinned), Snapshot_golden = D (frame/golden format
   frozen, state/wording pinned), Platform_blocked = C
   (0: the cfg(windows) foreign-path arm in the
   apply-patch test is a data branch; the Linux arm
   runs on this host, nothing skip-counted).  Census
   alone does not reduce the residual; executable pins
   live in
   codex_unit_test_approval_elicitation_link_checks.
   Dual caliber: A+B semantic pins (61) and D snapshot
   entries (22) are reported separately, never mixed. *)

type classification =
  | Pure_semantic
  | Mock_io
  | Render_frame
  | Snapshot_golden
  | Platform_blocked

let files =
  [ "src/bottom_pane/approval_overlay.rs";
    "src/bottom_pane/mcp_server_elicitation.rs";
    "src/bottom_pane/app_link_view.rs" ]

let entries =
  [
    ("approval_overlay.rs", 1320, "approval_shortcuts_display_chords_in_configured_order", Pure_semantic);
    ("approval_overlay.rs", 1372, "ctrl_c_aborts_and_clears_queue", Mock_io);
    ("approval_overlay.rs", 1383, "configured_list_cancel_aborts_exec_approval", Mock_io);
    ("approval_overlay.rs", 1414, "configured_list_cancel_cancels_mcp_elicitation", Snapshot_golden);
    ("approval_overlay.rs", 1449, "shortcut_triggers_selection", Mock_io);
    ("approval_overlay.rs", 1467, "deny_shortcut_submits_denied_exec_decision", Mock_io);
    ("approval_overlay.rs", 1508, "approval_headers_preserve_wrapped_url_destinations", Snapshot_golden);
    ("approval_overlay.rs", 1562, "network_deny_shortcut_submits_policy_deny_decision", Mock_io);
    ("approval_overlay.rs", 1620, "resolved_request_dismisses_overlay_without_emitting_abort", Mock_io);
    ("approval_overlay.rs", 1651, "o_opens_source_thread_for_cross_thread_approval", Mock_io);
    ("approval_overlay.rs", 1685, "configured_open_thread_shortcut_opens_source_thread", Mock_io);
    ("approval_overlay.rs", 1728, "cross_thread_footer_hint_mentions_o_shortcut", Snapshot_golden);
    ("approval_overlay.rs", 1758, "exec_prefix_option_emits_execpolicy_amendment", Mock_io);
    ("approval_overlay.rs", 1812, "network_deny_forever_shortcut_is_not_bound", Mock_io);
    ("approval_overlay.rs", 1853, "header_includes_command_snippet", Pure_semantic);
    ("approval_overlay.rs", 1896, "network_exec_options_use_expected_labels_and_hide_execpolicy_amendment", Pure_semantic);
    ("approval_overlay.rs", 1932, "generic_exec_options_can_offer_allow_for_session", Pure_semantic);
    ("approval_overlay.rs", 1957, "additional_permissions_exec_options_hide_execpolicy_amendment", Pure_semantic);
    ("approval_overlay.rs", 1990, "permissions_options_use_expected_labels", Pure_semantic);
    ("approval_overlay.rs", 2008, "additional_permissions_rule_shows_non_path_file_system_entries", Pure_semantic);
    ("approval_overlay.rs", 2039, "additional_permissions_rule_uses_workspace_roots_label", Pure_semantic);
    ("approval_overlay.rs", 2066, "permissions_session_shortcut_submits_session_scope", Mock_io);
    ("approval_overlay.rs", 2086, "permissions_deny_shortcut_uses_deny_keymap", Mock_io);
    ("approval_overlay.rs", 2123, "permissions_strict_auto_review_shortcut_submits_turn_scope_with_strict_review", Mock_io);
    ("approval_overlay.rs", 2150, "additional_permissions_prompt_shows_permission_rule_line", Pure_semantic);
    ("approval_overlay.rs", 2208, "additional_permissions_prompt_snapshot", Snapshot_golden);
    ("approval_overlay.rs", 2246, "permissions_prompt_snapshot", Snapshot_golden);
    ("approval_overlay.rs", 2257, "apply_patch_prompt_with_thread_label_omits_command_line", Pure_semantic);
    ("approval_overlay.rs", 2376, "apply_patch_prompt_without_changes_shows_unavailable_destination", Snapshot_golden);
    ("approval_overlay.rs", 2395, "network_exec_prompt_title_includes_host", Snapshot_golden);
    ("approval_overlay.rs", 2457, "ctrl_shift_a_opens_fullscreen", Mock_io);
    ("approval_overlay.rs", 2478, "exec_history_cell_wraps_with_two_space_indent", Pure_semantic);
    ("approval_overlay.rs", 2509, "exec_history_cell_does_not_render_blank_action_for_empty_command", Pure_semantic);
    ("approval_overlay.rs", 2532, "network_access_command_history_uses_target_without_structured_context", Mock_io);
    ("approval_overlay.rs", 2578, "esc_cancels_mcp_elicitation", Snapshot_golden);
    ("approval_overlay.rs", 2609, "esc_still_cancels_elicitation_with_custom_overlap", Mock_io);
    ("approval_overlay.rs", 2688, "enter_sets_last_selected_index_without_dismissing", Mock_io);
    ("mcp_server_elicitation.rs", 1960, "parses_boolean_form_request", Pure_semantic);
    ("mcp_server_elicitation.rs", 2020, "empty_object_schema_uses_approval_actions", Pure_semantic);
    ("mcp_server_elicitation.rs", 2075, "empty_tool_approval_schema_uses_approval_actions", Pure_semantic);
    ("mcp_server_elicitation.rs", 2129, "tool_suggestion_meta_is_parsed_into_request_payload", Pure_semantic);
    ("mcp_server_elicitation.rs", 2162, "plugin_tool_suggestion_meta_without_install_url_is_parsed_into_request_payload", Pure_semantic);
    ("mcp_server_elicitation.rs", 2194, "tool_approval_display_params_prefer_explicit_display_order", Pure_semantic);
    ("mcp_server_elicitation.rs", 2241, "rejects_numbers_outside_integer_bounds", Pure_semantic);
    ("mcp_server_elicitation.rs", 2254, "submit_sends_accept_with_typed_content", Snapshot_golden);
    ("mcp_server_elicitation.rs", 2357, "horizontal_list_keys_move_between_select_fields", Mock_io);
    ("mcp_server_elicitation.rs", 2401, "switching_fields_clears_length_validation_flash", Mock_io);
    ("mcp_server_elicitation.rs", 2429, "text_fields_inherit_composer_chord_context_and_submit_binding", Snapshot_golden);
    ("mcp_server_elicitation.rs", 2489, "empty_tool_approval_schema_session_choice_sets_persist_meta", Mock_io);
    ("mcp_server_elicitation.rs", 2543, "empty_tool_approval_schema_always_allow_sets_persist_meta", Mock_io);
    ("mcp_server_elicitation.rs", 2597, "ctrl_c_cancels_elicitation", Mock_io);
    ("mcp_server_elicitation.rs", 2648, "queues_requests_fifo", Mock_io);
    ("mcp_server_elicitation.rs", 2730, "resolved_request_dismisses_overlay_without_emitting_events", Mock_io);
    ("mcp_server_elicitation.rs", 2799, "form_prompt_preserves_the_complete_wrapped_url_destination", Snapshot_golden);
    ("mcp_server_elicitation.rs", 2836, "boolean_form_snapshot", Snapshot_golden);
    ("mcp_server_elicitation.rs", 2876, "approval_form_tool_approval_snapshot", Snapshot_golden);
    ("mcp_server_elicitation.rs", 2907, "message_only_form_snapshot", Snapshot_golden);
    ("mcp_server_elicitation.rs", 2930, "message_only_form_with_persist_options_snapshot", Snapshot_golden);
    ("mcp_server_elicitation.rs", 2958, "approval_form_tool_approval_with_persist_options_snapshot", Snapshot_golden);
    ("mcp_server_elicitation.rs", 2988, "approval_form_tool_approval_with_param_summary_snapshot", Snapshot_golden);
    ("app_link_view.rs", 986, "codex_apps_auth_url_elicitation_builds_auth_app_link_params", Pure_semantic);
    ("app_link_view.rs", 1011, "non_codex_apps_url_elicitation_builds_generic_app_link_params", Pure_semantic);
    ("app_link_view.rs", 1048, "codex_apps_auth_url_elicitation_rejects_untrusted_urls", Pure_semantic);
    ("app_link_view.rs", 1069, "generic_url_elicitation_rejects_untrusted_urls", Pure_semantic);
    ("app_link_view.rs", 1118, "installed_app_has_toggle_action", Pure_semantic);
    ("app_link_view.rs", 1144, "regular_app_link_does_not_require_terminal_title_action", Pure_semantic);
    ("app_link_view.rs", 1167, "tool_suggestion_requires_terminal_title_action", Pure_semantic);
    ("app_link_view.rs", 1190, "horizontal_list_keys_move_action_selection", Mock_io);
    ("app_link_view.rs", 1217, "remapped_horizontal_list_keys_control_action_selection", Mock_io);
    ("app_link_view.rs", 1258, "toggle_action_sends_set_app_enabled_and_updates_label", Mock_io);
    ("app_link_view.rs", 1295, "generic_url_elicitation_resolves_without_connector_refresh", Mock_io);
    ("app_link_view.rs", 1348, "install_confirmation_does_not_split_long_url_like_token_without_scheme", Mock_io);
    ("app_link_view.rs", 1392, "install_confirmation_render_keeps_url_tail_visible_when_narrow", Mock_io);
    ("app_link_view.rs", 1445, "install_tool_suggestion_resolves_elicitation_after_confirmation", Mock_io);
    ("app_link_view.rs", 1503, "declined_tool_suggestion_resolves_elicitation_decline", Mock_io);
    ("app_link_view.rs", 1545, "enable_tool_suggestion_resolves_elicitation_after_enable", Mock_io);
    ("app_link_view.rs", 1595, "resolved_tool_suggestion_dismisses_matching_view", Mock_io);
    ("app_link_view.rs", 1624, "resolved_tool_suggestion_ignores_non_matching_request", Mock_io);
    ("app_link_view.rs", 1653, "install_suggestion_with_reason_snapshot", Snapshot_golden);
    ("app_link_view.rs", 1682, "enable_suggestion_with_reason_snapshot", Snapshot_golden);
    ("app_link_view.rs", 1711, "auth_suggestion_with_reason_snapshot", Snapshot_golden);
    ("app_link_view.rs", 1741, "generic_url_elicitation_snapshot", Snapshot_golden);
    ("app_link_view.rs", 1771, "generic_url_elicitation_confirmation_snapshot", Snapshot_golden);
  ]

let count cls =
  List.fold_left
    (fun acc (_, _, _, c) -> if c = cls then acc + 1 else acc)
    0 entries

let skipped_platform_blocked = count Platform_blocked

let census_pin =
  List.length entries = 83
  && count Pure_semantic = 26
  && count Mock_io = 35
  && count Render_frame = 0
  && count Snapshot_golden = 22
  && count Platform_blocked = 0
  && skipped_platform_blocked = 0
