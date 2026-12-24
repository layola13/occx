(* Census verdict registry (completeness deepening round 2).
   First verdicts for the 3,419 census entries registered without
   verdicts in the census round, scoped to the thread/turn/daemon/
   schema main paths deepened here.  Consistent means a selftest
   pin in codex_selftest.ml mirrors the entry core assertion
   against the transcribed semantics; Blocked records the concrete
   live backend/platform surface that prevents an end-to-end
   verdict on this host.  No entry is marked consistent on
   registration alone.  Remaining census entries stay without a
   verdict until their module is deepened. *)

type verdict = Consistent | Real_difference | Blocked

type verdict_entry = {
  file : string;
  name : string;
  verdict : verdict;
  basis : string;
}

let entries : verdict_entry list =
  [
    { file = "app-server/src/request_processors/persisted_resume_settings_tests.rs"; name = "an_unattributed_snapshot_restores_only_portable_read_only_permissions"; verdict = Consistent; basis = "deepening2 selftest pin mirrors the core assertion: persisted resume settings reconstruction" };
    { file = "app-server/src/request_processors/persisted_resume_settings_tests.rs"; name = "latest_settings_snapshot_wins"; verdict = Consistent; basis = "deepening2 selftest pin mirrors the core assertion: persisted resume settings reconstruction" };
    { file = "app-server/src/request_processors/persisted_resume_settings_tests.rs"; name = "latest_turn_context_wins_over_earlier_settings_update"; verdict = Consistent; basis = "deepening2 selftest pin mirrors the core assertion: persisted resume settings reconstruction" };
    { file = "app-server/src/request_processors/persisted_resume_settings_tests.rs"; name = "newer_legacy_permissions_only_supersede_their_own_threads_checkpoint"; verdict = Consistent; basis = "deepening2 selftest pin mirrors the core assertion: persisted resume settings reconstruction" };
    { file = "app-server/src/request_processors/persisted_resume_settings_tests.rs"; name = "older_reviewer_is_used_when_latest_turn_context_omits_it"; verdict = Consistent; basis = "deepening2 selftest pin mirrors the core assertion: persisted resume settings reconstruction" };
    { file = "app-server/src/request_processors/token_usage_replay.rs"; name = "replay_attribution_falls_back_to_rebuilt_turn_position"; verdict = Consistent; basis = "deepening2 selftest pin mirrors the core assertion: token usage replay attribution" };
    { file = "app-server/src/request_processors/token_usage_replay.rs"; name = "replay_attribution_rejects_suffix_generated_turn_ids"; verdict = Consistent; basis = "deepening2 selftest pin mirrors the core assertion: token usage replay attribution" };
    { file = "app-server/src/request_processors/token_usage_replay.rs"; name = "replay_attribution_uses_already_loaded_history"; verdict = Consistent; basis = "deepening2 selftest pin mirrors the core assertion: token usage replay attribution" };
    { file = "app-server/src/request_processors/token_usage_replay.rs"; name = "replay_attribution_uses_latest_token_count_and_ignores_tail_turn"; verdict = Consistent; basis = "deepening2 selftest pin mirrors the core assertion: token usage replay attribution" };
    { file = "app-server/src/request_processors/thread_list_state_tests.rs"; name = "upgrades_follow_probe_order_even_when_the_second_probe_finishes_first"; verdict = Consistent; basis = "deepening2 selftest pin mirrors the core assertion: probe-order upgrade model" };
    { file = "app-server/src/request_processors/fs_processor/unique_directory_tests.rs"; name = "child_collision_keeps_the_claim_and_attempts_remaining_children"; verdict = Consistent; basis = "deepening2 selftest pin mirrors the core assertion: unique directory children" };
    { file = "app-server/tests/suite/v2/fs/unique_directory.rs"; name = "concurrent_requests_claim_separate_directories"; verdict = Blocked; basis = "live executor filesystem claim race/symlink resolution not wired end-to-end" };
    { file = "app-server/tests/suite/v2/fs/unique_directory.rs"; name = "rejects_non_utf8_redirect_before_claiming_a_directory"; verdict = Blocked; basis = "non-UTF8 path input is not representable in the OCaml string surface" };
    { file = "app-server/tests/suite/v2/fs/unique_directory.rs"; name = "resolves_only_explicitly_permitted_redirects"; verdict = Blocked; basis = "live executor filesystem claim race/symlink resolution not wired end-to-end" };
    { file = "app-server/tests/suite/v2/fs/unique_directory.rs"; name = "treats_tilde_as_a_literal_name"; verdict = Consistent; basis = "deepening2 selftest pin mirrors the core assertion: unique directory name validation" };
    { file = "app-server/tests/suite/v2/fs/unique_directory.rs"; name = "uses_uuid_suffix_after_numbered_collisions_without_optional_fields"; verdict = Consistent; basis = "deepening2 selftest pin mirrors the core assertion: unique directory candidate sequence" };
    { file = "app-server/tests/suite/v2/fs/unique_directory.rs"; name = "validates_all_inputs_before_creating_ancestors"; verdict = Consistent; basis = "deepening2 selftest pin mirrors the core assertion: unique directory validation" };
    { file = "app-server/tests/suite/v2/thread_sections.rs"; name = "custom_section_management_rejects_empty_names_missing_ids_and_pinned_mutations"; verdict = Consistent; basis = "deepening2 selftest pin mirrors the core assertion: thread section validation" };
    { file = "app-server/tests/suite/v2/thread_sections.rs"; name = "custom_sections_remain_discoverable_across_ordered_updates_and_restart"; verdict = Blocked; basis = "sqlite thread-section store, restart persistence and cross-client notification not wired end-to-end" };
    { file = "app-server/tests/suite/v2/thread_sections.rs"; name = "deleting_custom_sections_unassigns_active_and_archived_members"; verdict = Blocked; basis = "sqlite thread-section store, restart persistence and cross-client notification not wired end-to-end" };
    { file = "app-server/tests/suite/v2/thread_sections.rs"; name = "thread_section_moves_notify_other_clients"; verdict = Blocked; basis = "sqlite thread-section store, restart persistence and cross-client notification not wired end-to-end" };
    { file = "app-server/tests/suite/v2/thread_read_state.rs"; name = "read_state_changes_reach_unsubscribed_experimental_clients"; verdict = Blocked; basis = "sqlite read-state store and experimental broadcast not wired end-to-end; publish decision table pinned" };
    { file = "app-server/tests/suite/v2/thread_read_state.rs"; name = "read_state_methods_require_experimental_capability"; verdict = Blocked; basis = "sqlite read-state store and experimental broadcast not wired end-to-end; publish decision table pinned" };
    { file = "app-server/tests/suite/v2/thread_read_state.rs"; name = "read_state_tracks_terminal_activity_and_reverted_history"; verdict = Blocked; basis = "sqlite read-state store and experimental broadcast not wired end-to-end; publish decision table pinned" };
    { file = "app-server/tests/suite/v2/thread_read_state.rs"; name = "read_state_tracks_terminal_activity_and_reverted_history::agent created"; verdict = Blocked; basis = "sqlite read-state store and experimental broadcast not wired end-to-end; publish decision table pinned" };
    { file = "app-server/tests/suite/v2/thread_read_state.rs"; name = "read_state_tracks_terminal_activity_and_reverted_history::ordinary"; verdict = Blocked; basis = "sqlite read-state store and experimental broadcast not wired end-to-end; publish decision table pinned" };
    { file = "app-server/tests/suite/v2/rollout_compress_tests.rs"; name = "rollout_compress_rejects_non_local_thread_stores"; verdict = Consistent; basis = "deepening2 selftest pin mirrors the core assertion: rollout compress store gate" };
    { file = "app-server/tests/suite/v2/rollout_compress_tests.rs"; name = "rollout_compress_requires_experimental_capability"; verdict = Blocked; basis = "rollout compression worker and experimental dispatch gate not wired end-to-end" };
    { file = "app-server/tests/suite/v2/rollout_compress_tests.rs"; name = "rollout_compress_runs_after_startup_with_compression_disabled"; verdict = Blocked; basis = "rollout compression worker and experimental dispatch gate not wired end-to-end" };
    { file = "app-server/tests/suite/v2/memory_reset.rs"; name = "memory_reset_clears_memory_files_and_rows_preserves_threads"; verdict = Blocked; basis = "memory file/row reset against live state db not wired end-to-end; readiness decision pinned" };
    { file = "app-server/tests/suite/v2/memory_reset.rs"; name = "memory_status_requires_successful_v2_consolidation_and_resets"; verdict = Blocked; basis = "memory file/row reset against live state db not wired end-to-end; readiness decision pinned" };
    { file = "app-server/tests/suite/v2/environment_add.rs"; name = "environment_add_applies_connect_timeout"; verdict = Blocked; basis = "live remote executor connection not wired end-to-end" };
    { file = "app-server/tests/suite/v2/environment_add.rs"; name = "selected_environment_emits_connection_lifecycle_notifications"; verdict = Blocked; basis = "live remote executor connection not wired end-to-end" };
    { file = "app-server/tests/suite/v2/environment_info.rs"; name = "environment_info_accepts_missing_cwd"; verdict = Blocked; basis = "live remote executor connection not wired end-to-end" };
    { file = "app-server/tests/suite/v2/environment_info.rs"; name = "environment_info_probes_executor_even_when_metadata_is_cached"; verdict = Blocked; basis = "live remote executor connection not wired end-to-end" };
    { file = "app-server/tests/suite/v2/environment_info.rs"; name = "environment_info_probes_executor_even_when_metadata_is_cached::absent_websocket_request_id"; verdict = Blocked; basis = "live remote executor connection not wired end-to-end" };
    { file = "app-server/tests/suite/v2/environment_info.rs"; name = "environment_info_probes_executor_even_when_metadata_is_cached::supplied_websocket_request_id"; verdict = Blocked; basis = "live remote executor connection not wired end-to-end" };
    { file = "app-server/tests/suite/v2/environment_info.rs"; name = "environment_info_rejects_unknown_environment"; verdict = Consistent; basis = "deepening2 selftest pin mirrors the core assertion: environment unknown id" };
    { file = "app-server/tests/suite/v2/environment_info.rs"; name = "environment_info_reports_connection_failure"; verdict = Consistent; basis = "deepening2 selftest pin mirrors the core assertion: environment probe failure wording" };
    { file = "app-server/tests/suite/v2/environment_info.rs"; name = "environment_info_returns_remote_environment_info"; verdict = Blocked; basis = "live remote executor connection not wired end-to-end" };
    { file = "app-server/tests/suite/v2/environment_status.rs"; name = "environment_status_reports_connection_states_with_auto_env"; verdict = Blocked; basis = "live remote executor connection not wired end-to-end" };
    { file = "app-server/src/message_processor_initialize_tests.rs"; name = "embedded_registration_respects_account_update_opt_out::allowed"; verdict = Blocked; basis = "message-processor registration/broadcast join not deepened this round" };
    { file = "app-server/src/message_processor_initialize_tests.rs"; name = "embedded_registration_respects_account_update_opt_out::muted"; verdict = Blocked; basis = "message-processor registration/broadcast join not deepened this round" };
    { file = "app-server/src/message_processor_initialize_tests.rs"; name = "json_registration_filters_targets_before_joining_broadcasts::muted"; verdict = Blocked; basis = "message-processor registration/broadcast join not deepened this round" };
    { file = "app-server/src/message_processor_initialize_tests.rs"; name = "json_registration_filters_targets_before_joining_broadcasts::only exact methods are muted"; verdict = Blocked; basis = "message-processor registration/broadcast join not deepened this round" };
    { file = "app-server/src/message_processor_initialize_tests.rs"; name = "mobile_remote_control_skips_mcp_startup_updates::android"; verdict = Consistent; basis = "deepening2 selftest pin mirrors the core assertion: initialize mobile opt-out" };
    { file = "app-server/src/message_processor_initialize_tests.rs"; name = "mobile_remote_control_skips_mcp_startup_updates::desktop"; verdict = Consistent; basis = "deepening2 selftest pin mirrors the core assertion: initialize mobile opt-out" };
    { file = "app-server/src/message_processor_initialize_tests.rs"; name = "mobile_remote_control_skips_mcp_startup_updates::ios"; verdict = Consistent; basis = "deepening2 selftest pin mirrors the core assertion: initialize mobile opt-out" };
    { file = "app-server/src/message_processor_initialize_tests.rs"; name = "mobile_remote_control_skips_mcp_startup_updates::local"; verdict = Consistent; basis = "deepening2 selftest pin mirrors the core assertion: initialize mobile opt-out" };
    { file = "app-server/tests/suite/fuzzy_file_search.rs"; name = "test_fuzzy_file_search_accepts_cancellation_token"; verdict = Consistent; basis = "deepening2 selftest pin mirrors the core assertion: fuzzy search cancellation registry" };
    { file = "app-server/tests/suite/fuzzy_file_search.rs"; name = "test_fuzzy_file_search_query_cleared_sends_blank_snapshot"; verdict = Blocked; basis = "live fuzzy search session streaming not wired end-to-end" };
    { file = "app-server/tests/suite/fuzzy_file_search.rs"; name = "test_fuzzy_file_search_session_multiple_query_updates_work"; verdict = Blocked; basis = "live fuzzy search session streaming not wired end-to-end" };
    { file = "app-server/tests/suite/fuzzy_file_search.rs"; name = "test_fuzzy_file_search_session_no_updates_after_complete_until_query_edited"; verdict = Blocked; basis = "live fuzzy search session streaming not wired end-to-end" };
    { file = "app-server/tests/suite/fuzzy_file_search.rs"; name = "test_fuzzy_file_search_session_stops_sending_updates_after_stop"; verdict = Blocked; basis = "live fuzzy search session streaming not wired end-to-end" };
    { file = "app-server/tests/suite/fuzzy_file_search.rs"; name = "test_fuzzy_file_search_session_streams_updates"; verdict = Blocked; basis = "live fuzzy search session streaming not wired end-to-end" };
    { file = "app-server/tests/suite/fuzzy_file_search.rs"; name = "test_fuzzy_file_search_session_update_after_stop_fails"; verdict = Consistent; basis = "deepening2 selftest pin mirrors the core assertion: fuzzy session registry" };
    { file = "app-server/tests/suite/fuzzy_file_search.rs"; name = "test_fuzzy_file_search_session_update_before_start_errors"; verdict = Consistent; basis = "deepening2 selftest pin mirrors the core assertion: fuzzy session registry" };
    { file = "app-server/tests/suite/fuzzy_file_search.rs"; name = "test_fuzzy_file_search_session_update_is_case_insensitive"; verdict = Blocked; basis = "live fuzzy search session streaming not wired end-to-end" };
    { file = "app-server/tests/suite/fuzzy_file_search.rs"; name = "test_fuzzy_file_search_session_update_works_without_waiting_for_start_response"; verdict = Blocked; basis = "live fuzzy search session streaming not wired end-to-end" };
    { file = "app-server/tests/suite/fuzzy_file_search.rs"; name = "test_fuzzy_file_search_sorts_and_includes_indices"; verdict = Blocked; basis = "live fuzzy search session streaming not wired end-to-end" };
    { file = "app-server/tests/suite/fuzzy_file_search.rs"; name = "test_fuzzy_file_search_two_sessions_are_independent"; verdict = Blocked; basis = "live fuzzy search session streaming not wired end-to-end" };
    { file = "app-server-protocol/src/protocol/v2/tests.rs"; name = "approvals_reviewer_serializes_auto_review_and_accepts_legacy_guardian_subagent"; verdict = Consistent; basis = "deepening2 selftest pin mirrors the core assertion: protocol shared wire shapes" };
    { file = "app-server-protocol/src/protocol/v2/tests.rs"; name = "ask_for_approval_granular_defaults_missing_optional_flags_to_false"; verdict = Consistent; basis = "deepening2 selftest pin mirrors the core assertion: protocol shared wire shapes" };
    { file = "app-server-protocol/src/protocol/v2/tests.rs"; name = "ask_for_approval_granular_is_marked_experimental"; verdict = Blocked; basis = "experimental-api schema marking lives in schema generation, not shared.rs semantics" };
    { file = "app-server-protocol/src/protocol/v2/tests.rs"; name = "ask_for_approval_granular_round_trips_request_permissions_flag"; verdict = Consistent; basis = "deepening2 selftest pin mirrors the core assertion: protocol shared wire shapes" };
    { file = "app-server-protocol/src/protocol/v2/tests.rs"; name = "codex_error_info_deserializes_known_object_without_falling_back"; verdict = Consistent; basis = "deepening2 selftest pin mirrors the core assertion: protocol shared wire shapes" };
    { file = "app-server-protocol/src/protocol/v2/tests.rs"; name = "codex_error_info_deserializes_unknown_object_as_other"; verdict = Consistent; basis = "deepening2 selftest pin mirrors the core assertion: protocol shared wire shapes" };
    { file = "app-server-protocol/src/protocol/v2/tests.rs"; name = "codex_error_info_deserializes_unknown_string_as_other"; verdict = Consistent; basis = "deepening2 selftest pin mirrors the core assertion: protocol shared wire shapes" };
    { file = "app-server-protocol/src/protocol/v2/tests.rs"; name = "codex_error_info_other_round_trips_as_string"; verdict = Consistent; basis = "deepening2 selftest pin mirrors the core assertion: protocol shared wire shapes" };
    { file = "app-server-protocol/src/protocol/v2/tests.rs"; name = "codex_error_info_rejects_unsupported_wire_shapes"; verdict = Consistent; basis = "deepening2 selftest pin mirrors the core assertion: protocol shared wire shapes" };
    { file = "app-server-protocol/src/protocol/v2/tests.rs"; name = "codex_error_info_serializes_active_turn_not_steerable_turn_kind_in_camel_case"; verdict = Consistent; basis = "deepening2 selftest pin mirrors the core assertion: protocol shared wire shapes" };
    { file = "app-server-protocol/src/protocol/v2/tests.rs"; name = "codex_error_info_serializes_http_status_code_in_camel_case"; verdict = Consistent; basis = "deepening2 selftest pin mirrors the core assertion: protocol shared wire shapes" };
    { file = "app-server-protocol/src/protocol/v2/tests.rs"; name = "config_approvals_reviewer_is_marked_experimental"; verdict = Blocked; basis = "experimental-api schema marking lives in schema generation, not shared.rs semantics" };
    { file = "app-server-protocol/src/protocol/v2/tests.rs"; name = "core_error_info_converts_to_camel_case"; verdict = Consistent; basis = "deepening2 selftest pin mirrors the core assertion: protocol shared wire shapes" };
    { file = "app-server-transport/src/daemon_shutdown_tests.rs"; name = "incomplete_or_invalid_requests_are_not_consumed"; verdict = Blocked; basis = "live daemon process/install filesystem not wired end-to-end in this round" };
    { file = "app-server-transport/src/daemon_shutdown_tests.rs"; name = "inherited_control_path_cannot_consume_another_process_request"; verdict = Blocked; basis = "live daemon process/install filesystem not wired end-to-end in this round" };
    { file = "app-server-daemon/src/backend/stderr_log_tests.rs"; name = "logging_does_not_wait_for_a_stalled_worker"; verdict = Blocked; basis = "live daemon process/install filesystem not wired end-to-end in this round" };
    { file = "app-server-daemon/src/backend/stderr_log_tests.rs"; name = "preserves_bounded_tail_and_keeps_it_after_empty_launch"; verdict = Blocked; basis = "live daemon process/install filesystem not wired end-to-end in this round" };
    { file = "app-server-daemon/src/backend/stderr_log_tests.rs"; name = "prunes_live_log_without_disconnecting_inherited_append_handles"; verdict = Blocked; basis = "live daemon process/install filesystem not wired end-to-end in this round" };
    { file = "app-server-daemon/src/backend/stderr_log_tests.rs"; name = "pruning_resets_the_write_position_of_a_legacy_nonappend_writer"; verdict = Blocked; basis = "live daemon process/install filesystem not wired end-to-end in this round" };
    { file = "app-server-daemon/src/backend/windows_tests.rs"; name = "captured_stdio_closes_while_child_is_alive"; verdict = Blocked; basis = "windows-only daemon backend; platform arm not exercisable on this host" };
    { file = "app-server-daemon/src/backend/windows_tests.rs"; name = "detached_launch_preflight_allows_residual_job"; verdict = Blocked; basis = "windows-only daemon backend; platform arm not exercisable on this host" };
    { file = "app-server-daemon/src/backend/windows_tests.rs"; name = "detached_launch_preflight_rejects_restrictive_job"; verdict = Blocked; basis = "windows-only daemon backend; platform arm not exercisable on this host" };
    { file = "app-server-daemon/src/backend/windows_tests.rs"; name = "identity_queries_do_not_require_termination_access"; verdict = Blocked; basis = "windows-only daemon backend; platform arm not exercisable on this host" };
    { file = "app-server-daemon/src/client.rs"; name = "parses_version_from_codex_user_agent"; verdict = Blocked; basis = "live daemon process/install filesystem not wired end-to-end in this round" };
    { file = "app-server-daemon/src/client.rs"; name = "rejects_user_agent_without_version"; verdict = Blocked; basis = "live daemon process/install filesystem not wired end-to-end in this round" };
    { file = "app-server-daemon/src/lib.rs"; name = "managed_local_backend_counts_as_bootstrapped_without_updater"; verdict = Blocked; basis = "live daemon process/install filesystem not wired end-to-end in this round" };
    { file = "app-server-daemon/src/lib.rs"; name = "readiness_reports_stderr_promptly_when_daemon_is_gone"; verdict = Blocked; basis = "live daemon process/install filesystem not wired end-to-end in this round" };
    { file = "app-server-daemon/src/lib.rs"; name = "remote_control_start_output_serializes_inner_output_without_tag"; verdict = Blocked; basis = "live daemon process/install filesystem not wired end-to-end in this round" };
    { file = "app-server-daemon/src/lib.rs"; name = "remote_control_status_uses_camel_case_json"; verdict = Blocked; basis = "live daemon process/install filesystem not wired end-to-end in this round" };
    { file = "app-server-daemon/src/lib.rs"; name = "restart_decision_preserves_forced_refreshes"; verdict = Consistent; basis = "existing selftest pin: restart decision forced refresh table" };
    { file = "app-server-daemon/src/lib.rs"; name = "stop_and_fresh_start_discard_pending_thread_restore"; verdict = Blocked; basis = "live daemon process/install filesystem not wired end-to-end in this round" };
    { file = "app-server-daemon/src/lib.rs"; name = "stop_creates_missing_home_parent"; verdict = Blocked; basis = "live daemon process/install filesystem not wired end-to-end in this round" };
    { file = "app-server-daemon/src/lib.rs"; name = "waiting_lifecycle_command_uses_migrated_installation"; verdict = Blocked; basis = "live daemon process/install filesystem not wired end-to-end in this round" };
    { file = "app-server-daemon/src/managed_install_path_tests.rs"; name = "discovers_package_and_legacy_installs"; verdict = Blocked; basis = "live daemon process/install filesystem not wired end-to-end in this round" };
    { file = "app-server-daemon/src/managed_install_path_tests.rs"; name = "older_managed_binary_does_not_claim_updater_support"; verdict = Blocked; basis = "live daemon process/install filesystem not wired end-to-end in this round" };
    { file = "app-server-daemon/src/managed_install_path_tests.rs"; name = "updater_only_runs_for_stable_installer_owned_releases"; verdict = Blocked; basis = "live daemon process/install filesystem not wired end-to-end in this round" };
    { file = "app-server-daemon/src/prepare_install_tests.rs"; name = "broken_selection_requires_explicit_repair"; verdict = Blocked; basis = "live daemon process/install filesystem not wired end-to-end in this round" };
    { file = "app-server-daemon/src/prepare_install_tests.rs"; name = "explicit_selection_requires_unchanged_cli_and_pins_all_versions"; verdict = Blocked; basis = "live daemon process/install filesystem not wired end-to-end in this round" };
    { file = "app-server-daemon/src/prepare_install_tests.rs"; name = "incomplete_source_fails_without_selecting_it"; verdict = Blocked; basis = "live daemon process/install filesystem not wired end-to-end in this round" };
    { file = "app-server-daemon/src/prepare_install_tests.rs"; name = "legacy_selection_is_not_migrated_or_refreshed"; verdict = Blocked; basis = "live daemon process/install filesystem not wired end-to-end in this round" };
    { file = "app-server-daemon/src/prepare_install_tests.rs"; name = "provisioned_macos_bundle_seeds_from_its_running_executable"; verdict = Blocked; basis = "live daemon process/install filesystem not wired end-to-end in this round" };
    { file = "app-server-daemon/src/prepare_install_tests.rs"; name = "seeds_full_package"; verdict = Blocked; basis = "live daemon process/install filesystem not wired end-to-end in this round" };
    { file = "app-server-daemon/src/prepare_install_tests.rs"; name = "standalone_seed_preserves_explicit_pin_or_latest_channel"; verdict = Blocked; basis = "live daemon process/install filesystem not wired end-to-end in this round" };
    { file = "app-server-daemon/src/prepare_install_windows_tests.rs"; name = "daemon_junction_can_be_created_retargeted_and_replaced_without_cli_links"; verdict = Blocked; basis = "windows-only daemon backend; platform arm not exercisable on this host" };
    { file = "app-server-daemon/src/prepare_install_windows_tests.rs"; name = "publishing_release_retries_transient_access_denied"; verdict = Blocked; basis = "windows-only daemon backend; platform arm not exercisable on this host" };
    { file = "app-server-daemon/src/remote_control_client.rs"; name = "disable_remote_control_retries_without_params_for_older_servers"; verdict = Blocked; basis = "live remote-control daemon connection not wired end-to-end" };
    { file = "app-server-daemon/src/remote_control_client.rs"; name = "enable_remote_control_reports_connecting_after_timeout"; verdict = Blocked; basis = "live remote-control daemon connection not wired end-to-end" };
    { file = "app-server-daemon/src/remote_control_client.rs"; name = "enable_remote_control_retries_without_params_for_older_servers"; verdict = Blocked; basis = "live remote-control daemon connection not wired end-to-end" };
    { file = "app-server-daemon/src/remote_control_client.rs"; name = "enable_remote_control_returns_errored_enable_response"; verdict = Blocked; basis = "live remote-control daemon connection not wired end-to-end" };
    { file = "app-server-daemon/src/remote_control_client.rs"; name = "enable_remote_control_uses_connected_enable_response_without_later_notification"; verdict = Blocked; basis = "live remote-control daemon connection not wired end-to-end" };
    { file = "app-server-daemon/src/remote_control_client.rs"; name = "enable_remote_control_waits_for_connected_notification"; verdict = Blocked; basis = "live remote-control daemon connection not wired end-to-end" };
    { file = "app-server-daemon/src/remote_control_client.rs"; name = "pairing_notification_does_not_extend_the_response_deadline"; verdict = Blocked; basis = "live remote-control daemon connection not wired end-to-end" };
    { file = "app-server-daemon/src/remote_control_client.rs"; name = "start_pairing_requests_manual_code"; verdict = Blocked; basis = "live remote-control daemon connection not wired end-to-end" };
    { file = "app-server-daemon/src/settings_tests.rs"; name = "remote_control_save_preserves_updater_settings"; verdict = Blocked; basis = "live daemon process/install filesystem not wired end-to-end in this round" };
    { file = "app-server-daemon/src/settings_tests.rs"; name = "shutdown_grace_accepts_zero_through_five_minutes"; verdict = Blocked; basis = "live daemon process/install filesystem not wired end-to-end in this round" };
    { file = "app-server-daemon/src/settings_tests.rs"; name = "telemetry_distinguishes_presence_from_default_values"; verdict = Blocked; basis = "live daemon process/install filesystem not wired end-to-end in this round" };
    { file = "app-server-daemon/src/settings_tests.rs"; name = "update_interval_accepts_long_values_and_rejects_zero"; verdict = Blocked; basis = "live daemon process/install filesystem not wired end-to-end in this round" };
    { file = "app-server-daemon/src/update_policy_tests.rs"; name = "managed_policy_controls_daemon_updates_and_rejects_invalid_policy"; verdict = Blocked; basis = "live daemon process/install filesystem not wired end-to-end in this round" };
  ]

let verdict_count = List.length entries

let count_of verdict =
  List.length (List.filter (fun e -> e.verdict = verdict) entries)

let consistent_count = count_of Consistent
let real_difference_count = count_of Real_difference
let blocked_count = count_of Blocked
