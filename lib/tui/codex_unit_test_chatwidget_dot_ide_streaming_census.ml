(* Unit-test surface, tui support round 10 line C census
   (2026-12-28).  Chatwidget remainder cluster on the
   round-9 integrated base (registered 6,454, residual
   953 of 7,407): the chatwidget directory itself is
   exhausted by prior censuses except status_state 2, so
   this line takes the chatwidget-adjacent remainder it
   drives: chatwidget/status_state 2 + daybreak 4 + dot
   20 (dot_tests 9 + irc 3 + transport 6 + upload 2) +
   ide_context 10 (ipc 8 + windows_pipe 1 + shape 1) +
   managed_worktree 1 + session_lock 1 + streaming 14
   (code_fence 3 + inline_math 1 + math 5 + mod 1 +
   rendering_preferences 4) + system_sleep 7 +
   workspace_messages 2 + app_server_session 26
   (cloud_project 1 + collaboration_catalog 1 +
   external_agent_config 1 + fs/cloud_preview 1 +
   fs_preview 3 + history 4 + network_policy 2 +
   prompt_history 1 + rollout_history 2 + thread_list 1
   + web_search 6 + workspace_roots 3) = 87 gross, all
   net new, checked name by name against COVERAGE.md,
   DIFFERENTIAL_SCAN_VERDICTS.md, every prior
   codex_unit_test_*census*.ml, checks module and the
   verdicts registry, including parallel round-10 lines
   landed in the shared tree (directives/async-question/
   ide-prompt/code-fence-render/mermaid names first
   selected were dropped on overlap with lines B/D and
   replaced by app_server_session; body-transcription
   checks are not unit registration).  Lion four-way:
   Pure_semantic = A 23, Mock_io = B 41 (server/socket/
   channel/clock harness mocked, assertions pinned),
   Snapshot_golden = D 21 (format frozen, state/wording
   pinned, never auto-accepted), Platform_blocked = C 2
   (windows pipe impersonation, macOS session lock;
   skip-counted, never fake-green).  Dual caliber, never
   mixed: A+B semantic pins 64 versus D snapshot entries
   21; 64 + 21 = 85 net, 87 gross.  Census alone does
   not reduce the residual; executable pins live in
   codex_unit_test_chatwidget_dot_ide_streaming_checks. *)

type classification =
  | Pure_semantic
  | Mock_io
  | Snapshot_golden
  | Platform_blocked

let files =
  [
    "src/chatwidget/status_state.rs";
    "src/daybreak_tests.rs";
    "src/dot/dot_tests.rs";
    "src/dot/irc_tests.rs";
    "src/dot/transport_tests.rs";
    "src/dot/upload_tests.rs";
    "src/ide_context/ipc.rs";
    "src/ide_context/windows_pipe_tests.rs";
    "src/ide_context.rs";
    "src/managed_worktree_tools_tests.rs";
    "src/session_lock/macos_tests.rs";
    "src/streaming/code_fence_tests.rs";
    "src/streaming/inline_math_tests.rs";
    "src/streaming/math_tests.rs";
    "src/streaming/mod.rs";
    "src/streaming/rendering_preferences_tests.rs";
    "src/system_sleep/linux_tests.rs";
    "src/system_sleep/macos_tests.rs";
    "src/workspace_messages_tests.rs";
    "src/app_server_session/cloud_project_tests.rs";
    "src/app_server_session/collaboration_catalog_tests.rs";
    "src/app_server_session/external_agent_config_tests.rs";
    "src/app_server_session/fs/cloud_preview_tests.rs";
    "src/app_server_session/fs_preview_tests.rs";
    "src/app_server_session/history_tests.rs";
    "src/app_server_session/network_policy_tests.rs";
    "src/app_server_session/prompt_history_tests.rs";
    "src/app_server_session/rollout_history_tests.rs";
    "src/app_server_session/thread_list_tests.rs";
    "src/app_server_session/web_search_tests.rs";
    "src/app_server_session/workspace_roots_tests.rs";
  ]

let entries =
  [
    (0, 168, "guardian_status_aggregates_parallel_reviews", Pure_semantic);
    (0, 184, "retry_status_header_is_taken_once", Pure_semantic);
    (1, 6, "turn_program_uses_catalog_and_preserves_legacy_models", Pure_semantic);
    (1, 70, "side_chats_never_request_daybreak", Pure_semantic);
    (1, 93, "automatic_turns_respect_required_programs_but_never_override_off", Pure_semantic);
    (1, 114, "refusal_guidance_uses_the_model_catalog", Pure_semantic);
    (2, 33, "typing_pulse_keeps_its_phase_across_heartbeats", Mock_io);
    (2, 111, "messages_focus_rail_and_scoped_selection", Snapshot_golden);
    (2, 187, "message_navigation_can_return_to_the_first_row_and_exit_after_removal", Mock_io);
    (2, 229, "moving_down_reveals_the_message_at_the_bottom_edge", Snapshot_golden);
    (2, 298, "reaction_picker_previews_the_target_and_confirms_pasted_emoji", Snapshot_golden);
    (2, 360, "irc_pending_reaction_becomes_the_viewers_emoji_in_place", Snapshot_golden);
    (2, 405, "restored_dot_reply_shows_draft_thumbnails_above_editable_text", Mock_io);
    (2, 466, "attachment_pixels_clip_independently_without_becoming_message_text", Snapshot_golden);
    (2, 612, "image_only_message_keeps_the_filename_with_its_upload_status", Snapshot_golden);
    (3, 8, "primary_dot_transcript_reflows", Snapshot_golden);
    (3, 47, "reply_cell_shows_parent_and_reply_count", Snapshot_golden);
    (3, 71, "dot_task_label_preserves_source_text_and_shows_status", Snapshot_golden);
    (4, 20, "primary_room_checks_membership_and_confirms_delivery", Mock_io);
    (4, 204, "a_different_login_without_user_claims_cannot_reuse_a_room", Mock_io);
    (4, 252, "rotated_daemon_token_must_identify_the_same_dot_user_and_workspace", Pure_semantic);
    (4, 283, "room_history_keeps_messages_with_malformed_task_attachments", Pure_semantic);
    (4, 337, "primary_dot_requires_the_selected_account_viewer", Mock_io);
    (4, 451, "rotated_dot_membership_matters_only_in_workspaces", Mock_io);
    (5, 5, "a_busy_preview_decoder_does_not_delay_an_upload", Mock_io);
    (5, 16, "room_download_credentials_are_scoped_to_backend_content", Pure_semantic);
    (6, 962, "primary_ipc_socket_path_uses_codex_home", Pure_semantic);
    (6, 972, "fetch_ide_context_prefers_primary_socket", Mock_io);
    (6, 997, "fetch_ide_context_falls_back_to_legacy_socket", Mock_io);
    (6, 1020, "fetch_ide_context_falls_back_to_uid_zero_legacy_socket", Mock_io);
    (6, 1048, "fetch_ide_context_falls_back_to_pre_migration_uid_zero_legacy_socket", Mock_io);
    (6, 1132, "unix_deadline_stream_uses_remaining_deadline_for_blocking_reads", Mock_io);
    (6, 1150, "validate_unix_socket_path_rejects_unsafe_parent_directory", Mock_io);
    (6, 1168, "fetch_ide_context_uses_unregistered_request_route", Mock_io);
    (7, 19, "pipe_server_cannot_impersonate_client", Platform_blocked);
    (8, 60, "deserializes_existing_ide_context_shape", Pure_semantic);
    (9, 61, "creation_attaches_to_original_task_and_survives_service_restart", Mock_io);
    (10, 7, "screen_saver_stops_voice_when_its_password_grace_period_expires", Platform_blocked);
    (11, 7, "detects_only_source_preserving_open_fences", Pure_semantic);
    (11, 37, "every_possible_closer_returns_to_the_canonical_parser", Pure_semantic);
    (11, 59, "lazy_initialization_rejects_a_changed_theme", Pure_semantic);
    (12, 7, "unicode_math_inline_stream_preserves_display_exclusion_boundaries", Snapshot_golden);
    (13, 8, "unicode_math_aligned_stream_matches_complete_render", Snapshot_golden);
    (13, 42, "unicode_math_stream_holds_display_until_closed_and_preserves_source", Snapshot_golden);
    (13, 98, "unicode_math_raw_preview_preserves_line_on_newline", Snapshot_golden);
    (13, 123, "unicode_math_unfinished_display_is_visible_and_reflows", Snapshot_golden);
    (13, 173, "unicode_math_rejected_display_keeps_its_closer_and_following_text", Snapshot_golden);
    (14, 123, "drain_n_clamps_to_available_lines", Pure_semantic);
    (15, 9, "empty_list_item_stays_mutable_until_finalization", Snapshot_golden);
    (15, 42, "resizing_does_not_drop_held_list_marker", Snapshot_golden);
    (15, 62, "lists_match_incremental_and_emitted_responses", Snapshot_golden);
    (15, 108, "rendering_preferences_match_incremental_final_and_emitted_responses", Snapshot_golden);
    (16, 18, "only_voice_subscribes_and_recovers_after_disconnect_and_job_control", Mock_io);
    (16, 60, "denial_keeps_sleep_notifications_without_polling_until_resume", Mock_io);
    (16, 103, "sleep_holds_inhibitor_until_voice_acknowledges_cleanup", Mock_io);
    (16, 124, "sleep_cancels_stalled_acquisition_and_stale_results_cannot_replace_a_new_call", Mock_io);
    (16, 150, "transient_failure_and_request_timeout_retry_with_backoff", Mock_io);
    (17, 11, "power_changes_latch_only_the_first_sleep_in_the_current_call", Mock_io);
    (17, 30, "stopped_tui_can_reconcile_sleep_before_a_queued_wakeup", Mock_io);
    (18, 6, "workspace_headline_from_response_uses_first_non_empty_headline", Pure_semantic);
    (18, 49, "workspace_headline_from_response_reports_feature_disabled", Pure_semantic);
    (19, 6, "cloud_starts_use_each_requests_host_project_without_caching", Mock_io);
    (20, 17, "collaboration_catalog_is_optional_and_refetched_on_bootstrap", Mock_io);
    (21, 17, "external_agent_config_migration_over_shared_transport", Mock_io);
    (22, 8, "links_use_the_original_computer_and_most_specific_workspace", Pure_semantic);
    (23, 15, "snapshot_stops_at_the_first_byte_over_the_limit", Pure_semantic);
    (23, 33, "remote_preview_validates_workspace_text_and_file_size", Snapshot_golden);
    (23, 272, "windows_preview_pins_outlive_the_ui_timeout", Mock_io);
    (24, 10, "cloud_history_overlaps_initial_pages_only_during_prepared_navigation", Mock_io);
    (24, 121, "cloud_history_surfaces_item_error_when_scope_closes_between_polls", Mock_io);
    (24, 142, "advancing_cursor_rejects_repeated_cursors", Pure_semantic);
    (24, 167, "owned_initial_history_stops_after_viewport_or_scan_budget", Pure_semantic);
    (25, 13, "shared_clients_observe_server_rules_and_revocation", Mock_io);
    (25, 86, "missing_application_rules_do_not_grant_access", Pure_semantic);
    (26, 11, "lifecycle_metadata_uses_local_prompt_history", Mock_io);
    (27, 239, "viewing_thread_reads_history_without_resuming_it", Mock_io);
    (27, 273, "only_active_writer_failures_offer_read_only_view", Pure_semantic);
    (28, 13, "thread_list_preserves_filters_and_retries_only_legacy_cwd_errors", Mock_io);
    (29, 23, "search_overrides_respect_launch_origins", Mock_io);
    (29, 67, "web_search_overrides_preserve_explicit_legacy_choices", Mock_io);
    (29, 108, "embedded_legacy_search_honors_shared_feature_requirements", Mock_io);
    (29, 168, "legacy_search_disables_keep_indexed_default_implicit", Mock_io);
    (29, 225, "local_indexed_default_preserves_remote_legacy_search_disable", Mock_io);
    (29, 267, "legacy_search_disables_preserve_server_policy_with_indexed_default", Mock_io);
    (30, 12, "thread_start_preserves_foreign_workspace_and_writable_roots", Mock_io);
    (30, 66, "remote_workspace_roots_survive_start_turn_resume_and_fork", Snapshot_golden);
    (30, 310, "embedded_lifecycle_requests_preserve_constrained_profile_and_workspace_roots", Mock_io);
  ]

let count c =
  List.length (List.filter (fun (_, _, _, k) -> k = c) entries)

let census_pin =
  List.length entries = 87
  && List.length files = 31
  && count Pure_semantic = 23
  && count Mock_io = 41
  && count Snapshot_golden = 21
  && count Platform_blocked = 2
