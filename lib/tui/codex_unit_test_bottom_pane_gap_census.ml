(* Unit-test surface, tui support round 11 line B census
   (2026-12-28).  Name census on c6f43ba2: upstream
   src/bottom_pane 1,293 tests are 1,293/1,293 present
   as quoted names somewhere in occx/lib/tui, pager*
   32/32 likewise, and no src/popups* exists upstream,
   so the strictly unregistered pool in the assigned
   cluster is 0.  The executable-pin gap inside
   bottom_pane is 41 names with no pin (quoted tuple or
   let-function) in any *_checks module: elicitation
   form 23 (occurrence-list only), composer history 16,
   large-paste numbering 1, request-input resolved 1.
   Those 41 are claimed here for first executable pins.
   Supplement, noted per task: 29 truly unregistered
   adjacent names (absent as quoted names anywhere in
   occx/lib/tui): reactive edits 2, highlight model 1,
   session logs 4, wrapping reuse 2, manager dependency
   1, suite daemon/trust/editor/govcloud/job/provider/
   reconnect/screen-reader/sixel/status/title/vt100 18,
   pets frames 1.  Total 70.  Lion four-way:
   Pure_semantic A, Mock_io B, Snapshot_golden D
   (state/wording pinned, never auto-accepted),
   Platform_blocked C 0.  Dual caliber A+B versus D,
   never mixed.  Census alone does not reduce the
   residual; pins live in
   codex_unit_test_bottom_pane_gap_checks. *)

type classification =
  | Pure_semantic
  | Mock_io
  | Render_frame
  | Snapshot_golden
  | Platform_blocked

let files =
  [
    "src/bottom_pane/chat_composer.rs";
    "src/bottom_pane/chat_composer_history.rs";
    "src/bottom_pane/chat_composer_history/search_batch_tests.rs";
    "src/bottom_pane/mcp_server_elicitation.rs";
    "src/bottom_pane/request_user_input/mod.rs";
    "src/pets/frames.rs";
    "src/reactive/edits_tests.rs";
    "src/render/highlight_model_tests.rs";
    "src/session_logs/files_tests.rs";
    "src/wrapping_reuse_tests.rs";
    "tests/manager_dependency_regression.rs";
    "tests/suite/daemon_compatibility.rs";
    "tests/suite/directory_trust.rs";
    "tests/suite/external_editor_tests.rs";
    "tests/suite/gov_cloud_guidance_tests.rs";
    "tests/suite/job_control_tests.rs";
    "tests/suite/provider_defaults.rs";
    "tests/suite/reconnect.rs";
    "tests/suite/screen_reader.rs";
    "tests/suite/sixel_geometry_tests.rs";
    "tests/suite/status_indicator.rs";
    "tests/suite/thread_title.rs";
    "tests/suite/vt100_live_commit.rs";
  ]

let entries =
  [
    ("src/bottom_pane/chat_composer.rs", 6481, "large_paste_numbering_reuses_after_ctrl_c_clear", Pure_semantic);
    ("src/bottom_pane/chat_composer_history.rs", 1022, "duplicate_submissions_are_not_recorded", Pure_semantic);
    ("src/bottom_pane/chat_composer_history.rs", 1051, "initial_metadata_preserves_startup_history_but_session_changes_clear_it", Pure_semantic);
    ("src/bottom_pane/chat_composer_history.rs", 1075, "persistent_restore_gates_at_mentions", Mock_io);
    ("src/bottom_pane/chat_composer_history.rs", 1150, "navigation_with_async_fetch", Mock_io);
    ("src/bottom_pane/chat_composer_history.rs", 1224, "local_history_search_skips_duplicates_and_stops_at_boundaries", Pure_semantic);
    ("src/bottom_pane/chat_composer_history.rs", 1301, "repeated_boundary_search_does_not_refetch_persistent_history", Pure_semantic);
    ("src/bottom_pane/chat_composer_history.rs", 1380, "search_fetches_persistent_history_until_match", Mock_io);
    ("src/bottom_pane/chat_composer_history.rs", 1445, "search_skips_duplicate_persistent_matches", Pure_semantic);
    ("src/bottom_pane/chat_composer_history.rs", 1535, "search_is_case_insensitive_and_empty_query_finds_latest", Pure_semantic);
    ("src/bottom_pane/chat_composer_history.rs", 1563, "reset_navigation_resets_cursor", Pure_semantic);
    ("src/bottom_pane/chat_composer_history.rs", 1596, "should_handle_navigation_when_cursor_is_at_line_boundaries", Pure_semantic);
    ("src/bottom_pane/chat_composer_history/search_batch_tests.rs", 84, "search_batch_late_data_is_cache_only_after_cancel_or_query_edit", Mock_io);
    ("src/bottom_pane/chat_composer_history/search_batch_tests.rs", 150, "search_batch_rejects_stale_thread_and_log_metadata", Mock_io);
    ("src/bottom_pane/chat_composer_history/search_batch_tests.rs", 178, "search_batch_read_failure_stops_after_bounded_retries", Mock_io);
    ("src/bottom_pane/chat_composer_history/search_batch_tests.rs", 216, "search_batch_match_preserves_cursor_for_next_older_search", Mock_io);
    ("src/bottom_pane/chat_composer_history/search_batch_tests.rs", 268, "search_batch_absent_1024_uses_one_single_and_eight_batches", Mock_io);
    ("src/bottom_pane/mcp_server_elicitation.rs", 1959, "parses_boolean_form_request", Pure_semantic);
    ("src/bottom_pane/mcp_server_elicitation.rs", 2019, "empty_object_schema_uses_approval_actions", Pure_semantic);
    ("src/bottom_pane/mcp_server_elicitation.rs", 2074, "empty_tool_approval_schema_uses_approval_actions", Pure_semantic);
    ("src/bottom_pane/mcp_server_elicitation.rs", 2128, "tool_suggestion_meta_is_parsed_into_request_payload", Pure_semantic);
    ("src/bottom_pane/mcp_server_elicitation.rs", 2161, "plugin_tool_suggestion_meta_without_install_url_is_parsed_into_request_payload", Pure_semantic);
    ("src/bottom_pane/mcp_server_elicitation.rs", 2193, "tool_approval_display_params_prefer_explicit_display_order", Pure_semantic);
    ("src/bottom_pane/mcp_server_elicitation.rs", 2240, "rejects_numbers_outside_integer_bounds", Pure_semantic);
    ("src/bottom_pane/mcp_server_elicitation.rs", 2253, "submit_sends_accept_with_typed_content", Pure_semantic);
    ("src/bottom_pane/mcp_server_elicitation.rs", 2356, "horizontal_list_keys_move_between_select_fields", Pure_semantic);
    ("src/bottom_pane/mcp_server_elicitation.rs", 2400, "switching_fields_clears_length_validation_flash", Pure_semantic);
    ("src/bottom_pane/mcp_server_elicitation.rs", 2428, "text_fields_inherit_composer_chord_context_and_submit_binding", Pure_semantic);
    ("src/bottom_pane/mcp_server_elicitation.rs", 2488, "empty_tool_approval_schema_session_choice_sets_persist_meta", Pure_semantic);
    ("src/bottom_pane/mcp_server_elicitation.rs", 2542, "empty_tool_approval_schema_always_allow_sets_persist_meta", Pure_semantic);
    ("src/bottom_pane/mcp_server_elicitation.rs", 2596, "ctrl_c_cancels_elicitation", Pure_semantic);
    ("src/bottom_pane/mcp_server_elicitation.rs", 2647, "queues_requests_fifo", Pure_semantic);
    ("src/bottom_pane/mcp_server_elicitation.rs", 2729, "resolved_request_dismisses_overlay_without_emitting_events", Pure_semantic);
    ("src/bottom_pane/mcp_server_elicitation.rs", 2798, "form_prompt_preserves_the_complete_wrapped_url_destination", Snapshot_golden);
    ("src/bottom_pane/mcp_server_elicitation.rs", 2835, "boolean_form_snapshot", Snapshot_golden);
    ("src/bottom_pane/mcp_server_elicitation.rs", 2875, "approval_form_tool_approval_snapshot", Snapshot_golden);
    ("src/bottom_pane/mcp_server_elicitation.rs", 2906, "message_only_form_snapshot", Snapshot_golden);
    ("src/bottom_pane/mcp_server_elicitation.rs", 2929, "message_only_form_with_persist_options_snapshot", Snapshot_golden);
    ("src/bottom_pane/mcp_server_elicitation.rs", 2957, "approval_form_tool_approval_with_persist_options_snapshot", Snapshot_golden);
    ("src/bottom_pane/mcp_server_elicitation.rs", 2987, "approval_form_tool_approval_with_param_summary_snapshot", Snapshot_golden);
    ("src/bottom_pane/request_user_input/mod.rs", 2100, "resolved_request_dismisses_overlay_without_emitting_events", Pure_semantic);
    ("src/reactive/edits_tests.rs", 15, "superseded_errors_stay_hidden_and_the_latest_error_restores_confirmed_state", Pure_semantic);
    ("src/reactive/edits_tests.rs", 45, "title_rollback_respects_server_updates_and_delayed_echoes", Pure_semantic);
    ("src/render/highlight_model_tests.rs", 6, "model_theme_files_preserve_custom_precedence_and_invalid_file_warnings", Mock_io);
    ("src/session_logs/files_tests.rs", 7, "cleanup_uses_last_activity_for_both_files_in_each_run", Mock_io);
    ("src/session_logs/files_tests.rs", 37, "failed_rotation_keeps_both_files", Mock_io);
    ("src/session_logs/files_tests.rs", 69, "new_log_root_is_private_and_existing_permissions_are_preserved", Mock_io);
    ("src/session_logs/files_tests.rs", 83, "feedback_shares_space_across_recent_runs_without_following_links", Mock_io);
    ("src/wrapping_reuse_tests.rs", 7, "custom_word_separator_reprocesses_the_remainder", Pure_semantic);
    ("src/wrapping_reuse_tests.rs", 31, "first_fit_reuse_preserves_styled_rows_and_source_ranges", Pure_semantic);
    ("tests/manager_dependency_regression.rs", 22, "tui_runtime_source_does_not_depend_on_manager_escape_hatches", Mock_io);
    ("tests/suite/daemon_compatibility.rs", 35, "incompatible_daemon_can_run_embedded_for_explicitly_enabled_feature", Mock_io);
    ("tests/suite/daemon_compatibility.rs", 40, "incompatible_daemon_can_run_embedded_for_explicitly_disabled_feature", Mock_io);
    ("tests/suite/daemon_compatibility.rs", 45, "failed_handshake_after_compatibility_check_falls_back_to_embedded", Mock_io);
    ("tests/suite/daemon_compatibility.rs", 204, "approval_preset_is_scoped_to_the_initial_thread", Mock_io);
    ("tests/suite/directory_trust.rs", 21, "connected_trust_cancellation_and_acceptance_control_task_creation", Mock_io);
    ("tests/suite/external_editor_tests.rs", 11, "external_editors_keep_the_screen_and_return_the_draft", Mock_io);
    ("tests/suite/gov_cloud_guidance_tests.rs", 6, "gov_cloud_startup_persists_only_acknowledgment", Mock_io);
    ("tests/suite/job_control_tests.rs", 14, "background_continue_leaves_terminal_untouched_until_foregrounded", Mock_io);
    ("tests/suite/job_control_tests.rs", 21, "background_continue_exits_quietly_when_the_terminal_is_detached", Mock_io);
    ("tests/suite/provider_defaults.rs", 13, "resume_lists_all_providers_and_fork_keeps_provider_filter", Mock_io);
    ("tests/suite/provider_defaults.rs", 123, "fresh_startup_uses_the_saved_providers_catalog_on_the_first_turn", Mock_io);
    ("tests/suite/provider_defaults.rs", 198, "selected_gateway_authenticates_before_its_first_chat", Mock_io);
    ("tests/suite/reconnect.rs", 17, "automatic_reconnect_restores_draft_and_routes_new_notifications", Mock_io);
    ("tests/suite/screen_reader.rs", 10, "startup_records_screen_reader_detection", Mock_io);
    ("tests/suite/sixel_geometry_tests.rs", 173, "os_cell_size_repaints_sixel_and_preserves_the_draft", Mock_io);
    ("tests/suite/status_indicator.rs", 9, "ansi_escape_line_strips_escape_sequences", Mock_io);
    ("tests/suite/thread_title.rs", 11, "automatic_title_after_continue_anyway", Mock_io);
    ("tests/suite/vt100_live_commit.rs", 5, "live_001_commit_on_overflow", Mock_io);
    ("src/pets/frames.rs", 82, "prepare_png_frames_slices_spritesheet_without_external_command", Mock_io);
  ]

let count cls =
  List.fold_left
    (fun acc (_, _, _, c) -> if c = cls then acc + 1 else acc)
    0 entries

let skipped_platform_blocked = count Platform_blocked

let census_pin =
  List.length entries = 70
  && count Pure_semantic = 30
  && count Mock_io = 33
  && count Render_frame = 0
  && count Snapshot_golden = 7
  && count Platform_blocked = 0
  && skipped_platform_blocked = 0
