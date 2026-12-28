(* Cli upstream unit-test failure channels
   (2026-12-24, completeness deepening round 3;
   upstream 52baeae).

   Rounds 1-2 pinned the 447 unit tests' assert arms
   (977 macros), return class and outcome-idiom
   sequence, but the failure channels themselves were
   shallow: the wording a failure actually prints and
   the [?] propagation channel were untranscribed.
   This module transcribes both 1:1 per case,
   re-extracted independently from the upstream
   bodies (string/comment/raw-string aware; the
   extraction reconciles 977 = 564 eq + 364 holds +
   9 matches + 3 ne + 37 snapshot and the ontology
   idiom totals exactly):

   - [?] propagation: 210 operators (45 of them
     [.await?]) in exactly the 41 Result-returning
     cases -- every Result case propagates at least
     once, no unit case uses [?] at all, so the
     returned-Err channel is exercised through [?]
     in 41/41 cases (max 15 in one case).  Early
     [return] exits: 12 in 11 cases, all of them
     Result-returning.
   - failure messages verbatim, in body order, for
     220 of the 447 cases (515 literal messages):
     Expect (.expect) 357, Expect_err 46, Panic
     (panic!) 42, Assert custom message 53,
     Assert_eq custom 12, Assert_ne custom 2,
     Anyhow (anyhow!) 2, Context (.context) 1.
     The trailing int is the count of extra format
     arguments after the literal (4 total, all on
     Assert); 57 messages carry inline {..}
     captures (Assert 46, Assert_eq 11), the rest
     are plain literals.  No message is empty,
     non-ASCII or multi-line; secret-shaped wording
     is flag names only, no fixture values.
   - correction to the ontology count: its 358
     expect idioms include one wiremock
     [.expect(1)] call-count expectation in
     sandbox_fetches_managed_profile_only_when_
     local_policy_allows_backend, which is not an
     Option/Result expect; the true expect-message
     count is 357 and the goldens pin that single
     named discrepancy instead of hiding it.  The
     one [.context()] with no argument is a tracing
     span accessor, likewise excluded (the genuine
     anyhow .context("mock request log") is kept).
   - census of the remaining channels in the 447
     bodies, all zero: should_panic, unreachable!,
     todo!, unimplemented!, bail!, debug_assert!,
     assert_matches! custom message, unwrap_or /
     unwrap_or_else / unwrap_or_default, map_err,
     with_context, .ok(); singletons ok_or_else 1
     and .err() 1 are registered here in prose.

   Goldens cross-check the row set against the
   outcome ontology (exact set equality), pin [?]
   presence to its Result-returning set case by
   case, and pin every aggregate above, so the
   transcriptions cannot drift apart.

   Reuse: ococ has no codex unit-test surface;
   nothing carried verbatim per lion criterion, no
   link to ocaml_opencode_lib.  New-write share:
   100% (failure data is upstream semantics copied
   1:1). *)

type failure_channel =
  | Expect
  | Expect_err
  | Panic
  | Assert
  | Assert_eq
  | Assert_ne
  | Anyhow
  | Context

type failure_case = {
  fc_file : string;
  fc_name : string;
  fc_question : int; (* [?] operators in body *)
  fc_await_question : int; (* [.await?] subset *)
  fc_returns : int; (* early [return] exits *)
  fc_messages : (failure_channel * string * int) list;
      (* verbatim message + extra format-arg count,
         in body order *)
}

let fc file name question await_question returns messages =
  {
    fc_file = file;
    fc_name = name;
    fc_question = question;
    fc_await_question = await_question;
    fc_returns = returns;
    fc_messages = messages;
  }

(* All 447 cases, upstream file order. *)
let failure_cases =
  [
    (* arg0/src/janitor_tests.rs *)
    fc "arg0/src/janitor_tests.rs" "janitor_keeps_cleaning_after_a_lock_error" 10 0 0 [ (Expect, "first helper directory", 0) ];
    fc "arg0/src/janitor_tests.rs" "janitor_keeps_cleaning_after_a_removal_error" 9 0 0
      [
        (Expect, "first helper directory", 0);
        (Expect, "second helper directory", 0);
      ];
    fc "arg0/src/janitor_tests.rs" "janitor_skips_dirs_with_open_lock_before_the_owner_locks_it" 6 0 0 [];
    (* arg0/src/lib.rs *)
    fc "arg0/src/lib.rs" "windows_batch_alias_preserves_unicode_executable_paths" 7 0 0 [ (Anyhow, "missing Windows system root", 0) ];
    fc "arg0/src/lib.rs" "windows_batch_alias_preserves_cross_volume_executable_paths" 0 0 0 [];
    fc "arg0/src/lib.rs" "linux_sandbox_exe_path_prefers_codex_linux_sandbox_alias" 2 0 0 [];
    fc "arg0/src/lib.rs" "path_env_can_prepend_package_path_before_arg0_alias_dir" 1 0 0 [ (Expect, "package path dir should update PATH", 0) ];
    fc "arg0/src/lib.rs" "temporary_codex_home_warning_explains_how_to_fix_path" 0 0 0 [ (Expect_err, "temporary Codex home should be rejected", 0) ];
    fc "arg0/src/lib.rs" "package_path_survives_arg0_alias_setup_failure" 1 0 0
      [
        (Expect, "package PATH should be passed to alias setup", 0);
        (Expect, "package PATH should survive alias setup failure", 0);
      ];
    fc "arg0/src/lib.rs" "run_main_with_arg0_guard_keeps_aliases_alive_until_main_returns" 5 0 0 [];
    fc "arg0/src/lib.rs" "helper_cleanup_is_isolated_from_other_platforms_and_legacy_clients" 8 0 0 [];
    fc "arg0/src/lib.rs" "janitor_skips_dirs_without_lock_file" 3 0 0 [];
    fc "arg0/src/lib.rs" "janitor_skips_dirs_with_held_lock" 5 0 0 [];
    fc "arg0/src/lib.rs" "janitor_removes_dirs_with_unlocked_lock" 5 0 0 [];
    (* cli/src/bin/logs_client.rs *)
    fc "cli/src/bin/logs_client.rs" "log_level_threshold_includes_more_severe_levels" 0 0 0 [];
    fc "cli/src/bin/logs_client.rs" "log_level_rejects_aliases_and_unknown_values" 0 0 0 [];
    fc "cli/src/bin/logs_client.rs" "log_level_accepts_canonical_values_case_insensitively" 0 0 0 [ (Expect, "parse uppercase log level", 0) ];
    fc "cli/src/bin/logs_client.rs" "direct_db_skips_codex_home_config" 0 0 0
      [
        (Expect, "create Codex home", 0);
        (Expect, "write invalid config", 0);
        (Expect, "create SQLite home", 0);
        (Expect, "parse arguments", 0);
        (Expect, "resolve SQLite config", 0);
      ];
    fc "cli/src/bin/logs_client.rs" "direct_db_preserves_non_utf8_path" 0 0 0
      [
        (Expect, "create temp dir", 0);
        (Expect, "parse arguments", 0);
        (Expect, "resolve SQLite config", 0);
      ];
    (* cli/src/config_override_args_tests.rs *)
    fc "cli/src/config_override_args_tests.rs" "retired_command_names_require_an_explicit_root_prompt" 0 0 0 [ (Expect, "explicit prompt", 0) ];
    fc "cli/src/config_override_args_tests.rs" "preserves_scoped_overrides_and_forwarded_arguments" 0 0 0
      [
        (Expect, "parse", 0);
        (Expect, "expand", 0);
        (Panic, "expected mcp", 0);
        (Panic, "expected add", 0);
        (Expect, "stdio transport", 0);
      ];
    fc "cli/src/config_override_args_tests.rs" "fork_keeps_explicit_overrides_in_a_single_prefix_for_usage_counting" 0 0 0
      [
        (Expect, "parse", 0);
        (Expect, "capture", 0);
        (Expect, "expand", 0);
        (Panic, "expected fork", 0);
      ];
    fc "cli/src/config_override_args_tests.rs" "app_server_sets_the_allowed_login_method_at_startup" 3 1 0
      [
        (Panic, "expected app-server", 0);
        (Expect, "parse overrides", 0);
      ];
    fc "cli/src/config_override_args_tests.rs" "legacy_daemon_can_replay_saved_toggles_on_the_control_socket" 0 0 0 [ (Panic, "expected app-server", 0) ];
    fc "cli/src/config_override_args_tests.rs" "conflicting_approvals_reviewer_choices_across_scopes" 0 0 0 [];
    (* cli/src/daemon_install_tests.rs *)
    fc "cli/src/daemon_install_tests.rs" "running_daemon_replacement_prompt" 0 0 0 [];
    (* cli/src/daemon_update_tests.rs *)
    fc "cli/src/daemon_update_tests.rs" "package_update_runs_outside_the_project" 15 0 1 [];
    fc "cli/src/daemon_update_tests.rs" "daemon_handoff_uses_selected_executable_and_propagates_failure" 6 0 0 [];
    (* cli/src/debug_sandbox.rs *)
    fc "cli/src/debug_sandbox.rs" "debug_sandbox_honors_active_permission_profiles" 6 3 0 [ (Assert, "test fixture should distinguish profile syntax from legacy sandbox_mode", 0) ];
    fc "cli/src/debug_sandbox.rs" "debug_sandbox_honors_config_profile_loader_overrides" 7 3 0
      [
        (Expect, "profile name should parse", 0);
        (Assert_ne, "test fixture should distinguish the profile config from read-only", 0);
      ];
    fc "cli/src/debug_sandbox.rs" "debug_sandbox_honors_explicit_legacy_sandbox_mode" 4 3 0
      [
        (Assert_eq, "workspace-write downgrades to read-only when the Windows sandbox is disabled", 0);
        (Assert_ne, "test fixture should distinguish explicit workspace-write from read-only", 0);
      ];
    fc "cli/src/debug_sandbox.rs" "debug_sandbox_defaults_legacy_configs_to_read_only" 3 2 0 [];
    fc "cli/src/debug_sandbox.rs" "debug_sandbox_honors_explicit_builtin_permission_profile" 2 1 0 [ (Assert, "explicit workspace profile should preserve the built-in workspace rules", 0) ];
    fc "cli/src/debug_sandbox.rs" "debug_sandbox_honors_explicit_cloud_managed_permission_profile" 3 1 0 [];
    fc "cli/src/debug_sandbox.rs" "debug_sandbox_ignores_cloud_managed_permission_profiles_by_default" 2 1 0 [];
    fc "cli/src/debug_sandbox.rs" "debug_sandbox_honors_explicit_named_permission_profile" 5 2 0 [];
    fc "cli/src/debug_sandbox.rs" "debug_sandbox_uses_explicit_cwd" 3 1 0 [];
    (* cli/src/debug_sandbox/cloud_config_tests.rs *)
    fc "cli/src/debug_sandbox/cloud_config_tests.rs" "sandbox_fetches_managed_profile_only_when_local_policy_allows_backend" 11 3 0
      [
        (Expect_err, "local policy denies the bundle endpoint", 0);
        (Context, "mock request log", 0);
      ];
    fc "cli/src/debug_sandbox/cloud_config_tests.rs" "sandbox_state_skips_cloud_bootstrap" 1 1 0 [ (Panic, "supplied state must skip CODEX_HOME resolution", 0) ];
    (* cli/src/debug_sandbox/pid_tracker.rs *)
    fc "cli/src/debug_sandbox/pid_tracker.rs" "pid_is_alive_detects_current_process" 0 0 0 [];
    fc "cli/src/debug_sandbox/pid_tracker.rs" "list_child_pids_includes_spawned_child" 0 0 0
      [
        (Expect, "failed to spawn child process", 0);
        (Assert, "expected to find child pid {child_pid} in list", 0);
      ];
    fc "cli/src/debug_sandbox/pid_tracker.rs" "pid_tracker_collects_spawned_children" 0 0 0
      [
        (Expect, "failed to create tracker", 0);
        (Expect, "failed to spawn child process", 0);
        (Assert, "expected tracker to include parent pid {parent_pid}", 0);
        (Assert, "expected tracker to include child pid {child_pid}", 0);
      ];
    fc "cli/src/debug_sandbox/pid_tracker.rs" "pid_tracker_collects_bash_subshell_descendants" 0 0 0
      [
        (Expect, "failed to create tracker", 0);
        (Expect, "failed to spawn bash", 0);
        (Expect, "failed to parse subshell pid", 0);
        (Assert, "expected tracker to include subshell pid {subshell_pid}", 0);
      ];
    (* cli/src/desktop_app/mac.rs *)
    fc "cli/src/desktop_app/mac.rs" "finds_chatgpt_app_with_codex_bundle_identifier" 0 0 0 [ (Expect, "create temp dir", 0) ];
    fc "cli/src/desktop_app/mac.rs" "ignores_classic_chatgpt_app" 0 0 0 [ (Expect, "create temp dir", 0) ];
    fc "cli/src/desktop_app/mac.rs" "rejects_unsigned_app_with_codex_bundle_identifier" 0 0 0
      [
        (Expect, "create temp dir", 0);
        (Expect_err, "unsigned app should not satisfy the OpenAI signing requirement", 0);
        (Assert, "unexpected verification error: {err}", 0);
      ];
    fc "cli/src/desktop_app/mac.rs" "rejects_valid_signature_without_openai_signing_identity" 0 0 0
      [
        (Expect, "create temp dir", 0);
        (Expect, "executable parent", 0);
        (Expect, "create executable directory", 0);
        (Expect, "copy executable into app bundle", 0);
        (Expect, "write Info.plist", 0);
        (Expect, "sign app bundle", 0);
        (Assert, "failed to ad-hoc sign app bundle", 0);
        (Expect, "verify app bundle signature", 0);
        (Assert, "ad-hoc signature should be valid", 0);
        (Expect_err, "valid signature without the OpenAI team should not be trusted", 0);
        (Assert, "unexpected verification error: {err}", 0);
      ];
    fc "cli/src/desktop_app/mac.rs" "refuses_to_launch_unsigned_existing_codex_app" 0 0 0
      [
        (Expect, "create temp dir", 0);
        (Expect_err, "unsigned existing app should not be launched", 0);
        (Assert, "unexpected launch error: {err}", 0);
      ];
    fc "cli/src/desktop_app/mac.rs" "parses_mount_point_from_tab_separated_hdiutil_output" 0 0 0 [];
    fc "cli/src/desktop_app/mac.rs" "parses_mount_point_with_spaces" 0 0 0 [];
    fc "cli/src/desktop_app/mac.rs" "codex_new_thread_url_encodes_workspace_path" 0 0 0 [ (Expect, "deep link should parse", 0) ];
    (* cli/src/desktop_app/windows.rs *)
    fc "cli/src/desktop_app/windows.rs" "display_workspace_path_removes_windows_extended_prefix" 0 0 0 [];
    fc "cli/src/desktop_app/windows.rs" "display_workspace_path_preserves_unc_prefix" 0 0 0 [];
    fc "cli/src/desktop_app/windows.rs" "display_workspace_path_leaves_regular_paths_unchanged" 0 0 0 [];
    fc "cli/src/desktop_app/windows.rs" "codex_new_thread_url_encodes_windows_workspace_path" 0 0 0 [];
    fc "cli/src/desktop_app/windows.rs" "codex_new_thread_url_preserves_verbatim_workspace_path" 0 0 0 [];
    (* cli/src/doctor.rs *)
    fc "cli/src/doctor.rs" "overall_status_prefers_fail" 0 0 0 [];
    fc "cli/src/doctor.rs" "websocket_probe_human_output" 0 0 0 [];
    fc "cli/src/doctor.rs" "websocket_error_detail_preserves_categories_without_wire_values" 0 0 0 [];
    fc "cli/src/doctor.rs" "run_sync_check_notifies_progress" 0 0 0 [];
    fc "cli/src/doctor.rs" "run_async_check_notifies_progress" 0 0 0 [];
    fc "cli/src/doctor.rs" "startup_warning_counts_group_known_sources" 0 0 0 [];
    fc "cli/src/doctor.rs" "config_overrides_from_interactive_preserves_global_options" 0 0 0 [];
    fc "cli/src/doctor.rs" "redacted_json_report_structures_and_sanitizes_details" 0 0 0
      [
        (Expect, "serialize report", 0);
        (Expect, "report should serialize", 0);
      ];
    fc "cli/src/doctor.rs" "mcp_check_ignores_disabled_servers" 0 0 0 [ (Expect, "should deserialize disabled MCP config", 0) ];
    fc "cli/src/doctor.rs" "mcp_check_warns_for_optional_http_reachability" 0 0 0 [ (Expect, "should deserialize optional MCP config", 0) ];
    fc "cli/src/doctor.rs" "mcp_check_reports_both_missing_token_and_unreachable_url" 0 0 0 [ (Expect, "required MCP config", 0) ];
    fc "cli/src/doctor.rs" "mcp_check_fails_required_remote_stdio_env_var" 0 0 0
      [
        (Expect, "current exe", 0);
        (Expect, "should deserialize required MCP config", 0);
      ];
    fc "cli/src/doctor.rs" "mcp_check_does_not_probe_environment_stdio_on_the_host" 0 0 0 [ (Expect, "remote MCP config", 0) ];
    fc "cli/src/doctor.rs" "provider_specific_auth_allows_non_openai_provider_without_env_key" 0 0 0 [ (Expect, "non-OpenAI provider should produce a provider-specific check", 0) ];
    fc "cli/src/doctor.rs" "provider_specific_auth_fails_when_provider_env_key_is_missing" 0 0 0 [ (Expect, "non-OpenAI provider should produce a provider-specific check", 0) ];
    fc "cli/src/doctor.rs" "stored_auth_validation_rejects_missing_api_key" 0 0 0 [];
    fc "cli/src/doctor.rs" "stored_auth_validation_rejects_missing_chatgpt_tokens" 0 0 0 [];
    fc "cli/src/doctor.rs" "stored_auth_validation_handles_personal_access_token" 0 0 0 [];
    fc "cli/src/doctor.rs" "provider_reachability_mode_uses_api_key_auth" 0 0 0 [];
    fc "cli/src/doctor.rs" "provider_reachability_uses_active_provider_endpoint" 0 0 0 [];
    fc "cli/src/doctor.rs" "provider_reachability_adds_models_route_probe_for_openai_compatible_base_urls" 0 0 0 [];
    fc "cli/src/doctor.rs" "provider_reachability_skips_route_probe_for_bedrock" 0 0 0 [];
    fc "cli/src/doctor.rs" "provider_reachability_api_key_does_not_require_chatgpt" 0 0 0 [];
    fc "cli/src/doctor.rs" "provider_reachability_chatgpt_uses_inference_endpoint" 0 0 0 [];
    fc "cli/src/doctor.rs" "provider_reachability_outcome_reports_required_failures" 0 0 0 [];
    fc "cli/src/doctor.rs" "provider_reachability_route_404_fails_bad_base_url_path" 0 0 0
      [
        (Expect, "bind test listener", 0);
        (Expect, "listener address", 0);
        (Expect, "probe server thread should finish", 0);
      ];
    fc "cli/src/doctor.rs" "provider_reachability_route_401_keeps_reachability_ok" 0 0 0
      [
        (Expect, "bind test listener", 0);
        (Expect, "listener address", 0);
        (Expect, "probe server thread should finish", 0);
      ];
    fc "cli/src/doctor.rs" "rollout_stats_details_count_plain_and_compressed_files" 0 0 0
      [
        (Expect, "create temp dir", 0);
        (Expect, "create nested rollout dir", 0);
        (Expect, "write rollout file", 0);
        (Expect, "write compressed sibling", 0);
        (Expect, "write compressed rollout", 0);
        (Expect, "write ignored jsonl", 0);
        (Expect, "write ignored compressed file", 0);
        (Expect, "write compression temp file", 0);
        (Expect, "create archived rollout dir", 0);
        (Expect, "write archived compressed rollout", 0);
      ];
    fc "cli/src/doctor.rs" "http_probe_treats_http_status_as_reachable" 0 0 0
      [
        (Expect, "bind test listener", 0);
        (Expect, "listener address", 0);
        (Expect, "accept probe request", 0);
        (Expect, "write response", 0);
        (Expect, "probe server thread should finish", 0);
      ];
    fc "cli/src/doctor.rs" "mcp_http_probe_falls_back_to_get_when_head_times_out" 0 0 0
      [
        (Expect, "bind test listener", 0);
        (Expect, "listener address", 0);
        (Expect, "accept HEAD probe request", 0);
        (Expect, "read HEAD request line", 0);
        (Expect, "signal HEAD receipt", 0);
        (Expect, "accept GET probe request", 0);
        (Expect, "read GET request line", 0);
        (Expect, "write response", 0);
        (Expect, "server should receive HEAD", 0);
        (Expect, "probe server task should finish", 0);
      ];
    fc "cli/src/doctor.rs" "mcp_check_fails_required_missing_stdio_command" 0 0 0 [ (Expect, "should deserialize required MCP config", 0) ];
    fc "cli/src/doctor.rs" "mcp_check_skips_host_path_checks_for_remote_stdio" 0 0 0 [ (Expect, "should deserialize remote MCP config", 0) ];
    fc "cli/src/doctor.rs" "mcp_check_validates_remote_stdio_cwd" 0 0 0
      [
        (Expect, "should deserialize remote MCP config without cwd", 0);
        (Expect, "should deserialize remote MCP config with relative cwd", 0);
      ];
    fc "cli/src/doctor.rs" "read_probe_file_rejects_unreadable_file" 0 0 0
      [
        (Expect, "create temp file", 0);
        (Expect, "write temp file", 0);
        (Expect, "metadata", 0);
        (Expect, "remove read permissions", 0);
        (Expect, "metadata", 0);
        (Expect, "restore read permissions", 0);
      ];
    fc "cli/src/doctor.rs" "executable_path_exists_rejects_non_executable_file" 0 0 0
      [
        (Expect, "create temp file", 0);
        (Expect, "write temp file", 0);
        (Expect, "metadata", 0);
        (Expect, "set non-executable mode", 0);
        (Expect, "metadata", 0);
        (Expect, "set executable mode", 0);
      ];
    fc "cli/src/doctor.rs" "should_enable_color_respects_terminal_inputs" 0 0 0 [];
    fc "cli/src/doctor.rs" "terminal_check_dumb_requires_interactive_stream" 0 0 0 [];
    fc "cli/src/doctor.rs" "terminal_check_warns_for_narrow_terminal" 0 0 0 [];
    fc "cli/src/doctor.rs" "terminal_check_warns_for_declared_narrow_terminal" 0 0 0 [];
    fc "cli/src/doctor.rs" "terminal_check_warns_for_non_utf8_locale" 0 0 0 [];
    fc "cli/src/doctor.rs" "terminal_check_prioritizes_unreadable_terminfo_over_warnings" 0 0 0 [ (Expect, "create tempdir", 0) ];
    fc "cli/src/doctor.rs" "terminal_check_reports_remote_indicators_as_present_only" 0 0 0 [];
    fc "cli/src/doctor.rs" "terminal_check_includes_windows_console_details" 0 0 0 [];
    fc "cli/src/doctor.rs" "terminal_check_allows_missing_tmux_details" 0 0 0 [];
    fc "cli/src/doctor.rs" "color_output_summary_reports_disabled_reasons" 0 0 0 [];
    (* cli/src/doctor/auth_tests.rs *)
    fc "cli/src/doctor/auth_tests.rs" "auth_check_reports_authenticated_workload_identity_without_stored_credentials" 0 0 0
      [
        (Expect, "create Codex home", 0);
        (Expect, "load doctor config", 0);
        (Expect, "serialize report", 0);
      ];
    (* cli/src/doctor/background.rs *)
    fc "cli/src/doctor/background.rs" "not_running_background_server_stays_ok_without_version" 0 0 0 [ (Expect, "tempdir", 0) ];
    fc "cli/src/doctor/background.rs" "running_background_server_reports_app_server_version" 0 0 0 [];
    fc "cli/src/doctor/background.rs" "failed_version_probe_reports_unavailable" 0 0 0 [ (Expect, "tempdir", 0) ];
    fc "cli/src/doctor/background.rs" "configured_updates_and_missing_updater_record_are_visible" 0 0 0
      [
        (Expect, "tempdir", 0);
        (Expect, "state dir", 0);
        (Expect, "settings", 0);
      ];
    fc "cli/src/doctor/background.rs" "invalid_settings_are_not_reported_as_effective" 0 0 0
      [
        (Expect, "tempdir", 0);
        (Expect, "settings", 0);
      ];
    (* cli/src/doctor/desktop/macos_security_tests.rs *)
    fc "cli/src/doctor/desktop/macos_security_tests.rs" "only_matching_enforced_apple_security_events_are_failures" 0 0 0 [ (Assert_eq, "{event}", 0) ];
    fc "cli/src/doctor/desktop/macos_security_tests.rs" "gatekeeper_failures_require_actionable_security_evidence" 0 0 0 [];
    fc "cli/src/doctor/desktop/macos_security_tests.rs" "exhaustion_and_unavailable_history_have_actionable_warnings" 0 0 0 [];
    (* cli/src/doctor/desktop/windows_security_tests.rs *)
    fc "cli/src/doctor/desktop/windows_security_tests.rs" "an_unavailable_reader_is_not_reported_as_clean" 0 0 0 [];
    fc "cli/src/doctor/desktop/windows_security_tests.rs" "every_source_distinguishes_audits_from_blocks" 0 0 0 [ (Assert_eq, "misclassified event {id}", 0) ];
    fc "cli/src/doctor/desktop/windows_security_tests.rs" "defender_distinguishes_detection_and_remediation" 0 0 0 [];
    fc "cli/src/doctor/desktop/windows_security_tests.rs" "only_trusted_codex_executables_are_reported" 0 0 0 [ (Assert_eq, "misclassified {path}", 0) ];
    fc "cli/src/doctor/desktop/windows_security_tests.rs" "evidence_is_bounded_redacted_and_correctly_classified" 0 0 0 [];
    (* cli/src/doctor/desktop_tests.rs *)
    fc "cli/src/doctor/desktop_tests.rs" "current_desktop_session_reports_the_latest_local_handshake" 0 0 0 [ (Expect, "temporary directory should be created", 0) ];
    fc "cli/src/doctor/desktop_tests.rs" "failed_handshake_does_not_expose_sensitive_log_fields" 0 0 0 [ (Expect, "temporary directory should be created", 0) ];
    fc "cli/src/doctor/desktop_tests.rs" "handshake_failure_in_the_middle_of_a_log_segment_is_detected" 0 0 0 [ (Expect, "temporary directory should be created", 0) ];
    fc "cli/src/doctor/desktop_tests.rs" "stopped_desktop_does_not_report_a_failure" 0 0 0 [ (Expect, "temporary directory should be created", 0) ];
    (* cli/src/doctor/disk_tests.rs *)
    fc "cli/src/doctor/disk_tests.rs" "disk_capacity_is_reported_without_loaded_configuration" 0 0 0 [];
    fc "cli/src/doctor/disk_tests.rs" "disk_capacity_thresholds_produce_complete_diagnostics" 0 0 0 [ (Assert_eq, "available bytes: {available}", 0) ];
    fc "cli/src/doctor/disk_tests.rs" "disk_measurement_errors_produce_complete_warning_diagnostics" 0 0 0 [];
    fc "cli/src/doctor/disk_tests.rs" "nonexistent_relative_codex_home_uses_current_directory_capacity" 0 0 0 [];
    (* cli/src/doctor/filesystem_paths_tests.rs *)
    fc "cli/src/doctor/filesystem_paths_tests.rs" "deduplicates_literal_paths_without_expanding_globs_or_special_paths" 0 0 0 [];
    fc "cli/src/doctor/filesystem_paths_tests.rs" "attributes_paths_inherited_through_managed_profiles_to_their_config_layer" 0 0 0 [];
    fc "cli/src/doctor/filesystem_paths_tests.rs" "returns_when_a_probe_process_does_not_exit" 0 0 0 [];
    fc "cli/src/doctor/filesystem_paths_tests.rs" "blocked_probe_fixture" 0 0 0 [];
    fc "cli/src/doctor/filesystem_paths_tests.rs" "attributes_home_relative_subtree_paths_to_their_config_layer" 0 0 0 [];
    fc "cli/src/doctor/filesystem_paths_tests.rs" "excludes_scoped_origins_replaced_by_a_scalar_grant" 0 0 0 [];
    (* cli/src/doctor/git.rs *)
    fc "cli/src/doctor/git.rs" "warns_when_git_repo_has_no_git_executable" 0 0 0 [];
    fc "cli/src/doctor/git.rs" "reports_git_candidates_and_repo_metadata" 0 0 0 [];
    (* cli/src/doctor/network_tests.rs *)
    fc "cli/src/doctor/network_tests.rs" "provider_reachability_rejects_proxy_authentication_challenges" 0 0 0 [];
    (* cli/src/doctor/output.rs *)
    fc "cli/src/doctor/output.rs" "render_human_report_includes_details_by_default_without_color" 0 0 0 [];
    fc "cli/src/doctor/output.rs" "render_human_report_snapshot_covers_environment_rows" 0 0 0 [ (Expect, "endpoint security check should include exclusion targets", 0) ];
    fc "cli/src/doctor/output.rs" "render_human_report_supports_summary_output_without_color" 0 0 0 [];
    fc "cli/src/doctor/output.rs" "render_human_report_includes_threads_row_in_environment" 0 0 0
      [
        (Expect, "threads row should be rendered", 0);
        (Assert, "{threads_line}", 0);
      ];
    fc "cli/src/doctor/output.rs" "render_human_report_includes_memories_db_in_state_health_summary" 0 0 0 [];
    fc "cli/src/doctor/output.rs" "render_human_report_supports_ascii_output" 0 0 0 [];
    fc "cli/src/doctor/output.rs" "render_human_report_includes_redacted_details" 0 0 0 [];
    fc "cli/src/doctor/output.rs" "render_human_report_explains_terminal_warning_issue" 0 0 0 [];
    fc "cli/src/doctor/output.rs" "render_human_report_promotes_notes_without_changing_statuses" 0 0 0 [];
    fc "cli/src/doctor/output.rs" "render_human_report_expands_feature_flags_with_all" 0 0 0 [];
    fc "cli/src/doctor/output.rs" "detail_value_colors_inline_statuses_and_low_signal_values" 0 0 0 [];
    fc "cli/src/doctor/output.rs" "update_note_emphasizes_available_version_and_dims_context" 0 0 0 [];
    fc "cli/src/doctor/output.rs" "redact_detail_distinguishes_database_paths_from_field_labels" 0 0 0 [];
    fc "cli/src/doctor/output.rs" "redact_detail_sanitizes_urls" 0 0 0 [];
    fc "cli/src/doctor/output.rs" "redact_detail_sanitizes_secret_url_path_segments" 0 0 0 [];
    fc "cli/src/doctor/output.rs" "redact_detail_preserves_env_var_names" 0 0 0 [];
    fc "cli/src/doctor/output.rs" "redact_detail_preserves_missing_env_diagnostics" 0 0 0 [];
    fc "cli/src/doctor/output.rs" "missing_env_diagnostics_in_json_and_text" 0 0 0 [];
    fc "cli/src/doctor/output.rs" "redact_detail_preserves_secret_presence_booleans" 0 0 0 [];
    fc "cli/src/doctor/output.rs" "render_human_report_can_emit_color" 0 0 0 [];
    fc "cli/src/doctor/output.rs" "copyable_items_use_check_status" 0 0 0 [];
    (* cli/src/doctor/progress.rs *)
    fc "cli/src/doctor/progress.rs" "progress_is_quiet_for_json" 0 0 0 [];
    fc "cli/src/doctor/progress.rs" "progress_is_quiet_for_non_tty" 0 0 0 [];
    fc "cli/src/doctor/progress.rs" "progress_is_quiet_for_dumb_terminal" 0 0 0 [];
    fc "cli/src/doctor/progress.rs" "progress_is_shown_for_human_tty_output" 0 0 0 [];
    (* cli/src/doctor/sandbox_tests.rs *)
    fc "cli/src/doctor/sandbox_tests.rs" "reports_missing_linux_sandbox_helper" 0 0 0
      [
        (Expect, "create Codex home", 0);
        (Expect, "load sandbox config", 0);
      ];
    fc "cli/src/doctor/sandbox_tests.rs" "reports_refresh_failure_after_setup_completed" 0 0 0
      [
        (Expect, "create Codex home", 0);
        (Expect, "fixture parent", 0);
        (Expect, "create fixture directory", 0);
        (Expect, "write sandbox fixture", 0);
        (Expect, "write refresh failure", 0);
        (Expect, "write elevated sandbox config", 0);
        (Expect, "load sandbox config", 0);
      ];
    fc "cli/src/doctor/sandbox_tests.rs" "rejects_oversized_setup_failure_reports" 0 0 0
      [
        (Expect, "create Codex home", 0);
        (Expect, "write oversized setup failure", 0);
        (Expect, "write elevated sandbox config", 0);
        (Expect, "load sandbox config", 0);
      ];
    fc "cli/src/doctor/sandbox_tests.rs" "reports_malformed_setup_failure_reports" 0 0 0
      [
        (Expect, "create Codex home", 0);
        (Expect, "setup failure report parent", 0);
        (Expect, "create sandbox directory", 0);
        (Expect, "write malformed setup failure report", 0);
        (Expect, "write elevated sandbox config", 0);
        (Expect, "load sandbox config", 0);
      ];
    (* cli/src/doctor/security_tests.rs *)
    fc "cli/src/doctor/security_tests.rs" "no_endpoint_products_require_no_remediation" 0 0 0 [];
    fc "cli/src/doctor/security_tests.rs" "unavailable_endpoint_inspection_does_not_require_remediation" 0 0 0 [];
    fc "cli/src/doctor/security_tests.rs" "each_endpoint_product_requires_vendor_specific_app_exclusions" 0 0 0
      [
        (Assert_eq, "{product}", 0);
        (Assert, "{product}: {:?}", 1);
        (Expect, "detected endpoint protection should require remediation", 0);
        (Assert_eq, "{product}", 0);
        (Assert, "{product}: endpoint diagnostics should only refer to Codex", 0);
        (Expect, "serialize endpoint check", 0);
        (Assert_eq, "{product}", 0);
        (Assert_eq, "{product}", 0);
        (Assert, "{product}: {}", 1);
        (Assert, "{product}: {}", 1);
        (Expect, "endpoint product should have vendor-specific guidance", 0);
        (Assert, "{product}: {remedy}", 0);
        (Assert, "{product}", 0);
        (Assert, "{product}", 0);
        (Assert, "{product}: {sentence}", 0);
        (Assert, "{product}: {remedy}", 0);
        (Assert, "{product}: {remedy}", 0);
        (Assert, "{product}: {remedy}", 0);
        (Assert, "{product}: {remedy}", 0);
        (Assert, "{product}: {remedy}", 0);
        (Assert, "{product}: {remedy}", 0);
        (Assert, "{product}: {remedy}", 0);
        (Assert, "{product}: {remedy}", 0);
        (Assert, "{product}: {remedy}", 0);
      ];
    fc "cli/src/doctor/security_tests.rs" "multiple_endpoint_products_each_get_distinct_guidance" 0 0 0 [ (Assert_eq, "{product}", 0) ];
    fc "cli/src/doctor/security_tests.rs" "endpoint_product_guidance_preserves_structured_json_contract" 0 0 0 [ (Expect, "serialize endpoint check", 0) ];
    fc "cli/src/doctor/security_tests.rs" "detected_products_preserve_partial_inspection_visibility" 0 0 0 [];
    (* cli/src/doctor/system.rs *)
    fc "cli/src/doctor/system.rs" "system_check_reports_os_language_locale_editor_and_pager_env" 0 0 0 [];
    fc "cli/src/doctor/system.rs" "system_check_handles_missing_os_language" 0 0 0 [];
    (* cli/src/doctor/thread_inventory.rs *)
    fc "cli/src/doctor/thread_inventory.rs" "thread_inventory_check_ok_when_rollouts_match_db" 0 0 0 [];
    fc "cli/src/doctor/thread_inventory.rs" "thread_inventory_check_warns_for_missing_stale_and_mismatched_rows" 0 0 0 [ (Expect, "missing active sample", 0) ];
    fc "cli/src/doctor/thread_inventory.rs" "thread_inventory_check_uses_metadata_id_when_filename_and_db_disagree" 0 0 0
      [
        (Expect, "metadata thread id", 0);
        (Expect, "rollout file", 0);
        (Expect, "rollout line", 0);
        (Panic, "expected session metadata", 0);
        (Expect, "rollout line", 0);
        (Expect, "rollout file", 0);
      ];
    fc "cli/src/doctor/thread_inventory.rs" "thread_inventory_check_ignores_invalid_utf8_after_session_metadata" 0 0 0
      [
        (Expect, "rollout file", 0);
        (Expect, "rollout file", 0);
      ];
    fc "cli/src/doctor/thread_inventory.rs" "thread_inventory_check_matches_compressed_rollouts_to_canonical_db_paths" 0 0 0 [];
    fc "cli/src/doctor/thread_inventory.rs" "thread_inventory_check_prefers_plain_rollout_over_compressed_sibling" 0 0 0 [];
    fc "cli/src/doctor/thread_inventory.rs" "thread_inventory_check_uses_compressed_metadata_id_and_legacy_filename_fallback" 0 0 0
      [
        (Expect, "metadata thread id", 0);
        (Expect, "rollout file", 0);
        (Expect, "rollout line", 0);
        (Panic, "expected session metadata", 0);
        (Expect, "rollout line", 0);
        (Expect, "rollout file", 0);
        (Expect, "legacy rollout", 0);
      ];
    fc "cli/src/doctor/thread_inventory.rs" "thread_inventory_check_reports_corrupt_compressed_rollout_without_stale_row" 0 0 0
      [
        (Expect, "rollout file name", 0);
        (Expect, "corrupt compressed rollout", 0);
        (Expect, "remove plain rollout", 0);
      ];
    fc "cli/src/doctor/thread_inventory.rs" "thread_inventory_check_ignores_compression_temp_files" 0 0 0
      [
        (Expect, "rollout temp parent", 0);
        (Expect, "rollout temp dir", 0);
        (Expect, "rollout temp file", 0);
      ];
    fc "cli/src/doctor/thread_inventory.rs" "thread_id_from_rollout_falls_back_for_legacy_non_meta_record" 0 0 0
      [
        (Expect, "temp dir", 0);
        (Expect, "legacy rollout", 0);
        (Expect, "legacy rollout", 0);
      ];
    fc "cli/src/doctor/thread_inventory.rs" "thread_id_from_rollout_uses_metadata_after_pre_header_record" 0 0 0
      [
        (Expect, "metadata thread id", 0);
        (Expect, "rollout file", 0);
        (Expect, "rollout line", 0);
        (Panic, "expected session metadata", 0);
        (Expect, "rollout line", 0);
        (Expect, "rollout file", 0);
      ];
    fc "cli/src/doctor/thread_inventory.rs" "thread_id_from_rollout_uses_metadata_at_header_line_limit" 0 0 0
      [
        (Expect, "metadata thread id", 0);
        (Expect, "rollout file", 0);
        (Expect, "rollout line", 0);
        (Panic, "expected session metadata", 0);
        (Expect, "rollout line", 0);
        (Expect, "rollout file", 0);
      ];
    fc "cli/src/doctor/thread_inventory.rs" "thread_id_from_rollout_stops_after_legacy_header_line_limit" 0 0 0
      [
        (Expect, "temp dir", 0);
        (Expect, "legacy rollout", 0);
      ];
    fc "cli/src/doctor/thread_inventory.rs" "thread_id_from_rollout_rejects_unusable_headers" 0 0 0
      [
        (Expect, "temp dir", 0);
        (Expect, "empty rollout", 0);
        (Expect, "invalid rollout", 0);
        (Expect, "invalid utf8 rollout", 0);
        (Expect, "unknown history mode rollout", 0);
        (Assert, "{} should be unusable", 1);
      ];
    fc "cli/src/doctor/thread_inventory.rs" "source_category_coarsens_structured_sources" 0 0 0 [];
    fc "cli/src/doctor/thread_inventory.rs" "count_summary_caps_distinct_values" 0 0 0 [];
    (* cli/src/doctor/title.rs *)
    fc "cli/src/doctor/title.rs" "terminal_title_reports_default_items_and_git_project_name" 0 0 0 [];
    fc "cli/src/doctor/title.rs" "terminal_title_reports_disabled_configuration" 0 0 0 [];
    fc "cli/src/doctor/title.rs" "terminal_title_reports_project_config_fallback" 0 0 0 [];
    fc "cli/src/doctor/title.rs" "terminal_title_accepts_configured_items" 0 0 0 [];
    fc "cli/src/doctor/title.rs" "terminal_title_omits_project_when_project_item_is_not_selected" 0 0 0 [];
    fc "cli/src/doctor/title.rs" "terminal_title_warns_for_invalid_configured_items" 0 0 0 [];
    fc "cli/src/doctor/title.rs" "terminal_title_warns_when_all_configured_items_are_invalid" 0 0 0 [];
    fc "cli/src/doctor/title.rs" "terminal_title_project_value_uses_tui_truncation_shape" 0 0 0 [];
    (* cli/src/doctor/updates.rs *)
    fc "cli/src/doctor/updates.rs" "version_http_probe_decodes_json_and_rejects_invalid_responses" 0 0 0 [ (Assert, "{endpoint} must not be accepted", 0) ];
    fc "cli/src/doctor/updates.rs" "macos_update_probe_uses_the_persisted_production_appcast_feed" 0 0 0
      [
        (Expect, "temporary home should be created", 0);
        (Expect, "production appcast state directory should be created", 0);
        (Expect, "production appcast state should be created", 0);
      ];
    fc "cli/src/doctor/updates.rs" "macos_staged_updates_require_a_newer_matching_extracted_bundle" 0 0 0
      [
        (Expect, "temporary Sparkle cache should be created", 0);
        (Expect, "unrelated Sparkle cache directory should be created", 0);
        (Expect, "external fixture should be created", 0);
        (Expect, "symlinked staged app fixture should be created", 0);
      ];
    fc "cli/src/doctor/updates.rs" "windows_store_updates_compare_all_four_production_build_components" 0 0 0 [];
    fc "cli/src/doctor/updates.rs" "is_newer_compares_plain_semver" 0 0 0 [];
    fc "cli/src/doctor/updates.rs" "update_action_labels_install_contexts" 0 0 0 [];
    (* cli/src/doctor/windows_dev_drive_tests.rs *)
    fc "cli/src/doctor/windows_dev_drive_tests.rs" "the_windows_system_volume_is_not_a_dev_drive" 0 0 0
      [
        (Expect, "Windows exposes its system directory", 0);
        (Expect, "the system volume can be inspected", 0);
      ];
    (* cli/src/exec_args_tests.rs *)
    fc "cli/src/exec_args_tests.rs" "exec_help_documents_cyber_access_program" 0 0 0 [ (Expect_err, "help should short-circuit", 0) ];
    (* cli/src/exec_server_args_tests.rs *)
    fc "cli/src/exec_server_args_tests.rs" "exec_server_help_documents_remote_options" 0 0 0 [ (Expect_err, "help should exit before running the executor", 0) ];
    (* cli/src/login.rs *)
    fc "cli/src/login.rs" "config_server_device_code_prompt_shows_verification_url_and_code" 0 0 0 [ (Expect, "valid verification URL", 0) ];
    fc "cli/src/login.rs" "logout_config_server_rejects_an_in_progress_first_login" 5 2 0
      [
        (Expect, "config server", 0);
        (Expect_err, "first login still owns the grant reservation", 0);
      ];
    fc "cli/src/login.rs" "logout_config_server_respects_local_network_policy" 6 1 0
      [
        (Expect_err, "logout discovery should fail for a denied destination", 0);
        (Expect_err, "logout discovery connected to a denied destination", 0);
      ];
    fc "cli/src/login.rs" "clears_existing_auth_before_login" 0 0 0
      [
        (Expect, "create temporary Codex home", 0);
        (Expect, "save existing auth", 0);
        (Expect, "load auth after cleanup", 0);
      ];
    fc "cli/src/login.rs" "formats_long_key" 0 0 0 [];
    fc "cli/src/login.rs" "short_key_returns_stars" 0 0 0 [];
    (* cli/src/login_status_tests.rs *)
    fc "cli/src/login_status_tests.rs" "workload_identity_status_shows_chatgpt_principal_workspace_and_email" 0 0 0 [];
    fc "cli/src/login_status_tests.rs" "workload_identity_status_shows_chatgpt_identity_without_email" 0 0 0 [];
    fc "cli/src/login_status_tests.rs" "workload_identity_status_shows_api_service_account_and_project" 0 0 0 [];
    (* cli/src/login_storage_tests.rs *)
    fc "cli/src/login_storage_tests.rs" "login_default_filter_records_sanitized_storage_fallback" 5 0 0
      [
        (Assert, "{logs}", 0);
        (Assert, "{logs}", 0);
        (Assert, "{logs}", 0);
        (Assert, "{logs}", 0);
        (Assert, "{logs}", 0);
      ];
    fc "cli/src/login_storage_tests.rs" "login_storage_error_displays_context_and_cause" 2 0 0 [ (Assert, "{message}", 0) ];
    (* cli/src/main.rs *)
    fc "cli/src/main.rs" "interactive_tui_future_stays_bounded" 0 0 0 [ (Assert, "interactive TUI future is {size} bytes", 0) ];
    fc "cli/src/main.rs" "windows_update_command_resolution_ignores_relative_path_entries" 0 0 0
      [
        (Expect, "current directory", 0);
        (Expect, "relative decoy directory", 0);
        (Expect, "trusted PATH directory", 0);
        (Expect, "decoy directory should be relative to cwd", 0);
        (Expect, "write cwd-relative decoy", 0);
        (Expect, "write trusted PATH command", 0);
        (Expect, "join synthetic PATH", 0);
        (Expect, "resolve update command", 0);
        (Expect, "cwd-local decoy", 0);
        (Expect, "decoy filename", 0);
        (Expect, "join relative-only PATH", 0);
        (Expect_err, "relative-only PATH should not resolve a cwd command", 0);
      ];
    fc "cli/src/main.rs" "updater_http_client_factory_honors_respect_system_proxy" 0 0 0
      [
        (Expect, "temporary Codex home", 0);
        (Expect, "config should load", 0);
        (Expect, "updater configuration", 0);
      ];
    fc "cli/src/main.rs" "updater_http_client_factory_propagates_config_errors" 0 0 0
      [
        (Anyhow, "invalid config", 0);
        (Expect_err, "invalid configuration must prevent updates", 0);
      ];
    fc "cli/src/main.rs" "updater_http_client_factory_enforces_application_requirements" 0 0 0
      [
        (Expect, "temporary Codex home", 0);
        (Expect, "write managed requirements", 0);
        (Expect, "load managed configuration", 0);
        (Expect, "updater configuration", 0);
        (Expect, "URL", 0);
        (Expect, "URL", 0);
      ];
    fc "cli/src/main.rs" "profile_loader_overrides_use_explicit_codex_home" 2 0 0 [];
    fc "cli/src/main.rs" "profile_v2_is_rejected_for_config_management_subcommands" 0 0 0 [];
    fc "cli/src/main.rs" "profile_v2_is_allowed_for_runtime_subcommands" 0 0 0
      [
        (Expect, "resume supports profile-v2", 0);
        (Expect, "debug prompt-input supports profile-v2", 0);
        (Expect, "mcp supports profile-v2", 0);
        (Expect, "sandbox supports config profile", 0);
      ];
    fc "cli/src/main.rs" "import_remains_an_interactive_prompt" 0 0 0 [ (Expect, "parse", 0) ];
    fc "cli/src/main.rs" "profile_v2_rejects_non_plain_names_at_parse_time" 0 0 0 [];
    fc "cli/src/main.rs" "worktree_flag_supports_interactive_exec_and_explicit_fork_positions" 0 0 0
      [
        (Expect, "parse worktree command", 0);
        (Assert, "supported worktree command should be accepted: {arguments:?}", 0);
      ];
    fc "cli/src/main.rs" "worktree_flag_rejects_unsupported_session_and_management_commands" 0 0 0
      [
        (Expect, "parse shared worktree flag", 0);
        (Expect_err, "unsupported worktree command", 0);
      ];
    fc "cli/src/main.rs" "exec_resume_last_accepts_prompt_positional" 0 0 0
      [
        (Expect, "parse should succeed", 0);
        (Panic, "expected exec subcommand", 0);
        (Panic, "expected exec resume", 0);
      ];
    fc "cli/src/main.rs" "exec_resume_accepts_output_flags_after_subcommand" 0 0 0
      [
        (Expect, "parse should succeed", 0);
        (Panic, "expected exec subcommand", 0);
        (Panic, "expected exec resume", 0);
      ];
    fc "cli/src/main.rs" "dangerous_bypass_conflicts_with_approval_policy" 0 0 0 [ (Expect_err, "conflicting permission flags should be rejected", 0) ];
    fc "cli/src/main.rs" "approve_for_me_configures_interactive_mode" 0 0 0 [ (Expect, "parse flag", 0) ];
    fc "cli/src/main.rs" "approve_for_me_help_explains_interactive_scope_and_hides_alias" 0 0 0
      [
        (Assert, "{help}", 0);
        (Assert_eq, "{help}", 0);
        (Assert_eq, "{help}", 0);
      ];
    fc "cli/src/main.rs" "approve_for_me_defaults_propagate_from_root_to_exec" 0 0 0 [];
    fc "cli/src/main.rs" "later_exec_sandbox_partially_overrides_approve_for_me" 0 0 0 [];
    fc "cli/src/main.rs" "later_approve_for_me_overrides_root_exec_sandbox" 0 0 0 [];
    fc "cli/src/main.rs" "later_resume_approval_policy_partially_overrides_approve_for_me" 0 0 0 [];
    fc "cli/src/main.rs" "approve_for_me_preserves_root_permissions_for_later_sessions" 0 0 0 [];
    fc "cli/src/main.rs" "approve_for_me_conflicts_with_explicit_interactive_permissions" 0 0 0 [ (Expect_err, "permission flags should conflict", 0) ];
    fc "cli/src/main.rs" "debug_prompt_input_parses_prompt_and_images" 0 0 0
      [
        (Expect, "parse", 0);
        (Panic, "expected debug prompt-input subcommand", 0);
      ];
    fc "cli/src/main.rs" "debug_models_parses_bundled_flag" 0 0 0
      [
        (Expect, "parse", 0);
        (Panic, "expected debug models subcommand", 0);
      ];
    fc "cli/src/main.rs" "responses_subcommand_is_not_registered" 0 0 0 [];
    fc "cli/src/main.rs" "queue_help_lists_supported_options" 0 0 0 [];
    fc "cli/src/main.rs" "tcp_tunnel_is_hidden_and_accepts_an_ssh_proxy_route" 0 0 0
      [
        (Assert, "{root_help}", 0);
        (Expect, "SSH proxy route should parse", 0);
      ];
    fc "cli/src/main.rs" "plugin_marketplace_help_uses_plugin_namespace" 0 0 0
      [
        (Assert, "{help}", 0);
        (Assert, "{help}", 0);
      ];
    fc "cli/src/main.rs" "plugin_marketplace_add_parses_under_plugin" 0 0 0 [ (Expect, "parse", 0) ];
    fc "cli/src/main.rs" "plugin_marketplace_upgrade_parses_under_plugin" 0 0 0 [ (Expect, "parse", 0) ];
    fc "cli/src/main.rs" "plugin_add_parses_under_plugin" 0 0 0 [ (Expect, "parse", 0) ];
    fc "cli/src/main.rs" "plugin_list_parses_under_plugin" 0 0 0 [ (Expect, "parse", 0) ];
    fc "cli/src/main.rs" "plugin_remove_parses_under_plugin" 0 0 0 [ (Expect, "parse", 0) ];
    fc "cli/src/main.rs" "update_parses_as_update_subcommand" 0 0 0 [ (Expect, "parse", 0) ];
    fc "cli/src/main.rs" "archive_merges_scoped_tui_flags" 0 0 0 [];
    fc "cli/src/main.rs" "delete_force_requires_uuid" 0 0 0 [ (Expect_err, "name should require prompt", 0) ];
    fc "cli/src/main.rs" "sandbox_runs_launcher_executable" 0 0 0
      [
        (Expect, "parse sandbox executable", 0);
        (Panic, "expected sandbox command", 0);
      ];
    fc "cli/src/main.rs" "sandbox_uninstall_respects_command_separator" 0 0 0
      [
        (Expect, "parse", 0);
        (Expect, "parse forwarded command", 0);
        (Panic, "expected sandbox command", 0);
      ];
    fc "cli/src/main.rs" "sandbox_parses_permission_profile" 0 0 0
      [
        (Expect, "parse", 0);
        (Panic, "expected sandbox command", 0);
      ];
    fc "cli/src/main.rs" "sandbox_parses_legacy_permissions_profile_alias" 0 0 0
      [
        (Expect, "parse", 0);
        (Panic, "expected sandbox command", 0);
      ];
    fc "cli/src/main.rs" "sandbox_help_only_shows_singular_permission_profile" 0 0 0
      [
        (Assert, "{help}", 0);
        (Assert, "{help}", 0);
      ];
    fc "cli/src/main.rs" "sandbox_parses_permissions_profile_short_alias" 0 0 0
      [
        (Expect, "parse", 0);
        (Panic, "expected sandbox command", 0);
      ];
    fc "cli/src/main.rs" "sandbox_parses_config_profile" 0 0 0
      [
        (Expect, "parse", 0);
        (Panic, "expected sandbox command", 0);
      ];
    fc "cli/src/main.rs" "sandbox_rejects_explicit_profile_controls_without_profile" 0 0 0 [ (Expect_err, "parse should fail", 0) ];
    fc "cli/src/main.rs" "plugin_marketplace_remove_parses_under_plugin" 0 0 0 [ (Expect, "parse", 0) ];
    fc "cli/src/main.rs" "marketplace_no_longer_parses_at_top_level" 0 0 0 [];
    fc "cli/src/main.rs" "format_exit_messages_skips_zero_usage" 0 0 0 [];
    fc "cli/src/main.rs" "format_exit_messages_preserves_auth_env_through_tui_runner" 0 0 0 [];
    fc "cli/src/main.rs" "format_exit_messages_includes_session_id_without_resume_hint" 0 0 0 [];
    fc "cli/src/main.rs" "format_exit_messages_includes_session_id_for_fatal_exit_without_resume_hint" 0 0 0 [];
    fc "cli/src/main.rs" "format_exit_messages_includes_resume_hint_for_fatal_exit" 0 0 0 [];
    fc "cli/src/main.rs" "format_exit_messages_includes_resume_hint_without_color" 0 0 0 [];
    fc "cli/src/main.rs" "format_exit_messages_applies_color_when_enabled" 0 0 0 [];
    fc "cli/src/main.rs" "format_exit_messages_names_picker_item_when_thread_has_name" 0 0 0 [];
    fc "cli/src/main.rs" "format_exit_messages_colors_commands_and_thread_name" 0 0 0 [];
    fc "cli/src/main.rs" "resume_model_flag_applies_when_no_root_flags" 0 0 0 [];
    fc "cli/src/main.rs" "resume_and_fork_preserve_no_daemon" 0 0 0 [];
    fc "cli/src/main.rs" "resume_and_fork_preserve_no_alt_screen" 0 0 0 [];
    fc "cli/src/main.rs" "resume_picker_logic_none_and_not_last" 0 0 0 [];
    fc "cli/src/main.rs" "resume_picker_logic_last" 0 0 0 [];
    fc "cli/src/main.rs" "resume_last_accepts_prompt_positional" 0 0 0 [];
    fc "cli/src/main.rs" "resume_last_rejects_explicit_session_and_prompt" 0 0 0 [ (Expect_err, "--last with an explicit session and prompt should be rejected", 0) ];
    fc "cli/src/main.rs" "resume_picker_logic_with_session_id" 0 0 0 [];
    fc "cli/src/main.rs" "resume_with_session_id_accepts_prompt_positional" 0 0 0 [];
    fc "cli/src/main.rs" "resume_all_flag_sets_show_all" 0 0 0 [];
    fc "cli/src/main.rs" "resume_include_non_interactive_flag_sets_source_filter_override" 0 0 0 [];
    fc "cli/src/main.rs" "resume_merges_option_flags" 0 0 0 [];
    fc "cli/src/main.rs" "resume_merges_dangerously_bypass_flag" 0 0 0 [];
    fc "cli/src/main.rs" "resume_merges_bypass_hook_trust_flag" 0 0 0 [];
    fc "cli/src/main.rs" "fork_picker_logic_none_and_not_last" 0 0 0 [];
    fc "cli/src/main.rs" "fork_picker_logic_last" 0 0 0 [];
    fc "cli/src/main.rs" "fork_last_accepts_prompt_positional" 0 0 0 [];
    fc "cli/src/main.rs" "fork_last_rejects_explicit_session_and_prompt" 0 0 0 [ (Expect_err, "--last with an explicit session and prompt should be rejected", 0) ];
    fc "cli/src/main.rs" "fork_picker_logic_with_session_id" 0 0 0 [];
    fc "cli/src/main.rs" "fork_with_session_id_accepts_prompt_positional" 0 0 0 [];
    fc "cli/src/main.rs" "fork_all_flag_sets_show_all" 0 0 0 [];
    fc "cli/src/main.rs" "app_server_analytics_default_disabled_without_flag" 0 0 0 [];
    fc "cli/src/main.rs" "app_server_remote_control_startup_flag_enables_remote_control" 0 0 0 [];
    fc "cli/src/main.rs" "app_server_analytics_default_enabled_with_flag" 0 0 0 [];
    fc "cli/src/main.rs" "strict_config_parses_for_supported_commands" 0 0 0
      [
        (Expect, "parse", 0);
        (Expect, "parse", 0);
        (Expect, "parse", 0);
      ];
    fc "cli/src/main.rs" "exec_server_forward_parses_shared_remote_options" 0 0 0 [ (Expect, "parse forward", 0) ];
    fc "cli/src/main.rs" "exec_server_forward_requires_registration_and_destination" 0 0 0 [];
    fc "cli/src/main.rs" "root_strict_config_is_supported_for_exec_server" 0 0 0
      [
        (Expect, "parse", 0);
        (Expect, "exec-server should support root --strict-config", 0);
      ];
    fc "cli/src/main.rs" "root_strict_config_is_rejected_for_unsupported_subcommands" 0 0 0
      [
        (Expect, "parse", 0);
        (Expect_err, "mcp should not support root --strict-config", 0);
        (Expect, "parse", 0);
        (Expect_err, "remote-control should not support root --strict-config", 0);
      ];
    fc "cli/src/main.rs" "app_server_subcommands_reject_strict_config" 0 0 0 [ (Expect_err, "app-server proxy should not support --strict-config", 0) ];
    fc "cli/src/main.rs" "reject_remote_flag_for_remote_control" 0 0 0
      [
        (Expect, "parse", 0);
        (Panic, "expected remote-control subcommand", 0);
        (Expect_err, "remote-control should reject root --remote", 0);
      ];
    fc "cli/src/main.rs" "remote_control_pair_parses" 0 0 0
      [
        (Expect, "parse", 0);
        (Panic, "expected remote-control subcommand", 0);
      ];
    fc "cli/src/main.rs" "remote_flag_parses_for_interactive_root" 0 0 0 [ (Expect, "parse", 0) ];
    fc "cli/src/main.rs" "remote_auth_token_env_flag_parses_for_interactive_root" 0 0 0 [ (Expect, "parse", 0) ];
    fc "cli/src/main.rs" "remote_flag_parses_for_resume_subcommand" 0 0 0
      [
        (Expect, "parse", 0);
        (Expect, "resume present", 0);
        (Panic, "expected resume subcommand", 0);
      ];
    fc "cli/src/main.rs" "agents_subcommand_accepts_remote_session_options" 0 0 0
      [
        (Expect, "parse", 0);
        (Panic, "expected agents subcommand", 0);
      ];
    fc "cli/src/main.rs" "reject_remote_mode_for_non_interactive_subcommands" 0 0 0 [ (Expect_err, "non-interactive subcommands should reject --remote", 0) ];
    fc "cli/src/main.rs" "reject_remote_auth_token_env_for_non_interactive_subcommands" 0 0 0 [ (Expect_err, "non-interactive subcommands should reject --remote-auth-token-env", 0) ];
    fc "cli/src/main.rs" "reject_remote_auth_token_env_for_app_server_generate_internal_json_schema" 0 0 0 [ (Expect_err, "non-interactive app-server subcommands should reject --remote-auth-token-env", 0) ];
    fc "cli/src/main.rs" "app_server_grpc_code_mode_host_url_parses_independently_of_listen_transport" 0 0 0 [ (Expect, "test endpoint should parse", 0) ];
    fc "cli/src/main.rs" "app_server_rejects_invalid_code_mode_host_urls" 0 0 0 [ (Expect_err, "invalid code-mode host endpoint should fail argument parsing", 0) ];
    fc "cli/src/main.rs" "app_server_listen_websocket_url_parses" 0 0 0 [ (Expect, "valid socket address", 0) ];
    fc "cli/src/main.rs" "app_server_listen_stdio_url_parses" 0 0 0 [];
    fc "cli/src/main.rs" "app_server_stdio_flag_parses" 0 0 0 [];
    fc "cli/src/main.rs" "app_server_stdio_flag_conflicts_with_listen" 0 0 0 [ (Expect_err, "--stdio and --listen should be rejected together", 0) ];
    fc "cli/src/main.rs" "app_server_listen_unix_socket_url_parses" 0 0 0 [];
    fc "cli/src/main.rs" "app_server_listen_unix_socket_path_parses" 0 0 0 [ (Expect, "absolute path should parse", 0) ];
    fc "cli/src/main.rs" "app_server_listen_off_parses" 0 0 0 [];
    fc "cli/src/main.rs" "app_server_listen_invalid_url_fails_to_parse" 0 0 0 [];
    fc "cli/src/main.rs" "app_server_proxy_subcommand_parses" 0 0 0 [];
    fc "cli/src/main.rs" "app_server_daemon_subcommands_parse" 0 0 0 [];
    fc "cli/src/main.rs" "app_server_proxy_sock_path_parses" 0 0 0
      [
        (Panic, "expected proxy subcommand", 0);
        (Expect, "relative path should resolve", 0);
      ];
    fc "cli/src/main.rs" "reject_remote_auth_token_env_for_app_server_proxy" 0 0 0 [ (Expect_err, "app-server proxy should reject --remote-auth-token-env", 0) ];
    fc "cli/src/main.rs" "reject_remote_auth_token_env_for_app_server_version" 0 0 0 [ (Expect_err, "app-server daemon version should reject --remote-auth-token-env", 0) ];
    fc "cli/src/main.rs" "app_server_capability_token_flags_parse" 0 0 0 [];
    fc "cli/src/main.rs" "app_server_signed_bearer_flags_parse" 0 0 0 [];
    fc "cli/src/main.rs" "app_server_rejects_removed_insecure_non_loopback_flag" 0 0 0 [];
    fc "cli/src/main.rs" "features_enable_parses_feature_name" 0 0 0
      [
        (Expect, "parse should succeed", 0);
        (Panic, "expected features subcommand", 0);
        (Panic, "expected features enable", 0);
      ];
    fc "cli/src/main.rs" "features_disable_parses_feature_name" 0 0 0
      [
        (Expect, "parse should succeed", 0);
        (Panic, "expected features subcommand", 0);
        (Panic, "expected features disable", 0);
      ];
    fc "cli/src/main.rs" "feature_toggles_known_features_generate_overrides" 0 0 0 [ (Expect, "valid features", 0) ];
    fc "cli/src/main.rs" "feature_toggles_accept_legacy_linux_sandbox_flag" 0 0 0 [ (Expect, "valid features", 0) ];
    fc "cli/src/main.rs" "feature_toggles_accept_removed_image_detail_original_flag" 0 0 0 [ (Expect, "valid features", 0) ];
    fc "cli/src/main.rs" "feature_toggles_accept_removed_enable_fanout_flag" 0 0 0 [ (Expect, "valid features", 0) ];
    fc "cli/src/main.rs" "feature_toggles_accept_removed_item_ids_flag" 0 0 0 [ (Expect, "valid features", 0) ];
    fc "cli/src/main.rs" "feature_toggles_unknown_feature_errors" 0 0 0 [ (Expect_err, "feature should be rejected", 0) ];
    fc "cli/src/main.rs" "strict_config_with_unknown_enable_errors" 0 0 0 [];
    fc "cli/src/main.rs" "strict_config_with_unknown_disable_errors" 0 0 0 [];
    fc "cli/src/main.rs" "strict_config_with_compound_enable_errors" 0 0 0 [];
    (* cli/src/marketplace_cmd.rs *)
    fc "cli/src/marketplace_cmd.rs" "sparse_paths_parse_before_or_after_source" 0 0 0 [];
    fc "cli/src/marketplace_cmd.rs" "upgrade_subcommand_parses_optional_marketplace_name" 0 0 0 [];
    fc "cli/src/marketplace_cmd.rs" "remove_subcommand_parses_marketplace_name" 0 0 0 [];
    (* cli/src/mcp_cmd_tests.rs *)
    fc "cli/src/mcp_cmd_tests.rs" "oauth_client_secret_is_redacted_in_parsed_command_debug" 0 0 0
      [
        (Expect, "parse confidential client arguments", 0);
        (Panic, "expected MCP add", 0);
        (Expect, "HTTP arguments", 0);
      ];
    fc "cli/src/mcp_cmd_tests.rs" "oauth_client_secret_requires_url_and_client_id_without_disclosure" 0 0 0 [ (Expect_err, "client secret requires both HTTP URL and client ID", 0) ];
    fc "cli/src/mcp_cmd_tests.rs" "unrelated_edits_leave_admin_helper_grants_in_system_config" 9 2 1 [];
    fc "cli/src/mcp_cmd_tests.rs" "application_network_mcp_add_denies_initial_oauth_discovery_before_connect" 9 3 1 [];
    fc "cli/src/mcp_cmd_tests.rs" "application_network_mcp_add_discovers_when_policy_is_disabled" 4 3 1
      [
        (Expect, "recorded requests", 0);
        (Assert, "the positive control must perform real OAuth discovery", 0);
      ];
    fc "cli/src/mcp_cmd_tests.rs" "application_network_mcp_login_denies_even_an_allowed_mcp_server" 6 3 1
      [
        (Assert, "MCP identity allowlist must permit this server", 0);
        (Expect_err, "MCP permission must not override application network restrictions", 0);
        (Assert, "{message}", 0);
      ];
    fc "cli/src/mcp_cmd_tests.rs" "application_network_loader_denies_unlisted_destination_before_connect" 9 3 1 [];
    fc "cli/src/mcp_cmd_tests.rs" "application_network_loader_allows_listed_https_destination_to_connect" 8 5 1 [ (Assert, "the raw listener cannot complete TLS", 0) ];
    fc "cli/src/mcp_cmd_tests.rs" "application_network_loader_rejects_malformed_managed_policy" 1 1 1
      [
        (Expect_err, "invalid application policy must not load as unrestricted", 0);
        (Assert, "{message}", 0);
        (Assert, "{message}", 0);
      ];
    (* cli/src/mcp_login_tests.rs *)
    fc "cli/src/mcp_login_tests.rs" "callback_line_accepts_crlf_and_eof_after_input" 0 0 0 [ (Expect, "read callback URL", 0) ];
    fc "cli/src/mcp_login_tests.rs" "callback_line_is_bounded_and_does_not_expose_input_in_errors" 0 0 0 [ (Expect, "bounded input", 0) ];
    (* cli/src/plugin_cmd_tests.rs *)
    fc "cli/src/plugin_cmd_tests.rs" "plugin_list_treats_broken_pipe_as_success" 0 0 0 [];
    fc "cli/src/plugin_cmd_tests.rs" "plugin_list_preserves_other_output_errors" 0 0 0 [];
    (* cli/src/remote_control_cmd.rs *)
    fc "cli/src/remote_control_cmd.rs" "remote_control_human_start_messages_use_server_name" 0 0 0
      [
        (Expect, "connected message", 0);
        (Expect, "connecting message", 0);
        (Expect_err, "errored status should fail", 0);
        (Expect_err, "disabled status should fail", 0);
      ];
    fc "cli/src/remote_control_cmd.rs" "remote_control_human_lines_include_foreground_stop_hint_only" 0 0 0
      [
        (Expect, "foreground lines", 0);
        (Expect, "daemon lines", 0);
      ];
    fc "cli/src/remote_control_cmd.rs" "daemon_app_server_human_lines_include_path_and_version" 0 0 0 [];
    fc "cli/src/remote_control_cmd.rs" "remote_control_json_output_marks_foreground_or_daemon" 0 0 0
      [
        (Expect, "foreground JSON", 0);
        (Expect, "daemon JSON", 0);
      ];
    fc "cli/src/remote_control_cmd.rs" "remote_control_daemon_json_rejects_unstartable_status" 0 0 0 [ (Expect_err, "errored daemon status should fail", 0) ];
    fc "cli/src/remote_control_cmd.rs" "remote_control_pairing_human_output_labels_the_manual_code" 0 0 0 [ (Expect, "manual pairing output", 0) ];
    fc "cli/src/remote_control_cmd.rs" "remote_control_pairing_json_output_preserves_pairing_artifacts" 0 0 0
      [
        (Expect, "pairing JSON output", 0);
        (Expect, "valid JSON", 0);
      ];
    fc "cli/src/remote_control_cmd.rs" "remote_control_pairing_human_output_requires_manual_code" 0 0 0 [ (Expect_err, "missing manual pairing code should fail", 0) ];
    fc "cli/src/remote_control_cmd.rs" "foreground_wait_aborts_app_server_on_stop_signal" 0 0 0
      [
        (Expect, "send stop signal", 0);
        (Expect, "foreground wait should return after stop signal", 0);
        (Expect, "stop signal should shut down cleanly", 0);
      ];
    fc "cli/src/remote_control_cmd.rs" "foreground_start_wait_stops_before_ready" 0 0 0
      [
        (Expect, "send stop signal", 0);
        (Expect, "foreground startup wait should return after stop signal", 0);
      ];
    fc "cli/src/remote_control_cmd.rs" "foreground_start_wait_reports_app_server_exit_before_ready" 0 0 0
      [
        (Expect, "foreground startup wait should return after app-server exits", 0);
        (Panic, "expected app-server exit before ready", 0);
      ];
    (* cli/src/sandbox_setup.rs *)
    fc "cli/src/sandbox_setup.rs" "parses_managed_user_identity" 0 0 0 [ (Expect, "parse", 0) ];
    fc "cli/src/sandbox_setup.rs" "requires_explicit_user_identity" 0 0 0 [ (Expect_err, "parse should fail", 0) ];
    fc "cli/src/sandbox_setup.rs" "requires_codex_home_for_managed_user" 0 0 0 [ (Expect_err, "parse should fail", 0) ];
    fc "cli/src/sandbox_setup.rs" "parses_setup_from_sandbox_command_args" 0 0 0
      [
        (Expect, "parse", 0);
        (Expect, "setup command", 0);
      ];
    fc "cli/src/sandbox_setup.rs" "ignores_non_setup_sandbox_command_args" 0 0 0 [ (Expect, "parse", 0) ];
    (* cli/src/wsl_paths.rs *)
    fc "cli/src/wsl_paths.rs" "win_to_wsl_basic" 0 0 0 [];
    fc "cli/src/wsl_paths.rs" "normalize_is_noop_on_unix_paths" 0 0 0 [];
    (* exec/src/cli_tests.rs *)
    fc "exec/src/cli_tests.rs" "cloud_exec_rejects_unsupported_options_before_starting_a_thread" 0 0 0 [];
    fc "exec/src/cli_tests.rs" "cloud_exec_keeps_explicit_effort_out_of_config_overrides" 0 0 0 [];
    fc "exec/src/cli_tests.rs" "resume_parses_prompt_after_global_flags" 0 0 0 [ (Panic, "expected resume command", 0) ];
    fc "exec/src/cli_tests.rs" "resume_accepts_output_flags_after_subcommand" 0 0 0 [ (Panic, "expected resume command", 0) ];
    fc "exec/src/cli_tests.rs" "fork_parses_prompt_after_global_flags" 0 0 0 [ (Panic, "expected fork command", 0) ];
    fc "exec/src/cli_tests.rs" "parses_config_isolation_flags" 0 0 0 [];
    fc "exec/src/cli_tests.rs" "approve_for_me_flag_applies_to_resume_when_passed_at_exec_root" 0 0 0 [];
    fc "exec/src/cli_tests.rs" "approve_for_me_flag_conflicts_with_other_sandbox_modes" 0 0 0 [ (Expect_err, "flags should conflict", 0) ];
    fc "exec/src/cli_tests.rs" "worktree_flag_is_accepted_after_fork_subcommand" 0 0 0 [ (Expect, "worktree should be a global exec argument", 0) ];
    fc "exec/src/cli_tests.rs" "worktree_flag_is_accepted_before_fork_subcommand" 0 0 0 [ (Expect, "worktree should be accepted before the fork subcommand", 0) ];
    fc "exec/src/cli_tests.rs" "prompt_options_require_a_local_exec_prompt_resume_or_fork" 0 0 0 [];
    fc "exec/src/cli_tests.rs" "reviewer_option_rejects_the_auto_review_preset" 0 0 0 [];
    fc "exec/src/cli_tests.rs" "subagent_preference_follows_the_last_flag_on_local_prompts" 0 0 0 [];
    fc "exec/src/cli_tests.rs" "subagent_flags_require_a_fresh_local_exec_prompt" 0 0 0 [];
    (* exec/src/event_processor_with_human_output_tests.rs *)
    fc "exec/src/event_processor_with_human_output_tests.rs" "mcp_progress_prints_changed_messages_for_active_calls" 3 0 1 [ (Assert, "{output:?}", 0) ];
    fc "exec/src/event_processor_with_human_output_tests.rs" "turn_diff_notifications_render_only_changes" 3 0 1 [ (Assert, "{output:?}", 0) ];
    fc "exec/src/event_processor_with_human_output_tests.rs" "suppresses_final_stdout_message_when_both_streams_are_terminals" 0 0 0 [];
    fc "exec/src/event_processor_with_human_output_tests.rs" "prints_final_stdout_message_when_stdout_is_not_terminal" 0 0 0 [];
    fc "exec/src/event_processor_with_human_output_tests.rs" "prints_final_stdout_message_when_stderr_is_not_terminal" 0 0 0 [];
    fc "exec/src/event_processor_with_human_output_tests.rs" "suppresses_final_stdout_message_when_missing" 0 0 0 [];
    fc "exec/src/event_processor_with_human_output_tests.rs" "prints_final_tty_message_when_not_yet_rendered" 0 0 0 [];
    fc "exec/src/event_processor_with_human_output_tests.rs" "suppresses_final_tty_message_when_already_rendered" 0 0 0 [];
    fc "exec/src/event_processor_with_human_output_tests.rs" "reasoning_text_prefers_summary_when_raw_reasoning_is_hidden" 0 0 0 [];
    fc "exec/src/event_processor_with_human_output_tests.rs" "reasoning_text_uses_raw_content_when_enabled" 0 0 0 [];
    fc "exec/src/event_processor_with_human_output_tests.rs" "summarizes_disabled_permission_profile_as_danger_full_access" 0 0 0 [];
    fc "exec/src/event_processor_with_human_output_tests.rs" "summarizes_external_permission_profile" 0 0 0 [];
    fc "exec/src/event_processor_with_human_output_tests.rs" "summarizes_managed_workspace_write_permission_profile" 0 0 0 [];
    fc "exec/src/event_processor_with_human_output_tests.rs" "summarizes_managed_read_only_permission_profile" 0 0 0 [];
    fc "exec/src/event_processor_with_human_output_tests.rs" "config_summary_entries_include_only_writable_workspace_roots" 0 0 0
      [
        (Expect, "create codex home", 0);
        (Expect, "create cwd", 0);
        (Expect, "create extra root", 0);
        (Expect, "create read-only root", 0);
        (Expect, "build default config", 0);
        (Expect, "set permission profile", 0);
        (Expect, "sandbox summary entry", 0);
      ];
    fc "exec/src/event_processor_with_human_output_tests.rs" "final_message_from_turn_items_uses_latest_agent_message" 0 0 0 [];
    fc "exec/src/event_processor_with_human_output_tests.rs" "final_message_from_turn_items_falls_back_to_latest_plan" 0 0 0 [];
    fc "exec/src/event_processor_with_human_output_tests.rs" "turn_completed_recovers_final_message_from_turn_items" 0 0 0 [];
    fc "exec/src/event_processor_with_human_output_tests.rs" "turn_completed_overwrites_stale_final_message_from_turn_items" 0 0 0 [];
    fc "exec/src/event_processor_with_human_output_tests.rs" "turn_completed_preserves_streamed_final_message_when_turn_items_are_empty" 0 0 0 [];
    fc "exec/src/event_processor_with_human_output_tests.rs" "turn_failed_clears_stale_final_message" 0 0 0 [];
    fc "exec/src/event_processor_with_human_output_tests.rs" "turn_interrupted_clears_stale_final_message" 0 0 0 [];
    (* exec/src/event_processor_with_jsonl_output_tests.rs *)
    fc "exec/src/event_processor_with_jsonl_output_tests.rs" "failed_turn_does_not_overwrite_output_last_message_file" 0 0 0
      [
        (Expect, "create tempdir", 0);
        (Expect, "seed output file", 0);
        (Expect, "bind output", 0);
        (Expect, "print final output", 0);
        (Expect, "read output file", 0);
      ];
    fc "exec/src/event_processor_with_jsonl_output_tests.rs" "runtime_warning_emits_a_non_fatal_error_item" 0 0 0 [];
    fc "exec/src/event_processor_with_jsonl_output_tests.rs" "raw_events_fill_gaps_without_duplicating_typed_items" 0 0 0 [];
    fc "exec/src/event_processor_with_jsonl_output_tests.rs" "mcp_tool_call_result_preserves_meta_in_jsonl_event" 0 0 0
      [
        (Panic, "expected item.completed event", 0);
        (Panic, "expected MCP tool call item", 0);
        (Expect, "expected MCP tool result", 0);
        (Expect, "serialize event", 0);
      ];
    (* exec/src/lib_tests.rs *)
    fc "exec/src/lib_tests.rs" "exec_default_stderr_filter_suppresses_otel_self_diagnostics" 0 0 0
      [
        (Expect, "default filter", 0);
        (Expect, "log buffer lock", 0);
        (Expect, "utf8", 0);
      ];
    fc "exec/src/lib_tests.rs" "exec_root_span_can_be_parented_from_trace_context" 0 0 0 [ (Expect, "trace id", 0) ];
    fc "exec/src/lib_tests.rs" "builds_uncommitted_review_request" 0 0 0 [ (Expect, "builds uncommitted review request", 0) ];
    fc "exec/src/lib_tests.rs" "builds_commit_review_request_with_title" 0 0 0 [ (Expect, "builds commit review request", 0) ];
    fc "exec/src/lib_tests.rs" "builds_custom_review_request_trims_prompt" 0 0 0 [ (Expect, "builds custom review request", 0) ];
    fc "exec/src/lib_tests.rs" "decode_prompt_bytes_strips_utf8_bom" 0 0 0 [ (Expect, "decode utf-8 with BOM", 0) ];
    fc "exec/src/lib_tests.rs" "decode_prompt_bytes_decodes_utf16le_bom" 0 0 0 [ (Expect, "decode utf-16le with BOM", 0) ];
    fc "exec/src/lib_tests.rs" "decode_prompt_bytes_decodes_utf16be_bom" 0 0 0 [ (Expect, "decode utf-16be with BOM", 0) ];
    fc "exec/src/lib_tests.rs" "decode_prompt_bytes_rejects_utf32le_bom" 0 0 0 [ (Expect_err, "utf-32le should be rejected", 0) ];
    fc "exec/src/lib_tests.rs" "decode_prompt_bytes_rejects_utf32be_bom" 0 0 0 [ (Expect_err, "utf-32be should be rejected", 0) ];
    fc "exec/src/lib_tests.rs" "decode_prompt_bytes_rejects_invalid_utf8" 0 0 0 [ (Expect_err, "invalid utf-8 should fail", 0) ];
    fc "exec/src/lib_tests.rs" "prompt_with_stdin_context_wraps_stdin_block" 0 0 0 [];
    fc "exec/src/lib_tests.rs" "prompt_with_stdin_context_preserves_trailing_newline" 0 0 0 [];
    fc "exec/src/lib_tests.rs" "lagged_event_warning_message_is_explicit" 0 0 0 [];
    fc "exec/src/lib_tests.rs" "goal_updates_take_effect_in_turn_completion_order" 0 0 0 [];
    fc "exec/src/lib_tests.rs" "mcp_progress_is_filtered_to_the_primary_turn" 0 0 0 [];
    fc "exec/src/lib_tests.rs" "runtime_warnings_are_filtered_to_the_primary_thread" 0 0 0 [];
    fc "exec/src/lib_tests.rs" "cloud_exec_emits_only_the_first_start_for_the_admitted_turn" 0 0 0 [];
    fc "exec/src/lib_tests.rs" "resume_lookup_model_providers_filters_only_last_lookup" 0 0 0
      [
        (Expect, "create temp codex home", 0);
        (Expect, "create temp cwd", 0);
        (Expect, "build default config", 0);
      ];
    fc "exec/src/lib_tests.rs" "turn_items_for_thread_returns_matching_turn_items" 0 0 0 [];
    fc "exec/src/lib_tests.rs" "should_backfill_turn_completed_items_backfills_persisted_summaries_only" 0 0 0 [];
    fc "exec/src/lib_tests.rs" "canceled_mcp_server_elicitation_response_uses_cancel_action" 0 0 0
      [
        (Expect, "valid MCP tool approval request", 0);
        (Expect, "mcp elicitation cancel response should serialize", 0);
        (Expect, "cancel response should deserialize", 0);
      ];
    fc "exec/src/lib_tests.rs" "thread_start_params_include_review_policy_when_review_policy_is_manual_only" 0 0 0
      [
        (Expect, "create temp codex home", 0);
        (Expect, "create temp cwd", 0);
        (Expect, "build config with manual-only review policy", 0);
      ];
    fc "exec/src/lib_tests.rs" "thread_start_params_include_review_policy_when_auto_review_is_enabled" 0 0 0
      [
        (Expect, "create temp codex home", 0);
        (Expect, "create temp cwd", 0);
        (Expect, "build config with guardian review policy", 0);
      ];
    fc "exec/src/lib_tests.rs" "thread_resume_params_only_include_explicit_approval_overrides" 0 0 0
      [
        (Expect, "create temp codex home", 0);
        (Expect, "create temp cwd", 0);
        (Expect, "build config with guardian review policy", 0);
        (Expect, "build resume params", 0);
        (Expect, "build resume params", 0);
      ];
    fc "exec/src/lib_tests.rs" "named_and_legacy_permissions_preserve_managed_fallbacks" 0 0 0
      [
        (Expect, "create temp codex home", 0);
        (Expect, "create temp cwd", 0);
        (Expect, "write config", 0);
        (Expect, "write requirements", 0);
        (Expect, "preflight with on-request allows managed downgrade", 0);
        (Expect, "build legacy resume params", 0);
        (Expect, "load constrained profile", 0);
        (Expect, "preflight with on-request allows managed downgrade", 0);
        (Expect, "build named resume params", 0);
        (Expect_err, "saved Never must reject a managed downgrade of full access", 0);
      ];
    fc "exec/src/lib_tests.rs" "thread_start_params_match_history_to_persistence" 0 0 0
      [
        (Expect, "create temp codex home", 0);
        (Expect, "create temp cwd", 0);
        (Expect, "build config", 0);
      ];
    fc "exec/src/lib_tests.rs" "thread_lifecycle_params_preserve_hook_trust_bypass" 0 0 0
      [
        (Expect, "create temp codex home", 0);
        (Expect, "create temp cwd", 0);
        (Expect, "build config with hook trust bypass", 0);
        (Expect, "build resume params", 0);
      ];
    fc "exec/src/lib_tests.rs" "active_profile_selection_uses_profile_id_only" 0 0 0 [];
    fc "exec/src/lib_tests.rs" "thread_lifecycle_params_include_legacy_sandbox_when_no_active_profile" 0 0 0
      [
        (Expect, "create temp codex home", 0);
        (Expect, "create temp cwd", 0);
        (Expect, "build config with legacy sandbox override", 0);
        (Expect, "build resume params", 0);
      ];
    fc "exec/src/lib_tests.rs" "session_configured_from_thread_response_uses_live_permissions_and_review_policy" 0 0 0 [ (Expect, "build bootstrap session configured event", 0) ];
    fc "exec/src/lib_tests.rs" "session_configured_from_thread_response_preserves_thread_source" 0 0 0 [ (Expect, "build bootstrap session configured event", 0) ];
    fc "exec/src/lib_tests.rs" "session_configured_from_thread_response_preserves_parent_thread_id" 0 0 0 [ (Expect, "build bootstrap session configured event", 0) ];
    (* exec/src/main_tests.rs *)
    fc "exec/src/main_tests.rs" "top_cli_parses_resume_prompt_after_config_flag" 0 0 0
      [
        (Expect, "parse", 0);
        (Panic, "expected resume command", 0);
      ];
    fc "exec/src/main_tests.rs" "rejects_unknown_root_override_even_with_resume_overrides" 0 0 0 [ (Expect_err, "unknown root field", 0) ];
    (* exec/src/remote_tests.rs *)
    fc "exec/src/remote_tests.rs" "cloud_exec_only_replaces_output_after_recovering_the_completed_turn" 5 0 2
      [
        (Panic, "expected Cloud prewarm", 0);
        (Panic, "expected request", 0);
        (Panic, "expected start-if-idle turn", 0);
      ];
  ]

let channel_name = function
  | Expect -> "expect"
  | Expect_err -> "expect_err"
  | Panic -> "panic"
  | Assert -> "assert"
  | Assert_eq -> "assert_eq"
  | Assert_ne -> "assert_ne"
  | Anyhow -> "anyhow"
  | Context -> "context"

let failure_case_count = List.length failure_cases

let sum f = List.fold_left (fun acc c -> acc + f c) 0 failure_cases

let channel_count ch =
  sum
    (fun c ->
      List.length
        (List.filter (fun (k, _, _) -> k = ch) c.fc_messages))

let message_count = sum (fun c -> List.length c.fc_messages)

let key file name = file ^ "\x00" ^ name

let failure_keys =
  List.sort String.compare
    (List.map (fun c -> key c.fc_file c.fc_name) failure_cases)

module Ontology = Codex_cli_unit_assertion_outcome_ontology

let ontology_by_key =
  List.map
    (fun c -> (key c.Ontology.oc_file c.Ontology.oc_name, c))
    Ontology.outcome_cases

let ontology_of c = List.assoc_opt (key c.fc_file c.fc_name) ontology_by_key

(* [?] presence matches the ontology Result channel
   case by case, not just in aggregate. *)
let question_matches_result_channel =
  List.for_all
    (fun c ->
      match ontology_of c with
      | Some o ->
          (c.fc_question > 0) = Ontology.has_result_channel o
      | None -> false)
    failure_cases

let count_char ch s =
  String.fold_left (fun n x -> if x = ch then n + 1 else n) 0 s

(* Per-case idiom reconciliation: expect_err and
   panic counts equal the ontology sequence exactly;
   expect differs only by the one wiremock
   [.expect(1)] in the named case. *)
let wiremock_expect_case =
  "sandbox_fetches_managed_profile_only_when_local_policy_allows_backend"

let idiom_reconciliation =
  List.for_all
    (fun c ->
      match ontology_of c with
      | None -> false
      | Some o ->
          let ours ch =
            List.length
              (List.filter (fun (k, _, _) -> k = ch) c.fc_messages)
          in
          ours Expect_err = count_char 'e' o.Ontology.oc_idioms
          && ours Panic = count_char 'P' o.Ontology.oc_idioms
          && ours Expect
             + (if c.fc_name = wiremock_expect_case then 1 else 0)
             = count_char 'E' o.Ontology.oc_idioms)
    failure_cases

let brace_messages ch =
  sum
    (fun c ->
      List.length
        (List.filter
           (fun (k, m, _) -> k = ch && String.contains m '{')
           c.fc_messages))

let unit_assertion_failure_goldens_check () =
  [
    ("447 failure cases", failure_case_count = 447);
    ( "failure set equals outcome ontology exactly",
      failure_keys = Ontology.outcome_keys );
    ("210 question operators", sum (fun c -> c.fc_question) = 210);
    ( "45 await-question operators",
      sum (fun c -> c.fc_await_question) = 45 );
    ( "41 cases propagate with ?",
      List.length (List.filter (fun c -> c.fc_question > 0) failure_cases)
      = 41 );
    ( "? presence equals Result channel per case",
      question_matches_result_channel );
    ( "await? is a subset of ? per case",
      List.for_all
        (fun c -> c.fc_await_question <= c.fc_question)
        failure_cases );
    ( "max 15 question operators in one case",
      List.fold_left (fun acc c -> max acc c.fc_question) 0 failure_cases
      = 15 );
    ("12 early returns", sum (fun c -> c.fc_returns) = 12);
    ( "11 early-return cases, all propagating",
      List.length (List.filter (fun c -> c.fc_returns > 0) failure_cases)
        = 11
      && List.for_all
           (fun c -> c.fc_returns = 0 || c.fc_question > 0)
           failure_cases );
    ("515 verbatim failure messages", message_count = 515);
    ( "220 cases carry a failure message",
      List.length
        (List.filter (fun c -> c.fc_messages <> []) failure_cases)
      = 220 );
    ("357 expect messages", channel_count Expect = 357);
    ("46 expect_err messages", channel_count Expect_err = 46);
    ("42 panic messages", channel_count Panic = 42);
    ("53 assert custom messages", channel_count Assert = 53);
    ("12 assert_eq custom messages", channel_count Assert_eq = 12);
    ("2 assert_ne custom messages", channel_count Assert_ne = 2);
    ("2 anyhow messages", channel_count Anyhow = 2);
    ("1 context message", channel_count Context = 1);
    ( "idiom counts reconcile with ontology (wiremock expect pinned)",
      idiom_reconciliation );
    ( "4 extra format arguments, all on assert",
      sum
        (fun c ->
          List.fold_left (fun acc (_, _, x) -> acc + x) 0 c.fc_messages)
        = 4
      && List.for_all
           (fun c ->
             List.for_all
               (fun (k, _, x) -> x = 0 || k = Assert)
               c.fc_messages)
           failure_cases );
    ("46 assert messages with captures", brace_messages Assert = 46);
    ( "11 assert_eq messages with captures",
      brace_messages Assert_eq = 11 );
    ( "no other channel message carries captures",
      List.for_all
        (fun ch -> brace_messages ch = 0)
        [ Expect; Expect_err; Panic; Assert_ne; Anyhow; Context ] );
    ( "every message non-empty, single-line, channel named",
      List.for_all
        (fun c ->
          List.for_all
            (fun (k, m, _) ->
              m <> "" && not (String.contains m '\n')
              && channel_name k <> "")
            c.fc_messages)
        failure_cases );
  ]
