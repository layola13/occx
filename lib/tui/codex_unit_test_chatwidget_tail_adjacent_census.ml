(* Unit-test surface, tui support round 6 line C census
   (2026-12-27).  Chatwidget tail + adjacent unclaimed
   A/B semantic clusters, read from the verdicts
   registry: chatwidget small tail 11 (statusline
   contract 1, collaboration catalog 2, config error 1,
   gateway notice 1, home cleanup 1, quick dials 3,
   review picker 1, skills summary 1) + inline
   visualization 20 + external editor 15 + turn-end
   questions 11 + temporary structured request 7 +
   task mentions 6 + local settings 8 + tool output 8
   = 86 gross of 7,407.  Checked by name against every
   prior codex_unit_test_*census*.ml, the verdicts
   registry and COVERAGE.md: none was mapped before.
   One cfg(windows) external-editor test is platform
   blocked (C), never fake-cleared, so net new = 85.
   Lion four-way below; dual caliber, never mixed:
   A+B semantic 74 (A 30 + B 44) versus D snapshot
   frozen 11, plus C blocked 1.  Pin/live dual count:
   executable pins 85, live-wired 0 (registered unwired
   gap: live loops do not yet delegate to the new
   state module).  Census alone does not reduce the
   residual; pins live in
   codex_unit_test_chatwidget_tail_adjacent_checks. *)

type classification =
  | Pure_semantic
  | Mock_io
  | Render_frame
  | Snapshot_golden
  | Platform_blocked

let files =
  [
    "src/chatwidget/statusline_contract_tests.rs";
    "src/chatwidget/tests/collaboration_catalog_tests.rs";
    "src/chatwidget/tests/config_errors_tests.rs";
    "src/chatwidget/tests/gateway_organization_notice_tests.rs";
    "src/chatwidget/tests/home_cleanup_tests.rs";
    "src/chatwidget/tests/quick_dials_tests.rs";
    "src/chatwidget/tests/review_picker_tests.rs";
    "src/chatwidget/tests/skills_summary_tests.rs";
    "src/inline_visualization_tests.rs";
    "src/external_editor_tests.rs";
    "src/turn_end_questions_tests.rs";
    "src/temporary_structured_request_tests.rs";
    "src/task_mentions_tests.rs";
    "src/local_settings_tests.rs";
    "src/tool_output_tests.rs";
  ]

let entries =
  [
    ("statusline_contract_tests.rs", 16, "ui_extensions_reference_in_statusline_skill", Mock_io);
    ("collaboration_catalog_tests.rs", 6, "collaboration_catalog_selection_clears_restored_prompt_and_survives_model_refresh", Mock_io);
    ("collaboration_catalog_tests.rs", 60, "collaboration_catalog_unavailable_preserves_task_and_plan_input", Mock_io);
    ("config_errors_tests.rs", 3, "chained_config_error_wraps_in_history_snapshot", Snapshot_golden);
    ("gateway_organization_notice_tests.rs", 7, "informational_notice", Mock_io);
    ("home_cleanup_tests.rs", 6, "widget_homes_remain_isolated_until_their_owners_drop", Mock_io);
    ("quick_dials_tests.rs", 7, "openai_api_key_can_recall_unadvertised_flex_without_suggesting_it", Mock_io);
    ("quick_dials_tests.rs", 36, "current_settings_offer_model_permissions_and_status_layouts", Snapshot_golden);
    ("quick_dials_tests.rs", 169, "saved_quick_dials_save_and_clear_picker_snapshots", Snapshot_golden);
    ("review_picker_tests.rs", 6, "review_picker_filtered_accept_and_cancel_preserve_parent_and_draft", Mock_io);
    ("skills_summary_tests.rs", 7, "manage_skills_summary_snapshot", Snapshot_golden);
    ("inline_visualization_tests.rs", 25, "unterminated_visualization_preview_uses_the_stream_context", Mock_io);
    ("inline_visualization_tests.rs", 43, "granted_visualization_root_overrides_thread_id_derived_root", Mock_io);
    ("inline_visualization_tests.rs", 66, "viewer_cache_must_be_protected", Mock_io);
    ("inline_visualization_tests.rs", 123, "rewrites_complete_directive_to_trusted_static_file_placeholder", Pure_semantic);
    ("inline_visualization_tests.rs", 162, "hides_incomplete_streaming_directive", Pure_semantic);
    ("inline_visualization_tests.rs", 173, "hides_incomplete_streaming_content_reference", Pure_semantic);
    ("inline_visualization_tests.rs", 186, "unavailable_or_invalid_content_reference_has_explicit_fallback", Pure_semantic);
    ("inline_visualization_tests.rs", 208, "unavailable_artifact_has_explicit_fallback", Pure_semantic);
    ("inline_visualization_tests.rs", 221, "rejects_parent_path_and_non_html_file", Pure_semantic);
    ("inline_visualization_tests.rs", 237, "rejects_oversized_fragment", Pure_semantic);
    ("inline_visualization_tests.rs", 255, "viewer_materializes_sandboxed_static_document", Snapshot_golden);
    ("inline_visualization_tests.rs", 289, "viewer_embeds_interactive_controls", Snapshot_golden);
    ("inline_visualization_tests.rs", 343, "viewer_reuses_path_and_refreshes_static_document", Mock_io);
    ("inline_visualization_tests.rs", 388, "finalized_agent_cell_replays_visualization_link", Snapshot_golden);
    ("inline_visualization_tests.rs", 478, "transcript_overlay_remeasures_visualization_when_artifact_becomes_available", Snapshot_golden);
    ("inline_visualization_tests.rs", 535, "question_titles_have_independent_code_fences", Mock_io);
    ("inline_visualization_tests.rs", 558, "agent_code_blocks_preserve_visualization_directive_literals", Snapshot_golden);
    ("inline_visualization_tests.rs", 578, "streaming_hides_partial_directive_and_renders_completed_link", Mock_io);
    ("inline_visualization_tests.rs", 611, "visualization_link_uses_the_artifact_name", Pure_semantic);
    ("inline_visualization_tests.rs", 641, "user_markdown_keeps_directive_literal", Pure_semantic);
    ("external_editor_tests.rs", 51, "editor_directory_is_inside_isolated_codex_home", Mock_io);
    ("external_editor_tests.rs", 69, "editor_directory_rejects_writable_home_editor_and_parent", Mock_io);
    ("external_editor_tests.rs", 87, "editor_directory_rejects_writable_descendant", Mock_io);
    ("external_editor_tests.rs", 97, "editor_directory_rejects_read_only_carveout_with_writable_parent", Mock_io);
    ("external_editor_tests.rs", 120, "editor_directory_rejects_preexisting_symlink", Mock_io);
    ("external_editor_tests.rs", 134, "editor_directory_rejects_writable_codex_home_alias", Mock_io);
    ("external_editor_tests.rs", 149, "editor_directory_rejects_writable_codex_home_alias_target", Mock_io);
    ("external_editor_tests.rs", 170, "editor_directory_uses_protected_workspace_fallback_with_default_temporary_grants", Mock_io);
    ("external_editor_tests.rs", 202, "editor_directory_rejects_explicitly_writable_workspace_fallback", Mock_io);
    ("external_editor_tests.rs", 228, "editor_directory_rejects_workspace_fallback_symlink_to_writable_target", Mock_io);
    ("external_editor_tests.rs", 250, "editor_directory_uses_next_protected_candidate_after_creation_error", Mock_io);
    ("external_editor_tests.rs", 267, "editor_directory_rejects_windows_temporary_directory_outside_tmpdir_policy_root", Platform_blocked);
    ("external_editor_tests.rs", 284, "editor_directory_allows_full_disk_write_policies", Mock_io);
    ("external_editor_tests.rs", 299, "editor_process_receives_buffer_in_isolated_codex_home", Mock_io);
    ("external_editor_tests.rs", 326, "editor_process_uses_protected_workspace_fallback_with_default_temporary_grants", Mock_io);
    ("turn_end_questions_tests.rs", 12, "turn_end_questions_keep_markdown_and_option_details", Pure_semantic);
    ("turn_end_questions_tests.rs", 29, "turn_end_questions_strip_only_heading_markers", Pure_semantic);
    ("turn_end_questions_tests.rs", 74, "turn_end_questions_preserve_examples_and_extract_only_top_level_questions", Pure_semantic);
    ("turn_end_questions_tests.rs", 112, "turn_end_questions_end_lazy_choices_but_preserve_later_nested_items", Pure_semantic);
    ("turn_end_questions_tests.rs", 134, "turn_end_questions_after_shell_dollars_are_not_display_math", Pure_semantic);
    ("turn_end_questions_tests.rs", 141, "turn_end_questions_nested_example_does_not_close_the_writing_block", Pure_semantic);
    ("turn_end_questions_tests.rs", 155, "turn_end_questions_leave_the_entire_malformed_batch_inline", Pure_semantic);
    ("turn_end_questions_tests.rs", 195, "turn_end_questions_never_renumber_after_an_unsupported_header", Pure_semantic);
    ("turn_end_questions_tests.rs", 217, "turn_end_questions_do_not_infer_recommendations", Pure_semantic);
    ("turn_end_questions_tests.rs", 224, "turn_end_questions_use_markdown_breaks_and_preserve_code_spacing", Pure_semantic);
    ("turn_end_questions_tests.rs", 253, "turn_end_questions_resolve_labels_from_the_surrounding_message", Pure_semantic);
    ("temporary_structured_request_tests.rs", 64, "managed_workspace_default_respects_read_only_availability", Mock_io);
    ("temporary_structured_request_tests.rs", 190, "preserves_custom_permissions_and_disables_required_mcp_servers", Mock_io);
    ("temporary_structured_request_tests.rs", 247, "returns_latest_matching_assistant_message", Mock_io);
    ("temporary_structured_request_tests.rs", 276, "rejects_failed_turn", Mock_io);
    ("temporary_structured_request_tests.rs", 293, "rejects_completion_without_assistant_message", Mock_io);
    ("temporary_structured_request_tests.rs", 310, "rejects_closed_notification_channel", Mock_io);
    ("temporary_structured_request_tests.rs", 325, "rejects_oversized_assistant_message", Mock_io);
    ("task_mentions_tests.rs", 17, "remote_task_search_uses_indexed_title_listing", Mock_io);
    ("task_mentions_tests.rs", 229, "cloud_task_search_keeps_the_title_query_local", Mock_io);
    ("task_mentions_tests.rs", 287, "task_mention_history_round_trips_multiword_and_escaped_titles", Pure_semantic);
    ("task_mentions_tests.rs", 360, "task_reference_context_deduplicates_and_merges_with_ide_context", Pure_semantic);
    ("task_mentions_tests.rs", 440, "task_reference_before_a_pasted_heading_keeps_its_cloud_selection", Pure_semantic);
    ("task_mentions_tests.rs", 477, "task_reference_heading_inside_selected_title_is_not_a_context_boundary", Pure_semantic);
    ("local_settings_tests.rs", 14, "launch_screen_mode_survives_configuration_reload", Mock_io);
    ("local_settings_tests.rs", 83, "system_motion_suppresses_animations_without_changing_saved_preferences", Mock_io);
    ("local_settings_tests.rs", 120, "local_load_preserves_defaults_and_resolved_overrides", Mock_io);
    ("local_settings_tests.rs", 288, "malformed_status_line_provider_uses_project_and_user_validation_rules", Mock_io);
    ("local_settings_tests.rs", 406, "status_line_provider_requires_a_complete_identity_in_the_selected_profile", Mock_io);
    ("local_settings_tests.rs", 437, "copy_on_select_respects_terminal_defaults_and_config_overrides", Mock_io);
    ("local_settings_tests.rs", 544, "local_writes_preserve_selected_user_file_and_home_destinations", Mock_io);
    ("local_settings_tests.rs", 597, "screen_reader_default_yields_to_preferences_on_reload", Mock_io);
    ("tool_output_tests.rs", 5, "preview_caps_wrapped_output_and_counts_hidden_logical_lines", Snapshot_golden);
    ("tool_output_tests.rs", 32, "preview_preserves_short_output_and_blank_lines", Pure_semantic);
    ("tool_output_tests.rs", 42, "preview_preserves_hyperlinks_and_original_logical_source", Pure_semantic);
    ("tool_output_tests.rs", 91, "preview_counts_newline_dense_output", Pure_semantic);
    ("tool_output_tests.rs", 106, "preview_caps_combining_text_across_styled_spans", Pure_semantic);
    ("tool_output_tests.rs", 135, "command_preview_matches_streamed_and_completed_output", Snapshot_golden);
    ("tool_output_tests.rs", 181, "command_preview_links_every_fragment_of_a_bare_url", Pure_semantic);
    ("tool_output_tests.rs", 222, "bounded_preview_does_not_invent_a_destination_for_a_partial_url", Pure_semantic);
  ]


let count_class cls =
  List.length (List.filter (fun (_, _, _, c) -> c = cls) entries)

let gross_mapped = List.length entries
let blocked_tests = count_class Platform_blocked
let semantic_pins =
  count_class Pure_semantic + count_class Mock_io
let snapshot_frozen = count_class Snapshot_golden
let executable_pins = gross_mapped - blocked_tests
let live_wired = 0

let census_pin =
  gross_mapped = 86
  && count_class Pure_semantic = 30
  && count_class Mock_io = 44
  && snapshot_frozen = 11
  && blocked_tests = 1
  && semantic_pins = 74
  && semantic_pins + snapshot_frozen + blocked_tests
     = gross_mapped
  && executable_pins = 85
  && live_wired = 0
  && List.length files = 15
