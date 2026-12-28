(* Cli completeness deepening round 5: doctor /
   integration / exec live-test stimulus surface
   (2026-12-24; upstream 52baeae).

   Remaining untranscribed cli surface was 0; rounds
   2 and 4 pinned the 424 live cases (doctor 18 +
   integration 270 + exec 136) by outcome ontology
   and failure channels, but not what each case
   actually feeds the binary or expects of its exit
   status.  This module transcribes that stimulus
   1:1 per case, in body order, re-extracted
   independently from the upstream bodies
   (string/comment/raw-string aware; the extracted
   (file, name) set equals the round-2 registry
   exactly, 424 cases, no duplicates): 2,345 entries
   in 324 cases (doctor 89, integration 1,525,
   exec 731; max 42 in add_and_login_discover_oauth_
   through_configured_http_proxy), the other 100
   cases driving their stimulus wholly through
   shared helpers/fixtures.

   - Env_set 184 in 94 cases (47 distinct keys;
     CODEX_HOME 50, NO_PROXY/no_proxy 16 each, TERM
     13) and Env_remove 118 in 39 cases (25 distinct;
     CODEX_ACCESS_TOKEN 25, OPENAI_API_KEY 23,
     CODEX_API_KEY 21); 58 distinct keys across both.
     Only keys are transcribed, never values, so no
     fixture credential wording enters the registry.
     Dynamic keys (constants/variables) are counted,
     not guessed: 17 set + 16 remove, reconciling
     201 .env( and 134 .env_remove( calls in total.
     .envs( forwarding occurs 4 times and env_clear /
     set_var / remove_var never; registered in prose.
   - Arg 1,352 literal argv elements in 266 cases
     (367 distinct, 572 flag-like starting with [-];
     --skip-git-repo-check 101, -c 84, --json 55,
     plugin 53, mcp 41), from .arg("..") and the
     string elements of .args([..]) alike, in body
     order.  Arg_format 24 in 18 cases (17 distinct
     templates) are format!(..) argv elements whose
     literal template is transcribed with captures.
     Dynamic argv is counted: 73 non-literal .arg(
     (paths, variables) and 55 .args( calls carrying
     no literal element, plus 2 .expect(..) messages
     nested inside .args([..]) that are failure
     wording (round 4), not argv.  Exactly one Arg
     is empty and one embeds a newline; none is
     non-ASCII; the longest is 106 chars, the
     longest Arg_format template 124.
   - Mock_method 52 (POST 30, GET 22; 1 dynamic),
     Mock_path 65 in 37 cases (31 distinct, all
     [/]-rooted; /backend-api/ps/plugins/installed
     9, /backend-api/wham/config/bundle 6, /mcp 5)
     and Mock_status 85 in 45 cases (12 distinct
     ResponseTemplate codes; 200 x64, 401 x4, 400/
     503 x3; 2 dynamic), the wiremock stimulus a
     case mounts before launching the binary.
     Non-literal .path( is the tempdir accessor, not
     a matcher, and is not counted.
   - Duration 79 in 37 cases (17 distinct
     unit:value pairs; secs:30 x30, secs:10 x11,
     secs:5 x6, millis:50/10 x5), every
     Duration::from_* literal plus the one ZERO;
     no non-literal duration occurs.
   - Exit_success 317 in 224 cases and Exit_failure
     69 in 63 cases (12 cases expect both across
     separate launches): empty-argument .success() /
     .failure() expectations, whether assert_cmd
     chained (162/67), status.success() checks
     (143/0) or named helpers (12/2).  The 25
     fixture.success(args) helper calls take an argv
     argument and are counted separately
     (ls_fixture_success), not conflated.

   Goldens cross-check the row set against the
   round-2 live registry (exact set equality), pin
   every aggregate and per-domain split above, and
   bound value shapes (env keys are [A-Za-z0-9_],
   mock paths [/]-rooted, statuses 3-digit,
   durations unit:value), so the transcriptions
   cannot drift.  Nothing here executes a process
   or a server; live replay of the 424 stays with
   the differential loop.

   Reuse: ococ has no codex live-test surface;
   nothing carried verbatim per lion criterion, no
   link to ocaml_opencode_lib.  New-write share:
   100% (stimulus data is upstream semantics copied
   1:1; env values deliberately not copied). *)

type stimulus_kind =
  | Env_set
  | Env_remove
  | Arg
  | Arg_format
  | Mock_method
  | Mock_path
  | Mock_status
  | Duration
  | Exit_success
  | Exit_failure

type live_stimulus_case = {
  ls_file : string;
  ls_name : string;
  ls_dyn_env_set : int; (* .env(CONST, ..) keys *)
  ls_dyn_env_remove : int;
  ls_dyn_arg : int; (* non-literal .arg(..) *)
  ls_dyn_args : int;
      (* .args(..) calls with no literal element *)
  ls_dyn_mock : int;
      (* dynamic method/status matchers *)
  ls_fixture_success : int;
      (* fixture.success(args) helper calls *)
  ls_entries : (stimulus_kind * string) list;
      (* stimulus in body order; exit kinds carry "" *)
}

let ls file name dyn_env_set dyn_env_remove dyn_arg dyn_args
    dyn_mock fixture_success entries =
  {
    ls_file = file;
    ls_name = name;
    ls_dyn_env_set = dyn_env_set;
    ls_dyn_env_remove = dyn_env_remove;
    ls_dyn_arg = dyn_arg;
    ls_dyn_args = dyn_args;
    ls_dyn_mock = dyn_mock;
    ls_fixture_success = fixture_success;
    ls_entries = entries;
  }

(* All 424 cases, upstream file order. *)
let live_stimulus_cases =
  [

    (* cli/tests/app_server.rs *)
    ls "cli/tests/app_server.rs" "strict_config_rejects_unknown_config_fields_for_app_server" 0 0 0 0 0 0
      [ (Arg, "app-server"); (Arg, "--strict-config"); (Arg, "--listen"); (Arg, "off");
        (Exit_failure, "") ];
    ls "cli/tests/app_server.rs" "startup_helpers_report_unknown_overrides_as_json" 0 0 0 2 0 0
      [ (Arg, "--print-startup-config"); (Exit_failure, ""); (Arg, "--startup-oauth");
        (Exit_success, "") ];
    ls "cli/tests/app_server.rs" "app_server_preserves_config_overrides_across_subcommand" 0 0 0 0 0 0
      [ (Arg, "-c"); (Arg, "missing-equals"); (Arg, "app-server"); (Arg, "--print-startup-config");
        (Arg, "-c"); (Arg, "model=example"); (Exit_failure, "") ];
    ls "cli/tests/app_server.rs" "agents_accept_interactive_configuration_overrides" 0 0 0 1 0 0
      [ (Env_set, "TERM"); (Exit_failure, "") ];
    ls "cli/tests/app_server.rs" "agents_reject_inputs_that_cannot_be_applied" 0 0 0 1 0 0
      [ (Exit_failure, "") ];
    ls "cli/tests/app_server.rs" "app_server_respects_nonempty_log_filters_for_migration_warnings" 0 0 0 0 0 0
      [ (Env_set, "RUST_LOG"); (Arg, "app-server"); (Arg, "-c"); (Arg, "log_dir=logs");
        (Exit_success, "") ];
    ls "cli/tests/app_server.rs" "app_server_emits_json_info_events" 0 0 0 0 0 0 [];
    ls "cli/tests/app_server.rs" "managed_daemon_rejects_the_server_login_method" 0 0 0 0 0 0
      [ (Arg, "app-server"); (Arg, "--forced-login-method"); (Arg, "api"); (Arg, "daemon");
        (Arg, "version"); (Exit_failure, "") ];
    ls "cli/tests/app_server.rs" "app_server_loads_the_catalog_relative_to_the_launch_directory" 0 0 0 0 0 0
      [ (Arg, "app-server"); (Arg, "--model-catalog-file"); (Arg, "empty catalog.json");
        (Arg, "--print-startup-config"); (Exit_failure, "") ];
    ls "cli/tests/app_server.rs" "app_server_selects_a_configured_model_provider" 0 0 0 0 0 0
      [ (Arg, "app-server"); (Arg, "--model-provider"); (Arg, "123");
        (Arg, "--print-startup-config"); (Exit_success, "") ];
    ls "cli/tests/app_server.rs" "app_server_uses_the_selected_credential_store_in_startup_config" 0 0 0 0 0 0 [];
    ls "cli/tests/app_server.rs" "app_server_log_dir_is_relative_to_the_launch_directory" 0 0 0 0 0 0
      [ (Env_remove, "CODEX_SQLITE_HOME"); (Env_remove, "RUST_LOG"); (Env_set, "LOG_FORMAT");
        (Arg, "app-server"); (Arg, "--log-dir"); (Arg, "server's logs"); (Arg, "-c");
        (Arg, "log_dir=legacy"); (Exit_success, "") ];
    ls "cli/tests/app_server.rs" "app_server_warns_when_explicit_log_dir_is_a_file" 0 0 1 0 0 0
      [ (Env_remove, "CODEX_SQLITE_HOME"); (Env_remove, "RUST_LOG"); (Env_set, "LOG_FORMAT");
        (Arg, "app-server"); (Arg, "--log-dir"); (Exit_success, "") ];
    ls "cli/tests/app_server.rs" "tui_without_daemon_explains_log_dir_paths_without_a_restart" 0 0 0 1 0 0
      [ (Env_set, "TERM"); (Env_remove, "CODEX_EXEC_SERVER_URL");
        (Env_remove, "CODEX_OSS_BASE_URL"); (Env_remove, "CODEX_OSS_PORT"); (Arg, "-c");
        (Arg, "log_dir=logs"); (Arg, "--model"); (Arg, "example") ];
    ls "cli/tests/app_server.rs" "tui_groups_model_and_file_guidance_into_one_warning" 0 0 0 0 0 0
      [ (Env_set, "TERM"); (Env_remove, "CODEX_EXEC_SERVER_URL"); (Arg, "--config");
        (Arg, "model=private-model"); (Arg, "-c"); (Arg, "log_dir=logs"); (Arg, "-c");
        (Arg, "model_catalog_json=models.json") ];
    ls "cli/tests/app_server.rs" "exec_explains_how_to_keep_the_same_paths" 0 0 0 0 0 0
      [ (Arg, "exec"); (Arg, "--config"); (Arg, "log_dir=logs"); (Arg, "-c");
        (Arg, "model_catalog_json=models.json") ];
    ls "cli/tests/app_server.rs" "app_server_keeps_sqlite_logs_in_overridden_sqlite_home" 0 0 0 0 0 0
      [ (Env_set, "CODEX_SQLITE_HOME"); (Env_set, "CODEX_APP_SERVER_MANAGED_CONFIG_PATH");
        (Arg, "app-server"); (Exit_success, "") ];
    ls "cli/tests/app_server.rs" "app_server_preserves_the_existing_sqlite_logs_symlink" 0 0 0 0 0 0
      [ (Env_remove, "CODEX_SQLITE_HOME"); (Env_set, "CODEX_APP_SERVER_MANAGED_CONFIG_PATH");
        (Arg, "app-server"); (Exit_success, "") ];
    ls "cli/tests/app_server.rs" "print_startup_config_preserves_project_login_restrictions" 0 0 0 1 0 0
      [ (Arg, "app-server"); (Arg, "--print-startup-config"); (Exit_success, "") ];
    ls "cli/tests/app_server.rs" "print_startup_config_rejects_sign_out_with_environment_access_token" 0 0 0 0 0 0
      [ (Env_set, "CODEX_ACCESS_TOKEN"); (Arg, "app-server"); (Arg, "--print-startup-config");
        (Arg, "--startup-sign-out"); (Exit_failure, "") ];
    ls "cli/tests/app_server.rs" "print_startup_config_validates_configuration" 0 0 0 1 0 0
      [ (Arg, "app-server"); (Arg, "--print-startup-config"); (Exit_failure, "");
        (Exit_success, "") ];
    ls "cli/tests/app_server.rs" "print_startup_config_is_independent_of_a_locked_history_database" 0 0 0 0 0 0
      [ (Env_set, "CODEX_HOME"); (Env_set, "CODEX_SQLITE_HOME"); (Env_remove, "CODEX_ACCESS_TOKEN");
        (Env_remove, "CODEX_API_KEY"); (Env_remove, "OPENAI_API_KEY");
        (Env_remove, "OPENAI_FEDERATION_RULE_ID"); (Env_remove, "OPENAI_IDENTITY_TOKEN_FILE");
        (Env_remove, "OPENAI_WORKLOAD_IDENTITY_CONTEXT"); (Arg, "app-server");
        (Arg, "--print-startup-config"); (Duration, "secs:10"); (Exit_success, "");
        (Duration, "zero"); (Duration, "secs:10"); (Exit_success, "") ];
    (* cli/tests/app_server_daemon.rs *)
    ls "cli/tests/app_server_daemon.rs" "managed_daemon_restarts_from_deleted_working_directory" 0 0 2 0 0 0
      [ (Arg, "app-server"); (Arg, "daemon"); (Arg, "start"); (Exit_success, ""); (Arg, "-c");
        (Arg, "rmdir \"$1\" && exec \"$2\" app-server daemon restart"); (Arg, "restart");
        (Env_set, "CODEX_HOME"); (Exit_success, ""); (Duration, "secs:30");
        (Duration, "millis:50") ];
    ls "cli/tests/app_server_daemon.rs" "bootstrap_updater_is_ready_in_deep_codex_home" 0 0 0 0 0 0 [];
    ls "cli/tests/app_server_daemon.rs" "bootstrap_reports_updater_bind_failure" 0 0 0 0 0 0
      [ (Arg, "app-server"); (Arg, "daemon"); (Arg, "bootstrap"); (Exit_success, "") ];
    ls "cli/tests/app_server_daemon.rs" "start_applies_feature_overrides_only_when_launching" 0 0 0 0 0 0
      [ (Arg, "app-server"); (Arg, "daemon"); (Arg, "start"); (Arg, "-c");
        (Arg_format, "features.prefer_mxc={prefer_mxc}"); (Exit_success, "") ];
    ls "cli/tests/app_server_daemon.rs" "explicit_restart_applies_feature_overrides_and_preserves_saved_settings" 0 0 0 1 0 0
      [ (Arg, "app-server"); (Arg, "daemon"); (Arg, "restart"); (Exit_success, "");
        (Arg, "app-server"); (Arg, "daemon"); (Arg, "--enable"); (Arg, "tool_registry");
        (Exit_success, "") ];
    ls "cli/tests/app_server_daemon.rs" "managed_identity_survives_locale_and_timezone_changes" 0 0 0 0 0 0
      [ (Arg, "app-server"); (Arg, "daemon"); (Env_set, "LC_ALL"); (Env_set, "TZ");
        (Exit_success, ""); (Arg, "-p"); (Arg, "app-server.pid"); (Arg, "-o"); (Arg, "lstart=");
        (Env_set, "LC_ALL"); (Env_set, "TZ"); (Exit_success, ""); (Duration, "secs:30");
        (Duration, "millis:50"); (Arg, "app-server"); (Arg, "daemon"); (Arg, "version");
        (Env_set, "LC_ALL"); (Env_set, "TZ"); (Exit_success, "") ];
    ls "cli/tests/app_server_daemon.rs" "package_ownership_check_does_not_start_an_updater" 0 0 0 0 0 0
      [ (Arg, "app-server"); (Arg, "daemon"); (Arg, "pid-update-loop");
        (Arg, "--check-package-ownership"); (Exit_success, "") ];
    ls "cli/tests/app_server_daemon.rs" "managed_starts_ensure_one_updater_and_recover_a_missing_one" 0 0 0 0 0 0
      [ (Duration, "secs:30"); (Duration, "millis:50") ];
    ls "cli/tests/app_server_daemon.rs" "managed_start_succeeds_when_updater_record_is_invalid" 0 0 0 0 0 0 [];
    ls "cli/tests/app_server_daemon.rs" "wall_clock_shift_keeps_server_and_updater_managed" 0 0 0 0 0 0 [];
    ls "cli/tests/app_server_daemon.rs" "managed_daemon_and_updater_start_with_busybox_ps" 0 0 0 0 0 0
      [ (Env_set, "PATH"); (Arg, "app-server"); (Arg, "daemon"); (Exit_success, "") ];
    ls "cli/tests/app_server_daemon.rs" "managed_start_keeps_updater_on_marker_mismatch_but_stops_it_for_pin" 0 0 0 0 0 0
      [ (Duration, "millis:250"); (Arg, "-p"); (Arg, "-o"); (Arg, "stat="); (Exit_success, "") ];
    ls "cli/tests/app_server_daemon.rs" "restart_applies_saved_updater_preference" 0 0 0 0 0 0 [];
    ls "cli/tests/app_server_daemon.rs" "unmanaged_app_server_does_not_launch_updater" 0 0 0 0 0 0
      [ (Arg, "app-server"); (Arg, "--listen"); (Arg, "unix://"); (Duration, "secs:30");
        (Arg, "app-server"); (Arg, "daemon"); (Arg, "version"); (Exit_success, "");
        (Duration, "millis:50") ];
    ls "cli/tests/app_server_daemon.rs" "manual_update_rejects_an_unowned_installation" 0 0 0 0 0 0 [];
    (* cli/tests/app_server_daemon/package.rs *)
    ls "cli/tests/app_server_daemon/package.rs" "packaged_daemon_start_and_explicit_replacement" 0 0 0 0 0 0 [];
    ls "cli/tests/app_server_daemon/package.rs" "packaged_daemon_restart_seeds_local_package" 0 0 0 0 0 0 [];
    ls "cli/tests/app_server_daemon/package.rs" "packaged_daemon_bootstrap_seeds_local_package" 0 0 0 0 0 0 [];
    ls "cli/tests/app_server_daemon/package.rs" "packaged_daemon_explicit_replacement_migrates_running_legacy" 0 0 0 0 0 0 [];
    (* cli/tests/app_server_daemon_windows.rs *)
    ls "cli/tests/app_server_daemon_windows.rs" "winget_package_starts_and_reselects_daemon" 0 0 0 1 0 0
      [ (Env_set, "CODEX_HOME"); (Arg, "app-server"); (Arg, "daemon"); (Arg, "stop");
        (Env_set, "CODEX_HOME"); (Arg, "app-server"); (Arg, "daemon"); (Exit_success, "");
        (Env_set, "CODEX_HOME"); (Arg, "app-server"); (Arg, "daemon"); (Arg, "update");
        (Arg, "--from-cli"); (Arg, "--yes"); (Exit_success, ""); (Exit_success, "") ];
    (* cli/tests/app_server_proxy.rs *)
    ls "cli/tests/app_server_proxy.rs" "pipes_stdin_and_stdout_through_socket" 0 0 1 0 0 0
      [ (Arg, "app-server"); (Arg, "proxy"); (Arg, "--sock"); (Env_set, "CODEX_HOME");
        (Exit_success, "") ];
    (* cli/tests/arg0_dispatch.rs *)
    ls "cli/tests/arg0_dispatch.rs" "fd_launch_dispatches_to_linux_sandbox" 0 0 1 0 0 0
      [ (Arg, "-ec");
        (Arg, "exec 7<\"$1\"; exec /proc/self/fd/7 --apply-seccomp-then-exec --inner-exe-fd=7 --help");
        (Arg, "sh"); (Exit_success, "") ];
    (* cli/tests/cloud_config.rs *)
    ls "cli/tests/cloud_config.rs" "list_and_get_resolve_cloud_managed_mcp_without_writing_user_config" 0 0 0 0 0 0 [];
    ls "cli/tests/cloud_config.rs" "login_and_logout_persist_only_cloud_managed_mcp_oauth_credentials" 0 0 0 0 0 0
      [ (Mock_method, "GET"); (Mock_path, "/mcp"); (Mock_status, "401"); (Mock_method, "GET");
        (Mock_path, "/oauth-resource"); (Mock_status, "200"); (Mock_method, "GET");
        (Mock_status, "200"); (Mock_method, "POST"); (Mock_path, "/oauth/token");
        (Mock_status, "200"); (Duration, "secs:30"); (Duration, "secs:30"); (Duration, "secs:30");
        (Exit_success, ""); (Duration, "secs:30") ];
    ls "cli/tests/cloud_config.rs" "add_and_remove_preserve_cloud_managed_resources" 0 0 0 0 0 0
      [ (Exit_success, "") ];
    ls "cli/tests/cloud_config.rs" "tcp_tunnel_ssh_enforces_cloud_requirements_before_gateway_connection" 0 0 0 0 0 0
      [ (Exit_success, "") ];
    ls "cli/tests/cloud_config.rs" "startup_config_loads_managed_policy_or_reports_cloud_failure" 0 0 0 0 0 0
      [ (Env_set, "CODEX_SQLITE_HOME"); (Env_set, "CODEX_REFRESH_TOKEN_URL_OVERRIDE");
        (Exit_success, "") ];
    ls "cli/tests/cloud_config.rs" "startup_config_sign_out_reloads_policy_without_starting_runtime" 0 0 0 0 0 0
      [ (Mock_method, "POST"); (Mock_path, "/revoke"); (Mock_status, "200");
        (Env_set, "CODEX_HOME"); (Env_set, "CODEX_SQLITE_HOME");
        (Env_set, "CODEX_REVOKE_TOKEN_URL_OVERRIDE"); (Exit_success, "") ];
    ls "cli/tests/cloud_config.rs" "supplied_tokens_fetch_managed_policy_for_consumption_workspaces" 0 0 0 0 0 0
      [ (Mock_method, "GET"); (Mock_status, "200") ];
    ls "cli/tests/cloud_config.rs" "remote_exec_server_loads_cloud_provider_with_chatgpt_auth" 0 0 0 0 0 0 [];
    ls "cli/tests/cloud_config.rs" "remote_exec_server_api_key_skips_chatgpt_cloud_config" 0 0 0 0 0 0 [];
    ls "cli/tests/cloud_config.rs" "remote_exec_server_cloud_policy_denies_registration" 0 0 0 0 0 0 [];
    (* cli/tests/daemon_startup.rs *)
    ls "cli/tests/daemon_startup.rs" "auto_daemon_start_attaches_to_shared_server" 0 0 0 0 0 0 [];
    ls "cli/tests/daemon_startup.rs" "terminal_resume_reports_the_native_executable_and_clears_on_quit" 0 0 0 0 0 0 [];
    ls "cli/tests/daemon_startup.rs" "agents_can_offer_restart_for_managed_daemon" 0 0 0 0 0 0 [];
    ls "cli/tests/daemon_startup.rs" "agents_no_daemon_uses_embedded_even_with_a_running_daemon" 0 0 0 0 0 0 [];
    ls "cli/tests/daemon_startup.rs" "signed_out_custom_oss_provider_skips_a_running_daemon" 0 0 0 0 0 0 [];
    ls "cli/tests/daemon_startup.rs" "signed_out_configured_oss_provider_skips_daemon_auto_start" 0 0 0 0 0 0 [];
    ls "cli/tests/daemon_startup.rs" "agents_defers_launch_directory_trust_until_starting_a_task" 0 0 0 0 0 0 [];
    ls "cli/tests/daemon_startup.rs" "agents_cancels_folder_consent_when_daemon_restarts" 0 0 0 0 0 0 [];
    ls "cli/tests/daemon_startup.rs" "startup_folder_consent_explains_connection_loss" 0 0 0 0 0 0 [];
    ls "cli/tests/daemon_startup.rs" "discovered_managed_daemon_can_restart_with_auto_start_disabled" 0 0 0 0 0 0 [];
    ls "cli/tests/daemon_startup.rs" "incompatible_daemon_can_cancel" 0 0 0 0 0 0 [];
    ls "cli/tests/daemon_startup.rs" "incompatible_daemon_can_run_embedded" 0 0 0 0 0 0 [];
    ls "cli/tests/daemon_startup.rs" "incompatible_daemon_can_restart_with_confirmed_settings" 0 0 0 0 0 0 [];
    ls "cli/tests/daemon_startup.rs" "fresh_daemon_requires_confirmation_to_disable_shared_features" 0 0 0 0 0 0 [];
    ls "cli/tests/daemon_startup.rs" "stopped_daemon_requires_confirmation_to_disable_persisted_features" 0 0 0 0 0 0 [];
    ls "cli/tests/daemon_startup.rs" "daemon_exclusion_survives_resume_picker" 0 0 0 0 0 0 [];
    ls "cli/tests/daemon_startup.rs" "missing_resume_prints_the_migration_hint_once_before_the_error" 0 0 0 0 0 0 [];
    ls "cli/tests/daemon_startup.rs" "database_recovery_prints_the_migration_hint_once_before_the_error" 0 0 0 0 0 0 [];
    ls "cli/tests/daemon_startup.rs" "add_dir_failure_prints_the_migration_hint_once_before_exiting" 0 0 0 0 0 0 [];
    ls "cli/tests/daemon_startup.rs" "resume_picker_escape_preserves_approve_for_me" 0 0 0 0 0 0 [];
    ls "cli/tests/daemon_startup.rs" "daemon_exclusion_survives_fork_picker" 0 0 0 0 0 0 [];
    ls "cli/tests/daemon_startup.rs" "daemon_auto_start_preserves_bedrock_onboarding" 0 0 0 0 0 0 [];
    ls "cli/tests/daemon_startup.rs" "elevated_local_tui_uses_embedded_without_starting_daemon" 0 0 0 0 0 0
      [ (Env_set, "CODEX_HOME"); (Arg, "app-server"); (Arg, "daemon"); (Exit_success, "") ];
    ls "cli/tests/daemon_startup.rs" "restrictive_launcher_uses_embedded_if_daemon_cannot_start" 0 0 0 0 0 0
      [ (Arg, "--no-alt-screen"); (Exit_success, "") ];
    ls "cli/tests/daemon_startup.rs" "bedrock_onboarding_starts_runtime_thread_with_running_daemon_credentials" 0 0 0 0 0 0 [];
    (* cli/tests/daemon_telemetry.rs *)
    ls "cli/tests/daemon_telemetry.rs" "foreground_update_honors_metrics_exporter_and_reports_unconfirmed" 0 1 0 0 0 0
      [ (Mock_path, "/metrics"); (Mock_status, "200"); (Env_set, "CODEX_HOME"); (Arg, "app-server");
        (Arg, "--analytics-default-enabled"); (Arg, "-c"); (Arg, "otel.metrics_exporter=\"none\"");
        (Arg, "daemon"); (Arg, "update"); (Arg, "--from-cli"); (Arg, "--yes"); (Exit_success, "") ];
    (* cli/tests/debug_clear_memories.rs *)
    ls "cli/tests/debug_clear_memories.rs" "debug_clear_memories_resets_state_and_removes_memory_dir" 0 0 0 0 0 0
      [ (Arg, "debug"); (Arg, "clear-memories"); (Exit_success, "") ];
    ls "cli/tests/debug_clear_memories.rs" "debug_clear_memories_resets_memories_db_without_state_db" 0 0 0 0 0 0
      [ (Arg, "debug"); (Arg, "clear-memories"); (Exit_success, "") ];
    (* cli/tests/debug_models.rs *)
    ls "cli/tests/debug_models.rs" "debug_models_bundled_prints_json" 0 0 0 0 0 0
      [ (Arg, "debug"); (Arg, "models"); (Arg, "--bundled"); (Exit_success, "") ];
    ls "cli/tests/debug_models.rs" "debug_models_default_prints_json_without_auth" 0 0 0 0 0 0
      [ (Arg, "debug"); (Arg, "models"); (Exit_success, "") ];
    (* cli/tests/delete.rs *)
    ls "cli/tests/delete.rs" "missing_session_fails_before_delete_confirmation" 0 0 0 0 0 0
      [ (Env_set, "CODEX_HOME"); (Arg, "delete"); (Arg, "123e4567-e89b-12d3-a456-426614174000");
        (Exit_failure, "") ];
    (* cli/tests/doctor_enterprise_network.rs *)
    ls "cli/tests/doctor_enterprise_network.rs" "network_only_selects_checks_without_database_or_mcp_scans" 0 0 0 0 0 0
      [ (Mock_path, "/unrelated-mcp"); (Mock_status, "200"); (Arg, "doctor");
        (Arg, "--network-only"); (Arg, "--json"); (Arg, "--all"); (Arg, "--feedback"); (Arg, "-c");
        (Arg_format, "mcp_servers.unrelated.url={mcp_url:?}"); (Exit_success, "") ];
    ls "cli/tests/doctor_enterprise_network.rs" "network_only_reports_recoverable_config_warnings_and_effective_config" 0 0 0 0 0 0
      [ (Arg, "doctor"); (Arg, "--network-only"); (Arg, "--json"); (Exit_success, "");
        (Arg, "doctor"); (Arg, "--network-only"); (Arg, "--json"); (Exit_success, "") ];
    ls "cli/tests/doctor_enterprise_network.rs" "network_only_config_failure_does_not_guess_probe_targets" 0 0 0 0 0 0
      [ (Arg, "doctor"); (Arg, "--network-only"); (Arg, "--json"); (Env_set, "HTTP_PROXY");
        (Env_set, "HTTPS_PROXY") ];
    ls "cli/tests/doctor_enterprise_network.rs" "network_only_human_output" 0 0 0 0 0 0
      [ (Arg, "doctor"); (Arg, "--network-only"); (Arg, "--summary"); (Arg, "--ascii");
        (Arg, "--no-color"); (Exit_success, "") ];
    ls "cli/tests/doctor_enterprise_network.rs" "network_only_config_failure_human_output" 0 0 0 0 0 0
      [ (Arg, "doctor"); (Arg, "--network-only"); (Arg, "--all"); (Arg, "--ascii");
        (Arg, "--no-color") ];
    ls "cli/tests/doctor_enterprise_network.rs" "doctor_reports_cloud_filesystem_policy_and_rejects_invalid_requirements" 0 0 1 0 0 0
      [ (Mock_method, "GET"); (Mock_path, "/backend-api/wham/config/bundle"); (Mock_status, "200");
        (Env_set, "CODEX_HOME"); (Env_set, "NO_PROXY"); (Env_set, "no_proxy");
        (Env_remove, "CODEX_ACCESS_TOKEN"); (Env_remove, "CODEX_API_KEY");
        (Env_remove, "OPENAI_API_KEY"); (Arg, "--cd"); (Arg, "doctor"); (Arg, "--json") ];
    ls "cli/tests/doctor_enterprise_network.rs" "invalid_custom_ca_falls_back_to_system_roots" 0 0 0 0 1 0
      [ (Mock_status, "200"); (Arg, "doctor"); (Arg, "--json"); (Env_set, "CODEX_HOME");
        (Env_set, "CODEX_CA_CERTIFICATE"); (Env_set, "CODEX_SANDBOX"); (Env_set, "HTTP_PROXY");
        (Env_set, "http_proxy"); (Env_set, "HTTPS_PROXY"); (Env_set, "https_proxy");
        (Env_set, "NO_PROXY"); (Env_set, "no_proxy"); (Env_set, "NO_PROXY");
        (Env_set, "no_proxy") ];
    ls "cli/tests/doctor_enterprise_network.rs" "doctor_reports_macos_system_proxy_configuration_and_policy" 0 0 0 0 0 0 [];
    (* cli/tests/doctor_path_safety.rs *)
    ls "cli/tests/doctor_path_safety.rs" "startup_and_doctor_do_not_execute_path_helpers" 0 0 0 1 0 0
      [ (Exit_failure, ""); (Env_set, "TMUX"); (Env_set, "TERM_PROGRAM") ];
    ls "cli/tests/doctor_path_safety.rs" "non_interactive_dumb_terminal_preserves_other_doctor_failures" 0 0 0 0 0 0
      [ (Arg, "doctor"); (Arg, "--json"); (Env_set, "TERM_PROGRAM"); (Env_remove, "TERMINFO");
        (Env_remove, "TERMINFO_DIRS") ];
    ls "cli/tests/doctor_path_safety.rs" "doctor_reports_failed_database_paths" 0 0 0 1 0 0
      [ (Arg, "doctor"); (Arg, "--ascii"); (Arg, "--no-color"); (Arg, "--summary") ];
    ls "cli/tests/doctor_path_safety.rs" "doctor_redacts_failed_database_paths_in_json" 0 0 0 0 0 0
      [ (Arg, "doctor"); (Arg, "--json"); (Arg, "--feedback") ];
    ls "cli/tests/doctor_path_safety.rs" "doctor_reports_only_safe_config_error_metadata" 0 0 0 1 0 0 [];
    ls "cli/tests/doctor_path_safety.rs" "doctor_reports_configured_tui_mode" 0 0 0 0 0 0
      [ (Arg, "-c"); (Arg_format, "tui.fullscreen_transcript={setting}"); (Arg, "doctor");
        (Arg, "--json") ];
    ls "cli/tests/doctor_path_safety.rs" "doctor_reports_configured_filesystem_paths" 0 0 0 0 0 0
      [ (Arg, "doctor"); (Arg, "--json") ];
    ls "cli/tests/doctor_path_safety.rs" "filesystem_probe_does_not_load_configuration" 0 0 1 0 0 0
      [ (Arg, "doctor"); (Arg, "--probe-filesystem-path") ];
    ls "cli/tests/doctor_path_safety.rs" "interactive_tmux_startup_does_not_execute_workspace_helpers" 0 0 0 0 0 0
      [ (Duration, "secs:45"); (Duration, "millis:250"); (Duration, "secs:10") ];
    ls "cli/tests/doctor_path_safety.rs" "feedback_with_logs_does_not_execute_path_helpers" 0 0 0 0 0 0
      [ (Duration, "secs:30"); (Duration, "secs:45"); (Duration, "secs:10") ];
    (* cli/tests/exec_mcp_shutdown.rs *)
    ls "cli/tests/exec_mcp_shutdown.rs" "exec_cleans_up_stdio_mcp_grandchildren" 0 0 0 0 0 0
      [ (Env_set, "CODEX_HOME"); (Env_set, "CODEX_SQLITE_HOME"); (Env_set, "CODEX_API_KEY");
        (Env_remove, "CODEX_ACCESS_TOKEN"); (Env_set, "TOKIO_WORKER_THREADS"); (Arg, "exec");
        (Arg, "--ephemeral"); (Arg, "--skip-git-repo-check"); (Arg, "hello"); (Duration, "secs:30");
        (Duration, "secs:5"); (Duration, "secs:5") ];
    (* cli/tests/exec_server.rs *)
    ls "cli/tests/exec_server.rs" "strict_config_rejects_unknown_config_fields_for_exec_server" 0 0 0 0 0 0
      [ (Arg, "exec-server"); (Arg, "--strict-config"); (Arg, "--listen");
        (Arg, "http://127.0.0.1:0"); (Exit_failure, "") ];
    ls "cli/tests/exec_server.rs" "local_exec_server_ignores_invalid_config_without_strict_config" 0 0 0 0 0 0
      [ (Arg, "exec-server"); (Arg, "--listen"); (Arg, "stdio"); (Exit_success, "") ];
    ls "cli/tests/exec_server.rs" "local_exec_server_projects_global_mxc_preference" 0 0 0 0 0 0
      [ (Env_set, "CODEX_HOME"); (Arg, "-c"); (Arg, "features.prefer_mxc=true"); (Arg, "-c");
        (Arg, "model='private-startup-model'"); (Arg, "exec-server"); (Arg, "--listen");
        (Arg, "stdio"); (Duration, "secs:30"); (Duration, "secs:30"); (Exit_success, "") ];
    ls "cli/tests/exec_server.rs" "local_exec_server_accepts_concurrent_requests_flag" 0 0 0 0 0 0
      [ (Arg, "exec-server"); (Arg, "--listen"); (Arg, "stdio"); (Arg, "--concurrent-requests");
        (Arg, "2"); (Exit_success, "") ];
    ls "cli/tests/exec_server.rs" "local_exec_server_allows_disabled_parent_lifetime_environment_variable" 1 0 0 0 0 0
      [ (Arg, "exec-server"); (Arg, "--listen"); (Arg, "stdio"); (Exit_success, "") ];
    ls "cli/tests/exec_server.rs" "remote_exec_server_pat_follows_stored_rotation" 0 0 0 0 0 0 [];
    ls "cli/tests/exec_server.rs" "remote_exec_server_pat_rejects_account_switch" 0 0 0 0 0 0 [];
    ls "cli/tests/exec_server.rs" "remote_exec_server_pat_stops_using_removed_credentials" 0 0 0 0 0 0 [];
    ls "cli/tests/exec_server.rs" "remote_exec_server_pat_reuses_metadata_during_authapi_outage" 0 0 0 0 0 0 [];
    ls "cli/tests/exec_server.rs" "remote_exec_server_pat_recovers_after_replacement_metadata_outage" 0 0 0 0 0 0 [];
    ls "cli/tests/exec_server.rs" "remote_exec_server_pat_recovers_after_replacement_metadata_timeout" 0 0 0 0 0 0 [];
    ls "cli/tests/exec_server.rs" "remote_exec_server_gracefully_stops_when_parent_stdin_closes" 1 0 0 0 0 0
      [ (Duration, "secs:30"); (Mock_method, "POST"); (Mock_path, "/v1/metrics");
        (Mock_status, "202"); (Mock_method, "POST"); (Mock_status, "200"); (Mock_method, "POST");
        (Mock_status, "200"); (Env_set, "CODEX_HOME"); (Env_set, "CODEX_API_KEY");
        (Env_remove, "CODEX_ACCESS_TOKEN"); (Env_set, "NO_PROXY"); (Env_set, "no_proxy");
        (Env_set, "RUST_LOG"); (Arg, "exec-server"); (Arg, "--remote"); (Arg, "--environment-id");
        (Arg, "--concurrent-requests"); (Arg, "2"); (Exit_success, "") ];
    ls "cli/tests/exec_server.rs" "forward_rejects_stdin_credentials_on_opposite_sides_of_subcommand" 0 0 1 2 0 0
      [ (Env_set, "CODEX_HOME"); (Arg, "exec-server"); (Arg, "forward"); (Arg, "--connect");
        (Arg, "ws://127.0.0.1:8765"); (Duration, "secs:30"); (Exit_success, "") ];
    ls "cli/tests/exec_server.rs" "remote_exec_server_scoped_credentials_authenticate_only_register_and_validate" 0 1 0 0 0 0
      [ (Duration, "secs:30"); (Mock_method, "POST"); (Mock_status, "502"); (Mock_status, "200");
        (Mock_method, "POST"); (Mock_method, "POST"); (Mock_status, "200"); (Env_set, "CODEX_HOME");
        (Env_set, "CODEX_API_KEY"); (Env_set, "OPENAI_API_KEY"); (Env_set, "CODEX_ACCESS_TOKEN");
        (Env_set, "OPENAI_WORKLOAD_IDENTITY_CONTEXT"); (Env_set, "NO_PROXY"); (Env_set, "no_proxy");
        (Arg, "exec-server"); (Arg, "--remote"); (Arg, "--environment-id");
        (Arg, "--executor-credential-stdin"); (Exit_success, "") ];
    ls "cli/tests/exec_server.rs" "remote_exec_server_scoped_credentials_never_fall_back_for_another_environment" 0 0 0 0 0 0
      [ (Env_set, "CODEX_HOME"); (Env_set, "CODEX_API_KEY"); (Env_set, "CODEX_ACCESS_TOKEN");
        (Env_set, "NO_PROXY"); (Env_set, "no_proxy"); (Arg, "exec-server"); (Arg, "--remote");
        (Arg, "--environment-id"); (Arg, "configured-environment");
        (Arg, "--executor-credential-stdin"); (Duration, "secs:30"); (Exit_success, "") ];
    ls "cli/tests/exec_server.rs" "local_exec_server_flushes_telemetry_on_stdio_disconnect" 0 0 0 0 0 0
      [ (Mock_method, "POST"); (Mock_path, "/v1/metrics"); (Mock_status, "202");
        (Env_set, "CODEX_HOME"); (Env_set, "NO_PROXY"); (Env_set, "no_proxy"); (Arg, "exec-server");
        (Arg, "--listen"); (Arg, "stdio"); (Exit_success, ""); (Duration, "secs:30") ];
    ls "cli/tests/exec_server.rs" "local_exec_server_exits_successfully_on_sigterm" 0 0 0 0 0 0
      [ (Env_set, "CODEX_HOME"); (Arg, "exec-server"); (Arg, "--listen"); (Arg, "ws://127.0.0.1:0");
        (Duration, "secs:5"); (Duration, "millis:100"); (Duration, "secs:1");
        (Duration, "millis:10"); (Exit_success, "") ];
    (* cli/tests/exec_server/auth_refresh_tests.rs *)
    ls "cli/tests/exec_server/auth_refresh_tests.rs" "executor_startup_rejects_agent_identity_before_cloud_config" 0 0 0 0 0 0
      [ (Mock_status, "503"); (Env_set, "CODEX_HOME"); (Env_remove, "CODEX_API_KEY");
        (Env_remove, "OPENAI_API_KEY"); (Env_remove, "CODEX_ACCESS_TOKEN");
        (Env_set, "CODEX_AGENT_IDENTITY_AUTHAPI_BASE_URL"); (Env_set, "NO_PROXY");
        (Env_set, "no_proxy"); (Arg, "exec-server"); (Arg, "--remote"); (Arg, "--environment-id");
        (Arg, "env"); (Duration, "secs:20"); (Exit_success, "") ];
    ls "cli/tests/exec_server/auth_refresh_tests.rs" "noise_executor_refreshes_on_401_and_reloads_rotated_credentials" 0 0 0 0 0 0
      [ (Mock_path, "/refresh"); (Mock_status, "200");
        (Mock_path, "/cloud/environment/env/register"); (Mock_status, "401");
        (Mock_path, "/cloud/environment/env/register"); (Mock_status, "200");
        (Mock_path, "/cloud/environment/env/register"); (Mock_status, "401");
        (Env_set, "CODEX_HOME"); (Env_remove, "CODEX_API_KEY"); (Env_remove, "OPENAI_API_KEY");
        (Env_remove, "CODEX_ACCESS_TOKEN"); (Env_set, "CODEX_REFRESH_TOKEN_URL_OVERRIDE");
        (Env_set, "NO_PROXY"); (Env_set, "no_proxy"); (Arg, "exec-server"); (Arg, "--remote");
        (Arg, "--environment-id"); (Arg, "env"); (Arg, "--exit-on-stdin-close");
        (Exit_success, "") ];
    (* cli/tests/exec_server/pid_namespace_tests.rs *)
    ls "cli/tests/exec_server/pid_namespace_tests.rs" "pid_inheritance_is_startup_only_for_process_and_filesystem_helpers" 0 0 0 0 0 0
      [ (Arg, "--unshare-user"); (Arg, "--ro-bind"); (Arg, "/"); (Arg, "/"); (Arg, "--");
        (Arg, "/bin/true"); (Exit_success, ""); (Duration, "secs:30"); (Arg, "exec-server");
        (Arg, "--listen"); (Arg, "stdio"); (Env_set, "CODEX_HOME"); (Env_set, "PATH");
        (Env_set, "CODEX_LINUX_SANDBOX_PID_NAMESPACE");
        (Arg, "--linux-sandbox-pid-namespace=inherit"); (Exit_success, "") ];
    (* cli/tests/exec_server_websocket_auth.rs *)
    ls "cli/tests/exec_server_websocket_auth.rs" "exec_server_websocket_auth_gates_rpc_connections" 0 0 2 0 0 0
      [ (Duration, "secs:60"); (Arg, "exec-server"); (Arg, "--listen"); (Arg, "ws://127.0.0.1:0");
        (Arg, "--ws-auth"); (Env_set, "CODEX_HOME"); (Arg, "capability-token");
        (Arg, "--ws-token-sha256"); (Arg_format, "{:x}"); (Arg, "capability-token");
        (Arg, "--ws-token-file"); (Arg, "signed-bearer-token"); (Arg, "--ws-shared-secret-file");
        (Arg, "--ws-issuer"); (Arg, "test-issuer"); (Arg, "--ws-audience");
        (Arg, "test-executor") ];
    ls "cli/tests/exec_server_websocket_auth.rs" "exec_server_websocket_auth_rejects_inapplicable_transports" 0 0 0 1 0 0
      [ (Env_set, "CODEX_HOME"); (Arg, "exec-server"); (Arg, "--ws-auth");
        (Arg, "capability-token"); (Arg, "--ws-token-sha256"); (Arg, "ab"); (Exit_failure, "") ];
    ls "cli/tests/exec_server_websocket_auth.rs" "exec_server_websocket_auth_rejects_invalid_configuration" 0 0 0 1 0 0
      [ (Env_set, "CODEX_HOME"); (Arg, "exec-server"); (Exit_failure, "") ];
    ls "cli/tests/exec_server_websocket_auth.rs" "app_server_executor_auth_supports_tokens_and_legacy_configuration" 0 0 0 0 0 0
      [ (Duration, "secs:90"); (Arg, "exec-server"); (Arg, "--listen"); (Arg, "ws://127.0.0.1:0");
        (Arg, "--ws-auth"); (Arg, "capability-token"); (Arg, "--ws-token-sha256");
        (Arg_format, "{:x}"); (Env_set, "CODEX_HOME") ];
    (* cli/tests/execpolicy.rs *)
    ls "cli/tests/execpolicy.rs" "execpolicy_check_matches_expected_json" 0 0 0 0 0 0
      [ (Env_set, "CODEX_HOME"); (Arg, "execpolicy"); (Arg, "check"); (Arg, "--rules");
        (Arg, "git"); (Arg, "push"); (Arg, "origin"); (Arg, "main"); (Exit_success, "") ];
    ls "cli/tests/execpolicy.rs" "execpolicy_check_includes_justification_when_present" 0 0 0 0 0 0
      [ (Env_set, "CODEX_HOME"); (Arg, "execpolicy"); (Arg, "check"); (Arg, "--rules");
        (Arg, "git"); (Arg, "push"); (Arg, "origin"); (Arg, "main"); (Exit_success, "") ];
    (* cli/tests/features.rs *)
    ls "cli/tests/features.rs" "reviewer_migration_accounts_for_the_approval_preset_on_either_side_of_exec" 0 0 0 1 0 0
      [ (Arg, "-c"); (Arg, "approvals_reviewer=auto_review"); (Arg, "--trust");
        (Arg, "--ignore-user-config"); (Arg, "hello"); (Exit_failure, "") ];
    ls "cli/tests/features.rs" "config_overrides_reject_new_fields_even_without_strict_config" 0 0 0 0 0 0
      [ (Arg, "-c"); (Arg, "exec"); (Arg, "--config=model=example"); (Arg, "hello");
        (Exit_failure, "") ];
    ls "cli/tests/features.rs" "mcp_list_reports_invalid_keybinding_reason" 0 0 0 0 0 0
      [ (Arg, "mcp"); (Arg, "list"); (Exit_failure, "") ];
    ls "cli/tests/features.rs" "interactive_validates_config_before_requiring_terminal" 0 0 0 1 0 0
      [ (Env_set, "TERM"); (Exit_failure, "") ];
    ls "cli/tests/features.rs" "interactive_remote_default_preserves_remote_working_directory_before_requiring_terminal" 0 0 1 0 0 0
      [ (Env_set, "TERM"); (Arg, "--cd"); (Exit_failure, "") ];
    ls "cli/tests/features.rs" "features_enable_writes_feature_flag_to_config" 0 0 0 0 0 0
      [ (Arg, "features"); (Arg, "enable"); (Exit_success, "") ];
    ls "cli/tests/features.rs" "features_disable_writes_feature_flag_to_config" 0 0 0 0 0 0
      [ (Arg, "features"); (Arg, "disable"); (Exit_success, "") ];
    ls "cli/tests/features.rs" "features_enable_under_development_feature_prints_warning" 0 0 0 0 0 0
      [ (Arg, "features"); (Arg, "enable"); (Arg, "runtime_metrics"); (Exit_success, "") ];
    ls "cli/tests/features.rs" "features_list_is_sorted_alphabetically_by_feature_name" 0 0 0 0 0 0
      [ (Arg, "features"); (Arg, "list"); (Exit_success, "") ];
    ls "cli/tests/features.rs" "features_list_honors_cloud_managed_feature_requirements" 0 0 0 0 0 0
      [ (Mock_method, "GET"); (Mock_path, "/backend-api/wham/config/bundle"); (Mock_status, "200");
        (Env_set, "NO_PROXY"); (Env_set, "no_proxy"); (Env_remove, "CODEX_ACCESS_TOKEN");
        (Env_remove, "CODEX_API_KEY"); (Env_remove, "OPENAI_API_KEY"); (Arg, "features");
        (Arg, "list"); (Exit_success, "") ];
    ls "cli/tests/features.rs" "cloud_exec_preserves_chatgpt_login_when_an_api_key_is_exported" 0 0 0 0 0 0
      [ (Env_remove, "CODEX_ACCESS_TOKEN"); (Env_remove, "OPENAI_API_KEY");
        (Env_set, "CODEX_API_KEY"); (Arg, "exec"); (Arg, "--cloud"); (Arg, "--skip-git-repo-check");
        (Arg, "resume"); (Arg, "invalid-id"); (Arg, "hello"); (Exit_failure, "") ];
    ls "cli/tests/features.rs" "cloud_launch_uses_the_interactive_terminal_with_or_without_a_prompt" 0 0 0 1 0 0
      [ (Env_set, "TERM"); (Exit_failure, "") ];
    ls "cli/tests/features.rs" "cloud_launch_rejects_overrides_that_cannot_apply_to_a_saved_thread" 0 0 0 1 0 0
      [ (Env_set, "TERM"); (Exit_failure, "") ];
    ls "cli/tests/features.rs" "cloud_resume_rejects_include_non_interactive_before_connecting" 0 0 0 1 0 0
      [ (Env_set, "TERM"); (Arg, "resume"); (Arg, "--cloud"); (Arg, "--include-non-interactive");
        (Exit_failure, "") ];
    ls "cli/tests/features.rs" "cloud_launch_rejects_unsupported_execution_settings_before_connecting" 0 0 0 0 0 0
      [ (Env_set, "TERM"); (Arg, "--cloud"); (Arg, "-c"); (Arg, "sandbox_mode=read-only");
        (Exit_failure, "") ];
    ls "cli/tests/features.rs" "remote_start_rejects_add_dir_before_connecting" 0 0 0 0 0 0
      [ (Env_set, "TERM"); (Arg, "--remote"); (Arg, "ws://127.0.0.1:1"); (Arg, "--add-dir");
        (Arg, "remote-extra"); (Exit_failure, "") ];
    ls "cli/tests/features.rs" "remote_start_rejects_writable_root_overrides_before_connecting" 0 0 0 0 0 0
      [ (Env_set, "TERM"); (Arg, "--remote"); (Arg, "ws://127.0.0.1:1"); (Arg, "-c");
        (Exit_failure, "") ];
    ls "cli/tests/features.rs" "remote_start_allows_network_access_overrides_before_requiring_terminal" 0 0 0 0 0 0
      [ (Env_set, "TERM"); (Arg, "--remote"); (Arg, "ws://127.0.0.1:1"); (Arg, "-c");
        (Exit_failure, "") ];
    ls "cli/tests/features.rs" "no_daemon_rejects_queue_and_explicit_remote_targets" 0 0 0 1 0 0
      [ (Exit_failure, "") ];
    (* cli/tests/login.rs *)
    ls "cli/tests/login.rs" "git_credential_advertises_authtype_before_login" 0 0 0 0 0 0
      [ (Arg, "git-credential"); (Arg, "capability"); (Exit_success, "") ];
    ls "cli/tests/login.rs" "git_credential_reads_only_the_first_record" 0 0 0 0 0 0
      [ (Arg, "git-credential"); (Arg, "get"); (Exit_success, "") ];
    ls "cli/tests/login.rs" "git_credential_declines_personal_access_tokens_without_a_lookup" 1 2 0 0 0 0
      [ (Env_set, "CODEX_AUTHAPI_BASE_URL"); (Arg, "git-credential"); (Arg, "get");
        (Exit_success, "") ];
    ls "cli/tests/login.rs" "login_with_api_key_reads_stdin_and_writes_auth_json" 0 3 0 1 0 0
      [ (Arg, "-c"); (Arg, "forced_login_method=\"api\""); (Arg, "login"); (Arg, "--with-api-key");
        (Exit_success, ""); (Arg, "login"); (Arg, "status"); (Exit_success, ""); (Arg, "-c");
        (Arg, "forced_login_method=\"api\""); (Exit_failure, "") ];
    ls "cli/tests/login.rs" "api_key_auth_commands_work_when_log_dir_is_unavailable" 0 0 0 0 0 0
      [ (Arg, "login"); (Arg, "--with-api-key"); (Exit_success, ""); (Arg, "login");
        (Arg, "status"); (Exit_success, ""); (Arg, "logout"); (Exit_success, "") ];
    ls "cli/tests/login.rs" "login_status_reports_auth_storage_errors" 0 0 0 0 0 0
      [ (Arg, "login"); (Arg, "status"); (Exit_failure, "") ];
    ls "cli/tests/login.rs" "login_status_validates_configured_workload_identity" 0 0 0 0 0 0
      [ (Arg, "-c"); (Arg_format, "forced_login_method=\"{login_method}\""); (Arg, "login");
        (Arg, "status"); (Exit_failure, "") ];
    ls "cli/tests/login.rs" "login_status_explains_unsupported_workload_identity_routing" 0 0 0 0 0 0
      [ (Arg, "-c"); (Arg, "chatgpt_base_url=\"https://example.invalid/backend-api\"");
        (Arg, "login"); (Arg, "status"); (Exit_failure, "") ];
    ls "cli/tests/login.rs" "logout_clears_only_the_selected_bedrock_provider" 0 1 0 0 0 0
      [ (Env_set, "AWS_ACCESS_KEY_ID"); (Env_set, "AWS_SECRET_ACCESS_KEY"); (Arg, "logout");
        (Exit_success, "") ];
    ls "cli/tests/login.rs" "logout_attempts_enterprise_cleanup_for_personal_tokens_and_agent_identities" 0 1 0 0 0 0
      [ (Mock_path, "/v1/user-auth-credential/whoami"); (Mock_status, "200");
        (Env_set, "CODEX_AUTHAPI_BASE_URL"); (Env_set, "CODEX_AGENT_IDENTITY_AUTHAPI_BASE_URL");
        (Env_set, "CODEX_AGENT_IDENTITY_JWKS_BASE_URL"); (Env_remove, "CODEX_API_KEY");
        (Env_remove, "OPENAI_API_KEY"); (Arg, "logout"); (Exit_success, "") ];
    ls "cli/tests/login.rs" "logout_survives_enterprise_cleanup_failure_with_xaa_disabled" 1 2 0 0 0 0
      [ (Mock_path, "/backend-api/wham/config/bundle"); (Mock_status, "200"); (Mock_method, "POST");
        (Mock_path, "/oauth/revoke"); (Mock_status, "200"); (Env_set, "NO_PROXY");
        (Env_set, "no_proxy"); (Env_remove, "CODEX_API_KEY"); (Env_remove, "OPENAI_API_KEY");
        (Arg, "-c"); (Arg_format, "features.use_xaa={enabled}"); (Arg, "mcp"); (Arg, "logout");
        (Arg, "enterprise"); (Exit_failure, ""); (Env_set, "NO_PROXY"); (Env_set, "no_proxy");
        (Env_remove, "CODEX_API_KEY"); (Env_remove, "OPENAI_API_KEY"); (Arg, "logout");
        (Exit_success, "") ];
    ls "cli/tests/login.rs" "login_with_access_token_rejects_invalid_jwt" 0 0 0 0 0 0
      [ (Arg, "login"); (Arg, "--with-access-token"); (Exit_failure, "") ];
    ls "cli/tests/login.rs" "debug_prompt_input_follows_authenticated_attribution_setting" 0 0 0 0 0 0
      [ (Mock_method, "GET"); (Mock_path, "/backend-api/wham/settings/user"); (Mock_status, "200");
        (Env_set, "NO_PROXY"); (Env_set, "no_proxy"); (Env_remove, "CODEX_ACCESS_TOKEN");
        (Env_remove, "OPENAI_API_KEY"); (Arg, "debug"); (Arg, "prompt-input"); (Exit_success, "") ];
    ls "cli/tests/login.rs" "device_login_revokes_existing_auth_before_requesting_new_tokens" 1 0 0 0 0 0
      [ (Mock_method, "POST"); (Mock_path, "/oauth/revoke"); (Mock_status, "200");
        (Mock_method, "POST"); (Mock_path, "/api/accounts/deviceauth/usercode");
        (Mock_status, "200"); (Mock_method, "POST"); (Mock_path, "/api/accounts/deviceauth/token");
        (Mock_status, "200"); (Mock_method, "POST"); (Mock_path, "/oauth/token");
        (Mock_status, "200"); (Env_set, "NO_PROXY"); (Env_set, "no_proxy");
        (Env_remove, "CODEX_ACCESS_TOKEN"); (Env_remove, "OPENAI_API_KEY"); (Arg, "login");
        (Arg, "--device-auth"); (Arg, "--experimental_issuer"); (Exit_success, "") ];
    (* cli/tests/marketplace_add.rs *)
    ls "cli/tests/marketplace_add.rs" "marketplace_add_git_source_cleans_staging_after_failures" 0 0 0 2 0 0
      [ (Exit_success, ""); (Env_set, "GIT_CONFIG_COUNT"); (Env_set, "GIT_CONFIG_KEY_0");
        (Env_set, "GIT_CONFIG_VALUE_0"); (Arg, "plugin"); (Arg, "marketplace"); (Arg, "add");
        (Exit_failure, ""); (Env_set, "GIT_CONFIG_COUNT"); (Env_set, "GIT_CONFIG_KEY_0");
        (Env_set, "GIT_CONFIG_VALUE_0"); (Arg, "plugin"); (Arg, "marketplace"); (Arg, "add");
        (Exit_success, ""); (Env_set, "GIT_CONFIG_COUNT"); (Env_set, "GIT_CONFIG_KEY_0");
        (Env_set, "GIT_CONFIG_VALUE_0"); (Arg, "plugin"); (Arg, "marketplace"); (Arg, "add");
        (Arg, "--ref"); (Arg, "HEAD"); (Exit_failure, "") ];
    ls "cli/tests/marketplace_add.rs" "marketplace_add_local_directory_source" 0 0 0 0 0 0
      [ (Arg, "plugin"); (Arg, "marketplace"); (Arg, "add"); (Exit_success, "") ];
    ls "cli/tests/marketplace_add.rs" "marketplace_add_json_prints_add_outcome" 0 0 0 0 0 0
      [ (Arg, "plugin"); (Arg, "marketplace"); (Arg, "add"); (Arg, "--json"); (Exit_success, "") ];
    ls "cli/tests/marketplace_add.rs" "marketplace_add_rejects_local_manifest_file_source" 0 0 0 0 0 0
      [ (Arg, "plugin"); (Arg, "marketplace"); (Arg, "add"); (Exit_failure, "") ];
    ls "cli/tests/marketplace_add.rs" "marketplace_add_rejects_sparse_for_local_directory_source" 0 0 0 0 0 0
      [ (Arg, "plugin"); (Arg, "marketplace"); (Arg, "add"); (Arg, "--sparse"); (Arg, ".agents");
        (Exit_failure, "") ];
    (* cli/tests/marketplace_remove.rs *)
    ls "cli/tests/marketplace_remove.rs" "marketplace_remove_deletes_config_and_installed_root" 0 0 0 0 0 0
      [ (Arg, "plugin"); (Arg, "marketplace"); (Arg, "remove"); (Arg, "debug");
        (Exit_success, "") ];
    ls "cli/tests/marketplace_remove.rs" "marketplace_remove_json_prints_remove_outcome" 0 0 0 0 0 0
      [ (Arg, "plugin"); (Arg, "marketplace"); (Arg, "remove"); (Arg, "debug"); (Arg, "--json");
        (Exit_success, "") ];
    ls "cli/tests/marketplace_remove.rs" "marketplace_remove_rejects_unknown_marketplace" 0 0 0 0 0 0
      [ (Arg, "plugin"); (Arg, "marketplace"); (Arg, "remove"); (Arg, "debug");
        (Exit_failure, "") ];
    ls "cli/tests/marketplace_remove.rs" "marketplace_remove_preserves_marketplace_referenced_by_session_config" 0 0 0 0 0 0
      [ (Arg, "plugin"); (Arg, "marketplace"); (Arg, "-c");
        (Arg, "marketplaces.debug.source_type=\"git\""); (Arg, "remove"); (Arg, "debug");
        (Exit_failure, "") ];
    (* cli/tests/marketplace_upgrade.rs *)
    ls "cli/tests/marketplace_upgrade.rs" "marketplace_upgrade_runs_under_plugin" 0 0 0 0 0 0
      [ (Arg, "plugin"); (Arg, "marketplace"); (Arg, "upgrade"); (Exit_success, "") ];
    ls "cli/tests/marketplace_upgrade.rs" "marketplace_upgrade_json_prints_upgrade_outcome" 0 0 0 1 0 0
      [ (Exit_success, ""); (Arg, "--config"); (Arg, "plugin"); (Arg, "marketplace");
        (Arg, "upgrade"); (Arg, "--json"); (Exit_success, "") ];
    ls "cli/tests/marketplace_upgrade.rs" "marketplace_upgrade_no_longer_runs_at_top_level" 0 0 0 0 0 0
      [ (Arg, "marketplace"); (Arg, "upgrade"); (Exit_failure, "") ];
    (* cli/tests/mcp_add_remove.rs *)
    ls "cli/tests/mcp_add_remove.rs" "add_and_remove_server_updates_global_config" 0 0 0 0 0 0
      [ (Arg, "mcp"); (Arg, "add"); (Arg, "docs"); (Arg, "--"); (Arg, "echo"); (Arg, "hello");
        (Exit_success, ""); (Arg, "mcp"); (Arg, "remove"); (Arg, "docs"); (Exit_success, "");
        (Arg, "mcp"); (Arg, "remove"); (Arg, "docs"); (Exit_success, "") ];
    ls "cli/tests/mcp_add_remove.rs" "npm_server_names_round_trip_through_cli" 0 0 0 0 0 0
      [ (Arg, "mcp"); (Arg, "add"); (Arg, "--"); (Arg, "echo"); (Arg, "hello"); (Exit_success, "");
        (Arg, "mcp"); (Arg, "get"); (Arg, "--json"); (Exit_success, ""); (Arg, "mcp");
        (Arg, "list"); (Arg, "--json"); (Exit_success, ""); (Arg, "mcp"); (Arg, "remove");
        (Exit_success, "") ];
    ls "cli/tests/mcp_add_remove.rs" "disabled_oauth_store_skips_local_login_and_reports_skipped_logout" 0 0 0 0 0 0
      [ (Mock_method, "GET"); (Mock_path, "/.well-known/oauth-authorization-server/mcp");
        (Mock_status, "200"); (Arg, "mcp"); (Arg, "add"); (Arg, "hosted"); (Arg, "--url");
        (Exit_success, ""); (Arg, "mcp"); (Arg, "login"); (Arg, "hosted"); (Exit_failure, "");
        (Arg, "mcp"); (Arg, "logout"); (Arg, "hosted"); (Exit_success, ""); (Arg, "mcp");
        (Arg, "add"); (Arg, "registered"); (Arg, "--url"); (Arg, "--oauth-client-id");
        (Arg, "client"); (Exit_success, "") ];
    ls "cli/tests/mcp_add_remove.rs" "add_and_login_discover_oauth_through_configured_http_proxy" 0 0 0 0 0 0
      [ (Mock_method, "GET"); (Mock_path, "/mcp"); (Mock_status, "401"); (Mock_method, "GET");
        (Mock_path, "/oauth-resource"); (Mock_status, "200"); (Mock_method, "GET");
        (Mock_path, "/.well-known/oauth-authorization-server"); (Mock_status, "200");
        (Mock_method, "POST"); (Mock_path, "/oauth/register"); (Mock_status, "400");
        (Env_set, "HTTP_PROXY"); (Env_set, "http_proxy"); (Env_remove, "HTTPS_PROXY");
        (Env_remove, "https_proxy"); (Env_remove, "ALL_PROXY"); (Env_remove, "all_proxy");
        (Env_remove, "NO_PROXY"); (Env_remove, "no_proxy"); (Arg, "-c");
        (Arg, "mcp_oauth_credentials_store=\"file\""); (Arg, "mcp"); (Arg, "add"); (Arg, "oauth");
        (Arg, "--url"); (Arg, "http://cli-mcp.invalid/mcp"); (Exit_success, "");
        (Env_set, "HTTP_PROXY"); (Env_set, "http_proxy"); (Env_remove, "HTTPS_PROXY");
        (Env_remove, "https_proxy"); (Env_remove, "ALL_PROXY"); (Env_remove, "all_proxy");
        (Env_remove, "NO_PROXY"); (Env_remove, "no_proxy"); (Arg, "-c");
        (Arg, "mcp_oauth_credentials_store=\"file\""); (Arg, "mcp"); (Arg, "login"); (Arg, "oauth");
        (Exit_success, "") ];
    ls "cli/tests/mcp_add_remove.rs" "profile_mcp_reports_legacy_profile_migration" 0 0 0 0 0 0
      [ (Arg, "--profile"); (Arg, "work"); (Arg, "mcp"); (Arg, "list"); (Exit_failure, "") ];
    ls "cli/tests/mcp_add_remove.rs" "add_with_env_preserves_key_order_and_values" 0 0 0 0 0 0
      [ (Arg, "mcp"); (Arg, "add"); (Arg, "envy"); (Arg, "--env"); (Arg, "FOO=bar"); (Arg, "--env");
        (Arg, "ALPHA=beta"); (Arg, "--"); (Arg, "python"); (Arg, "server.py"); (Exit_success, "") ];
    ls "cli/tests/mcp_add_remove.rs" "add_streamable_http_without_manual_token" 0 0 0 0 0 0
      [ (Arg, "mcp"); (Arg, "add"); (Arg, "github"); (Arg, "--url");
        (Arg, "https://example.com/mcp"); (Arg, "--oauth-client-registration"); (Arg, "dcr");
        (Exit_success, "") ];
    ls "cli/tests/mcp_add_remove.rs" "add_rejects_blank_client_credentials_before_saving" 0 0 0 0 0 0
      [ (Arg, "mcp"); (Arg, "add"); (Arg, "private"); (Arg, "--url");
        (Arg, "http://127.0.0.1:9/mcp"); (Arg, "--oauth-client-id"); (Arg, "--oauth-client-secret");
        (Exit_failure, "") ];
    ls "cli/tests/mcp_add_remove.rs" "add_streamable_http_with_custom_env_var" 0 0 0 0 0 0
      [ (Arg, "mcp"); (Arg, "add"); (Arg, "issues"); (Arg, "--url");
        (Arg, "https://example.com/issues"); (Arg, "--bearer-token-env-var"); (Arg, "GITHUB_TOKEN");
        (Exit_success, "") ];
    ls "cli/tests/mcp_add_remove.rs" "add_streamable_http_with_oauth_options" 0 0 0 0 0 0
      [ (Arg, "-c"); (Arg, "mcp_oauth_callback_port=43123"); (Arg, "mcp"); (Arg, "add");
        (Arg, "oauth-server"); (Arg, "--url"); (Arg, "https://example.com/mcp");
        (Arg, "--oauth-client-id"); (Arg, "eci-prd-pub-codex-123"); (Arg, "--oauth-resource");
        (Arg, "https://resource.example.com"); (Exit_success, "") ];
    ls "cli/tests/mcp_add_remove.rs" "add_persists_issuer_bound_callback_before_starting_oauth" 0 0 0 0 0 0
      [ (Mock_method, "GET"); (Mock_path, "/.well-known/oauth-authorization-server/mcp");
        (Mock_status, "200"); (Arg, "mcp"); (Arg, "add"); (Arg, "issuer-bound"); (Arg, "--url");
        (Arg_format, "{}/mcp"); (Arg, "--oauth-client-id"); (Arg, "registered-client");
        (Exit_failure, "") ];
    ls "cli/tests/mcp_add_remove.rs" "add_streamable_http_rejects_removed_flag" 0 0 0 0 0 0
      [ (Arg, "mcp"); (Arg, "add"); (Arg, "github"); (Arg, "--url");
        (Arg, "https://example.com/mcp"); (Arg, "--with-bearer-token"); (Exit_failure, "") ];
    ls "cli/tests/mcp_add_remove.rs" "add_cant_add_command_and_url" 0 0 0 0 0 0
      [ (Arg, "mcp"); (Arg, "add"); (Arg, "github"); (Arg, "--url");
        (Arg, "https://example.com/mcp"); (Arg, "--command"); (Arg, "--"); (Arg, "echo");
        (Arg, "hello"); (Exit_failure, "") ];
    (* cli/tests/mcp_list.rs *)
    ls "cli/tests/mcp_list.rs" "list_shows_empty_state" 0 0 0 0 0 0
      [ (Arg, "mcp"); (Arg, "list"); (Exit_success, "") ];
    ls "cli/tests/mcp_list.rs" "api_key_auth_exposes_api_curated_plugin_mcp_servers" 2 0 0 0 0 0
      [ (Arg, "mcp"); (Arg, "list"); (Arg, "--json"); (Exit_success, ""); (Arg, "mcp");
        (Arg, "get"); (Arg, "api-docs"); (Arg, "--json"); (Exit_success, "") ];
    ls "cli/tests/mcp_list.rs" "list_discovers_local_oauth_server_through_environment_proxy" 0 0 0 0 0 0
      [ (Duration, "secs:30"); (Duration, "millis:10"); (Duration, "secs:5");
        (Env_set, "HTTP_PROXY"); (Env_set, "http_proxy"); (Env_remove, "HTTPS_PROXY");
        (Env_remove, "https_proxy"); (Env_remove, "ALL_PROXY"); (Env_remove, "all_proxy");
        (Env_remove, "NO_PROXY"); (Env_remove, "no_proxy"); (Arg, "-c");
        (Arg, "mcp_oauth_credentials_store=\"file\""); (Arg, "mcp"); (Arg, "list"); (Arg, "--json");
        (Exit_success, "") ];
    ls "cli/tests/mcp_list.rs" "list_reports_unknown_auth_status_when_oauth_discovery_is_rate_limited" 0 0 0 0 0 0
      [ (Mock_method, "GET"); (Mock_path, "/mcp"); (Mock_status, "429"); (Env_set, "NO_PROXY");
        (Env_set, "no_proxy"); (Arg, "-c"); (Arg, "mcp_oauth_credentials_store=\"file\"");
        (Arg, "mcp"); (Arg, "list"); (Arg, "--json"); (Exit_success, "") ];
    ls "cli/tests/mcp_list.rs" "list_with_macos_proxy_resolution_does_not_panic" 0 0 0 0 0 0
      [ (Mock_method, "GET"); (Mock_path, "/.well-known/oauth-authorization-server/mcp");
        (Mock_status, "200"); (Env_remove, "HTTP_PROXY"); (Env_remove, "http_proxy");
        (Env_remove, "HTTPS_PROXY"); (Env_remove, "https_proxy"); (Env_remove, "ALL_PROXY");
        (Env_remove, "all_proxy"); (Env_remove, "NO_PROXY"); (Env_remove, "no_proxy"); (Arg, "-c");
        (Arg, "-c"); (Arg, "mcp_oauth_credentials_store=\"file\""); (Arg, "mcp"); (Arg, "list");
        (Arg, "--json"); (Exit_success, "") ];
    ls "cli/tests/mcp_list.rs" "list_and_get_render_expected_output" 0 0 0 0 0 0
      [ (Arg, "mcp"); (Arg, "add"); (Arg, "docs"); (Arg, "--env"); (Arg, "TOKEN=secret");
        (Arg, "--"); (Arg, "docs-server"); (Arg, "--port"); (Arg, "4000"); (Exit_success, "");
        (Arg, "mcp"); (Arg, "list"); (Exit_success, ""); (Arg, "mcp"); (Arg, "list");
        (Arg, "--json"); (Exit_success, ""); (Arg, "mcp"); (Arg, "get"); (Arg, "docs");
        (Exit_success, ""); (Arg, "mcp"); (Arg, "get"); (Arg, "docs"); (Arg, "--json");
        (Exit_success, "") ];
    ls "cli/tests/mcp_list.rs" "get_reports_removal_scope_for_profile_servers" 0 0 0 0 0 0
      [ (Arg, "-p"); (Arg, "work"); (Arg, "mcp"); (Arg, "get"); (Exit_success, ""); (Arg, "-p");
        (Arg, "work"); (Arg, "mcp"); (Arg, "get"); (Arg, "inherited"); (Exit_success, "") ];
    ls "cli/tests/mcp_list.rs" "list_and_get_redact_http_headers_helper" 0 0 0 1 0 0
      [ (Env_set, "MCP_TEST_PROXY"); (Arg, "mcp"); (Arg, "list"); (Arg, "--json");
        (Exit_success, ""); (Env_set, "MCP_TEST_PROXY"); (Exit_success, "") ];
    ls "cli/tests/mcp_list.rs" "get_disabled_server_shows_single_line" 0 0 0 0 0 0
      [ (Arg, "mcp"); (Arg, "add"); (Arg, "docs"); (Arg, "--"); (Arg, "docs-server");
        (Exit_success, ""); (Arg, "mcp"); (Arg, "get"); (Arg, "docs"); (Exit_success, "") ];
    (* cli/tests/mcp_login.rs *)
    ls "cli/tests/mcp_login.rs" "no_browser_exchanges_pasted_callback_and_saves_credentials" 0 0 0 0 0 0 [];
    ls "cli/tests/mcp_login.rs" "no_browser_prefers_challenge_scopes_for_preregistered_client" 0 0 0 0 0 0
      [ (Mock_method, "GET"); (Mock_path, "/.well-known/oauth-authorization-server/mcp");
        (Mock_status, "200") ];
    ls "cli/tests/mcp_login.rs" "no_browser_exchanges_pasted_callback_with_client_secret" 0 0 0 0 0 0 [];
    ls "cli/tests/mcp_login.rs" "add_persists_client_secret_for_subsequent_login_without_disclosure" 0 0 0 0 0 0
      [ (Mock_method, "GET"); (Mock_path, "/.well-known/oauth-authorization-server/mcp");
        (Mock_status, "200"); (Env_set, "CODEX_HOME"); (Env_set, "NO_PROXY"); (Env_set, "no_proxy");
        (Arg, "mcp"); (Arg, "add"); (Arg, "manual"); (Arg, "--url"); (Arg, "--oauth-client-id");
        (Arg, "registered-client"); (Arg, "--oauth-client-secret"); (Exit_success, "") ];
    ls "cli/tests/mcp_login.rs" "no_browser_rejects_invalid_callbacks_without_exchanging_tokens" 0 0 0 0 0 0
      [ (Exit_success, "") ];
    ls "cli/tests/mcp_login.rs" "no_browser_accepts_http_callback_while_terminal_input_remains_open" 0 0 0 0 0 0
      [ (Exit_success, "") ];
    ls "cli/tests/mcp_login.rs" "no_browser_retries_rejected_discovered_scopes_with_pasteback" 0 0 0 0 0 0
      [ (Exit_success, "") ];
    ls "cli/tests/mcp_login.rs" "no_browser_sigint_cancels_token_exchange_after_pasted_or_http_callback" 0 0 0 0 0 0
      [ (Mock_method, "POST"); (Mock_path, "/token"); (Mock_status, "200"); (Duration, "secs:30");
        (Duration, "secs:5"); (Exit_success, "") ];
    (* cli/tests/migrate_nfs_db.rs *)
    ls "cli/tests/migrate_nfs_db.rs" "migration_requires_consent_and_preserves_shared_database_mode" 5 0 0 0 0 0
      [ (Env_set, "CODEX_HOME"); (Arg, "migrate-nfs-db"); (Exit_success, "");
        (Env_set, "CODEX_HOME"); (Arg, "migrate-nfs-db"); (Exit_failure, "");
        (Env_set, "CODEX_HOME"); (Arg, "migrate-nfs-db"); (Exit_failure, "");
        (Env_set, "CODEX_HOME"); (Arg, "migrate-nfs-db"); (Exit_failure, "");
        (Env_set, "CODEX_HOME"); (Arg, "migrate-nfs-db"); (Exit_success, "") ];
    (* cli/tests/plugin_cli.rs *)
    ls "cli/tests/plugin_cli.rs" "marketplace_list_shows_configured_marketplace_names" 0 0 0 0 0 0
      [ (Arg, "plugin"); (Arg, "marketplace"); (Arg, "list"); (Exit_success, "") ];
    ls "cli/tests/plugin_cli.rs" "marketplace_list_json_prints_configured_marketplaces" 0 0 0 0 0 0
      [ (Arg, "plugin"); (Arg, "marketplace"); (Arg, "list"); (Arg, "--json"); (Exit_success, "") ];
    ls "cli/tests/plugin_cli.rs" "marketplace_list_json_includes_configured_git_marketplace_source" 0 0 0 0 0 0
      [ (Arg, "plugin"); (Arg, "marketplace"); (Arg, "list"); (Arg, "--json"); (Exit_success, "") ];
    ls "cli/tests/plugin_cli.rs" "marketplace_list_json_keys_configured_source_by_root" 0 0 0 0 0 0
      [ (Env_set, "HOME"); (Arg, "plugin"); (Arg, "marketplace"); (Arg, "list"); (Arg, "--json");
        (Exit_success, "") ];
    ls "cli/tests/plugin_cli.rs" "marketplace_list_includes_home_marketplace_when_present" 0 0 0 0 0 0
      [ (Env_set, "HOME"); (Arg, "plugin"); (Arg, "marketplace"); (Arg, "list");
        (Exit_success, "") ];
    ls "cli/tests/plugin_cli.rs" "marketplace_list_includes_root_when_plugins_are_filtered_out" 0 0 0 0 0 0
      [ (Arg, "plugin"); (Arg, "marketplace"); (Arg, "list"); (Exit_success, "") ];
    ls "cli/tests/plugin_cli.rs" "marketplace_list_fails_when_configured_marketplace_snapshot_is_missing" 0 0 0 0 0 0
      [ (Arg, "plugin"); (Arg, "marketplace"); (Arg, "list") ];
    ls "cli/tests/plugin_cli.rs" "marketplace_list_fails_when_configured_marketplace_name_is_invalid" 0 0 0 0 0 0
      [ (Arg, "plugin"); (Arg, "marketplace"); (Arg, "list") ];
    ls "cli/tests/plugin_cli.rs" "marketplace_list_fails_when_configured_local_marketplace_source_is_missing" 0 0 0 0 0 0
      [ (Arg, "plugin"); (Arg, "marketplace"); (Arg, "list"); (Exit_failure, "") ];
    ls "cli/tests/plugin_cli.rs" "marketplace_list_fails_when_home_marketplace_is_malformed" 0 0 0 0 0 0
      [ (Env_set, "HOME"); (Arg, "plugin"); (Arg, "marketplace"); (Arg, "list");
        (Exit_failure, "") ];
    ls "cli/tests/plugin_cli.rs" "marketplace_list_fails_when_configured_marketplace_snapshot_is_malformed" 0 0 0 0 0 0
      [ (Arg, "plugin"); (Arg, "marketplace"); (Arg, "list") ];
    ls "cli/tests/plugin_cli.rs" "plugin_list_prints_plugins_in_a_table" 0 0 0 0 0 0
      [ (Arg, "plugin"); (Arg, "list"); (Exit_success, "") ];
    ls "cli/tests/plugin_cli.rs" "plugin_list_succeeds_when_stdout_closes_early" 0 0 0 0 0 0 [];
    ls "cli/tests/plugin_cli.rs" "plugin_list_json_succeeds_when_stdout_closes_early" 0 0 0 0 0 0 [];
    ls "cli/tests/plugin_cli.rs" "plugin_list_json_prints_available_plugins_when_requested" 0 0 0 0 0 0
      [ (Arg, "plugin"); (Arg, "list"); (Arg, "--available"); (Arg, "--json"); (Exit_success, "") ];
    ls "cli/tests/plugin_cli.rs" "plugin_list_json_includes_configured_git_marketplace_source" 0 0 0 0 0 0
      [ (Arg, "plugin"); (Arg, "list"); (Arg, "--available"); (Arg, "--json"); (Exit_success, "") ];
    ls "cli/tests/plugin_cli.rs" "plugin_list_json_prints_installed_plugins" 0 0 0 0 0 0
      [ (Arg, "plugin"); (Arg, "add"); (Arg, "sample@debug"); (Exit_success, ""); (Arg, "plugin");
        (Arg, "list"); (Arg, "--json"); (Exit_success, "") ];
    ls "cli/tests/plugin_cli.rs" "plugin_list_available_requires_json" 0 0 0 0 0 0
      [ (Arg, "plugin"); (Arg, "list"); (Arg, "--available"); (Exit_failure, "") ];
    ls "cli/tests/plugin_cli.rs" "plugin_list_shows_installed_version_when_plugin_is_installed" 0 0 0 0 0 0
      [ (Arg, "plugin"); (Arg, "add"); (Arg, "sample@debug"); (Exit_success, ""); (Arg, "plugin");
        (Arg, "list"); (Exit_success, "") ];
    ls "cli/tests/plugin_cli.rs" "plugin_list_excludes_unconfigured_repo_local_marketplaces" 0 0 0 0 0 0
      [ (Arg, "plugin"); (Arg, "list"); (Arg, "--marketplace"); (Arg, "debug");
        (Exit_success, "") ];
    ls "cli/tests/plugin_cli.rs" "plugin_list_fails_when_configured_marketplace_snapshot_is_missing" 0 0 0 0 0 0
      [ (Arg, "plugin"); (Arg, "list") ];
    ls "cli/tests/plugin_cli.rs" "plugin_list_ignores_implicit_system_marketplace_roots_without_manifests" 0 0 0 0 0 0
      [ (Env_set, "HOME"); (Env_set, "USERPROFILE"); (Arg, "plugin"); (Arg, "list");
        (Exit_success, "") ];
    ls "cli/tests/plugin_cli.rs" "plugin_list_fails_for_custom_marketplace_under_system_root" 0 0 0 0 0 0
      [ (Arg, "plugin"); (Arg, "list"); (Exit_failure, "") ];
    ls "cli/tests/plugin_cli.rs" "plugin_list_hides_version_for_cached_but_unconfigured_plugin" 0 0 0 0 0 0
      [ (Arg, "plugin"); (Arg, "add"); (Arg, "sample@debug"); (Exit_success, ""); (Arg, "plugin");
        (Arg, "list"); (Exit_success, "") ];
    ls "cli/tests/plugin_cli.rs" "plugin_add_and_remove_updates_installed_plugin_config" 0 0 0 0 0 0
      [ (Arg, "plugin"); (Arg, "add"); (Arg, "sample@debug"); (Exit_success, ""); (Arg, "plugin");
        (Arg, "remove"); (Arg, "sample"); (Arg, "--marketplace"); (Arg, "debug");
        (Exit_success, "") ];
    ls "cli/tests/plugin_cli.rs" "plugin_add_json_prints_install_outcome" 0 0 0 0 0 0
      [ (Arg, "plugin"); (Arg, "add"); (Arg, "sample@debug"); (Arg, "--json"); (Exit_success, "") ];
    ls "cli/tests/plugin_cli.rs" "plugin_remove_json_prints_remove_outcome" 0 0 0 0 0 0
      [ (Arg, "plugin"); (Arg, "add"); (Arg, "sample@debug"); (Exit_success, ""); (Arg, "plugin");
        (Arg, "remove"); (Arg, "sample"); (Arg, "--marketplace"); (Arg, "debug"); (Arg, "--json");
        (Exit_success, "") ];
    ls "cli/tests/plugin_cli.rs" "plugin_add_rejects_unconfigured_repo_local_marketplaces" 0 0 0 0 0 0
      [ (Arg, "plugin"); (Arg, "add"); (Arg, "sample@debug"); (Exit_failure, "") ];
    ls "cli/tests/plugin_cli.rs" "plugin_add_fails_when_configured_marketplace_snapshot_is_malformed" 0 0 0 0 0 0
      [ (Arg, "plugin"); (Arg, "add"); (Arg, "sample@debug") ];
    ls "cli/tests/plugin_cli.rs" "plugin_add_reinstalls_from_configured_marketplace_snapshot" 0 0 0 0 0 0
      [ (Arg, "plugin"); (Arg, "add"); (Arg, "sample@debug"); (Exit_success, ""); (Arg, "plugin");
        (Arg, "add"); (Arg, "sample@debug"); (Exit_success, "") ];
    ls "cli/tests/plugin_cli.rs" "plugin_remove_works_after_marketplace_is_removed" 0 0 0 0 0 0
      [ (Arg, "plugin"); (Arg, "add"); (Arg, "sample"); (Arg, "--marketplace"); (Arg, "debug");
        (Exit_success, ""); (Arg, "plugin"); (Arg, "marketplace"); (Arg, "remove"); (Arg, "debug");
        (Exit_success, ""); (Arg, "plugin"); (Arg, "remove"); (Arg, "sample@debug");
        (Exit_success, "") ];
    ls "cli/tests/plugin_cli.rs" "plugin_add_rejects_cached_plugins_without_authorizing_marketplace_snapshot" 0 0 0 0 0 0
      [ (Arg, "plugin"); (Arg, "add"); (Arg, "sample@debug"); (Exit_success, ""); (Arg, "plugin");
        (Arg, "marketplace"); (Arg, "remove"); (Arg, "debug"); (Exit_success, ""); (Arg, "plugin");
        (Arg, "add"); (Arg, "sample@debug"); (Exit_failure, "") ];
    ls "cli/tests/plugin_cli.rs" "remote_plugin_list_json_reads_only_the_installed_inventory" 0 0 0 0 0 2
      [ (Mock_path, "/backend-api/ps/plugins/list"); (Mock_status, "500");
        (Mock_path, "/backend-api/ps/plugins/installed"); (Mock_status, "200") ];
    ls "cli/tests/plugin_cli.rs" "remote_plugin_list_json_falls_back_to_catalog_for_missing_version" 0 0 0 0 0 1
      [ (Mock_path, "/backend-api/ps/plugins/installed"); (Mock_status, "200") ];
    ls "cli/tests/plugin_cli.rs" "remote_plugin_listing_replaces_local_curated_catalog" 0 0 0 0 0 6
      [ (Mock_path, "/backend-api/ps/plugins/installed"); (Mock_status, "200") ];
    ls "cli/tests/plugin_cli.rs" "remote_plugin_listing_preserves_local_curated_only_when_fetch_fails" 0 0 0 0 1 3
      [ (Mock_path, "/backend-api/ps/plugins/list");
        (Mock_path, "/backend-api/ps/plugins/installed"); (Mock_status, "200") ];
    ls "cli/tests/plugin_cli.rs" "remote_plugin_add_list_and_remove" 0 0 0 0 0 6
      [ (Mock_path, "/backend-api/ps/plugins/installed"); (Mock_status, "200");
        (Mock_status, "200"); (Mock_path, "/bundle.tar.gz"); (Mock_status, "200");
        (Mock_method, "POST"); (Mock_status, "200"); (Mock_method, "POST"); (Mock_status, "200");
        (Mock_path, "/backend-api/ps/plugins/list"); (Mock_status, "200") ];
    ls "cli/tests/plugin_cli.rs" "remote_plugin_add_refreshes_cached_catalog_on_name_miss" 0 0 0 0 0 2
      [ (Mock_method, "GET"); (Mock_path, "/backend-api/ps/plugins/list"); (Mock_status, "200");
        (Mock_path, "/backend-api/ps/plugins/installed"); (Mock_status, "200");
        (Mock_status, "200"); (Mock_path, "/bundle.tar.gz"); (Mock_status, "200");
        (Mock_method, "POST"); (Mock_status, "200") ];
    ls "cli/tests/plugin_cli.rs" "remote_plugin_add_limits_catalog_refresh_without_mutation" 0 0 0 0 1 1
      [ (Mock_path, "/backend-api/ps/plugins/list");
        (Mock_path, "/backend-api/ps/plugins/installed"); (Mock_status, "200");
        (Exit_success, "") ];
    ls "cli/tests/plugin_cli.rs" "remote_plugin_install_checks_policy_and_bundle_before_mutation" 0 0 0 0 0 0
      [ (Mock_path, "/backend-api/ps/plugins/installed"); (Mock_status, "200");
        (Mock_status, "200"); (Mock_path, "/bundle.tar.gz"); (Mock_status, "200");
        (Exit_success, "") ];
    ls "cli/tests/plugin_cli.rs" "remote_plugin_listing_uses_collection_when_remote_catalog_is_disabled" 0 0 0 0 0 4
      [ (Mock_path, "/backend-api/ps/plugins/installed"); (Mock_status, "200");
        (Exit_success, "") ];
    (* cli/tests/queue.rs *)
    ls "cli/tests/queue.rs" "queue_submits_message_to_remote_app_server" 0 0 0 0 0 0
      [ (Exit_success, "") ];
    ls "cli/tests/queue.rs" "queue_succeeds_when_another_server_owns_the_thread" 0 0 0 0 0 0
      [ (Exit_success, "") ];
    ls "cli/tests/queue.rs" "queue_does_not_fallback_from_unsupported_explicit_remote" 0 0 0 0 0 0
      [ (Exit_success, "") ];
    ls "cli/tests/queue.rs" "queue_rejects_empty_message" 0 0 0 0 0 0
      [ (Arg, "queue"); (Arg, "--thread"); (Arg, "--message"); (Arg, ""); (Exit_success, "") ];
    ls "cli/tests/queue.rs" "queue_rejects_unsupported_options" 0 0 0 1 0 0
      [ (Env_set, "CODEX_HOME"); (Arg, "--thread"); (Arg, "--message"); (Arg, "do the thing");
        (Exit_success, "") ];
    ls "cli/tests/queue.rs" "exec_keeps_saved_approval_settings_for_local_and_remote" 0 0 0 1 0 0
      [ (Env_set, "CODEX_HOME"); (Arg, "exec"); (Arg, "--skip-git-repo-check"); (Arg, "--json");
        (Arg, "test approval"); (Exit_success, "") ];
    ls "cli/tests/queue.rs" "remote_session_commands_with_workload_identity_use_server_auth" 4 0 0 2 0 0
      [ (Duration, "secs:30"); (Env_set, "CODEX_HOME"); (Env_remove, "CODEX_QUEUE_SERVER_API_KEY");
        (Arg, "queue"); (Arg, "--resume"); (Arg, "--remote"); (Arg, "unix://"); (Arg, "--thread");
        (Arg, "--message"); (Exit_success, ""); (Duration, "secs:30");
        (Env_remove, "CODEX_QUEUE_SERVER_API_KEY"); (Exit_success, ""); (Env_set, "CODEX_HOME");
        (Env_remove, "CODEX_QUEUE_SERVER_API_KEY"); (Arg, "--remote"); (Duration, "secs:30");
        (Arg, "delete"); (Exit_success, ""); (Duration, "secs:30"); (Exit_success, "");
        (Arg, "queue"); (Arg, "--resume"); (Arg, "--thread"); (Arg, "--message");
        (Exit_success, ""); (Exit_success, ""); (Duration, "secs:30"); (Duration, "secs:30");
        (Duration, "millis:50") ];
    ls "cli/tests/queue.rs" "remote_exec_rejects_conflicting_endpoints" 0 0 0 1 0 0
      [ (Env_remove, "CODEX_TEST_REMOTE_TOKEN"); (Arg, "--remote"); (Arg, "wss://a.example:443");
        (Arg, "--remote-auth-token-env"); (Arg, "CODEX_TEST_REMOTE_TOKEN"); (Arg, "--remote");
        (Arg, "wss://b.example:443"); (Exit_success, "") ];
    ls "cli/tests/queue.rs" "tui_session_commands_reject_conflicting_remotes_before_token_lookup" 0 1 0 0 0 0
      [ (Arg, "--remote"); (Arg, "wss://a.example:443"); (Arg, "--remote-auth-token-env");
        (Arg, "--remote"); (Arg, "wss://b.example:443"); (Exit_success, "") ];
    ls "cli/tests/queue.rs" "remote_session_commands_validate_config" 0 0 0 2 0 0
      [ (Env_set, "CODEX_HOME"); (Arg, "--remote"); (Arg, "ws://127.0.0.1:1"); (Exit_success, "") ];
    ls "cli/tests/queue.rs" "queue_rejects_local_daemon_that_does_not_support_queueing" 0 0 1 0 0 0
      [ (Env_set, "CODEX_HOME"); (Env_set, "CODEX_EXEC_SERVER_NOISE_ENVIRONMENT_ID"); (Arg, "--cd");
        (Arg, "queue"); (Arg, "--thread"); (Arg, "--message"); (Arg, "do the thing");
        (Duration, "secs:5"); (Exit_success, "") ];
    ls "cli/tests/queue.rs" "queue_rejects_overrides_that_bypass_local_daemon" 0 0 0 0 0 0 [];
    ls "cli/tests/queue.rs" "queue_rejects_fallback_when_daemon_refuses_handshake" 0 0 0 0 0 0 [];
    (* cli/tests/remote_exec.rs *)
    ls "cli/tests/remote_exec.rs" "remote_exec_forwards_model_and_effort_and_preserves_omitted_settings" 0 0 0 1 0 0
      [ (Duration, "secs:30"); (Arg, "exec"); (Arg, "resume"); (Duration, "secs:30");
        (Arg, "--remote"); (Arg, "--json"); (Arg_format, "remote override case {index}");
        (Exit_success, "") ];
    ls "cli/tests/remote_exec.rs" "remote_exec_rejects_invalid_or_unrelated_overrides_before_connecting" 0 0 0 0 0 0
      [ (Env_set, "CODEX_HOME"); (Arg, "exec"); (Arg, "--remote"); (Arg, "ws://127.0.0.1:1");
        (Arg, "-c"); (Arg, "hello"); (Exit_success, "") ];
    (* cli/tests/rollout_trace.rs *)
    ls "cli/tests/rollout_trace.rs" "enabled_recording_cannot_silently_fail_to_start" 0 0 0 0 0 0
      [ (Exit_success, "") ];
    ls "cli/tests/rollout_trace.rs" "accepted_output_survives_success_and_stream_failure" 0 0 0 0 0 0
      [ (Exit_success, "") ];
    ls "cli/tests/rollout_trace.rs" "accepted_output_survives_interruption_and_shutdown" 0 0 0 0 0 0
      [ (Exit_success, "") ];
    (* cli/tests/sandbox_cloud_config.rs *)
    ls "cli/tests/sandbox_cloud_config.rs" "sandbox_fetches_and_enforces_cloud_managed_permission_profile" 0 0 0 0 0 0 [];
    ls "cli/tests/sandbox_cloud_config.rs" "sandbox_loads_cloud_provider_for_cua_style_invocation" 0 0 0 0 0 0 [];
    ls "cli/tests/sandbox_cloud_config.rs" "credential_masking_keeps_files_unchanged_without_file_opt_in" 0 0 1 0 0 0
      [ (Env_set, "GH_TOKEN"); (Env_remove, "GH_HOST"); (Arg, "/bin/sh"); (Arg, "-c"); (Arg, "sh");
        (Exit_success, "") ];
    ls "cli/tests/sandbox_cloud_config.rs" "sandbox_masks_a_credential_file_read_by_path_and_redirected_stdin" 0 0 1 0 0 0
      [ (Arg, "/bin/sh"); (Arg, "-c"); (Arg, "sh"); (Exit_success, "") ];
    ls "cli/tests/sandbox_cloud_config.rs" "conflicting_file_rules_do_not_append_a_diagnostic_to_the_credential" 0 0 0 0 0 0
      [ (Env_set, "CODEX_HOME"); (Arg, "sandbox"); (Arg, "-P"); (Arg, "build"); (Arg, "--");
        (Arg, "true"); (Exit_success, ""); (Exit_success, "") ];
    (* cli/tests/sandbox_network_proxy.rs *)
    ls "cli/tests/sandbox_network_proxy.rs" "sandbox_with_network_proxy_blocks_direct_loopback_access" 0 0 0 0 0 0
      [ (Env_set, "CODEX_HOME"); (Arg, "sandbox"); (Arg, "--permission-profile");
        (Arg, "network-test"); (Arg, "--"); (Arg, "curl"); (Arg, "--noproxy"); (Arg, "*");
        (Arg, "--silent"); (Arg, "--show-error"); (Arg, "--connect-timeout"); (Arg, "1");
        (Arg, "--max-time"); (Arg, "2") ];
    ls "cli/tests/sandbox_network_proxy.rs" "sandbox_with_network_proxy_allows_explicit_loopback_access" 0 0 0 0 0 0
      [ (Mock_method, "GET"); (Mock_path, "/"); (Mock_status, "204"); (Env_set, "CODEX_HOME");
        (Arg, "sandbox"); (Arg, "--permission-profile"); (Arg, "network-test"); (Arg, "--");
        (Arg, "curl"); (Arg, "--fail"); (Arg, "--silent"); (Arg, "--show-error");
        (Arg, "--connect-timeout"); (Arg, "2"); (Arg, "--max-time"); (Arg, "4");
        (Exit_success, "") ];
    (* cli/tests/sandbox_tty.rs *)
    ls "cli/tests/sandbox_tty.rs" "sandbox_blocks_terminal_input_injection" 0 0 0 0 0 0
      [ (Arg, "-p"); (Arg, "(version 1)(allow default)"); (Arg, "/usr/bin/true");
        (Exit_success, ""); (Exit_success, "") ];
    (* cli/tests/sandbox_uninstall.rs *)
    ls "cli/tests/sandbox_uninstall.rs" "uninstall_help_and_invalid_arguments_preserve_user_data" 0 0 0 0 0 0
      [ (Env_set, "CODEX_HOME"); (Arg, "sandbox"); (Arg, "uninstall"); (Arg, "--help");
        (Exit_success, ""); (Env_set, "CODEX_HOME"); (Arg, "sandbox"); (Arg, "uninstall");
        (Arg, "unexpected"); (Exit_failure, "") ];
    (* cli/tests/shared_sandbox_launcher.rs *)
    ls "cli/tests/shared_sandbox_launcher.rs" "terminal_resume_credentials_stay_out_of_sandbox_children" 0 0 0 0 0 0
      [ (Env_set, "CODEX_HOME"); (Env_set, "OSC7577_TOKEN"); (Env_set, "PROGRAM_RESUME_TOKEN");
        (Arg, "sandbox"); (Arg, "-P"); (Arg, ":read-only"); (Arg, "--"); (Arg, "/bin/sh");
        (Arg, "-c");
        (Arg, "test \"$RESUME_ENV_CONTROL\" = loaded && test -z \"${OSC7577_TOKEN+x}\" && test -z \"${PROGRAM_RESUME_TOKEN+x}\"");
        (Exit_success, "") ];
    ls "cli/tests/shared_sandbox_launcher.rs" "launcher_accepts_socket_backed_controller_stdio" 0 0 0 0 0 0
      [ (Duration, "secs:10") ];
    ls "cli/tests/shared_sandbox_launcher.rs" "helper_cwd_symlinks_do_not_skip_project_config" 0 0 0 0 0 0
      [ (Arg, "init"); (Arg, "--quiet"); (Exit_success, ""); (Duration, "secs:45") ];
    ls "cli/tests/shared_sandbox_launcher.rs" "helpers_cannot_write_to_each_others_roots" 0 0 0 0 0 0 [];
    ls "cli/tests/shared_sandbox_launcher.rs" "stdin_backpressure_preserves_input" 0 0 0 0 0 0 [];
    ls "cli/tests/shared_sandbox_launcher.rs" "exited_ids_can_be_reused_immediately" 0 0 0 0 0 0 [];
    ls "cli/tests/shared_sandbox_launcher.rs" "exited_helper_preserves_output_without_waiting_for_its_descendant" 0 0 0 0 0 0
      [ (Duration, "millis:300"); (Duration, "secs:10"); (Duration, "millis:10");
        (Duration, "millis:250"); (Duration, "secs:10") ];
    ls "cli/tests/shared_sandbox_launcher.rs" "invalid_request_exits_while_controller_stdin_is_open" 0 0 0 0 0 0
      [ (Duration, "secs:10"); (Exit_success, "") ];
    ls "cli/tests/shared_sandbox_launcher.rs" "controller_eof_stops_a_launcher_with_blocked_output" 0 0 0 0 0 0
      [ (Duration, "millis:300"); (Duration, "secs:10"); (Duration, "millis:10");
        (Duration, "secs:10"); (Duration, "millis:300") ];
    (* cli/tests/statsig_startup.rs *)
    ls "cli/tests/statsig_startup.rs" "harness_startup_requests_statsig_evaluations" 0 1 0 0 0 0
      [ (Mock_status, "200"); (Mock_method, "POST");
        (Mock_path, "/cloud/environment/fixture/register"); (Mock_status, "200");
        (Env_set, "CODEX_INTERNAL_APP_SERVER_REMOTE_CONTROL_DISABLED"); (Mock_method, "POST");
        (Mock_method, "POST"); (Mock_path, "/agent/register");
        (Mock_path, "/backend-api/codex/models"); (Mock_status, "200"); (Mock_status, "400");
        (Env_set, "CODEX_HOME"); (Env_set, "TERM"); (Duration, "secs:30"); (Duration, "millis:10");
        (Duration, "secs:15"); (Duration, "secs:15"); (Duration, "secs:15") ];
    (* cli/tests/update.rs *)
    ls "cli/tests/update.rs" "update_does_not_start_interactive_prompt" 0 0 0 0 0 0
      [ (Arg, "update"); (Exit_failure, "") ];
    (* cli/tests/worktree.rs *)
    ls "cli/tests/worktree.rs" "terminal_queries_reply_once_across_every_split" 0 0 0 0 0 0 [];
    ls "cli/tests/worktree.rs" "interactive_worktree_start_and_fork_bind_owner_before_turn" 0 0 0 0 0 0 [];
    ls "cli/tests/worktree.rs" "daemon_worktree_start_and_fork_bind_owner_before_turn" 0 0 0 0 0 0 [];
    (* exec/tests/event_processor_with_json_output.rs *)
    ls "exec/tests/event_processor_with_json_output.rs" "json_reports_tool_attempts_without_thread_items" 0 0 0 0 0 0
      [ (Arg, "--skip-git-repo-check"); (Arg, "--ephemeral"); (Arg, "--json"); (Arg, "run");
        (Exit_success, "") ];
    ls "exec/tests/event_processor_with_json_output.rs" "map_todo_items_preserves_text_and_completion_state" 0 0 0 0 0 0 [];
    ls "exec/tests/event_processor_with_json_output.rs" "session_configured_produces_thread_started_event" 0 0 0 0 0 0 [];
    ls "exec/tests/event_processor_with_json_output.rs" "turn_started_emits_turn_started_event" 0 0 0 0 0 0 [];
    ls "exec/tests/event_processor_with_json_output.rs" "command_execution_started_and_completed_translate_to_thread_events" 0 0 0 0 0 0 [];
    ls "exec/tests/event_processor_with_json_output.rs" "empty_reasoning_items_are_ignored" 0 0 0 0 0 0 [];
    ls "exec/tests/event_processor_with_json_output.rs" "unsupported_items_do_not_consume_synthetic_ids" 0 0 0 0 0 0 [];
    ls "exec/tests/event_processor_with_json_output.rs" "reasoning_items_emit_summary_not_raw_content" 0 0 0 0 0 0 [];
    ls "exec/tests/event_processor_with_json_output.rs" "web_search_completion_preserves_query_and_action" 0 0 0 0 0 0 [];
    ls "exec/tests/event_processor_with_json_output.rs" "web_search_page_actions_and_results_survive_json_output" 0 0 0 0 0 0 [];
    ls "exec/tests/event_processor_with_json_output.rs" "web_search_start_and_completion_reuse_item_id" 0 0 0 0 0 0 [];
    ls "exec/tests/event_processor_with_json_output.rs" "mcp_tool_call_begin_and_end_emit_item_events" 0 0 0 0 0 0 [];
    ls "exec/tests/event_processor_with_json_output.rs" "mcp_tool_call_failure_sets_failed_status" 0 0 0 0 0 0 [];
    ls "exec/tests/event_processor_with_json_output.rs" "mcp_tool_call_defaults_arguments_and_preserves_structured_content" 0 0 0 0 0 0 [];
    ls "exec/tests/event_processor_with_json_output.rs" "collab_spawn_begin_and_end_emit_item_events" 0 0 0 0 0 0 [];
    ls "exec/tests/event_processor_with_json_output.rs" "file_change_completion_maps_change_kinds" 0 0 0 0 0 0 [];
    ls "exec/tests/event_processor_with_json_output.rs" "file_change_declined_maps_to_failed_status" 0 0 0 0 0 0 [];
    ls "exec/tests/event_processor_with_json_output.rs" "agent_message_item_preserves_phase_and_updates_final_message" 0 0 0 0 0 0 [];
    ls "exec/tests/event_processor_with_json_output.rs" "agent_message_item_started_is_ignored" 0 0 0 0 0 0 [];
    ls "exec/tests/event_processor_with_json_output.rs" "reasoning_item_completed_uses_synthetic_id" 0 0 0 0 0 0 [];
    ls "exec/tests/event_processor_with_json_output.rs" "warning_event_produces_error_item" 0 0 0 0 0 0 [];
    ls "exec/tests/event_processor_with_json_output.rs" "plan_update_emits_started_then_updated_then_completed" 0 0 0 0 0 0 [];
    ls "exec/tests/event_processor_with_json_output.rs" "plan_update_after_completion_starts_new_todo_list_with_new_id" 0 0 0 0 0 0 [];
    ls "exec/tests/event_processor_with_json_output.rs" "token_usage_update_is_emitted_on_turn_completion" 0 0 0 0 0 0 [];
    ls "exec/tests/event_processor_with_json_output.rs" "turn_completion_recovers_final_message_from_turn_items" 0 0 0 0 0 0 [];
    ls "exec/tests/event_processor_with_json_output.rs" "turn_completion_reconciles_started_items_from_turn_items" 0 0 0 0 0 0 [];
    ls "exec/tests/event_processor_with_json_output.rs" "turn_completion_overwrites_stale_final_message_from_turn_items" 0 0 0 0 0 0 [];
    ls "exec/tests/event_processor_with_json_output.rs" "turn_completion_preserves_streamed_final_message_without_repeating_it" 0 0 0 0 0 0 [];
    ls "exec/tests/event_processor_with_json_output.rs" "failed_turn_clears_stale_final_message" 0 0 0 0 0 0 [];
    ls "exec/tests/event_processor_with_json_output.rs" "turn_completion_falls_back_to_final_plan_text" 0 0 0 0 0 0 [];
    ls "exec/tests/event_processor_with_json_output.rs" "turn_failure_prefers_structured_error_message" 0 0 0 0 0 0 [];
    ls "exec/tests/event_processor_with_json_output.rs" "model_reroute_surfaces_as_error_item" 0 0 0 0 0 0 [];
    (* exec/tests/suite/add_dir.rs *)
    ls "exec/tests/suite/add_dir.rs" "accepts_add_dir_flag" 0 0 2 0 0 0
      [ (Arg, "--skip-git-repo-check"); (Arg, "--sandbox"); (Arg, "workspace-write");
        (Arg, "--add-dir"); (Arg, "--add-dir"); (Arg, "test with additional directories") ];
    ls "exec/tests/suite/add_dir.rs" "accepts_multiple_add_dir_flags" 0 0 3 0 0 0
      [ (Arg, "--skip-git-repo-check"); (Arg, "--sandbox"); (Arg, "workspace-write");
        (Arg, "--add-dir"); (Arg, "--add-dir"); (Arg, "--add-dir");
        (Arg, "test with three directories") ];
    (* exec/tests/suite/agents_md.rs *)
    ls "exec/tests/suite/agents_md.rs" "exec_includes_workspace_agents_md_in_request" 0 0 0 0 0 0
      [ (Arg, "--skip-git-repo-check"); (Arg, "tell me something"); (Exit_success, "") ];
    ls "exec/tests/suite/agents_md.rs" "exec_prefers_workspace_agents_override_md" 0 0 0 0 0 0
      [ (Arg, "--skip-git-repo-check"); (Arg, "tell me something"); (Exit_success, "") ];
    (* exec/tests/suite/apply_patch.rs *)
    ls "exec/tests/suite/apply_patch.rs" "test_standalone_exec_cli_can_use_apply_patch" 0 0 1 0 0 0
      [ (Arg, "*** Begin Patch\n*** Update File: source.txt\n@@\n-original content\n+modified by apply_patch\n*** End Patch");
        (Exit_success, "") ];
    ls "exec/tests/suite/apply_patch.rs" "test_apply_patch_tool" 0 0 0 0 0 0
      [ (Arg, "--skip-git-repo-check"); (Arg, "-s"); (Arg, "danger-full-access"); (Arg, "foo");
        (Exit_success, "") ];
    ls "exec/tests/suite/apply_patch.rs" "human_output_prints_unchanged_turn_diff_once" 0 0 0 0 0 0
      [ (Arg, "init"); (Arg, "--quiet"); (Exit_success, ""); (Arg, "add"); (Arg, "probe.txt");
        (Exit_success, ""); (Arg, "-c"); (Arg, "user.name=Reproducer"); (Arg, "-c");
        (Arg, "user.email=reproducer@example.invalid"); (Arg, "commit"); (Arg, "--quiet");
        (Arg, "-m"); (Arg, "baseline"); (Exit_success, ""); (Arg, "--ephemeral"); (Arg, "--color");
        (Arg, "never"); (Arg, "-s"); (Arg, "danger-full-access"); (Arg, "-c");
        (Arg, "features.hooks=false"); (Arg, "-c"); (Arg, "features.shell_snapshot=false");
        (Arg, "-c"); (Arg, "features.shell_snapshot_v2=false");
        (Arg, "Replace value=1 with value=2 once, print DIAG_CMD_OK, then finish with DIAG_DONE.");
        (Exit_success, "") ];
    ls "exec/tests/suite/apply_patch.rs" "nested_apply_patch_alias_works_with_restricted_reads" 0 0 0 0 0 0
      [ (Env_set, "HOME"); (Env_remove, "CODEX_API_KEY"); (Env_remove, "OPENAI_API_KEY");
        (Arg, "--skip-git-repo-check"); (Arg, "-c"); (Arg, "default_permissions=\"aliases\"");
        (Arg, "-c"); (Arg, "approvals_reviewer=\"user\""); (Arg, "-c");
        (Arg, "model_provider=\"test\""); (Arg, "-c");
        (Arg_format, "model_providers.test={{name=\"test\",base_url={:?},wire_api=\"responses\",requires_openai_auth=false,supports_websockets=false}}");
        (Arg, "run the patch script"); (Exit_success, "") ];
    ls "exec/tests/suite/apply_patch.rs" "test_apply_patch_freeform_tool" 0 0 0 0 0 0
      [ (Arg, "--skip-git-repo-check"); (Arg, "-s"); (Arg, "danger-full-access"); (Arg, "foo");
        (Exit_success, "") ];
    ls "exec/tests/suite/apply_patch.rs" "shutdown_flushes_completed_turn_and_file_diff" 0 0 0 0 0 0
      [ (Arg, "init"); (Arg, "--quiet"); (Exit_success, ""); (Arg, "remote"); (Arg, "add");
        (Arg, "origin"); (Arg, "https://github.com/test-org/turn-profile-test.git");
        (Exit_success, ""); (Mock_method, "POST"); (Duration, "millis:750"); (Mock_status, "200");
        (Env_remove, "CODEX_API_KEY"); (Env_remove, "CODEX_ANALYTICS_EVENTS_CAPTURE_FILE");
        (Arg, "--skip-git-repo-check"); (Arg, "-s"); (Arg, "danger-full-access"); (Arg, "-c");
        (Arg, "model_provider=\"test\""); (Arg, "-c");
        (Arg_format, "model_providers.test={{name=\"test\",base_url={:?},wire_api=\"responses\",requires_openai_auth=false,supports_websockets=false}}");
        (Arg, "-c"); (Arg, "analytics.enabled=true"); (Arg, "-c");
        (Arg_format, "chatgpt_base_url={}"); (Arg, "write the file"); (Exit_success, "") ];
    (* exec/tests/suite/approval_policy.rs *)
    ls "exec/tests/suite/approval_policy.rs" "exec_resume_last_without_a_thread_uses_fresh_exec_policy" 0 0 0 0 0 0 [];
    ls "exec/tests/suite/approval_policy.rs" "exec_warns_about_human_approval_for_granular_policy" 0 0 0 0 0 0 [];
    ls "exec/tests/suite/approval_policy.rs" "exec_preserves_on_request_for_auto_review_config" 0 0 0 0 0 0 [];
    ls "exec/tests/suite/approval_policy.rs" "exec_approve_for_me_flag_sets_approval_mode_and_sandbox" 0 0 0 0 0 0 [];
    ls "exec/tests/suite/approval_policy.rs" "exec_bypass_preserves_never_for_auto_review_config" 0 0 0 0 0 0 [];
    ls "exec/tests/suite/approval_policy.rs" "exec_review_keeps_parent_approval_policy_and_disables_delegate_approvals" 0 0 0 0 0 0 [];
    (* exec/tests/suite/auth_env.rs *)
    ls "exec/tests/suite/auth_env.rs" "exec_requires_a_login_for_inference_but_not_for_a_promptless_fork" 0 1 0 1 0 0
      [ (Env_remove, "CODEX_API_KEY"); (Env_remove, "CODEX_ACCESS_TOKEN");
        (Env_remove, "OPENAI_API_KEY"); (Arg, "--skip-git-repo-check");
        (Arg, "--ignore-user-config"); (Arg, "--json") ];
    ls "exec/tests/suite/auth_env.rs" "exec_uses_codex_api_key_env_var" 0 0 1 0 0 0
      [ (Arg, "--skip-git-repo-check"); (Arg, "-C"); (Arg, "echo testing codex api key");
        (Exit_success, "") ];
    ls "exec/tests/suite/auth_env.rs" "exec_api_key_cannot_discard_stored_workspace_network_policy" 0 0 0 0 0 0
      [ (Mock_method, "GET"); (Mock_path, "/backend-api/wham/config/bundle"); (Mock_status, "200");
        (Arg, "--skip-git-repo-check"); (Arg, "echo testing workspace network policy");
        (Exit_failure, "") ];
    ls "exec/tests/suite/auth_env.rs" "exec_bootstrap_rejects_redirected_oauth_and_cloud_policy" 1 0 0 0 0 0
      [ (Mock_method, "POST"); (Mock_path, "/oauth/token"); (Mock_status, "307");
        (Mock_method, "POST"); (Mock_path, "/stolen"); (Mock_status, "200"); (Mock_status, "200");
        (Mock_method, "GET"); (Mock_path, "/policy"); (Mock_status, "200"); (Mock_status, "308");
        (Mock_method, "GET"); (Mock_path, "/backend-api/wham/config/bundle");
        (Arg, "--skip-git-repo-check"); (Arg, "exercise embedded discovery"); (Exit_success, "") ];
    (* exec/tests/suite/completion_backfill_tests.rs *)
    ls "exec/tests/suite/completion_backfill_tests.rs" "ignores_unrelated_turn_completion_before_backfilling_primary_turn" 0 0 2 0 0 0
      [ (Env_set, "RUST_LOG"); (Arg, "--skip-git-repo-check"); (Arg, "--json"); (Arg, "-c");
        (Arg, "-c"); (Arg, "model_provider=\"mock_provider\""); (Arg, "-c");
        (Arg, "features.multi_agent=true"); (Arg, "-c"); (Arg, "features.multi_agent_v2=true");
        (Arg, "-c"); (Arg, "features.enable_request_compression=false"); (Exit_success, "") ];
    ls "exec/tests/suite/completion_backfill_tests.rs" "failed_review_target_ends_turn_with_git_error" 0 0 0 0 0 0
      [ (Env_set, "GIT_DIR"); (Arg, "-c"); (Arg, "features.api_key_model_discovery=false");
        (Arg, "--skip-git-repo-check"); (Arg, "--json"); (Arg, "review"); (Arg, "--base");
        (Arg, "main"); (Duration, "secs:30") ];
    ls "exec/tests/suite/completion_backfill_tests.rs" "failed_fork_recovers_only_its_own_turn" 0 0 1 0 0 0
      [ (Arg, "--skip-git-repo-check"); (Arg, "--json"); (Arg, "--output-last-message");
        (Arg, "Produce a long turn"); (Exit_success, ""); (Mock_status, "400");
        (Env_set, "RUST_LOG"); (Arg, "--skip-git-repo-check"); (Arg, "--json"); (Arg, "fork");
        (Arg, "Fail") ];
    ls "exec/tests/suite/completion_backfill_tests.rs" "follows_active_goal_until_final_answer" 0 0 0 0 0 0
      [ (Duration, "secs:60"); (Arg, "--skip-git-repo-check"); (Arg, "--json"); (Arg, "-o");
        (Arg, "answer"); (Arg, "-c"); (Arg, "features.goals=true");
        (Arg, "Create a goal and finish it in two turns."); (Exit_success, "") ];
    (* exec/tests/suite/cyber_access_program_tests.rs *)
    ls "exec/tests/suite/cyber_access_program_tests.rs" "cyber_access_program_is_selected_per_turn" 0 0 1 0 0 0
      [ (Arg, "--skip-git-repo-check"); (Arg, "--json"); (Arg, "--cyber-access-program");
        (Arg, "daybreak_blue"); (Arg, "Respond only OK."); (Exit_success, "");
        (Arg, "--skip-git-repo-check"); (Arg, "--cyber-access-program"); (Exit_success, "") ];
    ls "exec/tests/suite/cyber_access_program_tests.rs" "cyber_access_program_requires_a_supported_turn" 0 0 0 1 0 0
      [ (Arg, "--cyber-access-program"); (Arg, "daybreak_blue"); (Exit_failure, "") ];
    (* exec/tests/suite/daybreak.rs *)
    ls "exec/tests/suite/daybreak.rs" "exec_resolves_daybreak_for_api_keys_and_allows_an_off_override" 0 0 0 1 0 0
      [ (Env_remove, "CODEX_ACCESS_TOKEN"); (Arg, "--skip-git-repo-check"); (Arg, "hello");
        (Exit_success, ""); (Env_remove, "CODEX_ACCESS_TOKEN"); (Arg, "--skip-git-repo-check");
        (Arg, "-c"); (Arg, "features.api_key_cyber_access_programs=false"); (Arg, "hello");
        (Exit_failure, "") ];
    ls "exec/tests/suite/daybreak.rs" "exec_rejects_daybreak_for_non_openai_provider" 0 0 0 0 0 0
      [ (Env_remove, "CODEX_ACCESS_TOKEN"); (Arg, "--oss"); (Arg, "--local-provider");
        (Arg, "ollama"); (Arg, "--skip-git-repo-check"); (Arg, "hello"); (Exit_failure, "") ];
    ls "exec/tests/suite/daybreak.rs" "exec_custom_provider_daybreak_uses_capability" 0 0 0 0 0 0
      [ (Env_remove, "CODEX_ACCESS_TOKEN"); (Arg, "--skip-git-repo-check"); (Arg, "-c");
        (Arg_format, "daybreak={enabled}"); (Arg, "hello"); (Exit_failure, "");
        (Exit_success, "") ];
    ls "exec/tests/suite/daybreak.rs" "exec_command_auth_selects_daybreak_without_openai_sign_in" 0 0 0 1 0 0
      [ (Env_remove, "CODEX_API_KEY"); (Env_remove, "OPENAI_API_KEY");
        (Env_remove, "CODEX_ACCESS_TOKEN"); (Arg, "--skip-git-repo-check"); (Arg, "--json");
        (Arg, "resume"); (Arg, "continue"); (Exit_success, "") ];
    ls "exec/tests/suite/daybreak.rs" "exec_resumes_and_forks_the_saved_daybreak_choice" 0 0 0 1 0 0
      [ (Env_remove, "CODEX_ACCESS_TOKEN"); (Env_remove, "CODEX_API_KEY");
        (Env_remove, "OPENAI_API_KEY"); (Arg, "--skip-git-repo-check"); (Arg, "--json");
        (Arg, "hello"); (Env_remove, "CODEX_ACCESS_TOKEN"); (Env_remove, "CODEX_API_KEY");
        (Env_remove, "OPENAI_API_KEY"); (Arg, "--skip-git-repo-check"); (Exit_success, "") ];
    ls "exec/tests/suite/daybreak.rs" "exec_explicit_cyber_program_overrides_daybreak_for_one_turn" 0 0 0 0 0 0
      [ (Env_remove, "CODEX_ACCESS_TOKEN"); (Env_remove, "CODEX_API_KEY");
        (Env_remove, "OPENAI_API_KEY"); (Arg, "--skip-git-repo-check"); (Arg, "--json");
        (Arg, "-c"); (Arg, "features.cli_daybreak=false"); (Arg, "--cyber-access-program");
        (Arg, "daybreak_red"); (Arg, "hello"); (Env_remove, "CODEX_ACCESS_TOKEN");
        (Env_remove, "CODEX_API_KEY"); (Env_remove, "OPENAI_API_KEY");
        (Arg, "--skip-git-repo-check"); (Arg, "resume"); (Arg, "continue"); (Exit_success, "") ];
    ls "exec/tests/suite/daybreak.rs" "exec_resume_override_does_not_change_a_standard_thread" 0 0 0 1 0 0
      [ (Env_remove, "CODEX_ACCESS_TOKEN"); (Env_remove, "CODEX_API_KEY");
        (Env_remove, "OPENAI_API_KEY"); (Arg, "--skip-git-repo-check"); (Arg, "--json");
        (Arg, "-c"); (Arg, "features.cli_daybreak=false"); (Arg, "-c"); (Arg, "daybreak=false");
        (Arg, "hello"); (Env_remove, "CODEX_ACCESS_TOKEN"); (Env_remove, "CODEX_API_KEY");
        (Env_remove, "OPENAI_API_KEY"); (Arg, "--skip-git-repo-check"); (Exit_success, "") ];
    (* exec/tests/suite/ephemeral.rs *)
    ls "exec/tests/suite/ephemeral.rs" "persists_rollout_file_by_default" 0 0 0 0 0 0
      [ (Arg, "--skip-git-repo-check"); (Arg, "default persistence behavior") ];
    ls "exec/tests/suite/ephemeral.rs" "does_not_persist_rollout_file_in_ephemeral_mode" 0 0 0 0 0 0
      [ (Arg, "--skip-git-repo-check"); (Arg, "--ephemeral"); (Arg, "ephemeral behavior") ];
    (* exec/tests/suite/hooks.rs *)
    ls "exec/tests/suite/hooks.rs" "exec_hook_trust_bypass_runs_session_start_and_end_hooks" 0 0 0 0 0 0
      [ (Arg, "--skip-git-repo-check"); (Arg, "--dangerously-bypass-hook-trust");
        (Arg, "run the session hooks"); (Exit_success, "") ];
    (* exec/tests/suite/mcp_required_exit.rs *)
    ls "exec/tests/suite/mcp_required_exit.rs" "optional_http_mcp_failure_is_reported_once_without_endpoint_credentials" 0 0 0 0 0 0
      [ (Mock_method, "POST"); (Mock_path, "/mcp"); (Mock_status, "200"); (Mock_method, "POST");
        (Mock_path, "/mcp"); (Mock_status, "307"); (Mock_method, "POST"); (Mock_path, "/status");
        (Mock_status, "503"); (Env_remove, "RUST_LOG"); (Arg, "--ephemeral");
        (Arg, "--skip-git-repo-check"); (Arg, "hello"); (Exit_success, "") ];
    ls "exec/tests/suite/mcp_required_exit.rs" "failed_discovery_reports_the_initialize_status_once" 0 0 0 0 0 0
      [ (Mock_method, "POST"); (Mock_status, "503"); (Mock_method, "POST"); (Mock_status, "404");
        (Env_remove, "RUST_LOG"); (Arg, "--ephemeral"); (Arg, "--skip-git-repo-check");
        (Arg, "hello"); (Exit_success, "") ];
    ls "exec/tests/suite/mcp_required_exit.rs" "optional_http_mcp_pending_at_grace_is_reported" 0 0 0 0 0 0
      [ (Env_remove, "RUST_LOG"); (Arg, "--ephemeral"); (Arg, "--skip-git-repo-check");
        (Arg, "hello"); (Exit_success, "") ];
    ls "exec/tests/suite/mcp_required_exit.rs" "explicit_rust_log_preserves_http_mcp_worker_diagnostics" 0 0 0 0 0 0
      [ (Env_set, "RUST_LOG"); (Arg, "--ephemeral"); (Arg, "--skip-git-repo-check"); (Arg, "hello");
        (Exit_success, "") ];
    ls "exec/tests/suite/mcp_required_exit.rs" "exits_non_zero_when_required_mcp_server_fails_to_initialize" 0 0 1 1 0 0
      [ (Arg, "--cd"); (Arg, "--ephemeral"); (Arg, "--experimental-json"); (Arg, "hello");
        (Exit_success, ""); (Exit_failure, ""); (Exit_failure, "") ];
    (* exec/tests/suite/memories.rs *)
    ls "exec/tests/suite/memories.rs" "memory_preference_overrides_the_profile_for_one_prompt" 0 0 1 1 0 0
      [ (Arg, "--skip-git-repo-check"); (Arg, "--profile"); (Exit_success, "") ];
    (* exec/tests/suite/originator.rs *)
    ls "exec/tests/suite/originator.rs" "send_codex_exec_originator" 0 1 0 0 0 0
      [ (Arg, "--skip-git-repo-check"); (Arg, "tell me something") ];
    ls "exec/tests/suite/originator.rs" "supports_originator_override" 0 0 0 0 0 0
      [ (Env_set, "CODEX_INTERNAL_ORIGINATOR_OVERRIDE"); (Arg, "--skip-git-repo-check");
        (Arg, "tell me something") ];
    (* exec/tests/suite/output_last_message.rs *)
    ls "exec/tests/suite/output_last_message.rs" "human_output_to_redirected_stdout_prints_one_answer" 0 0 0 1 0 0
      [ (Arg, "--skip-git-repo-check"); (Arg, "-o"); (Arg, "reply"); (Exit_success, "") ];
    ls "exec/tests/suite/output_last_message.rs" "sandbox_link_cannot_redirect_this_or_the_next_invocation" 0 0 1 1 0 0
      [ (Arg, "--skip-git-repo-check"); (Arg, "--output-last-message"); (Arg, "--sandbox");
        (Arg, "workspace-write"); (Arg, "-c"); (Arg, "approval_policy='never'"); (Arg, "-c");
        (Arg, "sandbox_workspace_write.exclude_slash_tmp=true"); (Arg, "-c");
        (Arg, "sandbox_workspace_write.exclude_tmpdir_env_var=true"); (Arg, "write a response");
        (Exit_failure, ""); (Arg, "write another response"); (Exit_failure, "") ];
    ls "exec/tests/suite/output_last_message.rs" "sigterm_interrupts_a_blocked_last_message_pipe" 0 0 0 1 0 0
      [ (Env_set, "RUST_LOG"); (Arg, "--skip-git-repo-check"); (Arg, "--json"); (Arg, "-o");
        (Arg, "/dev/stderr"); (Arg, "reply"); (Arg, "-TERM"); (Exit_success, "");
        (Duration, "secs:10") ];
    (* exec/tests/suite/output_schema.rs *)
    ls "exec/tests/suite/output_schema.rs" "exec_review_rejects_output_schema" 0 0 0 0 0 0
      [ (Arg, "review"); (Arg, "--commit"); (Arg, "HEAD"); (Arg, "--output-schema");
        (Arg, "missing.json"); (Exit_failure, ""); (Arg, "--output-schema"); (Arg, "missing.json");
        (Arg, "review"); (Arg, "--commit"); (Arg, "HEAD"); (Exit_failure, "") ];
    ls "exec/tests/suite/output_schema.rs" "exec_includes_output_schema_in_request" 0 0 2 0 0 0
      [ (Arg, "--skip-git-repo-check"); (Arg, "-C"); (Arg, "--output-schema"); (Arg, "-m");
        (Arg, "gpt-5.1"); (Arg, "tell me a joke"); (Exit_success, "") ];
    (* exec/tests/suite/prompt_stdin.rs *)
    ls "exec/tests/suite/prompt_stdin.rs" "exec_appends_piped_stdin_to_prompt_argument" 0 0 1 0 0 0
      [ (Arg, "--skip-git-repo-check"); (Arg, "-C"); (Arg, "-m"); (Arg, "gpt-5.1");
        (Arg, "Summarize this concisely"); (Exit_success, "") ];
    ls "exec/tests/suite/prompt_stdin.rs" "exec_ignores_empty_piped_stdin_when_prompt_argument_is_present" 0 0 1 0 0 0
      [ (Arg, "--skip-git-repo-check"); (Arg, "-C"); (Arg, "-m"); (Arg, "gpt-5.1");
        (Arg, "Summarize this concisely"); (Exit_success, "") ];
    ls "exec/tests/suite/prompt_stdin.rs" "exec_dash_prompt_reads_stdin_as_the_prompt" 0 0 1 0 0 0
      [ (Arg, "--skip-git-repo-check"); (Arg, "-C"); (Arg, "-m"); (Arg, "gpt-5.1"); (Arg, "-");
        (Exit_success, "") ];
    ls "exec/tests/suite/prompt_stdin.rs" "exec_without_prompt_argument_reads_piped_stdin_as_the_prompt" 0 0 1 0 0 0
      [ (Arg, "--skip-git-repo-check"); (Arg, "-C"); (Arg, "-m"); (Arg, "gpt-5.1");
        (Exit_success, "") ];
    ls "exec/tests/suite/prompt_stdin.rs" "exec_without_prompt_argument_rejects_empty_piped_stdin" 0 0 1 0 0 0
      [ (Arg, "--skip-git-repo-check"); (Arg, "-C") ];
    ls "exec/tests/suite/prompt_stdin.rs" "exec_dash_prompt_rejects_empty_piped_stdin" 0 0 1 0 0 0
      [ (Arg, "--skip-git-repo-check"); (Arg, "-C"); (Arg, "-") ];
    (* exec/tests/suite/resume.rs *)
    ls "exec/tests/suite/resume.rs" "exec_falls_back_to_legacy_history_when_thread_store_cannot_paginate" 0 0 0 0 0 0
      [ (Arg, "--skip-git-repo-check"); (Arg, "-c");
        (Arg_format, "experimental_thread_store={{type=\"in_memory\",id=\"{store_id}\"}}");
        (Arg, "continue without paginated history"); (Exit_success, "") ];
    ls "exec/tests/suite/resume.rs" "exec_resume_last_appends_to_existing_file" 0 0 2 0 0 0
      [ (Arg, "--skip-git-repo-check"); (Arg, "-c"); (Arg, "model_reasoning_effort='low'");
        (Exit_success, ""); (Env_set, "RUST_LOG"); (Arg, "--skip-git-repo-check"); (Arg, "-c");
        (Arg, "model_reasoning_effort='high'"); (Arg, "resume"); (Arg, "--last");
        (Exit_success, "") ];
    ls "exec/tests/suite/resume.rs" "exec_resume_last_repairs_rollout_missing_from_state_db" 0 0 0 0 0 0
      [ (Arg, "--skip-git-repo-check"); (Arg_format, "echo {marker}"); (Exit_success, "");
        (Arg, "--skip-git-repo-check"); (Arg, "resume"); (Arg, "--last");
        (Arg_format, "echo {resumed_marker}"); (Exit_success, "") ];
    ls "exec/tests/suite/resume.rs" "exec_resume_last_trusts_usable_state_db_candidate" 0 0 0 0 0 0
      [ (Arg, "--skip-git-repo-check"); (Arg_format, "echo {older_marker}"); (Exit_success, "");
        (Arg, "--skip-git-repo-check"); (Arg_format, "echo {newer_marker}"); (Exit_success, "");
        (Arg, "--skip-git-repo-check"); (Arg, "resume"); (Arg, "--last");
        (Arg_format, "echo {resumed_marker}"); (Exit_success, "") ];
    ls "exec/tests/suite/resume.rs" "exec_resume_last_skips_mismatched_state_db_candidate" 0 0 0 0 0 0
      [ (Arg, "--skip-git-repo-check"); (Arg_format, "echo {older_marker}"); (Exit_success, "");
        (Arg, "--skip-git-repo-check"); (Arg_format, "echo {newer_marker}"); (Exit_success, "");
        (Arg, "--skip-git-repo-check"); (Arg, "resume"); (Arg, "--last");
        (Arg_format, "echo {resumed_marker}"); (Exit_success, "") ];
    ls "exec/tests/suite/resume.rs" "exec_resume_last_accepts_prompt_after_flag_in_json_mode" 0 0 2 0 0 0
      [ (Arg, "--skip-git-repo-check"); (Exit_success, ""); (Arg, "--skip-git-repo-check");
        (Arg, "--json"); (Arg, "resume"); (Arg, "--last"); (Exit_success, "") ];
    ls "exec/tests/suite/resume.rs" "exec_resume_last_respects_cwd_filter_and_all_flag" 0 0 11 0 0 0
      [ (Arg, "--skip-git-repo-check"); (Arg, "-C"); (Exit_success, "");
        (Arg, "--skip-git-repo-check"); (Arg, "-C"); (Exit_success, ""); (Duration, "millis:1100");
        (Arg, "--skip-git-repo-check"); (Arg, "-C"); (Arg, "resume"); (Exit_success, "");
        (Duration, "millis:1100"); (Arg, "--skip-git-repo-check"); (Arg, "-C"); (Arg, "resume");
        (Arg, "--last"); (Arg, "--all"); (Exit_success, ""); (Arg, "--skip-git-repo-check");
        (Arg, "-C"); (Arg, "resume"); (Arg, "--last"); (Exit_success, "") ];
    ls "exec/tests/suite/resume.rs" "exec_resume_accepts_global_flags_after_subcommand" 0 0 1 0 0 0
      [ (Arg, "--skip-git-repo-check"); (Arg, "--model"); (Arg, "gpt-5.5"); (Arg, "--service-tier");
        (Arg, "flex"); (Arg, "echo seed-resume-session"); (Exit_success, ""); (Arg, "resume");
        (Arg, "--last"); (Arg, "--config"); (Arg, "--json"); (Arg, "--model"); (Arg, "gpt-5.5");
        (Arg, "--effort"); (Arg, "high"); (Arg, "--verbosity"); (Arg, "high");
        (Arg, "--reasoning-summary"); (Arg, "detailed");
        (Arg, "--dangerously-bypass-approvals-and-sandbox"); (Arg, "--skip-git-repo-check");
        (Arg, "echo resume-with-global-flags-after-subcommand"); (Exit_success, "") ];
    ls "exec/tests/suite/resume.rs" "exec_resume_includes_output_schema_in_request" 0 0 1 0 0 0
      [ (Arg, "--skip-git-repo-check"); (Arg, "echo seed-resume-session"); (Exit_success, "");
        (Arg, "--skip-git-repo-check"); (Arg, "resume"); (Arg, "--last"); (Arg, "--json");
        (Arg, "--output-schema"); (Arg, "echo resume-with-schema"); (Exit_success, "") ];
    ls "exec/tests/suite/resume.rs" "exec_resume_and_fork_append_piped_stdin_to_prompt" 0 0 0 0 0 0
      [ (Arg, "--skip-git-repo-check"); (Arg, "seed thread"); (Exit_success, "");
        (Arg, "--skip-git-repo-check"); (Exit_success, "") ];
    ls "exec/tests/suite/resume.rs" "exec_resume_by_id_appends_to_existing_file" 0 0 3 0 0 0
      [ (Arg, "-c"); (Arg, "default_permissions=':read-only'"); (Arg, "--model"); (Arg, "gpt-5.5");
        (Arg, "-c"); (Arg, "model_reasoning_effort='high'"); (Arg, "--skip-git-repo-check");
        (Exit_success, ""); (Arg, "--skip-git-repo-check"); (Arg, "--color"); (Arg, "never");
        (Arg, "resume"); (Exit_success, "") ];
    ls "exec/tests/suite/resume.rs" "exec_oss_uses_the_provider_default_unless_a_model_is_requested" 0 0 0 1 0 0
      [ (Mock_path, "/v1/models"); (Mock_status, "200"); (Mock_path, "/api/tags");
        (Mock_status, "200"); (Env_set, "CODEX_OSS_BASE_URL"); (Arg, "--skip-git-repo-check");
        (Arg, "--oss"); (Arg, "--local-provider"); (Arg, "ollama"); (Exit_success, "") ];
    ls "exec/tests/suite/resume.rs" "exec_resume_enforces_read_only_on_first_shell_call" 0 0 1 0 0 0
      [ (Arg, "--skip-git-repo-check"); (Arg, "-c"); (Arg, "default_permissions=':read-only'");
        (Exit_success, ""); (Arg, "--skip-git-repo-check"); (Arg, "resume");
        (Arg, "check workspace write access"); (Exit_success, "") ];
    ls "exec/tests/suite/resume.rs" "exec_resume_adds_only_requested_roots_to_saved_workspace" 0 0 2 1 0 0
      [ (Arg, "--skip-git-repo-check"); (Arg, "-c"); (Arg, "default_permissions=':workspace'");
        (Arg, "-C"); (Exit_success, ""); (Arg, "--skip-git-repo-check"); (Arg, "resume");
        (Arg, "continue"); (Exit_success, "") ];
    ls "exec/tests/suite/resume.rs" "exec_resume_restores_unnamed_read_only_from_legacy_history" 0 0 1 0 0 0
      [ (Arg, "--skip-git-repo-check"); (Arg, "--sandbox"); (Arg, "read-only"); (Exit_success, "");
        (Arg, "--skip-git-repo-check"); (Arg, "--color"); (Arg, "never"); (Arg, "resume");
        (Arg, "resume an older read-only session"); (Exit_success, "") ];
    ls "exec/tests/suite/resume.rs" "exec_resume_preserves_explicit_legacy_workspace_settings" 0 0 1 0 0 0
      [ (Arg, "--skip-git-repo-check"); (Arg, "-c"); (Arg, "default_permissions='partial'");
        (Exit_success, ""); (Arg, "--skip-git-repo-check"); (Arg, "--color"); (Arg, "never");
        (Arg, "resume"); (Arg, "resume with the saved profile"); (Exit_success, "");
        (Arg, "--skip-git-repo-check"); (Arg, "-c");
        (Arg, "sandbox_workspace_write.exclude_tmpdir_env_var=true"); (Arg, "resume");
        (Arg, "resume with explicit legacy settings"); (Exit_success, "") ];
    ls "exec/tests/suite/resume.rs" "exec_resume_preserves_cli_configuration_overrides" 0 0 2 0 0 0
      [ (Arg, "-c"); (Arg, "agents.enabled=true"); (Arg, "--config=agents.enabled=true");
        (Arg, "--skip-git-repo-check"); (Arg, "--sandbox"); (Arg, "workspace-write");
        (Arg, "--model"); (Arg, "gpt-5.1"); (Exit_success, ""); (Arg, "--skip-git-repo-check");
        (Arg, "--sandbox"); (Arg, "workspace-write"); (Arg, "--model"); (Arg, "gpt-5.1-high");
        (Arg, "resume"); (Arg, "-c"); (Arg, "agents.enabled=true"); (Arg, "--last");
        (Exit_success, "") ];
    ls "exec/tests/suite/resume.rs" "exec_resume_accepts_images_after_subcommand" 0 0 4 0 0 0
      [ (Arg, "--skip-git-repo-check"); (Exit_success, ""); (Arg, "--skip-git-repo-check");
        (Arg, "resume"); (Arg, "--last"); (Arg, "--image"); (Arg, "--image"); (Exit_success, "") ];
    ls "exec/tests/suite/resume.rs" "exec_fork_rejects_turn_options_without_a_prompt" 0 0 1 1 0 0
      [ (Arg, "--skip-git-repo-check"); (Arg, "fork"); (Exit_success, "") ];
    ls "exec/tests/suite/resume.rs" "exec_fork_creates_distinct_threads_with_and_without_a_prompt" 0 0 3 1 0 0
      [ (Arg, "--skip-git-repo-check"); (Arg, "-c"); (Arg, "approval_policy='on-request'");
        (Arg, "-c"); (Arg, "approvals_reviewer='user'"); (Arg, "--thread-source");
        (Arg, "source_feature"); (Arg_format, "echo {source_marker}"); (Exit_success, "");
        (Arg, "--skip-git-repo-check"); (Arg, "fork"); (Arg, "--json"); (Exit_success, "");
        (Arg, "--skip-git-repo-check"); (Arg, "-C"); (Arg, "fork"); (Arg, "--thread-source");
        (Arg, "fork_feature"); (Arg, "--json"); (Arg, "-"); (Exit_success, "") ];
    (* exec/tests/suite/sandbox.rs *)
    ls "exec/tests/suite/sandbox.rs" "python_multiprocessing_lock_works_under_sandbox" 0 0 0 0 0 0
      [ (Exit_success, "") ];
    ls "exec/tests/suite/sandbox.rs" "python_getpwuid_works_under_sandbox" 0 0 0 0 0 0
      [ (Arg, "--version"); (Exit_success, "") ];
    ls "exec/tests/suite/sandbox.rs" "sandbox_distinguishes_command_and_policy_cwds" 0 0 0 0 0 0
      [ (Exit_success, ""); (Exit_success, "") ];
    ls "exec/tests/suite/sandbox.rs" "sandbox_blocks_first_time_dot_codex_creation" 0 0 0 0 0 0
      [ (Exit_success, "") ];
    ls "exec/tests/suite/sandbox.rs" "allow_unix_socketpair_recvfrom" 0 0 0 0 0 0 [];
    (* exec/tests/suite/seatbelt.rs *)
    ls "exec/tests/suite/seatbelt.rs" "codex_home_symlink_opt_out_uses_loaded_user_config" 0 0 1 0 0 0
      [ (Env_remove, "CODEX_API_KEY"); (Env_remove, "OPENAI_API_KEY");
        (Env_remove, "CODEX_ACCESS_TOKEN"); (Env_set, "CODEX_HOME"); (Arg, "--skip-git-repo-check");
        (Arg, "--sandbox"); (Arg, "workspace-write"); (Arg, "--add-dir"); (Arg, "-c");
        (Arg, "approvals_reviewer=\"user\""); (Arg, "-c");
        (Arg, "features.shell_snapshot_v2=false"); (Arg, "-c");
        (Arg, "allow_symlinked_codex_home=true"); (Arg, "-c"); (Arg, "model_provider=\"test\"");
        (Arg, "-c");
        (Arg_format, "model_providers.test={{name=\"test\",base_url={:?},wire_api=\"responses\",requires_openai_auth=false,supports_websockets=false}}");
        (Arg, "write the files"); (Arg, "--ignore-user-config"); (Exit_success, "") ];
    ls "exec/tests/suite/seatbelt.rs" "seatbelt_enforces_brace_alternation_and_escaped_deny_globs" 0 0 0 0 0 0
      [ (Exit_success, "") ];
    ls "exec/tests/suite/seatbelt.rs" "seatbelt_blocks_renaming_ancestors_of_explicit_protected_files" 0 0 0 0 0 0
      [ (Exit_success, ""); (Exit_success, "") ];
    ls "exec/tests/suite/seatbelt.rs" "seatbelt_blocks_renaming_dynamic_glob_ancestors" 0 0 0 0 0 0
      [ (Exit_success, ""); (Exit_success, "") ];
    ls "exec/tests/suite/seatbelt.rs" "seatbelt_blocks_renaming_protected_workspace_into_another_writable_root" 0 0 0 0 0 0
      [ (Exit_success, "") ];
    ls "exec/tests/suite/seatbelt.rs" "seatbelt_ancestor_protection_does_not_block_unlinking_regular_files" 0 0 0 0 0 0
      [ (Exit_success, "") ];
    ls "exec/tests/suite/seatbelt.rs" "seatbelt_deny_globs_block_writes_to_existing_and_new_files" 0 0 0 0 0 0
      [ (Exit_success, ""); (Exit_success, ""); (Exit_success, ""); (Exit_success, "") ];
    ls "exec/tests/suite/seatbelt.rs" "seatbelt_standard_profiles_preserve_expected_filesystem_access" 0 0 0 0 0 0
      [ (Exit_success, ""); (Exit_success, ""); (Exit_success, ""); (Exit_success, "") ];
    ls "exec/tests/suite/seatbelt.rs" "seatbelt_blocks_protected_reads_and_writes_through_symlink_aliases" 0 0 0 0 0 0
      [ (Exit_success, ""); (Exit_success, ""); (Exit_success, ""); (Exit_success, "") ];
    ls "exec/tests/suite/seatbelt.rs" "seatbelt_globstar_protects_files_and_ancestors_at_every_depth" 0 0 0 0 0 0
      [ (Exit_success, "") ];
    ls "exec/tests/suite/seatbelt.rs" "seatbelt_brace_alternatives_with_slashes_protect_each_branch" 0 0 0 0 0 0
      [ (Exit_success, ""); (Exit_success, "") ];
    ls "exec/tests/suite/seatbelt.rs" "seatbelt_protects_directory_trees_created_after_policy_application" 0 0 0 0 0 0
      [ (Exit_success, "") ];
    ls "exec/tests/suite/seatbelt.rs" "seatbelt_blocks_atomic_rename_exchange_and_destination_replacement" 0 0 0 0 0 0
      [ (Exit_success, ""); (Exit_success, "") ];
    ls "exec/tests/suite/seatbelt.rs" "seatbelt_blocks_protected_ancestor_moves_across_writable_roots" 0 0 0 0 0 0
      [ (Exit_success, "") ];
    ls "exec/tests/suite/seatbelt.rs" "seatbelt_blocks_creating_files_matched_by_denied_globs" 0 0 0 0 0 0
      [ (Exit_success, ""); (Exit_success, "") ];
    (* exec/tests/suite/server_error_exit.rs *)
    ls "exec/tests/suite/server_error_exit.rs" "sigterm_stops_the_command_and_child_with_blocked_json_stdout" 0 0 0 0 0 0 [];
    ls "exec/tests/suite/server_error_exit.rs" "sigterm_stops_the_command_and_child_with_blocked_human_stderr" 0 0 0 0 0 0 [];
    ls "exec/tests/suite/server_error_exit.rs" "nonblocking_output_delivers_the_whole_message_once" 0 0 0 0 0 0
      [ (Arg, "reply"); (Exit_success, "") ];
    ls "exec/tests/suite/server_error_exit.rs" "exits_non_zero_when_server_reports_error" 0 0 0 0 0 0
      [ (Arg, "--skip-git-repo-check"); (Arg, "tell me something"); (Arg, "--experimental-json") ];
    ls "exec/tests/suite/server_error_exit.rs" "gateway_spend_limit_sanitizes_only_human_output" 0 0 0 1 0 0
      [ (Mock_status, "429"); (Arg, "--skip-git-repo-check"); (Arg, "hello") ];
    (* exec/tests/suite/worktree.rs *)
    ls "exec/tests/suite/worktree.rs" "worktree_start_and_fork_use_host_pool_and_preserve_legacy_resume" 0 1 1 3 0 0
      [ (Env_remove, "CODEX_API_KEY"); (Env_remove, "CODEX_ACCESS_TOKEN");
        (Env_remove, "OPENAI_API_KEY"); (Arg, "--worktree"); (Arg, "hello"); (Arg, "--json");
        (Arg, "legacy seed"); (Arg, "--json"); (Arg, "--worktree"); (Arg, "--add-dir");
        (Arg, "extra"); (Arg, "fork"); (Arg, "describe checkout"); (Arg, "--json"); (Arg, "resume");
        (Arg, "continue legacy"); (Arg, "--worktree"); (Exit_success, ""); (Mock_method, "GET");
        (Mock_path, "/backend-api/wham/config/bundle"); (Mock_status, "200");
        (Env_remove, "CODEX_API_KEY"); (Env_remove, "OPENAI_API_KEY");
        (Env_remove, "CODEX_ACCESS_TOKEN"); (Arg, "--json"); (Arg, "--worktree");
        (Arg, "--strict-config"); (Exit_success, "") ];
    ls "exec/tests/suite/worktree.rs" "rejected_thread_start_reports_the_unbound_checkout" 0 0 0 1 0 0
      [ (Arg, "--worktree"); (Arg, "--no-read-memories"); (Exit_success, "") ];
    ls "exec/tests/suite/worktree.rs" "worktree_rejects_remote_defaults_before_allocation" 0 0 0 0 0 0
      [ (Env_set, "CODEX_EXEC_SERVER_URL"); (Arg, "--worktree"); (Arg, "-c");
        (Arg, "features.worktrees=true"); (Arg, "prompt"); (Exit_success, "") ];
    ls "exec/tests/suite/worktree.rs" "worktree_rejects_ignored_config_before_allocation" 0 0 0 0 0 0
      [ (Arg, "--worktree"); (Arg, "--ignore-user-config"); (Arg, "prompt"); (Exit_success, "") ];
  ]

let live_stimulus_case_count = List.length live_stimulus_cases

let sum f = List.fold_left (fun acc c -> acc + f c) 0 live_stimulus_cases

let kind_count kind =
  sum
    (fun c ->
      List.length (List.filter (fun (k, _) -> k = kind) c.ls_entries))

let kind_cases kind =
  List.length
    (List.filter
       (fun c -> List.exists (fun (k, _) -> k = kind) c.ls_entries)
       live_stimulus_cases)

let kind_distinct kind =
  List.length
    (List.sort_uniq String.compare
       (List.concat_map
          (fun c ->
            List.filter_map
              (fun (k, v) -> if k = kind then Some v else None)
              c.ls_entries)
          live_stimulus_cases))

let key file name = file ^ "\x00" ^ name

let live_stimulus_keys =
  List.sort String.compare
    (List.map (fun c -> key c.ls_file c.ls_name) live_stimulus_cases)

module Outcomes = Codex_cli_doctor_integration_exec_outcomes

let domain_of c =
  List.assoc_opt (key c.ls_file c.ls_name)
    (List.map
       (fun o ->
         (key o.Outcomes.lc_file o.Outcomes.lc_name, o.Outcomes.lc_domain))
       Outcomes.live_cases)

let domain_entries domain =
  sum
    (fun c ->
      if domain_of c = Some domain then List.length c.ls_entries else 0)

let domain_kind domain kind =
  sum
    (fun c ->
      if domain_of c = Some domain then
        List.length (List.filter (fun (k, _) -> k = kind) c.ls_entries)
      else 0)

let all_values kind =
  List.concat_map
    (fun c ->
      List.filter_map
        (fun (k, v) -> if k = kind then Some v else None)
        c.ls_entries)
    live_stimulus_cases

let is_env_key v =
  v <> ""
  && String.fold_left
       (fun ok ch ->
         ok
         && ((ch >= 'A' && ch <= 'Z')
            || (ch >= 'a' && ch <= 'z')
            || (ch >= '0' && ch <= '9')
            || ch = '_'))
       true v

let live_stimulus_goldens_check () =
  [
    ("424 live stimulus cases", live_stimulus_case_count = 424);
    ( "stimulus set equals round-2 live registry exactly",
      live_stimulus_keys
      = List.sort String.compare
          (Outcomes.cli_keys @ Outcomes.exec_keys) );
    ( "2345 stimulus entries in 324 cases",
      sum (fun c -> List.length c.ls_entries) = 2345
      && List.length
           (List.filter (fun c -> c.ls_entries <> []) live_stimulus_cases)
         = 324 );
    ( "89 doctor, 1525 integration, 731 exec entries",
      domain_entries Outcomes.Doctor_case = 89
      && domain_entries Outcomes.Integration_case = 1525
      && domain_entries Outcomes.Exec_case = 731 );
    ( "max 42 entries in one case",
      List.fold_left
        (fun acc c -> max acc (List.length c.ls_entries))
        0 live_stimulus_cases
      = 42 );
    ( "184 env-set keys, 94 cases, 47 distinct",
      kind_count Env_set = 184 && kind_cases Env_set = 94
      && kind_distinct Env_set = 47 );
    ( "118 env-remove keys, 39 cases, 25 distinct",
      kind_count Env_remove = 118 && kind_cases Env_remove = 39
      && kind_distinct Env_remove = 25 );
    ( "58 distinct env keys across set/remove",
      List.length
        (List.sort_uniq String.compare
           (all_values Env_set @ all_values Env_remove))
      = 58 );
    ( "env keys are identifiers, values never transcribed",
      List.for_all is_env_key (all_values Env_set @ all_values Env_remove)
    );
    ( "17 dynamic env-set and 16 dynamic env-remove keys",
      sum (fun c -> c.ls_dyn_env_set) = 17
      && sum (fun c -> c.ls_dyn_env_remove) = 16
      && kind_count Env_set + sum (fun c -> c.ls_dyn_env_set) = 201
      && kind_count Env_remove + sum (fun c -> c.ls_dyn_env_remove)
         = 134 );
    ( "doctor env stimulus 19 set, 5 remove",
      domain_kind Outcomes.Doctor_case Env_set = 19
      && domain_kind Outcomes.Doctor_case Env_remove = 5 );
    ( "1352 literal argv elements, 266 cases, 367 distinct",
      kind_count Arg = 1352 && kind_cases Arg = 266
      && kind_distinct Arg = 367 );
    ( "572 flag-like argv elements",
      List.length
        (List.filter
           (fun v -> String.length v > 0 && v.[0] = '-')
           (all_values Arg))
      = 572 );
    ( "argv split 46 doctor, 827 integration, 479 exec",
      domain_kind Outcomes.Doctor_case Arg = 46
      && domain_kind Outcomes.Integration_case Arg = 827
      && domain_kind Outcomes.Exec_case Arg = 479 );
    ( "24 format argv templates, 18 cases, 17 distinct",
      kind_count Arg_format = 24 && kind_cases Arg_format = 18
      && kind_distinct Arg_format = 17
      && List.for_all
           (fun v -> String.contains v '{')
           (all_values Arg_format) );
    ( "73 dynamic .arg and 55 literal-free .args calls",
      sum (fun c -> c.ls_dyn_arg) = 73
      && sum (fun c -> c.ls_dyn_args) = 55 );
    ( "one empty and one newline argv element, none non-ASCII",
      List.length (List.filter (fun v -> v = "") (all_values Arg)) = 1
      && List.length
           (List.filter (fun v -> String.contains v '\n') (all_values Arg))
         = 1
      && List.for_all
           (fun v ->
             String.fold_left
               (fun ok ch -> ok && Char.code ch < 128)
               true v)
           (all_values Arg) );
    ( "52 mock methods, POST/GET only",
      kind_count Mock_method = 52 && kind_distinct Mock_method = 2
      && List.for_all
           (fun v -> v = "POST" || v = "GET")
           (all_values Mock_method) );
    ( "65 mock paths, 37 cases, 31 distinct, all rooted",
      kind_count Mock_path = 65 && kind_cases Mock_path = 37
      && kind_distinct Mock_path = 31
      && List.for_all
           (fun v -> String.length v > 0 && v.[0] = '/')
           (all_values Mock_path) );
    ( "85 mock statuses, 45 cases, 12 distinct, 3-digit",
      kind_count Mock_status = 85 && kind_cases Mock_status = 45
      && kind_distinct Mock_status = 12
      && List.for_all
           (fun v -> String.length v = 3)
           (all_values Mock_status) );
    ("3 dynamic mock matchers", sum (fun c -> c.ls_dyn_mock) = 3);
    ( "79 durations, 37 cases, 17 distinct unit:value",
      kind_count Duration = 79 && kind_cases Duration = 37
      && kind_distinct Duration = 17
      && List.for_all
           (fun v -> String.contains v ':' || v = "zero")
           (all_values Duration) );
    ( "317 exit-success expectations in 224 cases",
      kind_count Exit_success = 317 && kind_cases Exit_success = 224 );
    ( "69 exit-failure expectations in 63 cases",
      kind_count Exit_failure = 69 && kind_cases Exit_failure = 63 );
    ( "12 cases expect both success and failure",
      List.length
        (List.filter
           (fun c ->
             List.exists (fun (k, _) -> k = Exit_success) c.ls_entries
             && List.exists (fun (k, _) -> k = Exit_failure) c.ls_entries)
           live_stimulus_cases)
      = 12 );
    ( "exit kinds carry no value",
      List.for_all
        (fun c ->
          List.for_all
            (fun (k, v) ->
              (k <> Exit_success && k <> Exit_failure) || v = "")
            c.ls_entries)
        live_stimulus_cases );
    ( "25 fixture.success(args) helper calls kept separate",
      sum (fun c -> c.ls_fixture_success) = 25 );
  ]

