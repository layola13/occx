(* Unit-test surface, tui support round 2 A-line census
   (config line supporting tui, 2026-12-27).
   App recap/title/tips cluster: recap_tests 45 +
   tests/recap_generation_tests 8 + thread_title_tests
   23 + turn_tips_tests 5 = 81 of the 7,407 denominator.
   Checked name by name against every
   codex_unit_test_*census*.ml and the verdicts registry
   first: none of these 81 was already mapped (earlier
   recap/title scenario transcriptions in checks modules
   were never census-registered, so they do not count);
   gross = net new = 81.  Avoids the already-done
   backend reconnect/exit, agent center/actions, agents
   overview/discovery, key/startup/routing,
   lifecycle/safety and server session/launch clusters.
   Lion four-way: Pure_semantic = A, Mock_io = B
   (timer/channel/app-server harness mocked, assertions
   pinned), Snapshot_golden = D (frame/golden format
   frozen, state/wording pinned), Platform_blocked = C
   (0: the windows cwd arm in the remote-workspace test
   is a data branch simulated on this host, nothing
   skip-counted).  Census alone does not reduce the
   residual; executable pins live in
   codex_unit_test_app_recap_title_tips_checks.
   Dual caliber: A+B semantic pins and D snapshot
   entries are reported separately, never mixed. *)

type classification =
  | Pure_semantic
  | Mock_io
  | Render_frame
  | Snapshot_golden
  | Platform_blocked

let files =
  [ "src/app/recap_tests.rs";
    "src/app/tests/recap_generation_tests.rs";
    "src/app/thread_title_tests.rs";
    "src/app/turn_tips_tests.rs" ]

let entries =
  [
    ("recap_tests.rs", 74, "recap_history_preserves_chronological_user_and_assistant_messages", Pure_semantic);
    ("recap_tests.rs", 92, "mid_turn_recap_stops_before_live_replies_and_steers", Pure_semantic);
    ("recap_tests.rs", 118, "recap_history_keeps_only_the_most_recent_eight_user_turns", Pure_semantic);
    ("recap_tests.rs", 136, "recap_history_ignores_activity_previous_recaps_and_empty_messages", Pure_semantic);
    ("recap_tests.rs", 154, "recap_history_preserves_latest_user_turn_when_latest_response_is_oversized", Pure_semantic);
    ("recap_tests.rs", 167, "recap_history_caps_utf8_bytes_without_splitting_characters", Pure_semantic);
    ("recap_tests.rs", 178, "recap_history_keeps_eight_exchanges_and_the_pending_correction_once", Pure_semantic);
    ("recap_tests.rs", 194, "recap_history_preserves_steering_and_intermediate_progress", Pure_semantic);
    ("recap_tests.rs", 214, "recap_history_drops_old_whole_exchanges_before_clipping_newest", Pure_semantic);
    ("recap_tests.rs", 228, "recap_history_excerpts_both_ends_and_keeps_the_latest_correction", Pure_semantic);
    ("recap_tests.rs", 251, "oversized_request_uses_space_left_by_short_reply_and_correction", Pure_semantic);
    ("recap_tests.rs", 274, "generated_recap_is_normalized_and_bounded", Pure_semantic);
    ("recap_tests.rs", 324, "recap_requires_focus_loss_and_three_completed_turns", Pure_semantic);
    ("recap_tests.rs", 340, "recap_waits_after_focus_loss_even_if_turn_completed_earlier", Pure_semantic);
    ("recap_tests.rs", 357, "completed_turn_resets_recap_deadline_while_unfocused", Pure_semantic);
    ("recap_tests.rs", 374, "failed_turn_invalidates_ready_recap_without_counting_as_completed", Pure_semantic);
    ("recap_tests.rs", 391, "repeated_focus_loss_does_not_restart_recap_delay", Pure_semantic);
    ("recap_tests.rs", 406, "regaining_focus_prevents_recap_generation", Pure_semantic);
    ("recap_tests.rs", 421, "regaining_focus_cancels_scheduled_check", Mock_io);
    ("recap_tests.rs", 445, "regaining_focus_preserves_only_manual_in_flight_request", Pure_semantic);
    ("recap_tests.rs", 482, "scheduled_check_fires_after_thirty_minutes", Mock_io);
    ("recap_tests.rs", 511, "rescheduling_check_cancels_the_earlier_timer", Mock_io);
    ("recap_tests.rs", 549, "auto_recap_opt_out_cancels_scheduling_after_restored_progress", Mock_io);
    ("recap_tests.rs", 575, "dropping_recap_state_cancels_timer", Mock_io);
    ("recap_tests.rs", 596, "another_recap_requires_two_additional_completed_turns", Pure_semantic);
    ("recap_tests.rs", 621, "replacing_the_primary_thread_resets_progress_but_preserves_focus", Pure_semantic);
    ("recap_tests.rs", 642, "restored_history_counts_only_completed_turns", Pure_semantic);
    ("recap_tests.rs", 663, "restored_history_never_reduces_observed_completed_turns", Pure_semantic);
    ("recap_tests.rs", 684, "recap_history_cell_uses_hanging_indent_and_right_padding", Snapshot_golden);
    ("recap_tests.rs", 710, "recap_history_cell_wraps_in_narrow_terminals", Snapshot_golden);
    ("recap_tests.rs", 729, "recap_history_uses_one_separator_before_following_message", Snapshot_golden);
    ("recap_tests.rs", 757, "recap_history_cell_preserves_unicode_and_url_tokens", Snapshot_golden);
    ("recap_tests.rs", 776, "recap_history_cell_wraps_long_urls_in_narrow_terminals", Snapshot_golden);
    ("recap_tests.rs", 810, "recap_history_cell_splits_only_urls_wider_than_the_text_column", Snapshot_golden);
    ("recap_tests.rs", 841, "recap_history_cell_uses_available_space_below_indent_width", Snapshot_golden);
    ("recap_tests.rs", 864, "recap_history_cell_preserves_heading_in_raw_history", Snapshot_golden);
    ("recap_tests.rs", 880, "recap_history_cell_wraps_next_action_urls_in_narrow_terminals", Snapshot_golden);
    ("recap_tests.rs", 908, "recap_history_cell_preserves_line_breaks_and_optional_next", Snapshot_golden);
    ("recap_tests.rs", 988, "generated_recap_is_returned_for_synchronous_insertion", Mock_io);
    ("recap_tests.rs", 1012, "auto_recap_opt_out_discards_results_without_retrying", Mock_io);
    ("recap_tests.rs", 1033, "obsolete_recap_result_does_not_clear_the_current_request", Mock_io);
    ("recap_tests.rs", 1053, "manual_recap_snapshot_can_arrive_after_the_turn_finishes", Mock_io);
    ("recap_tests.rs", 1073, "newer_terminal_turn_invalidates_generated_recap", Mock_io);
    ("recap_tests.rs", 1095, "manual_recap_failure_does_not_schedule_retry", Mock_io);
    ("recap_tests.rs", 1128, "recap_failure_retries_once_for_the_same_turn_revision", Mock_io);
    ("recap_generation_tests.rs", 61, "recap_generation_uses_bounded_structured_request_and_inserts_result", Mock_io);
    ("recap_generation_tests.rs", 231, "manual_recap_works_when_auto_recap_disabled", Mock_io);
    ("recap_generation_tests.rs", 340, "cloud_recap_stays_idle_and_reports_manual_unavailability", Snapshot_golden);
    ("recap_generation_tests.rs", 379, "auto_recap_opt_out_blocks_requests_and_cleans_up_pending_start", Snapshot_golden);
    ("recap_generation_tests.rs", 445, "recap_generation_uses_remote_workspace_cwd", Mock_io);
    ("recap_generation_tests.rs", 483, "temporary_recap_threads_disable_memories_and_remote_mcp_servers", Mock_io);
    ("recap_generation_tests.rs", 594, "recap_check_rejects_a_non_displayed_thread", Mock_io);
    ("recap_generation_tests.rs", 624, "recap_check_rejects_a_running_turn", Mock_io);
    ("thread_title_tests.rs", 39, "first_title_keeps_the_request_after_a_long_preamble", Pure_semantic);
    ("thread_title_tests.rs", 49, "cloud_admission_names_the_thread_even_if_the_first_item_is_still_in_flight", Mock_io);
    ("thread_title_tests.rs", 55, "cloud_completion_names_from_history_outside_the_viewport", Snapshot_golden);
    ("thread_title_tests.rs", 209, "automatic_thread_title_respects_origin_metadata_after_switching", Mock_io);
    ("thread_title_tests.rs", 306, "slash_rename_generates_editable_title_through_embedded_app_server", Mock_io);
    ("thread_title_tests.rs", 312, "automatic_thread_title_replaces_the_provisional_name", Snapshot_golden);
    ("thread_title_tests.rs", 317, "automatic_thread_title_saves_the_first_message_if_generation_fails", Mock_io);
    ("thread_title_tests.rs", 323, "manual_rename_cancels_running_thread_title", Snapshot_golden);
    ("thread_title_tests.rs", 328, "overview_rename_cancels_running_thread_title", Mock_io);
    ("thread_title_tests.rs", 702, "canceled_thread_title_ignores_late_start_and_completion", Snapshot_golden);
    ("thread_title_tests.rs", 813, "cloud_manual_rename_can_retry_after_an_in_flight_automatic_write", Mock_io);
    ("thread_title_tests.rs", 878, "rename_prompt_uses_latest_request_and_final_answer_of_two_recent_turns", Pure_semantic);
    ("thread_title_tests.rs", 918, "rename_prompt_pairs_only_answers_after_the_latest_request_in_a_turn", Pure_semantic);
    ("thread_title_tests.rs", 942, "rename_prompt_strips_ide_context_and_quotes_pending_request_as_data", Pure_semantic);
    ("thread_title_tests.rs", 966, "title_prompts_bound_each_field_independently_on_unicode_boundaries", Pure_semantic);
    ("thread_title_tests.rs", 990, "rename_prompt_requires_conversation_text_even_with_an_existing_title", Pure_semantic);
    ("thread_title_tests.rs", 1008, "normalizes_generated_title_whitespace", Pure_semantic);
    ("thread_title_tests.rs", 1016, "removes_wrapping_quotes_and_trailing_punctuation_from_generated_titles", Pure_semantic);
    ("thread_title_tests.rs", 1034, "preserves_meaningful_leading_punctuation_in_generated_titles", Pure_semantic);
    ("thread_title_tests.rs", 1050, "rejects_invalid_or_empty_generated_titles", Pure_semantic);
    ("thread_title_tests.rs", 1071, "truncates_generated_titles_without_splitting_unicode", Pure_semantic);
    ("thread_title_tests.rs", 1104, "failed_thread_title_requests_are_removed", Mock_io);
    ("thread_title_tests.rs", 1176, "title_helper_conflict_preserves_existing_owner", Mock_io);
    ("turn_tips_tests.rs", 41, "completion_cadence_counts_exposure_and_ignores_duplicate_or_failed_turns", Pure_semantic);
    ("turn_tips_tests.rs", 87, "working_deadline_rearms_and_hidden_rows_do_not_spend_exposure", Mock_io);
    ("turn_tips_tests.rs", 196, "turn_tip_placements_and_completion_barrier", Snapshot_golden);
    ("turn_tips_tests.rs", 419, "working_tip_stays_put_through_mouse_selection", Snapshot_golden);
    ("turn_tips_tests.rs", 590, "streaming_keeps_the_working_row_and_composer_stable", Snapshot_golden);
  ]

let count cls =
  List.fold_left
    (fun acc (_, _, _, c) -> if c = cls then acc + 1 else acc)
    0 entries

let skipped_platform_blocked = count Platform_blocked

let census_pin =
  List.length entries = 81
  && count Pure_semantic = 35
  && count Mock_io = 27
  && count Render_frame = 0
  && count Snapshot_golden = 19
  && count Platform_blocked = 0
  && skipped_platform_blocked = 0
