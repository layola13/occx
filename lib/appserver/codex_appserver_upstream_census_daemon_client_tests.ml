(* Completeness census (user redirect 2026-12-24: completeness
   before correctness; no verdicts/fixes in this round).
   Semantic 1:1 registration of the upstream appserver-line
   surface not yet registered: every remaining upstream test
   (file + name + name-derived assertion class; no test code
   copied), every source file in the six line crates, and the
   non-test modules absent from codex_inventory.ml with their
   public-item surface.  Upstream baseline ~/workspace/codex
   (52baeae).  Regeneration: re-walk the six crates, diff
   (file,name) pairs against UNIT-TEST-SCAN.md. *)

open Codex_appserver_upstream_census_types

let entries : test_entry list =
  [
    { file = "app-server-client/src/cloud_backend/auth_tests.rs"; name = "catalog_accepts_refreshed_oauth_only_for_the_original_user_and_workspace"; assertion = Gate_or_policy };
    { file = "app-server-client/src/cloud_backend/cloud_project_tests.rs"; name = "github_origins_are_normalized_without_credentials_or_query_strings"; assertion = Preservation_or_noop };
    { file = "app-server-client/src/cloud_backend/cloud_project_tests.rs"; name = "unsupported_or_non_repository_origins_leave_the_thread_blank"; assertion = Rejection_or_error };
    { file = "app-server-client/src/cloud_backend/connection_tests.rs"; name = "a_cloud_send_blocked_by_policy_is_a_preflight_rejection"; assertion = Rejection_or_error };
    { file = "app-server-client/src/cloud_backend/connection_tests.rs"; name = "accepted_idle_reconnect_reports_changed_login"; assertion = Notification_or_stream };
    { file = "app-server-client/src/cloud_backend/connection_tests.rs"; name = "attachment_tracks_its_status_and_reports_account_inventory_changes"; assertion = Behavior };
    { file = "app-server-client/src/cloud_backend/connection_tests.rs"; name = "busy_selection_stops_after_one_inline_or_32_background_batches"; assertion = Ordering_or_pagination };
    { file = "app-server-client/src/cloud_backend/connection_tests.rs"; name = "cli_cloud_checks_policy_for_the_workspace_selected_at_connect"; assertion = Gate_or_policy };
    { file = "app-server-client/src/cloud_backend/connection_tests.rs"; name = "cli_cloud_connects_when_workspace_execution_requirements_change"; assertion = Behavior };
    { file = "app-server-client/src/cloud_backend/connection_tests.rs"; name = "cli_cloud_ignores_local_workload_grant_routes_and_revocations"; assertion = Preservation_or_noop };
    { file = "app-server-client/src/cloud_backend/connection_tests.rs"; name = "cli_cloud_rejects_a_change_to_client_transport"; assertion = Rejection_or_error };
    { file = "app-server-client/src/cloud_backend/connection_tests.rs"; name = "cli_cloud_rejects_a_disallowed_workspace"; assertion = Rejection_or_error };
    { file = "app-server-client/src/cloud_backend/connection_tests.rs"; name = "cli_cloud_rejects_device_policy_even_when_the_workspace_also_sets_it"; assertion = Rejection_or_error };
    { file = "app-server-client/src/cloud_backend/connection_tests.rs"; name = "dropping_an_in_flight_read_unblocks_the_native_worker"; assertion = Behavior };
    { file = "app-server-client/src/cloud_backend/connection_tests.rs"; name = "dropping_an_in_flight_start_unblocks_the_native_worker"; assertion = Behavior };
    { file = "app-server-client/src/cloud_backend/connection_tests.rs"; name = "failed_archive_loaded_list_tracks_attachment_not_cached_metadata"; assertion = Persistence_or_restore };
    { file = "app-server-client/src/cloud_backend/connection_tests.rs"; name = "failed_replacement_keeps_old_thread_until_new_attachment_succeeds"; assertion = Preservation_or_noop };
    { file = "app-server-client/src/cloud_backend/connection_tests.rs"; name = "idle_releases_reply_parked_on_status_alone"; assertion = Behavior };
    { file = "app-server-client/src/cloud_backend/connection_tests.rs"; name = "initial_voice_event_preserves_the_running_coding_snapshot"; assertion = Notification_or_stream };
    { file = "app-server-client/src/cloud_backend/connection_tests.rs"; name = "new_cloud_threads_reload_and_validate_device_model_defaults"; assertion = Persistence_or_restore };
    { file = "app-server-client/src/cloud_backend/connection_tests.rs"; name = "outgoing_burst_retains_only_live_native_replies"; assertion = Preservation_or_noop };
    { file = "app-server-client/src/cloud_backend/connection_tests.rs"; name = "prepared_resume_classifies_only_the_requested_archived_thread"; assertion = Persistence_or_restore };
    { file = "app-server-client/src/cloud_backend/connection_tests.rs"; name = "prepared_resume_keeps_the_previous_stream_until_handoff"; assertion = Notification_or_stream };
    { file = "app-server-client/src/cloud_backend/connection_tests.rs"; name = "queued_archive_rechecks_the_saved_login_before_sending"; assertion = Persistence_or_restore };
    { file = "app-server-client/src/cloud_backend/connection_tests.rs"; name = "rejected_metadata_requests_preserve_the_loaded_cloud_thread"; assertion = Rejection_or_error };
    { file = "app-server-client/src/cloud_backend/connection_tests.rs"; name = "retained_native_reply_continues_across_selection_until_its_turn_finishes"; assertion = Preservation_or_noop };
    { file = "app-server-client/src/cloud_backend/connection_tests.rs"; name = "selecting_a_parked_cloud_thread_restores_command_admission"; assertion = Persistence_or_restore };
    { file = "app-server-client/src/cloud_backend/connection_tests.rs"; name = "successful_reopen_supersedes_only_earlier_losses_for_that_thread"; assertion = Behavior };
    { file = "app-server-client/src/cloud_backend/events_tests.rs"; name = "completed_reply_preserves_message_metadata_and_executor_paths"; assertion = Preservation_or_noop };
    { file = "app-server-client/src/cloud_backend/events_tests.rs"; name = "receipt_preserves_submission_identity_image_and_app_mention"; assertion = Preservation_or_noop };
    { file = "app-server-client/src/cloud_backend/events_tests.rs"; name = "unknown_completion_status_still_finishes_the_matching_turn"; assertion = Rejection_or_error };
    { file = "app-server-client/src/cloud_backend/preview_tests.rs"; name = "a_stalled_reference_does_not_block_interrupting_another_chat"; assertion = Preservation_or_noop };
    { file = "app-server-client/src/cloud_backend/preview_tests.rs"; name = "preview_reads_recent_items_while_the_conversation_worker_is_busy"; assertion = Behavior };
    { file = "app-server-client/src/cloud_backend/preview_tests.rs"; name = "preview_scan_is_bounded_when_every_page_is_unrenderable"; assertion = Ordering_or_pagination };
    { file = "app-server-client/src/cloud_backend/preview_tests.rs"; name = "preview_scans_past_items_that_cannot_be_displayed"; assertion = Behavior };
    { file = "app-server-client/src/cloud_backend/preview_tests.rs"; name = "saved_login_changes_while_loading_do_not_publish_history"; assertion = Persistence_or_restore };
    { file = "app-server-client/src/cloud_backend/realtime_closes_tests.rs"; name = "locally_stopped_call_can_finish_its_caption_in_either_start_order"; assertion = Ordering_or_pagination };
    { file = "app-server-client/src/cloud_backend/realtime_closes_tests.rs"; name = "native_voice_events_follow_the_active_thread_lifecycle"; assertion = Notification_or_stream };
    { file = "app-server-client/src/cloud_backend/realtime_closes_tests.rs"; name = "replacing_a_live_only_stream_closes_the_previous_voice_stream"; assertion = Notification_or_stream };
    { file = "app-server-client/src/cloud_backend/realtime_tests.rs"; name = "cloud_call_keeps_text_live_and_sends_only_call_scoped_requests"; assertion = Preservation_or_noop };
    { file = "app-server-client/src/cloud_backend/realtime_tests.rs"; name = "navigation_unloads_voice_without_dropping_a_parked_coding_turn"; assertion = Preservation_or_noop };
    { file = "app-server-client/src/cloud_backend/realtime_tests.rs"; name = "queued_stop_closes_restart_before_the_socket_is_opened"; assertion = Persistence_or_restore };
    { file = "app-server-client/src/cloud_backend/request_tests.rs"; name = "admission_receipts_preserve_server_turns_and_duplicate_identity"; assertion = Preservation_or_noop };
    { file = "app-server-client/src/cloud_backend/request_tests.rs"; name = "cloud_exec_can_override_only_effort_on_turn_start"; assertion = Behavior };
    { file = "app-server-client/src/cloud_backend/request_tests.rs"; name = "duplicate_and_queued_admissions_never_invent_a_running_turn"; assertion = Behavior };
    { file = "app-server-client/src/cloud_backend/request_tests.rs"; name = "image_submission_keeps_attachment_markers_and_input_order"; assertion = Ordering_or_pagination };
    { file = "app-server-client/src/cloud_backend/request_tests.rs"; name = "named_cloud_sections_default_to_ascending_position"; assertion = Fallback_or_compat };
    { file = "app-server-client/src/cloud_backend/request_tests.rs"; name = "only_bound_builtin_mentions_select_files_once"; assertion = Behavior };
    { file = "app-server-client/src/cloud_backend/request_tests.rs"; name = "ordinary_multi_backend_resume_queries_cloud_interactive_threads_on_every_page"; assertion = Persistence_or_restore };
    { file = "app-server-client/src/cloud_backend/request_tests.rs"; name = "unsupported_filters_do_not_return_unrelated_cloud_rows"; assertion = Rejection_or_error };
    { file = "app-server-client/src/cloud_backend/request_tests.rs"; name = "user_input_uses_stable_id_and_the_existing_cloud_configuration"; assertion = Behavior };
    { file = "app-server-client/src/cloud_backend/submission_tests.rs"; name = "native_submission_uses_one_admission_and_keeps_preflight_guards"; assertion = Preservation_or_noop };
    { file = "app-server-client/src/cloud_backend/thread_title_tests.rs"; name = "generates_a_structured_title_using_the_selected_cloud_account"; assertion = Behavior };
    { file = "app-server-client/src/cloud_backend/thread_title_tests.rs"; name = "preserves_the_configured_cloud_backend_path"; assertion = Preservation_or_noop };
    { file = "app-server-client/src/cloud_backend/thread_title_tests.rs"; name = "rejects_invalid_cloud_backend_urls"; assertion = Rejection_or_error };
    { file = "app-server-client/src/cloud_tests.rs"; name = "cloud_recovery_dispatch_wait_does_not_use_the_attach_budget"; assertion = Persistence_or_restore };
    { file = "app-server-client/src/cloud_tests.rs"; name = "cloud_shutdown_times_out_when_owner_does_not_respond"; assertion = Preservation_or_noop };
    { file = "app-server-client/src/cloud_tests.rs"; name = "interrupt_withdraws_queued_and_active_skills_only_for_its_thread"; assertion = Behavior };
    { file = "app-server-client/src/cloud_tests.rs"; name = "native_model_list_bypasses_the_cloud_command_queue"; assertion = Behavior };
    { file = "app-server-client/src/cloud_tests.rs"; name = "prepared_turns_load_while_the_item_worker_is_busy"; assertion = Behavior };
    { file = "app-server-client/src/cloud_tests.rs"; name = "retained_request_and_reply_stay_with_their_cloud_backend"; assertion = Preservation_or_noop };
    { file = "app-server-client/src/lib.rs"; name = "caller_provided_session_source_is_applied"; assertion = Behavior };
    { file = "app-server-client/src/lib.rs"; name = "next_event_surfaces_lagged_markers"; assertion = Notification_or_stream };
    { file = "app-server-client/src/lib.rs"; name = "remote_auth_token_transport_policy_allows_wss_and_loopback_ws"; assertion = Gate_or_policy };
    { file = "app-server-client/src/lib.rs"; name = "remote_backpressure_preserves_transcript_notifications"; assertion = Notification_or_stream };
    { file = "app-server-client/src/lib.rs"; name = "remote_connect_includes_auth_header_when_configured"; assertion = Gate_or_policy };
    { file = "app-server-client/src/lib.rs"; name = "remote_connect_rejects_non_loopback_ws_when_auth_configured"; assertion = Rejection_or_error };
    { file = "app-server-client/src/lib.rs"; name = "remote_disconnect_surfaces_as_event"; assertion = Notification_or_stream };
    { file = "app-server-client/src/lib.rs"; name = "remote_duplicate_request_id_keeps_original_waiter"; assertion = Preservation_or_noop };
    { file = "app-server-client/src/lib.rs"; name = "remote_initialize_params_forward_openai_form_capability"; assertion = Behavior };
    { file = "app-server-client/src/lib.rs"; name = "remote_notifications_arrive_over_websocket"; assertion = Notification_or_stream };
    { file = "app-server-client/src/lib.rs"; name = "remote_platform_metadata_preserves_reported_and_missing_values"; assertion = Rejection_or_error };
    { file = "app-server-client/src/lib.rs"; name = "remote_server_request_received_during_initialize_is_delivered"; assertion = Behavior };
    { file = "app-server-client/src/lib.rs"; name = "remote_server_request_resolution_roundtrip_works"; assertion = Serialization_or_wire };
    { file = "app-server-client/src/lib.rs"; name = "remote_typed_request_accepts_large_single_frame_response"; assertion = Behavior };
    { file = "app-server-client/src/lib.rs"; name = "remote_typed_request_roundtrip_works"; assertion = Serialization_or_wire };
    { file = "app-server-client/src/lib.rs"; name = "remote_unix_socket_typed_request_roundtrip_works"; assertion = Serialization_or_wire };
    { file = "app-server-client/src/lib.rs"; name = "remote_unknown_server_request_is_rejected"; assertion = Rejection_or_error };
    { file = "app-server-client/src/lib.rs"; name = "runtime_start_args_forward_environment_manager_and_openai_form_capability"; assertion = Behavior };
    { file = "app-server-client/src/lib.rs"; name = "shutdown_completes_promptly_without_retained_managers"; assertion = Preservation_or_noop };
    { file = "app-server-client/src/lib.rs"; name = "shutdown_waits_for_in_process_drain"; assertion = Behavior };
    { file = "app-server-client/src/lib.rs"; name = "threads_started_via_app_server_are_visible_through_typed_requests"; assertion = Behavior };
    { file = "app-server-client/src/lib.rs"; name = "tiny_channel_capacity_still_supports_request_roundtrip"; assertion = Serialization_or_wire };
    { file = "app-server-client/src/lib.rs"; name = "typed_request_drop_cancels_waiting_send_and_reply"; assertion = Behavior };
    { file = "app-server-client/src/lib.rs"; name = "typed_request_error_exposes_sources"; assertion = Rejection_or_error };
    { file = "app-server-client/src/lib.rs"; name = "typed_request_reports_json_rpc_errors"; assertion = Rejection_or_error };
    { file = "app-server-client/src/lib.rs"; name = "typed_request_roundtrip_works"; assertion = Serialization_or_wire };
    { file = "app-server-client/src/lib.rs"; name = "unread_lossless_notifications_do_not_block_in_process_requests"; assertion = Notification_or_stream };
    { file = "app-server-client/src/remote_addr_tests.rs"; name = "read_remote_auth_token_from_env_var_rejects_empty_values"; assertion = Rejection_or_error };
    { file = "app-server-client/src/remote_addr_tests.rs"; name = "read_remote_auth_token_from_env_var_reports_missing_values"; assertion = Rejection_or_error };
    { file = "app-server-client/src/remote_addr_tests.rs"; name = "read_remote_auth_token_from_env_var_trims_values"; assertion = Gate_or_policy };
    { file = "app-server-client/src/remote_addr_tests.rs"; name = "resolve_remote_addr_accepts_absolute_socket_path"; assertion = Behavior };
    { file = "app-server-client/src/remote_addr_tests.rs"; name = "resolve_remote_addr_accepts_default_socket"; assertion = Fallback_or_compat };
    { file = "app-server-client/src/remote_addr_tests.rs"; name = "resolve_remote_addr_accepts_relative_socket_path"; assertion = Behavior };
    { file = "app-server-client/src/remote_addr_tests.rs"; name = "resolve_remote_addr_accepts_secure_websocket_url"; assertion = Behavior };
    { file = "app-server-client/src/remote_addr_tests.rs"; name = "resolve_remote_addr_accepts_websocket_url"; assertion = Behavior };
    { file = "app-server-client/src/remote_addr_tests.rs"; name = "resolve_remote_addr_rejects_invalid_remote_addresses"; assertion = Rejection_or_error };
    { file = "app-server-client/src/server_request_tests.rs"; name = "cloned_reply_handle_only_submits_once"; assertion = Behavior };
    { file = "app-server-client/src/server_request_tests.rs"; name = "in_process_replies_keep_their_worker_and_request_id"; assertion = Preservation_or_noop };
    { file = "app-server-client/src/tests/cli_search_tests.rs"; name = "embedded_exec_applies_search_preference_at_thread_start"; assertion = Behavior };
    { file = "app-server-client/src/tests/cli_search_tests.rs"; name = "search_preference_respects_explicit_choices_and_isolated_requests"; assertion = Behavior };
    { file = "app-server-client/src/tests/progress_tests.rs"; name = "mcp_tool_call_progress_coalesces_while_next_event_is_paused"; assertion = Notification_or_stream };
    { file = "app-server-client/src/tests/progress_tests.rs"; name = "remote_progress_coalesces_across_initialize_while_next_event_is_paused"; assertion = Notification_or_stream };
    { file = "app-server-client/src/tests/reply_tests.rs"; name = "remote_reply_handles_keep_original_connection"; assertion = Preservation_or_noop };
    { file = "app-server-client/tests/remote_compression.rs"; name = "compressed_session_negotiates_fragments_and_retains_history"; assertion = Preservation_or_noop };
    { file = "app-server-daemon/src/backend/stderr_log_tests.rs"; name = "logging_does_not_wait_for_a_stalled_worker"; assertion = Preservation_or_noop };
    { file = "app-server-daemon/src/backend/stderr_log_tests.rs"; name = "preserves_bounded_tail_and_keeps_it_after_empty_launch"; assertion = Rejection_or_error };
    { file = "app-server-daemon/src/backend/stderr_log_tests.rs"; name = "prunes_live_log_without_disconnecting_inherited_append_handles"; assertion = Preservation_or_noop };
    { file = "app-server-daemon/src/backend/stderr_log_tests.rs"; name = "pruning_resets_the_write_position_of_a_legacy_nonappend_writer"; assertion = Fallback_or_compat };
    { file = "app-server-daemon/src/backend/windows_tests.rs"; name = "captured_stdio_closes_while_child_is_alive"; assertion = Behavior };
    { file = "app-server-daemon/src/backend/windows_tests.rs"; name = "detached_launch_preflight_allows_residual_job"; assertion = Gate_or_policy };
    { file = "app-server-daemon/src/backend/windows_tests.rs"; name = "detached_launch_preflight_rejects_restrictive_job"; assertion = Rejection_or_error };
    { file = "app-server-daemon/src/backend/windows_tests.rs"; name = "identity_queries_do_not_require_termination_access"; assertion = Behavior };
    { file = "app-server-daemon/src/client.rs"; name = "parses_version_from_codex_user_agent"; assertion = Serialization_or_wire };
    { file = "app-server-daemon/src/client.rs"; name = "rejects_user_agent_without_version"; assertion = Rejection_or_error };
    { file = "app-server-daemon/src/lib.rs"; name = "managed_local_backend_counts_as_bootstrapped_without_updater"; assertion = Preservation_or_noop };
    { file = "app-server-daemon/src/lib.rs"; name = "readiness_reports_stderr_promptly_when_daemon_is_gone"; assertion = Behavior };
    { file = "app-server-daemon/src/lib.rs"; name = "remote_control_start_output_serializes_inner_output_without_tag"; assertion = Serialization_or_wire };
    { file = "app-server-daemon/src/lib.rs"; name = "remote_control_status_uses_camel_case_json"; assertion = Behavior };
    { file = "app-server-daemon/src/lib.rs"; name = "restart_decision_preserves_forced_refreshes"; assertion = Persistence_or_restore };
    { file = "app-server-daemon/src/lib.rs"; name = "stop_and_fresh_start_discard_pending_thread_restore"; assertion = Persistence_or_restore };
    { file = "app-server-daemon/src/lib.rs"; name = "stop_creates_missing_home_parent"; assertion = Rejection_or_error };
    { file = "app-server-daemon/src/lib.rs"; name = "waiting_lifecycle_command_uses_migrated_installation"; assertion = Fallback_or_compat };
    { file = "app-server-daemon/src/managed_install_path_tests.rs"; name = "discovers_package_and_legacy_installs"; assertion = Fallback_or_compat };
    { file = "app-server-daemon/src/managed_install_path_tests.rs"; name = "older_managed_binary_does_not_claim_updater_support"; assertion = Preservation_or_noop };
    { file = "app-server-daemon/src/managed_install_path_tests.rs"; name = "updater_only_runs_for_stable_installer_owned_releases"; assertion = Behavior };
    { file = "app-server-daemon/src/prepare_install_tests.rs"; name = "broken_selection_requires_explicit_repair"; assertion = Behavior };
    { file = "app-server-daemon/src/prepare_install_tests.rs"; name = "explicit_selection_requires_unchanged_cli_and_pins_all_versions"; assertion = Notification_or_stream };
    { file = "app-server-daemon/src/prepare_install_tests.rs"; name = "incomplete_source_fails_without_selecting_it"; assertion = Rejection_or_error };
    { file = "app-server-daemon/src/prepare_install_tests.rs"; name = "legacy_selection_is_not_migrated_or_refreshed"; assertion = Fallback_or_compat };
    { file = "app-server-daemon/src/prepare_install_tests.rs"; name = "provisioned_macos_bundle_seeds_from_its_running_executable"; assertion = Behavior };
    { file = "app-server-daemon/src/prepare_install_tests.rs"; name = "seeds_full_package"; assertion = Behavior };
    { file = "app-server-daemon/src/prepare_install_tests.rs"; name = "standalone_seed_preserves_explicit_pin_or_latest_channel"; assertion = Preservation_or_noop };
    { file = "app-server-daemon/src/prepare_install_windows_tests.rs"; name = "daemon_junction_can_be_created_retargeted_and_replaced_without_cli_links"; assertion = Preservation_or_noop };
    { file = "app-server-daemon/src/prepare_install_windows_tests.rs"; name = "publishing_release_retries_transient_access_denied"; assertion = Rejection_or_error };
    { file = "app-server-daemon/src/remote_control_client.rs"; name = "disable_remote_control_retries_without_params_for_older_servers"; assertion = Preservation_or_noop };
    { file = "app-server-daemon/src/remote_control_client.rs"; name = "enable_remote_control_reports_connecting_after_timeout"; assertion = Ordering_or_pagination };
    { file = "app-server-daemon/src/remote_control_client.rs"; name = "enable_remote_control_retries_without_params_for_older_servers"; assertion = Gate_or_policy };
    { file = "app-server-daemon/src/remote_control_client.rs"; name = "enable_remote_control_returns_errored_enable_response"; assertion = Rejection_or_error };
    { file = "app-server-daemon/src/remote_control_client.rs"; name = "enable_remote_control_uses_connected_enable_response_without_later_notification"; assertion = Notification_or_stream };
    { file = "app-server-daemon/src/remote_control_client.rs"; name = "enable_remote_control_waits_for_connected_notification"; assertion = Notification_or_stream };
    { file = "app-server-daemon/src/remote_control_client.rs"; name = "pairing_notification_does_not_extend_the_response_deadline"; assertion = Notification_or_stream };
    { file = "app-server-daemon/src/remote_control_client.rs"; name = "start_pairing_requests_manual_code"; assertion = Behavior };
    { file = "app-server-daemon/src/settings_tests.rs"; name = "remote_control_save_preserves_updater_settings"; assertion = Preservation_or_noop };
    { file = "app-server-daemon/src/settings_tests.rs"; name = "shutdown_grace_accepts_zero_through_five_minutes"; assertion = Behavior };
    { file = "app-server-daemon/src/settings_tests.rs"; name = "telemetry_distinguishes_presence_from_default_values"; assertion = Fallback_or_compat };
    { file = "app-server-daemon/src/settings_tests.rs"; name = "update_interval_accepts_long_values_and_rejects_zero"; assertion = Rejection_or_error };
    { file = "app-server-daemon/src/update_policy_tests.rs"; name = "managed_policy_controls_daemon_updates_and_rejects_invalid_policy"; assertion = Rejection_or_error };
  ]

let count = List.length entries
