(* Unit-test surface, tui support round 8 line F census
   (2026-12-27).  Top-level startup/session/misc remainder
   cluster on the round-7 integrated base (registered
   5,439, residual 1,968 of 7,407): hooks review 8 +
   recovery 6 + preflight 5 + presentation 3 +
   orchestration 2 + archive commands 7 + unarchive
   prompt 7 + named lookup 5 + managed defaults 6 +
   worktree startup 4 + session start 2 + draft
   submission 5 + draft layout 3 + pagination error 1 +
   session logs 1 + sidebar image 3 + reactive 4 +
   realtime call 2 + thread links 2 + image decode 2 +
   line truncation 1 + footer selection 3 = 82 gross,
   all net new (every name checked against all prior
   codex_unit_test_*census*.ml, checks modules, the
   verdicts registry and COVERAGE.md first: 0 already
   registered; parallel round-8 A-E clusters in the
   shared tree claim app/bottom_pane/markdown/terminal/
   transcript surfaces, none of these files).  Lion
   four-way: Pure_semantic = A 18, Mock_io = B 51
   (fs/config/sqlite/server/pane/async harness),
   Snapshot_golden = D 13 (prompt/layout/label
   snapshots; format frozen, state/wording pinned,
   never auto-accepted), Platform_blocked = C 0.
   Dual caliber, never mixed: A+B semantic pins 69
   versus D snapshot entries 13; 69 + 13 = 82 net.
   Census alone does not reduce the residual;
   executable pins live in
   codex_unit_test_top_startup_session_misc_checks. *)

type classification =
  | Pure_semantic
  | Mock_io
  | Render_frame
  | Snapshot_golden
  | Platform_blocked

let files =
  [
    "src/startup_hooks_review.rs";
    "src/startup_hooks_review_layout_tests.rs";
    "src/startup_recovery_tests.rs";
    "src/startup_preflight_tests.rs";
    "src/startup_presentation_tests.rs";
    "src/startup_orchestration_tests.rs";
    "src/session_archive_commands_tests.rs";
    "src/unarchive_prompt_tests.rs";
    "src/named_session_lookup_tests.rs";
    "src/managed_new_thread_defaults_tests.rs";
    "src/worktree_startup_tests.rs";
    "src/session_start_tests.rs";
    "src/startup_draft_submission_tests.rs";
    "src/startup_draft_layout_tests.rs";
    "src/resume_picker_pagination_error_tests.rs";
    "src/session_logs_tests.rs";
    "src/sidebar_image_tests.rs";
    "src/reactive_tests.rs";
    "src/realtime_call_tests.rs";
    "src/thread_links_tests.rs";
    "src/image_decode_tests.rs";
    "src/line_truncation_tests.rs";
    "src/footer_selection_tests.rs";
  ]

let entries =
  [
    ("src/startup_hooks_review.rs", 443, "bypass_hook_trust_suppresses_startup_review", Pure_semantic);
    ("src/startup_hooks_review.rs", 448, "untrusted_hooks_need_review_without_bypass", Pure_semantic);
    ("src/startup_hooks_review.rs", 453, "fragmented_terminal_response_cannot_grant_startup_hook_trust", Pure_semantic);
    ("src/startup_hooks_review.rs", 482, "non_trust_startup_hook_shortcuts_remain_immediate", Pure_semantic);
    ("src/startup_hooks_review.rs", 503, "renders_prompt", Snapshot_golden);
    ("src/startup_hooks_review.rs", 521, "renders_prompt_with_trust_error", Snapshot_golden);
    ("src/startup_hooks_review.rs", 541, "picker_progress_blocks_selection", Snapshot_golden);
    ("src/startup_hooks_review_layout_tests.rs", 13, "physical_ctrl_c_cannot_confirm_startup_hook_trust_through_layout_binding", Pure_semantic);
    ("src/startup_recovery_tests.rs", 28, "draft_cleanup_preserves_the_hint_until_chat_or_stderr_takes_it", Mock_io);
    ("src/startup_recovery_tests.rs", 40, "recovery_keeps_edits_and_pastes_after_chatwidget_handoff", Mock_io);
    ("src/startup_recovery_tests.rs", 66, "recovery_after_handoff_preserves_pending_vim_replace_key", Mock_io);
    ("src/startup_recovery_tests.rs", 95, "recovery_refresh_stops_after_submission_or_startup_completion", Mock_io);
    ("src/startup_recovery_tests.rs", 151, "recovery_keeps_buffered_input_on_exit_or_queued_submission", Mock_io);
    ("src/startup_recovery_tests.rs", 184, "recovery_uses_pending_pastes_from_the_actual_queued_result", Mock_io);
    ("src/startup_preflight_tests.rs", 7, "startup_delays_composer_for_homes_without_authentication_state", Mock_io);
    ("src/startup_preflight_tests.rs", 152, "startup_keeps_composer_when_home_state_cannot_be_confirmed", Mock_io);
    ("src/startup_preflight_tests.rs", 193, "startup_keeps_composer_for_workload_identity_markers", Mock_io);
    ("src/startup_preflight_tests.rs", 231, "startup_keeps_composer_when_system_configuration_is_possible", Mock_io);
    ("src/startup_preflight_tests.rs", 269, "startup_keeps_composer_when_managed_configuration_is_possible", Mock_io);
    ("src/startup_presentation_tests.rs", 9, "selected_profile_controls_submit_before_the_first_frame", Mock_io);
    ("src/startup_presentation_tests.rs", 55, "first_frame_respects_screen_and_status_line_overrides", Mock_io);
    ("src/startup_presentation_tests.rs", 109, "bootstrap_precedes_motion_but_first_frame_respects_it", Mock_io);
    ("src/startup_orchestration_tests.rs", 15, "websocket_credentials_and_payloads_are_not_recorded_even_at_trace", Pure_semantic);
    ("src/startup_orchestration_tests.rs", 64, "embedded_override_classification_needs_no_wizard_auth", Pure_semantic);
    ("src/session_archive_commands_tests.rs", 152, "archives_by_sqlite_name", Mock_io);
    ("src/session_archive_commands_tests.rs", 243, "unarchives_by_sqlite_name", Mock_io);
    ("src/session_archive_commands_tests.rs", 295, "session_commands_require_unique_explicit_exec_names", Mock_io);
    ("src/session_archive_commands_tests.rs", 375, "delete_refuses_same_label_in_active_and_archived_sessions", Mock_io);
    ("src/session_archive_commands_tests.rs", 429, "refuses_action_with_stale_sqlite_collection", Mock_io);
    ("src/session_archive_commands_tests.rs", 492, "trusts_sqlite_name_over_legacy_index_for_delete", Mock_io);
    ("src/session_archive_commands_tests.rs", 560, "queues_non_interactive_and_custom_sessions_by_server_label", Mock_io);
    ("src/unarchive_prompt_tests.rs", 32, "resume_prompt_snapshot", Snapshot_golden);
    ("src/unarchive_prompt_tests.rs", 49, "fork_prompt_cancel_snapshot", Snapshot_golden);
    ("src/unarchive_prompt_tests.rs", 73, "confirmation_requires_an_accept_key", Pure_semantic);
    ("src/unarchive_prompt_tests.rs", 131, "inline_prompt_preserves_shell_context_snapshot", Snapshot_golden);
    ("src/unarchive_prompt_tests.rs", 136, "narrow_inline_prompt_wraps_snapshot", Snapshot_golden);
    ("src/unarchive_prompt_tests.rs", 141, "inline_prompt_only_claims_content_height", Mock_io);
    ("src/unarchive_prompt_tests.rs", 168, "alternate_prompt_restores_original_viewport", Mock_io);
    ("src/named_session_lookup_tests.rs", 181, "resolves_name_and_preview_from_server_list", Mock_io);
    ("src/named_session_lookup_tests.rs", 280, "paginated_exec_names_require_agreement_with_the_index", Mock_io);
    ("src/named_session_lookup_tests.rs", 337, "rejects_duplicate_labels_across_server_pages", Mock_io);
    ("src/named_session_lookup_tests.rs", 410, "skips_stale_listed_thread_before_valid_label", Mock_io);
    ("src/named_session_lookup_tests.rs", 480, "verifies_name_uniqueness_across_server_pages", Mock_io);
    ("src/managed_new_thread_defaults_tests.rs", 29, "applies_managed_defaults_to_a_new_thread_config", Mock_io);
    ("src/managed_new_thread_defaults_tests.rs", 50, "explicit_model_skips_managed_model_and_reasoning_effort", Mock_io);
    ("src/managed_new_thread_defaults_tests.rs", 68, "explicit_reasoning_effort_skips_managed_model_and_reasoning_effort", Mock_io);
    ("src/managed_new_thread_defaults_tests.rs", 91, "explicit_launch_overrides_take_precedence", Mock_io);
    ("src/managed_new_thread_defaults_tests.rs", 118, "selected_custom_provider_and_service_tier_preserve_the_profile_model", Mock_io);
    ("src/managed_new_thread_defaults_tests.rs", 153, "managed_defaults_win_when_a_project_setting_shadows_the_selected_profile", Mock_io);
    ("src/worktree_startup_tests.rs", 7, "recovery_message_names_checkout_and_safe_manual_action", Snapshot_golden);
    ("src/worktree_startup_tests.rs", 22, "explicit_remote_worktree_rejection_is_snapshotted", Snapshot_golden);
    ("src/worktree_startup_tests.rs", 41, "latest_directory_uses_turn_context_and_preserves_fallback", Mock_io);
    ("src/worktree_startup_tests.rs", 70, "refreshed_bundle_rechecks_source_during_config_reload", Mock_io);
    ("src/session_start_tests.rs", 38, "archived_session_requires_confirmation_before_resume_or_fork", Mock_io);
    ("src/session_start_tests.rs", 171, "session_start_error_surfaces_archived_guidance_without_rollout_path", Pure_semantic);
    ("src/startup_draft_submission_tests.rs", 10, "startup_enter_confirms_one_visible_draft_and_escape_cancels", Mock_io);
    ("src/startup_draft_submission_tests.rs", 54, "startup_submission_honors_configured_submit_binding", Mock_io);
    ("src/startup_draft_submission_tests.rs", 101, "startup_submission_accepts_enter_after_paste_ambiguity_expires", Mock_io);
    ("src/startup_draft_submission_tests.rs", 122, "startup_submission_redirect_to_agents_preserves_only_editable_text", Mock_io);
    ("src/startup_draft_submission_tests.rs", 141, "startup_submission_thread_change_preserves_only_editable_text", Mock_io);
    ("src/startup_draft_layout_tests.rs", 6, "owned_startup_keeps_the_live_bottom_geometry", Snapshot_golden);
    ("src/startup_draft_layout_tests.rs", 37, "new_startup_decoration_tracks_draft_and_session_action", Pure_semantic);
    ("src/startup_draft_layout_tests.rs", 72, "configured_welcome_opt_out_disables_blossom_and_clicks", Mock_io);
    ("src/resume_picker_pagination_error_tests.rs", 9, "later_page_error_preserves_loaded_sessions", Snapshot_golden);
    ("src/session_logs_tests.rs", 9, "memory_and_file_logs_filter_events_and_spans_independently", Mock_io);
    ("src/sidebar_image_tests.rs", 14, "sequential_jpeg_above_raster_limit_opens_at_sidebar_size", Snapshot_golden);
    ("src/sidebar_image_tests.rs", 30, "split_progressive_preview_requires_intact_scans_and_enough_memory", Pure_semantic);
    ("src/sidebar_image_tests.rs", 58, "sidebar_sends_pixels_directly_even_on_file_based_terminals", Mock_io);
    ("src/reactive_tests.rs", 8, "bindings_share_work_and_keep_the_last_value_on_refresh_failure", Mock_io);
    ("src/reactive_tests.rs", 27, "clearing_detaches_old_results_and_changing_input_cancels_orphaned_reads", Mock_io);
    ("src/reactive_tests.rs", 56, "guarded_refresh_retains_cached_history_until_revocation", Mock_io);
    ("src/reactive_tests.rs", 84, "task_progress_and_cancellation_do_not_require_ui_polls", Mock_io);
    ("src/realtime_call_tests.rs", 78, "local_calls_share_runtime_and_follow_auth_changes", Mock_io);
    ("src/realtime_call_tests.rs", 232, "local_calls_require_chatgpt_even_with_provider_credentials", Mock_io);
    ("src/thread_links_tests.rs", 7, "only_exact_thread_links_are_navigable", Pure_semantic);
    ("src/thread_links_tests.rs", 25, "thread_links_are_clickable_without_desktop_hyperlinks", Pure_semantic);
    ("src/image_decode_tests.rs", 53, "decodes_images_in_display_orientation", Pure_semantic);
    ("src/image_decode_tests.rs", 66, "rejects_images_larger_than_the_pixel_budget", Pure_semantic);
    ("src/line_truncation_tests.rs", 7, "halfwidth_sound_marks_stay_with_their_grapheme_when_truncated", Pure_semantic);
    ("src/footer_selection_tests.rs", 25, "rendered_selection_preserves_unicode_links_and_the_selected_revision", Snapshot_golden);
    ("src/footer_selection_tests.rs", 68, "release_copy_and_cross_surface_drags_use_only_visible_text", Pure_semantic);
    ("src/footer_selection_tests.rs", 135, "stationary_clicks_are_deferred_but_dragging_back_does_not_activate", Pure_semantic);
  ]

let count cls =
  List.fold_left
    (fun acc (_, _, _, c) -> if c = cls then acc + 1 else acc)
    0 entries

let skipped_platform_blocked = count Platform_blocked

let census_pin =
  List.length entries = 82
  && count Pure_semantic = 18
  && count Mock_io = 51
  && count Render_frame = 0
  && count Snapshot_golden = 13
  && count Platform_blocked = 0
  && skipped_platform_blocked = 0
