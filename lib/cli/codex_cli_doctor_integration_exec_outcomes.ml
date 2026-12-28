(* Cli completeness deepening round 2: doctor /
   integration / exec live-test outcome surface
   (2026-12-24; upstream 52baeae).

   The shallow surface before this round: cli/tests
   integration cases were registered as (file, name)
   only (codex_cli_integration_tests, 288 cases, the
   18 doctor cases in doctor_enterprise_network.rs /
   doctor_path_safety.rs indistinguishable inside it),
   and exec/tests cases as (file, name, kind) only
   (codex_cli_exec_integration_tests, 136 cases).
   Nothing pinned how each live case can fail, what
   gates it, where it sits upstream, or what harness
   pieces its body drives.  This module transcribes
   that ontology 1:1 per case, re-extracted
   independently from the upstream bodies
   (string/comment/raw-string aware; the extracted
   (file, name) set equals both prior registries
   exactly, 288 + 136 = 424, no duplicates):

   - domain: Doctor_case 18 (cli/tests/doctor_*.rs),
     Integration_case 270 (rest of cli/tests),
     Exec_case 136 (exec/tests).
   - kind: Sync 140 (#[test]), Tokio_current 189
     (#[tokio::test] default current_thread flavour),
     Tokio_multi 95 (flavor = "multi_thread":
     worker_threads 1 x1, 2 x89, 4 x5; the exec slice
     40/24/72 reconciles the round-19 header exactly).
   - return class: Anyhow_result 367 (anyhow::Result,
     including the plain spelling where the file
     imports anyhow::Result, and pid_namespace_tests
     via use super::* from exec_server.rs), Unit 55,
     Plain_result 2 (execpolicy.rs
     Result<(), Box<dyn Error>>).  A returned Err is
     a failure channel distinct from any assert arm;
     369 of 424 live cases carry it.
   - cfg gate from the attribute block: 47 gated
     cases (unix 32, target_os = "linux" 4,
     not(target_os = "windows") 4,
     any(linux, macos) 2, windows 2, macos 2,
     debug_assertions 1) plus 2 cfg_attr(windows,
     ignore = ...) cases (one doctor, one worktree),
     transcribed with their ignore reasons verbatim.
   - upstream span: #[test] attribute line to the
     closing-brace line of the body, anchoring every
     registry row to its exact 52baeae location.
   - assert arm sequence in body order:
     q = assert_eq! (496), h = assert! (463),
     s = assert_snapshot! family (36), n = assert_ne!
     (15); 301 cases carry a macro arm, 123 assert
     only through harness predicates / returned Err
     (assert_cmd .assert(), snapshot helpers, ?).
     pretty_assertions::assert_eq counts as q where
     imported (same arm semantics).
   - outcome idiom sequence in body order:
     E = .expect( (215), e = .expect_err( (1),
     U = .unwrap( (53), R = .is_err( (9),
     O = .is_ok( (4), P = panic!( (10);
     no .unwrap_err( occurs.  128 cases carry an
     idiom, 296 carry none.
   - harness tokens present in the body (exact token
     presence, code only): B = cargo_bin( (54 cases),
     A = assert_cmd (10), W = MockServer/wiremock
     (37), T = tempdir( (15), D = Command::new( /
     process::Command (57), K = kill_on_drop (19);
     98 cases name a harness piece directly, the
     rest drive it through shared helpers/fixtures
     registered in the round-18/19 modules.

   Goldens cross-check the row set against both
   prior registries (exact set equality per domain)
   and pin every aggregate above, so the three
   transcriptions cannot drift apart.  Nothing here
   executes a process or a server; replay stays with
   the differential loop.

   Reuse: ococ has no codex live-test surface;
   nothing carried verbatim per lion criterion, no
   link to ocaml_opencode_lib.  New-write share:
   100% (outcome data is upstream semantics copied
   1:1). *)

type case_domain = Doctor_case | Integration_case | Exec_case

type case_kind =
  | Sync
  | Tokio_current
  | Tokio_multi of int (* worker_threads *)

type return_class = Unit_return | Anyhow_result | Plain_result

type assert_arm =
  | Assert_eq_arm
  | Assert_ne_arm
  | Assert_holds_arm
  | Assert_snapshot_arm

type outcome_idiom =
  | Expect_ok
  | Expect_err
  | Unwrap_ok
  | Is_err
  | Is_ok
  | Panic_arm

type harness_token =
  | Cargo_bin_token
  | Assert_cmd_token
  | Mock_server_token
  | Tempdir_token
  | Command_new_token
  | Kill_on_drop_token

type live_case = {
  lc_file : string;
  lc_name : string;
  lc_domain : case_domain;
  lc_kind : case_kind;
  lc_return : return_class;
  lc_line : int; (* #[test] attribute line, upstream 52baeae *)
  lc_end_line : int; (* closing brace of the body *)
  lc_cfg : string; (* cfg gate(s), "" = ungated *)
  lc_arms : string; (* q/n/h/s in body order *)
  lc_idioms : string; (* E/e/U/R/O/P in body order *)
  lc_harness : string; (* B/A/W/T/D/K token presence *)
}

let lc file name domain kind ret line end_line cfg arms idioms harness =
  {
    lc_file = file;
    lc_name = name;
    lc_domain = domain;
    lc_kind = kind;
    lc_return = ret;
    lc_line = line;
    lc_end_line = end_line;
    lc_cfg = cfg;
    lc_arms = arms;
    lc_idioms = idioms;
    lc_harness = harness;
  }

(* All 424 cases, upstream file order. *)
let live_cases =
  [
    (* cli/tests/app_server.rs *)
    lc "cli/tests/app_server.rs" "strict_config_rejects_unknown_config_fields_for_app_server" Integration_case Sync Anyhow_result 26 43 "" "" "" "";
    lc "cli/tests/app_server.rs" "startup_helpers_report_unknown_overrides_as_json" Integration_case Sync Anyhow_result 45 67 "" "qqq" "" "";
    lc "cli/tests/app_server.rs" "app_server_preserves_config_overrides_across_subcommand" Integration_case Sync Anyhow_result 69 85 "" "" "" "";
    lc "cli/tests/app_server.rs" "agents_accept_interactive_configuration_overrides" Integration_case Sync Anyhow_result 87 111 "" "" "" "";
    lc "cli/tests/app_server.rs" "agents_reject_inputs_that_cannot_be_applied" Integration_case Sync Anyhow_result 113 157 "" "" "" "";
    lc "cli/tests/app_server.rs" "app_server_respects_nonempty_log_filters_for_migration_warnings" Integration_case Sync Anyhow_result 159 173 "" "" "" "";
    lc "cli/tests/app_server.rs" "app_server_emits_json_info_events" Integration_case Sync Anyhow_result 175 195 "" "q" "" "";
    lc "cli/tests/app_server.rs" "managed_daemon_rejects_the_server_login_method" Integration_case Sync Anyhow_result 197 212 "" "" "" "";
    lc "cli/tests/app_server.rs" "app_server_loads_the_catalog_relative_to_the_launch_directory" Integration_case Sync Anyhow_result 214 234 "" "" "" "";
    lc "cli/tests/app_server.rs" "app_server_selects_a_configured_model_provider" Integration_case Sync Anyhow_result 236 258 "" "" "" "";
    lc "cli/tests/app_server.rs" "app_server_uses_the_selected_credential_store_in_startup_config" Integration_case Tokio_current Anyhow_result 260 291 "" "q" "" "B";
    lc "cli/tests/app_server.rs" "app_server_log_dir_is_relative_to_the_launch_directory" Integration_case Sync Anyhow_result 293 322 "" "h" "" "";
    lc "cli/tests/app_server.rs" "app_server_warns_when_explicit_log_dir_is_a_file" Integration_case Sync Anyhow_result 324 340 "" "" "" "";
    lc "cli/tests/app_server.rs" "tui_without_daemon_explains_log_dir_paths_without_a_restart" Integration_case Sync Anyhow_result 342 379 "" "" "" "";
    lc "cli/tests/app_server.rs" "tui_groups_model_and_file_guidance_into_one_warning" Integration_case Sync Anyhow_result 381 411 "" "qs" "" "";
    lc "cli/tests/app_server.rs" "exec_explains_how_to_keep_the_same_paths" Integration_case Sync Anyhow_result 413 427 "" "" "" "";
    lc "cli/tests/app_server.rs" "app_server_keeps_sqlite_logs_in_overridden_sqlite_home" Integration_case Sync Anyhow_result 429 454 "" "hhhh" "" "";
    lc "cli/tests/app_server.rs" "app_server_preserves_the_existing_sqlite_logs_symlink" Integration_case Sync Anyhow_result 457 485 "unix" "qhhh" "" "";
    lc "cli/tests/app_server.rs" "print_startup_config_preserves_project_login_restrictions" Integration_case Sync Anyhow_result 487 519 "" "q" "" "";
    lc "cli/tests/app_server.rs" "print_startup_config_rejects_sign_out_with_environment_access_token" Integration_case Sync Anyhow_result 521 541 "" "qq" "" "";
    lc "cli/tests/app_server.rs" "print_startup_config_validates_configuration" Integration_case Sync Anyhow_result 543 579 "" "qqhhqhh" "U" "";
    lc "cli/tests/app_server.rs" "print_startup_config_is_independent_of_a_locked_history_database" Integration_case Tokio_current Anyhow_result 581 637 "" "hhhqq" "R" "BDK";
    (* cli/tests/app_server_daemon.rs *)
    lc "cli/tests/app_server_daemon.rs" "managed_daemon_restarts_from_deleted_working_directory" Integration_case Sync Anyhow_result 22 77 "" "qnnq" "R" "D";
    lc "cli/tests/app_server_daemon.rs" "bootstrap_updater_is_ready_in_deep_codex_home" Integration_case Sync Anyhow_result 79 103 "" "qqq" "" "";
    lc "cli/tests/app_server_daemon.rs" "bootstrap_reports_updater_bind_failure" Integration_case Sync Anyhow_result 105 123 "" "hqq" "" "";
    lc "cli/tests/app_server_daemon.rs" "start_applies_feature_overrides_only_when_launching" Integration_case Sync Anyhow_result 125 159 "" "qqq" "" "";
    lc "cli/tests/app_server_daemon.rs" "explicit_restart_applies_feature_overrides_and_preserves_saved_settings" Integration_case Sync Anyhow_result 161 253 "" "qnqqhqqsq" "" "";
    lc "cli/tests/app_server_daemon.rs" "managed_identity_survives_locale_and_timezone_changes" Integration_case Sync Anyhow_result 256 346 "any(target_os = \"linux\", target_os = \"macos\")" "qhqqqqhqsqh" "" "D";
    lc "cli/tests/app_server_daemon.rs" "package_ownership_check_does_not_start_an_updater" Integration_case Sync Anyhow_result 348 369 "" "hh" "" "";
    lc "cli/tests/app_server_daemon.rs" "managed_starts_ensure_one_updater_and_recover_a_missing_one" Integration_case Sync Anyhow_result 371 429 "" "qnqqqqqnqnqhqh" "U" "";
    lc "cli/tests/app_server_daemon.rs" "managed_start_succeeds_when_updater_record_is_invalid" Integration_case Sync Anyhow_result 431 443 "" "qqq" "" "";
    lc "cli/tests/app_server_daemon.rs" "wall_clock_shift_keeps_server_and_updater_managed" Integration_case Sync Anyhow_result 446 472 "any(target_os = \"linux\", target_os = \"macos\")" "qqqqqqqnq" "" "";
    lc "cli/tests/app_server_daemon.rs" "managed_daemon_and_updater_start_with_busybox_ps" Integration_case Sync Anyhow_result 475 511 "target_os = \"linux\"" "qqh" "" "";
    lc "cli/tests/app_server_daemon.rs" "managed_start_keeps_updater_on_marker_mismatch_but_stops_it_for_pin" Integration_case Sync Anyhow_result 513 549 "" "qqqqh" "" "D";
    lc "cli/tests/app_server_daemon.rs" "restart_applies_saved_updater_preference" Integration_case Sync Anyhow_result 551 581 "" "qqhqhqnq" "RR" "";
    lc "cli/tests/app_server_daemon.rs" "unmanaged_app_server_does_not_launch_updater" Integration_case Sync Anyhow_result 583 619 "" "qqqh" "" "";
    lc "cli/tests/app_server_daemon.rs" "manual_update_rejects_an_unowned_installation" Integration_case Sync Anyhow_result 621 635 "" "qhh" "RR" "";
    (* cli/tests/app_server_daemon/package.rs *)
    lc "cli/tests/app_server_daemon/package.rs" "packaged_daemon_start_and_explicit_replacement" Integration_case Sync Anyhow_result 206 209 "" "" "" "";
    lc "cli/tests/app_server_daemon/package.rs" "packaged_daemon_restart_seeds_local_package" Integration_case Sync Anyhow_result 211 214 "" "" "" "";
    lc "cli/tests/app_server_daemon/package.rs" "packaged_daemon_bootstrap_seeds_local_package" Integration_case Sync Anyhow_result 216 219 "" "" "" "";
    lc "cli/tests/app_server_daemon/package.rs" "packaged_daemon_explicit_replacement_migrates_running_legacy" Integration_case Sync Anyhow_result 221 224 "" "" "" "";
    (* cli/tests/app_server_daemon_windows.rs *)
    lc "cli/tests/app_server_daemon_windows.rs" "winget_package_starts_and_reselects_daemon" Integration_case Sync Anyhow_result 13 126 "" "qqqqqq" "" "BTD";
    (* cli/tests/app_server_proxy.rs *)
    lc "cli/tests/app_server_proxy.rs" "pipes_stdin_and_stdout_through_socket" Integration_case Tokio_current Anyhow_result 10 76 "" "q" "" "BK";
    (* cli/tests/arg0_dispatch.rs *)
    lc "cli/tests/arg0_dispatch.rs" "fd_launch_dispatches_to_linux_sandbox" Integration_case Sync Anyhow_result 4 17 "" "" "" "BAD";
    (* cli/tests/cloud_config.rs *)
    lc "cli/tests/cloud_config.rs" "list_and_get_resolve_cloud_managed_mcp_without_writing_user_config" Integration_case (Tokio_multi 2) Anyhow_result 182 211 "" "qqqqqh" "" "";
    lc "cli/tests/cloud_config.rs" "login_and_logout_persist_only_cloud_managed_mcp_oauth_credentials" Integration_case (Tokio_multi 2) Anyhow_result 213 415 "" "qqqqqqqqqqqhh" "E" "";
    lc "cli/tests/cloud_config.rs" "add_and_remove_preserve_cloud_managed_resources" Integration_case (Tokio_multi 2) Anyhow_result 417 473 "" "hhqhhhhhh" "" "";
    lc "cli/tests/cloud_config.rs" "tcp_tunnel_ssh_enforces_cloud_requirements_before_gateway_connection" Integration_case Tokio_current Anyhow_result 493 533 "" "hhh" "" "";
    lc "cli/tests/cloud_config.rs" "startup_config_loads_managed_policy_or_reports_cloud_failure" Integration_case Tokio_current Anyhow_result 541 587 "" "qqqqhqq" "" "";
    lc "cli/tests/cloud_config.rs" "startup_config_sign_out_reloads_policy_without_starting_runtime" Integration_case Tokio_current Anyhow_result 589 650 "" "qqhh" "E" "";
    lc "cli/tests/cloud_config.rs" "supplied_tokens_fetch_managed_policy_for_consumption_workspaces" Integration_case Tokio_current Anyhow_result 656 723 "" "qq" "E" "W";
    lc "cli/tests/cloud_config.rs" "remote_exec_server_loads_cloud_provider_with_chatgpt_auth" Integration_case Tokio_current Anyhow_result 725 738 "" "" "" "";
    lc "cli/tests/cloud_config.rs" "remote_exec_server_api_key_skips_chatgpt_cloud_config" Integration_case Tokio_current Anyhow_result 740 750 "" "" "" "";
    lc "cli/tests/cloud_config.rs" "remote_exec_server_cloud_policy_denies_registration" Integration_case Tokio_current Anyhow_result 752 762 "" "" "" "";
    (* cli/tests/daemon_startup.rs *)
    lc "cli/tests/daemon_startup.rs" "auto_daemon_start_attaches_to_shared_server" Integration_case Tokio_current Anyhow_result 47 51 "unix" "" "" "";
    lc "cli/tests/daemon_startup.rs" "terminal_resume_reports_the_native_executable_and_clears_on_quit" Integration_case Tokio_current Anyhow_result 53 57 "unix" "" "" "";
    lc "cli/tests/daemon_startup.rs" "agents_can_offer_restart_for_managed_daemon" Integration_case Tokio_current Anyhow_result 59 63 "unix" "" "" "";
    lc "cli/tests/daemon_startup.rs" "agents_no_daemon_uses_embedded_even_with_a_running_daemon" Integration_case Tokio_current Anyhow_result 65 69 "unix" "" "" "";
    lc "cli/tests/daemon_startup.rs" "signed_out_custom_oss_provider_skips_a_running_daemon" Integration_case Tokio_current Anyhow_result 71 75 "unix" "" "" "";
    lc "cli/tests/daemon_startup.rs" "signed_out_configured_oss_provider_skips_daemon_auto_start" Integration_case Tokio_current Anyhow_result 77 81 "unix" "" "" "";
    lc "cli/tests/daemon_startup.rs" "agents_defers_launch_directory_trust_until_starting_a_task" Integration_case Tokio_current Anyhow_result 83 87 "unix" "" "" "";
    lc "cli/tests/daemon_startup.rs" "agents_cancels_folder_consent_when_daemon_restarts" Integration_case Tokio_current Anyhow_result 89 93 "unix" "" "" "";
    lc "cli/tests/daemon_startup.rs" "startup_folder_consent_explains_connection_loss" Integration_case Tokio_current Anyhow_result 95 99 "unix" "" "" "";
    lc "cli/tests/daemon_startup.rs" "discovered_managed_daemon_can_restart_with_auto_start_disabled" Integration_case Tokio_current Anyhow_result 101 105 "unix" "" "" "";
    lc "cli/tests/daemon_startup.rs" "incompatible_daemon_can_cancel" Integration_case Tokio_current Anyhow_result 107 111 "unix" "" "" "";
    lc "cli/tests/daemon_startup.rs" "incompatible_daemon_can_run_embedded" Integration_case Tokio_current Anyhow_result 113 117 "unix" "" "" "";
    lc "cli/tests/daemon_startup.rs" "incompatible_daemon_can_restart_with_confirmed_settings" Integration_case Tokio_current Anyhow_result 119 123 "unix" "" "" "";
    lc "cli/tests/daemon_startup.rs" "fresh_daemon_requires_confirmation_to_disable_shared_features" Integration_case Tokio_current Anyhow_result 125 129 "unix" "" "" "";
    lc "cli/tests/daemon_startup.rs" "stopped_daemon_requires_confirmation_to_disable_persisted_features" Integration_case Tokio_current Anyhow_result 131 135 "unix" "" "" "";
    lc "cli/tests/daemon_startup.rs" "daemon_exclusion_survives_resume_picker" Integration_case Tokio_current Anyhow_result 137 140 "" "" "" "";
    lc "cli/tests/daemon_startup.rs" "missing_resume_prints_the_migration_hint_once_before_the_error" Integration_case Tokio_current Anyhow_result 142 145 "" "" "" "";
    lc "cli/tests/daemon_startup.rs" "database_recovery_prints_the_migration_hint_once_before_the_error" Integration_case Tokio_current Anyhow_result 147 150 "" "" "" "";
    lc "cli/tests/daemon_startup.rs" "add_dir_failure_prints_the_migration_hint_once_before_exiting" Integration_case Tokio_current Anyhow_result 152 155 "" "" "" "";
    lc "cli/tests/daemon_startup.rs" "resume_picker_escape_preserves_approve_for_me" Integration_case Tokio_current Anyhow_result 157 160 "" "" "" "";
    lc "cli/tests/daemon_startup.rs" "daemon_exclusion_survives_fork_picker" Integration_case Tokio_current Anyhow_result 162 165 "" "" "" "";
    lc "cli/tests/daemon_startup.rs" "daemon_auto_start_preserves_bedrock_onboarding" Integration_case Tokio_current Anyhow_result 167 170 "" "" "" "";
    lc "cli/tests/daemon_startup.rs" "elevated_local_tui_uses_embedded_without_starting_daemon" Integration_case Tokio_current Anyhow_result 172 201 "windows" "" "" "BTD";
    lc "cli/tests/daemon_startup.rs" "restrictive_launcher_uses_embedded_if_daemon_cannot_start" Integration_case Tokio_current Anyhow_result 203 233 "windows" "" "" "BDK";
    lc "cli/tests/daemon_startup.rs" "bedrock_onboarding_starts_runtime_thread_with_running_daemon_credentials" Integration_case Tokio_current Anyhow_result 235 239 "unix" "" "" "";
    (* cli/tests/daemon_telemetry.rs *)
    lc "cli/tests/daemon_telemetry.rs" "foreground_update_honors_metrics_exporter_and_reports_unconfirmed" Integration_case Tokio_current Anyhow_result 10 84 "" "hhqqh" "" "BWTD";
    (* cli/tests/debug_clear_memories.rs *)
    lc "cli/tests/debug_clear_memories.rs" "debug_clear_memories_resets_state_and_removes_memory_dir" Integration_case Tokio_current Anyhow_result 15 135 "" "qqhq" "" "";
    lc "cli/tests/debug_clear_memories.rs" "debug_clear_memories_resets_memories_db_without_state_db" Integration_case Tokio_current Anyhow_result 137 185 "" "qh" "" "";
    (* cli/tests/debug_models.rs *)
    lc "cli/tests/debug_models.rs" "debug_models_bundled_prints_json" Integration_case Sync Anyhow_result 12 25 "" "hhh" "" "";
    lc "cli/tests/debug_models.rs" "debug_models_default_prints_json_without_auth" Integration_case Sync Anyhow_result 27 40 "" "hhh" "" "";
    (* cli/tests/delete.rs *)
    lc "cli/tests/delete.rs" "missing_session_fails_before_delete_confirmation" Integration_case Sync Anyhow_result 3 17 "" "" "" "BATD";
    (* cli/tests/doctor_enterprise_network.rs *)
    lc "cli/tests/doctor_enterprise_network.rs" "network_only_selects_checks_without_database_or_mcp_scans" Doctor_case (Tokio_multi 2) Anyhow_result 75 108 "" "hqq" "EU" "";
    lc "cli/tests/doctor_enterprise_network.rs" "network_only_reports_recoverable_config_warnings_and_effective_config" Doctor_case (Tokio_multi 2) Anyhow_result 110 181 "" "hhq" "U" "";
    lc "cli/tests/doctor_enterprise_network.rs" "network_only_config_failure_does_not_guess_probe_targets" Doctor_case (Tokio_multi 2) Anyhow_result 183 207 "" "qhqqqh" "UU" "W";
    lc "cli/tests/doctor_enterprise_network.rs" "network_only_human_output" Doctor_case (Tokio_multi 2) Anyhow_result 209 225 "" "hs" "" "";
    lc "cli/tests/doctor_enterprise_network.rs" "network_only_config_failure_human_output" Doctor_case (Tokio_multi 2) Anyhow_result 227 248 "" "qhhs" "" "";
    lc "cli/tests/doctor_enterprise_network.rs" "doctor_reports_cloud_filesystem_policy_and_rejects_invalid_requirements" Doctor_case (Tokio_multi 2) Anyhow_result 250 366 "" "qqshhqh" "E" "BWD";
    lc "cli/tests/doctor_enterprise_network.rs" "invalid_custom_ca_falls_back_to_system_roots" Doctor_case (Tokio_multi 2) Anyhow_result 368 425 "" "h" "E" "BWD";
    lc "cli/tests/doctor_enterprise_network.rs" "doctor_reports_macos_system_proxy_configuration_and_policy" Doctor_case Sync Anyhow_result 428 451 "target_os = \"macos\"" "qhq" "" "";
    (* cli/tests/doctor_path_safety.rs *)
    lc "cli/tests/doctor_path_safety.rs" "startup_and_doctor_do_not_execute_path_helpers" Doctor_case Sync Anyhow_result 155 198 "cfg_attr(windows, ignore = \"Windows doctor fixture does not discover the synthetic Git executable\")" "hqqqqh" "" "";
    lc "cli/tests/doctor_path_safety.rs" "non_interactive_dumb_terminal_preserves_other_doctor_failures" Doctor_case Sync Anyhow_result 200 217 "" "qqq" "" "";
    lc "cli/tests/doctor_path_safety.rs" "doctor_reports_failed_database_paths" Doctor_case Sync Anyhow_result 219 311 "" "qqqqqqsq" "" "";
    lc "cli/tests/doctor_path_safety.rs" "doctor_redacts_failed_database_paths_in_json" Doctor_case Sync Anyhow_result 313 345 "" "qhqq" "" "";
    lc "cli/tests/doctor_path_safety.rs" "doctor_reports_only_safe_config_error_metadata" Doctor_case Sync Anyhow_result 347 419 "" "qhhs" "E" "";
    lc "cli/tests/doctor_path_safety.rs" "doctor_reports_configured_tui_mode" Doctor_case Sync Anyhow_result 421 437 "" "q" "" "";
    lc "cli/tests/doctor_path_safety.rs" "doctor_reports_configured_filesystem_paths" Doctor_case Sync Anyhow_result 439 489 "" "qs" "EEE" "";
    lc "cli/tests/doctor_path_safety.rs" "filesystem_probe_does_not_load_configuration" Doctor_case Sync Anyhow_result 491 511 "" "qh" "" "";
    lc "cli/tests/doctor_path_safety.rs" "interactive_tmux_startup_does_not_execute_workspace_helpers" Doctor_case Tokio_current Anyhow_result 514 617 "unix" "hh" "U" "";
    lc "cli/tests/doctor_path_safety.rs" "feedback_with_logs_does_not_execute_path_helpers" Doctor_case Tokio_current Anyhow_result 619 689 "" "hh" "O" "";
    (* cli/tests/exec_mcp_shutdown.rs *)
    lc "cli/tests/exec_mcp_shutdown.rs" "exec_cleans_up_stdio_mcp_grandchildren" Integration_case (Tokio_multi 2) Anyhow_result 52 107 "" "hq" "" "BATD";
    (* cli/tests/exec_server.rs *)
    lc "cli/tests/exec_server.rs" "strict_config_rejects_unknown_config_fields_for_exec_server" Integration_case Sync Anyhow_result 70 92 "" "" "" "";
    lc "cli/tests/exec_server.rs" "local_exec_server_ignores_invalid_config_without_strict_config" Integration_case Sync Anyhow_result 94 106 "" "" "" "";
    lc "cli/tests/exec_server.rs" "local_exec_server_projects_global_mxc_preference" Integration_case Tokio_current Anyhow_result 109 175 "" "qh" "" "BDK";
    lc "cli/tests/exec_server.rs" "local_exec_server_accepts_concurrent_requests_flag" Integration_case Sync Anyhow_result 178 193 "" "" "" "";
    lc "cli/tests/exec_server.rs" "local_exec_server_allows_disabled_parent_lifetime_environment_variable" Integration_case Sync Anyhow_result 195 208 "" "" "" "";
    lc "cli/tests/exec_server.rs" "remote_exec_server_pat_follows_stored_rotation" Integration_case Tokio_current Anyhow_result 424 427 "" "" "" "";
    lc "cli/tests/exec_server.rs" "remote_exec_server_pat_rejects_account_switch" Integration_case Tokio_current Anyhow_result 429 432 "" "" "" "";
    lc "cli/tests/exec_server.rs" "remote_exec_server_pat_stops_using_removed_credentials" Integration_case Tokio_current Anyhow_result 434 437 "" "" "" "";
    lc "cli/tests/exec_server.rs" "remote_exec_server_pat_reuses_metadata_during_authapi_outage" Integration_case Tokio_current Anyhow_result 439 442 "" "" "" "";
    lc "cli/tests/exec_server.rs" "remote_exec_server_pat_recovers_after_replacement_metadata_outage" Integration_case Tokio_current Anyhow_result 444 447 "" "" "" "";
    lc "cli/tests/exec_server.rs" "remote_exec_server_pat_recovers_after_replacement_metadata_timeout" Integration_case Tokio_current Anyhow_result 449 452 "" "" "" "";
    lc "cli/tests/exec_server.rs" "remote_exec_server_gracefully_stops_when_parent_stdin_closes" Integration_case Tokio_current Anyhow_result 454 713 "" "qqq" "" "BWDK";
    lc "cli/tests/exec_server.rs" "forward_rejects_stdin_credentials_on_opposite_sides_of_subcommand" Integration_case Tokio_current Anyhow_result 715 750 "" "hh" "" "BDK";
    lc "cli/tests/exec_server.rs" "remote_exec_server_scoped_credentials_authenticate_only_register_and_validate" Integration_case Tokio_current Anyhow_result 752 985 "" "hqqqqhqhqhhh" "ER" "BWDK";
    lc "cli/tests/exec_server.rs" "remote_exec_server_scoped_credentials_never_fall_back_for_another_environment" Integration_case Tokio_current Anyhow_result 987 1039 "" "hhhh" "" "BWDK";
    lc "cli/tests/exec_server.rs" "local_exec_server_flushes_telemetry_on_stdio_disconnect" Integration_case Tokio_current Anyhow_result 1092 1239 "" "" "" "BWDK";
    lc "cli/tests/exec_server.rs" "local_exec_server_exits_successfully_on_sigterm" Integration_case Sync Anyhow_result 1253 1298 "unix" "hhqh" "EEOO" "BD";
    (* cli/tests/exec_server/auth_refresh_tests.rs *)
    lc "cli/tests/exec_server/auth_refresh_tests.rs" "executor_startup_rejects_agent_identity_before_cloud_config" Integration_case Tokio_current Anyhow_result 19 73 "" "hh" "E" "BWDK";
    lc "cli/tests/exec_server/auth_refresh_tests.rs" "noise_executor_refreshes_on_401_and_reloads_rotated_credentials" Integration_case Tokio_current Anyhow_result 75 178 "" "h" "EEEEUR" "BWDK";
    (* cli/tests/exec_server/pid_namespace_tests.rs *)
    lc "cli/tests/exec_server/pid_namespace_tests.rs" "pid_inheritance_is_startup_only_for_process_and_filesystem_helpers" Integration_case Tokio_current Anyhow_result 15 155 "" "qq" "UU" "BDK";
    (* cli/tests/exec_server_websocket_auth.rs *)
    lc "cli/tests/exec_server_websocket_auth.rs" "exec_server_websocket_auth_gates_rpc_connections" Integration_case Tokio_current Anyhow_result 30 149 "" "qqhh" "e" "BDK";
    lc "cli/tests/exec_server_websocket_auth.rs" "exec_server_websocket_auth_rejects_inapplicable_transports" Integration_case Sync Anyhow_result 151 195 "" "" "" "BAD";
    lc "cli/tests/exec_server_websocket_auth.rs" "exec_server_websocket_auth_rejects_invalid_configuration" Integration_case Sync Anyhow_result 197 223 "" "" "" "BAD";
    lc "cli/tests/exec_server_websocket_auth.rs" "app_server_executor_auth_supports_tokens_and_legacy_configuration" Integration_case Tokio_current Anyhow_result 225 366 "" "hh" "" "BDK";
    (* cli/tests/execpolicy.rs *)
    lc "cli/tests/execpolicy.rs" "execpolicy_check_matches_expected_json" Integration_case Sync Plain_result 8 61 "" "hq" "EE" "BD";
    lc "cli/tests/execpolicy.rs" "execpolicy_check_includes_justification_when_present" Integration_case Sync Plain_result 63 119 "" "hq" "EE" "BD";
    (* cli/tests/features.rs *)
    lc "cli/tests/features.rs" "reviewer_migration_accounts_for_the_approval_preset_on_either_side_of_exec" Integration_case Sync Anyhow_result 28 53 "" "s" "" "";
    lc "cli/tests/features.rs" "config_overrides_reject_new_fields_even_without_strict_config" Integration_case Sync Anyhow_result 55 83 "" "" "" "";
    lc "cli/tests/features.rs" "mcp_list_reports_invalid_keybinding_reason" Integration_case Sync Anyhow_result 85 108 "" "s" "" "";
    lc "cli/tests/features.rs" "interactive_validates_config_before_requiring_terminal" Integration_case Sync Anyhow_result 110 167 "" "" "" "";
    lc "cli/tests/features.rs" "interactive_remote_default_preserves_remote_working_directory_before_requiring_terminal" Integration_case Sync Anyhow_result 169 196 "" "" "" "";
    lc "cli/tests/features.rs" "features_enable_writes_feature_flag_to_config" Integration_case Tokio_current Anyhow_result 198 217 "" "hh" "" "";
    lc "cli/tests/features.rs" "features_disable_writes_feature_flag_to_config" Integration_case Tokio_current Anyhow_result 219 238 "" "hh" "" "";
    lc "cli/tests/features.rs" "features_enable_under_development_feature_prints_warning" Integration_case Tokio_current Anyhow_result 240 253 "" "" "" "";
    lc "cli/tests/features.rs" "features_list_is_sorted_alphabetically_by_feature_name" Integration_case Tokio_current Anyhow_result 255 283 "" "q" "E" "";
    lc "cli/tests/features.rs" "features_list_honors_cloud_managed_feature_requirements" Integration_case (Tokio_multi 2) Anyhow_result 285 378 "" "qsq" "E" "W";
    lc "cli/tests/features.rs" "cloud_exec_preserves_chatgpt_login_when_an_api_key_is_exported" Integration_case Sync Anyhow_result 380 415 "" "hq" "" "";
    lc "cli/tests/features.rs" "cloud_launch_uses_the_interactive_terminal_with_or_without_a_prompt" Integration_case Sync Anyhow_result 417 430 "" "" "" "";
    lc "cli/tests/features.rs" "cloud_launch_rejects_overrides_that_cannot_apply_to_a_saved_thread" Integration_case Sync Anyhow_result 432 462 "" "" "" "";
    lc "cli/tests/features.rs" "cloud_resume_rejects_include_non_interactive_before_connecting" Integration_case Sync Anyhow_result 464 483 "" "s" "" "";
    lc "cli/tests/features.rs" "cloud_launch_rejects_unsupported_execution_settings_before_connecting" Integration_case Sync Anyhow_result 485 498 "" "s" "" "";
    lc "cli/tests/features.rs" "remote_start_rejects_add_dir_before_connecting" Integration_case Sync Anyhow_result 500 513 "" "s" "" "";
    lc "cli/tests/features.rs" "remote_start_rejects_writable_root_overrides_before_connecting" Integration_case Sync Anyhow_result 515 536 "" "s" "" "";
    lc "cli/tests/features.rs" "remote_start_allows_network_access_overrides_before_requiring_terminal" Integration_case Sync Anyhow_result 538 553 "" "" "" "";
    lc "cli/tests/features.rs" "no_daemon_rejects_queue_and_explicit_remote_targets" Integration_case Sync Anyhow_result 555 583 "" "h" "" "";
    (* cli/tests/login.rs *)
    lc "cli/tests/login.rs" "git_credential_advertises_authtype_before_login" Integration_case Sync Anyhow_result 66 75 "" "" "" "";
    lc "cli/tests/login.rs" "git_credential_reads_only_the_first_record" Integration_case Sync Anyhow_result 77 89 "" "" "" "";
    lc "cli/tests/login.rs" "git_credential_declines_personal_access_tokens_without_a_lookup" Integration_case (Tokio_multi 2) Anyhow_result 91 108 "" "h" "U" "W";
    lc "cli/tests/login.rs" "login_with_api_key_reads_stdin_and_writes_auth_json" Integration_case Sync Anyhow_result 110 161 "" "sqhhsq" "" "";
    lc "cli/tests/login.rs" "api_key_auth_commands_work_when_log_dir_is_unavailable" Integration_case Sync Anyhow_result 163 198 "" "qh" "" "";
    lc "cli/tests/login.rs" "login_status_reports_auth_storage_errors" Integration_case Sync Anyhow_result 200 213 "" "" "" "";
    lc "cli/tests/login.rs" "login_status_validates_configured_workload_identity" Integration_case Sync Anyhow_result 215 239 "" "s" "" "";
    lc "cli/tests/login.rs" "login_status_explains_unsupported_workload_identity_routing" Integration_case Sync Anyhow_result 241 261 "" "s" "" "";
    lc "cli/tests/login.rs" "logout_clears_only_the_selected_bedrock_provider" Integration_case Sync Anyhow_result 263 340 "" "hq" "EE" "";
    lc "cli/tests/login.rs" "logout_attempts_enterprise_cleanup_for_personal_tokens_and_agent_identities" Integration_case Tokio_current Anyhow_result 342 397 "" "h" "" "W";
    lc "cli/tests/login.rs" "logout_survives_enterprise_cleanup_failure_with_xaa_disabled" Integration_case Tokio_current Anyhow_result 399 501 "" "hh" "EE" "W";
    lc "cli/tests/login.rs" "login_with_access_token_rejects_invalid_jwt" Integration_case Sync Anyhow_result 503 516 "" "" "" "";
    lc "cli/tests/login.rs" "debug_prompt_input_follows_authenticated_attribution_setting" Integration_case (Tokio_multi 2) Anyhow_result 518 566 "" "hqh" "E" "W";
    lc "cli/tests/login.rs" "device_login_revokes_existing_auth_before_requesting_new_tokens" Integration_case (Tokio_multi 2) Anyhow_result 568 667 "" "qqq" "EEEE" "W";
    (* cli/tests/marketplace_add.rs *)
    lc "cli/tests/marketplace_add.rs" "marketplace_add_git_source_cleans_staging_after_failures" Integration_case Tokio_current Anyhow_result 43 139 "" "qhhqqq" "" "D";
    lc "cli/tests/marketplace_add.rs" "marketplace_add_local_directory_source" Integration_case Tokio_current Anyhow_result 141 171 "" "hqq" "UU" "";
    lc "cli/tests/marketplace_add.rs" "marketplace_add_json_prints_add_outcome" Integration_case Tokio_current Anyhow_result 173 206 "" "q" "UU" "";
    lc "cli/tests/marketplace_add.rs" "marketplace_add_rejects_local_manifest_file_source" Integration_case Tokio_current Anyhow_result 208 229 "" "" "U" "";
    lc "cli/tests/marketplace_add.rs" "marketplace_add_rejects_sparse_for_local_directory_source" Integration_case Tokio_current Anyhow_result 231 253 "" "" "U" "";
    (* cli/tests/marketplace_remove.rs *)
    lc "cli/tests/marketplace_remove.rs" "marketplace_remove_deletes_config_and_installed_root" Integration_case Tokio_current Anyhow_result 35 56 "" "hh" "" "";
    lc "cli/tests/marketplace_remove.rs" "marketplace_remove_json_prints_remove_outcome" Integration_case Tokio_current Anyhow_result 58 82 "" "q" "" "";
    lc "cli/tests/marketplace_remove.rs" "marketplace_remove_rejects_unknown_marketplace" Integration_case Tokio_current Anyhow_result 84 97 "" "" "" "";
    lc "cli/tests/marketplace_remove.rs" "marketplace_remove_preserves_marketplace_referenced_by_session_config" Integration_case Tokio_current Anyhow_result 99 127 "" "qq" "" "";
    (* cli/tests/marketplace_upgrade.rs *)
    lc "cli/tests/marketplace_upgrade.rs" "marketplace_upgrade_runs_under_plugin" Integration_case Tokio_current Anyhow_result 16 35 "" "h" "" "";
    lc "cli/tests/marketplace_upgrade.rs" "marketplace_upgrade_json_prints_upgrade_outcome" Integration_case Tokio_current Anyhow_result 37 105 "" "qqhq" "" "D";
    lc "cli/tests/marketplace_upgrade.rs" "marketplace_upgrade_no_longer_runs_at_top_level" Integration_case Tokio_current Anyhow_result 107 118 "" "" "" "";
    (* cli/tests/mcp_add_remove.rs *)
    lc "cli/tests/mcp_add_remove.rs" "add_and_remove_server_updates_global_config" Integration_case Tokio_current Anyhow_result 23 76 "" "qqqhhhhhh" "EP" "";
    lc "cli/tests/mcp_add_remove.rs" "npm_server_names_round_trip_through_cli" Integration_case Tokio_current Anyhow_result 78 123 "" "hqqqqh" "" "";
    lc "cli/tests/mcp_add_remove.rs" "disabled_oauth_store_skips_local_login_and_reports_skipped_logout" Integration_case Tokio_current Anyhow_result 125 188 "" "hhq" "U" "AW";
    lc "cli/tests/mcp_add_remove.rs" "add_and_login_discover_oauth_through_configured_http_proxy" Integration_case Tokio_current Anyhow_result 190 310 "" "hhhqq" "E" "W";
    lc "cli/tests/mcp_add_remove.rs" "profile_mcp_reports_legacy_profile_migration" Integration_case Tokio_current Anyhow_result 312 332 "" "" "" "";
    lc "cli/tests/mcp_add_remove.rs" "add_with_env_preserves_key_order_and_values" Integration_case Tokio_current Anyhow_result 334 368 "" "qqqh" "EP" "";
    lc "cli/tests/mcp_add_remove.rs" "add_streamable_http_without_manual_token" Integration_case Tokio_current Anyhow_result 370 415 "" "qhhhhqhhhh" "EP" "";
    lc "cli/tests/mcp_add_remove.rs" "add_rejects_blank_client_credentials_before_saving" Integration_case Tokio_current Anyhow_result 417 449 "" "hhhs" "" "";
    lc "cli/tests/mcp_add_remove.rs" "add_streamable_http_with_custom_env_var" Integration_case Tokio_current Anyhow_result 451 488 "" "qqhhh" "EP" "";
    lc "cli/tests/mcp_add_remove.rs" "add_streamable_http_with_oauth_options" Integration_case Tokio_current Anyhow_result 490 535 "" "qqq" "E" "";
    lc "cli/tests/mcp_add_remove.rs" "add_persists_issuer_bound_callback_before_starting_oauth" Integration_case Tokio_current Anyhow_result 537 596 "" "hq" "E" "AW";
    lc "cli/tests/mcp_add_remove.rs" "add_streamable_http_rejects_removed_flag" Integration_case Tokio_current Anyhow_result 598 620 "" "h" "" "";
    lc "cli/tests/mcp_add_remove.rs" "add_cant_add_command_and_url" Integration_case Tokio_current Anyhow_result 622 647 "" "h" "" "";
    (* cli/tests/mcp_list.rs *)
    lc "cli/tests/mcp_list.rs" "list_shows_empty_state" Integration_case Sync Anyhow_result 50 61 "" "hh" "" "";
    lc "cli/tests/mcp_list.rs" "api_key_auth_exposes_api_curated_plugin_mcp_servers" Integration_case Sync Anyhow_result 63 113 "" "" "" "";
    lc "cli/tests/mcp_list.rs" "list_discovers_local_oauth_server_through_environment_proxy" Integration_case Tokio_current Anyhow_result 115 235 "" "hqqq" "E" "";
    lc "cli/tests/mcp_list.rs" "list_reports_unknown_auth_status_when_oauth_discovery_is_rate_limited" Integration_case (Tokio_multi 2) Anyhow_result 237 265 "" "" "E" "W";
    lc "cli/tests/mcp_list.rs" "list_with_macos_proxy_resolution_does_not_panic" Integration_case (Tokio_multi 2) Anyhow_result 268 314 "target_os = \"macos\"" "hq" "E" "W";
    lc "cli/tests/mcp_list.rs" "list_and_get_render_expected_output" Integration_case Tokio_current Anyhow_result 316 422 "" "hhhhhhhhhhhhqhhhhhhhhhh" "EP" "";
    lc "cli/tests/mcp_list.rs" "get_reports_removal_scope_for_profile_servers" Integration_case Sync Anyhow_result 424 472 "" "s" "E" "";
    lc "cli/tests/mcp_list.rs" "list_and_get_redact_http_headers_helper" Integration_case Sync Anyhow_result 474 560 "" "hhhhqqhhhhhhh" "UUEE" "";
    lc "cli/tests/mcp_list.rs" "get_disabled_server_shows_single_line" Integration_case Tokio_current Anyhow_result 562 587 "" "hq" "E" "";
    (* cli/tests/mcp_login.rs *)
    lc "cli/tests/mcp_login.rs" "no_browser_exchanges_pasted_callback_and_saves_credentials" Integration_case Tokio_current Anyhow_result 226 233 "" "" "" "";
    lc "cli/tests/mcp_login.rs" "no_browser_prefers_challenge_scopes_for_preregistered_client" Integration_case Tokio_current Anyhow_result 235 259 "" "" "" "";
    lc "cli/tests/mcp_login.rs" "no_browser_exchanges_pasted_callback_with_client_secret" Integration_case Tokio_current Anyhow_result 261 269 "" "" "" "";
    lc "cli/tests/mcp_login.rs" "add_persists_client_secret_for_subsequent_login_without_disclosure" Integration_case Tokio_current Anyhow_result 271 330 "" "hhhhq" "" "BDK";
    lc "cli/tests/mcp_login.rs" "no_browser_rejects_invalid_callbacks_without_exchanging_tokens" Integration_case Tokio_current Anyhow_result 415 468 "" "hhhh" "" "";
    lc "cli/tests/mcp_login.rs" "no_browser_accepts_http_callback_while_terminal_input_remains_open" Integration_case Tokio_current Anyhow_result 470 500 "" "hh" "" "";
    lc "cli/tests/mcp_login.rs" "no_browser_retries_rejected_discovered_scopes_with_pasteback" Integration_case Tokio_current Anyhow_result 502 564 "" "hhhhq" "" "";
    lc "cli/tests/mcp_login.rs" "no_browser_sigint_cancels_token_exchange_after_pasted_or_http_callback" Integration_case Tokio_current Anyhow_result 567 632 "unix" "qhhh" "E" "W";
    (* cli/tests/migrate_nfs_db.rs *)
    lc "cli/tests/migrate_nfs_db.rs" "migration_requires_consent_and_preserves_shared_database_mode" Integration_case Tokio_current Anyhow_result 12 132 "" "shqsqq" "UUUUU" "BATD";
    (* cli/tests/plugin_cli.rs *)
    lc "cli/tests/plugin_cli.rs" "marketplace_list_shows_configured_marketplace_names" Integration_case Tokio_current Anyhow_result 346 360 "" "" "" "";
    lc "cli/tests/plugin_cli.rs" "marketplace_list_json_prints_configured_marketplaces" Integration_case Tokio_current Anyhow_result 362 391 "" "q" "" "";
    lc "cli/tests/plugin_cli.rs" "marketplace_list_json_includes_configured_git_marketplace_source" Integration_case Tokio_current Anyhow_result 393 436 "" "q" "" "";
    lc "cli/tests/plugin_cli.rs" "marketplace_list_json_keys_configured_source_by_root" Integration_case Tokio_current Anyhow_result 438 488 "" "q" "" "";
    lc "cli/tests/plugin_cli.rs" "marketplace_list_includes_home_marketplace_when_present" Integration_case Tokio_current Anyhow_result 490 508 "" "" "" "";
    lc "cli/tests/plugin_cli.rs" "marketplace_list_includes_root_when_plugins_are_filtered_out" Integration_case Tokio_current Anyhow_result 510 523 "" "" "" "";
    lc "cli/tests/plugin_cli.rs" "marketplace_list_fails_when_configured_marketplace_snapshot_is_missing" Integration_case Tokio_current Anyhow_result 525 539 "" "" "" "";
    lc "cli/tests/plugin_cli.rs" "marketplace_list_fails_when_configured_marketplace_name_is_invalid" Integration_case Tokio_current Anyhow_result 541 555 "" "" "" "";
    lc "cli/tests/plugin_cli.rs" "marketplace_list_fails_when_configured_local_marketplace_source_is_missing" Integration_case Tokio_current Anyhow_result 557 574 "" "" "" "";
    lc "cli/tests/plugin_cli.rs" "marketplace_list_fails_when_home_marketplace_is_malformed" Integration_case Tokio_current Anyhow_result 576 599 "" "" "" "";
    lc "cli/tests/plugin_cli.rs" "marketplace_list_fails_when_configured_marketplace_snapshot_is_malformed" Integration_case Tokio_current Anyhow_result 601 615 "" "" "" "";
    lc "cli/tests/plugin_cli.rs" "plugin_list_prints_plugins_in_a_table" Integration_case Tokio_current Anyhow_result 617 642 "" "" "" "";
    lc "cli/tests/plugin_cli.rs" "plugin_list_succeeds_when_stdout_closes_early" Integration_case Tokio_current Anyhow_result 644 647 "" "" "" "";
    lc "cli/tests/plugin_cli.rs" "plugin_list_json_succeeds_when_stdout_closes_early" Integration_case Tokio_current Anyhow_result 649 652 "" "" "" "";
    lc "cli/tests/plugin_cli.rs" "plugin_list_json_prints_available_plugins_when_requested" Integration_case Tokio_current Anyhow_result 702 743 "" "q" "" "";
    lc "cli/tests/plugin_cli.rs" "plugin_list_json_includes_configured_git_marketplace_source" Integration_case Tokio_current Anyhow_result 745 800 "" "q" "" "";
    lc "cli/tests/plugin_cli.rs" "plugin_list_json_prints_installed_plugins" Integration_case Tokio_current Anyhow_result 802 848 "" "q" "" "";
    lc "cli/tests/plugin_cli.rs" "plugin_list_available_requires_json" Integration_case Tokio_current Anyhow_result 850 864 "" "" "" "";
    lc "cli/tests/plugin_cli.rs" "plugin_list_shows_installed_version_when_plugin_is_installed" Integration_case Tokio_current Anyhow_result 866 884 "" "" "" "";
    lc "cli/tests/plugin_cli.rs" "plugin_list_excludes_unconfigured_repo_local_marketplaces" Integration_case Tokio_current Anyhow_result 886 898 "" "" "U" "";
    lc "cli/tests/plugin_cli.rs" "plugin_list_fails_when_configured_marketplace_snapshot_is_missing" Integration_case Tokio_current Anyhow_result 900 913 "" "" "" "";
    lc "cli/tests/plugin_cli.rs" "plugin_list_ignores_implicit_system_marketplace_roots_without_manifests" Integration_case Tokio_current Anyhow_result 915 940 "" "" "" "";
    lc "cli/tests/plugin_cli.rs" "plugin_list_fails_for_custom_marketplace_under_system_root" Integration_case Tokio_current Anyhow_result 942 960 "" "" "" "";
    lc "cli/tests/plugin_cli.rs" "plugin_list_hides_version_for_cached_but_unconfigured_plugin" Integration_case Tokio_current Anyhow_result 962 982 "" "" "" "";
    lc "cli/tests/plugin_cli.rs" "plugin_add_and_remove_updates_installed_plugin_config" Integration_case Tokio_current Anyhow_result 984 1009 "" "hh" "" "";
    lc "cli/tests/plugin_cli.rs" "plugin_add_json_prints_install_outcome" Integration_case Tokio_current Anyhow_result 1011 1037 "" "q" "" "";
    lc "cli/tests/plugin_cli.rs" "plugin_remove_json_prints_remove_outcome" Integration_case Tokio_current Anyhow_result 1039 1072 "" "q" "" "";
    lc "cli/tests/plugin_cli.rs" "plugin_add_rejects_unconfigured_repo_local_marketplaces" Integration_case Tokio_current Anyhow_result 1074 1087 "" "" "" "";
    lc "cli/tests/plugin_cli.rs" "plugin_add_fails_when_configured_marketplace_snapshot_is_malformed" Integration_case Tokio_current Anyhow_result 1089 1102 "" "" "" "";
    lc "cli/tests/plugin_cli.rs" "plugin_add_reinstalls_from_configured_marketplace_snapshot" Integration_case Tokio_current Anyhow_result 1104 1127 "" "h" "" "";
    lc "cli/tests/plugin_cli.rs" "plugin_remove_works_after_marketplace_is_removed" Integration_case Tokio_current Anyhow_result 1129 1155 "" "h" "" "";
    lc "cli/tests/plugin_cli.rs" "plugin_add_rejects_cached_plugins_without_authorizing_marketplace_snapshot" Integration_case Tokio_current Anyhow_result 1157 1188 "" "h" "" "";
    lc "cli/tests/plugin_cli.rs" "remote_plugin_list_json_reads_only_the_installed_inventory" Integration_case Tokio_current Anyhow_result 1329 1372 "" "qq" "EE" "";
    lc "cli/tests/plugin_cli.rs" "remote_plugin_list_json_falls_back_to_catalog_for_missing_version" Integration_case Tokio_current Anyhow_result 1374 1396 "" "q" "E" "";
    lc "cli/tests/plugin_cli.rs" "remote_plugin_listing_replaces_local_curated_catalog" Integration_case Tokio_current Anyhow_result 1398 1457 "" "qsqhqh" "U" "";
    lc "cli/tests/plugin_cli.rs" "remote_plugin_listing_preserves_local_curated_only_when_fetch_fails" Integration_case Tokio_current Anyhow_result 1459 1512 "" "qq" "" "";
    lc "cli/tests/plugin_cli.rs" "remote_plugin_add_list_and_remove" Integration_case Tokio_current Anyhow_result 1514 1663 "" "hqsqqhqqhq" "EEEU" "W";
    lc "cli/tests/plugin_cli.rs" "remote_plugin_add_refreshes_cached_catalog_on_name_miss" Integration_case Tokio_current Anyhow_result 1665 1781 "" "qqhq" "EEEEU" "W";
    lc "cli/tests/plugin_cli.rs" "remote_plugin_add_limits_catalog_refresh_without_mutation" Integration_case Tokio_current Anyhow_result 1783 1929 "" "qqhhqhh" "EU" "";
    lc "cli/tests/plugin_cli.rs" "remote_plugin_install_checks_policy_and_bundle_before_mutation" Integration_case Tokio_current Anyhow_result 1931 1978 "" "hhhq" "U" "";
    lc "cli/tests/plugin_cli.rs" "remote_plugin_listing_uses_collection_when_remote_catalog_is_disabled" Integration_case Tokio_current Anyhow_result 1980 2043 "" "qhhhhq" "UUU" "";
    (* cli/tests/queue.rs *)
    lc "cli/tests/queue.rs" "queue_submits_message_to_remote_app_server" Integration_case Tokio_current Anyhow_result 133 149 "" "hqqq" "" "";
    lc "cli/tests/queue.rs" "queue_succeeds_when_another_server_owns_the_thread" Integration_case Tokio_current Anyhow_result 151 165 "" "hqh" "" "";
    lc "cli/tests/queue.rs" "queue_does_not_fallback_from_unsupported_explicit_remote" Integration_case Tokio_current Anyhow_result 167 177 "" "hh" "" "";
    lc "cli/tests/queue.rs" "queue_rejects_empty_message" Integration_case Sync Anyhow_result 179 186 "" "h" "" "BD";
    lc "cli/tests/queue.rs" "queue_rejects_unsupported_options" Integration_case Sync Anyhow_result 188 223 "" "hh" "" "BD";
    lc "cli/tests/queue.rs" "exec_keeps_saved_approval_settings_for_local_and_remote" Integration_case Tokio_current Anyhow_result 287 503 "unix" "hqhssq" "" "BD";
    lc "cli/tests/queue.rs" "remote_session_commands_with_workload_identity_use_server_auth" Integration_case Tokio_current Anyhow_result 506 826 "unix" "hqqhhqqhhnhsqhhhqqhhhh" "" "BDK";
    lc "cli/tests/queue.rs" "remote_exec_rejects_conflicting_endpoints" Integration_case Sync Anyhow_result 828 846 "" "hh" "" "BD";
    lc "cli/tests/queue.rs" "tui_session_commands_reject_conflicting_remotes_before_token_lookup" Integration_case Sync Anyhow_result 848 876 "" "hhh" "" "BD";
    lc "cli/tests/queue.rs" "remote_session_commands_validate_config" Integration_case Sync Anyhow_result 878 926 "" "hh" "" "BD";
    lc "cli/tests/queue.rs" "queue_rejects_local_daemon_that_does_not_support_queueing" Integration_case Tokio_current Anyhow_result 929 976 "unix" "hhh" "" "BD";
    lc "cli/tests/queue.rs" "queue_rejects_overrides_that_bypass_local_daemon" Integration_case Tokio_current Anyhow_result 979 982 "unix" "" "" "";
    lc "cli/tests/queue.rs" "queue_rejects_fallback_when_daemon_refuses_handshake" Integration_case Tokio_current Anyhow_result 985 988 "unix" "" "" "";
    (* cli/tests/remote_exec.rs *)
    lc "cli/tests/remote_exec.rs" "remote_exec_forwards_model_and_effort_and_preserves_omitted_settings" Integration_case Tokio_current Anyhow_result 27 210 "" "hqnqhhqqq" "" "B";
    lc "cli/tests/remote_exec.rs" "remote_exec_rejects_invalid_or_unrelated_overrides_before_connecting" Integration_case Sync Anyhow_result 212 245 "" "hh" "" "BD";
    (* cli/tests/rollout_trace.rs *)
    lc "cli/tests/rollout_trace.rs" "enabled_recording_cannot_silently_fail_to_start" Integration_case Tokio_current Anyhow_result 32 100 "" "hhhhqh" "U" "B";
    lc "cli/tests/rollout_trace.rs" "accepted_output_survives_success_and_stream_failure" Integration_case Tokio_current Anyhow_result 102 230 "" "qhqqqqqhqqhhq" "UUUUU" "B";
    lc "cli/tests/rollout_trace.rs" "accepted_output_survives_interruption_and_shutdown" Integration_case Tokio_current Anyhow_result 232 330 "" "qqhqqqqqqqq" "UU" "B";
    (* cli/tests/sandbox_cloud_config.rs *)
    lc "cli/tests/sandbox_cloud_config.rs" "sandbox_fetches_and_enforces_cloud_managed_permission_profile" Integration_case (Tokio_multi 2) Anyhow_result 40 62 "" "qqq" "" "";
    lc "cli/tests/sandbox_cloud_config.rs" "sandbox_loads_cloud_provider_for_cua_style_invocation" Integration_case (Tokio_multi 2) Anyhow_result 64 84 "" "" "" "";
    lc "cli/tests/sandbox_cloud_config.rs" "credential_masking_keeps_files_unchanged_without_file_opt_in" Integration_case (Tokio_multi 2) Anyhow_result 87 130 "target_os = \"linux\"" "hnq" "" "B";
    lc "cli/tests/sandbox_cloud_config.rs" "sandbox_masks_a_credential_file_read_by_path_and_redirected_stdin" Integration_case (Tokio_multi 2) Anyhow_result 133 213 "target_os = \"linux\"" "qqhq" "" "B";
    lc "cli/tests/sandbox_cloud_config.rs" "conflicting_file_rules_do_not_append_a_diagnostic_to_the_credential" Integration_case Sync Anyhow_result 216 251 "target_os = \"linux\"" "hhhq" "" "BD";
    (* cli/tests/sandbox_network_proxy.rs *)
    lc "cli/tests/sandbox_network_proxy.rs" "sandbox_with_network_proxy_blocks_direct_loopback_access" Integration_case Sync Anyhow_result 41 100 "" "q" "" "BD";
    lc "cli/tests/sandbox_network_proxy.rs" "sandbox_with_network_proxy_allows_explicit_loopback_access" Integration_case Tokio_current Anyhow_result 102 172 "" "hq" "U" "BWD";
    (* cli/tests/sandbox_tty.rs *)
    lc "cli/tests/sandbox_tty.rs" "sandbox_blocks_terminal_input_injection" Integration_case Tokio_current Anyhow_result 43 91 "" "h" "" "BD";
    (* cli/tests/sandbox_uninstall.rs *)
    lc "cli/tests/sandbox_uninstall.rs" "uninstall_help_and_invalid_arguments_preserve_user_data" Integration_case Sync Anyhow_result 8 39 "" "qq" "" "BAD";
    (* cli/tests/shared_sandbox_launcher.rs *)
    lc "cli/tests/shared_sandbox_launcher.rs" "terminal_resume_credentials_stay_out_of_sandbox_children" Integration_case Sync Anyhow_result 71 92 "" "" "" "BAD";
    lc "cli/tests/shared_sandbox_launcher.rs" "launcher_accepts_socket_backed_controller_stdio" Integration_case Tokio_current Anyhow_result 129 157 "" "qqq" "" "";
    lc "cli/tests/shared_sandbox_launcher.rs" "helper_cwd_symlinks_do_not_skip_project_config" Integration_case Tokio_current Anyhow_result 170 210 "" "qh" "" "D";
    lc "cli/tests/shared_sandbox_launcher.rs" "helpers_cannot_write_to_each_others_roots" Integration_case Tokio_current Anyhow_result 212 252 "" "qhh" "" "";
    lc "cli/tests/shared_sandbox_launcher.rs" "stdin_backpressure_preserves_input" Integration_case Tokio_current Anyhow_result 254 297 "" "qqqqqqqqq" "" "";
    lc "cli/tests/shared_sandbox_launcher.rs" "exited_ids_can_be_reused_immediately" Integration_case Tokio_current Anyhow_result 299 319 "" "q" "" "";
    lc "cli/tests/shared_sandbox_launcher.rs" "exited_helper_preserves_output_without_waiting_for_its_descendant" Integration_case Tokio_current Anyhow_result 321 376 "" "qq" "" "";
    lc "cli/tests/shared_sandbox_launcher.rs" "invalid_request_exits_while_controller_stdin_is_open" Integration_case Tokio_current Anyhow_result 378 391 "" "h" "" "";
    lc "cli/tests/shared_sandbox_launcher.rs" "controller_eof_stops_a_launcher_with_blocked_output" Integration_case Tokio_current Anyhow_result 393 454 "" "" "" "";
    (* cli/tests/statsig_startup.rs *)
    lc "cli/tests/statsig_startup.rs" "harness_startup_requests_statsig_evaluations" Integration_case Tokio_current Anyhow_result 25 243 "" "h" "EEEPOE" "BWT";
    (* cli/tests/update.rs *)
    lc "cli/tests/update.rs" "update_does_not_start_interactive_prompt" Integration_case Tokio_current Anyhow_result 13 24 "debug_assertions" "" "" "";
    (* cli/tests/worktree.rs *)
    lc "cli/tests/worktree.rs" "terminal_queries_reply_once_across_every_split" Integration_case Sync Unit_return 64 75 "" "qq" "" "";
    lc "cli/tests/worktree.rs" "interactive_worktree_start_and_fork_bind_owner_before_turn" Integration_case (Tokio_multi 2) Anyhow_result 137 140 "" "" "" "";
    lc "cli/tests/worktree.rs" "daemon_worktree_start_and_fork_bind_owner_before_turn" Integration_case (Tokio_multi 2) Anyhow_result 142 149 "cfg_attr(windows, ignore = \"requires a non-elevated terminal with daemon breakaway support\")" "" "" "";
    (* exec/tests/event_processor_with_json_output.rs *)
    lc "exec/tests/event_processor_with_json_output.rs" "json_reports_tool_attempts_without_thread_items" Exec_case (Tokio_multi 2) Anyhow_result 88 129 "" "qqqqq" "UP" "";
    lc "exec/tests/event_processor_with_json_output.rs" "map_todo_items_preserves_text_and_completion_state" Exec_case Sync Unit_return 131 157 "" "q" "" "";
    lc "exec/tests/event_processor_with_json_output.rs" "session_configured_produces_thread_started_event" Exec_case Sync Unit_return 159 189 "" "q" "E" "";
    lc "exec/tests/event_processor_with_json_output.rs" "turn_started_emits_turn_started_event" Exec_case Sync Unit_return 191 219 "" "q" "" "";
    lc "exec/tests/event_processor_with_json_output.rs" "command_execution_started_and_completed_translate_to_thread_events" Exec_case Sync Unit_return 221 310 "" "qq" "" "";
    lc "exec/tests/event_processor_with_json_output.rs" "empty_reasoning_items_are_ignored" Exec_case Sync Unit_return 312 337 "" "q" "" "";
    lc "exec/tests/event_processor_with_json_output.rs" "unsupported_items_do_not_consume_synthetic_ids" Exec_case Sync Unit_return 339 399 "" "qq" "" "";
    lc "exec/tests/event_processor_with_json_output.rs" "reasoning_items_emit_summary_not_raw_content" Exec_case Sync Unit_return 401 433 "" "q" "" "";
    lc "exec/tests/event_processor_with_json_output.rs" "web_search_completion_preserves_query_and_action" Exec_case Sync Unit_return 435 477 "" "q" "" "";
    lc "exec/tests/event_processor_with_json_output.rs" "web_search_page_actions_and_results_survive_json_output" Exec_case Sync Unit_return 479 535 "" "q" "E" "";
    lc "exec/tests/event_processor_with_json_output.rs" "web_search_start_and_completion_reuse_item_id" Exec_case Sync Unit_return 537 617 "" "qqq" "EE" "";
    lc "exec/tests/event_processor_with_json_output.rs" "mcp_tool_call_begin_and_end_emit_item_events" Exec_case Sync Unit_return 619 765 "" "qqhhhqq" "" "";
    lc "exec/tests/event_processor_with_json_output.rs" "mcp_tool_call_failure_sets_failed_status" Exec_case Sync Unit_return 767 820 "" "q" "" "";
    lc "exec/tests/event_processor_with_json_output.rs" "mcp_tool_call_defaults_arguments_and_preserves_structured_content" Exec_case Sync Unit_return 822 928 "" "qq" "" "";
    lc "exec/tests/event_processor_with_json_output.rs" "collab_spawn_begin_and_end_emit_item_events" Exec_case Sync Unit_return 930 1054 "" "qqhh" "UU" "";
    lc "exec/tests/event_processor_with_json_output.rs" "file_change_completion_maps_change_kinds" Exec_case Sync Unit_return 1056 1134 "" "q" "EE" "";
    lc "exec/tests/event_processor_with_json_output.rs" "file_change_declined_maps_to_failed_status" Exec_case Sync Unit_return 1136 1182 "" "q" "" "";
    lc "exec/tests/event_processor_with_json_output.rs" "agent_message_item_preserves_phase_and_updates_final_message" Exec_case Sync Unit_return 1184 1225 "" "qqq" "E" "";
    lc "exec/tests/event_processor_with_json_output.rs" "agent_message_item_started_is_ignored" Exec_case Sync Unit_return 1227 1257 "" "q" "" "";
    lc "exec/tests/event_processor_with_json_output.rs" "reasoning_item_completed_uses_synthetic_id" Exec_case Sync Unit_return 1259 1291 "" "q" "" "";
    lc "exec/tests/event_processor_with_json_output.rs" "warning_event_produces_error_item" Exec_case Sync Unit_return 1293 1316 "" "q" "" "";
    lc "exec/tests/event_processor_with_json_output.rs" "plan_update_emits_started_then_updated_then_completed" Exec_case Sync Unit_return 1318 1449 "" "qqq" "" "";
    lc "exec/tests/event_processor_with_json_output.rs" "plan_update_after_completion_starts_new_todo_list_with_new_id" Exec_case Sync Unit_return 1451 1513 "" "q" "" "";
    lc "exec/tests/event_processor_with_json_output.rs" "token_usage_update_is_emitted_on_turn_completion" Exec_case Sync Unit_return 1515 1594 "" "qq" "" "";
    lc "exec/tests/event_processor_with_json_output.rs" "turn_completion_recovers_final_message_from_turn_items" Exec_case Sync Unit_return 1613 1653 "" "qq" "" "";
    lc "exec/tests/event_processor_with_json_output.rs" "turn_completion_reconciles_started_items_from_turn_items" Exec_case Sync Unit_return 1655 1757 "" "qq" "" "";
    lc "exec/tests/event_processor_with_json_output.rs" "turn_completion_overwrites_stale_final_message_from_turn_items" Exec_case Sync Unit_return 1759 1818 "" "qq" "" "";
    lc "exec/tests/event_processor_with_json_output.rs" "turn_completion_preserves_streamed_final_message_without_repeating_it" Exec_case Sync Unit_return 1820 1829 "" "" "U" "";
    lc "exec/tests/event_processor_with_json_output.rs" "failed_turn_clears_stale_final_message" Exec_case Sync Unit_return 1883 1935 "" "qqqq" "" "";
    lc "exec/tests/event_processor_with_json_output.rs" "turn_completion_falls_back_to_final_plan_text" Exec_case Sync Unit_return 1937 1972 "" "qq" "" "";
    lc "exec/tests/event_processor_with_json_output.rs" "turn_failure_prefers_structured_error_message" Exec_case Sync Unit_return 1974 2027 "" "qq" "" "";
    lc "exec/tests/event_processor_with_json_output.rs" "model_reroute_surfaces_as_error_item" Exec_case Sync Unit_return 2029 2056 "" "qqqq" "P" "";
    (* exec/tests/suite/add_dir.rs *)
    lc "exec/tests/suite/add_dir.rs" "accepts_add_dir_flag" Exec_case (Tokio_multi 1) Anyhow_result 9 38 "" "" "" "T";
    lc "exec/tests/suite/add_dir.rs" "accepts_multiple_add_dir_flags" Exec_case (Tokio_multi 2) Anyhow_result 41 72 "" "" "" "T";
    (* exec/tests/suite/agents_md.rs *)
    lc "exec/tests/suite/agents_md.rs" "exec_includes_workspace_agents_md_in_request" Exec_case (Tokio_multi 2) Anyhow_result 6 34 "" "h" "" "";
    lc "exec/tests/suite/agents_md.rs" "exec_prefers_workspace_agents_override_md" Exec_case (Tokio_multi 2) Anyhow_result 36 74 "" "hh" "" "";
    (* exec/tests/suite/apply_patch.rs *)
    lc "exec/tests/suite/apply_patch.rs" "test_standalone_exec_cli_can_use_apply_patch" Exec_case Sync Anyhow_result 21 48 "" "q" "" "BTD";
    lc "exec/tests/suite/apply_patch.rs" "test_apply_patch_tool" Exec_case (Tokio_multi 4) Anyhow_result 51 96 "not(target_os = \"windows\")" "q" "E" "";
    lc "exec/tests/suite/apply_patch.rs" "human_output_prints_unchanged_turn_diff_once" Exec_case (Tokio_multi 4) Anyhow_result 99 202 "unix" "qqqqq" "" "D";
    lc "exec/tests/suite/apply_patch.rs" "nested_apply_patch_alias_works_with_restricted_reads" Exec_case (Tokio_multi 4) Anyhow_result 205 297 "unix" "hq" "EE" "B";
    lc "exec/tests/suite/apply_patch.rs" "test_apply_patch_freeform_tool" Exec_case (Tokio_multi 4) Anyhow_result 300 351 "not(target_os = \"windows\")" "q" "E" "";
    lc "exec/tests/suite/apply_patch.rs" "shutdown_flushes_completed_turn_and_file_diff" Exec_case (Tokio_multi 4) Anyhow_result 354 519 "not(target_os = \"windows\")" "hhqhhh" "E" "WD";
    (* exec/tests/suite/approval_policy.rs *)
    lc "exec/tests/suite/approval_policy.rs" "exec_resume_last_without_a_thread_uses_fresh_exec_policy" Exec_case (Tokio_multi 2) Anyhow_result 46 52 "" "h" "" "";
    lc "exec/tests/suite/approval_policy.rs" "exec_warns_about_human_approval_for_granular_policy" Exec_case (Tokio_multi 2) Anyhow_result 54 67 "" "h" "" "";
    lc "exec/tests/suite/approval_policy.rs" "exec_preserves_on_request_for_auto_review_config" Exec_case (Tokio_multi 2) Anyhow_result 69 78 "" "h" "" "";
    lc "exec/tests/suite/approval_policy.rs" "exec_approve_for_me_flag_sets_approval_mode_and_sandbox" Exec_case (Tokio_multi 2) Anyhow_result 80 93 "" "hh" "" "";
    lc "exec/tests/suite/approval_policy.rs" "exec_bypass_preserves_never_for_auto_review_config" Exec_case (Tokio_multi 2) Anyhow_result 95 105 "" "h" "" "";
    lc "exec/tests/suite/approval_policy.rs" "exec_review_keeps_parent_approval_policy_and_disables_delegate_approvals" Exec_case (Tokio_multi 2) Anyhow_result 107 120 "" "hh" "" "";
    (* exec/tests/suite/auth_env.rs *)
    lc "exec/tests/suite/auth_env.rs" "exec_requires_a_login_for_inference_but_not_for_a_promptless_fork" Exec_case Sync Unit_return 16 38 "" "" "" "";
    lc "exec/tests/suite/auth_env.rs" "exec_uses_codex_api_key_env_var" Exec_case (Tokio_multi 2) Anyhow_result 40 62 "" "" "" "";
    lc "exec/tests/suite/auth_env.rs" "exec_api_key_cannot_discard_stored_workspace_network_policy" Exec_case (Tokio_multi 2) Anyhow_result 64 121 "" "h" "E" "";
    lc "exec/tests/suite/auth_env.rs" "exec_bootstrap_rejects_redirected_oauth_and_cloud_policy" Exec_case (Tokio_multi 2) Anyhow_result 123 220 "" "hh" "EEU" "W";
    (* exec/tests/suite/completion_backfill_tests.rs *)
    lc "exec/tests/suite/completion_backfill_tests.rs" "ignores_unrelated_turn_completion_before_backfilling_primary_turn" Exec_case (Tokio_multi 2) Anyhow_result 21 190 "" "hhqqqqqq" "EPE" "W";
    lc "exec/tests/suite/completion_backfill_tests.rs" "failed_review_target_ends_turn_with_git_error" Exec_case Sync Anyhow_result 192 219 "" "hq" "" "";
    lc "exec/tests/suite/completion_backfill_tests.rs" "failed_fork_recovers_only_its_own_turn" Exec_case (Tokio_multi 2) Anyhow_result 221 282 "" "qqhq" "UEUE" "W";
    lc "exec/tests/suite/completion_backfill_tests.rs" "follows_active_goal_until_final_answer" Exec_case (Tokio_multi 2) Anyhow_result 284 329 "" "qqhq" "" "";
    (* exec/tests/suite/cyber_access_program_tests.rs *)
    lc "exec/tests/suite/cyber_access_program_tests.rs" "cyber_access_program_is_selected_per_turn" Exec_case (Tokio_multi 2) Anyhow_result 10 83 "" "q" "E" "";
    lc "exec/tests/suite/cyber_access_program_tests.rs" "cyber_access_program_requires_a_supported_turn" Exec_case Sync Unit_return 85 102 "" "" "" "";
    (* exec/tests/suite/daybreak.rs *)
    lc "exec/tests/suite/daybreak.rs" "exec_resolves_daybreak_for_api_keys_and_allows_an_off_override" Exec_case (Tokio_multi 2) Anyhow_result 23 71 "" "qh" "" "";
    lc "exec/tests/suite/daybreak.rs" "exec_rejects_daybreak_for_non_openai_provider" Exec_case (Tokio_multi 2) Anyhow_result 73 99 "" "h" "" "";
    lc "exec/tests/suite/daybreak.rs" "exec_custom_provider_daybreak_uses_capability" Exec_case (Tokio_multi 2) Anyhow_result 101 160 "" "qq" "E" "";
    lc "exec/tests/suite/daybreak.rs" "exec_command_auth_selects_daybreak_without_openai_sign_in" Exec_case (Tokio_multi 2) Anyhow_result 162 223 "" "qqq" "" "T";
    lc "exec/tests/suite/daybreak.rs" "exec_resumes_and_forks_the_saved_daybreak_choice" Exec_case (Tokio_multi 2) Anyhow_result 281 365 "" "qq" "" "";
    lc "exec/tests/suite/daybreak.rs" "exec_explicit_cyber_program_overrides_daybreak_for_one_turn" Exec_case (Tokio_multi 2) Anyhow_result 367 407 "" "qq" "" "";
    lc "exec/tests/suite/daybreak.rs" "exec_resume_override_does_not_change_a_standard_thread" Exec_case (Tokio_multi 2) Anyhow_result 409 464 "" "qq" "" "";
    (* exec/tests/suite/ephemeral.rs *)
    lc "exec/tests/suite/ephemeral.rs" "persists_rollout_file_by_default" Exec_case (Tokio_multi 2) Anyhow_result 32 48 "" "q" "" "W";
    lc "exec/tests/suite/ephemeral.rs" "does_not_persist_rollout_file_in_ephemeral_mode" Exec_case (Tokio_multi 2) Anyhow_result 50 67 "" "q" "" "W";
    (* exec/tests/suite/hooks.rs *)
    lc "exec/tests/suite/hooks.rs" "exec_hook_trust_bypass_runs_session_start_and_end_hooks" Exec_case (Tokio_multi 2) Anyhow_result 7 54 "" "hh" "" "";
    (* exec/tests/suite/mcp_required_exit.rs *)
    lc "exec/tests/suite/mcp_required_exit.rs" "optional_http_mcp_failure_is_reported_once_without_endpoint_credentials" Exec_case (Tokio_multi 2) Anyhow_result 18 94 "" "shh" "UE" "";
    lc "exec/tests/suite/mcp_required_exit.rs" "failed_discovery_reports_the_initialize_status_once" Exec_case (Tokio_multi 2) Anyhow_result 96 159 "" "qqhhhh" "EE" "W";
    lc "exec/tests/suite/mcp_required_exit.rs" "optional_http_mcp_pending_at_grace_is_reported" Exec_case (Tokio_multi 2) Anyhow_result 161 192 "" "sh" "" "";
    lc "exec/tests/suite/mcp_required_exit.rs" "explicit_rust_log_preserves_http_mcp_worker_diagnostics" Exec_case (Tokio_multi 2) Anyhow_result 194 213 "" "" "" "";
    lc "exec/tests/suite/mcp_required_exit.rs" "exits_non_zero_when_required_mcp_server_fails_to_initialize" Exec_case (Tokio_multi 2) Anyhow_result 215 275 "" "sq" "E" "";
    (* exec/tests/suite/memories.rs *)
    lc "exec/tests/suite/memories.rs" "memory_preference_overrides_the_profile_for_one_prompt" Exec_case (Tokio_multi 2) Anyhow_result 6 55 "" "q" "E" "";
    (* exec/tests/suite/originator.rs *)
    lc "exec/tests/suite/originator.rs" "send_codex_exec_originator" Exec_case (Tokio_multi 2) Anyhow_result 11 31 "" "" "" "";
    lc "exec/tests/suite/originator.rs" "supports_originator_override" Exec_case (Tokio_multi 2) Anyhow_result 33 54 "" "" "" "";
    (* exec/tests/suite/output_last_message.rs *)
    lc "exec/tests/suite/output_last_message.rs" "human_output_to_redirected_stdout_prints_one_answer" Exec_case (Tokio_multi 2) Anyhow_result 9 37 "" "hq" "" "D";
    lc "exec/tests/suite/output_last_message.rs" "sandbox_link_cannot_redirect_this_or_the_next_invocation" Exec_case (Tokio_multi 2) Anyhow_result 39 110 "" "qqqq" "" "T";
    lc "exec/tests/suite/output_last_message.rs" "sigterm_interrupts_a_blocked_last_message_pipe" Exec_case Tokio_current Anyhow_result 112 166 "" "hhq" "EE" "DK";
    (* exec/tests/suite/output_schema.rs *)
    lc "exec/tests/suite/output_schema.rs" "exec_review_rejects_output_schema" Exec_case Sync Anyhow_result 9 42 "" "s" "E" "";
    lc "exec/tests/suite/output_schema.rs" "exec_includes_output_schema_in_request" Exec_case (Tokio_multi 2) Anyhow_result 45 99 "not(target_os = \"windows\")" "q" "EE" "";
    (* exec/tests/suite/prompt_stdin.rs *)
    lc "exec/tests/suite/prompt_stdin.rs" "exec_appends_piped_stdin_to_prompt_argument" Exec_case (Tokio_multi 2) Anyhow_result 8 40 "" "h" "" "";
    lc "exec/tests/suite/prompt_stdin.rs" "exec_ignores_empty_piped_stdin_when_prompt_argument_is_present" Exec_case (Tokio_multi 2) Anyhow_result 42 73 "" "h" "" "";
    lc "exec/tests/suite/prompt_stdin.rs" "exec_dash_prompt_reads_stdin_as_the_prompt" Exec_case (Tokio_multi 2) Anyhow_result 75 107 "" "h" "" "";
    lc "exec/tests/suite/prompt_stdin.rs" "exec_without_prompt_argument_reads_piped_stdin_as_the_prompt" Exec_case (Tokio_multi 2) Anyhow_result 109 140 "" "h" "" "";
    lc "exec/tests/suite/prompt_stdin.rs" "exec_without_prompt_argument_rejects_empty_piped_stdin" Exec_case Sync Unit_return 142 155 "" "" "" "";
    lc "exec/tests/suite/prompt_stdin.rs" "exec_dash_prompt_rejects_empty_piped_stdin" Exec_case Sync Unit_return 157 171 "" "" "" "";
    (* exec/tests/suite/resume.rs *)
    lc "exec/tests/suite/resume.rs" "exec_falls_back_to_legacy_history_when_thread_store_cannot_paginate" Exec_case (Tokio_multi 2) Anyhow_result 130 151 "" "" "" "";
    lc "exec/tests/suite/resume.rs" "exec_resume_last_appends_to_existing_file" Exec_case (Tokio_multi 2) Anyhow_result 153 252 "" "qqhqqhhqqqhh" "EEE" "";
    lc "exec/tests/suite/resume.rs" "exec_resume_last_repairs_rollout_missing_from_state_db" Exec_case (Tokio_multi 2) Anyhow_result 254 299 "" "qqh" "EEE" "";
    lc "exec/tests/suite/resume.rs" "exec_resume_last_trusts_usable_state_db_candidate" Exec_case (Tokio_multi 2) Anyhow_result 301 363 "" "qq" "EEEE" "";
    lc "exec/tests/suite/resume.rs" "exec_resume_last_skips_mismatched_state_db_candidate" Exec_case (Tokio_multi 2) Anyhow_result 365 420 "" "q" "EEEEE" "";
    lc "exec/tests/suite/resume.rs" "exec_resume_last_accepts_prompt_after_flag_in_json_mode" Exec_case (Tokio_multi 2) Anyhow_result 422 468 "" "qhh" "EE" "";
    lc "exec/tests/suite/resume.rs" "exec_resume_last_respects_cwd_filter_and_all_flag" Exec_case (Tokio_multi 2) Anyhow_result 470 581 "" "qq" "EEEE" "";
    lc "exec/tests/suite/resume.rs" "exec_resume_accepts_global_flags_after_subcommand" Exec_case (Tokio_multi 2) Anyhow_result 583 629 "" "qqqq" "" "";
    lc "exec/tests/suite/resume.rs" "exec_resume_includes_output_schema_in_request" Exec_case (Tokio_multi 2) Anyhow_result 631 685 "" "qq" "EE" "";
    lc "exec/tests/suite/resume.rs" "exec_resume_and_fork_append_piped_stdin_to_prompt" Exec_case (Tokio_multi 2) Anyhow_result 687 735 "" "q" "" "";
    lc "exec/tests/suite/resume.rs" "exec_resume_by_id_appends_to_existing_file" Exec_case (Tokio_multi 2) Anyhow_result 737 824 "" "hhsqqqhhq" "EE" "";
    lc "exec/tests/suite/resume.rs" "exec_oss_uses_the_provider_default_unless_a_model_is_requested" Exec_case (Tokio_multi 2) Anyhow_result 826 871 "" "qqq" "E" "W";
    lc "exec/tests/suite/resume.rs" "exec_resume_enforces_read_only_on_first_shell_call" Exec_case (Tokio_multi 2) Anyhow_result 874 952 "unix" "hhh" "" "";
    lc "exec/tests/suite/resume.rs" "exec_resume_adds_only_requested_roots_to_saved_workspace" Exec_case (Tokio_multi 2) Anyhow_result 954 1016 "" "hhqq" "" "";
    lc "exec/tests/suite/resume.rs" "exec_resume_restores_unnamed_read_only_from_legacy_history" Exec_case (Tokio_multi 2) Anyhow_result 1018 1072 "" "hhs" "" "";
    lc "exec/tests/suite/resume.rs" "exec_resume_preserves_explicit_legacy_workspace_settings" Exec_case (Tokio_multi 2) Anyhow_result 1075 1180 "unix" "hsqhh" "" "";
    lc "exec/tests/suite/resume.rs" "exec_resume_preserves_cli_configuration_overrides" Exec_case (Tokio_multi 2) Anyhow_result 1182 1255 "" "hhhhhqhh" "EE" "";
    lc "exec/tests/suite/resume.rs" "exec_resume_accepts_images_after_subcommand" Exec_case (Tokio_multi 2) Anyhow_result 1257 1310 "" "q" "E" "";
    lc "exec/tests/suite/resume.rs" "exec_fork_rejects_turn_options_without_a_prompt" Exec_case (Tokio_multi 2) Anyhow_result 1312 1358 "" "hh" "" "";
    lc "exec/tests/suite/resume.rs" "exec_fork_creates_distinct_threads_with_and_without_a_prompt" Exec_case (Tokio_multi 2) Anyhow_result 1360 1511 "" "qhhqqnqhhqnnnqqqqhhqqhh" "EEEEEEEE" "DK";
    (* exec/tests/suite/sandbox.rs *)
    lc "exec/tests/suite/sandbox.rs" "python_multiprocessing_lock_works_under_sandbox" Exec_case Tokio_current Unit_return 149 209 "" "h" "UEEE" "";
    lc "exec/tests/suite/sandbox.rs" "python_getpwuid_works_under_sandbox" Exec_case Tokio_current Unit_return 211 255 "" "h" "REEE" "D";
    lc "exec/tests/suite/sandbox.rs" "sandbox_distinguishes_command_and_policy_cwds" Exec_case Tokio_current Unit_return 257 346 "" "hhhh" "EEEEEEEEEE" "T";
    lc "exec/tests/suite/sandbox.rs" "sandbox_blocks_first_time_dot_codex_creation" Exec_case Tokio_current Unit_return 348 417 "" "hhqh" "EEEEP" "T";
    lc "exec/tests/suite/sandbox.rs" "allow_unix_socketpair_recvfrom" Exec_case Tokio_current Unit_return 492 501 "" "" "E" "";
    (* exec/tests/suite/seatbelt.rs *)
    lc "exec/tests/suite/seatbelt.rs" "codex_home_symlink_opt_out_uses_loaded_user_config" Exec_case (Tokio_multi 2) Anyhow_result 18 120 "" "hqqqhhh" "E" "";
    lc "exec/tests/suite/seatbelt.rs" "seatbelt_enforces_brace_alternation_and_escaped_deny_globs" Exec_case Tokio_current Unit_return 290 328 "" "hq" "EEE" "";
    lc "exec/tests/suite/seatbelt.rs" "seatbelt_blocks_renaming_ancestors_of_explicit_protected_files" Exec_case Tokio_current Unit_return 330 364 "" "hhh" "EE" "";
    lc "exec/tests/suite/seatbelt.rs" "seatbelt_blocks_renaming_dynamic_glob_ancestors" Exec_case Tokio_current Unit_return 366 403 "" "hh" "EE" "";
    lc "exec/tests/suite/seatbelt.rs" "seatbelt_blocks_renaming_protected_workspace_into_another_writable_root" Exec_case Tokio_current Unit_return 405 446 "" "hh" "EEE" "";
    lc "exec/tests/suite/seatbelt.rs" "seatbelt_ancestor_protection_does_not_block_unlinking_regular_files" Exec_case Tokio_current Unit_return 448 471 "" "hh" "E" "";
    lc "exec/tests/suite/seatbelt.rs" "seatbelt_deny_globs_block_writes_to_existing_and_new_files" Exec_case Tokio_current Unit_return 473 535 "" "hhhh" "EE" "";
    lc "exec/tests/suite/seatbelt.rs" "seatbelt_standard_profiles_preserve_expected_filesystem_access" Exec_case Tokio_current Unit_return 537 572 "" "hhhhqh" "EEE" "";
    lc "exec/tests/suite/seatbelt.rs" "seatbelt_blocks_protected_reads_and_writes_through_symlink_aliases" Exec_case Tokio_current Unit_return 574 715 "" "hhhqhq" "EEEEEEEEEEEEEEEEEEEEEEEEE" "";
    lc "exec/tests/suite/seatbelt.rs" "seatbelt_globstar_protects_files_and_ancestors_at_every_depth" Exec_case Tokio_current Unit_return 717 757 "" "h" "EE" "";
    lc "exec/tests/suite/seatbelt.rs" "seatbelt_brace_alternatives_with_slashes_protect_each_branch" Exec_case Tokio_current Unit_return 759 808 "" "hhq" "EEEE" "";
    lc "exec/tests/suite/seatbelt.rs" "seatbelt_protects_directory_trees_created_after_policy_application" Exec_case Tokio_current Unit_return 810 848 "" "h" "EE" "";
    lc "exec/tests/suite/seatbelt.rs" "seatbelt_blocks_atomic_rename_exchange_and_destination_replacement" Exec_case Tokio_current Unit_return 850 890 "" "hh" "EEE" "";
    lc "exec/tests/suite/seatbelt.rs" "seatbelt_blocks_protected_ancestor_moves_across_writable_roots" Exec_case Tokio_current Unit_return 892 946 "" "hh" "EEEE" "";
    lc "exec/tests/suite/seatbelt.rs" "seatbelt_blocks_creating_files_matched_by_denied_globs" Exec_case Tokio_current Unit_return 948 974 "" "hhhh" "E" "";
    (* exec/tests/suite/server_error_exit.rs *)
    lc "exec/tests/suite/server_error_exit.rs" "sigterm_stops_the_command_and_child_with_blocked_json_stdout" Exec_case Tokio_current Anyhow_result 14 17 "unix" "" "" "";
    lc "exec/tests/suite/server_error_exit.rs" "sigterm_stops_the_command_and_child_with_blocked_human_stderr" Exec_case Tokio_current Anyhow_result 20 23 "unix" "" "" "";
    lc "exec/tests/suite/server_error_exit.rs" "nonblocking_output_delivers_the_whole_message_once" Exec_case Tokio_current Anyhow_result 58 99 "unix" "hqq" "" "";
    lc "exec/tests/suite/server_error_exit.rs" "exits_non_zero_when_server_reports_error" Exec_case (Tokio_multi 2) Anyhow_result 163 187 "" "" "" "";
    lc "exec/tests/suite/server_error_exit.rs" "gateway_spend_limit_sanitizes_only_human_output" Exec_case (Tokio_multi 2) Anyhow_result 189 232 "" "hhq" "U" "W";
    (* exec/tests/suite/worktree.rs *)
    lc "exec/tests/suite/worktree.rs" "worktree_start_and_fork_use_host_pool_and_preserve_legacy_resume" Exec_case (Tokio_multi 2) Anyhow_result 61 398 "" "hqhhhhqqhhhhhhqhhhh" "EEEE" "WT";
    lc "exec/tests/suite/worktree.rs" "rejected_thread_start_reports_the_unbound_checkout" Exec_case Tokio_current Anyhow_result 400 462 "" "hhhhq" "" "DK";
    lc "exec/tests/suite/worktree.rs" "worktree_rejects_remote_defaults_before_allocation" Exec_case Sync Anyhow_result 464 489 "" "hhh" "" "";
    lc "exec/tests/suite/worktree.rs" "worktree_rejects_ignored_config_before_allocation" Exec_case Sync Anyhow_result 491 505 "" "hhh" "" "";
  ]

let domain_name = function
  | Doctor_case -> "doctor"
  | Integration_case -> "integration"
  | Exec_case -> "exec"

let kind_name = function
  | Sync -> "sync"
  | Tokio_current -> "tokio"
  | Tokio_multi n -> "tokio-multi-" ^ string_of_int n

let return_class_name = function
  | Unit_return -> "unit"
  | Anyhow_result -> "anyhow::Result"
  | Plain_result -> "Result"

let arm_of_char = function
  | 'q' -> Some Assert_eq_arm
  | 'n' -> Some Assert_ne_arm
  | 'h' -> Some Assert_holds_arm
  | 's' -> Some Assert_snapshot_arm
  | _ -> None

let idiom_of_char = function
  | 'E' -> Some Expect_ok
  | 'e' -> Some Expect_err
  | 'U' -> Some Unwrap_ok
  | 'R' -> Some Is_err
  | 'O' -> Some Is_ok
  | 'P' -> Some Panic_arm
  | _ -> None

let harness_of_char = function
  | 'B' -> Some Cargo_bin_token
  | 'A' -> Some Assert_cmd_token
  | 'W' -> Some Mock_server_token
  | 'T' -> Some Tempdir_token
  | 'D' -> Some Command_new_token
  | 'K' -> Some Kill_on_drop_token
  | _ -> None

let decode decode_char s =
  List.filter_map decode_char (List.init (String.length s) (String.get s))

let arms_of_case c = decode arm_of_char c.lc_arms
let idioms_of_case c = decode idiom_of_char c.lc_idioms
let harness_of_case c = decode harness_of_char c.lc_harness

let has_result_channel c = c.lc_return <> Unit_return
let is_gated c = c.lc_cfg <> ""

let live_case_count = List.length live_cases

let domain_count d =
  List.length (List.filter (fun c -> c.lc_domain = d) live_cases)

let kind_count k =
  List.length (List.filter (fun c -> c.lc_kind = k) live_cases)

let return_count ret =
  List.length (List.filter (fun c -> c.lc_return = ret) live_cases)

let char_count pick ch =
  List.fold_left
    (fun acc c ->
      acc
      + String.fold_left (fun n x -> if x = ch then n + 1 else n) 0
          (pick c))
    0 live_cases

let key file name = file ^ "\x00" ^ name

let sorted_keys cases =
  List.sort String.compare
    (List.map (fun c -> key c.lc_file c.lc_name) cases)

let cli_keys =
  sorted_keys
    (List.filter (fun c -> c.lc_domain <> Exec_case) live_cases)

let exec_keys =
  sorted_keys
    (List.filter (fun c -> c.lc_domain = Exec_case) live_cases)

let registry_cli_keys =
  List.sort String.compare
    (List.map
       (fun (f, n) -> key f n)
       Codex_cli_integration_tests.integration_tests)

let registry_exec_keys =
  List.sort String.compare
    (List.map
       (fun c ->
         key c.Codex_cli_exec_integration_tests.etc_file
           c.Codex_cli_exec_integration_tests.etc_name)
       Codex_cli_exec_integration_tests.exec_test_cases)

let distinct_files =
  List.sort_uniq String.compare
    (List.map (fun c -> c.lc_file) live_cases)

let spans_well_formed =
  List.for_all (fun c -> c.lc_line < c.lc_end_line) live_cases

let lines_strictly_increase_per_file =
  let rec go prev = function
    | [] -> true
    | c :: rest ->
        (match prev with
        | Some (f, l) when f = c.lc_file -> l < c.lc_line
        | _ -> true)
        && go (Some (c.lc_file, c.lc_line)) rest
  in
  go None live_cases

let doctor_integration_exec_goldens_check () =
  [
    ("424 live cases", live_case_count = 424);
    ("18 doctor cases", domain_count Doctor_case = 18);
    ( "270 integration cases",
      domain_count Integration_case = 270 );
    ("136 exec cases", domain_count Exec_case = 136);
    ( "cli set equals integration registry exactly",
      cli_keys = registry_cli_keys );
    ( "exec set equals exec registry exactly",
      exec_keys = registry_exec_keys );
    ("63 files anchored", List.length distinct_files = 63);
    ("140 sync cases", kind_count Sync = 140);
    ("189 tokio current cases", kind_count Tokio_current = 189);
    ("1 tokio multi 1 case", kind_count (Tokio_multi 1) = 1);
    ("89 tokio multi 2 cases", kind_count (Tokio_multi 2) = 89);
    ("5 tokio multi 4 cases", kind_count (Tokio_multi 4) = 5);
    ("55 unit-return cases", return_count Unit_return = 55);
    ( "367 anyhow::Result cases",
      return_count Anyhow_result = 367 );
    ("2 plain Result cases", return_count Plain_result = 2);
    ( "369 result-channel cases",
      List.length (List.filter has_result_channel live_cases)
      = 369 );
    ( "49 cfg-gated cases",
      List.length (List.filter is_gated live_cases) = 49 );
    ("496 assert_eq arms", char_count (fun c -> c.lc_arms) 'q' = 496);
    ("463 assert arms", char_count (fun c -> c.lc_arms) 'h' = 463);
    ("36 snapshot arms", char_count (fun c -> c.lc_arms) 's' = 36);
    ("15 assert_ne arms", char_count (fun c -> c.lc_arms) 'n' = 15);
    ( "301 cases with a macro arm",
      List.length
        (List.filter (fun c -> c.lc_arms <> "") live_cases)
      = 301 );
    ( "215 expect idioms",
      char_count (fun c -> c.lc_idioms) 'E' = 215 );
    ( "1 expect_err idiom",
      char_count (fun c -> c.lc_idioms) 'e' = 1 );
    ( "53 unwrap idioms",
      char_count (fun c -> c.lc_idioms) 'U' = 53 );
    ("9 is_err idioms", char_count (fun c -> c.lc_idioms) 'R' = 9);
    ("4 is_ok idioms", char_count (fun c -> c.lc_idioms) 'O' = 4);
    ("10 panic arms", char_count (fun c -> c.lc_idioms) 'P' = 10);
    ( "128 cases with outcome idioms",
      List.length
        (List.filter (fun c -> c.lc_idioms <> "") live_cases)
      = 128 );
    ( "54 cargo_bin bodies",
      char_count (fun c -> c.lc_harness) 'B' = 54 );
    ( "10 assert_cmd bodies",
      char_count (fun c -> c.lc_harness) 'A' = 10 );
    ( "37 mock-server bodies",
      char_count (fun c -> c.lc_harness) 'W' = 37 );
    ( "15 tempdir bodies",
      char_count (fun c -> c.lc_harness) 'T' = 15 );
    ( "57 command-new bodies",
      char_count (fun c -> c.lc_harness) 'D' = 57 );
    ( "19 kill_on_drop bodies",
      char_count (fun c -> c.lc_harness) 'K' = 19 );
    ( "98 cases naming a harness piece",
      List.length
        (List.filter (fun c -> c.lc_harness <> "") live_cases)
      = 98 );
    ( "every arm char decodes",
      List.for_all
        (fun c ->
          List.length (arms_of_case c) = String.length c.lc_arms)
        live_cases );
    ( "every idiom char decodes",
      List.for_all
        (fun c ->
          List.length (idioms_of_case c)
          = String.length c.lc_idioms)
        live_cases );
    ( "every harness char decodes",
      List.for_all
        (fun c ->
          List.length (harness_of_case c)
          = String.length c.lc_harness)
        live_cases );
    ("spans well formed", spans_well_formed);
    ( "start lines strictly increase per file",
      lines_strictly_increase_per_file );
    ( "domain/kind/return names cover all rows",
      List.for_all
        (fun c ->
          domain_name c.lc_domain <> ""
          && kind_name c.lc_kind <> ""
          && return_class_name c.lc_return <> "")
        live_cases );
  ]

