(* Thread inner flows + suite census (T8 appserver, round 26
   clear-out review): file/function census of app-server,
   app-server-protocol, app-server-client, app-server-daemon
   and app-server-test-client at upstream 52baeae; the residual
   thread_processor inner flows (start/resume/fork/list/search/
   revert/archive) transcribed as executable pure decision
   functions and ordered plans; and the app-server/tests suite
   bodies registered file by file with their determination.
   Nothing runs: no thread is started, no suite test executes,
   no socket opens (transcription/census only this round).

   Determination rules (applied per file below):
   - transcribed-surface+live-backend: semantic surface already
     transcribed in this directory in earlier rounds; what is
     left behind the fold is live execution (core/thread-store/
     network/process), not uncopied semantics.
   - wire-surface-transcribed: protocol types/serde shapes in
     codex_protocol_surface/codex_params/codex_responses.
   - test-body-registered: upstream unit-test body; subject
     registered, body is differential execution, not semantics
     to transcribe (assertions mirror the transcribed folds).
   - integrator-entry: bin/main wiring owned by the integrator.
   - differential-live / harness-live: suite bodies spawn a
     TestAppServer against mock model/wiremock servers; they
     are the differential oracle, executed only in the
     post-transcription differential phase.
   Reuse (iron rule, copy-style only): Codex_json/Codex_rpc
   (ococ json/mcp framing ancestry) and
   Codex_appserver_thread_daemon_remote string helpers; the
   census tables and inner-flow folds are new writes (ococ has
   no app-server thread processor or suite census).  Embedded
   constants and error wordings copied verbatim per copy-first
   rule; no credential value is materialised. *)

module J = Codex_json
module R = Codex_rpc
module H = Codex_appserver_thread_daemon_remote

let contains_sub = H.contains_sub

type determination =
  | Transcribed_surface_live_backend
  | Wire_surface_transcribed
  | Test_body_registered
  | Integrator_entry
  | Differential_live
  | Harness_live

let determination_name = function
  | Transcribed_surface_live_backend -> "transcribed-surface+live-backend"
  | Wire_surface_transcribed -> "wire-surface-transcribed"
  | Test_body_registered -> "test-body-registered"
  | Integrator_entry -> "integrator-entry"
  | Differential_live -> "differential-live"
  | Harness_live -> "harness-live"

(* ---------------------------------------------------------------- *)
(* Crate_census: (crate, files, lines, fns, pub fns, test attrs,    *)
(* pub types) counted over every .rs file in the crate, tests       *)
(* directories included.  app-server tests/ is 221 of its 436       *)
(* files; the other four crates keep tests in src test files,      *)
(* except one client integration file.                              *)
(* ---------------------------------------------------------------- *)

module Crate_census = struct
  let crates =
    [ ("app-server", 436, 243372, 4677, 1035, 2748, 152);
      ("app-server-protocol", 98, 43925, 992, 171, 394, 1014);
      ("app-server-client", 36, 14468, 397, 170, 105, 32);
      ("app-server-daemon", 37, 13379, 402, 114, 105, 33);
      ("app-server-test-client", 9, 3939, 132, 13, 5, 3) ]

  let total_files = List.fold_left (fun a (_, f, _, _, _, _, _) -> a + f) 0 crates
  let total_lines = List.fold_left (fun a (_, _, l, _, _, _, _) -> a + l) 0 crates
  let total_fns = List.fold_left (fun a (_, _, _, f, _, _, _) -> a + f) 0 crates
  let total_test_attrs =
    List.fold_left (fun a (_, _, _, _, _, t, _) -> a + t) 0 crates
end

(* ---------------------------------------------------------------- *)
(* File_census: every non-suite .rs file of the five crates,        *)
(* (path, lines, fns, pub fns, test attrs, pub types, verdict).     *)
(* Suite files live in Suite_census below so each upstream file     *)
(* appears exactly once across the two tables.                      *)
(* ---------------------------------------------------------------- *)

module File_census = struct
  let files =
    [ ("app-server/src/account_notifications.rs", 57, 1, 1, 0, 1, "transcribed-surface+live-backend");
      ("app-server/src/account_notifications_tests.rs", 102, 1, 0, 4, 0, "test-body-registered");
      ("app-server/src/analytics_utils.rs", 32, 1, 1, 0, 0, "transcribed-surface+live-backend");
      ("app-server/src/app_info.rs", 175, 6, 2, 0, 0, "transcribed-surface+live-backend");
      ("app-server/src/app_server_tracing.rs", 180, 10, 2, 0, 0, "transcribed-surface+live-backend");
      ("app-server/src/application_network.rs", 160, 6, 4, 0, 0, "transcribed-surface+live-backend");
      ("app-server/src/application_network_tests.rs", 282, 4, 0, 4, 0, "test-body-registered");
      ("app-server/src/attestation.rs", 220, 7, 1, 2, 0, "transcribed-surface+live-backend");
      ("app-server/src/auth_mode.rs", 21, 1, 1, 0, 0, "transcribed-surface+live-backend");
      ("app-server/src/bespoke_event_handling.rs", 4139, 60, 2, 26, 0, "transcribed-surface+live-backend");
      ("app-server/src/bin/exec_server.rs", 42, 1, 0, 0, 0, "transcribed-surface+live-backend");
      ("app-server/src/bin/notify_capture.rs", 44, 1, 0, 0, 0, "transcribed-surface+live-backend");
      ("app-server/src/bin/test_notify_capture.rs", 23, 1, 0, 0, 0, "transcribed-surface+live-backend");
      ("app-server/src/code_mode_host.rs", 83, 3, 0, 0, 2, "transcribed-surface+live-backend");
      ("app-server/src/code_mode_host_tests.rs", 74, 5, 0, 5, 0, "test-body-registered");
      ("app-server/src/codex_home_metrics.rs", 115, 2, 1, 0, 0, "transcribed-surface+live-backend");
      ("app-server/src/command_exec.rs", 1109, 23, 6, 7, 2, "transcribed-surface+live-backend");
      ("app-server/src/config_layer.rs", 66, 3, 3, 0, 0, "transcribed-surface+live-backend");
      ("app-server/src/config_manager.rs", 1230, 56, 44, 0, 5, "transcribed-surface+live-backend");
      ("app-server/src/config_manager_provider_tests.rs", 303, 7, 0, 13, 0, "test-body-registered");
      ("app-server/src/config_manager_service.rs", 1148, 38, 8, 0, 2, "transcribed-surface+live-backend");
      ("app-server/src/config_manager_service_credential_edits.rs", 296, 9, 4, 0, 1, "transcribed-surface+live-backend");
      ("app-server/src/config_manager_service_model_providers.rs", 294, 9, 8, 0, 0, "transcribed-surface+live-backend");
      ("app-server/src/config_manager_service_provider_setup.rs", 87, 1, 1, 0, 0, "transcribed-surface+live-backend");
      ("app-server/src/config_manager_service_provider_write.rs", 291, 6, 1, 0, 0, "transcribed-surface+live-backend");
      ("app-server/src/config_manager_service_tests.rs", 3889, 60, 0, 61, 0, "test-body-registered");
      ("app-server/src/connection_cleanup.rs", 49, 6, 5, 0, 1, "transcribed-surface+live-backend");
      ("app-server/src/connection_rpc_gate.rs", 249, 14, 5, 6, 1, "transcribed-surface+live-backend");
      ("app-server/src/daemon_thread_recovery.rs", 50, 2, 2, 0, 0, "transcribed-surface+live-backend");
      ("app-server/src/dynamic_tools.rs", 108, 3, 1, 0, 0, "transcribed-surface+live-backend");
      ("app-server/src/effective_plugin_change.rs", 228, 5, 2, 0, 0, "transcribed-surface+live-backend");
      ("app-server/src/effective_plugin_change_tests.rs", 77, 3, 0, 3, 0, "test-body-registered");
      ("app-server/src/error_code.rs", 38, 6, 5, 0, 0, "transcribed-surface+live-backend");
      ("app-server/src/extensions.rs", 647, 12, 3, 6, 1, "transcribed-surface+live-backend");
      ("app-server/src/extensions/audio_transcripts.rs", 100, 2, 0, 0, 1, "transcribed-surface+live-backend");
      ("app-server/src/external_agent_migration/mod.rs", 6, 0, 0, 0, 0, "transcribed-surface+live-backend");
      ("app-server/src/external_agent_migration/processor.rs", 795, 19, 5, 0, 2, "transcribed-surface+live-backend");
      ("app-server/src/external_agent_migration/processor_tests.rs", 40, 2, 0, 1, 0, "test-body-registered");
      ("app-server/src/external_agent_migration/protocol.rs", 366, 15, 6, 0, 0, "transcribed-surface+live-backend");
      ("app-server/src/external_agent_migration/session_importer.rs", 645, 7, 2, 0, 1, "transcribed-surface+live-backend");
      ("app-server/src/external_auth.rs", 98, 4, 1, 0, 1, "transcribed-surface+live-backend");
      ("app-server/src/filters.rs", 158, 7, 2, 5, 0, "transcribed-surface+live-backend");
      ("app-server/src/fs_watch.rs", 377, 11, 4, 4, 1, "transcribed-surface+live-backend");
      ("app-server/src/fuzzy_file_search.rs", 286, 10, 3, 0, 1, "transcribed-surface+live-backend");
      ("app-server/src/fuzzy_file_search_tests.rs", 55, 1, 0, 1, 0, "test-body-registered");
      ("app-server/src/gateway_oauth_notifications.rs", 104, 3, 3, 0, 0, "transcribed-surface+live-backend");
      ("app-server/src/image_url.rs", 8, 1, 1, 0, 0, "transcribed-surface+live-backend");
      ("app-server/src/in_process.rs", 1662, 33, 14, 13, 5, "transcribed-surface+live-backend");
      ("app-server/src/in_process_bootstrap.rs", 185, 7, 7, 0, 1, "transcribed-surface+live-backend");
      ("app-server/src/in_process_bootstrap_tests.rs", 234, 4, 0, 2, 0, "test-body-registered");
      ("app-server/src/in_process_storage.rs", 157, 4, 2, 0, 1, "transcribed-surface+live-backend");
      ("app-server/src/in_process_storage_tests.rs", 98, 4, 0, 3, 0, "test-body-registered");
      ("app-server/src/lib.rs", 1593, 26, 2, 0, 3, "transcribed-surface+live-backend");
      ("app-server/src/lib_tests.rs", 83, 4, 0, 4, 0, "test-body-registered");
      ("app-server/src/log_write_warning.rs", 69, 3, 2, 0, 1, "transcribed-surface+live-backend");
      ("app-server/src/log_write_warning_tests.rs", 171, 3, 0, 3, 0, "test-body-registered");
      ("app-server/src/main.rs", 187, 3, 0, 0, 0, "integrator-entry");
      ("app-server/src/main_tests.rs", 85, 3, 0, 3, 0, "test-body-registered");
      ("app-server/src/managed_daemon.rs", 26, 1, 1, 0, 0, "transcribed-surface+live-backend");
      ("app-server/src/mcp_refresh.rs", 670, 16, 2, 8, 0, "transcribed-surface+live-backend");
      ("app-server/src/message_processor.rs", 2238, 40, 29, 0, 5, "transcribed-surface+live-backend");
      ("app-server/src/message_processor_gateway_oauth_tests.rs", 395, 5, 0, 6, 0, "test-body-registered");
      ("app-server/src/message_processor_initialize_tests.rs", 335, 4, 0, 11, 0, "test-body-registered");
      ("app-server/src/message_processor_thread_lifecycle_tests.rs", 838, 4, 0, 7, 0, "test-body-registered");
      ("app-server/src/message_processor_tracing_tests.rs", 751, 25, 3, 2, 0, "test-body-registered");
      ("app-server/src/message_processor_workspace_routing_tests.rs", 157, 1, 0, 3, 0, "test-body-registered");
      ("app-server/src/model_catalog.rs", 196, 8, 8, 0, 1, "transcribed-surface+live-backend");
      ("app-server/src/models.rs", 69, 3, 1, 0, 0, "transcribed-surface+live-backend");
      ("app-server/src/models_refresh_worker.rs", 73, 4, 2, 0, 1, "transcribed-surface+live-backend");
      ("app-server/src/models_refresh_worker_tests.rs", 455, 12, 0, 4, 0, "test-body-registered");
      ("app-server/src/notification_media.rs", 228, 2, 1, 0, 0, "transcribed-surface+live-backend");
      ("app-server/src/otel_config.rs", 99, 4, 2, 0, 0, "transcribed-surface+live-backend");
      ("app-server/src/otel_reloader.rs", 132, 2, 2, 0, 0, "transcribed-surface+live-backend");
      ("app-server/src/outgoing_message.rs", 2087, 80, 44, 21, 6, "transcribed-surface+live-backend");
      ("app-server/src/plugin_config_reload.rs", 37, 3, 3, 0, 1, "transcribed-surface+live-backend");
      ("app-server/src/plugin_mcp_launch.rs", 140, 5, 1, 0, 1, "transcribed-surface+live-backend");
      ("app-server/src/plugin_mcp_launch_tests.rs", 97, 4, 0, 3, 0, "test-body-registered");
      ("app-server/src/request_processors.rs", 766, 8, 2, 0, 0, "transcribed-surface+live-backend");
      ("app-server/src/request_processors/account_processor.rs", 1870, 64, 14, 3, 2, "transcribed-surface+live-backend");
      ("app-server/src/request_processors/account_processor/account_switching_policy.rs", 77, 3, 2, 0, 0, "transcribed-surface+live-backend");
      ("app-server/src/request_processors/account_processor/account_switching_policy_tests.rs", 113, 4, 0, 3, 0, "test-body-registered");
      ("app-server/src/request_processors/account_processor/backend_client.rs", 43, 2, 2, 0, 0, "transcribed-surface+live-backend");
      ("app-server/src/request_processors/account_processor/bedrock_gov_cloud.rs", 107, 1, 1, 0, 0, "transcribed-surface+live-backend");
      ("app-server/src/request_processors/account_processor/bedrock_setup.rs", 155, 3, 2, 0, 0, "transcribed-surface+live-backend");
      ("app-server/src/request_processors/account_processor/enterprise_login.rs", 315, 7, 4, 0, 4, "transcribed-surface+live-backend");
      ("app-server/src/request_processors/account_processor/gateway_oauth.rs", 424, 16, 6, 0, 1, "transcribed-surface+live-backend");
      ("app-server/src/request_processors/account_processor/gcp_setup.rs", 203, 7, 1, 0, 0, "transcribed-surface+live-backend");
      ("app-server/src/request_processors/account_processor/organization_messages.rs", 215, 5, 2, 0, 0, "transcribed-surface+live-backend");
      ("app-server/src/request_processors/account_processor/rate_limit_resets.rs", 169, 6, 2, 0, 0, "transcribed-surface+live-backend");
      ("app-server/src/request_processors/account_processor/security_setup.rs", 115, 1, 1, 0, 0, "transcribed-surface+live-backend");
      ("app-server/src/request_processors/account_processor/usage.rs", 61, 2, 2, 0, 0, "transcribed-surface+live-backend");
      ("app-server/src/request_processors/account_processor/voice_settings.rs", 84, 3, 2, 0, 0, "transcribed-surface+live-backend");
      ("app-server/src/request_processors/account_processor/workspace_routing.rs", 700, 8, 4, 0, 6, "transcribed-surface+live-backend");
      ("app-server/src/request_processors/account_processor/workspace_routing_tests.rs", 477, 11, 0, 29, 0, "test-body-registered");
      ("app-server/src/request_processors/account_processor/workspace_switching.rs", 493, 13, 3, 0, 0, "transcribed-surface+live-backend");
      ("app-server/src/request_processors/apps_processor.rs", 497, 14, 3, 0, 1, "transcribed-surface+live-backend");
      ("app-server/src/request_processors/apps_processor/installed.rs", 299, 3, 1, 0, 0, "transcribed-surface+live-backend");
      ("app-server/src/request_processors/apps_processor/installed_tests.rs", 149, 3, 0, 2, 0, "test-body-registered");
      ("app-server/src/request_processors/apps_processor/read.rs", 108, 2, 1, 0, 0, "transcribed-surface+live-backend");
      ("app-server/src/request_processors/bedrock_auth.rs", 105, 2, 2, 0, 1, "transcribed-surface+live-backend");
      ("app-server/src/request_processors/catalog_processor.rs", 845, 26, 11, 0, 1, "transcribed-surface+live-backend");
      ("app-server/src/request_processors/command_exec_processor.rs", 415, 9, 6, 0, 1, "transcribed-surface+live-backend");
      ("app-server/src/request_processors/config_errors.rs", 53, 3, 2, 0, 0, "transcribed-surface+live-backend");
      ("app-server/src/request_processors/config_processor.rs", 1660, 50, 15, 11, 2, "transcribed-surface+live-backend");
      ("app-server/src/request_processors/config_reload_tests.rs", 337, 3, 0, 5, 0, "test-body-registered");
      ("app-server/src/request_processors/daemon_continuation.rs", 145, 1, 1, 0, 0, "transcribed-surface+live-backend");
      ("app-server/src/request_processors/daemon_snapshot.rs", 57, 1, 1, 0, 0, "transcribed-surface+live-backend");
      ("app-server/src/request_processors/diagnostics.rs", 23, 1, 1, 0, 0, "transcribed-surface+live-backend");
      ("app-server/src/request_processors/environment_processor.rs", 101, 4, 4, 0, 1, "transcribed-surface+live-backend");
      ("app-server/src/request_processors/feedback_doctor_report.rs", 259, 7, 1, 2, 1, "transcribed-surface+live-backend");
      ("app-server/src/request_processors/feedback_log_snapshot_tests.rs", 198, 2, 0, 2, 0, "test-body-registered");
      ("app-server/src/request_processors/feedback_processor.rs", 1118, 30, 3, 14, 1, "transcribed-surface+live-backend");
      ("app-server/src/request_processors/feedback_processor/model_request_share.rs", 263, 6, 2, 0, 1, "transcribed-surface+live-backend");
      ("app-server/src/request_processors/feedback_rollout_attachment.rs", 197, 2, 1, 0, 0, "transcribed-surface+live-backend");
      ("app-server/src/request_processors/feedback_rollout_attachment_tests.rs", 177, 3, 0, 3, 0, "test-body-registered");
      ("app-server/src/request_processors/feedback_rollout_history.rs", 184, 3, 2, 0, 1, "transcribed-surface+live-backend");
      ("app-server/src/request_processors/feedback_rollout_history_tests.rs", 165, 3, 0, 2, 0, "test-body-registered");
      ("app-server/src/request_processors/feedback_thread_index.rs", 93, 2, 2, 0, 2, "transcribed-surface+live-backend");
      ("app-server/src/request_processors/feedback_thread_index_tests.rs", 81, 3, 0, 2, 0, "test-body-registered");
      ("app-server/src/request_processors/fs_processor.rs", 231, 14, 12, 0, 1, "transcribed-surface+live-backend");
      ("app-server/src/request_processors/fs_processor/unique_directory.rs", 256, 9, 1, 0, 0, "transcribed-surface+live-backend");
      ("app-server/src/request_processors/fs_processor/unique_directory_tests.rs", 21, 1, 0, 1, 0, "test-body-registered");
      ("app-server/src/request_processors/git_processor.rs", 36, 3, 2, 0, 1, "transcribed-surface+live-backend");
      ("app-server/src/request_processors/initialize_processor.rs", 240, 3, 3, 0, 1, "transcribed-surface+live-backend");
      ("app-server/src/request_processors/marketplace_processor.rs", 145, 8, 4, 0, 1, "transcribed-surface+live-backend");
      ("app-server/src/request_processors/mcp_event_stream.rs", 335, 9, 5, 0, 1, "transcribed-surface+live-backend");
      ("app-server/src/request_processors/mcp_processor.rs", 957, 19, 7, 0, 2, "transcribed-surface+live-backend");
      ("app-server/src/request_processors/memory_status.rs", 59, 1, 1, 0, 0, "transcribed-surface+live-backend");
      ("app-server/src/request_processors/persisted_resume_settings.rs", 159, 5, 2, 0, 1, "transcribed-surface+live-backend");
      ("app-server/src/request_processors/persisted_resume_settings_tests.rs", 266, 8, 0, 5, 0, "test-body-registered");
      ("app-server/src/request_processors/plugins.rs", 2681, 72, 13, 0, 1, "transcribed-surface+live-backend");
      ("app-server/src/request_processors/plugins/local.rs", 82, 2, 2, 0, 0, "transcribed-surface+live-backend");
      ("app-server/src/request_processors/plugins/reconcile.rs", 114, 1, 1, 0, 0, "transcribed-surface+live-backend");
      ("app-server/src/request_processors/plugins/search.rs", 354, 6, 1, 0, 0, "transcribed-surface+live-backend");
      ("app-server/src/request_processors/process_exec_processor.rs", 765, 20, 6, 0, 1, "transcribed-surface+live-backend");
      ("app-server/src/request_processors/process_exec_processor_tests.rs", 234, 6, 0, 4, 0, "test-body-registered");
      ("app-server/src/request_processors/projects.rs", 397, 18, 8, 0, 1, "transcribed-surface+live-backend");
      ("app-server/src/request_processors/realtime_history.rs", 38, 1, 1, 0, 0, "transcribed-surface+live-backend");
      ("app-server/src/request_processors/remote_control_processor.rs", 239, 16, 8, 0, 1, "transcribed-surface+live-backend");
      ("app-server/src/request_processors/remote_control_processor/remote_control_processor_tests.rs", 135, 8, 0, 8, 0, "test-body-registered");
      ("app-server/src/request_processors/request_errors.rs", 9, 1, 1, 0, 0, "transcribed-surface+live-backend");
      ("app-server/src/request_processors/rollout.rs", 24, 1, 1, 0, 0, "transcribed-surface+live-backend");
      ("app-server/src/request_processors/search.rs", 136, 5, 5, 0, 1, "transcribed-surface+live-backend");
      ("app-server/src/request_processors/thread_attachments.rs", 295, 10, 4, 0, 0, "transcribed-surface+live-backend");
      ("app-server/src/request_processors/thread_delete.rs", 379, 10, 1, 0, 0, "transcribed-surface+live-backend");
      ("app-server/src/request_processors/thread_enrichment.rs", 105, 2, 1, 0, 0, "transcribed-surface+live-backend");
      ("app-server/src/request_processors/thread_fork_goal.rs", 28, 1, 1, 0, 0, "transcribed-surface+live-backend");
      ("app-server/src/request_processors/thread_goal_processor.rs", 559, 20, 10, 0, 1, "transcribed-surface+live-backend");
      ("app-server/src/request_processors/thread_goal_user_context.rs", 51, 1, 1, 0, 0, "transcribed-surface+live-backend");
      ("app-server/src/request_processors/thread_input.rs", 37, 2, 2, 0, 0, "transcribed-surface+live-backend");
      ("app-server/src/request_processors/thread_lifecycle.rs", 1677, 27, 13, 0, 3, "transcribed-surface+live-backend");
      ("app-server/src/request_processors/thread_list_state.rs", 125, 7, 5, 0, 2, "transcribed-surface+live-backend");
      ("app-server/src/request_processors/thread_list_state_tests.rs", 32, 1, 0, 1, 0, "test-body-registered");
      ("app-server/src/request_processors/thread_listener_shutdown_tests.rs", 950, 8, 1, 8, 0, "test-body-registered");
      ("app-server/src/request_processors/thread_memory.rs", 30, 1, 1, 0, 0, "transcribed-surface+live-backend");
      ("app-server/src/request_processors/thread_processor.rs", 7333, 167, 57, 0, 4, "transcribed-surface+live-backend");
      ("app-server/src/request_processors/thread_processor/resume_permit.rs", 76, 7, 7, 0, 1, "transcribed-surface+live-backend");
      ("app-server/src/request_processors/thread_processor/workspace_switching.rs", 34, 1, 1, 0, 0, "transcribed-surface+live-backend");
      ("app-server/src/request_processors/thread_processor_tests.rs", 1823, 50, 1, 44, 0, "test-body-registered");
      ("app-server/src/request_processors/thread_queue_processor.rs", 388, 13, 8, 0, 1, "transcribed-surface+live-backend");
      ("app-server/src/request_processors/thread_read_state.rs", 202, 7, 4, 0, 0, "transcribed-surface+live-backend");
      ("app-server/src/request_processors/thread_replay_tests.rs", 174, 2, 0, 1, 0, "test-body-registered");
      ("app-server/src/request_processors/thread_resume_account.rs", 46, 1, 1, 0, 0, "transcribed-surface+live-backend");
      ("app-server/src/request_processors/thread_resume_redaction.rs", 279, 7, 3, 2, 0, "transcribed-surface+live-backend");
      ("app-server/src/request_processors/thread_sections.rs", 237, 10, 4, 0, 0, "transcribed-surface+live-backend");
      ("app-server/src/request_processors/thread_summary.rs", 101, 6, 6, 0, 0, "transcribed-surface+live-backend");
      ("app-server/src/request_processors/token_usage_replay.rs", 221, 9, 2, 4, 0, "transcribed-surface+live-backend");
      ("app-server/src/request_processors/turn_interrupt_tests.rs", 323, 4, 0, 5, 0, "test-body-registered");
      ("app-server/src/request_processors/turn_processor.rs", 1910, 49, 21, 0, 1, "transcribed-surface+live-backend");
      ("app-server/src/request_processors/windows_sandbox_processor.rs", 427, 13, 3, 5, 1, "transcribed-surface+live-backend");
      ("app-server/src/request_processors/windows_sandbox_setup_config_tests.rs", 42, 2, 0, 2, 0, "test-body-registered");
      ("app-server/src/request_serialization.rs", 959, 20, 6, 9, 4, "transcribed-surface+live-backend");
      ("app-server/src/server_request_error.rs", 42, 3, 1, 2, 0, "transcribed-surface+live-backend");
      ("app-server/src/skills_watcher.rs", 172, 5, 4, 0, 1, "transcribed-surface+live-backend");
      ("app-server/src/startup_config.rs", 313, 7, 2, 0, 1, "transcribed-surface+live-backend");
      ("app-server/src/startup_config/oauth.rs", 261, 8, 1, 0, 0, "transcribed-surface+live-backend");
      ("app-server/src/startup_config/oauth_tests.rs", 98, 3, 0, 1, 0, "test-body-registered");
      ("app-server/src/startup_error.rs", 42, 5, 5, 0, 1, "transcribed-surface+live-backend");
      ("app-server/src/startup_warnings.rs", 39, 2, 2, 0, 1, "transcribed-surface+live-backend");
      ("app-server/src/stderr_logging_tests.rs", 124, 1, 0, 3, 0, "test-body-registered");
      ("app-server/src/thread_image_references.rs", 333, 14, 5, 0, 0, "transcribed-surface+live-backend");
      ("app-server/src/thread_sample.rs", 561, 5, 1, 0, 3, "transcribed-surface+live-backend");
      ("app-server/src/thread_sample_cancel_context_tests.rs", 56, 1, 0, 1, 0, "test-body-registered");
      ("app-server/src/thread_state.rs", 1101, 53, 41, 3, 10, "transcribed-surface+live-backend");
      ("app-server/src/thread_status.rs", 897, 52, 18, 14, 2, "transcribed-surface+live-backend");
      ("app-server/src/transport.rs", 268, 10, 7, 0, 4, "transcribed-surface+live-backend");
      ("app-server/src/transport_tests.rs", 662, 15, 1, 17, 0, "test-body-registered");
      ("app-server/src/turn_admission.rs", 136, 9, 4, 0, 3, "transcribed-surface+live-backend");
      ("app-server/src/turn_admission_tests.rs", 72, 2, 0, 2, 0, "test-body-registered");
      ("app-server/src/turn_cost_worker.rs", 565, 15, 4, 0, 2, "transcribed-surface+live-backend");
      ("app-server/src/turn_cost_worker_chatgpt.rs", 85, 1, 1, 0, 0, "transcribed-surface+live-backend");
      ("app-server/src/turn_cost_worker_chatgpt_tests.rs", 73, 1, 0, 9, 0, "test-body-registered");
      ("app-server/src/turn_cost_worker_runtime_auth_tests.rs", 124, 1, 0, 3, 0, "test-body-registered");
      ("app-server/src/turn_cost_worker_tests.rs", 519, 13, 0, 13, 0, "test-body-registered");
      ("app-server/src/turn_metadata.rs", 161, 5, 0, 0, 1, "transcribed-surface+live-backend");
      ("app-server/src/turn_metadata/cache_tests.rs", 212, 3, 0, 3, 0, "test-body-registered");
      ("app-server/src/turn_metadata/reader.rs", 188, 4, 3, 0, 0, "transcribed-surface+live-backend");
      ("app-server/src/turn_metadata/schema.rs", 20, 0, 0, 0, 0, "transcribed-surface+live-backend");
      ("app-server/src/turn_metadata/worker.rs", 244, 3, 2, 0, 1, "transcribed-surface+live-backend");
      ("app-server/src/user_verification.rs", 279, 6, 3, 0, 3, "transcribed-surface+live-backend");
      ("app-server/src/user_verification_activation_tests.rs", 127, 1, 0, 1, 0, "test-body-registered");
      ("app-server/src/user_verification_adapter.rs", 130, 5, 5, 0, 0, "transcribed-surface+live-backend");
      ("app-server/src/user_verification_adapter_tests.rs", 33, 1, 0, 1, 0, "test-body-registered");
      ("app-server/src/user_verification_auth.rs", 72, 5, 5, 0, 1, "transcribed-surface+live-backend");
      ("app-server/src/user_verification_cancel_context_tests.rs", 127, 2, 0, 2, 0, "test-body-registered");
      ("app-server/src/user_verification_cancel_tests.rs", 172, 5, 0, 4, 0, "test-body-registered");
      ("app-server/src/user_verification_connection_tests.rs", 182, 4, 0, 2, 0, "test-body-registered");
      ("app-server/src/user_verification_ownership_tests.rs", 312, 11, 0, 7, 0, "test-body-registered");
      ("app-server/src/user_verification_response.rs", 63, 1, 1, 0, 0, "transcribed-surface+live-backend");
      ("app-server/src/user_verification_response_tests.rs", 100, 4, 0, 4, 0, "test-body-registered");
      ("app-server/src/user_verification_rpc_tests.rs", 228, 8, 0, 8, 0, "test-body-registered");
      ("app-server/src/user_verification_test_support.rs", 287, 11, 7, 0, 2, "transcribed-surface+live-backend");
      ("app-server/src/user_verification_tests.rs", 197, 8, 0, 4, 0, "test-body-registered");
      ("app-server/src/voice_backend.rs", 143, 6, 2, 0, 0, "transcribed-surface+live-backend");
      ("app-server/src/voice_backend_tests.rs", 177, 8, 0, 8, 0, "test-body-registered");
      ("app-server-protocol/schema_generator.rs", 17, 1, 0, 1, 0, "wire-surface-transcribed");
      ("app-server-protocol/src/experimental_api.rs", 195, 12, 2, 5, 2, "wire-surface-transcribed");
      ("app-server-protocol/src/export.rs", 3142, 116, 8, 9, 2, "wire-surface-transcribed");
      ("app-server-protocol/src/export_user_verification.rs", 57, 2, 2, 0, 0, "wire-surface-transcribed");
      ("app-server-protocol/src/export_user_verification_tests.rs", 39, 2, 0, 2, 0, "test-body-registered");
      ("app-server-protocol/src/lib.rs", 77, 0, 0, 0, 0, "wire-surface-transcribed");
      ("app-server-protocol/src/lib_tests.rs", 8, 0, 0, 0, 0, "test-body-registered");
      ("app-server-protocol/src/precomputed_exports.rs", 214, 15, 7, 0, 2, "wire-surface-transcribed");
      ("app-server-protocol/src/precomputed_exports_tests.rs", 69, 2, 0, 2, 0, "test-body-registered");
      ("app-server-protocol/src/protocol/common.rs", 4864, 99, 26, 63, 23, "wire-surface-transcribed");
      ("app-server-protocol/src/protocol/common_tests.rs", 149, 5, 0, 5, 0, "test-body-registered");
      ("app-server-protocol/src/protocol/event_mapping.rs", 761, 10, 1, 6, 0, "wire-surface-transcribed");
      ("app-server-protocol/src/protocol/item_builders.rs", 471, 17, 15, 0, 1, "wire-surface-transcribed");
      ("app-server-protocol/src/protocol/item_builders_tests.rs", 223, 4, 0, 4, 0, "test-body-registered");
      ("app-server-protocol/src/protocol/live_thread_projection.rs", 455, 23, 13, 0, 2, "wire-surface-transcribed");
      ("app-server-protocol/src/protocol/live_thread_projection_tests.rs", 504, 17, 0, 10, 0, "test-body-registered");
      ("app-server-protocol/src/protocol/mappers.rs", 24, 1, 0, 0, 0, "wire-surface-transcribed");
      ("app-server-protocol/src/protocol/mod.rs", 14, 0, 0, 0, 0, "wire-surface-transcribed");
      ("app-server-protocol/src/protocol/serde_helpers.rs", 40, 4, 4, 0, 0, "wire-surface-transcribed");
      ("app-server-protocol/src/protocol/thread_history.rs", 1974, 101, 20, 0, 5, "wire-surface-transcribed");
      ("app-server-protocol/src/protocol/thread_history_projection.rs", 108, 1, 1, 0, 0, "wire-surface-transcribed");
      ("app-server-protocol/src/protocol/thread_history_projection_tests.rs", 367, 9, 0, 7, 0, "test-body-registered");
      ("app-server-protocol/src/protocol/thread_history_tests.rs", 3358, 61, 0, 57, 0, "test-body-registered");
      ("app-server-protocol/src/protocol/turn_items_view.rs", 93, 2, 2, 0, 0, "wire-surface-transcribed");
      ("app-server-protocol/src/protocol/v1.rs", 251, 0, 0, 0, 22, "wire-surface-transcribed");
      ("app-server-protocol/src/protocol/v2/account.rs", 1085, 11, 0, 0, 76, "wire-surface-transcribed");
      ("app-server-protocol/src/protocol/v2/application.rs", 35, 0, 0, 0, 3, "wire-surface-transcribed");
      ("app-server-protocol/src/protocol/v2/apps.rs", 271, 3, 1, 0, 16, "wire-surface-transcribed");
      ("app-server-protocol/src/protocol/v2/attestation.rs", 19, 0, 0, 0, 2, "wire-surface-transcribed");
      ("app-server-protocol/src/protocol/v2/bedrock.rs", 91, 0, 0, 0, 9, "wire-surface-transcribed");
      ("app-server-protocol/src/protocol/v2/browser_use_config.rs", 25, 0, 0, 0, 2, "wire-surface-transcribed");
      ("app-server-protocol/src/protocol/v2/collaboration_mode.rs", 45, 1, 0, 0, 3, "wire-surface-transcribed");
      ("app-server-protocol/src/protocol/v2/command_exec.rs", 213, 0, 0, 0, 11, "wire-surface-transcribed");
      ("app-server-protocol/src/protocol/v2/computer_use_config.rs", 40, 0, 0, 0, 4, "wire-surface-transcribed");
      ("app-server-protocol/src/protocol/v2/config.rs", 1321, 4, 2, 0, 90, "wire-surface-transcribed");
      ("app-server-protocol/src/protocol/v2/config_tests.rs", 40, 2, 0, 2, 0, "test-body-registered");
      ("app-server-protocol/src/protocol/v2/diagnostics.rs", 37, 0, 0, 0, 4, "wire-surface-transcribed");
      ("app-server-protocol/src/protocol/v2/environment.rs", 150, 1, 0, 0, 11, "wire-surface-transcribed");
      ("app-server-protocol/src/protocol/v2/experimental_feature.rs", 112, 0, 0, 0, 7, "wire-surface-transcribed");
      ("app-server-protocol/src/protocol/v2/feedback.rs", 82, 0, 0, 0, 6, "wire-surface-transcribed");
      ("app-server-protocol/src/protocol/v2/fs.rs", 260, 2, 0, 0, 23, "wire-surface-transcribed");
      ("app-server-protocol/src/protocol/v2/gcp.rs", 27, 0, 0, 0, 2, "wire-surface-transcribed");
      ("app-server-protocol/src/protocol/v2/hook.rs", 158, 3, 0, 0, 12, "wire-surface-transcribed");
      ("app-server-protocol/src/protocol/v2/item.rs", 2135, 44, 11, 0, 66, "wire-surface-transcribed");
      ("app-server-protocol/src/protocol/v2/mcp.rs", 969, 10, 1, 0, 55, "wire-surface-transcribed");
      ("app-server-protocol/src/protocol/v2/memory.rs", 40, 0, 0, 0, 4, "wire-surface-transcribed");
      ("app-server-protocol/src/protocol/v2/mod.rs", 97, 0, 0, 0, 0, "wire-surface-transcribed");
      ("app-server-protocol/src/protocol/v2/model.rs", 270, 5, 1, 0, 18, "wire-surface-transcribed");
      ("app-server-protocol/src/protocol/v2/model_provider.rs", 258, 3, 0, 0, 14, "wire-surface-transcribed");
      ("app-server-protocol/src/protocol/v2/model_provider_error.rs", 70, 2, 1, 0, 1, "wire-surface-transcribed");
      ("app-server-protocol/src/protocol/v2/model_provider_error_tests.rs", 53, 1, 0, 1, 0, "test-body-registered");
      ("app-server-protocol/src/protocol/v2/notification.rs", 77, 0, 0, 0, 7, "wire-surface-transcribed");
      ("app-server-protocol/src/protocol/v2/permissions.rs", 894, 31, 7, 0, 23, "wire-surface-transcribed");
      ("app-server-protocol/src/protocol/v2/plugin.rs", 1063, 5, 0, 0, 81, "wire-surface-transcribed");
      ("app-server-protocol/src/protocol/v2/plugin_search.rs", 47, 0, 0, 0, 4, "wire-surface-transcribed");
      ("app-server-protocol/src/protocol/v2/process.rs", 208, 0, 0, 0, 12, "wire-surface-transcribed");
      ("app-server-protocol/src/protocol/v2/project.rs", 195, 0, 0, 0, 20, "wire-surface-transcribed");
      ("app-server-protocol/src/protocol/v2/realtime.rs", 612, 5, 1, 0, 35, "wire-surface-transcribed");
      ("app-server-protocol/src/protocol/v2/realtime_history.rs", 84, 0, 0, 0, 5, "wire-surface-transcribed");
      ("app-server-protocol/src/protocol/v2/remote_control.rs", 204, 2, 0, 0, 17, "wire-surface-transcribed");
      ("app-server-protocol/src/protocol/v2/remote_control_tests.rs", 50, 3, 0, 3, 0, "test-body-registered");
      ("app-server-protocol/src/protocol/v2/review.rs", 62, 0, 0, 0, 4, "wire-surface-transcribed");
      ("app-server-protocol/src/protocol/v2/rollout.rs", 13, 0, 0, 0, 1, "wire-surface-transcribed");
      ("app-server-protocol/src/protocol/v2/shared.rs", 387, 15, 4, 0, 5, "wire-surface-transcribed");
      ("app-server-protocol/src/protocol/v2/tests.rs", 6050, 170, 0, 167, 0, "test-body-registered");
      ("app-server-protocol/src/protocol/v2/thread.rs", 2598, 15, 5, 0, 159, "wire-surface-transcribed");
      ("app-server-protocol/src/protocol/v2/thread_attachment.rs", 142, 0, 0, 0, 13, "wire-surface-transcribed");
      ("app-server-protocol/src/protocol/v2/thread_data.rs", 541, 17, 1, 0, 13, "wire-surface-transcribed");
      ("app-server-protocol/src/protocol/v2/thread_list.rs", 163, 2, 0, 0, 8, "wire-surface-transcribed");
      ("app-server-protocol/src/protocol/v2/thread_prediction.rs", 35, 0, 0, 0, 4, "wire-surface-transcribed");
      ("app-server-protocol/src/protocol/v2/thread_sample.rs", 81, 0, 0, 0, 5, "wire-surface-transcribed");
      ("app-server-protocol/src/protocol/v2/thread_usage.rs", 34, 0, 0, 0, 2, "wire-surface-transcribed");
      ("app-server-protocol/src/protocol/v2/turn.rs", 694, 14, 5, 0, 27, "wire-surface-transcribed");
      ("app-server-protocol/src/protocol/v2/turn_metadata.rs", 559, 0, 0, 0, 34, "wire-surface-transcribed");
      ("app-server-protocol/src/protocol/v2/user_verification.rs", 185, 1, 0, 0, 18, "wire-surface-transcribed");
      ("app-server-protocol/src/protocol/v2/user_verification_tests.rs", 90, 4, 0, 4, 0, "test-body-registered");
      ("app-server-protocol/src/protocol/v2/windows_sandbox.rs", 72, 0, 0, 0, 8, "wire-surface-transcribed");
      ("app-server-protocol/src/protocol/voice_backend_contract_tests.rs", 57, 2, 0, 2, 0, "test-body-registered");
      ("app-server-protocol/src/rpc.rs", 88, 1, 0, 0, 7, "wire-surface-transcribed");
      ("app-server-protocol/src/schema_fixtures.rs", 467, 21, 7, 2, 1, "wire-surface-transcribed");
      ("app-server-protocol/src/schema_fixtures_tests.rs", 254, 11, 0, 6, 0, "test-body-registered");
      ("app-server-protocol/src/turn_metadata_extractors/activity.rs", 71, 1, 1, 0, 0, "wire-surface-transcribed");
      ("app-server-protocol/src/turn_metadata_extractors/activity_tests.rs", 57, 3, 0, 3, 0, "test-body-registered");
      ("app-server-protocol/src/turn_metadata_extractors/agents.rs", 114, 2, 1, 0, 0, "wire-surface-transcribed");
      ("app-server-protocol/src/turn_metadata_extractors/agents_tests.rs", 91, 4, 0, 4, 0, "test-body-registered");
      ("app-server-protocol/src/turn_metadata_extractors/attachments.rs", 55, 1, 1, 0, 0, "wire-surface-transcribed");
      ("app-server-protocol/src/turn_metadata_extractors/attachments_tests.rs", 39, 1, 0, 1, 0, "test-body-registered");
      ("app-server-protocol/src/turn_metadata_extractors/extraction_tests.rs", 80, 4, 0, 4, 0, "test-body-registered");
      ("app-server-protocol/src/turn_metadata_extractors/file_edits.rs", 107, 2, 2, 0, 1, "wire-surface-transcribed");
      ("app-server-protocol/src/turn_metadata_extractors/images.rs", 36, 1, 1, 0, 0, "wire-surface-transcribed");
      ("app-server-protocol/src/turn_metadata_extractors/images_tests.rs", 33, 1, 0, 1, 0, "test-body-registered");
      ("app-server-protocol/src/turn_metadata_extractors/mcp.rs", 372, 10, 4, 0, 2, "wire-surface-transcribed");
      ("app-server-protocol/src/turn_metadata_extractors/mcp_tests.rs", 807, 27, 0, 23, 0, "test-body-registered");
      ("app-server-protocol/src/turn_metadata_extractors/mod.rs", 50, 1, 1, 0, 0, "wire-surface-transcribed");
      ("app-server-protocol/src/turn_metadata_extractors/native.rs", 139, 3, 2, 0, 0, "wire-surface-transcribed");
      ("app-server-protocol/src/turn_metadata_extractors/pages.rs", 129, 3, 2, 0, 0, "wire-surface-transcribed");
      ("app-server-protocol/src/turn_metadata_extractors/tool_cards.rs", 321, 12, 7, 0, 0, "wire-surface-transcribed");
      ("app-server-protocol/src/turn_metadata_extractors/web_search.rs", 41, 1, 1, 0, 0, "wire-surface-transcribed");
      ("app-server-client/src/cloud.rs", 1037, 56, 46, 0, 10, "transcribed-surface+live-backend");
      ("app-server-client/src/cloud_backend/account_plugins.rs", 110, 5, 5, 0, 1, "transcribed-surface+live-backend");
      ("app-server-client/src/cloud_backend/auth.rs", 335, 13, 9, 0, 1, "transcribed-surface+live-backend");
      ("app-server-client/src/cloud_backend/auth_tests.rs", 110, 2, 1, 1, 0, "test-body-registered");
      ("app-server-client/src/cloud_backend/cloud_project.rs", 48, 2, 1, 0, 0, "transcribed-surface+live-backend");
      ("app-server-client/src/cloud_backend/cloud_project_tests.rs", 41, 2, 0, 2, 0, "test-body-registered");
      ("app-server-client/src/cloud_backend/connection_tests.rs", 2595, 31, 0, 25, 0, "test-body-registered");
      ("app-server-client/src/cloud_backend/events.rs", 204, 3, 3, 0, 0, "transcribed-surface+live-backend");
      ("app-server-client/src/cloud_backend/events_tests.rs", 147, 3, 0, 3, 0, "test-body-registered");
      ("app-server-client/src/cloud_backend/idle.rs", 385, 17, 15, 0, 3, "transcribed-surface+live-backend");
      ("app-server-client/src/cloud_backend/mod.rs", 1805, 36, 2, 0, 1, "transcribed-surface+live-backend");
      ("app-server-client/src/cloud_backend/model_defaults.rs", 85, 1, 1, 0, 0, "transcribed-surface+live-backend");
      ("app-server-client/src/cloud_backend/parked.rs", 515, 20, 15, 0, 1, "transcribed-surface+live-backend");
      ("app-server-client/src/cloud_backend/preview.rs", 150, 5, 3, 0, 0, "transcribed-surface+live-backend");
      ("app-server-client/src/cloud_backend/preview_tests.rs", 478, 7, 1, 5, 0, "test-body-registered");
      ("app-server-client/src/cloud_backend/realtime.rs", 345, 10, 2, 0, 1, "transcribed-surface+live-backend");
      ("app-server-client/src/cloud_backend/realtime_closes.rs", 145, 4, 3, 0, 1, "transcribed-surface+live-backend");
      ("app-server-client/src/cloud_backend/realtime_closes_tests.rs", 183, 4, 0, 3, 0, "test-body-registered");
      ("app-server-client/src/cloud_backend/realtime_tests.rs", 440, 11, 0, 3, 0, "test-body-registered");
      ("app-server-client/src/cloud_backend/request_tests.rs", 261, 10, 0, 9, 0, "test-body-registered");
      ("app-server-client/src/cloud_backend/requests.rs", 593, 12, 6, 0, 3, "transcribed-surface+live-backend");
      ("app-server-client/src/cloud_backend/submission_tests.rs", 215, 2, 1, 1, 0, "test-body-registered");
      ("app-server-client/src/cloud_backend/thread_title.rs", 212, 3, 3, 0, 1, "transcribed-surface+live-backend");
      ("app-server-client/src/cloud_backend/thread_title_tests.rs", 134, 3, 0, 3, 0, "test-body-registered");
      ("app-server-client/src/cloud_backend/visible.rs", 346, 11, 9, 0, 2, "transcribed-surface+live-backend");
      ("app-server-client/src/cloud_tests.rs", 310, 6, 0, 6, 0, "test-body-registered");
      ("app-server-client/src/lib.rs", 2320, 81, 34, 27, 5, "transcribed-surface+live-backend");
      ("app-server-client/src/path.rs", 58, 7, 5, 0, 1, "transcribed-surface+live-backend");
      ("app-server-client/src/remote_addr.rs", 138, 5, 2, 0, 0, "transcribed-surface+live-backend");
      ("app-server-client/src/remote_addr_tests.rs", 106, 9, 0, 9, 0, "test-body-registered");
      ("app-server-client/src/server_request.rs", 68, 5, 3, 0, 1, "transcribed-surface+live-backend");
      ("app-server-client/src/server_request_tests.rs", 105, 2, 0, 2, 0, "test-body-registered");
      ("app-server-client/src/tests/cli_search_tests.rs", 59, 3, 0, 2, 0, "test-body-registered");
      ("app-server-client/src/tests/progress_tests.rs", 168, 4, 0, 2, 0, "test-body-registered");
      ("app-server-client/src/tests/reply_tests.rs", 101, 1, 0, 1, 0, "test-body-registered");
      ("app-server-client/tests/remote_compression.rs", 116, 1, 0, 1, 0, "transcribed-surface+live-backend");
      ("app-server-daemon/src/backend/mod.rs", 65, 3, 3, 0, 2, "transcribed-surface+live-backend");
      ("app-server-daemon/src/backend/pid.rs", 888, 48, 11, 0, 2, "transcribed-surface+live-backend");
      ("app-server-daemon/src/backend/pid_identity.rs", 242, 8, 4, 0, 1, "transcribed-surface+live-backend");
      ("app-server-daemon/src/backend/pid_identity_tests.rs", 89, 5, 0, 5, 0, "test-body-registered");
      ("app-server-daemon/src/backend/pid_start.rs", 373, 2, 1, 0, 0, "transcribed-surface+live-backend");
      ("app-server-daemon/src/backend/pid_tests.rs", 1254, 28, 0, 27, 0, "test-body-registered");
      ("app-server-daemon/src/backend/pid_windows.rs", 119, 4, 4, 0, 0, "transcribed-surface+live-backend");
      ("app-server-daemon/src/backend/stderr_log.rs", 231, 12, 3, 0, 0, "transcribed-surface+live-backend");
      ("app-server-daemon/src/backend/stderr_log_tests.rs", 217, 6, 0, 4, 0, "test-body-registered");
      ("app-server-daemon/src/backend/windows.rs", 327, 14, 11, 0, 2, "transcribed-surface+live-backend");
      ("app-server-daemon/src/backend/windows_tests.rs", 377, 4, 0, 4, 0, "test-body-registered");
      ("app-server-daemon/src/background_command.rs", 92, 1, 1, 0, 0, "transcribed-surface+live-backend");
      ("app-server-daemon/src/client.rs", 207, 11, 6, 2, 1, "transcribed-surface+live-backend");
      ("app-server-daemon/src/diagnostics.rs", 124, 4, 2, 0, 0, "transcribed-surface+live-backend");
      ("app-server-daemon/src/diagnostics_tests.rs", 69, 2, 0, 2, 0, "test-body-registered");
      ("app-server-daemon/src/install_lock.rs", 143, 2, 1, 0, 1, "transcribed-surface+live-backend");
      ("app-server-daemon/src/launch.rs", 102, 6, 5, 0, 0, "transcribed-surface+live-backend");
      ("app-server-daemon/src/lib.rs", 1647, 65, 12, 8, 16, "transcribed-surface+live-backend");
      ("app-server-daemon/src/managed_install.rs", 291, 14, 11, 0, 1, "transcribed-surface+live-backend");
      ("app-server-daemon/src/managed_install_path_tests.rs", 130, 3, 0, 3, 0, "test-body-registered");
      ("app-server-daemon/src/managed_install_tests.rs", 64, 3, 0, 3, 0, "test-body-registered");
      ("app-server-daemon/src/manual_update.rs", 293, 6, 6, 0, 1, "transcribed-surface+live-backend");
      ("app-server-daemon/src/migration.rs", 192, 1, 1, 0, 0, "transcribed-surface+live-backend");
      ("app-server-daemon/src/prepare_install.rs", 635, 7, 2, 0, 1, "transcribed-surface+live-backend");
      ("app-server-daemon/src/prepare_install_tests.rs", 519, 9, 0, 7, 0, "test-body-registered");
      ("app-server-daemon/src/prepare_install_windows.rs", 228, 7, 3, 0, 0, "transcribed-surface+live-backend");
      ("app-server-daemon/src/prepare_install_windows_tests.rs", 68, 2, 0, 2, 0, "test-body-registered");
      ("app-server-daemon/src/release_pruning.rs", 251, 5, 2, 0, 0, "transcribed-surface+live-backend");
      ("app-server-daemon/src/remote_control_client.rs", 835, 29, 4, 8, 0, "transcribed-surface+live-backend");
      ("app-server-daemon/src/settings.rs", 242, 15, 7, 0, 2, "transcribed-surface+live-backend");
      ("app-server-daemon/src/settings_tests.rs", 155, 4, 0, 4, 0, "test-body-registered");
      ("app-server-daemon/src/telemetry.rs", 200, 8, 5, 0, 2, "transcribed-surface+live-backend");
      ("app-server-daemon/src/thread_recovery.rs", 16, 1, 1, 0, 0, "transcribed-surface+live-backend");
      ("app-server-daemon/src/update_loop.rs", 1041, 25, 6, 0, 1, "transcribed-surface+live-backend");
      ("app-server-daemon/src/update_loop_tests.rs", 1591, 34, 0, 25, 0, "test-body-registered");
      ("app-server-daemon/src/update_policy.rs", 45, 3, 2, 0, 0, "transcribed-surface+live-backend");
      ("app-server-daemon/src/update_policy_tests.rs", 17, 1, 0, 1, 0, "test-body-registered");
      ("app-server-test-client/src/lib.rs", 2319, 71, 2, 0, 0, "transcribed-surface+live-backend");
      ("app-server-test-client/src/loopback_responses_server.rs", 145, 7, 2, 0, 1, "transcribed-surface+live-backend");
      ("app-server-test-client/src/main.rs", 7, 1, 0, 0, 0, "integrator-entry");
      ("app-server-test-client/src/plugin_analytics_capture.rs", 107, 4, 2, 0, 1, "transcribed-surface+live-backend");
      ("app-server-test-client/src/plugin_analytics_capture_tests.rs", 97, 6, 0, 3, 0, "test-body-registered");
      ("app-server-test-client/src/plugin_analytics_mutation_smoke.rs", 488, 16, 3, 0, 1, "transcribed-surface+live-backend");
      ("app-server-test-client/src/plugin_analytics_smoke.rs", 504, 23, 3, 0, 0, "transcribed-surface+live-backend");
      ("app-server-test-client/src/request_user_input.rs", 145, 2, 1, 0, 0, "transcribed-surface+live-backend");
      ("app-server-test-client/src/request_user_input_tests.rs", 127, 2, 0, 2, 0, "test-body-registered") ]

  let file_count = List.length files
  let line_count = List.fold_left (fun a (_, l, _, _, _, _, _) -> a + l) 0 files
  let count_verdict v =
    List.length (List.filter (fun (_, _, _, _, _, _, c) -> c = v) files)
end

(* ---------------------------------------------------------------- *)
(* Suite_census: app-server/tests body registry, (path, lines,      *)
(* test attrs, verdict).  Determination: suite bodies are not       *)
(* semantic surface awaiting transcription -- they drive a live      *)
(* TestAppServer (1,547 mentions) against mock model servers and    *)
(* wiremock (473), with 7,820 assert sites and 996 insta snapshot   *)
(* sites; their assertions are the differential oracle for the      *)
(* folds already transcribed, executed in the differential phase.   *)
(* common/ is the harness itself (test_app_server.rs 2,260 lines,   *)
(* mock_model_server, rollout/config/auth fixtures).                *)
(* ---------------------------------------------------------------- *)

module Suite_census = struct
  let files =
    [ ("app-server/tests/all.rs", 5, 0, "differential-live");
      ("app-server/tests/common/analytics_server.rs", 59, 0, "harness-live");
      ("app-server/tests/common/auth_fixtures.rs", 213, 0, "harness-live");
      ("app-server/tests/common/config.rs", 200, 0, "harness-live");
      ("app-server/tests/common/config_tests.rs", 69, 2, "harness-live");
      ("app-server/tests/common/json_logging.rs", 148, 0, "harness-live");
      ("app-server/tests/common/lib.rs", 98, 0, "harness-live");
      ("app-server/tests/common/local_websocket_exec_server.rs", 87, 0, "harness-live");
      ("app-server/tests/common/mock_model_server.rs", 82, 0, "harness-live");
      ("app-server/tests/common/models_cache.rs", 148, 0, "harness-live");
      ("app-server/tests/common/responses.rs", 128, 0, "harness-live");
      ("app-server/tests/common/rollout.rs", 422, 0, "harness-live");
      ("app-server/tests/common/rpc_delay.rs", 157, 0, "harness-live");
      ("app-server/tests/common/rpc_delay_tests.rs", 176, 4, "harness-live");
      ("app-server/tests/common/test_app_server.rs", 2260, 0, "harness-live");
      ("app-server/tests/common/test_app_server_tests.rs", 35, 1, "harness-live");
      ("app-server/tests/prompt_prefix.rs", 374, 1, "differential-live");
      ("app-server/tests/prompt_prefix/resume_tests.rs", 175, 1, "differential-live");
      ("app-server/tests/suite/auth.rs", 592, 10, "differential-live-suite");
      ("app-server/tests/suite/conversation_summary.rs", 270, 3, "differential-live-suite");
      ("app-server/tests/suite/fuzzy_file_search.rs", 621, 12, "differential-live-suite");
      ("app-server/tests/suite/logging.rs", 979, 10, "differential-live-suite");
      ("app-server/tests/suite/mod.rs", 6, 0, "differential-live-suite");
      ("app-server/tests/suite/strict_config.rs", 172, 5, "differential-live-suite");
      ("app-server/tests/suite/v2/account.rs", 3866, 71, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/account_enterprise_tests.rs", 1925, 7, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/account_gcp.rs", 101, 4, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/account_system_proxy_tests.rs", 298, 1, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/account_thread_usage.rs", 270, 4, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/account_workspace_switching.rs", 878, 12, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/agent_message_board.rs", 387, 3, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/analytics.rs", 1338, 11, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/app_installed.rs", 644, 6, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/app_list.rs", 1794, 13, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/app_read.rs", 941, 9, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/application_network.rs", 109, 2, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/attached_thread_tests.rs", 402, 5, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/attestation.rs", 204, 3, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/auth_storage_originator_tests.rs", 268, 2, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/auto_env.rs", 171, 3, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/bedrock_gov_cloud_tests.rs", 224, 12, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/bedrock_service_tier_tests.rs", 150, 6, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/bedrock_setup.rs", 447, 3, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/client_metadata.rs", 1189, 15, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/code_mode_host.rs", 453, 12, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/collaboration_mode_list.rs", 63, 1, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/command_exec.rs", 1644, 28, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/compaction.rs", 757, 19, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/config_model_provider_requirements_tests.rs", 280, 3, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/config_requirements_application.rs", 127, 3, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/config_requirements_browser_use_tests.rs", 88, 1, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/config_requirements_desktop.rs", 35, 1, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/config_requirements_exec_tests.rs", 162, 1, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/config_requirements_in_app_browser.rs", 153, 3, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/config_requirements_login.rs", 185, 21, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/config_rpc.rs", 3194, 44, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/config_server_tests.rs", 544, 21, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/connection_handling_stdio_tests.rs", 320, 8, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/connection_handling_websocket.rs", 1242, 14, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/connection_handling_websocket_compression_tests.rs", 84, 1, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/connection_handling_websocket_unix.rs", 596, 9, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/critical_path_analytics_tests.rs", 202, 7, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/curated_mcp_sync.rs", 364, 1, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/current_time.rs", 40, 1, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/cyber_access_program.rs", 694, 7, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/daemon_update_recovery.rs", 1143, 21, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/daybreak_access.rs", 230, 6, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/dynamic_tool_audio_tests.rs", 290, 8, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/dynamic_tools.rs", 1519, 12, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/environment_add.rs", 289, 2, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/environment_attach.rs", 231, 1, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/environment_info.rs", 325, 7, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/environment_status.rs", 219, 1, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/exec_server_test_support.rs", 73, 0, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/executor_mcp.rs", 1596, 5, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/executor_skills.rs", 777, 5, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/executor_skills_spawn_tests.rs", 258, 5, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/experimental_api.rs", 471, 11, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/experimental_feature_list.rs", 721, 14, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/external_agent_config.rs", 2862, 27, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/external_agent_import_sync.rs", 405, 7, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/external_agent_memory_concurrency.rs", 188, 1, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/feedback.rs", 1021, 9, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/frozen_cloud_skills.rs", 183, 6, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/fs.rs", 884, 16, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/fs/unique_directory.rs", 223, 6, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/gateway_oauth_tests.rs", 1069, 17, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/gcp_setup_tests.rs", 366, 5, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/git_attribution.rs", 546, 9, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/guardian_action_budget_tests.rs", 224, 1, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/guardian_code_mode_tests.rs", 254, 12, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/guardian_goal_tests.rs", 246, 6, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/guardian_pending_score_tests.rs", 164, 1, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/guardian_policy_tests.rs", 137, 10, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/guardian_stateful_async_tests.rs", 36, 13, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/guardian_sync_session_tests.rs", 1199, 13, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/guardian_v2.rs", 3050, 58, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/guardian_v2_history_tests.rs", 746, 17, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/guardian_v2_model_tests.rs", 399, 6, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/guardian_v3_shadow_tests.rs", 342, 6, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/guardian_v3_sync_tests.rs", 1277, 16, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/history_notes_extension.rs", 445, 7, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/hooks_list.rs", 1821, 17, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/host_skills.rs", 193, 1, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/https_mock.rs", 51, 0, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/imagegen_extension.rs", 1811, 41, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/initialize.rs", 376, 7, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/luna_reserve.rs", 127, 9, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/marketplace_add.rs", 57, 1, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/marketplace_remove.rs", 162, 5, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/marketplace_upgrade.rs", 703, 9, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/mcp_connection_sharing.rs", 203, 1, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/mcp_event_stream.rs", 246, 1, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/mcp_protocol_default.rs", 129, 1, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/mcp_resource.rs", 1774, 28, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/mcp_resource/caller_metadata.rs", 132, 2, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/mcp_resource/plugin_metadata_refresh.rs", 425, 1, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/mcp_resource_origin.rs", 316, 1, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/mcp_server_elicitation.rs", 1527, 23, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/mcp_server_status.rs", 2332, 42, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/mcp_tool.rs", 1984, 26, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/mcp_tool/task_progress.rs", 185, 1, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/memory_read.rs", 143, 1, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/memory_reset.rs", 274, 2, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/misalignment_policy.rs", 276, 6, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/mod.rs", 207, 0, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/model_auto_review.rs", 432, 4, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/model_list.rs", 734, 17, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/model_list_requirements_tests.rs", 616, 10, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/model_provider_capabilities_read.rs", 91, 3, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/model_provider_config_tests.rs", 367, 4, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/model_provider_enforcement_tests.rs", 366, 4, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/model_provider_list_tests.rs", 153, 2, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/multi_agent_v2_developer_instructions.rs", 1035, 19, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/otel.rs", 363, 2, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/output_schema.rs", 220, 2, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/permission_profile_list.rs", 297, 4, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/plan_item.rs", 253, 2, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/plugin_install.rs", 3261, 51, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/plugin_list.rs", 5423, 77, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/plugin_manifest_cache.rs", 95, 1, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/plugin_read.rs", 2405, 42, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/plugin_reconcile.rs", 328, 3, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/plugin_runtime_auth.rs", 197, 5, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/plugin_search.rs", 814, 5, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/plugin_share.rs", 1406, 14, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/plugin_test_support.rs", 148, 0, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/plugin_uninstall.rs", 541, 11, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/process_exec.rs", 426, 6, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/projects.rs", 1131, 6, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/rate_limit_reset_credits.rs", 354, 7, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/rate_limits.rs", 1526, 35, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/rate_limits_identity_tests.rs", 236, 7, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/realtime_conversation.rs", 4951, 57, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/realtime_transcript_tests.rs", 215, 4, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/realtime_voice_backend_tests.rs", 233, 11, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/recommended_plugins.rs", 214, 2, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/remote_control.rs", 1542, 18, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/remote_control_auth.rs", 631, 7, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/remote_thread_store.rs", 893, 9, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/request_permissions.rs", 1064, 13, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/request_user_input.rs", 179, 2, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/request_validation.rs", 238, 3, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/residency.rs", 190, 3, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/review.rs", 380, 8, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/rollout_compress_tests.rs", 162, 3, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/rollout_migration.rs", 137, 1, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/safety_check_downgrade.rs", 491, 5, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/selected_capability_stack.rs", 852, 11, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/selected_environment.rs", 323, 4, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/server_diagnostics.rs", 112, 2, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/session_end.rs", 213, 5, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/skills_list.rs", 1441, 16, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/sleep.rs", 167, 1, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/sqlite_recovery.rs", 295, 2, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/thread_archive.rs", 990, 11, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/thread_attachments.rs", 606, 4, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/thread_delete.rs", 982, 17, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/thread_environments.rs", 232, 2, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/thread_fork.rs", 3546, 53, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/thread_fork_multi_agent_tests.rs", 151, 5, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/thread_goal_empty_responses.rs", 189, 6, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/thread_inject_items.rs", 858, 7, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/thread_list.rs", 3627, 42, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/thread_loaded_list.rs", 98, 2, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/thread_memory_mode_set.rs", 112, 2, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/thread_metadata_update.rs", 1228, 11, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/thread_name_persistence.rs", 104, 1, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/thread_name_websocket.rs", 196, 2, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/thread_queue.rs", 1327, 15, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/thread_read.rs", 3620, 32, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/thread_read_state.rs", 321, 5, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/thread_resume.rs", 7502, 103, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/thread_resume_account_tests.rs", 253, 11, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/thread_resume_network_tests.rs", 327, 1, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/thread_revert.rs", 798, 9, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/thread_sample.rs", 1655, 30, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/thread_sample_daybreak.rs", 320, 12, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/thread_search_streaming_tests.rs", 418, 2, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/thread_sections.rs", 471, 4, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/thread_settings_update.rs", 1051, 15, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/thread_shell_command.rs", 632, 6, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/thread_start.rs", 2548, 45, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/thread_status.rs", 202, 2, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/thread_timeline.rs", 396, 2, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/thread_turn_metadata.rs", 513, 11, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/thread_unarchive.rs", 396, 2, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/thread_unload.rs", 117, 1, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/thread_unsubscribe.rs", 861, 13, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/turn_cost_otel.rs", 325, 1, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/turn_interrupt.rs", 499, 4, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/turn_settings_update.rs", 709, 12, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/turn_start.rs", 6409, 88, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/turn_steer.rs", 611, 6, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/user_verification.rs", 238, 6, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/user_verification_mcp.rs", 223, 1, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/view_image.rs", 276, 2, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/web_search.rs", 871, 13, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/web_search_routing.rs", 246, 3, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/windows_sandbox_setup.rs", 244, 11, "differential-live-suite-v2");
      ("app-server/tests/suite/v2/workspace_routing.rs", 600, 15, "differential-live-suite-v2") ]

  let file_count = List.length files
  let line_count = List.fold_left (fun a (_, l, _, _) -> a + l) 0 files
  let test_count = List.fold_left (fun a (_, _, t, _) -> a + t) 0 files
  let largest =
    List.fold_left
      (fun (bp, bl) (p, l, _, _) -> if l > bl then (p, l) else (bp, bl))
      ("", 0) files
end

(* ---------------------------------------------------------------- *)
(* Thread_start_inner: thread_processor.rs thread_start_inner       *)
(* (1,414) gate order + thread_start_task (1,630) ordered plan.     *)
(* Earlier rounds copied the wordings; this registers the order     *)
(* they fire in and the task/response sequencing behind them.       *)
(* ---------------------------------------------------------------- *)

module Thread_start_inner = struct
  type gate_input = {
    isolated_dynamic_tools : bool;
    has_base_instructions : bool;
    has_developer_instructions : bool;
    paginated_history_mode : bool;
    store_supports_paginated_lists : bool;
    sandbox_set : bool;
    permissions_set : bool;
    project_id : string option;
    project_found : bool;
  }

  (* Gates fire in exactly this order; first failure wins and no
     later gate (project read, roots, environments) is reached. *)
  let first_gate_error g =
    if g.isolated_dynamic_tools
       && not (g.has_base_instructions && g.has_developer_instructions)
    then
      Some
        "isolated dynamic tools require explicit baseInstructions and developerInstructions"
    else if g.paginated_history_mode && not g.store_supports_paginated_lists
    then
      Some
        "paginated threads require thread/turns/list and thread/items/list support"
    else if g.sandbox_set && g.permissions_set then
      Some "`permissions` cannot be combined with `sandbox`"
    else
      match g.project_id with
      | Some "" -> Some "projectId must not be empty"
      | Some id when not g.project_found ->
          Some ("project not found: " ^ id)
      | _ -> None

  (* Project read errors: Unsupported maps through
     unsupported_thread_store_operation, anything else is
     internal "failed to read project: {err}".  Then native
     runtime roots, then environment requests, then typesafe
     overrides; reviewer roots: single implicit environment
     inherits its roots, several get [], none inherits only
     when the manager has exactly one default environment. *)
  let reviewer_roots ~environment_count ~default_environment_count =
    match environment_count with
    | Some 1 -> "inherit-single-environment-roots"
    | Some _ -> "empty"
    | None -> if default_environment_count = 1 then "inherit" else "empty"

  (* The start itself is a background task: thread_start_inner
     returns after spawning, task errors are sent as the
     request error, and a stopped task tracker is internal
     "thread startup task stopped before completing". *)
  let task_plan =
    [ "load config (config_load_error on failure)";
      "ephemeral + daybreakEnabled rejected";
      "implicit project trust decision and possible reload";
      "config warnings diffed against initial warnings, sent to requester only";
      "default environment requests when none supplied";
      "validate dynamic tools, count callable functions not namespaces";
      "history mode defaults to paginated for non-ephemeral paginated stores";
      "explicit isolation inserts dynamic-tools-only tool policy";
      "experimental raw events inserts usage-attribution retain policy";
      "stage pending metadata unless ephemeral, reserve thread id";
      "register creating connection before start_thread (attestation)";
      "start_thread with Startup=New / Clear=Cleared initial history";
      "on error remove thread state and pending metadata, map error kind";
      "set app-server client info, build thread from loaded snapshot";
      "attach listener, upsert watch silently, resolve status not running";
      "send response with thread originator, then thread/started notification" ]

  let ephemeral_daybreak_error =
    "daybreakEnabled is not supported for ephemeral threads"

  let implicit_trust_error = "thread start would implicitly trust the project"

  (* Implicit trust fires only when all five hold: no explicit
     instructions, explicit cwd, no trust level yet, not
     projectless, effective permissions trust the project
     (Disabled/External always; Managed only if its filesystem
     policy can write the cwd).  Persist failure warns and
     reloads with in-memory trusted override instead. *)
  let implicit_trust_applies ~explicit_instructions ~requested_cwd
      ~trust_level_set ~projectless ~permissions_trust_project =
    (not explicit_instructions) && requested_cwd && not trust_level_set
    && not projectless && permissions_trust_project

  (* start_thread error mapping: InvalidRequest keeps wording
     as invalid_request, UnsupportedOperation becomes
     method_not_found, everything else internal
     "error creating thread: {err}". *)
  let create_error_kind = function
    | "InvalidRequest" -> "invalid_request"
    | "UnsupportedOperation" -> "method_not_found"
    | _ -> "internal_error:error creating thread: "

  let response_fields =
    [ "isolatedDynamicTools"; "thread"; "disabledPluginIds"; "model";
      "modelProvider"; "serviceTier"; "cwd"; "runtimeWorkspaceRoots";
      "instructionSources"; "approvalPolicy"; "approvalsReviewer";
      "sandbox"; "activePermissionProfile"; "reasoningEffort";
      "multiAgentMode=ExplicitRequestOnly" ]
end

(* ---------------------------------------------------------------- *)
(* Thread_resume_inner: thread_resume_inner (4,258) +               *)
(* resume_running_thread (5,005) decision order.                    *)
(* ---------------------------------------------------------------- *)

module Thread_resume_inner = struct
  let paginated_full_history_deprecation =
    "Full-history hydration is deprecated for paginated threads; use `excludeTurns: true`, then page with `thread/turns/list` and `thread/items/list`."

  let multi_agent_child_error =
    "cannot resume an unloaded multi-agent v2 sub-agent through its parent; resume the parent first, or use thread/read to inspect it"

  (* Outer order: pending-unload closing check (only when the
     id parses) before the sandbox/permissions gate; permit
     acquired shared unless forced exclusive or daemon
     recovery; running probe before any cold history load;
     NeedsExclusive upgrades the permit and retries the whole
     inner flow (ControlFlow::Continue), Handled drops the
     permit then awaits listener completion, a discarded
     completion is thread-closing.  Daemon recovery rechecks
     loaded-ness under the permit and continues the saved
     turn instead of resuming. *)
  let outer_plan =
    [ "pending unload contains parsed id -> thread closing for resume";
      "sandbox + permissions -> invalid_request";
      "acquire permit (exclusive for daemon recovery or forced retry)";
      "client: resume_running_thread probe";
      "daemon: loaded already -> continue saved turn, break";
      "history param -> resume_thread_from_history, no source thread";
      "else stored thread from probe or read_stored_thread_for_resume";
      "permit check_id, shared-source upgrade retry, account check";
      "load initial history, check_id and shared-source again";
      "resumed id check_id, session-source shared upgrade retry";
      "goal-resume lock, wait pending shutdown drain";
      "pending unload recheck on resumed id";
      "paginated + includeTurns + client -> deprecation notice once";
      "parent-owned v2 child -> load through parent or multi-agent error";
      "finish probe, restore cwd/workspace roots and settings";
      "load config, merge persisted metadata, start thread";
      "attach listener, response, thread/started, goal snapshot" ]

  (* Running-thread probe decisions, in order. *)
  type running_input = {
    history_supplied : bool;
    already_running : bool;
    explicitly_isolated : bool;
    requested_path_matches_active : bool option;
    shared_permit : bool;
    source_can_share : bool;
    mismatch_count : int;
    has_subscribers : bool;
    loaded_idle : bool;
    agent_running : bool;
    has_active_turn : bool;
    accepts_direct_input : bool;
  }

  let running_decision r =
    if r.history_supplied && r.already_running then
      "invalid_request:cannot resume thread {id} with history while it is already running"
    else if r.explicitly_isolated then
      "invalid_request:cannot resume an explicitly isolated thread"
    else if r.requested_path_matches_active = Some false then
      "invalid_request:cannot resume running thread {id} with stale path: requested `{requested}`, active `{active}`"
    else if r.shared_permit && not r.source_can_share then "needs-exclusive"
    else if
      r.mismatch_count > 0 && r.accepts_direct_input
      && not r.has_subscribers && r.loaded_idle && not r.agent_running
      && not r.has_active_turn
    then "shutdown-and-cold-resume"
    else if r.mismatch_count > 0 then "warn-overrides-ignored-and-attach"
    else "attach"

  (* Mismatch shutdown outcomes: Complete removes the thread,
     finalizes teardown, returns NotRunning(None) so the cold
     path re-reads; SubmitFailed/TimedOut only warn
     ("failed to submit Shutdown to thread {id}" / "thread
     {id} shutdown timed out") and fall through to the
     overrides-ignored warning, details joined with "; ". *)
  let overrides_ignored_warning =
    "thread/resume overrides ignored for loaded thread {id}: {details}"

  (* Attach history needs: non-paginated and (includeTurns or
     initial page) re-reads stored thread with history and
     errors internal "thread {id} did not include persisted
     history" when absent; paginated with turns/page persists
     the thread first.  Pending-unload or Shutdown agent
     status at attach time is thread-closing. *)
  let needs_history ~paginated ~include_turns ~initial_page =
    (not paginated) && (include_turns || initial_page)

  let persist_before_page ~paginated ~include_turns ~initial_page =
    paginated && (include_turns || initial_page)

  (* Cold-path restore corners: saved workspace roots are
     retargeted to the request cwd before validation, an
     unrestorable root is invalid_request "cannot restore
     workspace root `{root}` on this host: {err}. Pass
     `runtimeWorkspaceRoots` with valid local paths or an
     empty list."; approval_policy config override is parsed
     out of request overrides (invalid_params on failure);
     service tier / reasoning summary / personality restore
     only when neither typesafe nor config override set them;
     missing rollout path is internal "rollout path missing
     for thread {thread_id}"; start failure maps
     InvalidRequest verbatim, else internal
     "error resuming thread: {err}". *)
  let restore_only_when_unset ~typesafe_set ~override_set =
    not (typesafe_set || override_set)
end

(* ---------------------------------------------------------------- *)
(* Thread_fork_inner: thread_fork_inner (5,642) gate order and     *)
(* response sequencing.                                             *)
(* ---------------------------------------------------------------- *)

module Thread_fork_inner = struct
  (* Gate order is load-bearing: prediction gates fire before
     params are even destructured, attach gates before the
     sandbox/permissions gate, cutoff/ephemeral gates after
     the source thread is read. *)
  let gate_order =
    [ "`experimentalDisablePredictionMcp` requires `experimentalPredictionMode: true`";
      "`experimentalPredictionMode` cannot be combined with configuration overrides";
      "`experimentalPredictionMode` requires `ephemeral: true`";
      "attachToSource cannot be combined with ephemeral or deferGoalContinuation";
      "attached threads (unsupported store operation)";
      "`permissions` cannot be combined with `sandbox`";
      "`experimentalPredictionMode` requires a thread id without a path or turn cutoff";
      "attachToSource requires a paginated parent";
      "`beforeTurnId` cannot be combined with `lastTurnId`";
      "`deferGoalContinuation` cannot be combined with `ephemeral`";
      "ephemeral paginated thread/fork requires `excludeTurns: true`" ]

  (* Prediction inheritance: unloaded parent is invalid_request
     "`experimentalPredictionMode` requires a loaded parent",
     other inherit failures internal "failed to inherit parent
     state: {err}"; thread_unload_delay_secs override must be
     a non-negative integer and not overflow Instant
     ("`thread_unload_delay_secs` is too large"); disabling
     prediction MCP rewrites the inherited model config. *)
  let unload_delay_error = function
    | "not-non-negative-integer" ->
        "`thread_unload_delay_secs` must be a non-negative integer"
    | _ -> "`thread_unload_delay_secs` is too large"

  (* Paginated fork preparation: boundary from last/before
     turn, store InvalidRequest verbatim, NotFound becomes
     invalid_request "no rollout found for thread id
     {thread_id}", Unsupported stays unsupported-operation,
     else internal "failed to prepare paginated fork: {err}".
     Non-paginated source re-reads with history, absent history
     is internal "thread {source} did not include persisted
     history".  Windows sandbox mode is injected into cli
     overrides unless prediction mode. *)
  let prepared_fork_error = function
    | "InvalidRequest" -> "invalid_request-verbatim"
    | "NotFound" -> "invalid_request:no rollout found for thread id "
    | "Unsupported" -> "unsupported-operation"
    | _ -> "internal_error:failed to prepare paginated fork: "

  (* Settings restore: approval policy, approvals reviewer and
     permission profile restore from loaded-parent snapshot
     (paginated, when needed) or latest persisted settings,
     each only when the request did not set it.  Goal
     inheritance only when deferGoalContinuation and goals
     feature enabled: flush source goal ("failed to flush
     source thread goal: {err}") then inherit snapshot
     ("failed to inherit source thread goal: {err}"), both
     internal; runtime restore after start. *)
  let inherit_goal ~defer_goal_continuation ~goals_enabled =
    defer_goal_continuation && goals_enabled

  (* Start error mapping differs from start/resume: a load
     failure is invalid_request "failed to load thread
     {source}: {err}", InvalidRequest verbatim, else internal
     "error forking thread: {err}".  Pending metadata staged
     under "thread/fork" unless ephemeral; project id and
     name inherit from source. *)
  let fork_error_kind = function
    | "LoadFailed" -> "invalid_request:failed to load thread "
    | "InvalidRequest" -> "invalid_request"
    | _ -> "internal_error:error forking thread: "

  (* Sequencing: response first, token-usage update to the
     requesting connection immediately after (restored usage
     must follow the response), thread/started broadcast
     unless attachToSource, inherited goal snapshot last. *)
  let response_sequence ~attach_to_source ~token_usage ~inherited_goal =
    [ "send response with thread originator" ]
    @ (if token_usage then [ "token usage update to requester" ] else [])
    @ (if attach_to_source then [] else [ "thread/started broadcast" ])
    @ (if inherited_goal then [ "thread goal snapshot" ] else [])
end

(* ---------------------------------------------------------------- *)
(* Thread_list_search_inner: thread_list_response_inner (2,969),    *)
(* thread_search_response_inner (3,148), loaded/read/turns inner.   *)
(* ---------------------------------------------------------------- *)

module Thread_list_search_inner = struct
  let max_stream_search_term_bytes = 64 * 1024

  (* List gate order: originator filter validation, projects
     support, project id empty/not-found (invalid_params, not
     invalid_request -- unlike thread/start), cwd filter
     normalization, attached-threads search-term requirement,
     relation filter exclusivity. *)
  let list_gate_order =
    [ "originators filter";
      "projects unsupported operation";
      "projectId must not be empty (invalid_params)";
      "project not found: {project_id} (invalid_params)";
      "failed to read project: {err} (internal)";
      "cwd filters normalized";
      "includeAttachedThreads requires a non-empty searchTerm";
      "parentThreadId and ancestorThreadId are mutually exclusive";
      "attachedToThreadId cannot be combined with parentThreadId or ancestorThreadId";
      "attached threads unsupported without state db + local store" ]

  let relation_filter ~parent ~ancestor ~attached ~include_attached =
    match (parent, ancestor, attached) with
    | true, true, false -> "error:mutually-exclusive"
    | true, false, false -> "DirectChildrenOf"
    | false, true, false -> "DescendantsOf"
    | false, false, true -> "AttachedThreadsOf"
    | _, _, true -> "error:attached-combined"
    | false, false, false ->
        if include_attached then "IncludeAttached" else "none"

  (* Defaults: sort key CreatedAt; direction defaults by key
     (recency keys descending).  Backwards cursor derives from
     the first row only; read-state snapshots attach after
     stored-to-API conversion with config provider fallback. *)
  let search_gate ~trimmed_term ~streaming =
    if trimmed_term = "" then
      Some "thread/search requires a non-empty searchTerm"
    else if streaming
            && String.length trimmed_term > max_stream_search_term_bytes
    then
      Some
        "thread/search/stream searchTerm exceeds 65536 UTF-8 bytes"
    else None

  (* Search: term trimmed before the empty check; streaming
     cap is UTF-8 bytes and invalid_params; page size from
     limit; source filters computed once; streaming batches
     dedupe against both emitted and in-batch ids, accept at
     most the remaining page size, empty accepted batch keeps
     waiting, progress notification is try-send (droppable);
     cancellation after the loop is invalid_request
     "thread search cancelled"; store InvalidRequest maps to
     invalid_params only for streaming delivery. *)
  let accept_batch ~emitted ~batch_ids ~page_size =
    let remaining = page_size - List.length emitted in
    let rec go acc seen = function
      | [] -> List.rev acc
      | id :: rest ->
          if List.length acc >= remaining then List.rev acc
          else if List.mem id emitted || List.mem id seen then go acc seen rest
          else go (id :: acc) (id :: seen) rest
    in
    ignore batch_ids;
    go [] [] batch_ids

  (* Read/turns inner wordings: "invalid thread id: {err}",
     "thread not loaded: {thread_id}" for live-only reads,
     paginated read deprecation summary distinct from resume,
     turns list "no rollout found for thread id {uuid}" and
     image-reference worker failure internal. *)
  let paginated_read_deprecation =
    "Full-history hydration is deprecated for paginated threads; omit `includeTurns` or set it to `false`, then page with `thread/turns/list` and `thread/items/list`."
end

(* ---------------------------------------------------------------- *)
(* Thread_revert_archive_inner: thread_revert_response (2,458),     *)
(* archive (2,031) / unarchive (2,418), metadata/name inner.        *)
(* ---------------------------------------------------------------- *)

module Thread_revert_archive_inner = struct
  (* Revert holds the thread-list-state permit for the whole
     flow, loads the thread, then gates ephemeral before
     paginated.  Shutdown drain subscribes before shutdown so
     a pending idle unload cannot race the replacement
     runtime; receipt/unread retirement errors never block
     reload or misreport a committed revert (warn only:
     "reverted history but could not update unread position:
     {err}"); cursor must advance ("thread/revert turn cursor
     did not advance"); reload restores settings, failures
     are "error reloading thread after revert: {err}",
     "failed to restore thread settings after revert: {err}",
     "failed to persist restored thread settings after
     revert: {err}". *)
  let revert_gate ~ephemeral ~paginated =
    if ephemeral then Some "ephemeral threads do not support thread/revert"
    else if not paginated then
      Some "thread/revert only supports paginated threads"
    else None

  let revert_shutdown_errors =
    [ "connection closed before thread {thread_id} could be reverted";
      "thread {thread_id} has no listener to drain shutdown events";
      "failed to shut down thread {thread_id} before revert";
      "timed out shutting down thread {thread_id} before revert";
      "timed out waiting for thread {thread_id} listener to drain shutdown events";
      "thread {thread_id} listener stopped before draining shutdown events" ]

  (* Archive: subtree ids from state db, root read with
     include_archived false, descendants with true; already
     archived rows skipped; empty archive set is a successful
     no-op; descendant ids reversed after the root before the
     store call; prepare-for-archive runs root then
     descendants in reverse; descendant read failure internal
     "failed to read spawned descendant thread {id} while
     archiving {thread_id}: {err}".  Unarchive mirrors with
     "failed to list spawned descendants while unarchiving
     {thread_id}: {err:?}" (debug format, unlike archive).
     Both parse ids as "invalid session id: {err}". *)
  let archive_order ids =
    match ids with
    | [] -> []
    | root :: descendants -> root :: List.rev descendants

  (* Name/metadata inner: name trimmed-empty rejected
     "thread name must not be empty"; metadata gitInfo needs
     at least one field, originUrl must be a valid Git remote,
     project gates mirror list, missing thread is
     "thread not found: {thread_id}" distinct from read
     failure "failed to read thread metadata: {err}". *)
  let metadata_gate ~git_fields ~origin_url_valid =
    if git_fields = 0 then Some "gitInfo must include at least one field"
    else if not origin_url_valid then
      Some "gitInfo.originUrl must be a valid Git remote"
    else None
end

(* ---------------------------------------------------------------- *)
(* Clear_out_classification: what remains after this round, by      *)
(* kind.  No entry below is uncopied semantics.                     *)
(* ---------------------------------------------------------------- *)

module Clear_out_classification = struct
  let live_execution =
    [ "thread start/resume/fork against a live core and thread store";
      "suite TestAppServer processes, mock model and wiremock servers";
      "daemon/updater processes, locks, socket exchanges";
      "cloud channel stream and voice transport";
      "remote-control websocket connection/writer/reader tasks";
      "bespoke event stream and outgoing callback delivery" ]

  let integrator_owned =
    [ "bin/main subcommand arms and mock-hook replacement";
      "core_hook adapter to the real turn runner";
      "config/catalog/MCP registry population from loader config";
      "libzstd FFI byte codec behind negotiated compression" ]

  let differential_execution =
    [ "app-server/tests suite bodies (Suite_census registry)";
      "upstream unit-test bodies (test-body-registered files)";
      "scan registry entries 1-577 against the oracle binary" ]

  let uncopied_semantics = []
end

(* ---------------------------------------------------------------- *)
(* Differential_scan: registry extension 515-577, registration      *)
(* only, verdict not-run, mirrored in COVERAGE.md.                  *)
(* ---------------------------------------------------------------- *)

module Differential_scan = struct
  let entries =
    [ "crate census five crates|app-server+protocol+client+daemon+test-client|codex_appserver_thread_inner_suite_census Crate_census|file-compare|files lines fns pub test attrs pub types";
      "file census app-server src|app-server/src|codex_appserver_thread_inner_suite_census File_census|file-compare|every file exactly once verdict per file";
      "file census protocol|app-server-protocol/src|codex_appserver_thread_inner_suite_census File_census|file-compare|wire surface transcribed";
      "file census client|app-server-client/src|codex_appserver_thread_inner_suite_census File_census|file-compare|cloud backend live behind folds";
      "file census daemon|app-server-daemon/src|codex_appserver_thread_inner_suite_census File_census|file-compare|processes locks sockets live";
      "file census test-client|app-server-test-client/src|codex_appserver_thread_inner_suite_census File_census|file-compare|harness plans transcribed";
      "suite census files|app-server/tests|codex_appserver_thread_inner_suite_census Suite_census|file-compare|221 files lines test attrs verdict";
      "suite harness determination|app-server/tests/common|codex_appserver_thread_inner_suite_census Suite_census|state-compare|harness live not semantics";
      "suite v2 determination|app-server/tests/suite/v2|codex_appserver_thread_inner_suite_census Suite_census|state-compare|differential oracle not transcription";
      "thread start gate order|app-server/src/request_processors/thread_processor.rs|codex_appserver_thread_inner_suite_census Thread_start_inner|jsonrpc-bytes|isolated paginated sandbox project order";
      "thread start reviewer roots|app-server/src/request_processors/thread_processor.rs|codex_appserver_thread_inner_suite_census Thread_start_inner|state-compare|single implicit inherits several empty";
      "thread start task plan|app-server/src/request_processors/thread_processor.rs|codex_appserver_thread_inner_suite_census Thread_start_inner|notification-order|background task error as request error";
      "thread start implicit trust|app-server/src/request_processors/thread_processor.rs|codex_appserver_thread_inner_suite_census Thread_start_inner|state-compare|five conditions persist failure in-memory";
      "thread start warnings diff|app-server/src/request_processors/thread_processor.rs|codex_appserver_thread_inner_suite_census Thread_start_inner|notification-order|initial warnings not resent requester only";
      "thread start dynamic count|app-server/src/request_processors/thread_processor.rs|codex_appserver_thread_inner_suite_census Thread_start_inner|state-compare|callable functions not namespaces";
      "thread start history default|app-server/src/request_processors/thread_processor.rs|codex_appserver_thread_inner_suite_census Thread_start_inner|state-compare|paginated default non-ephemeral only";
      "thread start reserve order|app-server/src/request_processors/thread_processor.rs|codex_appserver_thread_inner_suite_census Thread_start_inner|state-compare|pending metadata connection before create";
      "thread start create errors|app-server/src/request_processors/thread_processor.rs|codex_appserver_thread_inner_suite_census Thread_start_inner|jsonrpc-bytes|unsupported becomes method not found";
      "thread start response sequence|app-server/src/request_processors/thread_processor.rs|codex_appserver_thread_inner_suite_census Thread_start_inner|notification-order|response originator then started";
      "thread resume outer order|app-server/src/request_processors/thread_processor.rs|codex_appserver_thread_inner_suite_census Thread_resume_inner|state-compare|closing before sandbox permit probe";
      "thread resume permit retry|app-server/src/request_processors/thread_processor.rs|codex_appserver_thread_inner_suite_census Thread_resume_inner|state-compare|needs exclusive retries whole inner";
      "thread resume daemon recovery|app-server/src/request_processors/thread_processor.rs|codex_appserver_thread_inner_suite_census Thread_resume_inner|state-compare|loaded continues saved turn breaks";
      "thread resume history source|app-server/src/request_processors/thread_processor.rs|codex_appserver_thread_inner_suite_census Thread_resume_inner|state-compare|history param skips stored source";
      "thread resume shared recheck|app-server/src/request_processors/thread_processor.rs|codex_appserver_thread_inner_suite_census Thread_resume_inner|state-compare|check id and share twice";
      "thread resume goal drain|app-server/src/request_processors/thread_processor.rs|codex_appserver_thread_inner_suite_census Thread_resume_inner|notification-order|goal lock waits shutdown drain";
      "thread resume deprecation once|app-server/src/request_processors/thread_processor.rs|codex_appserver_thread_inner_suite_census Thread_resume_inner|notification-order|paginated include turns client only";
      "thread resume multi-agent child|app-server/src/request_processors/thread_processor.rs|codex_appserver_thread_inner_suite_census Thread_resume_inner|jsonrpc-bytes|parent load or inspect wording";
      "thread resume root restore|app-server/src/request_processors/thread_processor.rs|codex_appserver_thread_inner_suite_census Thread_resume_inner|jsonrpc-bytes|retarget before validate wording";
      "thread resume override restore|app-server/src/request_processors/thread_processor.rs|codex_appserver_thread_inner_suite_census Thread_resume_inner|state-compare|tier summary personality unset only";
      "thread resume running history|app-server/src/request_processors/thread_processor.rs|codex_appserver_thread_inner_suite_census Thread_resume_inner|jsonrpc-bytes|history while running rejected";
      "thread resume running isolated|app-server/src/request_processors/thread_processor.rs|codex_appserver_thread_inner_suite_census Thread_resume_inner|jsonrpc-bytes|explicitly isolated rejected";
      "thread resume running stale path|app-server/src/request_processors/thread_processor.rs|codex_appserver_thread_inner_suite_census Thread_resume_inner|jsonrpc-bytes|normalized path compare wording";
      "thread resume mismatch shutdown|app-server/src/request_processors/thread_processor.rs|codex_appserver_thread_inner_suite_census Thread_resume_inner|state-compare|idle unsubscribed shutdown cold resume";
      "thread resume mismatch warn|app-server/src/request_processors/thread_processor.rs|codex_appserver_thread_inner_suite_census Thread_resume_inner|state-compare|overrides ignored joined details";
      "thread resume attach history|app-server/src/request_processors/thread_processor.rs|codex_appserver_thread_inner_suite_census Thread_resume_inner|state-compare|needs history persist paginated first";
      "thread fork gate order|app-server/src/request_processors/thread_processor.rs|codex_appserver_thread_inner_suite_census Thread_fork_inner|jsonrpc-bytes|prediction attach sandbox cutoff order";
      "thread fork prediction inherit|app-server/src/request_processors/thread_processor.rs|codex_appserver_thread_inner_suite_census Thread_fork_inner|jsonrpc-bytes|loaded parent unload delay bounds";
      "thread fork prepared paginated|app-server/src/request_processors/thread_processor.rs|codex_appserver_thread_inner_suite_census Thread_fork_inner|jsonrpc-bytes|notfound rollout wording unsupported kept";
      "thread fork settings restore|app-server/src/request_processors/thread_processor.rs|codex_appserver_thread_inner_suite_census Thread_fork_inner|state-compare|policy reviewer profile unset only";
      "thread fork goal inherit|app-server/src/request_processors/thread_processor.rs|codex_appserver_thread_inner_suite_census Thread_fork_inner|state-compare|defer plus feature flush then inherit";
      "thread fork error mapping|app-server/src/request_processors/thread_processor.rs|codex_appserver_thread_inner_suite_census Thread_fork_inner|jsonrpc-bytes|load failed invalid not internal";
      "thread fork response sequence|app-server/src/request_processors/thread_processor.rs|codex_appserver_thread_inner_suite_census Thread_fork_inner|notification-order|usage after response attach suppresses started";
      "thread list gate order|app-server/src/request_processors/thread_processor.rs|codex_appserver_thread_inner_suite_census Thread_list_search_inner|jsonrpc-bytes|project invalid params not request";
      "thread list relation filter|app-server/src/request_processors/thread_processor.rs|codex_appserver_thread_inner_suite_census Thread_list_search_inner|state-compare|parent ancestor attached exclusivity";
      "thread list sort defaults|app-server/src/request_processors/thread_processor.rs|codex_appserver_thread_inner_suite_census Thread_list_search_inner|state-compare|created at direction by key";
      "thread list backwards cursor|app-server/src/request_processors/thread_processor.rs|codex_appserver_thread_inner_suite_census Thread_list_search_inner|state-compare|first row only read states after";
      "thread search term gates|app-server/src/request_processors/thread_processor.rs|codex_appserver_thread_inner_suite_census Thread_list_search_inner|jsonrpc-bytes|trim empty stream byte cap params";
      "thread search batch dedupe|app-server/src/request_processors/thread_processor.rs|codex_appserver_thread_inner_suite_census Thread_list_search_inner|state-compare|emitted and in-batch remaining cap";
      "thread search cancel mapping|app-server/src/request_processors/thread_processor.rs|codex_appserver_thread_inner_suite_census Thread_list_search_inner|jsonrpc-bytes|cancelled invalid request stream params";
      "thread read inner wording|app-server/src/request_processors/thread_processor.rs|codex_appserver_thread_inner_suite_census Thread_list_search_inner|jsonrpc-bytes|not loaded read deprecation distinct";
      "thread revert gates|app-server/src/request_processors/thread_processor.rs|codex_appserver_thread_inner_suite_census Thread_revert_archive_inner|jsonrpc-bytes|ephemeral before paginated permit held";
      "thread revert shutdown drain|app-server/src/request_processors/thread_processor.rs|codex_appserver_thread_inner_suite_census Thread_revert_archive_inner|notification-order|subscribe before shutdown six errors";
      "thread revert receipt retire|app-server/src/request_processors/thread_processor.rs|codex_appserver_thread_inner_suite_census Thread_revert_archive_inner|state-compare|unread errors warn never block reload";
      "thread revert reload errors|app-server/src/request_processors/thread_processor.rs|codex_appserver_thread_inner_suite_census Thread_revert_archive_inner|jsonrpc-bytes|reload restore persist distinct";
      "thread archive subtree|app-server/src/request_processors/thread_processor.rs|codex_appserver_thread_inner_suite_census Thread_revert_archive_inner|state-compare|root false descendants true archived skipped";
      "thread archive order|app-server/src/request_processors/thread_processor.rs|codex_appserver_thread_inner_suite_census Thread_revert_archive_inner|state-compare|descendants reversed empty noop";
      "thread unarchive wording|app-server/src/request_processors/thread_processor.rs|codex_appserver_thread_inner_suite_census Thread_revert_archive_inner|jsonrpc-bytes|debug format unlike archive";
      "thread metadata inner gates|app-server/src/request_processors/thread_processor.rs|codex_appserver_thread_inner_suite_census Thread_revert_archive_inner|jsonrpc-bytes|git field origin url not found distinct";
      "clear-out live classification|occx/lib/appserver|codex_appserver_thread_inner_suite_census Clear_out_classification|state-compare|live behind folds not semantics";
      "clear-out integrator classification|occx/lib/appserver|codex_appserver_thread_inner_suite_census Clear_out_classification|state-compare|bin main core hook catalog zstd";
      "clear-out differential classification|occx/lib/appserver|codex_appserver_thread_inner_suite_census Clear_out_classification|state-compare|suite unit bodies scan oracle";
      "clear-out uncopied empty|occx/lib/appserver|codex_appserver_thread_inner_suite_census Clear_out_classification|state-compare|no uncopied semantics remain";
      "filename norm scan thread inner suite|occx/lib/appserver|codex_appserver_thread_inner_suite_census Filename_scan|file-compare|standing item zero residue" ]

  let entry_count = List.length entries
  let first_entry = 515
  let verdict = "not-run"
end

module Filename_scan = struct
  let standing_item =
    "no serial-numbered filenames; semantic class/module names only"

  let this_file = "codex_appserver_thread_inner_suite_census.ml"
end

module Precision = struct
  let ordering_corners =
    [ "start gates fire isolated, paginated, sandbox, project";
      "reviewer roots empty for several environments, inherit for one";
      "resume closing check precedes sandbox gate, permit precedes probe";
      "needs-exclusive retries the whole resume inner flow";
      "mismatch shutdown only when idle, unsubscribed, direct-input";
      "fork prediction gates precede params destructure";
      "fork token usage follows response, attach suppresses started";
      "list project errors are invalid_params, start ones invalid_request";
      "search streaming cap counts UTF-8 bytes after trim";
      "revert receipt errors warn and never block reload";
      "archive descendants reversed, unarchive error debug-formatted";
      "suite bodies are the oracle, not untranscribed semantics" ]

  let wire_anchors =
    (J.obj [ ("jsonrpc", J.str R.jsonrpc_version) ], R.jsonrpc_version)

  let self_check_values =
    [ Crate_census.total_files; Crate_census.total_lines;
      File_census.file_count; Suite_census.file_count;
      Suite_census.test_count; Differential_scan.entry_count;
      Thread_list_search_inner.max_stream_search_term_bytes;
      List.length Thread_fork_inner.gate_order;
      List.length Clear_out_classification.uncopied_semantics ]
end
