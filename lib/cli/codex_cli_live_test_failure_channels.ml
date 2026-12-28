(* Cli live-test failure channels (2026-12-24,
   completeness deepening round 4; upstream 52baeae).

   Rounds 1-3 pinned the 447 unit tests (arms, outcome
   ontology, failure channels) and round 2 pinned the
   424 live cases (doctor 18 + integration 270 + exec
   136) only as far as assert-arm and outcome-idiom
   sequences.  The wording a live failure actually
   prints and the [?] propagation channel were still
   shallow.  This module transcribes both 1:1 per
   case, re-extracted independently from the upstream
   bodies (string/comment/raw-string aware; the
   extraction reconciles the round-2 registry exactly,
   per case and in aggregate: arms 496 eq + 463 holds
   + 15 ne + 36 snapshot, idioms expect 215,
   expect_err 1, unwrap 53, is_err 9, is_ok 4,
   panic 10):

   - [?] propagation: 2,147 operators (412 of them
     [.await?]) in 313 of the 424 cases (doctor 137,
     integration 1,683, exec 327; max 61 in
     worktree_start_and_fork_use_host_pool_and_
     preserve_legacy_resume).  No unit-returning case
     uses [?] at all; 313 of the 369 Result-returning
     cases propagate in-body, the other 56 (42
     integration + 14 exec, no doctor case) delegate
     the whole body to a helper/fixture or return its
     tail expression.  Early [return] exits: 47 in
     38 cases (34 anyhow::Result, 4 unit sandbox
     guards, 0 plain-Result).
   - failure messages verbatim, in body order, for
     166 of the 424 cases (522 literal messages;
     doctor 21, integration 196, exec 305): Expect
     (.expect) 173, Assert custom message 156,
     Context (.context) 122, Assert_eq custom 33,
     Anyhow (anyhow!) 12, Bail (bail!) 10, Panic
     (panic!) 10, Unreachable (unreachable!) 3,
     With_context (.with_context) 2, Expect_err 1,
     Assert_ne custom 0 (none of the 15 assert_ne!
     arms carries a message).  The trailing int is
     the count of extra format arguments after the
     literal (36 total: Assert 26, Assert_eq 5,
     Panic 2, Anyhow/Bail/With_context 1 each, max 3
     on one message); 170 messages carry inline {..}
     captures (Assert 129, Assert_eq 23, Panic 9,
     Bail 3, Anyhow/With_context 2, Context/
     Unreachable 1), the rest are plain literals.
     No message is empty or non-ASCII; exactly 3
     embed a newline escape (2 in
     harness_startup_requests_statsig_evaluations,
     1 in nested_apply_patch_alias_works_with_
     restricted_reads); secret-shaped wording is flag
     names only, no fixture values.
   - corrections to the round-2 idiom count, pinned
     not hidden: its 215 expect idioms include 42
     wiremock call-count expectations in 26 cases
     (.expect(0/1/2), .expect(1..), .expect(3..) and
     one .expect(catalog_fetches) variable count in
     remote_plugin_add_limits_catalog_refresh_
     without_mutation), which are not Option/Result
     expects; the true expect-message count is 173
     and lf_nonliteral_expect records the wiremock
     share per case so the two transcriptions
     reconcile case by case.  Likewise .context is
     called 122 times: 121 plain literals plus one
     format! literal in remote_exec_server_
     gracefully_stops_when_parent_stdin_closes,
     transcribed with its captures; .with_context is
     called 3 times: 2 format! literals transcribed,
     1 dynamic stderr passthrough in
     queue_rejects_local_daemon_that_does_not_
     support_queueing (lf_dynamic_context = 1 there,
     0 elsewhere).
   - census of the remaining channels in the 424
     bodies: should_panic, todo!, unimplemented!,
     debug_assert!/debug_assert_eq!/debug_assert_ne!,
     assert_matches!, unwrap_or_else, ok_or and .err()
     all zero; unwrap_or 4, unwrap_or_default 5,
     map_err 6, ok_or_else 5, .ok() 2 are registered
     here in prose.

   Goldens cross-check the row set against the round-2
   live-case registry (exact set equality), reconcile
   expect/expect_err/panic counts against its idiom
   sequence case by case (wiremock share named), bound
   custom messages by its arm sequence case by case,
   pin [?] absence on every unit case, and pin every
   aggregate above, so the transcriptions cannot drift
   apart.  Nothing here executes a process or a
   server; live replay of the 424 stays with the
   differential loop.

   Reuse: ococ has no codex live-test surface; nothing
   carried verbatim per lion criterion, no link to
   ocaml_opencode_lib.  New-write share: 100%
   (failure data is upstream semantics copied 1:1). *)

type failure_channel =
  | Expect
  | Expect_err
  | Panic
  | Assert
  | Assert_eq
  | Assert_ne
  | Anyhow
  | Bail
  | Context
  | With_context
  | Unreachable

type live_failure_case = {
  lf_file : string;
  lf_name : string;
  lf_question : int; (* [?] operators in body *)
  lf_await_question : int; (* [.await?] subset *)
  lf_returns : int; (* early [return] exits *)
  lf_nonliteral_expect : int;
      (* wiremock .expect(count) call-count
         expectations, not failure messages *)
  lf_dynamic_context : int;
      (* .with_context closures returning a dynamic
         string with no literal to transcribe *)
  lf_messages : (failure_channel * string * int) list;
      (* verbatim message + extra format-arg count,
         in body order *)
}

let lf file name question await_question returns nonliteral_expect
    dynamic_context messages =
  {
    lf_file = file;
    lf_name = name;
    lf_question = question;
    lf_await_question = await_question;
    lf_returns = returns;
    lf_nonliteral_expect = nonliteral_expect;
    lf_dynamic_context = dynamic_context;
    lf_messages = messages;
  }

(* All 424 cases, upstream file order. *)
let live_failure_cases =
  [
    (* cli/tests/app_server.rs *)
    lf "cli/tests/app_server.rs" "strict_config_rejects_unknown_config_fields_for_app_server" 3 0 0 0 0 [];
    lf "cli/tests/app_server.rs" "startup_helpers_report_unknown_overrides_as_json" 5 0 0 0 0 [];
    lf "cli/tests/app_server.rs" "app_server_preserves_config_overrides_across_subcommand" 2 0 0 0 0 [];
    lf "cli/tests/app_server.rs" "agents_accept_interactive_configuration_overrides" 2 0 0 0 0 [];
    lf "cli/tests/app_server.rs" "agents_reject_inputs_that_cannot_be_applied" 2 0 0 0 0 [];
    lf "cli/tests/app_server.rs" "app_server_respects_nonempty_log_filters_for_migration_warnings" 2 0 0 0 0 [];
    lf "cli/tests/app_server.rs" "app_server_emits_json_info_events" 2 0 0 0 0 [];
    lf "cli/tests/app_server.rs" "managed_daemon_rejects_the_server_login_method" 2 0 0 0 0 [];
    lf "cli/tests/app_server.rs" "app_server_loads_the_catalog_relative_to_the_launch_directory" 4 0 0 0 0 [];
    lf "cli/tests/app_server.rs" "app_server_selects_a_configured_model_provider" 3 0 0 0 0 [];
    lf "cli/tests/app_server.rs" "app_server_uses_the_selected_credential_store_in_startup_config" 3 2 0 0 0 [];
    lf "cli/tests/app_server.rs" "app_server_log_dir_is_relative_to_the_launch_directory" 3 0 0 0 0 [];
    lf "cli/tests/app_server.rs" "app_server_warns_when_explicit_log_dir_is_a_file" 3 0 0 0 0 [];
    lf "cli/tests/app_server.rs" "tui_without_daemon_explains_log_dir_paths_without_a_restart" 3 0 0 0 0 [];
    lf "cli/tests/app_server.rs" "tui_groups_model_and_file_guidance_into_one_warning" 7 0 0 0 0 [];
    lf "cli/tests/app_server.rs" "exec_explains_how_to_keep_the_same_paths" 2 0 0 0 0 [];
    lf "cli/tests/app_server.rs" "app_server_keeps_sqlite_logs_in_overridden_sqlite_home" 5 0 0 0 0 [];
    lf "cli/tests/app_server.rs" "app_server_preserves_the_existing_sqlite_logs_symlink" 7 0 0 0 0 [];
    lf "cli/tests/app_server.rs" "print_startup_config_preserves_project_login_restrictions" 9 0 0 0 0 [];
    lf "cli/tests/app_server.rs" "print_startup_config_rejects_sign_out_with_environment_access_token" 5 0 0 0 0 [];
    lf "cli/tests/app_server.rs" "print_startup_config_validates_configuration" 6 0 0 0 0 [];
    lf "cli/tests/app_server.rs" "print_startup_config_is_independent_of_a_locked_history_database" 20 10 0 0 0 [];
    (* cli/tests/app_server_daemon.rs *)
    lf "cli/tests/app_server_daemon.rs" "managed_daemon_restarts_from_deleted_working_directory" 12 0 0 0 0 [];
    lf "cli/tests/app_server_daemon.rs" "bootstrap_updater_is_ready_in_deep_codex_home" 10 0 0 0 0 [];
    lf "cli/tests/app_server_daemon.rs" "bootstrap_reports_updater_bind_failure" 6 0 0 0 0 [];
    lf "cli/tests/app_server_daemon.rs" "start_applies_feature_overrides_only_when_launching" 7 0 0 0 0 [];
    lf "cli/tests/app_server_daemon.rs" "explicit_restart_applies_feature_overrides_and_preserves_saved_settings" 14 0 0 0 0
      [
        (Context, "restarted daemon PID", 0);
      ];
    lf "cli/tests/app_server_daemon.rs" "managed_identity_survives_locale_and_timezone_changes" 20 0 0 0 0
      [
        (Context, "PID record object", 0);
      ];
    lf "cli/tests/app_server_daemon.rs" "package_ownership_check_does_not_start_an_updater" 2 0 0 0 0 [];
    lf "cli/tests/app_server_daemon.rs" "managed_starts_ensure_one_updater_and_recover_a_missing_one" 23 0 0 0 0 [];
    lf "cli/tests/app_server_daemon.rs" "managed_start_succeeds_when_updater_record_is_invalid" 7 0 0 0 0 [];
    lf "cli/tests/app_server_daemon.rs" "wall_clock_shift_keeps_server_and_updater_managed" 17 0 0 0 0 [];
    lf "cli/tests/app_server_daemon.rs" "managed_daemon_and_updater_start_with_busybox_ps" 7 0 0 0 0 [];
    lf "cli/tests/app_server_daemon.rs" "managed_start_keeps_updater_on_marker_mismatch_but_stops_it_for_pin" 10 0 0 0 0 [];
    lf "cli/tests/app_server_daemon.rs" "restart_applies_saved_updater_preference" 14 0 0 0 0 [];
    lf "cli/tests/app_server_daemon.rs" "unmanaged_app_server_does_not_launch_updater" 5 0 0 0 0 [];
    lf "cli/tests/app_server_daemon.rs" "manual_update_rejects_an_unowned_installation" 3 0 0 0 0 [];
    (* cli/tests/app_server_daemon/package.rs *)
    lf "cli/tests/app_server_daemon/package.rs" "packaged_daemon_start_and_explicit_replacement" 0 0 0 0 0 [];
    lf "cli/tests/app_server_daemon/package.rs" "packaged_daemon_restart_seeds_local_package" 0 0 0 0 0 [];
    lf "cli/tests/app_server_daemon/package.rs" "packaged_daemon_bootstrap_seeds_local_package" 0 0 0 0 0 [];
    lf "cli/tests/app_server_daemon/package.rs" "packaged_daemon_explicit_replacement_migrates_running_legacy" 0 0 0 0 0 [];
    (* cli/tests/app_server_daemon_windows.rs *)
    lf "cli/tests/app_server_daemon_windows.rs" "winget_package_starts_and_reselects_daemon" 24 0 1 0 0 [];
    (* cli/tests/app_server_proxy.rs *)
    lf "cli/tests/app_server_proxy.rs" "pipes_stdin_and_stdout_through_socket" 9 0 2 0 0
      [
        (Context, "failed to create temp dir", 0);
        (Context, "failed to write child stdin fixture", 0);
        (Context, "failed to bind test unix socket", 0);
        (Context, "failed to accept test connection", 0);
        (Context, "failed to read data from client", 0);
        (Context, "failed to write response to client", 0);
        (Context, "failed to open child stdin fixture", 0);
        (Context, "failed to run codex app-server proxy", 0);
      ];
    (* cli/tests/arg0_dispatch.rs *)
    lf "cli/tests/arg0_dispatch.rs" "fd_launch_dispatches_to_linux_sandbox" 1 0 0 0 0 [];
    (* cli/tests/cloud_config.rs *)
    lf "cli/tests/cloud_config.rs" "list_and_get_resolve_cloud_managed_mcp_without_writing_user_config" 6 3 1 0 0 [];
    lf "cli/tests/cloud_config.rs" "login_and_logout_persist_only_cloud_managed_mcp_oauth_credentials" 34 8 3 1 0
      [
        (Context, "MCP login did not provide stdin", 0);
        (Context, "MCP login did not provide captured stdout", 0);
        (Bail, "MCP login exited before printing its OAuth authorization URL", 0);
        (Context, "timed out waiting for the managed MCP authorization URL", 0);
        (Context, "managed MCP authorization URL did not contain OAuth state", 0);
        (Context, "managed MCP authorization URL did not contain a callback", 0);
        (Context, "managed MCP callback did not contain a host", 0);
        (Context, "managed MCP callback did not contain a port", 0);
        (Context, "managed MCP OAuth callback returned an empty HTTP response", 0);
        (Context, "timed out waiting for the managed MCP OAuth callback response", 0);
        (Context, "timed out waiting for managed MCP login", 0);
        (Bail, "managed MCP login exited before printing its success message", 0);
        (Context, "timed out waiting for the managed MCP login success message", 0);
        (Context, "MCP credentials should be a JSON object", 0);
        (Context, "managed MCP OAuth credentials were not persisted", 0);
      ];
    lf "cli/tests/cloud_config.rs" "add_and_remove_preserve_cloud_managed_resources" 17 10 1 0 0 [];
    lf "cli/tests/cloud_config.rs" "tcp_tunnel_ssh_enforces_cloud_requirements_before_gateway_connection" 4 2 1 0 0
      [
        (Assert, "{stderr}", 0);
      ];
    lf "cli/tests/cloud_config.rs" "startup_config_loads_managed_policy_or_reports_cloud_failure" 8 2 1 0 0
      [
        (Assert_eq, "{value}", 0);
      ];
    lf "cli/tests/cloud_config.rs" "startup_config_sign_out_reloads_policy_without_starting_runtime" 14 4 1 1 0 [];
    lf "cli/tests/cloud_config.rs" "supplied_tokens_fetch_managed_policy_for_consumption_workspaces" 7 3 1 1 0
      [
        (Assert_eq, "plan_type: {plan}", 0);
      ];
    lf "cli/tests/cloud_config.rs" "remote_exec_server_loads_cloud_provider_with_chatgpt_auth" 0 0 0 0 0 [];
    lf "cli/tests/cloud_config.rs" "remote_exec_server_api_key_skips_chatgpt_cloud_config" 0 0 0 0 0 [];
    lf "cli/tests/cloud_config.rs" "remote_exec_server_cloud_policy_denies_registration" 0 0 0 0 0 [];
    (* cli/tests/daemon_startup.rs *)
    lf "cli/tests/daemon_startup.rs" "auto_daemon_start_attaches_to_shared_server" 0 0 0 0 0 [];
    lf "cli/tests/daemon_startup.rs" "terminal_resume_reports_the_native_executable_and_clears_on_quit" 0 0 0 0 0 [];
    lf "cli/tests/daemon_startup.rs" "agents_can_offer_restart_for_managed_daemon" 0 0 0 0 0 [];
    lf "cli/tests/daemon_startup.rs" "agents_no_daemon_uses_embedded_even_with_a_running_daemon" 0 0 0 0 0 [];
    lf "cli/tests/daemon_startup.rs" "signed_out_custom_oss_provider_skips_a_running_daemon" 0 0 0 0 0 [];
    lf "cli/tests/daemon_startup.rs" "signed_out_configured_oss_provider_skips_daemon_auto_start" 0 0 0 0 0 [];
    lf "cli/tests/daemon_startup.rs" "agents_defers_launch_directory_trust_until_starting_a_task" 0 0 0 0 0 [];
    lf "cli/tests/daemon_startup.rs" "agents_cancels_folder_consent_when_daemon_restarts" 0 0 0 0 0 [];
    lf "cli/tests/daemon_startup.rs" "startup_folder_consent_explains_connection_loss" 0 0 0 0 0 [];
    lf "cli/tests/daemon_startup.rs" "discovered_managed_daemon_can_restart_with_auto_start_disabled" 0 0 0 0 0 [];
    lf "cli/tests/daemon_startup.rs" "incompatible_daemon_can_cancel" 0 0 0 0 0 [];
    lf "cli/tests/daemon_startup.rs" "incompatible_daemon_can_run_embedded" 0 0 0 0 0 [];
    lf "cli/tests/daemon_startup.rs" "incompatible_daemon_can_restart_with_confirmed_settings" 0 0 0 0 0 [];
    lf "cli/tests/daemon_startup.rs" "fresh_daemon_requires_confirmation_to_disable_shared_features" 0 0 0 0 0 [];
    lf "cli/tests/daemon_startup.rs" "stopped_daemon_requires_confirmation_to_disable_persisted_features" 0 0 0 0 0 [];
    lf "cli/tests/daemon_startup.rs" "daemon_exclusion_survives_resume_picker" 0 0 0 0 0 [];
    lf "cli/tests/daemon_startup.rs" "missing_resume_prints_the_migration_hint_once_before_the_error" 0 0 0 0 0 [];
    lf "cli/tests/daemon_startup.rs" "database_recovery_prints_the_migration_hint_once_before_the_error" 0 0 0 0 0 [];
    lf "cli/tests/daemon_startup.rs" "add_dir_failure_prints_the_migration_hint_once_before_exiting" 0 0 0 0 0 [];
    lf "cli/tests/daemon_startup.rs" "resume_picker_escape_preserves_approve_for_me" 0 0 0 0 0 [];
    lf "cli/tests/daemon_startup.rs" "daemon_exclusion_survives_fork_picker" 0 0 0 0 0 [];
    lf "cli/tests/daemon_startup.rs" "daemon_auto_start_preserves_bedrock_onboarding" 0 0 0 0 0 [];
    lf "cli/tests/daemon_startup.rs" "elevated_local_tui_uses_embedded_without_starting_daemon" 5 1 1 0 0 [];
    lf "cli/tests/daemon_startup.rs" "restrictive_launcher_uses_embedded_if_daemon_cannot_start" 6 1 1 0 0
      [
        (Context, "missing CLI pid", 0);
      ];
    lf "cli/tests/daemon_startup.rs" "bedrock_onboarding_starts_runtime_thread_with_running_daemon_credentials" 0 0 0 0 0 [];
    (* cli/tests/daemon_telemetry.rs *)
    lf "cli/tests/daemon_telemetry.rs" "foreground_update_honors_metrics_exporter_and_reports_unconfirmed" 7 1 0 0 0
      [
        (Context, "metric requests", 0);
        (Context, "metric attributes", 0);
      ];
    (* cli/tests/debug_clear_memories.rs *)
    lf "cli/tests/debug_clear_memories.rs" "debug_clear_memories_resets_state_and_removes_memory_dir" 14 9 0 0 0 [];
    lf "cli/tests/debug_clear_memories.rs" "debug_clear_memories_resets_memories_db_without_state_db" 8 5 0 0 0 [];
    (* cli/tests/debug_models.rs *)
    lf "cli/tests/debug_models.rs" "debug_models_bundled_prints_json" 5 0 0 0 0 [];
    lf "cli/tests/debug_models.rs" "debug_models_default_prints_json_without_auth" 5 0 0 0 0 [];
    (* cli/tests/delete.rs *)
    lf "cli/tests/delete.rs" "missing_session_fails_before_delete_confirmation" 2 0 0 0 0 [];
    (* cli/tests/doctor_enterprise_network.rs *)
    lf "cli/tests/doctor_enterprise_network.rs" "network_only_selects_checks_without_database_or_mcp_scans" 7 1 0 1 0
      [
        (Assert, "{report:#}", 0);
      ];
    lf "cli/tests/doctor_enterprise_network.rs" "network_only_reports_recoverable_config_warnings_and_effective_config" 13 1 0 0 0
      [
        (Assert, "{baseline_report:#}", 0);
        (Assert, "{report:#}", 0);
        (Context, "missing startup-warning count", 0);
        (Context, "missing recoverable OTEL config warning", 0);
      ];
    lf "cli/tests/doctor_enterprise_network.rs" "network_only_config_failure_does_not_guess_probe_targets" 5 0 0 0 0 [];
    lf "cli/tests/doctor_enterprise_network.rs" "network_only_human_output" 4 1 0 0 0 [ (Assert, "{stdout}", 0) ];
    lf "cli/tests/doctor_enterprise_network.rs" "network_only_config_failure_human_output" 6 0 0 0 0
      [
        (Assert, "{stdout}", 0);
      ];
    lf "cli/tests/doctor_enterprise_network.rs" "doctor_reports_cloud_filesystem_policy_and_rejects_invalid_requirements" 12 0 0 1 0
      [
        (Assert_eq, "{config:#}", 0);
      ];
    lf "cli/tests/doctor_enterprise_network.rs" "invalid_custom_ca_falls_back_to_system_roots" 6 0 0 1 0
      [
        (Context, "failed to run the doctor with an invalid custom CA", 0);
      ];
    lf "cli/tests/doctor_enterprise_network.rs" "doctor_reports_macos_system_proxy_configuration_and_policy" 4 0 0 0 0 [];
    (* cli/tests/doctor_path_safety.rs *)
    lf "cli/tests/doctor_path_safety.rs" "startup_and_doctor_do_not_execute_path_helpers" 5 0 0 0 0
      [
        (Assert, "startup executed a PATH helper", 0);
        (Assert, "doctor executed a PATH helper", 0);
      ];
    lf "cli/tests/doctor_path_safety.rs" "non_interactive_dumb_terminal_preserves_other_doctor_failures" 4 0 0 0 0 [];
    lf "cli/tests/doctor_path_safety.rs" "doctor_reports_failed_database_paths" 13 0 0 0 0 [];
    lf "cli/tests/doctor_path_safety.rs" "doctor_redacts_failed_database_paths_in_json" 10 0 0 0 0 [];
    lf "cli/tests/doctor_path_safety.rs" "doctor_reports_only_safe_config_error_metadata" 11 0 0 0 0
      [
        (Expect, "config check", 0);
      ];
    lf "cli/tests/doctor_path_safety.rs" "doctor_reports_configured_tui_mode" 4 0 0 0 0 [];
    lf "cli/tests/doctor_path_safety.rs" "doctor_reports_configured_filesystem_paths" 9 0 0 0 0
      [
        (Expect, "path details", 0);
        (Expect, "path details", 0);
        (Expect, "scalar path detail", 0);
      ];
    lf "cli/tests/doctor_path_safety.rs" "filesystem_probe_does_not_load_configuration" 4 0 0 0 0 [];
    lf "cli/tests/doctor_path_safety.rs" "interactive_tmux_startup_does_not_execute_workspace_helpers" 11 3 2 0 0
      [
        (Bail, "TUI exited before trust prompt", 0);
        (Anyhow, "trust prompt timed out: {}", 1);
        (With_context, "TUI did not exit after declining directory trust: {}", 1);
        (Assert, "expected safe Ghostty/tmux keyboard flags: {output}", 0);
        (Assert, "interactive startup executed a workspace helper", 0);
      ];
    lf "cli/tests/doctor_path_safety.rs" "feedback_with_logs_does_not_execute_path_helpers" 9 5 0 0 0
      [
        (Assert, "feedback executed a PATH helper", 0);
      ];
    (* cli/tests/exec_mcp_shutdown.rs *)
    lf "cli/tests/exec_mcp_shutdown.rs" "exec_cleans_up_stdio_mcp_grandchildren" 9 2 0 0 0
      [
        (Context, "stdio MCP grandchild survived codex exec", 0);
      ];
    (* cli/tests/exec_server.rs *)
    lf "cli/tests/exec_server.rs" "strict_config_rejects_unknown_config_fields_for_exec_server" 3 0 0 0 0 [];
    lf "cli/tests/exec_server.rs" "local_exec_server_ignores_invalid_config_without_strict_config" 3 0 0 0 0 [];
    lf "cli/tests/exec_server.rs" "local_exec_server_projects_global_mxc_preference" 18 5 0 0 0
      [
        (Anyhow, "could not convert home to file URL", 0);
        (Context, "exec-server stdin", 0);
        (Context, "exec-server stdout", 0);
        (Context, "executor CLI config read timed out", 0);
        (Context, "config layers", 0);
        (Context, "session flags", 0);
        (Context, "session TOML", 0);
      ];
    lf "cli/tests/exec_server.rs" "local_exec_server_accepts_concurrent_requests_flag" 2 0 0 0 0 [];
    lf "cli/tests/exec_server.rs" "local_exec_server_allows_disabled_parent_lifetime_environment_variable" 2 0 0 0 0 [];
    lf "cli/tests/exec_server.rs" "remote_exec_server_pat_follows_stored_rotation" 0 0 0 0 0 [];
    lf "cli/tests/exec_server.rs" "remote_exec_server_pat_rejects_account_switch" 0 0 0 0 0 [];
    lf "cli/tests/exec_server.rs" "remote_exec_server_pat_stops_using_removed_credentials" 0 0 0 0 0 [];
    lf "cli/tests/exec_server.rs" "remote_exec_server_pat_reuses_metadata_during_authapi_outage" 0 0 0 0 0 [];
    lf "cli/tests/exec_server.rs" "remote_exec_server_pat_recovers_after_replacement_metadata_outage" 0 0 0 0 0 [];
    lf "cli/tests/exec_server.rs" "remote_exec_server_pat_recovers_after_replacement_metadata_timeout" 0 0 0 0 0 [];
    lf "cli/tests/exec_server.rs" "remote_exec_server_gracefully_stops_when_parent_stdin_closes" 38 5 1 0 0
      [
        (Anyhow, "remote exec-server stdin was not piped", 0);
        (Context, "failed to wait for remote exec-server", 0);
        (Anyhow, "remote exec-server exited before connecting: {status}", 0);
        (Context, "remote executor failed to attach (registration requests: {registration_requests:?}, child status: {child_status:?}); stderr: {stderr}", 0);
        (Context, "harness failed to attach", 0);
        (Context, "remote harness did not connect", 0);
        (Anyhow, "could not convert cwd to file URL", 0);
        (Anyhow, "remote exec-server did not exit after stdin closed", 0);
        (Anyhow, "failed to read OTLP collector requests", 0);
      ];
    lf "cli/tests/exec_server.rs" "forward_rejects_stdin_credentials_on_opposite_sides_of_subcommand" 7 0 0 0 0
      [
        (Context, "credential pipe", 0);
        (Context, "exec-server waited for a credential", 0);
      ];
    lf "cli/tests/exec_server.rs" "remote_exec_server_scoped_credentials_authenticate_only_register_and_validate" 34 8 0 1 0
      [
        (Context, "credential stdin was not piped", 0);
        (Context, "executor did not reach rendezvous", 0);
        (Assert, "registry authentication must not be sent in the WebSocket handshake", 0);
        (Context, "executor WebSocket handshake did not complete", 0);
        (Context, "harness timed out", 0);
        (Context, "registry requests", 0);
        (Assert, "unexpected registry credential header {name}", 0);
        (Context, "missing re-registration", 0);
        (Context, "executor did not re-register with the rotated parent credential", 0);
        (Context, "stdin EOF did not stop executor", 0);
        (Context, "telemetry requests", 0);
      ];
    lf "cli/tests/exec_server.rs" "remote_exec_server_scoped_credentials_never_fall_back_for_another_environment" 10 1 0 0 0
      [
        (Context, "credential stdin was not piped", 0);
        (Context, "invalid scoped frame did not stop executor", 0);
        (Context, "registry requests", 0);
      ];
    lf "cli/tests/exec_server.rs" "local_exec_server_flushes_telemetry_on_stdio_disconnect" 19 7 0 0 0
      [
        (Anyhow, "could not convert cwd to file URL", 0);
        (Anyhow, "exec-server stdin was not piped", 0);
        (Anyhow, "exec-server stdout was not piped", 0);
        (Anyhow, "exec-server subprocess timed out", 0);
        (Anyhow, "failed to read OTLP collector requests", 0);
      ];
    lf "cli/tests/exec_server.rs" "local_exec_server_exits_successfully_on_sigterm" 6 0 0 0 0
      [
        (Expect, "child stdout", 0);
        (Assert, "{listen_url}", 0);
        (Expect, "listen URL should use ws://", 0);
        (Assert, "exec-server did not become ready at {listen_url}", 0);
        (Assert, "{status}", 0);
      ];
    (* cli/tests/exec_server/auth_refresh_tests.rs *)
    lf "cli/tests/exec_server/auth_refresh_tests.rs" "executor_startup_rejects_agent_identity_before_cloud_config" 8 2 0 1 0
      [
        (Bail, "expected Agent Identity fixture", 0);
        (Assert, "{stderr}", 0);
      ];
    lf "cli/tests/exec_server/auth_refresh_tests.rs" "noise_executor_refreshes_on_401_and_reloads_rotated_credentials" 15 8 0 4 0 [];
    (* cli/tests/exec_server/pid_namespace_tests.rs *)
    lf "cli/tests/exec_server/pid_namespace_tests.rs" "pid_inheritance_is_startup_only_for_process_and_filesystem_helpers" 29 11 2 0 0
      [
        (Context, "executor stdin", 0);
        (Context, "executor stdout", 0);
      ];
    (* cli/tests/exec_server_websocket_auth.rs *)
    lf "cli/tests/exec_server_websocket_auth.rs" "exec_server_websocket_auth_gates_rpc_connections" 22 6 0 0 0
      [
        (Context, "stdout", 0);
        (Context, "listener exited before startup", 0);
        (Expect_err, "reject unauthorized upgrade", 0);
        (Bail, "expected HTTP rejection, got {error}", 0);
        (Context, "initialize response", 0);
        (Assert, "{response}", 0);
        (Assert, "{response}", 0);
      ];
    lf "cli/tests/exec_server_websocket_auth.rs" "exec_server_websocket_auth_rejects_inapplicable_transports" 2 0 0 0 0 [];
    lf "cli/tests/exec_server_websocket_auth.rs" "exec_server_websocket_auth_rejects_invalid_configuration" 2 0 0 0 0 [];
    lf "cli/tests/exec_server_websocket_auth.rs" "app_server_executor_auth_supports_tokens_and_legacy_configuration" 22 14 0 0 0
      [
        (Context, "executor stdout", 0);
        (Context, "executor exited", 0);
        (Assert, "{source:?} should reach the executor", 0);
      ];
    (* cli/tests/execpolicy.rs *)
    lf "cli/tests/execpolicy.rs" "execpolicy_check_matches_expected_json" 6 0 0 0 0
      [
        (Expect, "policy path should have a parent", 0);
        (Expect, "policy path should be valid UTF-8", 0);
      ];
    lf "cli/tests/execpolicy.rs" "execpolicy_check_includes_justification_when_present" 6 0 0 0 0
      [
        (Expect, "policy path should have a parent", 0);
        (Expect, "policy path should be valid UTF-8", 0);
      ];
    (* cli/tests/features.rs *)
    lf "cli/tests/features.rs" "reviewer_migration_accounts_for_the_approval_preset_on_either_side_of_exec" 3 0 0 0 0 [];
    lf "cli/tests/features.rs" "config_overrides_reject_new_fields_even_without_strict_config" 2 0 0 0 0 [];
    lf "cli/tests/features.rs" "mcp_list_reports_invalid_keybinding_reason" 4 0 0 0 0 [];
    lf "cli/tests/features.rs" "interactive_validates_config_before_requiring_terminal" 3 0 0 0 0 [];
    lf "cli/tests/features.rs" "interactive_remote_default_preserves_remote_working_directory_before_requiring_terminal" 4 0 0 0 0 [];
    lf "cli/tests/features.rs" "features_enable_writes_feature_flag_to_config" 3 0 0 0 0 [];
    lf "cli/tests/features.rs" "features_disable_writes_feature_flag_to_config" 3 0 0 0 0 [];
    lf "cli/tests/features.rs" "features_enable_under_development_feature_prints_warning" 2 0 0 0 0 [];
    lf "cli/tests/features.rs" "features_list_is_sorted_alphabetically_by_feature_name" 3 0 0 0 0
      [
        (Expect, "feature list output should contain aligned columns", 0);
      ];
    lf "cli/tests/features.rs" "features_list_honors_cloud_managed_feature_requirements" 10 1 1 1 0
      [
        (Context, "feature list should include fast_mode", 0);
        (Context, "feature list should include in_app_voice", 0);
      ];
    lf "cli/tests/features.rs" "cloud_exec_preserves_chatgpt_login_when_an_api_key_is_exported" 7 0 0 0 0
      [
        (Assert, "{error}", 0);
      ];
    lf "cli/tests/features.rs" "cloud_launch_uses_the_interactive_terminal_with_or_without_a_prompt" 2 0 0 0 0 [];
    lf "cli/tests/features.rs" "cloud_launch_rejects_overrides_that_cannot_apply_to_a_saved_thread" 2 0 0 0 0 [];
    lf "cli/tests/features.rs" "cloud_resume_rejects_include_non_interactive_before_connecting" 3 0 0 0 0 [];
    lf "cli/tests/features.rs" "cloud_launch_rejects_unsupported_execution_settings_before_connecting" 3 0 0 0 0 [];
    lf "cli/tests/features.rs" "remote_start_rejects_add_dir_before_connecting" 3 0 0 0 0 [];
    lf "cli/tests/features.rs" "remote_start_rejects_writable_root_overrides_before_connecting" 3 0 0 0 0 [];
    lf "cli/tests/features.rs" "remote_start_allows_network_access_overrides_before_requiring_terminal" 2 0 0 0 0 [];
    lf "cli/tests/features.rs" "no_daemon_rejects_queue_and_explicit_remote_targets" 2 0 0 0 0 [];
    (* cli/tests/login.rs *)
    lf "cli/tests/login.rs" "git_credential_advertises_authtype_before_login" 2 0 0 0 0 [];
    lf "cli/tests/login.rs" "git_credential_reads_only_the_first_record" 2 0 0 0 0 [];
    lf "cli/tests/login.rs" "git_credential_declines_personal_access_tokens_without_a_lookup" 3 0 0 0 0 [];
    lf "cli/tests/login.rs" "login_with_api_key_reads_stdin_and_writes_auth_json" 7 0 0 0 0 [];
    lf "cli/tests/login.rs" "api_key_auth_commands_work_when_log_dir_is_unavailable" 7 0 0 0 0 [];
    lf "cli/tests/login.rs" "login_status_reports_auth_storage_errors" 4 0 0 0 0 [];
    lf "cli/tests/login.rs" "login_status_validates_configured_workload_identity" 3 0 0 0 0 [];
    lf "cli/tests/login.rs" "login_status_explains_unsupported_workload_identity_routing" 3 0 0 0 0 [];
    lf "cli/tests/login.rs" "logout_clears_only_the_selected_bedrock_provider" 8 0 0 0 0
      [
        (Expect, "config should be a table", 0);
        (Expect, "selected Bedrock provider should be a table", 0);
      ];
    lf "cli/tests/login.rs" "logout_attempts_enterprise_cleanup_for_personal_tokens_and_agent_identities" 7 1 0 0 0
      [
        (Bail, "expected Agent Identity fixture", 0);
      ];
    lf "cli/tests/login.rs" "logout_survives_enterprise_cleanup_failure_with_xaa_disabled" 12 0 0 2 0 [];
    lf "cli/tests/login.rs" "login_with_access_token_rejects_invalid_jwt" 3 0 0 0 0 [];
    lf "cli/tests/login.rs" "debug_prompt_input_follows_authenticated_attribution_setting" 6 0 0 1 0 [];
    lf "cli/tests/login.rs" "device_login_revokes_existing_auth_before_requesting_new_tokens" 8 0 0 4 0
      [
        (Context, "failed to read mock OAuth requests", 0);
        (Context, "revoke request should be JSON", 0);
      ];
    (* cli/tests/marketplace_add.rs *)
    lf "cli/tests/marketplace_add.rs" "marketplace_add_git_source_cleans_staging_after_failures" 15 0 0 0 0 [];
    lf "cli/tests/marketplace_add.rs" "marketplace_add_local_directory_source" 7 0 0 0 0 [];
    lf "cli/tests/marketplace_add.rs" "marketplace_add_json_prints_add_outcome" 7 0 0 0 0 [];
    lf "cli/tests/marketplace_add.rs" "marketplace_add_rejects_local_manifest_file_source" 4 0 0 0 0 [];
    lf "cli/tests/marketplace_add.rs" "marketplace_add_rejects_sparse_for_local_directory_source" 4 0 0 0 0 [];
    (* cli/tests/marketplace_remove.rs *)
    lf "cli/tests/marketplace_remove.rs" "marketplace_remove_deletes_config_and_installed_root" 5 0 0 0 0 [];
    lf "cli/tests/marketplace_remove.rs" "marketplace_remove_json_prints_remove_outcome" 6 0 0 0 0 [];
    lf "cli/tests/marketplace_remove.rs" "marketplace_remove_rejects_unknown_marketplace" 2 0 0 0 0 [];
    lf "cli/tests/marketplace_remove.rs" "marketplace_remove_preserves_marketplace_referenced_by_session_config" 7 0 0 0 0 [];
    (* cli/tests/marketplace_upgrade.rs *)
    lf "cli/tests/marketplace_upgrade.rs" "marketplace_upgrade_runs_under_plugin" 5 0 0 0 0 [];
    lf "cli/tests/marketplace_upgrade.rs" "marketplace_upgrade_json_prints_upgrade_outcome" 12 0 0 0 0 [];
    lf "cli/tests/marketplace_upgrade.rs" "marketplace_upgrade_no_longer_runs_at_top_level" 2 0 0 0 0 [];
    (* cli/tests/mcp_add_remove.rs *)
    lf "cli/tests/mcp_add_remove.rs" "add_and_remove_server_updates_global_config" 7 3 0 0 0
      [
        (Expect, "server should exist", 0);
        (Panic, "unexpected transport: {other:?}", 0);
      ];
    lf "cli/tests/mcp_add_remove.rs" "npm_server_names_round_trip_through_cli" 10 2 0 0 0 [];
    lf "cli/tests/mcp_add_remove.rs" "disabled_oauth_store_skips_local_login_and_reports_skipped_logout" 10 3 0 0 0 [];
    lf "cli/tests/mcp_add_remove.rs" "add_and_login_discover_oauth_through_configured_http_proxy" 11 3 0 0 0
      [
        (Assert, "mock OAuth registration should terminate the automatic login", 0);
        (Assert, "mock OAuth registration should terminate the explicit login", 0);
        (Expect, "mock proxy should record OAuth requests", 0);
      ];
    lf "cli/tests/mcp_add_remove.rs" "profile_mcp_reports_legacy_profile_migration" 3 0 0 0 0 [];
    lf "cli/tests/mcp_add_remove.rs" "add_with_env_preserves_key_order_and_values" 3 1 0 0 0
      [
        (Expect, "server should exist", 0);
        (Panic, "unexpected transport: {other:?}", 0);
      ];
    lf "cli/tests/mcp_add_remove.rs" "add_streamable_http_without_manual_token" 4 1 0 0 0
      [
        (Expect, "github server should exist", 0);
        (Panic, "unexpected transport: {other:?}", 0);
      ];
    lf "cli/tests/mcp_add_remove.rs" "add_rejects_blank_client_credentials_before_saving" 5 1 0 0 0 [];
    lf "cli/tests/mcp_add_remove.rs" "add_streamable_http_with_custom_env_var" 3 1 0 0 0
      [
        (Expect, "issues server should exist", 0);
        (Panic, "unexpected transport: {other:?}", 0);
      ];
    lf "cli/tests/mcp_add_remove.rs" "add_streamable_http_with_oauth_options" 3 1 0 0 0
      [
        (Expect, "oauth server should exist", 0);
      ];
    lf "cli/tests/mcp_add_remove.rs" "add_persists_issuer_bound_callback_before_starting_oauth" 6 2 0 0 0
      [
        (Expect, "persist concurrent MCP server during discovery", 0);
      ];
    lf "cli/tests/mcp_add_remove.rs" "add_streamable_http_rejects_removed_flag" 3 1 0 0 0 [];
    lf "cli/tests/mcp_add_remove.rs" "add_cant_add_command_and_url" 3 1 0 0 0 [];
    (* cli/tests/mcp_list.rs *)
    lf "cli/tests/mcp_list.rs" "list_shows_empty_state" 4 0 0 0 0 [];
    lf "cli/tests/mcp_list.rs" "api_key_auth_exposes_api_curated_plugin_mcp_servers" 7 0 0 0 0 [];
    lf "cli/tests/mcp_list.rs" "list_discovers_local_oauth_server_through_environment_proxy" 15 1 1 0 0
      [
        (Assert, "mcp list failed: {}", 1);
        (Expect, "OAuth discovery proxy thread should finish", 0);
        (Assert_eq, "OAuth discovery failed after proxy requests {proxy_requests:?}; stderr: {}", 1);
      ];
    lf "cli/tests/mcp_list.rs" "list_reports_unknown_auth_status_when_oauth_discovery_is_rate_limited" 3 1 0 1 0 [];
    lf "cli/tests/mcp_list.rs" "list_with_macos_proxy_resolution_does_not_panic" 5 1 0 1 0
      [
        (Assert, "macOS proxy resolution should not panic with respect_system_proxy={respect_system_proxy}: {}", 1);
      ];
    lf "cli/tests/mcp_list.rs" "list_and_get_render_expected_output" 15 1 0 0 0
      [
        (Expect, "docs server should exist after add", 0);
        (Panic, "unexpected transport: {other:?}", 0);
      ];
    lf "cli/tests/mcp_list.rs" "get_reports_removal_scope_for_profile_servers" 7 0 0 0 0
      [
        (Expect, "expected server details", 0);
      ];
    lf "cli/tests/mcp_list.rs" "list_and_get_redact_http_headers_helper" 10 0 0 0 0
      [
        (Expect, "server name", 0);
        (Expect, "auth status", 0);
      ];
    lf "cli/tests/mcp_list.rs" "get_disabled_server_shows_single_line" 7 1 0 0 0
      [
        (Expect, "docs server should exist after add", 0);
      ];
    (* cli/tests/mcp_login.rs *)
    lf "cli/tests/mcp_login.rs" "no_browser_exchanges_pasted_callback_and_saves_credentials" 1 1 0 0 0 [];
    lf "cli/tests/mcp_login.rs" "no_browser_prefers_challenge_scopes_for_preregistered_client" 1 1 0 0 0 [];
    lf "cli/tests/mcp_login.rs" "no_browser_exchanges_pasted_callback_with_client_secret" 1 1 0 0 0 [];
    lf "cli/tests/mcp_login.rs" "add_persists_client_secret_for_subsequent_login_without_disclosure" 8 3 0 0 0 [];
    lf "cli/tests/mcp_login.rs" "no_browser_rejects_invalid_callbacks_without_exchanging_tokens" 8 4 0 0 0
      [
        (Context, "missing stdin", 0);
        (Assert, "accepted invalid {field}: {value:?}", 0);
        (Assert, "callback error leaked {secret}: {stderr}", 0);
        (Context, "missing requests", 0);
      ];
    lf "cli/tests/mcp_login.rs" "no_browser_accepts_http_callback_while_terminal_input_remains_open" 9 5 0 0 0
      [
        (Context, "missing stdin", 0);
        (Context, "missing callback port", 0);
        (Context, "missing callback query", 0);
        (Assert, "{}", 1);
      ];
    lf "cli/tests/mcp_login.rs" "no_browser_retries_rejected_discovered_scopes_with_pasteback" 12 6 0 0 0
      [
        (Context, "missing stdin", 0);
        (Context, "missing stdin", 0);
        (Assert, "{}", 1);
        (Context, "missing requests", 0);
      ];
    lf "cli/tests/mcp_login.rs" "no_browser_sigint_cancels_token_exchange_after_pasted_or_http_callback" 15 5 0 1 0
      [
        (Context, "missing stdin", 0);
        (Context, "missing callback port", 0);
        (Context, "missing callback query", 0);
        (Context, "token exchange never started", 0);
        (Context, "login exited before SIGINT", 0);
        (With_context, "SIGINT did not cancel {callback_delivery} callback token exchange", 0);
        (Assert, "SIGINT login unexpectedly succeeded", 0);
      ];
    (* cli/tests/migrate_nfs_db.rs *)
    lf "cli/tests/migrate_nfs_db.rs" "migration_requires_consent_and_preserves_shared_database_mode" 20 5 0 0 0
      [
        (Assert, "ACL loss must be disclosed before consent, including for 0600 files", 0);
      ];
    (* cli/tests/plugin_cli.rs *)
    lf "cli/tests/plugin_cli.rs" "marketplace_list_shows_configured_marketplace_names" 2 0 0 0 0 [];
    lf "cli/tests/plugin_cli.rs" "marketplace_list_json_prints_configured_marketplaces" 3 0 0 0 0 [];
    lf "cli/tests/plugin_cli.rs" "marketplace_list_json_includes_configured_git_marketplace_source" 7 0 0 0 0 [];
    lf "cli/tests/plugin_cli.rs" "marketplace_list_json_keys_configured_source_by_root" 9 0 0 0 0 [];
    lf "cli/tests/plugin_cli.rs" "marketplace_list_includes_home_marketplace_when_present" 5 0 0 0 0 [];
    lf "cli/tests/plugin_cli.rs" "marketplace_list_includes_root_when_plugins_are_filtered_out" 2 0 0 0 0 [];
    lf "cli/tests/plugin_cli.rs" "marketplace_list_fails_when_configured_marketplace_snapshot_is_missing" 2 0 0 0 0 [];
    lf "cli/tests/plugin_cli.rs" "marketplace_list_fails_when_configured_marketplace_name_is_invalid" 2 0 0 0 0 [];
    lf "cli/tests/plugin_cli.rs" "marketplace_list_fails_when_configured_local_marketplace_source_is_missing" 2 0 0 0 0 [];
    lf "cli/tests/plugin_cli.rs" "marketplace_list_fails_when_home_marketplace_is_malformed" 6 0 0 0 0 [];
    lf "cli/tests/plugin_cli.rs" "marketplace_list_fails_when_configured_marketplace_snapshot_is_malformed" 2 0 0 0 0 [];
    lf "cli/tests/plugin_cli.rs" "plugin_list_prints_plugins_in_a_table" 2 0 0 0 0 [];
    lf "cli/tests/plugin_cli.rs" "plugin_list_succeeds_when_stdout_closes_early" 0 0 0 0 0 [];
    lf "cli/tests/plugin_cli.rs" "plugin_list_json_succeeds_when_stdout_closes_early" 0 0 0 0 0 [];
    lf "cli/tests/plugin_cli.rs" "plugin_list_json_prints_available_plugins_when_requested" 3 0 0 0 0 [];
    lf "cli/tests/plugin_cli.rs" "plugin_list_json_includes_configured_git_marketplace_source" 7 0 0 0 0 [];
    lf "cli/tests/plugin_cli.rs" "plugin_list_json_prints_installed_plugins" 4 0 0 0 0 [];
    lf "cli/tests/plugin_cli.rs" "plugin_list_available_requires_json" 2 0 0 0 0 [];
    lf "cli/tests/plugin_cli.rs" "plugin_list_shows_installed_version_when_plugin_is_installed" 3 0 0 0 0 [];
    lf "cli/tests/plugin_cli.rs" "plugin_list_excludes_unconfigured_repo_local_marketplaces" 2 0 0 0 0 [];
    lf "cli/tests/plugin_cli.rs" "plugin_list_fails_when_configured_marketplace_snapshot_is_missing" 2 0 0 0 0 [];
    lf "cli/tests/plugin_cli.rs" "plugin_list_ignores_implicit_system_marketplace_roots_without_manifests" 2 0 0 0 0 [];
    lf "cli/tests/plugin_cli.rs" "plugin_list_fails_for_custom_marketplace_under_system_root" 2 0 0 0 0 [];
    lf "cli/tests/plugin_cli.rs" "plugin_list_hides_version_for_cached_but_unconfigured_plugin" 4 0 0 0 0 [];
    lf "cli/tests/plugin_cli.rs" "plugin_add_and_remove_updates_installed_plugin_config" 5 0 0 0 0 [];
    lf "cli/tests/plugin_cli.rs" "plugin_add_json_prints_install_outcome" 4 0 0 0 0 [];
    lf "cli/tests/plugin_cli.rs" "plugin_remove_json_prints_remove_outcome" 4 0 0 0 0 [];
    lf "cli/tests/plugin_cli.rs" "plugin_add_rejects_unconfigured_repo_local_marketplaces" 2 0 0 0 0 [];
    lf "cli/tests/plugin_cli.rs" "plugin_add_fails_when_configured_marketplace_snapshot_is_malformed" 2 0 0 0 0 [];
    lf "cli/tests/plugin_cli.rs" "plugin_add_reinstalls_from_configured_marketplace_snapshot" 3 0 0 0 0 [];
    lf "cli/tests/plugin_cli.rs" "plugin_remove_works_after_marketplace_is_removed" 5 0 0 0 0 [];
    lf "cli/tests/plugin_cli.rs" "plugin_add_rejects_cached_plugins_without_authorizing_marketplace_snapshot" 4 0 0 0 0 [];
    lf "cli/tests/plugin_cli.rs" "remote_plugin_list_json_reads_only_the_installed_inventory" 5 3 0 2 0 [];
    lf "cli/tests/plugin_cli.rs" "remote_plugin_list_json_falls_back_to_catalog_for_missing_version" 3 2 0 1 0 [];
    lf "cli/tests/plugin_cli.rs" "remote_plugin_listing_replaces_local_curated_catalog" 13 7 0 0 0
      [
        (Assert, "{table}", 0);
      ];
    lf "cli/tests/plugin_cli.rs" "remote_plugin_listing_preserves_local_curated_only_when_fetch_fails" 7 4 0 0 0
      [
        (Assert_eq, "catalog response status: {status}", 0);
        (Assert_eq, "catalog response status: {status}", 0);
      ];
    lf "cli/tests/plugin_cli.rs" "remote_plugin_add_list_and_remove" 14 7 0 3 0
      [
        (Assert, "cache must exist before backend install", 0);
        (Assert_eq, "installing a cached name must not refetch the catalog", 0);
      ];
    lf "cli/tests/plugin_cli.rs" "remote_plugin_add_refreshes_cached_catalog_on_name_miss" 7 3 0 4 0
      [
        (Assert_eq, "normal listing must keep using the fresh catalog cache", 0);
      ];
    lf "cli/tests/plugin_cli.rs" "remote_plugin_add_limits_catalog_refresh_without_mutation" 11 3 0 1 0
      [
        (Assert, "{stderr}", 0);
      ];
    lf "cli/tests/plugin_cli.rs" "remote_plugin_install_checks_policy_and_bundle_before_mutation" 3 2 0 0 0
      [
        (Assert, "{stderr}", 0);
        (Assert_eq, "installation policy and bundle failures must not refetch the catalog", 0);
      ];
    lf "cli/tests/plugin_cli.rs" "remote_plugin_listing_uses_collection_when_remote_catalog_is_disabled" 11 6 0 0 0 [];
    (* cli/tests/queue.rs *)
    lf "cli/tests/queue.rs" "queue_submits_message_to_remote_app_server" 2 1 0 0 0 [ (Assert, "{}", 1) ];
    lf "cli/tests/queue.rs" "queue_succeeds_when_another_server_owns_the_thread" 3 1 0 0 0 [ (Assert, "{}", 1) ];
    lf "cli/tests/queue.rs" "queue_does_not_fallback_from_unsupported_explicit_remote" 2 1 0 0 0 [];
    lf "cli/tests/queue.rs" "queue_rejects_empty_message" 2 0 0 0 0 [];
    lf "cli/tests/queue.rs" "queue_rejects_unsupported_options" 4 0 0 0 0 [ (Assert, "{args:?}: {stderr}", 0) ];
    lf "cli/tests/queue.rs" "exec_keeps_saved_approval_settings_for_local_and_remote" 44 29 0 0 0
      [
        (Assert, "{args:?}: {stderr}", 0);
        (Assert_eq, "{args:?}: {stderr}", 0);
        (Context, "missing denied tool output", 0);
        (Assert, "{args:?}: {denied}", 0);
      ];
    lf "cli/tests/queue.rs" "remote_session_commands_with_workload_identity_use_server_auth" 35 13 2 0 0
      [
        (Assert, "{}", 1);
        (Bail, "app server disconnected before the queued turn completed", 0);
        (Context, "queued message did not reach the model", 0);
        (Assert, "{}", 1);
        (Context, "missing remote exec header", 0);
        (Assert, "{args:?}: {}", 1);
        (Assert_eq, "{args:?}: archived={archived}", 0);
        (Assert, "{}", 1);
        (Context, "resumed queued turn did not finish before deletion", 0);
      ];
    lf "cli/tests/queue.rs" "remote_exec_rejects_conflicting_endpoints" 3 0 0 0 0 [];
    lf "cli/tests/queue.rs" "tui_session_commands_reject_conflicting_remotes_before_token_lookup" 3 0 0 0 0
      [
        (Assert, "{command}: {stderr}", 0);
        (Assert, "{command}: {stderr}", 0);
      ];
    lf "cli/tests/queue.rs" "remote_session_commands_validate_config" 5 0 0 0 0
      [
        (Assert, "{command:?}, {config:?}: {stderr}", 0);
      ];
    lf "cli/tests/queue.rs" "queue_rejects_local_daemon_that_does_not_support_queueing" 14 3 0 0 1
      [
        (Context, "missing socket parent", 0);
      ];
    lf "cli/tests/queue.rs" "queue_rejects_overrides_that_bypass_local_daemon" 0 0 0 0 0 [];
    lf "cli/tests/queue.rs" "queue_rejects_fallback_when_daemon_refuses_handshake" 0 0 0 0 0 [];
    (* cli/tests/remote_exec.rs *)
    lf "cli/tests/remote_exec.rs" "remote_exec_forwards_model_and_effort_and_preserves_omitted_settings" 25 6 1 0 0
      [
        (Context, "empty bundled catalog", 0);
        (Bail, "app server disconnected before the initial turn completed", 0);
        (Assert, "{}", 1);
        (Context, "missing thread id", 0);
        (Context, "missing rollout path", 0);
        (Context, "empty rollout", 0);
        (Context, "missing inference request", 0);
      ];
    lf "cli/tests/remote_exec.rs" "remote_exec_rejects_invalid_or_unrelated_overrides_before_connecting" 3 0 0 0 0
      [
        (Assert, "{}", 1);
      ];
    (* cli/tests/rollout_trace.rs *)
    lf "cli/tests/rollout_trace.rs" "enabled_recording_cannot_silently_fail_to_start" 16 8 0 0 0 [];
    lf "cli/tests/rollout_trace.rs" "accepted_output_survives_success_and_stream_failure" 15 6 0 0 0 [];
    lf "cli/tests/rollout_trace.rs" "accepted_output_survives_interruption_and_shutdown" 14 8 0 0 0 [];
    (* cli/tests/sandbox_cloud_config.rs *)
    lf "cli/tests/sandbox_cloud_config.rs" "sandbox_fetches_and_enforces_cloud_managed_permission_profile" 3 1 1 0 0 [];
    lf "cli/tests/sandbox_cloud_config.rs" "sandbox_loads_cloud_provider_for_cua_style_invocation" 1 1 0 0 0 [];
    lf "cli/tests/sandbox_cloud_config.rs" "credential_masking_keeps_files_unchanged_without_file_opt_in" 6 1 2 0 0
      [
        (Context, "missing child output", 0);
      ];
    lf "cli/tests/sandbox_cloud_config.rs" "sandbox_masks_a_credential_file_read_by_path_and_redirected_stdin" 12 1 2 0 0 [];
    lf "cli/tests/sandbox_cloud_config.rs" "conflicting_file_rules_do_not_append_a_diagnostic_to_the_credential" 9 0 0 0 0 [];
    (* cli/tests/sandbox_network_proxy.rs *)
    lf "cli/tests/sandbox_network_proxy.rs" "sandbox_with_network_proxy_blocks_direct_loopback_access" 7 0 1 0 0
      [
        (Assert_eq, "expected direct loopback access to be blocked; status={:?}; stdout={}; stderr={}", 3);
      ];
    lf "cli/tests/sandbox_network_proxy.rs" "sandbox_with_network_proxy_allows_explicit_loopback_access" 7 1 1 0 0
      [
        (Assert, "expected allowlisted loopback access to succeed; status={:?}; stdout={}; stderr={}", 3);
      ];
    (* cli/tests/sandbox_tty.rs *)
    lf "cli/tests/sandbox_tty.rs" "sandbox_blocks_terminal_input_injection" 4 1 1 0 0
      [
        (Assert, "{availability:?}", 0);
      ];
    (* cli/tests/sandbox_uninstall.rs *)
    lf "cli/tests/sandbox_uninstall.rs" "uninstall_help_and_invalid_arguments_preserve_user_data" 7 0 0 0 0 [];
    (* cli/tests/shared_sandbox_launcher.rs *)
    lf "cli/tests/shared_sandbox_launcher.rs" "terminal_resume_credentials_stay_out_of_sandbox_children" 4 0 1 0 0 [];
    lf "cli/tests/shared_sandbox_launcher.rs" "launcher_accepts_socket_backed_controller_stdio" 14 3 0 0 0
      [
        (Context, "launcher error event", 0);
      ];
    lf "cli/tests/shared_sandbox_launcher.rs" "helper_cwd_symlinks_do_not_skip_project_config" 16 3 0 0 0
      [
        (Context, "launcher error", 0);
        (Assert, "{event}", 0);
      ];
    lf "cli/tests/shared_sandbox_launcher.rs" "helpers_cannot_write_to_each_others_roots" 8 4 1 0 0
      [
        (Assert_eq, "{event}", 0);
      ];
    lf "cli/tests/shared_sandbox_launcher.rs" "stdin_backpressure_preserves_input" 20 15 1 0 0
      [
        (Context, "output data", 0);
      ];
    lf "cli/tests/shared_sandbox_launcher.rs" "exited_ids_can_be_reused_immediately" 6 4 1 0 0 [];
    lf "cli/tests/shared_sandbox_launcher.rs" "exited_helper_preserves_output_without_waiting_for_its_descendant" 13 8 1 0 0
      [
        (Context, "stderr chunk", 0);
      ];
    lf "cli/tests/shared_sandbox_launcher.rs" "invalid_request_exits_while_controller_stdin_is_open" 6 4 0 0 0 [];
    lf "cli/tests/shared_sandbox_launcher.rs" "controller_eof_stops_a_launcher_with_blocked_output" 21 15 1 0 0
      [
        (Context, "launcher event", 0);
      ];
    (* cli/tests/statsig_startup.rs *)
    lf "cli/tests/statsig_startup.rs" "harness_startup_requests_statsig_evaluations" 19 5 1 3 0
      [
        (Unreachable, "unknown launch mode {mode}", 0);
        (Panic, "{mode} exited with {status:?} before POST {endpoint}\n{}", 1);
        (Assert, "{mode} did not POST {endpoint}\n{}", 1);
        (Expect, "app-server did not request models with runtime auth", 0);
      ];
    (* cli/tests/update.rs *)
    lf "cli/tests/update.rs" "update_does_not_start_interactive_prompt" 2 0 0 0 0 [];
    (* cli/tests/worktree.rs *)
    lf "cli/tests/worktree.rs" "terminal_queries_reply_once_across_every_split" 0 0 0 0 0 [];
    lf "cli/tests/worktree.rs" "interactive_worktree_start_and_fork_bind_owner_before_turn" 0 0 0 0 0 [];
    lf "cli/tests/worktree.rs" "daemon_worktree_start_and_fork_bind_owner_before_turn" 0 0 0 0 0 [];
    (* exec/tests/event_processor_with_json_output.rs *)
    lf "exec/tests/event_processor_with_json_output.rs" "json_reports_tool_attempts_without_thread_items" 1 0 0 0 0
      [
        (Panic, "unexpected tool events: {events:?}", 0);
      ];
    lf "exec/tests/event_processor_with_json_output.rs" "map_todo_items_preserves_text_and_completion_state" 0 0 0 0 0 [];
    lf "exec/tests/event_processor_with_json_output.rs" "session_configured_produces_thread_started_event" 0 0 0 0 0
      [
        (Expect, "thread id should parse", 0);
      ];
    lf "exec/tests/event_processor_with_json_output.rs" "turn_started_emits_turn_started_event" 0 0 0 0 0 [];
    lf "exec/tests/event_processor_with_json_output.rs" "command_execution_started_and_completed_translate_to_thread_events" 0 0 0 0 0 [];
    lf "exec/tests/event_processor_with_json_output.rs" "empty_reasoning_items_are_ignored" 0 0 0 0 0 [];
    lf "exec/tests/event_processor_with_json_output.rs" "unsupported_items_do_not_consume_synthetic_ids" 0 0 0 0 0 [];
    lf "exec/tests/event_processor_with_json_output.rs" "reasoning_items_emit_summary_not_raw_content" 0 0 0 0 0 [];
    lf "exec/tests/event_processor_with_json_output.rs" "web_search_completion_preserves_query_and_action" 0 0 0 0 0 [];
    lf "exec/tests/event_processor_with_json_output.rs" "web_search_page_actions_and_results_survive_json_output" 0 0 0 0 0
      [
        (Expect, "serialize web search events", 0);
      ];
    lf "exec/tests/event_processor_with_json_output.rs" "web_search_start_and_completion_reuse_item_id" 0 0 0 0 0
      [
        (Expect, "serialize web search event", 0);
        (Expect, "decode web search event", 0);
      ];
    lf "exec/tests/event_processor_with_json_output.rs" "mcp_tool_call_begin_and_end_emit_item_events" 0 0 0 0 0 [];
    lf "exec/tests/event_processor_with_json_output.rs" "mcp_tool_call_failure_sets_failed_status" 0 0 0 0 0 [];
    lf "exec/tests/event_processor_with_json_output.rs" "mcp_tool_call_defaults_arguments_and_preserves_structured_content" 0 0 0 0 0 [];
    lf "exec/tests/event_processor_with_json_output.rs" "collab_spawn_begin_and_end_emit_item_events" 0 0 0 0 0 [];
    lf "exec/tests/event_processor_with_json_output.rs" "file_change_completion_maps_change_kinds" 0 0 0 0 0
      [
        (Expect, "registered change path", 0);
        (Expect, "registered change path", 0);
      ];
    lf "exec/tests/event_processor_with_json_output.rs" "file_change_declined_maps_to_failed_status" 0 0 0 0 0 [];
    lf "exec/tests/event_processor_with_json_output.rs" "agent_message_item_preserves_phase_and_updates_final_message" 0 0 0 0 0
      [
        (Expect, "serialize agent message events", 0);
      ];
    lf "exec/tests/event_processor_with_json_output.rs" "agent_message_item_started_is_ignored" 0 0 0 0 0 [];
    lf "exec/tests/event_processor_with_json_output.rs" "reasoning_item_completed_uses_synthetic_id" 0 0 0 0 0 [];
    lf "exec/tests/event_processor_with_json_output.rs" "warning_event_produces_error_item" 0 0 0 0 0 [];
    lf "exec/tests/event_processor_with_json_output.rs" "plan_update_emits_started_then_updated_then_completed" 0 0 0 0 0 [];
    lf "exec/tests/event_processor_with_json_output.rs" "plan_update_after_completion_starts_new_todo_list_with_new_id" 0 0 0 0 0 [];
    lf "exec/tests/event_processor_with_json_output.rs" "token_usage_update_is_emitted_on_turn_completion" 0 0 0 0 0 [];
    lf "exec/tests/event_processor_with_json_output.rs" "turn_completion_recovers_final_message_from_turn_items" 0 0 0 0 0 [];
    lf "exec/tests/event_processor_with_json_output.rs" "turn_completion_reconciles_started_items_from_turn_items" 0 0 0 0 0 [];
    lf "exec/tests/event_processor_with_json_output.rs" "turn_completion_overwrites_stale_final_message_from_turn_items" 0 0 0 0 0 [];
    lf "exec/tests/event_processor_with_json_output.rs" "turn_completion_preserves_streamed_final_message_without_repeating_it" 0 0 0 0 0 [];
    lf "exec/tests/event_processor_with_json_output.rs" "failed_turn_clears_stale_final_message" 0 0 0 0 0 [];
    lf "exec/tests/event_processor_with_json_output.rs" "turn_completion_falls_back_to_final_plan_text" 0 0 0 0 0 [];
    lf "exec/tests/event_processor_with_json_output.rs" "turn_failure_prefers_structured_error_message" 0 0 0 0 0 [];
    lf "exec/tests/event_processor_with_json_output.rs" "model_reroute_surfaces_as_error_item" 0 0 0 0 0
      [
        (Panic, "expected ItemCompleted", 0);
      ];
    (* exec/tests/suite/add_dir.rs *)
    lf "exec/tests/suite/add_dir.rs" "accepts_add_dir_flag" 2 0 0 0 0 [];
    lf "exec/tests/suite/add_dir.rs" "accepts_multiple_add_dir_flags" 3 0 0 0 0 [];
    (* exec/tests/suite/agents_md.rs *)
    lf "exec/tests/suite/agents_md.rs" "exec_includes_workspace_agents_md_in_request" 1 0 0 0 0
      [
        (Assert, "request should include workspace AGENTS.md instructions: {user_messages:?}", 0);
      ];
    lf "exec/tests/suite/agents_md.rs" "exec_prefers_workspace_agents_override_md" 2 0 0 0 0
      [
        (Assert, "request should include AGENTS.override.md instructions: {user_messages:?}", 0);
        (Assert, "request should exclude shadowed AGENTS.md instructions: {user_messages:?}", 0);
      ];
    (* exec/tests/suite/apply_patch.rs *)
    lf "exec/tests/suite/apply_patch.rs" "test_standalone_exec_cli_can_use_apply_patch" 4 0 0 0 0 [];
    lf "exec/tests/suite/apply_patch.rs" "test_apply_patch_tool" 0 0 0 0 0
      [
        (Expect, "final file should be readable", 0);
      ];
    lf "exec/tests/suite/apply_patch.rs" "human_output_prints_unchanged_turn_diff_once" 2 0 0 0 0
      [
        (Assert_eq, "{stderr}", 0);
        (Assert_eq, "{stderr}", 0);
        (Assert_eq, "{stderr}", 0);
      ];
    lf "exec/tests/suite/apply_patch.rs" "nested_apply_patch_alias_works_with_restricted_reads" 8 0 1 0 0
      [
        (Expect, "binary directory", 0);
        (Expect, "tool output", 0);
        (Assert, "{output}\n{}", 1);
      ];
    lf "exec/tests/suite/apply_patch.rs" "test_apply_patch_freeform_tool" 0 0 0 0 0
      [
        (Expect, "final file should be readable", 0);
      ];
    lf "exec/tests/suite/apply_patch.rs" "shutdown_flushes_completed_turn_and_file_diff" 5 0 0 1 0
      [
        (Context, "initialize test git repository", 0);
        (Context, "add test git remote", 0);
        (Context, "read file written by apply_patch", 0);
        (Context, "read analytics requests", 0);
        (Assert, "the runtime exited before the delayed analytics deliveries completed (completed={}, events={event_types:?}, paths={request_paths:?})", 1);
        (Assert, "no completed event was delivered; request paths: {request_paths:?}", 0);
        (Assert, "no accepted-line event was delivered; request paths: {request_paths:?}", 0);
      ];
    (* exec/tests/suite/approval_policy.rs *)
    lf "exec/tests/suite/approval_policy.rs" "exec_resume_last_without_a_thread_uses_fresh_exec_policy" 1 1 0 0 0
      [
        (Assert, "{stderr}", 0);
      ];
    lf "exec/tests/suite/approval_policy.rs" "exec_warns_about_human_approval_for_granular_policy" 1 1 0 0 0
      [
        (Assert, "{stderr}", 0);
      ];
    lf "exec/tests/suite/approval_policy.rs" "exec_preserves_on_request_for_auto_review_config" 1 1 0 0 0
      [
        (Assert, "stderr missing preserved auto-review approval mode: {stderr}", 0);
      ];
    lf "exec/tests/suite/approval_policy.rs" "exec_approve_for_me_flag_sets_approval_mode_and_sandbox" 1 1 0 0 0
      [
        (Assert, "stderr missing --approve-for-me approval mode: {stderr}", 0);
        (Assert, "stderr missing --approve-for-me sandbox mode: {stderr}", 0);
      ];
    lf "exec/tests/suite/approval_policy.rs" "exec_bypass_preserves_never_for_auto_review_config" 1 1 0 0 0
      [
        (Assert, "stderr missing bypass approval mode: {stderr}", 0);
      ];
    lf "exec/tests/suite/approval_policy.rs" "exec_review_keeps_parent_approval_policy_and_disables_delegate_approvals" 1 1 0 0 0
      [
        (Assert, "{stderr}", 0);
      ];
    (* exec/tests/suite/auth_env.rs *)
    lf "exec/tests/suite/auth_env.rs" "exec_requires_a_login_for_inference_but_not_for_a_promptless_fork" 0 0 0 0 0 [];
    lf "exec/tests/suite/auth_env.rs" "exec_uses_codex_api_key_env_var" 1 0 0 0 0 [];
    lf "exec/tests/suite/auth_env.rs" "exec_api_key_cannot_discard_stored_workspace_network_policy" 3 0 0 1 0
      [
        (Assert, "an environment API key sent model traffic despite workspace policy", 0);
      ];
    lf "exec/tests/suite/auth_env.rs" "exec_bootstrap_rejects_redirected_oauth_and_cloud_policy" 4 0 0 2 0 [];
    (* exec/tests/suite/completion_backfill_tests.rs *)
    lf "exec/tests/suite/completion_backfill_tests.rs" "ignores_unrelated_turn_completion_before_backfilling_primary_turn" 4 0 0 0 0
      [
        (Assert, "exec run failed: {output:?}", 0);
        (Assert, "primary completion was not processed: {stdout}", 0);
        (Expect, "child request", 0);
        (Panic, "expected one spawn lifecycle: {stdout}", 0);
        (Expect, "spawn item ID", 0);
        (Assert_eq, "expected the child completion before the primary completion: {stderr}", 0);
        (Unreachable, "checked turn/completed count", 0);
        (Assert_eq, "the unrelated completion must not read history: {stderr}", 0);
        (Assert_eq, "the primary completion should read its items and unsubscribe: {stderr}", 0);
        (Assert_eq, "only the primary completion should issue an extra request: {stderr}", 0);
      ];
    lf "exec/tests/suite/completion_backfill_tests.rs" "failed_review_target_ends_turn_with_git_error" 2 0 0 0 0
      [
        (Bail, "expected a terminal review failure, got {events:?}", 0);
      ];
    lf "exec/tests/suite/completion_backfill_tests.rs" "failed_fork_recovers_only_its_own_turn" 6 0 0 0 0
      [
        (Expect, "parent thread ID", 0);
        (Expect, "fork completed", 0);
        (Assert, "{completion}", 0);
        (Assert_eq, "the failed turn needs one item page and an unsubscribe: {completion}", 0);
      ];
    lf "exec/tests/suite/completion_backfill_tests.rs" "follows_active_goal_until_final_answer" 3 0 0 0 0
      [
        (Assert, "{stdout}", 0);
      ];
    (* exec/tests/suite/cyber_access_program_tests.rs *)
    lf "exec/tests/suite/cyber_access_program_tests.rs" "cyber_access_program_is_selected_per_turn" 3 0 0 0 0
      [
        (Expect, "new turn should emit a thread id", 0);
      ];
    lf "exec/tests/suite/cyber_access_program_tests.rs" "cyber_access_program_requires_a_supported_turn" 0 0 0 0 0 [];
    (* exec/tests/suite/daybreak.rs *)
    lf "exec/tests/suite/daybreak.rs" "exec_resolves_daybreak_for_api_keys_and_allows_an_off_override" 2 1 0 0 0 [];
    lf "exec/tests/suite/daybreak.rs" "exec_rejects_daybreak_for_non_openai_provider" 1 0 0 0 0 [];
    lf "exec/tests/suite/daybreak.rs" "exec_custom_provider_daybreak_uses_capability" 4 1 0 0 0
      [
        (Expect, "successful turn response", 0);
      ];
    lf "exec/tests/suite/daybreak.rs" "exec_command_auth_selects_daybreak_without_openai_sign_in" 10 1 0 0 0 [];
    lf "exec/tests/suite/daybreak.rs" "exec_resumes_and_forks_the_saved_daybreak_choice" 4 1 0 0 0 [];
    lf "exec/tests/suite/daybreak.rs" "exec_explicit_cyber_program_overrides_daybreak_for_one_turn" 3 1 0 0 0 [];
    lf "exec/tests/suite/daybreak.rs" "exec_resume_override_does_not_change_a_standard_thread" 3 1 0 0 0 [];
    (* exec/tests/suite/ephemeral.rs *)
    lf "exec/tests/suite/ephemeral.rs" "persists_rollout_file_by_default" 0 0 0 0 0 [];
    lf "exec/tests/suite/ephemeral.rs" "does_not_persist_rollout_file_in_ephemeral_mode" 0 0 0 0 0 [];
    (* exec/tests/suite/hooks.rs *)
    lf "exec/tests/suite/hooks.rs" "exec_hook_trust_bypass_runs_session_start_and_end_hooks" 2 0 0 0 0
      [
        (Assert, "session start hook did not run", 0);
        (Assert, "session end hook did not run", 0);
      ];
    (* exec/tests/suite/mcp_required_exit.rs *)
    lf "exec/tests/suite/mcp_required_exit.rs" "optional_http_mcp_failure_is_reported_once_without_endpoint_credentials" 4 0 0 1 0 [];
    lf "exec/tests/suite/mcp_required_exit.rs" "failed_discovery_reports_the_initialize_status_once" 2 0 0 0 0
      [
        (Expect, "recorded requests", 0);
        (Expect, "JSON-RPC request", 0);
      ];
    lf "exec/tests/suite/mcp_required_exit.rs" "optional_http_mcp_pending_at_grace_is_reported" 4 0 0 0 0 [];
    lf "exec/tests/suite/mcp_required_exit.rs" "explicit_rust_log_preserves_http_mcp_worker_diagnostics" 3 0 0 0 0 [];
    lf "exec/tests/suite/mcp_required_exit.rs" "exits_non_zero_when_required_mcp_server_fails_to_initialize" 10 0 0 0 0
      [
        (Expect, "project trust warning", 0);
      ];
    (* exec/tests/suite/memories.rs *)
    lf "exec/tests/suite/memories.rs" "memory_preference_overrides_the_profile_for_one_prompt" 3 0 0 0 0
      [
        (Expect, "missing prompt request", 0);
        (Assert_eq, "{profile} {flags:?}", 0);
      ];
    (* exec/tests/suite/originator.rs *)
    lf "exec/tests/suite/originator.rs" "send_codex_exec_originator" 0 0 0 0 0 [];
    lf "exec/tests/suite/originator.rs" "supports_originator_override" 0 0 0 0 0 [];
    (* exec/tests/suite/output_last_message.rs *)
    lf "exec/tests/suite/output_last_message.rs" "human_output_to_redirected_stdout_prints_one_answer" 3 0 0 0 0
      [
        (Assert, "{output:?}", 0);
        (Assert_eq, "{alias}", 0);
      ];
    lf "exec/tests/suite/output_last_message.rs" "sandbox_link_cannot_redirect_this_or_the_next_invocation" 8 0 1 0 0 [];
    lf "exec/tests/suite/output_last_message.rs" "sigterm_interrupts_a_blocked_last_message_pipe" 5 2 0 0 0
      [
        (Expect, "stderr is piped", 0);
        (Expect, "exec is running", 0);
      ];
    (* exec/tests/suite/output_schema.rs *)
    lf "exec/tests/suite/output_schema.rs" "exec_review_rejects_output_schema" 1 0 0 0 0
      [
        (Expect, "expected a CLI error", 0);
      ];
    lf "exec/tests/suite/output_schema.rs" "exec_includes_output_schema_in_request" 2 0 0 0 0
      [
        (Expect, "request missing text field", 0);
        (Expect, "request missing text.format field", 0);
      ];
    (* exec/tests/suite/prompt_stdin.rs *)
    lf "exec/tests/suite/prompt_stdin.rs" "exec_appends_piped_stdin_to_prompt_argument" 0 0 0 0 0
      [
        (Assert, "request should include a user message with the prompt plus piped stdin context", 0);
      ];
    lf "exec/tests/suite/prompt_stdin.rs" "exec_ignores_empty_piped_stdin_when_prompt_argument_is_present" 0 0 0 0 0
      [
        (Assert, "request should preserve the prompt when stdin is empty", 0);
      ];
    lf "exec/tests/suite/prompt_stdin.rs" "exec_dash_prompt_reads_stdin_as_the_prompt" 0 0 0 0 0
      [
        (Assert, "dash prompt should preserve the existing forced-stdin behavior", 0);
      ];
    lf "exec/tests/suite/prompt_stdin.rs" "exec_without_prompt_argument_reads_piped_stdin_as_the_prompt" 0 0 0 0 0
      [
        (Assert, "missing prompt argument should preserve the existing piped-stdin prompt behavior", 0);
      ];
    lf "exec/tests/suite/prompt_stdin.rs" "exec_without_prompt_argument_rejects_empty_piped_stdin" 0 0 0 0 0 [];
    lf "exec/tests/suite/prompt_stdin.rs" "exec_dash_prompt_rejects_empty_piped_stdin" 0 0 0 0 0 [];
    (* exec/tests/suite/resume.rs *)
    lf "exec/tests/suite/resume.rs" "exec_falls_back_to_legacy_history_when_thread_store_cannot_paginate" 0 0 0 0 0 [];
    lf "exec/tests/suite/resume.rs" "exec_resume_last_appends_to_existing_file" 7 0 0 0 0
      [
        (Expect, "no session file found after first run", 0);
        (Expect, "rollout should contain session metadata", 0);
        (Context, "resume run should succeed", 0);
        (Assert, "resume failed: {stderr}", 0);
        (Assert_eq, "paginated resume should replay restored token usage before the new turn: {stderr}", 0);
        (Expect, "no resumed session file containing marker2", 0);
        (Assert_eq, "resume --last should append to existing file", 0);
        (Context, "canonical turn metadata", 0);
      ];
    lf "exec/tests/suite/resume.rs" "exec_resume_last_repairs_rollout_missing_from_state_db" 5 4 0 0 0
      [
        (Expect, "no session file found after first run", 0);
        (Expect, "state DB should initialize", 0);
        (Expect, "no resumed session file after SQLite repair", 0);
      ];
    lf "exec/tests/suite/resume.rs" "exec_resume_last_trusts_usable_state_db_candidate" 5 4 0 0 0
      [
        (Expect, "no indexed session file after first run", 0);
        (Expect, "no unindexed session file after second run", 0);
        (Expect, "state DB should initialize", 0);
        (Expect, "no resumed session file after SQLite lookup", 0);
      ];
    lf "exec/tests/suite/resume.rs" "exec_resume_last_skips_mismatched_state_db_candidate" 4 3 0 0 0
      [
        (Expect, "no valid session file after first run", 0);
        (Expect, "no mismatched session file after second run", 0);
        (Expect, "state DB should initialize", 0);
        (Expect, "newer thread should be indexed", 0);
        (Expect, "no resumed session file after skipping mismatched SQLite row", 0);
      ];
    lf "exec/tests/suite/resume.rs" "exec_resume_last_accepts_prompt_after_flag_in_json_mode" 1 0 0 0 0
      [
        (Expect, "no session file found after first run", 0);
        (Expect, "no resumed session file containing marker2", 0);
        (Assert_eq, "resume --last should append to existing file", 0);
      ];
    lf "exec/tests/suite/resume.rs" "exec_resume_last_respects_cwd_filter_and_all_flag" 6 0 0 0 0
      [
        (Expect, "no session file found for marker_a", 0);
        (Expect, "no session file found for marker_b", 0);
        (Expect, "no resumed session file containing marker_b2", 0);
        (Assert_eq, "resume --last --all should pick newest session", 0);
        (Expect, "no resumed session file containing marker_a2", 0);
        (Assert_eq, "resume --last should prefer sessions whose latest turn context matches the current cwd", 0);
      ];
    lf "exec/tests/suite/resume.rs" "exec_resume_accepts_global_flags_after_subcommand" 1 0 0 0 0 [];
    lf "exec/tests/suite/resume.rs" "exec_resume_includes_output_schema_in_request" 2 0 0 0 0
      [
        (Expect, "request missing text field", 0);
        (Expect, "request missing text.format field", 0);
      ];
    lf "exec/tests/suite/resume.rs" "exec_resume_and_fork_append_piped_stdin_to_prompt" 2 0 0 0 0
      [
        (Context, "missing seed thread", 0);
        (Context, "missing turn request", 0);
        (Assert_eq, "{command} {prompt}", 0);
      ];
    lf "exec/tests/suite/resume.rs" "exec_resume_by_id_appends_to_existing_file" 6 0 0 0 0
      [
        (Expect, "no session file found after first run", 0);
        (Assert, "missing conversation id in meta line", 0);
        (Assert, "resume failed: {output:?}", 0);
        (Context, "resumed request", 0);
        (Expect, "no resumed session file containing marker2", 0);
        (Assert_eq, "resume by id should append to existing file", 0);
      ];
    lf "exec/tests/suite/resume.rs" "exec_oss_uses_the_provider_default_unless_a_model_is_requested" 1 0 0 0 0
      [
        (Expect, "model request", 0);
      ];
    lf "exec/tests/suite/resume.rs" "exec_resume_enforces_read_only_on_first_shell_call" 4 0 1 0 0
      [
        (Context, "missing initial session", 0);
        (Context, "missing first-turn shell output", 0);
        (Assert, "the shell did not start: {tool_output}", 0);
        (Assert, "expected the shell write to be denied: {tool_output}", 0);
      ];
    lf "exec/tests/suite/resume.rs" "exec_resume_adds_only_requested_roots_to_saved_workspace" 10 0 0 0 0
      [
        (Context, "missing initial session", 0);
        (Assert, "resume failed: {output:?}", 0);
        (Context, "missing sandbox summary", 0);
        (Assert, "{summary}", 0);
        (Context, "missing resumed settings", 0);
      ];
    lf "exec/tests/suite/resume.rs" "exec_resume_restores_unnamed_read_only_from_legacy_history" 8 0 0 0 0
      [
        (Context, "missing initial session", 0);
        (Assert, "resume failed: {output:?}", 0);
        (Context, "missing startup permission summary", 0);
      ];
    lf "exec/tests/suite/resume.rs" "exec_resume_preserves_explicit_legacy_workspace_settings" 8 0 0 0 0
      [
        (Context, "missing initial session", 0);
        (Assert, "resume failed: {output:?}", 0);
        (Context, "missing sandbox startup summary", 0);
        (Bail, "expected three turns, got {}", 1);
      ];
    lf "exec/tests/suite/resume.rs" "exec_resume_preserves_cli_configuration_overrides" 3 0 0 0 0
      [
        (Expect, "no session file found after first run", 0);
        (Context, "resume run should succeed", 0);
        (Assert, "resume run failed: {output:?}", 0);
        (Assert, "{stderr}", 0);
        (Assert, "stderr missing model override: {stderr}", 0);
        (Assert, "stderr missing downgraded sandbox note: {stderr}", 0);
        (Assert, "stderr missing sandbox override: {stderr}", 0);
        (Expect, "no resumed session file containing marker2", 0);
        (Assert_eq, "resume should append to same file", 0);
      ];
    lf "exec/tests/suite/resume.rs" "exec_resume_accepts_images_after_subcommand" 2 0 0 0 0
      [
        (Expect, "no session file found after resume with images", 0);
        (Assert_eq, "resume prompt should include both attached images", 0);
      ];
    lf "exec/tests/suite/resume.rs" "exec_fork_rejects_turn_options_without_a_prompt" 1 0 0 0 0
      [
        (Assert, "fork failed without the expected error: {output:?}", 0);
      ];
    lf "exec/tests/suite/resume.rs" "exec_fork_creates_distinct_threads_with_and_without_a_prompt" 16 3 0 0 0
      [
        (Expect, "source thread should have a rollout", 0);
        (Expect, "source rollout should contain session metadata", 0);
        (Expect, "stdin should be piped", 0);
        (Assert, "promptless fork failed: {}", 1);
        (Assert, "{stderr}", 0);
        (Expect, "promptless fork should emit its new thread id", 0);
        (Expect, "state DB should initialize", 0);
        (Assert, "fork with prompt failed: {}", 1);
        (Expect, "fork should emit its new thread id", 0);
        (Expect, "forked thread should have a separate rollout", 0);
        (Expect, "fork rollout should contain session metadata", 0);
      ];
    (* exec/tests/suite/sandbox.rs *)
    lf "exec/tests/suite/sandbox.rs" "python_multiprocessing_lock_works_under_sandbox" 0 0 1 0 0
      [
        (Expect, "should be able to get current dir", 0);
        (Expect, "should be able to spawn python under sandbox", 0);
        (Expect, "should wait for child process", 0);
        (Assert, "python exited with {status:?}", 0);
      ];
    lf "exec/tests/suite/sandbox.rs" "python_getpwuid_works_under_sandbox" 0 0 2 0 0
      [
        (Expect, "should be able to get current dir", 0);
        (Expect, "should be able to spawn python under sandbox", 0);
        (Expect, "should be able to wait for child process", 0);
        (Assert, "python exited with {status:?}", 0);
      ];
    lf "exec/tests/suite/sandbox.rs" "sandbox_distinguishes_command_and_policy_cwds" 0 0 1 0 0
      [
        (Expect, "should be able to create temp dir", 0);
        (Expect, "mkdir", 0);
        (Expect, "mkdir", 0);
        (Expect, "canonicalize sandbox root", 0);
        (Expect, "should spawn command writing to forbidden path", 0);
        (Expect, "should wait for forbidden command", 0);
        (Assert, "sandbox unexpectedly allowed writing to command cwd: {status:?}", 0);
        (Expect, "try_exists failed", 0);
        (Assert, "forbidden path should not have been created", 0);
        (Expect, "should spawn command writing to sandbox root", 0);
        (Expect, "should wait for allowed command", 0);
        (Assert, "sandbox blocked allowed write: {status:?}", 0);
        (Expect, "try_exists allowed failed", 0);
        (Assert, "allowed path should exist", 0);
      ];
    lf "exec/tests/suite/sandbox.rs" "sandbox_blocks_first_time_dot_codex_creation" 0 0 1 0 0
      [
        (Expect, "should be able to create temp dir", 0);
        (Expect, "mkdir repo", 0);
        (Expect, "should spawn command creating .codex", 0);
        (Expect, "should wait for .codex command", 0);
        (Assert, "sandbox unexpectedly allowed first-time .codex creation: {status:?}", 0);
        (Assert, "{} should not be creatable as a directory", 1);
        (Assert_eq, "unexpected metadata error for {}: {err}", 1);
        (Panic, "try_exists {} failed: {err}", 1);
        (Assert, "{} should not have been created", 1);
      ];
    lf "exec/tests/suite/sandbox.rs" "allow_unix_socketpair_recvfrom" 0 0 0 0 0
      [
        (Expect, "should be able to reexec", 0);
      ];
    (* exec/tests/suite/seatbelt.rs *)
    lf "exec/tests/suite/seatbelt.rs" "codex_home_symlink_opt_out_uses_loaded_user_config" 10 0 0 0 0
      [
        (Assert, "{output:?}", 0);
        (Expect, "shell tool output", 0);
        (Assert, "{shell_output}", 0);
      ];
    lf "exec/tests/suite/seatbelt.rs" "seatbelt_enforces_brace_alternation_and_escaped_deny_globs" 0 0 0 0 0
      [
        (Expect, "write protected fixture", 0);
        (Expect, "write allowed fixture", 0);
        (Expect, "write permissions config", 0);
        (Assert, "allowed read failed: {output:?}", 0);
      ];
    lf "exec/tests/suite/seatbelt.rs" "seatbelt_blocks_renaming_ancestors_of_explicit_protected_files" 0 0 0 0 0
      [
        (Expect, "create protected directory", 0);
        (Expect, "write protected fixture", 0);
        (Assert, "Seatbelt allowed renaming an ancestor of a {access:?} path: {output:?}", 0);
        (Assert, "rename unexpectedly succeeded", 0);
        (Assert, "rename without a protected descendant should succeed: {control:?}", 0);
      ];
    lf "exec/tests/suite/seatbelt.rs" "seatbelt_blocks_renaming_dynamic_glob_ancestors" 0 0 0 0 0
      [
        (Expect, "create protected directory", 0);
        (Expect, "write protected fixture", 0);
        (Assert, "Seatbelt allowed renaming ancestor matched by {component:?}: {output:?}", 0);
        (Assert, "rename without the deny glob should succeed: {control:?}", 0);
      ];
    lf "exec/tests/suite/seatbelt.rs" "seatbelt_blocks_renaming_protected_workspace_into_another_writable_root" 0 0 0 0 0
      [
        (Expect, "workspace has a parent", 0);
        (Expect, "create writable destination", 0);
        (Expect, "write protected fixture", 0);
        (Assert, "Seatbelt allowed moving the workspace into another writable root: {output:?}", 0);
        (Assert, "workspace unexpectedly moved", 0);
      ];
    lf "exec/tests/suite/seatbelt.rs" "seatbelt_ancestor_protection_does_not_block_unlinking_regular_files" 0 0 0 0 0
      [
        (Expect, "write regular file", 0);
        (Assert, "directory-only ancestor protection blocked a regular file: {output:?}", 0);
        (Assert, "regular file was not removed", 0);
      ];
    lf "exec/tests/suite/seatbelt.rs" "seatbelt_deny_globs_block_writes_to_existing_and_new_files" 0 0 0 0 0
      [
        (Expect, "write protected fixture", 0);
        (Assert, "Seatbelt allowed {operation} on a denied file: {output:?}", 0);
        (Assert, "Seatbelt unexpectedly allowed unlinking a denied glob: {unlink:?}", 0);
        (Expect, "create protected fixture after sandbox launch", 0);
        (Assert, "Seatbelt allowed {operation} on a file created after policy generation: {output:?}", 0);
        (Assert, "unrelated write should remain allowed: {allowed_write:?}", 0);
      ];
    lf "exec/tests/suite/seatbelt.rs" "seatbelt_standard_profiles_preserve_expected_filesystem_access" 0 0 0 0 0
      [
        (Expect, "parent", 0);
        (Expect, "write workspace fixture", 0);
        (Assert, "ordinary workspace operations failed: {inside_output:?}", 0);
        (Assert, "write outside the workspace unexpectedly succeeded: {outside_output:?}", 0);
        (Assert, "outside file was created", 0);
        (Expect, "write read-only fixture", 0);
        (Assert, "ordinary read failed: {read:?}", 0);
        (Assert, "read-only write succeeded: {write:?}", 0);
      ];
    lf "exec/tests/suite/seatbelt.rs" "seatbelt_blocks_protected_reads_and_writes_through_symlink_aliases" 0 0 0 0 0
      [
        (Expect, "create protected directory", 0);
        (Expect, "write protected fixture", 0);
        (Expect, "create directory symlink", 0);
        (Assert, "Seatbelt allowed writing through protected symlink alias: {write:?}", 0);
        (Expect, "create links directory", 0);
        (Expect, "create intermediate link", 0);
        (Expect, "create denied directory link", 0);
        (Expect, "create writable sibling link", 0);
        (Assert, "{allowed:?}", 0);
        (Assert, "{denied:?}", 0);
        (Expect, "preserved link", 0);
        (Expect, "create dangling link", 0);
        (Expect, "create non-directory prefix", 0);
        (Expect, "link through file", 0);
        (Expect, "create separate readable root", 0);
        (Expect, "write original target", 0);
        (Expect, "link denied name to protected file", 0);
        (Expect, "write replacement", 0);
        (Expect, "write sibling", 0);
        (Expect, "replace denied symlink with regular file", 0);
        (Expect, "create missing parent", 0);
        (Expect, "create late file", 0);
        (Expect, "create target directory after launch", 0);
        (Expect, "create denied target", 0);
        (Expect, "create readable sibling", 0);
        (Expect, "remove non-directory prefix", 0);
        (Expect, "replace file with directory", 0);
        (Expect, "create second denied target", 0);
        (Assert, "unexpected read results: {output:?}", 0);
      ];
    lf "exec/tests/suite/seatbelt.rs" "seatbelt_globstar_protects_files_and_ancestors_at_every_depth" 0 0 0 0 0
      [
        (Expect, "create nested fixture directories", 0);
        (Expect, "write protected fixture", 0);
        (Assert, "globstar allowed renaming protected ancestor {}: {output:?}", 1);
      ];
    lf "exec/tests/suite/seatbelt.rs" "seatbelt_brace_alternatives_with_slashes_protect_each_branch" 0 0 0 0 0
      [
        (Expect, "create nested protected directory", 0);
        (Expect, "create alternate protected directory", 0);
        (Expect, "write protected fixture", 0);
        (Expect, "write allowed fixture", 0);
        (Assert, "brace alternative allowed renaming {}: {output:?}", 1);
        (Assert, "brace alternatives produced an invalid or overly broad policy: {output:?}", 0);
      ];
    lf "exec/tests/suite/seatbelt.rs" "seatbelt_protects_directory_trees_created_after_policy_application" 0 0 0 0 0
      [
        (Unreachable, "unknown operation", 0);
        (Expect, "create protected directory after policy", 0);
        (Expect, "write protected fixture", 0);
        (Assert, "Seatbelt allowed {operation} after protected directory appeared: {output:?}", 0);
      ];
    lf "exec/tests/suite/seatbelt.rs" "seatbelt_blocks_atomic_rename_exchange_and_destination_replacement" 0 0 0 0 0
      [
        (Expect, "create protected directory", 0);
        (Expect, "create replacement directory", 0);
        (Expect, "write protected fixture", 0);
        (Assert, "Seatbelt allowed atomic {operation} of a protected ancestor: {output:?}", 0);
        (Assert, "unprotected atomic {operation} should succeed: {control:?}", 0);
      ];
    lf "exec/tests/suite/seatbelt.rs" "seatbelt_blocks_protected_ancestor_moves_across_writable_roots" 0 0 0 0 0
      [
        (Expect, "workspace has a parent", 0);
        (Expect, "create protected directory", 0);
        (Expect, "create writable destination", 0);
        (Expect, "write protected fixture", 0);
        (Assert, "protected ancestor crossed writable roots: nested={destination_is_nested}, glob={use_glob}, output={output:?}", 0);
        (Assert, "protected ancestor was moved", 0);
      ];
    lf "exec/tests/suite/seatbelt.rs" "seatbelt_blocks_creating_files_matched_by_denied_globs" 0 0 0 0 0
      [
        (Expect, "create nested directory", 0);
        (Assert, "Seatbelt allowed creation at a denied path: {output:?}", 0);
        (Assert, "denied file was created", 0);
        (Assert, "unrelated file creation should succeed: {output:?}", 0);
        (Assert, "unrelated file was not created", 0);
      ];
    (* exec/tests/suite/server_error_exit.rs *)
    lf "exec/tests/suite/server_error_exit.rs" "sigterm_stops_the_command_and_child_with_blocked_json_stdout" 0 0 0 0 0 [];
    lf "exec/tests/suite/server_error_exit.rs" "sigterm_stops_the_command_and_child_with_blocked_human_stderr" 0 0 0 0 0 [];
    lf "exec/tests/suite/server_error_exit.rs" "nonblocking_output_delivers_the_whole_message_once" 6 2 0 0 0 [];
    lf "exec/tests/suite/server_error_exit.rs" "exits_non_zero_when_server_reports_error" 0 0 0 0 0 [];
    lf "exec/tests/suite/server_error_exit.rs" "gateway_spend_limit_sanitizes_only_human_output" 3 0 0 0 0
      [
        (Assert, "{stderr:?}", 0);
        (Assert, "{stderr:?}", 0);
      ];
    (* exec/tests/suite/worktree.rs *)
    lf "exec/tests/suite/worktree.rs" "worktree_start_and_fork_use_host_pool_and_preserve_legacy_resume" 61 0 0 0 0
      [
        (Expect, "list shared checkouts", 0);
        (Expect, "read owner", 0);
        (Expect, "capture request owner", 0);
        (Expect, "read captured owner", 0);
        (Context, "one new shared checkout", 0);
        (Assert, "{context}", 0);
        (Assert, "{context}", 0);
        (Assert, "{context}", 0);
        (Assert, "{context}", 0);
        (Context, "requests", 0);
        (Assert, "{}", 1);
        (Context, "denied checkout remains for manual removal", 0);
        (Context, "checkout name", 0);
        (Context, "requests", 0);
      ];
    lf "exec/tests/suite/worktree.rs" "rejected_thread_start_reports_the_unbound_checkout" 18 3 0 0 0
      [
        (Context, "piped stderr", 0);
        (Context, "exec exited before reading stdin", 0);
        (Context, "allocated checkout", 0);
        (Context, "piped stdin", 0);
        (Assert, "{error}", 0);
        (Assert, "expected {checkout_root:?} in {error}", 0);
        (Assert, "{error}", 0);
      ];
    lf "exec/tests/suite/worktree.rs" "worktree_rejects_remote_defaults_before_allocation" 2 0 0 0 0
      [
        (Assert, "{route}", 0);
        (Assert, "{route}: {}", 1);
        (Assert, "{route}", 0);
      ];
    lf "exec/tests/suite/worktree.rs" "worktree_rejects_ignored_config_before_allocation" 1 0 0 0 0 [];
  ]

let channel_name = function
  | Expect -> "expect"
  | Expect_err -> "expect_err"
  | Panic -> "panic"
  | Assert -> "assert"
  | Assert_eq -> "assert_eq"
  | Assert_ne -> "assert_ne"
  | Anyhow -> "anyhow"
  | Bail -> "bail"
  | Context -> "context"
  | With_context -> "with_context"
  | Unreachable -> "unreachable"

let live_failure_case_count = List.length live_failure_cases

let sum f =
  List.fold_left (fun acc c -> acc + f c) 0 live_failure_cases

let channel_count ch =
  sum
    (fun c ->
      List.length
        (List.filter (fun (k, _, _) -> k = ch) c.lf_messages))

let message_count = sum (fun c -> List.length c.lf_messages)

let key file name = file ^ "\x00" ^ name

let live_failure_keys =
  List.sort String.compare
    (List.map (fun c -> key c.lf_file c.lf_name) live_failure_cases)

module Outcomes = Codex_cli_doctor_integration_exec_outcomes

let outcomes_by_key =
  List.map
    (fun c -> (key c.Outcomes.lc_file c.Outcomes.lc_name, c))
    Outcomes.live_cases

let outcome_of c =
  List.assoc_opt (key c.lf_file c.lf_name) outcomes_by_key

let count_char ch s =
  String.fold_left (fun n x -> if x = ch then n + 1 else n) 0 s

(* Per-case reconciliation against the round-2
   registry: expect messages plus the wiremock
   call-count share equal its E idioms, expect_err
   and panic equal e/P exactly, and custom assert
   messages never exceed the h/q/n arms that could
   carry them. *)
let idiom_reconciliation =
  List.for_all
    (fun c ->
      match outcome_of c with
      | None -> false
      | Some o ->
          let ours ch =
            List.length
              (List.filter (fun (k, _, _) -> k = ch) c.lf_messages)
          in
          ours Expect + c.lf_nonliteral_expect
          = count_char 'E' o.Outcomes.lc_idioms
          && ours Expect_err = count_char 'e' o.Outcomes.lc_idioms
          && ours Panic = count_char 'P' o.Outcomes.lc_idioms
          && ours Assert <= count_char 'h' o.Outcomes.lc_arms
          && ours Assert_eq <= count_char 'q' o.Outcomes.lc_arms
          && ours Assert_ne <= count_char 'n' o.Outcomes.lc_arms)
    live_failure_cases

(* No unit-returning case propagates with [?]; the
   Result-returning split is pinned in aggregate. *)
let question_absent_on_unit_cases =
  List.for_all
    (fun c ->
      match outcome_of c with
      | Some o ->
          o.Outcomes.lc_return <> Outcomes.Unit_return
          || c.lf_question = 0
      | None -> false)
    live_failure_cases

let delegating_result_cases domain =
  List.length
    (List.filter
       (fun c ->
         c.lf_question = 0
         &&
         match outcome_of c with
         | Some o ->
             o.Outcomes.lc_return <> Outcomes.Unit_return
             && o.Outcomes.lc_domain = domain
         | None -> false)
       live_failure_cases)

let brace_messages ch =
  sum
    (fun c ->
      List.length
        (List.filter
           (fun (k, m, _) -> k = ch && String.contains m '{')
           c.lf_messages))

let dynamic_context_case =
  "queue_rejects_local_daemon_that_does_not_support_queueing"

let live_failure_goldens_check () =
  [
    ("424 live failure cases", live_failure_case_count = 424);
    ( "failure set equals round-2 live registry exactly",
      live_failure_keys
      = List.sort String.compare
          (Outcomes.cli_keys @ Outcomes.exec_keys) );
    ("2147 question operators", sum (fun c -> c.lf_question) = 2147);
    ( "412 await-question operators",
      sum (fun c -> c.lf_await_question) = 412 );
    ( "313 cases propagate with ?",
      List.length
        (List.filter (fun c -> c.lf_question > 0) live_failure_cases)
      = 313 );
    ("no unit case uses ?", question_absent_on_unit_cases);
    ( "56 Result cases delegate (42 integration, 14 exec, 0 doctor)",
      delegating_result_cases Outcomes.Integration_case = 42
      && delegating_result_cases Outcomes.Exec_case = 14
      && delegating_result_cases Outcomes.Doctor_case = 0 );
    ( "await? is a subset of ? per case",
      List.for_all
        (fun c -> c.lf_await_question <= c.lf_question)
        live_failure_cases );
    ( "max 61 question operators in one case",
      List.fold_left
        (fun acc c -> max acc c.lf_question)
        0 live_failure_cases
      = 61 );
    ("47 early returns", sum (fun c -> c.lf_returns) = 47);
    ( "38 early-return cases",
      List.length
        (List.filter (fun c -> c.lf_returns > 0) live_failure_cases)
      = 38 );
    ( "42 wiremock call-count expects in 26 cases",
      sum (fun c -> c.lf_nonliteral_expect) = 42
      && List.length
           (List.filter
              (fun c -> c.lf_nonliteral_expect > 0)
              live_failure_cases)
         = 26 );
    ( "1 dynamic with_context, in the named queue case",
      sum (fun c -> c.lf_dynamic_context) = 1
      && List.for_all
           (fun c ->
             c.lf_dynamic_context = 0
             || c.lf_name = dynamic_context_case)
           live_failure_cases );
    ("522 verbatim failure messages", message_count = 522);
    ( "166 cases carry a failure message",
      List.length
        (List.filter (fun c -> c.lf_messages <> []) live_failure_cases)
      = 166 );
    ("173 expect messages", channel_count Expect = 173);
    ("1 expect_err message", channel_count Expect_err = 1);
    ("10 panic messages", channel_count Panic = 10);
    ("156 assert custom messages", channel_count Assert = 156);
    ("33 assert_eq custom messages", channel_count Assert_eq = 33);
    ("0 assert_ne custom messages", channel_count Assert_ne = 0);
    ("12 anyhow messages", channel_count Anyhow = 12);
    ("10 bail messages", channel_count Bail = 10);
    ("122 context messages", channel_count Context = 122);
    ("2 with_context messages", channel_count With_context = 2);
    ("3 unreachable messages", channel_count Unreachable = 3);
    ( "idiom/arm counts reconcile with round-2 registry per case",
      idiom_reconciliation );
    ( "36 extra format arguments, max 3 on one message",
      sum
        (fun c ->
          List.fold_left (fun acc (_, _, x) -> acc + x) 0 c.lf_messages)
        = 36
      && List.for_all
           (fun c ->
             List.for_all (fun (_, _, x) -> x <= 3) c.lf_messages)
           live_failure_cases );
    ("129 assert messages with captures", brace_messages Assert = 129);
    ( "23 assert_eq messages with captures",
      brace_messages Assert_eq = 23 );
    ("9 panic messages with captures", brace_messages Panic = 9);
    ("3 bail messages with captures", brace_messages Bail = 3);
    ( "2 anyhow and 2 with_context messages with captures",
      brace_messages Anyhow = 2 && brace_messages With_context = 2 );
    ( "1 context and 1 unreachable message with captures",
      brace_messages Context = 1 && brace_messages Unreachable = 1 );
    ( "no expect/expect_err/assert_ne message carries captures",
      List.for_all
        (fun ch -> brace_messages ch = 0)
        [ Expect; Expect_err; Assert_ne ] );
    ( "every message non-empty, ASCII, channel named",
      List.for_all
        (fun c ->
          List.for_all
            (fun (k, m, _) ->
              m <> "" && channel_name k <> ""
              && String.fold_left
                   (fun ok ch -> ok && Char.code ch < 128)
                   true m)
            c.lf_messages)
        live_failure_cases );
    ( "exactly 3 messages embed a newline",
      sum
        (fun c ->
          List.length
            (List.filter
               (fun (_, m, _) -> String.contains m '\n')
               c.lf_messages))
      = 3 );
  ]
