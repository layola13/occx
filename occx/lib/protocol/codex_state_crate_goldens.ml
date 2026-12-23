(* Protocol round 18, part 1: state crate goldens registry
   (T2 protocol, 2026-12-23; transcription only, hard rule
   until 2026-12-24 07:36 CST: compile sanity only, no
   network/login/dialogue testing, no debugging, NO test
   execution in this round).

   Gap closed: rounds 14/16 registered the four owned
   crates protocol/history/rollout/app-server-protocol
   (1,036 tests) but the state crate -- owned by this
   track since round 2 (codex_state_db /
   codex_state_migrations) -- was never registered.
   Upstream codex-rs/state at 52baeae carries 267 tests
   over 36 files (231 #[tokio::test], 36 plain #[test],
   0 #[ignore], 0 #[should_panic]); every name is
   registered below by file, with the async subset named
   per file so the deferred runner can schedule tokio
   bodies vs plain bodies. Verdict/runner semantics are
   round 16's libtest body, reused via to_test_cases.

   Reuse (iron rule): runner/verdict shapes from rounds
   14/16; ococ has no codex state test surface to copy;
   no dune dependency on the ococ library. Upstream
   paths/names/env-var transcribed verbatim (copy-first;
   values in code only, not in reports). *)

type golden_file = {
  gf_crate : string;
  gf_path : string;
  gf_tests : string list;
  gf_async : string list; (* #[tokio::test] names *)
  gf_ignored : string list; (* #[ignore] names *)
}

let file_test_count f = List.length f.gf_tests
let total_tests files =
  List.fold_left (fun a f -> a + file_test_count f) 0 files
let async_total files =
  List.fold_left (fun a f -> a + List.length f.gf_async) 0 files
let ignored_total files =
  List.fold_left (fun a f -> a + List.length f.gf_ignored) 0 files
let crate_count files crate =
  List.fold_left
    (fun a f -> if f.gf_crate = crate then a + file_test_count f else a)
    0 files
let to_test_cases files : Codex_goldens_runner_sdk_samples.test_case list =
  List.concat_map
    (fun f ->
      List.map
        (fun name ->
          { Codex_goldens_runner_sdk_samples.tc_crate = f.gf_crate;
            tc_file = f.gf_path; tc_name = name })
        f.gf_tests)
    files

let state_golden_files : golden_file list =
  [
    { gf_crate = "state"; gf_path = "state/src/delivered_prompt_tests.rs";
      gf_tests =
        [ "delegated_previews_unwrap_only_recognized_inputs";
          "explicit_delegations_preview_text_without_requiring_a_known_tool";
          "automation_instructions_preserve_verbatim_prompts";
          "automation_instructions_reject_incomplete_or_empty_envelopes"; ];
      gf_async = [  ];
      gf_ignored = [  ] };
    { gf_crate = "state"; gf_path = "state/src/extract.rs";
      gf_tests =
        [
          "response_item_user_messages_do_not_set_title_or_first_user_message";
          "event_msg_user_messages_set_title_and_first_user_message";
          "delegated_turn_preview_preserves_user_message_metadata";
          "completed_user_message_items_set_title_and_first_user_message";
          "guardian_projection_skips_prompts_and_preserves_custom_names";
          "event_msg_image_only_user_message_sets_image_placeholder_preview";
          "event_msg_audio_only_user_message_sets_audio_placeholder_preview";
          "event_msg_blank_user_message_without_images_keeps_first_user_message_empty";
          "event_msg_thread_goal_sets_preview_only_and_later_user_sets_message_title";
          "turn_context_does_not_override_session_cwd";
          "turn_context_sets_permission_profile_metadata";
          "turn_context_sets_cwd_when_session_cwd_missing";
          "turn_context_sets_model_and_reasoning_effort";
          "thread_settings_applied_updates_resume_metadata";
          "session_meta_does_not_set_model_or_reasoning_effort";
          "diff_fields_detects_changes"; ];
      gf_async = [  ];
      gf_ignored = [  ] };
    { gf_crate = "state"; gf_path = "state/src/log_db.rs";
      gf_tests =
        [ "sqlite_feedback_logs_match_feedback_formatter_shape";
          "flush_persists_logs_for_query";
          "configured_batch_size_flushes_without_explicit_flush";
          "configured_flush_interval_persists_buffered_logs";
          "event_queue_drops_new_entries_when_full";
          "flush_waits_for_queue_capacity_and_receiver_processing"; ];
      gf_async = [ "sqlite_feedback_logs_match_feedback_formatter_shape"; "flush_persists_logs_for_query"; "configured_batch_size_flushes_without_explicit_flush"; "configured_flush_interval_persists_buffered_logs"; "event_queue_drops_new_entries_when_full"; "flush_waits_for_queue_capacity_and_receiver_processing"; ];
      gf_ignored = [  ] };
    { gf_crate = "state"; gf_path = "state/src/log_db_failure_tests.rs";
      gf_tests =
        [ "failed_batch_is_reported_once_and_later_writes_recover"; ];
      gf_async = [ "failed_batch_is_reported_once_and_later_writes_recover"; ];
      gf_ignored = [  ] };
    { gf_crate = "state"; gf_path = "state/src/log_db_filter_tests.rs";
      gf_tests =
        [
          "sqlite_sink_filters_noisy_targets_without_dropping_useful_diagnostics"; ];
      gf_async = [ "sqlite_sink_filters_noisy_targets_without_dropping_useful_diagnostics"; ];
      gf_ignored = [  ] };
    { gf_crate = "state"; gf_path = "state/src/log_write_telemetry_tests.rs";
      gf_tests =
        [
          "records_successful_log_write_duration_batch_size_and_largest_entry";
          "records_failed_log_write_with_bounded_sqlite_error";
          "records_queue_drop_reason"; ];
      gf_async = [  ];
      gf_ignored = [  ] };
    { gf_crate = "state"; gf_path = "state/src/migrations_tests.rs";
      gf_tests =
        [ "guardian_metadata_cleanup_preserves_custom_names_and_titles";
          "thread_section_migration_preserves_legacy_pin_compatibility";
          "thread_attachment_migration_preserves_existing_data";
          "thread_section_order_migration_backfills_stably";
          "thread_item_update_ordinals_allow_older_writers";
          "realtime_items_preserve_older_thread_history_writers";
          "agent_job_tables_are_dropped_when_upgrading";
          "recency_migration_backfills_and_seeds_old_binary_inserts";
          "repairs_recency_migration_that_was_applied_as_version_38";
          "opposite_line_endings_survive_upgrade_and_reopen_with_an_active_writer";
          "opposite_line_endings_do_not_hide_other_migration_errors";
          "writable_pool_reads_do_not_wait_for_an_existing_writer"; ];
      gf_async = [ "guardian_metadata_cleanup_preserves_custom_names_and_titles"; "thread_section_migration_preserves_legacy_pin_compatibility"; "thread_attachment_migration_preserves_existing_data"; "thread_section_order_migration_backfills_stably"; "thread_item_update_ordinals_allow_older_writers"; "realtime_items_preserve_older_thread_history_writers"; "agent_job_tables_are_dropped_when_upgrading"; "recency_migration_backfills_and_seeds_old_binary_inserts"; "repairs_recency_migration_that_was_applied_as_version_38"; "opposite_line_endings_survive_upgrade_and_reopen_with_an_active_writer"; "opposite_line_endings_do_not_hide_other_migration_errors"; "writable_pool_reads_do_not_wait_for_an_existing_writer"; ];
      gf_ignored = [  ] };
    { gf_crate = "state"; gf_path = "state/src/model/thread_metadata.rs";
      gf_tests =
        [ "thread_row_parses_reasoning_effort";
          "thread_row_preserves_model_defined_reasoning_effort_values";
          "thread_row_rejects_unknown_history_mode";
          "paginated_rollout_git_info_keeps_rollout_values_until_sqlite_mode_is_paginated"; ];
      gf_async = [  ];
      gf_ignored = [  ] };
    { gf_crate = "state"; gf_path = "state/src/runtime.rs";
      gf_tests =
        [ "sqlite_integrity_check_can_be_interrupted_and_retried";
          "open_state_sqlite_tolerates_newer_applied_migrations";
          "init_records_successful_sqlite_init_phases_to_explicit_telemetry";
          "init_restores_independent_thread_timestamp_maxima"; ];
      gf_async = [ "sqlite_integrity_check_can_be_interrupted_and_retried"; "open_state_sqlite_tolerates_newer_applied_migrations"; "init_records_successful_sqlite_init_phases_to_explicit_telemetry"; "init_restores_independent_thread_timestamp_maxima"; ];
      gf_ignored = [  ] };
    { gf_crate = "state"; gf_path = "state/src/runtime/backfill.rs";
      gf_tests =
        [ "backfill_state_persists_progress_and_completion";
          "get_backfill_state_succeeds_while_another_connection_holds_writer_slot";
          "get_backfill_state_repairs_a_missing_singleton_row";
          "backfill_claim_is_singleton_until_stale_and_blocked_when_complete"; ];
      gf_async = [ "backfill_state_persists_progress_and_completion"; "get_backfill_state_succeeds_while_another_connection_holds_writer_slot"; "get_backfill_state_repairs_a_missing_singleton_row"; "backfill_claim_is_singleton_until_stale_and_blocked_when_complete"; ];
      gf_ignored = [  ] };
    { gf_crate = "state"; gf_path = "state/src/runtime/external_agent_config_imports_tests.rs";
      gf_tests =
        [ "records_completion_by_import_id"; "reads_all_history_records"; ];
      gf_async = [ "records_completion_by_import_id"; "reads_all_history_records"; ];
      gf_ignored = [  ] };
    { gf_crate = "state"; gf_path = "state/src/runtime/goals.rs";
      gf_tests =
        [ "replace_update_and_get_thread_goal";
          "replace_thread_goal_applies_budget_limit_immediately";
          "insert_thread_goal_does_not_replace_existing_goal";
          "insert_thread_goal_applies_budget_limit_immediately";
          "update_thread_goal_ignores_replaced_goal_version";
          "usage_accounting_ignores_replaced_goal_version";
          "update_thread_goal_objective_preserves_usage_and_created_at";
          "concurrent_partial_updates_preserve_independent_fields";
          "pause_active_thread_goal_does_not_clobber_terminal_status";
          "usage_limit_active_thread_goal_updates_active_or_budget_limited_goals";
          "usage_accounting_updates_active_goals_and_accounts_budget_limited_in_flight_usage";
          "active_status_only_usage_accounting_does_not_update_budget_limited_goals";
          "stopped_usage_accounting_promotes_paused_goal_over_budget";
          "budget_updates_immediately_stop_active_goals_already_over_budget";
          "activating_goal_already_over_budget_keeps_it_budget_limited";
          "pausing_budget_limited_goal_preserves_terminal_status";
          "blocking_budget_limited_goal_preserves_terminal_status";
          "usage_accounting_can_finalize_completed_goal_for_completing_turn";
          "usage_accounting_can_finalize_stopped_goal_for_in_flight_turn";
          "usage_accounting_adds_concurrent_token_deltas";
          "deleting_thread_deletes_goal"; ];
      gf_async = [ "replace_update_and_get_thread_goal"; "replace_thread_goal_applies_budget_limit_immediately"; "insert_thread_goal_does_not_replace_existing_goal"; "insert_thread_goal_applies_budget_limit_immediately"; "update_thread_goal_ignores_replaced_goal_version"; "usage_accounting_ignores_replaced_goal_version"; "update_thread_goal_objective_preserves_usage_and_created_at"; "concurrent_partial_updates_preserve_independent_fields"; "pause_active_thread_goal_does_not_clobber_terminal_status"; "usage_limit_active_thread_goal_updates_active_or_budget_limited_goals"; "usage_accounting_updates_active_goals_and_accounts_budget_limited_in_flight_usage"; "active_status_only_usage_accounting_does_not_update_budget_limited_goals"; "stopped_usage_accounting_promotes_paused_goal_over_budget"; "budget_updates_immediately_stop_active_goals_already_over_budget"; "activating_goal_already_over_budget_keeps_it_budget_limited"; "pausing_budget_limited_goal_preserves_terminal_status"; "blocking_budget_limited_goal_preserves_terminal_status"; "usage_accounting_can_finalize_completed_goal_for_completing_turn"; "usage_accounting_can_finalize_stopped_goal_for_in_flight_turn"; "usage_accounting_adds_concurrent_token_deltas"; "deleting_thread_deletes_goal"; ];
      gf_ignored = [  ] };
    { gf_crate = "state"; gf_path = "state/src/runtime/guardian_feedback_tests.rs";
      gf_tests =
        [ "retention_survives_reopen_and_bounds_count_and_bytes";
          "deleting_an_actor_removes_evidence_and_rejects_late_captures"; ];
      gf_async = [ "retention_survives_reopen_and_bounds_count_and_bytes"; "deleting_an_actor_removes_evidence_and_rejects_late_captures"; ];
      gf_ignored = [  ] };
    { gf_crate = "state"; gf_path = "state/src/runtime/logs.rs";
      gf_tests =
        [ "insert_logs_use_dedicated_log_database";
          "init_migrates_message_only_logs_db_to_feedback_log_body_schema";
          "init_configures_logs_db_with_incremental_auto_vacuum";
          "format_feedback_log_line_matches_feedback_formatter_shape";
          "format_feedback_log_line_preserves_existing_trailing_newline";
          "query_logs_with_search_matches_rendered_body_substring";
          "query_logs_filters_level_set_without_rewriting_stored_level";
          "insert_logs_prunes_old_rows_when_thread_exceeds_size_limit";
          "insert_logs_prunes_single_thread_row_when_it_exceeds_size_limit";
          "insert_logs_prunes_threadless_rows_per_process_uuid_only";
          "insert_logs_prunes_single_threadless_process_row_when_it_exceeds_size_limit";
          "insert_logs_prunes_threadless_rows_with_null_process_uuid";
          "insert_logs_prunes_single_threadless_null_process_row_when_it_exceeds_limit";
          "insert_logs_prunes_old_rows_when_thread_exceeds_row_limit";
          "insert_logs_prunes_old_threadless_rows_when_process_exceeds_row_limit";
          "insert_logs_prunes_old_threadless_null_process_rows_when_row_limit_exceeded";
          "query_feedback_logs_returns_newest_lines_within_limit_in_order";
          "query_feedback_logs_excludes_oversized_newest_row";
          "query_feedback_logs_includes_threadless_rows_from_same_process";
          "query_feedback_logs_excludes_threadless_rows_from_prior_processes";
          "query_feedback_logs_keeps_newest_suffix_across_thread_and_threadless_logs";
          "query_feedback_logs_for_threads_merges_requested_threads_and_threadless_rows";
          "query_feedback_logs_for_threads_returns_empty_for_empty_thread_list"; ];
      gf_async = [ "insert_logs_use_dedicated_log_database"; "init_migrates_message_only_logs_db_to_feedback_log_body_schema"; "init_configures_logs_db_with_incremental_auto_vacuum"; "query_logs_with_search_matches_rendered_body_substring"; "query_logs_filters_level_set_without_rewriting_stored_level"; "insert_logs_prunes_old_rows_when_thread_exceeds_size_limit"; "insert_logs_prunes_single_thread_row_when_it_exceeds_size_limit"; "insert_logs_prunes_threadless_rows_per_process_uuid_only"; "insert_logs_prunes_single_threadless_process_row_when_it_exceeds_size_limit"; "insert_logs_prunes_threadless_rows_with_null_process_uuid"; "insert_logs_prunes_single_threadless_null_process_row_when_it_exceeds_limit"; "insert_logs_prunes_old_rows_when_thread_exceeds_row_limit"; "insert_logs_prunes_old_threadless_rows_when_process_exceeds_row_limit"; "insert_logs_prunes_old_threadless_null_process_rows_when_row_limit_exceeded"; "query_feedback_logs_returns_newest_lines_within_limit_in_order"; "query_feedback_logs_excludes_oversized_newest_row"; "query_feedback_logs_includes_threadless_rows_from_same_process"; "query_feedback_logs_excludes_threadless_rows_from_prior_processes"; "query_feedback_logs_keeps_newest_suffix_across_thread_and_threadless_logs"; "query_feedback_logs_for_threads_merges_requested_threads_and_threadless_rows"; "query_feedback_logs_for_threads_returns_empty_for_empty_thread_list"; ];
      gf_ignored = [  ] };
    { gf_crate = "state"; gf_path = "state/src/runtime/logs_maintenance_tests.rs";
      gf_tests =
        [ "keeps_ten_day_boundary_when_under_budget";
          "halves_again_when_first_halving_deletes_nothing";
          "stops_at_one_second_when_recent_rows_exceed_budget";
          "periodic_cleanup_prunes_without_new_log_writes_or_restart";
          "legacy_cleanup_skips_missing_and_shared_databases";
          "legacy_writer_does_not_block_current_cleanup_and_is_retried";
          "startup_cleanup_runs_without_waiting_for_the_period"; ];
      gf_async = [ "keeps_ten_day_boundary_when_under_budget"; "halves_again_when_first_halving_deletes_nothing"; "stops_at_one_second_when_recent_rows_exceed_budget"; "periodic_cleanup_prunes_without_new_log_writes_or_restart"; "legacy_cleanup_skips_missing_and_shared_databases"; "legacy_writer_does_not_block_current_cleanup_and_is_retried"; "startup_cleanup_runs_without_waiting_for_the_period"; ];
      gf_ignored = [  ] };
    { gf_crate = "state"; gf_path = "state/src/runtime/memories.rs";
      gf_tests =
        [ "stage1_claim_skips_when_up_to_date";
          "stage1_running_stale_can_be_stolen_but_fresh_running_is_skipped";
          "stage1_concurrent_claim_for_same_thread_is_conflict_safe";
          "stage1_concurrent_claims_respect_running_cap";
          "claim_stage1_jobs_filters_by_age_idle_and_current_thread";
          "claim_stage1_jobs_bounds_state_scan_before_memory_probes";
          "claim_stage1_jobs_skips_threads_without_enabled_memory";
          "clear_memory_data_clears_rows_and_preserves_thread_memory_modes";
          "claim_stage1_jobs_enforces_global_running_cap";
          "claim_stage1_jobs_processes_two_full_batches_across_startup_passes";
          "delete_thread_removes_stage1_output_and_enqueues_phase2_when_selected";
          "mark_stage1_job_succeeded_no_output_skips_phase2_when_output_was_already_absent";
          "mark_stage1_job_succeeded_no_output_enqueues_phase2_when_deleting_output";
          "stage1_retry_exhaustion_does_not_block_newer_watermark";
          "phase2_global_lock_respects_success_cooldown";
          "phase2_global_lock_can_be_claimed_after_retry_budget_is_exhausted";
          "list_stage1_outputs_for_global_returns_latest_outputs";
          "list_stage1_outputs_for_global_skips_empty_payloads";
          "list_stage1_outputs_for_global_includes_paginated_and_skips_polluted_threads";
          "get_phase2_input_selection_returns_current_selected_rows";
          "get_phase2_input_selection_excludes_polluted_previous_selection";
          "mark_thread_memory_mode_polluted_enqueues_phase2_for_selected_threads";
          "mark_thread_memory_mode_polluted_enqueues_phase2_when_already_polluted";
          "get_phase2_input_selection_returns_regenerated_selected_rows";
          "get_phase2_input_selection_uses_current_ranking_after_refreshes";
          "mark_global_phase2_job_succeeded_updates_selected_snapshot_timestamp";
          "mark_global_phase2_job_succeeded_only_marks_exact_selected_snapshots";
          "record_stage1_output_usage_updates_usage_metadata";
          "get_phase2_input_selection_prioritizes_usage_count_then_recent_usage";
          "get_phase2_input_selection_excludes_stale_used_memories_but_keeps_fresh_never_used";
          "get_phase2_input_selection_prefers_recent_thread_updates_over_recent_generation";
          "prune_stage1_outputs_for_retention_prunes_stale_unselected_rows_only";
          "prune_stage1_outputs_for_retention_respects_batch_limit";
          "mark_stage1_job_succeeded_enqueues_global_consolidation";
          "phase2_global_lock_allows_only_one_fresh_runner";
          "phase2_global_lock_creates_missing_job_row";
          "phase2_global_lock_stale_lease_allows_takeover";
          "enqueue_global_consolidation_keeps_phase2_input_watermark_monotonic";
          "phase2_failure_fallback_updates_unowned_running_job"; ];
      gf_async = [ "stage1_claim_skips_when_up_to_date"; "stage1_running_stale_can_be_stolen_but_fresh_running_is_skipped"; "stage1_concurrent_claim_for_same_thread_is_conflict_safe"; "stage1_concurrent_claims_respect_running_cap"; "claim_stage1_jobs_filters_by_age_idle_and_current_thread"; "claim_stage1_jobs_bounds_state_scan_before_memory_probes"; "claim_stage1_jobs_skips_threads_without_enabled_memory"; "clear_memory_data_clears_rows_and_preserves_thread_memory_modes"; "claim_stage1_jobs_enforces_global_running_cap"; "claim_stage1_jobs_processes_two_full_batches_across_startup_passes"; "delete_thread_removes_stage1_output_and_enqueues_phase2_when_selected"; "mark_stage1_job_succeeded_no_output_skips_phase2_when_output_was_already_absent"; "mark_stage1_job_succeeded_no_output_enqueues_phase2_when_deleting_output"; "stage1_retry_exhaustion_does_not_block_newer_watermark"; "phase2_global_lock_respects_success_cooldown"; "phase2_global_lock_can_be_claimed_after_retry_budget_is_exhausted"; "list_stage1_outputs_for_global_returns_latest_outputs"; "list_stage1_outputs_for_global_skips_empty_payloads"; "list_stage1_outputs_for_global_includes_paginated_and_skips_polluted_threads"; "get_phase2_input_selection_returns_current_selected_rows"; "get_phase2_input_selection_excludes_polluted_previous_selection"; "mark_thread_memory_mode_polluted_enqueues_phase2_for_selected_threads"; "mark_thread_memory_mode_polluted_enqueues_phase2_when_already_polluted"; "get_phase2_input_selection_returns_regenerated_selected_rows"; "get_phase2_input_selection_uses_current_ranking_after_refreshes"; "mark_global_phase2_job_succeeded_updates_selected_snapshot_timestamp"; "mark_global_phase2_job_succeeded_only_marks_exact_selected_snapshots"; "record_stage1_output_usage_updates_usage_metadata"; "get_phase2_input_selection_prioritizes_usage_count_then_recent_usage"; "get_phase2_input_selection_excludes_stale_used_memories_but_keeps_fresh_never_used"; "get_phase2_input_selection_prefers_recent_thread_updates_over_recent_generation"; "prune_stage1_outputs_for_retention_prunes_stale_unselected_rows_only"; "prune_stage1_outputs_for_retention_respects_batch_limit"; "mark_stage1_job_succeeded_enqueues_global_consolidation"; "phase2_global_lock_allows_only_one_fresh_runner"; "phase2_global_lock_creates_missing_job_row"; "phase2_global_lock_stale_lease_allows_takeover"; "enqueue_global_consolidation_keeps_phase2_input_watermark_monotonic"; "phase2_failure_fallback_updates_unowned_running_job"; ];
      gf_ignored = [  ] };
    { gf_crate = "state"; gf_path = "state/src/runtime/memory_versions_tests.rs";
      gf_tests =
        [ "versions_isolate_jobs_outputs_and_reset_without_losing_threads"; ];
      gf_async = [ "versions_isolate_jobs_outputs_and_reset_without_losing_threads"; ];
      gf_ignored = [  ] };
    { gf_crate = "state"; gf_path = "state/src/runtime/model_ids_tests.rs";
      gf_tests =
        [ "concurrent_assignments_share_a_durable_alias";
          "a_fork_inherits_every_namespace_and_assigns_independently"; ];
      gf_async = [ "concurrent_assignments_share_a_durable_alias"; "a_fork_inherits_every_namespace_and_assigns_independently"; ];
      gf_ignored = [  ] };
    { gf_crate = "state"; gf_path = "state/src/runtime/projects_tests.rs";
      gf_tests =
        [ "project_lifecycle_preserves_order_and_clears_assignments";
          "project_idempotency_keys_replay_and_survive_deletion";
          "project_import_rejects_unknown_thread_without_partial_project";
          "project_updates_preserve_omitted_fields_across_concurrent_writers";
          "project_list_rejects_malformed_cursors";
          "project_list_cursor_round_trips_across_pages";
          "project_list_orders_and_pages_recency_with_roots_and_nulls";
          "project_list_rejects_cursor_sort_mismatches";
          "project_move_reorders_projects_and_preserves_no_op_timestamp";
          "initial_project_assignment_is_inserted_with_thread_row"; ];
      gf_async = [ "project_lifecycle_preserves_order_and_clears_assignments"; "project_idempotency_keys_replay_and_survive_deletion"; "project_import_rejects_unknown_thread_without_partial_project"; "project_updates_preserve_omitted_fields_across_concurrent_writers"; "project_list_rejects_malformed_cursors"; "project_list_cursor_round_trips_across_pages"; "project_list_orders_and_pages_recency_with_roots_and_nulls"; "project_move_reorders_projects_and_preserves_no_op_timestamp"; "initial_project_assignment_is_inserted_with_thread_row"; ];
      gf_ignored = [  ] };
    { gf_crate = "state"; gf_path = "state/src/runtime/queued_items_tests.rs";
      gf_tests =
        [ "competing_runtimes_preserve_fifo_queue_order";
          "migrating_existing_queue_backfills_thread_revisions";
          "queue_revisions_identify_changed_threads_after_updates_and_deletions";
          "fifo_dispatch_preserves_edits_reordering_and_pagination";
          "queue_operations_cannot_mutate_another_threads_messages";
          "deleting_a_thread_removes_its_queue";
          "concurrent_inserts_enforce_the_queue_limit"; ];
      gf_async = [ "competing_runtimes_preserve_fifo_queue_order"; "migrating_existing_queue_backfills_thread_revisions"; "queue_revisions_identify_changed_threads_after_updates_and_deletions"; "fifo_dispatch_preserves_edits_reordering_and_pagination"; "queue_operations_cannot_mutate_another_threads_messages"; "deleting_a_thread_removes_its_queue"; "concurrent_inserts_enforce_the_queue_limit"; ];
      gf_ignored = [  ] };
    { gf_crate = "state"; gf_path = "state/src/runtime/reclamation_tests.rs";
      gf_tests =
        [
          "reclaims_current_and_legacy_logs_with_independent_directory_locks";
          "interrupted_reclamation_releases_writer_and_resumes_without_data_loss"; ];
      gf_async = [ "reclaims_current_and_legacy_logs_with_independent_directory_locks"; "interrupted_reclamation_releases_writer_and_resumes_without_data_loss"; ];
      gf_ignored = [  ] };
    { gf_crate = "state"; gf_path = "state/src/runtime/recovery_tests.rs";
      gf_tests =
        [ "backup_moves_only_requested_runtime_db_files_to_backup_folder";
          "backup_replaces_blocking_sqlite_home_file";
          "sqlite_error_detail_classifies_lock_errors";
          "runtime_db_path_for_corruption_error_returns_failed_database_path";
          "runtime_db_path_for_corruption_error_ignores_corrupt_word_in_path"; ];
      gf_async = [ "backup_moves_only_requested_runtime_db_files_to_backup_folder"; "backup_replaces_blocking_sqlite_home_file"; "runtime_db_path_for_corruption_error_returns_failed_database_path"; ];
      gf_ignored = [  ] };
    { gf_crate = "state"; gf_path = "state/src/runtime/remote_control.rs";
      gf_tests =
        [ "remote_control_enrollment_round_trips_by_target_and_account";
          "delete_remote_control_enrollment_removes_only_matching_entry";
          "migration_preserves_legacy_remote_control_preference_as_null"; ];
      gf_async = [ "remote_control_enrollment_round_trips_by_target_and_account"; "delete_remote_control_enrollment_removes_only_matching_entry"; "migration_preserves_legacy_remote_control_preference_as_null"; ];
      gf_ignored = [  ] };
    { gf_crate = "state"; gf_path = "state/src/runtime/thread_attachments_tests.rs";
      gf_tests =
        [ "copying_attachments_is_atomic_and_independent";
          "attachment_attachments_are_idempotent_and_scoped_to_their_thread";
          "attachment_removals_return_not_found_or_the_removed_record";
          "attachment_listing_scopes_pagination_to_one_thread";
          "active_attachment_limit_is_freed_by_removal";
          "attachments_survive_restart_and_archive_but_cascade_on_thread_deletion";
          "attachment_requests_reject_invalid_identity_payload_and_cursor";
          "concurrent_attachment_attachments_preserve_one_deterministic_identity";
          "attachment_reverse_lookup_filters_pages_and_tracks_membership"; ];
      gf_async = [ "copying_attachments_is_atomic_and_independent"; "attachment_attachments_are_idempotent_and_scoped_to_their_thread"; "attachment_removals_return_not_found_or_the_removed_record"; "attachment_listing_scopes_pagination_to_one_thread"; "active_attachment_limit_is_freed_by_removal"; "attachments_survive_restart_and_archive_but_cascade_on_thread_deletion"; "attachment_requests_reject_invalid_identity_payload_and_cursor"; "concurrent_attachment_attachments_preserve_one_deterministic_identity"; "attachment_reverse_lookup_filters_pages_and_tracks_membership"; ];
      gf_ignored = [  ] };
    { gf_crate = "state"; gf_path = "state/src/runtime/thread_metadata_tests.rs";
      gf_tests =
        [ "get_threads_preserves_valid_metadata_across_batches"; ];
      gf_async = [ "get_threads_preserves_valid_metadata_across_batches"; ];
      gf_ignored = [  ] };
    { gf_crate = "state"; gf_path = "state/src/runtime/thread_read_state_tests.rs";
      gf_tests =
        [ "a_stale_read_cannot_erase_a_later_completion_or_another_mark";
          "position_and_dedupe_survive_metadata_rebuild_restart_and_revert"; ];
      gf_async = [ "a_stale_read_cannot_erase_a_later_completion_or_another_mark"; "position_and_dedupe_survive_metadata_rebuild_restart_and_revert"; ];
      gf_ignored = [  ] };
    { gf_crate = "state"; gf_path = "state/src/runtime/thread_section_order_tests.rs";
      gf_tests =
        [
          "thread_section_ordering_batches_persisted_positions_and_entry_times";
          "thread_sections_paginate_and_require_registered_identities";
          "thread_section_moves_round_trip_and_survive_rollout_reconciliation";
          "concurrent_section_moves_preserve_unique_positions";
          "section_moves_preserve_entry_order_and_renumber_exhausted_ranks"; ];
      gf_async = [ "thread_section_ordering_batches_persisted_positions_and_entry_times"; "thread_sections_paginate_and_require_registered_identities"; "thread_section_moves_round_trip_and_survive_rollout_reconciliation"; "concurrent_section_moves_preserve_unique_positions"; "section_moves_preserve_entry_order_and_renumber_exhausted_ranks"; ];
      gf_ignored = [  ] };
    { gf_crate = "state"; gf_path = "state/src/runtime/thread_sections_tests.rs";
      gf_tests =
        [
          "deleting_custom_section_preserves_threads_and_clears_section_ordering";
          "concurrent_section_deletion_and_membership_moves_preserve_thread_invariants"; ];
      gf_async = [ "deleting_custom_section_preserves_threads_and_clears_section_ordering"; "concurrent_section_deletion_and_membership_moves_preserve_thread_invariants"; ];
      gf_ignored = [  ] };
    { gf_crate = "state"; gf_path = "state/src/runtime/threads.rs";
      gf_tests =
        [ "upsert_thread_keeps_creation_memory_mode_for_existing_rows";
          "thread_metadata_history_mode_does_not_downgrade";
          "attached_thread_discovery_preserves_parent_lifecycle_and_cwd";
          "archived_threads_without_previews_remain_listed";
          "list_threads_filters_sections_before_recency_pagination_and_uses_index";
          "section_position_listing_uses_stable_indexed_keyset_pagination";
          "delete_thread_cleans_associated_state";
          "delete_thread_keeps_retry_graph_on_cleanup_failure";
          "list_threads_updated_after_returns_oldest_changes_first";
          "list_threads_filters_by_cwd";
          "included_thread_ids_use_primary_key_lookups_across_scopes";
          "list_threads_uses_indexes_matching_cwd_filters";
          "default_sidebar_listing_uses_the_interactive_timestamp_index";
          "archived_thread_pages_use_ordered_indexes_without_sorting";
          "list_threads_by_relation_filters_spawn_graph_with_keyset_pagination";
          "apply_rollout_items_restores_memory_mode_from_session_meta";
          "apply_rollout_items_preserves_existing_git_branch_and_fills_missing_git_fields";
          "upsert_thread_preserves_existing_git_and_originator_atomically";
          "upsert_thread_preserves_existing_preview_when_incoming_preview_is_empty";
          "set_thread_preview_if_empty_only_fills_blank_preview";
          "update_thread_git_info_preserves_newer_non_git_metadata";
          "insert_thread_if_absent_preserves_existing_metadata";
          "update_thread_git_info_can_clear_fields";
          "touch_thread_updated_at_updates_only_updated_at";
          "token_usage_preserves_concurrent_edits_and_requires_current_spawn_metadata";
          "touch_thread_recency_at_is_monotonic_and_survives_stale_upsert";
          "list_threads_orders_and_pages_by_recency_at";
          "thread_updated_at_uses_unique_epoch_millis_and_reads_legacy_seconds";
          "apply_rollout_items_uses_override_updated_at_when_provided";
          "thread_spawn_edges_track_directional_status";
          "thread_spawn_children_without_status_filter_lists_all_statuses"; ];
      gf_async = [ "upsert_thread_keeps_creation_memory_mode_for_existing_rows"; "thread_metadata_history_mode_does_not_downgrade"; "attached_thread_discovery_preserves_parent_lifecycle_and_cwd"; "archived_threads_without_previews_remain_listed"; "list_threads_filters_sections_before_recency_pagination_and_uses_index"; "section_position_listing_uses_stable_indexed_keyset_pagination"; "delete_thread_cleans_associated_state"; "delete_thread_keeps_retry_graph_on_cleanup_failure"; "list_threads_updated_after_returns_oldest_changes_first"; "list_threads_filters_by_cwd"; "included_thread_ids_use_primary_key_lookups_across_scopes"; "list_threads_uses_indexes_matching_cwd_filters"; "default_sidebar_listing_uses_the_interactive_timestamp_index"; "archived_thread_pages_use_ordered_indexes_without_sorting"; "list_threads_by_relation_filters_spawn_graph_with_keyset_pagination"; "apply_rollout_items_restores_memory_mode_from_session_meta"; "apply_rollout_items_preserves_existing_git_branch_and_fills_missing_git_fields"; "upsert_thread_preserves_existing_git_and_originator_atomically"; "upsert_thread_preserves_existing_preview_when_incoming_preview_is_empty"; "set_thread_preview_if_empty_only_fills_blank_preview"; "update_thread_git_info_preserves_newer_non_git_metadata"; "insert_thread_if_absent_preserves_existing_metadata"; "update_thread_git_info_can_clear_fields"; "touch_thread_updated_at_updates_only_updated_at"; "token_usage_preserves_concurrent_edits_and_requires_current_spawn_metadata"; "touch_thread_recency_at_is_monotonic_and_survives_stale_upsert"; "list_threads_orders_and_pages_by_recency_at"; "thread_updated_at_uses_unique_epoch_millis_and_reads_legacy_seconds"; "apply_rollout_items_uses_override_updated_at_when_provided"; "thread_spawn_edges_track_directional_status"; "thread_spawn_children_without_status_filter_lists_all_statuses"; ];
      gf_ignored = [  ] };
    { gf_crate = "state"; gf_path = "state/src/sqlite/nfs_tests.rs";
      gf_tests =
        [ "group_changes_require_equal_group_and_other_permissions";
          "managed_migration_requires_consent_for_a_restrictive_acl"; ];
      gf_async = [ "managed_migration_requires_consent_for_a_restrictive_acl"; ];
      gf_ignored = [  ] };
    { gf_crate = "state"; gf_path = "state/src/sqlite/private_tests.rs";
      gf_tests =
        [ "concurrent_creators_publish_one_private_file";
          "acl_grants_block_creation_and_reopening"; ];
      gf_async = [  ];
      gf_ignored = [  ] };
    { gf_crate = "state"; gf_path = "state/src/sqlite/retry_tests.rs";
      gf_tests =
        [ "retries_after_a_competing_writer_releases_its_lock";
          "queue_enqueue_survives_received_busy_without_duplicating_the_message";
          "queue_update_survives_received_busy_and_commits_once";
          "queue_delete_survives_received_busy_and_preserves_other_messages"; ];
      gf_async = [ "retries_after_a_competing_writer_releases_its_lock"; "queue_enqueue_survives_received_busy_without_duplicating_the_message"; "queue_update_survives_received_busy_and_commits_once"; "queue_delete_survives_received_busy_and_preserves_other_messages"; ];
      gf_ignored = [  ] };
    { gf_crate = "state"; gf_path = "state/src/sqlite/rollout_images_tests.rs";
      gf_tests =
        [ "image_pool_keeps_the_guarded_path_after_junction_removal";
          "database_opens_reject_exposed_bytes_and_linked_journals";
          "image_database_follows_the_rollout_home";
          "nfs_store_uses_delete_even_without_managed_migration";
          "nfs_store_rejects_existing_wal_without_retaining_a_backup";
          "cold_reader_recovers_a_hot_delete_journal";
          "unrelated_threads_share_one_blob_until_its_last_owner_is_deleted";
          "feedback_database_replays_on_nfs_without_migration"; ];
      gf_async = [ "image_pool_keeps_the_guarded_path_after_junction_removal"; "database_opens_reject_exposed_bytes_and_linked_journals"; "image_database_follows_the_rollout_home"; "nfs_store_uses_delete_even_without_managed_migration"; "nfs_store_rejects_existing_wal_without_retaining_a_backup"; "cold_reader_recovers_a_hot_delete_journal"; "unrelated_threads_share_one_blob_until_its_last_owner_is_deleted"; "feedback_database_replays_on_nfs_without_migration"; ];
      gf_ignored = [  ] };
    { gf_crate = "state"; gf_path = "state/src/sqlite/validation_tests.rs";
      gf_tests =
        [ "runtime_opens_recover_or_report_corruption_by_database_policy";
          "quick_check_failure_is_recovered_before_runtime_init_returns";
          "repeated_pool_opens_share_completed_and_incomplete_attempts";
          "concurrent_first_checks_share_an_in_flight_attempt";
          "cancelled_check_counts_as_an_attempt";
          "corruption_attempts_are_cached_per_owner";
          "interrupted_check_leaves_connection_usable";
          "locked_database_does_not_count_as_corruption"; ];
      gf_async = [ "runtime_opens_recover_or_report_corruption_by_database_policy"; "quick_check_failure_is_recovered_before_runtime_init_returns"; "repeated_pool_opens_share_completed_and_incomplete_attempts"; "concurrent_first_checks_share_an_in_flight_attempt"; "cancelled_check_counts_as_an_attempt"; "corruption_attempts_are_cached_per_owner"; "interrupted_check_leaves_connection_usable"; "locked_database_does_not_count_as_corruption"; ];
      gf_ignored = [  ] };
    { gf_crate = "state"; gf_path = "state/src/sqlite_tests.rs";
      gf_tests =
        [
          "current_schema_opens_while_another_connection_has_writer_reservation";
          "concurrent_openers_apply_schema_migrations_once";
          "configured_log_directory_is_initialized_on_use_and_retries_after_failure";
          "configured_log_directory_lock_is_shared_by_reader_and_writer_config_clones";
          "sqlite_home_filesystem_probe_is_shared_by_clones_until_config_replacement";
          "failed_sqlite_home_filesystem_probe_recovers_after_home_creation";
          "open_read_write_pool_initializes_fresh_database_settings";
          "open_read_write_pool_uses_database_directory_for_filesystem_probe";
          "open_read_write_pool_preserves_existing_settings_under_write_lock";
          "open_read_write_pool_preserves_delete_under_write_lock";
          "open_read_write_pool_preserves_empty_database_lock_error";
          "required_nfs_migration_preserves_runtime_data_and_backups_after_restart";
          "required_nfs_migration_refuses_active_wal_and_retries_after_close"; ];
      gf_async = [ "current_schema_opens_while_another_connection_has_writer_reservation"; "concurrent_openers_apply_schema_migrations_once"; "configured_log_directory_is_initialized_on_use_and_retries_after_failure"; "configured_log_directory_lock_is_shared_by_reader_and_writer_config_clones"; "sqlite_home_filesystem_probe_is_shared_by_clones_until_config_replacement"; "failed_sqlite_home_filesystem_probe_recovers_after_home_creation"; "open_read_write_pool_initializes_fresh_database_settings"; "open_read_write_pool_uses_database_directory_for_filesystem_probe"; "open_read_write_pool_preserves_existing_settings_under_write_lock"; "open_read_write_pool_preserves_delete_under_write_lock"; "open_read_write_pool_preserves_empty_database_lock_error"; "required_nfs_migration_preserves_runtime_data_and_backups_after_restart"; "required_nfs_migration_refuses_active_wal_and_retries_after_close"; ];
      gf_ignored = [  ] };
    { gf_crate = "state"; gf_path = "state/src/telemetry.rs";
      gf_tests =
        [ "classifies_extended_sqlite_codes"; ];
      gf_async = [  ];
      gf_ignored = [  ] };
  ]

let state_test_total = total_tests state_golden_files (* 267 *)
let state_async_total = async_total state_golden_files (* 231 *)
let state_ignored_total = ignored_total state_golden_files (* 0 *)
let state_file_total = List.length state_golden_files (* 36 *)
let state_test_cases = to_test_cases state_golden_files

(* Combined owned-crate registry after this round:
   1,036 (rounds 14/16) + 267 (state) = 1,303 before the
   utils-adjacent registry in part 3. *)
let owned_crate_total_with_state =
  Codex_crate_goldens_registry.crate_golden_total + state_test_total

(* State test environment contract: the only CODEX_* env
   name the state crate reads is the sqlite home override;
   tests otherwise build temp homes (tempfile) and real
   SQLite files, so the deferred pass needs a writable
   temp dir and the sqlite3 engine, not network/login. *)
let state_sqlite_home_env = "CODEX_SQLITE_HOME"

(* Migration fixture census the state tests run against
   (embedded SQL already transcribed verbatim in
   Codex_state_migrations): directory -> file count. *)
let state_migration_dirs =
  [ ("state/migrations", 64);
    ("state/thread_history_migrations", 11);
    ("state/logs_migrations", 2);
    ("state/goals_migrations", 2);
    ("state/memory_migrations", 2);
    ("state/queue_migrations", 2);
    ("state/rollout_images_migrations", 1) ]

let state_migration_total =
  List.fold_left (fun a (_, n) -> a + n) 0 state_migration_dirs (* 84 *)

(* Execution-requirement classification for the deferred
   pass, by owning file: pure projection/builder tests
   need no engine; runtime/sqlite/migration tests need a
   temp SQLite home; NFS/private-dir tests are platform
   predicates on Linux (round 15 registry). *)
type state_test_requirement =
  | Req_pure
  | Req_sqlite_temp_home
  | Req_platform_predicate

let requirement_of_path path =
  let contains sub =
    let lp = String.length path and ls = String.length sub in
    let rec go i = i + ls <= lp && (String.sub path i ls = sub || go (i + 1)) in
    go 0
  in
  if contains "nfs_tests" || contains "private_tests" then
    Req_platform_predicate
  else if
    contains "extract.rs" || contains "delivered_prompt"
    || contains "model/thread_metadata" || contains "telemetry.rs"
  then Req_pure
  else Req_sqlite_temp_home

let requirement_counts =
  List.fold_left
    (fun (pure, sqlite, platform) f ->
      let n = file_test_count f in
      match requirement_of_path f.gf_path with
      | Req_pure -> (pure + n, sqlite, platform)
      | Req_sqlite_temp_home -> (pure, sqlite + n, platform)
      | Req_platform_predicate -> (pure, sqlite, platform + n))
    (0, 0, 0) state_golden_files

(* Deterministic shard plan for the deferred pass:
   round-robin by file (registry order) into [shards]
   buckets, preserving per-file grouping so a temp home
   is built once per file. *)
let shard_state_files shards =
  if shards <= 0 then []
  else
    let buckets = Array.make shards [] in
    List.iteri
      (fun i f -> buckets.(i mod shards) <- f :: buckets.(i mod shards))
      state_golden_files;
    Array.to_list (Array.map List.rev buckets)

(* Runner body over the state registry: round-16 libtest
   semantics with an injected verdict oracle; not run
   this round (hard rule). *)
let run_state_goldens options oracle =
  Codex_goldens_runner_sdk_samples.run_test_suite options oracle
    state_test_cases
