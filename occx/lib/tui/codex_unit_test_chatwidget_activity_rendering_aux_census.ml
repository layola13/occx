(* Unit-test surface, tui support round 2 line C census
   (2026-12-27).  Chatwidget activity/rendering aux chunk:
   tool_activity 8 + computer_activity 5 +
   dynamic_activity 3 + subagent_activity 3 +
   rendering 14 + completion_styling 6 +
   history_projection 7 + replay_render 3 +
   terminal_title 7 + program_status 2 +
   terminal_program_status 2 + list_spacing 1 +
   sparkle_submission 1 + compaction 6 + pets 6 +
   copy_export_picker 5 + worktree_picker 5 = 84 of
   the 7,407 denominator, all net new (逐名核对全部
   codex_unit_test_*census*.ml 与 verdicts, none of
   these 84 names was previously mapped; the already
   done main_path / plan-exec-review / slash-permission /
   question-guardian-mcp / realtime_voice /
   popups-settings / history-status /
   appserver-usage-startup / composer-side /
   goal-model-usage subclusters are avoided).
   Lion four-way: Pure_semantic = A (39), Mock_io = B
   (8: visualization root resolution, goal-clock draw
   channel, pet asset loading, clipboard/export payload,
   local-git checkout probe mocked, assertions pinned),
   Snapshot_golden = D (37: frame/golden format frozen,
   state/wording assertion pinned), Platform_blocked = C
   (0; no windows/macOS cfg arm in this chunk).
   Dual caliber, never mixed: A+B = 47 semantic pins
   versus D = 37 frozen snapshot entries.  Census alone
   does not reduce the residual; executable pins live in
   codex_unit_test_chatwidget_activity_rendering_aux_checks. *)

type classification =
  | Pure_semantic
  | Mock_io
  | Render_frame
  | Snapshot_golden
  | Platform_blocked

let files =
  [
    "src/chatwidget/tests/tool_activity_tests.rs";
    "src/chatwidget/tests/computer_activity_tests.rs";
    "src/chatwidget/tests/dynamic_activity_tests.rs";
    "src/chatwidget/tests/subagent_activity_tests.rs";
    "src/chatwidget/rendering_tests.rs";
    "src/chatwidget/tests/completion_styling_tests.rs";
    "src/chatwidget/tests/history_projection.rs";
    "src/chatwidget/tests/replay_render_tests.rs";
    "src/chatwidget/tests/terminal_title.rs";
    "src/chatwidget/tests/program_status.rs";
    "src/chatwidget/tests/terminal_program_status.rs";
    "src/chatwidget/tests/list_spacing_tests.rs";
    "src/chatwidget/tests/sparkle_submission_tests.rs";
    "src/chatwidget/tests/compaction_tests.rs";
    "src/chatwidget/pets_tests.rs";
    "src/chatwidget/tests/copy_export_picker_tests.rs";
    "src/chatwidget/tests/worktree_picker_tests.rs";
  ]

let entries =
  [
    ("tool_activity_tests.rs", 3, "image_result_live_and_replay_render_in_the_owning_call", Snapshot_golden);
    ("tool_activity_tests.rs", 49, "mcp_tool_call_progress_preserves_out_of_order_results_in_read_only_history", Pure_semantic);
    ("tool_activity_tests.rs", 66, "mcp_tool_call_progress_updates_only_the_matching_live_row", Snapshot_golden);
    ("tool_activity_tests.rs", 164, "mcp_tool_call_progress_follows_a_deferred_start_and_stops_at_interruption", Snapshot_golden);
    ("tool_activity_tests.rs", 205, "mcp_tool_call_progress_survives_an_interleaved_command", Pure_semantic);
    ("tool_activity_tests.rs", 276, "cloud_recovery_finishes_a_seen_mcp_call_only_in_its_owning_turn", Snapshot_golden);
    ("tool_activity_tests.rs", 317, "mcp_calls_release_native_scrollback_when_the_attachment_stops", Snapshot_golden);
    ("tool_activity_tests.rs", 368, "mcp_result_survives_a_plan_tail_refresh", Snapshot_golden);
    ("computer_activity_tests.rs", 30, "computer_activity_live_and_replay_group_identically", Snapshot_golden);
    ("computer_activity_tests.rs", 66, "computer_activity_keeps_reasoning_in_order_live_and_replayed", Snapshot_golden);
    ("computer_activity_tests.rs", 133, "computer_activity_preserves_boundaries_and_expanded_output", Pure_semantic);
    ("computer_activity_tests.rs", 157, "computer_activity_out_of_order_completion_and_interruption", Snapshot_golden);
    ("computer_activity_tests.rs", 180, "restored_computer_activity_stops_showing_progress_at_idle", Snapshot_golden);
    ("dynamic_activity_tests.rs", 33, "terminal_dynamic_activity_retains_calls_across_both_fallbacks", Snapshot_golden);
    ("dynamic_activity_tests.rs", 85, "owned_dynamic_activity_updates_the_retained_row_after_config_refresh", Pure_semantic);
    ("dynamic_activity_tests.rs", 114, "turn_finalization_drains_lifecycle_queue_before_interrupting_remaining_calls", Snapshot_golden);
    ("subagent_activity_tests.rs", 80, "subagent_completion_preserves_stream_and_authoritative_answer", Snapshot_golden);
    ("subagent_activity_tests.rs", 135, "interrupted_answer_flushes_queued_subagent_activity", Pure_semantic);
    ("subagent_activity_tests.rs", 163, "terminal_turn_drains_subagents_without_opening_queued_questions", Pure_semantic);
    ("rendering_tests.rs", 78, "owned_bottom_pane_preserves_draft_cursor_and_read_only_notice", Pure_semantic);
    ("rendering_tests.rs", 129, "owned_live_history_keeps_all_sources_in_each_presentation", Snapshot_golden);
    ("rendering_tests.rs", 231, "external_writer_view_shows_notice_instead_of_composer", Snapshot_golden);
    ("rendering_tests.rs", 267, "external_writer_fork_progress_restores_the_previous_view", Snapshot_golden);
    ("rendering_tests.rs", 296, "external_writer_notice_uses_current_transcript_shortcut", Pure_semantic);
    ("rendering_tests.rs", 310, "active_transcript_preserves_clipped_markdown_hyperlinks", Pure_semantic);
    ("rendering_tests.rs", 380, "initial_session_header_starts_at_the_top_of_the_viewport", Snapshot_golden);
    ("rendering_tests.rs", 410, "active_cell_layout_reuses_heights_without_freezing_animation", Pure_semantic);
    ("rendering_tests.rs", 433, "active_cell_layout_preserves_custom_height_and_bottom_scroll", Snapshot_golden);
    ("rendering_tests.rs", 466, "active_cell_layout_invalidates_width_revision_mode_theme_and_identity", Pure_semantic);
    ("rendering_tests.rs", 510, "externally_mutable_active_cells_bypass_persistent_layout_cache", Pure_semantic);
    ("rendering_tests.rs", 525, "removing_active_cell_invalidates_layout_before_reusing_its_identity", Pure_semantic);
    ("rendering_tests.rs", 547, "external_writer_notice_offers_command_center", Snapshot_golden);
    ("rendering_tests.rs", 557, "provider_error_preserves_draft_and_survives_thread_navigation", Snapshot_golden);
    ("completion_styling_tests.rs", 73, "completion_follows_plain_and_streamed_tool_answers", Snapshot_golden);
    ("completion_styling_tests.rs", 101, "completion_live_shows_known_durations_and_preserves_timestamp_fallback", Pure_semantic);
    ("completion_styling_tests.rs", 133, "completion_replay_preserves_metadata_and_input_without_live_side_effects", Pure_semantic);
    ("completion_styling_tests.rs", 196, "completion_replay_waits_for_older_turn_items_to_load", Pure_semantic);
    ("completion_styling_tests.rs", 239, "completion_failed_and_interrupted_turns_do_not_report_success", Pure_semantic);
    ("completion_styling_tests.rs", 267, "completion_snapshot_normalization_preserves_clock_only_message_lines", Snapshot_golden);
    ("history_projection.rs", 11, "replay_resolves_visualizations_only_for_messages_that_can_use_them", Mock_io);
    ("history_projection.rs", 120, "older_tool_projection_matches_initial_replay", Snapshot_golden);
    ("history_projection.rs", 291, "snapshot_formatter_reasoning_matches_compact_and_detailed_replay", Snapshot_golden);
    ("history_projection.rs", 361, "raw_reasoning_keeps_its_own_heading", Snapshot_golden);
    ("history_projection.rs", 380, "snapshot_formatter_completed_patch_needs_no_started_notification", Snapshot_golden);
    ("history_projection.rs", 418, "snapshot_formatter_live_and_buffered_patch_notifications_render_once", Snapshot_golden);
    ("history_projection.rs", 455, "snapshot_formatter_empty_success_and_failed_patch_keep_their_outcomes", Snapshot_golden);
    ("replay_render_tests.rs", 6, "completed_replay_preserves_messages_and_draft_across_reconstruction", Snapshot_golden);
    ("replay_render_tests.rs", 46, "hidden_cloud_reply_preserves_only_this_turns_committed_notification", Pure_semantic);
    ("replay_render_tests.rs", 223, "cloud_turn_start_separates_replies_when_completion_was_intercepted", Snapshot_golden);
    ("terminal_title.rs", 7, "daybreak_status_surfaces_follow_the_model_and_thread_preference", Snapshot_golden);
    ("terminal_title.rs", 53, "goal_clock_refresh_redraws_only_when_elapsed_label_changes", Mock_io);
    ("terminal_title.rs", 111, "terminal_title_shows_action_required_while_exec_approval_is_pending", Pure_semantic);
    ("terminal_title.rs", 188, "terminal_title_action_required_respects_spinner_setting", Pure_semantic);
    ("terminal_title.rs", 218, "terminal_title_action_required_blinks_when_animations_are_enabled", Pure_semantic);
    ("terminal_title.rs", 264, "terminal_title_activity_indicators_do_not_animate_when_animations_are_disabled", Pure_semantic);
    ("terminal_title.rs", 301, "thread_identity_renders_names_and_fallbacks_on_both_surfaces", Snapshot_golden);
    ("program_status.rs", 9, "program_status_tracks_live_results_and_resolved_approvals", Snapshot_golden);
    ("program_status.rs", 99, "program_status_does_not_treat_replayed_results_as_new_or_hide_follow_up_work", Pure_semantic);
    ("terminal_program_status.rs", 10, "session_status_follows_existing_lifecycle_state", Pure_semantic);
    ("terminal_program_status.rs", 62, "session_status_detail_uses_only_foreground_activity", Snapshot_golden);
    ("list_spacing_tests.rs", 7, "list_spacing_streams_compact_then_reflows_on_completion_or_interruption", Snapshot_golden);
    ("sparkle_submission_tests.rs", 10, "ordinary_and_prepared_image_submissions_consume_the_sparkle_before_rendering", Pure_semantic);
    ("compaction_tests.rs", 30, "compaction_status_survives_follow_up_and_preserves_turn_time", Snapshot_golden);
    ("compaction_tests.rs", 92, "manual_compaction_shows_status_before_backend_events", Pure_semantic);
    ("compaction_tests.rs", 105, "compaction_status_clears_when_turn_ends_without_item_completion", Pure_semantic);
    ("compaction_tests.rs", 137, "compaction_history_does_not_start_a_timer_or_finish_live_compaction", Pure_semantic);
    ("compaction_tests.rs", 161, "compaction_snapshot_restores_elapsed_time_and_clears_on_replayed_completion", Pure_semantic);
    ("compaction_tests.rs", 203, "compaction_retry_status_returns_to_compacting", Pure_semantic);
    ("pets_tests.rs", 5, "pet_load_without_runtime_sends_completion_event", Mock_io);
    ("pets_tests.rs", 29, "configured_pet_loads_are_scoped_across_widget_replacements", Mock_io);
    ("pets_tests.rs", 96, "shared_pet_load_uses_cached_builtin_assets", Mock_io);
    ("pets_tests.rs", 124, "stale_pet_preview_completion_keeps_current_preview", Pure_semantic);
    ("pets_tests.rs", 140, "stale_pet_selection_completion_keeps_current_loading_popup", Pure_semantic);
    ("pets_tests.rs", 158, "reloading_pet_policy_hides_the_pet_and_discards_pending_selection", Pure_semantic);
    ("copy_export_picker_tests.rs", 8, "whole_response_copy_uses_followup_labels", Mock_io);
    ("copy_export_picker_tests.rs", 38, "completed_response_copy_preserves_markdown_line_endings", Snapshot_golden);
    ("copy_export_picker_tests.rs", 61, "copy_export_picker_custom_keys_preserve_payloads_and_composer_draft", Mock_io);
    ("copy_export_picker_tests.rs", 191, "owned_copy_opens_transcript_selection", Pure_semantic);
    ("copy_export_picker_tests.rs", 207, "completed_copy_source_survives_replay_and_stream_consolidation", Pure_semantic);
    ("worktree_picker_tests.rs", 8, "slash_new_and_fork_offer_checkout_choices_inside_local_git_repository", Mock_io);
    ("worktree_picker_tests.rs", 107, "slash_worktree_offers_current_or_new_conversation", Pure_semantic);
    ("worktree_picker_tests.rs", 129, "worktree_browser_actions_and_stale_results", Pure_semantic);
    ("worktree_picker_tests.rs", 236, "worktree_browser_names_archived_and_missing_owners", Pure_semantic);
    ("worktree_picker_tests.rs", 295, "worktree_picker_custom_keys_preserve_draft_and_protect_current_checkout", Pure_semantic);
  ]

let count cls =
  List.fold_left
    (fun acc (_, _, _, c) -> if c = cls then acc + 1 else acc)
    0 entries

let census_pin =
  List.length entries = 84
  && count Pure_semantic = 39
  && count Mock_io = 8
  && count Render_frame = 0
  && count Snapshot_golden = 37
  && count Platform_blocked = 0
