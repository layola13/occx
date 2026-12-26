(* Unit-test surface, thirteenth expansion census (tui
   line, 2026-12-27).  Main-path chunk after chatwidget
   history/status: realtime handoff_privacy 12 +
   handoffs 9 + lifecycle 32 + transcripts 29 +
   speech_recovery 15 + caption_replay 8 = 105 of the
   7,407 denominator.  Lion four-way: Pure_semantic = A,
   Mock_io = B (lifecycle peer/offer/audio/session-lock
   harness mocked, assertions pinned), Snapshot_golden
   = D (frame/golden format frozen, state/wording
   assertion pinned where present), Platform_blocked = C
   (none in this chunk; no windows/macOS cfg arm).
   Census alone does not reduce the residual; executable
   pins live in
   codex_unit_test_chatwidget_realtime_voice_checks. *)

type classification =
  | Pure_semantic
  | Mock_io
  | Render_frame
  | Snapshot_golden
  | Platform_blocked

let files =
  [ "src/chatwidget/realtime_tests/handoff_privacy.rs";
    "src/chatwidget/realtime_tests/handoffs.rs";
    "src/chatwidget/realtime_tests/lifecycle.rs";
    "src/chatwidget/realtime_tests/transcripts.rs";
    "src/chatwidget/realtime_tests/speech_recovery.rs";
    "src/chatwidget/realtime_tests/caption_replay.rs" ]

let entries =
  [
    ("handoff_privacy.rs", 33, "typed_turn_remains_a_normal_text_response_while_voice_is_active", Pure_semantic);
    ("handoff_privacy.rs", 70, "typed_steering_restores_normal_output_for_an_existing_voice_item", Snapshot_golden);
    ("handoff_privacy.rs", 125, "newer_voice_steering_an_existing_typed_turn_is_spoken_once", Pure_semantic);
    ("handoff_privacy.rs", 172, "voice_handoff_preserves_started_typed_reasoning_but_hides_new_reasoning", Snapshot_golden);
    ("handoff_privacy.rs", 274, "voice_delegation_without_transcript_can_steer_an_existing_typed_turn", Pure_semantic);
    ("handoff_privacy.rs", 313, "typed_agent_item_completes_visibly_after_voice_handoff", Pure_semantic);
    ("handoff_privacy.rs", 356, "stale_voice_handoff_after_newer_typed_input_is_never_spoken", Pure_semantic);
    ("handoff_privacy.rs", 367, "typed_submission_suppresses_old_speaker_audio", Pure_semantic);
    ("handoff_privacy.rs", 389, "late_voice_transcript_after_typed_input_cannot_revive_a_stale_handoff", Pure_semantic);
    ("handoff_privacy.rs", 404, "duplicate_delta_less_transcript_after_typed_input_cannot_revive_old_voice", Pure_semantic);
    ("handoff_privacy.rs", 426, "stale_voice_handoff_longer_than_the_display_limit_cannot_be_revived", Pure_semantic);
    ("handoff_privacy.rs", 449, "new_voice_handoff_without_transcript_still_speaks_after_a_typed_turn", Pure_semantic);
    ("handoffs.rs", 7, "closing_voice_before_turn_completion_restores_the_delegated_answer_once", Pure_semantic);
    ("handoffs.rs", 51, "delegated_voice_work_speaks_only_the_completed_final_answer_once", Pure_semantic);
    ("handoffs.rs", 122, "delegation_started_before_peer_connection_keeps_its_voice_origin", Pure_semantic);
    ("handoffs.rs", 174, "delegated_async_question_stays_local_and_expires_when_its_turn_ends", Pure_semantic);
    ("handoffs.rs", 229, "typed_turn_running_during_peer_connection_stays_typed", Pure_semantic);
    ("handoffs.rs", 249, "delegated_item_that_becomes_final_at_turn_completion_is_recoverable", Pure_semantic);
    ("handoffs.rs", 293, "explicit_final_answer_can_explain_private_channel_markers", Snapshot_golden);
    ("handoffs.rs", 349, "newer_spoken_input_prevents_an_older_voice_turn_from_speaking", Pure_semantic);
    ("handoffs.rs", 384, "newer_voice_delegation_on_the_same_turn_speaks_only_its_own_answer", Pure_semantic);
    ("lifecycle.rs", 11, "voice_cannot_start_in_a_side_conversation", Mock_io);
    ("lifecycle.rs", 34, "mute_during_startup_is_saved_before_the_offer_handle_exists", Mock_io);
    ("lifecycle.rs", 49, "voice_cannot_start_on_a_parent_owned_thread", Mock_io);
    ("lifecycle.rs", 66, "stopping_while_the_offer_is_pending_resets_the_session", Mock_io);
    ("lifecycle.rs", 105, "resetting_pending_voice_aborts_without_reporting_a_backend_session", Mock_io);
    ("lifecycle.rs", 124, "audio_failure_cancels_pending_voice_and_reports_the_device_error", Mock_io);
    ("lifecycle.rs", 158, "cloud_stop_finishes_if_the_peer_closes_before_the_stop_reply", Mock_io);
    ("lifecycle.rs", 180, "voice_waits_for_the_previous_session_to_close_before_restarting", Mock_io);
    ("lifecycle.rs", 198, "canceled_offer_is_ignored_after_a_new_start_attempt", Mock_io);
    ("lifecycle.rs", 223, "voice_startup_failure_preserves_the_specific_error", Snapshot_golden);
    ("lifecycle.rs", 255, "previous_terminals_close_on_shared_thread_does_not_cancel_local_offer", Mock_io);
    ("lifecycle.rs", 281, "cloud_connection_replacement_can_end_a_call_before_started", Mock_io);
    ("lifecycle.rs", 295, "queued_provider_answer_is_rejected_before_takeover_wakeup_is_handled", Mock_io);
    ("lifecycle.rs", 314, "takeover_stops_the_original_thread_and_explains_why", Snapshot_golden);
    ("lifecycle.rs", 341, "voice_becomes_active_only_after_backend_and_current_peer_are_ready", Snapshot_golden);
    ("lifecycle.rs", 378, "voice_close_history_distinguishes_system_sleep", Snapshot_golden);
    ("lifecycle.rs", 411, "system_sleep_stop_error_accounts_for_old_close_in_either_order", Mock_io);
    ("lifecycle.rs", 435, "sleep_stop_recovers_when_cleanup_fails_or_never_reports_a_close", Mock_io);
    ("lifecycle.rs", 492, "realtime_error_observed_before_sleep_remains_visible_if_dispatched_after_sleep", Mock_io);
    ("lifecycle.rs", 519, "voice_waits_for_peer_when_backend_starts_first", Mock_io);
    ("lifecycle.rs", 538, "startup_retry_waits_for_closed_then_uses_a_fresh_attempt_and_preserves_mute", Snapshot_golden);
    ("lifecycle.rs", 616, "startup_retry_is_cancelled_while_waiting_for_backend_close", Mock_io);
    ("lifecycle.rs", 655, "already_locked_session_prevents_microphone_startup", Mock_io);
    ("lifecycle.rs", 672, "session_lock_stops_a_parked_call_and_ignores_its_late_notice_after_restart", Mock_io);
    ("lifecycle.rs", 716, "session_lock_during_retry_cleanup_keeps_the_microphone_off", Snapshot_golden);
    ("lifecycle.rs", 761, "startup_transport_close_before_peer_timeout_retries_once_and_ignores_old_result", Snapshot_golden);
    ("lifecycle.rs", 831, "startup_retry_never_retries_twice_or_retries_other_errors_or_active_sessions", Mock_io);
    ("lifecycle.rs", 869, "failure_cleanup_does_not_attribute_stop_to_the_user", Snapshot_golden);
    ("lifecycle.rs", 904, "acknowledged_stop_releases_voice_even_without_a_close_notification", Mock_io);
    ("lifecycle.rs", 918, "local_live_stop_waits_for_attachment_rejection_in_either_order", Mock_io);
    ("lifecycle.rs", 957, "local_live_attachment_that_succeeds_during_stop_still_waits_for_close", Mock_io);
    ("lifecycle.rs", 973, "takeover_during_attachment_frees_voice_controls_without_a_close", Mock_io);
    ("transcripts.rs", 13, "interleaved_transcripts_keep_interrupted_speech_suppressed", Pure_semantic);
    ("transcripts.rs", 42, "delayed_user_transcript_suppresses_old_audio_after_microphone_mute", Pure_semantic);
    ("transcripts.rs", 60, "interleaved_transcripts_do_not_discard_the_interrupting_request", Pure_semantic);
    ("transcripts.rs", 101, "completed_user_transcript_keeps_the_old_assistant_turn_suppressed", Pure_semantic);
    ("transcripts.rs", 122, "final_only_assistant_transcript_cannot_release_an_interruption", Pure_semantic);
    ("transcripts.rs", 139, "transcript_deltas_track_the_current_speaker", Pure_semantic);
    ("transcripts.rs", 196, "reduced_motion_keeps_user_transcripts_hidden_until_finalized", Pure_semantic);
    ("transcripts.rs", 225, "unexpected_voice_close_preserves_partial_transcripts_once", Pure_semantic);
    ("transcripts.rs", 257, "interleaved_partial_transcripts_survive_voice_close", Snapshot_golden);
    ("transcripts.rs", 286, "interleaved_partials_transfer_once_on_thread_switch", Pure_semantic);
    ("transcripts.rs", 303, "intentional_stop_preserves_both_interleaved_partials_once", Pure_semantic);
    ("transcripts.rs", 330, "stopping_voice_keeps_the_complete_late_final_caption", Snapshot_golden);
    ("transcripts.rs", 361, "separate_late_finals_with_a_shared_prefix_keep_both_full_captions", Pure_semantic);
    ("transcripts.rs", 385, "direct_reset_preserves_both_partial_speakers_for_replay", Pure_semantic);
    ("transcripts.rs", 423, "stopping_voice_preserves_the_live_transcript_once", Snapshot_golden);
    ("transcripts.rs", 477, "transcript_completion_waits_for_normal_agent_stream_consolidation", Pure_semantic);
    ("transcripts.rs", 527, "transcript_handoff_moves_deferred_repeats_and_partial_once", Pure_semantic);
    ("transcripts.rs", 579, "dropped_deferred_captions_do_not_return_on_thread_replacement", Pure_semantic);
    ("transcripts.rs", 604, "transcripts_are_preserved_while_the_peer_is_connecting", Pure_semantic);
    ("transcripts.rs", 641, "transcript_deltas_keep_a_bounded_utf8_suffix", Pure_semantic);
    ("transcripts.rs", 655, "completed_transcript_is_added_to_history_and_clears_the_caption", Snapshot_golden);
    ("transcripts.rs", 686, "completed_transcript_preserves_the_other_speakers_caption", Pure_semantic);
    ("transcripts.rs", 703, "live_voice_split_flap_animates_without_changing_final_history", Pure_semantic);
    ("transcripts.rs", 736, "spoken_user_transcript_preserves_red_chevron_and_canonical_history", Pure_semantic);
    ("transcripts.rs", 776, "quiet_voice_turns_accept_audio_before_assistant_captions", Pure_semantic);
    ("transcripts.rs", 799, "new_voice_turn_interrupts_uncaptioned_queued_speech", Pure_semantic);
    ("transcripts.rs", 830, "completed_user_caption_stays_visible_until_history_commit", Snapshot_golden);
    ("transcripts.rs", 872, "animated_interleaved_captions_keep_settled_words_visible", Snapshot_golden);
    ("transcripts.rs", 928, "empty_interleaved_caption_completion_invalidates_overlay", Pure_semantic);
    ("speech_recovery.rs", 21, "paraphrased_voice_answers_do_not_reappear_on_overflow_or_stop", Snapshot_golden);
    ("speech_recovery.rs", 75, "cloud_delegated_answer_stays_in_text_transcript", Snapshot_golden);
    ("speech_recovery.rs", 128, "failed_speech_recovers_only_for_the_current_input", Pure_semantic);
    ("speech_recovery.rs", 175, "delayed_voice_transcript_preserves_unspoken_text_fallback", Snapshot_golden);
    ("speech_recovery.rs", 212, "queued_voice_answers_return_to_history_once_if_voice_closes_before_delivery", Pure_semantic);
    ("speech_recovery.rs", 278, "pending_voice_answers_stay_bounded_without_restoring_old_inputs", Pure_semantic);
    ("speech_recovery.rs", 352, "delegated_analysis_never_enters_history_on_completion_overflow_or_stop", Pure_semantic);
    ("speech_recovery.rs", 428, "delegated_reasoning_never_enters_live_history", Pure_semantic);
    ("speech_recovery.rs", 598, "answer_exceeding_speech_budget_is_shown_in_full_instead", Pure_semantic);
    ("speech_recovery.rs", 651, "oversized_delegated_answer_remains_in_normal_history", Pure_semantic);
    ("speech_recovery.rs", 686, "final_item_that_grows_after_completion_is_not_queued_without_recovery", Pure_semantic);
    ("speech_recovery.rs", 728, "interrupted_voice_delegation_never_speaks_a_completed_item", Pure_semantic);
    ("speech_recovery.rs", 753, "replay_projects_the_delegated_request_without_internal_xml", Pure_semantic);
    ("speech_recovery.rs", 778, "locally_typed_delegation_shaped_text_keeps_its_normal_answer", Pure_semantic);
    ("speech_recovery.rs", 812, "new_user_input_invalidates_already_queued_voice_speech", Pure_semantic);
    ("caption_replay.rs", 8, "replay_preserves_typed_updates_before_voice_steers_the_turn", Snapshot_golden);
    ("caption_replay.rs", 76, "in_progress_voice_replay_restores_the_late_reasoning_guard", Pure_semantic);
    ("caption_replay.rs", 144, "accepted_voice_answer_with_only_an_old_caption_returns_to_history_on_close", Pure_semantic);
    ("caption_replay.rs", 192, "unrelated_caption_started_before_speech_queue_keeps_answer_fallback", Pure_semantic);
    ("caption_replay.rs", 238, "done_only_caption_cannot_retire_a_newer_voice_answer", Pure_semantic);
    ("caption_replay.rs", 288, "captioned_voice_answer_does_not_duplicate_on_close", Snapshot_golden);
    ("caption_replay.rs", 337, "restored_partial_caption_accepts_late_completion_without_duplicate_history", Pure_semantic);
    ("caption_replay.rs", 378, "empty_late_completion_discards_the_restored_partial", Pure_semantic);
  ]

let count cls =
  List.fold_left
    (fun acc (_, _, _, c) -> if c = cls then acc + 1 else acc)
    0 entries

let census_pin =
  List.length entries = 105
  && count Pure_semantic = 59
  && count Mock_io = 24
  && count Render_frame = 0
  && count Snapshot_golden = 22
  && count Platform_blocked = 0
